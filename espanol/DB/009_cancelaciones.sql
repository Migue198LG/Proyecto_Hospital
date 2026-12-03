/*
  009_cancelaciones.sql xd
  Cancelacion de citas por el paciente o por recepcion, bandas de reembolso, reembolsos y su seguimiento (SPEC-013, modulo b1) xd
  Se puede volver a correr: el ajuste de esquema es idempotente y todo lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos: 51017 la cita no se puede cancelar en su estado actual, 51018 la cita ya comenzo,
  51019 la cita no existe para este paciente, 51020 ya existe un reembolso para este pago,
  51021 no hay una cuenta autorizada para cancelar la cita de este paciente; 51009, 51010 y 51016 se reusan. 50002 es un error de uso interno del ayudante de reembolsos (no es de negocio) xd
  Reglas: D-04 (el reembolso de consultas es en linea), D-24 (redondeo con empates lejos de cero), D-38 (reembolso simulado),
  D-75/RN-07 (48 h o mas 100 %, 24 h o mas y menos de 48 h 50 %, menos de 24 h 0 %), D-78 (los servicios no se reembolsan),
  D-80 (una cita gratuita no da reembolso), D-82 (una cadena reembolsa el pago original una sola vez; la unicidad por pago es provisional, pregunta (4) de SPEC-013), D-87 (actores de la demostracion),
  D-89 (barridos desde un temporizador del servidor), PAC-15 (el reembolso nace en proceso), PAC-40 (al paciente no se le pide motivo) xd
  D-91 (inasistencia automatica): una cita pagada (estado 2) pasa al estado 7 cuando ya pasaron 15 minutos del inicio sin llegada y sin consulta iniciada (receta);
  el estado efectivo lo calculan fn_estado_efectivo_cita (lecturas) y usp_marcar_inasistencias (escrituras y barridos); no hay reembolso (D-43) xd
  Los procedimientos internos reciben la referencia de tiempo para poder probarlos con fechas fijas; no se conceden a la aplicacion xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Ajuste de esquema (idempotente) xd
-- ============================================================ xd

-- PAC-15: el valor inicial de un reembolso es "en proceso"; se busca el valor por defecto de la columna, no por su nombre xd
DECLARE @df sysname, @definicion nvarchar(max);
SELECT @df = dc.name, @definicion = dc.definition
FROM sys.default_constraints AS dc
JOIN sys.columns AS c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.solicitud_reembolso') AND c.name = N'estado';
IF @df IS NULL OR @definicion <> N'(''processing'')'
BEGIN
    IF @df IS NOT NULL
    BEGIN
        SET @definicion = N'ALTER TABLE dbo.solicitud_reembolso DROP CONSTRAINT ' + QUOTENAME(@df);
        EXEC (@definicion);
    END;
    EXEC (N'ALTER TABLE dbo.solicitud_reembolso ADD CONSTRAINT df_solicitud_reembolso_estado DEFAULT ''processing'' FOR estado');
END;
GO

-- Un pago verificado se reembolsa una sola vez: lectura provisional de la pregunta abierta (4) de SPEC-013 (D-82 solo cubre una cadena);
-- tambien impide una nueva fila tras un reembolso fallido. Si hay datos que lo impiden, se detiene sin borrar nada xd
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_solicitud_reembolso_pago' AND object_id = OBJECT_ID(N'dbo.solicitud_reembolso'))
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.solicitud_reembolso GROUP BY id_pago_en_linea HAVING COUNT(*) > 1)
        THROW 50003, N'Hay pagos con mas de un reembolso; revise los datos antes de crear uq_solicitud_reembolso_pago.', 1;
    CREATE UNIQUE NONCLUSTERED INDEX uq_solicitud_reembolso_pago ON dbo.solicitud_reembolso (id_pago_en_linea) WHERE id_pago_en_linea IS NOT NULL;
END;
GO

-- ============================================================ xd
-- Funciones xd
-- ============================================================ xd

-- Estado efectivo de una cita (D-24, D-89, D-91): el estado 1 con el plazo de pago vencido es 3, y el estado 2 con mas de 15 minutos
-- pasados del inicio, sin llegada y sin receta (consulta iniciada), es 7, aunque el barrido aun no lo haya escrito. El limite es estricto:
-- con la referencia exactamente en inicio + 15 minutos todavia se puede registrar la llegada (D-43) xd
CREATE OR ALTER FUNCTION dbo.fn_estado_efectivo_cita (@id_cita int, @id_estado tinyint, @limite_pago datetime2(3), @inicio datetime2(3), @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT CASE
           WHEN @id_estado = 1 AND @limite_pago < @referencia_utc THEN CAST(3 AS tinyint)
           WHEN @id_estado = 2 AND @referencia_utc > DATEADD(minute, 15, @inicio)
                AND NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita)
                AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = @id_cita)
               THEN CAST(7 AS tinyint)
           ELSE @id_estado
       END AS id_estado;
GO

-- Inasistencia automatica (D-91): pasa a estado 7 las citas en estado 2 con mas de 15 minutos desde el inicio, sin llegada y sin receta.
-- Solo cambia el estado y deja la bitacora de estados y el historial de consultas del sistema: no crea reembolsos ni toca pagos (D-43). @id_paciente nulo las revisa todas.
-- Interno; siempre abre su propia transaccion con el candado agenda_citas (como usp_ejecutar_barridos) xd
CREATE OR ALTER PROCEDURE dbo.usp_marcar_inasistencias
    @fecha_referencia datetime2(3) = NULL,
    @id_paciente int = NULL,
    @marcadas int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    -- Siempre abre su propia transaccion (el candado la exige, tambien bajo INSERT ... EXEC); solo deshace si es suya xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int, @ref datetime2(3);
    DECLARE @marcadas_t TABLE (
        id_cita int NOT NULL,
        folio varchar(20) NOT NULL,
        fecha_inicio datetime2(3) NOT NULL,
        id_especialidad smallint NOT NULL,
        precio decimal(12,2) NOT NULL,
        id_politica_cancelacion smallint NOT NULL,
        id_paciente int NOT NULL,
        id_doctor int NOT NULL,
        id_consultorio smallint NOT NULL
    );
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        UPDATE c
        SET c.id_estado_cita = 7
        OUTPUT inserted.id_cita, inserted.folio, inserted.fecha_inicio, inserted.id_especialidad, inserted.precio, inserted.id_politica_cancelacion,
               inserted.id_paciente, inserted.id_doctor, inserted.id_consultorio
        INTO @marcadas_t (id_cita, folio, fecha_inicio, id_especialidad, precio, id_politica_cancelacion, id_paciente, id_doctor, id_consultorio)
        FROM dbo.cita AS c
        WHERE c.id_estado_cita = 2
          AND DATEADD(minute, 15, c.fecha_inicio) < @ref
          AND NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
          AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita)
          AND (@id_paciente IS NULL OR c.id_paciente = @id_paciente);
        SET @marcadas = @@ROWCOUNT;

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        SELECT m.id_cita, m.folio, @ref, 2, 7, m.fecha_inicio,
               m.id_especialidad, m.precio, m.id_politica_cancelacion, 0, 'system', NULL,
               N'Inasistencia automática: pasaron 15 minutos del inicio sin llegada registrada (D-91).'
        FROM @marcadas_t AS m;

        -- Historial de consultas (RF-15; solo insercion): el desenlace no_show, con el actor sistema y el mismo instante, en la misma transaccion xd
        INSERT INTO dbo.bitacora_historial_consulta
            (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
             desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
        SELECT 'system', NULL, NULL, m.id_cita, m.folio, CAST(dbo.fn_hora_local(m.fecha_inicio) AS date), CAST(dbo.fn_hora_local(m.fecha_inicio) AS time(0)),
               m.id_paciente, NULL, m.id_doctor, 'no_show', m.id_especialidad, m.id_consultorio, @ref
        FROM @marcadas_t AS m;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Bandas de cancelacion de una cita: una fila por banda, con su porcentaje y sus instantes de corte en UTC xd
-- Sin reloj: la referencia es un parametro. La banda 1 aplica hasta hasta_utc inclusive (desde_utc nulo); la banda 2 despues
-- de desde_utc y hasta hasta_utc inclusive; la banda 3 despues de desde_utc y antes de hasta_utc (el inicio de la cita) xd
-- es_actual usa las mismas comparaciones en milisegundos que fn_porcentaje_reembolso; con la referencia en el inicio o despues no hay banda actual xd
CREATE OR ALTER FUNCTION dbo.fn_bandas_cancelacion (@fecha_inicio datetime2(3), @id_politica smallint, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT b.orden AS orden,
       b.porcentaje AS porcentaje,
       b.desde_utc AS desde_utc,
       b.hasta_utc AS hasta_utc,
       CAST(CASE WHEN @referencia_utc IS NULL OR m.ms <= 0 THEN 0
                 WHEN b.orden = 1 AND m.ms >= CAST(p.horas_min_reembolso_total AS bigint) * 3600000 THEN 1
                 WHEN b.orden = 2 AND m.ms < CAST(p.horas_min_reembolso_total AS bigint) * 3600000
                                  AND m.ms >= CAST(p.horas_min_reembolso_parcial AS bigint) * 3600000 THEN 1
                 WHEN b.orden = 3 AND m.ms < CAST(p.horas_min_reembolso_parcial AS bigint) * 3600000 THEN 1
                 ELSE 0 END AS bit) AS es_actual
FROM dbo.politica_cancelacion AS p
CROSS APPLY (SELECT DATEDIFF_BIG(millisecond, @referencia_utc, @fecha_inicio) AS ms) AS m
CROSS APPLY (VALUES
    (CAST(1 AS tinyint), p.porcentaje_reembolso_total, CAST(NULL AS datetime2(3)), DATEADD(hour, -CAST(p.horas_min_reembolso_total AS int), @fecha_inicio)),
    (CAST(2 AS tinyint), p.porcentaje_reembolso_parcial, DATEADD(hour, -CAST(p.horas_min_reembolso_total AS int), @fecha_inicio), DATEADD(hour, -CAST(p.horas_min_reembolso_parcial AS int), @fecha_inicio)),
    (CAST(3 AS tinyint), p.porcentaje_reembolso_tardio, DATEADD(hour, -CAST(p.horas_min_reembolso_parcial AS int), @fecha_inicio), @fecha_inicio)
) AS b(orden, porcentaje, desde_utc, hasta_utc)
WHERE p.id_politica_cancelacion = @id_politica;
GO

-- Monto del reembolso: pago por porcentaje, a dos decimales con empates lejos de cero (D-24) xd
-- ROUND sobre un decimal exacto redondea la mitad hacia afuera (425.125 da 425.13), no al par; no usa numeros de punto flotante xd
CREATE OR ALTER FUNCTION dbo.fn_monto_reembolso (@monto decimal(12,2), @porcentaje decimal(5,2))
RETURNS decimal(12,2)
WITH SCHEMABINDING
AS
BEGIN
    RETURN CAST(ROUND(@monto * @porcentaje / 100.0, 2) AS decimal(12,2));
END;
GO

-- ============================================================ xd
-- Ayudante interno de reembolsos (no se concede a la aplicacion) xd
-- ============================================================ xd

-- Unico lugar que inserta un reembolso; lo llaman la cancelacion del paciente, la del doctor, la consulta incompleta y el pago tardio xd
-- Debe llamarse dentro de una transaccion que ya tenga el candado agenda_citas; si no, es un error de programacion (50002) xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_reembolso
    @id_cita int,
    @id_pago_en_linea int,
    @porcentaje decimal(5,2),
    @origen varchar(28),
    @id_caso int,
    @tipo_creador varchar(10),
    @id_cuenta_creador int,
    @ref datetime2(3),
    @id_reembolso int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @monto_pago decimal(12,2);
    IF @@TRANCOUNT = 0 OR ISNULL(APPLOCK_MODE(N'public', N'agenda_citas', N'Transaction'), N'NoLock') <> N'Exclusive'
        THROW 50002, N'El reembolso debe crearse dentro de una transaccion que ya tenga el candado agenda_citas.', 1;
    IF @id_cita IS NULL OR @id_pago_en_linea IS NULL OR @porcentaje IS NULL OR @origen IS NULL OR @tipo_creador IS NULL OR @ref IS NULL
        THROW 51009, N'Faltan datos obligatorios para crear el reembolso.', 1;
    IF @porcentaje <= 0 OR @porcentaje > 100
        THROW 51009, N'El porcentaje del reembolso debe ser mayor que 0 y no pasar de 100.', 1;

    -- El pago debe ser el de la linea de captura de esa cita (los pagos de servicios no se reembolsan, D-78) xd
    SELECT @monto_pago = pg.monto
    FROM dbo.pago_en_linea AS pg
    JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura
    WHERE pg.id_pago_en_linea = @id_pago_en_linea AND lc.id_cita = @id_cita;
    IF @monto_pago IS NULL THROW 51009, N'El pago no corresponde a la cita.', 1;

    IF EXISTS (SELECT 1 FROM dbo.solicitud_reembolso AS r WHERE r.id_pago_en_linea = @id_pago_en_linea)
        THROW 51020, N'Ya existe un reembolso para este pago.', 1;

    BEGIN TRY
        INSERT INTO dbo.solicitud_reembolso
            (id_cita, id_caso_seguimiento_consulta, id_pago_en_linea, monto, origen, estado, fecha_solicitud, tipo_creador, id_cuenta_creacion)
        VALUES
            (@id_cita, @id_caso, @id_pago_en_linea, dbo.fn_monto_reembolso(@monto_pago, @porcentaje), @origen, 'processing', @ref, @tipo_creador, @id_cuenta_creador);
        SET @id_reembolso = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        -- Una llave duplicada solo puede venir de una carrera por el mismo pago xd
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51020, N'Ya existe un reembolso para este pago.', 1;
        THROW;
    END CATCH;
END;
GO

-- Cuenta que puede cancelar por el paciente sin ser recepcion: la propia si esta activa o, si es menor, la del tutor activo xd
-- La usan la vista previa y la cancelacion para que las dos coincidan; no devuelve filas si no hay una cuenta autorizada xd
CREATE OR ALTER FUNCTION dbo.fn_cuenta_cancelacion_paciente (@id_paciente int, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT TOP (1) q.id_cuenta_usuario AS id_cuenta_usuario
FROM (
    SELECT cu.id_cuenta_usuario AS id_cuenta_usuario, 1 AS orden
    FROM dbo.paciente AS p
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario AND cu.activo = 1
    WHERE p.id_paciente = @id_paciente
    UNION ALL
    SELECT cu.id_cuenta_usuario, 2
    FROM dbo.paciente AS p
    JOIN dbo.paciente_tutor AS pt ON pt.id_paciente = p.id_paciente AND pt.activo = 1
    JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = t.id_cuenta_usuario AND cu.activo = 1
    WHERE p.id_paciente = @id_paciente
      AND dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@referencia_utc) AS date)) < 18
) AS q
ORDER BY q.orden;
GO

-- ============================================================ xd
-- Vista previa de la cancelacion (sin escrituras) xd
-- ============================================================ xd

-- @conjunto: nulo devuelve los dos conjuntos de resultados; 1 solo el resumen y 2 solo las bandas (lo usan las pruebas) xd
-- Interno, con referencia de tiempo explicita; no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @fecha_referencia datetime2(3) = NULL,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    DECLARE @id_cita int, @id_pac_cita int, @estado_bd tinyint, @estado tinyint, @inicio datetime2(3), @politica smallint, @limite datetime2(3);
    DECLARE @pagado decimal(12,2) = 0, @cancelable bit, @motivo nvarchar(120), @porcentaje decimal(5,2);
    DECLARE @hay_pago bit = 0, @cuenta int;

    IF @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan datos obligatorios para la vista previa de la cancelación.', 1;
    SELECT @id_cita = c.id_cita, @id_pac_cita = c.id_paciente, @estado_bd = c.id_estado_cita, @inicio = c.fecha_inicio,
           @politica = c.id_politica_cancelacion, @limite = c.fecha_limite_pago
    FROM dbo.cita AS c WHERE c.folio = @folio;
    -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
    IF @id_cita IS NULL OR @id_pac_cita <> @id_paciente THROW 51019, N'La cita no existe para este paciente.', 1;

    -- Estado efectivo: una cita en estado 1 con el plazo vencido ya es de estado 3 (D-24, D-89), aunque el barrido aun no la haya vencido xd
    -- y, con D-91, una cita en estado 2 pasada de inicio + 15 minutos sin llegada ni receta ya es de estado 7 xd
    SELECT @estado = ef.id_estado FROM dbo.fn_estado_efectivo_cita(@id_cita, @estado_bd, @limite, @inicio, @ref) AS ef;
    SET @cancelable = CASE WHEN @estado IN (1, 2) AND @ref < @inicio THEN 1 ELSE 0 END;
    SET @motivo = CASE
        WHEN @cancelable = 1 THEN NULL
        WHEN @estado = 3 THEN N'La cita venció por falta de pago.'
        WHEN @estado = 4 THEN N'La cita ya fue cancelada.'
        WHEN @estado = 5 THEN N'La cita fue cancelada por el doctor.'
        WHEN @estado = 6 THEN N'La cita ya fue atendida.'
        WHEN @estado = 7 THEN N'La cita ya pasó y el paciente no acudió.'
        WHEN @estado = 8 THEN N'La atención de la cita quedó incompleta.'
        ELSE N'La cita ya comenzó' END;
    -- Sin una cuenta autorizada (propia o de tutor activo) la cancelacion fallaria, asi que no se ofrece xd
    IF @cancelable = 1
    BEGIN
        SELECT @cuenta = f.id_cuenta_usuario FROM dbo.fn_cuenta_cancelacion_paciente(@id_pac_cita, @ref) AS f;
        IF @cuenta IS NULL
            SELECT @cancelable = 0, @motivo = N'No hay una cuenta activa que pueda cancelar esta cita.';
    END;
    IF @estado = 2
        SELECT @pagado = pg.monto, @hay_pago = 1
        FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
        WHERE lc.id_cita = @id_cita;
    SET @porcentaje = dbo.fn_porcentaje_reembolso(@ref, @inicio, @politica);

    IF @conjunto IS NULL OR @conjunto = 1
        SELECT c.folio AS folio,
               ec.nombre AS status,
               @cancelable AS cancelable,
               @motivo AS reason,
               c.fecha_inicio AS startAt,
               @pagado AS paidAmount,
               @hay_pago AS refundable,
               -- Sin pago verificado (cita sin pagar o gratuita, D-80) no se reembolsa nada, aunque la banda sea de 100 % xd
               CASE WHEN @cancelable = 1 THEN CASE WHEN @hay_pago = 1 THEN @porcentaje ELSE CAST(0 AS decimal(5,2)) END END AS currentPercent,
               CASE WHEN @cancelable = 1 THEN dbo.fn_monto_reembolso(@pagado, CASE WHEN @hay_pago = 1 THEN @porcentaje ELSE CAST(0 AS decimal(5,2)) END) END AS estimatedRefund
        FROM dbo.cita AS c
        JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = @estado
        WHERE c.id_cita = @id_cita;

    -- Solo se listan las bandas cuando la cita se puede cancelar y hay un pago que reembolsar xd
    IF @conjunto IS NULL OR @conjunto = 2
        SELECT b.porcentaje AS [percent], b.desde_utc AS fromAt, b.hasta_utc AS toAt, b.es_actual AS isCurrent
        FROM dbo.fn_bandas_cancelacion(@inicio, @politica, @ref) AS b
        WHERE @cancelable = 1 AND @hay_pago = 1
        ORDER BY b.orden;
END;
GO

-- Punto de entrada de la aplicacion: el paciente sale de la solicitud hasta que exista el inicio de sesion (D-87; SPEC-009) xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = NULL, @conjunto = NULL;
END;
GO

-- ============================================================ xd
-- Cancelacion xd
-- ============================================================ xd

-- Interno, con referencia de tiempo explicita; no se concede a la aplicacion xd
-- @id_paciente nulo solo se admite con una recepcionista activa como actor (recepcion cancela a nombre del paciente);
-- @id_cuenta_actor nulo resuelve la cuenta propia del paciente o, si es menor, la de su tutor activo, como la reserva xd
CREATE OR ALTER PROCEDURE dbo.usp_cancelar_cita_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255);
    DECLARE @ref datetime2(3);
    DECLARE @id_cita int, @id_pac_cita int, @estado_previo tinyint, @estado tinyint, @inicio datetime2(3);
    DECLARE @politica smallint, @precio decimal(12,2), @id_esp smallint, @nacimiento date;
    DECLARE @cta_paciente int, @cta_tutor int, @es_menor bit, @cuenta int, @es_recepcion bit;
    DECLARE @id_pago int, @pagado decimal(12,2), @porcentaje decimal(5,2) = 0.00, @derecho decimal(12,2) = 0.00;
    DECLARE @motivo nvarchar(300), @tipo_actor varchar(12);
    -- Siempre abre su propia transaccion (anidada si quien llama ya tenia una): con INSERT ... EXEC el contador ya vale 1 sin ser una transaccion
    -- de usuario y el candado lo exige (sin ella da 3918). Solo deshace si la transaccion es suya; dentro de una ajena un error la deja sin poder
    -- confirmarse (XACT_ABORT ON) y quien llama la deshace, porque un ROLLBACK aqui dentro de INSERT ... EXEC daria 3915 xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego el de la cita xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- Parametro obligatorio; se revisa antes de armar el nombre del candado xd
        IF @folio IS NULL THROW 51009, N'Falta el folio de la cita.', 1;
        IF @id_paciente IS NULL AND @id_cuenta_actor IS NULL THROW 51009, N'Falta el paciente de la cita.', 1;

        SELECT @id_cita = c.id_cita, @id_pac_cita = c.id_paciente FROM dbo.cita AS c WHERE c.folio = @folio;
        -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
        IF @id_cita IS NULL OR (@id_paciente IS NOT NULL AND @id_pac_cita <> @id_paciente)
            THROW 51019, N'La cita no existe para este paciente.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Cuenta que cancela: recepcion (cualquier paciente), el propio paciente o el tutor activo de un menor xd
        SELECT @nacimiento = p.fecha_nacimiento, @cta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_pac_cita;
        SELECT @cta_tutor = t.id_cuenta_usuario
        FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
        WHERE pt.id_paciente = @id_pac_cita AND pt.activo = 1;
        SET @es_menor = CASE WHEN dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18 THEN 1 ELSE 0 END;
        IF @id_cuenta_actor IS NOT NULL
            SELECT @cuenta = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1
              AND (r.codigo = 'receptionist'
                   OR cu.id_cuenta_usuario = @cta_paciente
                   OR (cu.id_cuenta_usuario = @cta_tutor AND @es_menor = 1));
        ELSE
            SELECT @cuenta = f.id_cuenta_usuario FROM dbo.fn_cuenta_cancelacion_paciente(@id_pac_cita, @ref) AS f;
        IF @cuenta IS NULL THROW 51021, N'No hay una cuenta autorizada para cancelar la cita de este paciente.', 1;
        SELECT @es_recepcion = CASE WHEN r.codigo = 'receptionist' THEN 1 ELSE 0 END
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.id_cuenta_usuario = @cuenta;
        -- Sin paciente indicado solo cancela una recepcionista xd
        IF @id_paciente IS NULL AND @es_recepcion = 0 THROW 51009, N'Falta el paciente de la cita.', 1;
        -- Un seguimiento o una reposicion gratuitos los cancela el paciente en el portal; recepcion no pierde el beneficio por el (REC-33) xd
        IF @es_recepcion = 1 AND EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS rc WHERE rc.id_reemplazo_cita = @id_cita)
            THROW 51017, N'Recepción no cancela un seguimiento o una reposición gratuitos; los cancela el paciente en el portal.', 1;
        SET @tipo_actor = CASE WHEN @es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END;
        SET @motivo = CASE WHEN @es_recepcion = 1 THEN N'Cancelada por recepción a nombre del paciente' ELSE N'Cancelada en línea por el paciente' END;

        -- El estado se lee con los dos candados puestos; asi una carrera da 51017 al que llega segundo xd
        SELECT @estado_previo = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        -- Se aplica primero el vencimiento del plazo de pago de las citas del paciente (D-24, D-89) xd
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_paciente = @id_pac_cita;
        -- y la inasistencia automatica de sus citas pagadas (D-91) xd
        EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref, @id_paciente = @id_pac_cita;
        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @politica = c.id_politica_cancelacion, @precio = c.precio, @id_esp = c.id_especialidad
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;

        -- Una cita en estado 1 con el plazo vencido (o en estado 2 sin llegada pasados 15 minutos del inicio, D-91): se actualiza en el acto, se confirma y luego se rechaza, para que estado y error coincidan xd
        -- Dentro de una transaccion ajena no se confirma: el error la deja sin poder confirmarse y quien llama la deshace xd
        IF (@estado_previo = 1 AND @estado = 3) OR (@estado_previo = 2 AND @estado = 7)
        BEGIN
            IF @propia = 1 COMMIT TRANSACTION;
            THROW 51017, N'La cita no se puede cancelar en su estado actual.', 1;
        END;
        IF @estado NOT IN (1, 2) THROW 51017, N'La cita no se puede cancelar en su estado actual.', 1;
        IF @ref >= @inicio THROW 51018, N'La cita ya comenzó; no se puede cancelar.', 1;

        -- Pago en linea verificado de la linea de captura de la cita; el estado 1 y las citas gratuitas no tienen xd
        IF @estado = 2
            SELECT @id_pago = pg.id_pago_en_linea, @pagado = pg.monto
            FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
            WHERE lc.id_cita = @id_cita;
        IF @id_pago IS NOT NULL
        BEGIN
            SET @porcentaje = dbo.fn_porcentaje_reembolso(@ref, @inicio, @politica);
            SET @derecho = dbo.fn_monto_reembolso(@pagado, @porcentaje);
        END;

        -- La cita pasa a estado 4: con eso queda libre el horario del doctor, del consultorio y del paciente (RN-03) xd
        UPDATE dbo.cita
        SET id_estado_cita = 4, fecha_cancelacion = @ref, id_cuenta_cancelacion = @cuenta, motivo_cancelacion = @motivo, derecho_reembolso = @derecho
        WHERE id_cita = @id_cita;
        IF @estado = 1
            UPDATE dbo.linea_captura SET estado = 'canceled' WHERE id_cita = @id_cita AND estado = 'issued';

        -- Bitacora en la misma transaccion; el monto reembolsado se guarda aunque sea cero (RN-07, RN-17) xd
        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        VALUES
            (@id_cita, @folio, @ref, @estado, 4, @inicio, @id_esp, @precio, @politica, @derecho, @tipo_actor, @cuenta, @motivo);

        IF @derecho > 0
            EXEC dbo.usp_crear_reembolso
                @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = @porcentaje, @origen = 'patient_cancellation',
                @id_caso = NULL, @tipo_creador = 'account', @id_cuenta_creador = @cuenta, @ref = @ref;

        SELECT @folio AS folio,
               (SELECT ec.nombre FROM dbo.estado_cita AS ec WHERE ec.id_estado_cita = 4) AS status,
               @porcentaje AS refundPercent,
               @derecho AS refundAmount,
               CASE WHEN @derecho > 0 THEN 'processing' END AS refundState;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada del paciente o del tutor: el paciente sale de la solicitud y la cuenta se resuelve en el procedimiento xd
CREATE OR ALTER PROCEDURE dbo.usp_cancelar_cita
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL THROW 51009, N'Falta el paciente de la cita.', 1;
    EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = NULL, @fecha_referencia = NULL;
END;
GO

-- Punto de entrada de recepcion: resuelve a la recepcionista activa por su identificador institucional xd
-- Actor provisional de la demostracion hasta que exista el inicio de sesion (D-87); cancela a nombre del paciente, sin revisar su dueno xd
CREATE OR ALTER PROCEDURE dbo.usp_cancelar_cita_recepcion
    @folio varchar(20),
    @identificador_recepcion varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    -- Nulo es dato faltante (51009); un identificador bien formado pero desconocido, inactivo o de otro rol es una
    -- configuracion erronea del actor de la demostracion (D-87), no un dato del cliente: 51016, que el servidor registra como error interno xd
    IF @identificador_recepcion IS NULL THROW 51009, N'Falta el identificador de la recepcionista.', 1;
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = NULL, @id_cuenta_actor = @cuenta, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Ejecucion simulada de reembolsos y barridos xd
-- ============================================================ xd

-- Pasa a "completed" los reembolsos en proceso (o pendientes de la semilla, que el paciente ya ve en proceso, PAC-15) con al menos @retraso_minutos de antiguedad (D-38); repetirlo no cambia nada xd
-- Interno; abre su propia transaccion si no hay una, con el candado agenda_citas xd
CREATE OR ALTER PROCEDURE dbo.usp_procesar_reembolsos
    @fecha_referencia datetime2(3) = NULL,
    @retraso_minutos int = 5,
    @completados int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int, @ref datetime2(3);
    BEGIN TRY
        IF @retraso_minutos IS NULL OR @retraso_minutos < 0 OR @retraso_minutos > 1440
            THROW 51009, N'El retraso de los reembolsos debe estar entre 0 y 1440 minutos.', 1;
        IF @propia = 1 BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        UPDATE r
        SET r.estado = 'completed',
            r.fecha_ejecucion = @ref,
            r.id_reembolso_proveedor = 'SIM-RFD-' + CAST(r.id_solicitud_reembolso AS varchar(12)),
            r.referencia_evidencia = N'Reembolso simulado (D-38)'
        FROM dbo.solicitud_reembolso AS r
        WHERE r.estado IN ('pending', 'processing') AND r.fecha_solicitud <= DATEADD(minute, -@retraso_minutos, @ref);
        SET @completados = @@ROWCOUNT;

        IF @propia = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Barrido periodico (D-89): el temporizador del servidor lo llama cada minuto; vence las citas con el plazo de pago pasado,
-- marca la inasistencia automatica de las consultas sin llegada pasados 15 minutos del inicio (D-91) y completa los reembolsos simulados xd
-- Devuelve una fila: expiredCount (citas vencidas), noShowCount (inasistencias marcadas) y completedRefunds (reembolsos completados) xd
CREATE OR ALTER PROCEDURE dbo.usp_ejecutar_barridos
    @retraso_reembolso_minutos int = 5
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @ref datetime2(3), @vencidas int, @marcadas int, @completados int;
    -- Siempre abre su propia transaccion (el candado la exige, tambien bajo INSERT ... EXEC); solo deshace si es suya, porque un ROLLBACK dentro
    -- de INSERT ... EXEC daria 3915 y ocultaria el error real xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @retraso_reembolso_minutos IS NULL OR @retraso_reembolso_minutos < 1 OR @retraso_reembolso_minutos > 1440
            THROW 51009, N'El retraso de los reembolsos debe estar entre 1 y 1440 minutos.', 1;
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = SYSUTCDATETIME();

        SELECT @vencidas = COUNT(*) FROM dbo.cita AS c WHERE c.id_estado_cita = 1 AND c.fecha_limite_pago < @ref;
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref;
        EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref, @marcadas = @marcadas OUTPUT;
        EXEC dbo.usp_procesar_reembolsos @fecha_referencia = @ref, @retraso_minutos = @retraso_reembolso_minutos, @completados = @completados OUTPUT;

        SELECT @vencidas AS expiredCount, @marcadas AS noShowCount, @completados AS completedRefunds;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ============================================================ xd
-- Vistas xd
-- ============================================================ xd

-- Reembolsos del paciente (UI-P08); los alias son los de la API. PAC-15: el paciente solo ve "processing" y "completed";
-- un reembolso pendiente se muestra en proceso y uno fallido no se muestra. El porcentaje es el aplicado, no se deduce del monto xd
CREATE OR ALTER VIEW dbo.vw_reembolsos_paciente
AS
SELECT c.id_paciente AS id_paciente,
       r.id_solicitud_reembolso AS refundId,
       c.folio AS folio,
       esp.nombre AS specialty,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       pg.monto AS paidAmount,
       -- Porcentaje aplicado: el de la banda para una cancelacion del paciente, 100 para las demas; no se deduce del monto redondeado xd
       CAST(CASE WHEN r.origen = 'patient_cancellation' AND c.fecha_cancelacion IS NOT NULL
                 THEN dbo.fn_porcentaje_reembolso(c.fecha_cancelacion, c.fecha_inicio, c.id_politica_cancelacion)
                 WHEN r.origen IN ('doctor_cancellation', 'incomplete_consultation') THEN 100
                 ELSE ROUND(r.monto * 100.0 / pg.monto, 2) END AS decimal(5,2)) AS [percent],
       r.monto AS amount,
       r.origen AS origin,
       CAST(CASE WHEN r.estado = 'completed' THEN 'completed' ELSE 'processing' END AS varchar(10)) AS state,
       r.fecha_solicitud AS requestedAt,
       CASE WHEN r.estado = 'completed' THEN r.fecha_ejecucion END AS executedAt
FROM dbo.solicitud_reembolso AS r
JOIN dbo.cita AS c ON c.id_cita = r.id_cita
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.pago_en_linea AS pg ON pg.id_pago_en_linea = r.id_pago_en_linea
WHERE r.estado IN ('pending', 'processing', 'completed');
GO

-- Cancelaciones de los ultimos 30 dias para recepcion (UI-R05): citas en estado 4 o 5, sin datos clinicos xd
CREATE OR ALTER VIEW dbo.vw_cancelaciones_recientes
AS
SELECT c.folio AS folio,
       ec.nombre AS status,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       c.fecha_inicio AS startAt,
       c.fecha_cancelacion AS canceledAt,
       -- Quien cancelo: el tipo de actor de la bitacora y, si falta, el rol de la cuenta que figura en la cita xd
       COALESCE(b.tipo_actor, ro.codigo) AS canceledBy,
       ISNULL(c.derecho_reembolso, 0.00) AS refundAmount
FROM dbo.cita AS c
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
OUTER APPLY (SELECT TOP (1) l.tipo_actor
             FROM dbo.bitacora_estado_cita AS l
             WHERE l.id_cita = c.id_cita AND l.id_estado_cita_nuevo = c.id_estado_cita
             ORDER BY l.id_bitacora_estado_cita DESC) AS b
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = c.id_cuenta_cancelacion
LEFT JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
WHERE c.id_estado_cita IN (4, 5)
  AND c.fecha_cancelacion >= DATEADD(day, -30, SYSUTCDATETIME())
  AND c.fecha_cancelacion <= SYSUTCDATETIME();
GO

-- Vistas de lectura con el estado efectivo de D-91 (una cita pagada sin llegada ni receta pasados 15 minutos del inicio se lee como estado 7
-- aunque el barrido aun no la haya escrito). Redefinen las de 004 y 008, que corren antes; los permisos de esas vistas se conservan xd

-- Citas del paciente; los alias son los de PatientAppointment en app/shared/contract.ts xd
CREATE OR ALTER VIEW dbo.vw_citas_paciente
AS
SELECT c.id_paciente AS id_paciente,
       c.folio AS folio,
       esp.nombre AS specialty,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       N'Consultorio ' + co.codigo AS room,
       ec.nombre AS status,
       CASE WHEN ef.id_estado = 1 THEN lc.codigo_referencia END AS paymentReference,
       CASE WHEN ef.id_estado = 1 THEN c.fecha_limite_pago END AS paymentDeadline,
       c.precio AS price
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
OUTER APPLY (SELECT TOP (1) l.codigo_referencia
             FROM dbo.linea_captura AS l
             WHERE l.id_cita = c.id_cita
             ORDER BY l.id_linea_captura DESC) AS lc;
GO

-- Agenda del doctor con la hora local del hospital y el estado efectivo xd
CREATE OR ALTER VIEW dbo.vw_agenda_doctor
AS
SELECT c.id_doctor AS id_doctor,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       esp.nombre AS especialidad,
       c.id_cita AS id_cita,
       c.folio AS folio,
       c.id_paciente AS id_paciente,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS fecha_local,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)) AS hora_inicio_local,
       CAST(dbo.fn_hora_local(c.fecha_fin) AS time(0)) AS hora_fin_local,
       co.codigo AS consultorio,
       ef.id_estado AS id_estado_cita,
       ec.nombre AS estado,
       c.precio AS precio
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio;
GO

-- Seguimiento de recepcion (D-24, D-43), igual que el de 004 pero sobre el estado efectivo: con D-91 una cita sin llegada ni receta pasados
-- 15 minutos ya es de estado 7 y sale de aqui; solo queda "sin llegada" para una cita con receta pero sin llegada (no deberia ocurrir) xd
CREATE OR ALTER VIEW dbo.vw_seguimiento_recepcion
AS
SELECT x.tipo_seguimiento AS tipo_seguimiento,
       c.id_cita AS id_cita,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS consultorio,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS fecha_local,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)) AS hora_inicio_local,
       DATEDIFF(minute, c.fecha_inicio, SYSUTCDATETIME()) AS minutos_transcurridos
FROM dbo.cita AS c
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
CROSS APPLY (SELECT CASE
                 WHEN NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND DATEADD(minute, 15, c.fecha_inicio) < SYSUTCDATETIME()
                     THEN N'Sin llegada a 15 minutos'
                 WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND c.fecha_fin < SYSUTCDATETIME()
                      AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita AND r.estado = 'issued')
                     THEN N'Pagada sin desenlace'
             END AS tipo_seguimiento) AS x
WHERE ef.id_estado = 2
  AND x.tipo_seguimiento IS NOT NULL;
GO

-- Citas de hoy (dia local) pagadas o pendientes, mas las que ya tienen llegada hoy; los alias son los de la API xd
-- Estado efectivo: igual que vw_citas_paciente (plazo vencido: 3; sin llegada pasados 15 minutos, D-91: 7) xd
CREATE OR ALTER VIEW dbo.vw_llegadas_recepcion
AS
SELECT c.id_cita AS appointmentId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(m.es_menor AS bit) AS isMinor,
       CASE WHEN m.es_menor = 1 THEN g.id_tutor END AS guardianId,
       CASE WHEN m.es_menor = 1 THEN g.nombre_tutor END AS guardianName,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS room,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       ec.nombre AS status,
       CAST(CASE WHEN c.precio = 0
                 OR EXISTS (SELECT 1 FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
                            WHERE lc.id_cita = c.id_cita)
                 THEN 1 ELSE 0 END AS bit) AS paid, -- pagada: hay pago en linea de su linea de captura, o es gratuita (sin linea); no depende del estado xd
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN c.id_estado_cita = 2 AND SYSUTCDATETIME() BETWEEN DATEADD(minute, -15, c.fecha_inicio) AND DATEADD(minute, 15, c.fecha_inicio)
                 THEN 1 ELSE 0 END AS bit) AS windowOpen
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT t.id_tutor AS id_tutor,
                    t.nombre + N' ' + t.apellido_paterno + ISNULL(N' ' + t.apellido_materno, N'') AS nombre_tutor
             FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
             WHERE pt.id_paciente = c.id_paciente AND pt.activo = 1) AS g
-- El filtro usa el estado almacenado 1 o 2 o el efectivo 7, para que la inasistencia se vea igual antes y despues de que el barrido la escriba (D-91) xd
WHERE ((c.id_estado_cita IN (1, 2) OR ef.id_estado = 7)
       AND CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date))
   OR (l.id_llegada IS NOT NULL
       AND CAST(dbo.fn_hora_local(l.fecha_llegada) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date));
GO

-- Permisos de la aplicacion para este modulo; van aqui y no en 006_permisos.sql porque 006 corre antes de 009
-- en el script unico y el GRANT fallaria sobre objetos que todavia no existen. Los procedimientos internos
-- (con referencia de tiempo, el ayudante de reembolsos y el procesador) no se conceden xd
GRANT EXECUTE ON OBJECT::dbo.usp_vista_previa_cancelacion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cancelar_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cancelar_cita_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_ejecutar_barridos TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_reembolsos_paciente TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_cancelaciones_recientes TO rol_portal_paciente;
GO
