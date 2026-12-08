/*
  preparar_demo_recetas.sql xd
  PROVISIONAL: ayuda para la demostracion de la rubrica 3P, punto (b) (recetas emitidas por medico). NO forma parte del script unico hospital_completo.sql xd
  Agrega 4 recetas EMITIDAS del medico DOC-MGE-00014 (Dr. Andres Salas Quiroga, cedula 10110866 por la semilla 007: 10000000 + 14 * 7919) a unos -40, -25, -12 y -3 dias, con las duraciones
  "7 dias", "10 dias", "14 dias" y "4 semanas", para que usp_recetas_emitidas_medico y usp_listar_recetas_doctor muestren todas las recetas del medico y mas
  de 30 dias de historial xd
  Uso: sqlcmd -b -I -d Hospital -i preparar_demo_recetas.sql   (correrlo UNA vez, ANTES de preparar_escenarios_demo.sql, porque reserva horas pasadas del medico) xd
  Si ya existen los pacientes "Demo Recetas ..." imprime "ya preparado" y no crea nada. Para empezar de nuevo hay que reconstruir la base xd
  Todo pasa por los procedimientos con referencia de tiempo: usp_agendar_cita_con_referencia (agendada 3 dias antes del inicio, TRUCO 1 de
  preparar_escenarios_demo.sql), usp_pagar_cita_simulado_con_referencia, usp_registrar_llegada_con_referencia (008), usp_iniciar_consulta_con_referencia,
  usp_guardar_consulta_con_referencia y usp_cerrar_consulta_con_referencia (032). Nunca hay un INSERT directo en receta, que es inmutable; si falta algun
  procedimiento el script se detiene con error xd
  Los 4 pacientes ficticios ("Demo Recetas Uno" a "Cuatro", demo.recetas1 a demo.recetas4 @demo.local) inician sesion con la contrasena publica de demostracion
  (el hash es el de 007_datos_prueba.sql) xd
*/
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @hoy date = CAST(dbo.fn_hora_local(@ahora) AS date);

IF EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.nombre = N'Demo' AND p.apellido_paterno = N'Recetas')
BEGIN
    PRINT N'Las recetas de demostracion ya estan preparadas (existen los pacientes Demo Recetas); no se crea nada. xd';
    RETURN;
END;

DECLARE @rol_pac tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'patient');
DECLARE @cta_rec int = (SELECT cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu WHERE cu.identificador_institucional = 'REC-00001' AND cu.activo = 1);
DECLARE @doc int, @cta_doc int, @esp smallint;
SELECT @doc = d.id_doctor, @cta_doc = e.id_cuenta_usuario, @esp = d.id_especialidad
FROM dbo.cuenta_usuario AS cu
JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario AND e.activo = 1
JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado AND d.activo = 1
WHERE cu.identificador_institucional = 'DOC-MGE-00014' AND cu.activo = 1;
IF @rol_pac IS NULL OR @cta_rec IS NULL OR @doc IS NULL
    THROW 51009, N'Faltan el rol de paciente, la recepcionista REC-00001 o el medico DOC-MGE-00014 de la semilla.', 1;

-- Las cuatro recetas: dias atras, paciente ficticio, duracion y contenido xd
DECLARE @rx TABLE (n int NOT NULL PRIMARY KEY, dias int NOT NULL, ap_materno nvarchar(60) NOT NULL, nacimiento date NOT NULL, curp char(18) NOT NULL, genero varchar(20) NOT NULL,
                   duracion nvarchar(100) NOT NULL, hallazgos nvarchar(500) NOT NULL, diagnostico nvarchar(300) NOT NULL, tratamiento nvarchar(500) NOT NULL,
                   desenlace nvarchar(300) NOT NULL, medicamentos nvarchar(max) NOT NULL, id_paciente int NULL, id_cuenta int NULL);
