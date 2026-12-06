/*
  024_orden_candados_identidad.sql xd
  Orden de candados de la identidad (SPEC-009 CA-13, CA-17; prueba_concurrencia_identidad.sh R4): corrige el interbloqueo 1205 entre la validacion de
  una sesion y la baja de su cuenta. No cambia esquema, firmas, resultados, guardas, errores ni permisos; solo el orden de las escrituras dentro de la
  transaccion. Se puede volver a correr (CREATE OR ALTER; los permisos de 013 se conservan porque ALTER no los toca) xd
  Causa (grafos xml_deadlock_report de system_health del 2026-12-05): el lector (usp_validar_sesion_con_referencia y usp_resolver_sesion) lee
  sesion_usuario JOIN cuenta_usuario en READ COMMITTED y retiene S sobre la llave de la sesion mientras espera S sobre la cuenta; la baja tenia ya X
  sobre la cuenta (UPDATE activo = 0) y despues pedia X sobre esa misma sesion en usp_revocar_sesiones_cuenta. Orden cuenta -> sesion contra
  sesion -> cuenta: ciclo xd
  Arreglo: la escritura toma primero U sobre la cuenta (UPDLOCK, HOLDLOCK, igual que antes; U es compatible con el S del lector), revoca las sesiones
  (X sobre las sesiones) y solo despues actualiza la cuenta (U -> X). Asi el lector que ya tiene S sobre la sesion obtiene su S sobre la cuenta,
  termina y suelta; y el que llega despues espera la sesion sin tener la cuenta. El empleado y el doctor se siguen actualizando despues de la cuenta,
  como en 013, para que usp_leer_actor_sesion (cuenta -> empleado) no forme otro ciclo xd
  Procedimientos redefinidos (cuerpo de 013 con el mismo contenido salvo el orden):
  usp_cambiar_estado_cuenta_interno (la baja revoca antes del UPDATE de la cuenta; observado en R4) y usp_cambiar_contrasena_propia_con_referencia
  (con @revocar_otras = 1 revoca antes del UPDATE del hash; la misma forma, preventivo, no observado) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Interno, sin concesion. Matriz: el administrador solo sobre cuentas de recepcion (D-47); recepcion sobre doctor, cajero y paciente (D-35); una cuenta de
-- administrador nunca es destino (P-02); cualquier otra combinacion es "destino no permitido" (D-71: nunca cambia el rol). Al desactivar revoca todas las
-- sesiones en la misma transaccion. @sincronizar_empleado = 1 pone el mismo valor en empleado.activo y doctor.activo: PROVISIONAL (R10, el dueno no ha
-- decidido cual marca manda; hoy la agenda exige las dos). Devuelve por parametros, no por conjunto de resultados xd
-- Orden de candados (024): U sobre la cuenta, U sobre el empleado, X sobre las sesiones (solo la baja), X sobre la cuenta, X sobre empleado y doctor xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_cuenta_interno
    @id_cuenta_objetivo int,
    @activar bit,
    @motivo nvarchar(4000),
    @id_cuenta_actor int,
    @ip_cliente varchar(45) = NULL,
    @sincronizar_empleado bit = 0,
    @fecha_referencia datetime2(3) = NULL,
    @r_activo bit = NULL OUTPUT,
    @r_cambiado datetime2(3) = NULL OUTPUT,
    @r_revocadas int = NULL OUTPUT,
    @r_id_empleado int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @rol_actor varchar(20), @activo_actor bit, @rol_objetivo varchar(20), @activo_objetivo bit, @permitido bit = 0;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @id_cuenta_objetivo IS NULL OR @activar IS NULL OR @id_cuenta_actor IS NULL OR @sincronizar_empleado IS NULL THROW 51009, N'Datos de estado de cuenta no válidos.', 1;
        SET @motivo = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@motivo, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')));
        IF @motivo IS NULL OR LEN(@motivo) = 0 OR LEN(@motivo) > 300 THROW 51009, N'El motivo es obligatorio y no puede pasar de 300 caracteres.', 1;
        BEGIN TRANSACTION;
        SELECT @rol_objetivo = r.codigo, @activo_objetivo = cu.activo
        FROM dbo.cuenta_usuario AS cu WITH (UPDLOCK, HOLDLOCK) JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_objetivo;
        IF @rol_objetivo IS NULL THROW 51081, N'La cuenta no existe.', 1;
        SELECT @rol_actor = r.codigo, @activo_actor = cu.activo
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_actor;
        IF @rol_actor IS NULL OR @activo_actor = 0 THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        IF @rol_actor = 'administrator' AND @rol_objetivo = 'receptionist' SET @permitido = 1;
        IF @rol_actor = 'receptionist' AND @rol_objetivo IN ('doctor', 'cashier', 'patient') SET @permitido = 1;
        IF @permitido = 0 THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        IF @activo_objetivo = @activar THROW 51080, N'La cuenta ya está en ese estado.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SELECT @r_id_empleado = e.id_empleado FROM dbo.empleado AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_cuenta_usuario = @id_cuenta_objetivo;
        -- La baja revoca las sesiones ANTES de tomar X sobre la cuenta: el lector va sesion -> cuenta y la baja de 013 iba cuenta -> sesion (1205 en R4) xd
        SET @r_revocadas = 0;
        IF @activar = 0
            EXEC dbo.usp_revocar_sesiones_cuenta @id_cuenta = @id_cuenta_objetivo, @motivo = 'account_deactivated', @fecha_referencia = @ref, @revocadas = @r_revocadas OUTPUT;
        IF @activar = 1
            UPDATE dbo.cuenta_usuario SET activo = 1, fecha_reactivacion = @ref WHERE id_cuenta_usuario = @id_cuenta_objetivo;
        ELSE
            UPDATE dbo.cuenta_usuario SET activo = 0, fecha_desactivacion = @ref WHERE id_cuenta_usuario = @id_cuenta_objetivo;
        IF @sincronizar_empleado = 1 AND @r_id_empleado IS NOT NULL
        BEGIN
            UPDATE dbo.empleado SET activo = @activar WHERE id_empleado = @r_id_empleado;
            UPDATE dbo.doctor SET activo = @activar WHERE id_doctor = @r_id_empleado;
        END;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
        VALUES (@id_cuenta_objetivo, @r_id_empleado, CASE WHEN @activar = 1 THEN 'reactivated' ELSE 'deactivated' END, @rol_actor, @id_cuenta_actor, @ip_cliente, @motivo, @ref);
        SET @r_activo = @activar;
        SET @r_cambiado = @ref;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Contrasena propia (D-64, MED-10, CA-14, CA-17): la aplicacion verifico la actual y manda el hash que verifico; aqui se compara bajo candado de la cuenta
-- (compare-and-set: 51077 si cambio). El hash nuevo debe ser Argon2id. Por omision revoca las otras sesiones (SPEC-009: el dueno puede declinarlo).
-- No depende del rol; la ruta lo abre a paciente y doctor xd
-- Orden de candados (024): U sobre la cuenta, X sobre las otras sesiones (si se revocan), X sobre la cuenta; el mismo orden que la baja xd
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
        UPDATE dbo.cuenta_usuario SET hash_contrasena = @hash_nuevo WHERE id_cuenta_usuario = @id_cuenta;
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
