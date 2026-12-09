/*
  prueba_administracion_bitacoras_busqueda.sql xd
  Prueba autocontenida de 043_administracion_bitacoras_busqueda.sql (bloque 6; UI-A06, UI-A09, D-120, D-129): bitacora de eventos de cuenta (filtros, pagina,
  total, sin acceso_intentado), busqueda de personas del administrador, vinculos de tutor y registro de cliente sin cuenta, y sus permisos xd
  Crea sus propios datos (prefijo de la corrida; eventos de bitacora en un ano propio de la corrida (2100 a 2899), que es de solo insercion y queda en la copia de prueba) xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_administracion_bitacoras_busqueda.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. No desactiva disparadores
  ni restricciones ni borra filas xd
*/
IF DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb')
BEGIN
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
CREATE TABLE #ctx (k varchar(30) NOT NULL PRIMARY KEY, v nvarchar(400) NULL);
CREATE TABLE #ev (logId bigint, loggedAt datetime2(3), eventType varchar(32), subjectAccount nvarchar(254), subjectRole varchar(20), subjectName nvarchar(300),
                  previousValue nvarchar(100), newValue nvarchar(100), actorType varchar(14), actor nvarchar(254), ip varchar(45), reason nvarchar(300));
CREATE TABLE #pa (patientId int, fullName nvarchar(300), birthDate date, age int, curp char(18), email nvarchar(254), phone varchar(20), hasAccount bit, active bit, isMinor bit);
CREATE TABLE #cl (customerId int, fullName nvarchar(300), birthDate date, age int, phone varchar(20), email nvarchar(254), guardianName nvarchar(300), registeredAt datetime2(3));
CREATE TABLE #vi (linkId int, direction varchar(8), minorPatientId int, minorName nvarchar(300), guardianName nvarchar(300), guardianPatientId int, relationship nvarchar(40),
                  active bit, linkedAt datetime2(3), endedAt datetime2(3), endReason varchar(24));
CREATE TABLE #w1 (customerId int, fullName nvarchar(300), gender varchar(20), birthDate date, age int, phone varchar(20), email nvarchar(254), guardianName nvarchar(300),
                  guardianRelationship nvarchar(40), guardianPhone varchar(20), guardianEmail nvarchar(254), registeredBy varchar(20), registeredAt datetime2(3));
CREATE TABLE #w2 (reservationFolio varchar(20), serviceRequestId int, serviceName nvarchar(80), laboratory nvarchar(80), unitPrice decimal(12,2), quantity smallint,
                  scheduledAt datetime2(3), fulfillment varchar(18), paid bit, resultSummary nvarchar(500));
CREATE TABLE #w3 (folio varchar(20), soldAt datetime2(3), cashierId varchar(20), total decimal(12,2));
GO
CREATE PROCEDURE #verificar @caso nvarchar(200), @cond bit, @detalle nvarchar(300) = N''
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO #res (caso, ok) VALUES (@caso, ISNULL(@cond, 0));
    IF ISNULL(@cond, 0) = 1 PRINT N'OK  ' + @caso;
    ELSE PRINT N'FALLA ' + @caso + N': ' + @detalle;
END;
GO

-- Sustituye {clave} por su valor de #ctx, ejecuta, compara el numero de error esperado (0 = exito) y, si se pide, que el mensaje contenga un texto.
-- @como_app = 1 ejecuta como el usuario de la aplicacion xd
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
DECLARE @run varchar(8) = RIGHT(CONVERT(varchar(20), ABS(CHECKSUM(NEWID()))), 6);
-- Ano propio de la corrida (2100 a 2899) para los eventos: asi correr la prueba dos veces sobre la misma base no suma eventos al periodo xd
DECLARE @y varchar(4) = CAST(2100 + CAST(@run AS int) % 800 AS varchar(4));
DECLARE @usuario sysname = (SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
                            JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id AND r.name = N'rol_portal_paciente'
                            JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id ORDER BY dp.name);
