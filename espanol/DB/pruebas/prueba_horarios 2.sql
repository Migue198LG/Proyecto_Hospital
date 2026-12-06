/*
  prueba_horarios.sql xd
  Prueba autocontenida de los horarios por bloques, los descansos y las ausencias del medico (027_personal_horarios.sql; SPEC-011 conductas 7 y 8, CA-10, CA-11, CA-13) xd
  Crea sus propias filas (medicos, consultorios, paciente) con un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_horarios.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. No desactiva disparadores ni restricciones xd
  Los numeros de error salen de la tabla #cod (bloque 51190 a 51209 y los reusados); ningun caso escribe un numero literal xd
  Las fotografias demuestran que un rechazo no escribe nada en bloques, ausencias, bitacora, medicos y citas xd
  Las fechas se calculan con el reloj real: el primer lunes a 10 o mas dias (k.f1) y dos semanas despues (k.f2), porque la agenda exige 48 horas y la sesion usa el reloj real xd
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
    ('VALIDATION_ERROR', 51009), ('AGENDA_BUSY', 51010), ('DOCTOR_OR_SPECIALTY_INACTIVE', 51008), ('SESSION_INVALID', 51075), ('ACCOUNT_ACTION_NOT_ALLOWED', 51079),
    ('OUTSIDE_DOCTOR_SCHEDULE', 51002), ('SCHEDULE_RULE', 51190), ('SCHEDULE_ROOM_CONFLICT', 51191), ('SCHEDULE_STRANDS_APPOINTMENTS', 51192), ('SCHEDULE_UNCHANGED', 51193),
    ('ABSENCE_RULE', 51194), ('ABSENCE_OVERLAPS_APPOINTMENTS', 51195), ('CHECK_VIOLATION', 547);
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
    SELECT @nombre, 'bloque_horario', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.bloque_horario AS t
    UNION ALL SELECT @nombre, 'indisponibilidad', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.indisponibilidad_doctor AS t
    UNION ALL SELECT @nombre, 'bitacora', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.bitacora_evento_cuenta AS t
    UNION ALL SELECT @nombre, 'doctor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.doctor AS t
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


-- Un cambio de horario por la ruta de la recepcionista: arma el lote con el JSON y compara el error esperado (NULL = exito; un rechazo lleva fotografia) xd
CREATE PROCEDURE #h @caso nvarchar(200), @nombre varchar(40), @doc nvarchar(40), @fecha nvarchar(40), @json nvarchar(max), @tok varchar(10) = 'tREC'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t nvarchar(max) = N'EXEC dbo.usp_cambiar_horario_doctor_con_referencia @hash_token = [[' + @tok + N']], @id_doctor = ' + @doc + N', @fecha_vigencia_inicio = ''' + @fecha
        + N''', @bloques = ' + CASE WHEN @json IS NULL THEN N'NULL' ELSE N'N''' + REPLACE(@json, N'''', N'''''') + N'''' END + N', @motivo = N''prueba'', @ip_cliente = ''10.0.0.7'';';
    IF @nombre IS NULL EXEC #c @caso, 0, @t; ELSE EXEC #rej @caso, @nombre, @t;
END;
GO
-- Una ausencia por la ruta de la recepcionista xd
CREATE PROCEDURE #a @caso nvarchar(200), @nombre varchar(40), @doc nvarchar(40), @fi nvarchar(40), @hi nvarchar(10), @ff nvarchar(40), @hf nvarchar(10), @motivo nvarchar(400) = NULL, @tok varchar(10) = 'tREC'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t nvarchar(max) = N'EXEC dbo.usp_agregar_ausencia_doctor_con_referencia @hash_token = [[' + @tok + N']], @id_doctor = ' + @doc + N', @fecha_inicio = ''' + @fi + N''', @hora_inicio = '
        + ISNULL(N'''' + @hi + N'''', N'NULL') + N', @fecha_fin = ''' + @ff + N''', @hora_fin = ' + ISNULL(N'''' + @hf + N'''', N'NULL') + N', @motivo = ' + ISNULL(N'N''' + @motivo + N'''', N'NULL') + N';';
    IF @nombre IS NULL EXEC #c @caso, 0, @t; ELSE EXEC #rej @caso, @nombre, @t;
END;
GO

-- ============================================================ xd
-- Preparacion xd
-- ============================================================ xd
DECLARE @run int = 100000 + ABS(CHECKSUM(NEWID())) % 900000, @i int = 0;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'H' + CAST(@run AS varchar(6)) + '00')
    SET @run = 100000 + ABS(CHECKSUM(NEWID())) % 900000;
INSERT INTO #k VALUES ('run', CAST(@run AS nvarchar(10)));
INSERT INTO #k VALUES ('hp', N'$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh');
-- Sesiones de los actores xd
DECLARE @rec int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'receptionist' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @adm int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'administrator' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @caj int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'cashier' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @doc int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'doctor' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
SELECT v.id, HASHBYTES('SHA2_256', N'tok16-' + CAST(@run AS nvarchar(10)) + N'-' + v.etq), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7'
FROM (VALUES (@rec, N'REC'), (@adm, N'ADM'), (@caj, N'CAJ'), (@doc, N'DOC')) AS v (id, etq);
INSERT INTO #k VALUES ('tREC', N'@tREC'), ('tADM', N'@tADM'), ('tCAJ', N'@tCAJ'), ('tDOC', N'@tDOC'), ('tNO', N'@tNO'), ('rec', CAST(@rec AS nvarchar(12)));
-- Tres consultorios activos y uno inactivo propios de la corrida xd
DECLARE @r1 int, @r2 int, @r3 int, @rOff int;
INSERT INTO dbo.consultorio (codigo, nombre, piso, activo) VALUES ('H' + CAST(@run AS varchar(6)) + 'a', N'Prueba horarios A', 1, 1);
SET @r1 = SCOPE_IDENTITY();
INSERT INTO dbo.consultorio (codigo, nombre, piso, activo) VALUES ('H' + CAST(@run AS varchar(6)) + 'b', N'Prueba horarios B', 1, 1);
SET @r2 = SCOPE_IDENTITY();
INSERT INTO dbo.consultorio (codigo, nombre, piso, activo) VALUES ('H' + CAST(@run AS varchar(6)) + 'c', N'Prueba horarios C', 1, 1);
SET @r3 = SCOPE_IDENTITY();
INSERT INTO dbo.consultorio (codigo, nombre, piso, activo) VALUES ('H' + CAST(@run AS varchar(6)) + 'z', N'Prueba horarios inactivo', 1, 0);
SET @rOff = SCOPE_IDENTITY();
INSERT INTO #k VALUES ('r1', CAST(@r1 AS nvarchar(12))), ('r2', CAST(@r2 AS nvarchar(12))), ('r3', CAST(@r3 AS nvarchar(12))), ('rOff', CAST(@rOff AS nvarchar(12)));
-- Cuatro medicos de Cardiologia sin cuenta: d1, d2 y d4 activos, d3 inactivo xd
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR'), @e int;
WHILE @i < 4
BEGIN
    INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion, id_cuenta_registro)
    VALUES (NULL, 'H' + CAST(@run AS varchar(6)) + '0' + CAST(@i AS varchar(1)), N'Horario' + CAST(@i AS nvarchar(1)), N'Prueba', N'HRXA' + CAST(@run AS nvarchar(6)) + N'HABCDEA' + CAST(@i AS nvarchar(1)), '2020-01-01', @rec);
    SET @e = SCOPE_IDENTITY();
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo, fecha_creacion)
    VALUES (@e, 'HC' + CAST(@run AS varchar(6)) + CAST(@i AS varchar(1)), @esp, @esp, 0, CASE WHEN @i = 2 THEN 0 ELSE 1 END, SYSUTCDATETIME());
    INSERT INTO #k VALUES ('d' + CAST(@i + 1 AS varchar(1)), CAST(@e AS nvarchar(12)));
    SET @i += 1;
END;
INSERT INTO #k VALUES ('esp', CAST(@esp AS nvarchar(12)));
-- Tres pacientes adultos con cuenta para las citas (un paciente no tiene dos citas pendientes con el mismo medico) xd
DECLARE @p int, @ac int;
SET @i = 0;
WHILE @i < 3
BEGIN
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), N'hor' + CAST(@i AS nvarchar(1)) + N'.' + CAST(@run AS nvarchar(10)) + N'@prueba.local', (SELECT valor FROM #k WHERE nombre = 'hp'));
    SET @ac = SCOPE_IDENTITY();
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp, id_cuenta_registro)
    VALUES (@ac, N'Horarios', N'Paciente' + CAST(@i AS nvarchar(1)), '1990-01-01', N'HPXA' + CAST(@run AS nvarchar(6)) + N'HABCDEA' + CAST(@i AS nvarchar(1)), @rec);
    SET @p = SCOPE_IDENTITY();
    INSERT INTO #k VALUES ('pac' + CAST(@i + 1 AS varchar(1)), CAST(@p AS nvarchar(12))), ('acc' + CAST(@i + 1 AS varchar(1)), CAST(@ac AS nvarchar(12)));
    SET @i += 1;
END;
-- Fechas locales: f1 es el primer lunes a 10 o mas dias; f2 dos semanas despues; c1d y c2d los lunes de las citas; a1 y a2 los lunes de las ausencias xd
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date), @f1 date;
SET @f1 = DATEADD(day, 10, @hoy);
WHILE dbo.fn_dia_semana_iso(@f1) <> 1 SET @f1 = DATEADD(day, 1, @f1);
INSERT INTO #k VALUES ('f1', CONVERT(nvarchar(10), @f1, 23)), ('f2', CONVERT(nvarchar(10), DATEADD(day, 14, @f1), 23)), ('c1d', CONVERT(nvarchar(10), DATEADD(day, 7, @f1), 23)),
    ('c2d', CONVERT(nvarchar(10), DATEADD(day, 21, @f1), 23)), ('a1', CONVERT(nvarchar(10), DATEADD(day, 28, @f1), 23)), ('a2', CONVERT(nvarchar(10), DATEADD(day, 35, @f1), 23)),
    ('fp', CONVERT(nvarchar(10), DATEADD(day, -3, @hoy), 23)), ('ayer', CONVERT(nvarchar(10), DATEADD(day, -1, @hoy), 23)), ('hoy', CONVERT(nvarchar(10), @hoy, 23)),
    ('lejos', CONVERT(nvarchar(10), DATEADD(day, 400, @f1), 23)), ('lejos365', CONVERT(nvarchar(10), DATEADD(day, 28 + 365, @f1), 23)), ('lejos366', CONVERT(nvarchar(10), DATEADD(day, 28 + 366, @f1), 23)),
    ('a1p', CONVERT(nvarchar(10), DATEADD(day, 29, @f1), 23)), ('a1q', CONVERT(nvarchar(10), DATEADD(day, 31, @f1), 23));
-- Los horarios de los casos como JSON con los ids reales xd
DECLARE @mon1 nvarchar(200) = CONCAT(N'{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":', @r1, N'}'),
        @mon2 nvarchar(200) = CONCAT(N'{"diaSemana":1,"horaInicio":"11:30","horaFin":"14:00","idConsultorio":', @r1, N'}'),
        @mon3 nvarchar(200) = CONCAT(N'{"diaSemana":1,"horaInicio":"14:00","horaFin":"18:00","idConsultorio":', @r1, N'}'),
        @wed1 nvarchar(200) = CONCAT(N'{"diaSemana":3,"horaInicio":"14:00","horaFin":"20:00","idConsultorio":', @r2, N'}'),
        @wed2 nvarchar(200) = CONCAT(N'{"diaSemana":3,"horaInicio":"15:00","horaFin":"20:00","idConsultorio":', @r2, N'}');
INSERT INTO #k VALUES
    ('jA', CONCAT(N'[', @mon1, N',', @mon2, N',', @mon3, N',', @wed1, N']')),
    ('jB', CONCAT(N'[{"diaSemana":1,"horaInicio":"09:00","horaFin":"13:00","idConsultorio":', @r1, N'},', @wed1, N']')),
    ('jC', CONCAT(N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":', @r2, N'},{"diaSemana":1,"horaInicio":"11:30","horaFin":"14:00","idConsultorio":', @r2, N'},', @mon3, N',', @wed1, N']')),
    ('jD', CONCAT(N'[', @mon1, N',', @mon2, N',', @wed2, N']')),
    ('jE', CONCAT(N'[', @mon1, N']')),
    ('jF', CONCAT(N'[', @mon3, N',{"diaSemana":2,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":', @r1, N'}]'));
GO

-- ============================================================ xd
-- Horario por bloques: rechazos que no escriben nada (SPEC-011 conducta 7, CA-06, CA-11) xd
-- ============================================================ xd
EXEC #h N'CA-06: un administrador no cambia horarios', 'ACCOUNT_ACTION_NOT_ALLOWED', N'[[d1]]', N'[[f1]]', N'[[jA]]', 'tADM';
EXEC #h N'CA-06: un cajero no cambia horarios', 'ACCOUNT_ACTION_NOT_ALLOWED', N'[[d1]]', N'[[f1]]', N'[[jA]]', 'tCAJ';
EXEC #h N'CA-06: un medico no cambia su propio horario', 'ACCOUNT_ACTION_NOT_ALLOWED', N'[[d1]]', N'[[f1]]', N'[[jA]]', 'tDOC';
EXEC #h N'CA-06: sin sesion valida', 'SESSION_INVALID', N'[[d1]]', N'[[f1]]', N'[[jA]]', 'tNO';
EXEC #h N'JSON nulo', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', NULL;
EXEC #h N'JSON que no es una lista', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'{"diaSemana":1}';
EXEC #h N'JSON malformado', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,';
EXEC #h N'lista vacia', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'[]';
EXEC #h N'un elemento que no es objeto', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'[1]';
EXEC #h N'falta idConsultorio', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00"}]';
EXEC #h N'dia 8', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":8,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":1}]';
EXEC #h N'hora fuera de la rejilla de 30 minutos', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:15","horaFin":"11:00","idConsultorio":1}]';
EXEC #h N'hora con formato invalido', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"7:00","horaFin":"11:00","idConsultorio":1}]';
EXEC #h N'hora de inicio igual a la de fin', 'VALIDATION_ERROR', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"11:00","horaFin":"11:00","idConsultorio":1}]';
EXEC #h N'fecha anterior al ano 2000', 'VALIDATION_ERROR', N'[[d1]]', N'1999-01-01', N'[[jA]]';
EXEC #h N'medico inactivo', 'DOCTOR_OR_SPECIALTY_INACTIVE', N'[[d3]]', N'[[f1]]', N'[[jA]]';
EXEC #h N'medico inexistente', 'DOCTOR_OR_SPECIALTY_INACTIVE', N'0', N'[[f1]]', N'[[jA]]';
EXEC #h N'fecha pasada', 'SCHEDULE_RULE', N'[[d1]]', N'[[fp]]', N'[[jA]]';
EXEC #h N'consultorio inactivo', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[rOff]]}]';
EXEC #h N'consultorio inexistente', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":32000}]';
EXEC #h N'D-97: un bloque nocturno no cabe en un turno de consultas', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"21:00","horaFin":"23:30","idConsultorio":[[r1]]}]';
EXEC #h N'un bloque no puede cruzar el limite de dos turnos', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"12:00","horaFin":"16:00","idConsultorio":[[r1]]}]';
EXEC #h N'un bloque de menos de 120 minutos no aloja una consulta', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"08:30","idConsultorio":[[r1]]}]';
EXEC #h N'P-03: dos bloques del mismo turno que se traslapan', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[r1]]},{"diaSemana":1,"horaInicio":"10:00","horaFin":"13:00","idConsultorio":[[r1]]}]';
EXEC #h N'P-03: dos bloques del mismo turno que se tocan (sin descanso) son uno solo', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[r1]]},{"diaSemana":1,"horaInicio":"11:00","horaFin":"14:00","idConsultorio":[[r1]]}]';
EXEC #h N'el mismo bloque dos veces', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[r1]]},{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[r1]]}]';
EXEC #h N'D-73/RN-13 (PROVISIONAL): un medico no usa dos consultorios el mismo dia y turno', 'SCHEDULE_RULE', N'[[d1]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[r1]]},{"diaSemana":1,"horaInicio":"11:30","horaFin":"14:00","idConsultorio":[[r2]]}]';
EXEC #h N'la fecha de vigencia no pasa de un ano (PROVISIONAL, sin ID)', 'SCHEDULE_RULE', N'[[d1]]', N'[[lejos]]', N'[[jA]]';
EXEC #q N'los rechazos no dejaron bloques ni eventos de horario del medico 1', N'NOT EXISTS (SELECT 1 FROM dbo.bloque_horario WHERE id_doctor = [[d1]]) AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_empleado = [[d1]] AND tipo_evento = ''schedule_changed'')';
GO

-- ============================================================ xd
-- Horario por bloques y descansos: el primer horario (CA-10, CA-12; P-03 PROVISIONAL) xd
-- ============================================================ xd
EXEC #h N'CA-10: el medico 1 recibe su primer horario desde f1 con el envoltorio de recepcion', NULL, N'[[d1]]', N'[[f1]]', N'[[jA]]';
EXEC #q N'se abrieron 4 bloques vigentes desde f1, sin fecha de fin y con la recepcionista como autora', N'(SELECT COUNT(*) FROM dbo.bloque_horario WHERE id_doctor = [[d1]] AND fecha_vigencia_inicio = ''[[f1]]'' AND fecha_vigencia_fin IS NULL AND id_cuenta_creacion = [[rec]]) = 4';
EXEC #q N'D-97: ningun bloque iguala un turno completo y cada uno lleva el turno al que pertenece', N'(SELECT COUNT(*) FROM dbo.bloque_horario AS b JOIN dbo.turno AS t ON t.id_turno = b.id_turno WHERE b.id_doctor = [[d1]] AND b.hora_inicio >= t.hora_inicio AND b.hora_fin <= t.hora_fin) = 4 AND EXISTS (SELECT 1 FROM dbo.bloque_horario WHERE id_doctor = [[d1]] AND hora_inicio = ''11:30'' AND hora_fin = ''14:00'')';
EXEC #q N'RN-17: un evento schedule_changed por bloque abierto, con la recepcionista, su IP y el motivo', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_empleado = [[d1]] AND tipo_evento = ''schedule_changed'' AND valor_nuevo IS NOT NULL AND valor_anterior IS NULL AND tipo_actor = ''receptionist'' AND id_cuenta_actor = [[rec]] AND ip_cliente = ''10.0.0.7'' AND motivo = N''prueba'') = 4';
EXEC #q N'P-03: el lunes del descanso hay 12 horarios y ninguno inicia entre 09:30 y 11:00', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(''[[c1d]]'' AS datetime2(3))), dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(''[[c1d]]'' AS datetime2(3)))), SYSUTCDATETIME())) = 12
    AND NOT EXISTS (SELECT 1 FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(''[[c1d]]'' AS datetime2(3))), dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(''[[c1d]]'' AS datetime2(3)))), SYSUTCDATETIME()) AS h
                    WHERE CAST(dbo.fn_hora_local(h.fecha_inicio) AS time(0)) IN (''09:30'', ''10:00'', ''10:30'', ''11:00''))';
EXEC #q N'el horario nuevo solo rige desde f1: el lunes anterior no ofrece nada', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(DATEADD(day, -7, ''[[f1]]'') AS datetime2(3))), dbo.fn_utc_desde_local(CAST(''[[f1]]'' AS datetime2(3))), SYSUTCDATETIME())) = 0';
EXEC #h N'CA-12: repetir el mismo horario no tiene nada que cambiar', 'SCHEDULE_UNCHANGED', N'[[d1]]', N'[[f1]]', N'[[jA]]';
EXEC #h N'D-73: el medico 2 no puede tomar el consultorio y las horas del lunes del medico 1', 'SCHEDULE_ROOM_CONFLICT', N'[[d2]]', N'[[f1]]', N'[[jE]]';
GO

-- ============================================================ xd
-- Citas ya agendadas y cambios de horario (RN-04, CA-11) xd
-- ============================================================ xd
CREATE TABLE #r5 (folio varchar(20) NULL, status nvarchar(60) NULL, paymentReference varchar(30) NULL, paymentDeadline datetime2(3) NULL, price decimal(12,2) NULL);
GO
-- Dos citas del medico 1 a las 08:00 locales de dos lunes: la del lunes f1+7 y la del lunes f2+7 xd
DECLARE @d1 int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'd1'), @esp smallint = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'esp'),
        @p1 int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'pac1'), @p2 int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'pac2'),
        @a1 int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'acc1'), @a2 int = (SELECT CAST(valor AS int) FROM #k WHERE nombre = 'acc2'),
        @i1 datetime2(3) = (SELECT dbo.fn_utc_desde_local(DATEADD(hour, 8, CAST(CAST(valor AS date) AS datetime2(3)))) FROM #k WHERE nombre = 'c1d'),
        @i2 datetime2(3) = (SELECT dbo.fn_utc_desde_local(DATEADD(hour, 8, CAST(CAST(valor AS date) AS datetime2(3)))) FROM #k WHERE nombre = 'c2d');
INSERT INTO #r5 EXEC dbo.usp_agendar_cita_con_referencia @p1, @d1, @esp, @i1, NULL, @a1;
INSERT INTO #r5 EXEC dbo.usp_agendar_cita_con_referencia @p2, @d1, @esp, @i2, NULL, @a2;
EXEC #q N'las dos citas se agendaron sobre el horario nuevo', N'(SELECT COUNT(*) FROM #r5 WHERE folio IS NOT NULL) = 2';
GO
EXEC #h N'RN-04: mover el bloque de la cita a otro horario la dejaria fuera y se rechaza con su folio', 'SCHEDULE_STRANDS_APPOINTMENTS', N'[[d1]]', N'[[f2]]', N'[[jB]]';
EXEC #q N'el rechazo nombra el folio de la cita del lunes f2+7', N'EXISTS (SELECT 1 FROM #ult AS u JOIN dbo.cita AS c ON u.mensaje LIKE N''%'' + c.folio + N''%'' WHERE c.id_doctor = [[d1]] AND CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) = ''[[c2d]]'')';
EXEC #h N'RN-04: cambiar de consultorio un dia con citas futuras tambien deja la cita fuera', 'SCHEDULE_STRANDS_APPOINTMENTS', N'[[d1]]', N'[[f2]]', N'[[jC]]';
EXEC #h N'RN-04: un cambio que rige desde el lunes de la primera cita y la deja fuera tambien se rechaza', 'SCHEDULE_STRANDS_APPOINTMENTS', N'[[d1]]', N'[[c1d]]', N'[[jB]]';
EXEC #h N'CA-11: un cambio que conserva dos bloques, quita uno (sin turno) y mueve otro se acepta', NULL, N'[[d1]]', N'[[f2]]', N'[[jD]]';
EXEC #q N'se cerraron 2 bloques el dia antes de f2 y se abrio 1 desde f2; nada se borro', N'(SELECT COUNT(*) FROM dbo.bloque_horario WHERE id_doctor = [[d1]]) = 5 AND (SELECT COUNT(*) FROM dbo.bloque_horario WHERE id_doctor = [[d1]] AND fecha_vigencia_fin = DATEADD(day, -1, ''[[f2]]'')) = 2 AND (SELECT COUNT(*) FROM dbo.bloque_horario WHERE id_doctor = [[d1]] AND fecha_vigencia_inicio = ''[[f2]]'' AND fecha_vigencia_fin IS NULL) = 1';
EXEC #q N'RN-17: 4 eventos de la primera vez, mas 2 de bloque cerrado (valor_anterior) y 1 de bloque abierto', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_empleado = [[d1]] AND tipo_evento = ''schedule_changed'') = 7 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_empleado = [[d1]] AND tipo_evento = ''schedule_changed'' AND valor_anterior IS NOT NULL) = 2';
EXEC #q N'las dos citas siguen en su estado y su consultorio', N'(SELECT COUNT(*) FROM dbo.cita WHERE id_doctor = [[d1]] AND id_estado_cita IN (1, 2) AND id_consultorio = [[r1]]) = 2';
EXEC #h N'un cambio con fecha anterior a uno ya programado se rechaza', 'SCHEDULE_RULE', N'[[d1]]', N'[[c1d]]', N'[[jA]]';
EXEC #h N'un cambio con la misma fecha de uno ya programado se rechaza', 'SCHEDULE_RULE', N'[[d1]]', N'[[f2]]', N'[[jA]]';
-- Un cambio que solo cierra bloques tambien es un cambio programado: d4 tiene [A, B] desde f1, [A] desde a1 y no puede volver a [A, B] desde f2 xd
EXEC #h N'd4: primer horario con dos bloques en un consultorio', NULL, N'[[d4]]', N'[[f1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[r3]]},{"diaSemana":1,"horaInicio":"14:00","horaFin":"18:00","idConsultorio":[[r3]]}]';
EXEC #h N'd4: quitar el segundo bloque desde a1 (solo cierra)', NULL, N'[[d4]]', N'[[a1]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[r3]]}]';
EXEC #h N'un cambio desde f2 que volveria a abrir el bloque cerrado desde a1 se rechaza como cambio ya programado', 'SCHEDULE_RULE', N'[[d4]]', N'[[f2]]', N'[{"diaSemana":1,"horaInicio":"07:00","horaFin":"11:00","idConsultorio":[[r3]]},{"diaSemana":1,"horaInicio":"14:00","horaFin":"18:00","idConsultorio":[[r3]]}]';
EXEC #h N'D-73: otro medico puede tomar el consultorio de un bloque ya cerrado desde su cierre', NULL, N'[[d2]]', N'[[f2]]', N'[[jF]]';
EXEC #q N'el medico 2 quedo con 2 bloques abiertos y los eventos de su cuenta', N'(SELECT COUNT(*) FROM dbo.bloque_horario WHERE id_doctor = [[d2]] AND fecha_vigencia_fin IS NULL) = 2 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_empleado = [[d2]] AND tipo_evento = ''schedule_changed'') = 2';
GO

-- ============================================================ xd
-- Ausencias del medico (SPEC-011 conducta 8, CA-13) xd
-- ============================================================ xd
EXEC #a N'CA-06: un administrador no registra ausencias (lectura PROVISIONAL de P-02)', 'ACCOUNT_ACTION_NOT_ALLOWED', N'[[d1]]', N'[[a1]]', NULL, N'[[a1]]', NULL, NULL, 'tADM';
EXEC #a N'CA-06: sin sesion valida', 'SESSION_INVALID', N'[[d1]]', N'[[a1]]', NULL, N'[[a1]]', NULL, NULL, 'tNO';
EXEC #a N'horas a medias: solo la de inicio', 'VALIDATION_ERROR', N'[[d1]]', N'[[a1]]', N'08:00', N'[[a1]]', NULL;
EXEC #a N'hora fuera de la rejilla de 30 minutos', 'VALIDATION_ERROR', N'[[d1]]', N'[[a1]]', N'09:15', N'[[a1]]', N'10:00';
EXEC #a N'medico inactivo', 'DOCTOR_OR_SPECIALTY_INACTIVE', N'[[d3]]', N'[[a1]]', NULL, N'[[a1]]', NULL;
EXEC #a N'medico inexistente', 'DOCTOR_OR_SPECIALTY_INACTIVE', N'0', N'[[a1]]', NULL, N'[[a1]]', NULL;
DECLARE @largo nvarchar(400) = REPLICATE(N'x', 201);
EXEC #a N'el motivo de 201 caracteres no se recorta', 'VALIDATION_ERROR', N'[[d1]]', N'[[a1]]', NULL, N'[[a1]]', NULL, @largo;
EXEC #a N'CA-13: una ausencia que empieza ayer se rechaza', 'ABSENCE_RULE', N'[[d1]]', N'[[ayer]]', NULL, N'[[ayer]]', NULL;
EXEC #a N'CA-13: una ausencia que termina antes de empezar se rechaza', 'ABSENCE_RULE', N'[[d1]]', N'[[a1]]', NULL, N'[[f2]]', NULL;
EXEC #a N'CA-13: el mismo dia, la hora de fin no es posterior a la de inicio', 'ABSENCE_RULE', N'[[d1]]', N'[[a1]]', N'10:00', N'[[a1]]', N'09:00';
EXEC #a N'una ausencia de mas de 366 dias se rechaza (sin ID)', 'ABSENCE_RULE', N'[[d1]]', N'[[a1]]', NULL, N'[[lejos]]', NULL;
EXEC #a N'PROVISIONAL (sin ID): una ausencia sobre una cita en estado 1 o 2 se rechaza y no escribe nada', 'ABSENCE_OVERLAPS_APPOINTMENTS', N'[[d1]]', N'[[c2d]]', N'09:00', N'[[c2d]]', N'11:00';
EXEC #q N'el rechazo nombra el folio de la cita', N'EXISTS (SELECT 1 FROM #ult AS u JOIN dbo.cita AS c ON u.mensaje LIKE N''%'' + c.folio + N''%'' WHERE c.id_doctor = [[d1]] AND CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) = ''[[c2d]]'')';
EXEC #a N'una ausencia de dias completos sobre esa cita tambien se rechaza', 'ABSENCE_OVERLAPS_APPOINTMENTS', N'[[d1]]', N'[[c2d]]', NULL, N'[[c2d]]', NULL;
EXEC #q N'los rechazos no dejaron ausencias del medico 1', N'NOT EXISTS (SELECT 1 FROM dbo.indisponibilidad_doctor WHERE id_doctor = [[d1]])';
EXEC #a N'una ausencia no empieza a mas de un ano (PROVISIONAL, sin ID)', 'ABSENCE_RULE', N'[[d2]]', N'[[lejos]]', NULL, N'[[lejos]]', NULL;
EXEC #a N'el tope: 367 dias contados los dos extremos se rechaza', 'ABSENCE_RULE', N'[[d2]]', N'[[a1]]', NULL, N'[[lejos366]]', NULL;
EXEC #a N'el tope: 366 dias contados los dos extremos se acepta', NULL, N'[[d2]]', N'[[a1]]', NULL, N'[[lejos365]]', NULL;
-- Restricciones de la tabla (el procedimiento no es la unica via de defensa) xd
EXEC #cn N'CK: horas a medias en la tabla', 'CHECK_VIOLATION', N'INSERT INTO dbo.indisponibilidad_doctor (id_doctor, fecha_inicio, fecha_fin, hora_inicio, id_cuenta_creacion) VALUES ([[d1]], ''[[a1]]'', ''[[a1]]'', ''08:00'', [[rec]]);';
EXEC #cn N'CK: hora fuera de la rejilla en la tabla', 'CHECK_VIOLATION', N'INSERT INTO dbo.indisponibilidad_doctor (id_doctor, fecha_inicio, fecha_fin, hora_inicio, hora_fin, id_cuenta_creacion) VALUES ([[d1]], ''[[a1]]'', ''[[a1]]'', ''08:15'', ''10:00'', [[rec]]);';
EXEC #cn N'CK: intervalo vacio el mismo dia en la tabla', 'CHECK_VIOLATION', N'INSERT INTO dbo.indisponibilidad_doctor (id_doctor, fecha_inicio, fecha_fin, hora_inicio, hora_fin, id_cuenta_creacion) VALUES ([[d1]], ''[[a1]]'', ''[[a1]]'', ''10:00'', ''10:00'', [[rec]]);';
-- Antes de registrar la ausencia el lunes a1 ofrece 7 horarios (5 del bloque de 07:00 a 11:00 y 2 del de 11:30 a 14:00) xd
EXEC #q N'antes de la ausencia, el lunes a1 ofrece 7 horarios', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(''[[a1]]'' AS datetime2(3))), dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(''[[a1]]'' AS datetime2(3)))), SYSUTCDATETIME())) = 7';
EXEC #a N'CA-13: ausencia de dias completos, con motivo', NULL, N'[[d1]]', N'[[a1]]', NULL, N'[[a1]]', NULL, N'Congreso';
EXEC #q N'queda guardada sin horas, con la recepcionista como autora y el motivo', N'(SELECT COUNT(*) FROM dbo.indisponibilidad_doctor WHERE id_doctor = [[d1]] AND fecha_inicio = ''[[a1]]'' AND fecha_fin = ''[[a1]]'' AND hora_inicio IS NULL AND hora_fin IS NULL AND id_cuenta_creacion = [[rec]] AND motivo = N''Congreso'') = 1';
EXEC #q N'CA-13: el dia completo deja de ofrecerse', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(''[[a1]]'' AS datetime2(3))), dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(''[[a1]]'' AS datetime2(3)))), SYSUTCDATETIME())) = 0';
EXEC #q N'CA-13: el dia siguiente a la ausencia sigue ofreciendo (el ultimo dia se incluye, el siguiente no)', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(DATEADD(day, 7, ''[[a1]]'') AS datetime2(3))), dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(DATEADD(day, 7, ''[[a1]]'') AS datetime2(3)))), SYSUTCDATETIME())) = 7';
-- Una ausencia por horas el lunes de la cita 2, de 10:00 a 12:00, no toca la cita (08:00 a 10:00) xd
EXEC #a N'ausencia por horas (de 10:00 a 12:00) que no toca la cita', NULL, N'[[d1]]', N'[[c2d]]', N'10:00', N'[[c2d]]', N'12:00', N'Junta';
EXEC #q N'la ausencia por horas guarda las dos horas', N'(SELECT COUNT(*) FROM dbo.indisponibilidad_doctor WHERE id_doctor = [[d1]] AND fecha_inicio = ''[[c2d]]'' AND hora_inicio = ''10:00'' AND hora_fin = ''12:00'') = 1';
EXEC #q N'ese lunes solo queda el horario de las 12:00: la cita y la ausencia quitan los demas', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(''[[c2d]]'' AS datetime2(3))), dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(''[[c2d]]'' AS datetime2(3)))), SYSUTCDATETIME())) = 1
    AND EXISTS (SELECT 1 FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(''[[c2d]]'' AS datetime2(3))), dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(''[[c2d]]'' AS datetime2(3)))), SYSUTCDATETIME()) AS h WHERE CAST(dbo.fn_hora_local(h.fecha_inicio) AS time(0)) = ''12:00'')';
-- Bordes del intervalo: una ausencia que termina justo cuando empieza la cita (08:00) y otra que empieza justo cuando termina (10:00, arriba) no la tocan xd
EXEC #a N'borde: una ausencia que termina justo al inicio de la cita no la toca', NULL, N'[[d1]]', N'[[c2d]]', N'06:00', N'[[c2d]]', N'08:00', N'Borde izquierdo';
EXEC #a N'borde: una ausencia que se traslapa un solo bloque de 30 minutos con la cita se rechaza', 'ABSENCE_OVERLAPS_APPOINTMENTS', N'[[d1]]', N'[[c2d]]', N'06:00', N'[[c2d]]', N'08:30';
-- Una ausencia por horas de varios dias: del martes 12:00 al jueves 10:00 cubre todo el miercoles xd
EXEC #q N'antes de la ausencia de varios dias el miercoles ofrece 7 horarios', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(DATEADD(day, 2, ''[[a1]]'') AS datetime2(3))), dbo.fn_utc_desde_local(CAST(DATEADD(day, 3, ''[[a1]]'') AS datetime2(3))), SYSUTCDATETIME())) = 7';
EXEC #a N'ausencia por horas de varios dias (martes 12:00 a jueves 10:00)', NULL, N'[[d1]]', N'[[a1p]]', N'12:00', N'[[a1q]]', N'10:00', N'Varios dias';
EXEC #q N'el miercoles completo deja de ofrecerse y el de la semana siguiente no', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(DATEADD(day, 2, ''[[a1]]'') AS datetime2(3))), dbo.fn_utc_desde_local(CAST(DATEADD(day, 3, ''[[a1]]'') AS datetime2(3))), SYSUTCDATETIME())) = 0
    AND (SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(DATEADD(day, 9, ''[[a1]]'') AS datetime2(3))), dbo.fn_utc_desde_local(CAST(DATEADD(day, 10, ''[[a1]]'') AS datetime2(3))), SYSUTCDATETIME())) = 7';
-- Una ausencia de dias completos puede empezar hoy; la que empezo ayer se rechazo arriba xd
EXEC #a N'una ausencia de dias completos puede empezar hoy', NULL, N'[[d1]]', N'[[hoy]]', NULL, N'[[hoy]]', NULL, N'Hoy';
EXEC #q N'RN-17: cada ausencia escribio un evento schedule_changed con "Ausencia", la recepcionista y el motivo', N'EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_empleado = [[d1]] AND tipo_evento = ''schedule_changed'' AND valor_nuevo = N''Ausencia [[hoy]] a [[hoy]]'' AND motivo = N''Hoy'' AND tipo_actor = ''receptionist'' AND id_cuenta_actor = [[rec]])';
EXEC #c N'el envoltorio publico registra una ausencia de 06:00 a 07:00 con la referencia nula', 0, N'EXEC dbo.usp_agregar_ausencia_doctor @hash_token = [[tREC]], @id_doctor = [[d1]], @fecha_inicio = ''[[a2]]'', @hora_inicio = ''06:00'', @fecha_fin = ''[[a2]]'', @hora_fin = ''07:00'', @motivo = N''Cita personal'';';
EXEC #q N'el inicio es inclusivo y el fin exclusivo: una ausencia que termina a las 07:00 deja el horario de las 07:00', N'(SELECT COUNT(*) FROM dbo.fn_horarios_doctor([[d1]], dbo.fn_utc_desde_local(CAST(''[[a2]]'' AS datetime2(3))), dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(''[[a2]]'' AS datetime2(3)))), SYSUTCDATETIME())) = 7';
EXEC #q N'la agenda (fn_bloque_para_inicio) ya no encuentra bloque dentro de la ausencia de dias completos', N'NOT EXISTS (SELECT 1 FROM dbo.fn_bloque_para_inicio([[d1]], dbo.fn_utc_desde_local(DATEADD(hour, 8, CAST(CAST(''[[a1]]'' AS date) AS datetime2(3)))))) AND EXISTS (SELECT 1 FROM dbo.fn_bloque_para_inicio([[d1]], dbo.fn_utc_desde_local(DATEADD(hour, 8, CAST(CAST(''[[a2]]'' AS date) AS datetime2(3))))))';
EXEC #cn N'usp_agendar_cita rechaza un inicio que se traslapa con una ausencia por horas (11:30 con la ausencia de 10:00 a 12:00)', 'OUTSIDE_DOCTOR_SCHEDULE', N'DECLARE @i datetime2(3) = dbo.fn_utc_desde_local(DATEADD(minute, 690, CAST(CAST(''[[c2d]]'' AS date) AS datetime2(3)))); EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = [[pac3]], @id_doctor = [[d1]], @id_especialidad = [[esp]], @fecha_inicio_utc = @i, @fecha_referencia = NULL, @id_cuenta_agenda = [[acc3]];';
EXEC #c N'control: el inicio de las 12:00, justo al terminar la ausencia, si se agenda', 0, N'DECLARE @i datetime2(3) = dbo.fn_utc_desde_local(DATEADD(minute, 720, CAST(CAST(''[[c2d]]'' AS date) AS datetime2(3)))); EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = [[pac3]], @id_doctor = [[d1]], @id_especialidad = [[esp]], @fecha_inicio_utc = @i, @fecha_referencia = NULL, @id_cuenta_agenda = [[acc3]];';
GO

-- ============================================================ xd
-- Vistas y permisos (D-51) xd
-- ============================================================ xd
EXEC #q N'vw_horario_doctor da las horas como texto y marca el bloque futuro', N'(SELECT COUNT(*) FROM dbo.vw_horario_doctor WHERE doctorId = [[d1]]) = 5 AND EXISTS (SELECT 1 FROM dbo.vw_horario_doctor WHERE doctorId = [[d1]] AND startTime = ''07:00'' AND endTime = ''11:00'' AND roomId = [[r1]] AND isFuture = 1 AND validFrom = ''[[f1]]'' AND validTo IS NULL)
    AND (SELECT COUNT(*) FROM dbo.vw_horario_doctor WHERE doctorId = [[d1]] AND validTo = CONVERT(varchar(10), DATEADD(day, -1, ''[[f2]]''), 23)) = 2';
EXEC #q N'vw_consultorios_recepcion lista los activos y no el inactivo', N'EXISTS (SELECT 1 FROM dbo.vw_consultorios_recepcion WHERE roomId = [[r1]]) AND NOT EXISTS (SELECT 1 FROM dbo.vw_consultorios_recepcion WHERE roomId = [[rOff]])';
EXEC #q N'vw_ausencias_doctor lista las ausencias que no terminaron', N'(SELECT COUNT(*) FROM dbo.vw_ausencias_doctor WHERE doctorId = [[d1]]) = 6 AND EXISTS (SELECT 1 FROM dbo.vw_ausencias_doctor WHERE doctorId = [[d1]] AND startDate = ''[[c2d]]'' AND startTime = ''10:00'' AND endTime = ''12:00'' AND reason = N''Junta'')';
GO
DECLARE @u sysname = (SELECT TOP (1) m.name FROM sys.database_role_members AS rm JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id
                      WHERE rm.role_principal_id = DATABASE_PRINCIPAL_ID(N'rol_portal_paciente') ORDER BY m.name);
DECLARE @ok bit = CASE WHEN @u IS NULL THEN 0 ELSE 1 END, @ok2 bit = 0;
EXEC #verificar N'Existe un usuario miembro de rol_portal_paciente', @ok, N'sin usuario de la aplicacion';
IF @u IS NOT NULL
BEGIN
    EXECUTE AS USER = @u;
    SET @ok = CASE WHEN HAS_PERMS_BY_NAME('dbo.usp_cambiar_horario_doctor', 'OBJECT', 'EXECUTE') = 1
                    AND HAS_PERMS_BY_NAME('dbo.usp_agregar_ausencia_doctor', 'OBJECT', 'EXECUTE') = 1
                    AND HAS_PERMS_BY_NAME('dbo.vw_horario_doctor', 'OBJECT', 'SELECT') = 1
                    AND HAS_PERMS_BY_NAME('dbo.vw_consultorios_recepcion', 'OBJECT', 'SELECT') = 1
                    AND HAS_PERMS_BY_NAME('dbo.vw_ausencias_doctor', 'OBJECT', 'SELECT') = 1 THEN 1 ELSE 0 END;
    SET @ok2 = CASE WHEN HAS_PERMS_BY_NAME('dbo.usp_cambiar_horario_doctor_con_referencia', 'OBJECT', 'EXECUTE') = 0
                    AND HAS_PERMS_BY_NAME('dbo.usp_agregar_ausencia_doctor_con_referencia', 'OBJECT', 'EXECUTE') = 0
                    AND HAS_PERMS_BY_NAME('dbo.fn_citas_cubiertas_doctor', 'OBJECT', 'SELECT') = 0
                    AND HAS_PERMS_BY_NAME('dbo.fn_citas_en_intervalo_doctor', 'OBJECT', 'SELECT') = 0
                    AND HAS_PERMS_BY_NAME('dbo.bloque_horario', 'OBJECT', 'SELECT') = 0
                    AND HAS_PERMS_BY_NAME('dbo.bloque_horario', 'OBJECT', 'INSERT') = 0
                    AND HAS_PERMS_BY_NAME('dbo.indisponibilidad_doctor', 'OBJECT', 'SELECT') = 0
                    AND HAS_PERMS_BY_NAME('dbo.indisponibilidad_doctor', 'OBJECT', 'INSERT') = 0 THEN 1 ELSE 0 END;
    REVERT;
    EXEC #verificar N'D-51: la aplicacion ejecuta los dos envoltorios y lee las tres vistas', @ok, N'falta un permiso';
    EXEC #verificar N'D-51: la aplicacion no ejecuta los internos ni toca las tablas de horarios y ausencias', @ok2, N'sobra un permiso';
END;
GO

-- ============================================================ xd
-- Resumen xd
-- ============================================================ xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total - @fallas, N' casos OK, ', @fallas, N' FALLA');
IF @fallas > 0 THROW 50000, N'Hay casos que fallaron.', 1;
GO
