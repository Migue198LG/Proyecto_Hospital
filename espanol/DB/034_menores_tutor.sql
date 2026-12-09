/*
  034_menores_tutor.sql xd
  «Mis menores» del portal del paciente (UI-P12): listar, agregar o volver a vincular por CURP y desvincular un menor (D-34, D-67, D-133). Errores 51250 a 51259 xd
  No cambia el esquema: usa dbo.paciente, dbo.tutor y dbo.paciente_tutor (001), cuyo indice uq_paciente_tutor_activo ya garantiza un solo vinculo activo por
  menor. No redefine ningun objeto existente. Se puede volver a correr (CREATE OR ALTER, GRANT) xd
  Reglas que aplica:
  - solo una cuenta de paciente activa; su fila de tutor se crea en la primera vinculacion, con el nombre y la fecha de nacimiento de su propio paciente;
  - la CURP es obligatoria y con formato (51250), y debe ser de alguien menor de 18 a la fecha local (51251), segun la fecha de nacimiento escrita o la registrada;
  - una CURP sin paciente crea el paciente menor (sin cuenta) y su vinculo; una CURP con paciente solo se vuelve a vincular si ese paciente tuvo antes un
    vinculo con esta misma cuenta, terminado por desvinculacion, y si la fecha de nacimiento escrita coincide con la registrada (51254); los datos registrados
    no se cambian aqui (los corrige recepcion);
  - un menor con vinculo activo con otro tutor da 51252; con esta cuenta, 51253; un paciente con cuenta propia o al que esta cuenta nunca tuvo vinculado da
    51255 ("nadie mas puede vincular un expediente existente desde el portal", D-67), sin revelar si existe;
  - solo el tutor del vinculo activo desvincula (D-133): cualquier otra cuenta, o un paciente sin vinculo activo con ella, da 51256, igual que uno inexistente;
    el vinculo queda con activo = 0, fecha y cuenta de desvinculacion y motivo_fin 'unlinked'; el expediente y el historial no se tocan;
  - un tutor que ya cumplio 18 lo sigue viendo hasta que cree su cuenta (D-34); el fin automatico al activarla (motivo 'adult_account_linked', D-45) no es de aqui.
  Errores: 51250 datos invalidos, 51251 mayor de edad, 51252 vinculado a otro tutor, 51253 ya vinculado a esta cuenta, 51254 la fecha de nacimiento no coincide,
  51255 la CURP no se puede vincular desde el portal, 51256 menor no vinculado a esta cuenta, 51257 carrera por la misma CURP; 51258 y 51259 quedan sin usar.
  Se reusa 51082 (sin acceso, 013). Depende de 001, 003 (fn_hora_local, fn_edad_paciente) y 011 (fn_texto_limpio) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Lectura: menores vinculados a la cuenta xd
-- ============================================================ xd

-- Los pacientes con vinculo activo con el tutor de la cuenta, con su edad a la fecha local y si el tutor aun puede agendar por ellos (menor de 18) xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_menores_tutor
    @id_cuenta_actor int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL THROW 51250, N'Falta la cuenta.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                   WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1 AND r.codigo = 'patient')
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
    SELECT p.id_paciente AS patientId,
           p.nombre AS names,
           p.apellido_paterno AS lastName1,
           p.apellido_materno AS lastName2,
           CONVERT(char(10), p.fecha_nacimiento, 23) AS birthDate,
           p.genero AS gender,
           p.curp AS curp,
           pt.parentesco AS relationship,
           pt.fecha_vinculacion AS linkedAt,
           dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) AS age,
           CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit) AS canBook
    FROM dbo.paciente_tutor AS pt
    JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
    JOIN dbo.paciente AS p ON p.id_paciente = pt.id_paciente
    WHERE t.id_cuenta_usuario = @id_cuenta_actor AND pt.activo = 1
    ORDER BY p.fecha_nacimiento DESC, p.id_paciente;
END;
GO

-- ============================================================ xd
-- Agregar o volver a vincular por CURP xd
-- ============================================================ xd

-- Interno con referencia de tiempo explicita; no se concede a la aplicacion. Candado por CURP para que dos solicitudes con la misma CURP no creen dos pacientes.
-- Devuelve patientId, created (1 si se creo el paciente, 0 si se volvio a vincular), names, lastName1, lastName2, birthDate y relationship xd
CREATE OR ALTER PROCEDURE dbo.usp_vincular_menor_tutor_con_referencia
    @id_cuenta_actor int,
    @curp varchar(30),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @genero varchar(20),
    @parentesco nvarchar(4000),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @hoy date, @rc int, @numero int, @recurso nvarchar(255);
    DECLARE @id_tutor int, @id_paciente int, @creado bit = 0, @nac_registrada date, @cuenta_propia int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    SET @curp = UPPER(LTRIM(RTRIM(@curp)));
    SET @nombre = dbo.fn_texto_limpio(@nombre);
    SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
    SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
    SET @parentesco = dbo.fn_texto_limpio(@parentesco);
    IF @id_cuenta_actor IS NULL OR @curp IS NULL OR @fecha_nacimiento IS NULL
       OR LEN(@curp) <> 18 OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
       OR @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60
       OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
       OR LEN(ISNULL(@apellido_materno, N'')) > 60
       OR @genero IS NULL OR @genero NOT IN ('female', 'male', 'other', 'undisclosed')
       OR @parentesco IS NULL OR @parentesco = N'' OR LEN(@parentesco) > 40
       OR @fecha_nacimiento > @hoy
        THROW 51250, N'Los datos del menor no son válidos.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                   WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1 AND r.codigo = 'patient')
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF dbo.fn_edad_paciente(@fecha_nacimiento, @hoy) >= 18 THROW 51251, N'Esta persona es mayor de edad. Solo puede vincular a menores de 18 años.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SET @recurso = N'menor_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51257, N'Otra operación vinculaba esta CURP al mismo tiempo; intente de nuevo.', 1;

        -- La fila de tutor de la cuenta, creada con los datos de su propio paciente la primera vez xd
        SELECT @id_tutor = t.id_tutor FROM dbo.tutor AS t WITH (UPDLOCK, HOLDLOCK) WHERE t.id_cuenta_usuario = @id_cuenta_actor;
        IF @id_tutor IS NULL
        BEGIN
            INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, id_cuenta_registro, fecha_creacion)
            SELECT p.id_cuenta_usuario, p.nombre, p.apellido_paterno, p.apellido_materno, p.fecha_nacimiento, p.genero, @id_cuenta_actor, @ref
            FROM dbo.paciente AS p WHERE p.id_cuenta_usuario = @id_cuenta_actor;
            IF @@ROWCOUNT = 0 THROW 51082, N'No tiene acceso a este paciente.', 1;
            SET @id_tutor = SCOPE_IDENTITY();
        END;

        SELECT @id_paciente = p.id_paciente, @nac_registrada = p.fecha_nacimiento, @cuenta_propia = p.id_cuenta_usuario
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.curp = @curp;

        IF @id_paciente IS NULL
        BEGIN
            -- CURP nueva: se crea el paciente menor sin cuenta y su vinculo (D-67) xd
            INSERT INTO dbo.paciente (nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, id_cuenta_registro, fecha_creacion)
            VALUES (@nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @genero, @curp, @id_cuenta_actor, @ref);
            SET @id_paciente = SCOPE_IDENTITY();
            SET @creado = 1;
        END
        ELSE
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = @id_paciente AND pt.activo = 1 AND pt.id_tutor = @id_tutor)
                THROW 51253, N'Este menor ya está vinculado a su cuenta.', 1;
            IF EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = @id_paciente AND pt.activo = 1)
                THROW 51252, N'Este menor ya está vinculado a otro tutor.', 1;
            -- Solo el tutor de un vinculo anterior, terminado por desvinculacion, vuelve a vincular; un paciente con cuenta propia nunca (D-67, D-133) xd
            IF @cuenta_propia IS NOT NULL
               OR NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt
                              WHERE pt.id_paciente = @id_paciente AND pt.id_tutor = @id_tutor AND pt.activo = 0 AND pt.motivo_fin = 'unlinked')
                THROW 51255, N'Esta CURP no se puede vincular desde el portal. Acuda a recepción.', 1;
            IF @nac_registrada <> @fecha_nacimiento THROW 51254, N'La fecha de nacimiento no coincide con la registrada para esta CURP.', 1;
            IF dbo.fn_edad_paciente(@nac_registrada, @hoy) >= 18 THROW 51251, N'Esta persona es mayor de edad. Solo puede vincular a menores de 18 años.', 1;
        END;

        INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, fecha_vinculacion, id_cuenta_vincula)
        VALUES (@id_paciente, @id_tutor, @parentesco, 1, @ref, @id_cuenta_actor);
        COMMIT TRANSACTION;

        SELECT p.id_paciente AS patientId, @creado AS created, p.nombre AS names, p.apellido_paterno AS lastName1, p.apellido_materno AS lastName2,
               CONVERT(char(10), p.fecha_nacimiento, 23) AS birthDate, @parentesco AS relationship
        FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada (uq_paciente_curp o uq_paciente_tutor_activo) solo puede venir de una carrera xd
        IF @numero IN (2601, 2627) THROW 51257, N'Otra operación vinculaba esta CURP al mismo tiempo; intente de nuevo.', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_vincular_menor_tutor
    @id_cuenta_actor int,
    @curp varchar(30),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @genero varchar(20),
    @parentesco nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_vincular_menor_tutor_con_referencia @id_cuenta_actor = @id_cuenta_actor, @curp = @curp, @nombre = @nombre, @apellido_paterno = @apellido_paterno,
         @apellido_materno = @apellido_materno, @fecha_nacimiento = @fecha_nacimiento, @genero = @genero, @parentesco = @parentesco, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Desvincular: solo el tutor del vinculo activo (D-133) xd
-- ============================================================ xd

-- Devuelve patientId y unlinkedAt (UTC). El expediente, las citas, los servicios y el historial no cambian xd
CREATE OR ALTER PROCEDURE dbo.usp_desvincular_menor_tutor_con_referencia
    @id_cuenta_actor int,
    @id_paciente int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_vinculo int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51250, N'Faltan la cuenta o el menor.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @id_vinculo = pt.id_paciente_tutor
        FROM dbo.paciente_tutor AS pt WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
        JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = t.id_cuenta_usuario AND cu.activo = 1
        JOIN dbo.rol AS r ON r.id_rol = cu.id_rol AND r.codigo = 'patient'
        WHERE pt.id_paciente = @id_paciente AND pt.activo = 1 AND t.id_cuenta_usuario = @id_cuenta_actor;
        IF @id_vinculo IS NULL THROW 51256, N'Este menor no está vinculado a su cuenta.', 1;
        UPDATE dbo.paciente_tutor
        SET activo = 0, fecha_desvinculacion = @ref, id_cuenta_desvincula = @id_cuenta_actor, motivo_fin = 'unlinked'
        WHERE id_paciente_tutor = @id_vinculo;
        COMMIT TRANSACTION;
        SELECT @id_paciente AS patientId, @ref AS unlinkedAt;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_desvincular_menor_tutor
    @id_cuenta_actor int,
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_desvincular_menor_tutor_con_referencia @id_cuenta_actor = @id_cuenta_actor, @id_paciente = @id_paciente, @fecha_referencia = NULL;
END;
GO

GRANT EXECUTE ON OBJECT::dbo.usp_listar_menores_tutor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_vincular_menor_tutor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_desvincular_menor_tutor TO rol_portal_paciente;
GO
