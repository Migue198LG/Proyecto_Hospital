/*
  prueba_agendar_cita.sql xd
  Prueba autocontenida de la agenda de citas (005_procedimientos.sql) con fechas de referencia fijas xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <copia de prueba> -i prueba_agendar_cita.sql (termina con error si algun caso falla) xd
*/
-- Guardia: solo en una copia de prueba; nunca en la base que se presenta ni en las del sistema. Sin -d la conexion cae en master y se rechaza. xd
-- NOEXEC detiene el resto del script tambien en SSMS o en sqlcmd sin -b. xd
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

-- Tablas temporales de la corrida: resultados y ultima reserva xd
CREATE TABLE #res (caso nvarchar(200) NOT NULL, ok bit NOT NULL);
CREATE TABLE #ult (folio varchar(20) NULL, status nvarchar(60) NULL, paymentReference varchar(30) NULL, paymentDeadline datetime2(3) NULL, price decimal(12,2) NULL);
CREATE TABLE #ultmsg (n int NOT NULL, msg nvarchar(2048) NULL);
CREATE TABLE #esp (id smallint, code char(3), name nvarchar(80), price decimal(12,2));
CREATE TABLE #doc (id int, name nvarchar(200), shift nvarchar(40), days nvarchar(200));
CREATE TABLE #hor (startAt datetime2(3), endAt datetime2(3));
CREATE TABLE #ordpac (n int IDENTITY(1,1) NOT NULL, x bit NULL);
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

-- Intenta una reserva con referencia fija y compara el numero de error con el esperado (0 = exito) xd
CREATE PROCEDURE #reservar
    @caso nvarchar(200), @pac int, @doc int, @esp smallint, @ini datetime2(3), @ref datetime2(3), @cuenta int, @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #ult;
    DELETE FROM #ultmsg;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #ult (folio, status, paymentReference, paymentDeadline, price)
            EXEC dbo.usp_agendar_cita_con_referencia @pac, @doc, @esp, @ini, @ref, @cuenta;
        ELSE
            EXEC dbo.usp_agendar_cita_con_referencia @pac, @doc, @esp, @ini, @ref, @cuenta;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    -- El ROLLBACK del procedimiento dentro de INSERT-EXEC da 3915 y oculta el error real: se repite con EXEC simple xd
    IF @n = 3915
    BEGIN
        BEGIN TRY
            EXEC dbo.usp_agendar_cita_con_referencia @pac, @doc, @esp, @ini, @ref, @cuenta;
        END TRY
        BEGIN CATCH
            SET @n = ERROR_NUMBER();
            SET @msg = ERROR_MESSAGE();
        END CATCH;
    END;
    INSERT INTO #ultmsg (n, msg) VALUES (@n, @msg);
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Paciente de prueba; con cuenta propia opcional xd
CREATE PROCEDURE #mk_pac @clave varchar(12), @run int, @nac date, @cuenta bit, @activo bit, @id int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cta int = NULL, @sfx varchar(30) = @clave + CAST(@run AS varchar(6)), @ord int;
    -- Ordinal por llamada: la CURP se arma con la corrida y el ordinal, sin hash que pueda chocar xd
    INSERT INTO #ordpac (x) VALUES (NULL);
    SET @ord = SCOPE_IDENTITY();
    IF @cuenta = 1
    BEGIN
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, @sfx + '@prueba.local', 'x');
        SET @cta = SCOPE_IDENTITY();
    END;
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp, activo)
    VALUES (@cta, N'Prueba', N'Paciente' + @sfx, @nac,
            CASE WHEN @cuenta = 1 THEN 'PRUR' + CAST(@run AS char(4)) + RIGHT('0' + CAST(@ord AS varchar(2)), 2) + 'HABCDEA0' END,
            @activo);
    SET @id = SCOPE_IDENTITY();
END;
GO

-- Tutor con cuenta y vinculo activo con el paciente xd
CREATE PROCEDURE #mk_tutor @clave varchar(12), @run int, @id_pac int, @id_rec int, @cta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sfx varchar(30) = @clave + CAST(@run AS varchar(6)), @id_tutor int;
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, @sfx + '@prueba.local', 'x');
    SET @cta = SCOPE_IDENTITY();
    INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento)
    VALUES (@cta, N'Prueba', N'Tutor' + @sfx, '1980-01-01');
    SET @id_tutor = SCOPE_IDENTITY();
    INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula)
    VALUES (@id_pac, @id_tutor, N'Madre', @id_rec);
END;
GO

