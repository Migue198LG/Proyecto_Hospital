/*
  preparar_escenarios_demo.sql xd
  PROVISIONAL: ayuda para la demostracion final de la rubrica (cancelaciones, estatus, barridos, bitacora y trigger) en SSMS. NO forma parte del script unico hospital_completo.sql xd
  Correrlo SOLO en la base desde la que se presenta, justo antes de la demostracion, con la base Hospital ya construida (001 a 014 como minimo) xd
  Uso: sqlcmd -b -I -d Hospital -i preparar_escenarios_demo.sql   (o abrirlo en SSMS con la base Hospital seleccionada y ejecutarlo) xd
  Se puede volver a correr: cada corrida usa pacientes NUEVOS ("Demo <escenario>", apellido paterno "Escenario", materno "Corrida NNN"), porque la bitacora de
  estados es de solo insercion y no se borra nada. Al empezar deja en reposo lo que quedo de las corridas anteriores, solo con procedimientos existentes:
  vence y marca inasistencias de sus pacientes, rechaza sus solicitudes de cancelacion pendientes y cancela sus citas aun no comenzadas xd
  Las citas se crean con usp_agendar_cita_con_referencia, usp_pagar_cita_simulado_con_referencia, usp_registrar_llegada_con_referencia y
  usp_solicitar_cancelacion_doctor_con_referencia (todos con @fecha_referencia). Solo si la agenda de los doctores no cubre la hora pedida
  (por ejemplo, a las 11 de la noche no atiende nadie) la cita se inserta directo, como hace preparar_demo_llegadas.sql; la columna "via" del
  resultado final dice cual camino se uso en cada una xd
  DETEN el servidor de la aplicacion antes de preparar y mantenlo detenido hasta terminar los guiones 01 a 06: su temporizador corre usp_ejecutar_barridos cada
  60 s y consumiria C, C2, E y E2, que se dejan con los umbrales ya cumplidos (plazo vencido, mas de 16 min desde el inicio) para que los guiones muestren el cambio
  en cuanto se preparan. Arrancalo despues y usa G (la receta) en la aplicacion xd
  Escenarios (A a I mas los extra C2, C3 y E2, que dejan cada guion de demo_ssms/ independiente de los demas):
    A   cita pagada que empieza en unas 30 h: cancelarla da 50 % (03_cancelaciones.sql)
    B   cita pagada que empieza en unas 10 h: cancelarla da 0 % (03)
    C   cita sin pagar creada hace 8 h 10 min: su plazo de 8 h ya vencio al preparar y el barrido la cancela por falta de pago (01_sp_vencer_citas.sql)
    C2  igual que C, creada hace 8 h 15 min (03, caso de falta de pago)
    D   cita sin pagar para pagarla en vivo (04_estatus.sql, de 1 a 2)
    E   cita pagada que empezo hace entre 17 y 60 minutos, sin llegada: pasa a No acudio con el barrido de D-91 (02_sp_marcar_inasistencias.sql)
    E2  igual que E (04_estatus.sql, de 2 a 7)
    F   cita pagada con una solicitud de cancelacion del doctor pendiente (03, recepcion aprueba y da 100 %)
    G   cita pagada de hoy con la llegada registrada, lista para que el doctor elabore la receta
    H   un paciente con dos citas pagadas de dos doctores distintos (H1 y H2), para leer la bitacora (05_trigger_update.sql)
    I   cita pagada que empieza en unas 72 h: cancelarla da 100 % (03)
    C3  igual que C, creada hace 7 h 55 min: su plazo vence unos 5 minutos despues de preparar (vencimiento en vivo)
  Las cuentas "Demo <escenario> Escenario" inician sesion con la contrasena publica de demostracion (el hash es el de 007_datos_prueba.sql); la tabla final
  muestra el acceso del paciente (correo) y del medico de cada cita (identificador institucional). Los medicos DOC-ONC-00030 y DOC-ONC-00031 quedan
  reservados para la baja de demo_ssms/07_baja_medico.sql y nunca se eligen aqui xd
  Hora local = UTC menos 6 horas (fn_hora_local); las horas "unas N h" se cuentan desde el momento de correr este archivo xd
*/
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @hoy date = CAST(dbo.fn_hora_local(@ahora) AS date);
DECLARE @rol_pac tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'patient');
DECLARE @cta_rec int = (SELECT cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu WHERE cu.identificador_institucional = 'REC-00001' AND cu.activo = 1);
IF @rol_pac IS NULL OR @cta_rec IS NULL THROW 51009, N'Falta el rol de paciente o la recepcionista REC-00001 de la semilla.', 1;

