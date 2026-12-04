/*
  005_procedimientos.sql xd
  Procedimientos de la base Hospital: vencimiento de citas, agenda de citas y listados de la agenda xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER xd
  D-91: la reserva llama a usp_marcar_inasistencias (de 009); una base ya construida vuelve a correr 005, 008 y 009 en ese orden xd
  Los errores de negocio se lanzan con THROW 51001 a 51010 (misma tabla que app/server/errors.ts) xd
  El procedimiento interno recibe la referencia de tiempo para poder probarlo con fechas fijas xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Vence las citas pendientes de pago cuyo plazo ya paso: cita, linea de captura y bitacora cubren el mismo conjunto xd
-- Ademas de doctor y paciente acepta un consultorio opcional (al final) para liberar horarios retenidos por otro doctor xd
CREATE OR ALTER PROCEDURE dbo.usp_vencer_citas
    @fecha_referencia datetime2(3) = NULL,
    @id_doctor int = NULL,
    @id_paciente int = NULL,
    @id_consultorio smallint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int;
    DECLARE @ref datetime2(3);
    DECLARE @vencidas TABLE (
        id_cita int NOT NULL,
        folio varchar(20) NOT NULL,
        fecha_inicio datetime2(3) NOT NULL,
        id_especialidad smallint NOT NULL,
        precio decimal(12,2) NOT NULL,
        id_politica_cancelacion smallint NOT NULL
    );
    BEGIN TRY
        IF @propia = 1 BEGIN TRANSACTION;
        -- Candado global de la agenda; si ya se tiene dentro de la reserva, se vuelve a pedir sin problema xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        UPDATE c
        SET c.id_estado_cita = 3,
            c.fecha_cancelacion = @ref,
            c.derecho_reembolso = 0.00
        OUTPUT inserted.id_cita, inserted.folio, inserted.fecha_inicio, inserted.id_especialidad, inserted.precio, inserted.id_politica_cancelacion
        INTO @vencidas (id_cita, folio, fecha_inicio, id_especialidad, precio, id_politica_cancelacion)
        FROM dbo.cita AS c
        WHERE c.id_estado_cita = 1
          AND c.fecha_limite_pago < @ref
          AND (   (@id_doctor IS NULL AND @id_paciente IS NULL AND @id_consultorio IS NULL)
               OR c.id_doctor = @id_doctor
               OR c.id_paciente = @id_paciente
               OR c.id_consultorio = @id_consultorio);

        UPDATE lc
        SET lc.estado = 'expired'
        FROM dbo.linea_captura AS lc
        JOIN @vencidas AS v ON v.id_cita = lc.id_cita;

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        SELECT v.id_cita, v.folio, @ref, 1, 3, v.fecha_inicio,
               v.id_especialidad, v.precio, v.id_politica_cancelacion, 0, 'system', NULL,
               N'Vencimiento del plazo de pago de 8 horas.'
        FROM @vencidas AS v;

        IF @propia = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Marcador de posicion de usp_marcar_inasistencias (D-91) con la misma firma que el real: en el script unico, 007 (semilla) reserva antes de que corra 009,
-- y el aplicativo no ve metadatos de ese procedimiento interno, asi que la reserva lo llama siempre y no con OBJECT_ID. 009 lo reemplaza con el procedimiento
-- real. Solo se crea si falta, para que volver a correr 005 no degrade el real; una base ya construida vuelve a correr 005, 008 y 009 juntos, en ese orden xd
IF OBJECT_ID(N'dbo.usp_marcar_inasistencias', N'P') IS NULL
    EXEC (N'CREATE PROCEDURE dbo.usp_marcar_inasistencias @fecha_referencia datetime2(3) = NULL, @id_paciente int = NULL, @marcadas int = NULL OUTPUT AS BEGIN SET NOCOUNT ON; SET @marcadas = 0; END');
GO

-- Reserva interna con referencia de tiempo explicita; no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita_con_referencia
    @id_paciente int,
    @id_doctor int,
    @id_especialidad smallint,
    @fecha_inicio_utc datetime2(3),
    @fecha_referencia datetime2(3) = NULL,
    @id_cuenta_agenda int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @msg nvarchar(500);
    DECLARE @ref datetime2(3), @fecha_local_ref date;
    DECLARE @nacimiento date, @pac_activo bit, @cta_paciente int, @cta_tutor int;
    DECLARE @doc_especialidad smallint, @doc_activo bit, @emp_activo bit, @atiende_menores bit;
    DECLARE @esp_codigo char(3), @esp_activa bit, @precio decimal(12,2);
    DECLARE @es_menor_ref bit, @cuenta int, @es_recepcion bit;
    DECLARE @fecha_local_inicio date, @edad_inicio int;
    DECLARE @id_consultorio smallint, @id_turno tinyint;
    DECLARE @id_politica smallint, @folio_previo varchar(20);
    DECLARE @n int, @folio varchar(20), @id_cita int, @codigo char(20), @fin datetime2(3), @limite datetime2(3);
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego doctor y paciente xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- Parametros obligatorios; se revisan antes de armar los nombres de los candados xd
        IF @id_paciente IS NULL OR @id_doctor IS NULL OR @id_especialidad IS NULL OR @fecha_inicio_utc IS NULL
            THROW 51009, N'Faltan datos obligatorios para agendar la cita.', 1;

        SET @recurso = N'cita_doctor_' + CAST(@id_doctor AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_paciente_' + CAST(@id_paciente AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SET @fecha_local_ref = CAST(dbo.fn_hora_local(@ref) AS date);
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_doctor = @id_doctor, @id_paciente = @id_paciente;
        -- Y la inasistencia automatica de las citas del paciente (D-91, definida en 009): una cita ya sin llegada pasados 15 minutos no bloquea la nueva reserva con 51005 xd
        EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref, @id_paciente = @id_paciente;

        -- Validaciones de forma y existencia (51009) xd
        IF DATEPART(minute, @fecha_inicio_utc) NOT IN (0, 30) OR DATEPART(second, @fecha_inicio_utc) <> 0 OR DATEPART(millisecond, @fecha_inicio_utc) <> 0
            THROW 51009, N'La hora de inicio debe estar en la rejilla de 30 minutos.', 1;

        SELECT @nacimiento = p.fecha_nacimiento, @pac_activo = p.activo, @cta_paciente = p.id_cuenta_usuario
        FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF @nacimiento IS NULL THROW 51009, N'El paciente no existe.', 1;

        SELECT @doc_especialidad = d.id_especialidad, @doc_activo = d.activo, @emp_activo = e.activo, @atiende_menores = d.atiende_menores
        FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
        WHERE d.id_doctor = @id_doctor;
        IF @doc_especialidad IS NULL THROW 51009, N'El doctor no existe.', 1;

        SELECT @esp_codigo = s.codigo_institucional, @esp_activa = s.activo, @precio = s.precio_consulta
        FROM dbo.especialidad AS s WHERE s.id_especialidad = @id_especialidad;
        IF @esp_codigo IS NULL THROW 51009, N'La especialidad no existe.', 1;
        IF @doc_especialidad <> @id_especialidad THROW 51009, N'El doctor no pertenece a la especialidad indicada.', 1;

        -- Cuenta que agenda: recepcion (cualquier paciente), el propio paciente o el tutor activo de un menor xd
        SELECT @cta_tutor = t.id_cuenta_usuario
        FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
        WHERE pt.id_paciente = @id_paciente AND pt.activo = 1;
        SET @es_menor_ref = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @fecha_local_ref) < 18 THEN 1 ELSE 0 END;

        IF @id_cuenta_agenda IS NOT NULL
        BEGIN
            SELECT @cuenta = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            WHERE cu.id_cuenta_usuario = @id_cuenta_agenda AND cu.activo = 1
              AND (r.codigo = 'receptionist'
                   OR cu.id_cuenta_usuario = @cta_paciente
                   OR (cu.id_cuenta_usuario = @cta_tutor AND @es_menor_ref = 1));
        END
        ELSE
        BEGIN
            SELECT @cuenta = cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu
            WHERE cu.id_cuenta_usuario = @cta_paciente AND cu.activo = 1;
            IF @cuenta IS NULL AND @es_menor_ref = 1
                SELECT @cuenta = cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu
                WHERE cu.id_cuenta_usuario = @cta_tutor AND cu.activo = 1;
            -- Un paciente inactivo conserva su cuenta propia en cualquier estado, para que falle con 51007 y no con 51009 xd
            IF @cuenta IS NULL AND @pac_activo = 0 AND @cta_paciente IS NOT NULL
                SET @cuenta = @cta_paciente;
            -- Igual para el menor inactivo sin cuenta propia: queda la del tutor del vinculo activo en cualquier estado xd
            IF @cuenta IS NULL AND @pac_activo = 0 AND @es_menor_ref = 1 AND @cta_tutor IS NOT NULL
                SET @cuenta = @cta_tutor;
        END;
        IF @cuenta IS NULL THROW 51009, N'No hay una cuenta autorizada para agendar la cita de este paciente.', 1;
        SELECT @es_recepcion = CASE WHEN r.codigo = 'receptionist' THEN 1 ELSE 0 END
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.id_cuenta_usuario = @cuenta;

        -- Reglas de negocio, en orden: gana la primera que falle xd
        IF @pac_activo = 0 THROW 51007, N'El paciente no esta activo.', 1;
        IF @doc_activo = 0 OR @emp_activo = 0 OR @esp_activa = 0 THROW 51008, N'El medico o la especialidad no esta disponible.', 1;

        SET @fecha_local_inicio = CAST(dbo.fn_hora_local(@fecha_inicio_utc) AS date);
        SET @edad_inicio = dbo.fn_edad_paciente(@nacimiento, @fecha_local_inicio);
        IF @edad_inicio < 18
        BEGIN
            IF @esp_codigo <> 'PED' AND @atiende_menores = 0
                THROW 51006, N'El medico no atiende menores de edad.', 1;
        END
        ELSE IF @esp_codigo = 'PED'
            THROW 51006, N'Pediatria solo atiende a menores de edad.', 1;

        SELECT @id_consultorio = b.id_consultorio, @id_turno = b.id_turno
        FROM dbo.fn_bloque_para_inicio(@id_doctor, @fecha_inicio_utc) AS b;
        IF @id_consultorio IS NULL THROW 51002, N'El horario esta fuera de la agenda del medico.', 1;

        IF @fecha_inicio_utc < DATEADD(hour, 48, @ref)
            THROW 51003, N'La cita debe agendarse con al menos 48 horas de anticipacion.', 1;
        IF @fecha_inicio_utc >= dbo.fn_limite_tres_meses(@ref)
            THROW 51004, N'La cita no puede agendarse con mas de 3 meses de anticipacion.', 1;

        -- Candado del consultorio y liberacion de retenciones vencidas que lo ocupan xd
        SET @recurso = N'cita_consultorio_' + CAST(@id_consultorio AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_consultorio = @id_consultorio;

        SET @folio_previo = NULL;
        SELECT TOP (1) @folio_previo = c.folio FROM dbo.cita AS c
        WHERE c.id_paciente = @id_paciente AND c.id_doctor = @id_doctor
          AND (c.id_estado_cita = 2 OR (c.id_estado_cita = 1 AND c.fecha_limite_pago >= @ref))
        ORDER BY c.fecha_inicio;
        IF @folio_previo IS NOT NULL
        BEGIN
            SET @msg = CONCAT(N'Ya existe una cita pendiente con este medico (folio ', @folio_previo, N').');
            THROW 51005, @msg, 1;
        END;

        SET @fin = DATEADD(minute, 120, @fecha_inicio_utc);
        SET @folio_previo = NULL;
        SELECT TOP (1) @folio_previo = c.folio FROM dbo.cita AS c
        WHERE (c.id_doctor = @id_doctor OR c.id_consultorio = @id_consultorio OR c.id_paciente = @id_paciente)
          AND (c.id_estado_cita = 2 OR (c.id_estado_cita = 1 AND c.fecha_limite_pago >= @ref))
          AND c.fecha_inicio < @fin AND c.fecha_fin > @fecha_inicio_utc
        ORDER BY c.fecha_inicio;
        IF @folio_previo IS NOT NULL
        BEGIN
            SET @msg = CONCAT(N'El horario ya esta ocupado (folio ', @folio_previo, N').');
            THROW 51001, @msg, 1;
        END;

        -- Altas: cita, linea de captura y bitacora xd
        SELECT TOP (1) @id_politica = pc.id_politica_cancelacion
        FROM dbo.politica_cancelacion AS pc
        WHERE pc.fecha_vigencia_inicio <= @fecha_local_ref AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= @fecha_local_ref)
        ORDER BY pc.fecha_vigencia_inicio DESC;
        IF @id_politica IS NULL THROW 51009, N'No hay una politica de cancelacion vigente.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_folio_cita;
        SET @folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(@ref)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
        SET @limite = DATEADD(hour, 8, @ref);

        INSERT INTO dbo.cita
            (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
             fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
        VALUES
            (@folio, @id_paciente, @id_doctor, @id_especialidad, @id_consultorio, @id_turno, @id_politica, 1,
             @fecha_inicio_utc, @fin, @precio, @limite, @cuenta, @ref);
        SET @id_cita = SCOPE_IDENTITY();

        SET @codigo = '048261203301' + RIGHT('00000000' + CAST(NEXT VALUE FOR dbo.seq_linea_captura AS varchar(20)), 8);
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado)
        VALUES (@id_cita, @codigo, @precio, 'MXN', @ref, @limite, 'issued');

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        VALUES
            (@id_cita, @folio, @ref, NULL, 1, @fecha_inicio_utc,
             @id_especialidad, @precio, @id_politica, 0,
             CASE WHEN @es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END, @cuenta,
             CASE WHEN @es_recepcion = 1 THEN N'Agendada por recepción; plazo de pago de 8 horas.' ELSE N'Agendada en línea; plazo de pago de 8 horas.' END);

        SELECT @folio AS folio,
               (SELECT ec.nombre FROM dbo.estado_cita AS ec WHERE ec.id_estado_cita = 1) AS status,
               @codigo AS paymentReference,
               @limite AS paymentDeadline,
               @precio AS price;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @numero int = ERROR_NUMBER();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera por el mismo horario xd
        IF @numero IN (2601, 2627) THROW 51001, N'El horario ya esta ocupado.', 1;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada de la aplicacion: convierte el instante a UTC y reserva con la hora real xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita
    @id_paciente int,
    @id_doctor int,
    @id_especialidad smallint,
    @fecha_inicio datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    IF @fecha_inicio IS NULL THROW 51009, N'Falta la fecha de inicio de la cita.', 1;
    DECLARE @inicio_utc datetime2(3) = CONVERT(datetime2(3), SWITCHOFFSET(@fecha_inicio, '+00:00'));
    EXEC dbo.usp_agendar_cita_con_referencia
        @id_paciente = @id_paciente, @id_doctor = @id_doctor, @id_especialidad = @id_especialidad,
        @fecha_inicio_utc = @inicio_utc, @fecha_referencia = NULL, @id_cuenta_agenda = NULL;
END;
GO

-- Especialidades activas; con paciente, solo las que puede usar dentro de la ventana de reserva (D-69) xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_especialidades
    @id_paciente int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME();
    DECLARE @nacimiento date, @menor_inicio bit = 0, @adulto_fin bit = 0;
    DECLARE @inicio_ventana date = CAST(dbo.fn_hora_local(DATEADD(hour, 48, @ref)) AS date);
    DECLARE @fin_ventana date = DATEADD(day, -1, CAST(dbo.fn_hora_local(dbo.fn_limite_tres_meses(@ref)) AS date));
    IF @id_paciente IS NOT NULL
    BEGIN
        SELECT @nacimiento = p.fecha_nacimiento FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF @nacimiento IS NULL THROW 51009, N'El paciente no existe.', 1;
        SET @menor_inicio = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @inicio_ventana) < 18 THEN 1 ELSE 0 END;
        SET @adulto_fin = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @fin_ventana) >= 18 THEN 1 ELSE 0 END;
    END;

    SELECT e.id_especialidad AS id, e.codigo_institucional AS code, e.nombre AS name, e.precio_consulta AS price
    FROM dbo.especialidad AS e
    WHERE e.activo = 1
      AND (@id_paciente IS NULL
           OR (e.codigo_institucional = 'PED' AND @menor_inicio = 1)
           OR (e.codigo_institucional <> 'PED'
               AND (@adulto_fin = 1
                    OR (@menor_inicio = 1 AND EXISTS (
                            SELECT 1 FROM dbo.doctor AS d JOIN dbo.empleado AS em ON em.id_empleado = d.id_doctor
                            WHERE d.id_especialidad = e.id_especialidad AND d.activo = 1 AND em.activo = 1 AND d.atiende_menores = 1)))))
    ORDER BY e.nombre;
END;
GO

-- Doctores activos de una especialidad con su turno y sus dias; con paciente se filtra por edad en la ventana xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_doctores
    @id_especialidad smallint,
    @id_paciente int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME();
    DECLARE @hoy date = CAST(dbo.fn_hora_local(@ref) AS date);
    DECLARE @nacimiento date, @menor_inicio bit = 0, @adulto_fin bit = 0;
    DECLARE @inicio_ventana date = CAST(dbo.fn_hora_local(DATEADD(hour, 48, @ref)) AS date);
    DECLARE @fin_ventana date = DATEADD(day, -1, CAST(dbo.fn_hora_local(dbo.fn_limite_tres_meses(@ref)) AS date));
    DECLARE @es_ped bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad AS s WHERE s.id_especialidad = @id_especialidad AND s.codigo_institucional = 'PED') THEN 1 ELSE 0 END;
    IF @id_paciente IS NOT NULL
    BEGIN
        SELECT @nacimiento = p.fecha_nacimiento FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF @nacimiento IS NULL THROW 51009, N'El paciente no existe.', 1;
        SET @menor_inicio = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @inicio_ventana) < 18 THEN 1 ELSE 0 END;
        SET @adulto_fin = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @fin_ventana) >= 18 THEN 1 ELSE 0 END;
    END;

    SELECT d.id_doctor AS id,
           dbo.fn_nombre_doctor(d.id_doctor) AS name,
           CASE WHEN x.matutino = 1 AND x.vespertino = 1 THEN N'Matutino y vespertino'
                WHEN x.matutino = 1 THEN N'Matutino'
                WHEN x.vespertino = 1 THEN N'Vespertino'
                ELSE N'' END AS shift,
           ISNULL(x.dias, N'') AS days
    FROM dbo.doctor AS d
    JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor AND e.activo = 1
    OUTER APPLY (
        SELECT MAX(nd.m) AS matutino, MAX(nd.v) AS vespertino,
               STRING_AGG(nd.nombre_dia, N',') WITHIN GROUP (ORDER BY nd.dia) AS dias
        FROM (
            SELECT b.dia_semana AS dia,
                   CHOOSE(b.dia_semana, N'Lunes', N'Martes', N'Miércoles', N'Jueves', N'Viernes', N'Sábado', N'Domingo') AS nombre_dia,
                   MAX(CASE WHEN t.codigo = 'morning' THEN 1 ELSE 0 END) AS m,
                   MAX(CASE WHEN t.codigo = 'afternoon' THEN 1 ELSE 0 END) AS v
            FROM dbo.bloque_horario AS b
            JOIN dbo.turno AS t ON t.id_turno = b.id_turno
            WHERE b.id_doctor = d.id_doctor AND (b.fecha_vigencia_fin IS NULL OR b.fecha_vigencia_fin >= @hoy)
            GROUP BY b.dia_semana
        ) AS nd
    ) AS x
    WHERE d.id_especialidad = @id_especialidad
      AND d.activo = 1
      AND EXISTS (SELECT 1 FROM dbo.especialidad AS esp WHERE esp.id_especialidad = d.id_especialidad AND esp.activo = 1) -- especialidad inactiva no lista doctores xd
      AND (@id_paciente IS NULL
           OR (@es_ped = 1 AND @menor_inicio = 1)
           OR (@es_ped = 0 AND (@adulto_fin = 1 OR d.atiende_menores = 1)))
    ORDER BY name;
END;
GO

-- Horarios libres de un doctor en un dia local, como instantes UTC xd
CREATE OR ALTER PROCEDURE dbo.usp_horarios_doctor
    @id_doctor int,
    @fecha date
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
    -- Si el dia local completo no puede contener un inicio reservable (48 horas a 3 meses), devuelve el mismo conjunto de columnas vacio; evita el desbordamiento de fechas lejanas xd
    IF @fecha IS NULL
       OR @fecha < CAST(dbo.fn_hora_local(DATEADD(hour, 48, @ahora)) AS date)
       OR @fecha >= CAST(dbo.fn_hora_local(dbo.fn_limite_tres_meses(@ahora)) AS date)
    BEGIN
        SELECT CAST(NULL AS datetime2(3)) AS startAt, CAST(NULL AS datetime2(3)) AS endAt WHERE 1 = 0;
        RETURN;
    END;
    SELECT h.fecha_inicio AS startAt, h.fecha_fin AS endAt
    FROM dbo.fn_horarios_doctor(
            @id_doctor,
            dbo.fn_utc_desde_local(CAST(@fecha AS datetime2(3))),
            dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(@fecha AS datetime2(3)))),
            SYSUTCDATETIME()) AS h
    ORDER BY h.fecha_inicio;
END;
GO
