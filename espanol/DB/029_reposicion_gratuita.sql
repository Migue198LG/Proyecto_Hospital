/*
  029_reposicion_gratuita.sql xd
  Cita gratuita de seguimiento (tras una consulta incompleta, estado 8) y de reposicion (tras un No acudio, estado 7), dentro de 48 horas
  (D-80, refinada por D-101 y D-102; D-43, D-79, D-81, D-91; RN-59, RN-64; SPEC-006). Errores 51220 a 51229 xd
  No cambia el esquema: la liga con la cita original y con su caso ya existe en dbo.reemplazo_cita (001; uq_reemplazo_cita_original = una sola por cita original)
  y la eleccion del paciente en dbo.caso_seguimiento_consulta. No redefine ningun objeto existente. Se puede volver a correr (CREATE OR ALTER, GRANT) xd
  Reglas que aplica el agendado gratuito:
  - lo agenda el paciente, su tutor activo si es menor, o recepcion a nombre del paciente presente; misma persona y misma especialidad que la original; el
    medico original va preseleccionado en la pantalla pero puede ser otro de la misma especialidad (51224 si es de otra);
  - sin cargo ni linea de captura: nace en estado 2, con precio 0 y sin fecha limite de pago, y deja su fila en reemplazo_cita (motivo no_show o
    incomplete_consultation, con el caso en el segundo); la bitacora de estados registra NULL -> 2;
  - plazo de 48 horas (51222): desde la apertura del caso (seguimiento, D-80) o desde inicio + 15 minutos de la original (reposicion, D-102; es el
    instante en que el No acudio surte efecto, D-91). Se aplica la inasistencia automatica antes de revisar, asi que no depende de que corra el barrido;
  - una sola por cita original (51221, uq_reemplazo_cita_original): si la gratuita termina en No acudio no hay otra (D-101), y si el paciente la cancela
    pierde el beneficio sin reembolso (la fila de reemplazo se conserva); una cita gratuita nunca genera otra gratuita (51220, PROVISIONAL sin ID 1, que ademas toca P-28: que una gratuita no pueda completarse esta abierto);
  - si el paciente ya eligio el reembolso del caso (D-79) no hay seguimiento (51223); un caso con seguimiento ya elegido da 51221;
  - siguen valiendo RN-01 (de 48 horas a 3 meses: 51003, 51004), RN-03 (una cita pendiente por medico: 51005), la rejilla y la agenda del medico (51002),
    el traslape (51001), la edad y la pediatria (51006) y los inactivos (51007, 51008); el candado agenda_citas va primero, como en 005 y 009;
  - una cuenta que no puede agendar por ese paciente recibe 51019, el mismo error de una cita inexistente, para no revelar su existencia.
  Errores: 51220 la cita no da derecho a una gratuita; 51221 el beneficio ya se uso o se perdio; 51222 vencio el plazo de 48 horas; 51223 el paciente eligio
  el reembolso del caso; 51224 el medico no es de la especialidad de la cita original xd
  Antes de leer el estado de la original el agendado aplica la ventana clinica (usp_aplicar_ventana_clinica, 018): una consulta en curso pasada de 24 h sin barrido
  abre su caso bajo demanda. La lectura no escribe (una lectura no abre casos): puede mostrar el beneficio hasta que corra el barrido de la ventana clinica.
  La lista trae canBook: 0 para el tutor de un paciente adulto (puede verla, D-67, pero no agendar: el agendado le da 51019) y 1 para el paciente, el tutor de un menor y recepcion.
  Lecturas PROVISIONALES: sin ID 1 (una gratuita no genera otra; D-101 solo respalda el No acudio, el resto toca P-28) y sin ID 2 (la lista de beneficios muestra tambien los usados, perdidos y vencidos;
  el plazo vencido se muestra como 'expired' para que el portal explique por que ya no se ofrece). Depende de 005, 009, 013, 015 y 018 xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Beneficios gratuitos de un paciente a una fecha de referencia xd
-- ============================================================ xd

-- (canBook lo agrega el procedimiento de lectura, que conoce la cuenta.) Una fila por cita original que da o dio derecho a una gratuita (estado efectivo 7 u 8 con caso, y que no sea ya una cita gratuita). state: available,
-- used (ya agendada), forfeited (agendada y cancelada por el paciente: pierde el beneficio sin reembolso), refund_chosen (eligio el reembolso del caso) o
-- expired (paso el plazo). deadline es el ultimo instante para agendarla; las fechas van en UTC xd
CREATE OR ALTER FUNCTION dbo.fn_beneficios_gratuitos (@id_paciente int, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.id_cita AS id_cita_original,
       c.folio AS folio,
       CASE WHEN ef.id_estado = 8 THEN 'incomplete_consultation' ELSE 'no_show' END AS reason,
       c.id_paciente AS patientId,
       c.id_especialidad AS specialtyId,
       esp.nombre AS specialty,
       c.id_doctor AS originalDoctorId,
       dbo.fn_nombre_doctor(c.id_doctor) AS originalDoctor,
       c.fecha_inicio AS originalStartAt,
       d.apertura AS openedAt,
       DATEADD(hour, 48, d.apertura) AS deadline,
       CASE WHEN f.id_cita IS NOT NULL AND f.id_estado_cita = 4 THEN 'forfeited'
            WHEN f.id_cita IS NOT NULL THEN 'used'
            WHEN cs.eleccion_paciente = 'refund' THEN 'refund_chosen'
            WHEN @referencia_utc > DATEADD(hour, 48, d.apertura) THEN 'expired'
            ELSE 'available' END AS state,
       f.folio AS freeFolio
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @referencia_utc) AS ef
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
LEFT JOIN dbo.caso_seguimiento_consulta AS cs ON cs.id_cita = c.id_cita
LEFT JOIN dbo.reemplazo_cita AS rp ON rp.id_cita_reemplazada = c.id_cita
LEFT JOIN dbo.cita AS f ON f.id_cita = rp.id_reemplazo_cita
CROSS APPLY (SELECT CASE WHEN ef.id_estado = 8 THEN cs.fecha_apertura ELSE DATEADD(minute, 15, c.fecha_inicio) END AS apertura) AS d
WHERE c.id_paciente = @id_paciente
  AND ef.id_estado IN (7, 8)
  AND (ef.id_estado = 7 OR cs.id_caso_seguimiento_consulta IS NOT NULL)
  AND NOT EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS r WHERE r.id_reemplazo_cita = c.id_cita);
GO

-- Lectura interna con la cuenta ya resuelta: el paciente de la cuenta, su tutor activo o una recepcionista activa; otra cuenta da 51082 xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_beneficios_gratuitos_con_referencia
    @id_cuenta_actor int,
    @id_paciente int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
       AND NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1 AND r.codigo = 'receptionist')
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    -- canBook: quien agenda es recepcion, el propio paciente o el tutor activo de un menor (la misma regla del agendado); el tutor de un adulto solo lee xd
    DECLARE @puede bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol JOIN dbo.paciente AS p ON p.id_paciente = @id_paciente
        WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1
          AND (r.codigo = 'receptionist'
               OR p.id_cuenta_usuario = cu.id_cuenta_usuario
               OR (dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18
                   AND EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                               WHERE pt.id_paciente = @id_paciente AND pt.activo = 1 AND t.id_cuenta_usuario = cu.id_cuenta_usuario)))) THEN 1 ELSE 0 END;
    SELECT b.folio, b.reason, b.patientId, b.specialtyId, b.specialty, b.originalDoctorId, b.originalDoctor, b.originalStartAt, b.openedAt, b.deadline, b.state, b.freeFolio,
           CAST(CASE WHEN b.state = 'available' THEN @puede ELSE 0 END AS bit) AS canBook
    FROM dbo.fn_beneficios_gratuitos(@id_paciente, @ref) AS b
    ORDER BY b.openedAt DESC, b.folio;
END;
GO

-- Lectura del paciente o de su tutor (sesion): la cuenta es obligatoria y debe poder ver al paciente (51082) xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_beneficios_gratuitos
    @id_cuenta_actor int,
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    EXEC dbo.usp_listar_beneficios_gratuitos_con_referencia @id_cuenta_actor = @id_cuenta_actor, @id_paciente = @id_paciente, @fecha_referencia = NULL;
END;
GO

-- Lectura de recepcion para agendar a nombre del paciente presente; solo folio, fechas, especialidad y medico, sin datos clinicos xd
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
    EXEC dbo.usp_listar_beneficios_gratuitos_con_referencia @id_cuenta_actor = @cuenta, @id_paciente = @id_paciente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Agendado de la cita gratuita xd
-- ============================================================ xd


-- Interno con referencia de tiempo explicita; no se concede a la aplicacion. La cuenta que agenda es obligatoria. Candados: agenda_citas, la cita original,
-- el medico, el paciente y el consultorio. Devuelve folio, status, price, originalFolio, reason y startAt (UTC) xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita_gratuita_con_referencia
    @folio_original varchar(20),
    @id_doctor int,
    @fecha_inicio_utc datetime2(3),
    @id_cuenta_agenda int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @msg nvarchar(500);
    DECLARE @ref datetime2(3), @fecha_local_ref date;
    DECLARE @id_orig int, @id_paciente int, @id_especialidad smallint, @estado_orig tinyint, @inicio_orig datetime2(3);
    DECLARE @nacimiento date, @pac_activo bit, @cta_paciente int, @cta_tutor int, @es_menor_ref bit, @cuenta int, @es_recepcion bit;
    DECLARE @doc_especialidad smallint, @doc_activo bit, @emp_activo bit, @atiende_menores bit, @esp_codigo char(3), @esp_activa bit;
    DECLARE @id_caso int, @estado_caso varchar(18), @eleccion varchar(10), @fecha_apertura datetime2(3), @motivo varchar(24), @limite datetime2(3);
    DECLARE @fecha_local_inicio date, @edad_inicio int, @id_consultorio smallint, @id_turno tinyint, @id_politica smallint;
    DECLARE @folio_previo varchar(20), @n int, @folio varchar(20), @id_cita int, @fin datetime2(3), @cerro bit;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Candado global de la agenda primero, como 005 y 009 xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        IF @folio_original IS NULL OR @id_doctor IS NULL OR @fecha_inicio_utc IS NULL OR @id_cuenta_agenda IS NULL
            THROW 51009, N'Faltan datos obligatorios para agendar la cita gratuita.', 1;

        SELECT @id_orig = c.id_cita, @id_paciente = c.id_paciente, @id_especialidad = c.id_especialidad
        FROM dbo.cita AS c WHERE c.folio = @folio_original;
        IF @id_orig IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;

        SET @recurso = N'cita_' + CAST(@id_orig AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_doctor_' + CAST(@id_doctor AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_paciente_' + CAST(@id_paciente AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SET @fecha_local_ref = CAST(dbo.fn_hora_local(@ref) AS date);
        -- Vencimiento de pagos e inasistencia automatica (D-91) del paciente, para que el estado 7 ya este escrito y no dependa del barrido xd
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_doctor = @id_doctor, @id_paciente = @id_paciente;
        EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref, @id_paciente = @id_paciente;

        IF DATEPART(minute, @fecha_inicio_utc) NOT IN (0, 30) OR DATEPART(second, @fecha_inicio_utc) <> 0 OR DATEPART(millisecond, @fecha_inicio_utc) <> 0
            THROW 51009, N'La hora de inicio debe estar en la rejilla de 30 minutos.', 1;

        SELECT @nacimiento = p.fecha_nacimiento, @pac_activo = p.activo, @cta_paciente = p.id_cuenta_usuario
        FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        SELECT @cta_tutor = t.id_cuenta_usuario
        FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
        WHERE pt.id_paciente = @id_paciente AND pt.activo = 1;
        SET @es_menor_ref = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @fecha_local_ref) < 18 THEN 1 ELSE 0 END;

        -- Cuenta que agenda: recepcion (paciente presente), el propio paciente o el tutor activo de un menor; otra cuenta recibe el error de la cita inexistente xd
        SELECT @cuenta = cu.id_cuenta_usuario, @es_recepcion = CASE WHEN r.codigo = 'receptionist' THEN 1 ELSE 0 END
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_agenda AND cu.activo = 1
          AND (r.codigo = 'receptionist'
               OR cu.id_cuenta_usuario = @cta_paciente
               OR (cu.id_cuenta_usuario = @cta_tutor AND @es_menor_ref = 1));
        IF @cuenta IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;

        -- Derecho a la gratuita (D-80, D-101, D-102): la original esta en 7 o en 8 con su caso, no es ya gratuita, no se uso, y esta dentro de 48 horas xd
        -- Una consulta en curso pasada de 24 h sin barrido abre su caso ahora (D-57; 018); con los candados de agenda y de la cita ya tomados xd
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_orig, @ref = @ref, @cerro = @cerro OUTPUT;
        SELECT @estado_orig = c.id_estado_cita, @inicio_orig = c.fecha_inicio FROM dbo.cita AS c WHERE c.id_cita = @id_orig;
        IF EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS r WHERE r.id_reemplazo_cita = @id_orig)
            THROW 51220, N'Esta cita ya es una cita gratuita y no da derecho a otra.', 1;
        IF EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS r WHERE r.id_cita_reemplazada = @id_orig)
            THROW 51221, N'El beneficio de la cita gratuita ya se usó o se perdió.', 1;
        IF @estado_orig = 8
        BEGIN
            SELECT @id_caso = cs.id_caso_seguimiento_consulta, @estado_caso = cs.estado_caso, @eleccion = cs.eleccion_paciente, @fecha_apertura = cs.fecha_apertura
            FROM dbo.caso_seguimiento_consulta AS cs WHERE cs.id_cita = @id_orig;
            IF @id_caso IS NULL THROW 51220, N'La cita no da derecho a una cita gratuita.', 1;
            IF @eleccion = 'refund' THROW 51223, N'El paciente eligió el reembolso de la consulta incompleta; ya no hay cita gratuita de seguimiento.', 1;
            IF @estado_caso <> 'awaiting_choice' THROW 51221, N'El beneficio de la cita gratuita ya se usó o se perdió.', 1;
            SET @motivo = 'incomplete_consultation';
            SET @limite = DATEADD(hour, 48, @fecha_apertura);
        END
        ELSE IF @estado_orig = 7
        BEGIN
            SET @motivo = 'no_show';
            -- D-102: las 48 horas cuentan desde el inicio mas 15 minutos, el instante en que el No acudio surte efecto (D-91) xd
            SET @limite = DATEADD(hour, 48, DATEADD(minute, 15, @inicio_orig));
        END
        ELSE
            THROW 51220, N'La cita no da derecho a una cita gratuita.', 1;
        IF @ref > @limite THROW 51222, N'Venció el plazo de 48 horas para agendar la cita gratuita.', 1;

        -- Datos del medico: de la misma especialidad que la cita original (el original va preseleccionado en la pantalla, pero puede cambiarse) xd
        SELECT @doc_especialidad = d.id_especialidad, @doc_activo = d.activo, @emp_activo = e.activo, @atiende_menores = d.atiende_menores
        FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
        WHERE d.id_doctor = @id_doctor;
        IF @doc_especialidad IS NULL THROW 51009, N'El doctor no existe.', 1;
        IF @doc_especialidad <> @id_especialidad THROW 51224, N'El médico no pertenece a la especialidad de la cita original.', 1;
        SELECT @esp_codigo = s.codigo_institucional, @esp_activa = s.activo FROM dbo.especialidad AS s WHERE s.id_especialidad = @id_especialidad;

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

        -- RN-01: de 48 horas a 3 meses de anticipacion, tambien para la gratuita xd
        IF @fecha_inicio_utc < DATEADD(hour, 48, @ref)
            THROW 51003, N'La cita debe agendarse con al menos 48 horas de anticipacion.', 1;
        IF @fecha_inicio_utc >= dbo.fn_limite_tres_meses(@ref)
            THROW 51004, N'La cita no puede agendarse con mas de 3 meses de anticipacion.', 1;

        SET @recurso = N'cita_consultorio_' + CAST(@id_consultorio AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_consultorio = @id_consultorio;

        -- RN-03: una cita pendiente por medico y paciente xd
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

        SELECT TOP (1) @id_politica = pc.id_politica_cancelacion
        FROM dbo.politica_cancelacion AS pc
        WHERE pc.fecha_vigencia_inicio <= @fecha_local_ref AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= @fecha_local_ref)
        ORDER BY pc.fecha_vigencia_inicio DESC;
        IF @id_politica IS NULL THROW 51009, N'No hay una politica de cancelacion vigente.', 1;

        -- Altas: la cita nace pagada pendiente (estado 2), a precio 0 y sin linea de captura ni plazo de pago (la original ya pago esta consulta, D-80); luego su
        -- fila de reemplazo, la eleccion del paciente en el caso y la bitacora xd
        SET @n = NEXT VALUE FOR dbo.seq_folio_cita;
        SET @folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(@ref)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
        INSERT INTO dbo.cita
            (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
             fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
        VALUES
            (@folio, @id_paciente, @id_doctor, @id_especialidad, @id_consultorio, @id_turno, @id_politica, 2,
             @fecha_inicio_utc, @fin, 0, NULL, @cuenta, @ref);
        SET @id_cita = SCOPE_IDENTITY();

        INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo, id_caso_seguimiento_consulta)
        VALUES (@id_cita, @id_orig, @motivo, @id_caso);

        IF @id_caso IS NOT NULL
            UPDATE dbo.caso_seguimiento_consulta
            SET eleccion_paciente = 'follow_up', fecha_eleccion_paciente = @ref, id_cuenta_eleccion_paciente = @cuenta, estado_caso = 'closed'
            WHERE id_caso_seguimiento_consulta = @id_caso;

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        VALUES
            (@id_cita, @folio, @ref, NULL, 2, @fecha_inicio_utc,
             @id_especialidad, 0, @id_politica, 0,
             CASE WHEN @es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END, @cuenta,
             CASE WHEN @motivo = 'no_show' THEN N'Reposición gratuita tras No acudió (D-80, D-102); sin cargo.' ELSE N'Seguimiento gratuito tras consulta incompleta (D-80); sin cargo.' END);

        SELECT @folio AS folio,
               (SELECT ec.nombre FROM dbo.estado_cita AS ec WHERE ec.id_estado_cita = 2) AS status,
               CAST(0 AS decimal(12,2)) AS price,
               @folio_original AS originalFolio,
               @motivo AS reason,
               @fecha_inicio_utc AS startAt;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @numero int = ERROR_NUMBER();
        DECLARE @texto nvarchar(2048) = ERROR_MESSAGE();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada es la carrera por el mismo horario o por el mismo beneficio (uq_reemplazo_cita_original, uq_reemplazo_cita_caso) xd
        IF @numero IN (2601, 2627)
        BEGIN
            IF @texto LIKE N'%uq_reemplazo_cita%' THROW 51221, N'El beneficio de la cita gratuita ya se usó o se perdió.', 1;
            THROW 51001, N'El horario ya esta ocupado.', 1;
        END;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada del paciente o del tutor (sesion): la cuenta es obligatoria y debe poder ver al paciente de la cita original; si no, 51019 xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita_gratuita
    @id_cuenta_actor int,
    @folio_original varchar(20),
    @id_doctor int,
    @fecha_inicio datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @folio_original IS NULL OR @id_doctor IS NULL OR @fecha_inicio IS NULL
        THROW 51009, N'Faltan datos obligatorios para agendar la cita gratuita.', 1;
    DECLARE @id_paciente int = (SELECT c.id_paciente FROM dbo.cita AS c WHERE c.folio = @folio_original);
    IF @id_paciente IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51019, N'La cita no existe para este paciente.', 1;
    DECLARE @inicio_utc datetime2(3) = CONVERT(datetime2(3), SWITCHOFFSET(@fecha_inicio, '+00:00'));
    EXEC dbo.usp_agendar_cita_gratuita_con_referencia
        @folio_original = @folio_original, @id_doctor = @id_doctor, @fecha_inicio_utc = @inicio_utc, @id_cuenta_agenda = @id_cuenta_actor, @fecha_referencia = NULL;
END;
GO

-- Punto de entrada de recepcion, a nombre del paciente presente (D-80): resuelve a la recepcionista activa por su identificador institucional xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita_gratuita_recepcion
    @identificador_recepcion varchar(20),
    @folio_original varchar(20),
    @id_doctor int,
    @fecha_inicio datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    IF @identificador_recepcion IS NULL OR @folio_original IS NULL OR @id_doctor IS NULL OR @fecha_inicio IS NULL
        THROW 51009, N'Faltan datos obligatorios para agendar la cita gratuita.', 1;
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    DECLARE @inicio_utc datetime2(3) = CONVERT(datetime2(3), SWITCHOFFSET(@fecha_inicio, '+00:00'));
    EXEC dbo.usp_agendar_cita_gratuita_con_referencia
        @folio_original = @folio_original, @id_doctor = @id_doctor, @fecha_inicio_utc = @inicio_utc, @id_cuenta_agenda = @cuenta, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Permisos: solo los envoltorios (D-51); los internos _con_referencia y la funcion no se conceden xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_listar_beneficios_gratuitos TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_beneficios_gratuitos_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_agendar_cita_gratuita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_agendar_cita_gratuita_recepcion TO rol_portal_paciente;
GO