-- ============================================================ xd
-- 1. Dejar en reposo lo de las corridas anteriores (nada se borra) xd
-- ============================================================ xd
DECLARE @previos TABLE (id_paciente int NOT NULL PRIMARY KEY);
INSERT INTO @previos (id_paciente)
SELECT p.id_paciente FROM dbo.paciente AS p WHERE p.apellido_paterno = N'Escenario' AND p.apellido_materno LIKE N'Corrida %';
DECLARE @corrida int = ISNULL((SELECT MAX(TRY_CAST(RIGHT(p.apellido_materno, 3) AS int)) FROM dbo.paciente AS p
                               WHERE p.apellido_paterno = N'Escenario' AND p.apellido_materno LIKE N'Corrida %'), 0) + 1;
DECLARE @p int, @sol int, @folio varchar(20), @n_rech int = 0, @n_canc int = 0;
DECLARE @r_res TABLE (requestId int, [state] varchar(10), folio varchar(20), appointmentStatus nvarchar(200), refundAmount decimal(12,2), refundState varchar(12));
DECLARE @r_canc TABLE (folio varchar(20), status nvarchar(200), refundPercent decimal(5,2), refundAmount decimal(12,2), refundState varchar(12));

-- Vencer y marcar inasistencias con la referencia de ahora, paciente por paciente (los mismos procedimientos de la reserva) xd
DECLARE c_prev CURSOR LOCAL FAST_FORWARD FOR SELECT id_paciente FROM @previos;
OPEN c_prev; FETCH NEXT FROM c_prev INTO @p;
WHILE @@FETCH_STATUS = 0
BEGIN
    EXEC dbo.usp_vencer_citas @fecha_referencia = @ahora, @id_paciente = @p;
    EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ahora, @id_paciente = @p;
    FETCH NEXT FROM c_prev INTO @p;
END;
CLOSE c_prev; DEALLOCATE c_prev;

-- Solicitudes del doctor aun pendientes de citas anteriores: recepcion las rechaza con un motivo (MED-18); si la cita ya comenzo, no se puede decidir y se deja xd
DECLARE c_sol CURSOR LOCAL FAST_FORWARD FOR
    SELECT s.id_solicitud_cancelacion FROM dbo.solicitud_cancelacion AS s JOIN dbo.cita AS c ON c.id_cita = s.id_cita
    WHERE s.estado = 'pending' AND c.id_paciente IN (SELECT id_paciente FROM @previos) AND c.id_estado_cita = 2 AND c.fecha_inicio > @ahora;
OPEN c_sol; FETCH NEXT FROM c_sol INTO @sol;
WHILE @@FETCH_STATUS = 0
BEGIN
    BEGIN TRY
        INSERT INTO @r_res EXEC dbo.usp_resolver_solicitud_cancelacion_con_referencia @id_solicitud = @sol, @decision = 'reject',
             @motivo = N'Cierre de la corrida anterior de la demostración.', @id_cuenta_recepcion = @cta_rec, @fecha_referencia = @ahora;
        SET @n_rech += 1;
    END TRY
    BEGIN CATCH
        PRINT CONCAT(N'Solicitud ', @sol, N' no se pudo cerrar: ', ERROR_MESSAGE(), N' xd');
    END CATCH;
    FETCH NEXT FROM c_sol INTO @sol;
END;
CLOSE c_sol; DEALLOCATE c_sol;

