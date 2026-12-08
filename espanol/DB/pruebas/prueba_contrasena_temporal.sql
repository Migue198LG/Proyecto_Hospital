/*
  prueba_contrasena_temporal.sql xd
  Prueba autocontenida de la contrasena temporal nueva (040_contrasena_temporal.sql; D-136, D-149, D-150; SPEC-009/CA-25 en adelante) xd
  Crea sus propias filas con un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_contrasena_temporal.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. Deja sus filas en esa copia; la bitacora es de solo
  insercion y la prueba no desactiva disparadores ni restricciones xd
  Los numeros de error salen de la tabla #cod; ningun caso escribe un numero literal (salvo el 229 de permiso denegado, que es de SQL Server) xd
  Las fotografias demuestran que un rechazo no escribe nada en cuentas, sesiones, bitacora, personas y citas xd
  Hallazgo de Diego (2026-12-08), permanente aqui: un paciente que registra recepcion con contrasena temporal debe iniciar sesion con mustChangePassword = 1
  (D-136, D-149, D-150); el caso del actor de la sesion no puede capturar su resultado (dos conjuntos de forma distinta), asi que comprueba la columna
  mustChangePassword en la definicion de usp_leer_actor_sesion y el valor de la marca de la cuenta con sesion abierta; el servidor lo prueba de punta a punta xd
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
CREATE TABLE #cod (nombre varchar(40) NOT NULL PRIMARY KEY, numero int NOT NULL);
-- Valores de la corrida que los lotes dinamicos reciben como [[nombre]] xd
CREATE TABLE #k (nombre varchar(40) NOT NULL PRIMARY KEY, valor nvarchar(400) NOT NULL);
INSERT INTO #cod (nombre, numero) VALUES
    ('VALIDATION_ERROR', 51009), ('AGENDA_BUSY', 51010), ('DOCTOR_OR_SPECIALTY_INACTIVE', 51008), ('SESSION_INVALID', 51075), ('EMAIL_TAKEN', 51078),
    ('ACCOUNT_ACTION_NOT_ALLOWED', 51079), ('ACCOUNT_STATE_UNCHANGED', 51080), ('ACCOUNT_NOT_FOUND', 51081), ('INTERNAL_ERROR', 51083),
    ('CURP_TAKEN', 51060), ('CURP_FORMER_LINKED_MINOR', 51061), ('REGISTRATION_UNDER_18', 51062), ('CURP_RECORD_WITHOUT_ACCOUNT', 51063),
    ('STAFF_DUPLICATE', 51064), ('PATIENT_ALREADY_REGISTERED', 51065), ('DOCTOR_DEACTIVATION_BLOCKED', 51066), ('TECHNICIAN_LABORATORY_INVALID', 51067),
    ('IDENTIFIER_SEQUENCE_EXHAUSTED', 51068), ('PATIENT_RECORD_NOT_FOUND', 51242), ('PASSWORD_STALE', 51077), ('TEMPORARY_PASSWORD_ACCOUNT_INACTIVE', 51290);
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

-- Sustituye [[nombre]] por su valor xd
CREATE PROCEDURE #sub @t nvarchar(max) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @t = REPLACE(@t, N'[[' + nombre + N']]', valor) FROM #k;
    -- Las expresiones doble llave no pueden ir como argumento de un EXEC: se suben a variables nvarchar(4000) al principio del lote xd
    DECLARE @i int = CHARINDEX(N'{{', @t), @j int, @n int = 0, @pre nvarchar(max) = N'', @expr nvarchar(max);
    WHILE @i > 0
    BEGIN
        SET @j = CHARINDEX(N'}}', @t, @i);
        SET @expr = SUBSTRING(@t, @i + 2, @j - @i - 2);
        SET @n += 1;
        SET @pre += N'DECLARE @v' + CAST(@n AS nvarchar(3)) + N' nvarchar(4000) = ' + @expr + N'; ';
        SET @t = STUFF(@t, @i, @j - @i + 2, N'@v' + CAST(@n AS nvarchar(3)));
        SET @i = CHARINDEX(N'{{', @t);
    END;
    SET @t = @pre + @t;
END;
GO

-- Ejecuta un lote y compara el error obtenido con el esperado (0 = exito); el mensaje del error queda en #ult xd
CREATE TABLE #ult (numero int NOT NULL, mensaje nvarchar(2048) NULL);
-- Resultado de la ultima emision (un solo conjunto) xd
CREATE TABLE #emi (accountId int NOT NULL, role varchar(20) NOT NULL, identifier nvarchar(20) NULL, issuedAt datetime2(3) NOT NULL, revokedSessions int NOT NULL);
GO
CREATE PROCEDURE #c @caso nvarchar(200), @esperado int, @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @t nvarchar(max) = @sql, @r nvarchar(10) = (SELECT valor FROM #k WHERE nombre = 'run');
    SET @t = N'DECLARE @tREC binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-REC''), @tADM binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-ADM''), '
        + N'@tCAJ binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-CAJ''), @tDOC binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-DOC''), '
        + N'@tNO binary(32) = HASHBYTES(''SHA2_256'', N''tok16-nunca-existio''), '
        + N'@tREV binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-REV''); ' + @t;
    EXEC #sub @t OUTPUT;
    BEGIN TRY
        EXEC sys.sp_executesql @t;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    DELETE FROM #ult;
    INSERT INTO #ult VALUES (@n, @msg);
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @ok, @msg;
END;
GO
CREATE PROCEDURE #cn @caso nvarchar(200), @nombre varchar(40), @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @esp int = (SELECT numero FROM #cod WHERE nombre = @nombre);
    EXEC #c @caso, @esp, @sql;
END;
GO
-- Comprueba una condicion T-SQL xd
CREATE PROCEDURE #q @caso nvarchar(200), @cond nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @r bit = 0, @t nvarchar(max) = N'SET @r = CASE WHEN ' + @cond + N' THEN 1 ELSE 0 END;';
    EXEC #sub @t OUTPUT;
    BEGIN TRY
        EXEC sys.sp_executesql @t, N'@r bit OUTPUT', @r = @r OUTPUT;
    END TRY
    BEGIN CATCH
        PRINT N'  (error de la condicion: ' + ERROR_MESSAGE() + N')';
        SET @r = 0;
    END CATCH;
    EXEC #verificar @caso, @r, @cond;
END;
GO

-- Fotografia: una fila por cada fila de cada tabla, con el SHA-256 de su XML completo xd
CREATE TABLE #snap (nombre varchar(30) NOT NULL, tabla varchar(30) NOT NULL, h binary(32) NOT NULL);
GO
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #snap WHERE nombre = @nombre;
    INSERT INTO #snap (nombre, tabla, h)
    SELECT @nombre, 'cuenta_usuario', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.cuenta_usuario AS t
    UNION ALL SELECT @nombre, 'sesion_usuario', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.sesion_usuario AS t
    UNION ALL SELECT @nombre, 'bitacora', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.bitacora_evento_cuenta AS t
    UNION ALL SELECT @nombre, 'empleado', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.empleado AS t
    UNION ALL SELECT @nombre, 'doctor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.doctor AS t
    UNION ALL SELECT @nombre, 'tecnico', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.tecnico AS t
    UNION ALL SELECT @nombre, 'paciente', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente AS t
    UNION ALL SELECT @nombre, 'paciente_tutor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente_tutor AS t
    UNION ALL SELECT @nombre, 'cita', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.cita AS t;
END;
GO
-- Filas distintas entre la fotografia guardada y el estado actual, en los dos sentidos xd
CREATE PROCEDURE #igual @caso nvarchar(200), @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #foto '#actual';
    DECLARE @n int = (SELECT COUNT(*) FROM (SELECT tabla, h FROM #snap WHERE nombre = @nombre EXCEPT SELECT tabla, h FROM #snap WHERE nombre = '#actual') AS a)
                   + (SELECT COUNT(*) FROM (SELECT tabla, h FROM #snap WHERE nombre = '#actual' EXCEPT SELECT tabla, h FROM #snap WHERE nombre = @nombre) AS b);
    DECLARE @ok bit = CASE WHEN @n = 0 THEN 1 ELSE 0 END, @det nvarchar(300) = CONCAT(N'el rechazo escribio algo (filas distintas: ', @n, N')');
    EXEC #verificar @caso, @ok, @det;
END;
GO
-- Un rechazo con su fotografia: el error esperado y ninguna escritura xd
CREATE PROCEDURE #rej @caso nvarchar(200), @nombre varchar(40), @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #foto 'previa';
    EXEC #cn @caso, @nombre, @sql;
    DECLARE @c2 nvarchar(200) = @caso + N' (sin escrituras)';
    EXEC #igual @c2, 'previa';
END;
GO

-- ============================================================ xd
-- Preparacion xd
-- ============================================================ xd
DECLARE @run int = 100000 + ABS(CHECKSUM(NEWID())) % 900000, @i int = 0, @c char(1);
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'T' + CAST(@run AS varchar(6)) + '00')
    SET @run = 100000 + ABS(CHECKSUM(NEWID())) % 900000;
INSERT INTO #k VALUES ('run', CAST(@run AS nvarchar(10)));
WHILE @i < 16
BEGIN
    SET @c = CHAR(65 + @i);
    -- CURP de la corrida: TP + letra + X + 6 digitos + H + ABCDE + A + digito; correo, numero de empleado y cedula del mismo indice xd
    INSERT INTO #k VALUES ('c' + CAST(@i AS varchar(2)), N'TP' + @c + N'X' + CAST(@run AS nvarchar(6)) + N'HABCDEA' + CAST(@i % 10 AS nvarchar(1)));
    INSERT INTO #k VALUES ('m' + CAST(@i AS varchar(2)), N'tp' + CAST(@i AS nvarchar(2)) + N'.' + CAST(@run AS nvarchar(6)) + N'@prueba.local');
    INSERT INTO #k VALUES ('n' + CAST(@i AS varchar(2)), N'T' + CAST(@run AS nvarchar(6)) + RIGHT(N'00' + CAST(@i AS nvarchar(2)), 2));
    INSERT INTO #k VALUES ('d' + CAST(@i AS varchar(2)), N'TC' + CAST(@run AS nvarchar(6)) + RIGHT(N'00' + CAST(@i AS nvarchar(2)), 2));
    SET @i += 1;
END;
-- Hashes de Argon2id de pruebas (la aplicacion calcula los reales): el inicial, dos temporales y uno nuevo xd
INSERT INTO #k VALUES ('hp', N'$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh'), ('hn1', N'$argon2id$v=19$m=19456,t=2,p=1$dGVtcDE$dGVtcDFkdGVtcDE'),
                       ('hn2', N'$argon2id$v=19$m=19456,t=2,p=1$dGVtcDI$dGVtcDJkdGVtcDI'), ('hnew', N'$argon2id$v=19$m=19456,t=2,p=1$bnVldmE$bnVldmFudWV2YQ');
-- Fecha de referencia de las emisiones con fecha fija: una hora adelante, para que ninguna sesion de la corrida sea posterior xd
INSERT INTO #k VALUES ('ref', CONVERT(nvarchar(30), CAST(DATEADD(hour, 1, SYSUTCDATETIME()) AS datetime2(3)), 126));
-- Sesiones de los actores sembrados: recepcion, administrador, cajero y doctor; mas una sesion de recepcion ya revocada xd
DECLARE @rec int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'receptionist' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @adm int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'administrator' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @caj int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'cashier' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @doc int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'doctor' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
SELECT v.id, HASHBYTES('SHA2_256', N'tok16-' + CAST(@run AS nvarchar(10)) + N'-' + v.etq), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7'
FROM (VALUES (@rec, N'REC'), (@adm, N'ADM'), (@caj, N'CAJ'), (@doc, N'DOC')) AS v (id, etq);
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente, fecha_revocacion, motivo_revocacion)
VALUES (@rec, HASHBYTES('SHA2_256', N'tok16-' + CAST(@run AS nvarchar(10)) + N'-REV'), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7', SYSUTCDATETIME(), 'logout');
-- Los tokens van como expresiones en los lotes: [[tREC]] etc. xd
INSERT INTO #k VALUES ('tREC', N'@tREC'), ('tADM', N'@tADM'), ('tCAJ', N'@tCAJ'), ('tDOC', N'@tDOC'), ('tNO', N'@tNO'), ('tREV', N'@tREV'),
                       ('rec', CAST(@rec AS nvarchar(12))), ('adm', CAST(@adm AS nvarchar(12))), ('cajS', CAST(@caj AS nvarchar(12))), ('docS', CAST(@doc AS nvarchar(12))),
                       ('esp', CAST((SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR') AS nvarchar(12)));
DECLARE @au sysname = (SELECT TOP (1) m.name FROM sys.database_role_members AS rm JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id
                       WHERE rm.role_principal_id = DATABASE_PRINCIPAL_ID(N'rol_portal_paciente') ORDER BY m.name);
INSERT INTO #k VALUES ('appuser', ISNULL(@au, N'sin_usuario'));
GO

-- ============================================================ xd
-- Las cuentas destino, creadas por los procedimientos de alta (D-150: nacen con la marca) xd
-- ============================================================ xd
EXEC #c N'Preparacion: doctor (c0)', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''Dora'', @apellido_paterno = N''Temporal'', @curp = ''[[c0]]'', @numero_empleado = ''[[n0]]'', @fecha_contratacion = ''2020-01-01'', @id_especialidad = [[esp]], @cedula_profesional = ''[[d0]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: cajero (c1)', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''Caro'', @apellido_paterno = N''Temporal'', @curp = ''[[c1]]'', @numero_empleado = ''[[n1]]'', @fecha_contratacion = ''2021-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: recepcionista creado por el administrador (c2)', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tADM]], @codigo_rol = ''receptionist'', @nombre = N''Rita'', @apellido_paterno = N''Temporal'', @curp = ''[[c2]]'', @numero_empleado = ''[[n2]]'', @fecha_contratacion = ''2022-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: paciente con cuenta, registrado por recepcion (c3)', 0, N'EXEC dbo.usp_registrar_paciente_recepcion_con_referencia @hash_token = [[tREC]], @nombre = N''Pablo'', @apellido_paterno = N''Temporal'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c3]]'', @correo_acceso = N''[[m3]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: paciente sin cuenta, registrado por recepcion (c4)', 0, N'EXEC dbo.usp_registrar_paciente_recepcion_con_referencia @hash_token = [[tREC]], @nombre = N''Sara'', @apellido_paterno = N''Sincuenta'', @fecha_nacimiento = ''1985-05-05'', @curp = ''[[c4]]'';';
EXEC #c N'Preparacion: tecnico (sin cuenta, D-33) (c5)', 0, N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''Gina'', @apellido_paterno = N''Lab'', @curp = ''[[c5]]'', @numero_empleado = ''[[n5]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general'';';
EXEC #c N'Preparacion: doctor que se dara de baja (c6)', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''Baja'', @apellido_paterno = N''Temporal'', @curp = ''[[c6]]'', @numero_empleado = ''[[n6]]'', @fecha_contratacion = ''2020-01-01'', @id_especialidad = [[esp]], @cedula_profesional = ''[[d6]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: cajero cuyo registro quedara inactivo con la cuenta activa (c7)', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''Caja'', @apellido_paterno = N''Inactivo'', @curp = ''[[c7]]'', @numero_empleado = ''[[n7]]'', @fecha_contratacion = ''2021-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: paciente cuyo registro quedara inactivo con la cuenta activa (c8)', 0, N'EXEC dbo.usp_registrar_paciente_recepcion_con_referencia @hash_token = [[tREC]], @nombre = N''Pia'', @apellido_paterno = N''Inactiva'', @fecha_nacimiento = ''1990-01-01'', @curp = ''[[c8]]'', @correo_acceso = N''[[m8]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: paciente de la prueba del hallazgo de Diego (c9)', 0, N'EXEC dbo.usp_registrar_paciente_recepcion_con_referencia @hash_token = [[tREC]], @nombre = N''Diego'', @apellido_paterno = N''Hallazgo'', @fecha_nacimiento = ''1991-01-01'', @curp = ''[[c9]]'', @correo_acceso = N''[[m9]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: recepcionista que se dara de baja (c10)', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tADM]], @codigo_rol = ''receptionist'', @nombre = N''Baja'', @apellido_paterno = N''Recepcion'', @curp = ''[[c10]]'', @numero_empleado = ''[[n10]]'', @fecha_contratacion = ''2022-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Preparacion: doctor para la prueba como la aplicacion (c11)', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''App'', @apellido_paterno = N''Temporal'', @curp = ''[[c11]]'', @numero_empleado = ''[[n11]]'', @fecha_contratacion = ''2020-01-01'', @id_especialidad = [[esp]], @cedula_profesional = ''[[d11]]'', @hash_contrasena = ''[[hp]]'';';
GO
-- Identificadores de las filas creadas xd
INSERT INTO #k (nombre, valor)
SELECT v.nombre, CAST(v.valor AS nvarchar(12))
FROM (
    SELECT 'eDoc' AS nombre, e.id_empleado AS valor FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c0')
    UNION ALL SELECT 'aDoc', e.id_cuenta_usuario FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c0')
    UNION ALL SELECT 'eCaj', e.id_empleado FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c1')
    UNION ALL SELECT 'aCaj', e.id_cuenta_usuario FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c1')
    UNION ALL SELECT 'eRecN', e.id_empleado FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c2')
    UNION ALL SELECT 'aRecN', e.id_cuenta_usuario FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c2')
    UNION ALL SELECT 'pPac1', p.id_paciente FROM dbo.paciente AS p WHERE p.curp = (SELECT valor FROM #k WHERE nombre = 'c3')
    UNION ALL SELECT 'aPac1', p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.curp = (SELECT valor FROM #k WHERE nombre = 'c3')
    UNION ALL SELECT 'pPac2', p.id_paciente FROM dbo.paciente AS p WHERE p.curp = (SELECT valor FROM #k WHERE nombre = 'c4')
    UNION ALL SELECT 'eTec', e.id_empleado FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c5')
    UNION ALL SELECT 'eDocOff', e.id_empleado FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c6')
    UNION ALL SELECT 'aDocOff', e.id_cuenta_usuario FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c6')
    UNION ALL SELECT 'eCajOff', e.id_empleado FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c7')
    UNION ALL SELECT 'aCajOff', e.id_cuenta_usuario FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c7')
    UNION ALL SELECT 'pPacOff', p.id_paciente FROM dbo.paciente AS p WHERE p.curp = (SELECT valor FROM #k WHERE nombre = 'c8')
    UNION ALL SELECT 'aPacOff', p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.curp = (SELECT valor FROM #k WHERE nombre = 'c8')
    UNION ALL SELECT 'pPac0', p.id_paciente FROM dbo.paciente AS p WHERE p.curp = (SELECT valor FROM #k WHERE nombre = 'c9')
    UNION ALL SELECT 'aPac0', p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.curp = (SELECT valor FROM #k WHERE nombre = 'c9')
    UNION ALL SELECT 'eRecOff', e.id_empleado FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c10')
    UNION ALL SELECT 'aRecOff', e.id_cuenta_usuario FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c10')
    UNION ALL SELECT 'eDocApp', e.id_empleado FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c11')
    UNION ALL SELECT 'aDocApp', e.id_cuenta_usuario FROM dbo.empleado AS e WHERE e.curp = (SELECT valor FROM #k WHERE nombre = 'c11')
    UNION ALL SELECT 'eRecAct', e.id_empleado FROM dbo.empleado AS e WHERE e.id_cuenta_usuario = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'rec')
) AS v;
-- Sesiones previas a la emision: dos del doctor, una del cajero y una de la paciente (la de Diego se abre mas abajo) xd
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
SELECT CAST(k.valor AS int), HASHBYTES('SHA2_256', N'tok16-' + (SELECT valor FROM #k WHERE nombre = 'run') + N'-' + v.etq), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7'
FROM (VALUES (N'aDoc', N'DS1'), (N'aDoc', N'DS2'), (N'aCaj', N'CS1'), (N'aPac1', N'PS1'), (N'aDocApp', N'AS1')) AS v (cuenta, etq)
JOIN #k AS k ON k.nombre = v.cuenta;
GO
EXEC #c N'Preparacion: se da de baja el doctor c6 (cuenta, empleado y doctor inactivos)', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[eDocOff]], @activar = 0, @motivo = N''Prueba'';';
EXEC #c N'Preparacion: el administrador da de baja a la recepcionista c10', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista @hash_token = [[tADM]], @id_cuenta_objetivo = [[aRecOff]], @activar = 0, @motivo = N''Prueba'';';
EXEC #c N'Preparacion: el registro del cajero c7 queda inactivo con su cuenta activa', 0, N'UPDATE dbo.empleado SET activo = 0 WHERE id_empleado = [[eCajOff]];';
EXEC #c N'Preparacion: el registro de la paciente c8 queda inactivo con su cuenta activa', 0, N'UPDATE dbo.paciente SET activo = 0 WHERE id_paciente = [[pPacOff]];';
EXEC #q N'Preparacion: las filas existen y los estados son los previstos', N'(SELECT COUNT(*) FROM #k WHERE nombre IN (''eDoc'', ''aDoc'', ''eCaj'', ''aCaj'', ''eRecN'', ''aRecN'', ''pPac1'', ''aPac1'', ''pPac2'', ''eTec'', ''eDocOff'', ''aDocOff'', ''eCajOff'', ''aCajOff'', ''pPacOff'', ''aPacOff'', ''pPac0'', ''aPac0'', ''eRecOff'', ''aRecOff'', ''eDocApp'', ''aDocApp'', ''eRecAct'')) = 23
    AND (SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario IN ([[aDocOff]], [[aRecOff]]) AND activo = 0) = 2
    AND (SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario IN ([[aCajOff]], [[aPacOff]]) AND activo = 1) = 2
    AND NOT EXISTS (SELECT 1 FROM dbo.empleado WHERE id_empleado = [[eTec]] AND id_cuenta_usuario IS NOT NULL)';
GO

-- ============================================================ xd
-- Hallazgo de Diego (2026-12-08): lo que crea recepcion con contrasena temporal inicia sesion con mustChangePassword = 1 (D-136, D-149, D-150) xd
-- ============================================================ xd
EXEC #q N'Diego: el paciente con cuenta que registro recepcion nace con la marca de cambio obligatorio', N'(SELECT debe_cambiar_contrasena FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = [[aPac0]]) = 1';
EXEC #c N'Diego: el paciente inicia sesion con la contrasena inicial (como el inicio de sesion real)', 0, N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-PD0''); EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = [[aPac0]], @hash_verificado = ''[[hp]]'', @hash_token = @tk, @ip_cliente = NULL, @minutos_vida_maxima = NULL, @hash_nuevo = NULL, @fecha_referencia = NULL;';
EXEC #q N'Diego: hay una sesion abierta de ese paciente y la marca sigue en 1 (la sesion no la limpia)', N'(SELECT COUNT(*) FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[aPac0]] AND fecha_revocacion IS NULL) = 1 AND (SELECT debe_cambiar_contrasena FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = [[aPac0]]) = 1';
EXEC #q N'Diego: usp_leer_actor_sesion entrega esa marca como mustChangePassword (bit) leida de la cuenta', N'EXISTS (SELECT 1 FROM sys.dm_exec_describe_first_result_set_for_object(OBJECT_ID(''dbo.usp_leer_actor_sesion''), NULL) WHERE name = ''mustChangePassword'' AND system_type_name = ''bit'') AND OBJECT_DEFINITION(OBJECT_ID(''dbo.usp_leer_actor_sesion'')) LIKE N''%cu.debe_cambiar_contrasena AS mustChangePassword%''';
EXEC #q N'A11: el recepcionista que creo el administrador y el cajero que creo recepcion nacen con la marca', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario IN ([[aRecN]], [[aCaj]], [[aDoc]], [[aPac1]]) AND debe_cambiar_contrasena = 1) = 4';
GO

-- ============================================================ xd
-- Emisiones validas xd
-- ============================================================ xd
-- Caso 1: recepcion sobre un doctor, por empleado, con dos sesiones abiertas xd
EXEC #q N'Caso 1: el doctor tiene dos sesiones vigentes antes de la emision', N'(SELECT COUNT(*) FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[aDoc]] AND fecha_revocacion IS NULL) = 2';
EXEC #c N'Caso 1: recepcion emite una contrasena temporal al doctor por empleado', 0, N'DELETE FROM #emi; INSERT INTO #emi EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = ''[[hn1]]'', @ip_cliente = ''10.0.0.8'', @fecha_referencia = ''[[ref]]'';';
EXEC #q N'Caso 1: el resultado trae la cuenta, el rol doctor, su identificador, la fecha de referencia y dos sesiones revocadas', N'(SELECT COUNT(*) FROM #emi AS m JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = m.accountId WHERE m.accountId = [[aDoc]] AND m.role = ''doctor'' AND m.identifier = cu.identificador_institucional AND m.identifier IS NOT NULL AND m.issuedAt = CAST(''[[ref]]'' AS datetime2(3)) AND m.revokedSessions = 2) = 1';
EXEC #q N'Caso 1: la cuenta guarda el hash nuevo y la marca D-150', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = [[aDoc]] AND hash_contrasena = ''[[hn1]]'' AND debe_cambiar_contrasena = 1 AND activo = 1) = 1';
EXEC #q N'Caso 1: las dos sesiones quedaron revocadas con el motivo password_changed en la fecha de referencia', N'(SELECT COUNT(*) FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[aDoc]] AND fecha_revocacion = CAST(''[[ref]]'' AS datetime2(3)) AND motivo_revocacion = ''password_changed'') = 2 AND NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[aDoc]] AND fecha_revocacion IS NULL)';
EXEC #q N'Caso 1: un evento temporary_password_issued con empleado, actor recepcion, IP y sin valores ni motivo', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[aDoc]] AND id_empleado = [[eDoc]] AND id_paciente IS NULL AND tipo_evento = ''temporary_password_issued'' AND tipo_actor = ''receptionist'' AND id_cuenta_actor = [[rec]] AND ip_cliente = ''10.0.0.8'' AND fecha_registro = CAST(''[[ref]]'' AS datetime2(3)) AND valor_anterior IS NULL AND valor_nuevo IS NULL AND motivo IS NULL AND acceso_intentado IS NULL) = 1';
-- Caso 2: recepcion sobre un cajero xd
EXEC #c N'Caso 2: recepcion emite una contrasena temporal al cajero por empleado', 0, N'DELETE FROM #emi; INSERT INTO #emi EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eCaj]], @hash_contrasena = ''[[hn1]]'';';
EXEC #q N'Caso 2: rol cashier, identificador de la cuenta, una sesion revocada, hash y marca', N'(SELECT COUNT(*) FROM #emi AS m JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = m.accountId WHERE m.accountId = [[aCaj]] AND m.role = ''cashier'' AND m.identifier = cu.identificador_institucional AND m.revokedSessions = 1 AND cu.hash_contrasena = ''[[hn1]]'' AND cu.debe_cambiar_contrasena = 1) = 1';
EXEC #q N'Caso 2: evento del cajero con su empleado y actor recepcion', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[aCaj]] AND id_empleado = [[eCaj]] AND id_paciente IS NULL AND tipo_evento = ''temporary_password_issued'' AND tipo_actor = ''receptionist'' AND id_cuenta_actor = [[rec]] AND valor_anterior IS NULL AND valor_nuevo IS NULL AND motivo IS NULL) = 1';
-- Caso 3: recepcion sobre un paciente con cuenta xd
EXEC #c N'Caso 3: recepcion emite una contrasena temporal al paciente con cuenta por paciente', 0, N'DELETE FROM #emi; INSERT INTO #emi EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''patient'', @id_objetivo = [[pPac1]], @hash_contrasena = ''[[hn1]]'', @ip_cliente = ''10.0.0.8'';';
EXEC #q N'Caso 3: rol patient, identificador nulo y una sesion revocada', N'(SELECT COUNT(*) FROM #emi WHERE accountId = [[aPac1]] AND role = ''patient'' AND identifier IS NULL AND revokedSessions = 1) = 1';
EXEC #q N'Caso 3: el evento lleva el paciente y no el empleado', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[aPac1]] AND id_paciente = [[pPac1]] AND id_empleado IS NULL AND tipo_evento = ''temporary_password_issued'' AND tipo_actor = ''receptionist'' AND id_cuenta_actor = [[rec]] AND ip_cliente = ''10.0.0.8'' AND valor_anterior IS NULL AND valor_nuevo IS NULL AND motivo IS NULL) = 1';
-- Caso 4: el administrador sobre un recepcionista xd
EXEC #c N'Caso 4: el administrador emite una contrasena temporal a la recepcionista por cuenta', 0, N'DELETE FROM #emi; INSERT INTO #emi EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''account'', @id_objetivo = [[aRecN]], @hash_contrasena = ''[[hn1]]'', @fecha_referencia = ''[[ref]]'';';
EXEC #q N'Caso 4: rol receptionist con su identificador, hash y marca', N'(SELECT COUNT(*) FROM #emi AS m JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = m.accountId WHERE m.accountId = [[aRecN]] AND m.role = ''receptionist'' AND m.identifier = cu.identificador_institucional AND cu.hash_contrasena = ''[[hn1]]'' AND cu.debe_cambiar_contrasena = 1) = 1';
EXEC #q N'Caso 4: el evento lleva actor administrator y el empleado de la recepcionista', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[aRecN]] AND id_empleado = [[eRecN]] AND id_paciente IS NULL AND tipo_evento = ''temporary_password_issued'' AND tipo_actor = ''administrator'' AND id_cuenta_actor = [[adm]] AND valor_anterior IS NULL AND valor_nuevo IS NULL AND motivo IS NULL) = 1';
EXEC #q N'Ninguna emision guarda la contrasena en claro ni deja un hash que no sea Argon2id', N'NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE ''$argon2id$%'' AND id_cuenta_usuario IN ([[aDoc]], [[aCaj]], [[aPac1]], [[aRecN]]))';
GO

-- ============================================================ xd
-- Rechazos, cada uno con su fotografia: el error esperado y ninguna escritura xd
-- ============================================================ xd
-- Actor contra tipo (51079) xd
EXEC #rej N'Caso 5: recepcion no emite a un recepcionista por la ruta de empleado (P-02, D-149)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eRecN]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: recepcion no emite con el tipo account', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''account'', @id_objetivo = [[aRecN]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: el administrador no emite a un doctor', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''account'', @id_objetivo = [[aDoc]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: el administrador no emite a un cajero', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''account'', @id_objetivo = [[aCaj]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: el administrador no emite a un paciente', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''account'', @id_objetivo = [[aPac1]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: el administrador no emite a una cuenta de administrador, ni a la suya (P-02)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''account'', @id_objetivo = [[adm]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: el administrador no usa los tipos de recepcion (employee)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: el administrador no usa los tipos de recepcion (patient)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''patient'', @id_objetivo = [[pPac1]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un doctor como actor', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tDOC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eCaj]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un cajero como actor', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tCAJ]], @tipo_objetivo = ''patient'', @id_objetivo = [[pPac1]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: el actor se revisa antes de buscar el destino (destino inexistente con un doctor como actor)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tDOC]], @tipo_objetivo = ''account'', @id_objetivo = 2147483000, @hash_contrasena = ''[[hn2]]'';';
-- Destino que no existe o no tiene cuenta xd
EXEC #rej N'Caso 5: un tecnico no tiene cuenta (D-33)', 'ACCOUNT_NOT_FOUND', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eTec]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un empleado que no existe', 'ACCOUNT_NOT_FOUND', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = 2147483000, @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un paciente sin cuenta (D-137 queda para otro bloque)', 'ACCOUNT_NOT_FOUND', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''patient'', @id_objetivo = [[pPac2]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un paciente que no existe', 'PATIENT_RECORD_NOT_FOUND', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''patient'', @id_objetivo = 2147483000, @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: una cuenta que no existe por account', 'ACCOUNT_NOT_FOUND', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''account'', @id_objetivo = 2147483000, @hash_contrasena = ''[[hn2]]'';';
-- Cuenta o registro inactivos (51290, lectura PROVISIONAL) xd
EXEC #rej N'Caso 5: un doctor dado de baja (cuenta, empleado y doctor inactivos)', 'TEMPORARY_PASSWORD_ACCOUNT_INACTIVE', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDocOff]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un cajero con el registro inactivo y la cuenta activa', 'TEMPORARY_PASSWORD_ACCOUNT_INACTIVE', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eCajOff]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: una paciente con el registro inactivo y la cuenta activa', 'TEMPORARY_PASSWORD_ACCOUNT_INACTIVE', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''patient'', @id_objetivo = [[pPacOff]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: una recepcionista dada de baja por el administrador', 'TEMPORARY_PASSWORD_ACCOUNT_INACTIVE', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tADM]], @tipo_objetivo = ''account'', @id_objetivo = [[aRecOff]], @hash_contrasena = ''[[hn2]]'';';
-- Validacion xd
EXEC #rej N'Caso 5: un hash que no es Argon2id', 'VALIDATION_ERROR', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = ''Secreto123'';';
EXEC #rej N'Caso 5: un hash nulo', 'VALIDATION_ERROR', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = NULL;';
EXEC #rej N'Caso 5: un hash de mas de 255 caracteres', 'VALIDATION_ERROR', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = {{''$argon2id$'' + REPLICATE(''x'', 300)}};';
EXEC #rej N'Caso 5: un tipo desconocido', 'VALIDATION_ERROR', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''technician'', @id_objetivo = [[eDoc]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un tipo nulo', 'VALIDATION_ERROR', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = NULL, @id_objetivo = [[eDoc]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un destino nulo', 'VALIDATION_ERROR', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = NULL, @hash_contrasena = ''[[hn2]]'';';
-- Sesion xd
EXEC #rej N'Caso 5: un token que no existe', 'SESSION_INVALID', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tNO]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: una sesion ya revocada', 'SESSION_INVALID', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREV]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = ''[[hn2]]'';';
EXEC #rej N'Caso 5: un token de un byte se completa a 32 y no existe', 'SESSION_INVALID', N'EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = 0x00, @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = ''[[hn2]]'';';
GO

-- ============================================================ xd
-- Despues de la emision: la marca llega a la sesion nueva y el cambio propio la limpia xd
-- ============================================================ xd
-- Caso 6: sesion abierta DESPUES de la emision del doctor (D-150: el actor trae la marca) xd
EXEC #c N'Caso 6: el doctor abre una sesion con la contrasena temporal', 0, N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-DN1''); EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = [[aDoc]], @hash_verificado = ''[[hn1]]'', @hash_token = @tk, @ip_cliente = NULL, @minutos_vida_maxima = NULL, @hash_nuevo = NULL, @fecha_referencia = NULL;';
EXEC #q N'Caso 6: la sesion nueva existe, la marca sigue en 1 y usp_leer_actor_sesion la entrega como mustChangePassword', N'(SELECT COUNT(*) FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[aDoc]] AND fecha_revocacion IS NULL AND hash_token = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-DN1'')) = 1 AND (SELECT debe_cambiar_contrasena FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = [[aDoc]]) = 1 AND OBJECT_DEFINITION(OBJECT_ID(''dbo.usp_leer_actor_sesion'')) LIKE N''%cu.debe_cambiar_contrasena AS mustChangePassword%''';
EXEC #c N'Caso 6: el cambio propio con el hash temporal como actual lo acepta', 0, N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-DN1''); EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @tk, @hash_actual_verificado = ''[[hn1]]'', @hash_nuevo = ''[[hnew]]'', @revocar_otras = 1;';
EXEC #q N'Caso 6: la marca regreso a 0 y el hash es el nuevo', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = [[aDoc]] AND debe_cambiar_contrasena = 0 AND hash_contrasena = ''[[hnew]]'') = 1';
-- Caso 7: concurrencia del cambio propio xd
EXEC #rej N'Caso 7a: el cambio propio desde una sesion abierta ANTES de la emision (ya revocada) da 51075', 'SESSION_INVALID', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-CS1''); EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @tk, @hash_actual_verificado = ''[[hp]]'', @hash_nuevo = ''[[hnew]]'', @revocar_otras = 1;';
EXEC #c N'Caso 7b: el cajero abre una sesion despues de la emision', 0, N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-CN1''); EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = [[aCaj]], @hash_verificado = ''[[hn1]]'', @hash_token = @tk, @ip_cliente = NULL, @minutos_vida_maxima = NULL, @hash_nuevo = NULL, @fecha_referencia = NULL;';
EXEC #rej N'Caso 7b: el cambio propio desde una sesion abierta despues de la emision, con el hash anterior como verificado, da 51077', 'PASSWORD_STALE', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-CN1''); EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @tk, @hash_actual_verificado = ''[[hp]]'', @hash_nuevo = ''[[hnew]]'', @revocar_otras = 1;';
-- Caso 8: repetir la emision xd
EXEC #c N'Caso 8: una segunda emision al mismo doctor', 0, N'DELETE FROM #emi; INSERT INTO #emi EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDoc]], @hash_contrasena = ''[[hn2]]'';';
EXEC #q N'Caso 8: queda vigente solo el ultimo hash, con la marca, y la sesion abierta tras la primera emision se revoco', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = [[aDoc]] AND hash_contrasena = ''[[hn2]]'' AND debe_cambiar_contrasena = 1) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[aDoc]] AND fecha_revocacion IS NULL) AND (SELECT revokedSessions FROM #emi) = 1';
EXEC #q N'Caso 8: dos eventos de emision del doctor, y la bitacora no guarda ningun hash ni contrasena', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[aDoc]] AND tipo_evento = ''temporary_password_issued'') = 2 AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE tipo_evento = ''temporary_password_issued'' AND (valor_anterior IS NOT NULL OR valor_nuevo IS NOT NULL OR motivo IS NOT NULL OR acceso_intentado IS NOT NULL))';
-- Lo que la emision no toca xd
EXEC #q N'La emision no cambio ninguna otra cuenta: las del actor y de los destinos de rechazo conservan su hash y su marca', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario IN ([[aDocOff]], [[aCajOff]], [[aPacOff]], [[aRecOff]], [[aPac0]]) AND hash_contrasena = ''[[hp]]'') = 5 AND (SELECT COUNT(*) FROM dbo.sesion_usuario WHERE hash_token IN (HASHBYTES(''SHA2_256'', N''tok16-[[run]]-REC''), HASHBYTES(''SHA2_256'', N''tok16-[[run]]-ADM'')) AND fecha_revocacion IS NULL) = 2';
GO

-- ============================================================ xd
-- Catalogo del CHECK de eventos xd
-- ============================================================ xd
DECLARE @def nvarchar(max) = (SELECT definition FROM sys.check_constraints WHERE name = 'ck_bitacora_evento_cuenta_evento_valido'), @ok bit;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM (VALUES ('account_created'), ('adult_account_linked'), ('attends_minors_reset_rejected'), ('attends_minors_set'), ('contact_changed'), ('deactivated'),
    ('identifier_change_rejected'), ('identifier_issued'), ('login_email_changed'), ('login_failed'), ('login_succeeded'), ('password_changed'), ('reactivated'), ('record_deactivated'),
    ('record_reactivated'), ('record_registered'), ('role_changed'), ('schedule_changed'), ('specialty_changed'), ('technician_laboratory_changed'), ('temporary_password_issued')) AS v (valor)
    WHERE CHARINDEX(N'''' + v.valor + N'''', @def) > 0) = 21 THEN 1 ELSE 0 END;
EXEC #verificar N'CHECK: ck_bitacora_evento_cuenta_evento_valido contiene temporary_password_issued y conserva los 20 valores anteriores', @ok, @def;
GO
EXEC #c N'CHECK: ampliar otra vez con el mismo valor no hace nada (idempotente)', 0, N'EXEC dbo.usp_ampliar_check_evento_cuenta @nombre_check = N''ck_bitacora_evento_cuenta_evento_valido'', @valor = ''temporary_password_issued'';';
DECLARE @def nvarchar(max) = (SELECT definition FROM sys.check_constraints WHERE name = 'ck_bitacora_evento_cuenta_evento_valido'), @ok bit;
SET @ok = CASE WHEN (LEN(@def) - LEN(REPLACE(@def, N'''', N''))) / 2 = 21 THEN 1 ELSE 0 END;
EXEC #verificar N'CHECK: despues de repetir la ampliacion sigue con los mismos 21 valores, sin duplicar', @ok, @def;
GO

-- ============================================================ xd
-- Permisos (D-51) y la aplicacion como usuario xd
-- ============================================================ xd
DECLARE @u sysname = (SELECT valor FROM #k WHERE nombre = 'appuser');
DECLARE @ok bit = CASE WHEN DATABASE_PRINCIPAL_ID(@u) IS NULL THEN 0 ELSE 1 END, @ok2 bit = 0, @ok3 bit = 0;
EXEC #verificar N'Existe un usuario miembro de rol_portal_paciente', @ok, N'sin usuario de la aplicacion';
IF @ok = 1
BEGIN
    EXECUTE AS USER = @u;
    SET @ok2 = CASE WHEN HAS_PERMS_BY_NAME('dbo.usp_emitir_contrasena_temporal', 'OBJECT', 'EXECUTE') = 1 THEN 1 ELSE 0 END;
    SET @ok3 = CASE WHEN HAS_PERMS_BY_NAME('dbo.usp_emitir_contrasena_temporal_con_referencia', 'OBJECT', 'EXECUTE') = 0
                     AND HAS_PERMS_BY_NAME('dbo.cuenta_usuario', 'OBJECT', 'UPDATE') = 0
                     AND HAS_PERMS_BY_NAME('dbo.bitacora_evento_cuenta', 'OBJECT', 'INSERT') = 0 THEN 1 ELSE 0 END;
    REVERT;
    EXEC #verificar N'D-51: la aplicacion ejecuta usp_emitir_contrasena_temporal', @ok2, N'falta el EXECUTE de la envoltura';
    EXEC #verificar N'D-51: la aplicacion no ejecuta el procedimiento _con_referencia ni escribe en las tablas', @ok3, N'sobra un permiso';
END;
GO
-- Como la aplicacion (EXECUTE AS): la envoltura emite la contrasena y, aun asi, el UPDATE directo de la cuenta es 229 xd
EXEC #c N'Como la aplicacion: la envoltura emite la contrasena temporal al doctor de la prueba', 0, N'EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_emitir_contrasena_temporal @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDocApp]], @hash_contrasena = ''[[hn1]]'', @ip_cliente = ''10.0.0.9''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #q N'Como la aplicacion: la cuenta quedo con el hash temporal, la marca, la sesion previa revocada y un evento', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = [[aDocApp]] AND hash_contrasena = ''[[hn1]]'' AND debe_cambiar_contrasena = 1) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[aDocApp]] AND fecha_revocacion IS NULL) AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[aDocApp]] AND tipo_evento = ''temporary_password_issued'' AND ip_cliente = ''10.0.0.9'') = 1';
EXEC #c N'Como la aplicacion: el UPDATE directo de dbo.cuenta_usuario es 229 (permiso denegado)', 229, N'EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY UPDATE dbo.cuenta_usuario SET hash_contrasena = ''[[hn2]]'' WHERE id_cuenta_usuario = [[aDocApp]]; END TRY BEGIN CATCH REVERT; THROW; END CATCH; REVERT;';
EXEC #c N'Como la aplicacion: el procedimiento _con_referencia es 229', 229, N'EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_emitir_contrasena_temporal_con_referencia @hash_token = [[tREC]], @tipo_objetivo = ''employee'', @id_objetivo = [[eDocApp]], @hash_contrasena = ''[[hn2]]''; END TRY BEGIN CATCH REVERT; THROW; END CATCH; REVERT;';
GO

-- ============================================================ xd
-- Resumen xd
-- ============================================================ xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total - @fallas, N' casos OK, ', @fallas, N' FALLA');
IF @fallas > 0 THROW 50000, N'Hay casos que fallaron.', 1;
GO
