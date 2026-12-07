/*
  033_cambio_contrasena_obligatorio.sql xd
  Decision D-119 del dueno (2026-12-07), respuesta a los hallazgos F1, F3 y F28 del escaneo de Claude Security: una cuenta cuya contrasena fijo otra
  persona debe cambiarla antes de usar el sistema. Se puede volver a correr: la columna se agrega solo si falta y lo demas es CREATE OR ALTER xd
  1) cuenta_usuario.debe_cambiar_contrasena bit NOT NULL DEFAULT 0. Las cuentas existentes (semillas y demostracion) y el alta propia del paciente
     quedan en 0; las cuentas de personal que crea recepcion o el administrador (usp_crear_cuenta_personal: doctor, recepcionista y cajero) y las de
     paciente que crea recepcion (usp_registrar_paciente_recepcion_con_referencia) nacen en 1 xd
  2) El disparador INSTEAD OF UPDATE de 001 reaplica una lista fija de columnas; se redefine con la nueva, o ningun UPDATE podria cambiarla xd
  3) Solo el cambio de contrasena propio la regresa a 0 (usp_cambiar_contrasena_propia_con_referencia, misma definicion que 024 salvo esa columna);
     el rehash del inicio de sesion no la toca xd
  4) usp_leer_actor_sesion devuelve mustChangePassword en su primer conjunto, asi que el servidor la lee en cada peticion (inicio y validacion de
     sesion). El servidor niega todo salvo leer la sesion, cerrarla y cambiar la contrasena propia (403 PASSWORD_CHANGE_REQUIRED, SPEC-009); los
     procedimientos que reciben el token de sesion no revisan la marca, igual que no revisan el rol: la regla vive en el servidor xd
  No abre errores nuevos en SQL ni cambia permisos: los procedimientos redefinidos conservan sus GRANT (CREATE OR ALTER no los quita) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1) La marca, en 0 para toda cuenta existente xd
IF COL_LENGTH(N'dbo.cuenta_usuario', N'debe_cambiar_contrasena') IS NULL
    ALTER TABLE dbo.cuenta_usuario ADD debe_cambiar_contrasena bit NOT NULL
        CONSTRAINT df_cuenta_usuario_debe_cambiar_contrasena DEFAULT 0;
GO

-- 2) Misma definicion que 001 mas la columna nueva en la lista que el UPDATE reaplica xd
CREATE OR ALTER TRIGGER dbo.trg_cuenta_usuario_identificador_acceso ON dbo.cuenta_usuario
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Aplica todas las columnas salvo identificador_institucional (y la llave, que es identity) xd
    UPDATE u
    SET u.id_rol = i.id_rol,
        u.correo_acceso = i.correo_acceso,
        u.hash_contrasena = i.hash_contrasena,
        u.activo = i.activo,
        u.fecha_creacion = i.fecha_creacion,
        u.fecha_desactivacion = i.fecha_desactivacion,
        u.fecha_reactivacion = i.fecha_reactivacion,
        u.debe_cambiar_contrasena = i.debe_cambiar_contrasena
    FROM dbo.cuenta_usuario AS u
    JOIN inserted AS i ON i.id_cuenta_usuario = u.id_cuenta_usuario;
    -- Registra cada intento de cambiar el identificador (NULL contra valor cuenta como cambio) xd
    INSERT INTO dbo.bitacora_evento_cuenta
        (id_cuenta_usuario, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, motivo)
    SELECT u.id_cuenta_usuario, 'identifier_change_rejected', u.identificador_institucional,
           LEFT(i.identificador_institucional, 100), 'system', NULL,
           N'Intento de modificar el identificador institucional rechazado'
    FROM dbo.cuenta_usuario AS u
    JOIN inserted AS i ON i.id_cuenta_usuario = u.id_cuenta_usuario
    WHERE ISNULL(i.identificador_institucional, N'') <> ISNULL(u.identificador_institucional, N'')
       OR (i.identificador_institucional IS NULL AND u.identificador_institucional IS NOT NULL)
       OR (i.identificador_institucional IS NOT NULL AND u.identificador_institucional IS NULL);
END;
GO

-- 1) Cuenta de personal creada por otra persona: nace con la marca (misma definicion que 016 salvo esa columna) xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_cuenta_personal
    @id_cuenta_actor int,
    @tipo_actor varchar(14),
    @id_empleado int,
    @codigo_rol varchar(20),
    @id_especialidad smallint = NULL,
    @hash_contrasena varchar(255),
    @ip_cliente varchar(45) = NULL,
    @ref datetime2(3),
    @id_cuenta int OUTPUT,
    @identificador varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @id_rol tinyint, @prefijo char(3), @numero int, @codigo_esp char(3);
    IF @@TRANCOUNT = 0 THROW 51083, N'usp_crear_cuenta_personal se llama dentro de una transacción.', 1;
    IF @codigo_rol NOT IN ('doctor', 'receptionist', 'cashier') THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    IF @hash_contrasena IS NULL OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%' THROW 51009, N'La contraseña inicial no es válida.', 1;
    SELECT @id_rol = id_rol, @prefijo = prefijo_acceso FROM dbo.rol WHERE codigo = @codigo_rol;
    BEGIN TRY
        IF @codigo_rol = 'doctor'
        BEGIN
            SELECT @codigo_esp = codigo_institucional FROM dbo.especialidad WHERE id_especialidad = @id_especialidad;
            SET @numero = NEXT VALUE FOR dbo.seq_acceso_doctor;
            SET @identificador = N'DOC-' + @codigo_esp + N'-' + RIGHT(N'00000' + CAST(@numero AS nvarchar(10)), 5);
        END
        ELSE IF @codigo_rol = 'receptionist'
        BEGIN
            SET @numero = NEXT VALUE FOR dbo.seq_acceso_recepcionista;
            SET @identificador = @prefijo + N'-' + RIGHT(N'00000' + CAST(@numero AS nvarchar(10)), 5);
        END
        ELSE
        BEGIN
            SET @numero = NEXT VALUE FOR dbo.seq_acceso_cajero;
            SET @identificador = @prefijo + N'-' + RIGHT(N'00000' + CAST(@numero AS nvarchar(10)), 5);
        END;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 11728 THROW 51068, N'Se agotó la secuencia de identificadores de este rol.', 1;
        THROW;
    END CATCH;
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, debe_cambiar_contrasena)
    VALUES (@id_rol, NULL, @identificador, @hash_contrasena, 1, @ref, 1);
    SET @id_cuenta = SCOPE_IDENTITY();
    UPDATE dbo.empleado SET id_cuenta_usuario = @id_cuenta WHERE id_empleado = @id_empleado;
    INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
    VALUES (@id_cuenta, @id_empleado, 'account_created', @codigo_rol, @tipo_actor, @id_cuenta_actor, @ip_cliente, @ref),
           (@id_cuenta, @id_empleado, 'identifier_issued', @identificador, @tipo_actor, @id_cuenta_actor, @ip_cliente, @ref);
END;
GO

-- 1) Paciente con cuenta creado por recepcion: nace con la marca (misma definicion que 016 salvo esa columna) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_paciente_recepcion_con_referencia
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @curp varchar(100),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @correo_contacto nvarchar(4000) = NULL,
    @correo_acceso nvarchar(4000) = NULL,
    @hash_contrasena varchar(8000) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @hoy date, @rc int, @recurso nvarchar(255), @id_paciente int, @id_cuenta int, @id_actor int, @rol varchar(20), @id_sesion bigint;
    DECLARE @existente int, @cuenta_existente int, @nac_existente date, @con_vinculo bit, @numero int, @mensaje nvarchar(2048), @con_cuenta bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @correo_acceso = LOWER(NULLIF(LTRIM(RTRIM(@correo_acceso)), N''));
        SET @correo_contacto = LOWER(NULLIF(LTRIM(RTRIM(@correo_contacto)), N''));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @genero = NULLIF(LTRIM(RTRIM(@genero)), '');
        SET @con_cuenta = CASE WHEN @correo_acceso IS NOT NULL OR @hash_contrasena IS NOT NULL THEN 1 ELSE 0 END;
        SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60 OR @fecha_nacimiento IS NULL OR @fecha_nacimiento > @hoy OR @fecha_nacimiento < '1900-01-01'
           OR @curp IS NULL OR LEN(@curp) <> 18 OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR (@genero IS NOT NULL AND @genero NOT IN ('female', 'male', 'other', 'undisclosed'))
           OR (@correo_contacto IS NOT NULL AND (LEN(@correo_contacto) > 254 OR LEN(@correo_contacto) - LEN(REPLACE(@correo_contacto, N'@', N'')) <> 1 OR @correo_contacto NOT LIKE N'_%@_%._%' OR @correo_contacto COLLATE Latin1_General_BIN2 LIKE N'% %'))
           OR (@con_cuenta = 1 AND (@correo_acceso IS NULL OR LEN(@correo_acceso) > 254 OR @correo_acceso COLLATE Latin1_General_BIN2 LIKE N'%[' + NCHAR(1) + N'-' + NCHAR(32) + NCHAR(127) + NCHAR(160) + NCHAR(8203) + NCHAR(65279) + N']%'
                OR LEN(@correo_acceso) - LEN(REPLACE(@correo_acceso, N'@', N'')) <> 1 OR @correo_acceso NOT LIKE N'_%@_%._%'
                OR @hash_contrasena IS NULL OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'))
            THROW 51009, N'Los datos del paciente no son válidos.', 1;
        IF dbo.fn_edad_paciente(@fecha_nacimiento, @hoy) < 18 THROW 51062, N'Recepción registra aquí solo adultos; un menor se agrega con su tutor.', 1;
        BEGIN TRANSACTION;
        SET @recurso = N'registro_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        IF @con_cuenta = 1
        BEGIN
            SET @recurso = N'correo_' + CONVERT(nvarchar(64), HASHBYTES('SHA2_256', @correo_acceso), 2);
            EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        END;
        -- La sesion de la recepcionista sigue vigente bajo los candados xd
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        SELECT @existente = p.id_paciente, @cuenta_existente = p.id_cuenta_usuario, @nac_existente = p.fecha_nacimiento,
               @con_vinculo = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = p.id_paciente) THEN 1 ELSE 0 END
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.curp = @curp;
        IF @existente IS NOT NULL
        BEGIN
            IF @cuenta_existente IS NOT NULL THROW 51060, N'Ya existe una cuenta de paciente ligada a esta CURP.', 1;
            IF @con_vinculo = 1 AND dbo.fn_edad_paciente(@nac_existente, @hoy) >= 18 THROW 51061, N'Esta CURP pertenece a un menor que ya es adulto; debe activar su cuenta.', 1;
            THROW 51065, N'Este paciente ya está registrado.', 1;
        END;
        IF @con_cuenta = 1
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @correo_acceso) THROW 51078, N'Ya existe una cuenta con este correo.', 1;
            INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, debe_cambiar_contrasena)
            SELECT r.id_rol, @correo_acceso, NULL, @hash_contrasena, 1, @ref, 1 FROM dbo.rol AS r WHERE r.codigo = 'patient';
            SET @id_cuenta = SCOPE_IDENTITY();
        END;
        INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
        VALUES (@id_cuenta, @nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @genero, @curp, @correo_contacto, @telefono, @id_actor, @ref);
        SET @id_paciente = SCOPE_IDENTITY();
        IF @id_cuenta IS NOT NULL
            INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
            VALUES (@id_cuenta, @id_paciente, 'account_created', 'receptionist', @id_actor, @ip_cliente, @ref);
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_paciente, 'record_registered', 'receptionist', @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_paciente AS patientId, @id_cuenta AS accountId, @con_cuenta AS hasAccount,
               @nombre + N' ' + @apellido_paterno + ISNULL(N' ' + @apellido_materno, N'') AS fullName;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_paciente_curp%' THROW 51065, N'Este paciente ya está registrado.', 1;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_cuenta_usuario_correo_acceso%' THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        THROW;
    END CATCH;
END;
GO

-- 3) El cambio propio limpia la marca en el mismo UPDATE que guarda el hash nuevo (misma definicion que 024 salvo esa columna) xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_contrasena_propia_con_referencia
    @hash_token binary(32),
    @hash_actual_verificado varchar(8000),
    @hash_nuevo varchar(8000),
    @revocar_otras bit = 1,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_cuenta int, @rol varchar(20), @id_sesion bigint, @hash_guardado varchar(255);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @hash_actual_verificado IS NULL OR @hash_nuevo IS NULL OR @hash_nuevo NOT LIKE '$argon2id$%' OR LEN(@hash_nuevo) > 255 OR @revocar_otras IS NULL
            THROW 51009, N'Datos de cambio de contraseña no válidos.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_cuenta OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        BEGIN TRANSACTION;
        SELECT @hash_guardado = hash_contrasena FROM dbo.cuenta_usuario WITH (UPDLOCK, HOLDLOCK) WHERE id_cuenta_usuario = @id_cuenta;
        -- La sesion pudo cerrarse entre la resolucion y el candado xd
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_sesion_usuario = @id_sesion AND fecha_revocacion IS NULL)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        IF @hash_guardado IS NULL OR @hash_guardado COLLATE Latin1_General_BIN2 <> @hash_actual_verificado COLLATE Latin1_General_BIN2
            THROW 51077, N'La contraseña cambió mientras se procesaba la solicitud. Intente de nuevo.', 1;
        -- Las otras sesiones se revocan ANTES de tomar X sobre la cuenta, como en la baja (024): el lector va sesion -> cuenta xd
        IF @revocar_otras = 1
            EXEC dbo.usp_revocar_sesiones_cuenta @id_cuenta = @id_cuenta, @motivo = 'password_changed', @fecha_referencia = @ref, @excepto_sesion = @id_sesion;
        UPDATE dbo.cuenta_usuario SET hash_contrasena = @hash_nuevo, debe_cambiar_contrasena = 0 WHERE id_cuenta_usuario = @id_cuenta;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, tipo_actor, id_cuenta_actor, fecha_registro)
        VALUES (@id_cuenta, 'password_changed', @rol, @id_cuenta, @ref);
        SELECT @ref AS changedAt;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- 4) El actor de la sesion lleva la marca (misma definicion que 013 salvo la columna mustChangePassword) xd
CREATE OR ALTER PROCEDURE dbo.usp_leer_actor_sesion
    @id_cuenta int,
    @id_sesion bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @id_sesion AS sessionId,
           cu.id_cuenta_usuario AS accountId,
           r.codigo AS role,
           cu.identificador_institucional AS identifier,
           COALESCE(CASE WHEN d.id_doctor IS NOT NULL THEN dbo.fn_nombre_doctor(d.id_doctor) END,
                    e.nombre + N' ' + e.apellido_paterno,
                    p.nombre + N' ' + p.apellido_paterno,
                    t.nombre + N' ' + t.apellido_paterno,
                    r.nombre) AS displayName,
           p.id_paciente AS patientId,
           e.id_empleado AS employeeId,
           d.id_doctor AS doctorId,
           cu.debe_cambiar_contrasena AS mustChangePassword
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    LEFT JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
    LEFT JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    LEFT JOIN dbo.paciente AS p ON p.id_cuenta_usuario = cu.id_cuenta_usuario
    LEFT JOIN dbo.tutor AS t ON t.id_cuenta_usuario = cu.id_cuenta_usuario
    WHERE cu.id_cuenta_usuario = @id_cuenta;

    DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
    SELECT x.patientId, x.name, x.birthDate, x.isOwn, x.isMinor
    FROM (
        SELECT p.id_paciente AS patientId,
               p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS name,
               CONVERT(char(10), p.fecha_nacimiento, 23) AS birthDate,
               CAST(1 AS bit) AS isOwn,
               CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor
        FROM dbo.paciente AS p
        WHERE p.id_cuenta_usuario = @id_cuenta
        UNION ALL
        SELECT p.id_paciente,
               p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''),
               CONVERT(char(10), p.fecha_nacimiento, 23),
               CAST(0 AS bit),
               CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit)
        FROM dbo.paciente_tutor AS pt
        JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
        JOIN dbo.paciente AS p ON p.id_paciente = pt.id_paciente
        WHERE pt.activo = 1 AND t.id_cuenta_usuario = @id_cuenta
    ) AS x
    ORDER BY x.isOwn DESC, x.patientId;
END;
GO

PRINT N'033_cambio_contrasena_obligatorio: aplicada';
GO
