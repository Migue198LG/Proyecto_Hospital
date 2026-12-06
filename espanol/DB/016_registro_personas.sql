/*
  016_registro_personas.sql xd
  Registro de personas (SPEC-010 y SPEC-011, modulos M1/M2): autoalta del paciente, alta de pacientes por recepcion, alta de personal con su cuenta
  (doctor, recepcionista, cajero; tecnico sin cuenta), listas de recepcion y baja de medico con revision de citas (REC-35) xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER y no hay cambios de esquema xd
  Errores nuevos (bloque 51060 a 51074 de M0): 51060 ya existe una cuenta de paciente ligada a esa CURP, 51061 la CURP es de un menor que tuvo vinculo de
  tutor (ACC-07: "Active su cuenta"), 51062 el registro es de adultos, 51063 la CURP ya esta registrada por recepcion sin cuenta (lectura PROVISIONAL de P-31:
  se rechaza y se envia a recepcion, nunca se crea una segunda fila), 51064 CURP, numero de empleado o cedula repetidos, 51065 el paciente ya esta registrado
  (recepcion), 51066 la baja del medico se rechaza porque tiene citas asignadas (REC-35; los folios van en el mensaje), 51067 laboratorio no valido para un
  tecnico (REC-38), 51068 la secuencia del identificador institucional se agoto; 51009, 51008, 51010, 51075, 51078 y 51079 se reusan xd
  Lecturas PROVISIONALES (el dueno autorizo construir sobre ellas, plan del 2026-12-05 seccion 6): Q-10 la CURP admite H, M o X como letra de sexo (el CHECK
  vigente); C-04 el nombre va en tres campos (nombre, apellido paterno, apellido materno); P-31 el paciente inicia sesion con su correo y una CURP de un
  adulto registrado por recepcion sin cuenta no se liga sola; Q-11 y P-02 la contrasena inicial de una cuenta de personal la genera el servidor, se
  devuelve una sola vez a quien crea la cuenta y la base solo recibe su hash Argon2id; P-10 contrasena de 8 a 256 caracteres (validada en la aplicacion) xd
  Reglas: D-27 (el identificador lo genera el sistema y es inmutable), D-33 y D-84 (el tecnico no tiene cuenta y pertenece a un laboratorio), D-35 y D-47
  (recepcion registra pacientes, medicos, recepcionistas, tecnicos y cajeros; el administrador crea cuentas de recepcionista; nadie crea un
  administrador), D-51 (la aplicacion solo ejecuta procedimientos y lee vistas), D-60 (CURP primero, luego el correo), D-71 (ningun cambio de rol), D-88
  (Argon2id se calcula en la aplicacion; aqui solo se guarda el hash) xd
  D-116 (dueno): la baja de un medico se rechaza (51066) mientras tenga citas en estado efectivo 1 o 2 (D-91); no se borra nada; la regla exacta es
  PROVISIONAL hasta que el dueno la confirme. Por orden del dueno el alta y la baja de medico son el alcance firme de este modulo; el alta del resto del personal, de
  pacientes por recepcion y la autoalta quedan construidas y probadas pero propuestas para recorte xd
  Fuera de esta migracion: horarios (P-03), perfil y salud del paciente, ausencias, menores y tutores, "Active su cuenta" xd
  Contrato con el servidor: los procedimientos publicos se llaman FUERA de una transaccion abierta xd
  Cambio a un objeto existente: usp_cambiar_estado_cuenta_personal_con_referencia (013) se redefine; conserva firma, resultado, permiso y guardas, y la
  baja de un medico deja de ser 51079 fijo para revisar sus citas (51066) y, sin citas, desactivar la cuenta, el empleado y el medico xd
  Interno que no llega a la aplicacion: usp_crear_cuenta_personal (no se concede) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Funciones xd
-- ============================================================ xd

-- Citas que impiden dar de baja a un medico (D-116, REC-35; PROVISIONAL hasta que el dueno confirme la regla exacta): las que tienen estado 1 o 2 segun el
-- estado efectivo de D-91 (fn_estado_efectivo_cita), de modo que una cita ya vencida (3) o ya "No acudio" (7) no bloquea aunque el barrido aun no la escriba xd
CREATE OR ALTER FUNCTION dbo.fn_bloqueos_baja_doctor (@id_doctor int, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT c.id_cita AS idCita, c.folio AS folio
    FROM dbo.cita AS c
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @referencia_utc) AS ef
    WHERE c.id_doctor = @id_doctor AND ef.id_estado IN (1, 2)
);
GO

-- ============================================================ xd
-- Cuentas de personal (interno) xd
-- ============================================================ xd

-- Crea la cuenta de un empleado ya insertado: genera el identificador institucional (D-27) con la secuencia de su rol, guarda el hash y escribe
-- account_created e identifier_issued. Interno, se llama dentro de la transaccion del alta (no se concede); el hash lo calculo la aplicacion xd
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
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion)
    VALUES (@id_rol, NULL, @identificador, @hash_contrasena, 1, @ref);
    SET @id_cuenta = SCOPE_IDENTITY();
    UPDATE dbo.empleado SET id_cuenta_usuario = @id_cuenta WHERE id_empleado = @id_empleado;
    INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
    VALUES (@id_cuenta, @id_empleado, 'account_created', @codigo_rol, @tipo_actor, @id_cuenta_actor, @ip_cliente, @ref),
           (@id_cuenta, @id_empleado, 'identifier_issued', @identificador, @tipo_actor, @id_cuenta_actor, @ip_cliente, @ref);
END;
GO

-- ============================================================ xd
-- Autoalta del paciente (UI-C02, SPEC-010 conducta 1 y 2) xd
-- ============================================================ xd

-- El paciente adulto se da de alta a si mismo. La CURP va primero (D-60), luego el correo; candados registro_curp_<CURP> y correo_<SHA-256> (orden publicado
-- por 013). No inicia sesion. Un CURP de un menor que tuvo vinculo de tutor es 51061 (ACC-07) o 51062 si sigue siendo menor; la CURP de un adulto registrado
-- por recepcion sin cuenta es 51063 (P-31 provisional) y no escribe nada. Salud y alergias del formulario quedan fuera de esta migracion xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_paciente_con_cuenta_con_referencia
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @curp varchar(100),
    @correo nvarchar(4000),
    @hash_contrasena varchar(8000),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @hoy date, @rc int, @recurso nvarchar(255), @id_paciente int, @id_cuenta int, @numero int, @mensaje nvarchar(2048);
    DECLARE @existente int, @cuenta_existente int, @nac_existente date, @con_vinculo bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @correo = LOWER(LTRIM(RTRIM(@correo)));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @genero = NULLIF(LTRIM(RTRIM(@genero)), '');
        SET @hoy = CAST(dbo.fn_hora_local(ISNULL(@fecha_referencia, SYSUTCDATETIME())) AS date);
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60 OR @fecha_nacimiento IS NULL OR @fecha_nacimiento > @hoy OR @fecha_nacimiento < '1900-01-01'
           OR @curp IS NULL OR LEN(@curp) <> 18 OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR @correo IS NULL OR LEN(@correo) = 0 OR LEN(@correo) > 254 OR @correo COLLATE Latin1_General_BIN2 LIKE N'%[' + NCHAR(1) + N'-' + NCHAR(32) + NCHAR(127) + NCHAR(160) + NCHAR(8203) + NCHAR(65279) + N']%'
           OR LEN(@correo) - LEN(REPLACE(@correo, N'@', N'')) <> 1 OR @correo NOT LIKE N'_%@_%._%'
           OR @hash_contrasena IS NULL OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR (@genero IS NOT NULL AND @genero NOT IN ('female', 'male', 'other', 'undisclosed'))
            THROW 51009, N'Los datos del registro no son válidos.', 1;
        IF dbo.fn_edad_paciente(@fecha_nacimiento, @hoy) < 18 THROW 51062, N'El registro es para adultos; un menor lo agrega su tutor.', 1;
        BEGIN TRANSACTION;
        SET @recurso = N'registro_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'correo_' + CONVERT(nvarchar(64), HASHBYTES('SHA2_256', @correo), 2);
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        -- D-60: la CURP primero xd
        SELECT @existente = p.id_paciente, @cuenta_existente = p.id_cuenta_usuario, @nac_existente = p.fecha_nacimiento,
               @con_vinculo = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = p.id_paciente) THEN 1 ELSE 0 END
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.curp = @curp;
        IF @existente IS NOT NULL
        BEGIN
            IF @cuenta_existente IS NOT NULL THROW 51060, N'Ya existe una cuenta de paciente ligada a esta CURP.', 1;
            IF @con_vinculo = 1
            BEGIN
                IF dbo.fn_edad_paciente(@nac_existente, @hoy) >= 18 THROW 51061, N'Esta CURP pertenece a un menor que ya es adulto; active su cuenta.', 1;
                THROW 51062, N'El registro es para adultos; un menor lo agrega su tutor.', 1;
            END;
            THROW 51063, N'Esta CURP ya está registrada en recepción sin cuenta; acuda a recepción.', 1;
        END;
        IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @correo) THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion)
        SELECT r.id_rol, @correo, NULL, @hash_contrasena, 1, @ref FROM dbo.rol AS r WHERE r.codigo = 'patient';
        SET @id_cuenta = SCOPE_IDENTITY();
        INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, telefono, id_cuenta_registro, fecha_creacion)
        VALUES (@id_cuenta, @nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @genero, @curp, @telefono, @id_cuenta, @ref);
        SET @id_paciente = SCOPE_IDENTITY();
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_paciente, 'account_created', 'patient', @id_cuenta, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_cuenta AS accountId, @id_paciente AS patientId;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_paciente_curp%' THROW 51060, N'Ya existe una cuenta de paciente ligada a esta CURP.', 1;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_cuenta_usuario_correo_acceso%' THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_paciente_con_cuenta
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @curp varchar(100),
    @correo nvarchar(4000),
    @hash_contrasena varchar(8000),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_paciente_con_cuenta_con_referencia @nombre = @nombre, @apellido_paterno = @apellido_paterno, @apellido_materno = @apellido_materno,
        @fecha_nacimiento = @fecha_nacimiento, @curp = @curp, @correo = @correo, @hash_contrasena = @hash_contrasena, @telefono = @telefono,
        @genero = @genero, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Alta de pacientes por recepcion (REC-03; SPEC-011 conducta 1) xd
-- ============================================================ xd

-- Recepcion registra un paciente adulto, con cuenta (correo de acceso y hash de la contrasena inicial) o sin ella. La CURP va primero (D-60): con cuenta
-- 51060, de un menor que tuvo vinculo 51061 (ACC-07), de un paciente de recepcion sin cuenta 51065; el correo repetido es 51078. Los menores (tutor, REC-17)
-- quedan fuera: 51062. El actor sale de la sesion y debe ser una recepcionista activa xd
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
            INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion)
            SELECT r.id_rol, @correo_acceso, NULL, @hash_contrasena, 1, @ref FROM dbo.rol AS r WHERE r.codigo = 'patient';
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
CREATE OR ALTER PROCEDURE dbo.usp_registrar_paciente_recepcion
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
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_paciente_recepcion_con_referencia @hash_token = @hash_token, @nombre = @nombre, @apellido_paterno = @apellido_paterno,
        @apellido_materno = @apellido_materno, @fecha_nacimiento = @fecha_nacimiento, @curp = @curp, @telefono = @telefono, @genero = @genero,
        @correo_contacto = @correo_contacto, @correo_acceso = @correo_acceso, @hash_contrasena = @hash_contrasena, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Alta de personal con cuenta (SPEC-011 conducta 5; D-35, D-47) xd
-- ============================================================ xd

-- Registra un empleado con su cuenta y devuelve su identificador institucional. Recepcion registra doctores, recepcionistas y cajeros; el administrador
-- solo recepcionistas (D-47); nadie crea un administrador (51079). Un doctor lleva especialidad activa y cedula (51008 si la especialidad esta inactiva o no
-- existe). El hash de la contrasena inicial lo calculo la aplicacion y la contrasena solo se devuelve a quien crea la cuenta xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_empleado_con_referencia
    @hash_token binary(32),
    @codigo_rol varchar(20),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @curp varchar(100),
    @numero_empleado varchar(100),
    @fecha_contratacion date,
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(100) = NULL,
    @id_especialidad smallint = NULL,
    @cedula_profesional varchar(100) = NULL,
    @atiende_menores bit = 0,
    @hash_contrasena varchar(8000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @rc int, @id_actor int, @rol varchar(20), @id_sesion bigint, @id_empleado int, @id_cuenta int, @identificador varchar(20);
    DECLARE @numero int, @mensaje nvarchar(2048), @activa bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @codigo_rol IS NULL OR @codigo_rol NOT IN ('doctor', 'receptionist', 'cashier')
           OR NOT ((@rol = 'receptionist') OR (@rol = 'administrator' AND @codigo_rol = 'receptionist'))
            THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @numero_empleado = LTRIM(RTRIM(@numero_empleado));
        SET @correo_contacto = LOWER(NULLIF(LTRIM(RTRIM(@correo_contacto)), N''));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @cedula_profesional = NULLIF(LTRIM(RTRIM(@cedula_profesional)), '');
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60 OR @curp IS NULL OR LEN(@curp) <> 18
           OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR @numero_empleado IS NULL OR LEN(@numero_empleado) = 0 OR LEN(@numero_empleado) > 20
           OR @fecha_contratacion IS NULL OR @fecha_contratacion > CAST(SYSUTCDATETIME() AS date) OR @fecha_contratacion < '1950-01-01'
           OR (@correo_contacto IS NOT NULL AND (LEN(@correo_contacto) > 254 OR LEN(@correo_contacto) - LEN(REPLACE(@correo_contacto, N'@', N'')) <> 1 OR @correo_contacto NOT LIKE N'_%@_%._%' OR @correo_contacto COLLATE Latin1_General_BIN2 LIKE N'% %'))
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR @hash_contrasena IS NULL OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'
           OR (@codigo_rol = 'doctor' AND (@id_especialidad IS NULL OR @cedula_profesional IS NULL OR LEN(@cedula_profesional) > 20 OR @atiende_menores IS NULL))
           OR (@codigo_rol <> 'doctor' AND (@id_especialidad IS NOT NULL OR @cedula_profesional IS NOT NULL OR ISNULL(@atiende_menores, 0) <> 0))
            THROW 51009, N'Los datos del empleado no son válidos.', 1;
        BEGIN TRANSACTION;
        -- Mismo candado con el que la baja de una especialidad revisa sus doctores activos (011) xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        IF @codigo_rol = 'doctor'
        BEGIN
            SELECT @activa = e.activo FROM dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_especialidad = @id_especialidad;
            IF @activa IS NULL OR @activa = 0 THROW 51008, N'La especialidad no existe o está inactiva.', 1;
            IF EXISTS (SELECT 1 FROM dbo.doctor WHERE cedula_profesional = @cedula_profesional) THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        END;
        IF EXISTS (SELECT 1 FROM dbo.empleado WHERE curp = @curp OR numero_empleado = @numero_empleado) THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
        VALUES (NULL, @numero_empleado, @nombre, @apellido_paterno, @apellido_materno, @curp, @fecha_contratacion, @correo_contacto, @telefono, @id_actor, @ref);
        SET @id_empleado = SCOPE_IDENTITY();
        IF @codigo_rol = 'doctor'
            INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo, fecha_creacion)
            VALUES (@id_empleado, @cedula_profesional, @id_especialidad, @id_especialidad, @atiende_menores, 1, @ref);
        EXEC dbo.usp_crear_cuenta_personal @id_cuenta_actor = @id_actor, @tipo_actor = @rol, @id_empleado = @id_empleado, @codigo_rol = @codigo_rol,
            @id_especialidad = @id_especialidad, @hash_contrasena = @hash_contrasena, @ip_cliente = @ip_cliente, @ref = @ref,
            @id_cuenta = @id_cuenta OUTPUT, @identificador = @identificador OUTPUT;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_empleado, 'record_registered', @rol, @id_actor, @ip_cliente, @ref);
        IF @codigo_rol = 'doctor' AND @atiende_menores = 1
            INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
            VALUES (@id_cuenta, @id_empleado, 'attends_minors_set', N'0', N'1', @rol, @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_empleado AS employeeId, @id_cuenta AS accountId, @codigo_rol AS [role], @identificador AS identifier,
               @nombre + N' ' + @apellido_paterno + ISNULL(N' ' + @apellido_materno, N'') AS fullName;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND (@mensaje LIKE N'%uq_empleado%' OR @mensaje LIKE N'%uq_doctor%') THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_empleado
    @hash_token binary(32),
    @codigo_rol varchar(20),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @curp varchar(100),
    @numero_empleado varchar(100),
    @fecha_contratacion date,
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(100) = NULL,
    @id_especialidad smallint = NULL,
    @cedula_profesional varchar(100) = NULL,
    @atiende_menores bit = 0,
    @hash_contrasena varchar(8000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_empleado_con_referencia @hash_token = @hash_token, @codigo_rol = @codigo_rol, @nombre = @nombre, @apellido_paterno = @apellido_paterno,
        @apellido_materno = @apellido_materno, @curp = @curp, @numero_empleado = @numero_empleado, @fecha_contratacion = @fecha_contratacion,
        @correo_contacto = @correo_contacto, @telefono = @telefono, @id_especialidad = @id_especialidad, @cedula_profesional = @cedula_profesional,
        @atiende_menores = @atiende_menores, @hash_contrasena = @hash_contrasena, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- Tecnico: registro de empleado sin cuenta ni identificador, con su laboratorio (D-33, D-84). 'specialty' lleva una especialidad activa distinta de
-- Medicina general (MGE); 'general' es el Laboratorio de Servicios generales (REC-38). Cualquier otra combinacion es 51067 xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_tecnico_con_referencia
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @curp varchar(100),
    @numero_empleado varchar(100),
    @fecha_contratacion date,
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(100) = NULL,
    @tipo_laboratorio varchar(10),
    @id_especialidad smallint = NULL,
    @nota_calificacion nvarchar(4000) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @rc int, @id_actor int, @rol varchar(20), @id_sesion bigint, @id_empleado int, @numero int, @mensaje nvarchar(2048);
    DECLARE @activa bit, @codigo_esp char(3), @nombre_lab nvarchar(100);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @numero_empleado = LTRIM(RTRIM(@numero_empleado));
        SET @correo_contacto = LOWER(NULLIF(LTRIM(RTRIM(@correo_contacto)), N''));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @nota_calificacion = NULLIF(dbo.fn_texto_limpio(@nota_calificacion), N'');
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60 OR @curp IS NULL OR LEN(@curp) <> 18
           OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR @numero_empleado IS NULL OR LEN(@numero_empleado) = 0 OR LEN(@numero_empleado) > 20
           OR @fecha_contratacion IS NULL OR @fecha_contratacion > CAST(SYSUTCDATETIME() AS date) OR @fecha_contratacion < '1950-01-01'
           OR (@correo_contacto IS NOT NULL AND (LEN(@correo_contacto) > 254 OR LEN(@correo_contacto) - LEN(REPLACE(@correo_contacto, N'@', N'')) <> 1 OR @correo_contacto NOT LIKE N'_%@_%._%' OR @correo_contacto COLLATE Latin1_General_BIN2 LIKE N'% %'))
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR LEN(ISNULL(@nota_calificacion, N'')) > 300
            THROW 51009, N'Los datos del técnico no son válidos.', 1;
        IF @tipo_laboratorio IS NULL OR NOT ((@tipo_laboratorio = 'specialty' AND @id_especialidad IS NOT NULL) OR (@tipo_laboratorio = 'general' AND @id_especialidad IS NULL))
            THROW 51067, N'El laboratorio del técnico no es válido.', 1;
        BEGIN TRANSACTION;
        -- Mismo candado con el que la baja de una especialidad cuenta sus tecnicos activos (011) xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        IF @tipo_laboratorio = 'specialty'
        BEGIN
            SELECT @activa = e.activo, @codigo_esp = e.codigo_institucional, @nombre_lab = N'Laboratorio de ' + e.nombre
            FROM dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_especialidad = @id_especialidad;
            IF @activa IS NULL OR @activa = 0 OR @codigo_esp = 'MGE' THROW 51067, N'El laboratorio del técnico no es válido.', 1;
        END
        ELSE SET @nombre_lab = N'Laboratorio de Servicios generales';
        IF EXISTS (SELECT 1 FROM dbo.empleado WHERE curp = @curp OR numero_empleado = @numero_empleado) THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
        VALUES (NULL, @numero_empleado, @nombre, @apellido_paterno, @apellido_materno, @curp, @fecha_contratacion, @correo_contacto, @telefono, @id_actor, @ref);
        SET @id_empleado = SCOPE_IDENTITY();
        INSERT INTO dbo.tecnico (id_tecnico, id_especialidad, nota_calificacion, fecha_creacion)
        VALUES (@id_empleado, CASE WHEN @tipo_laboratorio = 'specialty' THEN @id_especialidad END, @nota_calificacion, @ref);
        INSERT INTO dbo.bitacora_evento_cuenta (id_empleado, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_empleado, 'record_registered', @nombre_lab, 'receptionist', @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_empleado AS employeeId, @nombre + N' ' + @apellido_paterno + ISNULL(N' ' + @apellido_materno, N'') AS fullName, @numero_empleado AS employeeNumber,
               CASE WHEN @tipo_laboratorio = 'specialty' THEN @id_especialidad END AS laboratoryId, @nombre_lab AS laboratory, CAST(1 AS bit) AS active;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_empleado%' THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_tecnico
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @curp varchar(100),
    @numero_empleado varchar(100),
    @fecha_contratacion date,
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(100) = NULL,
    @tipo_laboratorio varchar(10),
    @id_especialidad smallint = NULL,
    @nota_calificacion nvarchar(4000) = NULL,
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_tecnico_con_referencia @hash_token = @hash_token, @nombre = @nombre, @apellido_paterno = @apellido_paterno,
        @apellido_materno = @apellido_materno, @curp = @curp, @numero_empleado = @numero_empleado, @fecha_contratacion = @fecha_contratacion,
        @correo_contacto = @correo_contacto, @telefono = @telefono, @tipo_laboratorio = @tipo_laboratorio, @id_especialidad = @id_especialidad,
        @nota_calificacion = @nota_calificacion, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Baja de medico con revision de citas (REC-35); redefine el procedimiento de 013 xd
-- ============================================================ xd

-- Recepcion desactiva o reactiva cuentas de doctor y cajero a partir de su empleado (D-35; la baja del doctor, D-116). Se conservan la firma, el resultado y las guardas de 013 (sesion,
-- rol receptionist, sin cuenta 51081, destino distinto de doctor o cajero 51079). Nuevo: la DESACTIVACION de un doctor toma agenda_citas y cita_doctor_<id>
-- (el mismo orden que el agendado) y se rechaza con 51066 si fn_bloqueos_baja_doctor devuelve citas (hasta 20 folios en el mensaje); sin citas desactiva la
-- cuenta, el empleado y el doctor y revoca sus sesiones. Nada se borra. La reactivacion y el cajero no toman candados de agenda xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_cuenta_personal_con_referencia
    @hash_token binary(32),
    @id_empleado int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_actor int, @rol varchar(20), @id_cuenta int, @rol_objetivo varchar(20);
    DECLARE @activo bit, @cambiado datetime2(3), @revocadas int, @id_emp_salida int, @rc int, @recurso nvarchar(255), @folios nvarchar(500), @mensaje nvarchar(600);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    IF @id_empleado IS NULL OR @activar IS NULL THROW 51009, N'Datos de estado de cuenta no válidos.', 1;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    SELECT @id_cuenta = e.id_cuenta_usuario, @rol_objetivo = r.codigo
    FROM dbo.empleado AS e
    LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
    LEFT JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE e.id_empleado = @id_empleado;
    IF @id_cuenta IS NULL THROW 51081, N'La cuenta no existe.', 1;
    IF @rol_objetivo NOT IN ('doctor', 'cashier') THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @rol_objetivo = 'doctor' AND @activar = 0
        BEGIN
            EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
            SET @recurso = N'cita_doctor_' + CAST(@id_empleado AS nvarchar(12));
            EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
            -- La referencia se lee despues de los candados (sql-conventions) xd
            SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
            -- Solo si ya esta activo: una baja repetida sigue dando 51080 desde el interno xd
            IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @id_cuenta AND activo = 1)
               AND EXISTS (SELECT 1 FROM dbo.fn_bloqueos_baja_doctor(@id_empleado, @ref))
            BEGIN
                SELECT @folios = STRING_AGG(CAST(b.folio AS nvarchar(30)), N',') WITHIN GROUP (ORDER BY b.folio) FROM (SELECT TOP (20) folio FROM dbo.fn_bloqueos_baja_doctor(@id_empleado, @ref) ORDER BY folio) AS b;
                SET @mensaje = N'El médico tiene citas asignadas y no se puede dar de baja: ' + ISNULL(@folios, N'');
                THROW 51066, @mensaje, 1;
            END;
        END
        ELSE SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_cambiar_estado_cuenta_interno @id_cuenta_objetivo = @id_cuenta, @activar = @activar, @motivo = @motivo, @id_cuenta_actor = @id_actor,
            @ip_cliente = @ip_cliente, @sincronizar_empleado = 1, @fecha_referencia = @ref,
            @r_activo = @activo OUTPUT, @r_cambiado = @cambiado OUTPUT, @r_revocadas = @revocadas OUTPUT, @r_id_empleado = @id_emp_salida OUTPUT;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
    SELECT @id_cuenta AS accountId, @id_empleado AS employeeId, @activo AS isActive, @cambiado AS changedAt, @revocadas AS revokedSessions;
END;
GO

-- ============================================================ xd
-- Listas de recepcion (SELECT; sin datos clinicos, de ventas ni de pagos, RN-14) xd
-- ============================================================ xd

-- Pacientes registrados: contacto y estado; el correo de acceso solo se lee (ACC-09); ni hash ni datos clinicos xd
CREATE OR ALTER VIEW dbo.vw_pacientes_recepcion
AS
SELECT p.id_paciente AS patientId,
       p.nombre AS firstName, p.apellido_paterno AS lastNamePaternal, p.apellido_materno AS lastNameMaternal,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS fullName,
       CONVERT(char(10), p.fecha_nacimiento, 23) AS birthDate, p.genero AS gender, p.curp AS curp, p.telefono AS phone, p.correo_contacto AS contactEmail,
       CAST(CASE WHEN p.id_cuenta_usuario IS NULL THEN 0 ELSE 1 END AS bit) AS hasAccount,
       CAST(CASE WHEN p.activo = 1 AND ISNULL(cu.activo, 1) = 1 THEN 1 ELSE 0 END AS bit) AS isActive,
       p.fecha_creacion AS createdAt
FROM dbo.paciente AS p
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario;
GO

-- Personal que recepcion administra: doctores, recepcionistas, cajeros y tecnicos (no administradores, D-35). identifier es nulo en los tecnicos xd
CREATE OR ALTER VIEW dbo.vw_personal_recepcion
AS
SELECT e.id_empleado AS employeeId,
       CASE WHEN t.id_tecnico IS NOT NULL THEN 'technician' ELSE r.codigo END AS kind,
       e.nombre AS firstName, e.apellido_paterno AS lastNamePaternal, e.apellido_materno AS lastNameMaternal,
       e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS fullName,
       e.numero_empleado AS employeeNumber, e.curp AS curp, CONVERT(char(10), e.fecha_contratacion, 23) AS hireDate,
       e.correo_contacto AS contactEmail, e.telefono AS phone, cu.identificador_institucional AS identifier,
       CAST(CASE WHEN e.activo = 1 AND ISNULL(cu.activo, 1) = 1 THEN 1 ELSE 0 END AS bit) AS active,
       d.id_especialidad AS specialtyId, sp.nombre AS specialty, d.cedula_profesional AS professionalLicense, d.atiende_menores AS attendsMinors,
       t.id_especialidad AS laboratoryId,
       CASE WHEN t.id_tecnico IS NULL THEN NULL WHEN t.id_especialidad IS NULL THEN N'Laboratorio de Servicios generales' ELSE N'Laboratorio de ' + st.nombre END AS laboratory,
       e.fecha_creacion AS createdAt
FROM dbo.empleado AS e
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
LEFT JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
LEFT JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
LEFT JOIN dbo.especialidad AS sp ON sp.id_especialidad = d.id_especialidad
LEFT JOIN dbo.tecnico AS t ON t.id_tecnico = e.id_empleado
LEFT JOIN dbo.especialidad AS st ON st.id_especialidad = t.id_especialidad
WHERE t.id_tecnico IS NOT NULL OR r.codigo IN ('doctor', 'receptionist', 'cashier');
GO

-- ============================================================ xd
-- Permisos (D-51): solo EXECUTE sobre los envoltorios y SELECT sobre las vistas xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_paciente_con_cuenta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_paciente_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_empleado TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_tecnico TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_pacientes_recepcion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_personal_recepcion TO rol_portal_paciente;
-- usp_cambiar_estado_cuenta_personal ya esta concedido en 013; redefinir su _con_referencia no cambia permisos xd
GO
PRINT N'016_registro_personas: aplicada';
GO
