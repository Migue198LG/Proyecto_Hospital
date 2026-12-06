/*
  prueba_administracion_lecturas.sql xd
  Prueba autocontenida de las lecturas de bitacoras de 020_administracion_lecturas.sql (SPEC-018 minimo, SPEC-015 busqueda de clientes y la rubrica del
  historial de citas del doctor): periodo local con los dos extremos incluidos, folio exacto, pagina y total, orden, errores 51180 y 51181, ninguna columna
  clinica, la receta solo si el desenlace es completed y esta emitida, el alcance del doctor, y los permisos de la aplicacion (UPDATE, DELETE y SELECT
  directo sobre las bitacoras rechazados; solo EXECUTE) xd
  Inserta filas de bitacora con fechas de los anios 2090 y 2091 (solo insercion: quedan en la copia de prueba, que se borra) xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_administracion_lecturas.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. No desactiva disparadores
  ni restricciones ni borra filas de bitacora xd
*/
-- Guardia: nunca en la base de presentacion ni en las del sistema; sin -d la conexion cae en master y se rechaza xd
IF DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb')
BEGIN
    -- NOEXEC detiene el resto del script tambien en SSMS o en sqlcmd sin -b xd
    DECLARE @base nvarchar(128) = DB_NAME();
    RAISERROR(N'Esta prueba no corre en la base %s; use -d con una copia de prueba.', 16, 1, @base) WITH NOWAIT;
    SET NOEXEC ON;
END;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE TABLE #res (caso nvarchar(200) NOT NULL, ok bit NOT NULL);
CREATE TABLE #ctx (k varchar(30) NOT NULL PRIMARY KEY, v nvarchar(200) NULL);
CREATE TABLE #r_est (logId bigint, loggedAt datetime2(3), folio varchar(20), previousStatus nvarchar(100), newStatus nvarchar(100), cost decimal(12,2),
                     policy nvarchar(100), band nvarchar(100), refundedAmount decimal(12,2), actor nvarchar(100), reason nvarchar(400));
CREATE TABLE #r_his (logId bigint, loggedAt datetime2(3), username nvarchar(254), role nvarchar(100), ip varchar(45), folio varchar(20), doctor nvarchar(200),
                     patient nvarchar(300), prescriptionFolio varchar(20), outcome varchar(20), specialty nvarchar(100), room varchar(50));
CREATE TABLE #r_tic (kind varchar(10), reference nvarchar(40), itemName nvarchar(200), quantity int, unitPrice decimal(12,2), lineTotal decimal(12,2), createdAt datetime2(3), ticketTotal decimal(12,2), voided bit);
CREATE TABLE #r_doc (logId bigint, loggedAt datetime2(3), folio varchar(20), appointmentAt datetime2(3), status nvarchar(100), doctor nvarchar(200),
                     specialty nvarchar(100), cost decimal(12,2), patient nvarchar(300), diagnosis nvarchar(max));
GO

-- Registra el resultado de una comprobacion xd
CREATE PROCEDURE #verificar @caso nvarchar(200), @cond bit, @detalle nvarchar(300) = N''
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO #res (caso, ok) VALUES (@caso, ISNULL(@cond, 0));
    IF ISNULL(@cond, 0) = 1 PRINT N'OK  ' + @caso;
    ELSE PRINT N'FALLA ' + @caso + N': ' + @detalle;
END;
GO

-- Sustituye {clave} por su valor de #ctx (sin comillas: la sentencia las pone), ejecuta, compara el numero de error esperado (0 = exito)
-- y, si se pide, que el mensaje contenga un texto. @como_app = 1 ejecuta como el usuario de la aplicacion xd
CREATE PROCEDURE #esperar @caso nvarchar(200), @sql nvarchar(max), @esperado int, @contiene nvarchar(100) = NULL, @como_app bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @usuario sysname = (SELECT v FROM #ctx WHERE k = 'usuario_app');
    SELECT @sql = REPLACE(@sql, N'{' + k + N'}', ISNULL(v, N'NULL')) FROM #ctx;
    BEGIN TRY
        IF @como_app = 1 EXECUTE AS USER = @usuario;
        EXEC sys.sp_executesql @sql;
        IF @como_app = 1 REVERT;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
        IF @como_app = 1 AND USER_NAME() = @usuario REVERT;
    END CATCH;
    DECLARE @ok bit = CASE WHEN @n = @esperado AND (@contiene IS NULL OR @msg LIKE N'%' + @contiene + N'%') THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 140));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- ===== Preparacion xd
DECLARE @ok bit, @t int, @n int;
DECLARE @adm varchar(20) = 'ADM-00001', @rec varchar(20) = 'REC-00001', @caj varchar(20) = 'CAJ-00001';
DECLARE @usuario sysname = (SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
                            JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id AND r.name = N'rol_portal_paciente'
                            JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id ORDER BY dp.name);
-- El doctor y el paciente con mas movimientos de cita; un paciente sin citas con ese doctor; un doctor con una consulta incompleta xd
DECLARE @doc_id int, @doc varchar(20), @pac int, @pac_nombre nvarchar(300), @pac_fuera int, @doc_inc varchar(20), @pac_inc int, @doc_inc_id int;
SELECT TOP (1) @doc_id = c.id_doctor, @pac = c.id_paciente
FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita
JOIN dbo.empleado AS e ON e.id_empleado = c.id_doctor JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
WHERE cu.identificador_institucional LIKE 'DOC-%'
GROUP BY c.id_doctor, c.id_paciente ORDER BY COUNT(*) DESC, c.id_doctor, c.id_paciente;
SET @doc = (SELECT cu.identificador_institucional FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.id_empleado = @doc_id);
SET @pac_nombre = (SELECT CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) FROM dbo.paciente AS p WHERE p.id_paciente = @pac);
SET @pac_fuera = (SELECT TOP (1) p.id_paciente FROM dbo.paciente AS p WHERE NOT EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = p.id_paciente AND c.id_doctor = @doc_id) ORDER BY p.id_paciente);
SELECT TOP (1) @doc_inc_id = c.id_doctor, @pac_inc = c.id_paciente
FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE r.estado = 'incomplete'
  AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita AS b WHERE b.id_cita = c.id_cita) ORDER BY c.id_doctor, c.id_paciente;
SET @doc_inc = (SELECT cu.identificador_institucional FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.id_empleado = @doc_inc_id);
INSERT INTO #ctx (k, v) VALUES ('adm', @adm), ('rec', @rec), ('caj', @caj), ('doc', @doc), ('doc_id', CAST(@doc_id AS nvarchar(10))), ('pac', CAST(@pac AS nvarchar(10))),
    ('pac_fuera', CAST(@pac_fuera AS nvarchar(10))), ('doc_inc', @doc_inc), ('pac_inc', CAST(@pac_inc AS nvarchar(10))), ('usuario_app', @usuario);
SET @ok = CASE WHEN @doc IS NOT NULL AND @pac IS NOT NULL AND @pac_fuera IS NOT NULL AND @doc_inc IS NOT NULL AND @usuario IS NOT NULL AND @pac_nombre IS NOT NULL
              AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) > 10 AND (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta) > 10 THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: hay doctor, paciente dentro y fuera de su alcance, doctor con consulta incompleta, usuario de la aplicacion y bitacoras con datos', @ok, N'faltan datos de la semilla';

