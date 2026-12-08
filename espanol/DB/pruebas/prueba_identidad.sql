/*
  prueba_identidad.sql xd
  Prueba autocontenida de la identidad y las sesiones (013_identidad_sesiones.sql; SPEC-009 y partes de SPEC-004) con fechas fijas por referencia xd
  Crea sus propias filas con el prefijo 'PruebaId' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_identidad.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema (con -d, que es obligatorio, se
  elige la base). Deja sus filas de prueba en esa copia; nunca en la base que se presenta. La bitacora de eventos es de solo insercion: la prueba no desactiva
  disparadores ni restricciones ni borra filas. Los procedimientos que devuelven conjuntos de resultados los imprimen en la salida; solo importan las lineas OK/FALLA/TOTAL xd
  Los numeros de error salen de la tabla #cod (bloque PROVISIONAL de M1, 51075 a 51083); ningun caso escribe un numero de M1 literal xd
  Casos: SPEC-009 CA-01 a CA-09, D-134 y D-135 (la parte de base: personal fuera de la red e inactividad por rol, 039_red_sesiones.sql), CA-12 a CA-15, CA-16, CA-18 a CA-20 (la parte de base), SPEC-004 CA-12/CA-20/CA-22/CA-24/CA-29/CA-30/CA-31/CA-33 y D-71 (la parte de base).
  Pendientes de las pruebas de Node o de otros modulos: CA-05 y CA-11 (red y rutas en Node; la sesion de personal fuera de la red, en la base), CA-10, CA-17 y la carrera de la baja (prueba_concurrencia_identidad.sh),
  la baja de un doctor con citas (M2, fn_bloqueos_baja_doctor), el registro de pacientes (sin dueno de modulo) xd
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
CREATE TABLE #err (numero int NOT NULL, mensaje nvarchar(2048) NULL);
CREATE TABLE #cfg (usuario sysname NULL, run int NULL, t0 datetime2(3) NULL, ev0 bigint NULL);
CREATE TABLE #fx (nombre varchar(20) NOT NULL PRIMARY KEY, id int NOT NULL);
CREATE TABLE #cod (nombre varchar(40) NOT NULL PRIMARY KEY, numero int NOT NULL);
CREATE TABLE #cred (accountId int NULL, [role] varchar(20) NULL, passwordHash varchar(255) NULL, isActive bit NULL);
CREATE TABLE #cnt (failedCount int NULL);
INSERT INTO #cfg (run) VALUES (0);
-- Bloque provisional de M1 (diseno de M1, seccion 4.10); si el integrador lo mueve, solo cambia esta tabla xd
INSERT INTO #cod (nombre, numero) VALUES
    ('OUTSIDE_HOSPITAL_NETWORK', 51280), ('SESSION_INVALID', 51075), ('ACCOUNT_INACTIVE', 51076), ('PASSWORD_STALE', 51077), ('EMAIL_TAKEN', 51078),
    ('ACCOUNT_ACTION_NOT_ALLOWED', 51079), ('ACCOUNT_STATE_UNCHANGED', 51080), ('ACCOUNT_NOT_FOUND', 51081),
    ('PATIENT_ACCESS_DENIED', 51082), ('SESSION_IMMUTABLE', 51083), ('VALIDATION_ERROR', 51009);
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

-- Antepone las variables de la corrida: @run, @t0, @hp (hash de los accesos de prueba), @ev0 y una variable int por cada fila de #fx xd
CREATE PROCEDURE #prologo @texto nvarchar(max) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    -- Primer DECLARE: las variables base y una int por cada fila de #fx; segundo DECLARE: las derivadas (un DECLARE no puede usar una variable de su propia lista) xd
    DECLARE @decl nvarchar(max) = N'DECLARE @run int = (SELECT run FROM #cfg), @t0 datetime2(3) = (SELECT t0 FROM #cfg), @ev0 bigint = (SELECT ev0 FROM #cfg), '
        + N'@hp varchar(255) = ''$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh'', @hn varchar(255) = ''$argon2id$v=19$m=19456,t=2,p=1$bnVldm8$bnVldm9udWV2bw''';
    SELECT @decl = @decl + N', @' + nombre + N' int = ' + CAST(id AS nvarchar(12)) FROM #fx;
    DECLARE @decl2 nvarchar(max) = N'; DECLARE @td5 datetime2(3) = DATEADD(day, 5, @t0), @ty5 datetime2(3) = DATEADD(year, -5, @t0)';
    DECLARE @m int = 0;
    WHILE @m < 60
    BEGIN
        SET @m += 1;
        SET @decl2 += N', @tm' + CAST(@m AS nvarchar(3)) + N' datetime2(3) = DATEADD(minute, ' + CAST(@m AS nvarchar(3)) + N', @t0)';
    END;
    SET @decl2 += N', @emL nvarchar(254) = N''  Bloqueo'' + CAST(@run AS nvarchar(12)) + N''@PRUEBA.LOCAL '''
        + N', @emF nvarchar(254) = N''fantasma'' + CAST(@run AS nvarchar(12)) + N''@prueba.local'''
        + N', @emFU nvarchar(254) = N''  Fantasma'' + CAST(@run AS nvarchar(12)) + N''@PRUEBA.LOCAL '''
        + N', @emAU nvarchar(254) = N''PA'' + CAST(@run AS nvarchar(12)) + N''@prueba.local'''
        + N', @emBU nvarchar(254) = N''  PB'' + CAST(@run AS nvarchar(12)) + N''@PRUEBA.LOCAL '''
        + N', @emN nvarchar(254) = N''nuevo'' + CAST(@run AS nvarchar(12)) + N''@prueba.local'''
        + N', @emNU nvarchar(254) = N''  NUEVO'' + CAST(@run AS nvarchar(12)) + N''@Prueba.Local ''';
    SET @texto = @decl + @decl2 + N'; ' + @texto;
END;
GO

-- Ejecuta un lote y compara el error obtenido con el esperado (0 = exito); @h y @h2 son los tokens de las etiquetas indicadas xd
CREATE PROCEDURE #c @caso nvarchar(200), @esperado int, @sql nvarchar(max), @e1 varchar(20) = NULL, @e2 varchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @t nvarchar(max) = N'DECLARE @h binary(32) = HASHBYTES(''SHA2_256'', N''tok-'' + CAST((SELECT run FROM #cfg) AS nvarchar(12)) + N''-'' + N''' + ISNULL(@e1, N'x') + N'''), '
        + N'@h2 binary(32) = HASHBYTES(''SHA2_256'', N''tok-'' + CAST((SELECT run FROM #cfg) AS nvarchar(12)) + N''-'' + N''' + ISNULL(@e2, N'x') + N'''); ' + @sql;
    EXEC #prologo @t OUTPUT;
    BEGIN TRY
        EXEC sys.sp_executesql @t;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO #err (numero, mensaje) VALUES (@n, @msg);
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @ok, @msg;
END;
GO

-- Lo mismo con el nombre del error de #cod xd
CREATE PROCEDURE #cn @caso nvarchar(200), @nombre varchar(40), @sql nvarchar(max), @e1 varchar(20) = NULL, @e2 varchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @esp int = (SELECT numero FROM #cod WHERE nombre = @nombre);
    EXEC #c @caso, @esp, @sql, @e1, @e2;
END;
GO

-- Comprueba una condicion T-SQL (con las variables del prologo) xd
CREATE PROCEDURE #q @caso nvarchar(200), @cond nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @r bit = 0, @t nvarchar(max) = N'SET @r = CASE WHEN ' + @cond + N' THEN 1 ELSE 0 END;';
    EXEC #prologo @t OUTPUT;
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

-- Siembra una sesion directa (sin pasar por el inicio de sesion): cuenta, etiqueta, instante de inicio y vida maxima en minutos xd
CREATE PROCEDURE #sembrar @cuenta int, @etq varchar(20), @ini datetime2(3), @vida int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
    VALUES (@cuenta, HASHBYTES('SHA2_256', N'tok-' + CAST((SELECT run FROM #cfg) AS nvarchar(12)) + N'-' + @etq), @ini, @ini,
            CASE WHEN @vida IS NULL THEN NULL ELSE DATEADD(minute, @vida, @ini) END, '10.0.0.7');
END;
GO

-- Fotografia de las filas protegidas: una fila por cada fila de cada tabla, con el SHA-256 de su texto XML completo (todas las columnas, con las
-- cadenas, fechas, decimales y binarios exactos; el nulo se nota porque la columna falta). Un hash binario se compara byte a byte, sin
-- sensibilidad a la intercalacion de la base. Para empleado el contacto va aparte (empleado_contacto), porque algunos casos lo cambian a proposito xd
CREATE TABLE #snap (nombre varchar(30) NOT NULL, tabla varchar(30) NOT NULL, h binary(32) NOT NULL);
GO

-- Toma una fotografia con ese nombre xd
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #snap WHERE nombre = @nombre;
    INSERT INTO #snap (nombre, tabla, h)
    SELECT @nombre, 'cuenta_usuario', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.cuenta_usuario AS t
    UNION ALL
    SELECT @nombre, 'sesion_usuario', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.sesion_usuario AS t
    UNION ALL
    SELECT @nombre, 'bitacora_evento_cuenta', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.bitacora_evento_cuenta AS t
    UNION ALL
    SELECT @nombre, 'empleado', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.id_empleado, t.id_cuenta_usuario, t.numero_empleado, t.nombre, t.apellido_paterno, t.apellido_materno, t.curp, t.fecha_contratacion, t.id_cuenta_registro, t.activo, t.fecha_creacion FOR XML RAW, BINARY BASE64))) FROM dbo.empleado AS t
    UNION ALL
    SELECT @nombre, 'empleado_contacto', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.id_empleado, t.correo_contacto, t.telefono FOR XML RAW, BINARY BASE64))) FROM dbo.empleado AS t
    UNION ALL
    SELECT @nombre, 'doctor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.doctor AS t
    UNION ALL
    SELECT @nombre, 'paciente', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente AS t
    UNION ALL
    SELECT @nombre, 'tutor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.tutor AS t
    UNION ALL
    SELECT @nombre, 'paciente_tutor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente_tutor AS t
    UNION ALL
    SELECT @nombre, 'cita', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.cita AS t;
END;
GO

-- Cuenta las filas que difieren entre la fotografia guardada y el estado actual, en los dos sentidos (faltan, sobran o cambiaron). @excluir es una
-- lista de tablas entre comas (',sesion_usuario,') que el caso permite cambiar. Su fotografia '#actual' es temporal, asi que la autoprueba puede
-- correrla dentro de una transaccion que luego deshace; -1 si no existe la fotografia guardada xd
CREATE PROCEDURE #comparar @nombre varchar(30), @distintas int OUTPUT, @excluir varchar(200) = ','
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #foto '#actual';
    SELECT @distintas = (SELECT COUNT(*) FROM (SELECT tabla, h FROM #snap WHERE nombre = @nombre AND CHARINDEX(',' + tabla + ',', @excluir) = 0
                                               EXCEPT SELECT tabla, h FROM #snap WHERE nombre = '#actual' AND CHARINDEX(',' + tabla + ',', @excluir) = 0) AS faltan)
                      + (SELECT COUNT(*) FROM (SELECT tabla, h FROM #snap WHERE nombre = '#actual' AND CHARINDEX(',' + tabla + ',', @excluir) = 0
                                               EXCEPT SELECT tabla, h FROM #snap WHERE nombre = @nombre AND CHARINDEX(',' + tabla + ',', @excluir) = 0) AS sobran);
    IF NOT EXISTS (SELECT 1 FROM #snap WHERE nombre = @nombre) SET @distintas = -1;
END;
GO

-- Comprueba que el estado actual es igual a la fotografia guardada (salvo las tablas excluidas) xd
CREATE PROCEDURE #igual @caso nvarchar(200), @nombre varchar(30), @excluir varchar(200) = ','
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int;
    EXEC #comparar @nombre, @n OUTPUT, @excluir;
    DECLARE @ok bit = CASE WHEN @n = 0 THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'el rechazo escribio algo en las tablas protegidas (filas distintas: ', @n, N')');
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Usuario de la aplicacion: el miembro de rol_portal_paciente; sin usuario es una falla xd
UPDATE #cfg SET usuario = (SELECT TOP (1) m.name
                           FROM sys.database_role_members AS rm
                           JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id
                           WHERE rm.role_principal_id = DATABASE_PRINCIPAL_ID(N'rol_portal_paciente')
                           ORDER BY m.name);
DECLARE @u sysname = (SELECT usuario FROM #cfg);
DECLARE @okU bit = CASE WHEN @u IS NULL THEN 0 ELSE 1 END;
EXEC #verificar N'Existe un usuario miembro de rol_portal_paciente', @okU, N'sin usuario de la aplicacion';
GO

-- ============================================================ xd
-- Preparacion: cuentas, pacientes, un tutor con un menor, personal xd
-- ============================================================ xd
DECLARE @run int, @r varchar(4), @esp smallint = (SELECT TOP (1) id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @rolP tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), @rolD tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'doctor'),
        @rolR tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), @rolC tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'cashier'),
        @rolA tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'administrator');
DECLARE @hp varchar(255) = '$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh';
DECLARE @id int, @e int;
-- Numero de corrida: el primero libre entre 1000 y 9999 xd
SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRI-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
SET @r = CAST(@run AS varchar(4));
UPDATE #cfg SET run = @run;

-- Pacientes A y B con cuenta xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (@rolP, 'pa' + @r + '@prueba.local', @hp);
SET @id = SCOPE_IDENTITY(); INSERT INTO #fx VALUES ('ctaA', @id);
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (@id, N'Prueba', N'PruebaIdA' + @r, '1990-01-01', 'PRUA' + @r + '01HABCDEA0');
INSERT INTO #fx VALUES ('pacA', SCOPE_IDENTITY());
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (@rolP, 'pb' + @r + '@prueba.local', @hp);
SET @id = SCOPE_IDENTITY(); INSERT INTO #fx VALUES ('ctaB', @id);
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (@id, N'Prueba', N'PruebaIdB' + @r, '1991-02-02', 'PRUB' + @r + '01HABCDEA0');
INSERT INTO #fx VALUES ('pacB', SCOPE_IDENTITY());
-- Tutor T con cuenta y un menor M sin cuenta, vinculo activo xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (@rolP, 'pt' + @r + '@prueba.local', @hp);
SET @id = SCOPE_IDENTITY(); INSERT INTO #fx VALUES ('ctaT', @id);
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento) VALUES (@id, N'Prueba', N'PruebaIdT' + @r, '1980-03-03');
SET @e = SCOPE_IDENTITY(); INSERT INTO #fx VALUES ('tutorT', @e);
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Menor', N'PruebaIdM' + @r, DATEADD(year, -8, CAST(SYSUTCDATETIME() AS date)));
SET @id = SCOPE_IDENTITY(); INSERT INTO #fx VALUES ('pacM', @id);
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@id, @e, N'Madre', (SELECT id FROM #fx WHERE nombre = 'ctaT'));
-- Cuenta de paciente inactiva xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena, activo, fecha_desactivacion) VALUES (@rolP, 'pi' + @r + '@prueba.local', @hp, 0, DATEADD(second, 1, SYSUTCDATETIME()));
INSERT INTO #fx VALUES ('ctaI', SCOPE_IDENTITY());
-- Personal: dos recepcionistas, un administrador, dos cajeros, un doctor inactivo con su registro; identificadores nuevos fuera del rango sembrado xd
DECLARE @k int = 0, @rol tinyint, @pref char(3), @nom varchar(8), @idc int, @ide int, @ident varchar(20);
DECLARE @lista TABLE (n int IDENTITY(1,1), nombre varchar(8), rol tinyint, pref char(3), serie int);
INSERT INTO @lista (nombre, rol, pref, serie) VALUES ('R1', @rolR, 'REC', 90001), ('R2', @rolR, 'REC', 90002), ('Ad', @rolA, 'ADM', 90003), ('C1', @rolC, 'CAJ', 90004), ('C2', @rolC, 'CAJ', 90005);
WHILE @k < 5
BEGIN
    SET @k += 1;
    SELECT @nom = nombre, @rol = rol, @pref = pref, @ident = pref + '-' + RIGHT('00000' + CAST(serie AS varchar(5)), 5) FROM @lista WHERE n = @k;
    -- Identificador libre: si ya existe, se desplaza xd
    WHILE EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = @ident)
        SET @ident = @pref + '-' + RIGHT('00000' + CAST(CAST(RIGHT(@ident, 5) AS int) + 10 AS varchar(5)), 5);
    INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES (@rol, @ident, @hp);
    SET @idc = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion, correo_contacto, telefono)
    VALUES (@idc, 'PRI-' + @r + '-' + CAST(@k AS varchar(2)), N'Prueba', N'PruebaId' + @nom + @r, 'PRU' + CHAR(64 + @k + 4) + @r + '0' + CAST(@k AS char(1)) + 'HABCDEA0', '2020-01-01', 'viejo@prueba.local', '5551234567');
    SET @ide = SCOPE_IDENTITY();
    INSERT INTO #fx VALUES ('cta' + @nom, @idc), ('emp' + @nom, @ide);
END;
-- Doctor desactivado (cuenta, empleado y doctor) para probar la reactivacion xd
SET @ident = 'DOC-MGE-' + RIGHT('00000' + CAST(90000 + @run % 1000 AS varchar(5)), 5);
WHILE EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = @ident)
    SET @ident = 'DOC-MGE-' + RIGHT('00000' + CAST(CAST(RIGHT(@ident, 5) AS int) + 1 AS varchar(5)), 5);
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena, activo, fecha_desactivacion) VALUES (@rolD, @ident, @hp, 0, DATEADD(second, 1, SYSUTCDATETIME()));
SET @idc = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion, activo)
VALUES (@idc, 'PRI-' + @r + '-9', N'Prueba', N'PruebaIdDoc' + @r, 'PRUZ' + @r + '09HABCDEA0', '2020-01-01', 0);
SET @ide = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, activo) VALUES (@ide, 'PRI' + @r + '9', @esp, @esp, 0);
INSERT INTO #fx VALUES ('ctaDI', @idc), ('empDI', @ide);
-- Cuentas sembradas: un doctor activo y un tecnico sin cuenta xd
INSERT INTO #fx VALUES ('ctaDoc', (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu WHERE cu.identificador_institucional LIKE 'DOC-%' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario));
INSERT INTO #fx VALUES ('empDoc', (SELECT e.id_empleado FROM dbo.empleado AS e WHERE e.id_cuenta_usuario = (SELECT id FROM #fx WHERE nombre = 'ctaDoc')));
INSERT INTO #fx VALUES ('empTec', (SELECT TOP (1) e.id_empleado FROM dbo.empleado AS e WHERE e.id_cuenta_usuario IS NULL ORDER BY e.id_empleado));
UPDATE #cfg SET t0 = SYSUTCDATETIME(), ev0 = (SELECT ISNULL(MAX(id_bitacora_evento_cuenta), 0) FROM dbo.bitacora_evento_cuenta);
GO

-- ============================================================ xd
-- Guardas de esquema (AT-03e, AT-06a, AT-09, AT-10b) xd
-- ============================================================ xd
EXEC #c N'CK correo normalizado: un correo con mayusculas se rechaza (547)', 547,
    N'INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = ''patient''), ''X'' + CAST(@run AS varchar(4)) + ''@Y.com'', @hp);';
EXEC #c N'CK correo normalizado: un correo con espacio al inicio se rechaza (547)', 547,
    N'INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = ''patient''), '' z'' + CAST(@run AS varchar(4)) + ''@y.com'', @hp);';
EXEC #c N'CK identificador: minusculas se rechaza (547)', 547,
    N'INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = ''doctor''), ''doc-car-00027'', @hp);';
EXEC #c N'CK identificador: dos letras de especialidad se rechaza (547)', 547,
    N'INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = ''doctor''), ''DOC-CA-00001'', @hp);';
EXEC #c N'CK un solo acceso: correo e identificador a la vez se rechaza (547)', 547,
    N'INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = ''doctor''), ''aa@bb.cc'', ''REC-98765'', @hp);';
EXEC #c N'CK un solo acceso: ninguno se rechaza (547)', 547,
    N'INSERT INTO dbo.cuenta_usuario (id_rol, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = ''doctor''), @hp);';
EXEC #c N'AT-06a: paciente con cuenta y sin CURP se rechaza (547)', 547,
    N'INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento) VALUES (@ctaI, N''Prueba'', N''SinCurp'', ''1990-01-01'');';
-- AT-09: un UPDATE que cambia identificador y hash a la vez deja el identificador, aplica el hash y escribe identifier_change_rejected xd
EXEC #c N'AT-09: el UPDATE no lanza error', 0,
    N'UPDATE dbo.cuenta_usuario SET identificador_institucional = ''REC-77777'', hash_contrasena = @hn WHERE id_cuenta_usuario = @ctaR2;';
EXEC #q N'AT-09: el identificador no cambio y el hash si', N'(SELECT identificador_institucional FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) <> ''REC-77777'' AND (SELECT hash_contrasena FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = @hn';
EXEC #q N'AT-09: se registro identifier_change_rejected con motivo', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaR2 AND tipo_evento = ''identifier_change_rejected'' AND motivo IS NOT NULL AND id_bitacora_evento_cuenta > @ev0)';
EXEC #c N'AT-09: se devuelve el hash a su valor', 0, N'UPDATE dbo.cuenta_usuario SET hash_contrasena = @hp WHERE id_cuenta_usuario = @ctaR2;';
-- Disparador de inmutabilidad de la sesion xd
EXEC #c N'Siembra de sesion para el disparador', 0, N'EXEC #sembrar @ctaA, ''trg1'', @t0, NULL;';
EXEC #cn N'Disparador de sesion: cambiar hash_token se rechaza', 'SESSION_IMMUTABLE', N'UPDATE dbo.sesion_usuario SET hash_token = HASHBYTES(''SHA2_256'', N''otro'') WHERE hash_token = @h;', 'trg1';
EXEC #cn N'Disparador de sesion: cambiar la cuenta se rechaza', 'SESSION_IMMUTABLE', N'UPDATE dbo.sesion_usuario SET id_cuenta_usuario = @ctaB WHERE hash_token = @h;', 'trg1';
EXEC #c N'Disparador de sesion: revocar es posible', 0, N'UPDATE dbo.sesion_usuario SET fecha_revocacion = @t0, motivo_revocacion = ''logout'' WHERE hash_token = @h;', 'trg1';
EXEC #cn N'Disparador de sesion: deshacer la revocacion se rechaza', 'SESSION_IMMUTABLE', N'UPDATE dbo.sesion_usuario SET fecha_revocacion = NULL, motivo_revocacion = NULL WHERE hash_token = @h;', 'trg1';
EXEC #c N'CK de revocacion: motivo sin fecha se rechaza (547)', 547, N'UPDATE dbo.sesion_usuario SET motivo_revocacion = ''logout'' WHERE id_cuenta_usuario = @ctaB AND fecha_revocacion IS NULL;
    INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_ultima_actividad, motivo_revocacion) VALUES (@ctaB, HASHBYTES(''SHA2_256'', N''x''), SYSUTCDATETIME(), ''logout'');';
-- CHECK de eventos: contiene contact_changed y todos los literales de 001 xd
EXEC #q N'CHECK de eventos: contiene contact_changed y todos los valores de 001', N'(SELECT COUNT(*) FROM (VALUES (''account_created''), (''identifier_issued''), (''deactivated''), (''reactivated''), (''role_changed''), (''specialty_changed''), (''identifier_change_rejected''), (''login_succeeded''), (''login_failed''), (''record_registered''), (''record_deactivated''), (''record_reactivated''), (''adult_account_linked''), (''login_email_changed''), (''password_changed''), (''attends_minors_set''), (''attends_minors_reset_rejected''), (''technician_laboratory_changed''), (''schedule_changed''), (''contact_changed'')) AS v(x) JOIN sys.check_constraints AS cc ON cc.name = ''ck_bitacora_evento_cuenta_evento_valido'' WHERE CHARINDEX('''''''' + v.x + '''''''', cc.definition) > 0) = 20';
-- Orden de las ampliaciones por union: dentro de una transaccion que se deshace, otro modulo agrega un valor ficticio y despues M1 agrega el suyo xd
EXEC #c N'Union: ampliar con un valor ficticio y luego con otro, sin perder ninguno', 0,
    N'BEGIN TRANSACTION;
      EXEC dbo.usp_ampliar_check_evento_cuenta N''ck_bitacora_evento_cuenta_evento_valido'', ''zz_prueba_m1'';
      EXEC dbo.usp_ampliar_check_evento_cuenta N''ck_bitacora_evento_cuenta_evento_valido'', ''zz_prueba_m1b'';
      IF (SELECT COUNT(*) FROM sys.check_constraints WHERE name = ''ck_bitacora_evento_cuenta_evento_valido'' AND definition LIKE ''%contact_changed%'' AND definition LIKE ''%zz_prueba_m1''''%'' AND definition LIKE ''%zz_prueba_m1b%'' AND definition LIKE ''%schedule_changed%'' AND definition LIKE ''%account_created%'') <> 1
          THROW 50099, N''La union perdio un valor'', 1;
      EXEC dbo.usp_ampliar_check_evento_cuenta N''ck_bitacora_evento_cuenta_evento_valido'', ''contact_changed'';
      ROLLBACK TRANSACTION;';
EXEC #q N'Union: tras deshacer, el valor ficticio ya no esta y contact_changed si', N'NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = ''ck_bitacora_evento_cuenta_evento_valido'' AND definition LIKE ''%zz_prueba_m1%'') AND EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = ''ck_bitacora_evento_cuenta_evento_valido'' AND definition LIKE ''%contact_changed%'')';
-- La migracion se puede volver a correr: la ampliacion ya aplicada no cambia nada xd
EXEC #c N'Union: volver a ampliar con un valor presente no hace nada', 0, N'EXEC dbo.usp_ampliar_check_evento_cuenta N''ck_bitacora_evento_cuenta_evento_valido'', ''contact_changed'';';
GO

-- ============================================================ xd
-- Forma del acceso y credencial (CA-01, CA-04) xd
-- ============================================================ xd
EXEC #q N'fn_tipo_acceso: valores mal formados dan NULL', N'dbo.fn_tipo_acceso(N''abc'') IS NULL AND dbo.fn_tipo_acceso(N''XYZ-00001'') IS NULL AND dbo.fn_tipo_acceso(N''DOC-CA-00001'') IS NULL AND dbo.fn_tipo_acceso(N''REC-0001'') IS NULL';
EXEC #q N'fn_tipo_acceso: identificadores y correos (ACC-10)', N'dbo.fn_tipo_acceso(N''rec-00001'') = ''staff'' AND dbo.fn_tipo_acceso(N''doc-car-00027'') = ''staff'' AND dbo.fn_tipo_acceso(N'' CAJ-00001 '') = ''staff'' AND dbo.fn_tipo_acceso(N''ADM-00001'') = ''staff'' AND dbo.fn_tipo_acceso(N''DOC-x@y.mx'') = ''email''';
GO
-- CA-01: un acceso mal formado no devuelve filas; CA-04: normaliza y cada rol sembrado inicia con su identificador xd
DECLARE @a nvarchar(254), @n int, @i int = 0;
DECLARE @mal TABLE (a nvarchar(254));
INSERT INTO @mal VALUES (N'abc'), (N'XYZ-00001'), (N'DOC-CA-00001'), (N'REC-0001');
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT a FROM @mal;
OPEN c; FETCH NEXT FROM c INTO @a;
WHILE @@FETCH_STATUS = 0
BEGIN
    DELETE FROM #cred;
    INSERT INTO #cred EXEC dbo.usp_obtener_credencial @acceso = @a;
    SET @n = (SELECT COUNT(*) FROM #cred);
    DECLARE @caso nvarchar(200) = N'CA-01: ' + @a + N' no devuelve filas';
    DECLARE @ok bit = CASE WHEN @n = 0 THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @ok, N'devolvio filas';
    FETCH NEXT FROM c INTO @a;
END;
CLOSE c; DEALLOCATE c;
DECLARE @bien TABLE (a nvarchar(254), rol varchar(20));
INSERT INTO @bien VALUES (N'rec-00001', 'receptionist'), (N'CAJ-00001', 'cashier'), (N'ADM-00001', 'administrator'), (N'doc-car-00001', 'doctor'), (N'  ANAPAULA.IBANEZ@CORREO.DEMO ', 'patient');
DECLARE @rol varchar(20);
DECLARE c2 CURSOR LOCAL FAST_FORWARD FOR SELECT a, rol FROM @bien;
OPEN c2; FETCH NEXT FROM c2 INTO @a, @rol;
WHILE @@FETCH_STATUS = 0
BEGIN
    DELETE FROM #cred;
    INSERT INTO #cred EXEC dbo.usp_obtener_credencial @acceso = @a;
    DECLARE @ok2 bit = CASE WHEN (SELECT COUNT(*) FROM #cred WHERE [role] = @rol AND passwordHash IS NOT NULL) = 1 THEN 1 ELSE 0 END;
    DECLARE @caso2 nvarchar(200) = N'CA-04: ' + RTRIM(@a) + N' da el rol ' + @rol;
    EXEC #verificar @caso2, @ok2, N'sin fila o rol distinto';
    FETCH NEXT FROM c2 INTO @a, @rol;
END;
CLOSE c2; DEALLOCATE c2;
-- Cuenta inactiva: la credencial se devuelve con isActive = 0 (la aplicacion decide despues de verificar el hash, RNF-11) xd
DELETE FROM #cred;
INSERT INTO #cred EXEC dbo.usp_obtener_credencial @acceso = N'REC-00003';
DECLARE @ok3 bit = CASE WHEN (SELECT COUNT(*) FROM #cred WHERE isActive = 0) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: la credencial de una cuenta inactiva se devuelve con isActive = 0', @ok3, N'';
GO
EXEC #c N'usp_obtener_credencial: acceso nulo se rechaza', 51009, N'EXEC dbo.usp_obtener_credencial @acceso = NULL;';

-- ============================================================ xd
-- Intentos fallidos (CA-02, CA-18) xd
-- ============================================================ xd
EXEC #c N'CA-02: intento fallido sin cuenta (acceso desconocido, normalizado)', 0, N'EXEC dbo.usp_registrar_intento_fallido @id_cuenta = NULL, @acceso = @emFU, @ip_cliente = ''10.1.1.1'';';
EXEC #q N'CA-02: se guardo con el acceso en minusculas, sin cuenta y actor del sistema', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_bitacora_evento_cuenta > @ev0 AND tipo_evento = ''login_failed'' AND id_cuenta_usuario IS NULL AND acceso_intentado = ''fantasma'' + CAST(@run AS nvarchar(12)) + ''@prueba.local'' AND tipo_actor = ''system'' AND ip_cliente = ''10.1.1.1'')';
EXEC #c N'CA-02: intento fallido con cuenta guarda la llave', 0, N'EXEC dbo.usp_registrar_intento_fallido @id_cuenta = @ctaA, @acceso = @emAU, @ip_cliente = ''10.1.1.1'';';
EXEC #q N'CA-02: el intento con cuenta lleva la llave interna', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_bitacora_evento_cuenta > @ev0 AND tipo_evento = ''login_failed'' AND id_cuenta_usuario = @ctaA)';
EXEC #c N'usp_registrar_intento_fallido: acceso vacio se rechaza', 51009, N'EXEC dbo.usp_registrar_intento_fallido @id_cuenta = NULL, @acceso = N''  '', @ip_cliente = NULL;';
EXEC #c N'CA-18: dos intentos mas desde otra IP', 0, N'EXEC dbo.usp_registrar_intento_fallido NULL, @emF, ''10.1.1.1''; EXEC dbo.usp_registrar_intento_fallido NULL, @emF, ''10.9.9.9'';';
EXEC #q N'CA-18: dos intentos del acceso desde una IP y uno desde otra en la ventana de una hora', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emF, ''10.1.1.1'', DATEADD(hour, -1, SYSUTCDATETIME()))) = 2 AND (SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emF, ''10.9.9.9'', DATEADD(hour, -1, SYSUTCDATETIME()))) = 1';
EXEC #q N'CA-18: fuera de la ventana no cuentan', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emF, ''10.1.1.1'', DATEADD(hour, 1, SYSUTCDATETIME()))) = 0';
EXEC #c N'CA-18: el procedimiento de conteo con referencia responde', 0, N'EXEC dbo.usp_contar_intentos_fallidos_con_referencia N''fantasma'' , ''10.1.1.1'', 60, @t0;';
EXEC #c N'CA-18: ventana invalida se rechaza', 51009, N'EXEC dbo.usp_contar_intentos_fallidos @acceso = N''x'', @ip_cliente = NULL, @ventana_minutos = 0;';

-- ============================================================ xd
-- Inicio de sesion (CA-03, CA-06) xd
-- ============================================================ xd
EXEC #c N'CA-03: inicio de sesion del paciente A', 0, N'EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = @ctaA, @hash_verificado = @hp, @hash_token = @h, @ip_cliente = ''10.2.2.2'', @minutos_vida_maxima = NULL, @hash_nuevo = NULL, @fecha_referencia = @t0;', 'A1';
EXEC #q N'CA-03: una fila de sesion con token de 32 bytes, IP y sin revocar', N'(SELECT COUNT(*) FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-A1'') AND DATALENGTH(hash_token) = 32 AND ip_cliente = ''10.2.2.2'' AND fecha_revocacion IS NULL AND fecha_vencimiento IS NULL) = 1';
EXEC #q N'CA-03: login_succeeded con IP y el rol como actor', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_bitacora_evento_cuenta > @ev0 AND id_cuenta_usuario = @ctaA AND tipo_evento = ''login_succeeded'' AND ip_cliente = ''10.2.2.2'' AND tipo_actor = ''patient'' AND id_cuenta_actor = @ctaA)';
EXEC #q N'CA-03: ningun resultado de actor trae una columna de hash (la marca bit mustChangePassword de D-150 no lo es)', N'NOT EXISTS (SELECT 1 FROM sys.dm_exec_describe_first_result_set_for_object(OBJECT_ID(''dbo.usp_leer_actor_sesion''), NULL) WHERE (name LIKE ''%hash%'' OR name LIKE ''%password%'') AND NOT (name = ''mustChangePassword'' AND system_type_name = ''bit''))';
EXEC #c N'Vida maxima: sesion con 10 minutos', 0, N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaB, @hp, @h, NULL, 10, NULL, @t0;', 'B1';
EXEC #q N'Vida maxima: la fecha de vencimiento es inicio + 10 minutos', N'(SELECT fecha_vencimiento FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-B1'')) = @tm10';
-- D-103: el bloqueo cuenta por valor de acceso (sin importar la IP) y solo los fallos posteriores al ultimo inicio correcto de la cuenta xd
EXEC #c N'D-103: dos intentos fallidos de la cuenta A desde dos IP, despues de su inicio correcto', 0, N'EXEC dbo.usp_registrar_intento_fallido @ctaA, @emAU, ''10.1.1.1''; EXEC dbo.usp_registrar_intento_fallido @ctaA, @emAU, ''10.7.7.7'';';
EXEC #q N'D-103: sin IP cuenta los dos de ambas IP y no el fallo anterior al inicio correcto', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emAU, NULL, DATEADD(hour, -1, SYSUTCDATETIME()))) = 2';
EXEC #q N'D-103: con IP sigue contando solo esa IP', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emAU, ''10.1.1.1'', DATEADD(hour, -1, SYSUTCDATETIME()))) = 1';
EXEC #c N'D-103: el procedimiento de conteo responde sin IP', 0, N'EXEC dbo.usp_contar_intentos_fallidos @acceso = @emAU, @ip_cliente = NULL, @ventana_minutos = 15;';
EXEC #q N'D-103: un acceso desconocido cuenta todos sus fallos de la ventana, de cualquier IP', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emFU, NULL, DATEADD(hour, -1, SYSUTCDATETIME()))) = 3';
EXEC #q N'D-103: limite de la ventana: un instante posterior a los intentos no los cuenta', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emAU, NULL, DATEADD(minute, 1, SYSUTCDATETIME()))) = 0';
EXEC #c N'D-103: nuevo inicio correcto de la cuenta A', 0, N'EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = @ctaA, @hash_verificado = @hp, @hash_token = @h, @ip_cliente = ''10.7.7.7'', @minutos_vida_maxima = NULL, @hash_nuevo = NULL, @fecha_referencia = @t0;', 'A10';
EXEC #q N'D-103: un inicio correcto termina la racha de cualquier IP', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emAU, NULL, DATEADD(hour, -1, SYSUTCDATETIME()))) = 0';
EXEC #c N'D-103: un fallo despues del inicio correcto', 0, N'EXEC dbo.usp_registrar_intento_fallido @ctaA, @emAU, ''10.9.9.9'';';
EXEC #q N'D-103: la racha vuelve a empezar en uno', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emAU, NULL, DATEADD(hour, -1, SYSUTCDATETIME()))) = 1';
EXEC #q N'D-103: el acceso desconocido no se ve afectado por el inicio de otra cuenta', N'(SELECT failedCount FROM dbo.fn_intentos_fallidos_recientes(@emFU, NULL, DATEADD(hour, -1, SYSUTCDATETIME()))) = 3';
-- D-103: el bloqueo dura 15 minutos completos desde el 5.o fallo consecutivo (racha sin limite de tiempo, cada multiplo de 5 dispara un bloqueo) xd
EXEC #c N'D-103: cuatro fallos de un acceso desconocido desde IP distintas', 0, N'EXEC dbo.usp_registrar_intento_fallido NULL, @emL, ''10.1.1.1''; EXEC dbo.usp_registrar_intento_fallido NULL, @emL, ''10.2.2.2''; EXEC dbo.usp_registrar_intento_fallido NULL, @emL, ''10.3.3.3''; EXEC dbo.usp_registrar_intento_fallido NULL, @emL, ''10.1.1.1'';';
EXEC #q N'D-103: con cuatro fallos la racha vale 4 y no hay bloqueo', N'(SELECT failedCount FROM dbo.fn_bloqueo_acceso(@emL, 5, 15)) = 4 AND (SELECT bloqueadoHasta FROM dbo.fn_bloqueo_acceso(@emL, 5, 15)) IS NULL';
EXEC #c N'D-103: el quinto fallo', 0, N'EXEC dbo.usp_registrar_intento_fallido NULL, @emL, ''10.4.4.4'';';
EXEC #q N'D-103: el bloqueo vence 15 minutos despues del quinto fallo', N'(SELECT DATEDIFF(minute, (SELECT MAX(fecha_registro) FROM dbo.bitacora_evento_cuenta WHERE tipo_evento = ''login_failed'' AND acceso_intentado = dbo.fn_normalizar_acceso(@emL)), bloqueadoHasta) FROM dbo.fn_bloqueo_acceso(@emL, 5, 15)) = 15';
EXEC #q N'D-103: a los 14 minutos sigue bloqueado y a los 16 ya no', N'EXISTS (SELECT 1 FROM dbo.fn_bloqueo_acceso(@emL, 5, 15) WHERE bloqueadoHasta > DATEADD(minute, 14, SYSUTCDATETIME()) AND bloqueadoHasta <= DATEADD(minute, 16, SYSUTCDATETIME()))';
EXEC #c N'D-103: el procedimiento de bloqueo responde con referencia', 0, N'EXEC dbo.usp_consultar_bloqueo_acceso_con_referencia @emL, 5, 15, @t0;';
EXEC #c N'D-103: el procedimiento de bloqueo rechaza parametros no validos', 51009, N'EXEC dbo.usp_consultar_bloqueo_acceso @acceso = @emL, @max_intentos = 0, @minutos_bloqueo = 15;';
EXEC #c N'D-103: fallos seis a nueve (tras vencer el primero) no bloquean', 0, N'EXEC dbo.usp_registrar_intento_fallido NULL, @emL, NULL; EXEC dbo.usp_registrar_intento_fallido NULL, @emL, NULL; EXEC dbo.usp_registrar_intento_fallido NULL, @emL, NULL; EXEC dbo.usp_registrar_intento_fallido NULL, @emL, NULL;';
EXEC #q N'D-103: el disparo vigente sigue siendo el quinto: ya vencido a los 16 minutos', N'(SELECT failedCount FROM dbo.fn_bloqueo_acceso(@emL, 5, 15)) = 9 AND (SELECT bloqueadoHasta FROM dbo.fn_bloqueo_acceso(@emL, 5, 15)) < DATEADD(minute, 16, SYSUTCDATETIME())';
EXEC #c N'D-103: el fallo diez dispara el segundo bloqueo', 0, N'EXEC dbo.usp_registrar_intento_fallido NULL, @emL, NULL;';
EXEC #q N'D-103: el segundo bloqueo vence 15 minutos despues del fallo diez', N'(SELECT bloqueadoHasta FROM dbo.fn_bloqueo_acceso(@emL, 5, 15)) > DATEADD(minute, 14, SYSUTCDATETIME()) AND (SELECT bloqueadoHasta FROM dbo.fn_bloqueo_acceso(@emL, 5, 15)) <= DATEADD(minute, 16, SYSUTCDATETIME())';
-- Camino con el reloj real: fallos con la fecha por omision y el procedimiento concedido sin fecha de referencia (UTC en ambos lados) xd
CREATE TABLE #bloqueo_real (failedCount int, lockRemainingMs int);
EXEC #c N'D-103: el procedimiento concedido responde sin fecha de referencia', 0, N'INSERT INTO #bloqueo_real EXEC dbo.usp_consultar_bloqueo_acceso @acceso = @emL, @max_intentos = 5, @minutos_bloqueo = 15;';
EXEC #q N'D-103: el procedimiento sin referencia ve el segundo bloqueo con entre 14 y 15 minutos restantes', N'(SELECT COUNT(*) FROM #bloqueo_real WHERE failedCount = 10 AND lockRemainingMs > 840000 AND lockRemainingMs <= 900000) = 1';
DROP TABLE #bloqueo_real;
-- Clave del candado: las escrituras que la intercalacion iguala (ancho completo, mayusculas y espacios, ss y su ligadura) dan la misma clave xd
CREATE TABLE #clave (n int, lockKey int);
EXEC #c N'D-103: la clave del candado de cinco escrituras', 0, N'DECLARE @a1 nvarchar(254) = LOWER(@emAU), @w nvarchar(254) = NCHAR(65328) + SUBSTRING(@emAU, 2, 254), @s1 nvarchar(254) = N''strasse@prueba.local'', @s2 nvarchar(254) = N''stra'' + NCHAR(223) + N''e@prueba.local''; INSERT INTO #clave (lockKey) EXEC dbo.usp_clave_candado_acceso @emAU; INSERT INTO #clave (lockKey) EXEC dbo.usp_clave_candado_acceso @a1; INSERT INTO #clave (lockKey) EXEC dbo.usp_clave_candado_acceso @w; INSERT INTO #clave (lockKey) EXEC dbo.usp_clave_candado_acceso @s1; INSERT INTO #clave (lockKey) EXEC dbo.usp_clave_candado_acceso @s2;';
EXEC #q N'D-103: las tres escrituras de la cuenta A comparten clave, y ss con su ligadura tambien', N'(SELECT COUNT(*) FROM #clave) = 5 AND (SELECT COUNT(DISTINCT lockKey) FROM #clave) = 2';
EXEC #c N'D-103: la clave del candado rechaza un acceso vacio', 51009, N'EXEC dbo.usp_clave_candado_acceso N''   '';';
DROP TABLE #clave;
EXEC #c N'D-103: cuatro fallos mas de la cuenta A completan cinco desde su ultimo inicio', 0, N'EXEC dbo.usp_registrar_intento_fallido @ctaA, @emAU, NULL; EXEC dbo.usp_registrar_intento_fallido @ctaA, @emAU, NULL; EXEC dbo.usp_registrar_intento_fallido @ctaA, @emAU, NULL; EXEC dbo.usp_registrar_intento_fallido @ctaA, @emAU, NULL;';
EXEC #q N'D-103: la cuenta A esta bloqueada', N'(SELECT bloqueadoHasta FROM dbo.fn_bloqueo_acceso(@emAU, 5, 15)) > SYSUTCDATETIME()';
EXEC #c N'D-103: inicio correcto de la cuenta A', 0, N'EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = @ctaA, @hash_verificado = @hp, @hash_token = @h, @ip_cliente = NULL, @minutos_vida_maxima = NULL, @hash_nuevo = NULL, @fecha_referencia = @t0;', 'A11';
EXEC #q N'D-103: un inicio correcto levanta el bloqueo y reinicia la racha', N'(SELECT failedCount FROM dbo.fn_bloqueo_acceso(@emAU, 5, 15)) = 0 AND (SELECT bloqueadoHasta FROM dbo.fn_bloqueo_acceso(@emAU, 5, 15)) IS NULL';
-- Autoprueba de la fotografia: sin mutacion la comparacion no encuentra diferencias, y cada mutacion deliberada, dentro de una transaccion que se
-- deshace, debe hacer que la encuentre (cada tabla fotografiada, el contacto aparte, los dos sentidos y un cambio solo de mayusculas). Asi se
-- demuestra que #igual puede fallar; una mutacion que no se pueda aplicar es una falla de la autoprueba xd
EXEC #foto 'auto';
DECLARE @d int, @mut nvarchar(max), @caso_m nvarchar(200), @c bit, @nom_m nvarchar(200);
EXEC #comparar 'auto', @d OUTPUT;
SET @c = CASE WHEN @d = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: sin mutacion la comparacion no encuentra diferencias', @c, N'la fotografia no es estable';
DECLARE @muts TABLE (n int IDENTITY(1,1), caso nvarchar(200), sentencia nvarchar(max));
INSERT INTO @muts (caso, sentencia) VALUES
    (N'el hash de una cuenta', N'UPDATE TOP (1) dbo.cuenta_usuario SET hash_contrasena = hash_contrasena + ''x'';'),
    (N'el telefono de un empleado (solo contacto)', N'UPDATE TOP (1) dbo.empleado SET telefono = ISNULL(telefono, '''') + ''1'';'),
    (N'las mayusculas del nombre de un empleado', N'UPDATE TOP (1) dbo.empleado SET nombre = CASE WHEN nombre COLLATE Latin1_General_BIN2 = UPPER(nombre) THEN LOWER(nombre) ELSE UPPER(nombre) END;'),
    (N'una sesion (ultima actividad)', N'UPDATE TOP (1) dbo.sesion_usuario SET fecha_ultima_actividad = DATEADD(millisecond, 1, fecha_ultima_actividad);'),
    (N'un paciente (mayusculas)', N'UPDATE TOP (1) dbo.paciente SET nombre = CASE WHEN nombre COLLATE Latin1_General_BIN2 = UPPER(nombre) THEN LOWER(nombre) ELSE UPPER(nombre) END;'),
    (N'un tutor (mayusculas)', N'UPDATE TOP (1) dbo.tutor SET nombre = CASE WHEN nombre COLLATE Latin1_General_BIN2 = UPPER(nombre) THEN LOWER(nombre) ELSE UPPER(nombre) END;'),
    (N'un vinculo paciente_tutor', N'UPDATE TOP (1) dbo.paciente_tutor SET parentesco = parentesco + N''x'';'),
    (N'un doctor', N'UPDATE TOP (1) dbo.doctor SET activo = 1 - activo;'),
    (N'un centavo del precio de una cita', N'UPDATE TOP (1) dbo.cita SET precio = precio + 0.01;'),
    (N'una fila de bitacora nueva (sobra)', N'INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, acceso_intentado, tipo_actor) VALUES (NULL, ''login_failed'', N''autoprueba@prueba.local'', ''system'');'),
    (N'una sesion borrada (falta)', N'DELETE TOP (1) FROM dbo.sesion_usuario;'),
    (N'un paciente nuevo (sobra)', N'INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N''Auto'', N''Prueba'', ''2000-01-01'');');
DECLARE @i int = 1, @max int = (SELECT COUNT(*) FROM @muts);
WHILE @i <= @max
BEGIN
    SELECT @caso_m = caso, @mut = sentencia FROM @muts WHERE n = @i;
    SET @d = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @mut;
        EXEC #comparar 'auto', @d OUTPUT;
        ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @d = -2;
    END CATCH;
    SET @c = CASE WHEN @d > 0 THEN 1 ELSE 0 END;
    SET @nom_m = CONCAT(N'Autoprueba: la comparacion detecta un cambio en ', @caso_m);
    EXEC #verificar @nom_m, @c, N'la mutacion no se detecto o no se pudo aplicar';
    SET @i += 1;
END;
-- Con el contacto excluido, un cambio solo de contacto no cuenta xd
SET @d = NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE TOP (1) dbo.empleado SET telefono = ISNULL(telefono, '') + '1';
    EXEC #comparar 'auto', @d OUTPUT, ',empleado_contacto,';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SET @d = -2;
END CATCH;
SET @c = CASE WHEN @d = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: una tabla excluida no cuenta como diferencia', @c, N'la exclusion no funciona';
EXEC #comparar 'auto', @d OUTPUT;
SET @c = CASE WHEN @d = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: tras deshacer las mutaciones la fotografia vuelve a ser igual', @c, N'una mutacion no se deshizo';
GO

EXEC #foto 'f06';
EXEC #cn N'CA-06: cuenta inactiva no crea sesion', 'ACCOUNT_INACTIVE', N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaI, @hp, @h, NULL, NULL, NULL, @t0;', 'I1';
EXEC #q N'CA-06: no hay sesion de la cuenta inactiva', N'NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = @ctaI)';
EXEC #cn N'Compare-and-set: el hash verificado distinto del guardado da PASSWORD_STALE', 'PASSWORD_STALE', N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaA, @hn, @h, NULL, NULL, NULL, @t0;', 'A9';
EXEC #cn N'Inicio: cuenta inexistente', 'VALIDATION_ERROR', N'EXEC dbo.usp_iniciar_sesion_con_referencia 2147483000, @hp, @h, NULL, NULL, NULL, @t0;', 'A9';
EXEC #cn N'Inicio: token nulo', 'VALIDATION_ERROR', N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaA, @hp, NULL, NULL, NULL, NULL, @t0;', 'A9';
EXEC #cn N'Inicio: rehash que no es Argon2id', 'VALIDATION_ERROR', N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaA, @hp, @h, NULL, NULL, ''texto-plano'', @t0;', 'A9';
EXEC #cn N'Inicio: token repetido se traduce a validacion', 'VALIDATION_ERROR', N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaA, @hp, @h, NULL, NULL, NULL, @t0;', 'A1';
EXEC #cn N'Inicio: vida maxima menor que 1', 'VALIDATION_ERROR', N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaA, @hp, @h, NULL, 0, NULL, @t0;', 'A9';
EXEC #igual N'Inicio: ninguno de esos rechazos escribio en cuentas, sesiones, bitacora, personal, pacientes ni citas', 'f06';
EXEC #c N'Rehash: el inicio actualiza el hash guardado', 0, N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaR2, @hp, @h, NULL, NULL, @hn, @t0;', 'R2x';
EXEC #q N'Rehash: la cuenta guarda el hash nuevo', N'(SELECT hash_contrasena FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = @hn';
EXEC #c N'Rehash: se devuelve al hash de prueba', 0, N'UPDATE dbo.cuenta_usuario SET hash_contrasena = @hp WHERE id_cuenta_usuario = @ctaR2;';
GO

-- ============================================================ xd
-- Validacion de la sesion (CA-07) xd
-- ============================================================ xd
EXEC #c N'Siembra de sesiones de validacion', 0, N'EXEC #sembrar @ctaA, ''V1'', @t0, NULL; EXEC #sembrar @ctaA, ''V2'', @t0, 10; EXEC #sembrar @ctaA, ''V3'', @t0, NULL; EXEC #sembrar @ctaA, ''V4'', @t0, NULL;';
EXEC #c N'CA-07: sesion vigente valida y devuelve el actor', 0, N'EXEC dbo.usp_validar_sesion_con_referencia @h, 30, 30, 1, @tm5;', 'V1';
EXEC #q N'CA-07: la ultima actividad se refresco', N'(SELECT fecha_ultima_actividad FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-V1'')) = @tm5';
EXEC #cn N'CA-07: token desconocido', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 30, 30, 1, @t0;', 'desconocido';
EXEC #cn N'CA-07: vencida por inactividad (31 minutos con limite de 30)', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 30, 30, 1, @tm31;', 'V3';
EXEC #q N'CA-07: la inactividad la revoco con idle_expired', N'(SELECT motivo_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-V3'')) = ''idle_expired''';
EXEC #cn N'CA-07: la sesion revocada ya no valida', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, NULL, 1, @t0;', 'V3';
EXEC #cn N'CA-07: vencida por vida maxima (11 minutos con vida de 10)', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, NULL, 1, @tm11;', 'V2';
EXEC #q N'CA-07: la vida maxima la revoco con absolute_expired', N'(SELECT motivo_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-V2'')) = ''absolute_expired''';
EXEC #c N'Q-2: con la inactividad desactivada (NULL) una sesion de dias sigue valida', 0, N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, NULL, 1, @td5;', 'V4';
EXEC #cn N'Validacion: token nulo', 'VALIDATION_ERROR', N'EXEC dbo.usp_validar_sesion_con_referencia NULL, NULL, NULL, 1, @t0;', 'V4';
-- ============================================================ xd
-- D-135 (inactividad por rol) y D-134 (personal fuera de la red), parte de base xd
-- ============================================================ xd
EXEC #c N'Siembra de sesiones por rol y red', 0, N'EXEC #sembrar @ctaR1, ''N1'', @t0, NULL; EXEC #sembrar @ctaR1, ''N2'', @t0, NULL; EXEC #sembrar @ctaA, ''N3'', @t0, NULL; EXEC #sembrar @ctaA, ''N4'', @t0, NULL; EXEC #sembrar @ctaR1, ''N5'', @t0, NULL; EXEC #sembrar @ctaA, ''N6'', @t0, NULL; EXEC #sembrar @ctaA, ''N10'', @t0, NULL;';
EXEC #c N'D-135: personal vigente a los 14 minutos (limite 15)', 0, N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 1, @tm14;', 'N1';
EXEC #cn N'D-135: personal vencido a los 16 minutos (limite 15)', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 1, @tm16;', 'N2';
EXEC #q N'D-135: el personal vencido se revoco con idle_expired', N'(SELECT motivo_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-N2'')) = ''idle_expired''';
EXEC #c N'D-135: paciente vigente a los 29 minutos (limite 30)', 0, N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 1, @tm29;', 'N3';
EXEC #cn N'D-135: paciente vencido a los 31 minutos (limite 30)', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 1, @tm31;', 'N4';
EXEC #q N'D-135: el paciente vencido se revoco con idle_expired', N'(SELECT motivo_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-N4'')) = ''idle_expired''';
EXEC #c N'D-135: personal con NULL (sin inactividad) y paciente con 30: el personal sigue valido', 0, N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, 30, 1, @td5;', 'N5';
EXEC #cn N'D-135: un grupo en NULL no apaga al otro (paciente con 30 a los 5 dias)', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, 30, 1, @td5;', 'N6';
GO
EXEC #c N'Siembra de sesiones fuera de la red', 0, N'EXEC #sembrar @ctaR1, ''F1'', @t0, NULL; EXEC #sembrar @ctaR1, ''F2'', @t0, NULL; EXEC #sembrar @ctaR1, ''F3'', @t0, NULL;';
GO
EXEC #foto 'f134';
EXEC #cn N'D-134: personal fuera de la red', 'OUTSIDE_HOSPITAL_NETWORK', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 0, @tm1;', 'F1';
EXEC #cn N'D-134: personal vencido usado desde fuera tambien da 51280', 'OUTSIDE_HOSPITAL_NETWORK', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 0, @tm20;', 'F3';
EXEC #cn N'D-134: personal fuera de la red con el limite en NULL', 'OUTSIDE_HOSPITAL_NETWORK', N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, NULL, 0, @tm1;', 'F2';
EXEC #igual N'D-134: fuera de la red no refresco la actividad ni revoco nada (ninguna fila cambio)', 'f134';
EXEC #q N'D-134: la sesion vencida usada desde fuera sigue sin revocar', N'(SELECT fecha_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-F3'')) IS NULL';
EXEC #c N'D-134: la misma sesion dentro de la red sigue valiendo (CA-11: se conserva)', 0, N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 1, @tm2;', 'F1';
EXEC #cn N'D-134: la sesion usada desde fuera no cuenta como actividad (a los 16 minutos vence)', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 1, @tm16;', 'F2';
EXEC #q N'D-134: vencio por idle_expired', N'(SELECT motivo_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-F2'')) = ''idle_expired''';
EXEC #cn N'D-134: la sesion vencida usada desde fuera pero revocada ya no es 51280 sino 51075', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 0, @tm17;', 'F2';
EXEC #c N'D-134: el paciente desde fuera de la red si valida', 0, N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, 0, @tm1;', 'N10';
EXEC #cn N'Validacion: red NULL', 'VALIDATION_ERROR', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 30, NULL, @t0;', 'N1';
EXEC #cn N'Validacion: minutos de personal menores que 1', 'VALIDATION_ERROR', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 0, 30, 1, @t0;', 'N1';
EXEC #cn N'Validacion: minutos de paciente menores que 1', 'VALIDATION_ERROR', N'EXEC dbo.usp_validar_sesion_con_referencia @h, 15, 0, 1, @t0;', 'N1';
EXEC #c N'Firma vieja: la envoltura con @minutos_inactividad falla (201: faltan los parametros nuevos, que se revisan antes que el inexistente)', 201, N'EXEC dbo.usp_validar_sesion @hash_token = @h, @minutos_inactividad = NULL;', 'N1';
EXEC #c N'Firma nueva: usp_validar_sesion exige los cuatro parametros (201)', 201, N'EXEC dbo.usp_validar_sesion @hash_token = @h;', 'N1';
EXEC #c N'Envoltura nueva: un token desconocido da SESSION_INVALID con los cuatro parametros', 51075, N'EXEC dbo.usp_validar_sesion @hash_token = @h, @minutos_inactividad_personal = 15, @minutos_inactividad_paciente = 30, @en_red_hospital = 1;', 'desconocido';
GO

-- Cuenta desactivada mientras la sesion sigue vigente xd
EXEC #c N'Siembra para la cuenta desactivada', 0, N'EXEC #sembrar @ctaI, ''I2'', @t0, NULL;';
EXEC #cn N'CA-07: cuenta inactiva con sesion sin revocar', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, NULL, 1, @tm1;', 'I2';
EXEC #q N'CA-07: se revoco con account_deactivated', N'(SELECT motivo_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-I2'')) = ''account_deactivated''';
GO

-- ============================================================ xd
-- Cierre de sesion (CA-12) xd
-- ============================================================ xd
EXEC #c N'Siembra de sesiones de cierre', 0, N'EXEC #sembrar @ctaB, ''L1'', @t0, NULL; EXEC #sembrar @ctaB, ''L2'', @t0, NULL; EXEC #sembrar @ctaR1, ''L3'', @t0, NULL;';
GO
EXEC #foto 'f12';
GO
EXEC #c N'CA-12: usp_cerrar_sesion revoca solo esa sesion', 0, N'EXEC dbo.usp_cerrar_sesion_con_referencia @h, @tm1;', 'L1';
EXEC #q N'CA-12: motivo logout', N'(SELECT motivo_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-L1'')) = ''logout''';
EXEC #cn N'CA-12: validar despues del cierre da SESSION_INVALID', 'SESSION_INVALID', N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, NULL, 1, @tm2;', 'L1';
EXEC #c N'CA-12: la otra sesion de la misma cuenta sigue valida', 0, N'EXEC dbo.usp_validar_sesion_con_referencia @h, NULL, NULL, 1, @tm2;', 'L2';
EXEC #c N'CA-12: cerrar dos veces es idempotente', 0, N'EXEC dbo.usp_cerrar_sesion_con_referencia @h, @tm3;', 'L1';
EXEC #c N'CA-12: cerrar un token desconocido no falla', 0, N'EXEC dbo.usp_cerrar_sesion_con_referencia @h, @tm3;', 'nadie';
EXEC #igual N'CA-12: cerrar no toco cuentas, bitacora, personal, pacientes ni citas (solo cambian las sesiones)', 'f12', ',sesion_usuario,';
EXEC #q N'CA-12: la sesion de otra cuenta sigue sin revocar', N'(SELECT fecha_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-L3'')) IS NULL';

-- ============================================================ xd
-- Cambio de contrasena (CA-14) xd
-- ============================================================ xd
EXEC #c N'Siembra para el cambio de contrasena', 0, N'EXEC #sembrar @ctaA, ''P1'', @t0, NULL; EXEC #sembrar @ctaA, ''P2'', @t0, NULL; EXEC #sembrar @ctaA, ''P3'', @t0, NULL;';
EXEC #c N'usp_obtener_credencial_sesion devuelve el hash de la cuenta', 0, N'EXEC dbo.usp_obtener_credencial_sesion @h;', 'P1';
EXEC #cn N'usp_obtener_credencial_sesion: sesion revocada', 'SESSION_INVALID', N'EXEC dbo.usp_obtener_credencial_sesion @h;', 'L1';
EXEC #foto 'f14';
EXEC #cn N'CA-14: hash actual distinto del guardado da PASSWORD_STALE', 'PASSWORD_STALE', N'EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @h, @hn, @hn, 1, @t0;', 'P1';
EXEC #cn N'CA-14: el hash nuevo debe ser Argon2id', 'VALIDATION_ERROR', N'EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @h, @hp, ''claro'', 1, @t0;', 'P1';
EXEC #igual N'CA-14: esos rechazos no cambiaron ninguna fila protegida', 'f14';
EXEC #q N'CA-14: sin evento ni cambio tras los rechazos', N'(SELECT hash_contrasena FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaA) = @hp AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaA AND tipo_evento = ''password_changed'' AND id_bitacora_evento_cuenta > @ev0)';
EXEC #c N'CA-14: cambio correcto (por omision revoca las otras sesiones)', 0, N'EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @h, @hp, @hn, 1, @tm10;', 'P1';
EXEC #q N'CA-14: la credencial devuelve el hash nuevo', N'(SELECT hash_contrasena FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaA) = @hn';
EXEC #q N'CA-14: password_changed con valores nulos y la cuenta como actor', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaA AND tipo_evento = ''password_changed'' AND valor_anterior IS NULL AND valor_nuevo IS NULL AND id_cuenta_actor = @ctaA AND tipo_actor = ''patient'' AND id_bitacora_evento_cuenta > @ev0)';
EXEC #q N'CA-14: las otras sesiones quedaron password_changed y la actual sigue vigente', N'(SELECT COUNT(*) FROM dbo.sesion_usuario WHERE id_cuenta_usuario = @ctaA AND motivo_revocacion = ''password_changed'' AND hash_token IN (HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-P2''), HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-P3''))) = 2 AND (SELECT fecha_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-P1'')) IS NULL';
EXEC #c N'Siembra para el cambio sin revocar', 0, N'EXEC #sembrar @ctaA, ''P4'', @t0, NULL;';
EXEC #c N'CA-14: con @revocar_otras = 0 las demas siguen validas', 0, N'EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @h, @hn, @hp, 0, @tm11;', 'P1';
EXEC #q N'CA-14: la sesion P4 sigue vigente', N'(SELECT fecha_revocacion FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-P4'')) IS NULL';
EXEC #c N'Cambio de contrasena del doctor y del paciente por el mismo procedimiento (sin depender del rol)', 0, N'EXEC #sembrar @ctaR1, ''P5'', @t0, NULL; EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @h, @hp, @hn, 1, @tm12; UPDATE dbo.cuenta_usuario SET hash_contrasena = @hp WHERE id_cuenta_usuario = @ctaR1;', 'P5';

-- ============================================================ xd
-- Cambio de correo de acceso (CA-15) xd
-- ============================================================ xd
EXEC #c N'Siembra para el correo', 0, N'EXEC #sembrar @ctaA, ''E1'', @t0, NULL; EXEC #sembrar @ctaR1, ''E2'', @t0, NULL;';
EXEC #foto 'f15';
EXEC #cn N'CA-15: correo ocupado escrito con otras mayusculas', 'EMAIL_TAKEN', N'EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, @emBU, @tm20;', 'E1';
EXEC #cn N'CA-15: correo ocupado escrito con una letra de ancho completo (la intercalacion lo iguala)', 'EMAIL_TAKEN', N'DECLARE @w nvarchar(254) = NCHAR(65328) + SUBSTRING(LTRIM(@emBU), 2, 254); EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, @w, @tm20;', 'E1';
EXEC #q N'CA-15: el correo de A no cambio y no hay evento', N'(SELECT correo_acceso FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaA) = ''pa'' + CAST(@run AS nvarchar(12)) + ''@prueba.local'' AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaA AND tipo_evento = ''login_email_changed'' AND id_bitacora_evento_cuenta > @ev0)';
EXEC #cn N'CA-15: contrasena actual vieja', 'PASSWORD_STALE', N'EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hn, @emN, @tm20;', 'E1';
EXEC #cn N'CA-15: correo invalido', 'VALIDATION_ERROR', N'EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, N''sin-arroba'', @tm20;', 'E1';
EXEC #cn N'CA-15: dos arrobas', 'VALIDATION_ERROR', N'EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, N''a@b@c.mx'', @tm20;', 'E1';
EXEC #cn N'CA-15: el personal no cambia correo de acceso (solo rol patient)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, N''x@y.mx'', @tm20;', 'E2';
EXEC #igual N'CA-15: los rechazos (correo ocupado, contrasena vieja, formas invalidas, personal) no cambiaron ninguna fila protegida', 'f15';
EXEC #c N'CA-15: correo libre', 0, N'EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, @emNU, @tm21;', 'E1';
EXEC #q N'CA-15: guardado en minusculas con login_email_changed sin valores', N'(SELECT correo_acceso FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaA) = ''nuevo'' + CAST(@run AS nvarchar(12)) + ''@prueba.local'' AND EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaA AND tipo_evento = ''login_email_changed'' AND valor_anterior IS NULL AND valor_nuevo IS NULL AND id_bitacora_evento_cuenta > @ev0)';
EXEC #c N'CA-15: el mismo correo es exito sin cambio ni evento nuevo', 0, N'EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, @emN, @tm22;', 'E1';
EXEC #q N'CA-15: un solo evento login_email_changed', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaA AND tipo_evento = ''login_email_changed'' AND id_bitacora_evento_cuenta > @ev0) = 1';
-- Revision de la PR 9: parametro ancho, sin truncar; blancos y caracteres de control se rechazan xd
EXEC #foto 'f15b';
EXEC #c N'PR 9: el CHECK de normalizacion rechaza un correo de acceso con un espacio al final (547)', 547, N'BEGIN TRANSACTION; UPDATE dbo.cuenta_usuario SET correo_acceso = correo_acceso + N'' '' WHERE id_cuenta_usuario = @ctaA; ROLLBACK TRANSACTION;';
EXEC #cn N'PR 9: correo de acceso de 270 caracteres (su recorte a 254 seria valido) se rechaza sin truncarse', 'VALIDATION_ERROR', N'DECLARE @largo nvarchar(4000) = REPLICATE(N''a'', 240) + N''@prueba.mx'' + REPLICATE(N''x'', 20); EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, @largo, @tm23;', 'E1';
EXEC #cn N'PR 9: correo de acceso con tabulador se rechaza', 'VALIDATION_ERROR', N'DECLARE @x nvarchar(100) = N''ta'' + NCHAR(9) + N''b@prueba.mx''; EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, @x, @tm23;', 'E1';
EXEC #cn N'PR 9: correo de acceso con espacio no separable se rechaza', 'VALIDATION_ERROR', N'DECLARE @x nvarchar(100) = N''ta'' + NCHAR(160) + N''b@prueba.mx''; EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @h, @hp, @x, @tm23;', 'E1';
EXEC #igual N'PR 9: esos rechazos no cambiaron ninguna fila protegida', 'f15b';
EXEC #q N'PR 9: esos rechazos no cambiaron el correo ni agregaron eventos', N'(SELECT correo_acceso FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaA) = ''nuevo'' + CAST(@run AS nvarchar(12)) + ''@prueba.local'' AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaA AND tipo_evento = ''login_email_changed'' AND id_bitacora_evento_cuenta > @ev0) = 1';
-- El correo nuevo se encuentra como credencial xd
DECLARE @nuevo nvarchar(254) = (SELECT N'NUEVO' + CAST(run AS nvarchar(12)) + N'@prueba.local' FROM #cfg);
DELETE FROM #cred;
INSERT INTO #cred EXEC dbo.usp_obtener_credencial @acceso = @nuevo;
DECLARE @oka bit = CASE WHEN (SELECT COUNT(*) FROM #cred WHERE [role] = 'patient') = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-15: la credencial se encuentra con el correo nuevo', @oka, N'';
GO

-- ============================================================ xd
-- Contacto del personal (CA-16) xd
-- ============================================================ xd
EXEC #c N'Siembra para el contacto', 0, N'EXEC #sembrar @ctaR1, ''K1'', @t0, NULL; EXEC #sembrar @ctaA, ''K2'', @t0, NULL;';
EXEC #foto 'f16';
EXEC #c N'CA-16: el personal cambia su correo de contacto y telefono', 0, N'EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @h, N''  Nuevo.Contacto@Prueba.Local '', ''55 1234-5678'', @tm30;', 'K1';
EXEC #q N'CA-16: cambiaron solo correo_contacto y telefono', N'(SELECT correo_contacto FROM dbo.empleado WHERE id_empleado = @empR1) = ''Nuevo.Contacto@Prueba.Local'' AND (SELECT telefono FROM dbo.empleado WHERE id_empleado = @empR1) = ''55 1234-5678''';
EXEC #igual N'CA-16: ninguna otra columna de empleado, cuenta, doctor, paciente ni cita cambio (cambian solo el contacto, la sesion y la bitacora)', 'f16', ',empleado_contacto,sesion_usuario,bitacora_evento_cuenta,';
EXEC #q N'CA-16: evento contact_changed con la cuenta y el empleado', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaR1 AND id_empleado = @empR1 AND tipo_evento = ''contact_changed'' AND tipo_actor = ''receptionist'' AND id_cuenta_actor = @ctaR1 AND id_bitacora_evento_cuenta > @ev0)';
EXEC #foto 'f16r';
EXEC #cn N'CA-16: una cuenta sin registro de empleado (paciente) no puede', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @h, N''a@b.mx'', ''5555555555'', @tm31;', 'K2';
EXEC #cn N'CA-16: telefono con letras', 'VALIDATION_ERROR', N'EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @h, NULL, ''55abc'', @tm31;', 'K1';
EXEC #cn N'CA-16: correo de contacto invalido', 'VALIDATION_ERROR', N'EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @h, N''sin arroba'', NULL, @tm31;', 'K1';
EXEC #igual N'CA-16: los rechazos de contacto no cambiaron ninguna fila protegida', 'f16r', ',sesion_usuario,';
EXEC #c N'CA-16: NULL borra los datos de contacto', 0, N'EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @h, NULL, NULL, @tm32;', 'K1';
EXEC #q N'CA-16: contacto borrado', N'(SELECT correo_contacto FROM dbo.empleado WHERE id_empleado = @empR1) IS NULL AND (SELECT telefono FROM dbo.empleado WHERE id_empleado = @empR1) IS NULL';
-- Revision de la PR 9: nada se trunca antes de validarse xd
EXEC #foto 'f16b';
EXEC #cn N'PR 9: telefono de 21 caracteres se rechaza sin truncarse', 'VALIDATION_ERROR', N'EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @h, NULL, ''123456789012345678901'', @tm33;', 'K1';
EXEC #cn N'PR 9: correo de contacto de 270 caracteres (su recorte a 254 seria valido) se rechaza', 'VALIDATION_ERROR', N'DECLARE @largo nvarchar(4000) = REPLICATE(N''c'', 240) + N''@prueba.mx'' + REPLICATE(N''x'', 20); EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @h, @largo, NULL, @tm33;', 'K1';
EXEC #cn N'PR 9: correo de contacto con tabulador se rechaza', 'VALIDATION_ERROR', N'DECLARE @x nvarchar(100) = N''co'' + NCHAR(9) + N''n@prueba.mx''; EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @h, @x, NULL, @tm33;', 'K1';
EXEC #igual N'PR 9: esos rechazos de contacto no cambiaron ninguna fila protegida', 'f16b', ',sesion_usuario,';
EXEC #q N'PR 9: el contacto sigue borrado tras esos rechazos', N'(SELECT correo_contacto FROM dbo.empleado WHERE id_empleado = @empR1) IS NULL AND (SELECT telefono FROM dbo.empleado WHERE id_empleado = @empR1) IS NULL';
GO

-- ============================================================ xd
-- Estado de cuentas (SPEC-004 conducta 7 y CA-12, CA-20, CA-22, CA-24, CA-29, CA-30, CA-31, CA-33; D-71) xd
-- ============================================================ xd
EXEC #c N'Siembra: administrador y recepcionista con sesion; la recepcionista R2 con dos sesiones', 0,
    N'EXEC #sembrar @ctaAd, ''S1'', @t0, NULL; EXEC #sembrar @ctaR1, ''S2'', @t0, NULL; EXEC #sembrar @ctaR2, ''S3'', @t0, NULL; EXEC #sembrar @ctaR2, ''S4'', @t0, NULL; EXEC #sembrar @ctaC1, ''S5'', @t0, NULL; EXEC #sembrar @ctaC1, ''S6'', @t0, NULL; EXEC #sembrar @ctaA, ''S7'', @t0, NULL;';
-- CA-13: el administrador desactiva una recepcionista con dos sesiones xd
EXEC #c N'CA-13: el administrador desactiva a R2', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 0, N''Prueba de baja'', ''10.3.3.3'', @tm40;', 'S1';
EXEC #q N'CA-13: la cuenta quedo inactiva con su identificador y fecha de desactivacion', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = 0 AND (SELECT identificador_institucional FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) IS NOT NULL AND (SELECT fecha_desactivacion FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = @tm40';
EXEC #q N'CA-13: las tres sesiones de R2 (dos sembradas y la del rehash) quedaron account_deactivated', N'(SELECT COUNT(*) FROM dbo.sesion_usuario WHERE id_cuenta_usuario = @ctaR2 AND motivo_revocacion = ''account_deactivated'') = 3 AND NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = @ctaR2 AND fecha_revocacion IS NULL)';
EXEC #q N'CA-13/CA-31: evento deactivated con motivo, IP, actor administrador y la misma fecha', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaR2 AND tipo_evento = ''deactivated'' AND motivo = N''Prueba de baja'' AND ip_cliente = ''10.3.3.3'' AND tipo_actor = ''administrator'' AND id_cuenta_actor = @ctaAd AND fecha_registro = @tm40 AND id_bitacora_evento_cuenta > @ev0)';
EXEC #cn N'CA-13: desactivar dos veces', 'ACCOUNT_STATE_UNCHANGED', N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 0, N''otra vez'', NULL, @tm41;', 'S1';
EXEC #c N'CA-29: el administrador reactiva a R2 (mismo identificador)', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 1, N''Prueba de alta'', NULL, @tm42;', 'S1';
EXEC #q N'CA-29: activa de nuevo, con reactivated, la llave del administrador y el motivo', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = 1 AND EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaR2 AND tipo_evento = ''reactivated'' AND motivo = N''Prueba de alta'' AND id_cuenta_actor = @ctaAd AND id_bitacora_evento_cuenta > @ev0)';
-- Revision de la PR 9: varios ciclos de baja y alta (las dos fechas guardan el ultimo evento de cada tipo; la bitacora guarda todos) xd
EXEC #c N'PR 9: R2 inicia sesion tras la reactivacion', 0, N'DECLARE @hh varchar(255) = (SELECT hash_contrasena FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2); EXEC dbo.usp_iniciar_sesion_con_referencia @ctaR2, @hh, @h, NULL, NULL, NULL, @tm44;', 'S8';
EXEC #c N'PR 9: segunda desactivacion de R2 (antes chocaba con ck_cuenta_usuario_reactivacion)', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 0, N''Segunda baja'', NULL, @tm45;', 'S1';
EXEC #q N'PR 9: inactiva, con la ultima baja posterior a la ultima alta y la sesion nueva revocada', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = 0 AND (SELECT fecha_desactivacion FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = @tm45 AND (SELECT fecha_reactivacion FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = @tm42 AND EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE hash_token = HASHBYTES(''SHA2_256'', N''tok-'' + CAST(@run AS nvarchar(12)) + N''-S8'') AND motivo_revocacion = ''account_deactivated'')';
EXEC #c N'PR 9: segunda reactivacion de R2', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 1, N''Segunda alta'', NULL, @tm46;', 'S1';
EXEC #q N'PR 9: activa, con dos eventos deactivated y dos reactivated desde el inicio de la prueba', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = 1 AND (SELECT fecha_reactivacion FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaR2) = @tm46 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaR2 AND tipo_evento = ''deactivated'' AND id_bitacora_evento_cuenta > @ev0) = 2 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaR2 AND tipo_evento = ''reactivated'' AND id_bitacora_evento_cuenta > @ev0) = 2';
EXEC #foto 'f30';
EXEC #cn N'CA-30: el administrador sobre un cajero', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaC1, 0, N''no'', NULL, @tm43;', 'S1';
EXEC #cn N'CA-30/P-02: el administrador sobre un administrador', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaAd, 0, N''no'', NULL, @tm43;', 'S1';
EXEC #cn N'CA-30: una recepcionista no usa el camino del administrador', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 0, N''no'', NULL, @tm43;', 'S2';
EXEC #cn N'CA-30: un paciente no usa el camino del administrador', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 0, N''no'', NULL, @tm43;', 'S7';
EXEC #cn N'CA-30: cuenta inexistente', 'ACCOUNT_NOT_FOUND', N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, 2147483000, 0, N''no'', NULL, @tm43;', 'S1';
EXEC #cn N'Estado: motivo vacio', 'VALIDATION_ERROR', N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 0, N''   '', NULL, @tm43;', 'S1';
EXEC #cn N'Estado: sesion revocada no puede actuar', 'SESSION_INVALID', N'EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @h, @ctaR2, 0, N''x'', NULL, @tm43;', 'S3';
EXEC #igual N'CA-30: los rechazos del camino del administrador no cambiaron ninguna fila protegida (solo se refresca la actividad de sesiones)', 'f30', ',sesion_usuario,';
-- Interno: ningun actor puede cambiar la cuenta de una recepcionista salvo el administrador; un paciente sobre si mismo xd
EXEC #foto 'f33';
EXEC #cn N'CA-30: el interno rechaza a una recepcionista sobre otra recepcionista', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @a bit, @b datetime2(3), @c int, @d int; EXEC dbo.usp_cambiar_estado_cuenta_interno @ctaR2, 0, N''no'', @ctaR1, NULL, 0, @t0, @a OUTPUT, @b OUTPUT, @c OUTPUT, @d OUTPUT;';
EXEC #cn N'CA-30: el interno rechaza a un cajero como actor', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @a bit, @b datetime2(3), @c int, @d int; EXEC dbo.usp_cambiar_estado_cuenta_interno @ctaR2, 0, N''no'', @ctaC1, NULL, 0, @t0, @a OUTPUT, @b OUTPUT, @c OUTPUT, @d OUTPUT;';
EXEC #cn N'CA-30: el interno rechaza a un doctor como actor', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @a bit, @b datetime2(3), @c int, @d int; EXEC dbo.usp_cambiar_estado_cuenta_interno @ctaR2, 0, N''no'', @ctaDoc, NULL, 0, @t0, @a OUTPUT, @b OUTPUT, @c OUTPUT, @d OUTPUT;';
EXEC #cn N'CA-33: un paciente sobre su propia cuenta (no hay autobaja)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @a bit, @b datetime2(3), @c int, @d int; EXEC dbo.usp_cambiar_estado_cuenta_interno @ctaA, 0, N''no'', @ctaA, NULL, 0, @t0, @a OUTPUT, @b OUTPUT, @c OUTPUT, @d OUTPUT;';
EXEC #q N'CA-33: la cuenta del paciente sigue activa', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaA) = 1';
EXEC #cn N'D-71: el interno no admite un actor administrador sobre un doctor', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @a bit, @b datetime2(3), @c int, @d int; EXEC dbo.usp_cambiar_estado_cuenta_interno @ctaDoc, 0, N''no'', @ctaAd, NULL, 0, @t0, @a OUTPUT, @b OUTPUT, @c OUTPUT, @d OUTPUT;';
EXEC #q N'D-71: ninguna cuenta cambio de rol por estos procedimientos', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario cu JOIN dbo.rol r ON r.id_rol = cu.id_rol WHERE cu.id_cuenta_usuario IN (@ctaR1, @ctaR2, @ctaAd, @ctaC1, @ctaC2, @ctaA) AND r.codigo IN (''receptionist'', ''administrator'', ''cashier'', ''patient'')) = 6';
-- Rollback: una fecha anterior a la creacion de la cuenta viola un CHECK despues del UPDATE; no queda ni el cambio ni el evento (CA-31) xd
EXEC #c N'CA-31: una falla despues del UPDATE deja todo como estaba (CHECK de fechas, 547)', 547, N'DECLARE @a bit, @b datetime2(3), @c int, @d int; EXEC dbo.usp_cambiar_estado_cuenta_interno @ctaC2, 0, N''falla'', @ctaR1, NULL, 1, @ty5, @a OUTPUT, @b OUTPUT, @c OUTPUT, @d OUTPUT;';
EXEC #igual N'CA-33/D-71/CA-31: los rechazos del interno y la falla despues del UPDATE no dejaron ninguna fila protegida cambiada', 'f33';
EXEC #q N'CA-31: la cuenta C2 sigue activa y sin evento de baja', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaC2) = 1 AND (SELECT activo FROM dbo.empleado WHERE id_empleado = @empC2) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaC2 AND tipo_evento = ''deactivated'' AND id_bitacora_evento_cuenta > @ev0)';
-- Recepcion sobre personal xd
EXEC #c N'CA-20: recepcion desactiva a un cajero con dos sesiones', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empC1, 0, N''Baja del cajero'', ''10.4.4.4'', @tm50;', 'S2';
EXEC #q N'CA-20: cuenta y empleado inactivos, identificador conservado y sesiones revocadas', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaC1) = 0 AND (SELECT activo FROM dbo.empleado WHERE id_empleado = @empC1) = 0 AND (SELECT identificador_institucional FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaC1) IS NOT NULL AND (SELECT COUNT(*) FROM dbo.sesion_usuario WHERE id_cuenta_usuario = @ctaC1 AND motivo_revocacion = ''account_deactivated'') = 2';
EXEC #q N'CA-20: evento deactivated con la recepcionista como actor, motivo e IP', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaC1 AND id_empleado = @empC1 AND tipo_evento = ''deactivated'' AND tipo_actor = ''receptionist'' AND id_cuenta_actor = @ctaR1 AND motivo = N''Baja del cajero'' AND ip_cliente = ''10.4.4.4'' AND id_bitacora_evento_cuenta > @ev0)';
EXEC #cn N'CA-20: el cajero inactivo no inicia sesion', 'ACCOUNT_INACTIVE', N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaC1, @hp, @h, NULL, NULL, NULL, @tm51;', 'S9';
EXEC #c N'CA-22/CA-24: recepcion reactiva al cajero (mismo identificador)', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empC1, 1, N''Alta del cajero'', NULL, @tm52;', 'S2';
EXEC #q N'CA-24: activo de nuevo, con reactivated', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaC1) = 1 AND EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaC1 AND tipo_evento = ''reactivated'' AND id_cuenta_actor = @ctaR1 AND id_bitacora_evento_cuenta > @ev0)';
EXEC #c N'PR 9: segunda baja del cajero por recepcion', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empC1, 0, N''Segunda baja del cajero'', NULL, @tm56;', 'S2';
EXEC #c N'PR 9: segunda alta del cajero por recepcion', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empC1, 1, N''Segunda alta del cajero'', NULL, @tm57;', 'S2';
EXEC #q N'PR 9: el cajero queda activo con las fechas de su ultimo ciclo', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaC1) = 1 AND (SELECT fecha_desactivacion FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaC1) = @tm56 AND (SELECT fecha_reactivacion FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaC1) = @tm57';
EXEC #c N'CA-12: recepcion reactiva a un doctor desactivado', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empDI, 1, N''Alta del doctor'', NULL, @tm53;', 'S2';
EXEC #q N'CA-12: cuenta, empleado y doctor activos', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaDI) = 1 AND (SELECT activo FROM dbo.empleado WHERE id_empleado = @empDI) = 1 AND (SELECT activo FROM dbo.doctor WHERE id_doctor = @empDI) = 1';
EXEC #foto 'f22';
EXEC #c N'CA-22 (016, REC-35): un doctor sin citas asignadas se da de baja', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empDI, 0, N''Baja del doctor'', NULL, @tm54;', 'S2';
EXEC #q N'CA-22: el doctor quedo inactivo con su evento de baja y nada se borro', N'(SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @ctaDI) = 0 AND EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = @ctaDI AND tipo_evento = ''deactivated'' AND id_bitacora_evento_cuenta > @ev0) AND (SELECT activo FROM dbo.doctor WHERE id_doctor = @empDI) = 0';
-- (la baja ya no se rechaza: la fotografia f22 se retomo en el caso siguiente) xd
EXEC #foto 'f22b';
EXEC #cn N'CA-22: recepcion sobre una recepcionista', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empR2, 0, N''no'', NULL, @tm55;', 'S2';
EXEC #cn N'CA-22: recepcion sobre un administrador', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empAd, 0, N''no'', NULL, @tm55;', 'S2';
EXEC #cn N'Un tecnico (sin cuenta) da ACCOUNT_NOT_FOUND', 'ACCOUNT_NOT_FOUND', N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empTec, 0, N''no'', NULL, @tm55;', 'S2';
EXEC #cn N'Un empleado inexistente da ACCOUNT_NOT_FOUND', 'ACCOUNT_NOT_FOUND', N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, 2147483000, 0, N''no'', NULL, @tm55;', 'S2';
EXEC #cn N'Solo recepcion usa el camino del personal (el administrador no)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @h, @empC1, 0, N''no'', NULL, @tm55;', 'S1';
EXEC #igual N'CA-22: los rechazos del camino del personal no cambiaron ninguna fila protegida', 'f22b', ',sesion_usuario,';
GO

-- ============================================================ xd
-- Lecturas del paciente revisadas en SQL (CA-08, CA-09) xd
-- ============================================================ xd
EXEC #c N'CA-08: el paciente A lee sus citas', 0, N'EXEC dbo.usp_listar_citas_paciente @ctaA, @pacA;';
EXEC #cn N'CA-08: la cuenta de A no lee las citas de B', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_listar_citas_paciente @ctaA, @pacB;';
EXEC #cn N'CA-08: la cuenta de A no lee los reembolsos de B', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_listar_reembolsos_paciente @ctaA, @pacB;';
EXEC #c N'CA-08: el paciente A lee sus reembolsos', 0, N'EXEC dbo.usp_listar_reembolsos_paciente @ctaA, @pacA;';
EXEC #cn N'CA-08: una recepcionista no lee por el camino del paciente', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_listar_citas_paciente @ctaR1, @pacA;';
EXEC #cn N'CA-08: una cuenta inactiva no lee', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_listar_citas_paciente @ctaI, @pacA;';
EXEC #cn N'CA-08: paciente inexistente', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_listar_citas_paciente @ctaA, 2147483000;';
EXEC #cn N'CA-08: actor nulo', 'VALIDATION_ERROR', N'EXEC dbo.usp_listar_citas_paciente NULL, @pacA;';
EXEC #c N'CA-09: el tutor con vinculo activo lee las citas del menor', 0, N'EXEC dbo.usp_listar_citas_paciente @ctaT, @pacM;';
EXEC #c N'CA-09: el tutor lee los reembolsos del menor', 0, N'EXEC dbo.usp_listar_reembolsos_paciente @ctaT, @pacM;';
EXEC #cn N'CA-09: otro paciente no lee las citas del menor', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_listar_citas_paciente @ctaB, @pacM;';
EXEC #c N'CA-09: se desvincula al menor', 0, N'UPDATE dbo.paciente_tutor SET activo = 0, fecha_desvinculacion = SYSUTCDATETIME(), motivo_fin = ''unlinked'', id_cuenta_desvincula = @ctaT WHERE id_paciente = @pacM AND activo = 1;';
EXEC #cn N'CA-09: tras desvincular, el tutor ya no lee', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_listar_citas_paciente @ctaT, @pacM;';
EXEC #q N'CA-09: el conjunto de pacientes de la sesion (con vinculo vuelto a activar) incluye al propio y al menor', N'(SELECT COUNT(*) FROM dbo.fn_cuenta_puede_ver_paciente(@ctaA, @pacA)) = 1 AND (SELECT COUNT(*) FROM dbo.fn_cuenta_puede_ver_paciente(@ctaA, @pacM)) = 0';
GO

-- ============================================================ xd
-- Permisos de la aplicacion y vistas (CA-19, CA-20) xd
-- ============================================================ xd
CREATE PROCEDURE #como_app @caso nvarchar(200), @esperado int, @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u sysname = (SELECT usuario FROM #cfg), @n int = 0, @msg nvarchar(2048) = N'', @t nvarchar(max);
    -- El cambio de contexto y la consulta van en el mismo lote: el contexto termina con el lote, haya o no error xd
    SET @t = N'EXECUTE AS USER = N''' + REPLACE(@u, N'''', N'''''') + N'''; ' + @sql + N' REVERT;';
    EXEC #prologo @t OUTPUT;
    BEGIN TRY
        EXEC sys.sp_executesql @t;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @ok, @msg;
END;
GO
EXEC #como_app N'CA-19: la aplicacion no lee cuenta_usuario (229)', 229, N'SELECT TOP (1) hash_contrasena FROM dbo.cuenta_usuario;';
EXEC #como_app N'CA-19: la aplicacion no lee sesion_usuario (229)', 229, N'SELECT TOP (1) hash_token FROM dbo.sesion_usuario;';
EXEC #como_app N'CA-19: la aplicacion no escribe cuenta_usuario (229)', 229, N'UPDATE dbo.cuenta_usuario SET activo = 1 WHERE id_cuenta_usuario = @ctaA;';
EXEC #como_app N'CA-19: la aplicacion no actualiza la bitacora (229)', 229, N'UPDATE dbo.bitacora_evento_cuenta SET motivo = N''x'' WHERE id_bitacora_evento_cuenta = -1;';
EXEC #como_app N'CA-19: la aplicacion no borra la bitacora (229)', 229, N'DELETE FROM dbo.bitacora_evento_cuenta WHERE id_bitacora_evento_cuenta = -1;';
EXEC #como_app N'CA-19: no se ejecuta usp_resolver_sesion (229)', 229, N'DECLARE @c int, @r varchar(20); EXEC dbo.usp_resolver_sesion 0x, NULL, @c OUTPUT, @r OUTPUT;';
EXEC #como_app N'CA-19: no se ejecuta usp_iniciar_sesion_con_referencia (229)', 229, N'EXEC dbo.usp_iniciar_sesion_con_referencia 1, ''x'', 0x, NULL, NULL, NULL, NULL;';
EXEC #como_app N'CA-19: no se ejecuta usp_cambiar_estado_cuenta_interno (229)', 229, N'DECLARE @a bit, @b datetime2(3), @c int, @d int; EXEC dbo.usp_cambiar_estado_cuenta_interno 1, 0, N''x'', 1, NULL, 0, NULL, @a OUTPUT, @b OUTPUT, @c OUTPUT, @d OUTPUT;';
EXEC #como_app N'CA-19: no se ejecuta usp_revocar_sesiones_cuenta (229)', 229, N'EXEC dbo.usp_revocar_sesiones_cuenta 1, ''logout'', NULL;';
EXEC #como_app N'CA-19: no se ejecuta usp_leer_actor_sesion (229)', 229, N'EXEC dbo.usp_leer_actor_sesion 1, 1;';
EXEC #como_app N'CA-19: no se ejecuta usp_ampliar_check_evento_cuenta (229)', 229, N'EXEC dbo.usp_ampliar_check_evento_cuenta N''ck_bitacora_evento_cuenta_evento_valido'', ''zz'';';
EXEC #como_app N'CA-19: no se ejecuta usp_validar_sesion_con_referencia (229)', 229, N'EXEC dbo.usp_validar_sesion_con_referencia 0x, NULL, NULL, 1, NULL;';
EXEC #como_app N'CA-19: la aplicacion ejecuta la envoltura usp_validar_sesion con los cuatro parametros (SESSION_INVALID y no 229)', 51075, N'EXEC dbo.usp_validar_sesion 0x0000000000000000000000000000000000000000000000000000000000000001, 15, 30, 1;';
EXEC #como_app N'CA-19: los procedimientos publicos si se ejecutan (credencial)', 0, N'EXEC dbo.usp_obtener_credencial @acceso = N''REC-00001'';';
EXEC #como_app N'CA-19: los procedimientos publicos si se ejecutan (cierre de sesion)', 0, N'EXEC dbo.usp_cerrar_sesion @hash_token = 0x0000000000000000000000000000000000000000000000000000000000000001;';
EXEC #como_app N'CA-19: la aplicacion lee vw_cuentas_recepcion_admin', 0, N'SELECT TOP (1) accountId FROM dbo.vw_cuentas_recepcion_admin;';
EXEC #como_app N'CA-19: la aplicacion lista las citas del paciente por procedimiento', 0, N'EXEC dbo.usp_listar_citas_paciente @ctaA, @pacA;';
-- Como dbo: el disparador de la bitacora rechaza el UPDATE xd
EXEC #c N'CA-19: como dbo, UPDATE de la bitacora da 51100', 51100, N'UPDATE dbo.bitacora_evento_cuenta SET motivo = N''x'' WHERE id_bitacora_evento_cuenta = (SELECT MIN(id_bitacora_evento_cuenta) FROM dbo.bitacora_evento_cuenta);';
-- Ninguna vista expone el hash de contrasena ni el correo de acceso xd
EXEC #q N'AT-10: ninguna vista vw_ expone hash_contrasena ni correo_acceso', N'NOT EXISTS (SELECT 1 FROM sys.columns AS c JOIN sys.views AS v ON v.object_id = c.object_id WHERE v.name LIKE ''vw[_]%'' AND (c.name LIKE ''%hash%'' OR c.name IN (''correo_acceso'', ''passwordHash'', ''loginEmail'')))';
GO

-- ============================================================ xd
-- Revision de la PR 9: credencial, inicio y ayudante de CHECK xd
-- ============================================================ xd
DELETE FROM #cred;
DECLARE @acc_largo nvarchar(4000) = REPLICATE(N'a', 250) + N'@prueba.local';
INSERT INTO #cred EXEC dbo.usp_obtener_credencial @acceso = @acc_largo;
DECLARE @okc bit = CASE WHEN NOT EXISTS (SELECT 1 FROM #cred) THEN 1 ELSE 0 END;
EXEC #verificar N'PR 9: un acceso de mas de 254 caracteres no devuelve filas (cuenta desconocida)', @okc, N'devolvio filas';
GO
EXEC #cn N'PR 9: inicio con un hash verificado que no es Argon2id se rechaza', 'VALIDATION_ERROR', N'EXEC dbo.usp_iniciar_sesion_con_referencia @ctaA, ''demo-hash-no-valido'', @h, NULL, NULL, NULL, @t0;', 'A9';
EXEC #cn N'PR 9: un rehash de mas de 255 caracteres se rechaza sin truncarse', 'VALIDATION_ERROR', N'DECLARE @hl varchar(8000) = ''$argon2id$'' + REPLICATE(''x'', 300); EXEC dbo.usp_iniciar_sesion_con_referencia @ctaA, @hp, @h, NULL, NULL, @hl, @t0;', 'A9';
EXEC #c N'PR 9: el ayudante no amplia un CHECK que no es lista de valores (50011)', 50011, N'BEGIN TRANSACTION; EXEC dbo.usp_ampliar_check_evento_cuenta @nombre_check = N''ck_bitacora_evento_cuenta_motivo_presente'', @valor = ''x''; ROLLBACK TRANSACTION;';
EXEC #q N'PR 9: la regla del motivo sigue intacta', N'(SELECT definition FROM sys.check_constraints WHERE name = N''ck_bitacora_evento_cuenta_motivo_presente'') LIKE N''%NOT%motivo%IS NOT NULL%''';
GO

-- ============================================================ xd
-- Resumen xd
-- ============================================================ xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL: ', @total, N' comprobaciones, ', @fallas, N' fallas');
IF @fallas > 0 THROW 50000, N'Hay casos que fallaron.', 1;
GO
