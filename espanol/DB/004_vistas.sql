/*
  004_vistas.sql xd
  Vistas de la base Hospital: citas del paciente, pacientes de la demostracion, agenda del doctor, seguimiento de recepcion y revision del administrador xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER xd
  Estado efectivo: una cita en estado 1 con el plazo de pago vencido se muestra como estado 3 sin linea de captura ni plazo xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Esta vista la redefine 009_cancelaciones.sql con el estado efectivo de D-91 (igual vw_agenda_doctor y vw_seguimiento_recepcion) xd
-- Citas del paciente; los alias son los de PatientAppointment en app/shared/contract.ts xd
CREATE OR ALTER VIEW dbo.vw_citas_paciente
AS
SELECT c.id_paciente AS id_paciente,
       c.folio AS folio,
       esp.nombre AS specialty,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       N'Consultorio ' + co.codigo AS room,
       ec.nombre AS status,
       CASE WHEN ef.id_estado = 1 THEN lc.codigo_referencia END AS paymentReference,
       CASE WHEN ef.id_estado = 1 THEN c.fecha_limite_pago END AS paymentDeadline,
       c.precio AS price
FROM dbo.cita AS c
CROSS APPLY (SELECT CASE WHEN c.id_estado_cita = 1 AND c.fecha_limite_pago < CAST(SYSUTCDATETIME() AS datetime2(3)) THEN CAST(3 AS tinyint) ELSE c.id_estado_cita END AS id_estado) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
OUTER APPLY (SELECT TOP (1) l.codigo_referencia
             FROM dbo.linea_captura AS l
             WHERE l.id_cita = c.id_cita
             ORDER BY l.id_linea_captura DESC) AS lc;
GO

-- Pacientes que pueden agendar desde la app: con cuenta propia o menores de 18 con tutor activo que tiene cuenta xd
CREATE OR ALTER VIEW dbo.vw_pacientes_demo
AS
SELECT p.id_paciente AS id,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS name,
       CONVERT(char(10), p.fecha_nacimiento, 23) AS birthDate
FROM dbo.paciente AS p
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
-- Misma regla que usp_agendar_cita_con_referencia sin cuenta explícita: solo aparece quien tiene una cuenta para agendar, así ningún paciente del selector da 51009 xd
WHERE EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu
              WHERE cu.id_cuenta_usuario = p.id_cuenta_usuario AND (cu.activo = 1 OR p.activo = 0))
   OR (m.es_menor = 1
       AND EXISTS (SELECT 1
                   FROM dbo.paciente_tutor AS pt
                   JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                   JOIN dbo.cuenta_usuario AS ct ON ct.id_cuenta_usuario = t.id_cuenta_usuario
                   WHERE pt.id_paciente = p.id_paciente AND pt.activo = 1 AND (ct.activo = 1 OR p.activo = 0)));
-- Los pacientes inactivos siguen apareciendo a propósito, para mostrar el error 51007 en la demostración xd
GO

-- Agenda del doctor con la hora local del hospital y el estado efectivo xd
CREATE OR ALTER VIEW dbo.vw_agenda_doctor
AS
SELECT c.id_doctor AS id_doctor,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       esp.nombre AS especialidad,
       c.id_cita AS id_cita,
       c.folio AS folio,
       c.id_paciente AS id_paciente,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS fecha_local,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)) AS hora_inicio_local,
       CAST(dbo.fn_hora_local(c.fecha_fin) AS time(0)) AS hora_fin_local,
       co.codigo AS consultorio,
       ef.id_estado AS id_estado_cita,
       ec.nombre AS estado,
       c.precio AS precio
FROM dbo.cita AS c
CROSS APPLY (SELECT CASE WHEN c.id_estado_cita = 1 AND c.fecha_limite_pago < CAST(SYSUTCDATETIME() AS datetime2(3)) THEN CAST(3 AS tinyint) ELSE c.id_estado_cita END AS id_estado) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio;
GO

-- Seguimiento de recepcion (D-24, D-43): citas pagadas sin llegada a los 15 minutos y citas pagadas con llegada sin receta emitida xd
CREATE OR ALTER VIEW dbo.vw_seguimiento_recepcion
AS
SELECT x.tipo_seguimiento AS tipo_seguimiento,
       c.id_cita AS id_cita,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS consultorio,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS fecha_local,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)) AS hora_inicio_local,
       DATEDIFF(minute, c.fecha_inicio, SYSUTCDATETIME()) AS minutos_transcurridos
FROM dbo.cita AS c
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
CROSS APPLY (SELECT CASE
                 WHEN NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND DATEADD(minute, 15, c.fecha_inicio) < SYSUTCDATETIME()
                     THEN N'Sin llegada a 15 minutos'
                 WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND c.fecha_fin < SYSUTCDATETIME()
                      AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita AND r.estado = 'issued')
                     THEN N'Pagada sin desenlace'
             END AS tipo_seguimiento) AS x
WHERE c.id_estado_cita = 2
  AND x.tipo_seguimiento IS NOT NULL;
GO

-- Revision del administrador (D-47): anulaciones pendientes, incidencias abiertas y servicios personalizados repetidos xd
CREATE OR ALTER VIEW dbo.vw_revision_administrador
AS
SELECT N'Anulación de venta' AS tipo_revision,
       s.id_solicitud_anulacion_venta AS id_referencia,
       s.fecha_solicitud AS fecha,
       CAST(s.motivo AS nvarchar(500)) AS descripcion,
       1 AS ocurrencias,
       CAST(s.estado AS nvarchar(20)) AS estado
FROM dbo.solicitud_anulacion_venta AS s
WHERE s.estado = 'pending'
UNION ALL
SELECT N'Incidencia de venta',
       i.id_incidencia_venta,
       i.fecha_reporte,
       i.descripcion,
       1,
       CAST(i.estado_revision AS nvarchar(20))
FROM dbo.incidencia_venta AS i
WHERE i.estado_revision = 'open'
UNION ALL
SELECT N'Servicio personalizado repetido',
       MIN(ss.id_solicitud_servicio),
       MAX(ss.fecha_creacion),
       CAST(LOWER(LTRIM(RTRIM(ss.descripcion_personalizada))) AS nvarchar(500)),
       COUNT(*),
       CAST(N'repetido' AS nvarchar(20))
FROM dbo.solicitud_servicio AS ss
JOIN dbo.servicio AS sv ON sv.id_servicio = ss.id_servicio
WHERE sv.es_personalizado = 1
  AND ss.descripcion_personalizada IS NOT NULL
  AND LTRIM(RTRIM(ss.descripcion_personalizada)) <> N''  -- ignora descripciones vacías o en blanco xd
GROUP BY LOWER(LTRIM(RTRIM(ss.descripcion_personalizada)))
HAVING COUNT(*) >= 2;
GO

-- Ajuste de lienzo ADM-25: bitacora de estados de cita con politica, banda aplicada y actor en espanol xd
CREATE OR ALTER VIEW dbo.vw_bitacora_estado_cita
AS
SELECT b.id_bitacora_estado_cita AS id_bitacora_estado_cita,
       b.folio_cita AS folio_cita,
       b.fecha_registro AS fecha_registro,
       CAST(dbo.fn_hora_local(b.fecha_registro) AS datetime2(0)) AS fecha_local,
       ISNULL(ea.nombre, N'Sin estatus (cita nueva)') AS estado_anterior,
       en.nombre AS estado_nuevo,
       pc.nombre AS politica,
       CASE b.id_estado_cita_nuevo
            WHEN 4 THEN CASE WHEN pr.porcentaje IS NULL THEN CAST(NULL AS nvarchar(40))
                             ELSE CASE WHEN pr.porcentaje = FLOOR(pr.porcentaje)
                                       THEN CAST(CAST(pr.porcentaje AS int) AS nvarchar(10))
                                       ELSE CAST(pr.porcentaje AS nvarchar(10)) END + N' %' END
            WHEN 5 THEN N'100 % (cancelación del doctor)'
            WHEN 7 THEN N'Sin reembolso (no acudió)'
            WHEN 3 THEN N'Sin pago'
       END AS banda_aplicada,
       b.monto_reembolsado AS monto_reembolsado,
       CASE b.tipo_actor
            WHEN 'system' THEN CASE WHEN b.id_estado_cita_nuevo = 2 THEN N'Verificación del pago en línea' ELSE N'Proceso automático' END
            WHEN 'patient' THEN N'Paciente'
            WHEN 'doctor' THEN N'Médico'
            WHEN 'receptionist' THEN N'Recepción'
       END AS actor,
       b.motivo AS motivo
FROM dbo.bitacora_estado_cita AS b
JOIN dbo.estado_cita AS en ON en.id_estado_cita = b.id_estado_cita_nuevo
LEFT JOIN dbo.estado_cita AS ea ON ea.id_estado_cita = b.id_estado_cita_anterior
JOIN dbo.politica_cancelacion AS pc ON pc.id_politica_cancelacion = b.id_politica_cancelacion
CROSS APPLY (SELECT dbo.fn_porcentaje_reembolso(b.fecha_registro, b.fecha_inicio_cita, b.id_politica_cancelacion) AS porcentaje) AS pr;
GO
