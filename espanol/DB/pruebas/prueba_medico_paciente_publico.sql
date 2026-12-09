/*
  prueba_medico_paciente_publico.sql xd
  Prueba autocontenida de 041_medico_paciente_publico.sql (bloque 4: medico, paciente y rutas publicas; D-24, D-57, D-68, D-79, D-114, D-120, D-121, D-122, D-137, D-139, D-142, D-150):
  perfil y expediente del medico, resultado de servicio, alergias de la consulta, caso incompleto, reembolso de la consulta incompleta, cuenta propia, pago publico por folio y linea de captura,
  "Active su cuenta" del exmenor, portal habilitado por recepcion y permisos de la aplicacion. Los casos 2 y 5 de la especificacion (recetas y bitacora del medico) son de 038 y los prueba prueba_rubrica_3p.sql xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces. Las fechas son fijas (referencias explicitas), salvo los envoltorios y el pago publico, que usan el reloj real xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_medico_paciente_publico.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. No desactiva disparadores ni borra filas de bitacora xd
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

CREATE TABLE #res (caso nvarchar(250) NOT NULL, ok bit NOT NULL);
CREATE TABLE #cfg (usuario sysname NULL);
CREATE TABLE #e1 (patientId int, fullName nvarchar(300), birthDate date, age int, gender varchar(30), bloodType varchar(10), allergyState varchar(20), accessUntil datetime2(3));
CREATE TABLE #e2 (kind varchar(12), [description] nvarchar(300), [source] nvarchar(100), recordedAt datetime2(3), active bit);
CREATE TABLE #e3 (appointmentFolio varchar(20), startAt datetime2(3), specialty nvarchar(100), doctor nvarchar(300), prescriptionFolio varchar(20), diagnosis nvarchar(max), [status] nvarchar(60), statusCode int);
CREATE TABLE #e4 (requestId int, reservationFolio varchar(20), [service] nvarchar(200), laboratory nvarchar(200), startAt datetime2(3), generatedAt datetime2(3), [version] int, summary nvarchar(600), isSimulated bit);
CREATE TABLE #p1 (identifier varchar(30), fullName nvarchar(300), specialty nvarchar(100), license varchar(30), curp varchar(30), employeeNumber varchar(30), hiredOn varchar(12), seesMinors bit,
                  email nvarchar(254), phone varchar(30), specialtyId int);
CREATE TABLE #p2 ([weekday] int, weekdayName nvarchar(30), shift nvarchar(30), startTime nvarchar(20), endTime nvarchar(20), roomCode nvarchar(30), validFrom nvarchar(20), validTo nvarchar(20),
                  isCurrent bit, blockId int, roomId int, isFuture bit);
CREATE TABLE #sr (requestId int, folio varchar(20), [service] nvarchar(200), laboratory nvarchar(200), technician nvarchar(300), startAt datetime2(3), endAt datetime2(3), arrivedAt datetime2(3),
                  generatedAt datetime2(3), [version] int, summary nvarchar(600), isSimulated bit, reportReference nvarchar(300), chartData nvarchar(max));
CREATE TABLE #ci (folio varchar(20), declaredBy varchar(20), declaredByName nvarchar(300), declaredAt datetime2(3), reason nvarchar(400), careProvided varchar(20), caseState varchar(30));
CREATE TABLE #rf (folio varchar(20), caseState varchar(30), choice varchar(20), choiceAt datetime2(3), refundAmount decimal(12,2), refundState varchar(20), replayed bit);
CREATE TABLE #pg (folio varchar(20), outcome varchar(20), appointmentStatus nvarchar(60), paymentState varchar(30), amount decimal(12,2), paidAt datetime2(3), transactionId nvarchar(100),
                  refundAmount decimal(12,2), refundState varchar(20), replayed bit);
CREATE TABLE #pl (amount decimal(12,2), currency char(3), paymentDeadline datetime2(3), [status] varchar(10));
CREATE TABLE #xm (outcome varchar(14), fullName nvarchar(300), birthDate date);
CREATE TABLE #ac (accountId int, patientId int);
CREATE TABLE #pt (patientId int, accountId int, fullName nvarchar(300));
CREATE TABLE #cp (accountId int, patientId int, fullName nvarchar(300), birthDate date, curp varchar(30), loginEmail nvarchar(254), contactEmail nvarchar(254), phone varchar(30));
CREATE TABLE #ms (n int IDENTITY(1,1) NOT NULL, numero int, mensaje nvarchar(2048));
GO

CREATE PROCEDURE #verificar @caso nvarchar(250), @cond bit, @detalle nvarchar(300) = N''
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO #res (caso, ok) VALUES (@caso, ISNULL(@cond, 0));
    IF ISNULL(@cond, 0) = 1 PRINT N'OK  ' + @caso;
    ELSE PRINT N'FALLA ' + @caso + N': ' + @detalle;
END;
GO

CREATE PROCEDURE #comparar @caso nvarchar(250), @n int, @msg nvarchar(2048), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Ejecuta una sentencia y compara el numero de error (0 = exito); guarda numero y mensaje en #ms; una transaccion abierta despues cuenta como falla xd
CREATE PROCEDURE #t @caso nvarchar(250), @sql nvarchar(max), @esperado int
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
    INSERT INTO #ms (numero, mensaje) VALUES (@n, @msg);
    IF @n <> @esperado PRINT CONCAT(N'  SQL: ', REPLACE(REPLACE(LEFT(@sql, 400), CHAR(13), N'~'), CHAR(10), N'|'));
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Evalua una condicion SQL (puede nombrar las tablas temporales #e1 a #xm) y la registra; un error al evaluarla cuenta como falla xd
CREATE PROCEDURE #q @caso nvarchar(250), @cond nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ok bit = 0, @det nvarchar(300) = N'la condicion no se cumplio', @sql nvarchar(max) = N'SET @r = CASE WHEN ' + @cond + N' THEN 1 ELSE 0 END;';
    BEGIN TRY
        EXEC sys.sp_executesql @sql, N'@r bit OUTPUT', @r = @ok OUTPUT;
    END TRY
    BEGIN CATCH
        SET @ok = 0;
        SET @det = LEFT(ERROR_MESSAGE(), 280);
    END CATCH;
    IF ISNULL(@ok, 0) = 0 PRINT CONCAT(N'  COND: ', LEFT(@cond, 400));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Ejecuta una sentencia como el usuario de la aplicacion (el de #cfg) xd
CREATE PROCEDURE #como_app @caso nvarchar(250), @sql nvarchar(max), @esperado int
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

-- Cuenta de personal de prueba (doctor con su registro, recepcionista o cajero); el identificador y el empleado llevan la corrida xd
CREATE PROCEDURE #mk_pers
    @run int, @k int, @rol varchar(20), @esp smallint, @id int OUTPUT, @cta int OUTPUT, @ident varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @kk varchar(2) = RIGHT('0' + CAST(@k AS varchar(2)), 2);
    SET @ident = CASE @rol WHEN 'doctor' THEN 'DOC-PMP-' WHEN 'receptionist' THEN 'REC-' ELSE 'CAJ-' END + CAST(60000 + (@run - 1000) * 4 + @k AS varchar(5));
    INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena, activo)
    VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = @rol), @ident, 'x', 1);
    SET @cta = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES (@cta, 'PMP-' + CAST(@run AS varchar(4)) + '-' + @kk, N'Prueba', N'MedicoPaciente' + @kk + N'x' + CAST(@run AS nvarchar(4)),
            'PMPS' + CAST(@run AS char(4)) + @kk + 'HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    IF @rol = 'doctor'
    BEGIN
        INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo)
        VALUES (@id, 'PMP' + CAST(@run AS varchar(4)) + @kk, @esp, @esp, 1, 1);
        UPDATE dbo.empleado SET correo_contacto = N'doc' + @kk + N'x' + CAST(@run AS nvarchar(4)) + N'@prueba.local', telefono = '5550001111' WHERE id_empleado = @id;
    END;
END;
GO

-- Paciente con o sin cuenta; con CURP propia si se da (la cuenta exige CURP) xd
CREATE PROCEDURE #mk_pac @run int, @k int, @nac date, @conta bit, @id int OUTPUT, @cta int OUTPUT, @curp char(18) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @kk varchar(3) = CAST(@k AS varchar(3));
    SET @cta = NULL;
    SET @curp = ISNULL(@curp, CASE WHEN @conta = 1 THEN 'PMPP' + RIGHT('000000' + CAST(@run * 100 + @k AS varchar(8)), 6) + 'HABCDEA0' END);
    IF @conta = 1
    BEGIN
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
        VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'pmp' + @kk + 'x' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
        SET @cta = SCOPE_IDENTITY();
    END;
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
    VALUES (@cta, N'Prueba', N'PacienteMP' + @kk + N'x' + CAST(@run AS nvarchar(4)), @nac, @curp);
    SET @id = SCOPE_IDENTITY();
END;
GO

-- Tutor con cuenta y vinculo con el paciente (activo o terminado) xd
CREATE PROCEDURE #mk_tutor @run int, @k int, @id_pac int, @id_rec int, @activo bit, @cta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sfx varchar(30) = 'tmp' + CAST(@k AS varchar(3)) + 'x' + CAST(@run AS varchar(6)), @id_tutor int;
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, @sfx + '@prueba.local', 'x');
    SET @cta = SCOPE_IDENTITY();
    INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento) VALUES (@cta, N'Prueba', N'TutorMP' + @sfx, '1980-01-01');
    SET @id_tutor = SCOPE_IDENTITY();
    INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula, fecha_vinculacion, activo, fecha_desvinculacion, id_cuenta_desvincula, motivo_fin)
    VALUES (@id_pac, @id_tutor, N'Madre', @id_rec, '2020-01-01', @activo, CASE WHEN @activo = 0 THEN '2024-01-01' END, CASE WHEN @activo = 0 THEN @id_rec END, CASE WHEN @activo = 0 THEN 'unlinked' END);
END;
GO

-- Cita de prueba en el estado indicado: inicio = @base mas 30 minutos por @n; @llegada registra la llegada 5 minutos antes xd
CREATE PROCEDURE #nueva
    @run int, @n int, @estado tinyint, @doc int, @esp smallint, @room smallint, @base datetime2(3), @llegada bit, @rec int, @pac int,
    @cita int OUTPUT, @folio varchar(20) OUTPUT, @inicio datetime2(3) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @creacion datetime2(3), @turno tinyint = (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning');
    DECLARE @pol smallint = (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC);
    SET @inicio = DATEADD(minute, 30 * @n, @base);
    SET @creacion = DATEADD(day, -5, @inicio);
    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    SELECT @folio, @pac, @doc, @esp, @room, @turno, @pol, @estado, @inicio, DATEADD(minute, 120, @inicio), e.precio_consulta,
           DATEADD(hour, 8, @creacion), @rec, @creacion
    FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp;
    SET @cita = SCOPE_IDENTITY();
    IF @llegada = 1
        INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad) VALUES (@cita, @rec, DATEADD(minute, -5, @inicio), 'ine');
END;
GO

-- Linea de captura y pago de una cita ya creada, como en prueba_pagos_en_linea: @lin es issued, paid, expired o canceled; el vencimiento es el de la cita xd
CREATE PROCEDURE #linea @cita int, @lin varchar(10), @creacion datetime2(3), @codigo char(20) OUTPUT, @monto decimal(12,2) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @lc int, @ev bigint;
    SELECT @monto = c.precio FROM dbo.cita AS c WHERE c.id_cita = @cita;
    SET @codigo = '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19);
    INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
    VALUES (@cita, @codigo, @monto, @creacion, DATEADD(hour, 8, @creacion), @lin);
    SET @lc = SCOPE_IDENTITY();
    IF @lin = 'paid'
    BEGIN
        INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
        VALUES (@lc, 'pmp-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @creacion, @creacion);
        SET @ev = SCOPE_IDENTITY();
        INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
        VALUES (@lc, @ev, 'PMP-' + CAST(NEWID() AS varchar(36)), @monto, @creacion, @creacion);
    END;
END;
GO

-- Consulta atendida de verdad: iniciar, guardar y cerrar con los procedimientos (referencias fijas); deja la receta emitida xd
CREATE PROCEDURE #emitir @folio varchar(20), @cta_doc int, @inicio datetime2(3), @dx nvarchar(200), @alergias nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @rv varchar(18), @sql nvarchar(max), @r1 varchar(30) = CONVERT(varchar(30), @inicio, 126), @r2 varchar(30) = CONVERT(varchar(30), DATEADD(minute, 10, @inicio), 126),
            @r3 varchar(30) = CONVERT(varchar(30), DATEADD(minute, 20, @inicio), 126);
    SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @folio, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', @r1, N''';');
    EXEC #t N'Preparacion: se inicia la consulta', @sql, 0;
    SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @folio);
    SET @sql = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @folio, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @peso_kg = 70.5, @estatura_m = 1.70, @diagnostico = N''', @dx,
                      N''', @tratamiento = N''Reposo'', @duracion = N''3 días'', @desenlace = N''Alta'', @medicamentos = N''[{"text":"Paracetamol 500 mg","instructions":"Cada 8 horas."}]'', @servicios = N''[]'', @fecha_referencia = ''', @r2, N'''',
                      CASE WHEN @alergias IS NULL THEN N'' ELSE CONCAT(N', @alergias = N''', @alergias, N'''') END, N';');
    EXEC #t N'Preparacion: se guarda la consulta', @sql, 0;
    SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @folio);
    SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @folio, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @fecha_referencia = ''', @r3, N''';');
    EXEC #t N'Preparacion: se cierra la consulta', @sql, 0;
END;
GO

-- Reserva del hospital o en linea creada como dbo (fixture); folio unico de la corrida xd
CREATE PROCEDURE #mk_reserva @canal varchar(10), @pac int, @cta int, @creacion datetime2(3), @id int OUTPUT, @folio varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
    SET @folio = 'SRV-2027-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
    INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva, fecha_creacion) VALUES (@folio, @canal, @pac, @cta, @creacion);
    SET @id = SCOPE_IDENTITY();
END;
GO
-- Solicitud creada como dbo (fixture) con el estado indicado; performed y arrival_registered llevan tecnico, llegada y desenlace coherentes xd
CREATE PROCEDURE #mk_sol @reserva int, @servicio nvarchar(80), @estado varchar(18), @inicio datetime2(3), @tec int, @recep int, @desenlace datetime2(3), @creacion datetime2(3), @id int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sv smallint, @precio decimal(12,2), @amb varchar(10), @lab nvarchar(100);
    SELECT @sv = s.id_servicio, @precio = s.precio, @amb = s.ambito FROM dbo.servicio AS s WHERE s.nombre = @servicio;
    SELECT TOP (1) @lab = CASE WHEN @amb = 'general' THEN N'Laboratorio de Servicios generales' ELSE N'Laboratorio de ' + e.nombre END
    FROM (SELECT 1 AS x) AS d LEFT JOIN dbo.especialidad_servicio AS es ON es.id_servicio = @sv AND es.fecha_retiro IS NULL
    LEFT JOIN dbo.especialidad AS e ON e.id_especialidad = es.id_especialidad ORDER BY es.id_especialidad;
    INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado, fecha_fin_programado,
                                        id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento, id_tecnico_realiza, fecha_asignacion_tecnico, id_cuenta_asigna_tecnico,
                                        fecha_desenlace, fecha_creacion)
    VALUES (@sv, @servicio, @reserva, 1, @precio, @inicio, DATEADD(minute, 60, @inicio), CASE WHEN @inicio IS NULL THEN NULL ELSE dbo.fn_turno_servicio(@inicio) END, @lab, @estado,
            CASE WHEN @estado IN ('arrival_registered', 'performed') THEN @tec END,
            CASE WHEN @estado IN ('arrival_registered', 'performed') THEN DATEADD(minute, -5, @inicio) END,
            CASE WHEN @estado IN ('arrival_registered', 'performed') THEN @recep END,
            CASE WHEN @estado IN ('performed', 'no_show') THEN @desenlace END, @creacion);
    SET @id = SCOPE_IDENTITY();
    IF @estado IN ('arrival_registered', 'performed')
        INSERT INTO dbo.llegada (id_solicitud_servicio, id_cuenta_registra, fecha_llegada, tipo_documento_identidad) VALUES (@id, @recep, DATEADD(minute, -5, @inicio), 'ine');
END;
GO

-- Paciente sin cuenta con una cita y su linea de captura: @estado de la cita, @lin de la linea y @creacion (el vencimiento es 8 horas despues); inicio el 2027-06-10 mas 30 minutos por @k xd
CREATE PROCEDURE #cita_pago
    @run int, @k int, @estado tinyint, @lin varchar(10), @creacion datetime2(3), @doc int, @esp smallint, @room smallint, @rec int,
    @pac int OUTPUT, @cita int OUTPUT, @folio varchar(20) OUTPUT, @codigo char(20) OUTPUT, @monto decimal(12,2) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @inicio datetime2(3) = DATEADD(minute, 30 * @k, '2027-06-10T16:00:00');
    DECLARE @turno tinyint = (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning');
    DECLARE @pol smallint = (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC);
    INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', N'PagoPublicoMP' + CAST(@k AS nvarchar(3)) + N'x' + CAST(@run AS nvarchar(4)), '1990-01-01');
    SET @pac = SCOPE_IDENTITY();
    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    SELECT @folio, @pac, @doc, @esp, @room, @turno, @pol, @estado, @inicio, DATEADD(minute, 120, @inicio), e.precio_consulta, DATEADD(hour, 8, @creacion), @rec, @creacion
    FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp;
    SET @cita = SCOPE_IDENTITY();
    EXEC #linea @cita, @lin, @creacion, @codigo OUTPUT, @monto OUTPUT;
END;
GO

-- ============================================================ xd
-- Preparacion xd
-- ============================================================ xd
INSERT INTO #cfg (usuario)
SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id
JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id
WHERE r.name = N'rol_portal_paciente' ORDER BY dp.name;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PMP-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));
DECLARE @cond nvarchar(max), @ok bit, @sql nvarchar(max), @n int, @c int, @f varchar(20), @i datetime2(3), @r datetime2(3);
DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @s0 datetime2(3) = '2027-03-03T16:00:00';

-- Personal: dos doctores, una recepcionista y un cajero; un consultorio; los dos doctores con horario xd
DECLARE @doc int, @cta_doc int, @id_doc varchar(20), @doc2 int, @cta_doc2 int, @id_doc2 varchar(20), @pers int, @rec int, @id_rec varchar(20), @caj int, @id_caj varchar(20), @room smallint;
EXEC #mk_pers @run, 1, 'doctor', @e_mge, @doc OUTPUT, @cta_doc OUTPUT, @id_doc OUTPUT;
EXEC #mk_pers @run, 2, 'doctor', @e_mge, @doc2 OUTPUT, @cta_doc2 OUTPUT, @id_doc2 OUTPUT;
EXEC #mk_pers @run, 3, 'receptionist', @e_mge, @pers OUTPUT, @rec OUTPUT, @id_rec OUTPUT;
EXEC #mk_pers @run, 4, 'cashier', @e_mge, @pers OUTPUT, @caj OUTPUT, @id_caj OUTPUT;
INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('M' + CAST(@run AS varchar(4)) + '01', N'Consultorio de prueba del bloque 4', 1);
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, id_cuenta_creacion)
SELECT @doc, t.id_turno, d.n, t.hora_inicio, t.hora_fin, @room, '2026-01-01', @rec
FROM (VALUES (1), (2), (3), (4), (5)) AS d(n) CROSS JOIN dbo.turno AS t WHERE t.codigo = 'morning';
-- Sesiones sembradas de la recepcionista y del cajero (el token solo existe en esta prueba) xd
DECLARE @tk_rec binary(32) = HASHBYTES('SHA2_256', N'tokPMP-' + CAST(@run AS nvarchar(10)) + N'-REC'), @tk_caj binary(32) = HASHBYTES('SHA2_256', N'tokPMP-' + CAST(@run AS nvarchar(10)) + N'-CAJ');
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
VALUES (@rec, @tk_rec, SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7'), (@caj, @tk_caj, SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7');

-- ===== 1. Perfil del medico (ítem 1) xd
INSERT INTO #p1 EXEC dbo.usp_perfil_doctor @identificador_doctor = @id_doc, @conjunto = 1;
SET @cond = N'(SELECT COUNT(*) FROM #p1) = 1 AND EXISTS (SELECT 1 FROM #p1 WHERE identifier = ''' + @id_doc + N''' AND license LIKE ''PMP%'' AND specialty IS NOT NULL AND specialtyId > 0 AND email LIKE ''doc01x%'' AND phone = ''5550001111'' AND seesMinors = 1 AND curp LIKE ''PMPS%'' AND hiredOn = ''2020-01-01'' AND employeeNumber LIKE ''PMP-%'')';
EXEC #q N'Perfil: una fila con el identificador, la cedula, la especialidad, la fecha de contratacion y el correo de contacto del doctor sembrado (nombres del contrato DoctorProfile)', @cond;
INSERT INTO #p2 EXEC dbo.usp_perfil_doctor @identificador_doctor = @id_doc, @conjunto = 2;
SET @cond = N'(SELECT COUNT(*) FROM #p2) = 5 AND NOT EXISTS (SELECT 1 FROM #p2 WHERE roomCode IS NULL OR roomId IS NULL OR isCurrent = 0)';
EXEC #q N'Perfil: su horario vigente trae el consultorio de cada bloque (cinco bloques de lunes a viernes)', @cond;
-- Un bloque ya vencido no sale (solo vigentes y futuros, como el contrato DoctorProfile) y uno futuro sale con isCurrent = 0 xd
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, fecha_vigencia_fin, id_cuenta_creacion)
SELECT @doc, t.id_turno, 6, t.hora_inicio, t.hora_fin, @room, '2025-01-01', '2025-12-31', @rec FROM dbo.turno AS t WHERE t.codigo = 'morning';
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, id_cuenta_creacion)
SELECT @doc, t.id_turno, 7, t.hora_inicio, t.hora_fin, @room, '2099-01-01', @rec FROM dbo.turno AS t WHERE t.codigo = 'morning';
DELETE FROM #p2;
INSERT INTO #p2 EXEC dbo.usp_perfil_doctor @identificador_doctor = @id_doc, @conjunto = 2;
SET @cond = N'(SELECT COUNT(*) FROM #p2) = 6 AND (SELECT COUNT(*) FROM #p2 WHERE isCurrent = 0 AND isFuture = 1 AND validFrom = ''2099-01-01'') = 1 AND NOT EXISTS (SELECT 1 FROM #p2 WHERE validTo IS NOT NULL AND validTo < ''2026'')';
EXEC #q N'Perfil: el bloque vencido no sale y el futuro sale con isCurrent = 0', @cond;
SET @sql = CONCAT(N'EXEC dbo.usp_perfil_doctor @identificador_doctor = ''', @id_rec, N''';');
EXEC #t N'Perfil: un identificador de recepcion da el error de usp_resolver_doctor_consulta (51022)', @sql, 51022;
EXEC #t N'Perfil: sin identificador da 51009', N'EXEC dbo.usp_perfil_doctor @identificador_doctor = NULL;', 51009;
SET @sql = CONCAT(N'EXEC dbo.usp_perfil_doctor @identificador_doctor = ''', @id_doc, N''', @conjunto = 3;');
EXEC #t N'Perfil: un conjunto fuera de 1 y 2 da 51181', @sql, 51181;

-- ===== 3. Expediente (ítem 4): historial de la paciente A xd
DECLARE @pA int, @cA int, @cH1 int, @fH1 varchar(20), @iH1 datetime2(3), @cH2 int, @fH2 varchar(20), @iH2 datetime2(3), @cH3 int, @fH3 varchar(20), @iH3 datetime2(3);
DECLARE @cH4 int, @fH4 varchar(20), @iH4 datetime2(3), @cH5 int, @fH5 varchar(20), @iH5 datetime2(3), @cIn int, @fIn varchar(20), @iIn datetime2(3), @ctaA int;
EXEC #mk_pac @run, 1, '1990-01-01', 1, @pA OUTPUT, @ctaA OUTPUT;
-- H1: atendida sin receta (la mas antigua; sale del tope de tres) xd
EXEC #nueva @run, 0, 6, @doc, @e_mge, @room, '2027-01-11T16:00:00', 0, @rec, @pA, @cH1 OUTPUT, @fH1 OUTPUT, @iH1 OUTPUT;
-- H2: atendida por OTRO doctor con receta emitida; H3: atendida por ESTE doctor con receta emitida xd
EXEC #nueva @run, 0, 2, @doc2, @e_mge, @room, '2027-01-12T16:00:00', 1, @rec, @pA, @cH2 OUTPUT, @fH2 OUTPUT, @iH2 OUTPUT;
EXEC #emitir @fH2, @cta_doc2, @iH2, N'Dx de otro doctor';
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, '2027-01-25T16:00:00', 1, @rec, @pA, @cH3 OUTPUT, @fH3 OUTPUT, @iH3 OUTPUT;
EXEC #emitir @fH3, @cta_doc, @iH3, N'Dx de este doctor';
-- H4: atendida sin receta; H5: de atencion incompleta (solo metadatos) xd
EXEC #nueva @run, 0, 6, @doc, @e_mge, @room, '2027-02-01T16:00:00', 0, @rec, @pA, @cH4 OUTPUT, @fH4 OUTPUT, @iH4 OUTPUT;
EXEC #nueva @run, 0, 8, @doc, @e_mge, @room, '2027-02-10T16:00:00', 0, @rec, @pA, @cH5 OUTPUT, @fH5 OUTPUT, @iH5 OUTPUT;
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, estado_caso)
VALUES (@cH5, NULL, 'receptionist', @rec, DATEADD(hour, 3, @iH5), N'Prueba del expediente', 'none', 'awaiting_choice');
-- La cita que abre la ventana: estado 2 de este doctor xd
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, @s0, 1, @rec, @pA, @cIn OUTPUT, @fIn OUTPUT, @iIn OUTPUT;
-- Datos de salud de la paciente A: una alergia autorreportada, otra inactiva, un padecimiento del medico y una medida autorreportada (el cierre de H2/H3 ya dejo una medida del medico) xd
DECLARE @idexpA int;
SET @idexpA = (SELECT id_expediente_medico FROM dbo.expediente_medico WHERE id_paciente = @pA);
IF @idexpA IS NULL
BEGIN
    INSERT INTO dbo.expediente_medico (id_paciente, tipo_sangre, estado_alergias) VALUES (@pA, 'O+', 'recorded');
    SET @idexpA = SCOPE_IDENTITY();
END
ELSE UPDATE dbo.expediente_medico SET tipo_sangre = 'O+', estado_alergias = 'recorded' WHERE id_expediente_medico = @idexpA;
INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_cuenta_reporta, fecha_registro) VALUES (@idexpA, 1, N'Polvo', 'self_reported', @ctaA, '2027-01-02T10:00:00');
INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_doctor_registra, fecha_registro, activo, fecha_inactivacion, motivo_inactivacion)
VALUES (@idexpA, 2, N'Mariscos', 'clinician', @doc, '2027-01-03T10:00:00', 0, '2027-01-04T10:00:00', N'Descartada');
INSERT INTO dbo.padecimiento_paciente (id_expediente_medico, numero_linea, descripcion, id_doctor_registra, fecha_registro) VALUES (@idexpA, 1, N'Asma', @doc, '2027-01-05T10:00:00');
INSERT INTO dbo.registro_salud_autorreportado (id_paciente, estatura_cm, peso_kg, contexto_registro, id_cuenta_reporta, fecha_reporte) VALUES (@pA, 168.0, 64.00, 'profile_update', @ctaA, '2027-01-06T10:00:00');
-- Una cita de la misma paciente con OTRO doctor, mas adelante: su ventana es la de ESA cita y la abierta de la paciente con el primer doctor no se la presta xd
DECLARE @cIn2 int, @fIn2 varchar(20), @iIn2 datetime2(3);
EXEC #nueva @run, 0, 2, @doc2, @e_mge, @room, '2027-03-20T16:00:00', 0, @rec, @pA, @cIn2 OUTPUT, @fIn2 OUTPUT, @iIn2 OUTPUT;
DECLARE @refIn datetime2(3) = DATEADD(hour, -23, @iIn), @refInS varchar(30) = CONVERT(varchar(30), DATEADD(hour, -23, @iIn), 126);
DECLARE @pre nvarchar(max) = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fIn, N''', @ref = ''', @refInS, N''', ');
DECLARE @k tinyint = 1;
WHILE @k <= 4
BEGIN
    SET @sql = CONCAT(N'DELETE FROM #e', @k, N'; INSERT INTO #e', @k, N' ', @pre, N'@conjunto = ', @k, N';');
    EXEC #t N'Expediente: dentro de la ventana (inicio - 23 h) el conjunto se lee', @sql, 0;
    SET @k += 1;
END;
SET @cond = N'(SELECT COUNT(*) FROM #e1) = 1 AND EXISTS (SELECT 1 FROM #e1 WHERE patientId = ' + CAST(@pA AS nvarchar(12)) + N' AND age >= 35 AND allergyState = ''recorded'' AND bloodType = ''O+'' AND accessUntil = DATEADD(hour, 24, ''' + CONVERT(varchar(30), @iIn, 126) + N'''))';
EXEC #q N'Expediente (1): encabezado de la paciente con su fin de ventana (el de esta cita)', @cond;
SET @cond = N'(SELECT COUNT(*) FROM #e2 WHERE kind = ''allergy'') = 2 AND EXISTS (SELECT 1 FROM #e2 WHERE kind = ''allergy'' AND [description] = N''Polvo'' AND [source] = N''Reportado por el paciente'' AND active = 1)
              AND EXISTS (SELECT 1 FROM #e2 WHERE kind = ''allergy'' AND [description] = N''Mariscos'' AND [source] = N''Registrado por el médico en consulta'' AND active = 0)';
EXEC #q N'Expediente (2): las alergias salen con su fuente y marca de vigencia (la inactiva tambien, con active = 0)', @cond;
SET @cond = N'(SELECT COUNT(*) FROM #e2 WHERE kind = ''condition'') = 1 AND EXISTS (SELECT 1 FROM #e2 WHERE kind = ''condition'' AND [description] = N''Asma'' AND active = 1)';
EXEC #q N'Expediente (2): el padecimiento sale con kind condition', @cond;
SET @cond = N'(SELECT COUNT(*) FROM #e2 WHERE kind = ''measurement'') = 3 AND EXISTS (SELECT 1 FROM #e2 WHERE kind = ''measurement'' AND [description] = N''Talla 168 cm, peso 64 kg'' AND [source] = N''Reportado por el paciente'')
              AND (SELECT COUNT(*) FROM #e2 WHERE kind = ''measurement'' AND [description] = N''Talla 170 cm, peso 70.5 kg'' AND [source] = N''Registrado por el médico en consulta'') = 2';
EXEC #q N'Expediente (2): las medidas salen como texto "Talla X cm, peso Y kg", la autorreportada y las dos que midio el medico al cerrar', @cond;
SET @cond = N'(SELECT COUNT(*) FROM #e3) = 4 AND (SELECT COUNT(*) FROM #e3 WHERE statusCode = 6) = 3 AND (SELECT COUNT(*) FROM #e3 WHERE statusCode = 8) = 1 AND NOT EXISTS (SELECT 1 FROM #e3 WHERE appointmentFolio = ''' + @fH1 + N''')';
EXEC #q N'Expediente (3): las tres ultimas atendidas y la incompleta como metadato (H1, mas antigua, no aparece)', @cond;
SET @cond = N'EXISTS (SELECT 1 FROM #e3 WHERE appointmentFolio = ''' + @fH5 + N''' AND prescriptionFolio IS NULL AND diagnosis IS NULL AND statusCode = 8)';
EXEC #q N'Expediente (3): la incompleta no trae folio de receta ni diagnostico', @cond;
SET @cond = N'EXISTS (SELECT 1 FROM #e3 WHERE appointmentFolio = ''' + @fH3 + N''' AND prescriptionFolio LIKE ''RCT%'' AND diagnosis = N''Dx de este doctor'')';
EXEC #q N'Expediente (3): de la consulta de este doctor salen folio y diagnostico', @cond;
SET @cond = N'EXISTS (SELECT 1 FROM #e3 WHERE appointmentFolio = ''' + @fH2 + N''' AND prescriptionFolio IS NULL AND diagnosis IS NULL AND statusCode = 6)';
EXEC #q N'Expediente (3, D-142): de la consulta de OTRO doctor salen solo metadatos (folio de receta y diagnostico nulos)', @cond;
SET @cond = N'NOT EXISTS (SELECT 1 FROM #e3 WHERE appointmentFolio IN (''' + @fIn + N''', ''' + @fIn2 + N'''))';
EXEC #q N'Expediente (3): las citas por atender (estado 2) no aparecen en el historial, solo atendidas e incompletas', @cond;
-- Con @fecha solo ese dia local (el 25 de enero) xd
SET @sql = CONCAT(N'DELETE FROM #e3; INSERT INTO #e3 ', @pre, N'@fecha = ''2027-01-25'', @conjunto = 3;');
EXEC #t N'Expediente: con @fecha se lee un dia', @sql, 0;
SET @cond = N'(SELECT COUNT(*) FROM #e3) = 1 AND EXISTS (SELECT 1 FROM #e3 WHERE appointmentFolio = ''' + @fH3 + N''')';
EXEC #q N'Expediente (3): con @fecha solo salen las consultas de ese dia', @cond;
-- Fuera de la ventana de ESTA cita (51311): antes, despues, en el limite, y otra cita de la misma paciente cuya ventana aun no abre xd
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fIn, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, -25, @iIn), 126), N''';');
EXEC #t N'Expediente: en inicio - 25 h da 51311', @sql, 51311;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fIn, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 24, @iIn), 126), N''';');
EXEC #t N'Expediente: con el inicio + 24 h ya cumplido da 51311', @sql, 51311;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fIn, N''', @ref = ''', CONVERT(varchar(30), DATEADD(minute, -1, DATEADD(hour, 24, @iIn)), 126), N''', @conjunto = 1;');
EXEC #t N'Expediente: un minuto antes de cumplirse la ventana todavia se lee', @sql, 0;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fIn, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, -24, @iIn), 126), N''', @conjunto = 1;');
EXEC #t N'Expediente: exactamente 24 h antes del inicio ya se lee', @sql, 0;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc2, N''', @folio_cita = ''', @fIn2, N''', @ref = ''', @refInS, N''';');
EXEC #t N'Expediente: otra cita de la misma paciente con otro doctor, cuya ventana aun no abre, da 51311 aunque la paciente tenga una cita abierta con el primero', @sql, 51311;
-- D-131: una cita pagada sin llegada pasa a No acudio 15 minutos despues del inicio y la ventana del expediente se cierra con ella (se fija el comportamiento) xd
DECLARE @pC int, @cC int, @fC varchar(20), @iC datetime2(3), @ctaC int;
EXEC #mk_pac @run, 12, '1988-08-08', 0, @pC OUTPUT, @ctaC OUTPUT;
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, '2027-03-08T16:00:00', 0, @rec, @pC, @cC OUTPUT, @fC OUTPUT, @iC OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fC, N''', @ref = ''', CONVERT(varchar(30), DATEADD(minute, 14, @iC), 126), N''', @conjunto = 1;');
EXEC #t N'Expediente (D-131): sin llegada, a los 14 minutos del inicio todavia se lee', @sql, 0;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fC, N''', @ref = ''', CONVERT(varchar(30), DATEADD(minute, 16, @iC), 126), N''', @conjunto = 1;');
EXEC #t N'Expediente (D-131): sin llegada, a los 16 minutos del inicio la cita ya es No acudio y da 51311', @sql, 51311;
-- Otro doctor, folio inexistente (la misma 51310), cita cerrada, incompleta, parametros no validos xd
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc2, N''', @folio_cita = ''', @fIn, N''', @ref = ''', @refInS, N''';');
EXEC #t N'Expediente: el folio de la cita de otro doctor da 51310', @sql, 51310;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''CIT-2027-999999'', @ref = ''', @refInS, N''';');
EXEC #t N'Expediente: un folio inexistente da el mismo 51310', @sql, 51310;
DECLARE @pB int, @cB int, @fB varchar(20), @iB datetime2(3), @ctaB int;
EXEC #mk_pac @run, 2, '1985-05-05', 0, @pB OUTPUT, @ctaB OUTPUT;
EXEC #nueva @run, 1, 6, @doc, @e_mge, @room, @s0, 0, @rec, @pB, @cB OUTPUT, @fB OUTPUT, @iB OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fB, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, -2, @iB), 126), N''';');
EXEC #t N'Expediente: una cita cerrada (estado 6) no abre la ventana (51311)', @sql, 51311;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fH5, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 1, @iH5), 126), N''';');
EXEC #t N'Expediente: una cita de atencion incompleta (estado 8) tampoco la abre (51311): su contenido no se lee (D-42)', @sql, 51311;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = NULL, @ref = ''', @refInS, N''';');
EXEC #t N'Expediente: sin folio da 51009', @sql, 51009;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fIn, N''', @ref = ''', @refInS, N''', @conjunto = 5;');
EXEC #t N'Expediente: un conjunto fuera de 1 a 4 da 51181', @sql, 51181;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_rec, N''', @folio_cita = ''', @fIn, N''', @ref = ''', @refInS, N''';');
EXEC #t N'Expediente: un identificador de recepcion da 51022', @sql, 51022;
-- El envoltorio usa el reloj real: una cita 400 dias adelante queda lejos de su ventana sin depender de la fecha de hoy xd
DECLARE @pW int, @ctaW int, @cW1 int, @fW1 varchar(20), @iW1 datetime2(3), @cW2 int, @fW2 varchar(20), @iW2 datetime2(3), @rejilla datetime2(3) = DATEADD(minute, DATEDIFF(minute, 0, SYSUTCDATETIME()) / 30 * 30, 0), @lejos datetime2(3), @pronto datetime2(3);
SELECT @lejos = DATEADD(day, 400, @rejilla), @pronto = DATEADD(hour, 1, @rejilla); -- las citas empiezan en la rejilla de 30 minutos xd
EXEC #mk_pac @run, 15, '1987-07-07', 0, @pW OUTPUT, @ctaW OUTPUT;
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, @lejos, 0, @rec, @pW, @cW1 OUTPUT, @fW1 OUTPUT, @iW1 OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fW1, N''';');
EXEC #t N'Expediente: el envoltorio con el reloj real da 51311 mientras la cita este a mas de 24 horas', @sql, 51311;
SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor @identificador_doctor = ''', @id_doc2, N''', @folio_cita = ''', @fW1, N''';');
EXEC #t N'Expediente: el envoltorio con el folio de otro doctor da 51310', @sql, 51310;
-- Y una cita que si esta dentro de la ventana con el reloj real (empieza dentro de una hora) se lee xd
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, @pronto, 0, @rec, @pB, @cW2 OUTPUT, @fW2 OUTPUT, @iW2 OUTPUT;
SET @sql = CONCAT(N'DELETE FROM #e1; INSERT INTO #e1 EXEC dbo.usp_expediente_doctor @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fW2, N''', @conjunto = 1;');
EXEC #t N'Expediente: el envoltorio con el reloj real lee una cita que empieza dentro de una hora', @sql, 0;
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #e1) = 1 AND EXISTS (SELECT 1 FROM #e1 WHERE patientId = ', @pB, N')');
EXEC #q N'Expediente: el envoltorio devuelve el paciente de esa cita', @cond;
-- La lectura no escribe nada: la huella de las tablas clinicas no cambia xd
DECLARE @h0 varbinary(32), @h1 varbinary(32);
SET @h0 = HASHBYTES('SHA2_256', CONCAT((SELECT COUNT(*) FROM dbo.cita), '/', (SELECT COUNT(*) FROM dbo.receta), '/', (SELECT COUNT(*) FROM dbo.alergia_paciente), '/', (SELECT COUNT(*) FROM dbo.expediente_medico), '/', (SELECT ISNULL(SUM(CAST(version_fila AS bigint) % 1000003), 0) FROM dbo.receta)));
SET @sql = CONCAT(@pre, N'@conjunto = 3;');
EXEC #t N'Expediente: otra lectura', @sql, 0;
SET @h1 = HASHBYTES('SHA2_256', CONCAT((SELECT COUNT(*) FROM dbo.cita), '/', (SELECT COUNT(*) FROM dbo.receta), '/', (SELECT COUNT(*) FROM dbo.alergia_paciente), '/', (SELECT COUNT(*) FROM dbo.expediente_medico), '/', (SELECT ISNULL(SUM(CAST(version_fila AS bigint) % 1000003), 0) FROM dbo.receta)));
SET @ok = CASE WHEN @h0 = @h1 THEN 1 ELSE 0 END;
EXEC #verificar N'Expediente: la huella de citas, recetas, alergias y expedientes no cambia al leer', @ok, N'la lectura cambio algo';

-- ===== 4. Resultado de servicio (ítem 5) xd
DECLARE @rsv int, @fsv varchar(20), @s1 int, @s2 int, @s3 int, @tec int = (SELECT MIN(t.id_tecnico) FROM dbo.tecnico AS t JOIN dbo.empleado AS e ON e.id_empleado = t.id_tecnico WHERE t.id_especialidad IS NULL AND e.activo = 1);
EXEC #mk_reserva 'online', @pA, @ctaA, '2027-02-20T15:00:00', @rsv OUTPUT, @fsv OUTPUT;
EXEC #mk_sol @rsv, N'Química sanguínea', 'performed', '2027-02-21T16:00:00', @tec, @rec, '2027-02-21T17:00:00', '2027-02-20T15:00:00', @s1 OUTPUT;
INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, resumen_resultado, es_simulado, tipo_genera, fecha_generacion) VALUES (@s1, 1, N'Resultado simulado de prueba', 1, 'system', '2027-02-21T18:00:00');
EXEC #mk_sol @rsv, N'Química sanguínea', 'to_perform', '2027-03-01T16:00:00', @tec, @rec, NULL, '2027-02-20T15:00:00', @s2 OUTPUT;
SET @pre = CONCAT(N'EXEC dbo.usp_resultado_servicio_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @id_paciente = ', @pA, N', @ref = ''', @refInS, N''', ');
SET @sql = CONCAT(N'DELETE FROM #sr; INSERT INTO #sr ', @pre, N'@id_solicitud = ', @s1, N';');
EXEC #t N'Resultado de servicio: un servicio propio de la paciente dentro de la ventana devuelve el resultado', @sql, 0;
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #sr) = 1 AND EXISTS (SELECT 1 FROM #sr WHERE requestId = ', @s1, N' AND [version] = 1 AND summary = N''Resultado simulado de prueba'' AND isSimulated = 1 AND technician IS NOT NULL)');
EXEC #q N'Resultado de servicio: una fila con la version, el resumen y el tecnico', @cond;
SET @sql = CONCAT(@pre, N'@id_solicitud = ', @s2, N';');
EXEC #t N'Resultado de servicio: un servicio aun no realizado da 51302', @sql, 51302;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @s2 AND estado_cumplimiento = 'to_perform') THEN 1 ELSE 0 END;
EXEC #verificar N'Resultado de servicio: el rechazo no cambia la solicitud (sin barrido)', @ok, N'la solicitud cambio';
DECLARE @rsvB int, @fsvB varchar(20), @sB int;
EXEC #mk_reserva 'cashier', @pB, @rec, '2027-02-20T15:00:00', @rsvB OUTPUT, @fsvB OUTPUT;
EXEC #mk_sol @rsvB, N'Química sanguínea', 'performed', '2027-02-21T16:00:00', @tec, @rec, '2027-02-21T17:00:00', '2027-02-20T15:00:00', @sB OUTPUT;
INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, resumen_resultado, es_simulado, tipo_genera, fecha_generacion) VALUES (@sB, 1, N'Resultado de otra persona', 1, 'system', '2027-02-21T18:00:00');
SET @sql = CONCAT(@pre, N'@id_solicitud = ', @sB, N';');
EXEC #t N'Resultado de servicio: la solicitud de otro paciente da 51302', @sql, 51302;
SET @sql = CONCAT(N'EXEC dbo.usp_resultado_servicio_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @id_paciente = ', @pA, N', @id_solicitud = ', @s1, N', @ref = ''', CONVERT(varchar(30), DATEADD(hour, -30, @iIn), 126), N''';');
EXEC #t N'Resultado de servicio: fuera de la ventana da 51301', @sql, 51301;
SET @sql = CONCAT(N'DELETE FROM #e4; INSERT INTO #e4 EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fIn, N''', @ref = ''', @refInS, N''', @conjunto = 4;');
EXEC #t N'Expediente (4): se lee', @sql, 0;
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #e4) = 1 AND EXISTS (SELECT 1 FROM #e4 WHERE requestId = ', @s1, N' AND reservationFolio = ''', @fsv, N''' AND [service] = N''Química sanguínea'' AND [version] = 1 AND summary = N''Resultado simulado de prueba'' AND isSimulated = 1 AND laboratory IS NOT NULL AND generatedAt IS NOT NULL)');
EXEC #q N'Expediente (4): solo el servicio realizado y con resultado, con el folio de su reserva y su version mas reciente (el no realizado y el de otro paciente no salen)', @cond;

-- ===== 6. Alergias de la consulta (ítem 6, D-120) xd
DECLARE @pL int, @ctaL int, @cL int, @fL varchar(20), @iL datetime2(3), @rv varchar(18), @rL varchar(30), @g nvarchar(max), @idrec int, @idexp int;
EXEC #mk_pac @run, 3, '1992-02-02', 1, @pL OUTPUT, @ctaL OUTPUT;
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, '2027-02-15T16:00:00', 1, @rec, @pL, @cL OUTPUT, @fL OUTPUT, @iL OUTPUT;
SET @rL = CONVERT(varchar(30), DATEADD(minute, 5, @iL), 126);
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @fL, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @iL, 126), N''';');
EXEC #t N'Alergias: se inicia la consulta', @sql, 0;
SET @idrec = (SELECT id_receta FROM dbo.receta WHERE id_cita = @cL);
SET @idexp = (SELECT id_expediente_medico FROM dbo.expediente_medico WHERE id_paciente = @pL);
-- Una alergia anterior que el cierre no debe tocar (autorreportada por la paciente; el estado sigue en unknown) xd
INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_cuenta_reporta, fecha_registro) VALUES (@idexp, 1, N'Polvo', 'self_reported', @ctaL, '2027-01-01T10:00:00');
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_receta = @idrec);
SET @g = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @fL, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @diagnostico = N''Dx alergias'', @tratamiento = N''Reposo'', @duracion = N''3 días'', @desenlace = N''Alta'', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', @rL, N'''');
SET @sql = CONCAT(@g, N', @alergias = N''["Penicilina"," penicilina "]'';');
EXEC #t N'Alergias: una alergia repetida (sin distinguir mayusculas ni espacios) da 51303', @sql, 51303;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.partida_alergia_receta WHERE id_receta = @idrec) AND (SELECT CONVERT(varchar(18), CAST(version_fila AS binary(8)), 1) FROM dbo.receta WHERE id_receta = @idrec) = @rv THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: el rechazo por repetida no escribe nada', @ok, N'quedo una alergia o cambio la revision';
SET @sql = CONCAT(@g, N', @alergias = N''no es json'';');
EXEC #t N'Alergias: un texto que no es JSON da 51009', @sql, 51009;
SET @sql = CONCAT(@g, N', @alergias = N''[""]'';');
EXEC #t N'Alergias: una alergia vacia da 51009', @sql, 51009;
SET @sql = CONCAT(@g, N', @alergias = N''["', REPLICATE('a', 201), N'"]'';');
EXEC #t N'Alergias: una alergia de mas de 200 caracteres da 51009', @sql, 51009;
SET @sql = CONCAT(@g, N', @alergias = N''["Penicilina"]'';');
EXEC #t N'Alergias: se guarda una alergia', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.partida_alergia_receta WHERE id_receta = @idrec AND descripcion = N'Penicilina' AND numero_linea = 1) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: la partida queda en la receta en curso', @ok, N'no quedo la partida';
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_receta = @idrec);
SET @g = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @fL, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @diagnostico = N''Dx alergias'', @tratamiento = N''Reposo'', @duracion = N''3 días'', @desenlace = N''Alta'', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', @rL, N'''');
SET @sql = CONCAT(@g, N';');
EXEC #t N'Alergias: guardar sin @alergias (valor por omision) se conserva lo anterior', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.partida_alergia_receta WHERE id_receta = @idrec) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: con @alergias en NULL la partida se conserva', @ok, N'se perdio o duplico la partida';
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_receta = @idrec);
SET @g = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @fL, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @diagnostico = N''Dx alergias'', @tratamiento = N''Reposo'', @duracion = N''3 días'', @desenlace = N''Alta'', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', @rL, N'''');
SET @sql = CONCAT(@g, N', @alergias = N''[]'';');
EXEC #t N'Alergias: guardar [] borra las partidas', @sql, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.partida_alergia_receta WHERE id_receta = @idrec) THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: con [] no queda ninguna partida', @ok, N'quedaron partidas';
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_receta = @idrec);
SET @g = CONCAT(N'EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = ''', @fL, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @diagnostico = N''Dx alergias'', @tratamiento = N''Reposo'', @duracion = N''3 días'', @desenlace = N''Alta'', @medicamentos = N''[]'', @servicios = N''[]'', @fecha_referencia = ''', @rL, N'''');
SET @sql = CONCAT(@g, N', @alergias = N''["Penicilina","Nueces"]'';');
EXEC #t N'Alergias: se guardan dos alergias', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.partida_alergia_receta WHERE id_receta = @idrec) = 2
                AND EXISTS (SELECT 1 FROM dbo.partida_alergia_receta WHERE id_receta = @idrec AND descripcion = N'Nueces' AND numero_linea = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: las partidas llevan el orden de la lista', @ok, N'no quedaron las dos partidas en orden';
SET @rv = (SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r WHERE r.id_receta = @idrec);
SET @sql = CONCAT(N'EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = ''', @fL, N''', @id_cuenta_doctor = ', @cta_doc, N', @revision = ''', @rv, N''', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(minute, 20, @iL), 126), N''';');
EXEC #t N'Alergias: se cierra la consulta con dos alergias', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.alergia_paciente WHERE id_expediente_medico = @idexp) = 3
                AND (SELECT COUNT(*) FROM dbo.alergia_paciente WHERE id_expediente_medico = @idexp AND origen = 'clinician' AND id_doctor_registra = @doc AND id_cuenta_reporta IS NULL AND activo = 1 AND descripcion IN (N'Penicilina', N'Nueces')) = 2
                AND EXISTS (SELECT 1 FROM dbo.alergia_paciente WHERE id_expediente_medico = @idexp AND descripcion = N'Polvo' AND origen = 'self_reported' AND activo = 1 AND numero_linea = 1)
                AND (SELECT MIN(numero_linea) FROM dbo.alergia_paciente WHERE id_expediente_medico = @idexp AND origen = 'clinician') = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: al cerrar pasan a alergia_paciente como del clinico (numeradas a continuacion) y la anterior queda intacta', @ok, N'las alergias no quedaron como se esperaba';
SET @ok = CASE WHEN (SELECT estado_alergias FROM dbo.expediente_medico WHERE id_expediente_medico = @idexp) = 'recorded' THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: el estado de alergias del expediente pasa de unknown a recorded', @ok, N'el estado no cambio';
SET @sql = CONCAT(N'INSERT INTO dbo.partida_alergia_receta (id_receta, numero_linea, descripcion) VALUES (', @idrec, N', 9, N''Tarde'');');
EXEC #t N'Alergias: despues del cierre no se agrega una partida (51150)', @sql, 51150;
SET @sql = CONCAT(N'DELETE FROM dbo.partida_alergia_receta WHERE id_receta = ', @idrec, N';');
EXEC #t N'Alergias: despues del cierre no se borra una partida (51150)', @sql, 51150;
SET @sql = CONCAT(N'UPDATE dbo.partida_alergia_receta SET descripcion = N''Otra'' WHERE id_receta = ', @idrec, N' AND numero_linea = 1;');
EXEC #t N'Alergias: despues del cierre no se cambia una partida (51150)', @sql, 51150;

-- Una alergia que la paciente ya tenia registrada y que el medico vuelve a anotar: no se deduplica (D-120), entra como entrada nueva del clinico y el cierre no falla xd
DECLARE @pL2 int, @ctaL2 int, @cL2 int, @fL2 varchar(20), @iL2 datetime2(3), @idexp2 int;
EXEC #mk_pac @run, 13, '1993-03-03', 1, @pL2 OUTPUT, @ctaL2 OUTPUT;
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, '2027-02-16T10:00:00', 1, @rec, @pL2, @cL2 OUTPUT, @fL2 OUTPUT, @iL2 OUTPUT;
INSERT INTO dbo.expediente_medico (id_paciente, estado_alergias) VALUES (@pL2, 'recorded');
SET @idexp2 = SCOPE_IDENTITY();
INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_cuenta_reporta, fecha_registro) VALUES (@idexp2, 1, N'Penicilina', 'self_reported', @ctaL2, '2027-01-01T10:00:00');
EXEC #emitir @fL2, @cta_doc, @iL2, N'Dx alergia repetida', N'["Penicilina"]';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.alergia_paciente WHERE id_expediente_medico = @idexp2 AND descripcion = N'Penicilina') = 2
                AND EXISTS (SELECT 1 FROM dbo.alergia_paciente WHERE id_expediente_medico = @idexp2 AND origen = 'self_reported' AND numero_linea = 1 AND activo = 1)
                AND EXISTS (SELECT 1 FROM dbo.alergia_paciente WHERE id_expediente_medico = @idexp2 AND origen = 'clinician' AND numero_linea = 2 AND id_doctor_registra = @doc)
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cL2) = 6 THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: la que ya estaba registrada por la paciente se agrega como entrada del clinico sin deduplicar y el cierre pasa', @ok, N'no quedaron las dos entradas o no cerro';

-- Un expediente que decia 'none_known' y una consulta que agrega una alergia: el estado pasa a recorded (un expediente con alergias no puede decir que no hay ninguna conocida) xd
DECLARE @pL3 int, @ctaL3 int, @cL3 int, @fL3 varchar(20), @iL3 datetime2(3), @idexp3 int;
EXEC #mk_pac @run, 14, '1994-04-04', 1, @pL3 OUTPUT, @ctaL3 OUTPUT;
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, '2027-02-17T10:00:00', 1, @rec, @pL3, @cL3 OUTPUT, @fL3 OUTPUT, @iL3 OUTPUT;
INSERT INTO dbo.expediente_medico (id_paciente, estado_alergias) VALUES (@pL3, 'none_known');
SET @idexp3 = SCOPE_IDENTITY();
EXEC #emitir @fL3, @cta_doc, @iL3, N'Dx none_known', N'["Latex"]';
SET @ok = CASE WHEN (SELECT estado_alergias FROM dbo.expediente_medico WHERE id_expediente_medico = @idexp3) = 'recorded'
                AND EXISTS (SELECT 1 FROM dbo.alergia_paciente WHERE id_expediente_medico = @idexp3 AND origen = 'clinician' AND descripcion = N'Latex') THEN 1 ELSE 0 END;
EXEC #verificar N'Alergias: un expediente en none_known pasa a recorded al cerrar con una alergia nueva', @ok, N'el estado siguio en none_known';

-- ===== 7. Caso incompleto (ítem 8) xd
DECLARE @pS int, @ctaS int, @cS int, @fS varchar(20), @iS datetime2(3), @pR int, @ctaR int, @cR int, @fR varchar(20), @iR datetime2(3), @pN int, @cN int, @fN varchar(20), @iN datetime2(3), @ctaN int;
EXEC #mk_pac @run, 4, '1991-03-03', 0, @pS OUTPUT, @ctaS OUTPUT;
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, '2027-02-16T16:00:00', 1, @rec, @pS, @cS OUTPUT, @fS OUTPUT, @iS OUTPUT;
SET @sql = CONCAT(N'DECLARE @i int; BEGIN TRANSACTION; EXEC dbo.usp_candados_consulta @folio_cita = ''', @fS, N''', @id_doctor = ', @doc,
    N', @id_cita = @i OUTPUT; EXEC dbo.usp_marcar_consulta_incompleta @id_cita = @i, @tipo_declara = ''system'', @id_cuenta = NULL, @motivo = N''Texto que no debe verse'', @atencion = ''none'', @ip_cliente = NULL, @ref = ''',
    CONVERT(varchar(30), DATEADD(hour, 25, @iS), 126), N'''; COMMIT TRANSACTION;');
EXEC #t N'Caso incompleto: se siembra uno del sistema (ventana vencida)', @sql, 0;
SET @sql = CONCAT(N'DELETE FROM #ci; INSERT INTO #ci EXEC dbo.usp_caso_incompleto_doctor @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fS, N''';');
EXEC #t N'Caso incompleto: el doctor lee el caso del sistema', @sql, 0;
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #ci) = 1 AND EXISTS (SELECT 1 FROM #ci WHERE folio = ''', @fS, N''' AND declaredBy = ''system'' AND declaredByName IS NULL AND declaredAt IS NOT NULL AND reason = N''No se cerró dentro de la ventana clínica de 24 horas.'' AND careProvided = ''none'')');
EXEC #q N'Caso incompleto: lo declaro el sistema, sin nombre, con el motivo fijo y no el texto guardado', @cond;
-- Declarado por recepcion sin iniciar (sembrado directo, como la semilla): no hay receta y aun asi se lee (usp_obtener_consulta da 51143) xd
EXEC #mk_pac @run, 5, '1991-04-04', 0, @pR OUTPUT, @ctaS OUTPUT;
EXEC #nueva @run, 0, 8, @doc, @e_mge, @room, '2027-02-17T16:00:00', 1, @rec, @pR, @cR OUTPUT, @fR OUTPUT, @iR OUTPUT;
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, estado_caso)
VALUES (@cR, NULL, 'receptionist', @rec, DATEADD(hour, 2, @iR), N'El doctor no pudo atender', 'none', 'awaiting_choice');
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.receta WHERE id_cita = @cR) THEN 1 ELSE 0 END;
EXEC #verificar N'Caso incompleto: esa consulta no tiene receta', @ok, N'tiene receta';
SET @sql = CONCAT(N'DELETE FROM #ci; INSERT INTO #ci EXEC dbo.usp_caso_incompleto_doctor @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fR, N''';');
EXEC #t N'Caso incompleto: sin receta se lee igual (no da 51143)', @sql, 0;
SET @cond = CONCAT(N'EXISTS (SELECT 1 FROM #ci WHERE folio = ''', @fR, N''' AND declaredBy = ''receptionist'' AND declaredByName IS NOT NULL AND reason = N''El doctor no pudo atender'' AND caseState = ''awaiting_choice'')');
EXEC #q N'Caso incompleto: declaro recepcion, con su nombre y el motivo que escribio', @cond;
SET @sql = CONCAT(N'EXEC dbo.usp_obtener_consulta_con_referencia @folio_cita = ''', @fR, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(hour, 3, @iR), 126), N''';');
EXEC #t N'Caso incompleto: usp_obtener_consulta sin receta sigue dando 51143', @sql, 51143;
SET @sql = CONCAT(N'EXEC dbo.usp_caso_incompleto_doctor @identificador_doctor = ''', @id_doc2, N''', @folio_cita = ''', @fR, N''';');
EXEC #t N'Caso incompleto: la cita de otro doctor da 51019', @sql, 51019;
SET @sql = CONCAT(N'EXEC dbo.usp_caso_incompleto_doctor @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''CIT-2027-999999'';');
EXEC #t N'Caso incompleto: una cita inexistente da el mismo 51019', @sql, 51019;
EXEC #mk_pac @run, 6, '1991-05-05', 1, @pN OUTPUT, @ctaN OUTPUT;
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, '2027-02-18T16:00:00', 1, @rec, @pN, @cN OUTPUT, @fN OUTPUT, @iN OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_caso_incompleto_doctor @identificador_doctor = ''', @id_doc, N''', @folio_cita = ''', @fN, N''';');
EXEC #t N'Caso incompleto: una cita propia sin caso da 51304', @sql, 51304;

-- ===== 9. Cuenta propia del paciente (ítem 11) xd
SET @sql = CONCAT(N'DELETE FROM #cp; INSERT INTO #cp EXEC dbo.usp_cuenta_propia_paciente @id_cuenta_actor = ', @ctaA, N';');
EXEC #t N'Cuenta propia: la cuenta del paciente se lee', @sql, 0;
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #cp) = 1 AND EXISTS (SELECT 1 FROM #cp WHERE accountId = ', @ctaA, N' AND patientId = ', @pA, N' AND curp LIKE ''PMPP%'' AND loginEmail LIKE ''pmp1x%@prueba.local'' AND birthDate = ''1990-01-01'' AND fullName LIKE N''Prueba %'')');
EXEC #q N'Cuenta propia: devuelve la CURP y el correo de acceso', @cond;
SET @sql = CONCAT(N'EXEC dbo.usp_cuenta_propia_paciente @id_cuenta_actor = ', @cta_doc, N';');
EXEC #t N'Cuenta propia: una cuenta de personal (doctor) da 51079', @sql, 51079;
SET @sql = CONCAT(N'EXEC dbo.usp_cuenta_propia_paciente @id_cuenta_actor = ', @rec, N';');
EXEC #t N'Cuenta propia: una cuenta de recepcion da 51079', @sql, 51079;
EXEC #t N'Cuenta propia: una cuenta inexistente da 51079', N'EXEC dbo.usp_cuenta_propia_paciente @id_cuenta_actor = 2000000000;', 51079;
EXEC #t N'Cuenta propia: sin cuenta da 51009', N'EXEC dbo.usp_cuenta_propia_paciente @id_cuenta_actor = NULL;', 51009;

-- ===== 8. Reembolso de la consulta incompleta (ítem 10, D-79) xd
-- Paciente con cuenta, cita pagada (estado 2, con llegada), caso abierto declarado por recepcion y reembolso elegido por la paciente xd
DECLARE @pF int, @ctaF int, @cF int, @fF varchar(20), @iF datetime2(3), @codF char(20), @montoF decimal(12,2), @rF varchar(30), @idpagoF int;
EXEC #mk_pac @run, 7, '1993-07-07', 1, @pF OUTPUT, @ctaF OUTPUT;
EXEC #nueva @run, 0, 8, @doc, @e_mge, @room, '2027-02-22T16:00:00', 1, @rec, @pF, @cF OUTPUT, @fF OUTPUT, @iF OUTPUT;
EXEC #linea @cF, 'paid', '2027-02-17T16:00:00', @codF OUTPUT, @montoF OUTPUT;
SET @idpagoF = (SELECT pg.id_pago_en_linea FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @cF);
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, estado_caso)
VALUES (@cF, NULL, 'receptionist', @rec, DATEADD(hour, 2, @iF), N'Falla de equipo', 'none', 'awaiting_choice');
SET @rF = CONVERT(varchar(30), DATEADD(hour, 3, @iF), 126);
-- Actores que no pueden elegir (antes de elegir de verdad) xd
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaA, N', @folio_cita = ''', @fF, N''', @ref = ''', @rF, N''';');
EXEC #t N'Reembolso: la cuenta de otro paciente da 51019, igual que un folio inexistente (no revela que existe)', @sql, 51019;
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @rec, N', @folio_cita = ''', @fF, N''', @ref = ''', @rF, N''';');
EXEC #t N'Reembolso: recepcion no elige en nombre del paciente (51019)', @sql, 51019;
DECLARE @ctaTA int;
EXEC #mk_tutor @run, 1, @pF, @rec, 1, @ctaTA OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaTA, N', @folio_cita = ''', @fF, N''', @ref = ''', @rF, N''';');
EXEC #t N'Reembolso: el tutor de un paciente ya adulto da 51019', @sql, 51019;
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaF, N', @folio_cita = ''CIT-2027-999999'', @ref = ''', @rF, N''';');
EXEC #t N'Reembolso: un folio inexistente da 51019', @sql, 51019;
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaF, N', @folio_cita = NULL, @ref = ''', @rF, N''';');
EXEC #t N'Reembolso: sin folio da 51009', @sql, 51009;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_pago_en_linea = @idpagoF) THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolso: los rechazos no crearon reembolso', @ok, N'hay reembolso';
-- La paciente elige xd
SET @sql = CONCAT(N'DELETE FROM #rf; INSERT INTO #rf EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaF, N', @folio_cita = ''', @fF, N''', @ref = ''', @rF, N''';');
EXEC #t N'Reembolso: la paciente elige el reembolso', @sql, 0;
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #rf) = 1 AND EXISTS (SELECT 1 FROM #rf WHERE folio = ''', @fF, N''' AND caseState = ''closed'' AND choice = ''refund'' AND choiceAt = ''', @rF, N''' AND refundAmount = ', @montoF, N' AND refundState = ''processing'' AND replayed = 0)');
EXEC #q N'Reembolso: el caso queda cerrado con la eleccion refund y el reembolso del 100 % en proceso', @cond;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_pago_en_linea = @idpagoF AND origen = 'incomplete_consultation' AND monto = @montoF AND id_caso_seguimiento_consulta IS NOT NULL) = 1
                AND EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @cF AND eleccion_paciente = 'refund' AND estado_caso = 'closed' AND id_cuenta_eleccion_paciente = @ctaF) THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolso: un reembolso de origen incomplete_consultation por el monto pagado y el caso cerrado por la paciente', @ok, N'las filas no quedaron como se esperaba';
SET @sql = CONCAT(N'DELETE FROM #rf; INSERT INTO #rf EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaF, N', @folio_cita = ''', @fF, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 5, @iF), 126), N''';');
EXEC #t N'Reembolso: elegir de nuevo', @sql, 0;
SET @cond = N'(SELECT COUNT(*) FROM #rf) = 1 AND EXISTS (SELECT 1 FROM #rf WHERE replayed = 1 AND choice = ''refund'' AND caseState = ''closed'')';
EXEC #q N'Reembolso: la segunda llamada responde replayed = 1', @cond;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_pago_en_linea = @idpagoF) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolso: la repeticion no crea otra fila de reembolso', @ok, N'hay mas de un reembolso';
-- Despues del reembolso ya no hay cita gratuita (D-79; 51223) xd
SET @sql = CONCAT(N'EXEC dbo.usp_agendar_cita_gratuita_con_referencia @folio_original = ''', @fF, N''', @id_doctor = ', @doc, N', @fecha_inicio_utc = ''2027-03-08T16:00:00'', @id_cuenta_agenda = ', @ctaF, N', @fecha_referencia = ''', CONVERT(varchar(30), DATEADD(hour, 6, @iF), 126), N''';');
EXEC #t N'Reembolso: elegido el reembolso, agendar la gratuita da 51223', @sql, 51223;

-- Consulta en curso pasada de 24 h sin barrido previo: el procedimiento abre el caso y reembolsa xd
DECLARE @pG int, @ctaG int, @cG int, @fG varchar(20), @iG datetime2(3), @codG char(20), @montoG decimal(12,2);
EXEC #mk_pac @run, 8, '1994-08-08', 1, @pG OUTPUT, @ctaG OUTPUT;
EXEC #nueva @run, 0, 2, @doc, @e_mge, @room, '2027-02-23T16:00:00', 1, @rec, @pG, @cG OUTPUT, @fG OUTPUT, @iG OUTPUT;
EXEC #linea @cG, 'paid', '2027-02-18T16:00:00', @codG OUTPUT, @montoG OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = ''', @fG, N''', @id_cuenta_doctor = ', @cta_doc, N', @fecha_referencia = ''', CONVERT(varchar(30), @iG, 126), N''';');
EXEC #t N'Reembolso (ventana): se inicia la consulta y no se cierra', @sql, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @cG) AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cG) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolso (ventana): antes de elegir no hay caso y la cita sigue en 2 (sin barrido)', @ok, N'ya habia caso o cambio la cita';
SET @sql = CONCAT(N'DELETE FROM #rf; INSERT INTO #rf EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaG, N', @folio_cita = ''', @fG, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 25, @iG), 126), N''';');
EXEC #t N'Reembolso (ventana): elegir pasadas 24 h abre el caso y reembolsa, sin 51304', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @cG AND tipo_declara = 'system' AND eleccion_paciente = 'refund' AND estado_caso = 'closed')
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cG) = 8
                AND (SELECT COUNT(*) FROM dbo.solicitud_reembolso AS rf JOIN dbo.pago_en_linea AS pg ON pg.id_pago_en_linea = rf.id_pago_en_linea JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @cG AND rf.monto = @montoG) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolso (ventana): caso del sistema cerrado con reembolso, cita en 8 y un solo reembolso', @ok, N'no quedo como se esperaba';

-- Tutor de un menor: elige en su nombre xd
DECLARE @pM int, @ctaM int, @cM int, @fM varchar(20), @iM datetime2(3), @codM char(20), @montoM decimal(12,2), @ctaTM int;
EXEC #mk_pac @run, 9, '2018-09-09', 0, @pM OUTPUT, @ctaM OUTPUT;
EXEC #mk_tutor @run, 2, @pM, @rec, 1, @ctaTM OUTPUT;
EXEC #nueva @run, 0, 8, @doc, @e_mge, @room, '2027-02-24T16:00:00', 1, @rec, @pM, @cM OUTPUT, @fM OUTPUT, @iM OUTPUT;
EXEC #linea @cM, 'paid', '2027-02-19T16:00:00', @codM OUTPUT, @montoM OUTPUT;
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, estado_caso)
VALUES (@cM, NULL, 'receptionist', @rec, DATEADD(hour, 2, @iM), N'Falla de equipo', 'none', 'awaiting_choice');
SET @sql = CONCAT(N'DELETE FROM #rf; INSERT INTO #rf EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaTM, N', @folio_cita = ''', @fM, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 3, @iM), 126), N''';');
EXEC #t N'Reembolso (tutor): el tutor activo del menor elige el reembolso', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #rf WHERE choice = ''refund'' AND caseState = ''closed'' AND replayed = 0)';
EXEC #q N'Reembolso (tutor): reembolso del monto pagado, caso cerrado', @cond;

-- Caso con seguimiento ya elegido (51305) y original gratuita sin pago en linea (51306) xd
DECLARE @pH int, @ctaH int, @cH int, @fH varchar(20), @iH datetime2(3), @codH char(20), @montoH decimal(12,2), @pI int, @ctaI int, @cI int, @fI varchar(20), @iI datetime2(3);
EXEC #mk_pac @run, 10, '1995-10-10', 1, @pH OUTPUT, @ctaH OUTPUT;
EXEC #nueva @run, 0, 8, @doc, @e_mge, @room, '2027-02-25T16:00:00', 1, @rec, @pH, @cH OUTPUT, @fH OUTPUT, @iH OUTPUT;
EXEC #linea @cH, 'paid', '2027-02-20T16:00:00', @codH OUTPUT, @montoH OUTPUT;
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, eleccion_paciente, fecha_eleccion_paciente, id_cuenta_eleccion_paciente, estado_caso)
VALUES (@cH, NULL, 'receptionist', @rec, DATEADD(hour, 2, @iH), N'Prueba de seguimiento', 'none', 'follow_up', DATEADD(hour, 3, @iH), @ctaH, 'closed');
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaH, N', @folio_cita = ''', @fH, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 4, @iH), 126), N''';');
EXEC #t N'Reembolso: un caso con seguimiento ya elegido da 51305', @sql, 51305;
EXEC #mk_pac @run, 11, '1996-11-11', 1, @pI OUTPUT, @ctaI OUTPUT;
EXEC #nueva @run, 0, 8, @doc, @e_mge, @room, '2027-02-26T16:00:00', 1, @rec, @pI, @cI OUTPUT, @fI OUTPUT, @iI OUTPUT;
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, estado_caso)
VALUES (@cI, NULL, 'receptionist', @rec, DATEADD(hour, 2, @iI), N'Prueba de gratuita', 'none', 'awaiting_choice');
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaI, N', @folio_cita = ''', @fI, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 4, @iI), 126), N''';');
EXEC #t N'Reembolso: una cita sin pago en linea (gratuita) da 51306', @sql, 51306;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @cI AND eleccion_paciente IS NULL AND estado_caso = 'awaiting_choice') THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolso: el rechazo 51306 deja el caso abierto y sin eleccion', @ok, N'el caso cambio';
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaI, N', @folio_cita = ''', @fN, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 4, @iI), 126), N''';');
EXEC #t N'Reembolso: una cita ajena sin caso da 51019 antes de buscar el caso', @sql, 51019;
SET @sql = CONCAT(N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = ', @ctaN, N', @folio_cita = ''', @fN, N''', @ref = ''', CONVERT(varchar(30), DATEADD(hour, 4, @iN), 126), N''';');
EXEC #t N'Reembolso: una cita propia en curso dentro de la ventana, sin caso, da 51304', @sql, 51304;

-- ===== 10. Pago publico por folio y linea de captura (ítem 14, D-139, D-138) xd
-- Los envoltorios usan el reloj real: las lineas vigentes se crean ahora y las vencidas hace dos dias xd
DECLARE @now datetime2(3) = SYSUTCDATETIME(), @old datetime2(3) = DATEADD(day, -2, SYSUTCDATETIME());
DECLARE @gp1 int, @gc1 int, @gf1 varchar(20), @gk1 char(20), @gm1 decimal(12,2), @gp2 int, @gc2 int, @gf2 varchar(20), @gk2 char(20), @gm2 decimal(12,2);
DECLARE @gp3 int, @gc3 int, @gf3 varchar(20), @gk3 char(20), @gm3 decimal(12,2), @gp4 int, @gc4 int, @gf4 varchar(20), @gk4 char(20), @gm4 decimal(12,2);
DECLARE @gp5 int, @gc5 int, @gf5 varchar(20), @gk5 char(20), @gm5 decimal(12,2), @m0 int, @m1 int, @ev0 int, @ev1 int, @clave uniqueidentifier = NEWID(), @clave2 uniqueidentifier = NEWID();
EXEC #cita_pago @run, 1, 1, 'issued', @now, @doc, @e_mge, @room, @rec, @gp1 OUTPUT, @gc1 OUTPUT, @gf1 OUTPUT, @gk1 OUTPUT, @gm1 OUTPUT;
EXEC #cita_pago @run, 2, 1, 'issued', @now, @doc, @e_mge, @room, @rec, @gp2 OUTPUT, @gc2 OUTPUT, @gf2 OUTPUT, @gk2 OUTPUT, @gm2 OUTPUT;
SET @sql = CONCAT(N'DELETE FROM #pl; INSERT INTO #pl EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf1, N''', @codigo_referencia = ''', @gk1, N''';');
EXEC #t N'Pago publico: la pareja correcta se consulta', @sql, 0;
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #pl) = 1 AND EXISTS (SELECT 1 FROM #pl WHERE [status] = ''pending'' AND amount = ', @gm1, N' AND currency IS NOT NULL AND paymentDeadline = (SELECT fecha_limite_pago FROM dbo.cita WHERE id_cita = ', @gc1, N'))');
EXEC #q N'Pago publico: la linea vigente sale pending con su monto y su fecha limite', @cond;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_consultar_pago_publico @folio = ''x'', @codigo_referencia = ''x''', NULL, 0) WHERE name IN (N'amount', N'currency', N'paymentDeadline', N'status')) = 4
                AND (SELECT COUNT(*) FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_consultar_pago_publico @folio = ''x'', @codigo_referencia = ''x''', NULL, 0)) = 4 THEN 1 ELSE 0 END;
EXEC #verificar N'Pago publico: la consulta solo expone monto, moneda, fecha limite y estado (ni nombre, CURP, medico, especialidad ni hora)', @ok, N'hay otras columnas';
SET @m0 = (SELECT ISNULL(MAX(n), 0) FROM #ms);
SET @sql = CONCAT(N'EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf1, N''', @codigo_referencia = ''', @gk2, N''';');
EXEC #t N'Pago publico: el folio correcto con el codigo de otra cita da 51307', @sql, 51307;
EXEC #t N'Pago publico: un folio inexistente con un codigo bien formado da 51307', N'EXEC dbo.usp_consultar_pago_publico @folio = ''CIT-2027-999999'', @codigo_referencia = ''90000000000000000001'';', 51307;
SET @sql = CONCAT(N'EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf1, N''', @codigo_referencia = ''ABC'';');
EXEC #t N'Pago publico: un codigo con formato no valido da 51307', @sql, 51307;
SET @sql = CONCAT(N'EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf1, N''', @codigo_referencia = ''', LEFT(@gk1, 19), N''';');
EXEC #t N'Pago publico: un codigo de 19 digitos da 51307', @sql, 51307;
SET @sql = CONCAT(N'EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf1, N''', @codigo_referencia = NULL;');
EXEC #t N'Pago publico: sin codigo da 51307', @sql, 51307;
EXEC #t N'Pago publico: sin folio da 51307', N'EXEC dbo.usp_consultar_pago_publico @folio = NULL, @codigo_referencia = ''90000000000000000001'';', 51307;
SET @m1 = (SELECT MAX(n) FROM #ms);
SET @cond = CONCAT(N'(SELECT COUNT(DISTINCT mensaje) FROM #ms WHERE n > ', @m0, N' AND n <= ', @m1, N') = 1 AND (SELECT COUNT(*) FROM #ms WHERE n > ', @m0, N' AND n <= ', @m1, N') = 6');
EXEC #q N'Pago publico: los seis rechazos tienen el mismo mensaje (no se distingue folio de codigo)', @cond;
-- Pagar con el codigo de otra cita: 51307 y ninguna fila nueva en evento_proveedor_pago xd
SET @ev0 = (SELECT COUNT(*) FROM dbo.evento_proveedor_pago);
SET @sql = CONCAT(N'EXEC dbo.usp_pagar_cita_publico @folio = ''', @gf1, N''', @codigo_referencia = ''', @gk2, N''', @clave_idempotencia = ''', @clave, N''';');
EXEC #t N'Pago publico: pagar con el codigo de otra cita da 51307', @sql, 51307;
SET @sql = CONCAT(N'EXEC dbo.usp_pagar_cita_publico @folio = ''CIT-2027-999999'', @codigo_referencia = ''', @gk1, N''', @clave_idempotencia = ''', @clave, N''';');
EXEC #t N'Pago publico: pagar con un folio inexistente da 51307', @sql, 51307;
SET @sql = CONCAT(N'EXEC dbo.usp_pagar_cita_publico @folio = ''', @gf1, N''', @codigo_referencia = ''ABC'', @clave_idempotencia = ''', @clave, N''';');
EXEC #t N'Pago publico: pagar con un formato no valido da 51307', @sql, 51307;
-- Tambien con el procedimiento interno y un codigo equivocado: se valida antes de escribir xd
SET @sql = CONCAT(N'EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = ''', @gf1, N''', @id_paciente = ', @gp1, N', @id_cuenta_actor = NULL, @clave_idempotencia = ''', @clave, N''', @resultado_simulado = ''approved'', @codigo_publico = ''', @gk2, N''';');
EXEC #t N'Pago publico: el procedimiento interno con un codigo equivocado da 51307', @sql, 51307;
SET @ev1 = (SELECT COUNT(*) FROM dbo.evento_proveedor_pago);
SET @ok = CASE WHEN @ev0 = @ev1 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @gc1) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita IN (@gc1, @gc2)) THEN 1 ELSE 0 END;
EXEC #verificar N'Pago publico: los pagos rechazados no dejan evento, pago ni cambio de estado (el conteo de evento_proveedor_pago no cambia)', @ok, N'el rechazo escribio algo';
-- Pagar bien xd
SET @sql = CONCAT(N'DELETE FROM #pg; INSERT INTO #pg EXEC dbo.usp_pagar_cita_publico @folio = ''', @gf1, N''', @codigo_referencia = ''', @gk1, N''', @clave_idempotencia = ''', @clave, N''';');
EXEC #t N'Pago publico: pagar con la pareja correcta', @sql, 0;
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #pg) = 1 AND EXISTS (SELECT 1 FROM #pg WHERE outcome = ''matched'' AND amount = ', @gm1, N' AND replayed = 0 AND paidAt IS NOT NULL)');
EXEC #q N'Pago publico: el pago queda matched, con el monto y sin reproduccion', @cond;
SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @gc1) = 2 AND (SELECT COUNT(*) FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @gc1 AND lc.estado = 'paid') = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Pago publico: la cita pasa a 2 con su linea pagada y un solo pago', @ok, N'no quedo pagada';
SET @sql = CONCAT(N'DELETE FROM #pl; INSERT INTO #pl EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf1, N''', @codigo_referencia = ''', @gk1, N''';');
EXEC #t N'Pago publico: se consulta despues de pagar', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #pl WHERE [status] = ''paid'')';
EXEC #q N'Pago publico: la consulta de la linea pagada sale paid', @cond;
SET @sql = CONCAT(N'DELETE FROM #pg; INSERT INTO #pg EXEC dbo.usp_pagar_cita_publico @folio = ''', @gf1, N''', @codigo_referencia = ''', @gk1, N''', @clave_idempotencia = ''', @clave, N''';');
EXEC #t N'Pago publico: repetir con la misma clave', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #pg WHERE outcome = ''matched'' AND replayed = 1)';
EXEC #q N'Pago publico: la repeticion con la misma clave es una reproduccion', @cond;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @gc1) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Pago publico: la reproduccion no crea otro pago', @ok, N'hay mas de un pago';
-- Lineas vencidas o canceladas que coinciden: se consultan, no dan 51307 xd
EXEC #cita_pago @run, 3, 3, 'expired', @old, @doc, @e_mge, @room, @rec, @gp3 OUTPUT, @gc3 OUTPUT, @gf3 OUTPUT, @gk3 OUTPUT, @gm3 OUTPUT;
EXEC #cita_pago @run, 4, 1, 'issued', @old, @doc, @e_mge, @room, @rec, @gp4 OUTPUT, @gc4 OUTPUT, @gf4 OUTPUT, @gk4 OUTPUT, @gm4 OUTPUT;
EXEC #cita_pago @run, 5, 4, 'canceled', @old, @doc, @e_mge, @room, @rec, @gp5 OUTPUT, @gc5 OUTPUT, @gf5 OUTPUT, @gk5 OUTPUT, @gm5 OUTPUT;
SET @sql = CONCAT(N'DELETE FROM #pl; INSERT INTO #pl EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf3, N''', @codigo_referencia = ''', @gk3, N''';');
EXEC #t N'Pago publico: una linea vencida que coincide se consulta (no da 51307)', @sql, 0;
SET @cond = N'(SELECT COUNT(*) FROM #pl) = 1 AND EXISTS (SELECT 1 FROM #pl WHERE [status] = ''expired'')';
EXEC #q N'Pago publico: la linea vencida sale expired', @cond;
SET @sql = CONCAT(N'DELETE FROM #pl; INSERT INTO #pl EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf4, N''', @codigo_referencia = ''', @gk4, N''';');
EXEC #t N'Pago publico: una linea emitida con el plazo ya pasado se consulta', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #pl WHERE [status] = ''expired'')';
EXEC #q N'Pago publico: la emitida con el plazo vencido sale expired aunque el barrido no corrio', @cond;
SET @sql = CONCAT(N'DELETE FROM #pl; INSERT INTO #pl EXEC dbo.usp_consultar_pago_publico @folio = ''', @gf5, N''', @codigo_referencia = ''', @gk5, N''';');
EXEC #t N'Pago publico: una linea cancelada se consulta', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #pl WHERE [status] = ''canceled'')';
EXEC #q N'Pago publico: la linea cancelada sale canceled', @cond;
SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @gc4) = 1 AND (SELECT estado FROM dbo.linea_captura WHERE id_cita = @gc4) = 'issued' THEN 1 ELSE 0 END;
EXEC #verificar N'Pago publico: la consulta no barre ni cambia la linea emitida vencida', @ok, N'la consulta escribio';
-- Pagar una linea vencida que coincide: se clasifica late y no cuenta como pago de la cita (014, D-24) xd
SET @sql = CONCAT(N'DELETE FROM #pg; INSERT INTO #pg EXEC dbo.usp_pagar_cita_publico @folio = ''', @gf3, N''', @codigo_referencia = ''', @gk3, N''', @clave_idempotencia = ''', @clave2, N''';');
EXEC #t N'Pago publico: pagar una linea vencida que coincide', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #pg WHERE outcome = ''late'')';
EXEC #q N'Pago publico: el pago tardio se clasifica late', @cond;

-- ===== 11. "Active su cuenta" del exmenor (ítem 15, D-68) xd
DECLARE @cu varchar(18) = 'PMPX' + CAST(@run AS char(4)), @hp varchar(100) = '$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh';
DECLARE @cx5x varchar(18) = 'PMPZ' + CAST(@run AS char(4)) + '35HABCDEA0';
DECLARE @pX1 int, @pX2 int, @pX3 int, @pX4 int, @pX5 int, @ctaX int, @ctaT int, @cx1 varchar(18) = @cu + '01HABCDEA0', @cx2 varchar(18) = @cu + '02HABCDEA0', @cx3 varchar(18) = @cu + '03HABCDEA0', @cx4 varchar(18) = @cu + '04HABCDEA0', @cx5 varchar(18) = @cu + '05HABCDEA0';
DECLARE @cx0 varchar(18) = @cu + '99HABCDEA0', @ma varchar(100) = 'exm1x' + CAST(@run AS varchar(4)) + '@prueba.local', @mb varchar(100) = 'exm2x' + CAST(@run AS varchar(4)) + '@prueba.local', @cuenta_x int;
-- X1 y X2 elegibles (adultos con vinculo de tutor, uno activo y otro terminado), X3 sin vinculo nunca, X4 menor de edad, X5 elegible para el caso del correo ocupado xd
EXEC #mk_pac @run, 21, '2000-02-02', 0, @pX1 OUTPUT, @ctaX OUTPUT, @cx1;
EXEC #mk_tutor @run, 3, @pX1, @rec, 1, @ctaT OUTPUT;
EXEC #mk_pac @run, 22, '1999-03-03', 0, @pX2 OUTPUT, @ctaX OUTPUT, @cx2;
EXEC #mk_tutor @run, 4, @pX2, @rec, 0, @ctaT OUTPUT;
EXEC #mk_pac @run, 23, '1995-05-05', 0, @pX3 OUTPUT, @ctaX OUTPUT, @cx3;
EXEC #mk_pac @run, 24, '2016-06-06', 0, @pX4 OUTPUT, @ctaX OUTPUT, @cx4;
EXEC #mk_tutor @run, 5, @pX4, @rec, 1, @ctaT OUTPUT;
EXEC #mk_pac @run, 25, '1998-08-08', 0, @pX5 OUTPUT, @ctaX OUTPUT, @cx5;
EXEC #mk_tutor @run, 6, @pX5, @rec, 1, @ctaT OUTPUT;
DECLARE @k2 int = 1;
WHILE @k2 <= 6
BEGIN
    SET @cond = CASE @k2 WHEN 1 THEN @cx0 WHEN 2 THEN (SELECT curp FROM dbo.paciente WHERE id_paciente = @pA) WHEN 3 THEN @cx4 WHEN 4 THEN @cx3 WHEN 5 THEN @cx1 ELSE @cx2 END;
    SET @sql = CONCAT(N'DELETE FROM #xm; INSERT INTO #xm EXEC dbo.usp_consultar_exmenor @curp = ''', @cond, N''';');
    EXEC #t N'Exmenor: se consulta una CURP', @sql, 0;
    SET @cond = CASE @k2 WHEN 1 THEN N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''no_record'' AND fullName IS NULL AND birthDate IS NULL)'
                         WHEN 2 THEN N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''account_exists'' AND fullName IS NULL)'
                         WHEN 3 THEN N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''under_18'' AND fullName IS NULL)'
                         WHEN 4 THEN N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''never_linked'' AND fullName IS NULL)'
                         WHEN 5 THEN N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''eligible'' AND fullName LIKE N''Prueba %'' AND birthDate = ''2000-02-02'')'
                         ELSE N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''eligible'' AND birthDate = ''1999-03-03'')' END;
    EXEC #q N'Exmenor: el resultado de la consulta es el que corresponde (no_record, account_exists, under_18, never_linked, eligible y eligible con vinculo terminado)', @cond;
    SET @k2 += 1;
END;
EXEC #t N'Exmenor: una CURP con formato no valido da 51009', N'EXEC dbo.usp_consultar_exmenor @curp = ''ABC'';', 51009;
EXEC #t N'Exmenor: sin CURP da 51009', N'EXEC dbo.usp_consultar_exmenor @curp = NULL;', 51009;
-- Activar xd
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx4, N''', @correo = N''', @ma, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Exmenor: un menor de edad no puede activar (51308)', @sql, 51308;
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx3, N''', @correo = N''', @ma, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Exmenor: un adulto que nunca tuvo tutor no activa por aqui (51308)', @sql, 51308;
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx0, N''', @correo = N''', @ma, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Exmenor: una CURP sin registro da 51308', @sql, 51308;
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx1, N''', @correo = N''correo-sin-arroba'', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Exmenor: un correo no valido da 51009', @sql, 51009;
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx1, N''', @correo = N''', @ma, N''', @hash_contrasena = ''no-es-argon2'';');
EXEC #t N'Exmenor: un hash que no es Argon2id da 51009', @sql, 51009;
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx1, N''', @correo = N''', @ma, N''', @hash_contrasena = ''', @hp, N''', @telefono = ''abc'';');
EXEC #t N'Exmenor: un telefono no valido da 51009', @sql, 51009;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente WHERE id_paciente = @pX1 AND id_cuenta_usuario IS NULL) AND NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @ma) THEN 1 ELSE 0 END;
EXEC #verificar N'Exmenor: los rechazos no crean cuenta ni ligan nada', @ok, N'se creo algo';
SET @sql = CONCAT(N'DELETE FROM #ac; INSERT INTO #ac EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', LOWER(@cx1), N''', @correo = N''  ', UPPER(@ma), N'  '', @hash_contrasena = ''', @hp, N''', @telefono = ''5551234567'', @genero = ''female'';');
EXEC #t N'Exmenor: el elegible activa su cuenta (la CURP y el correo se normalizan)', @sql, 0;
SET @cuenta_x = (SELECT accountId FROM #ac);
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #ac) = 1 AND EXISTS (SELECT 1 FROM #ac WHERE patientId = ', @pX1, N' AND accountId > 0)');
EXEC #q N'Exmenor: devuelve la cuenta y el paciente', @cond;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente WHERE id_paciente = @pX1 AND id_cuenta_usuario = @cuenta_x AND telefono = '5551234567' AND genero = 'female')
                AND EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.id_cuenta_usuario = @cuenta_x AND r.codigo = 'patient' AND cu.activo = 1 AND cu.debe_cambiar_contrasena = 0 AND cu.correo_acceso = @ma) THEN 1 ELSE 0 END;
EXEC #verificar N'Exmenor: la cuenta es de paciente, activa, con el correo normalizado y sin cambio obligatorio de contrasena (la eligio la persona)', @ok, N'la cuenta no quedo como se esperaba';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor WHERE id_paciente = @pX1 AND activo = 1)
                AND EXISTS (SELECT 1 FROM dbo.paciente_tutor WHERE id_paciente = @pX1 AND activo = 0 AND motivo_fin = 'adult_account_linked' AND id_cuenta_desvincula = @cuenta_x AND fecha_desvinculacion IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Exmenor: el vinculo de tutor termina con motivo adult_account_linked', @ok, N'el vinculo no termino como se esperaba';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_paciente = @pX1 AND tipo_evento IN ('account_created', 'adult_account_linked') AND tipo_actor = 'patient' AND id_cuenta_actor = @cuenta_x) = 2
                AND EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_paciente = @pX1 AND tipo_evento = 'account_created')
                AND EXISTS (SELECT 1 FROM dbo.bitacora_evento_cuenta WHERE id_paciente = @pX1 AND tipo_evento = 'adult_account_linked') THEN 1 ELSE 0 END;
EXEC #verificar N'Exmenor: quedan los dos eventos, account_created y adult_account_linked', @ok, N'los eventos no son los dos esperados';
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx1, N''', @correo = N''', @mb, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Exmenor: activar otra vez da 51308', @sql, 51308;
SET @sql = CONCAT(N'DELETE FROM #xm; INSERT INTO #xm EXEC dbo.usp_consultar_exmenor @curp = ''', @cx1, N''';');
EXEC #t N'Exmenor: se consulta la CURP ya activada', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''account_exists'')';
EXEC #q N'Exmenor: despues de activar sale account_exists', @cond;
-- Un exmenor elegible cuyo registro esta inactivo (D-125): la consulta lo trata como si no existiera (no_record) y la activacion da 51308, sin crear cuenta xd
DECLARE @pXI int, @cxI varchar(18) = @cu + '07HABCDEA0', @mc varchar(100) = 'exm3x' + CAST(@run AS varchar(4)) + '@prueba.local';
EXEC #mk_pac @run, 27, '1999-09-09', 0, @pXI OUTPUT, @ctaX OUTPUT, @cxI;
EXEC #mk_tutor @run, 17, @pXI, @rec, 1, @ctaT OUTPUT;
SET @sql = CONCAT(N'DELETE FROM #xm; INSERT INTO #xm EXEC dbo.usp_consultar_exmenor @curp = ''', @cxI, N''';');
EXEC #t N'Exmenor: se consulta un elegible activo', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''eligible'')';
EXEC #q N'Exmenor: antes de desactivarlo el registro es elegible', @cond;
UPDATE dbo.paciente SET activo = 0 WHERE id_paciente = @pXI;
SET @sql = CONCAT(N'DELETE FROM #xm; INSERT INTO #xm EXEC dbo.usp_consultar_exmenor @curp = ''', @cxI, N''';');
EXEC #t N'Exmenor: se consulta el registro inactivo', @sql, 0;
SET @cond = N'EXISTS (SELECT 1 FROM #xm WHERE outcome = ''no_record'' AND fullName IS NULL AND birthDate IS NULL)';
EXEC #q N'Exmenor: un registro inactivo sale no_record (no revela que existe) y nunca eligible', @cond;
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cxI, N''', @correo = N''', @mc, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Exmenor: un registro inactivo no activa cuenta (51308)', @sql, 51308;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente WHERE id_paciente = @pXI AND id_cuenta_usuario IS NULL) AND NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @mc) THEN 1 ELSE 0 END;
EXEC #verificar N'Exmenor: el rechazo por registro inactivo no crea cuenta ni liga nada', @ok, N'se creo una cuenta';
SET @sql = CONCAT(N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx2, N''', @correo = N''', @ma, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Exmenor: un correo que ya tiene cuenta da 51078', @sql, 51078;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente WHERE id_paciente = @pX2 AND id_cuenta_usuario IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Exmenor: el rechazo por correo ocupado no liga ninguna cuenta', @ok, N'se ligo una cuenta';
SET @sql = CONCAT(N'DELETE FROM #ac; INSERT INTO #ac EXEC dbo.usp_activar_cuenta_exmenor @curp = ''', @cx2, N''', @correo = N''', @mb, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Exmenor: el de vinculo ya terminado tambien activa (queda sin vinculo activo)', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente_tutor WHERE id_paciente = @pX2 AND activo = 0 AND motivo_fin = 'unlinked') AND NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor WHERE id_paciente = @pX2 AND motivo_fin = 'adult_account_linked') THEN 1 ELSE 0 END;
EXEC #verificar N'Exmenor: un vinculo ya terminado conserva su motivo original', @ok, N'cambio el motivo de un vinculo terminado';

-- ===== 12. Recepcion habilita el portal (ítem 16, D-137, D-150) xd
DECLARE @pP1 int, @pP2 int, @pP3 int, @pP4 int, @pP5 int, @ctaP int, @curp_1 varchar(18) = 'PMPY' + CAST(@run AS char(4)) + '01HABCDEA0', @curp_2 varchar(18) = 'PMPY' + CAST(@run AS char(4)) + '02HABCDEA0', @curp_3 varchar(18) = 'PMPY' + CAST(@run AS char(4)) + '03HABCDEA0';
DECLARE @mail_a varchar(100) = 'por1x' + CAST(@run AS varchar(4)) + '@prueba.local', @mail_b varchar(100) = 'por2x' + CAST(@run AS varchar(4)) + '@prueba.local', @cuenta_p int;
EXEC #mk_pac @run, 31, '1992-01-01', 0, @pP1 OUTPUT, @ctaP OUTPUT, @curp_1;
EXEC #mk_pac @run, 32, '2017-01-01', 0, @pP2 OUTPUT, @ctaP OUTPUT, @curp_2;
EXEC #mk_pac @run, 33, '1991-01-01', 0, @pP3 OUTPUT, @ctaP OUTPUT, NULL;
EXEC #mk_pac @run, 34, '1990-06-06', 0, @pP4 OUTPUT, @ctaP OUTPUT, @curp_3;
UPDATE dbo.paciente SET activo = 0 WHERE id_paciente = @pP4;
DECLARE @pre2 nvarchar(max) = N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ';
DECLARE @vt nvarchar(max) = N'DECLARE @t binary(32) = HASHBYTES(''SHA2_256'', N''tokPMP-' + CAST(@run AS nvarchar(10)) + N'-REC''); ';
DECLARE @vc nvarchar(max) = N'DECLARE @t binary(32) = HASHBYTES(''SHA2_256'', N''tokPMP-' + CAST(@run AS nvarchar(10)) + N'-CAJ''); ';
SET @sql = CONCAT(@vt, N'DELETE FROM #pt; INSERT INTO #pt EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pP1, N', @correo_acceso = N''', @mail_a, N''', @hash_contrasena = ''', @hp, N''', @ip_cliente = ''10.0.0.9'';');
EXEC #t N'Portal: recepcion habilita el portal de un adulto registrado sin cuenta', @sql, 0;
SET @cuenta_p = (SELECT accountId FROM #pt);
SET @cond = CONCAT(N'(SELECT COUNT(*) FROM #pt) = 1 AND EXISTS (SELECT 1 FROM #pt WHERE patientId = ', @pP1, N' AND accountId > 0 AND fullName LIKE N''Prueba %'')');
EXEC #q N'Portal: devuelve el paciente, la cuenta y el nombre', @cond;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.id_cuenta_usuario = @cuenta_p AND r.codigo = 'patient' AND cu.activo = 1 AND cu.debe_cambiar_contrasena = 1 AND cu.correo_acceso = @mail_a)
                AND EXISTS (SELECT 1 FROM dbo.paciente WHERE id_paciente = @pP1 AND id_cuenta_usuario = @cuenta_p) THEN 1 ELSE 0 END;
EXEC #verificar N'Portal: la cuenta nace activa y con debe_cambiar_contrasena = 1 (D-150), ligada al paciente', @ok, N'la cuenta no quedo como se esperaba';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_paciente = @pP1 AND tipo_evento = 'account_created' AND tipo_actor = 'receptionist' AND id_cuenta_actor = @rec AND id_cuenta_usuario = @cuenta_p) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Portal: el evento account_created lo atribuye a la recepcionista', @ok, N'falta el evento o su actor no es la recepcionista';
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pP1, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: habilitarlo otra vez da 51309', @sql, 51309;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pP2, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un menor da 51309', @sql, 51309;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pP3, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un registro sin CURP da 51309 (PROVISIONAL)', @sql, 51309;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pP4, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un paciente inactivo da 51309', @sql, 51309;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pX3, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un adulto que nunca tuvo tutor se habilita (es el caso del portal, no del exmenor)', @sql, 0;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pX4, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un menor con tutor da 51309', @sql, 51309;
DECLARE @pX6 int, @pX7 int;
EXEC #mk_pac @run, 35, '1989-09-09', 0, @pX7 OUTPUT, @ctaX OUTPUT, @cx5x;
EXEC #mk_pac @run, 26, '1997-07-07', 0, @pX6 OUTPUT, @ctaX OUTPUT, @cx0;
EXEC #mk_tutor @run, 7, @pX6, @rec, 0, @ctaT OUTPUT;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pX6, N', @correo_acceso = N''x', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un exmenor ya adulto con historial de tutor va a "Active su cuenta" (51061)', @sql, 51061;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = 2000000000, @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un paciente inexistente da 51242', @sql, 51242;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pX7, N', @correo_acceso = N''', @mail_a, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un correo que ya tiene cuenta da 51078', @sql, 51078;
SET @sql = CONCAT(@vc, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pX5, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: la sesion de un cajero da 51079', @sql, 51079;
SET @sql = CONCAT(N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = 0x00, @id_paciente = ', @pX5, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''', @hp, N''';');
EXEC #t N'Portal: un token que no existe no habilita (51075)', @sql, 51075;
SET @sql = CONCAT(@vt, N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = @t, @id_paciente = ', @pX5, N', @correo_acceso = N''', @mail_b, N''', @hash_contrasena = ''no-es-argon2'';');
EXEC #t N'Portal: un hash que no es Argon2id da 51009', @sql, 51009;

-- ===== 13. Permisos de la aplicacion (D-51) xd
IF EXISTS (SELECT 1 FROM #cfg WHERE usuario IS NOT NULL)
BEGIN
    SET @sql = CONCAT(N'EXEC dbo.usp_perfil_doctor @identificador_doctor = ''', @id_rec, N''';');
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_perfil_doctor (llega a su validacion, 51022)', @sql, 51022;
    SET @sql = CONCAT(N'EXEC dbo.usp_expediente_doctor @identificador_doctor = ''', @id_rec, N''', @folio_cita = ''CIT-2027-000001'';');
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_expediente_doctor (51022)', @sql, 51022;
    SET @sql = CONCAT(N'EXEC dbo.usp_resultado_servicio_doctor @identificador_doctor = ''', @id_rec, N''', @id_paciente = 1, @id_solicitud = 1;');
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_resultado_servicio_doctor (51022)', @sql, 51022;
    SET @sql = CONCAT(N'EXEC dbo.usp_caso_incompleto_doctor @identificador_doctor = ''', @id_rec, N''', @folio_cita = ''x'';');
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_caso_incompleto_doctor (51022)', @sql, 51022;
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_cuenta_propia_paciente (51079)', N'EXEC dbo.usp_cuenta_propia_paciente @id_cuenta_actor = 2000000000;', 51079;
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_elegir_reembolso_consulta_incompleta (51019)', N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta @id_cuenta_actor = 2000000000, @folio_cita = ''CIT-2027-999999'';', 51019;
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_consultar_pago_publico (51307)', N'EXEC dbo.usp_consultar_pago_publico @folio = ''x'', @codigo_referencia = ''x'';', 51307;
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_pagar_cita_publico (51307)', N'EXEC dbo.usp_pagar_cita_publico @folio = ''x'', @codigo_referencia = ''x'', @clave_idempotencia = ''00000000-0000-0000-0000-000000000001'';', 51307;
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_consultar_exmenor (51009)', N'EXEC dbo.usp_consultar_exmenor @curp = ''x'';', 51009;
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_activar_cuenta_exmenor (51009)', N'EXEC dbo.usp_activar_cuenta_exmenor @curp = ''x'', @correo = N''x'', @hash_contrasena = ''x'';', 51009;
    EXEC #como_app N'Permisos: la aplicacion ejecuta usp_habilitar_portal_paciente (51075 sin sesion)', N'EXEC dbo.usp_habilitar_portal_paciente @hash_token = 0x00, @id_paciente = 1, @correo_acceso = N''x@y.zz'', @hash_contrasena = ''$argon2id$x'';', 51075;
    -- Lo que no se concede: los procedimientos con referencia de tiempo, la funcion de la ventana y la tabla de partidas xd
    EXEC #como_app N'Permisos: la aplicacion no ejecuta usp_expediente_doctor_con_referencia (229)', N'EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = ''x'', @id_paciente = 1, @ref = ''2027-01-01'';', 229;
    EXEC #como_app N'Permisos: la aplicacion no ejecuta usp_resultado_servicio_doctor_con_referencia (229)', N'EXEC dbo.usp_resultado_servicio_doctor_con_referencia @identificador_doctor = ''x'', @id_paciente = 1, @id_solicitud = 1, @ref = ''2027-01-01'';', 229;
    EXEC #como_app N'Permisos: la aplicacion no ejecuta usp_elegir_reembolso_consulta_incompleta_con_referencia (229)', N'EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = 1, @folio_cita = ''x'', @ref = ''2027-01-01'';', 229;
    EXEC #como_app N'Permisos: la aplicacion no ejecuta usp_activar_cuenta_exmenor_con_referencia (229)', N'EXEC dbo.usp_activar_cuenta_exmenor_con_referencia @curp = ''x'', @correo = N''x'', @hash_contrasena = ''x'', @fecha_referencia = ''2027-01-01'';', 229;
    EXEC #como_app N'Permisos: la aplicacion no ejecuta usp_habilitar_portal_paciente_con_referencia (229)', N'EXEC dbo.usp_habilitar_portal_paciente_con_referencia @hash_token = 0x00, @id_paciente = 1, @correo_acceso = N''x'', @hash_contrasena = ''x'', @fecha_referencia = ''2027-01-01'';', 229;
    EXEC #como_app N'Permisos: la aplicacion no lee fn_doctor_puede_leer_expediente (229)', N'SELECT * FROM dbo.fn_doctor_puede_leer_expediente(1, 1, ''2027-01-01'');', 229;
    EXEC #como_app N'Permisos: la aplicacion no lee partida_alergia_receta (229)', N'SELECT COUNT(*) FROM dbo.partida_alergia_receta;', 229;
    EXEC #como_app N'Permisos: la aplicacion no escribe en partida_alergia_receta (229)', N'INSERT INTO dbo.partida_alergia_receta (id_receta, numero_linea, descripcion) VALUES (1, 1, N''x'');', 229;
    EXEC #como_app N'Permisos: la aplicacion no ejecuta fn_motivo_caso_incompleto sin permiso de funcion (229)', N'SELECT dbo.fn_motivo_caso_incompleto(''system'', N''x'');', 229;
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
