/*
  07_baja_medico.sql xd
  Demostracion en SSMS de la baja de un medico (rubrica 3P, punto h; D-116, D-125, REC-35) con su antes, su EXEC y su despues xd
  PROVISIONAL. Usa dos medicos reservados de la semilla, que ninguna preparacion elige para sus citas:
    DOC-ONC-00030 (Dr. Emilio Navarro Fuentes): tiene una cita futura pagada, asi que su baja se RECHAZA con 51066 y el folio de la cita.
    DOC-ONC-00031 (Dra. Carolina Bermudez Saenz): no tiene citas pendientes, asi que su baja se ACEPTA; se conserva todo su historial y se reactiva al final.
  Se puede repetir: la baja de 00031 se deshace con la reactivacion del paso 7 (queda un par de eventos mas en la bitacora de cuentas, que es de solo insercion).
  La sesion de recepcion se siembra directo (como prueba_registro_personas.sql), con la cuenta REC-00001 y una vigencia de una hora xd
  Si DOC-ONC-00030 ya no tiene citas pendientes (la base se construyo dias antes y su cita futura ya paso), el guion lo dice y pide reconstruir la base xd
  Corre con la base Hospital elegida, con sqlcmd -I o en SSMS xd
*/
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @cta_rec int = (SELECT cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu WHERE cu.identificador_institucional = 'REC-00001' AND cu.activo = 1);
DECLARE @emp_rechazo int = (SELECT e.id_empleado FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE cu.identificador_institucional = 'DOC-ONC-00030');
DECLARE @emp_baja int = (SELECT e.id_empleado FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE cu.identificador_institucional = 'DOC-ONC-00031');
DECLARE @cta_baja int = (SELECT id_cuenta_usuario FROM dbo.empleado WHERE id_empleado = @emp_baja);
DECLARE @cedula varchar(20) = (SELECT cedula_profesional FROM dbo.doctor WHERE id_doctor = @emp_baja);
DECLARE @token binary(32) = HASHBYTES('SHA2_256', N'demo07-' + CAST(NEWID() AS nvarchar(40)));
DECLARE @pac int, @n int, @num int, @msg nvarchar(600);

IF @cta_rec IS NULL OR @emp_rechazo IS NULL OR @emp_baja IS NULL
    THROW 51009, N'Faltan la recepcionista REC-00001 o los medicos DOC-ONC-00030 y DOC-ONC-00031 de la semilla.', 1;

-- 1. Sesion de recepcion (la baja la hace recepcion, D-35) xd
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
VALUES (@cta_rec, @token, @ahora, @ahora, DATEADD(hour, 1, @ahora), '10.0.0.7');
PRINT N'=== 1. Sesion de recepcion creada (REC-00001, vigente una hora) xd';

-- Si una corrida anterior se interrumpio con 00031 dado de baja, se reactiva antes de empezar xd
IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @cta_baja AND activo = 0)
BEGIN
    PRINT N'AVISO: DOC-ONC-00031 estaba dado de baja (corrida anterior interrumpida); se reactiva antes de empezar. xd';
    EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = @token, @id_empleado = @emp_baja, @activar = 1, @motivo = N'Demostración: se deshace una corrida interrumpida.';
END;

-- 2. Bloqueos de baja de los dos medicos (fn_bloqueos_baja_doctor: citas en estado efectivo 1 o 2) xd
PRINT N'=== 2. Citas que bloquean la baja (fn_bloqueos_baja_doctor) xd';
SELECT cu.identificador_institucional AS medico, b.folio AS cita_que_bloquea
FROM (VALUES ('DOC-ONC-00030', @emp_rechazo), ('DOC-ONC-00031', @emp_baja)) AS v (ident, id_emp)
JOIN dbo.cuenta_usuario AS cu ON cu.identificador_institucional = v.ident
OUTER APPLY dbo.fn_bloqueos_baja_doctor(v.id_emp, @ahora) AS b
ORDER BY cu.identificador_institucional, b.folio;
IF NOT EXISTS (SELECT 1 FROM dbo.fn_bloqueos_baja_doctor(@emp_rechazo, @ahora))
BEGIN
    PRINT N'AVISO: DOC-ONC-00030 ya no tiene citas pendientes (su cita futura ya paso): reconstruye la base para esta demostracion. xd';
    RETURN;
END;
IF EXISTS (SELECT 1 FROM dbo.fn_bloqueos_baja_doctor(@emp_baja, @ahora))
BEGIN
    PRINT N'AVISO: DOC-ONC-00031 tiene citas pendientes (la base no es la de la semilla): reconstruye la base para esta demostracion. xd';
    RETURN;
END;

-- 3. La baja de 00030 se rechaza con 51066 y el folio xd
PRINT N'=== 3. Baja de DOC-ONC-00030: se rechaza (51066, con el folio de la cita) xd';
BEGIN TRY
    EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = @token, @id_empleado = @emp_rechazo, @activar = 0, @motivo = N'Demostración: baja con citas pendientes.';
    THROW 51009, N'La baja de DOC-ONC-00030 no se rechazo: la demostracion no es valida.', 1;
