/*
  06_trigger_insert.sql xd
  Demostracion en SSMS del disparador AFTER INSERT de D-115 (022, trg sobre bitacora_estado_cita): un INSERT cuya fila no corresponde a su cita (el folio de OTRA cita)
  se rechaza con el error 51090, y un INSERT correcto pasa. Los dos van dentro de una transaccion que se deshace, asi que la bitacora queda igual antes y despues xd
  PROVISIONAL. Trabaja sobre el escenario H de preparar_escenarios_demo.sql (paciente "Demo H", dos citas); corre primero esa preparacion. No consume nada xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

DECLARE @id_paciente int, @id_a int, @id_b int, @folio_b varchar(20);
SELECT TOP (1) @id_paciente = p.id_paciente FROM dbo.paciente AS p WHERE p.nombre = N'Demo H' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC;
IF @id_paciente IS NULL
BEGIN
    PRINT N'AVISO: no hay escenario H: corre antes preparar_escenarios_demo.sql. xd';
    RETURN;
END;
SELECT @id_a = MIN(c.id_cita), @id_b = MAX(c.id_cita) FROM dbo.cita AS c WHERE c.id_paciente = @id_paciente;
SELECT @folio_b = c.folio FROM dbo.cita AS c WHERE c.id_cita = @id_b;

PRINT N'=== ANTES: filas de la bitacora de las dos citas del paciente H ===';
SELECT COUNT(*) AS filas FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita IN (@id_a, @id_b);

PRINT N'=== PARTE A: INSERT para la cita A con el FOLIO de la cita B; el disparador lo rechaza con 51090 ===';
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.bitacora_estado_cita
        (id_cita, folio_cita, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, motivo)
    SELECT c.id_cita, @folio_b, 2, 4, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 0, 'system', N'Fila de prueba con el folio de otra cita'
    FROM dbo.cita AS c WHERE c.id_cita = @id_a;
    PRINT N'ERROR DE LA DEMOSTRACION: el INSERT no fue rechazado.';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS numero_error, ERROR_PROCEDURE() AS disparador, ERROR_MESSAGE() AS mensaje;
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

PRINT N'=== PARTE B: INSERT correcto (folio, especialidad e inicio de su propia cita); pasa y el ROLLBACK lo deshace ===';
BEGIN TRANSACTION;
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, motivo)
SELECT c.id_cita, c.folio, 2, 4, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 0, 'system', N'Fila de prueba correcta'
FROM dbo.cita AS c WHERE c.id_cita = @id_a;
SELECT COUNT(*) AS filas_dentro_de_la_transaccion FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita IN (@id_a, @id_b);
ROLLBACK TRANSACTION;

PRINT N'=== DESPUES: la bitacora esta igual que al principio ===';
SELECT COUNT(*) AS filas FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita IN (@id_a, @id_b);
GO