-- Citas activas y aun no comenzadas de corridas anteriores: las cancela el propio paciente (la banda de reembolso la decide la politica) xd
DECLARE c_canc CURSOR LOCAL FAST_FORWARD FOR
    SELECT c.folio, c.id_paciente FROM dbo.cita AS c
    WHERE c.id_paciente IN (SELECT id_paciente FROM @previos) AND c.id_estado_cita IN (1, 2) AND c.fecha_inicio > @ahora
      AND NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita); -- una cita con la llegada ya registrada (G) no se cancela xd
OPEN c_canc; FETCH NEXT FROM c_canc INTO @folio, @p;
WHILE @@FETCH_STATUS = 0
BEGIN
    BEGIN TRY
        INSERT INTO @r_canc EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @p, @id_cuenta_actor = NULL, @fecha_referencia = @ahora;
        SET @n_canc += 1;
    END TRY
    BEGIN CATCH
        PRINT CONCAT(N'La cita ', @folio, N' no se pudo cancelar: ', ERROR_MESSAGE(), N' xd');
    END CATCH;
    FETCH NEXT FROM c_canc INTO @folio, @p;
END;
CLOSE c_canc; DEALLOCATE c_canc;
PRINT CONCAT(N'Corrida ', @corrida, N'. Limpieza: ', @n_rech, N' solicitudes rechazadas y ', @n_canc, N' citas canceladas de corridas anteriores. xd');

-- ============================================================ xd
-- 2. Rejilla de 30 minutos y doctores candidatos xd
-- ============================================================ xd
CREATE TABLE #slot (inicio datetime2(3) NOT NULL PRIMARY KEY);
DECLARE @g0 datetime2(3) = DATEADD(minute, (DATEDIFF(minute, '2000-01-01', DATEADD(hour, -2, @ahora)) / 30) * 30, CAST('2000-01-01' AS datetime2(3)));
INSERT INTO #slot (inicio)
SELECT DATEADD(minute, 30 * x.i, @g0)
FROM (SELECT TOP (520) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b) AS x;

-- Doctores de especialidades de adultos, con un consultorio y turno de respaldo para el camino directo xd
CREATE TABLE #doc (id_doctor int NOT NULL PRIMARY KEY, id_cuenta int NULL, id_especialidad smallint NOT NULL, id_consultorio_alt smallint NOT NULL, id_turno_alt tinyint NOT NULL);
INSERT INTO #doc (id_doctor, id_cuenta, id_especialidad, id_consultorio_alt, id_turno_alt)
SELECT d.id_doctor, e.id_cuenta_usuario, d.id_especialidad, alt.id_consultorio, alt.id_turno
FROM dbo.doctor AS d
JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor AND e.activo = 1
JOIN dbo.cuenta_usuario AS cud ON cud.id_cuenta_usuario = e.id_cuenta_usuario AND cud.identificador_institucional NOT IN ('DOC-ONC-00030', 'DOC-ONC-00031') -- reservados para la baja (07_baja_medico.sql) xd
JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad AND s.activo = 1 AND s.codigo_institucional <> 'PED'
CROSS APPLY (SELECT TOP (1) bh.id_consultorio, bh.id_turno FROM dbo.bloque_horario AS bh
             JOIN dbo.consultorio AS co ON co.id_consultorio = bh.id_consultorio AND co.activo = 1
             WHERE bh.id_doctor = d.id_doctor AND (bh.fecha_vigencia_fin IS NULL OR bh.fecha_vigencia_fin >= @hoy)
             ORDER BY bh.id_bloque_horario) AS alt
WHERE d.activo = 1 AND e.id_cuenta_usuario IS NOT NULL;

-- Combinaciones rejilla y doctor cuya agenda cubre la cita completa de 2 horas (la regla de usp_agendar_cita_con_referencia) xd
CREATE TABLE #cob (inicio datetime2(3) NOT NULL, id_doctor int NOT NULL, id_consultorio smallint NOT NULL, id_turno tinyint NOT NULL, PRIMARY KEY (inicio, id_doctor));
INSERT INTO #cob (inicio, id_doctor, id_consultorio, id_turno)
SELECT s.inicio, d.id_doctor, b.id_consultorio, b.id_turno
FROM #slot AS s CROSS JOIN #doc AS d CROSS APPLY dbo.fn_bloque_para_inicio(d.id_doctor, s.inicio) AS b;

