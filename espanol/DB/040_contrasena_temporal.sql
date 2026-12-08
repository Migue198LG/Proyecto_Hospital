/*
  040_contrasena_temporal.sql xd
  Bloque 3: contrasena temporal nueva para una cuenta existente (D-136, D-149; la marca de cambio obligatorio es D-150) xd
  Quien olvido su contrasena acude al hospital con una identificacion oficial; recepcion genera una contrasena temporal nueva para las cuentas de paciente, xd
  doctor y cajero, y el administrador para las de recepcionista. La aplicacion genera la contrasena, la cifra con Argon2id y manda solo el hash; la base xd
  lo guarda, pone debe_cambiar_contrasena = 1 (D-150), revoca las sesiones de la cuenta y deja un evento sin valores en la bitacora de cuentas xd
  Agrega: el valor temporary_password_issued del CHECK ck_bitacora_evento_cuenta_evento_valido (por el ayudante idempotente de 013), xd
  dbo.usp_emitir_contrasena_temporal_con_referencia (interno, sin concesion, para las pruebas con @fecha_referencia) y su envoltura xd
  dbo.usp_emitir_contrasena_temporal, la unica concedida a rol_portal_paciente xd
  No redefine ningun objeto existente ni agrega tablas o columnas. Error nuevo: 51290 (bloque reservado 51290-51299 para este archivo) xd
  Se puede volver a correr: el ayudante no hace nada si el valor ya esta y lo demas es CREATE OR ALTER y GRANT xd
  Lecturas PROVISIONALES, sin decision del dueno: (1) rechazar con 51290 la cuenta o el registro inactivos; (2) revocar TODAS las sesiones del destino al emitir; xd
  (3) la emision no corta la racha de fallos de D-103 (fn_bloqueo_acceso no se toca) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1) Tipo de evento nuevo; el ayudante lee la lista vigente, agrega el valor y verifica que no se pierda ninguno xd
EXEC dbo.usp_ampliar_check_evento_cuenta @nombre_check = N'ck_bitacora_evento_cuenta_evento_valido', @valor = 'temporary_password_issued';
GO

-- 2) Emision interna. @tipo_objetivo: 'account' (el administrador, por cuenta de recepcionista), 'employee' (recepcion, por empleado doctor o cajero) xd
-- o 'patient' (recepcion, por paciente, incluido el tutor con cuenta). Orden de candados como 024: U sobre la cuenta, X sobre sus sesiones, X sobre la cuenta xd
CREATE OR ALTER PROCEDURE dbo.usp_emitir_contrasena_temporal_con_referencia
    @hash_token binary(32),
    @tipo_objetivo varchar(10),
    @id_objetivo int,
    @hash_contrasena varchar(8000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_actor int, @rol varchar(20), @id_sesion bigint;
    DECLARE @id_cuenta int, @id_empleado int, @id_paciente int, @rol_objetivo varchar(20), @cuenta_activa bit, @identificador nvarchar(20);
    DECLARE @registro_activo bit, @revocadas int = 0;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        -- Validacion sin leer nada xd
        IF @tipo_objetivo IS NULL OR @tipo_objetivo NOT IN ('account', 'employee', 'patient') OR @id_objetivo IS NULL OR @hash_contrasena IS NULL
           OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'
            THROW 51009, N'Datos de contraseña temporal no válidos.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        -- El administrador solo por cuenta; recepcion solo por empleado o por paciente xd
        IF NOT ((@tipo_objetivo = 'account' AND @rol = 'administrator') OR (@tipo_objetivo IN ('employee', 'patient') AND @rol = 'receptionist'))
            THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        -- Cuenta destino, sin candado todavia xd
        IF @tipo_objetivo = 'account'
            SET @id_cuenta = @id_objetivo;
        ELSE IF @tipo_objetivo = 'employee'
        BEGIN
            SELECT @id_empleado = e.id_empleado, @id_cuenta = e.id_cuenta_usuario FROM dbo.empleado AS e WHERE e.id_empleado = @id_objetivo;
            IF @id_empleado IS NULL OR @id_cuenta IS NULL THROW 51081, N'La cuenta no existe.', 1;
        END
        ELSE
        BEGIN
            SELECT @id_paciente = p.id_paciente, @id_cuenta = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_objetivo;
            IF @id_paciente IS NULL THROW 51242, N'El paciente no existe.', 1;
            IF @id_cuenta IS NULL THROW 51081, N'La cuenta no existe.', 1;
        END;
        BEGIN TRANSACTION;
        SELECT @rol_objetivo = r.codigo, @cuenta_activa = cu.activo, @identificador = cu.identificador_institucional
        FROM dbo.cuenta_usuario AS cu WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta;
        IF @rol_objetivo IS NULL THROW 51081, N'La cuenta no existe.', 1;
        -- Matriz con el rol leido bajo candado (P-02: ninguna cuenta de administrador, ni de recepcionista por la ruta de empleado) xd
        IF NOT ((@tipo_objetivo = 'account' AND @rol_objetivo = 'receptionist')
             OR (@tipo_objetivo = 'employee' AND @rol_objetivo IN ('doctor', 'cashier'))
             OR (@tipo_objetivo = 'patient' AND @rol_objetivo = 'patient'))
            THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        -- Empleado (para la bitacora) o paciente de la cuenta, y su estado xd
        IF @tipo_objetivo = 'patient'
            SELECT @registro_activo = p.activo FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        ELSE
            SELECT @id_empleado = e.id_empleado, @registro_activo = e.activo FROM dbo.empleado AS e WHERE e.id_cuenta_usuario = @id_cuenta;
        -- PROVISIONAL (sin decision del dueno): una cuenta o un registro inactivos no reciben contrasena temporal xd
        IF @cuenta_activa = 0 OR ISNULL(@registro_activo, 1) = 0
            THROW 51290, N'La cuenta está inactiva; no se genera una contraseña temporal.', 1;
        -- La sesion de quien emite sigue vigente bajo el candado xd
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        -- PROVISIONAL (sin decision del dueno): se revocan todas las sesiones del destino, antes del UPDATE de la cuenta (orden de 024) xd
        EXEC dbo.usp_revocar_sesiones_cuenta @id_cuenta = @id_cuenta, @motivo = 'password_changed', @fecha_referencia = @ref, @revocadas = @revocadas OUTPUT;
        UPDATE dbo.cuenta_usuario SET hash_contrasena = @hash_contrasena, debe_cambiar_contrasena = 1 WHERE id_cuenta_usuario = @id_cuenta;
        -- Sin valores ni motivo: la contrasena no se guarda en ninguna parte (D-149) xd
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_empleado, @id_paciente, 'temporary_password_issued', @rol, @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_cuenta AS accountId, @rol_objetivo AS role, CASE WHEN @rol_objetivo = 'patient' THEN NULL ELSE @identificador END AS identifier,
               @ref AS issuedAt, @revocadas AS revokedSessions;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- 3) Envoltura concedida a la aplicacion: la fecha de referencia siempre es la del reloj de la base xd
CREATE OR ALTER PROCEDURE dbo.usp_emitir_contrasena_temporal
    @hash_token binary(32),
    @tipo_objetivo varchar(10),
    @id_objetivo int,
    @hash_contrasena varchar(8000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = @hash_token, @tipo_objetivo = @tipo_objetivo, @id_objetivo = @id_objetivo,
        @hash_contrasena = @hash_contrasena, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- 4) Solo la envoltura; el procedimiento _con_referencia no se concede (D-51) xd
GRANT EXECUTE ON OBJECT::dbo.usp_emitir_contrasena_temporal TO rol_portal_paciente;
GO
PRINT N'040_contrasena_temporal: aplicada';
GO