INSERT INTO @rx (n, dias, ap_materno, nacimiento, curp, genero, duracion, hallazgos, diagnostico, tratamiento, desenlace, medicamentos) VALUES
 (1, 40, N'Uno',    '1991-03-14', 'DERC910314HDFRCT01', 'male',   N'7 días',    N'Faringe hiperémica, sin exudado; temperatura de 37.8 °C.',
  N'Faringoamigdalitis aguda', N'Antibiótico y analgésico por vía oral.', N'Mejoría esperada en 3 a 5 días.',
  N'[{"text":"Amoxicilina 500 mg","instructions":"Una cápsula cada 8 horas durante 7 días."},{"text":"Paracetamol 500 mg","instructions":"Una tableta cada 8 horas si hay dolor o fiebre."}]'),
 (2, 25, N'Dos',    '1974-08-02', 'DERC740802MDFRCT02', 'female', N'10 días',   N'Presión arterial de 148/92 mmHg; sin datos de alarma.',
  N'Hipertensión arterial sistémica', N'Antihipertensivo diario y control de sodio en la dieta.', N'Control en 4 semanas.',
  N'[{"text":"Losartán 50 mg","instructions":"Una tableta cada 24 horas por la mañana."},{"text":"Hidroclorotiazida 25 mg","instructions":"Media tableta cada 24 horas."}]'),
 (3, 12, N'Tres',   '1988-11-23', 'DERC881123HDFRCT03', 'male',   N'14 días',   N'Dolor lumbar sin irradiación; fuerza y sensibilidad conservadas.',
  N'Lumbalgia mecánica', N'Antiinflamatorio, relajante muscular y reposo relativo.', N'Reevaluar si persiste después de dos semanas.',
  N'[{"text":"Naproxeno 500 mg","instructions":"Una tableta cada 12 horas con alimentos."},{"text":"Metocarbamol 750 mg","instructions":"Una tableta cada 8 horas por 5 días."},{"text":"Omeprazol 20 mg","instructions":"Una cápsula en ayunas mientras tome el antiinflamatorio."}]'),
 (4, 3,  N'Cuatro', '1962-05-30', 'DERC620530MDFRCT04', 'female', N'4 semanas', N'Glucosa capilar en ayuno de 168 mg/dL; peso estable.',
  N'Diabetes mellitus tipo 2 descontrolada', N'Ajuste de metformina, dieta y actividad física.', N'Control con estudios de laboratorio en 4 semanas.',
  N'[{"text":"Metformina 850 mg","instructions":"Una tableta cada 12 horas con los alimentos."}]');

BEGIN TRY
    -- Pacientes ficticios con cuenta propia (hash publico de demostracion) xd
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
    SELECT @rol_pac, CONCAT(N'demo.recetas', x.n, N'@demo.local'), '$argon2id$v=19$m=19456,t=2,p=1$fhQu09UXN3kVRrV/lrd/bA$MQkI5gIBGYCpw3ARpI/HlvST3SxzF7WbGMOfcvaDuQU' FROM @rx AS x ORDER BY x.n;
    UPDATE x SET x.id_cuenta = cu.id_cuenta_usuario FROM @rx AS x JOIN dbo.cuenta_usuario AS cu ON cu.correo_acceso = CONCAT(N'demo.recetas', x.n, N'@demo.local');
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, correo_contacto, fecha_vinculacion_cuenta)
    SELECT x.id_cuenta, N'Demo', N'Recetas', x.ap_materno, x.nacimiento, x.genero, x.curp, CONCAT(N'demo.recetas', x.n, N'@demo.local'), SYSUTCDATETIME() FROM @rx AS x ORDER BY x.n;
    UPDATE x SET x.id_paciente = p.id_paciente FROM @rx AS x JOIN dbo.paciente AS p ON p.curp = x.curp;
END TRY
BEGIN CATCH
    THROW;
END CATCH;

DECLARE @n int = 1, @dias int, @pac int, @cta_pac int, @obj datetime2(3), @inicio datetime2(3), @r0 datetime2(3), @folio varchar(20), @id_cita int, @rv varchar(18), @guid uniqueidentifier;
DECLARE @duracion nvarchar(100), @hall nvarchar(500), @dx nvarchar(300), @tx nvarchar(500), @des nvarchar(300), @meds nvarchar(max), @creadas int = 0;
DECLARE @ag TABLE (folio varchar(20), status nvarchar(200), paymentReference char(20), paymentDeadline datetime2(3), price decimal(12,2));
DECLARE @pg TABLE (folio varchar(20), outcome varchar(12), appointmentStatus nvarchar(200), paymentState varchar(12), amount decimal(12,2), paidAt datetime2(3),
                   transactionId varchar(60), refundAmount decimal(12,2), refundState varchar(12), replayed bit);
DECLARE @ll TABLE (folio varchar(20), patient nvarchar(300), doctor nvarchar(300), room varchar(20), arrivedAt datetime2(3));
DECLARE @t_pago datetime2(3), @t_ini datetime2(3), @t_guard datetime2(3), @t_cierre datetime2(3);

