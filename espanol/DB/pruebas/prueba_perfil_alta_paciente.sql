/*
  prueba_perfil_alta_paciente.sql xd
  Prueba autocontenida del perfil de salud del paciente (028_perfil_alta_paciente.sql; SPEC-010 CA-07, CA-08, CA-12, CA-13, CA-14 y CA-15; D-46, D-61, D-66) xd
  Crea sus propias filas con un numero de corrida nuevo (pacientes con cuenta, un menor con tutor, un menor que cumple 18, un medico y un padecimiento), asi que se
  puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_perfil_alta_paciente.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. Deja sus filas en esa copia; la prueba no desactiva
  disparadores ni restricciones xd
  Los numeros de error salen de la tabla #cod; ningun caso escribe un numero literal. Las fotografias demuestran que un rechazo no escribe nada en las tablas del perfil xd
  Los cumpleanos se prueban con @fecha_referencia (el dia 17 y el dia 18 de un menor, a la medianoche local) xd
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
    ('VALIDATION_ERROR', 51009), ('AGENDA_BUSY', 51010), ('PATIENT_ACCESS_DENIED', 51082),
    ('ALLERGY_NOT_FOUND', 51210), ('ALLERGY_NOT_WITHDRAWABLE', 51211), ('HEALTH_REPORT_NOT_ALLOWED', 51212), ('BLOOD_TYPE_ALREADY_RECORDED', 51213);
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

-- Fotografia de las tablas del perfil: una fila por fila, con el SHA-256 de su XML xd
CREATE TABLE #snap (nombre varchar(30) NOT NULL, tabla varchar(30) NOT NULL, h binary(32) NOT NULL);
GO
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #snap WHERE nombre = @nombre;
    INSERT INTO #snap (nombre, tabla, h)
    SELECT @nombre, 'paciente', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente AS t
    UNION ALL SELECT @nombre, 'expediente', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.expediente_medico AS t
    UNION ALL SELECT @nombre, 'alergia', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.alergia_paciente AS t
    UNION ALL SELECT @nombre, 'padecimiento', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.padecimiento_paciente AS t
    UNION ALL SELECT @nombre, 'medida', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.registro_salud_autorreportado AS t
    UNION ALL SELECT @nombre, 'tutor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente_tutor AS t
    UNION ALL SELECT @nombre, 'bitacora', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.bitacora_evento_cuenta AS t;
END;
GO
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

-- Texto de 301 caracteres para los casos de longitud xd
INSERT INTO #k VALUES ('largo', REPLICATE(N'x', 301));
GO

-- Conjuntos de resultado de la lectura, uno por uno xd
CREATE TABLE #s1 (patientId int, isOwn bit, canReport bit, phone varchar(20), gender varchar(20), bloodType varchar(3), allergiesStatus varchar(12));
CREATE TABLE #s2 (allergyId int, [description] nvarchar(200), [source] varchar(14), reportedBy varchar(10), recordedAt datetime2(3), active bit, deactivatedAt datetime2(3), deactivationReason nvarchar(300), withdrawable bit);
CREATE TABLE #s3 (heightCm decimal(5,1), weightKg decimal(5,2), [source] varchar(14), reportedBy varchar(10), recordedAt datetime2(3));
CREATE TABLE #s4 ([description] nvarchar(200), recordedBy nvarchar(200), recordedAt datetime2(3), active bit);
GO

-- ============================================================ xd
-- Preparacion xd
-- ============================================================ xd
DECLARE @run int = 100000 + ABS(CHECKSUM(NEWID())) % 900000, @hash varchar(100) = '$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh';
DECLARE @r nvarchar(6) = CAST(@run AS nvarchar(6));
DECLARE @res TABLE (accountId int, patientId int);
DECLARE @mail nvarchar(100), @curp nvarchar(18);
SET @curp = N'PFA' + N'X' + @r + N'HABCDEA1'; SET @mail = N'pfa.' + @r + N'@prueba.local';
INSERT INTO @res EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N'Ana', @apellido_paterno = N'Perfil', @fecha_nacimiento = '1985-03-01', @curp = @curp, @correo = @mail, @hash_contrasena = @hash;
DECLARE @cA int = (SELECT TOP (1) accountId FROM @res), @pA int = (SELECT TOP (1) patientId FROM @res);
DELETE FROM @res;
SET @curp = N'PFB' + N'X' + @r + N'HABCDEA2'; SET @mail = N'pfb.' + @r + N'@prueba.local';
INSERT INTO @res EXEC dbo.usp_registrar_paciente_con_cuenta @nombre = N'Beto', @apellido_paterno = N'Perfil', @fecha_nacimiento = '1980-07-07', @curp = @curp, @correo = @mail, @hash_contrasena = @hash;
DECLARE @cB int = (SELECT TOP (1) accountId FROM @res), @pB int = (SELECT TOP (1) patientId FROM @res);
-- A es tutor de M (8 anos hoy) y de N (cumple 18 el 2026-06-15); el vinculo de N sigue activo (D-67: el tutor sigue viendo) xd
DECLARE @tut int, @pM int, @pN int, @hoyLocal date = CAST(DATEADD(hour, -6, SYSUTCDATETIME()) AS date);
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, id_cuenta_registro) VALUES (@cA, N'Ana', N'Perfil', '1985-03-01', @cA);
SET @tut = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp, id_cuenta_registro) VALUES (N'Mia', N'Perfil', DATEADD(year, -8, @hoyLocal), N'PFM' + N'X' + @r + N'HABCDEA3', @cA);
SET @pM = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp, id_cuenta_registro) VALUES (N'Nico', N'Perfil', '2008-06-15', N'PFN' + N'X' + @r + N'HABCDEA4', @cA);
SET @pN = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pM, @tut, N'Madre', @cA), (@pN, @tut, N'Madre', @cA);
DECLARE @doc int = (SELECT TOP (1) d.id_doctor FROM dbo.doctor AS d ORDER BY d.id_doctor);
DECLARE @cREC int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'receptionist' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @cCAJ int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'cashier' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @cDOC int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'doctor' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @cADM int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'administrator' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
INSERT INTO #k VALUES ('cA', CAST(@cA AS nvarchar(12))), ('pA', CAST(@pA AS nvarchar(12))), ('cB', CAST(@cB AS nvarchar(12))), ('pB', CAST(@pB AS nvarchar(12))),
    ('pM', CAST(@pM AS nvarchar(12))), ('pN', CAST(@pN AS nvarchar(12))), ('doc', CAST(@doc AS nvarchar(12))),
    ('cREC', CAST(@cREC AS nvarchar(12))), ('cCAJ', CAST(@cCAJ AS nvarchar(12))), ('cDOC', CAST(@cDOC AS nvarchar(12))), ('cADM', CAST(@cADM AS nvarchar(12))),
    ('d1', N'''2026-06-15T05:00:00'''), ('d18', N'''2026-06-15T06:00:00''');
GO

-- ============================================================ xd
-- Lectura: quien ve que (D-61, D-66, D-67) xd
-- ============================================================ xd
EXEC #c 'lee su propio perfil', 0, N'TRUNCATE TABLE #s1; INSERT INTO #s1 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @conjunto = 1;';
EXEC #q 'su perfil: es propio, puede declarar, expediente aun sin crear (allergiesStatus unknown)', N'(SELECT COUNT(*) FROM #s1 WHERE isOwn = 1 AND canReport = 1 AND allergiesStatus = ''unknown'' AND bloodType IS NULL AND patientId = [[pA]]) = 1';
EXEC #c 'el tutor lee a su menor', 0, N'TRUNCATE TABLE #s1; INSERT INTO #s1 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pM]], @conjunto = 1;';
EXEC #q 'el menor: no es propio, el tutor puede declarar', N'(SELECT COUNT(*) FROM #s1 WHERE isOwn = 0 AND canReport = 1 AND patientId = [[pM]]) = 1';
EXEC #cn 'un paciente ajeno no lee a otro (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_obtener_salud_paciente @id_cuenta_actor = [[cB]], @id_paciente = [[pA]];';
EXEC #cn 'un paciente ajeno no lee a un menor ajeno (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_obtener_salud_paciente @id_cuenta_actor = [[cB]], @id_paciente = [[pM]];';
EXEC #cn 'recepcion no lee el perfil de salud (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_obtener_salud_paciente @id_cuenta_actor = [[cREC]], @id_paciente = [[pA]];';
EXEC #cn 'caja no lee el perfil de salud (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_obtener_salud_paciente @id_cuenta_actor = [[cCAJ]], @id_paciente = [[pA]];';
EXEC #cn 'un medico no lo lee por esta via (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_obtener_salud_paciente @id_cuenta_actor = [[cDOC]], @id_paciente = [[pA]];';
EXEC #cn 'el administrador no lo lee por esta via (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_obtener_salud_paciente @id_cuenta_actor = [[cADM]], @id_paciente = [[pA]];';
EXEC #cn 'sin cuenta o sin paciente (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_obtener_salud_paciente @id_cuenta_actor = NULL, @id_paciente = [[pA]];';
GO

-- ============================================================ xd
-- Estatura y peso (D-46, CA-07, CA-13, CA-14) xd
-- ============================================================ xd
EXEC #c 'A reporta estatura y peso', 0, N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @estatura_cm = 170.5, @peso_kg = 70.25;';
EXEC #c 'A reporta solo el peso despues', 0, N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @peso_kg = 71.00;';
EXEC #c 'lee las medidas de A', 0, N'TRUNCATE TABLE #s3; INSERT INTO #s3 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @conjunto = 3;';
EXEC #q 'se conservan los dos valores, con origen paciente y contexto de actualizacion de perfil (D-46)', N'(SELECT COUNT(*) FROM #s3 WHERE [source] = ''self_reported'' AND reportedBy = ''patient'') = 2 AND (SELECT COUNT(*) FROM dbo.registro_salud_autorreportado WHERE id_paciente = [[pA]] AND contexto_registro = ''profile_update'' AND id_cuenta_reporta = [[cA]]) = 2';
EXEC #q 'la medida mas reciente va primero', N'(SELECT TOP (1) weightKg FROM #s3 ORDER BY recordedAt DESC) = 71.00';
EXEC #c 'el tutor reporta el peso de su menor', 0, N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pM]], @estatura_cm = 120.0, @peso_kg = 25.5;';
EXEC #c 'lee las medidas del menor', 0, N'TRUNCATE TABLE #s3; INSERT INTO #s3 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pM]], @conjunto = 3;';
EXEC #q 'la entrada del menor lleva la etiqueta tutor y la cuenta del tutor (CA-14), nunca paciente', N'(SELECT COUNT(*) FROM #s3 WHERE reportedBy = ''guardian'') = 1 AND (SELECT COUNT(*) FROM #s3 WHERE reportedBy = ''patient'') = 0';
EXEC #rej 'estatura de cero (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @estatura_cm = 0;';
EXEC #rej 'peso negativo (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @peso_kg = -3;';
EXEC #rej 'estatura de 300 cm (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @estatura_cm = 300;';
EXEC #rej 'sin ningun valor (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]];';
EXEC #rej 'un ajeno no reporta en otro (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cB]], @id_paciente = [[pA]], @peso_kg = 60;';
EXEC #rej 'un ajeno no reporta en un menor (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cB]], @id_paciente = [[pM]], @peso_kg = 60;';
EXEC #rej 'recepcion no reporta (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cREC]], @id_paciente = [[pA]], @peso_kg = 60;';
EXEC #rej 'caja no reporta (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cCAJ]], @id_paciente = [[pA]], @peso_kg = 60;';
-- CA-13: el dia 17 de N (2026-06-14 23:00 local) el tutor reporta; el dia 18 (2026-06-15 00:00 local) solo ve xd
EXEC #c 'el dia anterior a los 18 el tutor reporta (CA-13)', 0, N'EXEC dbo.usp_registrar_medida_autorreportada_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pN]], @peso_kg = 65, @fecha_referencia = [[d1]];';
EXEC #rej 'el dia de los 18 ya no reporta (51212, CA-13)', 'HEALTH_REPORT_NOT_ALLOWED', N'EXEC dbo.usp_registrar_medida_autorreportada_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pN]], @peso_kg = 66, @fecha_referencia = [[d18]];';
EXEC #c 'el dia de los 18 el tutor sigue viendo', 0, N'TRUNCATE TABLE #s1; INSERT INTO #s1 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pN]], @fecha_referencia = [[d18]], @conjunto = 1;';
EXEC #q 'el dia de los 18 canReport es 0 (solo lectura)', N'(SELECT COUNT(*) FROM #s1 WHERE canReport = 0 AND isOwn = 0) = 1';
EXEC #c 'el dia anterior se lee con canReport', 0, N'TRUNCATE TABLE #s1; INSERT INTO #s1 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pN]], @fecha_referencia = [[d1]], @conjunto = 1;';
EXEC #q 'el dia 17 canReport es 1', N'(SELECT COUNT(*) FROM #s1 WHERE canReport = 1) = 1';
EXEC #rej 'hoy N es adulto: el tutor ya no reporta (51212)', 'HEALTH_REPORT_NOT_ALLOWED', N'EXEC dbo.usp_registrar_medida_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pN]], @peso_kg = 66;';
GO

-- ============================================================ xd
-- Alergias autodeclaradas (D-61, D-66, CA-08) xd
-- ============================================================ xd
EXEC #c 'A agrega una alergia', 0, N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @descripcion = N''  Penicilina  '';';
EXEC #q 'el expediente se creo con el estado recorded y la linea 1, origen autodeclarado de la cuenta de A', N'(SELECT COUNT(*) FROM dbo.expediente_medico AS em JOIN dbo.alergia_paciente AS a ON a.id_expediente_medico = em.id_expediente_medico WHERE em.id_paciente = [[pA]] AND em.estado_alergias = ''recorded'' AND a.numero_linea = 1 AND a.origen = ''self_reported'' AND a.id_cuenta_reporta = [[cA]] AND a.descripcion = N''Penicilina'' AND a.id_doctor_registra IS NULL) = 1';
EXEC #c 'A agrega una segunda alergia', 0, N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @descripcion = N''Polen'';';
EXEC #q 'las lineas son 1 y 2', N'(SELECT COUNT(*) FROM dbo.alergia_paciente AS a JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = a.id_expediente_medico WHERE em.id_paciente = [[pA]] AND a.numero_linea IN (1, 2)) = 2';
EXEC #rej 'una alergia activa repetida, sin distinguir mayusculas ni acentos (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @descripcion = N''penicilina'';';
EXEC #rej 'alergia en blanco (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @descripcion = N''   '';';
EXEC #rej 'alergia de 301 caracteres (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @descripcion = N''[[largo]]'';';
EXEC #rej 'un ajeno no agrega a otro (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cB]], @id_paciente = [[pA]], @descripcion = N''Nueces'';';
EXEC #rej 'recepcion no agrega (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cREC]], @id_paciente = [[pA]], @descripcion = N''Nueces'';';
EXEC #rej 'caja no agrega (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cCAJ]], @id_paciente = [[pA]], @descripcion = N''Nueces'';';
EXEC #c 'el tutor agrega una alergia a su menor', 0, N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pM]], @descripcion = N''Cacahuate'';';
EXEC #rej 'el dia de los 18 el tutor no agrega (51212)', 'HEALTH_REPORT_NOT_ALLOWED', N'EXEC dbo.usp_agregar_alergia_autorreportada_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pN]], @descripcion = N''Latex'', @fecha_referencia = [[d18]];';
GO
-- Una alergia del medico y un padecimiento previo en el expediente de A (solo un medico los registra, D-66) xd
DECLARE @exp int = (SELECT id_expediente_medico FROM dbo.expediente_medico WHERE id_paciente = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'pA')), @doc int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'doc');
INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_doctor_registra) VALUES (@exp, 50, N'Sulfas', 'clinician', @doc);
INSERT INTO #k VALUES ('allCli', CAST(SCOPE_IDENTITY() AS nvarchar(12)));
INSERT INTO dbo.padecimiento_paciente (id_expediente_medico, numero_linea, descripcion, id_doctor_registra) VALUES (@exp, 1, N'Hipertension', @doc);
DECLARE @aPen int = (SELECT a.id_alergia_paciente FROM dbo.alergia_paciente AS a WHERE a.id_expediente_medico = @exp AND a.descripcion = N'Penicilina');
DECLARE @aPol int = (SELECT a.id_alergia_paciente FROM dbo.alergia_paciente AS a WHERE a.id_expediente_medico = @exp AND a.descripcion = N'Polen');
DECLARE @aCac int = (SELECT a.id_alergia_paciente FROM dbo.alergia_paciente AS a JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = a.id_expediente_medico WHERE em.id_paciente = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'pM') AND a.descripcion = N'Cacahuate');
INSERT INTO #k VALUES ('aPen', CAST(@aPen AS nvarchar(12))), ('aPol', CAST(@aPol AS nvarchar(12))), ('aCac', CAST(@aCac AS nvarchar(12)));
GO
EXEC #c 'lee las alergias de A', 0, N'TRUNCATE TABLE #s2; INSERT INTO #s2 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @conjunto = 2;';
EXEC #q 've las tres con su origen: dos del paciente y una del medico', N'(SELECT COUNT(*) FROM #s2) = 3 AND (SELECT COUNT(*) FROM #s2 WHERE reportedBy = ''patient'' AND [source] = ''self_reported'') = 2 AND (SELECT COUNT(*) FROM #s2 WHERE reportedBy = ''doctor'' AND [source] = ''clinician'') = 1';
EXEC #q 'solo las autodeclaradas activas se pueden retirar; la del medico no', N'(SELECT COUNT(*) FROM #s2 WHERE withdrawable = 1) = 2 AND (SELECT COUNT(*) FROM #s2 WHERE [source] = ''clinician'' AND withdrawable = 0) = 1';
EXEC #c 'lee los padecimientos', 0, N'TRUNCATE TABLE #s4; INSERT INTO #s4 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @conjunto = 4;';
EXEC #q 've el padecimiento previo, solo lectura, con quien lo registro y cuando (D-66)', N'(SELECT COUNT(*) FROM #s4 WHERE [description] = N''Hipertension'' AND active = 1 AND recordedBy IS NOT NULL AND recordedAt IS NOT NULL) = 1';
EXEC #rej 'retirar sin motivo (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @id_alergia = [[aPen]], @motivo = N''   '';';
EXEC #rej 'retirar con un motivo de mas de 300 caracteres (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @id_alergia = [[aPen]], @motivo = N''[[largo]]'';';
EXEC #rej 'retirar la alergia del medico (51211, CA-08)', 'ALLERGY_NOT_WITHDRAWABLE', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @id_alergia = [[allCli]], @motivo = N''Ya no la tengo'';';
EXEC #rej 'retirar una alergia que no existe (51210)', 'ALLERGY_NOT_FOUND', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @id_alergia = 2147000000, @motivo = N''Ya no la tengo'';';
EXEC #rej 'retirar la alergia de A con el expediente de B es "no existe" (51210)', 'ALLERGY_NOT_FOUND', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cB]], @id_paciente = [[pB]], @id_alergia = [[aPen]], @motivo = N''Ya no la tengo'';';
EXEC #rej 'retirar la alergia de A diciendo que es de A siendo B (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cB]], @id_paciente = [[pA]], @id_alergia = [[aPen]], @motivo = N''Ya no la tengo'';';
EXEC #rej 'la alergia del menor con el paciente de A es "no existe" (51210)', 'ALLERGY_NOT_FOUND', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @id_alergia = [[aCac]], @motivo = N''Ya no la tengo'';';
EXEC #rej 'recepcion no retira (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cREC]], @id_paciente = [[pA]], @id_alergia = [[aPen]], @motivo = N''x'';';
EXEC #c 'A retira la penicilina con su motivo', 0, N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @id_alergia = [[aPen]], @motivo = N''  Ya no la tengo, me la quitaron  '';';
EXEC #q 'queda inactiva con fecha y motivo y sigue en el historial (nunca se borra)', N'(SELECT COUNT(*) FROM dbo.alergia_paciente WHERE id_alergia_paciente = [[aPen]] AND activo = 0 AND fecha_inactivacion IS NOT NULL AND motivo_inactivacion = N''Ya no la tengo, me la quitaron'' AND origen = ''self_reported'') = 1';
EXEC #rej 'retirarla otra vez (51211)', 'ALLERGY_NOT_WITHDRAWABLE', N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @id_alergia = [[aPen]], @motivo = N''otra vez'';';
EXEC #c 'se puede agregar de nuevo la alergia retirada', 0, N'EXEC dbo.usp_agregar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @descripcion = N''Penicilina'';';
EXEC #c 'el tutor retira la alergia de su menor', 0, N'EXEC dbo.usp_retirar_alergia_autorreportada @id_cuenta_actor = [[cA]], @id_paciente = [[pM]], @id_alergia = [[aCac]], @motivo = N''Se descarto'';';
EXEC #c 'lee el historial', 0, N'TRUNCATE TABLE #s2; INSERT INTO #s2 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @conjunto = 2;';
EXEC #q 'el historial conserva la retirada con su motivo y fecha, y la nueva activa', N'(SELECT COUNT(*) FROM #s2 WHERE [description] = N''Penicilina'') = 2 AND (SELECT COUNT(*) FROM #s2 WHERE active = 0 AND deactivationReason IS NOT NULL AND deactivatedAt IS NOT NULL) = 1';
GO

-- Medidas de recetas emitidas (D-66): se buscan en la siembra un paciente con cuenta y una receta emitida con peso o estatura; si no hay, el caso lo dice y no cuenta como prueba xd
DECLARE @pc int, @cc int;
SELECT TOP (1) @pc = c.id_paciente, @cc = p.id_cuenta_usuario
FROM dbo.receta AS rc JOIN dbo.cita AS c ON c.id_cita = rc.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.id_cuenta_usuario IS NOT NULL AND rc.estado = 'issued' AND (rc.peso_kg IS NOT NULL OR rc.estatura_cm IS NOT NULL) ORDER BY c.id_paciente;
IF @pc IS NULL EXEC #verificar 'medidas de recetas emitidas: la siembra no tiene un paciente con cuenta y una receta con peso (caso omitido, no cuenta como prueba)', 1;
ELSE
BEGIN
    INSERT INTO #k VALUES ('pS', CAST(@pc AS nvarchar(12))), ('cS', CAST(@cc AS nvarchar(12)));
    EXEC #c 'lee las medidas de un paciente con receta emitida', 0, N'TRUNCATE TABLE #s3; INSERT INTO #s3 EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = [[cS]], @id_paciente = [[pS]], @conjunto = 3;';
    EXEC #q 'las medidas de las recetas emitidas salen como del medico, una por receta', N'(SELECT COUNT(*) FROM #s3 WHERE [source] = ''clinician'' AND reportedBy = ''doctor'') = (SELECT COUNT(*) FROM dbo.receta AS rc JOIN dbo.cita AS c ON c.id_cita = rc.id_cita WHERE c.id_paciente = [[pS]] AND rc.estado = ''issued'' AND (rc.peso_kg IS NOT NULL OR rc.estatura_cm IS NOT NULL))';
END;
GO

-- ============================================================ xd
-- Telefono y genero (D-63, D-64): solo el propio paciente xd
-- ============================================================ xd
EXEC #c 'A cambia su telefono y su genero', 0, N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @telefono = ''55 1234 5678'', @genero = ''female'', @cambiar_telefono = 1, @cambiar_genero = 1;';
EXEC #q 'quedan guardados', N'(SELECT COUNT(*) FROM dbo.paciente WHERE id_paciente = [[pA]] AND telefono = ''55 1234 5678'' AND genero = ''female'') = 1';
EXEC #c 'cambiar solo el genero deja el telefono', 0, N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @genero = ''undisclosed'', @cambiar_genero = 1;';
EXEC #q 'el telefono sigue y el genero cambio', N'(SELECT COUNT(*) FROM dbo.paciente WHERE id_paciente = [[pA]] AND telefono = ''55 1234 5678'' AND genero = ''undisclosed'') = 1';
EXEC #c 'borrar el telefono', 0, N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @telefono = NULL, @cambiar_telefono = 1;';
EXEC #q 'sin telefono', N'(SELECT COUNT(*) FROM dbo.paciente WHERE id_paciente = [[pA]] AND telefono IS NULL AND genero = ''undisclosed'') = 1';
EXEC #rej 'telefono con letras (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @telefono = ''abc'', @cambiar_telefono = 1;';
EXEC #rej 'genero fuera de los cuatro valores (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @genero = ''x'', @cambiar_genero = 1;';
EXEC #rej 'sin ningun cambio (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cA]], @id_paciente = [[pA]];';
EXEC #rej 'el tutor no edita el contacto de su menor (51212)', 'HEALTH_REPORT_NOT_ALLOWED', N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cA]], @id_paciente = [[pM]], @telefono = ''5555'', @cambiar_telefono = 1;';
EXEC #rej 'un ajeno no edita (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cB]], @id_paciente = [[pA]], @telefono = ''5555'', @cambiar_telefono = 1;';
EXEC #rej 'recepcion no edita por esta via (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_actualizar_contacto_paciente @id_cuenta_actor = [[cREC]], @id_paciente = [[pA]], @telefono = ''5555'', @cambiar_telefono = 1;';
GO

-- ============================================================ xd
-- Tipo de sangre (PROVISIONAL): solo si esta vacio, nunca se sobrescribe xd
-- ============================================================ xd
EXEC #rej 'tipo de sangre invalido (51009)', 'VALIDATION_ERROR', N'EXEC dbo.usp_registrar_tipo_sangre_autorreportado @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @tipo_sangre = ''Z+'';';
EXEC #rej 'un ajeno no registra el tipo de sangre (51082)', 'PATIENT_ACCESS_DENIED', N'EXEC dbo.usp_registrar_tipo_sangre_autorreportado @id_cuenta_actor = [[cB]], @id_paciente = [[pA]], @tipo_sangre = ''O+'';';
EXEC #c 'A registra su tipo de sangre (vacio)', 0, N'EXEC dbo.usp_registrar_tipo_sangre_autorreportado @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @tipo_sangre = ''o+'';';
EXEC #q 'quedo O+', N'(SELECT COUNT(*) FROM dbo.expediente_medico WHERE id_paciente = [[pA]] AND tipo_sangre = ''O+'') = 1';
EXEC #rej 'registrarlo otra vez no lo sobrescribe (51213)', 'BLOOD_TYPE_ALREADY_RECORDED', N'EXEC dbo.usp_registrar_tipo_sangre_autorreportado @id_cuenta_actor = [[cA]], @id_paciente = [[pA]], @tipo_sangre = ''A-'';';
EXEC #c 'B registra el suyo sin expediente previo (se crea)', 0, N'EXEC dbo.usp_registrar_tipo_sangre_autorreportado @id_cuenta_actor = [[cB]], @id_paciente = [[pB]], @tipo_sangre = ''AB-'';';
EXEC #q 'el expediente de B existe con AB-', N'(SELECT COUNT(*) FROM dbo.expediente_medico WHERE id_paciente = [[pB]] AND tipo_sangre = ''AB-'') = 1';
GO

-- ============================================================ xd
-- Permisos (D-51): solo los envoltorios, nada de tablas ni internos xd
-- ============================================================ xd
EXEC #q 'rol_portal_paciente ejecuta los seis envoltorios', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N''rol_portal_paciente'') AND dp.permission_name = ''EXECUTE'' AND dp.state IN (''G'', ''W'') AND dp.major_id IN (OBJECT_ID(N''dbo.usp_obtener_salud_paciente''), OBJECT_ID(N''dbo.usp_actualizar_contacto_paciente''), OBJECT_ID(N''dbo.usp_registrar_medida_autorreportada''), OBJECT_ID(N''dbo.usp_agregar_alergia_autorreportada''), OBJECT_ID(N''dbo.usp_retirar_alergia_autorreportada''), OBJECT_ID(N''dbo.usp_registrar_tipo_sangre_autorreportado''))) = 6';
EXEC #q 'las tres altas de 016 que 025 retiro vuelven a estar concedidas, y el alta de personal sigue (las rutas de registro las llaman)', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N''rol_portal_paciente'') AND dp.permission_name = ''EXECUTE'' AND dp.state IN (''G'', ''W'') AND dp.major_id IN (OBJECT_ID(N''dbo.usp_registrar_paciente_con_cuenta''), OBJECT_ID(N''dbo.usp_registrar_paciente_recepcion''), OBJECT_ID(N''dbo.usp_registrar_tecnico''), OBJECT_ID(N''dbo.usp_registrar_empleado''))) = 4';
EXEC #q 'no se concede ningun *_con_referencia ni la funcion interna', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N''rol_portal_paciente'') AND dp.state IN (''G'', ''W'') AND dp.major_id IN (OBJECT_ID(N''dbo.usp_obtener_salud_paciente_con_referencia''), OBJECT_ID(N''dbo.usp_registrar_medida_autorreportada_con_referencia''), OBJECT_ID(N''dbo.usp_agregar_alergia_autorreportada_con_referencia''), OBJECT_ID(N''dbo.usp_retirar_alergia_autorreportada_con_referencia''), OBJECT_ID(N''dbo.usp_registrar_tipo_sangre_autorreportado_con_referencia''), OBJECT_ID(N''dbo.fn_puede_declarar_salud''))) = 0';
EXEC #q 'la aplicacion no lee ni escribe las tablas del perfil', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N''rol_portal_paciente'') AND dp.state IN (''G'', ''W'') AND dp.permission_name IN (''SELECT'', ''INSERT'', ''UPDATE'', ''DELETE'') AND dp.major_id IN (OBJECT_ID(N''dbo.alergia_paciente''), OBJECT_ID(N''dbo.expediente_medico''), OBJECT_ID(N''dbo.padecimiento_paciente''), OBJECT_ID(N''dbo.registro_salud_autorreportado''), OBJECT_ID(N''dbo.paciente''))) = 0';
GO

-- ============================================================ xd
-- Resultado xd
-- ============================================================ xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @bad int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, ', @bad, N' FALLA');
IF @bad > 0 RAISERROR(N'La prueba tiene casos que fallan.', 16, 1);
GO
