/*
  008_llegadas.sql xd
  Llegadas a consulta (modulo M4): registro de la llegada por recepcion y vista de las citas del dia xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER y los permisos son idempotentes xd
  Errores de negocio nuevos: 51011 cita no pagada, 51012 llegada ya registrada, 51013 estado no valido,
  51014 fuera de la ventana de llegada (D-43), 51015 menor sin su tutor presente (D-70),
  51016 la cuenta de recepcion configurada para la demostracion no esta disponible (D-87; error del servidor, no del cliente);
  51009 y 51010 se reusan xd
  El procedimiento interno recibe la referencia de tiempo para poder probarlo con fechas fijas xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Mejora de esquema (ajuste de lienzo REC-14): una base armada con 001 a 007 anteriores no tiene la columna del documento "otro"; es idempotente y no hace nada en una base nueva xd
IF COL_LENGTH('dbo.llegada', 'documento_identidad_otro') IS NULL
    ALTER TABLE dbo.llegada ADD documento_identidad_otro nvarchar(60) NULL;
GO

-- Las llegadas registradas antes de REC-14 con documento "otro" quedan con una descripcion generica para cumplir la restriccion xd
IF COL_LENGTH('dbo.llegada', 'documento_identidad_otro') IS NOT NULL
    EXEC (N'UPDATE dbo.llegada SET documento_identidad_otro = N''No especificado'' WHERE tipo_documento_identidad = ''other'' AND documento_identidad_otro IS NULL;');
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'ck_llegada_documento_otro' AND parent_object_id = OBJECT_ID('dbo.llegada'))
    ALTER TABLE dbo.llegada WITH CHECK ADD CONSTRAINT ck_llegada_documento_otro CHECK ((tipo_documento_identidad = 'other' AND documento_identidad_otro IS NOT NULL AND LEN(LTRIM(RTRIM(documento_identidad_otro))) > 0) OR (tipo_documento_identidad <> 'other' AND documento_identidad_otro IS NULL));
GO

-- Registro interno de la llegada con referencia de tiempo explicita; no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_llegada_con_referencia
    @id_cita int,
    @tipo_documento varchar(10),
    @documento_otro nvarchar(60) = NULL,
    @id_tutor int = NULL,
    @notas nvarchar(300) = NULL,
    @id_cuenta_recepcion int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255);
    DECLARE @ref datetime2(3);
    DECLARE @id_paciente int, @estado tinyint, @inicio datetime2(3), @nacimiento date;
    DECLARE @edad_inicio int, @recepcion int, @limite_pago datetime2(3), @vencida bit = 0;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego el de la cita xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- Parametros obligatorios; se revisan antes de armar el nombre del candado xd
        IF @id_cita IS NULL OR @tipo_documento IS NULL OR @id_cuenta_recepcion IS NULL
            THROW 51009, N'Faltan datos obligatorios para registrar la llegada.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Validaciones de forma y existencia (51009) xd
        IF @tipo_documento NOT IN ('ine', 'passport', 'other')
            THROW 51009, N'El tipo de documento de identidad no es válido.', 1;
        -- El nombre de la identificación es obligatorio con el tipo otro y no se admite con los demas (REC-14) xd
        SET @documento_otro = NULLIF(LTRIM(RTRIM(@documento_otro)), N'');
        IF (@tipo_documento = 'other' AND @documento_otro IS NULL) OR (@tipo_documento <> 'other' AND @documento_otro IS NOT NULL)
            THROW 51009, N'El nombre de la identificación se exige solo cuando el tipo de documento es otro.', 1;

        SELECT @id_paciente = c.id_paciente, @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @limite_pago = c.fecha_limite_pago
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        IF @id_paciente IS NULL THROW 51009, N'La cita no existe.', 1;

        SELECT @recepcion = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
        IF @recepcion IS NULL THROW 51009, N'La cuenta no es de una recepcionista activa.', 1;

        SELECT @nacimiento = p.fecha_nacimiento FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        SET @edad_inicio = dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@inicio) AS date));
        IF @edad_inicio >= 18 AND @id_tutor IS NOT NULL
            THROW 51009, N'Un paciente adulto no lleva tutor en la llegada.', 1;

        -- Una cita en estado 1 con el plazo vencido ya es de estado 3 (D-24, D-89): se aplica el mismo vencimiento que
        -- usp_vencer_citas dentro de la transaccion, se confirma y luego se rechaza con 51013, para que estado y error coincidan xd
        IF @estado = 1 AND @limite_pago < @ref
        BEGIN
            EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_paciente = @id_paciente;
            COMMIT TRANSACTION;
            THROW 51013, N'La cita no está en estado para registrar la llegada.', 1;
        END;

        -- Reglas de negocio, en orden: gana la primera que falle xd
        IF @estado = 1 THROW 51011, N'La cita no está pagada.', 1;
        IF EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita)
            THROW 51012, N'La llegada de esta cita ya fue registrada.', 1;
        -- Una inasistencia automatica (D-91) da la misma respuesta antes y despues de que el barrido la escriba: fuera de la ventana (51014) xd
        IF @estado = 7 AND @ref > DATEADD(minute, 15, @inicio) THROW 51014, N'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.', 1;
        IF @estado <> 2 THROW 51013, N'La cita no está en estado para registrar la llegada.', 1;
        -- Ventana de llegada (D-43): de 15 minutos antes a 15 minutos despues del inicio, ambos extremos incluidos xd
        IF @ref < DATEADD(minute, -15, @inicio) OR @ref > DATEADD(minute, 15, @inicio)
            THROW 51014, N'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.', 1;
        -- Un menor solo llega con el tutor de su vinculo activo presente (D-70) xd
        IF @edad_inicio < 18
           AND (@id_tutor IS NULL
                OR NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt
                               WHERE pt.id_paciente = @id_paciente AND pt.id_tutor = @id_tutor AND pt.activo = 1))
            THROW 51015, N'Un menor solo registra su llegada con su tutor presente.', 1;

        -- La cita sigue en estado 2: la llegada no cambia su estado xd
        INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, documento_identidad_otro, id_tutor, notas)
        VALUES (@id_cita, @recepcion, @ref, @tipo_documento, @documento_otro, @id_tutor, @notas);

        SELECT c.folio AS folio,
               p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
               dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
               co.codigo AS room,
               @ref AS arrivedAt
        FROM dbo.cita AS c
        JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
        JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
        WHERE c.id_cita = @id_cita;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @numero int = ERROR_NUMBER();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera por la misma llegada xd
        IF @numero IN (2601, 2627) THROW 51012, N'La llegada de esta cita ya fue registrada.', 1;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada de la aplicacion: resuelve a la recepcionista activa por su identificador institucional xd
-- Actor provisional de la demostracion hasta que exista el inicio de sesion (plan 2026-12-01, pregunta Q-1) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_llegada
    @id_cita int,
    @tipo_documento varchar(10),
    @documento_otro nvarchar(60) = NULL,
    @id_tutor int = NULL,
    @notas nvarchar(300) = NULL,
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
    EXEC dbo.usp_registrar_llegada_con_referencia
        @id_cita = @id_cita, @tipo_documento = @tipo_documento, @documento_otro = @documento_otro, @id_tutor = @id_tutor, @notas = @notas,
        @id_cuenta_recepcion = @cuenta, @fecha_referencia = NULL;
END;
GO

-- Esta vista la redefine 009_cancelaciones.sql con el estado efectivo de D-91; 008 no se vuelve a correr sin 009 xd
-- Citas de hoy (dia local) pagadas o pendientes, mas las que ya tienen llegada hoy; los alias son los de la API xd
-- Estado efectivo: igual que vw_citas_paciente, una cita en estado 1 con el plazo vencido se muestra como estado 3 xd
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
CROSS APPLY (SELECT CASE WHEN c.id_estado_cita = 1 AND c.fecha_limite_pago < CAST(SYSUTCDATETIME() AS datetime2(3)) THEN CAST(3 AS tinyint) ELSE c.id_estado_cita END AS id_estado) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT t.id_tutor AS id_tutor,
                    t.nombre + N' ' + t.apellido_paterno + ISNULL(N' ' + t.apellido_materno, N'') AS nombre_tutor
             FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
             WHERE pt.id_paciente = c.id_paciente AND pt.activo = 1) AS g
WHERE (c.id_estado_cita IN (1, 2)
       AND CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date))
   OR (l.id_llegada IS NOT NULL
       AND CAST(dbo.fn_hora_local(l.fecha_llegada) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date));
GO

-- Permisos de la aplicacion para este modulo; van aqui y no en 006_permisos.sql porque 006 corre antes de 008
-- en el script unico y el GRANT fallaria sobre objetos que todavia no existen. El procedimiento interno no se concede xd
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_llegada TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_llegadas_recepcion TO rol_portal_paciente;
-- REC-15: una llegada registrada es definitiva; ningun rol de la aplicacion la modifica ni la borra xd
DENY UPDATE, DELETE ON OBJECT::dbo.llegada TO rol_portal_paciente;
GO
