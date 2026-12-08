/*
  preparar_demo_llegadas.sql xd
  Ayuda para la demostracion de llegadas (modulo M4). NO forma parte del script unico hospital_completo.sql xd
  Correrlo SOLO en la base desde la que se presenta, justo antes de la demostracion, con la base Hospital ya construida
  (001 a 008): AGREGA filas (pacientes, cuentas, citas, pagos); no correr en otra base ni mas de una vez por dia xd
  Uso: sqlcmd -b -I -d Hospital -i preparar_demo_llegadas.sql xd
  Crea sus propios pacientes ficticios "Demo Llegada ..." (no usa los de la semilla, que salen en el selector de reservas y
  ya tienen citas pendientes): 4 adultos con cuenta de paciente (demo.llegada1, demo.llegada2, demo.llegada3 y
  demo.llegada.tutor, todos @demo.local) y un menor con vinculo activo con el adulto "Tutor", que tiene cuenta. Si ya existen
  (por una corrida de otro dia) se reusan, identificados por correo, CURP y nombre xd
  Crea 4 citas pagadas (estado 2, con su linea de captura pagada, evento y pago en linea del simulador y bitacora 1 a 2)
  para el DIA LOCAL DE HOY, en la rejilla de 30 minutos: xd
    - cita 1: la del menor con su tutor (regla del tutor presente, D-70), en la rejilla cuya ventana de llegada
      (de 15 minutos antes a 15 minutos despues del inicio) queda abierta mas tiempo: la mas cercana a ahora, o la
      siguiente si ya pasaron mas de 5 minutos de la mas cercana xd
    - citas 2, 3 y 4: 30, 60 y 90 minutos despues de la primera (adultos con cuenta); su ventana se abre 15 minutos antes de
      cada inicio, asi que sirven tambien para mostrar el error de llegada fuera de ventana xd
  Al final imprime de cada cita el folio, el inicio y la ventana, en hora local xd
  Usa doctores cuyo bloque cubre toda la cita si los hay; si no (por ejemplo fuera de horario), cualquier doctor activo
  de una especialidad permitida, con un consultorio de sus bloques. Respeta los indices unicos de las citas activas xd
  No se ejecuta dos veces el mismo dia: si ya hay citas preparadas con inicio hoy, avisa y no hace nada xd
  Si algun inicio cae en otro dia local (cerca de la medianoche), se omite xd
  Los medicos DOC-ONC-00030 y DOC-ONC-00031 quedan reservados para la baja de demo_ssms/07_baja_medico.sql y nunca se eligen aqui. Las cuentas Demo Llegada
  inician sesion con la contrasena publica de demostracion (mismo hash que 007_datos_prueba.sql) xd
*/
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @hoy date = CAST(dbo.fn_hora_local(@ahora) AS date);

-- Una sola preparacion por dia local: la marca es la clave de deduplicacion del evento de pago xd
IF EXISTS (SELECT 1
           FROM dbo.evento_proveedor_pago AS e
           JOIN dbo.linea_captura AS l ON l.id_linea_captura = e.id_linea_captura
           JOIN dbo.cita AS c ON c.id_cita = l.id_cita
           WHERE e.clave_deduplicacion LIKE 'DEMO-LLEG-%'
             AND CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) = @hoy)
BEGIN
    PRINT N'Ya se prepararon las citas de la demostracion de llegadas para hoy; no se crea nada. xd';
    RETURN;
END;

DECLARE @rc int, @k int = 1, @creadas int = 0;
DECLARE @inicio datetime2(3), @inicio1 datetime2(3), @cercana datetime2(3);
DECLARE @rol_pac tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'patient');
DECLARE @id_menor int, @id_tutor int, @cta_tutor int, @pac_tutor int;
DECLARE @nac_menor date = DATEADD(year, -8, @hoy);
-- Adultos ficticios con cuenta: 1 a 3 son los de las citas 2 a 4; 4 es el tutor del menor xd
DECLARE @adultos TABLE (n int NOT NULL PRIMARY KEY, correo nvarchar(254) NOT NULL, ap_materno nvarchar(60) NOT NULL, nacimiento date NOT NULL,
                        curp char(18) NOT NULL, genero varchar(20) NOT NULL, id_cuenta int NULL, id_paciente int NULL);
INSERT INTO @adultos (n, correo, ap_materno, nacimiento, curp, genero) VALUES
    (1, N'demo.llegada1@demo.local', N'Uno', '1990-01-01', 'DELA900101HDFLLA01', 'male'),
    (2, N'demo.llegada2@demo.local', N'Dos', '1990-01-02', 'DELA900102MDFLLA02', 'female'),
    (3, N'demo.llegada3@demo.local', N'Tres', '1990-01-03', 'DELA900103HDFLLA03', 'male'),
    (4, N'demo.llegada.tutor@demo.local', N'Tutor', '1985-01-04', 'DELT850104MDFLLT04', 'female');
