/*
  044_registro_cliente_sin_cuenta.sql
  Recepción registra a un cliente sin cuenta nuevo desde «Compra de servicios» (UI-R07, D-58, D-70): primero lo busca por nombre y, si no aparece,
  lo registra aquí. No crea cuenta. Un adulto deja un solo medio de contacto (teléfono o correo); un menor se registra solo con su tutor presente,
  que también deja nombre, género, fecha de nacimiento, parentesco y un solo medio de contacto (el menor puede no dejar contacto propio).
  Si ya existe un cliente sin cuenta con el mismo nombre completo y fecha de nacimiento, no se duplica: error 51370 y recepción lo elige de la búsqueda.
  Crea dbo.usp_registrar_cliente_sin_cuenta_con_referencia y su envoltorio dbo.usp_registrar_cliente_sin_cuenta. Se puede volver a correr.
  No cambia tablas ni columnas; agrega el permiso EXECUTE del envoltorio para la aplicación.
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Registra al cliente sin cuenta (y a su tutor si es menor) con la sesión de la recepcionista; devuelve customerId y fullName
CREATE OR ALTER PROCEDURE dbo.usp_registrar_cliente_sin_cuenta_con_referencia
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @genero varchar(100),
    @fecha_nacimiento date,
    @telefono varchar(100) = NULL,
    @correo_contacto nvarchar(4000) = NULL,
    @tutor_nombre nvarchar(4000) = NULL,
    @tutor_apellido_paterno nvarchar(4000) = NULL,
    @tutor_apellido_materno nvarchar(4000) = NULL,
    @tutor_genero varchar(100) = NULL,
    @tutor_fecha_nacimiento date = NULL,
    @tutor_telefono varchar(100) = NULL,
    @tutor_correo nvarchar(4000) = NULL,
    @parentesco nvarchar(4000) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @hoy date, @rc int, @recurso nvarchar(255), @id_actor int, @rol varchar(20), @id_sesion bigint;
    DECLARE @menor bit, @con_tutor bit, @id_tutor int, @id_cliente int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        -- Limpieza: espacios de sobra fuera; vacío es NULL
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @genero = NULLIF(LTRIM(RTRIM(@genero)), '');
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @correo_contacto = LOWER(NULLIF(LTRIM(RTRIM(@correo_contacto)), N''));
        SET @tutor_nombre = NULLIF(dbo.fn_texto_limpio(@tutor_nombre), N'');
        SET @tutor_apellido_paterno = NULLIF(dbo.fn_texto_limpio(@tutor_apellido_paterno), N'');
        SET @tutor_apellido_materno = NULLIF(dbo.fn_texto_limpio(@tutor_apellido_materno), N'');
        SET @tutor_genero = NULLIF(LTRIM(RTRIM(@tutor_genero)), '');
        SET @tutor_telefono = NULLIF(LTRIM(RTRIM(@tutor_telefono)), '');
        SET @tutor_correo = LOWER(NULLIF(LTRIM(RTRIM(@tutor_correo)), N''));
        SET @parentesco = NULLIF(dbo.fn_texto_limpio(@parentesco), N'');
        SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
        SET @con_tutor = CASE WHEN COALESCE(@tutor_nombre, @tutor_apellido_paterno, @tutor_apellido_materno, @tutor_genero, @tutor_telefono, @tutor_correo, @parentesco) IS NOT NULL
                                   OR @tutor_fecha_nacimiento IS NOT NULL THEN 1 ELSE 0 END;
        -- Forma de la persona (51009)
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60
           OR @genero IS NULL OR @genero NOT IN ('female', 'male', 'other', 'undisclosed')
           OR @fecha_nacimiento IS NULL OR @fecha_nacimiento > @hoy OR @fecha_nacimiento < '1900-01-01'
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR (@correo_contacto IS NOT NULL AND (LEN(@correo_contacto) > 254 OR LEN(@correo_contacto) - LEN(REPLACE(@correo_contacto, N'@', N'')) <> 1
               OR @correo_contacto NOT LIKE N'_%@_%._%' OR @correo_contacto COLLATE Latin1_General_BIN2 LIKE N'% %'))
            THROW 51009, N'Los datos del cliente no son válidos.', 1;
        IF @telefono IS NOT NULL AND @correo_contacto IS NOT NULL THROW 51009, N'Deje un solo medio de contacto: teléfono o correo.', 1;
        SET @menor = CASE WHEN dbo.fn_edad_paciente(@fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END;
        -- Un adulto: sin tutor y con un medio de contacto. Un menor: con su tutor presente (D-70)
        IF @menor = 0 AND @con_tutor = 1 THROW 51371, N'Un cliente adulto se registra sin tutor.', 1;
        IF @menor = 0 AND @telefono IS NULL AND @correo_contacto IS NULL THROW 51009, N'Escriba un medio de contacto: teléfono o correo.', 1;
        IF @menor = 1 AND @con_tutor = 0 THROW 51371, N'Un menor se registra solo con su tutor presente: escriba los datos del tutor.', 1;
        IF @menor = 1 AND (@tutor_nombre IS NULL OR LEN(@tutor_nombre) > 60 OR @tutor_apellido_paterno IS NULL OR LEN(@tutor_apellido_paterno) > 60
           OR LEN(ISNULL(@tutor_apellido_materno, N'')) > 60
           OR @tutor_genero IS NULL OR @tutor_genero NOT IN ('female', 'male', 'other', 'undisclosed')
           OR @tutor_fecha_nacimiento IS NULL OR @tutor_fecha_nacimiento > @hoy OR @tutor_fecha_nacimiento < '1900-01-01'
           OR @parentesco IS NULL OR LEN(@parentesco) > 40
           OR (@tutor_telefono IS NOT NULL AND (LEN(@tutor_telefono) > 20 OR @tutor_telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR (@tutor_correo IS NOT NULL AND (LEN(@tutor_correo) > 254 OR LEN(@tutor_correo) - LEN(REPLACE(@tutor_correo, N'@', N'')) <> 1
               OR @tutor_correo NOT LIKE N'_%@_%._%' OR @tutor_correo COLLATE Latin1_General_BIN2 LIKE N'% %')))
            THROW 51009, N'Los datos del tutor no son válidos.', 1;
        IF @menor = 1 AND (CASE WHEN @tutor_telefono IS NULL THEN 0 ELSE 1 END) + (CASE WHEN @tutor_correo IS NULL THEN 0 ELSE 1 END) <> 1
            THROW 51009, N'El tutor deja un solo medio de contacto: teléfono o correo.', 1;
        IF @menor = 1 AND dbo.fn_edad_paciente(@tutor_fecha_nacimiento, @hoy) < 18 THROW 51371, N'El tutor debe ser mayor de edad.', 1;
        BEGIN TRANSACTION;
        -- Un candado por persona (nombre completo y fecha de nacimiento) evita registrar dos veces al mismo cliente a la vez
        SET @recurso = N'cliente_sin_cuenta_' + CONVERT(nvarchar(64), HASHBYTES('SHA2_256',
            CONCAT(UPPER(@nombre), N'|', UPPER(@apellido_paterno), N'|', UPPER(ISNULL(@apellido_materno, N'')), N'|', CONVERT(char(10), @fecha_nacimiento, 23))), 2);
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        -- La sesión de la recepcionista sigue vigente bajo el candado
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        -- Mismo nombre completo y fecha de nacimiento, sin importar mayúsculas ni acentos: ya existe
        IF EXISTS (SELECT 1 FROM dbo.cliente_sin_cuenta AS c WITH (UPDLOCK, HOLDLOCK)
                   WHERE c.fecha_nacimiento = @fecha_nacimiento
                     AND c.nombre COLLATE Latin1_General_CI_AI = @nombre COLLATE Latin1_General_CI_AI
                     AND c.apellido_paterno COLLATE Latin1_General_CI_AI = @apellido_paterno COLLATE Latin1_General_CI_AI
                     AND ISNULL(c.apellido_materno, N'') COLLATE Latin1_General_CI_AI = ISNULL(@apellido_materno, N'') COLLATE Latin1_General_CI_AI)
            THROW 51370, N'Este cliente ya está registrado: búsquelo por su nombre y elíjalo.', 1;
        IF @menor = 1
        BEGIN
            INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
            VALUES (NULL, @tutor_nombre, @tutor_apellido_paterno, @tutor_apellido_materno, @tutor_fecha_nacimiento, @tutor_genero, @tutor_correo, @tutor_telefono, @id_actor, @ref);
            SET @id_tutor = SCOPE_IDENTITY();
        END;
        INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, apellido_materno, genero, fecha_nacimiento, telefono, correo_contacto, id_tutor, parentesco_tutor, id_cuenta_registro, fecha_creacion)
        VALUES (@nombre, @apellido_paterno, @apellido_materno, @genero, @fecha_nacimiento, @telefono, @correo_contacto, @id_tutor,
                CASE WHEN @menor = 1 THEN @parentesco END, @id_actor, @ref);
        SET @id_cliente = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
        SELECT @id_cliente AS customerId, @nombre + N' ' + @apellido_paterno + ISNULL(N' ' + @apellido_materno, N'') AS fullName, @menor AS isMinor;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Envoltorio que llama la aplicación (sin fecha de referencia)
CREATE OR ALTER PROCEDURE dbo.usp_registrar_cliente_sin_cuenta
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @genero varchar(100),
    @fecha_nacimiento date,
    @telefono varchar(100) = NULL,
    @correo_contacto nvarchar(4000) = NULL,
    @tutor_nombre nvarchar(4000) = NULL,
    @tutor_apellido_paterno nvarchar(4000) = NULL,
    @tutor_apellido_materno nvarchar(4000) = NULL,
    @tutor_genero varchar(100) = NULL,
    @tutor_fecha_nacimiento date = NULL,
    @tutor_telefono varchar(100) = NULL,
    @tutor_correo nvarchar(4000) = NULL,
    @parentesco nvarchar(4000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_cliente_sin_cuenta_con_referencia @hash_token = @hash_token, @nombre = @nombre, @apellido_paterno = @apellido_paterno,
        @apellido_materno = @apellido_materno, @genero = @genero, @fecha_nacimiento = @fecha_nacimiento, @telefono = @telefono, @correo_contacto = @correo_contacto,
        @tutor_nombre = @tutor_nombre, @tutor_apellido_paterno = @tutor_apellido_paterno, @tutor_apellido_materno = @tutor_apellido_materno,
        @tutor_genero = @tutor_genero, @tutor_fecha_nacimiento = @tutor_fecha_nacimiento, @tutor_telefono = @tutor_telefono, @tutor_correo = @tutor_correo,
        @parentesco = @parentesco, @fecha_referencia = NULL;
END;
GO

GRANT EXECUTE ON OBJECT::dbo.usp_registrar_cliente_sin_cuenta TO rol_portal_paciente;
GO