-- Doctor de prueba con consultorio propio (o compartido) y bloques de turno completo los siete dias xd
CREATE PROCEDURE #mk_doc
    @run int, @n int, @cod char(3), @menores bit, @act_doc bit, @act_emp bit, @act_room bit,
    @id_rec int, @comparte smallint, @id int OUTPUT, @id_cons smallint OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn char(2) = RIGHT('0' + CAST(@n AS varchar(2)), 2);
    DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = @cod);
    IF @comparte IS NULL
    BEGIN
        INSERT INTO dbo.consultorio (codigo, nombre, activo)
        VALUES ('T' + CAST(@run AS varchar(4)) + @nn, N'Consultorio de prueba ' + @nn, @act_room);
        SET @id_cons = SCOPE_IDENTITY();
    END
    ELSE SET @id_cons = @comparte;
    INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion, activo)
    VALUES ('PRB-' + CAST(@run AS varchar(4)) + '-' + @nn, N'Prueba', N'Doctor' + @nn + CAST(@run AS varchar(4)),
            'PRUE' + CAST(@run AS char(4)) + @nn + 'HABCDEA0', '2020-01-01', @act_emp);
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo)
    VALUES (@id, 'PRB' + CAST(@run AS varchar(4)) + @nn, @esp, @esp, @menores, @act_doc);
    INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, id_cuenta_creacion)
    SELECT @id, t.id_turno, d.n, t.hora_inicio, t.hora_fin, @id_cons, '2026-01-01', @id_rec
    FROM (VALUES (1), (2), (3), (4), (5), (6), (7)) AS d(n)
    CROSS JOIN dbo.turno AS t
    WHERE t.codigo IN ('morning', 'afternoon');
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRB-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

-- Instantes fijos; la referencia es lunes 2027-03-01 10:00 hora local (16:00 UTC) xd
DECLARE @r datetime2(3) = '2027-03-01T16:00:00';
DECLARE @s0 datetime2(3) = '2027-03-03T16:00:00';   -- miercoles 10:00 local, exactamente 48 h despues xd
DECLARE @jue datetime2(3) = '2027-03-04T16:00:00';  -- jueves 10:00 local xd
DECLARE @s1 datetime2(3) = '2027-03-05T16:00:00';   -- viernes 10:00 local xd

DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @e_car smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR');
DECLARE @e_ped smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'PED');
DECLARE @precio_mge decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @e_mge);

-- Recepcionista y pacientes xd
DECLARE @rec int;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), 'rec' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @rec = SCOPE_IDENTITY();

DECLARE @pa1 int, @pa2 int, @pa3 int, @pa4 int, @pa5 int, @pa6 int, @pa7 int, @pa8 int;
DECLARE @pno int, @pm1 int, @pm2 int, @pt18 int, @pf int, @pinact int, @pdl1 int, @pdl2 int, @pvw1 int, @pvw2 int;
DECLARE @pinact2 int, @pinacta int, @pr1 int;
DECLARE @pl_adulto int, @pl_menor int, @pl_18 int;
DECLARE @tm1 int, @tm2 int, @t18 int, @tf int, @dummy int, @pmi int, @tmi int;
EXEC #mk_pac 'pa1', @run, '1990-05-15', 1, 1, @pa1 OUTPUT;
EXEC #mk_pac 'pa2', @run, '1988-02-10', 1, 1, @pa2 OUTPUT;
EXEC #mk_pac 'pa3', @run, '1985-07-01', 1, 1, @pa3 OUTPUT;
EXEC #mk_pac 'pa4', @run, '1984-08-21', 1, 1, @pa4 OUTPUT;
EXEC #mk_pac 'pa5', @run, '1983-09-09', 1, 1, @pa5 OUTPUT;
EXEC #mk_pac 'pa6', @run, '1982-10-10', 1, 1, @pa6 OUTPUT;
EXEC #mk_pac 'pa7', @run, '1981-11-11', 1, 1, @pa7 OUTPUT;
EXEC #mk_pac 'pa8', @run, '1980-12-12', 1, 1, @pa8 OUTPUT;
EXEC #mk_pac 'pno', @run, '1979-01-01', 0, 1, @pno OUTPUT;
EXEC #mk_pac 'pm1', @run, '2015-06-10', 0, 1, @pm1 OUTPUT;
EXEC #mk_pac 'pm2', @run, '2016-04-04', 0, 1, @pm2 OUTPUT;
EXEC #mk_pac 'pt18', @run, '2009-03-20', 0, 1, @pt18 OUTPUT;
EXEC #mk_pac 'pf', @run, '2000-01-01', 0, 1, @pf OUTPUT;
EXEC #mk_pac 'pinact', @run, '1990-03-03', 1, 0, @pinact OUTPUT;
EXEC #mk_pac 'pinact2', @run, '1990-04-04', 1, 0, @pinact2 OUTPUT;
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE id_cuenta_usuario = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @pinact2);
EXEC #mk_pac 'pinacta', @run, '1990-05-05', 1, 1, @pinacta OUTPUT;
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE id_cuenta_usuario = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @pinacta);
EXEC #mk_pac 'pmi', @run, '2016-01-01', 0, 0, @pmi OUTPUT;
EXEC #mk_tutor 'tmi', @run, @pmi, @rec, @tmi OUTPUT;
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE id_cuenta_usuario = @tmi;
EXEC #mk_pac 'pr1', @run, '1974-06-06', 1, 1, @pr1 OUTPUT;
EXEC #mk_pac 'pdl1', @run, '1978-02-02', 1, 1, @pdl1 OUTPUT;
EXEC #mk_pac 'pdl2', @run, '1977-03-03', 1, 1, @pdl2 OUTPUT;
EXEC #mk_pac 'pvw1', @run, '1976-04-04', 1, 1, @pvw1 OUTPUT;
EXEC #mk_pac 'pvw2', @run, '1975-05-05', 1, 1, @pvw2 OUTPUT;
EXEC #mk_tutor 'tm1', @run, @pm1, @rec, @tm1 OUTPUT;
EXEC #mk_tutor 'tm2', @run, @pm2, @rec, @tm2 OUTPUT;
EXEC #mk_tutor 't18', @run, @pt18, @rec, @t18 OUTPUT;
EXEC #mk_tutor 'tf', @run, @pf, @rec, @tf OUTPUT;