DECLARE @cta_adm int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001');
DECLARE @cta_rec int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
DECLARE @cta_caj int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001');
-- Eventos propios del ano 2088 sobre la cuenta de recepcion y un inicio de sesion fallido sin cuenta (con el texto tecleado) xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, tipo_actor, id_cuenta_actor, motivo, fecha_registro) VALUES
    (@cta_rec, 'deactivated', 'administrator', @cta_adm, CONCAT(N'Motivo ', @run), CONCAT(@y, '-03-01T10:00:00')),
    (@cta_rec, 'reactivated', 'administrator', @cta_adm, CONCAT(N'Motivo ', @run), CONCAT(@y, '-03-02T10:00:00')),
    (@cta_rec, 'password_changed', 'receptionist', @cta_rec, NULL, CONCAT(@y, '-03-03T10:00:00'));
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, acceso_intentado, tipo_actor, fecha_registro)
VALUES (NULL, 'login_failed', CONCAT(N'secreto', @run), 'system', CONCAT(@y, '-03-04T10:00:00'));
-- Un empleado: el evento record_registered lleva id_empleado y ninguna cuenta xd
DECLARE @emp int = (SELECT TOP (1) id_empleado FROM dbo.empleado WHERE id_cuenta_usuario IS NULL ORDER BY id_empleado);
IF @emp IS NULL SET @emp = (SELECT TOP (1) id_empleado FROM dbo.empleado ORDER BY id_empleado);
INSERT INTO dbo.bitacora_evento_cuenta (id_empleado, tipo_evento, tipo_actor, id_cuenta_actor, fecha_registro) VALUES (@emp, 'record_registered', 'receptionist', @cta_rec, CONCAT(@y, '-03-05T10:00:00'));
-- Pacientes propios: un adulto inactivo con telefono con separadores, uno con caracteres especiales y un menor con dos vinculos (uno terminado, uno activo) xd
DECLARE @tutor int = (SELECT TOP (1) t.id_tutor FROM dbo.tutor AS t JOIN dbo.paciente AS p ON p.id_cuenta_usuario = t.id_cuenta_usuario ORDER BY t.id_tutor);
DECLARE @tutor_pac int = (SELECT TOP (1) p.id_paciente FROM dbo.tutor AS t JOIN dbo.paciente AS p ON p.id_cuenta_usuario = t.id_cuenta_usuario WHERE t.id_tutor = @tutor);
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, correo_contacto, telefono, activo)
VALUES (N'Ángela', CONCAT(N'Busq', @run), '1980-01-01', CONCAT(N'busq', @run, N'@contacto.demo'), N'55-9876-5432', 0);
DECLARE @adulto int = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Raro%_[', CONCAT(N'Busq', @run), '1981-01-01');
DECLARE @raro int = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Menor', CONCAT(N'Vinc', @run), DATEADD(year, -8, CAST(SYSUTCDATETIME() AS date)));
DECLARE @menor int = SCOPE_IDENTITY();
DECLARE @cta_tutor int = (SELECT id_cuenta_usuario FROM dbo.tutor WHERE id_tutor = @tutor);
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, fecha_vinculacion, id_cuenta_vincula, fecha_desvinculacion, id_cuenta_desvincula, motivo_fin)
VALUES (@menor, @tutor, N'Madre', 0, CONCAT(@y, '-01-01T10:00:00'), @cta_tutor, CONCAT(@y, '-02-01T10:00:00'), @cta_tutor, 'unlinked');
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, fecha_vinculacion, id_cuenta_vincula)
VALUES (@menor, @tutor, N'Madre', 1, CONCAT(@y, '-03-01T10:00:00'), @cta_tutor);
-- Un cliente sin cuenta y un paciente con su mismo nombre (D-129: nunca se unen) xd
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, genero, fecha_nacimiento, telefono, id_cuenta_registro)
VALUES (N'Walkin', CONCAT(N'Mismo', @run), 'female', '1990-01-01', N'55 1111 2222', @cta_rec);
DECLARE @cli int = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Walkin', CONCAT(N'Mismo', @run), '1990-01-01');
DECLARE @pac_mismo int = SCOPE_IDENTITY();
-- Una venta finalizada del cliente, con su linea (monto = suma de lineas) xd
INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_cliente_sin_cuenta, estado, monto_total, fecha_finalizacion)
VALUES (CONCAT('VTA-2088-', RIGHT(CONCAT('000000', CAST(@run AS int) % 1000000), 6)), @cta_caj, @cli, 'finalized', 55.00, DATEADD(minute, -1, SYSUTCDATETIME()));
INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, cantidad, precio_unitario)
SELECT SCOPE_IDENTITY(), 1, (SELECT TOP (1) id_medicamento FROM dbo.medicamento WHERE es_antibiotico = 0 ORDER BY id_medicamento), 1, 55.00;
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, genero, fecha_nacimiento, correo_contacto, id_cuenta_registro)
VALUES (N'Otro', CONCAT(N'Cliente', @run), 'male', '1991-01-01', CONCAT(N'otro', @run, N'@correo.demo'), @cta_rec);
DECLARE @cli2 int = SCOPE_IDENTITY();
INSERT INTO #ctx (k, v) VALUES ('adm', 'ADM-00001'), ('rec', 'REC-00001'), ('caj', 'CAJ-00001'), ('usuario_app', @usuario), ('run', @run), ('y', @y),
    ('adulto', CAST(@adulto AS nvarchar(10))), ('raro', CAST(@raro AS nvarchar(10))), ('menor', CAST(@menor AS nvarchar(10))), ('tutor_pac', CAST(@tutor_pac AS nvarchar(10))),
    ('cli', CAST(@cli AS nvarchar(10))), ('cli2', CAST(@cli2 AS nvarchar(10))), ('pac_mismo', CAST(@pac_mismo AS nvarchar(10))), ('emp', CAST(@emp AS nvarchar(10)));