-- ============================================================ xd
-- 3. Escenarios xd
-- ============================================================ xd
-- Minutos desde ahora: ventana permitida (desde, hasta) y objetivo. ref_min: instante de agendar, en minutos desde ahora (nulo: 3 dias antes del inicio, ver abajo) xd
-- TRUCO 1 xd: la reserva exige al menos 48 h de anticipacion, asi que una cita que hoy esta a 30 h, 10 h o ya empezo solo puede haberse agendado en el pasado:
-- se agenda con @fecha_referencia = inicio menos 3 dias (o ahora, si eso cae en el futuro) y se paga con esa referencia mas 30 minutos, y la bitacora queda con esas fechas, asi que hoy la cita esta donde se pide xd
-- TRUCO 2 xd: C y C2 se agendan con la referencia de hace 8 h 10 min y 8 h 15 min (la cita sigue a mas de 48 h de esa referencia), de modo que el plazo de 8 h
-- (fecha_limite_pago = referencia + 8 h) ya esta vencido al terminar de preparar (hace 10 y 5 minutos). Se crean al final de la corrida porque cada reserva posterior venceria las citas pendientes de su doctor y consultorio xd
DECLARE @esc TABLE (n int NOT NULL PRIMARY KEY, esc varchar(3) NOT NULL, pac varchar(3) NOT NULL, desde_min int NOT NULL, hasta_min int NOT NULL, obj_min int NOT NULL,
                    ref_min int NULL, pagar bit NOT NULL, post varchar(10) NULL, uso nvarchar(300) NOT NULL);
INSERT INTO @esc (n, esc, pac, desde_min, hasta_min, obj_min, ref_min, pagar, post, uso) VALUES
 (1,  'A',  'A',  1560,  2820,  1800, NULL, 1, NULL,       N'Cancelar con menos de 48 h y mas de 24 h: banda del 50 % (03_cancelaciones, caso 2)'),
 (2,  'B',  'B',   120,  1320,   600, NULL, 1, NULL,       N'Cancelar con menos de 24 h: banda del 0 % (03_cancelaciones, caso 1)'),
 (11, 'C',   'C',  2400,  6000,  2400, -490, 0, NULL,       N'Sin pagar, creada hace 8 h 10 min: el plazo de 8 h ya vencio y el barrido la pasa a Cancelada por falta de pago (01_sp_vencer_citas)'),
 (12, 'C2', 'C2', 2400,  6000,  2430, -495, 0, NULL,       N'Sin pagar, creada hace 8 h 15 min: plazo vencido, cancelacion por falta de pago (03_cancelaciones, caso 4)'),
 (13, 'C3', 'C3', 2400,  6000,  2460, -475, 0, NULL,       N'Sin pagar, creada hace 7 h 55 min: su plazo de 8 h vence unos 5 minutos despues de preparar, para mostrar el vencimiento en vivo (01_sp_vencer_citas o el barrido del servidor)'),
 (3,  'D',   'D',  3000,  9000,  3000,    0, 0, NULL,       N'Sin pagar, para pagarla en vivo y pasar de Agendada a Pagada (04_estatus, parte 1)'),
 (4,  'E',  'E',   -60,   -17,   -30, NULL, 1, NULL,       N'Pagada, empezo hace mas de 16 min (entre 17 y 60), sin llegada: pasa a No acudio con el barrido (02_sp_marcar_inasistencias)'),
 (5,  'E2', 'E2',  -60,   -17,   -30, NULL, 1, NULL,       N'Igual que E, para pasar de Pagada a No acudio en 04_estatus (parte 2)'),
 (6,  'F',   'F',  3000,  9000,  5400, NULL, 1, 'solicitud', N'Pagada con solicitud de cancelacion del doctor pendiente: recepcion aprueba y da 100 % (03_cancelaciones, caso 5)'),
 (7,  'G',   'G',   -15,    15,     0, NULL, 1, 'llegada',   N'Pagada de hoy con la llegada registrada: lista para que el doctor elabore la receta'),
 (8,  'H1', 'H',  3000,  9000,  3600, NULL, 1, NULL,       N'Paciente H, primera cita (doctor 1): bitacora con dos medicos (05_trigger_update)'),
 (9,  'H2', 'H',  3000,  9000,  6000, NULL, 1, NULL,       N'Paciente H, segunda cita (doctor 2): bitacora con dos medicos (05_trigger_update)'),
 (10, 'I',   'I',  3000,  9000,  4320, NULL, 1, NULL,       N'Cancelar con mas de 48 h: banda del 100 % (03_cancelaciones, caso 3)');

