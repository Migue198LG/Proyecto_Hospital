-- Consultas de solo lectura para revisar la base Hospital en SSMS durante la demostración. xd
-- No modifican datos. No forman parte de hospital_completo.sql. xd
-- Selecciona una consulta y presiona F5 para correr solo esa. xd
USE Hospital;
GO

/* ===================== 1. Tablas principales ===================== */

-- Todas las citas xd
SELECT * FROM dbo.cita ORDER BY id_cita DESC;

-- Pacientes xd
SELECT * FROM dbo.paciente ORDER BY id_paciente;

-- Médicos: datos del empleado y su especialidad xd
SELECT d.id_doctor, e.nombre, e.apellido_paterno, e.apellido_materno,
       es.nombre AS especialidad, d.cedula_profesional, d.atiende_menores, d.activo
FROM dbo.doctor d
JOIN dbo.empleado e ON e.id_empleado = d.id_doctor
JOIN dbo.especialidad es ON es.id_especialidad = d.id_especialidad
ORDER BY es.nombre, e.apellido_paterno;

-- Especialidades y precio de la consulta xd
SELECT * FROM dbo.especialidad ORDER BY nombre;

-- Catálogo de estados de cita xd
SELECT * FROM dbo.estado_cita ORDER BY id_estado_cita;

-- Consultorios y turnos xd
SELECT * FROM dbo.consultorio ORDER BY codigo;
SELECT * FROM dbo.turno;

-- Líneas de captura (referencias de pago) xd
SELECT * FROM dbo.linea_captura ORDER BY id_linea_captura DESC;

-- Pagos en línea (simulados) xd
SELECT * FROM dbo.pago_en_linea ORDER BY id_pago_en_linea DESC;

-- Llegadas registradas por recepción xd
SELECT * FROM dbo.llegada ORDER BY id_llegada DESC;

-- Bitácora de cambios de estado de las citas (solo inserción) xd
SELECT * FROM dbo.bitacora_estado_cita ORDER BY id_bitacora_estado_cita DESC;

/* ===================== 2. Citas legibles con JOIN ===================== */

-- Cada cita con nombres en lugar de ids; las horas se guardan en UTC y aquí se muestran en hora de México xd
SELECT c.folio,
       p.nombre + ' ' + p.apellido_paterno AS paciente,
       e.nombre + ' ' + e.apellido_paterno AS medico,
       es.nombre AS especialidad,
       co.codigo AS consultorio,
       ec.nombre AS estado,
       CAST(SWITCHOFFSET(CAST(c.fecha_inicio AS datetimeoffset), '-06:00') AS datetime2(0)) AS inicio_hora_mexico,
       c.precio,
       lc.codigo_referencia AS linea_captura
FROM dbo.cita c
JOIN dbo.paciente p      ON p.id_paciente = c.id_paciente
JOIN dbo.empleado e      ON e.id_empleado = c.id_doctor
JOIN dbo.especialidad es ON es.id_especialidad = c.id_especialidad
JOIN dbo.consultorio co  ON co.id_consultorio = c.id_consultorio
JOIN dbo.estado_cita ec  ON ec.id_estado_cita = c.id_estado_cita
LEFT JOIN dbo.linea_captura lc ON lc.id_cita = c.id_cita
ORDER BY c.id_cita DESC;

-- Las 3 filas que crea usp_agendar_cita para la cita más reciente xd
DECLARE @ultima int = (SELECT MAX(id_cita) FROM dbo.cita);
SELECT * FROM dbo.cita WHERE id_cita = @ultima;
SELECT * FROM dbo.linea_captura WHERE id_cita = @ultima;
SELECT * FROM dbo.bitacora_estado_cita WHERE id_cita = @ultima;
GO

/* ===================== 3. Vistas que usa la app ===================== */

SELECT * FROM dbo.vw_pacientes_demo;           -- Inicio xd
SELECT * FROM dbo.vw_citas_paciente ORDER BY folio DESC;  -- Mis citas xd
SELECT * FROM dbo.vw_agenda_doctor;            -- Médico xd
SELECT * FROM dbo.vw_seguimiento_recepcion;    -- Recepción xd
SELECT * FROM dbo.vw_admin_bitacora_estado_cita;  -- Administración xd
SELECT * FROM dbo.vw_bitacora_estado_cita;     -- Bitácora legible xd

/* ===================== 4. Procedimientos de consulta ===================== */

EXEC dbo.usp_listar_especialidades;
EXEC dbo.usp_listar_doctores @id_especialidad = 1, @id_paciente = 12;      -- Cardiología para Lucía xd
EXEC dbo.usp_horarios_doctor @id_doctor = 8, @fecha = '2026-12-09';        -- Horarios libres xd
GO

/* ===================== 5. Resúmenes ===================== */

-- Citas por estado xd
SELECT ec.nombre AS estado, COUNT(*) AS citas
FROM dbo.cita c JOIN dbo.estado_cita ec ON ec.id_estado_cita = c.id_estado_cita
GROUP BY ec.nombre ORDER BY citas DESC;

-- Citas por especialidad xd
SELECT es.nombre AS especialidad, COUNT(*) AS citas
FROM dbo.cita c JOIN dbo.especialidad es ON es.id_especialidad = c.id_especialidad
GROUP BY es.nombre ORDER BY citas DESC;

-- Filas de cada tabla xd
SELECT t.name AS tabla, SUM(p.rows) AS filas
FROM sys.tables t
JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name ORDER BY t.name;

-- Objetos de la base: tablas, vistas, procedimientos, funciones y triggers xd
SELECT type_desc, name FROM sys.objects
WHERE is_ms_shipped = 0 AND type IN ('U', 'V', 'P', 'FN', 'IF', 'TF', 'TR')
ORDER BY type_desc, name;

-- Permisos de app_hospital: solo EXECUTE y SELECT (D-51) xd
SELECT pr.name AS principal, pe.permission_name, pe.state_desc,
       OBJECT_NAME(pe.major_id) AS objeto
FROM sys.database_permissions pe
JOIN sys.database_principals pr ON pr.principal_id = pe.grantee_principal_id
WHERE pr.name IN ('app_hospital', 'rol_portal_paciente')
ORDER BY objeto;
GO