DECLARE @pac int, @doc int, @room smallint, @turno tinyint, @esp smallint, @menor bit;
DECLARE @cuenta int, @precio decimal(12,2), @politica smallint;
DECLARE @folio varchar(20), @codigo char(20), @id_cita int, @id_linea int, @id_evento bigint;
DECLARE @creacion datetime2(3), @limite datetime2(3), @pago datetime2(3);
DECLARE @salida TABLE (id_cita int NOT NULL);

-- Rejilla de 30 minutos mas cercana a ahora (su ventana de -15 a +15 minutos contiene a ahora). Si ya pasaron mas de 5 minutos
-- de su inicio, la cita del menor va en la siguiente rejilla: abre en menos de 10 minutos y dura hasta 45 minutos despues xd
SET @cercana = DATEADD(minute, ((DATEDIFF(minute, '2000-01-01', @ahora) + 15) / 30) * 30, CAST('2000-01-01' AS datetime2(3)));
SET @inicio1 = CASE WHEN DATEDIFF(second, @cercana, @ahora) > 300 THEN DATEADD(minute, 30, @cercana) ELSE @cercana END;

BEGIN TRY
    BEGIN TRANSACTION;
    -- Candado de la agenda, igual que la reserva y la llegada xd
    EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
    IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

    SELECT TOP (1) @politica = pc.id_politica_cancelacion
    FROM dbo.politica_cancelacion AS pc
    WHERE pc.fecha_vigencia_inicio <= @hoy AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= @hoy)
    ORDER BY pc.fecha_vigencia_inicio DESC;
    IF @politica IS NULL THROW 51009, N'No hay una politica de cancelacion vigente.', 1;
    IF @rol_pac IS NULL THROW 51009, N'No existe el rol de paciente.', 1;

    -- Pacientes ficticios: se reusan si ya existen (por correo, CURP y nombre), si no se crean xd
    UPDATE a SET a.id_cuenta = cu.id_cuenta_usuario FROM @adultos AS a JOIN dbo.cuenta_usuario AS cu ON cu.correo_acceso = a.correo;
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
    SELECT @rol_pac, a.correo, '$argon2id$v=19$m=19456,t=2,p=1$fhQu09UXN3kVRrV/lrd/bA$MQkI5gIBGYCpw3ARpI/HlvST3SxzF7WbGMOfcvaDuQU' FROM @adultos AS a WHERE a.id_cuenta IS NULL ORDER BY a.n;
    UPDATE a SET a.id_cuenta = cu.id_cuenta_usuario FROM @adultos AS a JOIN dbo.cuenta_usuario AS cu ON cu.correo_acceso = a.correo;
    UPDATE a SET a.id_paciente = p.id_paciente FROM @adultos AS a JOIN dbo.paciente AS p ON p.curp = a.curp;
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, correo_contacto, fecha_vinculacion_cuenta)
    SELECT a.id_cuenta, N'Demo', N'Llegada', a.ap_materno, a.nacimiento, a.genero, a.curp, a.correo, SYSUTCDATETIME()
    FROM @adultos AS a WHERE a.id_paciente IS NULL ORDER BY a.n;
    UPDATE a SET a.id_paciente = p.id_paciente FROM @adultos AS a JOIN dbo.paciente AS p ON p.curp = a.curp;
    -- Una cuenta o un paciente ya existentes pero desactivados romperian la demostracion: se avisa y se detiene xd
    IF EXISTS (SELECT 1 FROM @adultos AS a JOIN dbo.paciente AS p ON p.id_paciente = a.id_paciente
               JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = a.id_cuenta WHERE p.activo = 0 OR cu.activo = 0)
        THROW 51009, N'Un paciente o una cuenta Demo Llegada existe pero esta desactivado; reactivalo o elimina esa fila.', 1;

    SELECT @cta_tutor = a.id_cuenta, @pac_tutor = a.id_paciente FROM @adultos AS a WHERE a.n = 4;
    SELECT @id_tutor = t.id_tutor FROM dbo.tutor AS t WHERE t.id_cuenta_usuario = @cta_tutor;
    IF @id_tutor IS NULL
    BEGIN
        INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, correo_contacto)
        SELECT a.id_cuenta, N'Demo', N'Llegada', a.ap_materno, a.nacimiento, a.genero, a.correo FROM @adultos AS a WHERE a.n = 4;
        SET @id_tutor = SCOPE_IDENTITY();
    END;
    SELECT @id_menor = p.id_paciente FROM dbo.paciente AS p
    WHERE p.nombre = N'Demo' AND p.apellido_paterno = N'Llegada' AND p.apellido_materno = N'Menor';
    IF @id_menor IS NULL
    BEGIN
        INSERT INTO dbo.paciente (nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, id_cuenta_registro)
        VALUES (N'Demo', N'Llegada', N'Menor', @nac_menor, 'male', 'DELM' + CONVERT(char(6), @nac_menor, 12) + 'HDFLLM05', @cta_tutor);
        SET @id_menor = SCOPE_IDENTITY();
    END;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor WHERE id_paciente = @id_menor AND id_tutor = @id_tutor AND activo = 1)
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.paciente_tutor WHERE id_paciente = @id_menor AND activo = 1)
            THROW 51009, N'El menor Demo Llegada tiene un vinculo activo con otro tutor.', 1;
        INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@id_menor, @id_tutor, N'Madre', @cta_tutor);
    END;

    WHILE @k <= 4
    BEGIN
        SET @inicio = DATEADD(minute, (@k - 1) * 30, @inicio1);
        SET @menor = CASE WHEN @k = 1 THEN 1 ELSE 0 END;
        SET @pac = NULL; SET @doc = NULL; SET @room = NULL; SET @turno = NULL; SET @esp = NULL; SET @cuenta = NULL;

        IF CAST(dbo.fn_hora_local(@inicio) AS date) <> @hoy
        BEGIN
            PRINT CONCAT(N'Cita ', @k, N' omitida: su inicio cae en otro dia local. xd');
            SET @k += 1;
            CONTINUE;
        END;

        -- Paciente: el menor ficticio con la cuenta de su tutor (cita 1) o un adulto ficticio con cuenta propia (citas 2 a 4) xd
        IF @menor = 1
            SELECT @pac = @id_menor, @cuenta = @cta_tutor;
        ELSE
            SELECT @pac = a.id_paciente, @cuenta = a.id_cuenta FROM @adultos AS a WHERE a.n = @k - 1;
        -- Sin otra cita activa a la misma hora ni otra cita hoy, para no mezclar casos de la demostracion xd
        IF EXISTS (SELECT 1 FROM dbo.cita AS x
                   WHERE x.id_paciente = @pac AND x.id_estado_cita IN (1, 2)
                     AND (x.fecha_inicio = @inicio OR CAST(dbo.fn_hora_local(x.fecha_inicio) AS date) = @hoy))
            SET @pac = NULL;
        IF @pac IS NULL
        BEGIN
            PRINT CONCAT(N'Cita ', @k, N' omitida: no hay paciente disponible. xd');
            SET @k += 1;
            CONTINUE;
        END;

        -- Doctor y consultorio: primero un bloque que cubre toda la cita; si no, un consultorio de sus bloques xd
        SELECT TOP (1) @doc = d.id_doctor, @esp = d.id_especialidad, @room = r.id_consultorio, @turno = r.id_turno
        FROM dbo.doctor AS d
        JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor AND e.activo = 1
        JOIN dbo.cuenta_usuario AS cud ON cud.id_cuenta_usuario = e.id_cuenta_usuario AND cud.identificador_institucional NOT IN ('DOC-ONC-00030', 'DOC-ONC-00031') -- reservados para la baja (07_baja_medico.sql) xd
        JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad AND s.activo = 1
        CROSS APPLY (SELECT TOP (1) y.id_consultorio, y.id_turno, y.prioridad
                     FROM (SELECT b.id_consultorio, b.id_turno, 0 AS prioridad
                           FROM dbo.fn_bloque_para_inicio(d.id_doctor, @inicio) AS b
                           UNION ALL
                           SELECT bh.id_consultorio, bh.id_turno, 1
                           FROM dbo.bloque_horario AS bh
                           JOIN dbo.consultorio AS co ON co.id_consultorio = bh.id_consultorio AND co.activo = 1
                           WHERE bh.id_doctor = d.id_doctor AND (bh.fecha_vigencia_fin IS NULL OR bh.fecha_vigencia_fin >= @hoy)) AS y
                     ORDER BY y.prioridad, y.id_consultorio) AS r
        WHERE d.activo = 1
          AND ((@menor = 1 AND (s.codigo_institucional = 'PED' OR d.atiende_menores = 1))
               OR (@menor = 0 AND s.codigo_institucional <> 'PED'))
          -- Ni el doctor ni el consultorio tienen otra cita activa que se traslape con las 2 horas de esta, como exige la agenda xd
          AND NOT EXISTS (SELECT 1 FROM dbo.cita AS x
                          WHERE x.id_estado_cita IN (1, 2)
                            AND x.fecha_inicio < DATEADD(minute, 120, @inicio) AND x.fecha_fin > @inicio
                            AND (x.id_doctor = d.id_doctor OR x.id_consultorio = r.id_consultorio))
          AND NOT EXISTS (SELECT 1 FROM dbo.cita AS x
                          WHERE x.id_estado_cita IN (1, 2) AND x.id_paciente = @pac AND x.id_doctor = d.id_doctor)
        ORDER BY r.prioridad, d.id_doctor;
        IF @doc IS NULL
        BEGIN
            PRINT CONCAT(N'Cita ', @k, N' omitida: no hay doctor ni consultorio libres a esa hora. xd');
            SET @k += 1;
            CONTINUE;
        END;

        -- Alta de la cita pagada: creada 3 dias antes, pagada a los 30 minutos xd
        SET @precio = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @esp);
        SET @creacion = DATEADD(day, -3, @inicio);
        SET @limite = DATEADD(hour, 8, @creacion);
        SET @pago = DATEADD(minute, 30, @creacion);
        SET @folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(@creacion)) AS char(4)) + '-'
                   + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
        SET @codigo = '048261203301' + RIGHT('00000000' + CAST(NEXT VALUE FOR dbo.seq_linea_captura AS varchar(20)), 8);

        INSERT INTO dbo.cita
            (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
             fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
        VALUES
            (@folio, @pac, @doc, @esp, @room, @turno, @politica, 2,
             @inicio, DATEADD(minute, 120, @inicio), @precio, @limite, @cuenta, @creacion);
        SET @id_cita = SCOPE_IDENTITY();

        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado, referencia_proveedor)
        VALUES (@id_cita, @codigo, @precio, 'MXN', @creacion, @limite, 'paid', 'SIM-' + RIGHT(@codigo, 8));
        SET @id_linea = SCOPE_IDENTITY();

        INSERT INTO dbo.evento_proveedor_pago
            (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
             fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
        VALUES
            (@id_linea, 'DEMO-LLEG-' + @folio, 'SIMTXN-' + RIGHT(@codigo, 12), @codigo, @precio, 'MXN', @pago,
             DATEADD(second, 20, @pago), DATEADD(second, 45, @pago),
             N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(@codigo) + N'","monto":' + CAST(@precio AS nvarchar(20)) + N',"estatus":"aprobado"}',
             'matched', 'system', NULL, DATEADD(second, 45, @pago), 'applied');
        SET @id_evento = SCOPE_IDENTITY();

        INSERT INTO dbo.pago_en_linea
            (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
        VALUES (@id_linea, @id_evento, 'SIMTXN-' + RIGHT(@codigo, 12), @precio, 'MXN', @pago, DATEADD(second, 45, @pago), DATEADD(second, 45, @pago));

        -- Bitacora: agendada (1) y pago verificado (1 a 2), con el mismo texto que usan la reserva y el simulador xd
        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        VALUES
            (@id_cita, @folio, @creacion, NULL, 1, @inicio, @esp, @precio, @politica, 0, 'patient', @cuenta,
             N'Agendada en línea; plazo de pago de 8 horas.'),
            (@id_cita, @folio, DATEADD(second, 45, @pago), 1, 2, @inicio, @esp, @precio, @politica, 0, 'system', NULL,
             N'Verificación del pago en línea');

        INSERT INTO @salida (id_cita) VALUES (@id_cita);
        SET @creadas += 1;
        SET @k += 1;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

PRINT CONCAT(N'Citas de la demostracion de llegadas creadas: ', @creadas, N' de 4. xd');
-- Folio, inicio y ventana de llegada de cada cita, en hora local (la ventana es de 15 minutos antes a 15 minutos despues) xd
SELECT v.folio, v.patient, v.isMinor, v.guardianName, v.doctor, v.room,
       CONVERT(varchar(16), dbo.fn_hora_local(v.startAt), 120) AS inicio_local,
       CONVERT(varchar(16), dbo.fn_hora_local(DATEADD(minute, -15, v.startAt)), 120) AS ventana_desde_local,
       CONVERT(varchar(16), dbo.fn_hora_local(DATEADD(minute, 15, v.startAt)), 120) AS ventana_hasta_local
FROM dbo.vw_llegadas_recepcion AS v JOIN @salida AS s ON s.id_cita = v.appointmentId ORDER BY v.startAt;
GO