DECLARE @pacs TABLE (pac varchar(3) NOT NULL PRIMARY KEY, id_paciente int NOT NULL, id_cuenta int NOT NULL);
DECLARE @sal TABLE (n int NOT NULL PRIMARY KEY, esc varchar(3) NOT NULL, id_cita int NOT NULL, via varchar(40) NOT NULL, uso nvarchar(300) NOT NULL);
DECLARE @ag TABLE (folio varchar(20), status nvarchar(200), paymentReference char(20), paymentDeadline datetime2(3), price decimal(12,2));
DECLARE @pg TABLE (folio varchar(20), outcome varchar(12), appointmentStatus nvarchar(200), paymentState varchar(12), amount decimal(12,2), paidAt datetime2(3),
                   transactionId varchar(60), refundAmount decimal(12,2), refundState varchar(12), replayed bit);
DECLARE @sl TABLE (requestId int, folio varchar(20), [state] varchar(10), requestedAt datetime2(3));
DECLARE @ll TABLE (folio varchar(20), patient nvarchar(300), doctor nvarchar(300), room varchar(20), arrivedAt datetime2(3));

DECLARE @i int = 1, @max int = (SELECT MAX(n) FROM @esc);
DECLARE @e varchar(3), @pc varchar(3), @desde int, @hasta int, @obj int, @refm int, @pagar bit, @post varchar(10), @uso nvarchar(300);
DECLARE @pac int, @cta int, @k int = 0, @letra char(1), @nac date, @inicio datetime2(3), @doc int, @room smallint, @turno tinyint, @esp smallint, @via varchar(40);
DECLARE @ev_rec datetime2(3), @ev_ver datetime2(3);
DECLARE @guid uniqueidentifier, @ref_ll datetime2(3);
DECLARE @r0 datetime2(3), @rp datetime2(3), @id_cita int, @cta_doc int, @cubierto bit;
DECLARE @precio decimal(12,2), @politica smallint, @creacion datetime2(3), @limite datetime2(3), @pago datetime2(3), @codigo char(20), @id_linea int, @id_evento bigint;

