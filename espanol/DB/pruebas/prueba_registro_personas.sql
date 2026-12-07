/*
  prueba_registro_personas.sql xd
  Prueba autocontenida del registro de personas (016_registro_personas.sql; SPEC-010 CA-01 a CA-05 y SPEC-011 CA-01, CA-02, CA-05, CA-06, CA-08 y REC-35) xd
  Crea sus propias filas con un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_registro_personas.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. Deja sus filas en esa copia; la bitacora es de solo
  insercion y la prueba no desactiva disparadores ni restricciones xd
  Los numeros de error salen de la tabla #cod (bloque 51060 a 51074 de M0 y los de M1 que reusa); ningun caso escribe un numero literal xd
  Las fotografias demuestran que un rechazo no escribe nada en las tablas de personas, cuentas, bitacora y citas xd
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
    ('IDENTIFIER_SEQUENCE_EXHAUSTED', 51068);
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
GO
CREATE PROCEDURE #c @caso nvarchar(200), @esperado int, @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @t nvarchar(max) = @sql, @r nvarchar(10) = (SELECT valor FROM #k WHERE nombre = 'run');
    SET @t = N'DECLARE @tREC binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-REC''), @tADM binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-ADM''), '
        + N'@tCAJ binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-CAJ''), @tDOC binary(32) = HASHBYTES(''SHA2_256'', N''tok16-' + @r + N'-DOC''), '
        + N'@tNO binary(32) = HASHBYTES(''SHA2_256'', N''tok16-nunca-existio''); ' + @t;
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
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'N' + CAST(@run AS varchar(6)) + '00')
    SET @run = 100000 + ABS(CHECKSUM(NEWID())) % 900000;
INSERT INTO #k VALUES ('run', CAST(@run AS nvarchar(10)));
WHILE @i < 26
BEGIN
    SET @c = CHAR(65 + @i);
    -- CURP de la corrida: PR + letra + X + 6 digitos + H + ABCDE + A + digito; correo, numero de empleado y cedula del mismo indice xd
    INSERT INTO #k VALUES ('c' + CAST(@i AS varchar(2)), N'PR' + @c + N'X' + CAST(@run AS nvarchar(6)) + N'HABCDEA' + CAST(@i % 10 AS nvarchar(1)));
    INSERT INTO #k VALUES ('m' + CAST(@i AS varchar(2)), N'p' + CAST(@i AS nvarchar(2)) + N'.' + CAST(@run AS nvarchar(6)) + N'@prueba.local');
    INSERT INTO #k VALUES ('n' + CAST(@i AS varchar(2)), N'N' + CAST(@run AS nvarchar(6)) + RIGHT(N'00' + CAST(@i AS nvarchar(2)), 2));
    INSERT INTO #k VALUES ('d' + CAST(@i AS varchar(2)), N'C' + CAST(@run AS nvarchar(6)) + RIGHT(N'00' + CAST(@i AS nvarchar(2)), 2));
    SET @i += 1;
END;
-- Hash de Argon2id de pruebas (la aplicacion calcula el real) xd
INSERT INTO #k VALUES ('hp', N'$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh');
-- Sesiones de los actores: una recepcionista, un administrador, un cajero y un doctor sembrados (la sesion se siembra directo, sin pasar por el inicio) xd
DECLARE @rec int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'receptionist' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @adm int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'administrator' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @caj int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'cashier' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @doc int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'doctor' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
SELECT v.id, HASHBYTES('SHA2_256', N'tok16-' + CAST(@run AS nvarchar(10)) + N'-' + v.etq), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7'
FROM (VALUES (@rec, N'REC'), (@adm, N'ADM'), (@caj, N'CAJ'), (@doc, N'DOC')) AS v (id, etq);
-- Los tokens van como expresiones en los lotes: [[tREC]] etc. xd
INSERT INTO #k VALUES ('tREC', N'@tREC'), ('tADM', N'@tADM'), ('tCAJ', N'@tCAJ'), ('tDOC', N'@tDOC'), ('tNO', N'@tNO'),
                       ('rec', CAST(@rec AS nvarchar(12))), ('adm', CAST(@adm AS nvarchar(12))), ('esp', CAST((SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR') AS nvarchar(12))),
                       ('espMGE', CAST((SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE') AS nvarchar(12)));
-- Una especialidad inactiva propia de la corrida xd
INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta, activo) VALUES (N'Inactiva ' + CAST(@run AS nvarchar(10)), 'ZZZ', 100.00, 0);
INSERT INTO #k VALUES ('espOff', CAST(SCOPE_IDENTITY() AS nvarchar(12)));
-- Un adulto antes menor con vinculo de tutor (cuenta aun sin crear) y un menor vigente con tutor xd
DECLARE @tut int, @p1 int, @p2 int;
INSERT INTO dbo.tutor (nombre, apellido_paterno, fecha_nacimiento, telefono) VALUES (N'Tutor', N'Prueba' + CAST(@run AS nvarchar(10)), '1980-01-01', '5555550000');
SET @tut = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp, id_cuenta_registro) VALUES (N'Exmenor', N'Prueba', '2000-02-02', (SELECT valor FROM #k WHERE nombre = 'c20'), @rec);
SET @p1 = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, id_cuenta_vincula, fecha_vinculacion, fecha_desvinculacion, motivo_fin)
VALUES (@p1, @tut, N'Madre', 0, @rec, '2010-01-01', '2020-01-01', 'unlinked');
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp, id_cuenta_registro) VALUES (N'Menor', N'Prueba', DATEADD(year, -8, CAST(SYSUTCDATETIME() AS date)), (SELECT valor FROM #k WHERE nombre = 'c21'), @rec);
SET @p2 = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, id_cuenta_vincula) VALUES (@p2, @tut, N'Madre', 1, @rec);
-- Un adulto registrado por recepcion sin cuenta xd
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp, id_cuenta_registro) VALUES (N'Sincuenta', N'Prueba', '1985-05-05', (SELECT valor FROM #k WHERE nombre = 'c22'), @rec);
-- Un paciente y una cuenta de la corrida para las citas de la baja xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), N'cita.' + CAST(@run AS nvarchar(10)) + N'@prueba.local', (SELECT valor FROM #k WHERE nombre = 'hp'));
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp, id_cuenta_registro)
VALUES (SCOPE_IDENTITY(), N'Citas', N'Prueba', '1990-01-01', (SELECT valor FROM #k WHERE nombre = 'c23'), @rec);
INSERT INTO #k VALUES ('pacCita', CAST(SCOPE_IDENTITY() AS nvarchar(12)));
GO

-- ============================================================ xd
-- Autoalta del paciente (SPEC-010 CA-01 a CA-05) xd
-- ============================================================ xd
EXEC #foto 'inicio';
EXEC #c N'CA-01: autoalta valida', 0, N'EXEC dbo.usp_registrar_paciente_con_cuenta_con_referencia @nombre = N''  Ana '', @apellido_paterno = N''Pérez'', @apellido_materno = N''Lara'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c0]]'', @correo = N'' P0.[[run]]@PRUEBA.local '', @hash_contrasena = ''[[hp]]'', @telefono = ''5512345678'', @genero = ''female'', @ip_cliente = ''10.1.1.1'';';
EXEC #q N'CA-01: una cuenta de rol patient con el correo en minusculas y el hash guardado', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = ''patient'' AND cu.correo_acceso = N''[[m0]]'' AND cu.hash_contrasena = ''[[hp]]'' AND cu.identificador_institucional IS NULL AND cu.activo = 1) = 1';
EXEC #q N'CA-01: un paciente con los tres nombres, la CURP en mayusculas y ligado a su cuenta', N'(SELECT COUNT(*) FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario WHERE p.curp = ''[[c0]]'' AND p.nombre = N''Ana'' AND p.apellido_paterno = N''Pérez'' AND p.apellido_materno = N''Lara'' AND cu.correo_acceso = N''[[m0]]'' AND p.id_cuenta_registro = cu.id_cuenta_usuario AND p.telefono = ''5512345678'' AND p.genero = ''female'') = 1';
EXEC #q N'CA-01: un solo evento account_created del paciente con su IP', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = b.id_cuenta_usuario WHERE cu.correo_acceso = N''[[m0]]'' AND b.tipo_evento = ''account_created'' AND b.tipo_actor = ''patient'' AND b.id_cuenta_actor = cu.id_cuenta_usuario AND b.ip_cliente = ''10.1.1.1'') = 1';
EXEC #q N'RNF-06: la contrasena nunca esta en claro (solo el hash Argon2id)', N'NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = N''[[m0]]'' AND hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE ''$argon2id$%'')';
-- El envoltorio publico con la referencia nula xd
EXEC #c N'CA-01: el envoltorio publico registra a otro paciente', 0, N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Beto'', @apellido_paterno = N''Ruiz'', @fecha_nacimiento = ''1980-01-01'', @curp = ''[[c1]]'', @correo = N''[[m1]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #foto 'tras2';
EXEC #rej N'CA-02: la misma CURP con otro correo da CURP_TAKEN', 'CURP_TAKEN', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''Pérez'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c0]]'', @correo = N''otro.[[run]]@prueba.local'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-02: la CURP en minusculas tambien', 'CURP_TAKEN', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''Pérez'', @fecha_nacimiento = ''1990-05-15'', @curp = {{LOWER(''[[c0]]'')}}, @correo = N''otro.[[run]]@prueba.local'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-02: un correo ya usado, aunque cambien las mayusculas, da EMAIL_TAKEN', 'EMAIL_TAKEN', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''Pérez'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c2]]'', @correo = {{UPPER(N''[[m0]]'')}}, @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-02: la CURP se revisa antes que el correo cuando chocan las dos', 'CURP_TAKEN', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''Pérez'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c0]]'', @correo = N''[[m0]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'ACC-07: la CURP de un menor que tuvo vinculo y ya es adulto manda a Active su cuenta', 'CURP_FORMER_LINKED_MINOR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Exmenor'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''2000-02-02'', @curp = ''[[c20]]'', @correo = N''[[m20]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-03: la CURP de un menor con tutor no crea cuenta', 'REGISTRATION_UNDER_18', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Menor'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''1990-01-01'', @curp = ''[[c21]]'', @correo = N''[[m21]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'P-31 (provisional): la CURP de un adulto registrado sin cuenta no se liga sola ni crea otra fila', 'CURP_RECORD_WITHOUT_ACCOUNT', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Sincuenta'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''1985-05-05'', @curp = ''[[c22]]'', @correo = N''[[m22]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'RF-02: un menor no se registra solo', 'REGISTRATION_UNDER_18', N'DECLARE @f date = DATEADD(year, -10, CAST(SYSUTCDATETIME() AS date)); EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Nina'', @apellido_paterno = N''Ruiz'', @fecha_nacimiento = @f, @curp = ''[[c3]]'', @correo = N''[[m3]]'', @hash_contrasena = ''[[hp]]'';';
-- CA-04: formato xd
EXEC #rej N'CA-04: CURP de 17 caracteres', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = {{LEFT(''[[c4]]'', 17)}}, @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-04: CURP de 19 caracteres', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = {{''[[c4]]'' + ''1''}}, @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-04: CURP con la letra de sexo invalida (Q)', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = {{STUFF(''[[c4]]'', 11, 1, ''Q'')}}, @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'Q-10 (provisional): la letra de sexo X se acepta', 0, N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Xi'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = {{STUFF(''[[c5]]'', 11, 1, ''X'')}}, @correo = N''[[m5]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #foto 'tras3';
EXEC #rej N'CA-04: correo sin arroba', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''sin-arroba'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-04: correo con espacio interno', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''a b@prueba.local'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-04: nombre vacio', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''   '', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-04: apellido paterno nulo', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = NULL, @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-04: nombre de 61 caracteres (no se recorta)', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = {{REPLICATE(N''a'', 61)}}, @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-04: fecha de nacimiento futura', 'VALIDATION_ERROR', N'DECLARE @f date = DATEADD(day, 3, CAST(SYSUTCDATETIME() AS date)); EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = @f, @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-04: fecha de nacimiento nula', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = NULL, @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'RNF-06: una contrasena en texto plano no se guarda', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = ''Secreto123'';';
EXEC #rej N'CA-04: un hash de mas de 255 caracteres', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = {{''$argon2id$'' + REPLICATE(''x'', 300)}};';
EXEC #rej N'CA-04: telefono con letras', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'', @telefono = ''55abc'';';
EXEC #rej N'CA-04: genero fuera de la lista', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''P'', @fecha_nacimiento = ''1990-05-15'', @curp = ''[[c4]]'', @correo = N''[[m4]]'', @hash_contrasena = ''[[hp]]'', @genero = ''x'';';
EXEC #q N'CA-01: la autoalta no inicia sesion (no hay sesiones de los pacientes nuevos)', N'NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario WHERE cu.correo_acceso IN (N''[[m0]]'', N''[[m1]]''))';
GO

-- ============================================================ xd
-- Recepcion registra pacientes (REC-03; SPEC-011 CA-01 y CA-02) xd
-- ============================================================ xd
EXEC #c N'REC-03: paciente sin cuenta', 0, N'EXEC dbo.usp_registrar_paciente_recepcion_con_referencia @hash_token = [[tREC]], @nombre = N''Luis'', @apellido_paterno = N''Mora'', @fecha_nacimiento = ''1975-03-03'', @curp = ''[[c6]]'', @telefono = ''5511112222'', @correo_contacto = N''Contacto.[[run]]@Prueba.local'', @ip_cliente = ''10.0.0.7'';';
EXEC #q N'CA-01: queda sin cuenta, con el contacto en minusculas y la recepcionista como quien lo registro', N'(SELECT COUNT(*) FROM dbo.paciente WHERE curp = ''[[c6]]'' AND id_cuenta_usuario IS NULL AND correo_contacto = N''contacto.[[run]]@prueba.local'' AND id_cuenta_registro = [[rec]]) = 1';
EXEC #q N'CA-01: un evento record_registered y ninguno account_created', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b JOIN dbo.paciente AS p ON p.id_paciente = b.id_paciente WHERE p.curp = ''[[c6]]'' AND b.tipo_evento = ''record_registered'' AND b.tipo_actor = ''receptionist'' AND b.id_cuenta_actor = [[rec]]) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta AS b JOIN dbo.paciente AS p ON p.id_paciente = b.id_paciente WHERE p.curp = ''[[c6]]'' AND b.tipo_evento = ''account_created'')';
EXEC #c N'REC-03: paciente con cuenta y contrasena inicial (solo su hash)', 0, N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Rosa'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c7]]'', @correo_acceso = N''[[m7]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #q N'REC-03: la cuenta existe con rol patient, ligada al paciente, con account_created de la recepcionista', N'(SELECT COUNT(*) FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario JOIN dbo.bitacora_evento_cuenta AS b ON b.id_cuenta_usuario = cu.id_cuenta_usuario AND b.tipo_evento = ''account_created'' WHERE p.curp = ''[[c7]]'' AND cu.correo_acceso = N''[[m7]]'' AND b.tipo_actor = ''receptionist'' AND b.id_cuenta_actor = [[rec]] AND p.id_cuenta_registro = [[rec]]) = 1';
EXEC #foto 'tras4';
EXEC #rej N'CA-01: la misma CURP sin cuenta no crea otra fila', 'PATIENT_ALREADY_REGISTERED', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Luis'', @apellido_paterno = N''Mora'', @fecha_nacimiento = ''1975-03-03'', @curp = {{LOWER(''[[c6]]'')}};';
EXEC #rej N'CA-01: una CURP con cuenta da CURP_TAKEN', 'CURP_TAKEN', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Rosa'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c7]]'';';
EXEC #rej N'CA-02: la CURP de un menor que tuvo vinculo da el codigo distinto de ACC-07', 'CURP_FORMER_LINKED_MINOR', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Exmenor'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''2000-02-02'', @curp = ''[[c20]]'';';
EXEC #rej N'REC-03: un correo de acceso ya usado', 'EMAIL_TAKEN', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'', @correo_acceso = N''[[m0]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'REC-03: un menor no se registra aqui', 'REGISTRATION_UNDER_18', N'DECLARE @f date = DATEADD(year, -5, CAST(SYSUTCDATETIME() AS date)); EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Nino'', @apellido_paterno = N''Vega'', @fecha_nacimiento = @f, @curp = ''[[c8]]'';';
EXEC #rej N'CA-06: el administrador no registra pacientes', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tADM]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'';';
EXEC #rej N'CA-06: el cajero tampoco', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tCAJ]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'';';
EXEC #rej N'CA-06: ni el doctor', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tDOC]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'';';
EXEC #rej N'Sesion inexistente', 'SESSION_INVALID', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tNO]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'';';
EXEC #rej N'Token nulo', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = NULL, @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'';';
EXEC #rej N'REC-03: CURP mal formada', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = N''ABC'';';
EXEC #rej N'REC-03: correo de acceso sin contrasena', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'', @correo_acceso = N''[[m8]]'';';
EXEC #rej N'REC-03: contrasena en texto plano', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'', @correo_acceso = N''[[m8]]'', @hash_contrasena = ''abc12345'';';
EXEC #rej N'REC-03: correo de contacto mal formado', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_paciente_recepcion @hash_token = [[tREC]], @nombre = N''Zeta'', @apellido_paterno = N''Vega'', @fecha_nacimiento = ''1988-08-08'', @curp = ''[[c8]]'', @correo_contacto = N''no-es-correo'';';
GO

-- ============================================================ xd
-- Alta de personal con cuenta (SPEC-011 conducta 5; D-27, D-35, D-47) xd
-- ============================================================ xd
EXEC #c N'D-27: alta de un doctor con especialidad, cedula y atiende menores', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''Dora'', @apellido_paterno = N''Cruz'', @apellido_materno = N''Leal'', @curp = ''[[c9]]'', @numero_empleado = ''[[n9]]'', @fecha_contratacion = ''2020-01-01'', @correo_contacto = N''dora.[[run]]@prueba.local'', @telefono = ''5599998888'', @id_especialidad = [[esp]], @cedula_profesional = ''[[d9]]'', @atiende_menores = 1, @hash_contrasena = ''[[hp]]'', @ip_cliente = ''10.0.0.7'';';
EXEC #q N'D-27: el identificador DOC-CAR-NNNNN lo genero el sistema y la cuenta es del rol doctor', N'(SELECT COUNT(*) FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE e.curp = ''[[c9]]'' AND r.codigo = ''doctor'' AND cu.correo_acceso IS NULL AND cu.identificador_institucional COLLATE Latin1_General_BIN2 LIKE ''DOC-CAR-[0-9][0-9][0-9][0-9][0-9]'' AND cu.hash_contrasena = ''[[hp]]'' AND cu.activo = 1) = 1';
EXEC #q N'Alta de doctor: fila de doctor con la especialidad de la cuenta, cedula y atiende menores', N'(SELECT COUNT(*) FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor WHERE e.curp = ''[[c9]]'' AND d.id_especialidad = [[esp]] AND d.id_especialidad_identificador = [[esp]] AND d.cedula_profesional = ''[[d9]]'' AND d.atiende_menores = 1 AND d.activo = 1 AND e.activo = 1 AND e.id_cuenta_registro = [[rec]] AND e.correo_contacto = N''dora.[[run]]@prueba.local'') = 1';
EXEC #q N'Auditoria: account_created, identifier_issued, record_registered y attends_minors_set con el actor', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b JOIN dbo.empleado AS e ON e.id_empleado = b.id_empleado WHERE e.curp = ''[[c9]]'' AND b.id_cuenta_actor = [[rec]] AND b.tipo_actor = ''receptionist'' AND b.tipo_evento IN (''account_created'', ''identifier_issued'', ''record_registered'', ''attends_minors_set'')) = 4 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b JOIN dbo.empleado AS e ON e.id_empleado = b.id_empleado WHERE e.curp = ''[[c9]]'' AND b.tipo_evento = ''identifier_issued'' AND b.valor_nuevo = (SELECT identificador_institucional FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = e.id_cuenta_usuario)) = 1';
EXEC #c N'D-27: un segundo doctor recibe otro identificador, nunca el mismo', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''Edgar'', @apellido_paterno = N''Cruz'', @curp = ''[[c10]]'', @numero_empleado = ''[[n10]]'', @fecha_contratacion = ''2021-02-02'', @id_especialidad = [[esp]], @cedula_profesional = ''[[d10]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #q N'D-27: los dos identificadores son distintos y el segundo es mayor', N'(SELECT COUNT(DISTINCT cu.identificador_institucional) FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.curp IN (''[[c9]]'', ''[[c10]]'')) = 2 AND (SELECT cu.identificador_institucional FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.curp = ''[[c10]]'') > (SELECT cu.identificador_institucional FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.curp = ''[[c9]]'')';
EXEC #c N'D-35: recepcion registra un recepcionista', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''receptionist'', @nombre = N''Rita'', @apellido_paterno = N''Soto'', @curp = ''[[c11]]'', @numero_empleado = ''[[n11]]'', @fecha_contratacion = ''2022-03-03'', @hash_contrasena = ''[[hp]]'';';
EXEC #c N'D-35: recepcion registra un cajero', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''Caro'', @apellido_paterno = N''Soto'', @curp = ''[[c12]]'', @numero_empleado = ''[[n12]]'', @fecha_contratacion = ''2022-03-03'', @hash_contrasena = ''[[hp]]'';';
EXEC #q N'Identificadores REC-NNNNN y CAJ-NNNNN', N'(SELECT COUNT(*) FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE (e.curp = ''[[c11]]'' AND cu.identificador_institucional COLLATE Latin1_General_BIN2 LIKE ''REC-[0-9][0-9][0-9][0-9][0-9]'') OR (e.curp = ''[[c12]]'' AND cu.identificador_institucional COLLATE Latin1_General_BIN2 LIKE ''CAJ-[0-9][0-9][0-9][0-9][0-9]'')) = 2 AND NOT EXISTS (SELECT 1 FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor WHERE e.curp IN (''[[c11]]'', ''[[c12]]''))';
EXEC #c N'D-47: el administrador crea la cuenta de un recepcionista', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tADM]], @codigo_rol = ''receptionist'', @nombre = N''Ana'', @apellido_paterno = N''Adm'', @curp = ''[[c13]]'', @numero_empleado = ''[[n13]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #q N'D-47: el evento lo marca el administrador', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b JOIN dbo.empleado AS e ON e.id_empleado = b.id_empleado WHERE e.curp = ''[[c13]]'' AND b.tipo_evento = ''account_created'' AND b.tipo_actor = ''administrator'' AND b.id_cuenta_actor = [[adm]]) = 1';
EXEC #foto 'tras5';
EXEC #rej N'D-47: el administrador no crea doctores', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tADM]], @codigo_rol = ''doctor'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @id_especialidad = [[esp]], @cedula_profesional = ''[[d14]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'D-47: ni cajeros', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tADM]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'D-35: nadie crea un administrador', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''administrator'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'D-71: un rol desconocido o paciente', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''patient'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'CA-06: el cajero no registra personal', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tCAJ]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Sesion inexistente al registrar personal', 'SESSION_INVALID', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tNO]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Personal: CURP repetida', 'STAFF_DUPLICATE', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c12]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Personal: numero de empleado repetido', 'STAFF_DUPLICATE', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n12]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Personal: cedula repetida', 'STAFF_DUPLICATE', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @id_especialidad = [[esp]], @cedula_profesional = ''[[d9]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Doctor: especialidad inactiva', 'DOCTOR_OR_SPECIALTY_INACTIVE', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @id_especialidad = [[espOff]], @cedula_profesional = ''[[d14]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Doctor: especialidad inexistente', 'DOCTOR_OR_SPECIALTY_INACTIVE', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @id_especialidad = 32000, @cedula_profesional = ''[[d14]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Doctor sin cedula', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @id_especialidad = [[esp]], @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Doctor sin especialidad', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''doctor'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @cedula_profesional = ''[[d14]]'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Un cajero con cedula', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @cedula_profesional = ''XX1'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Fecha de contratacion futura', 'VALIDATION_ERROR', N'DECLARE @f date = DATEADD(day, 5, CAST(SYSUTCDATETIME() AS date)); EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = @f, @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Contrasena inicial en texto plano', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''Inicial123'';';
EXEC #rej N'CURP de personal mal formada', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''corta'', @numero_empleado = ''[[n14]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #rej N'Numero de empleado de mas de 20 caracteres (no se recorta)', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''X'', @apellido_paterno = N''Y'', @curp = ''[[c14]]'', @numero_empleado = {{REPLICATE(''9'', 21)}}, @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
-- Secuencia agotada: se acerca la secuencia del cajero al maximo y se restaura despues xd
DECLARE @sig bigint = CAST((SELECT current_value FROM sys.sequences WHERE name = 'seq_acceso_cajero') AS bigint);
DECLARE @sqlseq nvarchar(200) = N'ALTER SEQUENCE dbo.seq_acceso_cajero RESTART WITH 99999';
EXEC sys.sp_executesql @sqlseq;
EXEC #c N'D-27: el ultimo numero de la secuencia se emite', 0, N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''Ultimo'', @apellido_paterno = N''Y'', @curp = ''[[c15]]'', @numero_empleado = ''[[n15]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #q N'D-27: era CAJ-99999', N'EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = ''CAJ-99999'')';
EXEC #foto 'agotada';
EXEC #cn N'La secuencia agotada da IDENTIFIER_SEQUENCE_EXHAUSTED', 'IDENTIFIER_SEQUENCE_EXHAUSTED', N'EXEC dbo.usp_registrar_empleado @hash_token = [[tREC]], @codigo_rol = ''cashier'', @nombre = N''Mas'', @apellido_paterno = N''Y'', @curp = ''[[c16]]'', @numero_empleado = ''[[n16]]'', @fecha_contratacion = ''2023-01-01'', @hash_contrasena = ''[[hp]]'';';
EXEC #igual N'La secuencia agotada no escribe nada', 'agotada';
SET @sqlseq = N'ALTER SEQUENCE dbo.seq_acceso_cajero RESTART WITH ' + CAST(ISNULL(@sig, 1) + 1 AS nvarchar(20));
EXEC sys.sp_executesql @sqlseq;
GO

-- ============================================================ xd
-- Tecnicos (D-33, D-84, REC-38) xd
-- ============================================================ xd
EXEC #c N'D-84: tecnico de un laboratorio de especialidad', 0, N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''Tomas'', @apellido_paterno = N''Lab'', @curp = ''[[c17]]'', @numero_empleado = ''[[n17]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''specialty'', @id_especialidad = [[esp]], @nota_calificacion = N''Toma de muestras'';';
EXEC #c N'D-84: tecnico del Laboratorio de Servicios generales', 0, N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''Gina'', @apellido_paterno = N''Lab'', @curp = ''[[c18]]'', @numero_empleado = ''[[n18]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general'';';
EXEC #q N'D-33: el tecnico no tiene cuenta ni identificador ni sesiones', N'(SELECT COUNT(*) FROM dbo.empleado AS e JOIN dbo.tecnico AS t ON t.id_tecnico = e.id_empleado WHERE e.curp IN (''[[c17]]'', ''[[c18]]'') AND e.id_cuenta_usuario IS NULL AND e.activo = 1 AND e.id_cuenta_registro = [[rec]]) = 2';
EXEC #q N'D-84: cada tecnico pertenece a un solo laboratorio (especialidad o general)', N'(SELECT COUNT(*) FROM dbo.empleado AS e JOIN dbo.tecnico AS t ON t.id_tecnico = e.id_empleado WHERE (e.curp = ''[[c17]]'' AND t.id_especialidad = [[esp]]) OR (e.curp = ''[[c18]]'' AND t.id_especialidad IS NULL)) = 2';
EXEC #q N'Auditoria: record_registered con el nombre del laboratorio', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b JOIN dbo.empleado AS e ON e.id_empleado = b.id_empleado WHERE e.curp = ''[[c18]]'' AND b.tipo_evento = ''record_registered'' AND b.valor_nuevo = N''Laboratorio de Servicios generales'' AND b.id_cuenta_usuario IS NULL) = 1';
EXEC #rej N'REC-38: Medicina general no es laboratorio', 'TECHNICIAN_LABORATORY_INVALID', N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''X'', @apellido_paterno = N''Lab'', @curp = ''[[c19]]'', @numero_empleado = ''[[n19]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''specialty'', @id_especialidad = [[espMGE]];';
EXEC #rej N'Tecnico: especialidad inactiva', 'TECHNICIAN_LABORATORY_INVALID', N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''X'', @apellido_paterno = N''Lab'', @curp = ''[[c19]]'', @numero_empleado = ''[[n19]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''specialty'', @id_especialidad = [[espOff]];';
EXEC #rej N'Tecnico: laboratorio de especialidad sin especialidad', 'TECHNICIAN_LABORATORY_INVALID', N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''X'', @apellido_paterno = N''Lab'', @curp = ''[[c19]]'', @numero_empleado = ''[[n19]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''specialty'';';
EXEC #rej N'Tecnico: laboratorio general con especialidad', 'TECHNICIAN_LABORATORY_INVALID', N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''X'', @apellido_paterno = N''Lab'', @curp = ''[[c19]]'', @numero_empleado = ''[[n19]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general'', @id_especialidad = [[esp]];';
EXEC #rej N'Tecnico: sin laboratorio', 'TECHNICIAN_LABORATORY_INVALID', N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''X'', @apellido_paterno = N''Lab'', @curp = ''[[c19]]'', @numero_empleado = ''[[n19]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = NULL;';
EXEC #rej N'Tecnico: CURP repetida', 'STAFF_DUPLICATE', N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tREC]], @nombre = N''X'', @apellido_paterno = N''Lab'', @curp = ''[[c17]]'', @numero_empleado = ''[[n19]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general'';';
EXEC #rej N'CA-06: el administrador no registra tecnicos', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_registrar_tecnico @hash_token = [[tADM]], @nombre = N''X'', @apellido_paterno = N''Lab'', @curp = ''[[c19]]'', @numero_empleado = ''[[n19]]'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general'';';
GO

-- ============================================================ xd
-- Listas de recepcion xd
-- ============================================================ xd
EXEC #q N'Lista de pacientes: los de la corrida con su estado de cuenta', N'(SELECT COUNT(*) FROM dbo.vw_pacientes_recepcion WHERE curp IN (''[[c0]]'', ''[[c6]]'') AND ((curp = ''[[c0]]'' AND hasAccount = 1 AND isActive = 1) OR (curp = ''[[c6]]'' AND hasAccount = 0))) = 2';
EXEC #q N'RN-14: la lista de pacientes no trae hash ni datos clinicos', N'NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N''dbo.vw_pacientes_recepcion'') AND (name LIKE N''%hash%'' OR name LIKE N''%contrasena%'' OR name LIKE N''%alerg%'' OR name LIKE N''%receta%''))';
EXEC #q N'Lista de personal: doctor, recepcionista, cajero y tecnico con su tipo', N'(SELECT COUNT(DISTINCT kind) FROM dbo.vw_personal_recepcion WHERE curp IN (''[[c9]]'', ''[[c11]]'', ''[[c12]]'', ''[[c17]]'')) = 4';
EXEC #q N'Lista de personal: el tecnico no tiene identificador y trae su laboratorio', N'(SELECT COUNT(*) FROM dbo.vw_personal_recepcion WHERE curp = ''[[c18]]'' AND kind = ''technician'' AND identifier IS NULL AND laboratory = N''Laboratorio de Servicios generales'' AND active = 1) = 1';
EXEC #q N'Lista de personal: el doctor trae su especialidad y su identificador', N'(SELECT COUNT(*) FROM dbo.vw_personal_recepcion WHERE curp = ''[[c9]]'' AND kind = ''doctor'' AND identifier LIKE ''DOC-CAR-%'' AND specialtyId = [[esp]] AND professionalLicense = ''[[d9]]'' AND attendsMinors = 1) = 1';
EXEC #q N'D-35: la lista de personal no incluye administradores ni trae hash', N'NOT EXISTS (SELECT 1 FROM dbo.vw_personal_recepcion WHERE identifier LIKE ''ADM-%'') AND NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N''dbo.vw_personal_recepcion'') AND (name LIKE N''%hash%'' OR name LIKE N''%contrasena%''))';
GO

-- ============================================================ xd
-- Baja de medico con revision de citas (REC-35) xd
-- ============================================================ xd
-- Doctores de la baja: D1 con una cita pagada futura, D2 con una agendada vigente, D3 solo con una agendada vencida, D4 con una de hoy sin cerrar,
-- D5 sin citas, D6 solo con una cita ya atendida; mas un cajero para comprobar que no hay regresion xd
DECLARE @k int = 0, @cur varchar(4), @idEmp int, @idCta int, @iniF datetime2(3), @pac int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'pacCita'),
        @rec int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'rec'), @esp int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'esp'),
        @run nvarchar(10) = (SELECT valor FROM #k WHERE nombre = 'run'), @hoyIni datetime2(3);
-- Inicio de hoy (hora local 00:00, en UTC) xd
SET @hoyIni = DATEADD(hour, 6, CAST(CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date) AS datetime2(3)));
WHILE @k < 6
BEGIN
    SET @k += 1;
    INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion, id_cuenta_registro)
    VALUES (N'BD' + @run + CAST(@k AS nvarchar(2)), N'Baja' + CAST(@k AS nvarchar(2)), N'Prueba', 'PRB' + CHAR(64 + @k) + RIGHT(@run, 6) + 'HABCDEA1', '2020-01-01', @rec);
    SET @idEmp = SCOPE_IDENTITY();
    INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena)
    VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'doctor'), 'DOC-ZZB-' + RIGHT('00000' + CAST((ABS(CHECKSUM(@run)) % 900) * 10 + @k + 1000 AS varchar(8)), 5), (SELECT valor FROM #k WHERE nombre = 'hp'));
    SET @idCta = SCOPE_IDENTITY();
    UPDATE dbo.empleado SET id_cuenta_usuario = @idCta WHERE id_empleado = @idEmp;
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador) VALUES (@idEmp, 'BD' + RIGHT(@run, 6) + CAST(@k AS varchar(2)), @esp, @esp);
    INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, ip_cliente)
    VALUES (@idCta, HASHBYTES('SHA2_256', N'tokbd-' + @run + N'-' + CAST(@k AS nvarchar(2))), SYSUTCDATETIME(), SYSUTCDATETIME(), '10.0.0.8');
    INSERT INTO #k VALUES ('bdE' + CAST(@k AS varchar(2)), CAST(@idEmp AS nvarchar(12))), ('bdC' + CAST(@k AS varchar(2)), CAST(@idCta AS nvarchar(12)));
END;
SET @k = 0;
-- Citas: (doctor, estado, inicio, fecha de creacion para el plazo) xd
DECLARE @citas TABLE (k int, estado tinyint, inicio datetime2(3), creada datetime2(3));
INSERT INTO @citas VALUES
    (1, 2, DATEADD(day, 10, DATEADD(hour, 16, @hoyIni)), SYSUTCDATETIME()),
    (2, 1, DATEADD(day, 11, DATEADD(hour, 16, @hoyIni)), SYSUTCDATETIME()),
    (3, 1, DATEADD(day, 12, DATEADD(hour, 16, @hoyIni)), DATEADD(day, -3, SYSUTCDATETIME())),
    (4, 2, @hoyIni, DATEADD(day, -3, SYSUTCDATETIME())),
    (6, 6, DATEADD(day, -20, DATEADD(hour, 16, @hoyIni)), DATEADD(day, -30, SYSUTCDATETIME()));
DECLARE @n int = 0;
DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT k, estado, inicio, creada FROM @citas ORDER BY k;
DECLARE @ck int, @ce tinyint, @ci datetime2(3), @cc datetime2(3);
OPEN cur;
FETCH NEXT FROM cur INTO @ck, @ce, @ci, @cc;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @n += 1;
    INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita, fecha_inicio, fecha_fin, precio,
                          fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES ('CIT-9' + RIGHT(@run, 3) + '-' + RIGHT('000000' + CAST(@ck AS varchar(2)) + RIGHT(@run, 3), 6), @pac, (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'bdE' + CAST(@ck AS varchar(2))),
            @esp, (SELECT TOP (1) id_consultorio FROM dbo.consultorio ORDER BY id_consultorio), 1, 1, @ce, @ci, DATEADD(minute, 120, @ci), 500,
            CASE WHEN @ce = 1 THEN DATEADD(hour, 8, @cc) END, @rec, @cc);
    FETCH NEXT FROM cur INTO @ck, @ce, @ci, @cc;
END;
CLOSE cur; DEALLOCATE cur;
GO
EXEC #q N'Preparacion: seis doctores y cinco citas', N'(SELECT COUNT(*) FROM dbo.cita WHERE id_doctor IN ([[bdE1]], [[bdE2]], [[bdE3]], [[bdE4]], [[bdE6]])) = 5';
EXEC #q N'fn_bloqueos_baja_doctor: una cita pagada futura bloquea; una vencida, una de No acudio efectivo o una atendida no', N'(SELECT COUNT(*) FROM dbo.fn_bloqueos_baja_doctor([[bdE1]], SYSUTCDATETIME())) = 1 AND (SELECT COUNT(*) FROM dbo.fn_bloqueos_baja_doctor([[bdE3]], SYSUTCDATETIME())) = 0 AND (SELECT COUNT(*) FROM dbo.fn_bloqueos_baja_doctor([[bdE6]], SYSUTCDATETIME())) = 0 AND (SELECT COUNT(*) FROM dbo.fn_bloqueos_baja_doctor([[bdE2]], SYSUTCDATETIME())) = 1 AND (SELECT COUNT(*) FROM dbo.fn_bloqueos_baja_doctor([[bdE4]], SYSUTCDATETIME())) = 0';
EXEC #rej N'REC-35: la baja con una cita pagada futura se rechaza', 'DOCTOR_DEACTIVATION_BLOCKED', N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE1]], @activar = 0, @motivo = N''Renuncia'';';
EXEC #q N'REC-35: el rechazo nombra el folio de la cita', N'(SELECT mensaje FROM #ult) LIKE N''%'' + (SELECT folio FROM dbo.cita WHERE id_doctor = [[bdE1]]) + N''%''';
EXEC #q N'REC-35: el doctor sigue activo, con su cuenta, su sesion vigente y su cita', N'(SELECT COUNT(*) FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE d.id_doctor = [[bdE1]] AND d.activo = 1 AND e.activo = 1 AND cu.activo = 1) = 1 AND EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[bdC1]] AND fecha_revocacion IS NULL)';
EXEC #rej N'REC-35: la baja con una cita agendada con plazo vigente tambien', 'DOCTOR_DEACTIVATION_BLOCKED', N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE2]], @activar = 0, @motivo = N''Renuncia'';';
EXEC #c N'D-116/D-91: una cita pagada ya vencida (No acudio efectivo) no impide la baja', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE4]], @activar = 0, @motivo = N''Renuncia'';';
EXEC #foto 'antes_baja';
EXEC #c N'REC-35: sin citas asignadas la baja se acepta', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE5]], @activar = 0, @motivo = N''Renuncia'', @ip_cliente = ''10.0.0.7'';';
EXEC #q N'REC-35: queda inactivo en cuenta, empleado y doctor, con fecha, y nada se borro', N'(SELECT COUNT(*) FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE d.id_doctor = [[bdE5]] AND d.activo = 0 AND e.activo = 0 AND cu.activo = 0 AND cu.fecha_desactivacion IS NOT NULL AND cu.identificador_institucional IS NOT NULL) = 1';
EXEC #q N'REC-35: la sesion del doctor dado de baja quedo revocada', N'NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[bdC5]] AND fecha_revocacion IS NULL) AND EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[bdC5]] AND motivo_revocacion = ''account_deactivated'')';
EXEC #q N'REC-35: queda el evento deactivated con motivo, actor e IP', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[bdC5]] AND tipo_evento = ''deactivated'' AND motivo = N''Renuncia'' AND tipo_actor = ''receptionist'' AND id_cuenta_actor = [[rec]] AND ip_cliente = ''10.0.0.7'') = 1';
EXEC #c N'REC-35: una cita agendada con el plazo vencido no impide la baja', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE3]], @activar = 0, @motivo = N''Cambio de sede'';';
EXEC #c N'REC-35: con solo una cita ya atendida la baja se acepta', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE6]], @activar = 0, @motivo = N''Jubilacion'';';
EXEC #q N'REC-35: el usuario y sus citas pasadas siguen ahi', N'EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = [[bdC6]] AND activo = 0) AND EXISTS (SELECT 1 FROM dbo.empleado WHERE id_empleado = [[bdE6]]) AND (SELECT COUNT(*) FROM dbo.cita WHERE id_doctor = [[bdE6]] AND id_estado_cita = 6) = 1 AND (SELECT COUNT(*) FROM dbo.cita WHERE id_doctor = [[bdE3]]) = 1';
EXEC #rej N'Una segunda baja da ACCOUNT_STATE_UNCHANGED', 'ACCOUNT_STATE_UNCHANGED', N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE5]], @activar = 0, @motivo = N''Otra vez'';';
EXEC #c N'D-35: la reactivacion del doctor lo deja activo en las tres marcas', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE5]], @activar = 1, @motivo = N''Regresa'';';
EXEC #q N'D-35: reactivado con su fecha de reactivacion', N'(SELECT COUNT(*) FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE d.id_doctor = [[bdE5]] AND d.activo = 1 AND e.activo = 1 AND cu.activo = 1 AND cu.fecha_reactivacion IS NOT NULL) = 1';
EXEC #rej N'Guarda de 013 conservada: sin motivo la baja se rechaza', 'VALIDATION_ERROR', N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = [[bdE5]], @activar = 0, @motivo = N''   '';';
EXEC #rej N'Guarda de 013 conservada: el administrador no da de baja doctores', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tADM]], @id_empleado = [[bdE5]], @activar = 0, @motivo = N''Renuncia'';';
EXEC #rej N'Guarda de 013 conservada: un tecnico no tiene cuenta (ACCOUNT_NOT_FOUND)', 'ACCOUNT_NOT_FOUND', N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = {{(SELECT id_empleado FROM dbo.empleado WHERE curp = ''[[c17]]'')}}, @activar = 0, @motivo = N''Renuncia'';';
EXEC #rej N'Guarda de 013 conservada: una recepcionista no se da de baja por recepcion', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = {{(SELECT id_empleado FROM dbo.empleado WHERE curp = ''[[c11]]'')}}, @activar = 0, @motivo = N''Renuncia'';';
EXEC #rej N'Guarda de 013 conservada: sesion inexistente', 'SESSION_INVALID', N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tNO]], @id_empleado = [[bdE5]], @activar = 0, @motivo = N''Renuncia'';';
EXEC #c N'Sin regresion: la baja de un cajero sigue funcionando', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = {{(SELECT id_empleado FROM dbo.empleado WHERE curp = ''[[c12]]'')}}, @activar = 0, @motivo = N''Cambio'';';
EXEC #c N'Sin regresion: y su reactivacion', 0, N'EXEC dbo.usp_cambiar_estado_cuenta_personal @hash_token = [[tREC]], @id_empleado = {{(SELECT id_empleado FROM dbo.empleado WHERE curp = ''[[c12]]'')}}, @activar = 1, @motivo = N''Cambio'';';
GO

-- ============================================================ xd
-- Permisos (D-51) xd
-- ============================================================ xd
DECLARE @u sysname = (SELECT TOP (1) m.name FROM sys.database_role_members AS rm JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id
                      WHERE rm.role_principal_id = DATABASE_PRINCIPAL_ID(N'rol_portal_paciente') ORDER BY m.name);
DECLARE @ok bit = CASE WHEN @u IS NULL THEN 0 ELSE 1 END;
EXEC #verificar N'Existe un usuario miembro de rol_portal_paciente', @ok, N'sin usuario de la aplicacion';
IF @u IS NOT NULL
BEGIN
    SET @ok = CASE WHEN HAS_PERMS_BY_NAME(N'dbo.usp_registrar_paciente_con_cuenta', 'OBJECT', 'EXECUTE') IS NOT NULL THEN 1 ELSE 0 END;
    DECLARE @t nvarchar(max) = N'';
    DECLARE @r int = 1;
    -- Se comprueba como el usuario de la aplicacion: EXECUTE en los envoltorios y SELECT en las vistas; nada en los internos ni en las tablas xd
    EXECUTE AS USER = @u;
    SET @ok = CASE WHEN HAS_PERMS_BY_NAME('dbo.usp_registrar_empleado', 'OBJECT', 'EXECUTE') = 1
                    AND HAS_PERMS_BY_NAME('dbo.vw_personal_recepcion', 'OBJECT', 'SELECT') = 1 THEN 1 ELSE 0 END;
    -- 028 (carril alta-perfil-paciente) repone el EXECUTE de la autoalta, del alta de paciente por recepcion y del alta de tecnico, que 025 habia retirado, porque ahora tienen ruta
    -- (registration.ts); la lista de pacientes sigue sin concederse. Ya no se llaman aqui como la aplicacion: ejecutarlas crearia filas xd
    DECLARE @ok3 bit = CASE WHEN HAS_PERMS_BY_NAME('dbo.usp_registrar_paciente_con_cuenta', 'OBJECT', 'EXECUTE') = 1
                    AND HAS_PERMS_BY_NAME('dbo.usp_registrar_paciente_recepcion', 'OBJECT', 'EXECUTE') = 1
                    AND HAS_PERMS_BY_NAME('dbo.usp_registrar_tecnico', 'OBJECT', 'EXECUTE') = 1
                    AND HAS_PERMS_BY_NAME('dbo.vw_pacientes_recepcion', 'OBJECT', 'SELECT') = 0 THEN 1 ELSE 0 END;
    DECLARE @n229d int = 0;
    BEGIN TRY EXEC sys.sp_executesql N'SELECT COUNT(*) FROM dbo.vw_pacientes_recepcion'; END TRY BEGIN CATCH SET @n229d = ERROR_NUMBER(); END CATCH;
    DECLARE @ok2 bit = CASE WHEN HAS_PERMS_BY_NAME('dbo.usp_crear_cuenta_personal', 'OBJECT', 'EXECUTE') = 0
                    AND HAS_PERMS_BY_NAME('dbo.usp_registrar_empleado_con_referencia', 'OBJECT', 'EXECUTE') = 0
                    AND HAS_PERMS_BY_NAME('dbo.usp_registrar_paciente_con_cuenta_con_referencia', 'OBJECT', 'EXECUTE') = 0
                    AND HAS_PERMS_BY_NAME('dbo.fn_bloqueos_baja_doctor', 'OBJECT', 'SELECT') = 0
                    AND HAS_PERMS_BY_NAME('dbo.paciente', 'OBJECT', 'SELECT') = 0
                    AND HAS_PERMS_BY_NAME('dbo.empleado', 'OBJECT', 'INSERT') = 0 THEN 1 ELSE 0 END;
    REVERT;
    EXEC #verificar N'D-51: la aplicacion ejecuta usp_registrar_empleado y lee vw_personal_recepcion', @ok, N'falta un permiso';
    EXEC #verificar N'028: la aplicacion vuelve a tener EXECUTE de la autoalta, del alta de paciente y del alta de tecnico (tienen ruta), y sigue sin SELECT de vw_pacientes_recepcion', @ok3, N'sobra un permiso recortado';
    SET @ok = CASE WHEN @n229d = 229 THEN 1 ELSE 0 END;
    EXEC #verificar N'Revision final: leer vw_pacientes_recepcion como la aplicacion da 229 (permiso denegado)', @ok, N'no dio 229';
    EXEC #verificar N'D-51: la aplicacion no ejecuta los internos ni toca las tablas', @ok2, N'sobra un permiso';
END;
GO

-- Cobertura ejecutada como el usuario de la aplicacion (028 repuso las concesiones): token inexistente 51075 (el token 0x00 de un byte da 51009 por su longitud, por
-- eso se usa un SHA-256 que no existe), roles que no son recepcion 51079 y la autoalta con una CURP no valida 51009; ningun caso crea filas xd
DECLARE @au sysname = (SELECT TOP (1) m.name FROM sys.database_role_members AS rm JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id
                       WHERE rm.role_principal_id = DATABASE_PRINCIPAL_ID(N'rol_portal_paciente') ORDER BY m.name);
INSERT INTO #k VALUES ('appuser', @au);
DECLARE @cpac int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'patient' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
SELECT @cpac, HASHBYTES('SHA2_256', N'tok16-' + (SELECT valor FROM #k WHERE nombre = 'run') + N'-PAC'), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7';
GO
EXEC #rej N'Como la aplicacion: la autoalta con una CURP no valida es 51009 y no crea filas', 'VALIDATION_ERROR', N'EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''1990-05-15'', @curp = ''corta'', @correo = N''x@prueba.local'', @hash_contrasena = ''$argon2id$x''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_tecnico con un token que no existe es 51075', 'SESSION_INVALID', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-nunca-existio-app''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_tecnico @hash_token = @tk, @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @curp = ''ZZZZ900515HDFRRN09'', @numero_empleado = ''ZX1'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_tecnico con el token de un paciente es 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-PAC''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_tecnico @hash_token = @tk, @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @curp = ''ZZZZ900515HDFRRN09'', @numero_empleado = ''ZX1'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_paciente_recepcion con un token que no existe es 51075', 'SESSION_INVALID', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-nunca-existio-app''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_paciente_recepcion @hash_token = @tk, @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''1990-05-15'', @curp = ''ZZZZ900515HDFRRN09''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_paciente_recepcion con el token de un paciente es 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-PAC''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_paciente_recepcion @hash_token = @tk, @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''1990-05-15'', @curp = ''ZZZZ900515HDFRRN09''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_empleado con un token que no existe es 51075', 'SESSION_INVALID', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-nunca-existio-app''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_empleado @hash_token = @tk, @codigo_rol = ''cashier'', @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @curp = ''ZZZZ900515HDFRRN09'', @numero_empleado = ''ZX1'', @fecha_contratacion = ''2021-01-01'', @hash_contrasena = ''$argon2id$x''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_empleado con el token de un paciente es 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-PAC''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_empleado @hash_token = @tk, @codigo_rol = ''cashier'', @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @curp = ''ZZZZ900515HDFRRN09'', @numero_empleado = ''ZX1'', @fecha_contratacion = ''2021-01-01'', @hash_contrasena = ''$argon2id$x''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_tecnico con el token de caja es 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-CAJ''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_tecnico @hash_token = @tk, @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @curp = ''ZZZZ900515HDFRRN09'', @numero_empleado = ''ZX1'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_tecnico con el token de un medico es 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-DOC''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_tecnico @hash_token = @tk, @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @curp = ''ZZZZ900515HDFRRN09'', @numero_empleado = ''ZX1'', @fecha_contratacion = ''2021-01-01'', @tipo_laboratorio = ''general''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_paciente_recepcion con el token de caja es 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-CAJ''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_paciente_recepcion @hash_token = @tk, @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''1990-05-15'', @curp = ''ZZZZ900515HDFRRN09''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
EXEC #rej N'Como la aplicacion: usp_registrar_paciente_recepcion con el token de un medico es 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-DOC''); EXECUTE AS USER = N''[[appuser]]''; BEGIN TRY EXEC dbo.usp_registrar_paciente_recepcion @hash_token = @tk, @nombre = N''Ana'', @apellido_paterno = N''Prueba'', @fecha_nacimiento = ''1990-05-15'', @curp = ''ZZZZ900515HDFRRN09''; END TRY BEGIN CATCH DECLARE @e int = ERROR_NUMBER(); REVERT; THROW @e, N''como la aplicacion'', 1; END CATCH; REVERT;';
GO

-- ============================================================ xd
-- D-119: cambio obligatorio de una contrasena que fijo otra persona (033) xd
-- ============================================================ xd
EXEC #q N'D-119: el paciente con cuenta que registro recepcion debe cambiar su contrasena', N'(SELECT cu.debe_cambiar_contrasena FROM dbo.cuenta_usuario AS cu JOIN dbo.paciente AS p ON p.id_cuenta_usuario = cu.id_cuenta_usuario WHERE p.curp = ''[[c7]]'') = 1';
EXEC #q N'D-119: el paciente que se dio de alta solo no', N'(SELECT debe_cambiar_contrasena FROM dbo.cuenta_usuario WHERE correo_acceso = N''[[m0]]'') = 0';
EXEC #q N'D-119: los dos doctores, el recepcionista y el cajero que creo recepcion y el recepcionista que creo el administrador deben cambiarla (la baja y la reactivacion del cajero la conservan)', N'(SELECT COUNT(*) FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.curp IN (''[[c9]]'', ''[[c10]]'', ''[[c11]]'', ''[[c12]]'', ''[[c13]]'') AND cu.debe_cambiar_contrasena = 1) = 5';
EXEC #q N'D-119: las cuentas sembradas no', N'(SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE id_cuenta_usuario IN ([[rec]], [[adm]]) AND debe_cambiar_contrasena = 0) = 2';
EXEC #q N'D-119: el actor de la sesion trae mustChangePassword', N'EXISTS (SELECT 1 FROM sys.dm_exec_describe_first_result_set(N''EXEC dbo.usp_leer_actor_sesion @id_cuenta = 1, @id_sesion = 1'', NULL, 0) WHERE name = ''mustChangePassword'' AND system_type_name = ''bit'')';
EXEC #c N'D-119: el cajero nuevo cambia su propia contrasena', 0, N'DECLARE @c int = (SELECT id_cuenta_usuario FROM dbo.empleado WHERE curp = ''[[c12]]''), @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-CJN''); INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente) VALUES (@c, @tk, SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, ''10.0.0.7''); EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @tk, @hash_actual_verificado = ''[[hp]]'', @hash_nuevo = ''$argon2id$v=19$m=19456,t=2,p=1$bnVldmE$bnVldmFudWV2YQ'', @revocar_otras = 1;';
EXEC #q N'D-119: el cambio propio guarda el hash nuevo y regresa la marca a 0', N'(SELECT COUNT(*) FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.curp = ''[[c12]]'' AND cu.debe_cambiar_contrasena = 0 AND cu.hash_contrasena = ''$argon2id$v=19$m=19456,t=2,p=1$bnVldmE$bnVldmFudWV2YQ'') = 1';
EXEC #q N'D-119: los demas siguen con la marca', N'(SELECT COUNT(*) FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.curp IN (''[[c9]]'', ''[[c10]]'', ''[[c11]]'', ''[[c13]]'') AND cu.debe_cambiar_contrasena = 1) = 4';
EXEC #c N'D-119: un UPDATE de la marca pasa por el disparador de 001', 0, N'UPDATE dbo.cuenta_usuario SET debe_cambiar_contrasena = 1 WHERE id_cuenta_usuario = (SELECT id_cuenta_usuario FROM dbo.empleado WHERE curp = ''[[c12]]'');';
EXEC #q N'D-119: la marca quedo en 1', N'(SELECT cu.debe_cambiar_contrasena FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.curp = ''[[c12]]'') = 1';
EXEC #c N'D-119: inicio de sesion con rehash del cajero marcado', 0, N'DECLARE @c int = (SELECT id_cuenta_usuario FROM dbo.empleado WHERE curp = ''[[c12]]''), @tk binary(32) = HASHBYTES(''SHA2_256'', N''tok16-[[run]]-CJ2''); EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = @c, @hash_verificado = ''$argon2id$v=19$m=19456,t=2,p=1$bnVldmE$bnVldmFudWV2YQ'', @hash_token = @tk, @ip_cliente = NULL, @minutos_vida_maxima = NULL, @hash_nuevo = ''$argon2id$v=19$m=19456,t=3,p=1$b3Rybw$b3Ryb290cm8'', @fecha_referencia = NULL;';
EXEC #q N'D-119: el rehash guarda el hash nuevo pero no limpia la marca', N'(SELECT COUNT(*) FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.curp = ''[[c12]]'' AND cu.debe_cambiar_contrasena = 1 AND cu.hash_contrasena = ''$argon2id$v=19$m=19456,t=3,p=1$b3Rybw$b3Ryb290cm8'') = 1';
GO

-- ============================================================ xd
-- Resumen xd
-- ============================================================ xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total - @fallas, N' casos OK, ', @fallas, N' FALLA');
IF @fallas > 0 THROW 50000, N'Hay casos que fallaron.', 1;
GO
