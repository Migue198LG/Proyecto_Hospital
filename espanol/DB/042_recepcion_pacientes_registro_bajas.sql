/*
  042_recepcion_pacientes_registro_bajas.sql xd
  Bloque 5: recepcion (pacientes, registro de llegada, bajas y D-140) (D-80, D-120, D-124, D-125, D-126, D-128, D-130, D-131, D-140, D-141) xd
  Se puede volver a correr: todo es CREATE OR ALTER y los GRANT son idempotentes; no hay cambios de esquema (ni tablas ni columnas nuevas) xd
  Nuevos (cada par lleva un interno _con_referencia sin concesion y un envoltorio concedido a rol_portal_paciente; el actor sale de @hash_token con
  usp_resolver_sesion y una cuenta que no es de recepcion da 51079): usp_cambiar_estado_paciente (D-125), usp_cambiar_estado_tecnico (D-126),
  usp_registrar_menor_recepcion (D-124, D-67) y usp_listar_reposiciones_recepcion (UI-R08 1). Solo envoltorio, sin referencia de tiempo:
  usp_buscar_pacientes_recepcion y usp_ficha_paciente_recepcion (recepcion nunca actua solo con el numero interno), usp_agendar_cita_recepcion (reserva en
  nombre del paciente; delega en usp_agendar_cita_con_referencia de 005 con la cuenta de recepcion), usp_detalle_cita_recepcion y
  usp_detalle_servicio_recepcion (D-130, D-120; sin contenido clinico, RN-14) xd
  Redefine (fuente vigente entre parentesis): usp_vincular_menor_tutor_con_referencia (034; toma el candado de la baja del paciente y revalida al tutor activo, D-125),
  fn_registro_llegadas (017; agrega la rama UNION ALL de servicios; la de consultas no cambia),
  vw_consultas_en_curso_recepcion (018; arrivedAt al final y la rama de la consulta nunca iniciada, D-140), usp_declarar_consulta_incompleta_con_referencia
  (018; recepcion declara una consulta pagada con llegada que el medico nunca inicio: D-140 supera en parte a D-92 y a Q-8), vw_seguimiento_recepcion (009;
  se quita el tipo "Sin llegada a 15 minutos", D-131) y usp_listar_beneficios_gratuitos_recepcion (029; envoltorio: 51242 si el paciente no existe) xd
  No redefine objetos de 038 a 041: fn_beneficios_gratuitos y usp_listar_beneficios_gratuitos_con_referencia (041) se leen tal como quedaron; el ticket de recepcion
  (D-147) es de 038 y no se toca; fn_servicios_recepcion y fn_pago_solicitud (036, 035) solo se leen xd
  Errores de este bloque (reservado 51340-51349): 51340 el paciente tiene citas o servicios pendientes (D-125; los folios van en el mensaje de SQL),
  51341 el paciente es tutor activo de un menor, 51342 el tecnico atiende un servicio en curso (D-126), 51343 el tecnico no existe, 51344 el tutor de un menor
  registrado por recepcion no es un paciente adulto activo con cuenta. 51345 a 51349 sin usar. Se reusan 51009, 51019, 51065, 51075, 51079, 51080, 51125, 51146,
  51242, 51250, 51251, 51252 y 51257 xd
  Convencion de actor: los procedimientos nuevos de este bloque resuelven al actor por @hash_token (usp_resolver_sesion); los de recepcion anteriores usan
  @identificador_recepcion o @identificador_* (016, 018, 029). Las dos son validas y no se "corrigen" una contra la otra xd
  Lecturas PROVISIONALES, sin decision del dueno: (1) el tutor sin cuenta de un menor registrado por recepcion no existe en el modelo (tutor se liga a un paciente
  solo por su cuenta), asi que se exige un paciente adulto activo con cuenta (51344); (2) recepcion declara una consulta nunca iniciada solo desde la hora de inicio
  y con atencion none (D-140 no dice mas); (3) la compra de servicios en Pendiente de cobro no bloquea la baja del paciente (D-125 nombra solo Por realizar y Llegada
  registrada); (4) el historial de estados de la cita no trae el motivo; (5) el estado 'closed' de windowState de un servicio no se alcanza, porque pasado inicio + 15
  minutos sin llegada el estado efectivo es No acudio y la ventana es not_applicable (igual que en consultas) xd
  Orden de candados (sin ciclos con la reserva, la compra de servicios ni la llegada, que toman agenda_citas primero): la baja del paciente toma agenda_citas,
  cita_paciente_<id> y luego los de cuenta de 024; la baja del tecnico, agenda_citas; el registro de un menor, menor_curp_<CURP> y cita_paciente_<tutor>; el vinculo
  del portal (034), menor_curp_<CURP> y cita_paciente_<tutor> (nunca agenda_citas, asi que no cierra un ciclo con la baja) xd
  Depende de 001, 003, 005, 009, 013, 016, 017, 018, 019, 024, 029, 034, 035, 036 y 041 xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Baja y reactivacion de pacientes (D-125) xd
-- ============================================================ xd

-- Interno con referencia de tiempo; no se concede. La baja se rechaza con una cita en estado efectivo 1 o 2, un servicio Por realizar o con Llegada registrada
-- (51340, con los folios) o si el paciente es tutor activo de un menor (51341). Con cuenta: usp_cambiar_estado_cuenta_interno (revoca las sesiones y deja un
-- evento deactivated o reactivated); sin cuenta, o con la cuenta ya en el estado pedido: un evento record_deactivated o record_reactivated. La reactivacion no
-- tiene guarda. El estado combinado es el de vw_pacientes_recepcion (paciente activo y cuenta activa); si ya es el pedido, 51080 xd
-- Resultado: patientId, isActive, changedAt, revokedSessions xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_paciente_con_referencia
    @hash_token binary(32),
    @id_paciente int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_actor int, @rol varchar(20), @rc int, @recurso nvarchar(255);
    DECLARE @activo_paciente bit, @id_cuenta int, @activo_cuenta bit, @estado_actual bit, @revocadas int = 0, @r_activo bit, @r_cambiado datetime2(3), @r_empleado int;
    DECLARE @folios nvarchar(500), @mensaje nvarchar(600);
    DECLARE @pend TABLE (folio varchar(20) NOT NULL, inicio datetime2(3) NOT NULL, orden tinyint NOT NULL);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    IF @id_paciente IS NULL OR @activar IS NULL THROW 51009, N'Datos de estado de paciente no válidos.', 1;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    SET @motivo = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@motivo, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')));
    IF dbo.fn_texto_en_blanco(@motivo) = 1 OR LEN(@motivo) > 300 THROW 51009, N'El motivo es obligatorio y no puede pasar de 300 caracteres.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_paciente_' + CAST(@id_paciente AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        -- La referencia se lee despues de los candados (sql-conventions) xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        SELECT @activo_paciente = p.activo, @id_cuenta = p.id_cuenta_usuario
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.id_paciente = @id_paciente;
        IF @activo_paciente IS NULL THROW 51242, N'El paciente no existe.', 1;
        IF @id_cuenta IS NOT NULL
            SELECT @activo_cuenta = cu.activo FROM dbo.cuenta_usuario AS cu WHERE cu.id_cuenta_usuario = @id_cuenta;
        SET @estado_actual = CASE WHEN @activo_paciente = 1 AND ISNULL(@activo_cuenta, 1) = 1 THEN 1 ELSE 0 END;
        IF @estado_actual = @activar THROW 51080, N'El paciente ya está en ese estado.', 1;

        IF @activar = 0
        BEGIN
            -- Citas en estado efectivo 1 o 2 (CIT primero) y servicios Por realizar o con Llegada registrada (SRV despues, un folio por reserva) xd
            INSERT INTO @pend (folio, inicio, orden)
            SELECT c.folio, c.fecha_inicio, 0
            FROM dbo.cita AS c
            CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
            WHERE c.id_paciente = @id_paciente AND ef.id_estado IN (1, 2);
            INSERT INTO @pend (folio, inicio, orden)
            SELECT r.folio, ss.fecha_inicio_programado, 1
            FROM dbo.solicitud_servicio AS ss
            JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
            LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
            CROSS APPLY dbo.fn_estado_efectivo_solicitud(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado,
                                                         CAST(CASE WHEN l.id_llegada IS NULL THEN 0 ELSE 1 END AS bit), @ref) AS ef
            WHERE r.id_paciente = @id_paciente AND ef.estado IN ('to_perform', 'arrival_registered');
            IF EXISTS (SELECT 1 FROM @pend)
            BEGIN
                SELECT @folios = STRING_AGG(CAST(t.folio AS nvarchar(30)), N',') WITHIN GROUP (ORDER BY t.orden, t.inicio, t.folio)
                FROM (SELECT TOP (20) g.folio, g.orden, g.inicio
                      FROM (SELECT folio, orden, MIN(inicio) AS inicio FROM @pend GROUP BY folio, orden) AS g
                      ORDER BY g.orden, g.inicio, g.folio) AS t;
                SET @mensaje = N'El paciente tiene citas o servicios pendientes: ' + ISNULL(@folios, N'');
                THROW 51340, @mensaje, 1;
            END;
            -- Tutor activo de un menor: se lee con UPDLOCK, HOLDLOCK para que un vinculo concurrente desde el portal (034) espere xd
            IF @id_cuenta IS NOT NULL
               AND EXISTS (SELECT 1
                           FROM dbo.tutor AS t WITH (UPDLOCK, HOLDLOCK)
                           JOIN dbo.paciente_tutor AS pt WITH (UPDLOCK, HOLDLOCK) ON pt.id_tutor = t.id_tutor AND pt.activo = 1
                           WHERE t.id_cuenta_usuario = @id_cuenta)
                THROW 51341, N'El paciente es tutor activo de un menor.', 1;
        END;

        UPDATE dbo.paciente SET activo = @activar WHERE id_paciente = @id_paciente;
        IF @id_cuenta IS NOT NULL AND @activo_cuenta <> @activar
        BEGIN
            EXEC dbo.usp_cambiar_estado_cuenta_interno @id_cuenta_objetivo = @id_cuenta, @activar = @activar, @motivo = @motivo, @id_cuenta_actor = @id_actor,
                @ip_cliente = @ip_cliente, @sincronizar_empleado = 0, @fecha_referencia = @ref,
                @r_activo = @r_activo OUTPUT, @r_cambiado = @r_cambiado OUTPUT, @r_revocadas = @revocadas OUTPUT, @r_id_empleado = @r_empleado OUTPUT;
        END
        ELSE
            INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
            VALUES (@id_cuenta, @id_paciente, CASE WHEN @activar = 1 THEN 'record_reactivated' ELSE 'record_deactivated' END, 'receptionist', @id_actor, @ip_cliente, @motivo, @ref);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
    SELECT @id_paciente AS patientId, @activar AS isActive, @ref AS changedAt, @revocadas AS revokedSessions;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_paciente
    @hash_token binary(32),
    @id_paciente int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @hash_token, @id_paciente = @id_paciente, @activar = @activar, @motivo = @motivo,
        @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Vinculo de menores desde el portal (034) con la guarda de D-125 xd
-- ============================================================ xd

-- Copia de 034 con un cambio: toma el candado cita_paciente_<tutor> de la baja del paciente y revalida que el tutor siga activo dentro de la transaccion
-- (51082 si la baja ya se confirmo). Sin ella, un vinculo que paso su revision de cuenta antes de la baja la reanudaba y dejaba un tutor inactivo con un
-- menor activo (D-125). El resto es igual a 034; interno, sin concesion xd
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
    DECLARE @id_pac_tutor int, @id_tutor int, @id_paciente int, @creado bit = 0, @nac_registrada date, @cuenta_propia int;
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

        -- D-125: mismo candado de la baja del paciente (cita_paciente_<id del tutor>), tomado ANTES de leer tutor para no cruzarse con ella (la baja toma agenda_citas,
        -- cita_paciente_<id> y luego lee tutor); se relee dentro de la transaccion que el tutor siga activo, o una baja confirmada a mitad de camino dejaria un
        -- tutor inactivo con un menor vinculado. El id del paciente de una cuenta no cambia, asi que leerlo sin candado es seguro xd
        SELECT @id_pac_tutor = p.id_paciente FROM dbo.paciente AS p WHERE p.id_cuenta_usuario = @id_cuenta_actor;
        IF @id_pac_tutor IS NULL THROW 51082, N'No tiene acceso a este paciente.', 1;
        SET @recurso = N'cita_paciente_' + CAST(@id_pac_tutor AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51257, N'Otra operación vinculaba esta CURP al mismo tiempo; intente de nuevo.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK)
                       JOIN dbo.cuenta_usuario AS cu WITH (UPDLOCK, HOLDLOCK) ON cu.id_cuenta_usuario = p.id_cuenta_usuario
                       WHERE p.id_paciente = @id_pac_tutor AND p.activo = 1 AND cu.activo = 1)
            THROW 51082, N'No tiene acceso a este paciente.', 1;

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

-- ============================================================ xd
-- Baja y reactivacion de tecnicos (D-126) xd
-- ============================================================ xd

-- Interno con referencia de tiempo; no se concede. Un tecnico no tiene cuenta (D-33): solo cambia empleado.activo y queda un evento record_deactivated o
-- record_reactivated con id_empleado. La baja se rechaza (51342, con los folios) si atiende un servicio con llegada registrada que aun no termina; un servicio
-- futuro no tiene tecnico (D-84), asi que no bloquea. La llegada de servicio toma agenda_citas antes de asignar tecnico, asi que no puede asignarlo a mitad de
-- la baja. Resultado: technicianId, isActive, changedAt xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_tecnico_con_referencia
    @hash_token binary(32),
    @id_tecnico int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_actor int, @rol varchar(20), @rc int, @activo bit, @folios nvarchar(500), @mensaje nvarchar(600);
    DECLARE @pend TABLE (folio varchar(20) NOT NULL, inicio datetime2(3) NOT NULL);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    IF @id_tecnico IS NULL OR @activar IS NULL THROW 51009, N'Datos de estado de técnico no válidos.', 1;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    SET @motivo = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@motivo, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')));
    IF dbo.fn_texto_en_blanco(@motivo) = 1 OR LEN(@motivo) > 300 THROW 51009, N'El motivo es obligatorio y no puede pasar de 300 caracteres.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SELECT @activo = e.activo
        FROM dbo.tecnico AS t JOIN dbo.empleado AS e WITH (UPDLOCK, HOLDLOCK) ON e.id_empleado = t.id_tecnico
        WHERE t.id_tecnico = @id_tecnico;
        IF @activo IS NULL THROW 51343, N'El técnico no existe.', 1;
        IF @activo = @activar THROW 51080, N'El técnico ya está en ese estado.', 1;
        IF @activar = 0
        BEGIN
            INSERT INTO @pend (folio, inicio)
            SELECT r.folio, ss.fecha_inicio_programado
            FROM dbo.solicitud_servicio AS ss
            JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
            LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
            CROSS APPLY dbo.fn_estado_efectivo_solicitud(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado,
                                                         CAST(CASE WHEN l.id_llegada IS NULL THEN 0 ELSE 1 END AS bit), @ref) AS ef
            WHERE ss.id_tecnico_realiza = @id_tecnico AND ef.estado = 'arrival_registered' AND @ref < ss.fecha_fin_programado;
            IF EXISTS (SELECT 1 FROM @pend)
            BEGIN
                SELECT @folios = STRING_AGG(CAST(t.folio AS nvarchar(30)), N',') WITHIN GROUP (ORDER BY t.inicio, t.folio)
                FROM (SELECT TOP (20) g.folio, g.inicio FROM (SELECT folio, MIN(inicio) AS inicio FROM @pend GROUP BY folio) AS g ORDER BY g.inicio, g.folio) AS t;
                SET @mensaje = N'El técnico atiende un servicio en curso: ' + ISNULL(@folios, N'');
                THROW 51342, @mensaje, 1;
            END;
        END;
        UPDATE dbo.empleado SET activo = @activar WHERE id_empleado = @id_tecnico;
        INSERT INTO dbo.bitacora_evento_cuenta (id_empleado, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
        VALUES (@id_tecnico, CASE WHEN @activar = 1 THEN 'record_reactivated' ELSE 'record_deactivated' END, 'receptionist', @id_actor, @ip_cliente, @motivo, @ref);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
    SELECT @id_tecnico AS technicianId, @activar AS isActive, @ref AS changedAt;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_tecnico
    @hash_token binary(32),
    @id_tecnico int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @hash_token, @id_tecnico = @id_tecnico, @activar = @activar, @motivo = @motivo,
        @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Busqueda y ficha del paciente (recepcion nunca actua solo con el numero interno) xd
-- ============================================================ xd

-- Busca por una sola regla segun la forma del texto (nunca por id_paciente): CURP exacta, folio CIT, folio SRV, correo (contiene @), telefono (solo digitos,
-- espacios o guiones y al menos 7 digitos) o nombre completo; los comodines %, _ y [ del texto se escapan. De 3 a 100 caracteres (51009), TOP (50). Sin datos
-- clinicos. El parametro es mas ancho que 100 para que un texto largo se rechace en lugar de truncarse en silencio xd
-- Resultado: patientId, fullName, birthDate, isMinor, curp, phone, contactEmail, hasAccount, isActive, guardianId, guardianName xd
CREATE OR ALTER PROCEDURE dbo.usp_buscar_pacientes_recepcion
    @hash_token binary(32),
    @texto nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME(), @id_actor int, @rol varchar(20), @t nvarchar(4000), @patron nvarchar(4000), @digitos nvarchar(100), @hoy date;
    DECLARE @ids TABLE (id_paciente int NOT NULL PRIMARY KEY);
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    SET @t = LTRIM(RTRIM(@texto));
    IF @t IS NULL OR LEN(@t) < 3 OR LEN(@t) > 100 THROW 51009, N'Escriba de 3 a 100 caracteres para buscar.', 1;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    SET @patron = N'%' + REPLACE(REPLACE(REPLACE(REPLACE(@t, N'\', N'\\'), N'%', N'\%'), N'_', N'\_'), N'[', N'\[') + N'%';
    SET @digitos = REPLACE(REPLACE(@t, N' ', N''), N'-', N'');
    IF LEN(@t) = 18 AND UPPER(@t) COLLATE Latin1_General_BIN2 LIKE N'[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
        INSERT INTO @ids SELECT p.id_paciente FROM dbo.paciente AS p WHERE p.curp = UPPER(@t);
    ELSE IF UPPER(@t) COLLATE Latin1_General_BIN2 LIKE N'CIT-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'
        INSERT INTO @ids SELECT DISTINCT c.id_paciente FROM dbo.cita AS c WHERE c.folio = UPPER(@t);
    ELSE IF UPPER(@t) COLLATE Latin1_General_BIN2 LIKE N'SRV-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'
        INSERT INTO @ids SELECT DISTINCT r.id_paciente FROM dbo.reserva_servicio AS r WHERE r.folio = UPPER(@t) AND r.id_paciente IS NOT NULL;
    ELSE IF CHARINDEX(N'@', @t) > 0
        INSERT INTO @ids
        SELECT p.id_paciente FROM dbo.paciente AS p LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario
        WHERE p.correo_contacto LIKE @patron ESCAPE N'\' COLLATE Latin1_General_CI_AI OR cu.correo_acceso LIKE @patron ESCAPE N'\' COLLATE Latin1_General_CI_AI;
    ELSE IF @t NOT LIKE N'%[^0-9 -]%' AND LEN(@digitos) >= 7
        INSERT INTO @ids
        SELECT p.id_paciente FROM dbo.paciente AS p
        WHERE REPLACE(REPLACE(p.telefono, N' ', N''), N'-', N'') LIKE N'%' + @digitos + N'%';
    ELSE
        INSERT INTO @ids
        SELECT p.id_paciente FROM dbo.paciente AS p
        WHERE (p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'')) LIKE @patron ESCAPE N'\' COLLATE Latin1_General_CI_AI;
    SELECT TOP (50) v.patientId AS patientId, v.fullName AS fullName, v.birthDate AS birthDate,
           CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor,
           v.curp AS curp, v.phone AS phone, v.contactEmail AS contactEmail, v.hasAccount AS hasAccount, v.isActive AS isActive,
           g.id_tutor AS guardianId, g.nombre_tutor AS guardianName
    FROM @ids AS i
    JOIN dbo.vw_pacientes_recepcion AS v ON v.patientId = i.id_paciente
    JOIN dbo.paciente AS p ON p.id_paciente = i.id_paciente
    OUTER APPLY (SELECT TOP (1) tu.id_tutor AS id_tutor, tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
                 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
                 WHERE pt.id_paciente = p.id_paciente AND pt.activo = 1
                 ORDER BY pt.id_paciente_tutor) AS g
    ORDER BY v.fullName, v.patientId;
END;
GO

-- Ficha de recepcion: cuatro conjuntos y nunca contenido clinico (RN-14). 1 encabezado (las columnas de la busqueda mas gender y createdAt); 2 vinculos
-- (relation 'guardian' con el tutor activo del menor, o 'minor' con cada menor con vinculo activo de un tutor; guardianId, patientId, name, birthDate, phone,
-- email, relationship y hasAccount; patientId del tutor es el de su paciente si tiene cuenta); 3 citas, de la mas reciente a la mas antigua; 4 servicios.
-- Los beneficios gratuitos siguen en usp_listar_beneficios_gratuitos_recepcion (029). Paciente inexistente: 51242. @conjunto (1 a 4, como en 015) devuelve solo
-- ese conjunto y sirve a las pruebas, porque un INSERT ... EXEC no lee varios conjuntos; la aplicacion lo omite y recibe los cuatro xd
CREATE OR ALTER PROCEDURE dbo.usp_ficha_paciente_recepcion
    @hash_token binary(32),
    @id_paciente int,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME(), @id_actor int, @rol varchar(20), @hoy date, @id_cuenta int;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    IF @id_paciente IS NULL THROW 51009, N'Falta el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente) THROW 51242, N'El paciente no existe.', 1;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    IF @conjunto IS NOT NULL AND @conjunto NOT IN (1, 2, 3, 4) THROW 51009, N'El conjunto pedido no existe.', 1;
    SELECT @id_cuenta = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;

    IF @conjunto IS NULL OR @conjunto = 1
    SELECT v.patientId AS patientId, v.fullName AS fullName, v.birthDate AS birthDate,
           CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor,
           v.curp AS curp, v.phone AS phone, v.contactEmail AS contactEmail, v.hasAccount AS hasAccount, v.isActive AS isActive,
           g.id_tutor AS guardianId, g.nombre_tutor AS guardianName, v.gender AS gender, v.createdAt AS createdAt
    FROM dbo.vw_pacientes_recepcion AS v
    JOIN dbo.paciente AS p ON p.id_paciente = v.patientId
    OUTER APPLY (SELECT TOP (1) tu.id_tutor AS id_tutor, tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
                 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
                 WHERE pt.id_paciente = p.id_paciente AND pt.activo = 1
                 ORDER BY pt.id_paciente_tutor) AS g
    WHERE v.patientId = @id_paciente;

    IF @conjunto IS NULL OR @conjunto = 2
    SELECT x.relation, x.guardianId, x.patientId, x.name, x.birthDate, x.phone, x.email, x.relationship, x.hasAccount
    FROM (
        SELECT CAST('guardian' AS varchar(8)) AS relation, tu.id_tutor AS guardianId, tp.id_paciente AS patientId,
               tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS name,
               CONVERT(char(10), tu.fecha_nacimiento, 23) AS birthDate, tu.telefono AS phone, tu.correo_contacto AS email, pt.parentesco AS relationship,
               CAST(CASE WHEN tu.id_cuenta_usuario IS NULL THEN 0 ELSE 1 END AS bit) AS hasAccount, pt.id_paciente_tutor AS orden
        FROM dbo.paciente_tutor AS pt
        JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
        LEFT JOIN dbo.paciente AS tp ON tp.id_cuenta_usuario = tu.id_cuenta_usuario
        WHERE pt.id_paciente = @id_paciente AND pt.activo = 1
        UNION ALL
        SELECT 'minor', NULL, m.id_paciente, m.nombre + N' ' + m.apellido_paterno + ISNULL(N' ' + m.apellido_materno, N''), CONVERT(char(10), m.fecha_nacimiento, 23),
               NULL, NULL, pt.parentesco, CAST(CASE WHEN m.id_cuenta_usuario IS NULL THEN 0 ELSE 1 END AS bit), pt.id_paciente_tutor
        FROM dbo.tutor AS tu
        JOIN dbo.paciente_tutor AS pt ON pt.id_tutor = tu.id_tutor AND pt.activo = 1
        JOIN dbo.paciente AS m ON m.id_paciente = pt.id_paciente
        WHERE @id_cuenta IS NOT NULL AND tu.id_cuenta_usuario = @id_cuenta
    ) AS x
    ORDER BY x.relation, x.orden;

    IF @conjunto IS NULL OR @conjunto = 3
    SELECT c.folio AS folio, esp.nombre AS specialty, dbo.fn_nombre_doctor(c.id_doctor) AS doctor, c.fecha_inicio AS startAt,
           CAST(ef.id_estado AS varchar(18)) AS statusCode, ec.nombre AS [status],
           CAST(CASE WHEN c.precio = 0 OR pg.fecha_verificacion IS NOT NULL THEN 1 ELSE 0 END AS bit) AS paid,
           CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree
    FROM dbo.cita AS c
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    OUTER APPLY (SELECT TOP (1) p2.fecha_verificacion
                 FROM dbo.linea_captura AS l2 JOIN dbo.pago_en_linea AS p2 ON p2.id_linea_captura = l2.id_linea_captura
                 WHERE l2.id_cita = c.id_cita AND l2.estado = 'paid'
                 ORDER BY p2.id_pago_en_linea) AS pg
    WHERE c.id_paciente = @id_paciente
    ORDER BY c.fecha_inicio DESC, c.folio;

    IF @conjunto IS NULL OR @conjunto = 4
    SELECT ss.id_solicitud_servicio AS requestId, r.folio AS folio, ss.nombre_servicio_congelado AS [service], ss.nombre_laboratorio_congelado AS laboratory,
           ss.fecha_inicio_programado AS startAt, ef.estado AS statusCode,
           CAST(CASE ef.estado WHEN 'pending_collection' THEN CASE WHEN ef.cobro_vencido = 1 THEN N'Cobro vencido' ELSE N'Pendiente de cobro' END
                               WHEN 'to_perform' THEN N'Por realizar' WHEN 'arrival_registered' THEN N'Llegada registrada'
                               WHEN 'performed' THEN N'Realizado' WHEN 'no_show' THEN N'No acudió' END AS nvarchar(30)) AS [status],
           pg.pagada AS paid
    FROM dbo.solicitud_servicio AS ss
    JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
    CROSS APPLY dbo.fn_estado_efectivo_solicitud(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado,
                                                 CAST(CASE WHEN l.id_llegada IS NULL THEN 0 ELSE 1 END AS bit), @ref) AS ef
    CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pg
    WHERE r.id_paciente = @id_paciente
    ORDER BY ss.fecha_inicio_programado DESC, ss.id_solicitud_servicio;
END;
GO

-- ============================================================ xd
-- Reserva de una cita en nombre del paciente (UI-R03 "Agendar cita", SPEC-011/CA-15) xd
-- ============================================================ xd

-- Misma firma que usp_agendar_cita (015) pero con el token en lugar de la cuenta. El paciente inexistente da 51242; el interno de 005 vuelve a validar activo,
-- edad y especialidad (D-69), 48 horas, 3 meses, cita pendiente con el mismo medico (51005, con el folio) y horario. La cita queda en estado 1 con su linea de
-- captura: el pago sigue en linea (D-04) y recepcion no cobra. Resultado: el del interno (folio, status, paymentReference, paymentDeadline, price) xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita_recepcion
    @hash_token binary(32),
    @id_paciente int,
    @id_doctor int,
    @id_especialidad smallint,
    @fecha_inicio datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME(), @id_actor int, @rol varchar(20), @inicio_utc datetime2(3);
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    IF @id_paciente IS NULL OR @id_doctor IS NULL OR @id_especialidad IS NULL OR @fecha_inicio IS NULL
        THROW 51009, N'Faltan datos obligatorios para agendar la cita.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente) THROW 51242, N'El paciente no existe.', 1;
    SET @inicio_utc = CONVERT(datetime2(3), SWITCHOFFSET(@fecha_inicio, '+00:00'));
    EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = @id_paciente, @id_doctor = @id_doctor, @id_especialidad = @id_especialidad,
        @fecha_inicio_utc = @inicio_utc, @fecha_referencia = NULL, @id_cuenta_agenda = @id_actor;
END;
GO

-- ============================================================ xd
-- Registro de un menor por recepcion con el tutor elegido entre los pacientes existentes (D-124, D-67) xd
-- ============================================================ xd

-- Interno con referencia de tiempo; no se concede. Los datos del menor se validan como en usp_vincular_menor_tutor_con_referencia (034): 51250 y 51251. El tutor debe
-- existir (51242) y ser un paciente adulto activo con cuenta activa (51344; PROVISIONAL: el modelo no liga un tutor a un paciente sin cuenta). Candados:
-- menor_curp_<CURP> (51257 si hay carrera) y cita_paciente_<tutor>, el mismo que toma la baja del paciente; el tutor se lee despues de los candados. Una CURP que ya
-- existe da 51252 con un vinculo activo o 51065 si no (recepcion no vuelve a vincular aqui). Crea el paciente sin cuenta con id_cuenta_registro = la recepcionista,
-- la fila de tutor de la cuenta del tutor si falta, el vinculo activo y el evento record_registered. Resultado: patientId, fullName, guardianId, guardianName xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_menor_recepcion_con_referencia
    @hash_token binary(32),
    @id_paciente_tutor int,
    @curp varchar(30),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @genero varchar(20),
    @parentesco nvarchar(4000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_actor int, @rol varchar(20), @hoy date, @rc int, @numero int, @recurso nvarchar(255);
    DECLARE @id_tutor int, @id_paciente int, @existente int, @tut_nac date, @tut_activo bit, @tut_cuenta int, @tut_cuenta_activa bit, @nombre_tutor nvarchar(200);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    SET @curp = UPPER(LTRIM(RTRIM(@curp)));
    SET @nombre = dbo.fn_texto_limpio(@nombre);
    SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
    SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
    SET @parentesco = dbo.fn_texto_limpio(@parentesco);
    IF @id_paciente_tutor IS NULL OR @curp IS NULL OR @fecha_nacimiento IS NULL
       OR LEN(@curp) <> 18 OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
       OR @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60
       OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
       OR LEN(ISNULL(@apellido_materno, N'')) > 60
       OR @genero IS NULL OR @genero NOT IN ('female', 'male', 'other', 'undisclosed')
       OR @parentesco IS NULL OR @parentesco = N'' OR LEN(@parentesco) > 40
       OR @fecha_nacimiento > @hoy
        THROW 51250, N'Los datos del menor no son válidos.', 1;
    IF dbo.fn_edad_paciente(@fecha_nacimiento, @hoy) >= 18 THROW 51251, N'Esta persona es mayor de edad. Solo puede vincular a menores de 18 años.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SET @recurso = N'menor_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51257, N'Otra operación vinculaba esta CURP al mismo tiempo; intente de nuevo.', 1;
        SET @recurso = N'cita_paciente_' + CAST(@id_paciente_tutor AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        SELECT @tut_nac = p.fecha_nacimiento, @tut_activo = p.activo, @tut_cuenta = p.id_cuenta_usuario
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.id_paciente = @id_paciente_tutor;
        IF @tut_nac IS NULL THROW 51242, N'El paciente no existe.', 1;
        IF @tut_cuenta IS NOT NULL SELECT @tut_cuenta_activa = cu.activo FROM dbo.cuenta_usuario AS cu WHERE cu.id_cuenta_usuario = @tut_cuenta;
        IF @tut_activo = 0 OR @tut_cuenta IS NULL OR ISNULL(@tut_cuenta_activa, 0) = 0 OR dbo.fn_edad_paciente(@tut_nac, @hoy) < 18
            THROW 51344, N'El tutor debe ser un paciente adulto activo con cuenta.', 1;

        SELECT @existente = p.id_paciente FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.curp = @curp;
        IF @existente IS NOT NULL
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = @existente AND pt.activo = 1)
                THROW 51252, N'Este menor ya está vinculado a otro tutor.', 1;
            THROW 51065, N'Este paciente ya está registrado.', 1;
        END;

        -- La fila de tutor de la cuenta del tutor, creada con los datos de su paciente la primera vez (como en 034) xd
        SELECT @id_tutor = t.id_tutor FROM dbo.tutor AS t WITH (UPDLOCK, HOLDLOCK) WHERE t.id_cuenta_usuario = @tut_cuenta;
        IF @id_tutor IS NULL
        BEGIN
            INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, id_cuenta_registro, fecha_creacion)
            SELECT p.id_cuenta_usuario, p.nombre, p.apellido_paterno, p.apellido_materno, p.fecha_nacimiento, p.genero, @id_actor, @ref
            FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente_tutor;
            SET @id_tutor = SCOPE_IDENTITY();
        END;
        SELECT @nombre_tutor = tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') FROM dbo.tutor AS tu WHERE tu.id_tutor = @id_tutor;

        INSERT INTO dbo.paciente (nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, id_cuenta_registro, fecha_creacion)
        VALUES (@nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @genero, @curp, @id_actor, @ref);
        SET @id_paciente = SCOPE_IDENTITY();
        INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, fecha_vinculacion, id_cuenta_vincula)
        VALUES (@id_paciente, @id_tutor, @parentesco, 1, @ref, @id_actor);
        INSERT INTO dbo.bitacora_evento_cuenta (id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_paciente, 'record_registered', 'receptionist', @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada (uq_paciente_curp o uq_paciente_tutor_activo) solo puede venir de una carrera xd
        IF @numero IN (2601, 2627) THROW 51257, N'Otra operación vinculaba esta CURP al mismo tiempo; intente de nuevo.', 1;
        THROW;
    END CATCH;
    SELECT @id_paciente AS patientId, @nombre + N' ' + @apellido_paterno + ISNULL(N' ' + @apellido_materno, N'') AS fullName,
           @id_tutor AS guardianId, @nombre_tutor AS guardianName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_registrar_menor_recepcion
    @hash_token binary(32),
    @id_paciente_tutor int,
    @curp varchar(30),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @genero varchar(20),
    @parentesco nvarchar(4000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_menor_recepcion_con_referencia @hash_token = @hash_token, @id_paciente_tutor = @id_paciente_tutor, @curp = @curp, @nombre = @nombre,
        @apellido_paterno = @apellido_paterno, @apellido_materno = @apellido_materno, @fecha_nacimiento = @fecha_nacimiento, @genero = @genero,
        @parentesco = @parentesco, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Detalle de una cita y de un servicio para recepcion (D-130, D-120, UI-R09; RN-14) xd
-- ============================================================ xd

-- Tres conjuntos y nunca diagnostico, hallazgos, receta ni resultados. 1 encabezado: folio, patientId, patient, isMinor, guardianName, specialty, doctor, room,
-- startAt, endAt, statusCode (estado efectivo), status, isFree, paid, paidAt, paymentDeadline, refundState (completed, processing o nulo), arrivedAt,
-- arrivalRegisteredBy, identityDocumentType, arrivalGuardianName, replacesFolio (la cita origen si esta es gratuita) y replacementFolio (la gratuita creada desde
-- esta). 2 historial de estados de vw_bitacora_estado_cita (fromStatus, toStatus, changedAt, actor; sin el motivo, PROVISIONAL), ascendente. 3 solicitudes de
-- cancelacion del medico (requestedAt, reason, decision, decidedAt). Una inasistencia efectiva que el barrido aun no escribio no sale en el historial.
-- @conjunto (1 a 3, como en 015) devuelve solo ese conjunto, para las pruebas; la aplicacion lo omite y recibe los tres xd
CREATE OR ALTER PROCEDURE dbo.usp_detalle_cita_recepcion
    @hash_token binary(32),
    @folio_cita varchar(20),
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME(), @id_actor int, @rol varchar(20), @id_cita int;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    IF @folio_cita IS NULL THROW 51009, N'Falta el folio de la cita.', 1;
    SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio_cita;
    IF @id_cita IS NULL THROW 51019, N'La cita no existe.', 1;
    IF @conjunto IS NOT NULL AND @conjunto NOT IN (1, 2, 3) THROW 51009, N'El conjunto pedido no existe.', 1;

    IF @conjunto IS NULL OR @conjunto = 1
    SELECT c.folio AS folio, c.id_paciente AS patientId,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
           CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor,
           g.nombre_tutor AS guardianName, esp.nombre AS specialty, dbo.fn_nombre_doctor(c.id_doctor) AS doctor, co.codigo AS room,
           c.fecha_inicio AS startAt, c.fecha_fin AS endAt, CAST(ef.id_estado AS varchar(18)) AS statusCode, ec.nombre AS [status],
           CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree,
           CAST(CASE WHEN c.precio = 0 OR pg.fecha_verificacion IS NOT NULL THEN 1 ELSE 0 END AS bit) AS paid,
           pg.fecha_verificacion AS paidAt,
           CASE WHEN ef.id_estado = 1 THEN c.fecha_limite_pago END AS paymentDeadline,
           rf.estado AS refundState,
           l.fecha_llegada AS arrivedAt, COALESCE(rec.nombre, cr.identificador_institucional) AS arrivalRegisteredBy,
           l.tipo_documento_identidad AS identityDocumentType,
           tl.nombre + N' ' + tl.apellido_paterno + ISNULL(N' ' + tl.apellido_materno, N'') AS arrivalGuardianName,
           orig.folio AS replacesFolio, repl.folio AS replacementFolio
    FROM dbo.cita AS c
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
    LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
    LEFT JOIN dbo.cuenta_usuario AS cr ON cr.id_cuenta_usuario = l.id_cuenta_registra
    LEFT JOIN dbo.tutor AS tl ON tl.id_tutor = l.id_tutor
    OUTER APPLY (SELECT TOP (1) e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS nombre
                 FROM dbo.empleado AS e WHERE e.id_cuenta_usuario = l.id_cuenta_registra) AS rec
    OUTER APPLY (SELECT TOP (1) tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
                 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
                 WHERE pt.id_paciente = c.id_paciente AND pt.activo = 1
                 ORDER BY pt.id_paciente_tutor) AS g
    OUTER APPLY (SELECT TOP (1) p2.fecha_verificacion
                 FROM dbo.linea_captura AS l2 JOIN dbo.pago_en_linea AS p2 ON p2.id_linea_captura = l2.id_linea_captura
                 WHERE l2.id_cita = c.id_cita AND l2.estado = 'paid'
                 ORDER BY p2.id_pago_en_linea) AS pg
    OUTER APPLY (SELECT TOP (1) CAST(CASE WHEN sr.estado = 'completed' THEN 'completed' ELSE 'processing' END AS varchar(12)) AS estado
                 FROM dbo.solicitud_reembolso AS sr
                 WHERE sr.id_cita = c.id_cita AND sr.estado IN ('pending', 'processing', 'completed')
                 ORDER BY sr.id_solicitud_reembolso DESC) AS rf
    OUTER APPLY (SELECT TOP (1) o.folio AS folio FROM dbo.reemplazo_cita AS rp JOIN dbo.cita AS o ON o.id_cita = rp.id_cita_reemplazada
                 WHERE rp.id_reemplazo_cita = c.id_cita) AS orig
    OUTER APPLY (SELECT TOP (1) f.folio AS folio FROM dbo.reemplazo_cita AS rp JOIN dbo.cita AS f ON f.id_cita = rp.id_reemplazo_cita
                 WHERE rp.id_cita_reemplazada = c.id_cita) AS repl
    WHERE c.id_cita = @id_cita;

    IF @conjunto IS NULL OR @conjunto = 2
    SELECT v.estado_anterior AS fromStatus, v.estado_nuevo AS toStatus, v.fecha_registro AS changedAt, v.actor AS actor
    FROM dbo.vw_bitacora_estado_cita AS v
    WHERE v.folio_cita = @folio_cita
    ORDER BY v.fecha_registro, v.id_bitacora_estado_cita;

    IF @conjunto IS NULL OR @conjunto = 3
    SELECT sc.fecha_solicitud AS requestedAt, sc.motivo AS reason, sc.estado AS decision, sc.fecha_decision AS decidedAt
    FROM dbo.solicitud_cancelacion AS sc
    WHERE sc.id_cita = @id_cita
    ORDER BY sc.fecha_solicitud, sc.id_solicitud_cancelacion;
END;
GO

-- Una fila con las mismas expresiones de cliente, folio, laboratorio y estado que fn_servicios_recepcion (036): requestId, folio, customer, customerKind,
-- isMinor, guardianName, service, laboratory, startAt, endAt, statusCode, status, paid, paymentChannel (online, cashier o nulo), paidAt, bookingChannel
-- (online o reception, el canal de reserva), purchasedAt, arrivedAt, arrivalRegisteredBy, identityDocumentType y technician. Nunca el resultado (RN-14) xd
CREATE OR ALTER PROCEDURE dbo.usp_detalle_servicio_recepcion
    @hash_token binary(32),
    @id_solicitud_servicio int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME(), @id_actor int, @rol varchar(20);
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    IF @id_solicitud_servicio IS NULL THROW 51009, N'Falta la solicitud de servicio.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss WHERE ss.id_solicitud_servicio = @id_solicitud_servicio)
        THROW 51125, N'La solicitud de servicio no existe.', 1;
    SELECT ss.id_solicitud_servicio AS requestId, r.folio AS folio,
           COALESCE(p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''), c.nombre + N' ' + c.apellido_paterno + ISNULL(N' ' + c.apellido_materno, N'')) AS customer,
           CAST(CASE WHEN r.id_paciente IS NULL THEN 'walk_in' ELSE 'patient' END AS varchar(10)) AS customerKind,
           CAST(CASE WHEN p.id_paciente IS NOT NULL THEN CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18 THEN 1 ELSE 0 END
                     WHEN c.id_cliente_sin_cuenta IS NOT NULL
                     THEN CASE WHEN dbo.fn_edad_paciente(c.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18 THEN 1 ELSE 0 END
                     ELSE 0 END AS bit) AS isMinor,
           CASE WHEN p.id_paciente IS NOT NULL
                THEN CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18 THEN g.nombre_tutor END -- el paciente adulto no muestra tutor, como fn_registro_llegadas xd
                WHEN dbo.fn_edad_paciente(c.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18
                THEN tc.nombre + N' ' + tc.apellido_paterno + ISNULL(N' ' + tc.apellido_materno, N'') END AS guardianName,
           ss.nombre_servicio_congelado AS [service], ss.nombre_laboratorio_congelado AS laboratory,
           ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt, ef.estado AS statusCode,
           CAST(CASE ef.estado WHEN 'pending_collection' THEN CASE WHEN ef.cobro_vencido = 1 THEN N'Cobro vencido' ELSE N'Pendiente de cobro' END
                               WHEN 'to_perform' THEN N'Por realizar' WHEN 'arrival_registered' THEN N'Llegada registrada'
                               WHEN 'performed' THEN N'Realizado' WHEN 'no_show' THEN N'No acudió' END AS nvarchar(30)) AS [status],
           pg.pagada AS paid, pg.canal_pago AS paymentChannel, pg.fecha_pago AS paidAt,
           CAST(CASE r.canal_reserva WHEN 'online' THEN 'online' WHEN 'cashier' THEN 'reception' END AS varchar(10)) AS bookingChannel,
           r.fecha_creacion AS purchasedAt,
           l.fecha_llegada AS arrivedAt, COALESCE(rec.nombre, cr.identificador_institucional) AS arrivalRegisteredBy, l.tipo_documento_identidad AS identityDocumentType,
           em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician
    FROM dbo.solicitud_servicio AS ss
    JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    LEFT JOIN dbo.paciente AS p ON p.id_paciente = r.id_paciente
    LEFT JOIN dbo.cliente_sin_cuenta AS c ON c.id_cliente_sin_cuenta = r.id_cliente_sin_cuenta
    LEFT JOIN dbo.tutor AS tc ON tc.id_tutor = c.id_tutor
    LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
    LEFT JOIN dbo.cuenta_usuario AS cr ON cr.id_cuenta_usuario = l.id_cuenta_registra
    LEFT JOIN dbo.empleado AS em ON em.id_empleado = ss.id_tecnico_realiza
    OUTER APPLY (SELECT TOP (1) e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS nombre
                 FROM dbo.empleado AS e WHERE e.id_cuenta_usuario = l.id_cuenta_registra) AS rec
    OUTER APPLY (SELECT TOP (1) tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
                 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
                 WHERE pt.id_paciente = p.id_paciente AND pt.activo = 1
                 ORDER BY pt.id_paciente_tutor) AS g
    CROSS APPLY dbo.fn_estado_efectivo_solicitud(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado,
                                                 CAST(CASE WHEN l.id_llegada IS NULL THEN 0 ELSE 1 END AS bit), @ref) AS ef
    CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pg
    WHERE ss.id_solicitud_servicio = @id_solicitud_servicio;
END;
GO

-- ============================================================ xd
-- Reposiciones gratuitas pendientes de todos los pacientes (UI-R08 1, D-80, D-102) xd
-- ============================================================ xd

-- Interno con referencia de tiempo; no se concede. Una fila por inasistencia (motivo no_show) cuyo plazo de 48 h para reservar la reposicion sigue abierto y que
-- no se uso: las columnas de fn_beneficios_gratuitos (041) en el orden de usp_listar_beneficios_gratuitos_con_referencia mas patient, isMinor y guardianName.
-- canBook es 1 porque quien lee es recepcion. La reserva sigue en usp_agendar_cita_gratuita_recepcion (029). Orden por deadline xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_reposiciones_recepcion_con_referencia
    @hash_token binary(32),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_actor int, @rol varchar(20), @hoy date;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    SELECT b.folio, b.reason, b.patientId, b.specialtyId, b.specialty, b.originalDoctorId, b.originalDoctor, b.originalStartAt, b.openedAt, b.deadline, b.state, b.freeFolio,
           CAST(1 AS bit) AS canBook, b.caseReason, b.declaredBy, b.choiceAt,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
           CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor,
           g.nombre_tutor AS guardianName
    FROM dbo.paciente AS p
    CROSS APPLY dbo.fn_beneficios_gratuitos(p.id_paciente, @ref) AS b
    OUTER APPLY (SELECT TOP (1) tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
                 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
                 WHERE pt.id_paciente = p.id_paciente AND pt.activo = 1
                 ORDER BY pt.id_paciente_tutor) AS g
    WHERE b.reason = 'no_show' AND b.state = 'available'
      AND EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = p.id_paciente AND c.id_estado_cita IN (2, 7)
                    AND c.fecha_inicio > DATEADD(hour, -49, @ref))
    ORDER BY b.deadline, b.folio;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_listar_reposiciones_recepcion
    @hash_token binary(32)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_listar_reposiciones_recepcion_con_referencia @hash_token = @hash_token, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Redefinidos xd
-- ============================================================ xd

-- fn_registro_llegadas (017): se agrega la rama de servicios con UNION ALL; la rama de consultas es la de 017 sin cambios. Una fila por solicitud de servicio
-- con el mismo filtro de filas que fn_servicios_recepcion (036). kind = 'service', itemId = id_solicitud_servicio, place = laboratorio, channel = canal de
-- RESERVA (online o reception) y windowState con la ventana de +-15 minutos de 51170: arrived con llegada, not_applicable si el estado efectivo no es to_perform
-- o no esta pagada. guardianId y guardianName: el tutor del vinculo activo de un paciente menor o el tutor de un cliente sin cuenta (el que exige 51015) xd
CREATE OR ALTER FUNCTION dbo.fn_registro_llegadas (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT CAST('consultation' AS varchar(12)) AS kind,
       c.id_cita AS itemId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(m.es_menor AS bit) AS isMinor,
       CASE WHEN m.es_menor = 1 THEN g.id_tutor END AS guardianId,
       CASE WHEN m.es_menor = 1 THEN g.nombre_tutor END AS guardianName,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       CAST(NULL AS nvarchar(120)) AS [service],
       co.codigo AS place,
       CAST(NULL AS nvarchar(180)) AS technician,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS localDate,
       t.nombre AS shift,
       CAST(ef.id_estado AS varchar(18)) AS statusCode,
       ec.nombre AS [status],
       CAST(CASE WHEN c.precio = 0
                 OR EXISTS (SELECT 1 FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
                            WHERE lc.id_cita = c.id_cita)
                 THEN 1 ELSE 0 END AS bit) AS paid,
       CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree,
       CAST(CASE r.codigo WHEN 'patient' THEN 'online' WHEN 'receptionist' THEN 'reception' END AS varchar(10)) AS channel,
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN l.id_llegada IS NOT NULL THEN 'arrived'
                 WHEN ef.id_estado <> 2 THEN 'not_applicable'
                 WHEN @ref < DATEADD(minute, -15, c.fecha_inicio) THEN 'before'
                 WHEN @ref <= DATEADD(minute, 15, c.fecha_inicio) THEN 'open'
                 ELSE 'closed' END AS varchar(14)) AS windowState
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
JOIN dbo.turno AS t ON t.id_turno = c.id_turno
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = c.id_cuenta_agenda
JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT TOP (1) tu.id_tutor AS id_tutor,
                    tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
             FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
             WHERE pt.id_paciente = c.id_paciente AND pt.activo = 1
             ORDER BY pt.id_paciente_tutor) AS g
UNION ALL
SELECT CAST('service' AS varchar(12)) AS kind,
       ss.id_solicitud_servicio AS itemId,
       rs.folio AS folio,
       COALESCE(pa.nombre + N' ' + pa.apellido_paterno + ISNULL(N' ' + pa.apellido_materno, N''), cl.nombre + N' ' + cl.apellido_paterno + ISNULL(N' ' + cl.apellido_materno, N'')) AS patient,
       CAST(CASE WHEN pa.id_paciente IS NOT NULL
                 THEN CASE WHEN dbo.fn_edad_paciente(pa.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18 THEN 1 ELSE 0 END
                 WHEN cl.id_cliente_sin_cuenta IS NOT NULL
                 THEN CASE WHEN dbo.fn_edad_paciente(cl.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18 THEN 1 ELSE 0 END
                 ELSE 0 END AS bit) AS isMinor,
       CASE WHEN pa.id_paciente IS NOT NULL
            THEN CASE WHEN dbo.fn_edad_paciente(pa.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18 THEN gs.id_tutor END
            ELSE CASE WHEN dbo.fn_edad_paciente(cl.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18 THEN cl.id_tutor END END AS guardianId,
       CASE WHEN pa.id_paciente IS NOT NULL
            THEN CASE WHEN dbo.fn_edad_paciente(pa.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18 THEN gs.nombre_tutor END
            ELSE CASE WHEN dbo.fn_edad_paciente(cl.fecha_nacimiento, CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date)) < 18
                      THEN tcl.nombre + N' ' + tcl.apellido_paterno + ISNULL(N' ' + tcl.apellido_materno, N'') END END AS guardianName,
       CAST(NULL AS nvarchar(200)) AS doctor,
       ss.nombre_servicio_congelado AS [service],
       ss.nombre_laboratorio_congelado AS place,
       em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician,
       ss.fecha_inicio_programado AS startAt,
       ss.fecha_fin_programado AS endAt,
       CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date) AS localDate,
       ts.nombre AS shift,
       CAST(efs.estado AS varchar(18)) AS statusCode,
       CAST(CASE efs.estado WHEN 'pending_collection' THEN CASE WHEN efs.cobro_vencido = 1 THEN N'Cobro vencido' ELSE N'Pendiente de cobro' END
                            WHEN 'to_perform' THEN N'Por realizar' WHEN 'arrival_registered' THEN N'Llegada registrada'
                            WHEN 'performed' THEN N'Realizado' WHEN 'no_show' THEN N'No acudió' END AS nvarchar(30)) AS [status],
       pgs.pagada AS paid,
       CAST(0 AS bit) AS isFree,
       CAST(CASE rs.canal_reserva WHEN 'online' THEN 'online' WHEN 'cashier' THEN 'reception' END AS varchar(10)) AS channel,
       ls.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN ls.id_llegada IS NOT NULL THEN 'arrived'
                 WHEN efs.estado <> 'to_perform' OR pgs.pagada = 0 THEN 'not_applicable'
                 WHEN @ref < DATEADD(minute, -15, ss.fecha_inicio_programado) THEN 'before'
                 WHEN @ref <= DATEADD(minute, 15, ss.fecha_inicio_programado) THEN 'open'
                 ELSE 'closed' END AS varchar(14)) AS windowState
FROM dbo.solicitud_servicio AS ss
JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
JOIN dbo.turno AS ts ON ts.id_turno = ss.id_turno_programado
LEFT JOIN dbo.paciente AS pa ON pa.id_paciente = rs.id_paciente
LEFT JOIN dbo.cliente_sin_cuenta AS cl ON cl.id_cliente_sin_cuenta = rs.id_cliente_sin_cuenta
LEFT JOIN dbo.tutor AS tcl ON tcl.id_tutor = cl.id_tutor
LEFT JOIN dbo.llegada AS ls ON ls.id_solicitud_servicio = ss.id_solicitud_servicio
LEFT JOIN dbo.empleado AS em ON em.id_empleado = ss.id_tecnico_realiza
OUTER APPLY (SELECT TOP (1) tu.id_tutor AS id_tutor,
                    tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
             FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
             WHERE pt.id_paciente = pa.id_paciente AND pt.activo = 1
             ORDER BY pt.id_paciente_tutor) AS gs
CROSS APPLY dbo.fn_estado_efectivo_solicitud(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado,
                                             CAST(CASE WHEN ls.id_llegada IS NULL THEN 0 ELSE 1 END AS bit), @ref) AS efs
CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pgs
WHERE ss.fecha_inicio_programado IS NOT NULL;
GO
EXEC sys.sp_refreshview N'dbo.vw_registro_llegadas';
GO

-- vw_consultas_en_curso_recepcion (018): arrivedAt al final y, con UNION ALL, la consulta nunca iniciada (D-140): cita en estado 2 con llegada, sin receta y con
-- la ventana clinica abierta; startedAt es nulo y canDeclare es 1 desde la hora de inicio (PROVISIONAL). La rama de la consulta iniciada no cambia. Nunca
-- diagnostico, hallazgos ni lineas xd
CREATE OR ALTER VIEW dbo.vw_consultas_en_curso_recepcion
AS
SELECT c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS room,
       c.fecha_inicio AS startAt,
       r.fecha_inicio AS startedAt,
       dbo.fn_fin_ventana_clinica(c.fecha_inicio) AS windowEndsAt,
       CAST(CASE WHEN c.id_estado_cita = 2 AND dbo.fn_recepcion_puede_declarar(c.fecha_inicio, r.fecha_inicio, SYSUTCDATETIME()) = 1 THEN 1 ELSE 0 END AS bit) AS canDeclare,
       l.fecha_llegada AS arrivedAt
FROM dbo.receta AS r
JOIN dbo.cita AS c ON c.id_cita = r.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
WHERE r.estado = 'in_progress'
UNION ALL
SELECT c.folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''),
       dbo.fn_nombre_doctor(c.id_doctor),
       co.codigo,
       c.fecha_inicio,
       CAST(NULL AS datetime2(3)),
       dbo.fn_fin_ventana_clinica(c.fecha_inicio),
       CAST(CASE WHEN SYSUTCDATETIME() >= c.fecha_inicio THEN 1 ELSE 0 END AS bit),
       l.fecha_llegada
FROM dbo.cita AS c
JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
WHERE c.id_estado_cita = 2
  AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r2 WHERE r2.id_cita = c.id_cita)
  AND dbo.fn_ventana_clinica_abierta(c.fecha_inicio, SYSUTCDATETIME()) = 1;
GO

-- usp_declarar_consulta_incompleta_con_referencia (018): solo cambia la linea de la consulta no iniciada. El medico sin receta sigue con 51146 (D-140 no le da esto).
-- Recepcion sin receta: sin llegada 51146; antes de la hora de inicio 51146; con atencion distinta de none 51009 (la atencion parcial exige receta, ck del caso).
-- Luego sigue a usp_marcar_consulta_incompleta como antes; el caso queda con id_receta nulo. La revision fn_recepcion_puede_declarar queda solo para la
-- consulta iniciada (receta en curso): D-92 sigue ahi. D-140 supera en parte a D-92 y a Q-8. Interno; no se concede xd
-- Resultado: caseId, appointmentFolio, appointmentStatus xd
CREATE OR ALTER PROCEDURE dbo.usp_declarar_consulta_incompleta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta int,
    @tipo varchar(12),
    @motivo nvarchar(4000),
    @atencion varchar(8),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @cerro bit, @estado_receta varchar(12), @id_caso int, @valida int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta IS NULL OR @tipo NOT IN ('doctor', 'receptionist') THROW 51009, N'Faltan el folio de la cita o la cuenta.', 1;
        SET @motivo = LTRIM(RTRIM(@motivo));
        IF dbo.fn_texto_en_blanco(@motivo) = 1 THROW 51009, N'El motivo de la declaración es obligatorio.', 1;
        IF LEN(@motivo) > 300 THROW 51009, N'El motivo no puede pasar de 300 caracteres.', 1;
        IF @atencion IS NULL OR @atencion NOT IN ('none', 'partial') THROW 51009, N'La atención brindada debe ser none o partial.', 1;

        IF @tipo = 'doctor'
        BEGIN
            SELECT @id_doctor = d.id_doctor
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
            WHERE cu.id_cuenta_usuario = @id_cuenta AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
            IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
        END
        ELSE
        BEGIN
            SELECT @valida = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            WHERE cu.id_cuenta_usuario = @id_cuenta AND cu.activo = 1 AND r.codigo = 'receptionist';
            IF @valida IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
        END;

        BEGIN TRANSACTION;
        EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        IF @cerro = 1
        BEGIN
            COMMIT TRANSACTION;
            THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
        END;
        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @estado_receta IS NOT NULL AND @estado_receta <> 'in_progress' THROW 51143, N'La consulta ya no está en curso.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;
        IF @estado_receta IS NULL
        BEGIN
            -- D-140: el medico no declara sin consulta iniciada; recepcion si, con llegada, desde la hora de inicio y sin atencion (PROVISIONAL) xd
            IF @tipo = 'doctor' THROW 51146, N'No hay una consulta iniciada que declarar incompleta.', 1;
            IF NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita) THROW 51146, N'Sin llegada registrada no hay consulta que declarar.', 1;
            IF @ref < @inicio THROW 51146, N'Aún no llega la hora de la cita.', 1;
            IF @atencion <> 'none' THROW 51009, N'Sin consulta iniciada la atención brindada es none.', 1;
        END
        ELSE IF @tipo = 'receptionist' AND dbo.fn_recepcion_puede_declarar(@inicio, (SELECT r.fecha_inicio FROM dbo.receta AS r WHERE r.id_cita = @id_cita), @ref) = 0
            THROW 51146, N'Recepción declara solo consultas iniciadas el día de la cita y dentro de la ventana clínica.', 1;

        EXEC dbo.usp_marcar_consulta_incompleta @id_cita = @id_cita, @tipo_declara = @tipo, @id_cuenta = @id_cuenta, @motivo = @motivo, @atencion = @atencion,
            @ip_cliente = @ip_cliente, @ref = @ref, @id_caso = @id_caso OUTPUT;

        SELECT @id_caso AS caseId, c.folio AS appointmentFolio, ec.nombre AS appointmentStatus
        FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- vw_seguimiento_recepcion (009): se quita el tipo "Sin llegada a 15 minutos" (D-131: la inasistencia es automatica, D-91). "Pagada sin desenlace" no cambia xd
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
                 WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND c.fecha_fin < SYSUTCDATETIME()
                      AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita AND r.estado = 'issued')
                     THEN N'Pagada sin desenlace'
             END AS tipo_seguimiento) AS x
WHERE ef.id_estado = 2
  AND x.tipo_seguimiento IS NOT NULL;
GO

-- usp_listar_beneficios_gratuitos_recepcion (029, envoltorio): solo se agrega 51242 si el paciente no existe (antes devolvia una lista vacia). El interno
-- comun usp_listar_beneficios_gratuitos_con_referencia (041) no se toca xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_beneficios_gratuitos_recepcion
    @identificador_recepcion varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    IF @identificador_recepcion IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la recepcionista o el paciente.', 1;
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente) THROW 51242, N'El paciente no existe.', 1;
    EXEC dbo.usp_listar_beneficios_gratuitos_con_referencia @id_cuenta_actor = @cuenta, @id_paciente = @id_paciente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Permisos (D-51): solo EXECUTE sobre los envoltorios; los _con_referencia no se conceden. Las vistas redefinidas conservan su SELECT xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_estado_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_estado_tecnico TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_buscar_pacientes_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_ficha_paciente_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_agendar_cita_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_menor_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_detalle_cita_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_detalle_servicio_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_reposiciones_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_beneficios_gratuitos_recepcion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_registro_llegadas TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_consultas_en_curso_recepcion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_seguimiento_recepcion TO rol_portal_paciente;
GO
PRINT N'042_recepcion_pacientes_registro_bajas: aplicada';
GO
