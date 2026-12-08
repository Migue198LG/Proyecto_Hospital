/*
  040_expediente_perfil_medico.sql xd
  Lo que el medico ve del paciente y de si mismo, que la aplicacion mostraba como "todavia no disponible" xd
  - usp_expediente_doctor (UI-D03; D-24, D-46, D-61, D-122, D-142): el expediente de solo lectura del paciente de una cita del medico, abierto desde 24 horas xd
    antes de la cita pagada hasta que termina su consulta (cita en estado 2 con la ventana clinica abierta). Cuatro conjuntos: encabezado; alergias, xd
    padecimientos y mediciones con fuente y fecha; consultas atendidas anteriores, con el folio de la receta solo si la emitio este medico (D-142); y xd
    resultados de servicios (la version mas reciente). Nunca devuelve recetas de otros medicos ni una consulta en curso o incompleta xd
  - usp_perfil_doctor (D-121): los datos del medico de la sesion y su horario vigente y futuro, de solo lectura; el medico solo edita correo, telefono xd
    y contraseña con las rutas que ya existen xd
  Errores: 51281 (la cita no existe o no es de este medico), 51280 (el expediente no esta abierto para esa cita). Solo lectura: no escribe ninguna fila xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.usp_expediente_doctor
    @identificador_doctor varchar(20),
    @folio_cita varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @id_paciente int, @cuenta_paciente int,
            @ref datetime2(3) = SYSUTCDATETIME();
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    IF @folio_cita IS NULL THROW 51009, N'Falta el folio de la cita.', 1;
    SELECT @id_cita = c.id_cita, @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @id_paciente = c.id_paciente
    FROM dbo.cita AS c WHERE c.folio = @folio_cita AND c.id_doctor = @doctor;
    IF @id_cita IS NULL THROW 51281, N'La cita no existe para este médico.', 1;
    -- Ventana del expediente (D-24; D-122): cita pagada, desde 24 h antes del inicio y mientras la ventana clinica de 24 h siga abierta xd
    IF @estado <> 2 OR @ref < DATEADD(HOUR, -24, @inicio) OR dbo.fn_ventana_clinica_abierta(@inicio, @ref) = 0
        THROW 51280, N'El expediente se abre 24 horas antes de una cita pagada y se cierra cuando termina la consulta.', 1;
    SELECT @cuenta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;

    -- (1) encabezado xd
    SELECT p.id_paciente AS patientId,
           CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS fullName,
           p.fecha_nacimiento AS birthDate, dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) AS age,
           p.genero AS gender, em.tipo_sangre AS bloodType
    FROM dbo.paciente AS p
    LEFT JOIN dbo.expediente_medico AS em ON em.id_paciente = p.id_paciente
    WHERE p.id_paciente = @id_paciente;

    -- (2) alergias, padecimientos y mediciones con su fuente y fecha; los valores anteriores se conservan (D-46) y el mas reciente es el vigente (D-61) xd
    SELECT h.kind, h.description, h.source, h.recordedAt, h.active
    FROM (SELECT CAST('allergy' AS varchar(12)) AS kind, a.descripcion AS description,
                 CASE WHEN a.origen = 'clinician' THEN N'Registrado por el médico en consulta'
                      WHEN a.id_cuenta_reporta = @cuenta_paciente THEN N'Reportado por el paciente' ELSE N'Reportado por el tutor' END AS source,
                 a.fecha_registro AS recordedAt, CAST(a.activo AS bit) AS active
          FROM dbo.alergia_paciente AS a JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = a.id_expediente_medico
          WHERE em.id_paciente = @id_paciente
          UNION ALL
          SELECT 'condition', c.descripcion, N'Registrado por el médico en consulta', c.fecha_registro, CAST(c.activo AS bit)
          FROM dbo.padecimiento_paciente AS c JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = c.id_expediente_medico
          WHERE em.id_paciente = @id_paciente
          UNION ALL
          SELECT 'measurement', CONCAT(CASE WHEN r.estatura_cm IS NULL THEN N'' ELSE CONCAT(N'Estatura ', CONVERT(nvarchar(10), r.estatura_cm), N' cm') END,
                                       CASE WHEN r.estatura_cm IS NOT NULL AND r.peso_kg IS NOT NULL THEN N', ' ELSE N'' END,
                                       CASE WHEN r.peso_kg IS NULL THEN N'' ELSE CONCAT(N'Peso ', CONVERT(nvarchar(10), r.peso_kg), N' kg') END),
                 CASE WHEN r.id_cuenta_reporta = @cuenta_paciente THEN N'Reportado por el paciente' ELSE N'Reportado por el tutor' END,
                 r.fecha_reporte, CAST(1 AS bit)
          FROM dbo.registro_salud_autorreportado AS r WHERE r.id_paciente = @id_paciente
          UNION ALL
          -- Estatura y peso que midio un medico al cerrar una consulta: viven en la receta emitida, sin su contenido clinico xd
          SELECT 'measurement', CONCAT(CASE WHEN r.estatura_cm IS NULL THEN N'' ELSE CONCAT(N'Estatura ', CONVERT(nvarchar(10), r.estatura_cm), N' cm') END,
                                       CASE WHEN r.estatura_cm IS NOT NULL AND r.peso_kg IS NOT NULL THEN N', ' ELSE N'' END,
                                       CASE WHEN r.peso_kg IS NULL THEN N'' ELSE CONCAT(N'Peso ', CONVERT(nvarchar(10), r.peso_kg), N' kg') END),
                 N'Medido por el médico en consulta', r.fecha_emision, CAST(1 AS bit)
          FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
          WHERE c.id_paciente = @id_paciente AND r.estado = 'issued' AND (r.estatura_cm IS NOT NULL OR r.peso_kg IS NOT NULL)) AS h
    ORDER BY h.recordedAt DESC, h.kind;

    -- (3) consultas atendidas anteriores: especialidad, fecha, medico; la receta solo si la emitio este medico (D-142) xd
    SELECT c.folio AS appointmentFolio, c.fecha_inicio AS startAt, e.nombre AS specialty, dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
           CASE WHEN r.id_doctor = @doctor THEN r.folio END AS prescriptionFolio
    FROM dbo.cita AS c
    JOIN dbo.especialidad AS e ON e.id_especialidad = c.id_especialidad
    OUTER APPLY (SELECT TOP (1) x.folio, x.id_doctor FROM dbo.receta AS x WHERE x.id_cita = c.id_cita AND x.estado = 'issued' ORDER BY x.id_receta DESC) AS r
    WHERE c.id_paciente = @id_paciente AND c.id_estado_cita = 6 AND c.id_cita <> @id_cita
    ORDER BY c.fecha_inicio DESC, c.id_cita DESC;

    -- (4) resultados de servicios: la version mas reciente de cada servicio realizado, de la plantilla generica (D-122) xd
    SELECT ss.id_solicitud_servicio AS requestId, rs.folio AS reservationFolio, ss.nombre_servicio_congelado AS service,
           ss.nombre_laboratorio_congelado AS laboratory, ss.fecha_inicio_programado AS startAt, res.fecha_generacion AS generatedAt,
           res.numero_version AS version, res.resumen_resultado AS summary, CAST(res.es_simulado AS bit) AS isSimulated
    FROM dbo.reserva_servicio AS rs
    JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = rs.id_reserva_servicio
    CROSS APPLY (SELECT TOP (1) r.fecha_generacion, r.numero_version, r.resumen_resultado, r.es_simulado FROM dbo.resultado_servicio AS r
                 WHERE r.id_solicitud_servicio = ss.id_solicitud_servicio ORDER BY r.numero_version DESC, r.id_resultado_servicio DESC) AS res
    WHERE rs.id_paciente = @id_paciente
    ORDER BY ss.fecha_inicio_programado DESC, ss.id_solicitud_servicio DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_perfil_doctor
    @identificador_doctor varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;

    -- (1) datos del medico, de solo lectura salvo correo y telefono (D-121) xd
    SELECT cu.identificador_institucional AS identifier,
           CONCAT(em.nombre, N' ', em.apellido_paterno, CASE WHEN em.apellido_materno IS NULL THEN N'' ELSE N' ' + em.apellido_materno END) AS fullName,
           es.nombre AS specialty, d.cedula_profesional AS license, em.curp, em.numero_empleado AS employeeNumber, em.fecha_contratacion AS hiredOn,
           CAST(d.atiende_menores AS bit) AS seesMinors, em.correo_contacto AS email, em.telefono AS phone
    FROM dbo.doctor AS d
    JOIN dbo.empleado AS em ON em.id_empleado = d.id_doctor
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = em.id_cuenta_usuario
    JOIN dbo.especialidad AS es ON es.id_especialidad = d.id_especialidad
    WHERE d.id_doctor = @doctor;

    -- (2) horario vigente y futuro, por bloque, con su consultorio (D-73; D-132) xd
    SELECT h.weekday, h.weekdayName, h.shift, h.startTime, h.endTime, h.roomCode, h.validFrom, h.validTo, h.isCurrent
    FROM dbo.vw_horario_doctor AS h
    WHERE h.doctorId = @doctor AND (h.isCurrent = 1 OR h.isFuture = 1)
    ORDER BY h.isCurrent DESC, h.validFrom, h.weekday, h.startTime;
END;
GO

GRANT EXECUTE ON OBJECT::dbo.usp_expediente_doctor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_perfil_doctor TO rol_portal_paciente;
GO

PRINT N'040_expediente_perfil_medico: aplicada';
GO