DECLARE @ok bit = CASE WHEN @usuario IS NOT NULL AND @cta_adm IS NOT NULL AND @cta_rec IS NOT NULL AND @cta_caj IS NOT NULL AND @tutor IS NOT NULL AND @tutor_pac IS NOT NULL AND @emp IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: usuario de la aplicacion, cuentas, un tutor con cuenta y un empleado', @ok, N'faltan datos de la semilla';
GO

-- ===== Eventos de cuenta xd
DECLARE @ok bit, @total int, @n int, @larga nvarchar(300) = REPLICATE(N'a', 255), @y varchar(4) = (SELECT v FROM #ctx WHERE k = 'y');
DECLARE @d1 date = CONCAT(@y, '-03-01'), @d4 date = CONCAT(@y, '-03-04'), @d5 date = CONCAT(@y, '-03-05'), @d31 date = CONCAT(@y, '-03-31');
EXEC #esperar N'Eventos: un no administrador da 51040', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = ''{rec}'', @total = @t OUTPUT;', 51040, NULL, 1;
EXEC #esperar N'Eventos: sin identificador da 51041', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = NULL, @total = @t OUTPUT;', 51041, NULL, 1;
EXEC #esperar N'Eventos: un periodo invertido da 51180', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = ''{adm}'', @desde = ''{y}-03-05'', @hasta = ''{y}-03-01'', @total = @t OUTPUT;', 51180, NULL, 1;
EXEC #esperar N'Eventos: una pagina de 0 da 51181', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = ''{adm}'', @pagina = 0, @total = @t OUTPUT;', 51181, NULL, 1;
EXEC #esperar N'Eventos: un tamano de 101 da 51181', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = ''{adm}'', @tamano = 101, @total = @t OUTPUT;', 51181, NULL, 1;
EXEC #esperar N'Eventos: un tipo con mayuscula da 51181', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = ''{adm}'', @tipo_evento = ''Login'', @total = @t OUTPUT;', 51181, NULL, 1;
INSERT INTO #ctx (k, v) VALUES ('larga', @larga);
EXEC #esperar N'Eventos: una cuenta de mas de 254 caracteres da 51181', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = ''{adm}'', @cuenta = N''{larga}'', @total = @t OUTPUT;', 51181, NULL, 1;
DELETE FROM #ev;
INSERT INTO #ev EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = 'ADM-00001', @desde = @d1, @hasta = @d31, @total = @total OUTPUT;
SET @ok = CASE WHEN @total = 5 AND (SELECT COUNT(*) FROM #ev) = 5 THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: el periodo trae los cinco propios con el total', @ok, N'total o conteo distinto de 5';
SET @ok = CASE WHEN (SELECT TOP (1) eventType FROM #ev) = 'record_registered' AND (SELECT TOP (1) logId FROM #ev) = (SELECT TOP (1) logId FROM #ev ORDER BY loggedAt DESC) THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: la primera fila devuelta es la mas reciente', @ok, N'el orden no es descendente';
DELETE FROM #ev;
INSERT INTO #ev EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = 'ADM-00001', @desde = @d1, @hasta = @d31, @pagina = 2, @tamano = 2, @total = @total OUTPUT;
SET @ok = CASE WHEN @total = 5 AND (SELECT COUNT(*) FROM #ev) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: la pagina 2 de tamano 2 trae dos filas y el total sigue en 5', @ok, N'paginacion distinta';
DELETE FROM #ev;
INSERT INTO #ev EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = 'ADM-00001', @desde = @d1, @hasta = @d31, @tipo_evento = 'deactivated', @total = @total OUTPUT;
SET @ok = CASE WHEN @total = 1 AND (SELECT COUNT(*) FROM #ev) = 1 AND (SELECT TOP (1) actor FROM #ev) = 'ADM-00001' AND (SELECT TOP (1) actorType FROM #ev) = 'administrator'
                AND (SELECT TOP (1) subjectRole FROM #ev) = 'receptionist' AND (SELECT TOP (1) subjectAccount FROM #ev) = 'REC-00001' THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: el filtro por tipo trae un solo evento con actor, rol y cuenta sujeto', @ok, N'filtro por tipo distinto';
DELETE FROM #ev;
INSERT INTO #ev EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = 'ADM-00001', @desde = @d1, @hasta = @d31, @cuenta = N'rec-00001', @total = @total OUTPUT;
SET @n = @total;
DECLARE @correo nvarchar(254) = (SELECT correo_acceso FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
DELETE FROM #ev;
IF @correo IS NOT NULL INSERT INTO #ev EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = 'ADM-00001', @desde = @d1, @hasta = @d31, @cuenta = @correo, @total = @total OUTPUT;
SET @ok = CASE WHEN @n = 3 AND (@correo IS NULL OR @total = 3) THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: la cuenta exacta por identificador (sin importar mayusculas) o por correo de acceso trae sus tres eventos', @ok, N'conteo distinto de 3';
DELETE FROM #ev;
INSERT INTO #ev EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = 'ADM-00001', @desde = @d1, @hasta = @d31, @cuenta = N'REC-0000', @total = @total OUTPUT;
SET @ok = CASE WHEN @total = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: la cuenta es exacta, un prefijo no coincide', @ok, N'un prefijo trajo eventos';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = ''ADM-00001''', NULL, 0) WHERE name = N'acceso_intentado')
                AND (SELECT COUNT(*) FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = ''ADM-00001''', NULL, 0)) = 12 THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: el conjunto tiene 12 columnas y ninguna es acceso_intentado', @ok, N'columnas distintas';
DELETE FROM #ev;
INSERT INTO #ev EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = 'ADM-00001', @desde = @d4, @hasta = @d4, @total = @total OUTPUT;
SET @ok = CASE WHEN @total = 1 AND (SELECT TOP (1) eventType FROM #ev) = 'login_failed' AND (SELECT TOP (1) subjectAccount FROM #ev) IS NULL
                AND NOT EXISTS (SELECT 1 FROM #ev WHERE CONCAT(ISNULL(previousValue, N''), ISNULL(newValue, N''), ISNULL(reason, N''), ISNULL(subjectName, N''), ISNULL(actor, N'')) LIKE N'%secreto%') THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: un inicio de sesion fallido sale sin cuenta y sin el texto tecleado', @ok, N'se filtro el texto tecleado';
DELETE FROM #ev;
INSERT INTO #ev EXEC dbo.usp_listar_bitacora_eventos_cuenta @identificador_administrador = 'ADM-00001', @desde = @d5, @hasta = @d5, @total = @total OUTPUT;
DECLARE @nom nvarchar(300) = (SELECT CONCAT(e.nombre, N' ', e.apellido_paterno, CASE WHEN e.apellido_materno IS NULL THEN N'' ELSE N' ' + e.apellido_materno END)
                              FROM dbo.empleado AS e WHERE e.id_empleado = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'emp'));
SET @ok = CASE WHEN (SELECT TOP (1) subjectName FROM #ev) = @nom AND @nom IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Eventos: el nombre del sujeto de record_registered sale de id_empleado', @ok, N'el nombre no coincide';
EXEC #esperar N'Eventos: la bitacora es de solo insercion (UPDATE y DELETE rechazados a la aplicacion)', N'UPDATE dbo.bitacora_evento_cuenta SET motivo = N''x'' WHERE tipo_evento = ''deactivated'' AND fecha_registro >= ''{y}-01-01'' AND fecha_registro < ''{y}-12-31'';', 229, NULL, 1;
GO

-- ===== Busqueda de personas xd
DECLARE @ok bit, @run varchar(8) = (SELECT v FROM #ctx WHERE k = 'run'), @adulto int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'adulto'), @raro int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'raro');
DECLARE @t nvarchar(200), @c nvarchar(300) = REPLICATE(N'a', 101);
INSERT INTO #ctx (k, v) VALUES ('larga101', @c);
EXEC #esperar N'Busqueda: un no administrador da 51040', N'EXEC dbo.usp_buscar_personas_admin @identificador_administrador = ''{rec}'', @texto = N''abc'';', 51040, NULL, 1;
EXEC #esperar N'Busqueda: un texto de 1 caracter da 51181', N'EXEC dbo.usp_buscar_personas_admin @identificador_administrador = ''{adm}'', @texto = N''a'';', 51181, NULL, 1;
EXEC #esperar N'Busqueda: un texto de solo espacios da 51181', N'EXEC dbo.usp_buscar_personas_admin @identificador_administrador = ''{adm}'', @texto = N''    '';', 51181, NULL, 1;
EXEC #esperar N'Busqueda: un texto de 101 caracteres da 51181', N'EXEC dbo.usp_buscar_personas_admin @identificador_administrador = ''{adm}'', @texto = N''{larga101}'';', 51181, NULL, 1;
-- Por nombre sin acentos ni mayusculas, incluso un paciente inactivo xd
SET @t = CONCAT(N'angela busq', @run);
DELETE FROM #pa; DELETE FROM #cl;
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @t, @conjunto = 1;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #pa) = 1 AND (SELECT TOP (1) patientId FROM #pa) = @adulto AND (SELECT TOP (1) active FROM #pa) = 0
                AND (SELECT TOP (1) hasAccount FROM #pa) = 0 AND (SELECT TOP (1) isMinor FROM #pa) = 0 AND (SELECT TOP (1) age FROM #pa) >= 18 THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: por nombre sin acentos ni mayusculas encuentra al paciente inactivo con sus columnas', @ok, N'no lo encontro';
-- Correo de contacto, telefono con separadores, CURP por prefijo xd
DELETE FROM #pa;
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = N'9876 5432', @conjunto = 1;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pa WHERE patientId = @adulto) THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: los digitos del telefono (con espacios) encuentran el telefono guardado con guiones', @ok, N'no lo encontro por telefono';
DELETE FROM #pa;
SET @t = CONCAT(N'busq', @run, N'@contacto');
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @t, @conjunto = 1;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #pa) = 1 AND (SELECT TOP (1) patientId FROM #pa) = @adulto THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: el correo de contacto encuentra al paciente sin cuenta', @ok, N'no lo encontro por correo de contacto';
DECLARE @curp char(18), @pid int, @acc nvarchar(254), @pid2 int;
SELECT TOP (1) @curp = p.curp, @pid = p.id_paciente FROM dbo.paciente AS p WHERE p.curp IS NOT NULL ORDER BY p.id_paciente;
SELECT TOP (1) @acc = cu.correo_acceso, @pid2 = p.id_paciente FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario WHERE cu.correo_acceso IS NOT NULL ORDER BY p.id_paciente;
DELETE FROM #pa; SET @t = LOWER(LEFT(@curp, 12));
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @t, @conjunto = 1;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pa WHERE patientId = @pid) THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: un prefijo de CURP (en minusculas) encuentra al paciente', @ok, N'no lo encontro por CURP';
DELETE FROM #pa;
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @acc, @conjunto = 1;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pa WHERE patientId = @pid2 AND hasAccount = 1 AND email = @acc) THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: el correo de acceso encuentra al paciente con cuenta y lo devuelve como correo', @ok, N'no lo encontro por correo de acceso';
-- Caracteres especiales literales xd
DELETE FROM #pa;
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = N'Raro%_[', @conjunto = 1;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pa WHERE patientId = @raro) AND NOT EXISTS (SELECT 1 FROM #pa WHERE fullName NOT LIKE N'Raro[%][_][[]%') THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: %, _ y [ se buscan literalmente (solo nombres que empiezan con esos caracteres)', @ok, N'trajo otras filas o ninguna';
DELETE FROM #pa;
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = N'%%', @conjunto = 1;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #pa) THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: "%%" no es un comodin (no trae todos los pacientes)', @ok, N'trajo filas';
-- Nunca por el numero interno: se busca el id de un paciente cuyo telefono, nombre y correo no lo contienen xd
DECLARE @id_sin int, @idtxt nvarchar(20);
SELECT TOP (1) @id_sin = p.id_paciente FROM dbo.paciente AS p LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario
WHERE p.id_paciente >= 10 AND p.id_paciente < 100 AND ISNULL(p.telefono, N'') NOT LIKE N'%' + CAST(p.id_paciente AS nvarchar(10)) + N'%'
  AND CONCAT(p.nombre, N' ', p.apellido_paterno, N' ', p.apellido_materno) NOT LIKE N'%' + CAST(p.id_paciente AS nvarchar(10)) + N'%'
  AND ISNULL(p.curp, N'') NOT LIKE CAST(p.id_paciente AS nvarchar(10)) + N'%'
  AND ISNULL(p.correo_contacto, N'') NOT LIKE N'%' + CAST(p.id_paciente AS nvarchar(10)) + N'%' AND ISNULL(cu.correo_acceso, N'') NOT LIKE N'%' + CAST(p.id_paciente AS nvarchar(10)) + N'%'
ORDER BY p.id_paciente;
SET @idtxt = CAST(@id_sin AS nvarchar(20));
DELETE FROM #pa;
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @idtxt, @conjunto = 1;
SET @ok = CASE WHEN @id_sin IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #pa WHERE patientId = @id_sin) THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: el numero interno de un paciente no lo encuentra', @ok, N'lo encontro por su numero interno';
GO
DECLARE @ok bit, @run varchar(8) = (SELECT v FROM #ctx WHERE k = 'run'), @cli int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'cli'), @cli2 int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'cli2');
DECLARE @pac_mismo int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'pac_mismo'), @t nvarchar(200) = CONCAT(N'walkin mismo', @run), @n int;
-- Clientes sin cuenta (segundo conjunto): por nombre, por telefono y por correo; el paciente con el mismo nombre va solo en el primero xd
INSERT INTO #cl EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @t, @conjunto = 2;
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @t, @conjunto = 1;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #cl) = 1 AND (SELECT TOP (1) customerId FROM #cl) = @cli AND (SELECT TOP (1) guardianName FROM #cl) IS NULL
                AND (SELECT COUNT(*) FROM #pa WHERE patientId = @pac_mismo) = 1 AND NOT EXISTS (SELECT 1 FROM #pa WHERE patientId = @cli AND fullName <> (SELECT fullName FROM #cl)) THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: el cliente sin cuenta y el paciente del mismo nombre salen en conjuntos distintos', @ok, N'no se separaron';
DELETE FROM #cl;
INSERT INTO #cl EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = N'1111-2222', @conjunto = 2;
SET @n = (SELECT COUNT(*) FROM #cl WHERE customerId = @cli);
DELETE FROM #cl;
SET @t = CONCAT(N'OTRO', @run, N'@CORREO');
INSERT INTO #cl EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @t, @conjunto = 2;
SET @ok = CASE WHEN @n = 1 AND (SELECT COUNT(*) FROM #cl WHERE customerId = @cli2) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: el telefono y el correo de contacto encuentran al cliente sin cuenta', @ok, N'no lo encontro';
EXEC #esperar N'Busqueda: un conjunto 3 da 51181', N'EXEC dbo.usp_buscar_personas_admin @identificador_administrador = ''{adm}'', @texto = N''abc'', @conjunto = 3;', 51181, NULL, 1;
-- Sin conjunto: los dos conjuntos salen y la ejecucion no falla xd
EXEC #esperar N'Busqueda: sin @conjunto el procedimiento responde (los dos conjuntos)', N'EXEC dbo.usp_buscar_personas_admin @identificador_administrador = ''{adm}'', @texto = N''walkin'';', 0, NULL, 1;
-- Topa en 20: 21 pacientes con el mismo apellido propio xd
DECLARE @i int = 1;
WHILE @i <= 21
BEGIN
    INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (CONCAT(N'Tope', @i), CONCAT(N'Topado', @run), '1970-01-01');
    SET @i += 1;
END;
DELETE FROM #pa;
SET @t = CONCAT(N'Topado', @run);
INSERT INTO #pa EXEC dbo.usp_buscar_personas_admin @identificador_administrador = 'ADM-00001', @texto = @t, @conjunto = 1;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #pa) = 20 AND (SELECT TOP (1) fullName FROM #pa ORDER BY fullName) LIKE N'Tope1 %' THEN 1 ELSE 0 END;
EXEC #verificar N'Busqueda: topa en 20 filas por conjunto, ordenadas por nombre', @ok, N'no son 20';
GO

-- ===== Vinculos de tutor xd
DECLARE @ok bit, @menor int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'menor'), @tutor_pac int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'tutor_pac'), @n int;
EXEC #esperar N'Vinculos: un no administrador da 51040', N'EXEC dbo.usp_vinculos_tutor_admin @identificador_administrador = ''{rec}'', @id_paciente = {menor};', 51040, NULL, 1;
EXEC #esperar N'Vinculos: un identificador menor que 1 da 51181', N'EXEC dbo.usp_vinculos_tutor_admin @identificador_administrador = ''{adm}'', @id_paciente = 0;', 51181, NULL, 1;
EXEC #esperar N'Vinculos: un paciente inexistente da 51242', N'EXEC dbo.usp_vinculos_tutor_admin @identificador_administrador = ''{adm}'', @id_paciente = 2147483647;', 51242, NULL, 1;
INSERT INTO #vi EXEC dbo.usp_vinculos_tutor_admin @identificador_administrador = 'ADM-00001', @id_paciente = @menor;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #vi) = 2 AND (SELECT COUNT(*) FROM #vi WHERE direction = 'guardian') = 2
                AND (SELECT TOP (1) active FROM #vi) = 1 AND (SELECT COUNT(*) FROM #vi WHERE active = 0 AND endReason = 'unlinked' AND endedAt IS NOT NULL) = 1
                AND (SELECT COUNT(*) FROM #vi WHERE guardianPatientId = @tutor_pac AND relationship = N'Madre') = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Vinculos: un menor con un tutor activo y uno terminado da dos filas guardian, el activo primero', @ok, N'filas distintas';
DELETE FROM #vi;
INSERT INTO #vi EXEC dbo.usp_vinculos_tutor_admin @identificador_administrador = 'ADM-00001', @id_paciente = @tutor_pac;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #vi WHERE direction = 'minor' AND minorPatientId = @menor AND active = 1) AND EXISTS (SELECT 1 FROM #vi WHERE direction = 'minor' AND minorPatientId = @menor AND active = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'Vinculos: el tutor con cuenta ve a sus menores como minor, activo y terminado', @ok, N'no aparecen los menores';
DELETE FROM #vi;
DECLARE @adulto int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'adulto');
INSERT INTO #vi EXEC dbo.usp_vinculos_tutor_admin @identificador_administrador = 'ADM-00001', @id_paciente = @adulto;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #vi) THEN 1 ELSE 0 END;
EXEC #verificar N'Vinculos: un paciente sin vinculos da cero filas', @ok, N'trajo filas';
GO

-- ===== Registro de cliente sin cuenta xd
DECLARE @ok bit, @cli int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'cli'), @cli2 int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'cli2'), @run varchar(8) = (SELECT v FROM #ctx WHERE k = 'run');
EXEC #esperar N'Registro: un no administrador da 51040', N'EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = ''{rec}'', @id_cliente_sin_cuenta = {cli};', 51040, NULL, 1;
EXEC #esperar N'Registro: un identificador menor que 1 da 51181', N'EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = ''{adm}'', @id_cliente_sin_cuenta = 0;', 51181, NULL, 1;
EXEC #esperar N'Registro: un cliente inexistente da 51360', N'EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = ''{adm}'', @id_cliente_sin_cuenta = 2147483647;', 51360, NULL, 1;
EXEC #esperar N'Registro: un conjunto 4 da 51181', N'EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = ''{adm}'', @id_cliente_sin_cuenta = {cli}, @conjunto = 4;', 51181, NULL, 1;
EXEC #esperar N'Registro: sin @conjunto salen los tres conjuntos sin error', N'EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = ''{adm}'', @id_cliente_sin_cuenta = {cli};', 0, NULL, 1;
INSERT INTO #w1 EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = 'ADM-00001', @id_cliente_sin_cuenta = @cli, @conjunto = 1;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #w1) = 1 AND (SELECT TOP (1) fullName FROM #w1) = CONCAT(N'Walkin Mismo', @run) AND (SELECT TOP (1) gender FROM #w1) = 'female'
                AND (SELECT TOP (1) registeredBy FROM #w1) = 'REC-00001' AND (SELECT TOP (1) guardianName FROM #w1) IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: el encabezado trae nombre, genero, quien lo registro y ningun tutor', @ok, N'encabezado distinto';
INSERT INTO #w3 EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = 'ADM-00001', @id_cliente_sin_cuenta = @cli, @conjunto = 3;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #w3) = 1 AND (SELECT TOP (1) total FROM #w3) = 55.00 AND (SELECT TOP (1) cashierId FROM #w3) = 'CAJ-00001' THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: las ventas finalizadas son solo las de ese cliente', @ok, N'ventas distintas';
DELETE FROM #w3;
INSERT INTO #w3 EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = 'ADM-00001', @id_cliente_sin_cuenta = @cli2, @conjunto = 3;
INSERT INTO #w2 EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = 'ADM-00001', @id_cliente_sin_cuenta = @cli2, @conjunto = 2;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #w3) AND NOT EXISTS (SELECT 1 FROM #w2) THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: otro cliente sin compras trae sus conjuntos 2 y 3 vacios (nada de otro cliente ni de un paciente del mismo nombre)', @ok, N'trajo filas ajenas';
-- Servicios del cliente de la semilla con servicios: el pago coincide con fn_pago_solicitud xd
DECLARE @seed int = (SELECT TOP (1) rs.id_cliente_sin_cuenta FROM dbo.reserva_servicio AS rs WHERE rs.id_cliente_sin_cuenta IS NOT NULL ORDER BY rs.id_cliente_sin_cuenta);
DELETE FROM #w2;
IF @seed IS NOT NULL INSERT INTO #w2 EXEC dbo.usp_registro_cliente_sin_cuenta_admin @identificador_administrador = 'ADM-00001', @id_cliente_sin_cuenta = @seed, @conjunto = 2;
SET @ok = CASE WHEN @seed IS NOT NULL AND EXISTS (SELECT 1 FROM #w2)
                AND NOT EXISTS (SELECT 1 FROM #w2 AS w CROSS APPLY dbo.fn_pago_solicitud(w.serviceRequestId) AS pg WHERE pg.pagada <> w.paid)
                AND (SELECT COUNT(*) FROM #w2) = (SELECT COUNT(*) FROM dbo.reserva_servicio AS rs JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = rs.id_reserva_servicio WHERE rs.id_cliente_sin_cuenta = @seed) THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: los servicios del cliente coinciden uno a uno con sus solicitudes y paid con fn_pago_solicitud', @ok, N'servicios o pago distintos';
GO

-- ===== Permisos y objetos xd
DECLARE @ok bit;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.database_permissions AS dp JOIN sys.database_principals AS r ON r.principal_id = dp.grantee_principal_id AND r.name = N'rol_portal_paciente'
                     WHERE dp.class = 1 AND dp.permission_name = N'EXECUTE' AND dp.state = 'G'
                       AND dp.major_id IN (OBJECT_ID(N'dbo.usp_listar_bitacora_eventos_cuenta'), OBJECT_ID(N'dbo.usp_buscar_personas_admin'), OBJECT_ID(N'dbo.usp_vinculos_tutor_admin'), OBJECT_ID(N'dbo.usp_registro_cliente_sin_cuenta_admin'))) = 4 THEN 1 ELSE 0 END;
EXEC #verificar N'Permisos: EXECUTE concedido al rol de la aplicacion en los cuatro procedimientos', @ok, N'falta un permiso';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.database_permissions AS dp JOIN sys.database_principals AS r ON r.principal_id = dp.grantee_principal_id AND r.name = N'rol_portal_paciente'
                                WHERE dp.class = 1 AND dp.permission_name IN (N'SELECT', N'INSERT', N'UPDATE', N'DELETE') AND dp.state = 'G'
                                  AND dp.major_id IN (OBJECT_ID(N'dbo.bitacora_evento_cuenta'), OBJECT_ID(N'dbo.cliente_sin_cuenta'), OBJECT_ID(N'dbo.paciente_tutor'), OBJECT_ID(N'dbo.tutor'))) THEN 1 ELSE 0 END;
EXEC #verificar N'Permisos: la aplicacion no tiene permiso de tabla sobre las bitacoras de cuenta, clientes sin cuenta ni tutores (D-51)', @ok, N'hay un permiso de tabla';
EXEC #esperar N'Permisos: SELECT directo a la bitacora de eventos de cuenta rechazado a la aplicacion', N'SELECT TOP (1) * FROM dbo.bitacora_evento_cuenta;', 229, NULL, 1;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.sql_modules AS m JOIN sys.objects AS o ON o.object_id = m.object_id
                                WHERE o.name IN (N'usp_buscar_personas_admin', N'usp_vinculos_tutor_admin', N'usp_registro_cliente_sin_cuenta_admin', N'usp_listar_bitacora_eventos_cuenta')
                                  AND (m.definition LIKE N'%INSERT %' OR m.definition LIKE N'%UPDATE %' OR m.definition LIKE N'%DELETE %')) THEN 1 ELSE 0 END;
EXEC #verificar N'Los cuatro procedimientos son de solo lectura (ningun INSERT, UPDATE ni DELETE)', @ok, N'uno escribe';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.sql_modules AS m WHERE (m.uses_quoted_identifier = 0 OR m.uses_ansi_nulls = 0)) THEN 1 ELSE 0 END;
EXEC #verificar N'QUOTED_IDENTIFIER y ANSI_NULLS: ningun modulo de la base se guardo con ellos apagados', @ok, N'hay modulos con las opciones apagadas';
GO

-- ===== Resumen xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallan int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total, N' casos, ', @fallan, N' FALLA');
IF @fallan > 0 RAISERROR(N'Hubo casos con FALLA.', 16, 1);
GO
