/*
  01_sp_vencer_citas.sql xd
  Demostracion en SSMS de usp_vencer_citas (plazo de pago de 8 horas, D-24 y D-89): antes, EXEC con @fecha_referencia y despues xd
  PROVISIONAL. Trabaja sobre el escenario C de preparar_escenarios_demo.sql (paciente "Demo C", cita sin pagar creada hace 7 h 50 min, de la ultima corrida);
  corre primero esa preparacion. Se puede correr una vez por preparacion: despues de vencer la cita ya no hay nada que vencer xd
  Elige la base Hospital en SSMS antes de ejecutar (o deja el USE de abajo) xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

DECLARE @folio varchar(20), @id_cita int, @id_paciente int, @inicio datetime2(3), @limite datetime2(3);
SELECT TOP (1) @folio = c.folio, @id_cita = c.id_cita, @id_paciente = c.id_paciente, @inicio = c.fecha_inicio, @limite = c.fecha_limite_pago
FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.nombre = N'Demo C' AND p.apellido_paterno = N'Escenario'
ORDER BY p.id_paciente DESC, c.id_cita DESC;
-- Si el escenario no esta como se espera, el guion avisa y termina antes de su primer EXEC (no aborta con un error) xd
IF @folio IS NULL
BEGIN
    PRINT N'AVISO: no hay escenario C: corre antes preparar_escenarios_demo.sql (con el servidor de la aplicacion detenido). xd';
    RETURN;
END;
IF (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @id_cita) <> 1
BEGIN
    PRINT N'AVISO: la cita C ya fue barrida (el servidor de la aplicacion corre usp_ejecutar_barridos cada 60 s, o ya corriste este guion): detén el servidor y vuelve a preparar los escenarios. xd';
    RETURN;
END;
-- Una referencia fija nunca queda en el futuro (la bitacora no debe tener fechas futuras): si el plazo aun no vence, no se ejecuta nada xd
IF SYSUTCDATETIME() <= @limite
BEGIN
    PRINT CONCAT(N'AVISO: el plazo de pago vence a las ', CONVERT(varchar(19), dbo.fn_hora_local(@limite), 120), N' (hora local); espera a esa hora y vuelve a correr el guion. xd');
    RETURN;
END;

PRINT N'=== ANTES: la cita sigue Agendada pendiente de pago y la linea de captura esta emitida (issued) ===';
SELECT c.folio, ec.nombre AS estado, lc.estado AS linea_captura,
       CONVERT(varchar(19), dbo.fn_hora_local(c.fecha_creacion), 120) AS creada_local,
       CONVERT(varchar(19), dbo.fn_hora_local(c.fecha_limite_pago), 120) AS plazo_pago_local
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita JOIN dbo.linea_captura AS lc ON lc.id_cita = c.id_cita
WHERE c.id_cita = @id_cita;

PRINT N'=== PASO 1: con la referencia un minuto ANTES del plazo no vence (la comparacion es estricta) ===';
DECLARE @antes datetime2(3) = DATEADD(minute, -1, @limite);
EXEC dbo.usp_vencer_citas @fecha_referencia = @antes, @id_paciente = @id_paciente;
SELECT N'referencia = plazo - 1 min' AS paso, ec.nombre AS estado, lc.estado AS linea_captura
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita JOIN dbo.linea_captura AS lc ON lc.id_cita = c.id_cita WHERE c.id_cita = @id_cita;

PRINT N'=== PASO 2: con la referencia un minuto DESPUES del plazo la cita vence ===';
-- Con la hora real basta EXEC dbo.usp_vencer_citas @id_paciente = @id_paciente; una vez pasado el plazo (unos 10 minutos despues de preparar). La referencia fija hace la demostracion repetible xd
DECLARE @despues datetime2(3) = CASE WHEN DATEADD(minute, 1, @limite) > SYSUTCDATETIME() THEN SYSUTCDATETIME() ELSE DATEADD(minute, 1, @limite) END; -- nunca en el futuro xd
EXEC dbo.usp_vencer_citas @fecha_referencia = @despues, @id_paciente = @id_paciente;

PRINT N'=== DESPUES: Cancelada por falta de pago, linea de captura expirada y una fila de bitacora 1 a 3 del sistema ===';
SELECT c.folio, ec.nombre AS estado, lc.estado AS linea_captura, c.derecho_reembolso,
       CONVERT(varchar(19), dbo.fn_hora_local(c.fecha_cancelacion), 120) AS cancelada_local
FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita JOIN dbo.linea_captura AS lc ON lc.id_cita = c.id_cita
WHERE c.id_cita = @id_cita;
SELECT CONVERT(varchar(19), dbo.fn_hora_local(b.fecha_registro), 120) AS registro_local, ea.nombre AS estado_anterior, en.nombre AS estado_nuevo,
       b.tipo_actor, b.monto_reembolsado, b.motivo
FROM dbo.bitacora_estado_cita AS b
LEFT JOIN dbo.estado_cita AS ea ON ea.id_estado_cita = b.id_estado_cita_anterior
JOIN dbo.estado_cita AS en ON en.id_estado_cita = b.id_estado_cita_nuevo
WHERE b.id_cita = @id_cita ORDER BY b.id_bitacora_estado_cita;
GO