-- Pacientes de los listados, con fechas relativas a hoy porque los listados usan el reloj real xd
DECLARE @hoy date = CAST(SYSUTCDATETIME() AS date);
DECLARE @nac_adulto date = DATEADD(year, -30, @hoy);
DECLARE @nac_menor date = DATEADD(year, -10, @hoy);
DECLARE @nac_18 date = DATEADD(day, 30, DATEADD(year, -18, @hoy));
EXEC #mk_pac 'pladulto', @run, @nac_adulto, 0, 1, @pl_adulto OUTPUT;
EXEC #mk_pac 'plmenor', @run, @nac_menor, 0, 1, @pl_menor OUTPUT;
EXEC #mk_pac 'pl18', @run, @nac_18, 0, 1, @pl_18 OUTPUT;

-- Doctores y consultorios xd
DECLARE @d_mge int, @r_mge smallint, @d_mge2 int, @r_mge2 smallint, @d_mge3 int, @d_mge4 int, @r_mge4 smallint;
DECLARE @d_car int, @r_car smallint, @d_car0 int, @r_car0 smallint, @d_ped int, @r_ped smallint;
DECLARE @d_roominact int, @r_roominact smallint, @d_unav int, @r_unav smallint, @d_docinact int, @r_docinact smallint;
DECLARE @d_empinact int, @r_empinact smallint, @d_dl int, @r_dl smallint, @d_vw1 int, @r_vw1 smallint, @d_vw2 int, @r_vw2 smallint;
DECLARE @d_hor int, @r_hor smallint, @rc3 smallint, @d_hs int, @r_hs smallint;
EXEC #mk_doc @run, 1,  'MGE', 0, 1, 1, 1, @rec, NULL, @d_mge OUTPUT, @r_mge OUTPUT;
EXEC #mk_doc @run, 2,  'MGE', 0, 1, 1, 1, @rec, NULL, @d_mge2 OUTPUT, @r_mge2 OUTPUT;
EXEC #mk_doc @run, 3,  'MGE', 0, 1, 1, 1, @rec, @r_mge, @d_mge3 OUTPUT, @rc3 OUTPUT;   -- comparte consultorio con el primero xd
EXEC #mk_doc @run, 4,  'MGE', 0, 1, 1, 1, @rec, NULL, @d_mge4 OUTPUT, @r_mge4 OUTPUT;
EXEC #mk_doc @run, 5,  'CAR', 1, 1, 1, 1, @rec, NULL, @d_car OUTPUT, @r_car OUTPUT;
EXEC #mk_doc @run, 6,  'CAR', 0, 1, 1, 1, @rec, NULL, @d_car0 OUTPUT, @r_car0 OUTPUT;
EXEC #mk_doc @run, 7,  'PED', 0, 1, 1, 1, @rec, NULL, @d_ped OUTPUT, @r_ped OUTPUT;
EXEC #mk_doc @run, 8,  'MGE', 0, 1, 1, 0, @rec, NULL, @d_roominact OUTPUT, @r_roominact OUTPUT;
EXEC #mk_doc @run, 9,  'MGE', 0, 1, 1, 1, @rec, NULL, @d_unav OUTPUT, @r_unav OUTPUT;
EXEC #mk_doc @run, 10, 'MGE', 0, 0, 1, 1, @rec, NULL, @d_docinact OUTPUT, @r_docinact OUTPUT;
EXEC #mk_doc @run, 11, 'MGE', 0, 1, 0, 1, @rec, NULL, @d_empinact OUTPUT, @r_empinact OUTPUT;
EXEC #mk_doc @run, 12, 'MGE', 0, 1, 1, 1, @rec, NULL, @d_dl OUTPUT, @r_dl OUTPUT;
EXEC #mk_doc @run, 13, 'MGE', 0, 1, 1, 1, @rec, NULL, @d_vw1 OUTPUT, @r_vw1 OUTPUT;
EXEC #mk_doc @run, 14, 'MGE', 0, 1, 1, 1, @rec, NULL, @d_vw2 OUTPUT, @r_vw2 OUTPUT;
EXEC #mk_doc @run, 15, 'MGE', 0, 1, 1, 1, @rec, NULL, @d_hor OUTPUT, @r_hor OUTPUT;
EXEC #mk_doc @run, 16, 'MGE', 0, 1, 1, 1, @rec, NULL, @d_hs OUTPUT, @r_hs OUTPUT;   -- doctor propio del caso de 22 inicios, sin citas de fechas fijas xd
-- Ausencia del doctor de prueba el jueves 2027-03-04, dia completo xd
INSERT INTO dbo.indisponibilidad_doctor (id_doctor, fecha_inicio, fecha_fin, motivo, id_cuenta_creacion)
VALUES (@d_unav, '2027-03-04', '2027-03-04', N'Prueba de ausencia', @rec);

