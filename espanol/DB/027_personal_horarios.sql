/*
  027_personal_horarios.sql xd
  Horarios del medico por bloques, descansos y ausencias (SPEC-011 conductas 7 y 8, modulo M2; D-73, D-97) xd
  Se puede volver a correr: las columnas y la restriccion nuevas se agregan solo si faltan y todo lo demas es CREATE OR ALTER xd
  Errores nuevos (bloque 51190 a 51209): 51190 SCHEDULE_RULE (el horario no cumple las reglas), 51191 SCHEDULE_ROOM_CONFLICT (otro medico tiene el consultorio, D-73),
  51192 SCHEDULE_STRANDS_APPOINTMENTS (citas quedarian fuera del horario; los folios van en el mensaje), 51193 SCHEDULE_UNCHANGED (nada que cambiar),
  51194 ABSENCE_RULE (la ausencia no cumple las reglas), 51195 ABSENCE_OVERLAPS_APPOINTMENTS (hay citas en el intervalo; los folios van en el mensaje).
  Se reusan 51008 (medico inactivo o inexistente), 51009, 51010, 51075 y 51079 xd
  Cambio de esquema: indisponibilidad_doctor recibe hora_inicio y hora_fin (time(0), NULL = dias completos, como hasta ahora) con su restriccion; sirve a la
  lectura del dueno de que una ausencia lleva fecha y hora de inicio y fin (PROVISIONAL, sin ID: el diccionario vigente dice dias completos, ADM-10) xd
  Objetos existentes redefinidos: dbo.fn_bloque_para_inicio (003): conserva firma y resultado; ahora excluye el inicio de una cita que se traslapa con una
  ausencia por horas, no solo por dia, y sigue ofreciendo solo lo que cabe en un bloque vigente xd
  Lecturas PROVISIONALES: P-03 (descansos): un descanso es el hueco de al menos 30 minutos entre dos bloques del mismo medico, dia y turno (PRN-07 propone
  "los descansos son bloques separados", sin tabla propia); D-97 (un bloque no iguala un turno completo, debe caber en un turno de consultas y medir al
  menos 120 minutos, lo que dura una consulta, D-32); P-02 (recepcion registra horarios y ausencias; el administrador no, y "quitar bloque" se hace
  omitiendo el bloque en el horario nuevo); sin ID: una ausencia se rechaza mientras haya citas en estado efectivo 1 o 2 en su intervalo (como D-116 para la
  baja) y nada se mueve ni se cancela; sin ID: una ausencia dura a lo mas 366 dias y un cambio de horario no puede tener fecha pasada ni anterior a un cambio ya programado xd
  Contrato con el servidor: los procedimientos publicos se llaman FUERA de una transaccion abierta. Candados: agenda_citas y luego cita_doctor_<id>, igual que la reserva (005) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Esquema: ausencias por horas xd
-- ============================================================ xd
IF COL_LENGTH('dbo.indisponibilidad_doctor', 'hora_inicio') IS NULL
    ALTER TABLE dbo.indisponibilidad_doctor ADD hora_inicio time(0) NULL;
GO
IF COL_LENGTH('dbo.indisponibilidad_doctor', 'hora_fin') IS NULL
    ALTER TABLE dbo.indisponibilidad_doctor ADD hora_fin time(0) NULL;
GO
-- Sin horas: dias completos. Con horas: las dos, en la rejilla de 30 minutos; hora_inicio rige el primer dia y hora_fin el ultimo, y el intervalo no puede ser vacio xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'ck_indisponibilidad_doctor_horas' AND parent_object_id = OBJECT_ID('dbo.indisponibilidad_doctor'))
    ALTER TABLE dbo.indisponibilidad_doctor ADD CONSTRAINT ck_indisponibilidad_doctor_horas CHECK (
        (hora_inicio IS NULL AND hora_fin IS NULL)
        OR (hora_inicio IS NOT NULL AND hora_fin IS NOT NULL
            AND DATEPART(minute, hora_inicio) IN (0, 30) AND DATEPART(minute, hora_fin) IN (0, 30)
            AND (fecha_fin > fecha_inicio OR hora_fin > hora_inicio)));
GO

-- ============================================================ xd
-- Funciones xd
-- ============================================================ xd

-- Bloque, consultorio y turno que permiten una cita de 120 minutos con ese inicio; compartida por la agenda y los horarios xd
-- Redefinida por 027: la ausencia excluye el inicio cuando su intervalo local [inicio, fin) se traslapa con la cita; sin horas la ausencia cubre los dias
-- completos (de 00:00 del primer dia a 00:00 del dia siguiente al ultimo), igual que antes. No revisa la rejilla ni los estados activos xd
CREATE OR ALTER FUNCTION dbo.fn_bloque_para_inicio (@id_doctor int, @inicio_utc datetime2(3))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
(
    SELECT TOP (1) b.id_bloque_horario, b.id_consultorio, t.id_turno
    FROM (SELECT CAST(dbo.fn_hora_local(@inicio_utc) AS date) AS fecha_local,
                 CAST(dbo.fn_hora_local(@inicio_utc) AS time(0)) AS hora_local,
                 dbo.fn_hora_local(@inicio_utc) AS inicio_local,
                 DATEADD(minute, 120, dbo.fn_hora_local(@inicio_utc)) AS fin_local) AS x
    JOIN dbo.bloque_horario AS b
        ON b.id_doctor = @id_doctor
       AND b.dia_semana = dbo.fn_dia_semana_iso(x.fecha_local)
       AND b.fecha_vigencia_inicio <= x.fecha_local
       AND x.fecha_local <= ISNULL(b.fecha_vigencia_fin, '99991231')
       AND x.inicio_local >= DATEADD(second, DATEDIFF(second, '00:00:00', b.hora_inicio), CAST(x.fecha_local AS datetime2(3)))
       AND x.fin_local <= DATEADD(second, DATEDIFF(second, '00:00:00', b.hora_fin), CAST(x.fecha_local AS datetime2(3)))
       -- Consultas seguidas desde el inicio del bloque (D-127, 043): solo inicios a 0, 120, 240... minutos de su hora de inicio xd
       AND DATEDIFF(second, b.hora_inicio, x.hora_local) % 7200 = 0
    JOIN dbo.consultorio AS c
        ON c.id_consultorio = b.id_consultorio AND c.activo = 1
    JOIN dbo.turno AS t
        ON t.permite_consultas = 1 AND t.cruza_medianoche = 0
       AND x.inicio_local >= DATEADD(second, DATEDIFF(second, '00:00:00', t.hora_inicio), CAST(x.fecha_local AS datetime2(3)))
       AND x.fin_local <= DATEADD(second, DATEDIFF(second, '00:00:00', t.hora_fin), CAST(x.fecha_local AS datetime2(3)))
    WHERE NOT EXISTS (SELECT 1 FROM dbo.indisponibilidad_doctor AS i
                      WHERE i.id_doctor = @id_doctor
                        AND DATEADD(second, DATEDIFF(second, '00:00:00', ISNULL(i.hora_inicio, '00:00:00')), CAST(i.fecha_inicio AS datetime2(3))) < x.fin_local
                        AND x.inicio_local < CASE WHEN i.hora_fin IS NULL THEN CAST(DATEADD(day, 1, i.fecha_fin) AS datetime2(3))
                                                  ELSE DATEADD(second, DATEDIFF(second, '00:00:00', i.hora_fin), CAST(i.fecha_fin AS datetime2(3))) END)
    ORDER BY b.id_bloque_horario, t.id_turno
);
GO

-- Citas del medico en estado efectivo 1 o 2 (D-91) desde un dia local que caben en un bloque vigente suyo: mismo consultorio de la cita (queda fijo al agendar),
-- mismo dia ISO, vigencia que cubre la fecha y el intervalo completo dentro del bloque. Interna; no mira las ausencias xd
CREATE OR ALTER FUNCTION dbo.fn_citas_cubiertas_doctor (@id_doctor int, @desde date, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT c.id_cita AS idCita, c.folio AS folio
    FROM dbo.cita AS c
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @referencia_utc) AS ef
    CROSS APPLY (SELECT dbo.fn_hora_local(c.fecha_inicio) AS ini, dbo.fn_hora_local(c.fecha_fin) AS fin) AS l
    WHERE c.id_doctor = @id_doctor AND ef.id_estado IN (1, 2) AND CAST(l.ini AS date) >= @desde
      AND EXISTS (SELECT 1 FROM dbo.bloque_horario AS b
                  WHERE b.id_doctor = c.id_doctor AND b.id_consultorio = c.id_consultorio
                    AND b.dia_semana = dbo.fn_dia_semana_iso(CAST(l.ini AS date))
                    AND b.fecha_vigencia_inicio <= CAST(l.ini AS date) AND CAST(l.ini AS date) <= ISNULL(b.fecha_vigencia_fin, '99991231')
                    AND l.ini >= DATEADD(second, DATEDIFF(second, '00:00:00', b.hora_inicio), CAST(CAST(l.ini AS date) AS datetime2(3)))
                    AND l.fin <= DATEADD(second, DATEDIFF(second, '00:00:00', b.hora_fin), CAST(CAST(l.ini AS date) AS datetime2(3))))
);
GO

-- Citas del medico en estado efectivo 1 o 2 cuyo intervalo local se traslapa con [@inicio_local, @fin_local) xd
CREATE OR ALTER FUNCTION dbo.fn_citas_en_intervalo_doctor (@id_doctor int, @inicio_local datetime2(3), @fin_local datetime2(3), @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT c.id_cita AS idCita, c.folio AS folio
    FROM dbo.cita AS c
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @referencia_utc) AS ef
    WHERE c.id_doctor = @id_doctor AND ef.id_estado IN (1, 2)
      AND dbo.fn_hora_local(c.fecha_inicio) < @fin_local AND @inicio_local < dbo.fn_hora_local(c.fecha_fin)
);
GO

-- ============================================================ xd
-- Vistas (D-51: la aplicacion solo lee vistas) xd
-- ============================================================ xd

-- Bloques vigentes y futuros de cada medico con su consultorio; las horas y fechas salen como texto para no depender de la zona del servidor xd
CREATE OR ALTER VIEW dbo.vw_horario_doctor
AS
SELECT b.id_doctor AS doctorId,
       b.id_bloque_horario AS blockId,
       b.dia_semana AS [weekday],
       CHOOSE(b.dia_semana, N'Lunes', N'Martes', N'Miércoles', N'Jueves', N'Viernes', N'Sábado', N'Domingo') AS weekdayName,
       t.codigo AS shift,
       CONVERT(varchar(5), b.hora_inicio, 108) AS startTime,
       CONVERT(varchar(5), b.hora_fin, 108) AS endTime,
       b.id_consultorio AS roomId,
       c.codigo AS roomCode,
       CONVERT(varchar(10), b.fecha_vigencia_inicio, 23) AS validFrom,
       CONVERT(varchar(10), b.fecha_vigencia_fin, 23) AS validTo,
       CAST(CASE WHEN b.fecha_vigencia_inicio <= h.hoy THEN 1 ELSE 0 END AS bit) AS isCurrent,
       CAST(CASE WHEN b.fecha_vigencia_inicio > h.hoy THEN 1 ELSE 0 END AS bit) AS isFuture
FROM dbo.bloque_horario AS b
JOIN dbo.turno AS t ON t.id_turno = b.id_turno
JOIN dbo.consultorio AS c ON c.id_consultorio = b.id_consultorio
CROSS APPLY (SELECT CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date) AS hoy) AS h
WHERE b.fecha_vigencia_fin IS NULL OR b.fecha_vigencia_fin >= h.hoy;
GO

-- Consultorios activos para elegir en un bloque xd
CREATE OR ALTER VIEW dbo.vw_consultorios_recepcion
AS
SELECT c.id_consultorio AS roomId, c.codigo AS code, c.nombre AS name, c.piso AS floor
FROM dbo.consultorio AS c
WHERE c.activo = 1;
GO

-- Ausencias de cada medico que no han terminado; sin horas cubren dias completos xd
CREATE OR ALTER VIEW dbo.vw_ausencias_doctor
AS
SELECT i.id_doctor AS doctorId,
       i.id_indisponibilidad_doctor AS absenceId,
       CONVERT(varchar(10), i.fecha_inicio, 23) AS startDate,
       CONVERT(varchar(5), i.hora_inicio, 108) AS startTime,
       CONVERT(varchar(10), i.fecha_fin, 23) AS endDate,
       CONVERT(varchar(5), i.hora_fin, 108) AS endTime,
       i.motivo AS reason,
       i.fecha_creacion AS createdAt
FROM dbo.indisponibilidad_doctor AS i
WHERE i.fecha_fin >= CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
GO

-- ============================================================ xd
-- Horario del medico por bloques (SPEC-011 conducta 7; D-73, D-97) xd
-- ============================================================ xd

-- Cambia el horario semanal de un medico desde una fecha: recibe la lista COMPLETA de bloques vigentes desde esa fecha (JSON: diaSemana 1 a 7, horaInicio y
-- horaFin "HH:MM" en la rejilla de 30 minutos, idConsultorio). Los bloques que ya existian y coinciden se conservan; los demas se cierran el dia anterior (fecha_vigencia_fin)
-- y los nuevos se abren; nada se borra. Un descanso es el hueco de al menos 30 minutos entre dos bloques del mismo dia y turno (P-03, PROVISIONAL).
-- Solo recepcion (51079). Rechaza el cambio y no escribe nada si: el medico no esta activo (51008); el JSON no es valido (51009); un bloque no cabe en un turno de consultas,
-- mide menos de 120 minutos, se traslapa o toca otro del mismo turno, usa un consultorio inactivo, o la fecha es pasada o hay un cambio ya programado (51190); otro
-- medico tiene el consultorio en esas horas y vigencia (51191, D-73); alguna cita en estado efectivo 1 o 2 que hoy cabe quedaria fuera (51192, con los folios); o no hay nada que cambiar (51193).
-- Devuelve dos conjuntos: el resumen (doctorId, effectiveFrom, openedBlocks, closedBlocks) y los bloques vigentes desde la fecha xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_horario_doctor_con_referencia
    @hash_token binary(32),
    @id_doctor int,
    @fecha_vigencia_inicio date,
    @bloques nvarchar(max),
    @motivo nvarchar(4000) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @rc int, @id_actor int, @rol varchar(20), @id_sesion bigint, @recurso nvarchar(255), @hoy date;
    DECLARE @activo bit, @cuenta_doctor int, @abiertos int, @cerrados int, @folios nvarchar(1000), @mensaje nvarchar(2048);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @nuevo TABLE (n int IDENTITY(1,1) PRIMARY KEY, dia tinyint NULL, ini time(0) NULL, fin time(0) NULL, id_consultorio smallint NULL, id_turno tinyint NULL);
    DECLARE @cerrar TABLE (id_bloque int PRIMARY KEY);
    DECLARE @abrir TABLE (n int PRIMARY KEY);
    DECLARE @insertados TABLE (id_bloque int PRIMARY KEY);
    DECLARE @antes TABLE (id_cita int PRIMARY KEY);
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @motivo = NULLIF(dbo.fn_texto_limpio(@motivo), N'');
        IF @id_doctor IS NULL OR @fecha_vigencia_inicio IS NULL OR @fecha_vigencia_inicio < '2000-01-01' OR @fecha_vigencia_inicio > '2999-12-31'
           OR LEN(ISNULL(@motivo, N'')) > 300
           OR @bloques IS NULL OR ISJSON(@bloques) <> 1 OR LEFT(LTRIM(@bloques), 1) <> N'['
            THROW 51009, N'Los datos del horario no son válidos.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@bloques) WHERE [type] <> 5) OR (SELECT COUNT(*) FROM OPENJSON(@bloques)) NOT BETWEEN 1 AND 70
            THROW 51009, N'Los datos del horario no son válidos.', 1;
        INSERT INTO @nuevo (dia, ini, fin, id_consultorio)
        SELECT TRY_CONVERT(tinyint, j.dia), CASE WHEN j.ini COLLATE Latin1_General_BIN2 LIKE '[0-2][0-9]:[0-5][0-9]' THEN TRY_CONVERT(time(0), j.ini) END,
               CASE WHEN j.fin COLLATE Latin1_General_BIN2 LIKE '[0-2][0-9]:[0-5][0-9]' THEN TRY_CONVERT(time(0), j.fin) END, TRY_CONVERT(smallint, j.sala)
        FROM OPENJSON(@bloques) WITH (dia nvarchar(10) '$.diaSemana', ini nvarchar(10) '$.horaInicio', fin nvarchar(10) '$.horaFin', sala nvarchar(10) '$.idConsultorio') AS j;
        IF EXISTS (SELECT 1 FROM @nuevo WHERE dia IS NULL OR dia NOT BETWEEN 1 AND 7 OR ini IS NULL OR fin IS NULL OR id_consultorio IS NULL OR id_consultorio < 1
                                             OR DATEPART(minute, ini) NOT IN (0, 30) OR DATEPART(minute, fin) NOT IN (0, 30) OR ini >= fin)
            THROW 51009, N'Los datos del horario no son válidos.', 1;

        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_doctor_' + CAST(@id_doctor AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        -- El reloj se lee una vez, ya con los candados, y la sesion se revisa de nuevo xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        SELECT @activo = CASE WHEN d.activo = 1 AND e.activo = 1 THEN 1 ELSE 0 END, @cuenta_doctor = e.id_cuenta_usuario
        FROM dbo.doctor AS d WITH (UPDLOCK, HOLDLOCK) JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor WHERE d.id_doctor = @id_doctor;
        IF @activo IS NULL OR @activo = 0 THROW 51008, N'El médico no existe o está inactivo.', 1;

        -- Reglas del horario (51190) xd
        -- PROVISIONAL (sin ID): la fecha de vigencia no es pasada ni pasa de un ano desde hoy xd
        IF @fecha_vigencia_inicio < @hoy OR @fecha_vigencia_inicio > DATEADD(year, 1, @hoy) THROW 51190, N'La fecha de inicio del horario es pasada o pasa de un año.', 1;
        -- Un cambio ya programado (un bloque que empieza o que se cierra desde esa fecha o despues) no se corrige (el CHECK de vigencia impide cerrar un bloque antes de su inicio); repetir el mismo horario es 51193 xd
        IF EXISTS (SELECT 1 FROM dbo.bloque_horario AS b WHERE b.id_doctor = @id_doctor AND (b.fecha_vigencia_inicio >= @fecha_vigencia_inicio OR b.fecha_vigencia_fin >= @fecha_vigencia_inicio))
        BEGIN
            IF NOT EXISTS (SELECT n.dia, n.ini, n.fin, n.id_consultorio FROM @nuevo AS n
                           EXCEPT SELECT b.dia_semana, b.hora_inicio, b.hora_fin, b.id_consultorio FROM dbo.bloque_horario AS b WHERE b.id_doctor = @id_doctor AND b.fecha_vigencia_fin IS NULL)
               AND NOT EXISTS (SELECT b.dia_semana, b.hora_inicio, b.hora_fin, b.id_consultorio FROM dbo.bloque_horario AS b WHERE b.id_doctor = @id_doctor AND b.fecha_vigencia_fin IS NULL
                               EXCEPT SELECT n.dia, n.ini, n.fin, n.id_consultorio FROM @nuevo AS n)
                THROW 51193, N'El horario ya es ese; no hay nada que cambiar.', 1;
            THROW 51190, N'Ya hay un cambio de horario programado desde esa fecha o después.', 1;
        END;
        IF EXISTS (SELECT 1 FROM @nuevo AS n LEFT JOIN dbo.consultorio AS c ON c.id_consultorio = n.id_consultorio WHERE c.id_consultorio IS NULL OR c.activo = 0)
            THROW 51190, N'Un consultorio no existe o está inactivo.', 1;
        -- D-97: cada bloque cabe entero en un turno de consultas (no tiene que igualarlo) y mide al menos una consulta (120 minutos, D-32) xd
        UPDATE n SET id_turno = t.id_turno
        FROM @nuevo AS n JOIN dbo.turno AS t ON t.permite_consultas = 1 AND t.cruza_medianoche = 0 AND n.ini >= t.hora_inicio AND n.fin <= t.hora_fin;
        IF EXISTS (SELECT 1 FROM @nuevo WHERE id_turno IS NULL OR DATEDIFF(minute, ini, fin) < 120)
            THROW 51190, N'Cada bloque debe caber en el turno matutino o vespertino y medir al menos dos horas.', 1;
        -- P-03 (PROVISIONAL): dos bloques del mismo dia y turno se separan por un descanso de al menos 30 minutos; si se traslapan o se tocan son uno solo xd
        IF EXISTS (SELECT 1 FROM @nuevo AS a JOIN @nuevo AS b ON a.n < b.n AND a.dia = b.dia AND a.id_turno = b.id_turno
                   WHERE a.ini < DATEADD(minute, 30, b.fin) AND b.ini < DATEADD(minute, 30, a.fin))
            THROW 51190, N'Dos bloques del mismo turno deben dejar un descanso de al menos 30 minutos.', 1;
        -- D-73 y RN-13: "un medico usa un consultorio por turno"; se lee como un consultorio por medico, dia y turno (PROVISIONAL, el alcance por dia no esta decidido) xd
        IF EXISTS (SELECT 1 FROM @nuevo AS a JOIN @nuevo AS b ON a.n < b.n AND a.dia = b.dia AND a.id_turno = b.id_turno AND a.id_consultorio <> b.id_consultorio)
            THROW 51190, N'Un médico usa un solo consultorio por día y turno.', 1;

        -- Diferencia contra los bloques vigentes en la fecha: los iguales se conservan, los demas se cierran el dia anterior y los nuevos se abren xd
        INSERT INTO @cerrar (id_bloque)
        SELECT b.id_bloque_horario
        FROM dbo.bloque_horario AS b WITH (UPDLOCK, HOLDLOCK)
        WHERE b.id_doctor = @id_doctor AND b.fecha_vigencia_inicio < @fecha_vigencia_inicio AND (b.fecha_vigencia_fin IS NULL OR b.fecha_vigencia_fin >= @fecha_vigencia_inicio)
          AND NOT EXISTS (SELECT 1 FROM @nuevo AS n WHERE n.dia = b.dia_semana AND n.ini = b.hora_inicio AND n.fin = b.hora_fin AND n.id_consultorio = b.id_consultorio AND b.fecha_vigencia_fin IS NULL);
        INSERT INTO @abrir (n)
        SELECT n.n FROM @nuevo AS n
        WHERE NOT EXISTS (SELECT 1 FROM dbo.bloque_horario AS b
                          WHERE b.id_doctor = @id_doctor AND b.fecha_vigencia_inicio < @fecha_vigencia_inicio AND b.fecha_vigencia_fin IS NULL
                            AND n.dia = b.dia_semana AND n.ini = b.hora_inicio AND n.fin = b.hora_fin AND n.id_consultorio = b.id_consultorio);
        SET @cerrados = (SELECT COUNT(*) FROM @cerrar);
        SET @abiertos = (SELECT COUNT(*) FROM @abrir);
        IF @cerrados = 0 AND @abiertos = 0 THROW 51193, N'El horario ya es ese; no hay nada que cambiar.', 1;

        INSERT INTO @antes (id_cita) SELECT idCita FROM dbo.fn_citas_cubiertas_doctor(@id_doctor, @fecha_vigencia_inicio, @ref);

        -- Eventos de auditoria en la misma transaccion: uno por bloque cerrado y uno por bloque abierto (valor_anterior y valor_nuevo caben en 100 caracteres) xd
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_anterior, motivo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        SELECT @cuenta_doctor, @id_doctor, 'schedule_changed',
               LEFT(CHOOSE(b.dia_semana, N'Lun', N'Mar', N'Mié', N'Jue', N'Vie', N'Sáb', N'Dom') + N' ' + CONVERT(nvarchar(5), b.hora_inicio, 108) + N'-' + CONVERT(nvarchar(5), b.hora_fin, 108)
                    + N' cons. ' + c.codigo + N' hasta ' + CONVERT(nvarchar(10), DATEADD(day, -1, @fecha_vigencia_inicio), 23), 100),
               @motivo, 'receptionist', @id_actor, @ip_cliente, @ref
        FROM @cerrar AS x JOIN dbo.bloque_horario AS b ON b.id_bloque_horario = x.id_bloque JOIN dbo.consultorio AS c ON c.id_consultorio = b.id_consultorio;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_nuevo, motivo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        SELECT @cuenta_doctor, @id_doctor, 'schedule_changed',
               LEFT(CHOOSE(n.dia, N'Lun', N'Mar', N'Mié', N'Jue', N'Vie', N'Sáb', N'Dom') + N' ' + CONVERT(nvarchar(5), n.ini, 108) + N'-' + CONVERT(nvarchar(5), n.fin, 108)
                    + N' cons. ' + c.codigo + N' desde ' + CONVERT(nvarchar(10), @fecha_vigencia_inicio, 23), 100),
               @motivo, 'receptionist', @id_actor, @ip_cliente, @ref
        FROM @abrir AS a JOIN @nuevo AS n ON n.n = a.n JOIN dbo.consultorio AS c ON c.id_consultorio = n.id_consultorio;

        UPDATE b SET fecha_vigencia_fin = DATEADD(day, -1, @fecha_vigencia_inicio)
        FROM dbo.bloque_horario AS b JOIN @cerrar AS x ON x.id_bloque = b.id_bloque_horario;
        INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, fecha_vigencia_fin, id_cuenta_creacion, fecha_creacion)
        OUTPUT inserted.id_bloque_horario INTO @insertados (id_bloque)
        SELECT @id_doctor, n.id_turno, n.dia, n.ini, n.fin, n.id_consultorio, @fecha_vigencia_inicio, NULL, @id_actor, @ref
        FROM @abrir AS a JOIN @nuevo AS n ON n.n = a.n;

        -- D-73: ningun otro medico tiene el mismo consultorio, dia, horas y vigencia que se traslapan con un bloque abierto xd
        IF EXISTS (SELECT 1 FROM @insertados AS i JOIN dbo.bloque_horario AS nb ON nb.id_bloque_horario = i.id_bloque
                   JOIN dbo.bloque_horario AS o ON o.id_consultorio = nb.id_consultorio AND o.dia_semana = nb.dia_semana AND o.id_doctor <> nb.id_doctor
                    AND o.hora_inicio < nb.hora_fin AND nb.hora_inicio < o.hora_fin
                    AND o.fecha_vigencia_inicio <= ISNULL(nb.fecha_vigencia_fin, '99991231') AND nb.fecha_vigencia_inicio <= ISNULL(o.fecha_vigencia_fin, '99991231'))
            THROW 51191, N'Otro médico tiene ese consultorio en esas horas.', 1;
        -- Una cita en estado efectivo 1 o 2 que hoy cabe en el horario y quedaria fuera detiene el cambio y se nombra por su folio (RN-04) xd
        SELECT @folios = STRING_AGG(CAST(f.folio AS nvarchar(20)), N', ') WITHIN GROUP (ORDER BY f.folio)
        FROM (SELECT TOP (20) a.folio FROM (SELECT x.id_cita, c.folio FROM @antes AS x JOIN dbo.cita AS c ON c.id_cita = x.id_cita) AS a
              WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_citas_cubiertas_doctor(@id_doctor, @fecha_vigencia_inicio, @ref) AS d WHERE d.idCita = a.id_cita) ORDER BY a.folio) AS f;
        IF @folios IS NOT NULL
        BEGIN
            SET @mensaje = N'El cambio dejaría citas fuera del horario: ' + @folios;
            THROW 51192, @mensaje, 1;
        END;
        COMMIT TRANSACTION;
        SELECT @id_doctor AS doctorId, CONVERT(varchar(10), @fecha_vigencia_inicio, 23) AS effectiveFrom, @abiertos AS openedBlocks, @cerrados AS closedBlocks;
        SELECT v.doctorId, v.blockId, v.[weekday], v.weekdayName, v.shift, v.startTime, v.endTime, v.roomId, v.roomCode, v.validFrom, v.validTo, v.isCurrent, v.isFuture
        FROM dbo.vw_horario_doctor AS v WHERE v.doctorId = @id_doctor ORDER BY v.[weekday], v.startTime, v.blockId;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_horario_doctor
    @hash_token binary(32),
    @id_doctor int,
    @fecha_vigencia_inicio date,
    @bloques nvarchar(max),
    @motivo nvarchar(4000) = NULL,
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_horario_doctor_con_referencia @hash_token = @hash_token, @id_doctor = @id_doctor, @fecha_vigencia_inicio = @fecha_vigencia_inicio,
        @bloques = @bloques, @motivo = @motivo, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Ausencias del medico (SPEC-011 conducta 8, ADM-10) xd
-- ============================================================ xd

-- Registra una ausencia con fecha y hora de inicio y fin (hora local, rejilla de 30 minutos); sin horas son dias completos. Desde ese momento la agenda deja de ofrecer
-- los horarios que se traslapan con ella (fn_bloque_para_inicio). Solo recepcion (51079; lectura PROVISIONAL de P-02). Rechaza y no escribe nada si: el medico no esta
-- activo (51008); las horas vienen a medias, fuera de la rejilla o el motivo pasa de 200 caracteres (51009); empieza en el pasado, termina antes de empezar o dura mas de
-- 366 dias (51194); hay citas en estado efectivo 1 o 2 en el intervalo (51195, con los folios; PROVISIONAL sin ID, como D-116 para la baja: no se mueve ni se cancela nada) xd
CREATE OR ALTER PROCEDURE dbo.usp_agregar_ausencia_doctor_con_referencia
    @hash_token binary(32),
    @id_doctor int,
    @fecha_inicio date,
    @hora_inicio time(0) = NULL,
    @fecha_fin date,
    @hora_fin time(0) = NULL,
    @motivo nvarchar(4000) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @rc int, @id_actor int, @rol varchar(20), @id_sesion bigint, @recurso nvarchar(255);
    DECLARE @activo bit, @ini datetime2(3), @fin datetime2(3), @folios nvarchar(1000), @mensaje nvarchar(2048), @id int, @cuenta_doctor int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @motivo = NULLIF(dbo.fn_texto_limpio(@motivo), N'');
        IF @id_doctor IS NULL OR @fecha_inicio IS NULL OR @fecha_fin IS NULL OR @fecha_inicio < '2000-01-01' OR @fecha_fin > '2999-12-31'
           OR (CASE WHEN @hora_inicio IS NULL THEN 0 ELSE 1 END) <> (CASE WHEN @hora_fin IS NULL THEN 0 ELSE 1 END)
           OR (@hora_inicio IS NOT NULL AND (DATEPART(minute, @hora_inicio) NOT IN (0, 30) OR DATEPART(minute, @hora_fin) NOT IN (0, 30)))
           OR LEN(ISNULL(@motivo, N'')) > 200
            THROW 51009, N'Los datos de la ausencia no son válidos.', 1;
        SET @ini = DATEADD(second, DATEDIFF(second, '00:00:00', ISNULL(@hora_inicio, '00:00:00')), CAST(@fecha_inicio AS datetime2(3)));
        SET @fin = CASE WHEN @hora_fin IS NULL THEN CAST(DATEADD(day, 1, @fecha_fin) AS datetime2(3))
                        ELSE DATEADD(second, DATEDIFF(second, '00:00:00', @hora_fin), CAST(@fecha_fin AS datetime2(3))) END;

        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_doctor_' + CAST(@id_doctor AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        SELECT @activo = CASE WHEN d.activo = 1 AND e.activo = 1 THEN 1 ELSE 0 END, @cuenta_doctor = e.id_cuenta_usuario
        FROM dbo.doctor AS d WITH (UPDLOCK, HOLDLOCK) JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor WHERE d.id_doctor = @id_doctor;
        IF @activo IS NULL OR @activo = 0 THROW 51008, N'El médico no existe o está inactivo.', 1;
        -- Sin horas la ausencia es de dias completos y puede empezar hoy; con horas se compara el instante. Dura a lo mas 366 dias contados los dos extremos; no empieza a mas de un ano (PROVISIONAL, sin ID) xd
        IF (@hora_inicio IS NULL AND @fecha_inicio < CAST(dbo.fn_hora_local(@ref) AS date)) OR (@hora_inicio IS NOT NULL AND @ini < dbo.fn_hora_local(@ref))
           OR @fin <= @ini OR @fecha_fin > DATEADD(day, 365, @fecha_inicio) OR @fecha_inicio > DATEADD(year, 1, CAST(dbo.fn_hora_local(@ref) AS date))
            THROW 51194, N'La ausencia empieza en el pasado o a más de un año, termina antes de empezar o dura más de 366 días.', 1;
        SELECT @folios = STRING_AGG(CAST(f.folio AS nvarchar(20)), N', ') WITHIN GROUP (ORDER BY f.folio)
        FROM (SELECT TOP (20) a.folio FROM dbo.fn_citas_en_intervalo_doctor(@id_doctor, @ini, @fin, @ref) AS a ORDER BY a.folio) AS f;
        IF @folios IS NOT NULL
        BEGIN
            SET @mensaje = N'Hay citas del médico en ese intervalo: ' + @folios;
            THROW 51195, @mensaje, 1;
        END;
        INSERT INTO dbo.indisponibilidad_doctor (id_doctor, fecha_inicio, fecha_fin, hora_inicio, hora_fin, motivo, id_cuenta_creacion, fecha_creacion)
        VALUES (@id_doctor, @fecha_inicio, @fecha_fin, @hora_inicio, @hora_fin, @motivo, @id_actor, @ref);
        SET @id = SCOPE_IDENTITY();
        -- Auditoria en la misma transaccion: el CHECK de la bitacora no tiene un tipo propio para ausencias, asi que se usa schedule_changed con valor_nuevo "Ausencia ..." (sin ID) xd
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_nuevo, motivo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@cuenta_doctor, @id_doctor, 'schedule_changed',
                LEFT(N'Ausencia ' + CONVERT(nvarchar(10), @fecha_inicio, 23) + ISNULL(N' ' + CONVERT(nvarchar(5), @hora_inicio, 108), N'') + N' a ' + CONVERT(nvarchar(10), @fecha_fin, 23) + ISNULL(N' ' + CONVERT(nvarchar(5), @hora_fin, 108), N''), 100),
                @motivo, 'receptionist', @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT v.doctorId, v.absenceId, v.startDate, v.startTime, v.endDate, v.endTime, v.reason, v.createdAt
        FROM dbo.vw_ausencias_doctor AS v WHERE v.absenceId = @id;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_agregar_ausencia_doctor
    @hash_token binary(32),
    @id_doctor int,
    @fecha_inicio date,
    @hora_inicio time(0) = NULL,
    @fecha_fin date,
    @hora_fin time(0) = NULL,
    @motivo nvarchar(4000) = NULL,
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_agregar_ausencia_doctor_con_referencia @hash_token = @hash_token, @id_doctor = @id_doctor, @fecha_inicio = @fecha_inicio, @hora_inicio = @hora_inicio,
        @fecha_fin = @fecha_fin, @hora_fin = @hora_fin, @motivo = @motivo, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Permisos (D-51): solo EXECUTE sobre los envoltorios y SELECT sobre las vistas; no se conceden los _con_referencia ni las funciones xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_horario_doctor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_agregar_ausencia_doctor TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_horario_doctor TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_consultorios_recepcion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_ausencias_doctor TO rol_portal_paciente;
GO
PRINT N'027_personal_horarios: aplicada';
GO
