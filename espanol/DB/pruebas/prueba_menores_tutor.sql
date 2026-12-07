/*
  prueba_menores_tutor.sql xd
  Prueba autocontenida de «Mis menores» (032_menores_tutor.sql; D-34, D-67, D-133): agregar por CURP, rechazar a un mayor de edad y a un menor de otro tutor,
  volver a vincular solo por el tutor anterior y desvincular solo por el tutor activo xd
  Crea sus propias filas con un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_menores_tutor.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema xd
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
CREATE TABLE #k (nombre varchar(40) NOT NULL PRIMARY KEY, valor nvarchar(400) NOT NULL);
INSERT INTO #cod (nombre, numero) VALUES
    ('PATIENT_ACCESS_DENIED', 51082), ('MINOR_INVALID', 51250), ('MINOR_ADULT', 51251), ('MINOR_OTHER_GUARDIAN', 51252),
    ('MINOR_ALREADY_LINKED', 51253), ('MINOR_BIRTH_MISMATCH', 51254), ('MINOR_NOT_LINKABLE', 51255), ('MINOR_NOT_LINKED', 51256);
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
CREATE PROCEDURE #sub @t nvarchar(max) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @t = REPLACE(@t, N'[[' + nombre + N']]', valor) FROM #k;
END;
GO
-- Ejecuta un lote y compara el error obtenido con el esperado (0 = exito) xd
CREATE PROCEDURE #c @caso nvarchar(200), @esperado int, @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @t nvarchar(max) = @sql;
    EXEC #sub @t OUTPUT;
    BEGIN TRY
        EXEC sys.sp_executesql @t;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' y obtuve ', @n, N': ', LEFT(@msg, 200));
    EXEC #verificar @caso, @ok, @det;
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

-- Fotografia de las tablas que toca 032: un rechazo no escribe nada xd
CREATE TABLE #snap (nombre varchar(30) NOT NULL, tabla varchar(30) NOT NULL, h binary(32) NOT NULL);
GO
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #snap WHERE nombre = @nombre;
    INSERT INTO #snap (nombre, tabla, h)
    SELECT @nombre, 'paciente', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente AS t
    UNION ALL SELECT @nombre, 'tutor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.tutor AS t
    UNION ALL SELECT @nombre, 'vinculo', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente_tutor AS t;
END;
GO
CREATE PROCEDURE #rej @caso nvarchar(200), @nombre varchar(40), @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #foto 'previa';
    EXEC #cn @caso, @nombre, @sql;
    EXEC #foto '#actual';
    DECLARE @n int = (SELECT COUNT(*) FROM (SELECT tabla, h FROM #snap WHERE nombre = 'previa' EXCEPT SELECT tabla, h FROM #snap WHERE nombre = '#actual') AS a)
                   + (SELECT COUNT(*) FROM (SELECT tabla, h FROM #snap WHERE nombre = '#actual' EXCEPT SELECT tabla, h FROM #snap WHERE nombre = 'previa') AS b);
    DECLARE @c2 nvarchar(200) = @caso + N' (sin escrituras)', @ok bit = CASE WHEN @n = 0 THEN 1 ELSE 0 END, @det nvarchar(300) = CONCAT(N'filas distintas: ', @n);
    EXEC #verificar @c2, @ok, @det;
END;
GO
CREATE TABLE #lista (patientId int, names nvarchar(60), lastName1 nvarchar(60), lastName2 nvarchar(60), birthDate char(10), gender varchar(20), curp char(18),
                     relationship nvarchar(40), linkedAt datetime2(3), age int, canBook bit);
CREATE TABLE #alta (patientId int, created bit, names nvarchar(60), lastName1 nvarchar(60), lastName2 nvarchar(60), birthDate char(10), relationship nvarchar(40));
GO

-- ============================================================ xd
-- Preparacion: A y B con cuenta; O es menor de B; X es un adulto con cuenta propia xd
-- ============================================================ xd
DECLARE @run int = 100000 + ABS(CHECKSUM(NEWID())) % 900000, @hash varchar(100) = '$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh';
DECLARE @r nvarchar(6) = CAST(@run AS nvarchar(6));
DECLARE @res TABLE (accountId int, patientId int);
DECLARE @mail nvarchar(100), @curp nvarchar(18), @hoy date = CAST(DATEADD(hour, -6, SYSUTCDATETIME()) AS date);
SET @curp = N'MTA' + N'X' + @r + N'MABCDEA1'; SET @mail = N'mta.' + @r + N'@prueba.local';
INSERT INTO @res EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N'Ana', @apellido_paterno = N'Tutora', @fecha_nacimiento = '1985-03-01', @curp = @curp, @correo = @mail, @hash_contrasena = @hash;
DECLARE @cA int = (SELECT TOP (1) accountId FROM @res); DELETE FROM @res;
SET @curp = N'MTB' + N'X' + @r + N'HABCDEA2'; SET @mail = N'mtb.' + @r + N'@prueba.local';
INSERT INTO @res EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N'Beto', @apellido_paterno = N'Tutor', @fecha_nacimiento = '1980-07-07', @curp = @curp, @correo = @mail, @hash_contrasena = @hash;
DECLARE @cB int = (SELECT TOP (1) accountId FROM @res); DELETE FROM @res;
SET @curp = N'MTX' + N'X' + @r + N'HABCDEA3'; SET @mail = N'mtx.' + @r + N'@prueba.local';
INSERT INTO @res EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N'Xavi', @apellido_paterno = N'Adulto', @fecha_nacimiento = '2000-01-01', @curp = @curp, @correo = @mail, @hash_contrasena = @hash;
DECLARE @pX int = (SELECT TOP (1) patientId FROM @res);
DECLARE @tB int, @pO int;
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, id_cuenta_registro) VALUES (@cB, N'Beto', N'Tutor', '1980-07-07', @cB);
SET @tB = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp, id_cuenta_registro) VALUES (N'Olga', N'Tutor', DATEADD(year, -6, @hoy), N'MTO' + N'X' + @r + N'MABCDEA4', @cB);
SET @pO = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pO, @tB, N'Padre', @cB);
DECLARE @cREC int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'receptionist' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
INSERT INTO #k VALUES ('cA', CAST(@cA AS nvarchar(12))), ('cB', CAST(@cB AS nvarchar(12))), ('cREC', CAST(@cREC AS nvarchar(12))), ('pO', CAST(@pO AS nvarchar(12))), ('pX', CAST(@pX AS nvarchar(12))),
    ('curpM', N'''MTM' + N'X' + @r + N'HABCDEA5'''), ('curpO', N'''MTO' + N'X' + @r + N'MABCDEA4'''), ('curpX', N'''MTX' + N'X' + @r + N'HABCDEA3'''),
    ('curpV', N'''MTV' + N'X' + @r + N'MABCDEA6'''), ('nacM', N'''' + CONVERT(char(10), DATEADD(year, -8, @hoy), 23) + N''''),
    ('nacO', N'''' + CONVERT(char(10), DATEADD(year, -6, @hoy), 23) + N''''), ('nac18', N'''' + CONVERT(char(10), DATEADD(year, -18, @hoy), 23) + N'''');
GO

-- ============================================================ xd
-- Agregar (D-67) xd
-- ============================================================ xd
EXEC #rej 'CURP con formato invalido (51250)', 'MINOR_INVALID', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = ''ABC'', @nombre = N''Mateo'', @apellido_paterno = N''Tutora'', @fecha_nacimiento = [[nacM]], @genero = ''male'', @parentesco = N''Madre'';';
EXEC #rej 'genero fuera del catalogo (51250)', 'MINOR_INVALID', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = [[curpM]], @nombre = N''Mateo'', @apellido_paterno = N''Tutora'', @fecha_nacimiento = [[nacM]], @genero = ''x'', @parentesco = N''Madre'';';
EXEC #rej 'quien cumple 18 hoy es mayor de edad (51251)', 'MINOR_ADULT', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = [[curpV]], @nombre = N''Vale'', @apellido_paterno = N''Tutora'', @fecha_nacimiento = [[nac18]], @genero = ''female'', @parentesco = N''Madre'';';
EXEC #rej 'recepcion no vincula por esta via (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cREC]], @curp = [[curpM]], @nombre = N''Mateo'', @apellido_paterno = N''Tutora'', @fecha_nacimiento = [[nacM]], @genero = ''male'', @parentesco = N''Madre'';';
EXEC #c 'A agrega a un menor nuevo', 0, N'TRUNCATE TABLE #alta; INSERT INTO #alta EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = [[curpM]], @nombre = N''  Mateo '', @apellido_paterno = N''Tutora'', @fecha_nacimiento = [[nacM]], @genero = ''male'', @parentesco = N''Madre'';';
EXEC #q 'se creo el paciente (created = 1) con el nombre limpio', N'(SELECT COUNT(*) FROM #alta WHERE created = 1 AND names = N''Mateo'' AND relationship = N''Madre'') = 1';
INSERT INTO #k SELECT 'pM', CAST(patientId AS nvarchar(12)) FROM #alta;
GO
EXEC #q 'A tiene ahora su fila de tutor, con sus datos', N'(SELECT COUNT(*) FROM dbo.tutor WHERE id_cuenta_usuario = [[cA]] AND nombre = N''Ana'' AND fecha_nacimiento = ''1985-03-01'') = 1';
EXEC #q 'el vinculo activo de M es con A', N'EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente([[cA]], [[pM]]))';
EXEC #rej 'la misma CURP otra vez (51253)', 'MINOR_ALREADY_LINKED', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = [[curpM]], @nombre = N''Mateo'', @apellido_paterno = N''Tutora'', @fecha_nacimiento = [[nacM]], @genero = ''male'', @parentesco = N''Madre'';';
EXEC #rej 'un menor vinculado a otro tutor (51252)', 'MINOR_OTHER_GUARDIAN', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = [[curpO]], @nombre = N''Olga'', @apellido_paterno = N''Tutor'', @fecha_nacimiento = [[nacO]], @genero = ''female'', @parentesco = N''Tia'';';
EXEC #rej 'la CURP de un adulto con cuenta propia, aun con una fecha de menor (51255)', 'MINOR_NOT_LINKABLE', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = [[curpX]], @nombre = N''Xavi'', @apellido_paterno = N''Adulto'', @fecha_nacimiento = [[nacM]], @genero = ''male'', @parentesco = N''Madre'';';
EXEC #c 'la lista de A trae a M, con canBook', 0, N'TRUNCATE TABLE #lista; INSERT INTO #lista EXEC dbo.usp_listar_menores_tutor @id_cuenta_actor = [[cA]];';
EXEC #q 'una fila, menor de 18 y con agendado', N'(SELECT COUNT(*) FROM #lista WHERE patientId = [[pM]] AND age = 8 AND canBook = 1) = 1 AND (SELECT COUNT(*) FROM #lista) = 1';
EXEC #cn 'recepcion no lista menores (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_listar_menores_tutor @id_cuenta_actor = [[cREC]];';
GO

-- ============================================================ xd
-- Desvincular: solo el tutor activo (D-133) xd
-- ============================================================ xd
EXEC #rej 'B no desvincula a un menor de A (51256)', 'MINOR_NOT_LINKED', N'EXEC dbo.usp_desvincular_menor_tutor @id_cuenta_actor = [[cB]], @id_paciente = [[pM]];';
EXEC #rej 'recepcion no desvincula (51256)', 'MINOR_NOT_LINKED', N'EXEC dbo.usp_desvincular_menor_tutor @id_cuenta_actor = [[cREC]], @id_paciente = [[pM]];';
EXEC #c 'A desvincula a M', 0, N'EXEC dbo.usp_desvincular_menor_tutor @id_cuenta_actor = [[cA]], @id_paciente = [[pM]];';
EXEC #q 'el vinculo quedo inactivo con motivo unlinked y la cuenta de A', N'(SELECT COUNT(*) FROM dbo.paciente_tutor WHERE id_paciente = [[pM]] AND activo = 0 AND motivo_fin = ''unlinked'' AND id_cuenta_desvincula = [[cA]] AND fecha_desvinculacion IS NOT NULL) = 1';
EXEC #q 'el paciente M sigue existiendo', N'EXISTS (SELECT 1 FROM dbo.paciente WHERE id_paciente = [[pM]])';
EXEC #q 'A ya no ve a M', N'NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente([[cA]], [[pM]]))';
EXEC #rej 'desvincular otra vez (51256)', 'MINOR_NOT_LINKED', N'EXEC dbo.usp_desvincular_menor_tutor @id_cuenta_actor = [[cA]], @id_paciente = [[pM]];';
GO

-- ============================================================ xd
-- Volver a vincular: solo el tutor anterior (D-67) xd
-- ============================================================ xd
EXEC #rej 'B no vincula un expediente que nunca tuvo (51255)', 'MINOR_NOT_LINKABLE', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cB]], @curp = [[curpM]], @nombre = N''Mateo'', @apellido_paterno = N''Tutora'', @fecha_nacimiento = [[nacM]], @genero = ''male'', @parentesco = N''Padre'';';
EXEC #rej 'A con otra fecha de nacimiento (51254)', 'MINOR_BIRTH_MISMATCH', N'EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = [[curpM]], @nombre = N''Mateo'', @apellido_paterno = N''Tutora'', @fecha_nacimiento = [[nacO]], @genero = ''male'', @parentesco = N''Madre'';';
EXEC #c 'A vuelve a vincular a M por su CURP', 0, N'TRUNCATE TABLE #alta; INSERT INTO #alta EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = [[cA]], @curp = [[curpM]], @nombre = N''Otro'', @apellido_paterno = N''Nombre'', @fecha_nacimiento = [[nacM]], @genero = ''male'', @parentesco = N''Madre'';';
EXEC #q 'mismo paciente, created = 0 y su nombre registrado sin cambio', N'(SELECT COUNT(*) FROM #alta WHERE patientId = [[pM]] AND created = 0 AND names = N''Mateo'') = 1';
EXEC #q 'M tiene dos filas de vinculo: la terminada y la activa', N'(SELECT COUNT(*) FROM dbo.paciente_tutor WHERE id_paciente = [[pM]]) = 2 AND (SELECT COUNT(*) FROM dbo.paciente_tutor WHERE id_paciente = [[pM]] AND activo = 1) = 1';
GO

-- ============================================================ xd
-- Permisos (D-51): solo los envoltorios xd
-- ============================================================ xd
EXEC #q 'rol_portal_paciente ejecuta los tres envoltorios', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N''rol_portal_paciente'') AND dp.permission_name = ''EXECUTE'' AND dp.state IN (''G'', ''W'') AND dp.major_id IN (OBJECT_ID(N''dbo.usp_listar_menores_tutor''), OBJECT_ID(N''dbo.usp_vincular_menor_tutor''), OBJECT_ID(N''dbo.usp_desvincular_menor_tutor''))) = 3';
EXEC #q 'no se concede ningun *_con_referencia', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N''rol_portal_paciente'') AND dp.state IN (''G'', ''W'') AND dp.major_id IN (OBJECT_ID(N''dbo.usp_vincular_menor_tutor_con_referencia''), OBJECT_ID(N''dbo.usp_desvincular_menor_tutor_con_referencia''))) = 0';
GO

-- ============================================================ xd
-- Resultado xd
-- ============================================================ xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @bad int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, ', @bad, N' FALLA');
IF @bad > 0 RAISERROR(N'La prueba tiene casos que fallan.', 16, 1);
GO