DECLARE @c bit, @det nvarchar(300), @folio1 varchar(20), @cita1 int;

-- ===== Reserva valida y formato del resultado xd
EXEC #reservar N'Reserva valida (paciente con cuenta, 48 h exactas)', @pa1, @d_mge, @e_mge, @s0, @r, NULL, 0;
SELECT TOP (1) @folio1 = folio FROM #ult;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE folio LIKE 'CIT-2027-[0-9][0-9][0-9][0-9][0-9][0-9]'
                           AND paymentReference LIKE '048261203301[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]' AND LEN(paymentReference) = 20
                           AND paymentDeadline = DATEADD(hour, 8, @r) AND price = @precio_mge
                           AND status = N'Agendada pendiente de pago') THEN 1 ELSE 0 END;
EXEC #verificar N'Formato del resultado (folio, linea de captura de 20 digitos, plazo de 8 h, precio, estado)', @c, N'el resultado no cumple el formato';
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita AS ci JOIN dbo.bitacora_estado_cita AS b ON b.id_cita = ci.id_cita
                           JOIN dbo.linea_captura AS lc ON lc.id_cita = ci.id_cita
                           WHERE ci.folio = @folio1 AND ci.id_estado_cita = 1 AND ci.id_consultorio = @r_mge
                             AND ci.id_cuenta_agenda = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @pa1)
                             AND b.tipo_actor = 'patient' AND b.id_estado_cita_anterior IS NULL AND b.id_estado_cita_nuevo = 1
                             AND lc.estado = 'issued' AND lc.monto = @precio_mge) THEN 1 ELSE 0 END;
EXEC #verificar N'Filas creadas: cita pendiente, linea emitida y bitacora del paciente', @c, N'faltan filas o no coinciden';

-- ===== 51001 SLOT_TAKEN xd
EXEC #reservar N'51001 falla: mismo doctor y horario', @pa2, @d_mge, @e_mge, @s0, @r, NULL, 51001;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #ultmsg WHERE msg LIKE N'%' + @folio1 + N'%') THEN 1 ELSE 0 END;
EXEC #verificar N'51001 el mensaje incluye el folio en conflicto', @c, N'el mensaje no trae el folio';
EXEC #reservar N'51001 falla: mismo consultorio con otro doctor', @pa2, @d_mge3, @e_mge, @s0, @r, NULL, 51001;
EXEC #reservar N'51001 falla: mismo paciente en otro doctor y mismo horario', @pa1, @d_mge2, @e_mge, @s0, @r, NULL, 51001;
EXEC #reservar N'51001 ok: otro doctor y otro horario', @pa1, @d_mge2, @e_mge, @jue, @r, NULL, 0;

-- ===== 51005 PENDING_WITH_SAME_DOCTOR xd
EXEC #reservar N'51005 falla: cita pendiente con el mismo doctor', @pa1, @d_mge, @e_mge, @jue, @r, NULL, 51005;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #ultmsg WHERE msg LIKE N'%' + @folio1 + N'%') THEN 1 ELSE 0 END;
EXEC #verificar N'51005 el mensaje incluye el folio pendiente', @c, N'el mensaje no trae el folio';

