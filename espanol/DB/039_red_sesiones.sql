/*
  039_red_sesiones.sql xd
  Bloque 2: el personal solo entra y trabaja desde la red del hospital (D-122, D-134) y la sesion vence por inactividad segun el rol (D-135) xd
  Se puede volver a correr: todo es CREATE OR ALTER y el GRANT es idempotente xd
  Redefine (fuente vigente: 013_identidad_sesiones.sql, sin cambios posteriores): usp_validar_sesion_con_referencia y usp_validar_sesion xd
  Cambios: la inactividad se elige por el rol de la cuenta (15 minutos el personal y 30 el paciente los fija la aplicacion; NULL la desactiva para ese grupo); xd
  una sesion de personal validada con @en_red_hospital = 0 da 51280 sin refrescar la actividad, sin revocar y sin leer el actor xd
  D-134 "antes de leer cualquier dato", tal como se aplica (instruccion del dueno, 2026-12-08): la base lee solo la fila de la sesion (por el hash del token) y el rol xd
  de su cuenta, y con personal fuera de la red lanza 51280 sin escribir nada y sin leer el actor xd
  Errores nuevos: 51280 OUTSIDE_HOSPITAL_NETWORK. Bloque reservado 51280-51289 para este archivo xd
  No cambia ninguna tabla ni columna; solo cambia el texto de sesion_usuario en docs/07-data-model.md, y por eso se regeneran los de exports/ xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Valida la sesion de una peticion: lectura sin candados; si venció o la cuenta esta inactiva, la revoca (UPDATE de un renglon) y da 51075; si no, refresca xd
-- la ultima actividad con UPDATE condicionado a que siga vigente, asi una baja que se cuele entre los dos pasos hace que el UPDATE no afecte filas y la xd
-- sesion se rechace. D-135: la inactividad se elige por el rol de la cuenta (el paciente con @minutos_inactividad_paciente, todo otro rol con xd
-- @minutos_inactividad_personal) y NULL desactiva la del grupo que corresponde. D-134: una sesion de personal con @en_red_hospital = 0 da 51280 sin escribir nada xd
CREATE OR ALTER PROCEDURE dbo.usp_validar_sesion_con_referencia
    @hash_token binary(32),
    @minutos_inactividad_personal int,
    @minutos_inactividad_paciente int,
    @en_red_hospital bit,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    DECLARE @id_sesion bigint, @id_cuenta int, @revocada datetime2(3), @ultima datetime2(3), @vence datetime2(3), @activa bit, @motivo varchar(24);
    DECLARE @es_paciente bit, @minutos_inactividad int;
    IF @hash_token IS NULL OR DATALENGTH(@hash_token) <> 32 OR @en_red_hospital IS NULL
       OR (@minutos_inactividad_personal IS NOT NULL AND @minutos_inactividad_personal < 1)
       OR (@minutos_inactividad_paciente IS NOT NULL AND @minutos_inactividad_paciente < 1)
        THROW 51009, N'Token de sesión no válido.', 1;
    -- El rol se compara por su codigo, nunca por el numero (dbo.rol es un catalogo sin escrituras: no agrega ciclos al orden de candados de 024) xd
    SELECT @id_sesion = s.id_sesion_usuario, @id_cuenta = s.id_cuenta_usuario, @revocada = s.fecha_revocacion,
           @ultima = s.fecha_ultima_actividad, @vence = s.fecha_vencimiento, @activa = cu.activo,
           @es_paciente = CASE WHEN r.codigo = 'patient' THEN 1 ELSE 0 END
    FROM dbo.sesion_usuario AS s
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE s.hash_token = @hash_token;
    IF @id_sesion IS NULL OR @revocada IS NOT NULL THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
    -- D-134: personal fuera de la red del hospital; no se refresca la actividad, no se revoca y no se lee el actor (la sesion se conserva: CA-11, P-10) xd
    IF @es_paciente = 0 AND @en_red_hospital = 0
        THROW 51280, N'Disponible solo desde la red del hospital.', 1;
    SET @minutos_inactividad = CASE WHEN @es_paciente = 1 THEN @minutos_inactividad_paciente ELSE @minutos_inactividad_personal END;
    SET @motivo = CASE WHEN @activa = 0 THEN 'account_deactivated'
                       WHEN @vence IS NOT NULL AND @vence <= @ref THEN 'absolute_expired'
                       WHEN @minutos_inactividad IS NOT NULL AND @ultima < DATEADD(minute, -@minutos_inactividad, @ref) THEN 'idle_expired' END;
    IF @motivo IS NOT NULL
    BEGIN
        UPDATE dbo.sesion_usuario SET fecha_revocacion = CASE WHEN @ref < fecha_creacion THEN fecha_creacion ELSE @ref END, motivo_revocacion = @motivo
        WHERE id_sesion_usuario = @id_sesion AND fecha_revocacion IS NULL;
        THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
    END;
    DECLARE @t TABLE (id bigint NOT NULL);
    UPDATE dbo.sesion_usuario
    SET fecha_ultima_actividad = CASE WHEN @ref > fecha_ultima_actividad THEN @ref ELSE fecha_ultima_actividad END
    OUTPUT inserted.id_sesion_usuario INTO @t (id)
    WHERE id_sesion_usuario = @id_sesion AND fecha_revocacion IS NULL;
    IF NOT EXISTS (SELECT 1 FROM @t) THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
    EXEC dbo.usp_leer_actor_sesion @id_cuenta = @id_cuenta, @id_sesion = @id_sesion;
END;
GO

-- Envoltura concedida a la aplicacion: los cuatro parametros son obligatorios, asi que si la aplicacion olvida uno la base falla con el error 201 en lugar de abrirse en silencio xd
CREATE OR ALTER PROCEDURE dbo.usp_validar_sesion
    @hash_token binary(32),
    @minutos_inactividad_personal int,
    @minutos_inactividad_paciente int,
    @en_red_hospital bit
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_validar_sesion_con_referencia @hash_token = @hash_token, @minutos_inactividad_personal = @minutos_inactividad_personal,
        @minutos_inactividad_paciente = @minutos_inactividad_paciente, @en_red_hospital = @en_red_hospital, @fecha_referencia = NULL;
END;
GO

-- Mismo GRANT que 013; se repite para que el archivo se pueda volver a correr y la concesion quede a la vista xd
GRANT EXECUTE ON OBJECT::dbo.usp_validar_sesion TO rol_portal_paciente;
GO