-- ===== Bitacora de estado de cita (administrador) xd
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @pagina = 1, @tamano = 100, @total = @t OUTPUT;
SET @ok = CASE WHEN @t = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) AND (SELECT COUNT(*) FROM #r_est) = CASE WHEN @t > 100 THEN 100 ELSE @t END THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: el total es el de la bitacora y la pagina trae hasta 100 filas', @ok, N'total o filas distintas';
SET @ok = CASE WHEN (SELECT TOP (1) logId FROM #r_est ORDER BY loggedAt DESC, logId DESC) = (SELECT MAX(logId) FROM dbo.vw_admin_bitacora_estado_cita WHERE loggedAt = (SELECT MAX(loggedAt) FROM dbo.vw_admin_bitacora_estado_cita)) THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: la pagina contiene el movimiento mas reciente', @ok, N'orden';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #r_est WHERE previousStatus = N'Sin estatus (cita nueva)') AND NOT EXISTS (SELECT 1 FROM #r_est WHERE newStatus IS NULL OR policy IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: la creacion dice "Sin estatus (cita nueva)" y cada fila lleva estado nuevo y politica', @ok, N'textos de estado';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #r_est AS x JOIN dbo.bitacora_estado_cita AS b ON b.id_bitacora_estado_cita = x.logId WHERE x.cost <> b.precio)
              AND EXISTS (SELECT 1 FROM #r_est WHERE cost > 0) THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: el costo de cada fila es el precio de la bitacora', @ok, N'costo';
DECLARE @pag1 bigint, @pag2 bigint, @t2 int;
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @pagina = 1, @tamano = 5, @total = @t OUTPUT;
SELECT @pag1 = MIN(logId), @n = COUNT(*) FROM #r_est;
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @pagina = 2, @tamano = 5, @total = @t2 OUTPUT;
SELECT @pag2 = MAX(logId) FROM #r_est;
SET @ok = CASE WHEN @n = 5 AND (SELECT COUNT(*) FROM #r_est) = 5 AND @t = @t2 AND @pag2 IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: la pagina 2 de tamano 5 trae cinco filas y el total no cambia', @ok, N'paginacion';
DECLARE @folio_a varchar(20) = (SELECT TOP (1) folio_cita FROM dbo.bitacora_estado_cita GROUP BY folio_cita HAVING COUNT(*) > 1 ORDER BY folio_cita);
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @folio = @folio_a, @tamano = 100, @total = @t OUTPUT;
SET @ok = CASE WHEN @t = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE folio_cita = @folio_a) AND @t > 1 AND NOT EXISTS (SELECT 1 FROM #r_est WHERE folio <> @folio_a) THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: el folio exacto devuelve solo los movimientos de esa cita', @ok, N'filtro de folio';
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @folio = 'CIT-1999-000001', @total = @t OUTPUT;
SET @ok = CASE WHEN @t = 0 AND NOT EXISTS (SELECT 1 FROM #r_est) THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: un folio sin movimientos da una lista vacia, no un error', @ok, N'folio vacio';

-- CA-10: dos movimientos a un milisegundo de distancia que caen en dias locales distintos (la hora local es UTC-6) xd
DECLARE @cita int, @folio_c varchar(20), @ini datetime2(3), @esp smallint, @pol smallint;
SELECT TOP (1) @cita = c.id_cita, @folio_c = c.folio, @ini = c.fecha_inicio, @esp = c.id_especialidad, @pol = c.id_politica_cancelacion FROM dbo.cita AS c ORDER BY c.id_cita;
INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
VALUES (@cita, @folio_c, '2090-01-01T05:59:59.999', NULL, 1, @ini, @esp, 321.50, @pol, 0, 'system', NULL, N'PruebaLecturas noche'),
       (@cita, @folio_c, '2090-01-01T06:00:00.000', 1, 2, @ini, @esp, 321.50, @pol, 0, 'system', NULL, N'PruebaLecturas manana');
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @desde = '2090-01-01', @hasta = '2090-01-01', @total = @t OUTPUT;
SET @ok = CASE WHEN @t = 1 AND (SELECT COUNT(*) FROM #r_est) = 1 AND (SELECT reason FROM #r_est) = N'PruebaLecturas manana' AND (SELECT cost FROM #r_est) = 321.50 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10: el dia local 2090-01-01 solo trae el movimiento de las 00:00 locales, con su costo', @ok, N'dia local';
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @desde = '2089-12-31', @hasta = '2089-12-31', @total = @t OUTPUT;
SET @ok = CASE WHEN @t = 1 AND (SELECT reason FROM #r_est) = N'PruebaLecturas noche' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10: el dia local 2089-12-31 solo trae el movimiento de las 23:59:59.999 locales', @ok, N'dia local anterior';
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @desde = '2089-12-31', @hasta = '2090-01-01', @total = @t OUTPUT;
SET @ok = CASE WHEN @t = 2 AND (SELECT TOP (1) reason FROM #r_est ORDER BY loggedAt DESC) = N'PruebaLecturas manana' THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: un periodo de dos dias incluye los dos extremos y lista lo mas reciente primero', @ok, N'extremos';
DELETE FROM #r_est;
INSERT INTO #r_est EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = @adm, @desde = '2090-01-01', @total = @t OUTPUT;
SET @ok = CASE WHEN @t = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Estado de cita: solo el inicio del periodo filtra desde ese dia local', @ok, N'solo desde';

EXEC #esperar N'51180: el fin antes del inicio', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @desde = ''2090-01-02'', @hasta = ''2090-01-01''', 51180;
EXEC #esperar N'51180: un inicio fuera del intervalo (1999)', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @desde = ''1999-12-31''', 51180;
EXEC #esperar N'51180: un fin fuera del intervalo (9999-12-31)', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @hasta = ''9999-12-31''', 51180;
EXEC #esperar N'51180: el mismo periodo invalido en el historial de consultas', N'EXEC dbo.usp_listar_historial_consulta @identificador_administrador = ''{adm}'', @desde = ''2090-01-02'', @hasta = ''2090-01-01''', 51180;
EXEC #esperar N'51181: pagina 0', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @pagina = 0', 51181;
EXEC #esperar N'51181: pagina demasiado grande', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @pagina = 1000001', 51181;
EXEC #esperar N'51181: tamano 0', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @tamano = 0', 51181;
EXEC #esperar N'51181: tamano 101', N'EXEC dbo.usp_listar_historial_consulta @identificador_administrador = ''{adm}'', @tamano = 101', 51181;
EXEC #esperar N'51181: folio con otro formato', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @folio = ''abc''', 51181;
EXEC #esperar N'51181: folio en blanco', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @folio = ''   ''', 51181;
EXEC #esperar N'51181: folio en minusculas (el formato es exacto)', N'EXEC dbo.usp_listar_historial_consulta @identificador_administrador = ''{adm}'', @folio = ''cit-2026-000001''', 51181;
EXEC #esperar N'51040: una recepcionista no lee la bitacora de estado', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{rec}''', 51040;
EXEC #esperar N'51040: un cajero no lee el historial de consultas', N'EXEC dbo.usp_listar_historial_consulta @identificador_administrador = ''{caj}''', 51040;
EXEC #esperar N'51040: un identificador desconocido', N'EXEC dbo.usp_listar_historial_consulta @identificador_administrador = ''ADM-99999''', 51040;
EXEC #esperar N'51041: sin identificador', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = NULL', 51041;

-- ===== Historial de consultas (administrador) xd
DELETE FROM #r_his;
INSERT INTO #r_his EXEC dbo.usp_listar_historial_consulta @identificador_administrador = @adm, @tamano = 100, @total = @t OUTPUT;
SET @ok = CASE WHEN @t = (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta) AND (SELECT COUNT(*) FROM #r_his) = CASE WHEN @t > 100 THEN 100 ELSE @t END THEN 1 ELSE 0 END;
EXEC #verificar N'Historial: el total es el de la bitacora', @ok, N'total';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #r_his WHERE doctor IS NULL OR patient IS NULL OR specialty IS NULL OR room IS NULL OR role IS NULL)
              AND EXISTS (SELECT 1 FROM #r_his WHERE outcome = 'no_show' AND role = N'Sistema') THEN 1 ELSE 0 END;
EXEC #verificar N'Historial: cada fila lleva medico, paciente, especialidad, consultorio y rol (Sistema si no hubo cuenta)', @ok, N'columnas';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #r_his WHERE outcome <> 'completed' AND prescriptionFolio IS NOT NULL)
              AND NOT EXISTS (SELECT 1 FROM #r_his AS x LEFT JOIN dbo.receta AS r ON r.folio = x.prescriptionFolio WHERE x.prescriptionFolio IS NOT NULL AND ISNULL(r.estado, '') <> 'issued')
              AND EXISTS (SELECT 1 FROM #r_his WHERE outcome = 'completed' AND prescriptionFolio IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Historial: la receta solo aparece con el desenlace completed y emitida', @ok, N'receta';
DECLARE @folio_h varchar(20) = (SELECT TOP (1) folio_cita FROM dbo.bitacora_historial_consulta ORDER BY id_bitacora_historial_consulta);
DELETE FROM #r_his;
INSERT INTO #r_his EXEC dbo.usp_listar_historial_consulta @identificador_administrador = @adm, @folio = @folio_h, @total = @t OUTPUT;
SET @ok = CASE WHEN @t = (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE folio_cita = @folio_h) AND NOT EXISTS (SELECT 1 FROM #r_his WHERE folio <> @folio_h) THEN 1 ELSE 0 END;
EXEC #verificar N'Historial: el folio exacto devuelve solo esa cita', @ok, N'folio';

-- D-42: una fila de bitacora puede guardar el folio de una receta emitida aunque el desenlace no sea completed; la vista no la nombra xd
DECLARE @h_cita int, @h_folio varchar(20), @h_fecha date, @h_hora time(0), @h_pac int, @h_rec varchar(20), @h_doc int, @h_esp smallint, @h_con smallint;
SELECT TOP (1) @h_cita = id_cita, @h_folio = folio_cita, @h_fecha = fecha_cita, @h_hora = hora_cita, @h_pac = id_paciente, @h_rec = folio_receta, @h_doc = id_doctor, @h_esp = id_especialidad, @h_con = id_consultorio
FROM dbo.bitacora_historial_consulta WHERE desenlace_consulta = 'completed' AND folio_receta IS NOT NULL ORDER BY id_bitacora_historial_consulta;
INSERT INTO dbo.bitacora_historial_consulta (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor, desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
VALUES ('system', NULL, NULL, @h_cita, @h_folio, @h_fecha, @h_hora, @h_pac, @h_rec, @h_doc, 'completed', @h_esp, @h_con, '2091-01-01T10:00:00'),
       ('system', NULL, NULL, @h_cita, @h_folio, @h_fecha, @h_hora, @h_pac, @h_rec, @h_doc, 'incomplete', @h_esp, @h_con, '2091-01-01T10:00:01'),
       ('system', NULL, NULL, @h_cita, @h_folio, @h_fecha, @h_hora, @h_pac, 'REC-2099-999999', @h_doc, 'completed', @h_esp, @h_con, '2091-01-01T10:00:02'),
       ('system', NULL, NULL, @h_cita, @h_folio, @h_fecha, @h_hora, @h_pac, @h_rec, @h_doc, 'no_show', @h_esp, @h_con, '2091-01-01T10:00:03');
DELETE FROM #r_his;
INSERT INTO #r_his EXEC dbo.usp_listar_historial_consulta @identificador_administrador = @adm, @desde = '2091-01-01', @hasta = '2091-01-01', @total = @t OUTPUT;
SET @ok = CASE WHEN @t = 4 AND (SELECT prescriptionFolio FROM #r_his WHERE outcome = 'completed' AND loggedAt = '2091-01-01T10:00:00') = @h_rec THEN 1 ELSE 0 END;
EXEC #verificar N'D-42: un desenlace completed con receta emitida muestra su folio', @ok, N'completed con receta';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_his WHERE outcome = 'incomplete') = 1 AND (SELECT prescriptionFolio FROM #r_his WHERE outcome = 'incomplete') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-42: una consulta incompleta no muestra receta aunque la bitacora guarde un folio emitido', @ok, N'incompleta con receta';
SET @ok = CASE WHEN (SELECT prescriptionFolio FROM #r_his WHERE loggedAt = '2091-01-01T10:00:02') IS NULL AND (SELECT prescriptionFolio FROM #r_his WHERE outcome = 'no_show') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-42: un folio que no es de una receta emitida, o un desenlace no_show, no muestra receta', @ok, N'folio sin receta emitida';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_his WHERE username IS NULL AND role = N'Sistema' AND ip IS NULL) = 4 THEN 1 ELSE 0 END;
EXEC #verificar N'Historial: una fila del sistema no tiene usuario ni IP y su rol es Sistema', @ok, N'filas del sistema';

-- ===== Ninguna columna clinica (D-42; RN-58) xd
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.columns AS c WHERE c.object_id IN (OBJECT_ID(N'dbo.vw_admin_bitacora_estado_cita'), OBJECT_ID(N'dbo.vw_admin_bitacora_historial_consulta'))
                                AND (c.name LIKE N'%diagn%' OR c.name LIKE N'%hallazg%' OR c.name LIKE N'%tratam%' OR c.name LIKE N'%observ%' OR c.name LIKE N'%instruc%' OR c.name LIKE N'%finding%' OR c.name LIKE N'%treatment%' OR c.name LIKE N'%evolu%'))
              AND (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.vw_admin_bitacora_historial_consulta')) = 13 THEN 1 ELSE 0 END;
EXEC #verificar N'D-42: las vistas de las bitacoras del administrador no tienen columnas clinicas', @ok, N'columnas clinicas en una vista';
SET @ok = CASE WHEN NOT EXISTS (
        SELECT 1 FROM (SELECT name FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''ADM-00001''', NULL, 0)
                       UNION ALL SELECT name FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_listar_historial_consulta @identificador_administrador = ''ADM-00001''', NULL, 0)) AS x
        WHERE x.name LIKE N'%diagn%' OR x.name LIKE N'%hallazg%' OR x.name LIKE N'%tratam%' OR x.name LIKE N'%observ%' OR x.name LIKE N'%instruc%' OR x.name LIKE N'%finding%' OR x.name LIKE N'%treatment%' OR x.name LIKE N'%evolu%')
              AND (SELECT COUNT(*) FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_listar_historial_consulta @identificador_administrador = ''ADM-00001''', NULL, 0)) = 12 THEN 1 ELSE 0 END;
EXEC #verificar N'D-42: los conjuntos de resultados de los procedimientos del administrador no tienen columnas clinicas', @ok, N'columnas clinicas en un procedimiento';

-- ===== Busqueda de clientes del cajero xd
SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.vw_busqueda_cliente_caja')) = 2
              AND (SELECT COUNT(*) FROM dbo.vw_busqueda_cliente_caja) = (SELECT COUNT(*) FROM dbo.cliente_sin_cuenta)
              AND NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.vw_busqueda_cliente_caja') AND name NOT IN (N'customerId', N'fullName')) THEN 1 ELSE 0 END;
EXEC #verificar N'Cajero: vw_busqueda_cliente_caja trae solo identificador y nombre de cada cliente sin cuenta', @ok, N'vista de clientes';

-- ===== Doctor: historial de las citas de sus pacientes (D-114) xd
-- Un doctor A y un paciente P con una receta emitida por A y otra emitida por otro doctor: A ve todos los movimientos de P, pero el diagnostico solo de lo que emitio xd
DECLARE @t3 int, @d2_id int, @d2 varchar(20), @p2 int, @p2_nombre nvarchar(300);
SELECT TOP (1) @d2_id = c.id_doctor, @p2 = c.id_paciente
FROM dbo.cita AS c
JOIN dbo.empleado AS e ON e.id_empleado = c.id_doctor JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
WHERE cu.identificador_institucional LIKE 'DOC-%'
  AND EXISTS (SELECT 1 FROM dbo.receta AS r JOIN dbo.cita AS c2 ON c2.id_cita = r.id_cita WHERE c2.id_paciente = c.id_paciente AND r.estado = 'issued' AND r.id_doctor = c.id_doctor)
  AND EXISTS (SELECT 1 FROM dbo.receta AS r JOIN dbo.cita AS c2 ON c2.id_cita = r.id_cita WHERE c2.id_paciente = c.id_paciente AND r.estado = 'issued' AND r.id_doctor <> c.id_doctor)
ORDER BY c.id_doctor, c.id_paciente;
SET @d2 = (SELECT cu.identificador_institucional FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.id_empleado = @d2_id);
SET @p2_nombre = (SELECT CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) FROM dbo.paciente AS p WHERE p.id_paciente = @p2);
SET @ok = CASE WHEN @d2 IS NOT NULL AND @p2 IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-114 preparacion: hay un doctor con un paciente que tiene recetas emitidas por el y por otro doctor', @ok, N'la semilla no tiene ese caso';
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @id_paciente = @p2, @tamano = 100, @total = @t OUTPUT;
SET @ok = CASE WHEN @t = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita WHERE c.id_paciente = @p2)
              AND @t > 0 AND (SELECT COUNT(*) FROM #r_doc) = CASE WHEN @t > 100 THEN 100 ELSE @t END
              AND EXISTS (SELECT 1 FROM #r_doc AS x JOIN dbo.cita AS c ON c.folio = x.folio WHERE c.id_doctor <> @d2_id) THEN 1 ELSE 0 END;
EXEC #verificar N'Doctor: ve todos los movimientos de las citas del paciente con el que tiene cita, tambien las de otros doctores', @ok, N'por identificador';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #r_doc AS x JOIN dbo.cita AS c ON c.folio = x.folio WHERE c.id_paciente <> @p2)
              AND NOT EXISTS (SELECT 1 FROM #r_doc WHERE patient <> @p2_nombre OR status IS NULL OR specialty IS NULL OR cost IS NULL OR doctor IS NULL OR appointmentAt IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Doctor: todas las filas son del paciente pedido, con medico, paciente, fecha de la cita, estado, especialidad y costo', @ok, N'alcance o columnas';
-- D-114: el diagnostico solo en las recetas emitidas por el doctor que consulta; en las demas, el guion largo; nunca el de una receta en curso o incompleta (D-42) xd
SET @ok = CASE WHEN NOT EXISTS (
        SELECT 1 FROM #r_doc AS x
        OUTER APPLY (SELECT r.id_doctor, r.diagnostico, r.estado FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = x.folio) AS q
        WHERE (q.estado = 'issued' AND q.id_doctor = @d2_id AND x.diagnosis <> q.diagnostico)
           OR NOT (q.estado = 'issued' AND q.id_doctor = @d2_id) AND ISNULL(x.diagnosis, N'') <> N'—')
              AND EXISTS (SELECT 1 FROM #r_doc AS x JOIN dbo.cita AS c ON c.folio = x.folio JOIN dbo.receta AS r ON r.id_cita = c.id_cita WHERE r.estado = 'issued' AND r.id_doctor = @d2_id AND x.diagnosis = r.diagnostico)
              AND EXISTS (SELECT 1 FROM #r_doc AS x JOIN dbo.cita AS c ON c.folio = x.folio JOIN dbo.receta AS r ON r.id_cita = c.id_cita WHERE r.estado = 'issued' AND r.id_doctor <> @d2_id AND x.diagnosis = N'—') THEN 1 ELSE 0 END;
EXEC #verificar N'D-114: el diagnostico aparece solo en las recetas emitidas por el doctor que consulta y en las demas sale "—"', @ok, N'diagnostico fuera de la regla';
-- El mismo paciente visto por el otro doctor: el diagnostico de la receta emitida por el primero ya no se ve xd
DECLARE @otro_id int = (SELECT TOP (1) c.id_doctor FROM dbo.cita AS c JOIN dbo.receta AS r ON r.id_cita = c.id_cita WHERE c.id_paciente = @p2 AND r.estado = 'issued' AND r.id_doctor <> @d2_id AND c.id_doctor = r.id_doctor);
DECLARE @otro varchar(20) = (SELECT cu.identificador_institucional FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.id_empleado = @otro_id);
DELETE FROM #r_doc;
IF @otro IS NOT NULL INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @otro, @id_paciente = @p2, @tamano = 100, @total = @t3 OUTPUT;
SET @ok = CASE WHEN @otro IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #r_doc AS x JOIN dbo.cita AS c ON c.folio = x.folio JOIN dbo.receta AS r ON r.id_cita = c.id_cita
                                                      WHERE r.estado = 'issued' AND r.id_doctor = @d2_id AND x.diagnosis <> N'—')
              AND EXISTS (SELECT 1 FROM #r_doc AS x JOIN dbo.cita AS c ON c.folio = x.folio JOIN dbo.receta AS r ON r.id_cita = c.id_cita WHERE r.estado = 'issued' AND r.id_doctor = @otro_id AND x.diagnosis = r.diagnostico) THEN 1 ELSE 0 END;
EXEC #verificar N'D-114: el otro doctor ve su propio diagnostico y "—" en el del primero', @ok, N'diagnostico del otro doctor';
-- Por nombre, sin distinguir mayusculas xd
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @nombre_paciente = @p2_nombre, @tamano = 100, @total = @t3 OUTPUT;
SET @ok = CASE WHEN @t3 = @t THEN 1 ELSE 0 END;
EXEC #verificar N'Doctor: por nombre completo devuelve lo mismo que por identificador', @ok, N'por nombre';
DECLARE @mayus nvarchar(300) = UPPER(@p2_nombre);
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @nombre_paciente = @mayus, @tamano = 100, @total = @t3 OUTPUT;
SET @ok = CASE WHEN @t3 = @t THEN 1 ELSE 0 END;
EXEC #verificar N'Doctor: el nombre no distingue mayusculas', @ok, N'mayusculas';
-- Alcance: un paciente con el que no tiene citas no devuelve filas, igual que uno inexistente xd
DECLARE @p_sin int = (SELECT TOP (1) p.id_paciente FROM dbo.paciente AS p WHERE NOT EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = p.id_paciente AND c.id_doctor = @d2_id)
                      AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita WHERE c.id_paciente = p.id_paciente) ORDER BY p.id_paciente);
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @id_paciente = @p_sin, @total = @t3 OUTPUT;
SET @ok = CASE WHEN @p_sin IS NOT NULL AND @t3 = 0 AND NOT EXISTS (SELECT 1 FROM #r_doc) THEN 1 ELSE 0 END;
EXEC #verificar N'Doctor: un paciente con bitacora pero sin citas con el doctor no devuelve filas ni error', @ok, N'paciente fuera de alcance';
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @id_paciente = 2147483647, @total = @t3 OUTPUT;
SET @ok = CASE WHEN @t3 = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Doctor: un paciente inexistente da la misma respuesta que uno fuera de alcance', @ok, N'paciente inexistente';
-- D-42: una consulta incompleta no muestra diagnostico, solo "—" xd
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @doc_inc, @id_paciente = @pac_inc, @tamano = 100, @total = @t3 OUTPUT;
SET @ok = CASE WHEN @t3 > 0 AND EXISTS (SELECT 1 FROM #r_doc AS x JOIN dbo.cita AS c ON c.folio = x.folio JOIN dbo.receta AS r ON r.id_cita = c.id_cita WHERE r.estado = 'incomplete' AND x.diagnosis = N'—')
              AND NOT EXISTS (SELECT 1 FROM #r_doc AS x JOIN dbo.cita AS c ON c.folio = x.folio JOIN dbo.receta AS r ON r.id_cita = c.id_cita WHERE r.estado <> 'issued' AND x.diagnosis <> N'—') THEN 1 ELSE 0 END;
EXEC #verificar N'D-42: en una consulta incompleta el diagnostico del doctor es "—"', @ok, N'diagnostico en incompleta';
-- Las diez columnas de la rubrica, en ese orden xd
SET @ok = CASE WHEN (SELECT STRING_AGG(name, ',') WITHIN GROUP (ORDER BY column_ordinal) FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''DOC-MGE-00001'', @id_paciente = 1', NULL, 0))
                = N'logId,loggedAt,folio,appointmentAt,status,doctor,specialty,cost,patient,diagnosis' THEN 1 ELSE 0 END;
EXEC #verificar N'Rubrica: el procedimiento devuelve exactamente las diez columnas pedidas (id, fecha del movimiento, folio, fecha de la cita, estado, medico, especialidad, costo, paciente, diagnostico)', @ok, N'columnas';
-- Paginacion y orden xd
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @id_paciente = @p2, @pagina = 1, @tamano = 1, @total = @t3 OUTPUT;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_doc) = 1 AND @t3 = @t AND (SELECT logId FROM #r_doc) = (SELECT TOP (1) v.logId FROM dbo.vw_doctor_bitacora_citas AS v WHERE v.patientId = @p2 ORDER BY v.loggedAt DESC, v.logId DESC) THEN 1 ELSE 0 END;
EXEC #verificar N'Doctor: la pagina de una fila trae el movimiento mas reciente', @ok, N'orden del doctor';
-- D-117: el historial exige al menos una cita del doctor con el paciente en estado 2, 5, 6 u 8; con solo una en estado 1 o 3 no se ve nada xd
-- Seis pacientes nuevos, cada uno con una sola cita del doctor @d2_id en el estado indicado (un indice unico permite una activa por paciente y doctor) xd
CREATE TABLE #d117 (estado tinyint NOT NULL PRIMARY KEY, id_paciente int NOT NULL);
DECLARE @e117 tinyint, @n117 int = 0, @pac117 int, @esp117 smallint = (SELECT id_especialidad FROM dbo.doctor WHERE id_doctor = @d2_id),
        @room117 smallint = (SELECT TOP (1) id_consultorio FROM dbo.consultorio ORDER BY id_consultorio), @run117 int = ABS(CHECKSUM(NEWID())) % 100000;
DECLARE @cta117 int = (SELECT TOP (1) id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @rec);
DECLARE c117 CURSOR LOCAL FAST_FORWARD FOR SELECT v FROM (VALUES (CAST(1 AS tinyint)), (3), (2), (5), (6), (8)) AS x(v);
OPEN c117;
FETCH NEXT FROM c117 INTO @e117;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @n117 += 1;
    INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', CONCAT(N'Alcance117e', @e117, N'x', @run117), '1990-01-01');
    SET @pac117 = SCOPE_IDENTITY();
    DECLARE @ini117 datetime2(3) = DATEADD(minute, 30 * @n117, CAST('2096-01-01T16:00:00' AS datetime2(3))), @id117 int;
    INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita, fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    SELECT CONCAT('CIT-2096-', RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6)), @pac117, @d2_id, @esp117, @room117, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
           (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC), @e117, @ini117, DATEADD(minute, 120, @ini117), e.precio_consulta,
           DATEADD(hour, 8, DATEADD(day, -3, @ini117)), @cta117, DATEADD(day, -3, @ini117)
    FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp117;
    SET @id117 = SCOPE_IDENTITY();
    -- Un movimiento de la bitacora por cita (los datos de la cita directo no lo generan) xd
    INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, tipo_actor, id_cuenta_actor)
    SELECT c.id_cita, c.folio, c.id_estado_cita, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 'receptionist', @cta117 FROM dbo.cita AS c WHERE c.id_cita = @id117;
    IF @e117 IN (2, 6)
    BEGIN
        DECLARE @lc117 int, @ev117 bigint, @mo117 decimal(12,2) = (SELECT precio FROM dbo.cita WHERE id_cita = @id117);
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
        VALUES (@id117, '8' + RIGHT('0000000000000000000' + CAST(@id117 AS varchar(19)), 19), @mo117, DATEADD(day, -3, @ini117), DATEADD(hour, -64, @ini117), 'paid');
        SET @lc117 = SCOPE_IDENTITY();
        INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
        VALUES (@lc117, 'p117-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', DATEADD(day, -3, @ini117), DATEADD(day, -3, @ini117));
        SET @ev117 = SCOPE_IDENTITY();
        INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
        VALUES (@lc117, @ev117, 'P117-' + CAST(NEWID() AS varchar(36)), @mo117, DATEADD(day, -3, @ini117), DATEADD(day, -3, @ini117));
    END;
    INSERT INTO #d117 (estado, id_paciente) VALUES (@e117, @pac117);
    FETCH NEXT FROM c117 INTO @e117;
END;
CLOSE c117;
DEALLOCATE c117;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #d117) = 6 AND NOT EXISTS (SELECT 1 FROM #d117 AS x WHERE NOT EXISTS (SELECT 1 FROM dbo.vw_doctor_bitacora_citas AS v WHERE v.patientId = x.id_paciente)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-117 preparacion: seis pacientes con una cita del doctor en los estados 1, 3, 2, 5, 6 y 8, cada uno con movimientos en la bitacora', @ok, N'sin fixture o sin movimientos';
DECLARE @pe tinyint, @pp int;
DECLARE c117b CURSOR LOCAL FAST_FORWARD FOR SELECT estado, id_paciente FROM #d117 ORDER BY estado;
OPEN c117b;
FETCH NEXT FROM c117b INTO @pe, @pp;
WHILE @@FETCH_STATUS = 0
BEGIN
    DELETE FROM #r_doc;
    INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @id_paciente = @pp, @tamano = 100, @total = @t3 OUTPUT;
    SET @ok = CASE WHEN @pe IN (1, 3) THEN CASE WHEN @t3 = 0 AND NOT EXISTS (SELECT 1 FROM #r_doc) THEN 1 ELSE 0 END
                                      ELSE CASE WHEN @t3 > 0 AND EXISTS (SELECT 1 FROM #r_doc) THEN 1 ELSE 0 END END;
    DECLARE @caso117 nvarchar(200) = CONCAT(N'D-117: con solo una cita en estado ', @pe, CASE WHEN @pe IN (1, 3) THEN N' el doctor no ve nada' ELSE N' el doctor ve el historial' END);
    EXEC #verificar @caso117, @ok, N'alcance del historial';
    FETCH NEXT FROM c117b INTO @pe, @pp;
END;
CLOSE c117b;
DEALLOCATE c117b;
-- Una cita en estado 4 (cancelada por el paciente) tampoco abre el historial, aunque el paciente tenga otra en estado 1 xd
DECLARE @p117_1 int = (SELECT id_paciente FROM #d117 WHERE estado = 1);
INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita, fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
SELECT CONCAT('CIT-2096-', RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6)), @p117_1, @d2_id, @esp117, @room117, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
       (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC), 4, DATEADD(day, 1, CAST('2096-01-01T16:00:00' AS datetime2(3))), DATEADD(minute, 120, DATEADD(day, 1, CAST('2096-01-01T16:00:00' AS datetime2(3)))),
       e.precio_consulta, DATEADD(hour, 8, SYSUTCDATETIME()), @cta117, SYSUTCDATETIME()
FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp117;
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @id_paciente = @p117_1, @total = @t3 OUTPUT;
SET @ok = CASE WHEN @t3 = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'D-117: una cita en estado 4 tampoco abre el historial, aunque el paciente tenga otra en estado 1', @ok, N'estado 4 abrio el historial';
-- D-117 usa el estado efectivo (D-91): una cita guardada en 2, ya pasada de inicio + 15 min sin llegada ni receta, es 7 aunque el barrido no haya corrido xd
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', CONCAT(N'Efectivo117x', @run117), '1990-01-01');
DECLARE @p117_ef int = SCOPE_IDENTITY(), @ini117_ef datetime2(3) = '2020-01-06T16:00:00', @id117_ef int;
INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita, fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
SELECT CONCAT('CIT-2020-', RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6)), @p117_ef, @d2_id, @esp117, @room117, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
       (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC), 2, @ini117_ef, DATEADD(minute, 120, @ini117_ef), e.precio_consulta,
       DATEADD(hour, 8, DATEADD(day, -3, @ini117_ef)), @cta117, DATEADD(day, -3, @ini117_ef)
FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp117;
SET @id117_ef = SCOPE_IDENTITY();
INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, tipo_actor, id_cuenta_actor)
SELECT c.id_cita, c.folio, c.id_estado_cita, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 'receptionist', @cta117 FROM dbo.cita AS c WHERE c.id_cita = @id117_ef;
DELETE FROM #r_doc;
INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @d2, @id_paciente = @p117_ef, @tamano = 100, @total = @t3 OUTPUT;
SET @ok = CASE WHEN @t3 = 0 AND NOT EXISTS (SELECT 1 FROM #r_doc)
                    AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @id117_ef) = 2
                    AND EXISTS (SELECT 1 FROM dbo.vw_doctor_bitacora_citas AS v WHERE v.patientId = @p117_ef) THEN 1 ELSE 0 END;
EXEC #verificar N'D-117: una cita guardada en 2 pero ya No acudio en efectivo (D-91) no abre el historial antes del barrido', @ok, N'el estado almacenado abrio el historial';
DROP TABLE #d117;
EXEC #esperar N'51181: ni identificador ni nombre', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''{doc}''', 51181;
EXEC #esperar N'51181: identificador y nombre a la vez', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''{doc}'', @id_paciente = 1, @nombre_paciente = N''Ana Perez''', 51181;
EXEC #esperar N'51181: nombre de menos de tres caracteres', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''{doc}'', @nombre_paciente = N''Al''', 51181;
EXEC #esperar N'51181: nombre en blanco', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''{doc}'', @nombre_paciente = N''   ''', 51181;
EXEC #esperar N'51181: identificador de paciente no positivo', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''{doc}'', @id_paciente = 0', 51181;
EXEC #esperar N'51181: pagina 0 del doctor', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''{doc}'', @id_paciente = 1, @pagina = 0', 51181;
EXEC #esperar N'51022: un administrador no es doctor', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''{adm}'', @id_paciente = 1', 51022;
EXEC #esperar N'51022: un identificador desconocido', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''DOC-ZZZ-99999'', @id_paciente = 1', 51022;
EXEC #esperar N'51009: sin identificador del doctor', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = NULL, @id_paciente = 1', 51009;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.triggers AS t WHERE t.name LIKE N'%doctor%bitacora%' OR t.name LIKE N'%lectura%') THEN 1 ELSE 0 END;
EXEC #verificar N'Rubrica: la lectura del doctor es una vista, sin disparadores nuevos', @ok, N'hay disparadores nuevos';

-- ===== Ticket del paciente (D-113): total ya pagado de servicios y medicamentos xd
-- Independiente de la funcion: servicios con pago en linea o cobrados en una venta finalizada, y lineas de medicamento de ventas finalizadas xd
SET @ok = CASE WHEN NOT EXISTS (
        SELECT 1 FROM dbo.paciente AS p
        WHERE dbo.fn_total_ticket_paciente(p.id_paciente)
              <> ISNULL((SELECT SUM(CAST(ss.cantidad * ss.precio_unitario AS decimal(12,2))) FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
                         WHERE r.id_paciente = p.id_paciente
                           AND (r.id_reserva_servicio IN (SELECT id_reserva_servicio FROM dbo.pago_en_linea WHERE id_reserva_servicio IS NOT NULL)
                                OR ss.id_solicitud_servicio IN (SELECT l.id_solicitud_servicio FROM dbo.linea_venta AS l JOIN dbo.venta AS v ON v.id_venta = l.id_venta WHERE v.estado = 'finalized' AND l.id_solicitud_servicio IS NOT NULL))), 0)
                 + ISNULL((SELECT SUM(CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2))) FROM dbo.linea_venta AS lv JOIN dbo.venta AS v ON v.id_venta = lv.id_venta
                           WHERE v.id_paciente = p.id_paciente AND v.estado = 'finalized' AND lv.id_medicamento IS NOT NULL), 0)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: para cada paciente de la semilla el total es la suma de sus servicios pagados y de sus medicamentos de ventas finalizadas', @ok, N'total distinto de la suma independiente';
DECLARE @tp int = (SELECT TOP (1) p.id_paciente FROM dbo.paciente AS p
                   WHERE EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(p.id_paciente) WHERE kind = 'service') AND EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(p.id_paciente) WHERE kind = 'medication')
                   ORDER BY dbo.fn_total_ticket_paciente(p.id_paciente) DESC, p.id_paciente);
DECLARE @tot_base decimal(12,2) = dbo.fn_total_ticket_paciente(@tp), @filas_base int = (SELECT COUNT(*) FROM dbo.fn_ticket_paciente(@tp));
SET @ok = CASE WHEN @tp IS NOT NULL AND @tot_base > 0 THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: hay un paciente de la semilla con servicios pagados y con medicamentos', @ok, N'sin paciente con ambos';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(@tp) AS t WHERE t.ticketTotal <> @tot_base OR t.lineTotal <> t.quantity * t.unitPrice OR t.reference IS NULL)
              AND (SELECT SUM(lineTotal) FROM dbo.fn_ticket_paciente(@tp)) = @tot_base THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: el desglose lleva el total en cada fila, cada linea es cantidad por precio y la suma de las lineas es el total', @ok, N'desglose';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.fn_ticket_paciente(@tp) WHERE kind = 'medication')
                  = (SELECT COUNT(*) FROM dbo.linea_venta AS lv JOIN dbo.venta AS v ON v.id_venta = lv.id_venta WHERE v.id_paciente = @tp AND v.estado = 'finalized' AND lv.id_medicamento IS NOT NULL)
              AND NOT EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(@tp) AS t WHERE t.kind = 'service' AND NOT EXISTS (SELECT 1 FROM dbo.reserva_servicio AS r WHERE r.folio = t.reference AND r.id_paciente = @tp)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: cada linea de medicamento de una venta finalizada aparece una vez y cada servicio es de una reserva del paciente (un servicio cobrado en caja no se cuenta como medicamento ni dos veces)', @ok, N'filas duplicadas o ajenas';
-- Lo adeudado no cuenta (D-113): un servicio sin pago y una venta en borrador del paciente no cambian ni el total ni el desglose xd
DECLARE @caj_cta int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @caj), @med int = (SELECT TOP (1) id_medicamento FROM dbo.medicamento ORDER BY id_medicamento);
DECLARE @t_serv smallint, @t_nombre nvarchar(80), @t_turno tinyint, @t_lab nvarchar(80), @t_res int, @t_venta int;
SELECT TOP (1) @t_serv = id_servicio, @t_nombre = nombre_servicio_congelado, @t_turno = id_turno_programado, @t_lab = nombre_laboratorio_congelado FROM dbo.solicitud_servicio ORDER BY id_solicitud_servicio;
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cliente_sin_cuenta, id_cuenta_reserva) VALUES ('SRV-2095-000001', 'cashier', @tp, NULL, @caj_cta);
SET @t_res = SCOPE_IDENTITY();
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado, fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento)
VALUES (@t_serv, @t_nombre, @t_res, 2, 77.00, '2095-01-01T21:00:00', '2095-01-01T22:00:00', @t_turno, @t_lab, 'to_perform');
INSERT INTO dbo.venta (id_cuenta_cajero, id_paciente, estado) VALUES (@caj_cta, @tp, 'draft');
SET @t_venta = SCOPE_IDENTITY();
INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, cantidad, precio_unitario) VALUES (@t_venta, 1, @med, 3, 12.50);
SET @ok = CASE WHEN dbo.fn_total_ticket_paciente(@tp) = @tot_base AND (SELECT COUNT(*) FROM dbo.fn_ticket_paciente(@tp)) = @filas_base
              AND NOT EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(@tp) WHERE reference = 'SRV-2095-000001') THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: un servicio sin pago (2 x 77.00) y una linea de venta en borrador (3 x 12.50) no entran al total ya pagado', @ok, N'lo adeudado entro al total';
-- Con pago: el mismo servicio pagado en caja (venta finalizada con su linea de servicio) si entra, una sola vez xd
DECLARE @t_sol int = (SELECT id_solicitud_servicio FROM dbo.solicitud_servicio WHERE id_reserva_servicio = @t_res);
INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_paciente, estado, monto_total, fecha_finalizacion) VALUES ('VTA-2095-000001', @caj_cta, @tp, 'finalized', 154.00, '2095-01-01T20:00:00');
SET @t_venta = SCOPE_IDENTITY();
INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario) VALUES (@t_venta, 1, NULL, @t_serv, @t_sol, 1, 154.00);
SET @ok = CASE WHEN dbo.fn_total_ticket_paciente(@tp) = @tot_base + 154.00 AND (SELECT COUNT(*) FROM dbo.fn_ticket_paciente(@tp) WHERE reference = 'SRV-2095-000001') = 1
              AND NOT EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(@tp) WHERE reference = 'VTA-2095-000001') THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: el servicio cobrado en caja entra una vez por su solicitud (2 x 77.00) y su linea de servicio de la venta no se cuenta otra vez', @ok, N'servicio cobrado en caja';
-- D-118: una venta con la anulacion aprobada sigue en el desglose marcada voided = 1 y no se resta del total mientras P-07 siga abierta xd
DECLARE @anul_total decimal(12,2) = dbo.fn_total_ticket_paciente(@tp), @anul_filas int = (SELECT COUNT(*) FROM dbo.fn_ticket_paciente(@tp));
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(@tp) WHERE voided = 1 AND reference = 'SRV-2095-000001') THEN 1 ELSE 0 END;
EXEC #verificar N'D-118: antes de anular, la fila del servicio cobrado en caja no esta marcada', @ok, N'fila marcada sin anulacion';
INSERT INTO dbo.solicitud_anulacion_venta (id_venta, id_cuenta_solicita, fecha_solicitud, motivo, estado, id_cuenta_decide, fecha_decision, nota_decision)
VALUES (@t_venta, @caj_cta, DATEADD(minute, -5, SYSUTCDATETIME()), N'Duplicidad de cobro de la prueba', 'approved', (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @adm), SYSUTCDATETIME(), N'Aprobada en la prueba');
SET @ok = CASE WHEN dbo.fn_total_ticket_paciente(@tp) = @anul_total AND (SELECT COUNT(*) FROM dbo.fn_ticket_paciente(@tp)) = @anul_filas
              AND (SELECT voided FROM dbo.fn_ticket_paciente(@tp) WHERE reference = 'SRV-2095-000001') = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'D-118: la venta con la anulacion aprobada (servicio cobrado en caja) queda en el desglose marcada voided = 1 y el total no cambia', @ok, N'marca o total';
-- Con la semilla: las lineas de medicamento de las ventas de 007 con la anulacion aprobada salen marcadas, y solo esas; el total sigue incluyendolas xd
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.paciente AS p CROSS APPLY dbo.fn_ticket_paciente(p.id_paciente) AS t WHERE t.voided = 1 AND t.kind = 'medication') > 0
              AND (SELECT COUNT(*) FROM dbo.paciente AS p CROSS APPLY dbo.fn_ticket_paciente(p.id_paciente) AS t WHERE t.voided = 1 AND t.kind = 'medication')
                  = (SELECT COUNT(*) FROM dbo.linea_venta AS lv JOIN dbo.venta AS v ON v.id_venta = lv.id_venta
                     WHERE v.estado = 'finalized' AND v.id_paciente IS NOT NULL AND lv.id_medicamento IS NOT NULL
                       AND (SELECT TOP (1) s.estado FROM dbo.solicitud_anulacion_venta AS s WHERE s.id_venta = v.id_venta ORDER BY s.fecha_solicitud DESC, s.id_solicitud_anulacion_venta DESC) = 'approved') THEN 1 ELSE 0 END;
EXEC #verificar N'D-118: en la semilla hay lineas de medicamento de ventas con la anulacion aprobada y exactamente esas salen marcadas', @ok, N'marcas de la semilla';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.paciente AS p CROSS APPLY dbo.fn_ticket_paciente(p.id_paciente) AS t WHERE t.voided = 1 AND t.ticketTotal <> dbo.fn_total_ticket_paciente(p.id_paciente)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-118: el total de un ticket con ventas anuladas incluye esas lineas (no se resta mientras P-07 siga abierta)', @ok, N'total distinto';
SET @ok = CASE WHEN dbo.fn_total_ticket_paciente(2147483647) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(2147483647)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: un paciente sin compras pagadas da cero y ninguna fila', @ok, N'paciente sin compras';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.fn_ticket_paciente') AND (name LIKE N'%diagn%' OR name LIKE N'%receta%' OR name LIKE N'%hallazg%' OR name LIKE N'%instruc%'))
              AND NOT EXISTS (SELECT 1 FROM sys.parameters WHERE object_id = OBJECT_ID(N'dbo.fn_ticket_paciente') AND name LIKE N'%lectura%') THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: el desglose no trae columnas clinicas y la funcion ya no tiene parametro de lectura', @ok, N'columnas o parametros';
-- Envoltorio: solo el administrador lo emite xd
DELETE FROM #r_tic;
INSERT INTO #r_tic EXEC dbo.usp_ticket_paciente @identificador_administrador = @adm, @id_paciente = @tp;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_tic) = (SELECT COUNT(*) FROM dbo.fn_ticket_paciente(@tp)) AND NOT EXISTS (SELECT 1 FROM #r_tic WHERE ticketTotal <> dbo.fn_total_ticket_paciente(@tp)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-113: el administrador emite el ticket con el desglose y el total', @ok, N'envoltorio del administrador';
EXEC #esperar N'D-113: recepcion no emite el ticket (51040)', N'EXEC dbo.usp_ticket_paciente @identificador_administrador = ''{rec}'', @id_paciente = 1', 51040;
EXEC #esperar N'D-113: caja no emite el ticket (51040)', N'EXEC dbo.usp_ticket_paciente @identificador_administrador = ''{caj}'', @id_paciente = 1', 51040;
EXEC #esperar N'D-113: un doctor no emite el ticket (51040)', N'EXEC dbo.usp_ticket_paciente @identificador_administrador = ''{doc}'', @id_paciente = 1', 51040;
EXEC #esperar N'D-113: sin identificador (51041)', N'EXEC dbo.usp_ticket_paciente @identificador_administrador = NULL, @id_paciente = 1', 51041;
EXEC #esperar N'D-113: paciente no valido (51181)', N'EXEC dbo.usp_ticket_paciente @identificador_administrador = ''{adm}'', @id_paciente = 0', 51181;

-- ===== Permisos de la aplicacion (RN-17; D-51) xd
EXEC #esperar N'Aplicacion: UPDATE sobre bitacora_estado_cita se rechaza', N'UPDATE dbo.bitacora_estado_cita SET motivo = N''x'' WHERE 1 = 0', 229, NULL, 1;
EXEC #esperar N'Aplicacion: DELETE sobre bitacora_estado_cita se rechaza', N'DELETE FROM dbo.bitacora_estado_cita WHERE 1 = 0', 229, NULL, 1;
EXEC #esperar N'Aplicacion: UPDATE sobre bitacora_historial_consulta se rechaza', N'UPDATE dbo.bitacora_historial_consulta SET ip_cliente = NULL WHERE 1 = 0', 229, NULL, 1;
EXEC #esperar N'Aplicacion: DELETE sobre bitacora_historial_consulta se rechaza', N'DELETE FROM dbo.bitacora_historial_consulta WHERE 1 = 0', 229, NULL, 1;
EXEC #esperar N'Aplicacion: UPDATE sobre bitacora_evento_cuenta se rechaza', N'UPDATE dbo.bitacora_evento_cuenta SET id_cuenta_actor = NULL WHERE 1 = 0', 229, NULL, 1;
EXEC #esperar N'Aplicacion: DELETE sobre bitacora_solicitud_servicio se rechaza', N'DELETE FROM dbo.bitacora_solicitud_servicio WHERE 1 = 0', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no hay SELECT directo sobre bitacora_estado_cita', N'SELECT TOP (1) * FROM dbo.bitacora_estado_cita', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no hay SELECT directo sobre bitacora_historial_consulta', N'SELECT TOP (1) * FROM dbo.bitacora_historial_consulta', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no hay SELECT sobre vw_admin_bitacora_estado_cita', N'SELECT TOP (1) * FROM dbo.vw_admin_bitacora_estado_cita', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no hay SELECT sobre vw_admin_bitacora_historial_consulta', N'SELECT TOP (1) * FROM dbo.vw_admin_bitacora_historial_consulta', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no hay SELECT sobre vw_doctor_bitacora_citas', N'SELECT TOP (1) * FROM dbo.vw_doctor_bitacora_citas', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no hay SELECT directo sobre la receta ni su diagnostico', N'SELECT TOP (1) diagnostico FROM dbo.receta', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no ejecuta los ayudantes internos', N'EXEC dbo.usp_validar_filtros_lectura @desde = NULL, @hasta = NULL, @pagina = 1, @tamano = 1, @desde_utc = NULL, @hasta_utc = NULL', 229, NULL, 1;
EXEC #esperar N'Aplicacion: ejecuta usp_listar_bitacora_estado_cita', N'EXEC dbo.usp_listar_bitacora_estado_cita @identificador_administrador = ''{adm}'', @tamano = 1', 0, NULL, 1;
EXEC #esperar N'Aplicacion: ejecuta usp_listar_historial_consulta', N'EXEC dbo.usp_listar_historial_consulta @identificador_administrador = ''{adm}'', @tamano = 1', 0, NULL, 1;
EXEC #esperar N'Aplicacion: aun no ejecuta usp_listar_bitacora_citas_paciente (sin concesion ni ruta hasta que el dueno decida)', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''{doc}'', @id_paciente = {pac}, @tamano = 1', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no lee fn_ticket_paciente', N'SELECT * FROM dbo.fn_ticket_paciente(1)', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no ejecuta usp_ticket_paciente', N'EXEC dbo.usp_ticket_paciente @identificador_administrador = ''{adm}'', @id_paciente = 1', 229, NULL, 1;
EXEC #esperar N'Aplicacion: no ejecuta fn_total_ticket_paciente', N'SELECT dbo.fn_total_ticket_paciente(1)', 229, NULL, 1;
EXEC #esperar N'Aplicacion: lee vw_busqueda_cliente_caja', N'SELECT customerId, fullName FROM dbo.vw_busqueda_cliente_caja', 0, NULL, 1;
-- Cinturon y tirantes del esquema: ni siquiera quien es dueno cambia una fila de bitacora (disparador de solo insercion) xd
EXEC #esperar N'Dueno: UPDATE de una fila de bitacora_estado_cita lo rechaza el disparador (51100)', N'UPDATE dbo.bitacora_estado_cita SET motivo = N''x'' WHERE id_bitacora_estado_cita = (SELECT MIN(id_bitacora_estado_cita) FROM dbo.bitacora_estado_cita)', 51100;
EXEC #esperar N'Dueno: DELETE de una fila de bitacora_historial_consulta lo rechaza el disparador (51100)', N'DELETE FROM dbo.bitacora_historial_consulta WHERE id_bitacora_historial_consulta = (SELECT MIN(id_bitacora_historial_consulta) FROM dbo.bitacora_historial_consulta)', 51100;

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