-- La misma pareja puede volver a reservar cuando su retencion ya vencio xd
DECLARE @limite_rp datetime2(3) = DATEADD(hour, 8, @r);
DECLARE @tras_rp datetime2(3) = DATEADD(millisecond, 1, @limite_rp);
EXEC #reservar N'51005 prep: retencion inicial de la pareja', @pr1, @d_hor, @e_mge, @s0, @r, NULL, 0;
EXEC #reservar N'51005 falla: misma pareja en el plazo exacto', @pr1, @d_hor, @e_mge, @jue, @limite_rp, NULL, 51005;
EXEC #reservar N'51005 ok: misma pareja tras vencer la retencion', @pr1, @d_hor, @e_mge, @jue, @tras_rp, NULL, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_paciente = @pr1 AND id_doctor = @d_hor AND id_estado_cita = 3)
               AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_paciente = @pr1 AND id_doctor = @d_hor AND id_estado_cita = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'51005 la retencion anterior quedo vencida y la nueva pendiente', @c, N'estados de la pareja incorrectos';

-- ===== 51002 OUTSIDE_DOCTOR_SCHEDULE xd
EXEC #reservar N'51002 falla: 12:30 local termina fuera del turno', @pa3, @d_mge2, @e_mge, '2027-03-03T18:30:00', @r, NULL, 51002;
EXEC #reservar N'51002 falla: 20:00 local termina despues de las 21:00', @pa3, @d_mge2, @e_mge, '2027-03-04T02:00:00', @r, NULL, 51002;
EXEC #reservar N'51002 ok: 12:00 local cabe en el turno matutino', @pa3, @d_mge2, @e_mge, '2027-03-03T18:00:00', @r, NULL, 0;
EXEC #reservar N'51002 falla: consultorio inactivo', @pa4, @d_roominact, @e_mge, @s0, @r, NULL, 51002;
EXEC #reservar N'51002 falla: dia de ausencia del doctor', @pa4, @d_unav, @e_mge, @jue, @r, NULL, 51002;
EXEC #reservar N'51002 ok: el dia anterior a la ausencia', @pa4, @d_unav, @e_mge, @s0, @r, NULL, 0;

-- ===== 51003 TOO_SOON_48H xd
EXEC #reservar N'51003 falla: una ranura antes de las 48 h', @pa5, @d_mge4, @e_mge, '2027-03-03T15:30:00', @r, NULL, 51003;
EXEC #reservar N'51003 ok: exactamente 48 h', @pa5, @d_mge4, @e_mge, @s0, @r, NULL, 0;

-- ===== 51004 TOO_FAR_3_MONTHS (referencia 2027-01-31 18:00 local; el limite se ajusta al 30 de abril) xd
EXEC #reservar N'51004 ok: ultimo dia agendable (30 abril, 12:00 local)', @pa6, @d_mge, @e_mge, '2027-04-30T18:00:00', '2027-02-01T00:00:00', NULL, 0;
EXEC #reservar N'51004 ok: ultima ranura del ultimo dia (19:00 local)', @pa8, @d_mge2, @e_mge, '2027-05-01T01:00:00', '2027-02-01T00:00:00', NULL, 0;
EXEC #reservar N'51004 falla: primer dia no agendable (1 mayo, 07:00 local)', @pa7, @d_mge, @e_mge, '2027-05-01T13:00:00', '2027-02-01T00:00:00', NULL, 51004;

-- ===== Plazo de pago de 8 horas xd
DECLARE @limite_dl datetime2(3) = DATEADD(hour, 8, @r);
EXEC #reservar N'Plazo: reserva inicial del doctor de plazo', @pdl1, @d_dl, @e_mge, @s1, @r, NULL, 0;
EXEC #reservar N'51001 falla: retencion sin pagar en su plazo exacto', @pdl2, @d_dl, @e_mge, @s1, @limite_dl, NULL, 51001;
DECLARE @tras_limite datetime2(3) = DATEADD(millisecond, 1, @limite_dl);
EXEC #reservar N'51001 ok: un milisegundo despues del plazo', @pdl2, @d_dl, @e_mge, @s1, @tras_limite, NULL, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita AS ci
                           JOIN dbo.linea_captura AS lc ON lc.id_cita = ci.id_cita
                           JOIN dbo.bitacora_estado_cita AS b ON b.id_cita = ci.id_cita AND b.id_estado_cita_nuevo = 3
                           WHERE ci.id_paciente = @pdl1 AND ci.id_doctor = @d_dl AND ci.id_estado_cita = 3
                             AND lc.estado = 'expired' AND b.tipo_actor = 'system' AND b.id_cuenta_actor IS NULL
                             AND b.id_estado_cita_anterior = 1 AND b.fecha_registro = @tras_limite) THEN 1 ELSE 0 END;
EXEC #verificar N'La retencion vencida queda en estado 3, linea expirada y bitacora del sistema', @c, N'no se vencio la retencion';

