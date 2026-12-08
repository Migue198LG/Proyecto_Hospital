/*
  041_reembolso_caso_pago_publico_alergias.sql xd
  Tres funciones que la aplicacion mostraba como "todavia no disponible". No cambia tablas ni columnas; no redefine ningun objeto existente xd
  1) usp_elegir_reembolso_caso (D-79): el paciente, o el tutor activo de un menor, elige «Solicitar reembolso» en un caso de consulta incompleta que espera
     su eleccion. En una transaccion con el candado agenda_citas: el caso se cierra con la eleccion 'refund' y usp_crear_reembolso (009, el unico lugar que
     inserta reembolsos) crea el reembolso del 100 % del pago verificado, en proceso, sin validacion del administrador. El reembolso no tiene plazo (D-80)
  2) usp_consultar_linea_captura_publica y usp_pagar_linea_captura_publica (D-139): la pagina publica «Pagar con linea de captura», sin sesion, para la cita
     que recepcion agendo a un paciente sin cuenta (D-124). Piden el folio y la referencia de pago juntos; si no coinciden, o el paciente tiene cuenta (paga
     desde su portal), el error es el mismo, para no revelar nada. Solo devuelven monto, moneda, plazo y estados: nunca datos personales ni clinicos (D-04).
     El pago repite las reglas de usp_pagar_cita_simulado_con_referencia (014): evento con llave de idempotencia, pago aplicado si la linea sigue emitida y
     en plazo, pago tardio con reembolso del 100 % si no (D-24), duplicado descartado; la bitacora lleva el actor del sistema (RN-17) xd
  3) usp_registrar_alergia_consulta (MED-04): durante una consulta en curso, su medico registra una alergia del paciente con origen 'clinician'. Se escribe
     al momento, como dato del expediente; no se corrige despues (D-120), igual que las alergias que el paciente reporta (D-46, D-61) xd
  Errores: 51282 el caso no espera eleccion; 51283 el caso no tiene pago que reembolsar; 51284 folio y referencia no coinciden con una cita pagable en la pagina
  publica; 51285 la alergia ya esta registrada y activa. Se reusan 51009, 51010, 51019, 51021, 51022, 51143, 51214 y 51281 xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- 1) Reembolso del caso de consulta incompleta (D-79) xd
-- ============================================================ xd
CREATE OR ALTER PROCEDURE dbo.usp_elegir_reembolso_caso
    @id_cuenta_actor int,
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3), @id_cita int, @id_caso int, @estado_caso varchar(20), @id_pago int, @id_reembolso int, @cerro bit;
    IF @id_cuenta_actor IS NULL OR @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta, el folio o el paciente.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = SYSUTCDATETIME();

        -- Quien elige: la cuenta propia del paciente o la del tutor activo de un menor (la misma regla de la cancelacion, 009); otra cuenta da 51021 xd
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_cancelacion_paciente(@id_paciente, @ref) AS f WHERE f.id_cuenta_usuario = @id_cuenta_actor)
            THROW 51021, N'Su cuenta no puede elegir por este paciente.', 1;
        -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
        SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio AND c.id_paciente = @id_paciente;
        IF @id_cita IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;
        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- Una consulta en curso pasada de 24 h abre su caso bajo demanda, igual que en el agendado gratuito (029) xd
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        SELECT TOP (1) @id_caso = k.id_caso_seguimiento_consulta, @estado_caso = k.estado_caso
        FROM dbo.caso_seguimiento_consulta AS k WHERE k.id_cita = @id_cita ORDER BY k.id_caso_seguimiento_consulta DESC;
        IF @id_caso IS NULL OR @estado_caso <> 'awaiting_choice'
            THROW 51282, N'Esta cita no tiene un caso de consulta incompleta que espere su elección.', 1;
        SELECT @id_pago = pg.id_pago_en_linea
        FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
        WHERE lc.id_cita = @id_cita;
        IF @id_pago IS NULL THROW 51283, N'Esta consulta no tiene un pago en línea que reembolsar.', 1;

        UPDATE dbo.caso_seguimiento_consulta
        SET eleccion_paciente = 'refund', fecha_eleccion_paciente = @ref, id_cuenta_eleccion_paciente = @id_cuenta_actor, estado_caso = 'closed'
        WHERE id_caso_seguimiento_consulta = @id_caso;
        EXEC dbo.usp_crear_reembolso
            @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = 100.00, @origen = 'incomplete_consultation',
            @id_caso = @id_caso, @tipo_creador = 'account', @id_cuenta_creador = @id_cuenta_actor, @ref = @ref, @id_reembolso = @id_reembolso OUTPUT;

        SELECT @folio AS folio, r.monto AS refundAmount, r.estado AS refundState, @ref AS chosenAt
        FROM dbo.solicitud_reembolso AS r WHERE r.id_solicitud_reembolso = @id_reembolso;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ============================================================ xd
-- 2) Pagina publica de la linea de captura (D-139) xd
-- ============================================================ xd

-- La cita pagable desde la pagina publica: folio y referencia de su linea juntos, de un paciente sin cuenta; NULL si no hay xd
CREATE OR ALTER FUNCTION dbo.fn_cita_linea_publica (@folio varchar(20), @referencia char(20))
RETURNS TABLE
AS
RETURN
SELECT c.id_cita, c.id_paciente, lc.id_linea_captura
FROM dbo.cita AS c
JOIN dbo.linea_captura AS lc ON lc.id_cita = c.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE c.folio = @folio AND lc.codigo_referencia = @referencia AND p.id_cuenta_usuario IS NULL;
GO

CREATE OR ALTER PROCEDURE dbo.usp_consultar_linea_captura_publica
    @folio varchar(20),
    @referencia char(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF @folio IS NULL OR @referencia IS NULL THROW 51009, N'Faltan el folio o la referencia de pago.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cita_linea_publica(@folio, @referencia))
        THROW 51284, N'El folio y la referencia de pago no coinciden con una cita que se pague en esta página.', 1;
    -- Solo lo que la pagina puede mostrar (D-04): ni nombre, ni medico, ni especialidad, ni datos clinicos xd
    SELECT v.folio, v.appointmentStatus, v.paymentState, v.paymentDeadline, v.amount, v.currency, v.paidAt
    FROM dbo.vw_estado_pago_cita AS v
    WHERE v.folio = @folio;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_pagar_linea_captura_publica
    @folio varchar(20),
    @referencia char(20),
    @clave_idempotencia uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3), @id_cita int, @id_paciente int, @id_linea int;
    DECLARE @estado tinyint, @inicio datetime2(3), @limite datetime2(3), @politica smallint, @precio decimal(12,2), @id_esp smallint;
    DECLARE @codigo char(20), @monto decimal(12,2), @moneda char(3), @estado_linea varchar(12);
    DECLARE @clave varchar(100), @txn varchar(60), @guid varchar(36), @carga nvarchar(max), @carga_ev nvarchar(max);
    DECLARE @id_evento bigint, @resultado varchar(12), @id_pago int, @id_reembolso int, @replayed bit = 0;
    DECLARE @r_estado nvarchar(100), @r_pago varchar(12), @r_pagado datetime2(3);
    IF @folio IS NULL OR @referencia IS NULL OR @clave_idempotencia IS NULL THROW 51009, N'Faltan el folio, la referencia o la clave del intento.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SELECT @id_cita = f.id_cita, @id_paciente = f.id_paciente, @id_linea = f.id_linea_captura FROM dbo.fn_cita_linea_publica(@folio, @referencia) AS f;
        IF @id_cita IS NULL THROW 51284, N'El folio y la referencia de pago no coinciden con una cita que se pague en esta página.', 1;
        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = SYSUTCDATETIME();

        SELECT @codigo = l.codigo_referencia, @monto = l.monto, @moneda = l.moneda FROM dbo.linea_captura AS l WHERE l.id_linea_captura = @id_linea;
        SET @guid = LOWER(CONVERT(char(36), @clave_idempotencia));
        SET @clave = 'SIM-EVT-' + RTRIM(@codigo) + '-' + @guid;
        SELECT @id_evento = e.id_evento_proveedor_pago, @resultado = e.resultado_coincidencia, @carga_ev = e.carga_cruda
        FROM dbo.evento_proveedor_pago AS e WHERE e.clave_deduplicacion = @clave;

        IF @id_evento IS NOT NULL
        BEGIN
            -- Reproduccion (D-50): la misma llave devuelve el resultado guardado de ese intento, sin escribir xd
            SET @replayed = 1;
            SET @r_estado = JSON_VALUE(@carga_ev, '$.respuesta.estadoCita');
            SET @r_pago = JSON_VALUE(@carga_ev, '$.respuesta.estadoPago');
            SET @r_pagado = TRY_CONVERT(datetime2(3), JSON_VALUE(@carga_ev, '$.respuesta.pagadoEn'), 126);
        END
        ELSE
        BEGIN
            -- Vencimiento perezoso (D-89) antes de decidir xd
            EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_paciente = @id_paciente;
            SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @limite = c.fecha_limite_pago, @politica = c.id_politica_cancelacion,
                   @precio = c.precio, @id_esp = c.id_especialidad
            FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
            SELECT @estado_linea = l.estado FROM dbo.linea_captura AS l WHERE l.id_linea_captura = @id_linea;
            SET @resultado = CASE
                WHEN EXISTS (SELECT 1 FROM dbo.pago_en_linea AS p WHERE p.id_linea_captura = @id_linea) THEN 'duplicate'
                WHEN @estado_linea = 'issued' AND @estado = 1 AND @ref <= @limite THEN 'matched'
                ELSE 'late' END;
            SELECT @r_estado = CASE WHEN @resultado = 'matched' THEN (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 2) ELSE ec.nombre END,
                   @r_pago = CAST(CASE WHEN @resultado = 'matched' THEN 'paid' WHEN l.estado = 'issued' AND ef.id_estado = 3 THEN 'expired' ELSE l.estado END AS varchar(12)),
                   @r_pagado = CASE WHEN @resultado = 'matched' THEN @ref ELSE pg.fecha_verificacion END
            FROM dbo.cita AS c
            CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
            JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
            JOIN dbo.linea_captura AS l ON l.id_linea_captura = @id_linea
            OUTER APPLY (SELECT p.fecha_verificacion FROM dbo.pago_en_linea AS p WHERE p.id_linea_captura = l.id_linea_captura AND l.estado = 'paid') AS pg
            WHERE c.id_cita = @id_cita;

            SET @txn = 'SIMTXN-' + RTRIM(@codigo) + '-' + REPLACE(@guid, '-', '');
            SET @carga = N'{"simulador":"pago-en-linea","origen":"pagina-publica","referencia":"' + RTRIM(@codigo) + N'","monto":' + CAST(@monto AS nvarchar(20))
                       + N',"estatus":"aprobado","respuesta":{"estadoCita":"' + STRING_ESCAPE(@r_estado, 'json') + N'","estadoPago":"' + @r_pago + N'","pagadoEn":'
                       + ISNULL(N'"' + CONVERT(nvarchar(30), @r_pagado, 126) + N'"', N'null') + N'}}';
            INSERT INTO dbo.evento_proveedor_pago
                (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
                 fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
            VALUES (@id_linea, @clave, CASE WHEN @resultado IN ('matched', 'late') THEN @txn END, @codigo, @monto, @moneda, @ref, @ref, @ref, @carga, @resultado,
                    'system', @ref, CASE @resultado WHEN 'matched' THEN 'applied' WHEN 'late' THEN 'refund_requested' ELSE 'discarded' END);
            SET @id_evento = SCOPE_IDENTITY();

            IF @resultado = 'matched'
            BEGIN
                INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (@id_linea, @id_evento, @txn, @monto, @moneda, @ref, @ref, @ref);
                UPDATE dbo.linea_captura SET estado = 'paid', referencia_proveedor = 'SIM-' + RIGHT(@codigo, 8) WHERE id_linea_captura = @id_linea;
                UPDATE dbo.cita SET id_estado_cita = 2 WHERE id_cita = @id_cita;
                INSERT INTO dbo.bitacora_estado_cita
                    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                     id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
                VALUES (@id_cita, @folio, @ref, 1, 2, @inicio, @id_esp, @precio, @politica, 0, 'system', NULL, N'Verificación del pago en línea (página pública)');
            END
            ELSE IF @resultado = 'late'
            BEGIN
                -- D-24: un pago despues del plazo no reactiva la cita; se devuelve el 100 % por el flujo de reembolso en linea xd
                INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (@id_linea, @id_evento, @txn, @monto, @moneda, @ref, @ref, @ref);
                SET @id_pago = SCOPE_IDENTITY();
                EXEC dbo.usp_crear_reembolso
                    @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = 100.00, @origen = 'unapplied_payment',
                    @id_caso = NULL, @tipo_creador = 'system', @id_cuenta_creador = NULL, @ref = @ref, @id_reembolso = @id_reembolso OUTPUT;
            END;
        END;

        SELECT @folio AS folio, @resultado AS outcome, @r_estado AS appointmentStatus, CAST(@r_pago AS varchar(12)) AS paymentState, l.monto AS amount,
               l.moneda AS currency, @r_pagado AS paidAt, pe.id_transaccion_proveedor AS transactionId, rf.monto AS refundAmount, @replayed AS replayed
        FROM dbo.linea_captura AS l
        OUTER APPLY (SELECT p.id_transaccion_proveedor FROM dbo.pago_en_linea AS p WHERE p.id_evento_proveedor_pago = @id_evento) AS pe
        OUTER APPLY (SELECT r.monto FROM dbo.solicitud_reembolso AS r JOIN dbo.pago_en_linea AS p ON p.id_pago_en_linea = r.id_pago_en_linea
                     WHERE p.id_evento_proveedor_pago = @id_evento AND @resultado = 'late' AND r.origen = 'unapplied_payment') AS rf
        WHERE l.id_linea_captura = @id_linea;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ============================================================ xd
-- 3) Alergia registrada por el medico en la consulta en curso (MED-04) xd
-- ============================================================ xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_alergia_consulta
    @identificador_doctor varchar(20),
    @folio_cita varchar(20),
    @descripcion nvarchar(200)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @doctor int, @id_cita int, @id_paciente int, @id_expediente int, @rc int, @recurso nvarchar(255), @linea smallint, @id int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    SET @descripcion = LTRIM(RTRIM(@descripcion));
    IF @folio_cita IS NULL OR @descripcion IS NULL OR LEN(@descripcion) < 2 OR LEN(@descripcion) > 200
        THROW 51009, N'Escriba la alergia (de 2 a 200 caracteres).', 1;
    SELECT @id_cita = c.id_cita, @id_paciente = c.id_paciente FROM dbo.cita AS c WHERE c.folio = @folio_cita AND c.id_doctor = @doctor;
    IF @id_cita IS NULL THROW 51281, N'La cita no existe para este médico.', 1;
    -- Solo mientras la consulta de esta cita esta en curso y su ventana de 24 h sigue abierta xd
    IF NOT EXISTS (SELECT 1 FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
                   WHERE r.id_cita = @id_cita AND r.estado = 'in_progress' AND r.id_doctor = @doctor
                     AND dbo.fn_ventana_clinica_abierta(c.fecha_inicio, SYSUTCDATETIME()) = 1)
        THROW 51143, N'La consulta ya no está en curso.', 1;
    SELECT @id_expediente = em.id_expediente_medico FROM dbo.expediente_medico AS em WHERE em.id_paciente = @id_paciente;
    IF @id_expediente IS NULL THROW 51143, N'La consulta ya no está en curso.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SET @recurso = N'expediente_' + CAST(@id_expediente AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51214, N'Otra operación modificó el expediente al mismo tiempo; intente de nuevo.', 1;
        IF EXISTS (SELECT 1 FROM dbo.alergia_paciente AS a WHERE a.id_expediente_medico = @id_expediente AND a.activo = 1 AND a.descripcion = @descripcion)
            THROW 51285, N'Esa alergia ya está registrada en el expediente.', 1;
        SET @linea = ISNULL((SELECT MAX(a.numero_linea) FROM dbo.alergia_paciente AS a WHERE a.id_expediente_medico = @id_expediente), 0) + 1;
        INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_doctor_registra, id_cuenta_reporta, fecha_registro, activo)
        VALUES (@id_expediente, @linea, @descripcion, 'clinician', @doctor, NULL, SYSUTCDATETIME(), 1);
        SET @id = SCOPE_IDENTITY();
        SELECT a.id_alergia_paciente AS allergyId, a.descripcion AS description, a.fecha_registro AS recordedAt FROM dbo.alergia_paciente AS a WHERE a.id_alergia_paciente = @id;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

GRANT EXECUTE ON OBJECT::dbo.usp_elegir_reembolso_caso TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_consultar_linea_captura_publica TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_pagar_linea_captura_publica TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_alergia_consulta TO rol_portal_paciente;
GO

PRINT N'041_reembolso_caso_pago_publico_alergias: aplicada';
GO
