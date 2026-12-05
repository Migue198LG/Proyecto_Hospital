/*
  017_listas_llegadas.sql xd
  Listas del dia de M4-C (SPEC-005, SPEC-011): el registro de llegadas de recepcion (REC-41, REC-12) y las consultas del dia del medico (MED-22, D-57) xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER y los permisos se repiten sin efecto xd
  Depende de 003 (fn_hora_local, fn_edad_paciente, fn_nombre_doctor), 008 (llegada) y 009 (fn_estado_efectivo_cita); no cambia ningun objeto existente xd
  Errores: el bloque 51050 a 51059 es de este archivo, pero esta migracion no necesita ninguno; las rutas validan la fecha con 51009 (VALIDATION_ERROR) xd
  Las funciones reciben la referencia de tiempo para probarlas con fechas fijas y no se conceden a la aplicacion; las vistas las llaman con el reloj y se conceden xd
  Sin columnas clinicas en ninguna de las dos listas (RN-14, SPEC-005/CA-13): la lista de recepcion no lee receta, resultados ni diagnostico; la del medico
  solo lee el estado de la receta para decir "Por cerrar", nunca su contenido xd
  Los servicios (solicitud_servicio) se agregan como una segunda rama UNION ALL de fn_registro_llegadas cuando exista M6; las columnas de servicio
  (service, technician) y la columna kind ya existen aqui, vacias o con 'consultation', para que la API no cambie xd
  Lecturas provisionales: ninguna nueva; el estado efectivo usa fn_estado_efectivo_cita, que ya deriva la inasistencia (D-91) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Registro de llegadas de recepcion (REC-41, REC-12): consultas de todos los periodos; la ruta filtra por localDate xd
-- ============================================================ xd
-- statusCode es el id del estado efectivo como texto (varchar(18)) para poder unir despues las claves de texto de los servicios xd
-- windowState: arrived (hay llegada); before, open o closed solo para el estado efectivo 2 (pagada) segun la ventana de 15 minutos (D-43); not_applicable en los demas xd
-- channel (REC-12): online si la agenda la hizo una cuenta de paciente, reception si la hizo recepcion, nulo en otro caso xd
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
             ORDER BY pt.id_paciente_tutor) AS g;
GO

CREATE OR ALTER VIEW dbo.vw_registro_llegadas
AS
SELECT kind, itemId, folio, patient, isMinor, guardianId, guardianName, doctor, [service], place, technician, startAt, endAt, localDate, shift,
       statusCode, [status], paid, isFree, channel, arrivedAt, windowState
FROM dbo.fn_registro_llegadas(CAST(SYSUTCDATETIME() AS datetime2(3)));
GO

-- ============================================================ xd
-- Consultas del dia del medico (MED-22, UI-D01, UI-D02, D-57): se filtra por identificador_doctor, como vw_solicitudes_cancelacion_doctor xd
-- consultationState: not_started (sin receta), in_progress, to_close ("Por cerrar": terminada la hora y dentro de las 24 horas), window_expired
-- (pasadas las 24 horas, lo resolvera el barrido del estado 8, bloqueado), closed (receta emitida), incomplete; not_applicable para una cita
-- cancelada, vencida o sin acudir que no tiene receta. No expone el contenido de la receta ni si se puede iniciar (MED-21 es de M5) xd
-- ============================================================ xd
CREATE OR ALTER FUNCTION dbo.fn_consultas_doctor (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.id_cita AS appointmentId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS localDate,
       co.codigo AS room,
       CAST(ef.id_estado AS varchar(18)) AS statusCode,
       ec.nombre AS [status],
       CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree,
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN rc.estado IS NULL AND ef.id_estado IN (3, 4, 5, 7) THEN 'not_applicable'
                 WHEN ef.id_estado = 8 AND rc.estado IS NULL THEN 'incomplete' -- atencion incompleta ya cerrada sin fila de receta (007) xd
                 WHEN rc.estado IS NULL THEN 'not_started'
                 WHEN rc.estado = 'issued' THEN 'closed'
                 WHEN rc.estado = 'incomplete' THEN 'incomplete'
                 WHEN @ref < c.fecha_fin THEN 'in_progress'
                 WHEN @ref < DATEADD(hour, 24, c.fecha_inicio) THEN 'to_close'
                 ELSE 'window_expired' END AS varchar(14)) AS consultationState,
       cd.identificador_institucional AS identificador_doctor
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
JOIN dbo.empleado AS ed ON ed.id_empleado = c.id_doctor
JOIN dbo.cuenta_usuario AS cd ON cd.id_cuenta_usuario = ed.id_cuenta_usuario
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
LEFT JOIN dbo.receta AS rc ON rc.id_cita = c.id_cita;
GO

CREATE OR ALTER VIEW dbo.vw_consultas_doctor
AS
SELECT appointmentId, folio, patient, isMinor, startAt, endAt, localDate, room, statusCode, [status], isFree, arrivedAt, consultationState, identificador_doctor
FROM dbo.fn_consultas_doctor(CAST(SYSUTCDATETIME() AS datetime2(3)));
GO

-- ============================================================ xd
-- Lecturas de la rubrica final (solo SQL Server; ninguna se concede a la aplicacion porque no hay ruta que las use con la sesion) xd
-- ============================================================ xd
-- "Mostrar solo las citas del Medico": recibe el nombre completo (nombre y apellidos, sin distinguir mayusculas ni acentos) y devuelve las citas atendidas
-- (estado 6, "Completada" de la rubrica) y las pendientes por atender (estado efectivo 2, pagadas). Si dos medicos tienen el mismo nombre completo,
-- devuelve las citas de ambos con su identificador institucional (decision documentada: no lanza error). Sin columnas clinicas xd
CREATE OR ALTER PROCEDURE dbo.usp_citas_por_nombre_medico
    @nombre_completo nvarchar(200)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nombre nvarchar(200) = LTRIM(RTRIM(@nombre_completo));
    IF @nombre IS NULL OR @nombre = N'' THROW 51009, N'Escriba el nombre completo del médico.', 1;
    DECLARE @ref datetime2(3) = CAST(SYSUTCDATETIME() AS datetime2(3));
    SELECT c.folio AS folio,
           dbo.fn_hora_local(c.fecha_inicio) AS fecha_hora_local,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
           esp.nombre AS especialidad,
           co.codigo AS consultorio,
           CASE WHEN ef.id_estado = 6 THEN N'Completada' ELSE ec.nombre END AS estado,
           cd.identificador_institucional AS identificador_doctor,
           e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS medico
    FROM dbo.empleado AS e
    JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    JOIN dbo.cuenta_usuario AS cd ON cd.id_cuenta_usuario = e.id_cuenta_usuario
    JOIN dbo.cita AS c ON c.id_doctor = d.id_doctor
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
    WHERE ef.id_estado IN (2, 6)
      AND (e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'')) = @nombre COLLATE Latin1_General_CI_AI
    ORDER BY c.fecha_inicio, c.folio;
END;
GO

-- "Visualizar su historial de citas por parte del paciente": recibe id_paciente o el nombre completo (uno solo de los dos); devuelve todas sus citas con
-- el nombre del estado. Con un nombre repetido devuelve las de todos los pacientes con ese nombre, con su id_paciente. Sin columnas clinicas.
-- Para la sesion del paciente existe usp_listar_citas_paciente (013), que no se duplica xd
CREATE OR ALTER PROCEDURE dbo.usp_historial_citas_paciente
    @id_paciente int = NULL,
    @nombre_completo nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nombre nvarchar(200) = NULLIF(LTRIM(RTRIM(@nombre_completo)), N'');
    IF (@id_paciente IS NULL AND @nombre IS NULL) OR (@id_paciente IS NOT NULL AND @nombre IS NOT NULL)
        THROW 51009, N'Indique el identificador del paciente o su nombre completo, solo uno de los dos.', 1;
    DECLARE @ref datetime2(3) = CAST(SYSUTCDATETIME() AS datetime2(3));
    SELECT p.id_paciente AS id_paciente,
           c.folio AS folio,
           ec.nombre AS estado,
           dbo.fn_hora_local(c.fecha_inicio) AS fecha_hora_local,
           dbo.fn_nombre_doctor(c.id_doctor) AS medico,
           esp.nombre AS especialidad
    FROM dbo.paciente AS p
    JOIN dbo.cita AS c ON c.id_paciente = p.id_paciente
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    WHERE (@id_paciente IS NOT NULL AND p.id_paciente = @id_paciente)
       OR (@nombre IS NOT NULL AND (p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'')) = @nombre COLLATE Latin1_General_CI_AI)
    ORDER BY c.fecha_inicio, c.folio;
END;
GO

-- ============================================================ xd
-- Permisos de la aplicacion (al final, porque 006 corre antes). Solo las vistas; las funciones con referencia de tiempo no se conceden xd
-- ============================================================ xd
GRANT SELECT ON OBJECT::dbo.vw_registro_llegadas TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_consultas_doctor TO rol_portal_paciente;
GO