-- ===== Recepcion agenda para un paciente sin cuenta xd
EXEC #reservar N'Recepcion agenda para un paciente sin cuenta', @pno, @d_mge4, @e_mge, @s1, @r, @rec, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita AS ci JOIN dbo.bitacora_estado_cita AS b ON b.id_cita = ci.id_cita
                           WHERE ci.id_paciente = @pno AND ci.id_cuenta_agenda = @rec AND b.tipo_actor = 'receptionist' AND b.id_cuenta_actor = @rec) THEN 1 ELSE 0 END;
EXEC #verificar N'La bitacora de recepcion registra tipo_actor receptionist', @c, N'tipo de actor incorrecto';

-- ===== 51009 VALIDATION_ERROR xd
EXEC #reservar N'51009 falla: paciente sin cuenta y sin cuenta que agende', @pno, @d_mge2, @e_mge, @s1, @r, NULL, 51009;
EXEC #reservar N'51009 falla: ex menor (18 o mas) con vinculo activo y sin cuenta propia', @pf, @d_mge2, @e_mge, @s1, @r, NULL, 51009;
EXEC #reservar N'51009 falla: el tutor de un ex menor ya no puede agendar', @pf, @d_mge2, @e_mge, @s1, @r, @tf, 51009;
EXEC #reservar N'51009 falla: cuenta de otro paciente', @pa2, @d_mge2, @e_mge, @s1, @r, @tm2, 51009;
EXEC #reservar N'51009 falla: fecha de inicio nula', @pa2, @d_mge2, @e_mge, NULL, @r, NULL, 51009;
EXEC #reservar N'51009 falla: inicio fuera de la rejilla de 30 minutos', @pa2, @d_mge2, @e_mge, '2027-03-05T16:15:00', @r, NULL, 51009;
EXEC #reservar N'51009 falla: paciente inexistente', 0, @d_mge2, @e_mge, @s1, @r, NULL, 51009;
EXEC #reservar N'51009 falla: doctor inexistente', @pa2, 0, @e_mge, @s1, @r, NULL, 51009;
EXEC #reservar N'51009 falla: especialidad distinta de la del doctor', @pa2, @d_mge2, @e_car, @s1, @r, NULL, 51009;

-- ===== 51007 PATIENT_INACTIVE xd
EXEC #reservar N'51007 falla: paciente inactivo', @pinact, @d_mge2, @e_mge, @s1, @r, NULL, 51007;
EXEC #reservar N'51007 falla: paciente inactivo con su cuenta tambien inactiva', @pinact2, @d_mge2, @e_mge, @s1, @r, NULL, 51007;
EXEC #reservar N'51007 falla: menor inactivo sin cuenta propia y tutor con cuenta inactiva', @pmi, @d_mge2, @e_mge, @s1, @r, NULL, 51007;
EXEC #reservar N'51009 falla: paciente activo con su cuenta desactivada', @pinacta, @d_mge2, @e_mge, @s1, @r, NULL, 51009;

-- ===== 51008 DOCTOR_OR_SPECIALTY_INACTIVE xd
EXEC #reservar N'51008 falla: doctor inactivo', @pa8, @d_docinact, @e_mge, @s0, @r, NULL, 51008;
EXEC #reservar N'51008 falla: empleado del doctor inactivo', @pa8, @d_empinact, @e_mge, @s0, @r, NULL, 51008;

-- ===== 51006 AGE_SPECIALTY_MISMATCH (D-69) xd
EXEC #reservar N'51006 ok: menor con pediatria (cuenta del tutor)', @pm1, @d_ped, @e_ped, @s0, @r, NULL, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_paciente = @pm1 AND id_doctor = @d_ped AND id_cuenta_agenda = @tm1) THEN 1 ELSE 0 END;
EXEC #verificar N'La cita del menor queda a nombre de la cuenta del tutor', @c, N'cuenta de agenda incorrecta';
EXEC #reservar N'51006 falla: menor con doctor sin atencion a menores', @pm1, @d_mge4, @e_mge, @s1, @r, NULL, 51006;
EXEC #reservar N'51006 ok: menor con doctor que atiende menores', @pm1, @d_car, @e_car, @s1, @r, NULL, 0;
EXEC #reservar N'51006 falla: adulto con pediatria', @pa2, @d_ped, @e_ped, @s1, @r, NULL, 51006;
EXEC #reservar N'51006 ok: menor con la cuenta explicita de su tutor', @pm2, @d_ped, @e_ped, @jue, @r, @tm2, 0;
EXEC #reservar N'51006 ok: viernes 19 marzo, un dia antes de cumplir 18, con pediatria', @pt18, @d_ped, @e_ped, '2027-03-19T16:00:00', @r, NULL, 0;
EXEC #reservar N'51006 falla: sabado 20 marzo (cumple 18) con pediatria', @pt18, @d_ped, @e_ped, '2027-03-20T16:00:00', @r, NULL, 51006;
EXEC #reservar N'51006 falla: viernes 19 marzo (aun menor) con doctor sin atencion a menores', @pt18, @d_mge, @e_mge, '2027-03-19T16:00:00', @r, NULL, 51006;
EXEC #reservar N'51006 ok: sabado 20 marzo (ya adulto) con medicina general', @pt18, @d_mge2, @e_mge, '2027-03-20T16:00:00', @r, NULL, 0;

