/*
  02_sp_marcar_inasistencias.sql xd
  Demostracion en SSMS de usp_marcar_inasistencias (inasistencia automatica, D-91): antes, EXEC con @fecha_referencia y despues xd
  PROVISIONAL. Trabaja sobre el escenario E de preparar_escenarios_demo.sql (paciente "Demo E": cita pagada que ya empezo, sin llegada ni receta);
  corre primero esa preparacion. Si el servidor de la aplicacion esta corriendo, su barrido de cada minuto puede haber marcado ya la cita: el guion lo avisa xd
  Regla de 009: pasa a No acudio (7) la cita pagada (2) con inicio + 15 minutos < referencia, sin llegada y sin receta; no crea reembolso (D-43) xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

DECLARE @folio varchar(20), @id_cita int, @id_paciente int, @inicio datetime2(3), @estado tinyint;
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente, @inicio = c.fecha_inicio, @estado = c.id_estado_cita
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo E' AND p.apellido_paterno = N'Escenario'
ORDER BY p.id_paciente DESC, c.id_cita DESC;
-- Si el escenario no esta como se espera, el guion avisa y termina antes de su primer EXEC (no aborta con un error) xd
IF @folio IS NULL
BEGIN
    PRINT N'AVISO: no hay escenario E: corre antes preparar_escenarios_demo.sql (con el servidor de la aplicacion detenido). xd';
    RETURN;
END;
IF @estado <> 2
BEGIN
    PRINT N'AVISO: la cita E ya no esta pagada pendiente (la marco el barrido del servidor, que corre usp_ejecutar_barridos cada 60 s, o una corrida anterior de este guion): detén el servidor y vuelve a preparar los escenarios. xd';
    RETURN;
END;
-- Una referencia fija nunca queda en el futuro: la cita solo se marca cuando ya pasaron mas de 15 minutos del inicio xd
IF SYSUTCDATETIME() <= DATEADD(minute, 15, @inicio)
BEGIN
    PRINT CONCAT(N'AVISO: aun no pasan 15 minutos del inicio; espera despues de las ', CONVERT(varchar(19), dbo.fn_hora_local(DATEADD(minute, 15, @inicio)), 120), N' (hora local) y vuelve a correr el guion. xd');
    RETURN;
END;

DECLARE @ref_justo datetime2(3) = DATEADD(minute, 15, @inicio), @ref_pasada datetime2(3) = CASE WHEN DATEADD(minute, 16, @inicio) > SYSUTCDATETIME() THEN SYSUTCDATETIME() ELSE DATEADD(minute, 16, @inicio) END, @marcadas int;

PRINT N'=== ANTES: cita pagada (Pagada pendiente por atender), sin llegada y sin receta ===';
SELECT c.folio, ec.nombre AS estado, CONVERT(varchar(19), dbo.fn_hora_local(c.fecha_inicio), 120) AS inicio_local,
       (SELECT COUNT(*) FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita) AS llegadas,
       (SELECT COUNT(*) FROM dbo.receta AS r WHERE r.id_cita = c.id_cita) AS recetas,
       (SELECT COUNT(*) FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita = c.id_cita) AS filas_bitacora
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;

PRINT N'=== PASO 1: referencia = inicio + 15 minutos exactos: todavia se puede registrar la llegada, no se marca nada ===';
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref_justo, @id_paciente = @id_paciente, @marcadas = @marcadas OUTPUT;
SELECT N'inicio + 15 min' AS referencia, @marcadas AS marcadas, (SELECT ec.nombre FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita) AS estado;

PRINT N'=== PASO 2: referencia = inicio + 16 minutos (o ahora, si eso es futuro): la cita pasa a No acudio ===';
-- La referencia fija hace la demostracion repetible; sin @fecha_referencia el procedimiento usa la hora real xd
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref_pasada, @id_paciente = @id_paciente, @marcadas = @marcadas OUTPUT;
SELECT N'inicio + 16 min' AS referencia, @marcadas AS marcadas;

PRINT N'=== DESPUES: No acudio, sin reembolso, con una fila de bitacora 2 a 7 y el desenlace no_show en el historial de consultas ===';
SELECT c.folio, ec.nombre AS estado, c.derecho_reembolso,
       (SELECT COUNT(*) FROM dbo.solicitud_reembolso AS r WHERE r.id_cita = c.id_cita) AS reembolsos
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
SELECT CONVERT(varchar(19), dbo.fn_hora_local(b.fecha_registro), 120) AS registro_local, ea.nombre AS estado_anterior, en.nombre AS estado_nuevo, b.tipo_actor, b.motivo
FROM dbo.bitacora_estado_cita AS b
LEFT JOIN dbo.estado_cita AS ea ON ea.id_estado_cita = b.id_estado_cita_anterior
JOIN dbo.estado_cita AS en ON en.id_estado_cita = b.id_estado_cita_nuevo
WHERE b.id_cita = @id_cita ORDER BY b.id_bitacora_estado_cita;
SELECT h.folio_cita, h.desenlace_consulta, h.tipo_actor, CONVERT(varchar(19), dbo.fn_hora_local(h.fecha_registro), 120) AS registro_local
FROM dbo.bitacora_historial_consulta AS h WHERE h.id_cita = @id_cita;
GO
