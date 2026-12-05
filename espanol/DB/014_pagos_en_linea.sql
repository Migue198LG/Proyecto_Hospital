/*
  014_pagos_en_linea.sql xd
  Pago simulado en linea por linea de captura, vencimiento del plazo de pago y pago tardio (SPEC-012, modulo M3) xd
  Se puede volver a correr: el ajuste de esquema es idempotente y todo lo demas se crea con CREATE OR ALTER xd
  Numero del archivo: PROVISIONAL. El diseno de M3 lo propone como 015 porque M2 propone 014_personal_horarios.sql; como M2 no esta construido, aqui
  toma 014 (db_build_script.py rechaza huecos). El integrador lo renumera si M2 se fusiona primero; no depende de ningun objeto de M2 xd
  Depende de 005 (usp_vencer_citas), 009 (usp_crear_reembolso) y 013 (fn_cuenta_puede_ver_paciente); no toca ningun objeto de esos archivos xd
  Errores de negocio nuevos (bloque PROVISIONAL 51110 a 51119; el bloque definitivo lo asigna M0 o el integrador, 51113 a 51119 reservados para M3):
  51110 la misma clave de idempotencia se uso con otro contenido, 51111 la cita no tiene pago pendiente (cita gratuita, sin linea de captura),
  51112 el comprobante solo existe para una cita pagada; se reusan 51009, 51010, 51019 (cita ajena o inexistente), 51079 (el tutor de un paciente de 18
  anos o mas no paga, regla PROVISIONAL, pregunta PD-4 del diseno) y 51082 (la cuenta no puede ver al paciente, de 013). Numero interno nuevo, PROVISIONAL:
  50012, la migracion se detiene antes de agregar las restricciones porque hay eventos que las violan xd
  Reglas: D-04 y D-38 (el pago de consultas es en linea y simulado), D-24 (un pago verificado tras el plazo no reactiva la cita: se concilia y se devuelve
  por el flujo de reembolso en linea; el plazo es inclusivo), D-50 (cada uso del boton deja un evento; una misma clave devuelve el resultado guardado),
  D-51 (la aplicacion solo ejecuta procedimientos), D-67 (el tutor ve lo mismo que el paciente hasta que el mayor de edad tenga cuenta), D-89 (el
  vencimiento tambien se aplica al leer o pagar), RN-06 y RN-17 xd
  PENDIENTE DEL DUENO (no se decide aqui): PD-1 (confirmar el pago tardio de D-24 frente al lienzo P04), PD-2 (disparador del rechazo de demostracion,
  PAC-14: el envoltorio solo envia aprobado), PD-4 (el tutor de un paciente de 18 anos o mas no paga), PD-5 (paciente sin cuenta, P-02 y P-31), PD-6
  (alcance del comprobante, REC-11), PD-7 (paquete PDF, resto de Q-4; el PDF y su ruta no se construyen), PD-9 (un rol de base por perfil, Q-6) xd
  Contrato con el servidor: los procedimientos publicos se llaman FUERA de una transaccion abierta xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Ajuste de esquema (idempotente): restricciones propuestas sobre los eventos del proveedor xd
-- ============================================================ xd

-- Un rechazo no se verifica: solo lo aplicado o devuelto lleva fecha de verificacion. Si hay datos que lo impiden, se detiene sin borrar nada xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_evento_proveedor_pago_rechazo_sin_verificacion' AND parent_object_id = OBJECT_ID(N'dbo.evento_proveedor_pago'))
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE resultado_coincidencia = 'declined' AND fecha_verificacion IS NOT NULL)
        THROW 50012, N'Hay eventos rechazados con fecha de verificacion; revise los datos antes de crear ck_evento_proveedor_pago_rechazo_sin_verificacion.', 1;
    ALTER TABLE dbo.evento_proveedor_pago WITH CHECK ADD CONSTRAINT ck_evento_proveedor_pago_rechazo_sin_verificacion
        CHECK (resultado_coincidencia <> 'declined' OR fecha_verificacion IS NULL);
END;
GO

-- Un evento aplicado (matched) o tardio (late) siempre se verifico xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_evento_proveedor_pago_aplicado_verificado' AND parent_object_id = OBJECT_ID(N'dbo.evento_proveedor_pago'))
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE resultado_coincidencia IN ('matched', 'late') AND fecha_verificacion IS NULL)
        THROW 50012, N'Hay eventos aplicados o tardios sin fecha de verificacion; revise los datos antes de crear ck_evento_proveedor_pago_aplicado_verificado.', 1;
    ALTER TABLE dbo.evento_proveedor_pago WITH CHECK ADD CONSTRAINT ck_evento_proveedor_pago_aplicado_verificado
        CHECK (resultado_coincidencia NOT IN ('matched', 'late') OR fecha_verificacion IS NOT NULL);
END;
GO

-- ============================================================ xd
-- Funcion y vista del estado de pago xd
-- ============================================================ xd

-- El estado efectivo es el de 009 (fn_estado_efectivo_cita, D-24, D-89 y D-91: plazo vencido 3, inasistencia 7); 014 ya no define el suyo xd

-- Estado de la cita y de su pago con el estado efectivo (sin escribir). "Pagada" sale de la linea (estado paid), nunca de que exista un pago: un pago tardio
-- deja un pago sobre una linea vencida o cancelada (D-24). No se concede: la lee usp_detalle_pago_cita, que revisa la cuenta (D-51) xd
CREATE OR ALTER VIEW dbo.vw_estado_pago_cita
AS
SELECT c.id_paciente AS id_paciente,
       c.folio AS folio,
       ec.nombre AS appointmentStatus,
       CAST(CASE WHEN l.id_linea_captura IS NULL THEN 'none'
                 WHEN l.estado = 'issued' AND ef.id_estado = 3 THEN 'expired'
                 ELSE l.estado END AS varchar(12)) AS paymentState,
       CASE WHEN ef.id_estado = 1 THEN l.codigo_referencia END AS paymentReference,
       CASE WHEN ef.id_estado = 1 THEN c.fecha_limite_pago END AS paymentDeadline,
       ISNULL(l.monto, c.precio) AS amount,
       ISNULL(l.moneda, 'MXN') AS currency,
       pg.fecha_verificacion AS paidAt,
       CAST(CASE WHEN l.estado = 'paid' THEN 1 ELSE 0 END AS bit) AS receiptAvailable,
       CAST(CASE WHEN l.id_linea_captura IS NULL THEN 1 ELSE 0 END AS bit) AS isFree
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
LEFT JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT p.fecha_verificacion
             FROM dbo.pago_en_linea AS p
             WHERE p.id_linea_captura = l.id_linea_captura AND l.estado = 'paid') AS pg;
GO

-- ============================================================ xd
-- Pago simulado xd
-- ============================================================ xd

-- Pago interno con referencia de tiempo y resultados forzables para las pruebas; no se concede a la aplicacion xd
-- Orden de candados: agenda_citas y luego cita_<id>, como las demas escrituras de cita; el reloj se lee despues de los candados xd
-- Todo resultado de negocio sale como una fila (outcome: matched, declined, duplicate, late, unmatched, untrusted); solo los datos no validos, la
-- autorizacion, la cita y la clave reutilizada son errores, y salen antes de cualquier escritura. unmatched y untrusted solo se alcanzan con
-- los parametros reportados, que el envoltorio nunca envia xd
-- Devuelve exactamente un conjunto de resultados y no usa INSERT ... EXEC por dentro (error 3915) xd
CREATE OR ALTER PROCEDURE dbo.usp_pagar_cita_simulado_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int,
    @clave_idempotencia uniqueidentifier,
    @resultado_simulado varchar(10) = 'approved',
    @fecha_referencia datetime2(3) = NULL,
    @codigo_reportado char(20) = NULL,
    @monto_reportado decimal(12,2) = NULL,
    @moneda_reportada char(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3);
    DECLARE @id_cita int, @estado tinyint, @inicio datetime2(3), @limite datetime2(3), @politica smallint, @precio decimal(12,2), @id_esp smallint;
    DECLARE @nacimiento date, @cta_paciente int, @es_menor bit;
    DECLARE @id_linea int, @codigo char(20), @monto decimal(12,2), @moneda char(3), @estado_linea varchar(12);
    DECLARE @clave varchar(100), @txn varchar(60), @carga nvarchar(max), @guid varchar(36);
    DECLARE @id_evento bigint, @ev_resultado varchar(12), @ev_codigo char(20), @ev_monto decimal(12,2), @ev_moneda char(3);
    DECLARE @cod_ev char(20), @monto_ev decimal(12,2), @moneda_ev char(3), @codigo_ajeno bit, @otra_linea int;
    DECLARE @id_pago int, @id_reembolso int, @replayed bit = 0;
    DECLARE @r_estado nvarchar(100), @r_pago varchar(12), @r_pagado datetime2(3), @carga_ev nvarchar(max);
    -- Siempre abre su propia transaccion (anidada si quien llama ya tenia una) y solo deshace si es suya, igual que usp_cancelar_cita_con_referencia xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        BEGIN TRANSACTION;

        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        IF @folio IS NULL OR @id_paciente IS NULL OR @id_cuenta_actor IS NULL OR @clave_idempotencia IS NULL
           OR @resultado_simulado IS NULL OR @resultado_simulado NOT IN ('approved', 'declined')
            THROW 51009, N'Faltan datos obligatorios o no son válidos para pagar la cita.', 1;
        -- La cuenta se revisa contra el paciente antes de buscar el folio, para no revelar los folios de un paciente ajeno xd
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
            THROW 51082, N'No tiene acceso a este paciente.', 1;
        -- Una cita ajena o inexistente da el mismo error xd
        SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio AND c.id_paciente = @id_paciente;
        IF @id_cita IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Regla de edad del pagador (PROVISIONAL, PD-4): fuera de la cuenta propia, solo el tutor de un menor paga xd
        SELECT @nacimiento = p.fecha_nacimiento, @cta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        SET @es_menor = CASE WHEN dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18 THEN 1 ELSE 0 END;
        IF @es_menor = 0 AND @id_cuenta_actor <> ISNULL(@cta_paciente, 0)
            THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;

        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @limite = c.fecha_limite_pago, @politica = c.id_politica_cancelacion,
               @precio = c.precio, @id_esp = c.id_especialidad
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @id_linea = l.id_linea_captura, @codigo = l.codigo_referencia, @monto = l.monto, @moneda = l.moneda
        FROM dbo.linea_captura AS l WHERE l.id_cita = @id_cita;
        -- Una cita gratuita (seguimiento o reposicion, D-80) no tiene linea de captura xd
        IF @id_linea IS NULL THROW 51111, N'Esta cita no tiene pago pendiente.', 1;

        -- Llave del evento: lleva el codigo de la linea de ESTA cita, asi una llave que manda el cliente nunca devuelve el resultado de otra cita xd
        SET @guid = LOWER(CONVERT(char(36), @clave_idempotencia));
        SET @clave = 'SIM-EVT-' + RTRIM(@codigo) + '-' + @guid;
        SET @cod_ev = ISNULL(@codigo_reportado, @codigo);
        SET @monto_ev = ISNULL(@monto_reportado, @monto);
        SET @moneda_ev = ISNULL(@moneda_reportada, @moneda);

        SELECT @id_evento = e.id_evento_proveedor_pago, @ev_resultado = e.resultado_coincidencia, @ev_codigo = e.codigo_referencia,
               @ev_monto = e.monto, @ev_moneda = e.moneda, @carga_ev = e.carga_cruda
        FROM dbo.evento_proveedor_pago AS e WHERE e.clave_deduplicacion = @clave;

        IF @id_evento IS NOT NULL
        BEGIN
            -- Reproduccion: la misma llave con el mismo contenido devuelve el resultado guardado sin escribir; con otro contenido es un error (RF-07) xd
            IF (CASE WHEN @resultado_simulado = 'declined' THEN 1 ELSE 0 END) <> (CASE WHEN @ev_resultado = 'declined' THEN 1 ELSE 0 END)
               OR @cod_ev <> ISNULL(@ev_codigo, '') OR @monto_ev <> ISNULL(@ev_monto, -1) OR @moneda_ev <> ISNULL(@ev_moneda, '')
                THROW 51110, N'Esta solicitud de pago ya se usó con otros datos.', 1;
            SET @replayed = 1;
            -- El resultado de un intento es estable (SPEC-012/CA-04): se lee de la instantanea guardada con el evento, nunca del estado actual de la cita xd
            SET @r_estado = JSON_VALUE(@carga_ev, '$.respuesta.estadoCita');
            SET @r_pago = JSON_VALUE(@carga_ev, '$.respuesta.estadoPago');
            SET @r_pagado = TRY_CONVERT(datetime2(3), JSON_VALUE(@carga_ev, '$.respuesta.pagadoEn'), 126);
        END
        ELSE
        BEGIN
            -- Vencimiento perezoso (D-89): la cita del paciente con el plazo vencido pasa a 3 antes de decidir xd
            EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_paciente = @id_paciente;
            SELECT @estado = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
            SELECT @estado_linea = l.estado FROM dbo.linea_captura AS l WHERE l.id_linea_captura = @id_linea;

            SET @codigo_ajeno = CASE WHEN @codigo_reportado IS NOT NULL AND @codigo_reportado <> @codigo THEN 1 ELSE 0 END;
            IF @codigo_ajeno = 1
                SELECT @otra_linea = l.id_linea_captura FROM dbo.linea_captura AS l WHERE l.codigo_referencia = @codigo_reportado;

            -- Clasificacion: gana la primera que aplica xd
            SET @ev_resultado = CASE
                WHEN @resultado_simulado = 'declined' THEN 'declined'
                WHEN @codigo_ajeno = 1 AND @otra_linea IS NULL THEN 'unmatched'
                WHEN @codigo_ajeno = 1 THEN 'untrusted'
                WHEN @monto_ev <> @monto OR @moneda_ev <> @moneda THEN 'untrusted'
                WHEN EXISTS (SELECT 1 FROM dbo.pago_en_linea AS p WHERE p.id_linea_captura = @id_linea) THEN 'duplicate'
                WHEN @estado_linea = 'issued' AND @estado = 1 AND @ref <= @limite THEN 'matched'
                ELSE 'late' END;

            -- Instantanea de la respuesta de ESTE intento (estado de la cita y del pago, y hora del pago, tal como quedan al terminar); el evento es de solo
            -- insercion, por eso se calcula antes de insertarlo. Una transicion posterior de la cita (por ejemplo su cancelacion) no la cambia xd
            SELECT @r_estado = CASE WHEN @ev_resultado = 'matched' THEN (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 2) ELSE ec.nombre END,
                   @r_pago = CAST(CASE WHEN @ev_resultado = 'matched' THEN 'paid' WHEN l.estado = 'issued' AND ef.id_estado = 3 THEN 'expired' ELSE l.estado END AS varchar(12)),
                   @r_pagado = CASE WHEN @ev_resultado = 'matched' THEN @ref ELSE pg.fecha_verificacion END
            FROM dbo.cita AS c
            CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
            JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
            JOIN dbo.linea_captura AS l ON l.id_linea_captura = @id_linea
            OUTER APPLY (SELECT p.fecha_verificacion FROM dbo.pago_en_linea AS p WHERE p.id_linea_captura = l.id_linea_captura AND l.estado = 'paid') AS pg
            WHERE c.id_cita = @id_cita;

            -- Transaccion simulada: unica por linea y llave, exactamente 60 caracteres xd
            SET @txn = 'SIMTXN-' + RTRIM(@codigo) + '-' + REPLACE(@guid, '-', '');
            -- Carga cruda del simulador, armada aqui y nunca devuelta al paciente xd
            SET @carga = N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(@cod_ev) + N'","monto":' + CAST(@monto_ev AS nvarchar(20))
                       + N',"estatus":"' + CASE WHEN @ev_resultado = 'declined' THEN N'rechazado' ELSE N'aprobado' END
                       + N'","respuesta":{"estadoCita":"' + STRING_ESCAPE(@r_estado, 'json') + N'","estadoPago":"' + @r_pago + N'","pagadoEn":'
                       + ISNULL(N'"' + CONVERT(nvarchar(30), @r_pagado, 126) + N'"', N'null') + N'}}';

            -- fecha_recepcion se escribe siempre: su valor por defecto es el reloj real y rompe la restriccion de verificacion posterior con fechas fijas xd
            INSERT INTO dbo.evento_proveedor_pago
                (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
                 fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
            VALUES
                (CASE WHEN @codigo_ajeno = 1 THEN NULL ELSE @id_linea END, @clave,
                 CASE WHEN @ev_resultado IN ('matched', 'late') THEN @txn END, @cod_ev, @monto_ev, @moneda_ev,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'unmatched') THEN @ref END,
                 @ref,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate') THEN @ref END,
                 @carga, @ev_resultado,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'declined') THEN 'system' END,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'declined') THEN @ref END,
                 CASE @ev_resultado WHEN 'matched' THEN 'applied' WHEN 'late' THEN 'refund_requested' WHEN 'duplicate' THEN 'discarded' WHEN 'declined' THEN 'discarded' END);
            SET @id_evento = SCOPE_IDENTITY();

            IF @ev_resultado = 'matched'
            BEGIN
                INSERT INTO dbo.pago_en_linea
                    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (@id_linea, @id_evento, @txn, @monto, @moneda, @ref, @ref, @ref);
                UPDATE dbo.linea_captura SET estado = 'paid', referencia_proveedor = 'SIM-' + RIGHT(@codigo, 8) WHERE id_linea_captura = @id_linea;
                UPDATE dbo.cita SET id_estado_cita = 2 WHERE id_cita = @id_cita;
                -- La bitacora lleva el actor del sistema: la etiqueta "Verificacion del pago en linea" sale de la vista (RN-17) xd
                INSERT INTO dbo.bitacora_estado_cita
                    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                     id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
                VALUES (@id_cita, @folio, @ref, 1, 2, @inicio, @id_esp, @precio, @politica, 0, 'system', NULL, N'Verificación del pago en línea');
            END
            ELSE IF @ev_resultado = 'late'
            BEGIN
                -- D-24: el pago verificado despues del plazo no reactiva la cita; se registra sobre la linea vencida o cancelada y se devuelve el 100 %
                -- por el flujo de reembolso en linea. Sin cambio de estado de la cita ni de la linea (la transicion 3 a 2 esta prohibida, RN-06) xd
                INSERT INTO dbo.pago_en_linea
                    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (@id_linea, @id_evento, @txn, @monto, @moneda, @ref, @ref, @ref);
                SET @id_pago = SCOPE_IDENTITY();
                EXEC dbo.usp_crear_reembolso
                    @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = 100.00, @origen = 'unapplied_payment',
                    @id_caso = NULL, @tipo_creador = 'system', @id_cuenta_creador = NULL, @ref = @ref, @id_reembolso = @id_reembolso OUTPUT;
            END;
        END;

        -- Resultado: sale de la instantanea del intento (la de ahora o la guardada), no del estado actual de la cita; el reembolso es solo el que este
        -- intento creo (un pago tardio), nunca el de una cancelacion posterior xd
        SELECT c.folio AS folio,
               @ev_resultado AS outcome,
               @r_estado AS appointmentStatus,
               CAST(@r_pago AS varchar(12)) AS paymentState,
               l.monto AS amount,
               @r_pagado AS paidAt,
               pe.id_transaccion_proveedor AS transactionId,
               rf.monto AS refundAmount,
               CAST(CASE WHEN rf.monto IS NOT NULL THEN 'processing' END AS varchar(12)) AS refundState,
               @replayed AS replayed
        FROM dbo.cita AS c
        JOIN dbo.linea_captura AS l ON l.id_linea_captura = @id_linea
        OUTER APPLY (SELECT p.id_transaccion_proveedor FROM dbo.pago_en_linea AS p WHERE p.id_evento_proveedor_pago = @id_evento) AS pe
        OUTER APPLY (SELECT r.monto FROM dbo.solicitud_reembolso AS r JOIN dbo.pago_en_linea AS p ON p.id_pago_en_linea = r.id_pago_en_linea
                     WHERE p.id_evento_proveedor_pago = @id_evento AND @ev_resultado = 'late' AND r.origen = 'unapplied_payment') AS rf
        WHERE c.id_cita = @id_cita;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        -- No se traducen 2601 ni 2627: con todo serializado bajo agenda_citas una llave repetida aqui es un error de programacion xd
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada del paciente o del tutor: la cuenta es la de la sesion (obligatoria, nunca se deduce del paciente) y el resultado siempre es
-- aprobado. Es el unico objeto que cambia cuando el dueno decida como se dispara un rechazo de demostracion (PAC-14, PD-2) xd
CREATE OR ALTER PROCEDURE dbo.usp_pagar_cita_simulado
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int,
    @clave_idempotencia uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL OR @id_cuenta_actor IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    EXEC dbo.usp_pagar_cita_simulado_con_referencia
        @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor,
        @clave_idempotencia = @clave_idempotencia, @resultado_simulado = 'approved', @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Lecturas del paciente xd
-- ============================================================ xd

-- Estado de pago de una cita del paciente o de un menor con vinculo activo; lee la vista (que no se concede) despues de revisar la cuenta (51082).
-- Sin transaccion ni candados: calcula el estado efectivo sin escribir, como las demas lecturas de citas xd
CREATE OR ALTER PROCEDURE dbo.usp_detalle_pago_cita
    @id_cuenta_actor int,
    @id_paciente int,
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @folio IS NULL THROW 51009, N'Faltan la cuenta, el paciente o el folio.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.vw_estado_pago_cita AS v WHERE v.id_paciente = @id_paciente AND v.folio = @folio)
        THROW 51019, N'La cita no existe para este paciente.', 1;
    SELECT v.folio, v.appointmentStatus, v.paymentState, v.paymentReference, v.paymentDeadline, v.amount, v.currency, v.paidAt, v.receiptAvailable, v.isFree
    FROM dbo.vw_estado_pago_cita AS v
    WHERE v.id_paciente = @id_paciente AND v.folio = @folio;
END;
GO

-- Datos del comprobante de una cita pagada, sin el PDF (la biblioteca PDF y su ruta esperan al dueno, PD-7) y sin datos clinicos ni la carga cruda.
-- La cuenta se revisa con la misma funcion que el detalle, sin limite de edad: el tutor ve y descarga lo mismo (D-67, D-52). Solo una linea paid
-- tiene comprobante (51112); si una cita pagada y luego cancelada lo muestra es parte de PD-6 xd
CREATE OR ALTER PROCEDURE dbo.usp_datos_comprobante_cita
    @id_cuenta_actor int,
    @id_paciente int,
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_cita int, @estado_linea varchar(12);
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @folio IS NULL THROW 51009, N'Faltan la cuenta, el paciente o el folio.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio AND c.id_paciente = @id_paciente;
    IF @id_cita IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;
    SELECT @estado_linea = l.estado FROM dbo.linea_captura AS l WHERE l.id_cita = @id_cita;
    IF ISNULL(@estado_linea, '') <> 'paid' THROW 51112, N'El comprobante está disponible cuando la cita está pagada.', 1;
    SELECT c.folio AS folio,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
           esp.nombre AS specialty,
           dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
           c.fecha_inicio AS startAt,
           c.fecha_fin AS endAt,
           N'Consultorio ' + co.codigo AS room,
           ec.nombre AS appointmentStatus,
           l.monto AS amount,
           l.moneda AS currency,
           pg.fecha_verificacion AS paidAt,
           pg.id_transaccion_proveedor AS transactionId,
           l.codigo_referencia AS paymentReference,
           pc.nombre AS policyName,
           pc.horas_min_reembolso_total AS fullRefundHours,
           pc.horas_min_reembolso_parcial AS partialRefundHours,
           pc.porcentaje_reembolso_total AS fullRefundPercent,
           pc.porcentaje_reembolso_parcial AS partialRefundPercent,
           pc.porcentaje_reembolso_tardio AS lateRefundPercent
    FROM dbo.cita AS c
    JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
    -- Estado efectivo en toda lectura (D-91): pasado inicio + 15 minutos sin llegada ni receta ya es 7, aunque el barrido no lo haya guardado xd
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.politica_cancelacion AS pc ON pc.id_politica_cancelacion = c.id_politica_cancelacion
    JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita
    JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = l.id_linea_captura
    WHERE c.id_cita = @id_cita;
END;
GO

-- ============================================================ xd
-- Permisos de la aplicacion para este modulo (al final, porque 006 corre antes). Nunca se conceden la vista, la funcion, el procedimiento con
-- referencia de tiempo, usp_crear_reembolso ni usp_vencer_citas, ni ningun permiso sobre tablas (D-51) xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_pagar_cita_simulado TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_detalle_pago_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_datos_comprobante_cita TO rol_portal_paciente;
GO