-- Rejilla de 30 minutos alrededor de cada objetivo (de -3 a +3 dias), solo horas que la agenda del medico cubre completas y sin traslape xd
CREATE TABLE #slot (inicio datetime2(3) NOT NULL PRIMARY KEY);
DECLARE @g0 datetime2(3) = DATEADD(minute, (DATEDIFF(minute, '2000-01-01', DATEADD(day, -44, @ahora)) / 30) * 30, CAST('2000-01-01' AS datetime2(3)));
INSERT INTO #slot (inicio)
SELECT DATEADD(minute, 30 * x.i, @g0)
FROM (SELECT TOP (3500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b) AS x;

WHILE @n <= 4
BEGIN
    SELECT @dias = dias, @pac = id_paciente, @cta_pac = id_cuenta, @duracion = duracion, @hall = hallazgos, @dx = diagnostico, @tx = tratamiento, @des = desenlace, @meds = medicamentos
    FROM @rx WHERE n = @n;
    SET @obj = DATEADD(day, -@dias, @ahora);
    SET @inicio = NULL;
    SELECT TOP (1) @inicio = s.inicio
    FROM #slot AS s
    CROSS APPLY dbo.fn_bloque_para_inicio(@doc, s.inicio) AS b
    WHERE s.inicio BETWEEN DATEADD(day, -3, @obj) AND DATEADD(day, 3, @obj)
      AND s.inicio < DATEADD(hour, -30, @ahora)
      AND NOT EXISTS (SELECT 1 FROM dbo.cita AS x WHERE x.fecha_inicio < DATEADD(minute, 120, s.inicio) AND x.fecha_fin > s.inicio
                      AND (x.id_doctor = @doc OR x.id_consultorio = b.id_consultorio) AND x.id_estado_cita NOT IN (3, 4, 5))
    ORDER BY ABS(DATEDIFF(minute, @obj, s.inicio)), s.inicio;
    IF @inicio IS NULL THROW 51009, N'La agenda del medico DOC-MGE-00014 no tiene una hora libre cerca de una de las fechas de las recetas de demostracion.', 1;

    -- Se agenda tres dias antes del inicio y se paga 30 minutos despues (la reserva exige 48 h de anticipacion) xd
    SET @r0 = DATEADD(day, -3, @inicio);
    SET @t_pago = DATEADD(minute, 30, @r0); SET @t_ini = DATEADD(minute, 5, @inicio); SET @t_guard = DATEADD(minute, 30, @inicio); SET @t_cierre = DATEADD(minute, 125, @inicio);
    DELETE FROM @ag;
    INSERT INTO @ag EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = @pac, @id_doctor = @doc, @id_especialidad = @esp,
                                                          @fecha_inicio_utc = @inicio, @fecha_referencia = @r0, @id_cuenta_agenda = @cta_pac;
    SELECT @folio = folio FROM @ag;
    SET @guid = NEWID();
    DELETE FROM @pg;
    INSERT INTO @pg EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cta_pac,
                                                                  @clave_idempotencia = @guid, @resultado_simulado = 'approved', @fecha_referencia = @t_pago;
    IF NOT EXISTS (SELECT 1 FROM @pg WHERE outcome = 'matched') THROW 51009, N'El pago simulado de una receta de demostracion no quedo aplicado.', 1;
    SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio;

    -- Llegada a la hora de inicio, consulta iniciada 5 minutos despues, guardada a los 30 y cerrada pasada la hora de fin xd
    DELETE FROM @ll;
    INSERT INTO @ll EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @id_cita, @tipo_documento = 'ine', @documento_otro = NULL, @id_tutor = NULL,
                                                               @notas = N'Llegada de la demostración.', @id_cuenta_recepcion = @cta_rec, @fecha_referencia = @inicio;
    EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = @folio, @id_cuenta_doctor = @cta_doc, @fecha_referencia = @t_ini;
    SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_cita = @id_cita);
    EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = @folio, @id_cuenta_doctor = @cta_doc, @revision = @rv, @peso_kg = 72.5, @estatura_m = 1.68,
         @hallazgos = @hall, @diagnostico = @dx, @tratamiento = @tx, @duracion = @duracion, @observaciones = N'Receta de demostración.', @desenlace = @des,
         @medicamentos = @meds, @servicios = N'[]', @fecha_referencia = @t_guard;
    SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_cita = @id_cita);
    EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = @folio, @id_cuenta_doctor = @cta_doc, @revision = @rv, @ip_cliente = NULL,
         @fecha_referencia = @t_cierre;
    SET @creadas += 1;
    SET @n += 1;
END;
DROP TABLE #slot;

PRINT CONCAT(N'Recetas de demostracion emitidas por DOC-MGE-00014: ', @creadas, N' de 4. xd');
SELECT r.folio AS receta, c.folio AS cita, CONVERT(varchar(16), dbo.fn_hora_local(r.fecha_emision), 120) AS emitida_local,
       DATEDIFF(day, r.fecha_emision, @ahora) AS dias_atras, r.nombre_paciente_congelado AS paciente, r.duracion_tratamiento AS duracion, r.estado
FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
WHERE r.id_doctor = @doc AND c.id_paciente IN (SELECT id_paciente FROM @rx)
ORDER BY r.fecha_emision;
GO
