/*
  05_trigger_update.sql xd
  Demostracion en SSMS de que un trigger de UPDATE se dispara: un UPDATE sobre la bitacora de estados de las citas de un paciente con dos medicos falla con el error 51100 del
  trigger trg_bitacora_estado_cita_solo_insercion (INSTEAD OF UPDATE, DELETE, RN-17), dentro de una transaccion que se deshace; la bitacora queda igual xd
  PROVISIONAL. Trabaja sobre el escenario H de preparar_escenarios_demo.sql (paciente "Demo H", con una cita de cada uno de dos doctores); corre primero esa preparacion.
  No consume nada: se puede correr las veces que se quiera xd
  PARTE B (extra): trg_cuenta_usuario_identificador_acceso (001, INSTEAD OF UPDATE) no lanza error: aplica el resto de las columnas, conserva el identificador y registra el intento
  en bitacora_evento_cuenta; tambien se hace dentro de una transaccion que se deshace xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

DECLARE @id_paciente int;
SELECT TOP (1) @id_paciente = p.id_paciente FROM dbo.paciente AS p WHERE p.nombre = N'Demo H' AND p.apellido_paterno = N'Escenario' ORDER BY p.id_paciente DESC;
IF @id_paciente IS NULL
BEGIN
    PRINT N'AVISO: no hay escenario H: corre antes preparar_escenarios_demo.sql. xd';
    RETURN;
END;

PRINT N'=== ANTES: la bitacora de estados del paciente H, con las citas de sus dos medicos ===';
SELECT b.id_bitacora_estado_cita AS id, b.folio_cita, dbo.fn_nombre_doctor(c.id_doctor) AS medico, b.id_estado_cita_anterior AS de, b.id_estado_cita_nuevo AS a, b.tipo_actor, b.motivo
FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita WHERE c.id_paciente = @id_paciente ORDER BY b.id_bitacora_estado_cita;

PRINT N'=== PARTE A: UPDATE sobre la bitacora; el trigger lo rechaza con el error 51100 ===';
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE b SET b.motivo = N'Motivo alterado a mano'
    FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita WHERE c.id_paciente = @id_paciente;
    PRINT N'ERROR DE LA DEMOSTRACION: el UPDATE no fue rechazado.';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS numero_error, ERROR_PROCEDURE() AS disparador, ERROR_MESSAGE() AS mensaje;
END CATCH;
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
PRINT N'=== DESPUES: la bitacora esta igual (ningun motivo cambio) ===';
SELECT COUNT(*) AS filas, SUM(CASE WHEN b.motivo = N'Motivo alterado a mano' THEN 1 ELSE 0 END) AS filas_alteradas
FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita WHERE c.id_paciente = @id_paciente;

PRINT N'=== PARTE B (extra): UPDATE del identificador de una cuenta de doctor; el trigger lo conserva y deja un evento, que el ROLLBACK deshace ===';
DECLARE @id_cuenta int = (SELECT TOP (1) e.id_cuenta_usuario FROM dbo.cita AS c JOIN dbo.empleado AS e ON e.id_empleado = c.id_doctor WHERE c.id_paciente = @id_paciente ORDER BY c.id_cita);
SELECT cu.id_cuenta_usuario, cu.identificador_institucional AS identificador_antes,
       (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS ev WHERE ev.id_cuenta_usuario = cu.id_cuenta_usuario AND ev.tipo_evento = 'identifier_change_rejected') AS intentos_registrados
FROM dbo.cuenta_usuario AS cu WHERE cu.id_cuenta_usuario = @id_cuenta;
BEGIN TRANSACTION;
UPDATE dbo.cuenta_usuario SET identificador_institucional = 'DOC-XXX-99999' WHERE id_cuenta_usuario = @id_cuenta;
PRINT N'Dentro de la transaccion (el identificador no cambio y hay un intento mas registrado):';
SELECT cu.identificador_institucional AS identificador_dentro,
       (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS ev WHERE ev.id_cuenta_usuario = cu.id_cuenta_usuario AND ev.tipo_evento = 'identifier_change_rejected') AS intentos_registrados
FROM dbo.cuenta_usuario AS cu WHERE cu.id_cuenta_usuario = @id_cuenta;
ROLLBACK TRANSACTION;
PRINT N'Despues del ROLLBACK:';
SELECT cu.identificador_institucional AS identificador_despues,
       (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS ev WHERE ev.id_cuenta_usuario = cu.id_cuenta_usuario AND ev.tipo_evento = 'identifier_change_rejected') AS intentos_registrados
FROM dbo.cuenta_usuario AS cu WHERE cu.id_cuenta_usuario = @id_cuenta;
GO
