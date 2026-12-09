/*
  prueba_consultas.sql xd
  Prueba autocontenida de la consulta en curso, el autoguardado, el cierre atomico, la atencion incompleta, el barrido de la ventana clinica y las
  lectura de la receta por el medico, sin recetas en el portal del paciente (D-142) (018_consultas.sql, modulo M5; D-30, D-42, D-57, D-76, D-92, RN-45 y la rubrica 3P) con fechas de referencia fijas xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <copia de prueba> -i prueba_consultas.sql (termina con error si algun caso falla) xd
  NUNCA correr esta prueba en la base desde la que se presenta: va en una copia de prueba. No desactiva disparadores ni restricciones ni borra filas de bitacora xd
  Los procedimientos de varios conjuntos de resultados imprimen sus filas en la salida; solo importan las lineas OK y FALLA xd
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
CREATE TABLE #cfg (usuario sysname NULL);
CREATE TABLE #caja (folio varchar(20), lineNumber smallint, medicationName nvarchar(200));
CREATE TABLE #mis (prescriptionFolio varchar(20), issuedAt datetime2(3), appointmentFolio varchar(20), patient nvarchar(240), patientAgeYears tinyint, doctor nvarchar(200),
                   doctorLicense varchar(20), diagnosis nvarchar(max), lineNumber smallint, medication nvarchar(200), instructions nvarchar(300), treatment nvarchar(max), treatmentDuration nvarchar(100), observations nvarchar(max));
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

CREATE PROCEDURE #comparar @caso nvarchar(200), @n int, @msg nvarchar(2048), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Ejecuta una sentencia y compara el numero de error (0 = exito); una transaccion abierta despues cuenta como falla xd
CREATE PROCEDURE #t @caso nvarchar(200), @sql nvarchar(max), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    BEGIN TRY
        EXEC sys.sp_executesql @sql;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    IF @@TRANCOUNT <> 0
    BEGIN
        ROLLBACK TRANSACTION;
        SET @n = -1;
        SET @msg = N'quedo una transaccion abierta';
    END;
    IF @n <> @esperado PRINT CONCAT(N'  SQL len ', LEN(@sql), N': ', REPLACE(REPLACE(LEFT(@sql, 500), CHAR(13), N'~'), CHAR(10), N'|'));
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Ejecuta una sentencia como el usuario de la aplicacion (el de #cfg) xd
CREATE PROCEDURE #como_app @caso nvarchar(200), @sql nvarchar(max), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @u sysname = (SELECT TOP (1) usuario FROM #cfg);
    BEGIN TRY
        EXECUTE AS USER = @u;
        EXEC sys.sp_executesql @sql;
        REVERT;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
        IF USER_NAME() = @u REVERT;
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Cuenta de personal de prueba (doctor con su registro, recepcionista o cajero) xd
CREATE PROCEDURE #mk_pers
    @run int, @k int, @rol varchar(20), @esp smallint, @act_cta bit, @act_doc bit,
    @id int OUTPUT, @cta int OUTPUT, @ident varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @kk varchar(2) = RIGHT('0' + CAST(@k AS varchar(2)), 2);
    SET @ident = CASE @rol WHEN 'doctor' THEN 'DOC-PCN-' WHEN 'receptionist' THEN 'REC-' ELSE 'CAJ-' END
                 + CAST(50000 + (@run - 1000) * 5 + @k AS varchar(5));
    INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena, activo)
    VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = @rol), @ident, 'x', @act_cta);
    SET @cta = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES (@cta, 'PCN-' + CAST(@run AS varchar(4)) + '-' + @kk, N'Prueba', N'Consulta' + @kk + N'x' + CAST(@run AS nvarchar(4)),
            'PCNS' + CAST(@run AS char(4)) + @kk + 'HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    IF @rol = 'doctor'
        INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo)
        VALUES (@id, 'PCN' + CAST(@run AS varchar(4)) + @kk, @esp, @esp, 1, @act_doc);
END;
GO

-- Paciente (con o sin cuenta de acceso) xd
CREATE PROCEDURE #mk_pac @run int, @k int, @nac date, @conta bit, @id int OUTPUT, @cta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @kk varchar(3) = CAST(@k AS varchar(3));
    SET @cta = NULL;
    IF @conta = 1
    BEGIN
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
        VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'pcn' + @kk + 'x' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
        SET @cta = SCOPE_IDENTITY();
    END;
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
    VALUES (@cta, N'Prueba', N'PacienteCons' + @kk + N'x' + CAST(@run AS nvarchar(4)), @nac,
            CASE WHEN @conta = 1 THEN 'PCNP' + RIGHT('000000' + CAST(@run * 10 + @k AS varchar(6)), 6) + 'HABCDEA0' END);
    SET @id = SCOPE_IDENTITY();
END;
GO

-- Cita de prueba en el estado indicado; @n da el inicio (@base mas 30 minutos por unidad) y @llegada registra la llegada 5 minutos antes del inicio xd
CREATE PROCEDURE #nueva
    @run int, @n int, @estado tinyint, @doc int, @esp smallint, @room smallint, @base datetime2(3), @llegada bit, @rec int, @pac int,
    @cita int OUTPUT, @folio varchar(20) OUTPUT, @inicio datetime2(3) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @creacion datetime2(3), @turno tinyint = (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning');
    DECLARE @pol smallint = (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC);
    DECLARE @agenda int = (SELECT TOP (1) id_cuenta_usuario FROM dbo.cuenta_usuario ORDER BY id_cuenta_usuario);
    SET @inicio = DATEADD(minute, 30 * @n, @base);
    SET @creacion = DATEADD(day, -5, @inicio);
    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    SELECT @folio, @pac, @doc, @esp, @room, @turno, @pol, @estado, @inicio, DATEADD(minute, 120, @inicio), e.precio_consulta,
           DATEADD(hour, 8, @creacion), @agenda, @creacion
    FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp;
    SET @cita = SCOPE_IDENTITY();
    IF @llegada = 1
        INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad)
        VALUES (@cita, @rec, DATEADD(minute, -5, @inicio), 'ine');
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PCN-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

-- Instante base: miercoles 2027-03-03 10:00 hora local (16:00 UTC); el caso n empieza 30 minutos por n despues xd
DECLARE @s0 datetime2(3) = '2027-03-03T16:00:00';
DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');

-- Personal: dos doctores activos, uno con la cuenta inactiva, una recepcionista, otra inactiva y un cajero xd
DECLARE @doc int, @cta_doc int, @id_doc varchar(20), @doc2 int, @cta_doc2 int, @id_doc2 varchar(20), @doc3 int, @cta_doc3 int, @id_doc3 varchar(20);
DECLARE @pers int, @rec int, @id_rec varchar(20), @cta_caj int, @id_caj varchar(20), @room smallint, @room2 smallint;
EXEC #mk_pers @run, 1, 'doctor', @e_mge, 1, 1, @doc OUTPUT, @cta_doc OUTPUT, @id_doc OUTPUT;
EXEC #mk_pers @run, 2, 'doctor', @e_mge, 1, 1, @doc2 OUTPUT, @cta_doc2 OUTPUT, @id_doc2 OUTPUT;
EXEC #mk_pers @run, 3, 'doctor', @e_mge, 0, 1, @doc3 OUTPUT, @cta_doc3 OUTPUT, @id_doc3 OUTPUT;
EXEC #mk_pers @run, 4, 'receptionist', @e_mge, 1, 1, @pers OUTPUT, @rec OUTPUT, @id_rec OUTPUT;
EXEC #mk_pers @run, 5, 'cashier', @e_mge, 1, 1, @pers OUTPUT, @cta_caj OUTPUT, @id_caj OUTPUT;
INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('Q' + CAST(@run AS varchar(4)) + '01', N'Consultorio de prueba de consultas', 1);
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('Q' + CAST(@run AS varchar(4)) + '02', N'Consultorio de prueba de consultas 2', 1);
SET @room2 = SCOPE_IDENTITY();

-- Variables de trabajo xd
DECLARE @p int, @pc int, @c int, @f varchar(20), @i datetime2(3), @r datetime2(3), @rv varchar(18), @rv2 varchar(18), @ok bit, @n int, @sql nvarchar(max);
DECLARE @p2 int, @c2 int, @f2 varchar(20), @i2 datetime2(3), @p3 int, @c3 int, @f3 varchar(20), @i3 datetime2(3);
DECLARE @p4 int, @c4 int, @f4 varchar(20), @i4 datetime2(3), @p5 int, @c5 int, @f5 varchar(20), @i5 datetime2(3);
DECLARE @p6 int, @c6 int, @f6 varchar(20), @i6 datetime2(3), @fol varchar(20), @id_rc int, @ct int;
DECLARE @meds1 nvarchar(max) = N'[{"text":"Paracetamol 500 mg","instructions":"Una tableta cada 8 horas por 3 días."},{"text":"Ibuprofeno 400 mg","instructions":"Una tableta cada 12 horas con alimentos."}]';
DECLARE @meds0 nvarchar(max) = N'[]';
DECLARE @serv1 nvarchar(max) = N'[{"text":"Biometría hemática","indication":"En ayunas, antes del control."}]';
DECLARE @serv0 nvarchar(max) = N'[]';
DECLARE @ip varchar(45) = '10.20.30.40';

-- ===== Inicio: llegada, estado, doctor, hora (MED-21) xd
EXEC #mk_pac @run, 1, '1990-01-01', 1, @p OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 1, 2, @doc, @e_mge, @room, @s0, 0, @rec, @p, @c OUTPUT, @f OUTPUT, @i OUTPUT;
SET @r = DATEADD(minute, 1, @i);
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @r, 126), N''';');
EXEC #t N'Inicio: sin llegada registrada da 51140', @sql, 51140;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'Inicio: el rechazo no escribe ninguna receta', @ok, N'quedo una receta';

-- Estados distintos de 2 (sin receta) dan 51141 xd
DECLARE @e tinyint = 1, @k2 int;
WHILE @e <= 8
BEGIN
    IF @e <> 2
    BEGIN
        DECLARE @pe int, @ce int, @fe varchar(20), @ie datetime2(3), @pce int;
        SET @k2 = 20 + @e;
        EXEC #mk_pac @run, @k2, '1990-01-01', 0, @pe OUTPUT, @pce OUTPUT;
        EXEC #nueva @run, @k2, @e, @doc, @e_mge, @room, @s0, 1, @rec, @pe, @ce OUTPUT, @fe OUTPUT, @ie OUTPUT;
        SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @fe, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 1, @ie), 126), N''';');
        EXEC #t N'Inicio: una cita en estado distinto de 2 da 51141', @sql, 51141;
    END;
    SET @e += 1;
END;

SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f, N''', @id_cuenta_doctor = ', @cta_doc2, N', @fecha_referencia = ''', CONVERT(varchar(30), @r, 126), N''';');
EXEC #t N'Inicio: la cita de otro doctor da 51019', @sql, 51019;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''CIT-2027-999999'', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @r, 126), N''';');
EXEC #t N'Inicio: una cita inexistente da el mismo 51019', @sql, 51019;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta @folio_cita = ''', @f, N''', @identificador_doctor = ''', @id_doc3, N''';');
EXEC #t N'Inicio: una cuenta de doctor inactiva da 51022', @sql, 51022;
EXEC #t N'Inicio: sin identificador da 51009', N'EXEC dbo.usp_iniciar_consulta @folio_cita = ''CIT-2027-000001'', @identificador_doctor = NULL;', 51009;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta @folio_cita = ''', @f, N''', @identificador_doctor = ''', @id_rec, N''';');
EXEC #t N'Inicio: un identificador que no es de doctor da 51022', @sql, 51022;

-- MED-21 (PROVISIONAL): con la llegada registrada pero antes del inicio programado se rechaza con 51151 xd
EXEC #mk_pac @run, 2, '1990-01-02', 0, @p2 OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 2, 2, @doc, @e_mge, @room, @s0, 1, @rec, @p2, @c2 OUTPUT, @f2 OUTPUT, @i2 OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, -10, @i2), 126), N''';');
EXEC #t N'Inicio (MED-21): antes de la hora programada, con la llegada registrada, da 51151', @sql, 51151;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c2) AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c2 AND id_estado_cita = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'Inicio (MED-21): el rechazo no crea receta', @ok, N'se creo una receta';
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @i2, 126), N''';');
EXEC #t N'Inicio (MED-21): en el inicio exacto la consulta empieza', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.receta WHERE id_cita = @c2 AND estado = 'in_progress' AND folio IS NULL AND fecha_emision IS NULL
                      AND nombre_doctor_congelado IS NULL AND id_doctor = @doc AND fecha_inicio = @i2 AND fecha_ultimo_guardado = @i2) = 1
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta WHERE id_cita = @c2)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c2 AND id_estado_cita = 2)
                AND EXISTS (SELECT 1 FROM dbo.expediente_medico WHERE id_paciente = @p2) THEN 1 ELSE 0 END;
EXEC #verificar N'Inicio: crea una receta en curso, sin folio ni datos congelados, sin historial y con el expediente del paciente', @ok, N'la receta no quedo como se esperaba';
EXEC #t N'Inicio: repetirlo es idempotente (reanuda)', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.receta WHERE id_cita = @c2) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Inicio: repetirlo no crea una segunda receta', @ok, N'hay mas de una receta';

-- ===== Lectura de la consulta: solo el doctor asignado xd
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 3, @i2), 126), N''';');
EXEC #t N'Lectura: el doctor asignado lee su consulta en curso', @sql, 0;
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc2, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 3, @i2), 126), N''';');
EXEC #t N'Lectura (D-42): otro doctor no la lee (51019)', @sql, 51019;
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_consulta @folio_cita = ''', @f2, N''', @identificador_doctor = ''', @id_rec, N''';');
EXEC #t N'Lectura (D-42): recepcion no lee una consulta (51022: no es un doctor)', @sql, 51022;
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_consulta_con_referencia @folio_cita = ''', @f, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @r, 126), N''';');
EXEC #t N'Lectura: una cita sin consulta iniciada da 51143', @sql, 51143;

-- ===== Autoguardado con revision (D-30, RN-45) xd
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2);
SET @r = DATEADD(minute, 5, @i2);
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @peso_kg = 70.5, @estatura_m = 1.63,
    @hallazgos = N''Hallazgos de prueba'', @diagnostico = N''Lumbalgia mecánica'', @tratamiento = N''Analgésico y reposo'', @observaciones = N''Vigilar evolución'',
    @duracion = N''5 días'', @desenlace = N''Alta con tratamiento'', @medicamentos = N''', REPLACE(@meds1, N'''', N''''''), N''', @servicios = N''', REPLACE(@serv1, N'''', N''''''), N''', @fecha_referencia = ''', CONVERT(varchar(30), @r, 126), N''';');
EXEC #t N'Guardado: con la revision vigente se guarda', @sql, 0;
SET @rv2 = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2);
SET @ok = CASE WHEN @rv2 <> @rv
                AND EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c2 AND estado = 'in_progress' AND fecha_ultimo_guardado = @r AND estatura_cm = 163.0 AND peso_kg = 70.50
                            AND diagnostico = N'Lumbalgia mecánica' AND duracion_tratamiento = N'5 días')
                AND (SELECT COUNT(*) FROM dbo.partida_receta pr JOIN dbo.receta r ON r.id_receta = pr.id_receta WHERE r.id_cita = @c2 AND pr.numero_linea IN (1, 2)) = 2
                AND (SELECT COUNT(*) FROM dbo.partida_servicio_receta ps JOIN dbo.receta r ON r.id_receta = ps.id_receta WHERE r.id_cita = @c2) = 1
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta WHERE id_cita = @c2)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c2 AND id_estado_cita = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'Guardado: cambia la revision, avanza la hora, guarda la estatura en centimetros (C-34), numera las lineas 1..n, no escribe historial y deja la cita en 2', @ok, N'el guardado no quedo como se esperaba';

-- Otra pestania con la revision vieja: se rechaza con un error visible y no escribe nada (51142) xd
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @diagnostico = N''Otro texto'',
    @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 6, @i2), 126), N''';');
EXEC #t N'Guardado: una revision vieja se rechaza con 51142', @sql, 51142;
SET @ok = CASE WHEN (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2) = @rv2 AND EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c2 AND diagnostico = N'Lumbalgia mecánica')
                AND (SELECT COUNT(*) FROM dbo.partida_receta pr JOIN dbo.receta r ON r.id_receta = pr.id_receta WHERE r.id_cita = @c2) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Guardado: el rechazo por revision vieja no cambia ni la receta ni las lineas', @ok, N'el rechazo escribio algo';

-- Forma invalida (51009) xd
SET @r = DATEADD(minute, 7, @i2);
DECLARE @pref nvarchar(max) = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @r, 126), N''', ');
SET @sql = CONCAT(@pref, N'@revision = ''0xZZ'', @medicamentos = N''[]'', @servicios = N''[]'';');
EXEC #t N'Guardado: una revision mal formada da 51009', @sql, 51009;
SET @sql = CONCAT(@pref, N'@revision = ''', @rv2, N''', @medicamentos = N''no es json'', @servicios = N''[]'';');
EXEC #t N'Guardado: un JSON invalido da 51009', @sql, 51009;
SET @sql = CONCAT(@pref, N'@revision = ''', @rv2, N''', @medicamentos = N''[]'', @servicios = N''', (SELECT '[' + STRING_AGG(CAST('{"text":"s","indication":"i"}' AS varchar(max)), ',') + ']' FROM (SELECT TOP (31) 1 AS x FROM sys.objects) AS t), N''';');
EXEC #t N'Guardado: 31 lineas dan 51009', @sql, 51009;
SET @sql = CONCAT(@pref, N'@revision = ''', @rv2, N''', @medicamentos = N''[{"text":"', REPLICATE('a', 201), N'","instructions":"x"}]'', @servicios = N''[]'';');
EXEC #t N'Guardado: un medicamento de 201 caracteres da 51009', @sql, 51009;
SET @sql = CONCAT(@pref, N'@revision = ''', @rv2, N''', @medicamentos = N''[{"text":"a","instructions":"  "}]'', @servicios = N''[]'';');
EXEC #t N'Guardado: instrucciones en blanco dan 51009', @sql, 51009;
SET @sql = CONCAT(@pref, N'@revision = ''', @rv2, N''', @duracion = N''5 días'', @desenlace = N''', REPLICATE('d', 301), N''', @medicamentos = N''[]'', @servicios = N''[]'';');
EXEC #t N'Guardado: un desenlace de 301 caracteres da 51009', @sql, 51009;
SET @sql = CONCAT(@pref, N'@revision = ''', @rv2, N''', @peso_kg = 0, @medicamentos = N''[]'', @servicios = N''[]'';');
EXEC #t N'Guardado: un peso de 0 da 51009', @sql, 51009;
SET @ok = CASE WHEN (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2) = @rv2 THEN 1 ELSE 0 END;
EXEC #verificar N'Guardado: ninguna forma invalida cambia la revision', @ok, N'la revision cambio';

-- Segundo guardado: reemplaza las lineas xd
SET @sql = CONCAT(@pref, N'@revision = ''', @rv2, N''', @diagnostico = N''Lumbalgia mecánica'', @tratamiento = N''Analgésico y reposo'', @duracion = N''5 días'', @desenlace = N''Alta con tratamiento'', @medicamentos = N''',
    REPLACE(N'[{"text":"Naproxeno 500 mg","instructions":"Cada 12 horas."}]', N'''', N''''''), N''', @servicios = N''[]'';');
EXEC #t N'Guardado: un segundo guardado con la nueva revision pasa', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.partida_receta pr JOIN dbo.receta r ON r.id_receta = pr.id_receta WHERE r.id_cita = @c2) = 1
                AND NOT EXISTS (SELECT 1 FROM dbo.partida_servicio_receta ps JOIN dbo.receta r ON r.id_receta = ps.id_receta WHERE r.id_cita = @c2)
                AND EXISTS (SELECT 1 FROM dbo.partida_receta pr JOIN dbo.receta r ON r.id_receta = pr.id_receta WHERE r.id_cita = @c2 AND pr.numero_linea = 1 AND pr.texto_medicamento = N'Naproxeno 500 mg') THEN 1 ELSE 0 END;
EXEC #verificar N'Guardado: las lineas se reemplazan por completo', @ok, N'las lineas no son las del ultimo guardado';

-- Alergias de la consulta (041, D-120): con @alergias se guardan; con el valor por omision (NULL) se conservan; con [] se borran; el comportamiento sin el parametro no cambia xd
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2);
SET @sql = CONCAT(@pref, N'@revision = ''', @rv, N''', @diagnostico = N''Lumbalgia mecánica'', @tratamiento = N''Analgésico y reposo'', @duracion = N''5 días'', @desenlace = N''Alta con tratamiento'', @medicamentos = N''',
    REPLACE(N'[{"text":"Naproxeno 500 mg","instructions":"Cada 12 horas."}]', N'''', N''''''), N''', @servicios = N''[]'', @alergias = N''["Penicilina"]'';');
EXEC #t N'Guardado (041): con @alergias se guarda la partida', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.partida_alergia_receta pa JOIN dbo.receta r ON r.id_receta = pa.id_receta WHERE r.id_cita = @c2 AND pa.descripcion = N'Penicilina') = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Guardado (041): la alergia queda como partida de la receta en curso', @ok, N'no quedo la partida';
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2);
SET @sql = CONCAT(@pref, N'@revision = ''', @rv, N''', @diagnostico = N''Lumbalgia mecánica'', @tratamiento = N''Analgésico y reposo'', @duracion = N''5 días'', @desenlace = N''Alta con tratamiento'', @medicamentos = N''',
    REPLACE(N'[{"text":"Naproxeno 500 mg","instructions":"Cada 12 horas."}]', N'''', N''''''), N''', @servicios = N''[]'';');
EXEC #t N'Guardado (041): sin @alergias (valor por omision) el guardado pasa igual que antes', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.partida_alergia_receta pa JOIN dbo.receta r ON r.id_receta = pa.id_receta WHERE r.id_cita = @c2) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Guardado (041): sin @alergias la partida guardada se conserva', @ok, N'se perdio la partida';
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2);
SET @sql = CONCAT(@pref, N'@revision = ''', @rv, N''', @diagnostico = N''Lumbalgia mecánica'', @tratamiento = N''Analgésico y reposo'', @duracion = N''5 días'', @desenlace = N''Alta con tratamiento'', @medicamentos = N''',
    REPLACE(N'[{"text":"Naproxeno 500 mg","instructions":"Cada 12 horas."}]', N'''', N''''''), N''', @servicios = N''[]'', @alergias = N''["Penicilina"," penicilina "]'';');
EXEC #t N'Guardado (041): una alergia repetida da 51303', @sql, 51303;
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2);
SET @sql = CONCAT(@pref, N'@revision = ''', @rv, N''', @diagnostico = N''Lumbalgia mecánica'', @tratamiento = N''Analgésico y reposo'', @duracion = N''5 días'', @desenlace = N''Alta con tratamiento'', @medicamentos = N''',
    REPLACE(N'[{"text":"Naproxeno 500 mg","instructions":"Cada 12 horas."}]', N'''', N''''''), N''', @servicios = N''[]'', @alergias = N''[]'';');
EXEC #t N'Guardado (041): con [] se borran las partidas', @sql, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.partida_alergia_receta pa JOIN dbo.receta r ON r.id_receta = pa.id_receta WHERE r.id_cita = @c2) THEN 1 ELSE 0 END;
EXEC #verificar N'Guardado (041): sin alergias la consulta cierra como antes (no deja partidas)', @ok, N'quedaron partidas';

-- ===== Cierre: campos obligatorios, revision, cierre atomico y receta final xd
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2);
SET @r = DATEADD(minute, 20, @i2);
-- La estatura 1.63 quedo nula tras el segundo guardado: no importa; se prueban los campos obligatorios con una consulta nueva xd
EXEC #mk_pac @run, 3, '1985-06-01', 0, @p3 OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 3, 2, @doc, @e_mge, @room, @s0, 1, @rec, @p3, @c3 OUTPUT, @f3 OUTPUT, @i3 OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @i3, 126), N''';');
EXEC #t N'Cierre: se inicia una consulta para probar los campos obligatorios', @sql, 0;
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f3);
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i3), 126), N''';');
EXEC #t N'Cierre: sin diagnostico, tratamiento ni desenlace da 51145', @sql, 51145;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c3 AND estado = 'in_progress' AND folio IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c3 AND id_estado_cita = 2)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta WHERE id_cita = @c3)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c3) THEN 1 ELSE 0 END;
EXEC #verificar N'Cierre: el rechazo por campos faltantes no escribe nada (todo o nada)', @ok, N'el rechazo escribio algo';
-- Un diagnostico de solo tabuladores tambien cuenta como faltante xd
SET @pref = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 10, @i3), 126), N''', ');
SET @sql = CONCAT(@pref, N'@revision = ''', @rv, N''', @diagnostico = N''', CHAR(9), N''', @tratamiento = N''Reposo'', @duracion = N''5 días'', @desenlace = N''Seguimiento'', @medicamentos = N''[]'', @servicios = N''[]'';');
EXEC #t N'Cierre: se guarda un diagnostico de solo tabuladores', @sql, 0;
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f3);
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i3), 126), N''';');
EXEC #t N'Cierre: un diagnostico de solo tabuladores da 51145', @sql, 51145;
-- Revision vieja al cerrar xd
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''0x0000000000000001'', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i3), 126), N''';');
EXEC #t N'Cierre: una revision vieja da 51142', @sql, 51142;
-- Atomicidad: con la cita ya cambiada a estado 7 por otro modulo, el cierre falla con 51141 y deja todo intacto xd
UPDATE dbo.cita SET id_estado_cita = 7 WHERE id_cita = @c3;
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i3), 126), N''';');
EXEC #t N'Cierre: con la cita en otro estado da 51141', @sql, 51141;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c3 AND estado = 'in_progress' AND folio IS NULL AND fecha_emision IS NULL AND nombre_doctor_congelado IS NULL)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta WHERE id_cita = @c3) AND @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Cierre: el rechazo no deja folio, datos congelados ni historial y no deja transaccion abierta', @ok, N'el cierre dejo rastros';
UPDATE dbo.cita SET id_estado_cita = 2 WHERE id_cita = @c3;

-- Cierre feliz de la consulta de @f2: sin servicios, con un medicamento xd
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f2);
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), @r, 126), N''';');
EXEC #t N'Cierre: con los campos completos y la revision vigente crea la receta final', @sql, 0;
SET @fol = (SELECT folio FROM dbo.receta WHERE id_cita = @c2);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta r WHERE r.id_cita = @c2 AND r.estado = 'issued' AND r.fecha_emision = @r
                            AND r.folio COLLATE Latin1_General_BIN2 LIKE 'RCT-2027-[0-9][0-9][0-9][0-9][0-9][0-9]'
                            AND r.nombre_doctor_congelado = dbo.fn_nombre_doctor(@doc) AND r.cedula_doctor_congelada = (SELECT cedula_profesional FROM dbo.doctor WHERE id_doctor = @doc)
                            AND r.nombre_paciente_congelado = (SELECT nombre + N' ' + apellido_paterno FROM dbo.paciente WHERE id_paciente = @p2)
                            AND r.edad_paciente_anios = 37) THEN 1 ELSE 0 END;
EXEC #verificar N'Cierre: folio RCT-AAAA-NNNNNN, hora de emision y datos congelados del doctor y del paciente (edad 37)', @ok, N'la receta emitida no quedo como se esperaba';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c2 AND id_estado_cita = 6)
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c2 AND id_estado_cita_anterior = 2 AND id_estado_cita_nuevo = 6 AND tipo_actor = 'doctor' AND id_cuenta_actor = @cta_doc AND fecha_registro = @r) = 1
                AND (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE id_cita = @c2 AND desenlace_consulta = 'completed' AND folio_receta = @fol AND ip_cliente = @ip
                                          AND tipo_actor = 'doctor' AND id_cuenta_actor = @cta_doc AND id_doctor = @doc) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Cierre: la cita pasa a Completada (6), una fila de bitacora de estado 2 a 6 y una de historial completed con folio e IP', @ok, N'bitacoras o estado distintos';

-- Nada reabre una receta cerrada (D-30, D-76) xd
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i2), 126), N''';');
EXEC #t N'Cerrada: guardar da 51143', @sql, 51143;
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i2), 126), N''';');
EXEC #t N'Cerrada: cerrar de nuevo da 51143 y no crea otro folio', @sql, 51143;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i2), 126), N''';');
EXEC #t N'Cerrada: iniciar de nuevo da 51143', @sql, 51143;
SET @sql = CONCAT(N'EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = ''', @f2, N''', @id_cuenta = ', @cta_doc, N', @tipo = ''doctor'', @motivo = N''Motivo'', @atencion = ''partial'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i2), 126), N''';');
EXEC #t N'Cerrada: declarar incompleta da 51143', @sql, 51143;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.receta WHERE folio = @fol) = 1 AND (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE id_cita = @c2) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Cerrada: un solo folio y una sola fila de historial', @ok, N'hay folios o historial repetidos';
SET @sql = N'UPDATE dbo.receta SET diagnostico = N''Otro'' WHERE folio = ''' + @fol + N''';';
EXEC #t N'Inmutable: un UPDATE directo a una receta emitida da 51150', @sql, 51150;
SET @sql = N'DELETE FROM dbo.receta WHERE id_cita = ' + CAST(@c3 AS nvarchar(12)) + N';';
EXEC #t N'Inmutable: un DELETE directo de una receta sin lineas da 51150 (ninguna receta se borra)', @sql, 51150;
SET @sql = N'UPDATE pr SET texto_medicamento = N''X'' FROM dbo.partida_receta pr JOIN dbo.receta r ON r.id_receta = pr.id_receta WHERE r.folio = ''' + @fol + N''';';
EXEC #t N'Inmutable: un UPDATE de las lineas de una receta emitida da 51150', @sql, 51150;
SET @sql = N'DELETE pr FROM dbo.partida_receta pr JOIN dbo.receta r ON r.id_receta = pr.id_receta WHERE r.folio = ''' + @fol + N''';';
EXEC #t N'Inmutable: un DELETE de las lineas de una receta emitida da 51150', @sql, 51150;
SET @sql = N'INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones) SELECT id_receta, 9, N''X'', N''Y'' FROM dbo.receta WHERE folio = ''' + @fol + N''';';
EXEC #t N'Inmutable: insertar una linea en una receta emitida da 51150', @sql, 51150;
SET @sql = N'INSERT INTO dbo.partida_servicio_receta (id_receta, numero_linea, texto_servicio, indicacion) SELECT id_receta, 9, N''X'', N''Y'' FROM dbo.receta WHERE folio = ''' + @fol + N''';';
EXEC #t N'Inmutable: insertar una linea de servicio en una receta emitida da 51150', @sql, 51150;

-- D-112: sin duracion del tratamiento no se cierra, aunque lo demas este completo xd
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f3);
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @diagnostico = N''Resfriado común'', @tratamiento = N''Reposo'', @desenlace = N''Seguimiento'', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 35, @i3), 126), N''';');
EXEC #t N'Cierre (D-112): se guarda todo menos la duracion', @sql, 0;
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f3);
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 36, @i3), 126), N''';');
EXEC #t N'Cierre (D-112): sin duracion del tratamiento da 51145', @sql, 51145;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c3 AND estado = 'in_progress' AND folio IS NULL) AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta WHERE id_cita = @c3) THEN 1 ELSE 0 END;
EXEC #verificar N'Cierre (D-112): el rechazo por duracion no escribe nada', @ok, N'el rechazo escribio algo';

-- Una consulta sin medicamentos tambien se cierra (CA-20); la de @f3 ya tiene diagnostico en blanco: se completa y se cierra xd
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f3);
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @diagnostico = N''Resfriado común'', @tratamiento = N''Reposo e hidratación'',
    @duracion = N''5 días'', @desenlace = N''Seguimiento'', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 40, @i3), 126), N''';');
EXEC #t N'Cierre: se completa el diagnostico sin medicamentos', @sql, 0;
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f3);
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f3, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 45, @i3), 126), N''';');
EXEC #t N'Cierre (CA-20): sin medicamentos se emite', @sql, 0;

-- ===== Nombre largo (hallazgo F14 del escaneo, 032): tres partes de 60 caracteres dan un nombre congelado de 182 y la consulta se cierra xd
DECLARE @pl int, @cl int, @fl varchar(20), @il datetime2(3), @rvl varchar(18);
INSERT INTO dbo.paciente (nombre, apellido_paterno, apellido_materno, fecha_nacimiento)
VALUES (LEFT(N'Prueba' + REPLICATE(N'n', 60), 60), LEFT(N'PacienteLargo' + CAST(@run AS nvarchar(4)) + REPLICATE(N'p', 60), 60), REPLICATE(N'm', 60), '1991-01-01');
SET @pl = SCOPE_IDENTITY();
EXEC #nueva @run, 31, 2, @doc2, @e_mge, @room2, @s0, 1, @rec, @pl, @cl OUTPUT, @fl OUTPUT, @il OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @fl, N''', @id_cuenta_doctor = ', @cta_doc2, N', @fecha_referencia = ''', CONVERT(varchar(30), @il, 126), N''';');
EXEC #t N'Nombre largo (F14): se inicia la consulta', @sql, 0;
SET @rvl = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_cita = @cl);
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @fl, N''', @id_cuenta_doctor = ', @cta_doc2, N', @revision = ''', @rvl, N''', @diagnostico = N''Diagnóstico'', @tratamiento = N''Tratamiento'', @duracion = N''5 días'', @desenlace = N''Alta'', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 10, @il), 126), N''';');
EXEC #t N'Nombre largo (F14): se guarda', @sql, 0;
SET @rvl = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_cita = @cl);
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @fl, N''', @id_cuenta_doctor = ', @cta_doc2, N', @revision = ''', @rvl, N''', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 20, @il), 126), N''';');
EXEC #t N'Nombre largo (F14): un paciente con un nombre de 182 caracteres cierra su consulta', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @cl AND estado = 'issued' AND LEN(nombre_paciente_congelado) = 182)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cl AND id_estado_cita = 6) THEN 1 ELSE 0 END;
EXEC #verificar N'Nombre largo (F14): la receta congela los 182 caracteres sin recortar y la cita queda atendida', @ok, N'el nombre se recorto o la cita no quedo en estado 6';
SET @ok = CASE WHEN COL_LENGTH(N'dbo.receta', N'nombre_paciente_congelado') = 400 AND COL_LENGTH(N'dbo.receta', N'nombre_doctor_congelado') = 400 THEN 1 ELSE 0 END;
EXEC #verificar N'Nombre largo (F14): las dos columnas de nombres congelados admiten 200 caracteres', @ok, N'las columnas no son nvarchar(200)';

-- ===== Compatibilidad con las consultas de la caja (012): folio y nombres de los medicamentos xd
SET @sql = CONCAT(N'INSERT INTO #caja EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''', @id_caj, N''', @folio = ''', @fol, N''';');
EXEC #t N'Caja: usp_buscar_receta_caja lee la receta emitida por su folio', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #caja WHERE folio = @fol AND lineNumber = 1 AND medicationName = N'Naproxeno 500 mg') AND (SELECT COUNT(*) FROM #caja WHERE folio = @fol) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Caja: devuelve el folio y el nombre del medicamento, nada clinico', @ok, N'la caja no ve lo esperado';
SET @fol = (SELECT folio FROM dbo.receta WHERE id_cita = @c2);

-- ===== Declarar incompleta (D-92, D-81) xd
EXEC #mk_pac @run, 4, '1992-02-02', 0, @p4 OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 4, 2, @doc, @e_mge, @room, @s0, 1, @rec, @p4, @c4 OUTPUT, @f4 OUTPUT, @i4 OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = ''', @f4, N''', @id_cuenta = ', @cta_doc, N', @tipo = ''doctor'', @motivo = N''Urgencia'', @atencion = ''partial'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 10, @i4), 126), N''';');
EXEC #t N'Declarar (Q-8): una llegada sin consulta iniciada no se declara (51146)', @sql, 51146;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f4, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @i4, 126), N''';');
EXEC #t N'Declarar: se inicia la consulta', @sql, 0;
SET @pref = CONCAT(N'EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = ''', @f4, N''', @id_cuenta = ', @cta_doc, N', @tipo = ''doctor'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 10, @i4), 126), N''', ');
SET @sql = @pref + N'@motivo = NULL, @atencion = ''partial'';';
EXEC #t N'Declarar: sin motivo da 51009', @sql, 51009;
SET @sql = @pref + N'@motivo = N''' + CHAR(9) + N''', @atencion = ''partial'';';
EXEC #t N'Declarar: un motivo de solo tabuladores da 51009', @sql, 51009;
SET @sql = CONCAT(@pref, N'@motivo = N''', REPLICATE('m', 301), N''', @atencion = ''partial'';');
EXEC #t N'Declarar: un motivo de 301 caracteres da 51009', @sql, 51009;
SET @sql = @pref + N'@motivo = N''Urgencia'', @atencion = ''full'';';
EXEC #t N'Declarar: una atencion que no es none ni partial da 51009', @sql, 51009;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c4 AND estado = 'in_progress') AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c4 AND id_estado_cita = 2)
                AND NOT EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @c4) THEN 1 ELSE 0 END;
EXEC #verificar N'Declarar: los rechazos no cambian nada', @ok, N'un rechazo escribio algo';
-- Recepcion no declara con el identificador de un doctor ni sin identificador; ni una consulta de otro dia local xd
SET @sql = CONCAT(N'EXEC dbo.usp_declarar_consulta_incompleta_recepcion @folio_cita = ''', @f4, N''', @identificador_recepcion = ''', @id_doc, N''', @motivo = N''Urgencia'', @atencion = ''partial'';');
EXEC #t N'Declarar (recepcion): un identificador que no es de recepcion da 51016', @sql, 51016;
EXEC #t N'Declarar (recepcion): sin identificador da 51009', N'EXEC dbo.usp_declarar_consulta_incompleta_recepcion @folio_cita = ''CIT-2027-000001'', @identificador_recepcion = NULL, @motivo = N''Urgencia'', @atencion = ''partial'';', 51009;
SET @sql = CONCAT(N'EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = ''', @f4, N''', @id_cuenta = ', @rec, N', @tipo = ''receptionist'', @motivo = N''El doctor no puede atender'', @atencion = ''partial'', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(hour, 16, @i4), 126), N''';');
EXEC #t N'Declarar (MED-07): recepcion no declara una consulta de otro dia local (51146)', @sql, 51146;
-- El doctor declara con atencion parcial xd
SET @sql = CONCAT(N'EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = ''', @f4, N''', @id_cuenta = ', @cta_doc, N', @tipo = ''doctor'', @motivo = N''  Urgencia en el hospital  '', @atencion = ''partial'', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 30, @i4), 126), N''';');
EXEC #t N'Declarar: el doctor declara la consulta incompleta con atencion parcial', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c4 AND estado = 'incomplete' AND folio IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c4 AND id_estado_cita = 8)
                AND EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta cs JOIN dbo.receta r ON r.id_receta = cs.id_receta
                            WHERE cs.id_cita = @c4 AND cs.tipo_declara = 'doctor' AND cs.id_cuenta_apertura = @cta_doc AND cs.atencion_brindada = 'partial'
                              AND cs.estado_caso = 'awaiting_choice' AND cs.motivo = N'Urgencia en el hospital' AND cs.fecha_apertura = DATEADD(minute, 30, @i4))
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c4 AND id_estado_cita_anterior = 2 AND id_estado_cita_nuevo = 8 AND tipo_actor = 'doctor') = 1
                AND (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE id_cita = @c4 AND desenlace_consulta = 'incomplete' AND folio_receta IS NULL AND ip_cliente = @ip AND tipo_actor = 'doctor') = 1
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c4) THEN 1 ELSE 0 END;
EXEC #verificar N'Declarar: receta incompleta, cita en 8, caso abierto con su receta, bitacora y historial con IP, sin reembolso (D-79)', @ok, N'la declaracion no quedo como se esperaba';
SET @sql = N'UPDATE dbo.receta SET hallazgos = N''x'' WHERE id_cita = ' + CAST(@c4 AS nvarchar(12)) + N';';
EXEC #t N'Declarar: la receta incompleta no se actualiza (51150)', @sql, 51150;
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f4, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f4), N''', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 31, @i4), 126), N''';');
EXEC #t N'Declarar: despues de declarada no se guarda (51143)', @sql, 51143;
-- Lo guardado de una incompleta lo lee solo su doctor xd
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_consulta_con_referencia @folio_cita = ''', @f4, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 32, @i4), 126), N''';');
EXEC #t N'Declarar (D-42): el doctor lee lo guardado de la incompleta', @sql, 0;

-- Recepcion declara una consulta iniciada el mismo dia local xd
EXEC #mk_pac @run, 5, '1993-03-03', 0, @p5 OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 5, 2, @doc, @e_mge, @room, @s0, 1, @rec, @p5, @c5 OUTPUT, @f5 OUTPUT, @i5 OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f5, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @i5, 126), N''';');
EXEC #t N'Declarar (recepcion): se inicia la consulta', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_consultas_en_curso_recepcion WHERE folio = @f5 AND startedAt = @i5) THEN 1 ELSE 0 END;
EXEC #verificar N'Recepcion: la vista de consultas en curso muestra la consulta (sin contenido clinico)', @ok, N'la vista no la muestra';
SET @sql = CONCAT(N'EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = ''', @f5, N''', @id_cuenta = ', @rec, N', @tipo = ''receptionist'', @motivo = N''El doctor no puede atender'', @atencion = ''none'', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(hour, 5, @i5), 126), N''';');
EXEC #t N'Declarar (D-92): recepcion declara Sin atencion una consulta iniciada el mismo dia, con la receta en curso', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @c5 AND tipo_declara = 'receptionist' AND id_cuenta_apertura = @rec AND atencion_brindada = 'none' AND id_receta IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c5 AND id_estado_cita = 8)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta WHERE id_cita = @c5 AND tipo_actor = 'receptionist' AND desenlace_consulta = 'incomplete' AND ip_cliente = @ip) THEN 1 ELSE 0 END;
EXEC #verificar N'Declarar (D-92): el caso guarda sin atencion y la receta en curso, la cita queda en 8 y el historial lleva al actor recepcion', @ok, N'la declaracion de recepcion no quedo como se esperaba';

SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c5 AND estado = 'incomplete') THEN 1 ELSE 0 END;
EXEC #verificar N'Declarar (D-92): la receta de la consulta declarada Sin atencion queda incompleta y se conserva', @ok, N'la receta no quedo incompleta';

-- D-92: la atencion parcial ya no se ata a una receta: una declaracion Parcial sin receta es valida (la CK que lo exigia se reemplazo) xd
DECLARE @pz int, @cz int, @fz varchar(20), @iz datetime2(3);
EXEC #mk_pac @run, 30, '1996-06-06', 0, @pz OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 30, 2, @doc, @e_mge, @room, @s0, 1, @rec, @pz, @cz OUTPUT, @fz OUTPUT, @iz OUTPUT;
SET @sql = CONCAT(N'DECLARE @i int; BEGIN TRANSACTION; EXEC dbo.usp_candados_consulta @folio_cita = ''', @fz, N''', @id_doctor = ', @doc,
    N', @id_cita = @i OUTPUT; EXEC dbo.usp_marcar_consulta_incompleta @id_cita = @i, @tipo_declara = ''system'', @id_cuenta = NULL, @motivo = N''Prueba D-92'', @atencion = ''partial'', @ip_cliente = NULL, @ref = ''',
    CONVERT(varchar(30), DATEADD(minute, 10, @iz), 126), N'''; COMMIT TRANSACTION;');
EXEC #t N'Declarar (D-92): Atencion parcial sin receta es valida', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @cz AND atencion_brindada = 'partial' AND id_receta IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cz AND id_estado_cita = 8) THEN 1 ELSE 0 END;
EXEC #verificar N'Declarar (D-92): el caso queda con atencion parcial y sin receta', @ok, N'el caso no quedo como se esperaba';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_caso_seguimiento_consulta_atencion_parcial_con_receta') THEN 1 ELSE 0 END;
EXEC #verificar N'Declarar (D-92): la CK que ataba la atencion parcial a la receta ya no existe', @ok, N'la CK sigue';

-- ===== Ventana clinica de 24 h (D-57; P-05 y Q-8 PROVISIONALES) xd
-- El limite exacto ya esta fuera: antes pasa, en W da 51144 y marca la consulta (sistema, atencion parcial) xd
EXEC #mk_pac @run, 6, '1994-04-04', 0, @p6 OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 6, 2, @doc, @e_mge, @room, @s0, 1, @rec, @p6, @c6 OUTPUT, @f6 OUTPUT, @i6 OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @f6, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @i6, 126), N''';');
EXEC #t N'Ventana: se inicia la consulta', @sql, 0;
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f6);
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f6, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @diagnostico = N''D'', @tratamiento = N''T'', @duracion = N''5 días'', @desenlace = N''O'', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''',
    CONVERT(varchar(30), DATEADD(millisecond, -1, DATEADD(hour, 24, @i6)), 126), N''';');
EXEC #t N'Ventana (P-05): guardar 1 ms antes de las 24 h exactas pasa', @sql, 0;
-- A las 3 h de la cita (despues de su fin) todavia se guarda y se cierra normal: por cerrar (M5-14) xd
SET @ok = CASE WHEN (SELECT toClose FROM (SELECT CAST(CASE WHEN DATEADD(hour, 3, @i6) >= c.fecha_fin THEN 1 ELSE 0 END AS bit) AS toClose FROM dbo.cita c WHERE c.id_cita = @c6) AS x) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Ventana: pasadas las 2 h de la cita la consulta se considera por cerrar (aun abierta)', @ok, N'no hay por cerrar';
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @f6);
SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @f6, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(hour, 24, @i6), 126), N''';');
EXEC #t N'Ventana (P-05): guardar en las 24 h exactas da 51144', @sql, 51144;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @c6 AND estado = 'incomplete')
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c6 AND id_estado_cita = 8)
                AND EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @c6 AND tipo_declara = 'system' AND id_cuenta_apertura IS NULL AND atencion_brindada = 'partial' AND id_receta IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c6 AND id_estado_cita_nuevo = 8 AND tipo_actor = 'system' AND id_cuenta_actor IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta WHERE id_cita = @c6 AND desenlace_consulta = 'incomplete' AND tipo_actor = 'system') THEN 1 ELSE 0 END;
EXEC #verificar N'Ventana: el rechazo en las 24 h exactas deja la consulta incompleta, la cita en 8 y un caso del sistema con atencion parcial (se confirma antes de rechazar)', @ok, N'la ventana no marco la consulta';
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @f6, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(hour, 25, @i6), 126), N''';');
EXEC #t N'Ventana: un cierre posterior da 51143', @sql, 51143;

-- Barrido interno: lo que ya cerro la ventana (receta en curso, o llegada sin consulta, Q-8) se marca; lo cerrado o con ventana abierta no xd
DECLARE @pa int, @ca int, @fa varchar(20), @ia datetime2(3), @pb int, @cb int, @fb varchar(20), @ib datetime2(3), @pd int, @cd int, @fd varchar(20), @id_ datetime2(3), @marc int, @pg int, @cg int, @fg varchar(20), @ig datetime2(3);
EXEC #mk_pac @run, 7, '1995-05-05', 0, @pa OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 7, 2, @doc, @e_mge, @room, @s0, 1, @rec, @pa, @ca OUTPUT, @fa OUTPUT, @ia OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @fa, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @ia, 126), N''';');
EXEC #t N'Barrido: se inicia una consulta que se dejara abierta', @sql, 0;
EXEC #mk_pac @run, 8, '1995-05-06', 0, @pb OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 8, 2, @doc, @e_mge, @room, @s0, 1, @rec, @pb, @cb OUTPUT, @fb OUTPUT, @ib OUTPUT;  -- llegada sin consulta iniciada (Q-8)
EXEC #mk_pac @run, 9, '1995-05-07', 0, @pg OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 9, 2, @doc, @e_mge, @room, @s0, 0, @rec, @pg, @cg OUTPUT, @fg OUTPUT, @ig OUTPUT;  -- sin llegada: es de la inasistencia, no de este barrido
-- Antes de las 24 h exactas del primero no marca ninguna de las tres xd
SET @r = DATEADD(millisecond, -1, DATEADD(hour, 24, @ia));
EXEC dbo.usp_barrer_ventana_clinica @fecha_referencia = @r, @marcadas = @marc OUTPUT;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @ca AND id_estado_cita = 2) AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cb AND id_estado_cita = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido (P-05): 1 ms antes de las 24 h exactas no marca nada', @ok, N'marco antes de tiempo';
-- En W marca la consulta en curso (parcial) y la llegada sin consulta (sin atencion, Q-8); no toca la cita sin llegada ni las cerradas xd
SET @r = DATEADD(hour, 24, @ib);
EXEC dbo.usp_barrer_ventana_clinica @fecha_referencia = @r, @marcadas = @marc OUTPUT;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @ca AND id_estado_cita = 8) AND EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @ca AND estado = 'incomplete')
                AND EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @ca AND tipo_declara = 'system' AND atencion_brindada = 'partial' AND id_receta IS NOT NULL AND fecha_apertura = @r) THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido: marca la consulta en curso con atencion parcial y su caso del sistema', @ok, N'no marco la consulta en curso';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cb AND id_estado_cita = 8) AND NOT EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @cb)
                AND EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @cb AND tipo_declara = 'system' AND atencion_brindada = 'none' AND id_receta IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido (Q-8): una llegada sin consulta iniciada pasa a atencion incompleta sin atencion brindada', @ok, N'no marco la llegada sin consulta';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cg AND id_estado_cita = 2) AND NOT EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @cg)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c2 AND id_estado_cita = 6) THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido: no toca la cita sin llegada ni la cerrada', @ok, N'toco una cita que no debia';
SET @ok = CASE WHEN @marc >= 2 AND (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE id_cita IN (@ca, @cb) AND desenlace_consulta = 'incomplete' AND tipo_actor = 'system') = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido: el contador y una fila de historial del sistema por cada marcada', @ok, N'el barrido no marco dos o mas citas';
EXEC dbo.usp_barrer_ventana_clinica @fecha_referencia = @r, @marcadas = @marc OUTPUT;
SET @ok = CASE WHEN @marc = 0 AND @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido: una segunda corrida marca cero', @ok, N'marco de nuevo';
-- Leer una consulta cuya ventana cerro tambien la marca xd
UPDATE dbo.cita SET id_estado_cita = 2 WHERE id_cita = @cg AND 1 = 0;
DECLARE @ph int, @ch int, @fh varchar(20), @ih datetime2(3);
EXEC #mk_pac @run, 10, '1995-05-08', 0, @ph OUTPUT, @pc OUTPUT;
EXEC #nueva @run, 10, 2, @doc, @e_mge, @room, @s0, 1, @rec, @ph, @ch OUTPUT, @fh OUTPUT, @ih OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @fh, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @ih, 126), N''';');
EXEC #t N'Ventana (lectura): se inicia una consulta', @sql, 0;
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_consulta_con_referencia @folio_cita = ''', @fh, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(hour, 30, @ih), 126), N''';');
EXEC #t N'Ventana (lectura): leerla con la ventana cerrada da 51144 y la deja incompleta', @sql, 51144;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @ch AND id_estado_cita = 8) THEN 1 ELSE 0 END;
EXEC #verificar N'Ventana (lectura): la cita quedo en 8', @ok, N'la lectura no marco la consulta';

-- ===== Lecturas del paciente o del tutor de su menor (RN-67) xd
-- El paciente con cuenta (@p), otro paciente con cuenta, un menor con tutor activo y un tutor con vinculo inactivo xd
DECLARE @pp int, @cpp int, @cp_pp int, @pq int, @cpq int, @pm int, @cpm int, @tut int, @cta_tut int, @tut2 int, @cta_tut2 int, @pm2 int, @cpm2 int;
DECLARE @cm int, @fm varchar(20), @im datetime2(3), @cm2 int, @fm2 varchar(20), @im2 datetime2(3), @fcm varchar(20);
EXEC #mk_pac @run, 11, '1980-01-01', 1, @pp OUTPUT, @cpp OUTPUT;
EXEC #mk_pac @run, 12, '1981-01-01', 1, @pq OUTPUT, @cpq OUTPUT;
EXEC #mk_pac @run, 13, '2016-06-06', 0, @pm OUTPUT, @cpm OUTPUT;
EXEC #mk_pac @run, 14, '2016-07-07', 0, @pm2 OUTPUT, @cpm2 OUTPUT;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'pcntut' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta_tut = SCOPE_IDENTITY();
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento) VALUES (@cta_tut, N'Prueba', N'TutorCons' + CAST(@run AS nvarchar(4)), '1985-01-01');
SET @tut = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pm, @tut, N'Madre', @rec);
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'pcntut2' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta_tut2 = SCOPE_IDENTITY();
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento) VALUES (@cta_tut2, N'Prueba', N'TutorDosCons' + CAST(@run AS nvarchar(4)), '1985-02-02');
SET @tut2 = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pm2, @tut2, N'Padre', @rec);
UPDATE dbo.paciente_tutor SET activo = 0, fecha_desvinculacion = SYSUTCDATETIME(), id_cuenta_desvincula = @rec, motivo_fin = 'unlinked' WHERE id_paciente = @pm2 AND id_tutor = @tut2;

-- Citas cerradas para el paciente adulto y para el menor, y una en curso xd
DECLARE @cpa int, @fpa varchar(20), @ipa datetime2(3), @fcp varchar(20), @cpb int, @fpb varchar(20), @ipb datetime2(3), @fcpb varchar(20);
EXEC #nueva @run, 11, 2, @doc, @e_mge, @room, @s0, 1, @rec, @pp, @cpa OUTPUT, @fpa OUTPUT, @ipa OUTPUT;
EXEC #nueva @run, 12, 2, @doc2, @e_mge, @room2, @s0, 1, @rec, @pm, @cm OUTPUT, @fm OUTPUT, @im OUTPUT;
EXEC #nueva @run, 13, 2, @doc2, @e_mge, @room2, @s0, 1, @rec, @pm2, @cm2 OUTPUT, @fm2 OUTPUT, @im2 OUTPUT;
EXEC #nueva @run, 14, 2, @doc, @e_mge, @room, @s0, 1, @rec, @pq, @cpb OUTPUT, @fpb OUTPUT, @ipb OUTPUT;
-- Cierre de las cuatro con una sola rutina: iniciar, guardar y cerrar xd
DECLARE @k int = 1, @fx varchar(20), @ix datetime2(3), @cx int, @ctx int, @rvx varchar(18);
WHILE @k <= 4
BEGIN
    SELECT @fx = CASE @k WHEN 1 THEN @fpa WHEN 2 THEN @fm WHEN 3 THEN @fm2 ELSE @fpb END,
           @ix = CASE @k WHEN 1 THEN @ipa WHEN 2 THEN @im WHEN 3 THEN @im2 ELSE @ipb END,
           @ctx = CASE @k WHEN 1 THEN @cta_doc WHEN 2 THEN @cta_doc2 WHEN 3 THEN @cta_doc2 ELSE @cta_doc END;
    IF @k = 4
    BEGIN
        -- La cuarta se deja en curso (receta no emitida) xd
        SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @fx, N''', @id_cuenta_doctor = ', @ctx, N', @fecha_referencia = ''', CONVERT(varchar(30), @ix, 126), N''';');
        EXEC #t N'Paciente: se inicia una consulta que queda en curso', @sql, 0;
    END
    ELSE
    BEGIN
        SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @fx, N''', @id_cuenta_doctor = ', @ctx, N', @fecha_referencia = ''', CONVERT(varchar(30), @ix, 126), N''';');
        EXEC #t N'Paciente: se inicia una consulta', @sql, 0;
        SET @rvx = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @fx);
        SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @fx, N''', @id_cuenta_doctor = ', @ctx, N', @revision = ''', @rvx, N''', @diagnostico = N''Diagnóstico ', @k, N''', @tratamiento = N''Tratamiento'', @duracion = N''5 días'', @desenlace = N''Alta'', @observaciones = N''Observación'', @medicamentos = N''',
            REPLACE(@meds1, N'''', N''''''), N''', @servicios = N''[]'', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 10, @ix), 126), N''';');
        EXEC #t N'Paciente: se guarda', @sql, 0;
        SET @rvx = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @fx);
        SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @fx, N''', @id_cuenta_doctor = ', @ctx, N', @revision = ''', @rvx, N''', @ip_cliente = ''', @ip, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 20, @ix), 126), N''';');
        EXEC #t N'Paciente: se cierra', @sql, 0;
    END;
    SET @k += 1;
END;
SET @fcp = (SELECT folio FROM dbo.receta WHERE id_cita = @cpa);
SET @fcm = (SELECT folio FROM dbo.receta WHERE id_cita = @cm);

-- D-142: el portal del paciente ya no lee recetas (se retiraron las dos lecturas); el medico sigue leyendo las que emitio xd
SET @ok = CASE WHEN OBJECT_ID(N'dbo.usp_listar_recetas_paciente', N'P') IS NULL AND OBJECT_ID(N'dbo.usp_obtener_receta_paciente', N'P') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-142: las lecturas de recetas del paciente ya no existen', @ok, N'sigue alguna lectura del paciente';
SET @ok = CASE WHEN OBJECT_ID(N'dbo.adenda_receta', N'U') IS NULL AND NOT EXISTS (SELECT 1 FROM sys.objects WHERE name IN (N'fk_adenda_receta_id_receta', N'fk_adenda_receta_id_doctor', N'pk_adenda_receta', N'df_adenda_receta_fecha_creacion')) THEN 1 ELSE 0 END;
EXEC #verificar N'D-120: la tabla adenda_receta ya no existe ni deja restricciones', @ok, N'sigue la tabla de adendas';
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_receta_doctor @identificador_doctor = ''', @id_doc2, N''', @folio = ''', @fcm, N''';');
EXEC #t N'D-142: el doctor sigue leyendo la receta del menor que el emitio', @sql, 0;

-- ===== Rubrica 3P: recetas emitidas de un medico por cedula o nombre completo, solo objeto SQL (sin GRANT ni ruta) xd
-- @doc cerro: @c2 (1 medicamento: Naproxeno), @c3 (sin medicamentos) y @cpa (2 medicamentos); @cpb esta en curso y no cuenta xd
SET @sql = CONCAT(N'DELETE FROM #mis; INSERT INTO #mis EXEC dbo.usp_recetas_emitidas_medico @cedula = ''', (SELECT cedula_profesional FROM dbo.doctor WHERE id_doctor = @doc), N''';');
EXEC #t N'Rubrica 3P: por la cedula profesional', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #mis) = 4
                AND (SELECT COUNT(DISTINCT prescriptionFolio) FROM #mis) = 3
                AND (SELECT COUNT(*) FROM #mis WHERE medication IS NULL) = 1
                AND EXISTS (SELECT 1 FROM #mis WHERE prescriptionFolio = @fol AND appointmentFolio = @f2 AND medication = N'Naproxeno 500 mg' AND lineNumber = 1 AND diagnosis = N'Lumbalgia mecánica' AND treatmentDuration = N'5 días'
                            AND doctor = dbo.fn_nombre_doctor(@doc) AND patientAgeYears = 37
                            AND issuedAt = (SELECT dbo.fn_hora_local(fecha_emision) FROM dbo.receta WHERE folio = @fol))
                AND NOT EXISTS (SELECT 1 FROM #mis WHERE prescriptionFolio = @fcm OR prescriptionFolio = (SELECT folio FROM dbo.receta WHERE id_cita = @cpb)) THEN 1 ELSE 0 END;
EXEC #verificar N'Rubrica 3P: una fila por medicamento (4 filas de 3 recetas, una sin medicamento), datos congelados, sin las de otro doctor ni las que estan en curso', @ok, N'la lista del doctor no coincide';
SET @sql = CONCAT(N'DELETE FROM #mis; INSERT INTO #mis EXEC dbo.usp_recetas_emitidas_medico @nombre_completo = N''', dbo.fn_nombre_doctor(@doc), N''';');
EXEC #t N'Rubrica 3P: por el nombre completo con titulo', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #mis) = 4 THEN 1 ELSE 0 END;
EXEC #verificar N'Rubrica 3P: el nombre con titulo devuelve las mismas 4 filas', @ok, N'el nombre no coincide';
SET @sql = CONCAT(N'DELETE FROM #mis; INSERT INTO #mis EXEC dbo.usp_recetas_emitidas_medico @nombre_completo = N''', (SELECT nombre + N' ' + apellido_paterno FROM dbo.empleado WHERE id_empleado = @doc), N''';');
EXEC #t N'Rubrica 3P: por el nombre completo sin titulo', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #mis) = 4 THEN 1 ELSE 0 END;
EXEC #verificar N'Rubrica 3P: el nombre sin titulo devuelve las mismas 4 filas', @ok, N'el nombre sin titulo no coincide';
EXEC #t N'Rubrica 3P: sin nombre ni cedula da 51009', N'EXEC dbo.usp_recetas_emitidas_medico @cedula = NULL, @nombre_completo = NULL;', 51009;
EXEC #t N'Rubrica 3P: un medico desconocido no devuelve filas', N'DELETE FROM #mis; INSERT INTO #mis EXEC dbo.usp_recetas_emitidas_medico @cedula = ''NO-EXISTE''; IF EXISTS (SELECT 1 FROM #mis) THROW 50001, N''hay filas'', 1;', 0;
-- Sobre los datos de prueba de 007: el doctor con mas recetas emitidas; las filas coinciden con sus recetas y sus lineas xd
DECLARE @ced_007 varchar(20) = (SELECT TOP (1) r.cedula_doctor_congelada FROM dbo.receta AS r WHERE r.estado = 'issued' AND r.folio LIKE 'RCT-%' GROUP BY r.cedula_doctor_congelada ORDER BY COUNT(*) DESC, r.cedula_doctor_congelada);
SET @sql = CONCAT(N'DELETE FROM #mis; INSERT INTO #mis EXEC dbo.usp_recetas_emitidas_medico @cedula = ''', @ced_007, N''';');
EXEC #t N'Rubrica 3P (007): las recetas emitidas del doctor con mas recetas en los datos de prueba', @sql, 0;
SET @ok = CASE WHEN @ced_007 IS NOT NULL
                AND (SELECT COUNT(DISTINCT prescriptionFolio) FROM #mis) = (SELECT COUNT(*) FROM dbo.receta WHERE estado = 'issued' AND cedula_doctor_congelada = @ced_007)
                AND (SELECT COUNT(*) FROM #mis) = (SELECT COUNT(*) FROM dbo.receta r LEFT JOIN dbo.partida_receta pr ON pr.id_receta = r.id_receta WHERE r.estado = 'issued' AND r.cedula_doctor_congelada = @ced_007)
                AND NOT EXISTS (SELECT 1 FROM #mis WHERE doctorLicense <> @ced_007 OR diagnosis IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Rubrica 3P (007): una fila por medicamento y una por receta sin medicamentos, solo emitidas y todas del doctor', @ok, N'las filas no coinciden con las recetas de 007';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.receta WHERE estado = 'issued' AND folio LIKE 'RCT-%' AND duracion_tratamiento = N'Según indicación médica') THEN 1 ELSE 0 END;
EXEC #verificar N'D-112: las recetas de 007 reciben una duracion neutral (dato de prueba)', @ok, N'las recetas de 007 no tienen la duracion de relleno';
-- El doctor lee su receta por el folio de la cita xd
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_receta_doctor @identificador_doctor = ''', @id_doc, N''', @folio = ''', @f2, N''';');
EXEC #t N'Lectura del doctor: la receta final por el folio de la cita', @sql, 0;
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_receta_doctor @identificador_doctor = ''', @id_doc, N''', @folio = ''', @fm, N''';');
EXEC #t N'Lectura del doctor: no lee la receta de otro (51147)', @sql, 51147;
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_receta_doctor @identificador_doctor = ''', @id_doc, N''', @folio = ''', @fpb, N''';');
EXEC #t N'Lectura del doctor: no lee una consulta en curso como receta (51147)', @sql, 51147;

-- ===== Permisos de la aplicacion: solo procedimientos publicos y la vista (RN-67, D-42) xd
INSERT INTO #cfg (usuario)
SELECT TOP (1) m.name
FROM sys.database_role_members AS rm
JOIN sys.database_principals AS ro ON ro.principal_id = rm.role_principal_id AND ro.name = N'rol_portal_paciente'
JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id AND m.type = 'S'
ORDER BY m.name;
IF EXISTS (SELECT 1 FROM #cfg WHERE usuario IS NOT NULL)
BEGIN
    EXEC #como_app N'Permisos: la aplicacion no lee receta (229)', N'SELECT COUNT(*) FROM dbo.receta;', 229;
    EXEC #como_app N'Permisos: la aplicacion no lee las lineas de la receta (229)', N'SELECT COUNT(*) FROM dbo.partida_receta;', 229;
    EXEC #como_app N'Permisos: la aplicacion no actualiza receta (229)', N'UPDATE dbo.receta SET observaciones = N''x'' WHERE id_receta = 0;', 229;
    EXEC #como_app N'Permisos: la aplicacion no actualiza el historial (229)', N'UPDATE dbo.bitacora_historial_consulta SET ip_cliente = NULL WHERE id_bitacora_historial_consulta = 0;', 229;
    EXEC #como_app N'Permisos: la aplicacion no borra la bitacora de estados (229)', N'DELETE FROM dbo.bitacora_estado_cita WHERE id_bitacora_estado_cita = 0;', 229;
    EXEC #como_app N'Permisos: la aplicacion no ejecuta el procedimiento interno de inicio (229)', N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''x'', @id_cuenta_doctor = 1;', 229;
    EXEC #como_app N'Permisos: la aplicacion no ejecuta el marcador interno (229)', N'EXEC dbo.usp_marcar_consulta_incompleta @id_cita = 1, @tipo_declara = ''system'', @id_cuenta = NULL, @motivo = N''x'', @atencion = ''none'', @ip_cliente = NULL, @ref = ''2027-01-01'';', 229;
    EXEC #como_app N'Permisos: la aplicacion no ejecuta el barrido interno (229)', N'EXEC dbo.usp_barrer_ventana_clinica;', 229;
    EXEC #como_app N'Permisos (rubrica 3P): la aplicacion no ejecuta la lectura de SQL Server (229)', N'EXEC dbo.usp_recetas_emitidas_medico @cedula = ''x'';', 229;
    EXEC #como_app N'Permisos: la aplicacion ejecuta el inicio publico (51022: llega al procedimiento)', N'EXEC dbo.usp_iniciar_consulta @folio_cita = ''CIT-2027-000001'', @identificador_doctor = ''DOC-ZZZ-00000'';', 51022;
    EXEC #como_app N'Permisos: la aplicacion ejecuta la lista de consultas en curso de recepcion', N'SELECT COUNT(*) FROM dbo.vw_consultas_en_curso_recepcion;', 0;
    SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.vw_consultas_en_curso_recepcion')
                                    AND name IN (N'findings', N'diagnosis', N'treatment', N'observations', N'outcome', N'medications', N'hallazgos', N'diagnostico', N'tratamiento', N'observaciones'))
                   THEN 1 ELSE 0 END;
    EXEC #verificar N'Permisos (RN-31, D-42): la vista de recepcion no expone contenido clinico', @ok, N'la vista trae columnas clinicas';
END
ELSE
    EXEC #verificar N'Permisos: hay un usuario de la aplicacion en rol_portal_paciente para comprobar los permisos', 0, N'sin usuario de la aplicacion en rol_portal_paciente; las comprobaciones de permisos no corrieron';

-- ===== Resumen xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
