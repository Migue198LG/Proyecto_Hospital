/*
  037_retirar_ausencias_adendas_recetas_paciente.sql xd
  Retira las ausencias del doctor, las adendas de receta y las lecturas de recetas del portal del paciente (D-132 supera en parte a D-127; D-120; D-142) xd
  Se puede volver a correr: las funciones y el procedimiento son CREATE OR ALTER y todo lo retirado usa DROP ... IF EXISTS xd
  Redefine (copias de 027): dbo.fn_bloque_para_inicio (sin la exclusion por ausencias; conserva firma, SCHEMABINDING y columnas), dbo.fn_citas_cubiertas_doctor
  (solo se limpia su comentario) y dbo.usp_cambiar_horario_doctor_con_referencia (solo cambian el mensaje del 51190 por dos bloques pegados o traslapados y los
  comentarios P-03 PROVISIONAL, porque D-127 no impone descanso) xd
  Quita: vw_ausencias_doctor, usp_agregar_ausencia_doctor, usp_agregar_ausencia_doctor_con_referencia, fn_citas_en_intervalo_doctor, la tabla indisponibilidad_doctor,
  la tabla adenda_receta, usp_listar_recetas_paciente y usp_obtener_receta_paciente; las filas sembradas se van con sus tablas y los permisos con los objetos xd
  Se conserva: usp_obtener_receta_doctor, usp_resultado_receta, fn_cuenta_puede_ver_paciente, el error 51147 y el horario del medico xd
  Numeros de error retirados y no reutilizables: 51194 (ABSENCE_RULE) y 51195 (ABSENCE_OVERLAPS_APPOINTMENTS) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Bloque, consultorio y turno que permiten una cita de 120 minutos con ese inicio; compartida por la agenda y los horarios xd
-- Redefinida por 037 (D-132, supera en parte D-127): sin ausencias del doctor; la disponibilidad es el horario semanal menos las citas (fn_horarios_doctor) xd
-- No revisa la rejilla ni los estados activos xd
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
    ORDER BY b.id_bloque_horario, t.id_turno
);
GO

-- Citas del medico en estado efectivo 1 o 2 (D-91) desde un dia local que caben en un bloque vigente suyo: mismo consultorio de la cita (queda fijo al agendar),
-- mismo dia ISO, vigencia que cubre la fecha y el intervalo completo dentro del bloque. Interna xd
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

-- Cambia el horario semanal de un medico desde una fecha: recibe la lista COMPLETA de bloques vigentes desde esa fecha (JSON: diaSemana 1 a 7, horaInicio y
-- horaFin "HH:MM" en la rejilla de 30 minutos, idConsultorio). Los bloques que ya existian y coinciden se conservan; los demas se cierran el dia anterior (fecha_vigencia_fin)
-- y los nuevos se abren; nada se borra. Dos bloques del mismo dia y turno no pueden traslaparse ni tocarse: se unen en uno (D-127).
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
        -- D-127: dos bloques del mismo dia y turno no pueden traslaparse ni tocarse (la rejilla es de 30 minutos); si lo hacen son uno solo xd
        IF EXISTS (SELECT 1 FROM @nuevo AS a JOIN @nuevo AS b ON a.n < b.n AND a.dia = b.dia AND a.id_turno = b.id_turno
                   WHERE a.ini < DATEADD(minute, 30, b.fin) AND b.ini < DATEADD(minute, 30, a.fin))
            THROW 51190, N'Dos bloques del mismo turno no pueden traslaparse ni tocarse; únalos.', 1;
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

-- Retiros: cada DROP lleva IF EXISTS para poder volver a correr; quitar el objeto quita tambien sus permisos xd
DROP PROCEDURE IF EXISTS dbo.usp_agregar_ausencia_doctor;                 -- envoltorio (027), concedido xd
DROP PROCEDURE IF EXISTS dbo.usp_agregar_ausencia_doctor_con_referencia;  -- interno (027) xd
DROP VIEW IF EXISTS dbo.vw_ausencias_doctor;                              -- 027, concedida xd
DROP FUNCTION IF EXISTS dbo.fn_citas_en_intervalo_doctor;                 -- 027, huerfana sin el procedimiento de ausencias xd
DROP TABLE IF EXISTS dbo.indisponibilidad_doctor;                         -- 001 y 027; arrastra PK, DEFAULT, 2 FK, 2 CHECK, el indice y sus filas xd
DROP TABLE IF EXISTS dbo.adenda_receta;                                   -- 001; arrastra PK, DEFAULT, 2 FK y sus filas xd
DROP PROCEDURE IF EXISTS dbo.usp_obtener_receta_paciente;                 -- 018, concedido xd
DROP PROCEDURE IF EXISTS dbo.usp_listar_recetas_paciente;                 -- 018, concedido xd
GO
