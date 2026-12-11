/*
  043_rejilla_consultas_consecutivas.sql xd
  Las consultas de un bloque de horario van seguidas, sin traslaparse (D-127, D-32): en un bloque de 07:00 a 14:00 los inicios son 07:00, 09:00 y 11:00; en uno de xd
  14:00 a 21:00, 14:00, 16:00 y 18:00. Antes el inicio podia caer en cualquier punto de la rejilla de 30 minutos (09:30, 10:00, 10:30...), asi que el paciente veia xd
  horarios encimados del mismo medico. La regla vive en dbo.fn_bloque_para_inicio, que comparten los horarios libres (fn_horarios_doctor y lo que la usa: xd
  usp_horarios_doctor, fn_horarios_especialidad, fn_proxima_fecha_doctor, fn_horarios_por_dia) y la validacion de todo agendado de consulta (usp_agendar_cita y xd
  sus variantes de 005, la cita gratuita de reposicion de 029); por eso aplica igual en la pagina publica, en el portal del paciente, en recepcion y al reponer xd
  Redefine dbo.fn_bloque_para_inicio (copia de 037 con una condicion mas: los minutos desde el inicio del bloque son multiplo de 120). Conserva firma, xd
  SCHEMABINDING y columnas. Las citas ya guardadas no cambian. Se puede volver a correr. No cambia tablas, columnas ni permisos xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Bloque, consultorio y turno que permiten una cita de 120 minutos con ese inicio; compartida por la agenda y los horarios xd
-- Redefinida por 043 (D-127): el inicio cae en el inicio del bloque o 2, 4, 6... horas despues, para que las consultas de un bloque no se traslapen xd
-- No revisa los estados activos xd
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
       -- Consultas seguidas desde el inicio del bloque (D-127): solo inicios a 0, 120, 240... minutos de su hora de inicio xd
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

PRINT N'043_rejilla_consultas_consecutivas: aplicada';
GO