END TRY
BEGIN CATCH
    SET @num = ERROR_NUMBER(); SET @msg = ERROR_MESSAGE();
    SELECT @num AS error, @msg AS mensaje;
    IF @num <> 51066 THROW;
END CATCH;
SELECT cu.identificador_institucional AS medico, cu.activo AS cuenta_activa, e.activo AS empleado_activo, d.activo AS doctor_activo
FROM dbo.cuenta_usuario AS cu JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
WHERE cu.identificador_institucional = 'DOC-ONC-00030';

-- 4. Antes de la baja de 00031: cuantas citas, recetas y movimientos de bitacora tiene xd
PRINT N'=== 4. DOC-ONC-00031 ANTES de la baja xd';
SELECT N'antes' AS momento,
       (SELECT COUNT(*) FROM dbo.cita AS c WHERE c.id_doctor = @emp_baja) AS citas,
       (SELECT COUNT(*) FROM dbo.receta AS r WHERE r.id_doctor = @emp_baja AND r.estado = 'issued') AS recetas_emitidas,
       (SELECT COUNT(*) FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita WHERE c.id_doctor = @emp_baja) AS movimientos_bitacora_citas,
       (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b WHERE b.id_cuenta_usuario = @cta_baja) AS eventos_bitacora_cuenta;

-- 5. La baja de 00031 se acepta xd
PRINT N'=== 5. Baja de DOC-ONC-00031: se acepta xd';
EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = @token, @id_empleado = @emp_baja, @activar = 0, @motivo = N'Demostración: baja de un médico sin citas pendientes.';
PRINT N'=== 5b. DOC-ONC-00031 DESPUES de la baja: las tres marcas inactivas y el evento deactivated xd';
SELECT cu.identificador_institucional AS medico, cu.activo AS cuenta_activa, e.activo AS empleado_activo, d.activo AS doctor_activo,
       (SELECT COUNT(*) FROM dbo.sesion_usuario AS s WHERE s.id_cuenta_usuario = cu.id_cuenta_usuario AND s.fecha_revocacion IS NULL) AS sesiones_vigentes
FROM dbo.cuenta_usuario AS cu JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
WHERE cu.id_cuenta_usuario = @cta_baja;
SELECT TOP (1) b.tipo_evento, b.valor_anterior, b.valor_nuevo, b.tipo_actor, b.motivo, CONVERT(varchar(19), dbo.fn_hora_local(b.fecha_registro), 120) AS hora_local
FROM dbo.bitacora_evento_cuenta AS b WHERE b.id_cuenta_usuario = @cta_baja AND b.tipo_evento = 'deactivated' ORDER BY b.fecha_registro DESC, b.id_bitacora_evento_cuenta DESC;
SELECT N'despues' AS momento,
       (SELECT COUNT(*) FROM dbo.cita AS c WHERE c.id_doctor = @emp_baja) AS citas,
       (SELECT COUNT(*) FROM dbo.receta AS r WHERE r.id_doctor = @emp_baja AND r.estado = 'issued') AS recetas_emitidas,
       (SELECT COUNT(*) FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita WHERE c.id_doctor = @emp_baja) AS movimientos_bitacora_citas,
       (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b WHERE b.id_cuenta_usuario = @cta_baja) AS eventos_bitacora_cuenta;

-- 6. Siguen saliendo su historial (por paciente) y sus recetas (por cedula) xd
PRINT N'=== 6. Siguen saliendo su historial y sus recetas despues de la baja xd';
SELECT TOP (1) @pac = c.id_paciente FROM dbo.cita AS c WHERE c.id_doctor = @emp_baja ORDER BY c.fecha_inicio;
IF @pac IS NOT NULL EXEC dbo.usp_historial_citas_paciente @id_paciente = @pac;
EXEC dbo.usp_recetas_emitidas_medico @cedula = @cedula;

-- 7. Reactivacion xd
PRINT N'=== 7. Se reactiva DOC-ONC-00031 (@activar = 1) xd';
EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = @token, @id_empleado = @emp_baja, @activar = 1, @motivo = N'Demostración: se deshace la baja.';
SELECT cu.identificador_institucional AS medico, cu.activo AS cuenta_activa, e.activo AS empleado_activo, d.activo AS doctor_activo
FROM dbo.cuenta_usuario AS cu JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
WHERE cu.id_cuenta_usuario = @cta_baja;

-- Se revoca la sesion de recepcion creada en el paso 1: no queda ninguna vigente xd
UPDATE dbo.sesion_usuario SET fecha_revocacion = SYSUTCDATETIME(), motivo_revocacion = 'logout' WHERE hash_token = @token AND fecha_revocacion IS NULL;
PRINT N'=== Sesion de recepcion revocada (logout) xd';
GO
