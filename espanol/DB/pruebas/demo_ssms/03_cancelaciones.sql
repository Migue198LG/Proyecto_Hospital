/*
  03_cancelaciones.sql xd
  Demostracion en SSMS de los 5 casos de cancelacion de la rubrica, cada uno con su antes, su EXEC y su despues xd
  PROVISIONAL. Trabaja sobre los escenarios B, A, I, C2 y F de preparar_escenarios_demo.sql (pacientes "Demo B", "Demo A", etc., de la ultima corrida);
  corre primero esa preparacion. Cada caso consume su escenario: para repetir el guion, vuelve a preparar xd
  Casos: 1) menos de 24 h, 0 %; 2) menos de 48 h y mas de 24 h, 50 %; 3) mas de 48 h, 100 % (D-75 y RN-07, politica 48 h y 24 h);
  4) falta de pago a las 8 h (Cancelada por falta de pago); 5) cancelacion del doctor aprobada por recepcion con 100 % (D-36, RN-08) xd
  La referencia de los casos 1 a 3 es la hora real, asi que corre el guion dentro de las 2 horas siguientes a la preparacion (B esta a unas 10 h, A a unas 30 h,
  I a unas 72 h del inicio); pasado ese tiempo, vuelve a preparar xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

DECLARE @ref datetime2(3) = SYSUTCDATETIME();
DECLARE @cta_rec int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
DECLARE @folio varchar(20), @id_cita int, @id_paciente int, @inicio datetime2(3), @limite datetime2(3), @id_solicitud int;

-- Validacion inicial: los 5 escenarios deben estar como los deja la preparacion; si no, avisa y termina antes de cualquier EXEC xd
DECLARE @malos nvarchar(200) = N'';
SELECT @malos += x.nombre + N'; '
FROM (VALUES (N'Demo B', 2), (N'Demo A', 2), (N'Demo I', 2), (N'Demo C2', 1), (N'Demo F', 2)) AS x(nombre, esperado)
WHERE ISNULL((SELECT TOP (1) c.id_estado_cita FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
              WHERE p.nombre = x.nombre AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC), 0) <> x.esperado;
IF @malos = N'' AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion AS s JOIN dbo.cita AS c ON c.id_cita = s.id_cita
                                WHERE s.estado = 'pending' AND c.id_paciente = (SELECT MAX(p.id_paciente) FROM dbo.paciente AS p WHERE p.nombre = N'Demo F' AND p.apellido_paterno = N'Escenario'))
    SET @malos = N'Demo F (sin solicitud pendiente); ';
IF @malos <> N''
BEGIN
    PRINT CONCAT(N'AVISO: estos escenarios no estan como los deja la preparacion: ', @malos, N'(ya se consumieron, el servidor de la aplicacion los barrio o falta preparar). Detén el servidor y vuelve a correr preparar_escenarios_demo.sql. xd');
    RETURN;
END;
IF SYSUTCDATETIME() <= (SELECT TOP (1) c.fecha_limite_pago FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.nombre = N'Demo C2' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC)
BEGIN
    PRINT N'AVISO: el plazo de pago de C2 aun no vence; espera a que venza y vuelve a correr el guion. xd';
    RETURN;
END;

-- ================================================================= xd
-- CASO 1: menos de 24 h antes del inicio, 0 % de reembolso (escenario B) xd
-- ================================================================= xd
SET @folio = NULL;
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente, @inicio = c.fecha_inicio
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo B' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC;
IF @folio IS NULL THROW 51009, N'No hay escenario B: corre antes preparar_escenarios_demo.sql.', 1;
IF (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @id_cita) <> 2
    PRINT N'AVISO: la cita del escenario B ya no esta pagada (otro guion la uso o el servidor la barrio): vuelve a preparar los escenarios. xd';
PRINT N'=== CASO 1 (menos de 24 h, 0 %) ANTES ===';
SELECT c.folio, ec.nombre AS estado, CONVERT(varchar(16), dbo.fn_hora_local(c.fecha_inicio), 120) AS inicio_local,
       CAST(DATEDIFF(minute, @ref, c.fecha_inicio) / 60.0 AS decimal(6,1)) AS horas_al_inicio,
       (SELECT pg.monto FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura WHERE lc.id_cita = c.id_cita) AS pagado
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = @ref, @conjunto = 1;
PRINT N'=== CASO 1 EXEC: cancela el paciente ===';
EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = NULL, @fecha_referencia = @ref;
PRINT N'=== CASO 1 DESPUES: Cancelada por el paciente, derecho 0 y ningun reembolso ===';
SELECT c.folio, ec.nombre AS estado, c.derecho_reembolso, (SELECT COUNT(*) FROM dbo.solicitud_reembolso AS r WHERE r.id_cita = c.id_cita) AS reembolsos
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;

-- ================================================================= xd
-- CASO 2: menos de 48 h y mas de 24 h, 50 % (escenario A) xd
-- ================================================================= xd
SET @folio = NULL;
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente, @inicio = c.fecha_inicio
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo A' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC;
IF @folio IS NULL THROW 51009, N'No hay escenario A: corre antes preparar_escenarios_demo.sql.', 1;
IF (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @id_cita) <> 2
    PRINT N'AVISO: la cita del escenario A ya no esta pagada (otro guion la uso o el servidor la barrio): vuelve a preparar los escenarios. xd';
PRINT N'=== CASO 2 (menos de 48 h y mas de 24 h, 50 %) ANTES ===';
SELECT c.folio, ec.nombre AS estado, CONVERT(varchar(16), dbo.fn_hora_local(c.fecha_inicio), 120) AS inicio_local,
       CAST(DATEDIFF(minute, @ref, c.fecha_inicio) / 60.0 AS decimal(6,1)) AS horas_al_inicio,
       (SELECT pg.monto FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura WHERE lc.id_cita = c.id_cita) AS pagado
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = @ref, @conjunto = 1;
PRINT N'=== CASO 2 EXEC: cancela el paciente ===';
EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = NULL, @fecha_referencia = @ref;
PRINT N'=== CASO 2 DESPUES: derecho del 50 % y un reembolso en proceso por ese monto ===';
SELECT c.folio, ec.nombre AS estado, c.derecho_reembolso FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
SELECT r.id_solicitud_reembolso, r.monto, r.origen, r.estado FROM dbo.solicitud_reembolso AS r WHERE r.id_cita = @id_cita;

-- ================================================================= xd
-- CASO 3: mas de 48 h, 100 % (escenario I) xd
-- ================================================================= xd
SET @folio = NULL;
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente, @inicio = c.fecha_inicio
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo I' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC;
IF @folio IS NULL THROW 51009, N'No hay escenario I: corre antes preparar_escenarios_demo.sql.', 1;
IF (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @id_cita) <> 2
    PRINT N'AVISO: la cita del escenario I ya no esta pagada (otro guion la uso o el servidor la barrio): vuelve a preparar los escenarios. xd';
PRINT N'=== CASO 3 (mas de 48 h, 100 %) ANTES ===';
SELECT c.folio, ec.nombre AS estado, CONVERT(varchar(16), dbo.fn_hora_local(c.fecha_inicio), 120) AS inicio_local,
       CAST(DATEDIFF(minute, @ref, c.fecha_inicio) / 60.0 AS decimal(6,1)) AS horas_al_inicio,
       (SELECT pg.monto FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura WHERE lc.id_cita = c.id_cita) AS pagado
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = @ref, @conjunto = 1;
PRINT N'=== CASO 3 EXEC: cancela el paciente ===';
EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = NULL, @fecha_referencia = @ref;
PRINT N'=== CASO 3 DESPUES: derecho del 100 % y un reembolso en proceso por el pago completo ===';
SELECT c.folio, ec.nombre AS estado, c.derecho_reembolso FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
SELECT r.id_solicitud_reembolso, r.monto, r.origen, r.estado FROM dbo.solicitud_reembolso AS r WHERE r.id_cita = @id_cita;

-- ================================================================= xd
-- CASO 4: falta de pago a las 8 h, Cancelada por falta de pago (escenario C2) xd
-- ================================================================= xd
SET @folio = NULL;
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente, @limite = c.fecha_limite_pago
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo C2' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC;
IF @folio IS NULL THROW 51009, N'No hay escenario C2: corre antes preparar_escenarios_demo.sql.', 1;
IF (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @id_cita) <> 1
    PRINT N'AVISO: la cita C2 ya fue barrida (el servidor de la aplicacion corre usp_ejecutar_barridos cada 60 s): detén el servidor y vuelve a preparar los escenarios. xd';
IF SYSUTCDATETIME() <= @limite
    PRINT CONCAT(N'AVISO: el plazo de pago vence a las ', CONVERT(varchar(19), dbo.fn_hora_local(@limite), 120), N' (hora local); el EXEC de este caso no cambiara nada hasta entonces. xd');
PRINT N'=== CASO 4 (falta de pago a las 8 h) ANTES: sin pagar, con el plazo cumpliendose ===';
SELECT c.folio, ec.nombre AS estado, CONVERT(varchar(19), dbo.fn_hora_local(c.fecha_creacion), 120) AS creada_local,
       CONVERT(varchar(19), dbo.fn_hora_local(c.fecha_limite_pago), 120) AS plazo_pago_local, lc.estado AS linea_captura
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita JOIN dbo.linea_captura AS lc ON lc.id_cita = c.id_cita WHERE c.id_cita = @id_cita;
PRINT N'=== CASO 4 EXEC: el vencimiento con la referencia un minuto despues del plazo ===';
DECLARE @pasado_plazo datetime2(3) = CASE WHEN DATEADD(minute, 1, @limite) > SYSUTCDATETIME() THEN SYSUTCDATETIME() ELSE DATEADD(minute, 1, @limite) END; -- nunca en el futuro xd
EXEC dbo.usp_vencer_citas @fecha_referencia = @pasado_plazo, @id_paciente = @id_paciente;
PRINT N'=== CASO 4 DESPUES: Cancelada por falta de pago, derecho 0 y bitacora 1 a 3 del sistema ===';
SELECT c.folio, ec.nombre AS estado, c.derecho_reembolso, lc.estado AS linea_captura
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita JOIN dbo.linea_captura AS lc ON lc.id_cita = c.id_cita WHERE c.id_cita = @id_cita;
SELECT b.id_estado_cita_anterior AS de, b.id_estado_cita_nuevo AS a, b.tipo_actor, b.motivo FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita = @id_cita ORDER BY b.id_bitacora_estado_cita;

-- ================================================================= xd
-- CASO 5: el doctor solicita cancelar y recepcion aprueba, 100 % (escenario F) xd
-- ================================================================= xd
SET @folio = NULL;
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo F' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC, c.id_cita DESC;
IF @folio IS NULL THROW 51009, N'No hay escenario F: corre antes preparar_escenarios_demo.sql.', 1;
SELECT @id_solicitud = s.id_solicitud_cancelacion FROM dbo.solicitud_cancelacion AS s WHERE s.id_cita = @id_cita AND s.estado = 'pending';
IF @id_solicitud IS NULL THROW 51009, N'La solicitud del escenario F ya no esta pendiente: vuelve a preparar los escenarios.', 1;
PRINT N'=== CASO 5 (cancelacion del doctor) ANTES: la cita sigue pagada y la solicitud esta pendiente ===';
SELECT c.folio, ec.nombre AS estado, s.id_solicitud_cancelacion AS solicitud, s.estado AS estado_solicitud, s.motivo
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita JOIN dbo.solicitud_cancelacion AS s ON s.id_cita = c.id_cita WHERE c.id_cita = @id_cita;
PRINT N'=== CASO 5 EXEC: recepcion (REC-00001) aprueba la solicitud ===';
EXEC dbo.usp_resolver_solicitud_cancelacion_con_referencia @id_solicitud = @id_solicitud, @decision = 'approve', @motivo = NULL, @id_cuenta_recepcion = @cta_rec, @fecha_referencia = @ref;
PRINT N'=== CASO 5 DESPUES: Cancelada por el doctor, derecho del 100 %, reembolso en proceso y bitacora con la recepcionista ===';
SELECT c.folio, ec.nombre AS estado, c.derecho_reembolso FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
SELECT r.id_solicitud_reembolso, r.monto, r.origen, r.estado FROM dbo.solicitud_reembolso AS r WHERE r.id_cita = @id_cita;
SELECT b.id_estado_cita_anterior AS de, b.id_estado_cita_nuevo AS a, b.tipo_actor, b.monto_reembolsado, b.motivo FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita = @id_cita ORDER BY b.id_bitacora_estado_cita;
GO