-- ===== Listados xd
DELETE FROM #esp;
INSERT INTO #esp EXEC dbo.usp_listar_especialidades @id_paciente = @pl_adulto;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #esp WHERE code = 'MGE') AND NOT EXISTS (SELECT 1 FROM #esp WHERE code = 'PED') THEN 1 ELSE 0 END;
EXEC #verificar N'Especialidades de un adulto: sin pediatria', @c, N'la lista del adulto no es la esperada';
DELETE FROM #esp;
INSERT INTO #esp EXEC dbo.usp_listar_especialidades @id_paciente = @pl_menor;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #esp WHERE code = 'PED') AND EXISTS (SELECT 1 FROM #esp WHERE code = 'CAR') THEN 1 ELSE 0 END;
EXEC #verificar N'Especialidades de un menor: pediatria y las que tienen doctor de menores', @c, N'la lista del menor no es la esperada';
-- Nefrologia solo debe salir si algun doctor activo de esa especialidad atiende menores xd
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #esp WHERE code = 'NEF')
               AND NOT EXISTS (SELECT 1 FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
                               JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad
                               WHERE s.codigo_institucional = 'NEF' AND d.activo = 1 AND e.activo = 1 AND d.atiende_menores = 1)
              THEN 0 ELSE 1 END;
EXEC #verificar N'Especialidades de un menor: sin las que no tienen doctor de menores', @c, N'aparece una especialidad sin doctor de menores';
DELETE FROM #esp;
INSERT INTO #esp EXEC dbo.usp_listar_especialidades @id_paciente = @pl_18;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #esp WHERE code = 'PED') AND EXISTS (SELECT 1 FROM #esp WHERE code = 'MGE') THEN 1 ELSE 0 END;
EXEC #verificar N'Especialidades de quien cumple 18 dentro de la ventana: ambas', @c, N'la lista no incluye ambas';

DELETE FROM #doc;
INSERT INTO #doc EXEC dbo.usp_listar_doctores @id_especialidad = @e_car, @id_paciente = @pl_menor;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #doc WHERE id = @d_car) AND NOT EXISTS (SELECT 1 FROM #doc WHERE id = @d_car0) THEN 1 ELSE 0 END;
EXEC #verificar N'Doctores para un menor en una especialidad mixta: solo los que atienden menores', @c, N'la lista de doctores no filtra por menores';
DELETE FROM #doc;
INSERT INTO #doc EXEC dbo.usp_listar_doctores @id_especialidad = @e_car, @id_paciente = @pl_adulto;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #doc WHERE id = @d_car) AND EXISTS (SELECT 1 FROM #doc WHERE id = @d_car0) THEN 1 ELSE 0 END;
EXEC #verificar N'Doctores para un adulto: todos los activos de la especialidad', @c, N'faltan doctores para el adulto';
DELETE FROM #doc;
INSERT INTO #doc EXEC dbo.usp_listar_doctores @id_especialidad = @e_ped, @id_paciente = @pl_adulto;
SET @c = CASE WHEN NOT EXISTS (SELECT 1 FROM #doc) THEN 1 ELSE 0 END;
EXEC #verificar N'Doctores de pediatria para un adulto: ninguno', @c, N'un adulto ve doctores de pediatria';
DELETE FROM #doc;
INSERT INTO #doc EXEC dbo.usp_listar_doctores @id_especialidad = @e_ped, @id_paciente = @pl_menor;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #doc WHERE id = @d_ped AND shift = N'Matutino y vespertino'
                           AND days = N'Lunes,Martes,Miércoles,Jueves,Viernes,Sábado,Domingo') THEN 1 ELSE 0 END;
EXEC #verificar N'Doctores de pediatria para un menor: turno y dias en espanol', @c, N'turno o dias incorrectos';