WHILE @i <= @max
BEGIN
    SELECT @e = esc, @pc = pac, @desde = desde_min, @hasta = hasta_min, @obj = obj_min, @refm = ref_min, @pagar = pagar, @post = post, @uso = uso FROM @esc WHERE n = @i;
    SET @pac = NULL; SET @cta = NULL; SET @doc = NULL; SET @inicio = NULL; SET @cubierto = 1; SET @id_cita = NULL;

    -- Paciente ficticio nuevo con cuenta propia (se reusa el del mismo codigo dentro de la corrida, el caso de H) xd
    SELECT @pac = id_paciente, @cta = id_cuenta FROM @pacs WHERE pac = @pc;
    IF @pac IS NULL
    BEGIN
        SET @k += 1;
        SET @letra = CHAR(64 + @k);
        SET @nac = DATEADD(day, @corrida, CAST('1980-01-01' AS date));
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
        VALUES (@rol_pac, CONCAT(N'demo.esc.c', @corrida, N'.', LOWER(@pc), N'@demo.local'), '$argon2id$v=19$m=19456,t=2,p=1$fhQu09UXN3kVRrV/lrd/bA$MQkI5gIBGYCpw3ARpI/HlvST3SxzF7WbGMOfcvaDuQU');
        SET @cta = SCOPE_IDENTITY();
        INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, correo_contacto, fecha_vinculacion_cuenta)
        VALUES (@cta, N'Demo ' + @pc, N'Escenario', N'Corrida ' + RIGHT('000' + CAST(@corrida AS varchar(3)), 3), @nac, 'undisclosed',
                'DESC' + CONVERT(char(6), @nac, 12) + 'HDFESC' + @letra + '0', CONCAT(N'demo.esc.c', @corrida, N'.', LOWER(@pc), N'@demo.local'), SYSUTCDATETIME());
        SET @pac = SCOPE_IDENTITY();
        INSERT INTO @pacs (pac, id_paciente, id_cuenta) VALUES (@pc, @pac, @cta);
    END;

    -- Elegir doctor y hora: primero una hora que la agenda del doctor cubre (camino con procedimientos), la mas cercana al objetivo,
    -- sin traslape de 2 horas con otra cita activa del doctor, del consultorio ni del paciente y sin repetir doctor con el paciente xd
    SELECT TOP (1) @inicio = c.inicio, @doc = c.id_doctor, @room = c.id_consultorio, @turno = c.id_turno
    FROM #cob AS c
    WHERE c.inicio >= DATEADD(minute, @desde, @ahora) AND c.inicio <= DATEADD(minute, @hasta, @ahora)
      AND NOT EXISTS (SELECT 1 FROM dbo.cita AS x WHERE x.id_estado_cita IN (1, 2) AND x.fecha_inicio < DATEADD(minute, 120, c.inicio) AND x.fecha_fin > c.inicio
                      AND (x.id_doctor = c.id_doctor OR x.id_consultorio = c.id_consultorio OR x.id_paciente = @pac))
      AND NOT EXISTS (SELECT 1 FROM dbo.cita AS x WHERE x.id_estado_cita IN (1, 2) AND x.id_paciente = @pac AND x.id_doctor = c.id_doctor)
    ORDER BY ABS(DATEDIFF(minute, DATEADD(minute, @obj, @ahora), c.inicio)), c.id_doctor;

    -- Si ninguna cubre, la hora mas cercana al objetivo con cualquier consultorio de los bloques del doctor (camino directo) xd
    IF @doc IS NULL
    BEGIN
        SET @cubierto = 0;
        SELECT TOP (1) @inicio = s.inicio, @doc = d.id_doctor, @room = d.id_consultorio_alt, @turno = d.id_turno_alt
        FROM #slot AS s CROSS JOIN #doc AS d
        WHERE s.inicio >= DATEADD(minute, @desde, @ahora) AND s.inicio <= DATEADD(minute, @hasta, @ahora)
          AND NOT EXISTS (SELECT 1 FROM dbo.cita AS x WHERE x.id_estado_cita IN (1, 2) AND x.fecha_inicio < DATEADD(minute, 120, s.inicio) AND x.fecha_fin > s.inicio
                          AND (x.id_doctor = d.id_doctor OR x.id_consultorio = d.id_consultorio_alt OR x.id_paciente = @pac))
          AND NOT EXISTS (SELECT 1 FROM dbo.cita AS x WHERE x.id_estado_cita IN (1, 2) AND x.id_paciente = @pac AND x.id_doctor = d.id_doctor)
        -- Se prefiere una hora de consulta (de 7:00 a 19:00 locales) dentro de la ventana; si no, la mas cercana al objetivo xd
        ORDER BY CASE WHEN DATEPART(hour, dbo.fn_hora_local(s.inicio)) BETWEEN 7 AND 19 THEN 0 ELSE 1 END,
                 ABS(DATEDIFF(minute, DATEADD(minute, @obj, @ahora), s.inicio)), d.id_doctor;
    END;
    IF @doc IS NULL
        THROW 51009, N'No hay doctor ni consultorio libres para uno de los escenarios; reintenta mas tarde.', 1;

    SELECT @esp = id_especialidad, @cta_doc = id_cuenta FROM #doc WHERE id_doctor = @doc;
    -- Instante en que se agenda (TRUCOS 1 y 2 de arriba) y en que se paga xd
    -- Una cita que empieza a mas de 72 h se agenda ahora (la referencia nunca queda en el futuro: vencer citas de otros escenarios) y se paga en el mismo instante xd
    SET @r0 = CASE WHEN @refm IS NULL THEN CASE WHEN DATEADD(day, -3, @inicio) < @ahora THEN DATEADD(day, -3, @inicio) ELSE @ahora END
                   ELSE DATEADD(minute, @refm, @ahora) END;
    SET @rp = CASE WHEN DATEADD(minute, 30, @r0) < @ahora THEN DATEADD(minute, 30, @r0) ELSE @ahora END;
    SET @via = CASE WHEN @cubierto = 1 THEN 'procedimientos' ELSE 'directo (agenda sin horario a esa hora)' END;

    IF @cubierto = 1
    BEGIN
        -- Camino normal: la reserva y el pago con referencia de tiempo explicita xd
        DELETE FROM @ag;
        INSERT INTO @ag EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = @pac, @id_doctor = @doc, @id_especialidad = @esp,
                                                              @fecha_inicio_utc = @inicio, @fecha_referencia = @r0, @id_cuenta_agenda = @cta;
        SELECT @folio = folio FROM @ag;
        IF @pagar = 1
        BEGIN
            DELETE FROM @pg;
            SET @guid = NEWID();
            INSERT INTO @pg EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cta,
                                                                          @clave_idempotencia = @guid, @resultado_simulado = 'approved', @fecha_referencia = @rp;
            IF NOT EXISTS (SELECT 1 FROM @pg WHERE outcome = 'matched') THROW 51009, N'El pago simulado de un escenario no quedo aplicado.', 1;
        END;
    END
    ELSE
    BEGIN
        -- Camino directo, igual que preparar_demo_llegadas.sql: no hay procedimiento que cree una cita fuera de la agenda del doctor xd
        SELECT TOP (1) @politica = pc.id_politica_cancelacion FROM dbo.politica_cancelacion AS pc
        WHERE pc.fecha_vigencia_inicio <= CAST(dbo.fn_hora_local(@r0) AS date) AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= CAST(dbo.fn_hora_local(@r0) AS date))
        ORDER BY pc.fecha_vigencia_inicio DESC;
        IF @politica IS NULL THROW 51009, N'No hay una politica de cancelacion vigente.', 1;
        SET @precio = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @esp);
        SET @creacion = @r0; SET @limite = DATEADD(hour, 8, @creacion); SET @pago = @rp;
        -- Ningun instante del pago directo queda despues de ahora: la bitacora no tiene filas futuras xd
        SET @ev_rec = CASE WHEN DATEADD(second, 20, @pago) < @ahora THEN DATEADD(second, 20, @pago) ELSE @ahora END;
        SET @ev_ver = CASE WHEN DATEADD(second, 45, @pago) < @ahora THEN DATEADD(second, 45, @pago) ELSE @ahora END;
        SET @folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(@creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
        SET @codigo = '048261203301' + RIGHT('00000000' + CAST(NEXT VALUE FOR dbo.seq_linea_captura AS varchar(20)), 8);
        INSERT INTO dbo.cita
            (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
             fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
        VALUES (@folio, @pac, @doc, @esp, @room, @turno, @politica, CASE WHEN @pagar = 1 THEN 2 ELSE 1 END,
                @inicio, DATEADD(minute, 120, @inicio), @precio, @limite, @cta, @creacion);
        SET @id_cita = SCOPE_IDENTITY();
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado, referencia_proveedor)
        VALUES (@id_cita, @codigo, @precio, 'MXN', @creacion, @limite, CASE WHEN @pagar = 1 THEN 'paid' ELSE 'issued' END,
                CASE WHEN @pagar = 1 THEN 'SIM-' + RIGHT(@codigo, 8) END);
        SET @id_linea = SCOPE_IDENTITY();
        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        VALUES (@id_cita, @folio, @creacion, NULL, 1, @inicio, @esp, @precio, @politica, 0, 'patient', @cta, N'Agendada en línea; plazo de pago de 8 horas.');
        IF @pagar = 1
        BEGIN
            INSERT INTO dbo.evento_proveedor_pago
                (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
                 fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
            VALUES (@id_linea, 'DEMO-ESC-' + @folio, 'SIMTXN-' + RIGHT(@codigo, 12), @codigo, @precio, 'MXN', @pago,
                    @ev_rec, @ev_ver,
                    N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(@codigo) + N'","monto":' + CAST(@precio AS nvarchar(20)) + N',"estatus":"aprobado"}',
                    'matched', 'system', NULL, @ev_ver, 'applied');
            SET @id_evento = SCOPE_IDENTITY();
            INSERT INTO dbo.pago_en_linea
                (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
            VALUES (@id_linea, @id_evento, 'SIMTXN-' + RIGHT(@codigo, 12), @precio, 'MXN', @pago, @ev_ver, @ev_ver);
            INSERT INTO dbo.bitacora_estado_cita
                (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                 id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
            VALUES (@id_cita, @folio, @ev_ver, 1, 2, @inicio, @esp, @precio, @politica, 0, 'system', NULL, N'Verificación del pago en línea');
        END;
    END;
    SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio;

    -- Pasos posteriores: la llegada por recepcion (008) y la solicitud de cancelacion del doctor (010), ambas con referencia de tiempo xd
    IF @post = 'llegada'
    BEGIN
        DELETE FROM @ll;
        -- La llegada se registra con la hora de ahora si cae en la ventana de -15 a +15 minutos del inicio (D-43); si no, con el inicio xd
        SET @ref_ll = CASE WHEN @ahora BETWEEN DATEADD(minute, -15, @inicio) AND DATEADD(minute, 15, @inicio) THEN @ahora ELSE @inicio END;
        INSERT INTO @ll EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @id_cita, @tipo_documento = 'ine', @documento_otro = NULL, @id_tutor = NULL,
                                                                   @notas = N'Llegada de la demostración.', @id_cuenta_recepcion = @cta_rec,
                                                                   @fecha_referencia = @ref_ll;
    END
    ELSE IF @post = 'solicitud'
    BEGIN
        DELETE FROM @sl;
        INSERT INTO @sl EXEC dbo.usp_solicitar_cancelacion_doctor_con_referencia @folio = @folio, @id_cuenta_doctor = @cta_doc,
                                                                              @motivo = N'Asistencia obligatoria a un congreso médico (demostración).', @fecha_referencia = @ahora;
    END;

    INSERT INTO @sal (n, esc, id_cita, via, uso) VALUES (@i, @e, @id_cita, @via, @uso);
    SET @i += 1;
END;

-- ============================================================ xd
-- 4. Resultado: una fila por escenario, con la hora local xd
-- ============================================================ xd
SELECT s.esc AS escenario, c.folio,
       p.nombre + N' ' + p.apellido_paterno + N' ' + p.apellido_materno AS paciente,
       dbo.fn_nombre_doctor(c.id_doctor) AS medico,
       ec.nombre AS estado,
       CONVERT(varchar(16), dbo.fn_hora_local(c.fecha_inicio), 120) AS inicio_local,
       CAST(DATEDIFF(minute, @ahora, c.fecha_inicio) / 60.0 AS decimal(6,1)) AS horas_al_inicio,
       CONVERT(varchar(16), dbo.fn_hora_local(c.fecha_limite_pago), 120) AS plazo_pago_local,
       s.via,
       pcu.correo_acceso AS acceso_paciente,
       dcu.identificador_institucional AS acceso_medico,
       s.uso AS para_que_sirve
FROM @sal AS s
JOIN dbo.cita AS c ON c.id_cita = s.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita
LEFT JOIN dbo.cuenta_usuario AS pcu ON pcu.id_cuenta_usuario = p.id_cuenta_usuario
LEFT JOIN dbo.empleado AS de ON de.id_empleado = c.id_doctor
LEFT JOIN dbo.cuenta_usuario AS dcu ON dcu.id_cuenta_usuario = de.id_cuenta_usuario
ORDER BY s.n;
PRINT CONCAT(N'Escenarios de la corrida ', @corrida, N' preparados a las ', CONVERT(varchar(16), dbo.fn_hora_local(@ahora), 120), N' (hora local). xd');

DROP TABLE #cob;
DROP TABLE #doc;
DROP TABLE #slot;
GO
