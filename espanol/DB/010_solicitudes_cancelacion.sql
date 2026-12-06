/*
  010_solicitudes_cancelacion.sql xd
  Solicitud de cancelacion del doctor y su decision por recepcion (SPEC-014, modulo b2) xd
  Se puede volver a correr: el ajuste de esquema es idempotente y todo lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos: 51022 la cuenta de doctor configurada para la demostracion no esta disponible (D-87; error del servidor),
  51023 solo se puede solicitar la cancelacion de una cita pagada que no ha comenzado (y no de una cita gratuita de seguimiento o de reemplazo, P-34), 51024 ya hay una solicitud pendiente para la cita,
  51025 la solicitud ya no esta pendiente, 51026 la cita ya no esta en un estado que permita la decision (tampoco si ya tiene receta, es decir, si la consulta empezo),
  51027 la cita ya comenzo y la solicitud no puede decidirse; 51009, 51010, 51016 y 51019 se reusan xd
  Reglas: D-36/RN-08 (el doctor nunca cancela directo; recepcion aprueba o rechaza), D-04/D-35 (recepcion no recibe acceso a pagos, reembolsos ni datos clinicos),
  D-41/MED-20 (todas las rutas solo desde la red del hospital; lo aplica el servidor), D-54, D-51, D-87 (actores de la demostracion),
  MED-18 y REC-31 (un rechazo lleva motivo), MED-19 (solo antes del inicio, cita pagada sin receta; una solicitud enviada no se retira),
  PAC-15 (el reembolso nace en proceso), RN-17 (bitacora de estados) xd
  Decisiones conservadoras que quedan como preguntas abiertas del propietario (SPEC-014): una solicitud aun pendiente al inicio no se puede decidir
  (51027) y nada la cierra solo; la cancelacion propia del paciente deja pendiente la solicitud y su decision da 51026 xd
  Lectura aceptada por el dueño el 2026-12-05 para fusionar, no una decision D-*: se rechaza la solicitud sobre una cita gratuita de seguimiento o de
  reemplazo (D-80; una fila de reemplazo_cita con el id de la cita, el mismo criterio que usa 009). La solicitud da 51023 y la aprobacion de una
  solicitud pendiente de antes del cambio tambien da 51023; recepcion solo puede rechazarla. P-34 sigue abierta (SPEC-014) xd
  Los procedimientos internos reciben la referencia de tiempo para poder probarlos con fechas fijas; no se conceden a la aplicacion xd
  Marcador "Cancelacion solicitada" de la agenda del doctor: no se modifica vw_agenda_doctor; la lista vw_solicitudes_cancelacion_doctor lo da
  (una fila en estado pending de la cita) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Ajuste de esquema (idempotente) xd
-- ============================================================ xd

-- MED-18 y REC-31: un rechazo exige motivo. Las filas rechazadas sin motivo (de una version anterior) se completan antes de crear la restriccion.
-- El motivo "en blanco" tambien cuenta si solo tiene tabuladores o saltos de linea (LTRIM y RTRIM de SQL Server 2019 solo quitan espacios).
-- Todo va en una transaccion para que un fallo del ALTER no deje el UPDATE guardado; una restriccion de una version anterior (sin esa normalizacion) se vuelve a crear xd
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_cancelacion_motivo_rechazo' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_cancelacion') AND definition LIKE N'%(9)%')
BEGIN
    DECLARE @completadas int;
    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_cancelacion_motivo_rechazo' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_cancelacion'))
        ALTER TABLE dbo.solicitud_cancelacion DROP CONSTRAINT ck_solicitud_cancelacion_motivo_rechazo;
    UPDATE dbo.solicitud_cancelacion
    SET nota_decision = N'Sin motivo registrado (antes de MED-18)'
    WHERE estado = 'rejected'
      AND (nota_decision IS NULL OR LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(nota_decision, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) = 0);
    SET @completadas = @@ROWCOUNT;
    IF @completadas > 0 PRINT N'Solicitudes rechazadas sin motivo completadas: ' + CAST(@completadas AS nvarchar(10));
    ALTER TABLE dbo.solicitud_cancelacion WITH CHECK
        ADD CONSTRAINT ck_solicitud_cancelacion_motivo_rechazo
        CHECK (estado <> 'rejected' OR (nota_decision IS NOT NULL AND LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(nota_decision, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) > 0));
    COMMIT TRANSACTION;
END;
SET XACT_ABORT OFF;
GO

-- ============================================================ xd
-- Solicitud del doctor xd
-- ============================================================ xd

-- Interno, con referencia de tiempo explicita; no se concede a la aplicacion xd
-- @motivo es nvarchar(4000) para detectar los textos de mas de 300 caracteres en lugar de que el motor los recorte en silencio xd
-- @id_cuenta_doctor debe ser una cuenta de doctor activa con su registro de doctor activo; si no, 51022 (configuracion erronea del actor, D-87) xd
-- Resultado: una fila con requestId, folio, state y requestedAt xd
CREATE OR ALTER PROCEDURE dbo.usp_solicitar_cancelacion_doctor_con_referencia
    @folio varchar(20),
    @id_cuenta_doctor int,
    @motivo nvarchar(4000),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3), @numero int;
    DECLARE @id_doctor int, @id_cita int, @id_doctor_cita int, @estado tinyint, @inicio datetime2(3), @id_solicitud int;
    -- Siempre abre su propia transaccion; el error se deshace solo si quien llama no tenia una transaccion abierta xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio IS NULL OR @id_cuenta_doctor IS NULL THROW 51009, N'Faltan el folio de la cita o la cuenta del doctor.', 1;
        SET @motivo = LTRIM(RTRIM(@motivo));
        -- Un motivo de solo tabuladores o saltos de linea tambien esta en blanco (LTRIM y RTRIM solo quitan espacios) xd
        IF @motivo IS NULL OR LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@motivo, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) = 0
            THROW 51009, N'El motivo de la solicitud es obligatorio.', 1;
        IF LEN(@motivo) > 300 THROW 51009, N'El motivo de la solicitud no puede pasar de 300 caracteres.', 1;

        -- La cuenta debe ser de un doctor activo; un identificador bien formado que no lo es, es una configuracion erronea xd
        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu
        JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
        JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego el de la cita xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        SELECT @id_cita = c.id_cita, @id_doctor_cita = c.id_doctor FROM dbo.cita AS c WHERE c.folio = @folio;
        -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
        IF @id_cita IS NULL OR @id_doctor_cita <> @id_doctor THROW 51019, N'La cita no existe para este doctor.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- MED-19: solo una cita pagada (estado 2), sin receta (la consulta no ha empezado) y antes del inicio (comparacion estricta) xd
        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        IF @estado <> 2 OR @ref >= @inicio OR EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = @id_cita)
            THROW 51023, N'Solo se puede solicitar la cancelación de una cita pagada que no ha comenzado.', 1;
        -- Lectura aceptada 2026-12-05 (P-34 sigue abierta): una cita gratuita de seguimiento o de reemplazo (D-80) no admite la solicitud; mismo criterio que 009 xd
        IF EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS rr WHERE rr.id_reemplazo_cita = @id_cita)
            THROW 51023, N'No se puede solicitar la cancelación de una cita gratuita de seguimiento o de reemplazo.', 1;
        IF EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion AS s WHERE s.id_cita = @id_cita AND s.estado = 'pending')
            THROW 51024, N'Ya hay una solicitud de cancelación pendiente para esta cita.', 1;

        -- La cita sigue en estado 2 en la agenda del doctor; la solicitud no se retira (MED-19) xd
        INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado)
        VALUES (@id_cita, @id_doctor, @motivo, @ref, 'pending');
        SET @id_solicitud = SCOPE_IDENTITY();

        SELECT @id_solicitud AS requestId, @folio AS folio, CAST('pending' AS varchar(10)) AS [state], @ref AS requestedAt;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada del indice de pendientes solo puede venir de una carrera por la misma cita xd
        IF @numero IN (2601, 2627) THROW 51024, N'Ya hay una solicitud de cancelación pendiente para esta cita.', 1;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada de la aplicacion: resuelve al doctor activo por su identificador institucional xd
-- Actor provisional de la demostracion hasta que exista el inicio de sesion (D-87; DEMO_DOCTOR_LOGIN) xd
CREATE OR ALTER PROCEDURE dbo.usp_solicitar_cancelacion_doctor
    @folio varchar(20),
    @motivo nvarchar(4000),
    @identificador_doctor varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_doctor IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu
        JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
        JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.identificador_institucional = @identificador_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
    -- Nulo es dato faltante (51009); un identificador bien formado pero desconocido, inactivo o de otro rol es una
    -- configuracion erronea del actor de la demostracion (D-87), no un dato del cliente: 51022, que el servidor registra como error interno xd
    IF @identificador_doctor IS NULL THROW 51009, N'Falta el identificador del doctor.', 1;
    IF @cuenta IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
    EXEC dbo.usp_solicitar_cancelacion_doctor_con_referencia @folio = @folio, @id_cuenta_doctor = @cuenta, @motivo = @motivo, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Decision de recepcion xd
-- ============================================================ xd

-- Interno, con referencia de tiempo explicita; no se concede a la aplicacion xd
-- @decision: 'approve' o 'reject'. Rechazar exige un motivo (MED-18, REC-31); aprobar no, pero si llega se guarda. Ambos hasta 300 caracteres xd
-- Aprobar: la cita pasa de 2 a 5, el derecho al reembolso es el pago verificado completo (RN-08, D-36), una fila de bitacora con actor
-- recepcionista (RN-17) y, si hay pago verificado, un reembolso en proceso con origen doctor_cancellation (PAC-15) por usp_crear_reembolso xd
-- Una cita gratuita (D-80) no se cancela por solicitud del doctor (lectura aceptada 2026-12-05, P-34 sigue abierta): aprobarla da 51023 y recepcion solo la rechaza xd
-- Resultado: una fila con requestId, state, folio, appointmentStatus, refundAmount y refundState xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_solicitud_cancelacion_con_referencia
    @id_solicitud int,
    @decision varchar(10),
    @motivo nvarchar(4000) = NULL,
    @id_cuenta_recepcion int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3);
    DECLARE @cuenta int, @id_cita int, @estado_sol varchar(10), @folio varchar(20), @estado tinyint, @inicio datetime2(3);
    DECLARE @politica smallint, @precio decimal(12,2), @id_esp smallint, @id_pago int, @pagado decimal(12,2), @derecho decimal(12,2) = 0.00;
    DECLARE @motivo_cita nvarchar(300) = N'Cancelada por el doctor (solicitud aprobada por recepción)';
    DECLARE @estado_nuevo varchar(10), @nombre_estado nvarchar(100), @estado_reembolso varchar(12);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @id_solicitud IS NULL OR @id_cuenta_recepcion IS NULL THROW 51009, N'Faltan la solicitud o la cuenta de recepción.', 1;
        IF @decision IS NULL OR @decision NOT IN ('approve', 'reject') THROW 51009, N'La decisión debe ser approve o reject.', 1;
        SET @motivo = NULLIF(LTRIM(RTRIM(@motivo)), N'');
        -- Un motivo de solo tabuladores o saltos de linea cuenta como ausente xd
        IF @motivo IS NOT NULL AND LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@motivo, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) = 0 SET @motivo = NULL;
        IF @decision = 'reject' AND @motivo IS NULL THROW 51009, N'Rechazar una solicitud exige un motivo.', 1;
        IF LEN(@motivo) > 300 THROW 51009, N'El motivo no puede pasar de 300 caracteres.', 1;

        -- La cuenta debe ser de una recepcionista activa; si no, es una configuracion erronea del actor (D-87) xd
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
        IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;

        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego el de la cita xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        SELECT @id_cita = s.id_cita FROM dbo.solicitud_cancelacion AS s WHERE s.id_solicitud_cancelacion = @id_solicitud;
        IF @id_cita IS NULL THROW 51019, N'La solicitud no existe.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Con los dos candados puestos se lee el estado de la solicitud y de la cita; el segundo que llega ve la decision del primero xd
        SELECT @estado_sol = s.estado FROM dbo.solicitud_cancelacion AS s WHERE s.id_solicitud_cancelacion = @id_solicitud;
        IF @estado_sol <> 'pending' THROW 51025, N'La solicitud ya no está pendiente.', 1;
        SELECT @folio = c.folio, @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @politica = c.id_politica_cancelacion,
               @precio = c.precio, @id_esp = c.id_especialidad
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        IF @estado <> 2 THROW 51026, N'La cita ya no está en un estado que permita esta decisión.', 1;
        -- La consulta ya empezo (hay receta, aunque este en curso): no se cancela la cita bajo el doctor; es la misma condicion de MED-19 al solicitar xd
        IF EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = @id_cita) THROW 51026, N'La cita ya no está en un estado que permita esta decisión.', 1;
        IF @ref >= @inicio THROW 51027, N'La cita ya comenzó; la solicitud no puede decidirse.', 1;
        -- Una solicitud pendiente de antes del cambio sobre una cita gratuita (D-80) solo se rechaza; aprobarla perderia el derecho gratuito sin reembolso xd
        IF @decision = 'approve' AND EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS rr WHERE rr.id_reemplazo_cita = @id_cita)
            THROW 51023, N'No se puede aprobar la cancelación de una cita gratuita de seguimiento o de reemplazo; solo se rechaza.', 1;

        IF @decision = 'reject'
        BEGIN
            UPDATE dbo.solicitud_cancelacion
            SET estado = 'rejected', id_cuenta_decide = @cuenta, fecha_decision = @ref, nota_decision = @motivo
            WHERE id_solicitud_cancelacion = @id_solicitud;
            SET @estado_nuevo = 'rejected';
        END
        ELSE
        BEGIN
            -- Pago en linea verificado de la linea de captura de la cita (una cita gratuita ya no llega aqui) xd
            SELECT @id_pago = pg.id_pago_en_linea, @pagado = pg.monto
            FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
            WHERE lc.id_cita = @id_cita;
            IF @id_pago IS NOT NULL SET @derecho = @pagado;

            UPDATE dbo.solicitud_cancelacion
            SET estado = 'approved', id_cuenta_decide = @cuenta, fecha_decision = @ref, nota_decision = @motivo
            WHERE id_solicitud_cancelacion = @id_solicitud;

            -- La cita pasa de 2 a 5: con eso queda libre el horario del doctor, del consultorio y del paciente (RN-03) xd
            UPDATE dbo.cita
            SET id_estado_cita = 5, fecha_cancelacion = @ref, id_cuenta_cancelacion = @cuenta,
                motivo_cancelacion = @motivo_cita, derecho_reembolso = @derecho
            WHERE id_cita = @id_cita;

            -- Bitacora en la misma transaccion; el monto reembolsado se guarda aunque sea cero (RN-17) xd
            INSERT INTO dbo.bitacora_estado_cita
                (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                 id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
            VALUES
                (@id_cita, @folio, @ref, 2, 5, @inicio, @id_esp, @precio, @politica, @derecho, 'receptionist', @cuenta, @motivo_cita);

            -- Unico lugar de creacion de reembolsos: usp_crear_reembolso, al 100 % del pago verificado xd
            IF @id_pago IS NOT NULL AND @derecho > 0
            BEGIN
                EXEC dbo.usp_crear_reembolso
                    @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = 100.00, @origen = 'doctor_cancellation',
                    @id_caso = NULL, @tipo_creador = 'account', @id_cuenta_creador = @cuenta, @ref = @ref;
                SET @estado_reembolso = 'processing';
            END;
            SET @estado_nuevo = 'approved';
        END;

        SELECT @nombre_estado = ec.nombre FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
        SELECT @id_solicitud AS requestId,
               @estado_nuevo AS [state],
               @folio AS folio,
               @nombre_estado AS appointmentStatus,
               @derecho AS refundAmount,
               @estado_reembolso AS refundState;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada de recepcion: resuelve a la recepcionista activa por su identificador institucional xd
-- Actor provisional de la demostracion hasta que exista el inicio de sesion (D-87; config.demoActors.receptionist) xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_solicitud_cancelacion
    @id_solicitud int,
    @decision varchar(10),
    @motivo nvarchar(4000) = NULL,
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
    EXEC dbo.usp_resolver_solicitud_cancelacion_con_referencia
        @id_solicitud = @id_solicitud, @decision = @decision, @motivo = @motivo, @id_cuenta_recepcion = @cuenta, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Vistas xd
-- ============================================================ xd

-- Solicitudes del doctor (UI-D06); id_doctor sirve para filtrar por la sesion y el resto son los alias de la API. Sin datos de pago,
-- de reembolso ni clinicos. Una fila en estado pending es el marcador "Cancelacion solicitada" de la agenda (UI-D01, UI-D02) xd
-- rejectionReason solo trae el motivo de un rechazo; la nota de una aprobacion no se muestra.
-- isOpen: la solicitud sigue pendiente y la cita sigue pagada, sin receta y antes del inicio; el marcador de la agenda se apoya en ella
-- y no en el estado solo, porque una solicitud pendiente de una cita que el paciente cancelo o que ya empezo no debe seguir mostrandose xd
CREATE OR ALTER VIEW dbo.vw_solicitudes_cancelacion_doctor
AS
SELECT s.id_doctor_solicita AS id_doctor,
       s.id_solicitud_cancelacion AS requestId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       c.fecha_inicio AS startAt,
       s.motivo AS reason,
       s.estado AS [state],
       s.fecha_solicitud AS requestedAt,
       s.fecha_decision AS decidedAt,
       -- Quien decidio (MED-18): nombre e identificador REC de la cuenta de recepcion; nulos mientras la solicitud esta pendiente xd
       er.nombre + N' ' + er.apellido_paterno + ISNULL(N' ' + er.apellido_materno, N'') AS decidedBy,
       cr.identificador_institucional AS decidedByIdentifier,
       CASE WHEN s.estado = 'rejected' THEN s.nota_decision END AS rejectionReason,
       CAST(CASE WHEN s.estado = 'pending' AND c.id_estado_cita = 2 AND SYSUTCDATETIME() < c.fecha_inicio
                    AND NOT EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = c.id_cita) THEN 1 ELSE 0 END AS bit) AS isOpen,
       cu.identificador_institucional AS identificador_doctor -- el servidor filtra por el actor configurado, pues la cuenta de la aplicacion no lee tablas xd
FROM dbo.solicitud_cancelacion AS s
JOIN dbo.cita AS c ON c.id_cita = s.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.empleado AS ed ON ed.id_empleado = s.id_doctor_solicita
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = ed.id_cuenta_usuario
LEFT JOIN dbo.empleado AS er ON er.id_cuenta_usuario = s.id_cuenta_decide
LEFT JOIN dbo.cuenta_usuario AS cr ON cr.id_cuenta_usuario = s.id_cuenta_decide;
GO

-- Solicitudes para recepcion (UI-R05): pendientes y decididas, sin datos clinicos, de pago ni de reembolso.
-- canDecide: pendiente, cita aun pagada (estado 2), sin receta y reloj antes del inicio. En una cita gratuita (D-80) solo se puede rechazar: aprobarla da 51023 (lectura de P-34) xd
CREATE OR ALTER VIEW dbo.vw_solicitudes_cancelacion_recepcion
AS
SELECT s.id_solicitud_cancelacion AS requestId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       c.fecha_inicio AS startAt,
       s.motivo AS reason,
       s.estado AS [state],
       s.fecha_solicitud AS requestedAt,
       s.fecha_decision AS decidedAt,
       er.nombre + N' ' + er.apellido_paterno + ISNULL(N' ' + er.apellido_materno, N'') AS decidedBy,
       CASE WHEN s.estado = 'rejected' THEN s.nota_decision END AS rejectionReason,
       CAST(CASE WHEN s.estado = 'pending' AND c.id_estado_cita = 2 AND SYSUTCDATETIME() < c.fecha_inicio
                    AND NOT EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = c.id_cita) THEN 1 ELSE 0 END AS bit) AS canDecide
FROM dbo.solicitud_cancelacion AS s
JOIN dbo.cita AS c ON c.id_cita = s.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
LEFT JOIN dbo.empleado AS er ON er.id_cuenta_usuario = s.id_cuenta_decide;
GO

-- Permisos de la aplicacion para este modulo; van aqui y no en 006_permisos.sql porque 006 corre antes de 010
-- en el script unico y el GRANT fallaria sobre objetos que todavia no existen. Los procedimientos internos
-- (con referencia de tiempo) no se conceden xd
GRANT EXECUTE ON OBJECT::dbo.usp_solicitar_cancelacion_doctor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_resolver_solicitud_cancelacion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_solicitudes_cancelacion_doctor TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_solicitudes_cancelacion_recepcion TO rol_portal_paciente;
GO
