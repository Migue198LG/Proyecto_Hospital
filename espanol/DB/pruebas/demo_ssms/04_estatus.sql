/*
  04_estatus.sql xd
  Demostracion en SSMS de los cambios de estatus de una cita, con su antes y su despues: de 1 (Agendada pendiente de pago) a 2 (Pagada)
  y de 2 (Pagada) a 7 (No acudio) xd
  PROVISIONAL. Trabaja sobre los escenarios D y E2 de preparar_escenarios_demo.sql (pacientes "Demo D" y "Demo E2" de la ultima corrida); corre primero esa preparacion.
  Cada parte consume su escenario: para repetir el guion, vuelve a preparar xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

DECLARE @folio varchar(20), @id_cita int, @id_paciente int, @id_cuenta int, @inicio datetime2(3), @marcadas int;

-- Validacion inicial: D debe estar pendiente de pago y E2 pagada con mas de 15 minutos desde su inicio; si no, avisa y termina antes de cualquier EXEC xd
DECLARE @estado_d tinyint = (SELECT TOP (1) c.id_estado_cita FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.nombre = N'Demo D' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC);
DECLARE @estado_e2 tinyint, @inicio_e2 datetime2(3);
SELECT TOP (1) @estado_e2 = c.id_estado_cita, @inicio_e2 = c.fecha_inicio FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo E2' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC;
IF @estado_d IS NULL OR @estado_e2 IS NULL
BEGIN
    PRINT N'AVISO: faltan los escenarios D y E2: corre antes preparar_escenarios_demo.sql (con el servidor de la aplicacion detenido). xd';
    RETURN;
END;
IF @estado_d <> 1 OR @estado_e2 <> 2
BEGIN
    PRINT N'AVISO: D ya no esta pendiente de pago o E2 ya no esta pagada (ya corriste este guion o el servidor, que corre usp_ejecutar_barridos cada 60 s, la barrio): detén el servidor y vuelve a preparar los escenarios. xd';
    RETURN;
END;
-- Una referencia fija nunca queda en el futuro: E2 solo se marca cuando ya pasaron mas de 15 minutos del inicio xd
IF SYSUTCDATETIME() <= DATEADD(minute, 15, @inicio_e2)
BEGIN
    PRINT CONCAT(N'AVISO: aun no pasan 15 minutos del inicio de E2; vuelve a correr el guion despues de las ', CONVERT(varchar(19), dbo.fn_hora_local(DATEADD(minute, 15, @inicio_e2)), 120), N' (hora local). xd');
    RETURN;
END;

-- ================================================================= xd
-- PARTE 1: de 1 a 2, pago de la cita en linea (simulado, D-38), escenario D xd
-- ================================================================= xd
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente, @id_cuenta = p.id_cuenta_usuario
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo D' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC;
IF @folio IS NULL THROW 51009, N'No hay escenario D: corre antes preparar_escenarios_demo.sql.', 1;
PRINT N'=== PARTE 1 ANTES: Agendada pendiente de pago, linea de captura emitida, sin pago ===';
SELECT c.folio, ec.nombre AS estado, lc.codigo_referencia AS linea_de_captura, lc.estado AS estado_linea, lc.monto,
       (SELECT COUNT(*) FROM dbo.pago_en_linea AS pg WHERE pg.id_linea_captura = lc.id_linea_captura) AS pagos
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita JOIN dbo.linea_captura AS lc ON lc.id_cita = c.id_cita WHERE c.id_cita = @id_cita;
PRINT N'=== PARTE 1 EXEC: el paciente paga (simulador; sin @fecha_referencia usa la hora real) ===';
DECLARE @clave uniqueidentifier = NEWID();
EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta,
     @clave_idempotencia = @clave, @resultado_simulado = 'approved', @fecha_referencia = NULL;
PRINT N'=== PARTE 1 DESPUES: Pagada pendiente por atender, linea paid, un pago y una fila de bitacora 1 a 2 del sistema ===';
SELECT c.folio, ec.nombre AS estado, lc.estado AS estado_linea,
       (SELECT COUNT(*) FROM dbo.pago_en_linea AS pg WHERE pg.id_linea_captura = lc.id_linea_captura) AS pagos
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita JOIN dbo.linea_captura AS lc ON lc.id_cita = c.id_cita WHERE c.id_cita = @id_cita;
SELECT b.id_estado_cita_anterior AS de, b.id_estado_cita_nuevo AS a, b.tipo_actor, b.motivo FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita = @id_cita ORDER BY b.id_bitacora_estado_cita;

-- ================================================================= xd
-- PARTE 2: de 2 a 7, inasistencia automatica (D-91), escenario E2 xd
-- ================================================================= xd
SET @folio = NULL;
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente, @inicio = c.fecha_inicio
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo E2' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC;
IF @folio IS NULL THROW 51009, N'No hay escenario E2: corre antes preparar_escenarios_demo.sql.', 1;
PRINT N'=== PARTE 2 ANTES: Pagada pendiente por atender, ya empezada, sin llegada ===';
SELECT c.folio, ec.nombre AS estado, CONVERT(varchar(19), dbo.fn_hora_local(c.fecha_inicio), 120) AS inicio_local,
       (SELECT COUNT(*) FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita) AS llegadas
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
PRINT N'=== PARTE 2 EXEC: el barrido con la referencia 16 minutos despues del inicio ===';
DECLARE @ref datetime2(3) = CASE WHEN DATEADD(minute, 16, @inicio) > SYSUTCDATETIME() THEN SYSUTCDATETIME() ELSE DATEADD(minute, 16, @inicio) END; -- nunca en el futuro xd
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref, @id_paciente = @id_paciente, @marcadas = @marcadas OUTPUT;
SELECT @marcadas AS citas_marcadas;
PRINT N'=== PARTE 2 DESPUES: No acudio, sin reembolso, y una fila de bitacora 2 a 7 del sistema ===';
SELECT c.folio, ec.nombre AS estado, (SELECT COUNT(*) FROM dbo.solicitud_reembolso AS r WHERE r.id_cita = c.id_cita) AS reembolsos
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
SELECT b.id_estado_cita_anterior AS de, b.id_estado_cita_nuevo AS a, b.tipo_actor, b.motivo FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita = @id_cita ORDER BY b.id_bitacora_estado_cita;
GO