-- ===== Horarios del doctor: 22 inicios en un dia libre (07:00 a 12:00 y 14:00 a 19:00) xd
DECLARE @dia date = DATEADD(day, 10, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date));
DELETE FROM #hor;
INSERT INTO #hor EXEC dbo.usp_horarios_doctor @id_doctor = @d_hs, @fecha = @dia;
SET @c = CASE WHEN (SELECT COUNT(*) FROM #hor) = 22
               AND (SELECT MIN(startAt) FROM #hor) = dbo.fn_utc_desde_local(DATEADD(hour, 7, CAST(@dia AS datetime2(3))))
               AND (SELECT MAX(startAt) FROM #hor) = dbo.fn_utc_desde_local(DATEADD(hour, 19, CAST(@dia AS datetime2(3))))
               AND NOT EXISTS (SELECT 1 FROM #hor WHERE endAt <> DATEADD(minute, 120, startAt)) THEN 1 ELSE 0 END;
EXEC #verificar N'Horarios de un doctor en un dia libre: 22 inicios de 07:00 a 19:00', @c, N'los horarios no coinciden';
DELETE FROM #hor;
INSERT INTO #hor EXEC dbo.usp_horarios_doctor @id_doctor = 0, @fecha = @dia;
SET @c = CASE WHEN NOT EXISTS (SELECT 1 FROM #hor) THEN 1 ELSE 0 END;
EXEC #verificar N'Horarios de un doctor inexistente: conjunto vacio', @c, N'hay horarios para un doctor inexistente';

-- Fechas fuera de la ventana reservable o lejanas: conjunto vacio, sin desbordamiento xd
DELETE FROM #hor;
INSERT INTO #hor EXEC dbo.usp_horarios_doctor @id_doctor = @d_hs, @fecha = '9998-12-31';
INSERT INTO #hor EXEC dbo.usp_horarios_doctor @id_doctor = @d_hs, @fecha = '6090-01-01';
INSERT INTO #hor EXEC dbo.usp_horarios_doctor @id_doctor = @d_hs, @fecha = '2000-01-01';
SET @c = CASE WHEN NOT EXISTS (SELECT 1 FROM #hor) THEN 1 ELSE 0 END;
EXEC #verificar N'Horarios con fechas fuera de la ventana o lejanas: vacio', @c, N'hubo horarios o un error de desbordamiento';

-- ===== Vista del paciente (004_vistas.sql); se omite si la vista aun no existe xd
IF OBJECT_ID('dbo.vw_citas_paciente', 'V') IS NULL
    PRINT N'OMITIDO vw_citas_paciente: la vista no existe en esta base';
ELSE
BEGIN
    DECLARE @ref_vencida datetime2(3) = DATEADD(hour, -9, SYSUTCDATETIME());
    DECLARE @ref_ahora datetime2(3) = SYSUTCDATETIME();
    DECLARE @ini_vw1 datetime2(3) = (SELECT TOP (1) fecha_inicio FROM dbo.fn_horarios_doctor(@d_vw1, DATEADD(hour, 48, @ref_vencida), DATEADD(day, 10, @ref_vencida), @ref_vencida) ORDER BY fecha_inicio);
    DECLARE @ini_vw2 datetime2(3) = (SELECT TOP (1) fecha_inicio FROM dbo.fn_horarios_doctor(@d_vw2, DATEADD(hour, 48, @ref_ahora), DATEADD(day, 10, @ref_ahora), @ref_ahora) ORDER BY fecha_inicio);
    EXEC #reservar N'Vista: reserva hecha hace 9 horas', @pvw1, @d_vw1, @e_mge, @ini_vw1, @ref_vencida, NULL, 0;
    EXEC #reservar N'Vista: reserva hecha ahora', @pvw2, @d_vw2, @e_mge, @ini_vw2, @ref_ahora, NULL, 0;
    DECLARE @estado1 nvarchar(60), @ref1 varchar(30), @estado2 nvarchar(60), @ref2 varchar(30);
    EXEC sys.sp_executesql
        N'SELECT @e1 = MAX(CASE WHEN id_paciente = @p1 THEN status END), @r1 = MAX(CASE WHEN id_paciente = @p1 THEN paymentReference END),
                 @e2 = MAX(CASE WHEN id_paciente = @p2 THEN status END), @r2 = MAX(CASE WHEN id_paciente = @p2 THEN paymentReference END)
          FROM dbo.vw_citas_paciente WHERE id_paciente IN (@p1, @p2)',
        N'@p1 int, @p2 int, @e1 nvarchar(60) OUTPUT, @r1 varchar(30) OUTPUT, @e2 nvarchar(60) OUTPUT, @r2 varchar(30) OUTPUT',
        @p1 = @pvw1, @p2 = @pvw2, @e1 = @estado1 OUTPUT, @r1 = @ref1 OUTPUT, @e2 = @estado2 OUTPUT, @r2 = @ref2 OUTPUT;
    SET @c = CASE WHEN @estado1 = N'Cancelada por falta de pago' AND @ref1 IS NULL THEN 1 ELSE 0 END;
    EXEC #verificar N'Vista: la retencion de hace 9 horas sale cancelada por falta de pago y sin linea', @c, @estado1;
    SET @c = CASE WHEN @estado2 = N'Agendada pendiente de pago' AND @ref2 IS NOT NULL THEN 1 ELSE 0 END;
    EXEC #verificar N'Vista: la reserva de ahora sale pendiente de pago con su linea', @c, @estado2;
END;

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
