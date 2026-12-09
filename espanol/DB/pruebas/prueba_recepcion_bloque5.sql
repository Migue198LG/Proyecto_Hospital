/*
  prueba_recepcion_bloque5.sql xd
  Prueba autocontenida del bloque 5 (042_recepcion_pacientes_registro_bajas.sql): baja y reactivacion de pacientes (D-125) y tecnicos (D-126), busqueda y ficha
  del paciente, reserva por recepcion, registro de un menor por recepcion (D-124), registro de llegada con servicios (D-130), detalles de cita y servicio,
  consulta nunca iniciada (D-140), tipo de seguimiento retirado (D-131), reposiciones gratuitas pendientes y permisos xd
  Crea sus propias filas con un numero de corrida nuevo, asi que se puede correr varias veces. Las fechas fijas parten de R = hoy + 60 dias a las 16:00 UTC xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_recepcion_bloque5.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. Deja sus filas en esa copia; las bitacoras son de solo
  insercion y la prueba no desactiva disparadores ni restricciones xd
  Los numeros de error salen de la tabla #cod; ningun caso escribe un numero literal. En el texto de los lotes dinamicos, ~ vale una comilla simple xd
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
CREATE TABLE #cod (nombre varchar(40) NOT NULL PRIMARY KEY, numero int NOT NULL);
-- Valores de la corrida que los lotes dinamicos reciben como [[nombre]] xd
CREATE TABLE #k (nombre varchar(40) NOT NULL PRIMARY KEY, valor nvarchar(400) NOT NULL);
CREATE TABLE #ult (numero int NOT NULL, mensaje nvarchar(2048) NULL);
INSERT INTO #cod (nombre, numero) VALUES
    ('VALIDATION_ERROR', 51009), ('AGENDA_BUSY', 51010), ('SLOT_TAKEN', 51001), ('TOO_SOON_48H', 51003), ('PENDING_WITH_SAME_DOCTOR', 51005),
    ('AGE_SPECIALTY_MISMATCH', 51006), ('PATIENT_INACTIVE', 51007), ('GUARDIAN_REQUIRED', 51015), ('APPOINTMENT_NOT_FOUND', 51019),
    ('SESSION_INVALID', 51075), ('ACCOUNT_ACTION_NOT_ALLOWED', 51079), ('PATIENT_ACCESS_DENIED', 51082), ('ACCOUNT_STATE_UNCHANGED', 51080), ('PATIENT_ALREADY_REGISTERED', 51065),
    ('SERVICE_PURCHASE_NOT_FOUND', 51125), ('INCOMPLETE_DECLARATION_NOT_ALLOWED', 51146), ('INCOMPLETE_WINDOW_CLOSED', 51144), ('TECHNICIAN', 51172),
    ('PATIENT_RECORD_NOT_FOUND', 51242), ('MINOR_INVALID', 51250), ('MINOR_ADULT', 51251), ('MINOR_OTHER_GUARDIAN', 51252),
    ('PATIENT_DEACTIVATION_PENDING', 51340), ('PATIENT_DEACTIVATION_GUARDIAN', 51341), ('TECHNICIAN_DEACTIVATION_BLOCKED', 51342),
    ('TECHNICIAN_NOT_FOUND', 51343), ('GUARDIAN_NOT_ELIGIBLE', 51344);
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

-- Sustituye [[nombre]] por su valor y ~ por una comilla simple xd
CREATE PROCEDURE #sub @t nvarchar(max) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @t = REPLACE(@t, N'[[' + nombre + N']]', valor) FROM #k;
    SET @t = REPLACE(@t, N'~', N'''');
END;
GO

-- Ejecuta un lote y compara el error obtenido con el esperado (0 = exito); el mensaje queda en #ult. Cada lote ve @tREC, @tCAJ, @tDOC, @tNO y @R xd
CREATE PROCEDURE #c @caso nvarchar(250), @esperado int, @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @t nvarchar(max) = @sql, @r nvarchar(10) = (SELECT valor FROM #k WHERE nombre = 'run');
    SET @t = N'DECLARE @tREC binary(32) = HASHBYTES(''SHA2_256'', N''tok42-' + @r + N'-REC''), @tCAJ binary(32) = HASHBYTES(''SHA2_256'', N''tok42-' + @r + N'-CAJ''), '
        + N'@tDOC binary(32) = HASHBYTES(''SHA2_256'', N''tok42-' + @r + N'-DOC''), @tNO binary(32) = HASHBYTES(''SHA2_256'', N''tok42-nunca-existio''), '
        + N'@R datetime2(3) = CONVERT(datetime2(3), N''' + (SELECT valor FROM #k WHERE nombre = 'R') + N''', 126); ' + @t;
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
CREATE PROCEDURE #cn @caso nvarchar(250), @nombre varchar(40), @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @esp int = (SELECT numero FROM #cod WHERE nombre = @nombre);
    EXEC #c @caso, @esp, @sql;
END;
GO
-- Comprueba una condicion T-SQL xd
CREATE PROCEDURE #q @caso nvarchar(250), @cond nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ok bit = 0, @t nvarchar(max) = N'DECLARE @R datetime2(3) = CONVERT(datetime2(3), N''' + (SELECT valor FROM #k WHERE nombre = 'R') + N''', 126); SET @res_ = CASE WHEN ' + @cond + N' THEN 1 ELSE 0 END;';
    EXEC #sub @t OUTPUT;
    BEGIN TRY
        EXEC sys.sp_executesql @t, N'@res_ bit OUTPUT', @res_ = @ok OUTPUT;
    END TRY
    BEGIN CATCH
        PRINT N'  (error de la condicion: ' + ERROR_MESSAGE() + N')';
        SET @ok = 0;
    END CATCH;
    EXEC #verificar @caso, @ok, @cond;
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
    UNION ALL SELECT @nombre, 'paciente', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente AS t
    UNION ALL SELECT @nombre, 'paciente_tutor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.paciente_tutor AS t
    UNION ALL SELECT @nombre, 'tutor', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.tutor AS t
    UNION ALL SELECT @nombre, 'cita', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.cita AS t
    UNION ALL SELECT @nombre, 'solicitud_servicio', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.solicitud_servicio AS t
    UNION ALL SELECT @nombre, 'llegada', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.llegada AS t
    UNION ALL SELECT @nombre, 'caso', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.caso_seguimiento_consulta AS t;
END;
GO
-- Filas distintas entre la fotografia guardada y el estado actual, en los dos sentidos xd
CREATE PROCEDURE #igual @caso nvarchar(250), @nombre varchar(30)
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
CREATE PROCEDURE #rej @caso nvarchar(250), @nombre varchar(40), @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #foto 'previa';
    EXEC #cn @caso, @nombre, @sql;
    DECLARE @c2 nvarchar(250) = @caso + N' (sin escrituras)';
    EXEC #igual @c2, 'previa';
END;
GO

-- ============================================================ xd
-- Fixtures xd
-- ============================================================ xd
CREATE TABLE #cnt (n int IDENTITY(0,1) NOT NULL, x bit NULL);
GO

-- Cuenta de un rol xd
CREATE PROCEDURE #mk_cta @rol varchar(20), @etq varchar(30), @run int, @id int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
    VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = @rol), LOWER(@etq) + '.' + CAST(@run AS varchar(6)) + '@prueba.local', 'x');
    SET @id = SCOPE_IDENTITY();
END;
GO
-- Paciente: con cuenta propia opcional, activo opcional y telefono opcional; el apellido paterno lleva la etiqueta y la corrida xd
CREATE PROCEDURE #mk_pac @etq varchar(12), @run int, @nac date, @cuenta bit, @activo bit, @tel varchar(20), @id int OUTPUT, @id_cta int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int, @curp char(18);
    INSERT INTO #cnt (x) VALUES (NULL);
    SET @n = SCOPE_IDENTITY();
    SET @curp = 'PBX' + CHAR(65 + @n % 26) + CAST(@run AS char(4)) + RIGHT('00' + CAST(@n / 26 AS varchar(3)), 2) + 'HABCDEA0';
    SET @id_cta = NULL;
    IF @cuenta = 1
    BEGIN
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, LOWER(@etq) + '.' + CAST(@run AS varchar(6)) + '@prueba.local', 'x');
        SET @id_cta = SCOPE_IDENTITY();
    END;
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp, telefono, activo)
    VALUES (@id_cta, N'Prueba', N'B5' + @etq + CAST(@run AS varchar(6)), @nac, @curp, @tel, @activo);
    SET @id = SCOPE_IDENTITY();
END;
GO
-- Tutor con vinculo activo: la fila de tutor de la cuenta (o suelta si no hay cuenta) xd
CREATE PROCEDURE #mk_vinculo @id_menor int, @id_pac_tutor int, @id_rec int, @activo bit = 1, @id_tutor int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @id_tutor = NULL;
    SELECT @id_tutor = t.id_tutor FROM dbo.tutor AS t WHERE t.id_cuenta_usuario = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @id_pac_tutor);
    IF @id_tutor IS NULL
    BEGIN
        INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, genero, id_cuenta_registro)
        SELECT p.id_cuenta_usuario, p.nombre, p.apellido_paterno, p.fecha_nacimiento, p.genero, @id_rec FROM dbo.paciente AS p WHERE p.id_paciente = @id_pac_tutor;
        SET @id_tutor = SCOPE_IDENTITY();
    END;
    IF @activo = 1
        INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@id_menor, @id_tutor, N'Madre', @id_rec);
    ELSE
        INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, id_cuenta_vincula, fecha_vinculacion, fecha_desvinculacion, id_cuenta_desvincula, motivo_fin)
        VALUES (@id_menor, @id_tutor, N'Madre', 0, @id_rec, '2020-01-01', '2021-01-01', @id_rec, 'unlinked');
END;
GO
-- Doctor de prueba con su consultorio y bloques de turno completo los siete dias xd
CREATE PROCEDURE #mk_doc @run int, @n int, @cod char(3), @menores bit, @id_rec int, @id int OUTPUT, @room smallint OUTPUT, @id_cta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn char(2) = RIGHT('0' + CAST(@n AS varchar(2)), 2), @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = @cod);
    INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('B' + CAST(@run AS varchar(4)) + @nn, N'Consultorio de prueba del bloque 5 ' + @nn, 1);
    SET @room = SCOPE_IDENTITY();
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
    VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'doctor'), 'doc' + @nn + '.' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
    SET @id_cta = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES (@id_cta, 'PB5-' + CAST(@run AS varchar(4)) + '-' + @nn, N'Prueba', N'DoctorB5' + @nn + CAST(@run AS varchar(4)),
            'PBED' + CAST(@run AS char(4)) + @nn + 'HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores)
    VALUES (@id, 'PB5' + CAST(@run AS varchar(4)) + @nn, @esp, @esp, @menores);
    INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, id_cuenta_creacion)
    SELECT @id, t.id_turno, d.n, t.hora_inicio, t.hora_fin, @room, '2026-01-01', @id_rec
    FROM (VALUES (1), (2), (3), (4), (5), (6), (7)) AS d(n) CROSS JOIN dbo.turno AS t WHERE t.codigo IN ('morning', 'afternoon');
END;
GO
-- Tecnico del Laboratorio de Servicios generales xd
CREATE PROCEDURE #mk_tec @run int, @n int, @id int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn char(2) = RIGHT('0' + CAST(@n AS varchar(2)), 2);
    INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES ('PB5T-' + CAST(@run AS varchar(4)) + '-' + @nn, N'Prueba', N'TecnicoB5' + @nn + CAST(@run AS varchar(4)), 'PBET' + CAST(@run AS char(4)) + @nn + 'HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.tecnico (id_tecnico, id_especialidad) VALUES (@id, NULL);
END;
GO
-- Cita insertada directo (como en prueba_llegadas); en estado 2 nace con su linea de captura y su pago en linea xd
CREATE PROCEDURE #mk_cita @pac int, @doc int, @esp smallint, @room smallint, @inicio datetime2(3), @estado tinyint, @cuenta int, @id int OUTPUT,
    @vencida bit = 0, @sinpago bit = 0, @folio varchar(20) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    DECLARE @creacion datetime2(3) = CASE WHEN @estado = 1 AND @vencida = 0 THEN DATEADD(hour, -1, @inicio) ELSE DATEADD(day, -3, @inicio) END;
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    SELECT @folio, @pac, @doc, @esp, @room, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
           (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
           @estado, @inicio, DATEADD(minute, 120, @inicio), e.precio_consulta, DATEADD(hour, 8, @creacion), @cuenta, @creacion
    FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp;
    SET @id = SCOPE_IDENTITY();
    IF @estado IN (2, 6, 8) AND @sinpago = 0
    BEGIN
        DECLARE @lc int, @ev bigint, @monto decimal(12,2) = (SELECT precio FROM dbo.cita WHERE id_cita = @id);
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
        VALUES (@id, '8' + RIGHT('0000000000000000000' + CAST(@id AS varchar(19)), 19), @monto, DATEADD(day, -3, @inicio), DATEADD(hour, -64, @inicio), 'paid');
        SET @lc = SCOPE_IDENTITY();
        INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
        VALUES (@lc, 'b5-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', DATEADD(day, -3, @inicio), DATEADD(day, -3, @inicio));
        SET @ev = SCOPE_IDENTITY();
        INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
        VALUES (@lc, @ev, 'B5-' + CAST(NEWID() AS varchar(36)), @monto, DATEADD(day, -3, @inicio), DATEADD(day, -3, @inicio));
    END;
END;
GO
-- Llegada de una cita xd
CREATE PROCEDURE #llega_cita @cita int, @rec int, @cuando datetime2(3), @tutor int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, id_tutor) VALUES (@cita, @rec, @cuando, 'ine', @tutor);
END;
GO
-- Reserva de servicios con folio de la corrida; canal online o cashier; paciente o cliente sin cuenta xd
CREATE PROCEDURE #mk_reserva @canal varchar(10), @pac int, @cli int, @cta int, @creacion datetime2(3), @id int OUTPUT, @folio varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
    SET @folio = 'SRV-2027-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
    INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cliente_sin_cuenta, id_cuenta_reserva, fecha_creacion) VALUES (@folio, @canal, @pac, @cli, @cta, @creacion);
    SET @id = SCOPE_IDENTITY();
END;
GO
-- Solicitud del servicio general indicado; performed y arrival_registered llevan tecnico y llegada; no_show lleva desenlace xd
CREATE PROCEDURE #mk_sol @reserva int, @servicio nvarchar(80), @estado varchar(18), @inicio datetime2(3), @tec int, @recep int, @desenlace datetime2(3), @creacion datetime2(3), @id int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sv smallint, @precio decimal(12,2);
    SELECT @sv = s.id_servicio, @precio = s.precio FROM dbo.servicio AS s WHERE s.nombre = @servicio;
    INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado, fecha_fin_programado,
                                        id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento, id_tecnico_realiza, fecha_asignacion_tecnico, id_cuenta_asigna_tecnico,
                                        fecha_desenlace, fecha_creacion)
    VALUES (@sv, @servicio, @reserva, 1, @precio, @inicio, DATEADD(minute, 60, @inicio), dbo.fn_turno_servicio(@inicio), N'Laboratorio de Servicios generales', @estado,
            CASE WHEN @estado IN ('arrival_registered', 'performed') THEN @tec END,
            CASE WHEN @estado IN ('arrival_registered', 'performed') THEN DATEADD(minute, -5, @inicio) END,
            CASE WHEN @estado IN ('arrival_registered', 'performed') THEN @recep END,
            CASE WHEN @estado IN ('performed', 'no_show') THEN @desenlace END, @creacion);
    SET @id = SCOPE_IDENTITY();
    IF @estado IN ('arrival_registered', 'performed')
        INSERT INTO dbo.llegada (id_solicitud_servicio, id_cuenta_registra, fecha_llegada, tipo_documento_identidad) VALUES (@id, @recep, DATEADD(minute, -5, @inicio), 'ine');
END;
GO
-- Cobra una solicitud en caja: una venta finalizada con su linea (todo servicio se paga antes de realizarse) xd
CREATE PROCEDURE #pagar_caja @sol int, @cajero int, @fecha datetime2(3)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @v int, @nf int = NEXT VALUE FOR dbo.seq_folio_recibo_venta, @pac int, @cli int, @precio decimal(12,2);
    SELECT @pac = r.id_paciente, @cli = r.id_cliente_sin_cuenta, @precio = ss.precio_unitario FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    WHERE ss.id_solicitud_servicio = @sol;
    INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_paciente, id_cliente_sin_cuenta, estado, monto_total, fecha_finalizacion, fecha_creacion)
    VALUES ('VTA-2027-' + RIGHT('000000' + CAST(@nf AS varchar(6)), 6), @cajero, @pac, @cli, 'finalized', @precio, @fecha, DATEADD(minute, -1, @fecha));
    SET @v = SCOPE_IDENTITY();
    INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
    SELECT @v, 1, id_servicio, id_solicitud_servicio, 1, precio_unitario FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @sol;
END;
GO
-- Paga en linea la reserva de una solicitud xd
CREATE PROCEDURE #pagar_linea @sol int, @fecha datetime2(3)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ev bigint, @res int, @monto decimal(12,2);
    SELECT @res = ss.id_reserva_servicio, @monto = ss.precio_unitario FROM dbo.solicitud_servicio AS ss WHERE ss.id_solicitud_servicio = @sol;
    INSERT INTO dbo.evento_proveedor_pago (clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
    VALUES ('b5s-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @fecha, @fecha);
    SET @ev = SCOPE_IDENTITY();
    INSERT INTO dbo.pago_en_linea (id_reserva_servicio, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
    VALUES (@res, @ev, 'B5S-' + CAST(NEWID() AS varchar(36)), @monto, @fecha, @fecha);
END;
GO
-- Guarda el id de un fixture en #k xd
CREATE PROCEDURE #g @nombre varchar(40), @valor nvarchar(400)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #k WHERE nombre = @nombre;
    INSERT INTO #k VALUES (@nombre, @valor);
END;
GO

-- ============================================================ xd
-- Preparacion xd
-- ============================================================ xd
DECLARE @xa1 datetime2(3);
DECLARE @xa2 datetime2(3);
DECLARE @xa3 datetime2(3);
DECLARE @xa4 nvarchar(400);
DECLARE @xa5 datetime2(3);
DECLARE @xa6 datetime2(3);
DECLARE @xa7 datetime2(3);
DECLARE @xa8 nvarchar(400);
DECLARE @xa9 datetime2(3);
DECLARE @xa10 datetime2(3);
DECLARE @xa11 datetime2(3);
DECLARE @xa12 datetime2(3);
DECLARE @xa13 datetime2(3);
DECLARE @xa14 datetime2(3);
DECLARE @xa15 datetime2(3);
DECLARE @xa16 datetime2(3);
DECLARE @xa17 datetime2(3);
DECLARE @xa18 datetime2(3);
DECLARE @xa19 datetime2(3);
DECLARE @xa20 nvarchar(400);
DECLARE @xa21 datetime2(3);
DECLARE @xa22 datetime2(3);
DECLARE @xa23 datetime2(3);
DECLARE @xa24 datetime2(3);
DECLARE @xa25 datetime2(3);
DECLARE @xa26 nvarchar(400);
DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PB5-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));
DECLARE @R datetime2(3) = DATEADD(hour, 16, CAST(DATEADD(day, 60, CAST(SYSUTCDATETIME() AS date)) AS datetime2(3)));
DECLARE @hoy date = CAST(SYSUTCDATETIME() AS date);
EXEC #g 'run', @run;
EXEC #g 'R', N'<R>';
UPDATE #k SET valor = CONVERT(nvarchar(30), @R, 126) WHERE nombre = 'R';
DECLARE @i varchar(40);

-- Actores: una recepcionista propia y las sesiones del cajero y del doctor de la semilla (la sesion se siembra directo) xd
DECLARE @rec int, @caj int, @doc int, @cajSemilla int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001'),
        @docSemilla int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE r.codigo = 'doctor' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario),
        @recSemilla int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
EXEC #mk_cta 'receptionist', 'rec', @run, @rec OUTPUT;
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
SELECT v.id, HASHBYTES('SHA2_256', N'tok42-' + CAST(@run AS nvarchar(10)) + N'-' + v.etq), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7'
FROM (VALUES (@rec, N'REC'), (@cajSemilla, N'CAJ'), (@docSemilla, N'DOC')) AS v (id, etq);
EXEC #g 'rec', @rec;
EXEC #g 'recSemilla', @recSemilla;
EXEC #g 'cajSemilla', @cajSemilla;

-- Doctores: D1 (Medicina general, atiende menores), D3 (Cardiologia, no atiende menores) xd
DECLARE @d1 int, @r1 smallint, @c1 int, @d3 int, @r3 smallint, @c3 int;
EXEC #mk_doc @run, 1, 'MGE', 1, @rec, @d1 OUTPUT, @r1 OUTPUT, @c1 OUTPUT;
EXEC #mk_doc @run, 3, 'CAR', 0, @rec, @d3 OUTPUT, @r3 OUTPUT, @c3 OUTPUT;
DECLARE @eMGE smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE'), @eCAR smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR');
EXEC #g 'd1', @d1; EXEC #g 'r1', @r1; EXEC #g 'c1', @c1; EXEC #g 'd3', @d3; EXEC #g 'eMGE', @eMGE; EXEC #g 'eCAR', @eCAR;

-- Tecnicos: T1 atiende un servicio en curso, T2 sin servicios xd
DECLARE @t1 int, @t2 int;
EXEC #mk_tec @run, 1, @t1 OUTPUT;
EXEC #mk_tec @run, 2, @t2 OUTPUT;
EXEC #g 't1', @t1; EXEC #g 't2', @t2;

-- Pacientes xd
DECLARE @pA int, @pB int, @pC int, @pD int, @pE int, @mE int, @pF int, @pH int, @pBook int, @pMinorBook int, @pInact int, @cF int, @cE int, @cBook int, @cMinorBook int;
DECLARE @tutOk int, @tutNoAcc int, @tutInact int, @tutAccInact int, @cTutOk int, @cTutAccInact int, @pS1 int, @cS1 int, @pMS int, @tMS int, @mtMS int, @pFree int;
DECLARE @nac date = '1985-05-05', @nacMenor date = DATEADD(year, -9, @hoy), @tmp int, @ctmp int;
EXEC #mk_pac 'pA', @run, @nac, 1, 1, NULL, @pA OUTPUT;
EXEC #mk_pac 'pB', @run, @nac, 1, 1, NULL, @pB OUTPUT;
EXEC #mk_pac 'pC', @run, @nac, 1, 1, NULL, @pC OUTPUT;
EXEC #mk_pac 'pD', @run, @nac, 1, 1, NULL, @pD OUTPUT;
EXEC #mk_pac 'pE', @run, @nac, 1, 1, NULL, @pE OUTPUT, @cE OUTPUT;
EXEC #mk_pac 'mE', @run, @nacMenor, 0, 1, NULL, @mE OUTPUT;
EXEC #mk_pac 'pF', @run, @nac, 1, 1, NULL, @pF OUTPUT, @cF OUTPUT;
EXEC #mk_pac 'pH', @run, @nac, 0, 1, NULL, @pH OUTPUT;
EXEC #mk_pac 'pBook', @run, @nac, 1, 1, NULL, @pBook OUTPUT, @cBook OUTPUT;
EXEC #mk_pac 'pMinorBook', @run, @nacMenor, 0, 1, NULL, @pMinorBook OUTPUT;
EXEC #mk_pac 'pInact', @run, @nac, 1, 0, NULL, @pInact OUTPUT;
EXEC #mk_pac 'tutOk', @run, @nac, 1, 1, NULL, @tutOk OUTPUT, @cTutOk OUTPUT;
EXEC #mk_pac 'tutNoAcc', @run, @nac, 0, 1, NULL, @tutNoAcc OUTPUT;
EXEC #mk_pac 'tutInact', @run, @nac, 1, 0, NULL, @tutInact OUTPUT;
EXEC #mk_pac 'tutAccInact', @run, @nac, 1, 1, NULL, @tutAccInact OUTPUT, @cTutAccInact OUTPUT;
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE id_cuenta_usuario = @cTutAccInact;
-- Paciente de la busqueda: telefono y correo de contacto propios xd
EXEC #mk_pac 'pS1', @run, @nac, 1, 1, NULL, @pS1 OUTPUT, @cS1 OUTPUT;
UPDATE dbo.paciente SET telefono = '55-' + CAST(@run AS varchar(4)) + '-7788', correo_contacto = N'contacto.' + CAST(@run AS nvarchar(6)) + N'@prueba.local' WHERE id_paciente = @pS1;
-- Un nombre con signos que son comodines xd
EXEC #mk_pac 'pW', @run, @nac, 0, 1, NULL, @tmp OUTPUT;
UPDATE dbo.paciente SET nombre = N'Per%ez_[x]' + CAST(@run AS nvarchar(6)) WHERE id_paciente = @tmp;
EXEC #g 'pW', @tmp;
-- Un tutor con un menor de vinculo activo y el menor de otro tutor xd
DECLARE @tutE int;
EXEC #mk_vinculo @mE, @pE, @rec, 1, @tutE OUTPUT;
-- Menor de la reserva por recepcion con su tutor (cuenta propia del tutor) xd
EXEC #mk_vinculo @pMinorBook, @pBook, @rec, 1, @tmp OUTPUT;
EXEC #g 'pA', @pA; EXEC #g 'pB', @pB; EXEC #g 'pC', @pC; EXEC #g 'pD', @pD; EXEC #g 'pE', @pE; EXEC #g 'mE', @mE; EXEC #g 'pF', @pF; EXEC #g 'cF', @cF; EXEC #g 'pH', @pH;
EXEC #g 'pBook', @pBook; EXEC #g 'pMinorBook', @pMinorBook; EXEC #g 'pInact', @pInact; EXEC #g 'tutOk', @tutOk; EXEC #g 'tutNoAcc', @tutNoAcc;
EXEC #g 'tutInact', @tutInact; EXEC #g 'tutAccInact', @tutAccInact; EXEC #g 'pS1', @pS1; EXEC #g 'cS1', @cS1; EXEC #g 'tutE', @tutE;
-- Sesion de la cuenta de pF, para comprobar que la baja la revoca xd
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
VALUES (@cF, HASHBYTES('SHA2_256', N'tok42-' + CAST(@run AS nvarchar(10)) + N'-PAC'), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.8');

-- Citas de los casos de la baja (D-125) xd
DECLARE @idc int, @fol varchar(20);
EXEC #mk_cita @pA, @d1, @eMGE, @r1, @R, 1, @rec, @idc OUTPUT, 0, 0, @fol OUTPUT;  -- inicio R + 3 dias abajo
UPDATE dbo.cita SET fecha_inicio = DATEADD(day, 3, @R), fecha_fin = DATEADD(minute, 120, DATEADD(day, 3, @R)), fecha_creacion = DATEADD(hour, -1, DATEADD(day, 3, @R)),
       fecha_limite_pago = DATEADD(hour, 7, DATEADD(day, 3, @R)) WHERE id_cita = @idc;
EXEC #g 'folA', @fol;
DECLARE @inicioB datetime2(3) = DATEADD(day, 4, @R);
EXEC #mk_cita @pB, @d1, @eMGE, @r1, @inicioB, 2, @rec, @idc OUTPUT, 0, 0, @fol OUTPUT;
EXEC #g 'folB', @fol;

-- Servicios: reservas, solicitudes y pagos xd
DECLARE @svc nvarchar(80) = (SELECT TOP (1) s.nombre FROM dbo.servicio AS s WHERE s.ambito = 'general' AND s.activo = 1 ORDER BY s.id_servicio);
EXEC #g 'svc', @svc;
DECLARE @rs int, @rsf varchar(20), @ss int, @inicioS datetime2(3);
-- pC: por realizar, pagado en caja, dentro de 5 dias xd
SET @inicioS = DATEADD(day, 5, @R);
SET @xa1 = DATEADD(hour, -2, @inicioS);
EXEC #mk_reserva 'cashier', @pC, NULL, @cajSemilla, @xa1, @rs OUTPUT, @rsf OUTPUT;
SET @xa2 = DATEADD(hour, -2, @inicioS);
EXEC #mk_sol @rs, @svc, 'to_perform', @inicioS, NULL, NULL, NULL, @xa2, @ss OUTPUT;
SET @xa3 = DATEADD(hour, -1, @inicioS);
EXEC #pagar_caja @ss, @cajSemilla, @xa3;
EXEC #g 'ssC', @ss; EXEC #g 'folC', @rsf;
-- pD: llegada registrada con T1, de R - 30 min a R + 30 min xd
SET @inicioS = DATEADD(minute, -30, @R);
SET @xa4 = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @pD);
SET @xa5 = DATEADD(day, -1, @inicioS);
EXEC #mk_reserva 'online', @pD, NULL, @xa4, @xa5, @rs OUTPUT, @rsf OUTPUT;
SET @xa6 = DATEADD(day, -1, @inicioS);
EXEC #mk_sol @rs, @svc, 'arrival_registered', @inicioS, @t1, @rec, NULL, @xa6, @ss OUTPUT;
SET @xa7 = DATEADD(day, -1, @inicioS);
EXEC #pagar_linea @ss, @xa7;
SET @xa8 = CONVERT(nvarchar(30), DATEADD(minute, 30, @R), 126);
EXEC #g 'ssD', @ss; EXEC #g 'folD', @rsf; EXEC #g 'finD', @xa8;
-- pH (sin cuenta): citas que no bloquean y servicios Realizado y No acudio xd
DECLARE @ih datetime2(3);
SET @ih = DATEADD(day, -5, @R);
EXEC #mk_cita @pH, @d1, @eMGE, @r1, @ih, 7, @rec, @idc OUTPUT, 0, 1;
SET @ih = DATEADD(day, -6, @R);
EXEC #mk_cita @pH, @d1, @eMGE, @r1, @ih, 4, @rec, @idc OUTPUT, 0, 1;
SET @ih = DATEADD(day, 2, @R);
EXEC #mk_cita @pH, @d1, @eMGE, @r1, @ih, 1, @rec, @idc OUTPUT, 1, 1;
SET @inicioS = DATEADD(day, -3, @R);
SET @xa9 = DATEADD(hour, -2, @inicioS);
EXEC #mk_reserva 'cashier', @pH, NULL, @cajSemilla, @xa9, @rs OUTPUT, @rsf OUTPUT;
SET @xa10 = DATEADD(minute, 60, @inicioS);
SET @xa11 = DATEADD(hour, -2, @inicioS);
EXEC #mk_sol @rs, @svc, 'performed', @inicioS, @t1, @rec, @xa10, @xa11, @ss OUTPUT;
SET @xa12 = DATEADD(hour, -1, @inicioS);
EXEC #pagar_caja @ss, @cajSemilla, @xa12;
SET @inicioS = DATEADD(day, -4, @R);
SET @xa13 = DATEADD(hour, -2, @inicioS);
EXEC #mk_reserva 'cashier', @pH, NULL, @cajSemilla, @xa13, @rs OUTPUT, @rsf OUTPUT;
SET @xa14 = DATEADD(minute, 20, @inicioS);
SET @xa15 = DATEADD(hour, -2, @inicioS);
EXEC #mk_sol @rs, @svc, 'no_show', @inicioS, NULL, NULL, @xa14, @xa15, @ss OUTPUT;
SET @xa16 = DATEADD(hour, -1, @inicioS);
EXEC #pagar_caja @ss, @cajSemilla, @xa16;

-- Menor con servicio en linea y su tutor (ventana de llegada y registro de llegadas), y cliente sin cuenta menor con tutor xd
EXEC #mk_pac 'pMS', @run, @nacMenor, 0, 1, NULL, @pMS OUTPUT;
EXEC #mk_pac 'tMS', @run, @nac, 1, 1, NULL, @tmp OUTPUT, @ctmp OUTPUT;
EXEC #mk_vinculo @pMS, @tmp, @rec, 1, @tMS OUTPUT;
EXEC #g 'pMS', @pMS; EXEC #g 'tMS', @tMS;
DECLARE @sw datetime2(3) = DATEADD(day, 1, @R);
SET @xa17 = DATEADD(hour, -2, @sw);
EXEC #mk_reserva 'online', @pMS, NULL, @ctmp, @xa17, @rs OUTPUT, @rsf OUTPUT;
SET @xa18 = DATEADD(hour, -2, @sw);
EXEC #mk_sol @rs, @svc, 'to_perform', @sw, NULL, NULL, NULL, @xa18, @ss OUTPUT;
SET @xa19 = DATEADD(hour, -1, @sw);
EXEC #pagar_linea @ss, @xa19;
SET @xa20 = CONVERT(nvarchar(30), @sw, 126);
EXEC #g 'ssMS', @ss; EXEC #g 'folMS', @rsf; EXEC #g 'sw', @xa20;
-- pA: servicio por realizar sin pagar (not_applicable) xd
SET @inicioS = DATEADD(day, 3, @R);
SET @xa21 = DATEADD(hour, -2, @inicioS);
EXEC #mk_reserva 'cashier', @pA, NULL, @cajSemilla, @xa21, @rs OUTPUT, @rsf OUTPUT;
SET @xa22 = DATEADD(hour, -2, @inicioS);
EXEC #mk_sol @rs, @svc, 'to_perform', @inicioS, NULL, NULL, NULL, @xa22, @ss OUTPUT;
EXEC #g 'ssSinPago', @ss;
-- Cliente sin cuenta, menor, con tutor suelto; reserva de caja pagada xd
DECLARE @tutCli int, @cli int, @ssCli int;
INSERT INTO dbo.tutor (nombre, apellido_paterno, fecha_nacimiento, telefono) VALUES (N'TutorCli', N'B5' + CAST(@run AS nvarchar(6)), '1980-01-01', '5555550101');
SET @tutCli = SCOPE_IDENTITY();
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, genero, fecha_nacimiento, id_tutor, parentesco_tutor, id_cuenta_registro)
VALUES (N'ClienteMenor', N'B5' + CAST(@run AS nvarchar(6)), 'female', @nacMenor, @tutCli, N'Madre', @rec);
SET @cli = SCOPE_IDENTITY();
SET @inicioS = DATEADD(day, 2, @R);
SET @xa23 = DATEADD(hour, -2, @inicioS);
EXEC #mk_reserva 'cashier', NULL, @cli, @cajSemilla, @xa23, @rs OUTPUT, @rsf OUTPUT;
SET @xa24 = DATEADD(hour, -2, @inicioS);
EXEC #mk_sol @rs, @svc, 'to_perform', @inicioS, NULL, NULL, NULL, @xa24, @ssCli OUTPUT;
SET @xa25 = DATEADD(hour, -1, @inicioS);
EXEC #pagar_caja @ssCli, @cajSemilla, @xa25;
EXEC #g 'tutCli', @tutCli; EXEC #g 'ssCli', @ssCli; EXEC #g 'folCli', @rsf;
-- Cliente sin cuenta registrado de 17 anos con tutor que cumple 18 antes del servicio: el dia del servicio es adulto y no lleva tutor en la llegada (036) xd
DECLARE @cliAdulto int, @ssCliAdulto int, @inicioAdulto datetime2(3) = DATEADD(day, 4, @R);
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, genero, fecha_nacimiento, id_tutor, parentesco_tutor, id_cuenta_registro)
VALUES (N'ClienteCumple', N'B5' + CAST(@run AS nvarchar(6)), 'male', DATEADD(year, -18, CAST(@inicioAdulto AS date)), @tutCli, N'Padre', @rec);
SET @cliAdulto = SCOPE_IDENTITY();
EXEC #mk_reserva 'cashier', NULL, @cliAdulto, @cajSemilla, @xa23, @rs OUTPUT, @rsf OUTPUT;
EXEC #mk_sol @rs, @svc, 'to_perform', @inicioAdulto, NULL, NULL, NULL, @xa24, @ssCliAdulto OUTPUT;
EXEC #pagar_caja @ssCliAdulto, @cajSemilla, @xa25;
EXEC #g 'ssCliAdulto', @ssCliAdulto;
-- Paciente adulto sin cuenta que conserva un vinculo activo con un tutor (D-45: el vinculo termina solo al activar la cuenta adulta): su servicio no muestra tutor, como el registro xd
DECLARE @pAdLink int, @ssAdLink int;
EXEC #mk_pac 'pAdLink', @run, @nac, 0, 1, NULL, @pAdLink OUTPUT;
EXEC #mk_pac 'gAdLink', @run, @nac, 1, 1, NULL, @tmp OUTPUT, @ctmp OUTPUT;
EXEC #mk_vinculo @pAdLink, @tmp, @rec, 1, @tmp OUTPUT;
EXEC #mk_reserva 'cashier', @pAdLink, NULL, @cajSemilla, @xa23, @rs OUTPUT, @rsf OUTPUT;
EXEC #mk_sol @rs, @svc, 'to_perform', @inicioAdulto, NULL, NULL, NULL, @xa24, @ssAdLink OUTPUT;
EXEC #pagar_caja @ssAdLink, @cajSemilla, @xa25;
EXEC #g 'ssAdLink', @ssAdLink;
-- Servicio de hoy para el detalle con pago en caja y otro en linea (los dos ya estan arriba: C en caja, D y MS en linea) xd

-- Reposiciones: una inasistencia (estado 7) de pFree dentro del plazo, otra ya usada con su reposicion y una del paciente pH (plazo vencido a R + 3 dias) xd
EXEC #mk_pac 'pFree', @run, @nac, 1, 1, NULL, @pFree OUTPUT;
SET @ih = DATEADD(hour, -2, @R);
EXEC #mk_cita @pFree, @d1, @eMGE, @r1, @ih, 7, @rec, @idc OUTPUT, 0, 1, @fol OUTPUT;
SET @xa26 = CONVERT(nvarchar(30), @ih, 126);
EXEC #g 'folFree', @fol; EXEC #g 'ihFree', @xa26;
DECLARE @pUsada int, @citaOr int, @citaGr int, @fi varchar(20);
EXEC #mk_pac 'pUsada', @run, @nac, 1, 1, NULL, @pUsada OUTPUT;
SET @ih = DATEADD(hour, -4, @R);
EXEC #mk_cita @pUsada, @d1, @eMGE, @r1, @ih, 7, @rec, @citaOr OUTPUT, 0, 1, @fol OUTPUT;
EXEC #g 'folUsada', @fol;
SET @ih = DATEADD(day, 10, @R);
EXEC #mk_cita @pUsada, @d1, @eMGE, @r1, @ih, 2, @rec, @citaGr OUTPUT, 0, 1, @fi OUTPUT;
UPDATE dbo.cita SET precio = 0 WHERE id_cita = @citaGr;
INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo) VALUES (@citaGr, @citaOr, 'no_show');
EXEC #g 'folGr', @fi;
EXEC #g 'pUsada', @pUsada; EXEC #g 'pFree', @pFree;
GO

-- ============================================================ xd
-- P1 a P6: baja y reactivacion de pacientes (D-125; SPEC-011/CA-04) xd
-- ============================================================ xd
EXEC #rej N'P1: la baja con una cita en estado 1 da 51340 con su folio', 'PATIENT_DEACTIVATION_PENDING', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pA]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #q N'P1: el mensaje trae el folio CIT', N'(SELECT mensaje FROM #ult) LIKE N~%[[folA]]%~';
EXEC #rej N'P1: la baja con una cita en estado 2 da 51340', 'PATIENT_DEACTIVATION_PENDING', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pB]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #q N'P1: el mensaje trae el folio de la cita pagada', N'(SELECT mensaje FROM #ult) LIKE N~%[[folB]]%~';
EXEC #rej N'P1: la baja con un servicio por realizar da 51340 con el folio SRV', 'PATIENT_DEACTIVATION_PENDING', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pC]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #q N'P1: el mensaje trae el folio SRV', N'(SELECT mensaje FROM #ult) LIKE N~%[[folC]]%~';
EXEC #rej N'P1: la baja con un servicio con llegada registrada da 51340', 'PATIENT_DEACTIVATION_PENDING', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pD]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #q N'P1: el mensaje trae el folio de la llegada registrada', N'(SELECT mensaje FROM #ult) LIKE N~%[[folD]]%~';
-- P2: tutor activo xd
EXEC #rej N'P2: un tutor con un menor de vinculo activo da 51341', 'PATIENT_DEACTIVATION_GUARDIAN', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pE]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
GO
-- El tutor desvincula (034) y la baja procede xd
UPDATE dbo.paciente_tutor SET activo = 0, fecha_desvinculacion = SYSUTCDATETIME(), id_cuenta_desvincula = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = (SELECT valor FROM #k WHERE nombre = 'pE')), motivo_fin = 'unlinked'
WHERE id_paciente = (SELECT valor FROM #k WHERE nombre = 'mE') AND activo = 1;
GO
EXEC #c N'P2: despues de que el tutor desvincula, la baja procede', 0, N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pE]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #q N'P2: el tutor quedo inactivo', N'(SELECT activo FROM dbo.paciente WHERE id_paciente = [[pE]]) = 0';
-- P3: con cuenta, sesiones revocadas y un solo evento xd
CREATE TABLE #r (patientId int, isActive bit, changedAt datetime2(3), revokedSessions int);
GO
EXEC #c N'P3: la baja de un paciente con cuenta y una sesion', 0, N'DELETE FROM #r; INSERT INTO #r EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pF]], @activar = 0, @motivo = N~  Se muda de ciudad ~, @ip_cliente = ~10.1.1.1~, @fecha_referencia = @R;';
EXEC #q N'P3: el resultado trae patientId, isActive 0, changedAt y las sesiones revocadas', N'(SELECT COUNT(*) FROM #r WHERE patientId = [[pF]] AND isActive = 0 AND revokedSessions > 0 AND changedAt = @R) = 1';
EXEC #q N'P3: paciente inactivo, cuenta inactiva y sin sesiones vigentes', N'(SELECT CAST(p.activo AS int) + CAST(cu.activo AS int) FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario WHERE p.id_paciente = [[pF]]) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_cuenta_usuario = [[cF]] AND fecha_revocacion IS NULL)';
EXEC #q N'P3: un solo evento deactivated con el motivo limpio y la IP', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[cF]] AND tipo_evento = ~deactivated~ AND motivo = N~Se muda de ciudad~ AND ip_cliente = ~10.1.1.1~ AND tipo_actor = ~receptionist~) = 1 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[cF]] AND tipo_evento LIKE ~record%~) = 0';
EXEC #rej N'P3: repetir la baja da 51080', 'ACCOUNT_STATE_UNCHANGED', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pF]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #c N'P3: reactivar', 0, N'DELETE FROM #r; INSERT INTO #r EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pF]], @activar = 1, @motivo = N~Regresa~, @fecha_referencia = @R;';
EXEC #q N'P3: reactivado: paciente y cuenta activos, un evento reactivated, 0 sesiones revocadas', N'(SELECT CAST(p.activo AS int) + CAST(cu.activo AS int) FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario WHERE p.id_paciente = [[pF]]) = 2 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = [[cF]] AND tipo_evento = ~reactivated~) = 1 AND (SELECT revokedSessions FROM #r) = 0';
EXEC #rej N'P3: repetir la reactivacion da 51080', 'ACCOUNT_STATE_UNCHANGED', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pF]], @activar = 1, @motivo = N~Prueba~, @fecha_referencia = @R;';
-- P4 y P5: sin cuenta; cita en 7 o 4, cita 1 vencida y servicios Realizado y No acudio no bloquean xd
EXEC #c N'P5: pH tiene cita 7, cita 4, cita 1 vencida y servicios Realizado y No acudio y la baja procede', 0, N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pH]], @activar = 0, @motivo = N~Prueba~, @ip_cliente = ~10.1.1.2~, @fecha_referencia = @R;';
EXEC #q N'P4: sin cuenta, un evento record_deactivated con id_paciente y sin id_cuenta_usuario', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_paciente = [[pH]] AND tipo_evento = ~record_deactivated~ AND id_cuenta_usuario IS NULL AND motivo = N~Prueba~ AND ip_cliente = ~10.1.1.2~) = 1 AND (SELECT activo FROM dbo.paciente WHERE id_paciente = [[pH]]) = 0';
EXEC #c N'P4: reactivar el registro sin cuenta', 0, N'DELETE FROM #r; INSERT INTO #r EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pH]], @activar = 1, @motivo = N~Regresa~, @fecha_referencia = @R;';
EXEC #q N'P4: un evento record_reactivated y 0 sesiones revocadas', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_paciente = [[pH]] AND tipo_evento = ~record_reactivated~) = 1 AND (SELECT revokedSessions FROM #r) = 0 AND (SELECT activo FROM dbo.paciente WHERE id_paciente = [[pH]]) = 1';
-- El envoltorio concedido, sin referencia de tiempo xd
EXEC #c N'El envoltorio usp_cambiar_estado_paciente da de baja con el reloj real', 0, N'EXEC dbo.usp_cambiar_estado_paciente @hash_token = @tREC, @id_paciente = [[pFree]], @activar = 0, @motivo = N~Envoltorio~;';
EXEC #c N'El envoltorio reactiva', 0, N'EXEC dbo.usp_cambiar_estado_paciente @hash_token = @tREC, @id_paciente = [[pFree]], @activar = 1, @motivo = N~Envoltorio~;';
-- P6 xd
EXEC #rej N'P6: el cajero da 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tCAJ, @id_paciente = [[pH]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #rej N'P6: el doctor da 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tDOC, @id_paciente = [[pH]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #rej N'P6: una sesion que no existe da 51075', 'SESSION_INVALID', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tNO, @id_paciente = [[pH]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #rej N'P6: un paciente inexistente da 51242', 'PATIENT_RECORD_NOT_FOUND', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = 2147000000, @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #rej N'P6: un motivo en blanco da 51009', 'VALIDATION_ERROR', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pH]], @activar = 0, @motivo = N~  ~, @fecha_referencia = @R;';
EXEC #rej N'P6: un motivo de mas de 300 caracteres da 51009', 'VALIDATION_ERROR', N'DECLARE @m nvarchar(400) = REPLICATE(N~x~, 301); EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pH]], @activar = 0, @motivo = @m, @fecha_referencia = @R;';
GO

-- ============================================================ xd
-- T1 y T2: baja y reactivacion de tecnicos (D-126) xd
-- ============================================================ xd
EXEC #rej N'T1: un tecnico con una llegada de servicio sin terminar da 51342 con el folio', 'TECHNICIAN_DEACTIVATION_BLOCKED', N'EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @tREC, @id_tecnico = [[t1]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #q N'T1: el mensaje trae el folio del servicio en curso', N'(SELECT mensaje FROM #ult) LIKE N~%[[folD]]%~';
CREATE TABLE #rt (technicianId int, isActive bit, changedAt datetime2(3));
GO
EXEC #c N'T2: sin servicio en curso (ya paso su fin) la baja procede', 0, N'DECLARE @fut datetime2(3) = DATEADD(hour, 2, @R); DELETE FROM #rt; INSERT INTO #rt EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @tREC, @id_tecnico = [[t1]], @activar = 0, @motivo = N~Fin de contrato~, @ip_cliente = ~10.2.2.2~, @fecha_referencia = @fut;';
EXEC #q N'T2: resultado y un evento record_deactivated con id_empleado', N'(SELECT COUNT(*) FROM #rt WHERE technicianId = [[t1]] AND isActive = 0) = 1 AND (SELECT activo FROM dbo.empleado WHERE id_empleado = [[t1]]) = 0 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_empleado = [[t1]] AND tipo_evento = ~record_deactivated~ AND id_cuenta_usuario IS NULL AND id_paciente IS NULL AND motivo = N~Fin de contrato~ AND ip_cliente = ~10.2.2.2~ AND tipo_actor = ~receptionist~) = 1';
EXEC #rej N'T2: repetir la baja da 51080', 'ACCOUNT_STATE_UNCHANGED', N'EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @tREC, @id_tecnico = [[t1]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #c N'T2: reactivar con el envoltorio', 0, N'EXEC dbo.usp_cambiar_estado_tecnico @hash_token = @tREC, @id_tecnico = [[t1]], @activar = 1, @motivo = N~Regresa~;';
EXEC #q N'T2: reactivado con su evento record_reactivated', N'(SELECT activo FROM dbo.empleado WHERE id_empleado = [[t1]]) = 1 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_empleado = [[t1]] AND tipo_evento = ~record_reactivated~) = 1';
EXEC #c N'T2: un tecnico sin servicios se da de baja', 0, N'EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @tREC, @id_tecnico = [[t2]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #rej N'T2: un tecnico que no existe da 51343', 'TECHNICIAN_NOT_FOUND', N'EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @tREC, @id_tecnico = 2147000000, @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #rej N'T2: el cajero da 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @tCAJ, @id_tecnico = [[t2]], @activar = 1, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #rej N'T2: un motivo en blanco da 51009', 'VALIDATION_ERROR', N'EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @tREC, @id_tecnico = [[t2]], @activar = 1, @motivo = N~ ~, @fecha_referencia = @R;';
EXEC #rej N'T2: una sesion que no existe da 51075', 'SESSION_INVALID', N'EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @tNO, @id_tecnico = [[t2]], @activar = 1, @motivo = N~Prueba~, @fecha_referencia = @R;';
GO

-- ============================================================ xd
-- B1 y B2: busqueda de pacientes xd
-- ============================================================ xd
INSERT INTO #k SELECT 'curpM', N'RMBB' + RIGHT(N'0000' + valor, 4) + N'01HABCDEA0' FROM #k WHERE nombre = 'run';
INSERT INTO #k SELECT 'curpM2', N'RMBC' + RIGHT(N'0000' + valor, 4) + N'01HABCDEA0' FROM #k WHERE nombre = 'run';
INSERT INTO #k SELECT 'curpS1', curp FROM dbo.paciente WHERE id_paciente = (SELECT valor FROM #k WHERE nombre = 'pS1');
INSERT INTO #k SELECT 'curpPMS', curp FROM dbo.paciente WHERE id_paciente = (SELECT valor FROM #k WHERE nombre = 'pMS');
INSERT INTO #k SELECT 'curpME', curp FROM dbo.paciente WHERE id_paciente = (SELECT valor FROM #k WHERE nombre = 'mE');
CREATE TABLE #b (patientId int, fullName nvarchar(300), birthDate varchar(12), isMinor bit, curp varchar(30), phone varchar(30), contactEmail nvarchar(200), hasAccount bit, isActive bit, guardianId int, guardianName nvarchar(300));
GO
CREATE PROCEDURE #busca @caso nvarchar(250), @texto nvarchar(200), @cond nvarchar(400)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t nvarchar(max) = N'DELETE FROM #b; INSERT INTO #b EXEC dbo.usp_buscar_pacientes_recepcion @hash_token = @tREC, @texto = N~' + @texto + N'~;';
    EXEC #c @caso, 0, @t;
    DECLARE @c2 nvarchar(250) = @caso + N' (resultado)';
    EXEC #q @c2, @cond;
END;
GO
EXEC #busca N'B1: por CURP exacta', N'[[curpS1]]', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT patientId FROM #b) = [[pS1]]';
EXEC #busca N'B1: por folio de cita', N'[[folA]]', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT patientId FROM #b) = [[pA]]';
EXEC #busca N'B1: por folio de servicio de un paciente', N'[[folC]]', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT patientId FROM #b) = [[pC]]';
EXEC #busca N'B1: el folio de servicio de un cliente sin cuenta no devuelve a nadie', N'[[folCli]]', N'(SELECT COUNT(*) FROM #b) = 0';
EXEC #busca N'B1: por correo de contacto', N'contacto.[[run]]@prueba.local', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT patientId FROM #b) = [[pS1]]';
EXEC #busca N'B1: por correo de acceso', N'ps1.[[run]]@prueba.local', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT patientId FROM #b) = [[pS1]]';
EXEC #busca N'B1: por telefono con otro formato', N'55 [[run]] 7788', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT patientId FROM #b) = [[pS1]]';
EXEC #busca N'B1: por nombre sin distinguir mayusculas', N'PRUEBA b5ps1[[run]]', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT patientId FROM #b) = [[pS1]] AND (SELECT hasAccount FROM #b) = 1 AND (SELECT isActive FROM #b) = 1';
EXEC #busca N'B1: los comodines del texto no son comodines', N'Per%ez_[x][[run]]', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT patientId FROM #b) = [[pW]]';
EXEC #busca N'B1: un texto de solo comodines no devuelve todo', N'%%%', N'(SELECT COUNT(*) FROM #b) = 0';
EXEC #busca N'B1: un adulto no es menor ni trae tutor', N'B5pBook[[run]]', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT isMinor FROM #b) = 0 AND (SELECT guardianId FROM #b) IS NULL';
EXEC #busca N'B1: un menor trae su tutor activo', N'B5pMinorBook[[run]]', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT isMinor FROM #b) = 1 AND (SELECT guardianId FROM #b) IS NOT NULL AND (SELECT guardianName FROM #b) LIKE N~%B5pBook[[run]]%~';
EXEC #busca N'B1: un paciente inactivo sale con isActive 0', N'B5pInact[[run]]', N'(SELECT COUNT(*) FROM #b) = 1 AND (SELECT isActive FROM #b) = 0';
EXEC #rej N'B2: dos caracteres dan 51009', 'VALIDATION_ERROR', N'EXEC dbo.usp_buscar_pacientes_recepcion @hash_token = @tREC, @texto = N~ab~;';
EXEC #rej N'B2: mas de 100 caracteres da 51009, no se trunca', 'VALIDATION_ERROR', N'DECLARE @x nvarchar(300) = REPLICATE(N~a~, 101); EXEC dbo.usp_buscar_pacientes_recepcion @hash_token = @tREC, @texto = @x;';
EXEC #rej N'B2: el cajero da 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_buscar_pacientes_recepcion @hash_token = @tCAJ, @texto = N~abc~;';
EXEC #rej N'B2: una sesion que no existe da 51075', 'SESSION_INVALID', N'EXEC dbo.usp_buscar_pacientes_recepcion @hash_token = @tNO, @texto = N~abc~;';
GO

-- ============================================================ xd
-- F1: ficha del paciente y envoltorio de beneficios con 51242 xd
-- ============================================================ xd
CREATE TABLE #f1 (patientId int, fullName nvarchar(300), birthDate varchar(12), isMinor bit, curp varchar(30), phone varchar(30), contactEmail nvarchar(200), hasAccount bit, isActive bit, guardianId int, guardianName nvarchar(300), gender varchar(20), createdAt datetime2(3));
CREATE TABLE #f2 (relation varchar(8), guardianId int, patientId int, name nvarchar(300), birthDate varchar(12), phone varchar(30), email nvarchar(200), relationship nvarchar(60), hasAccount bit);
CREATE TABLE #f3 (folio varchar(20), specialty nvarchar(100), doctor nvarchar(200), startAt datetime2(3), statusCode varchar(18), [status] nvarchar(60), paid bit, isFree bit);
CREATE TABLE #f4 (requestId int, folio varchar(20), [service] nvarchar(120), laboratory nvarchar(120), startAt datetime2(3), statusCode varchar(18), [status] nvarchar(40), paid bit);
GO
EXEC #c N'F1: conjunto 1 de un paciente', 0, N'DELETE FROM #f1; INSERT INTO #f1 EXEC dbo.usp_ficha_paciente_recepcion @hash_token = @tREC, @id_paciente = [[pC]], @conjunto = 1;';
EXEC #q N'F1: encabezado con cuenta, adulto y sin tutor', N'(SELECT COUNT(*) FROM #f1 WHERE patientId = [[pC]] AND hasAccount = 1 AND isMinor = 0 AND guardianId IS NULL AND curp IS NOT NULL) = 1';
EXEC #c N'F1: conjunto 4 de servicios', 0, N'DELETE FROM #f4; INSERT INTO #f4 EXEC dbo.usp_ficha_paciente_recepcion @hash_token = @tREC, @id_paciente = [[pC]], @conjunto = 4;';
EXEC #q N'F1: el servicio de pC sale por realizar y pagado', N'(SELECT COUNT(*) FROM #f4 WHERE folio = N~[[folC]]~ AND statusCode = ~to_perform~ AND paid = 1) = 1';
EXEC #c N'F1: conjunto 3 de citas', 0, N'DELETE FROM #f3; INSERT INTO #f3 EXEC dbo.usp_ficha_paciente_recepcion @hash_token = @tREC, @id_paciente = [[pB]], @conjunto = 3;';
EXEC #q N'F1: la cita pagada de pB sale con paid 1 y no gratuita', N'(SELECT COUNT(*) FROM #f3 WHERE folio = N~[[folB]]~ AND paid = 1 AND isFree = 0) = 1';
EXEC #c N'F1: conjunto 2 de un menor trae a su tutor', 0, N'DELETE FROM #f2; INSERT INTO #f2 EXEC dbo.usp_ficha_paciente_recepcion @hash_token = @tREC, @id_paciente = [[pMinorBook]], @conjunto = 2;';
EXEC #q N'F1: el menor tiene un vinculo guardian activo con su parentesco', N'(SELECT COUNT(*) FROM #f2 WHERE relation = ~guardian~ AND guardianId IS NOT NULL AND patientId = [[pBook]] AND hasAccount = 1 AND relationship = N~Madre~) = 1';
EXEC #c N'F1: conjunto 2 del tutor trae a sus menores', 0, N'DELETE FROM #f2; INSERT INTO #f2 EXEC dbo.usp_ficha_paciente_recepcion @hash_token = @tREC, @id_paciente = [[pBook]], @conjunto = 2;';
EXEC #q N'F1: el tutor ve al menor con relation minor', N'(SELECT COUNT(*) FROM #f2 WHERE relation = ~minor~ AND patientId = [[pMinorBook]]) = 1';
EXEC #rej N'F1: un paciente que no existe da 51242', 'PATIENT_RECORD_NOT_FOUND', N'EXEC dbo.usp_ficha_paciente_recepcion @hash_token = @tREC, @id_paciente = 2147000000;';
EXEC #rej N'F1: el cajero da 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_ficha_paciente_recepcion @hash_token = @tCAJ, @id_paciente = [[pC]];';
EXEC #rej N'F1: un conjunto que no existe da 51009', 'VALIDATION_ERROR', N'EXEC dbo.usp_ficha_paciente_recepcion @hash_token = @tREC, @id_paciente = [[pC]], @conjunto = 9;';
EXEC #rej N'F1: beneficios de recepcion con un paciente que no existe da 51242', 'PATIENT_RECORD_NOT_FOUND', N'EXEC dbo.usp_listar_beneficios_gratuitos_recepcion @identificador_recepcion = ~REC-00001~, @id_paciente = 2147000000;';
EXEC #c N'F1: beneficios de recepcion con un paciente que existe sigue igual', 0, N'EXEC dbo.usp_listar_beneficios_gratuitos_recepcion @identificador_recepcion = ~REC-00001~, @id_paciente = [[pFree]];';
GO

-- ============================================================ xd
-- A1: reserva de una cita por recepcion (reloj real) xd
-- ============================================================ xd
DECLARE @loc datetime2(3) = DATEADD(hour, 10, CAST(DATEADD(day, 10, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)) AS datetime2(3)));
DECLARE @u1 nvarchar(40) = CONVERT(nvarchar(40), dbo.fn_utc_desde_local(@loc), 126), @u2 nvarchar(40) = CONVERT(nvarchar(40), dbo.fn_utc_desde_local(DATEADD(day, 2, @loc)), 126), @u3 nvarchar(40) = CONVERT(nvarchar(40), dbo.fn_utc_desde_local(DATEADD(day, 1, @loc)), 126);
EXEC #g 'ini1', @u1; EXEC #g 'ini2', @u2; EXEC #g 'ini3', @u3;
GO
EXEC #c N'A1: recepcion agenda una cita para un adulto con la cuenta de recepcion', 0, N'DECLARE @ini datetimeoffset(3) = TODATETIMEOFFSET(CONVERT(datetime2(3), N~[[ini1]]~, 126), ~+00:00~); EXEC dbo.usp_agendar_cita_recepcion @hash_token = @tREC, @id_paciente = [[pBook]], @id_doctor = [[d1]], @id_especialidad = [[eMGE]], @fecha_inicio = @ini;';
EXEC #q N'A1: la cita queda en estado 1, de pBook, agendada por la cuenta de recepcion y con linea de captura', N'(SELECT COUNT(*) FROM dbo.cita AS c WHERE c.id_paciente = [[pBook]] AND c.id_estado_cita = 1 AND c.id_cuenta_agenda = [[rec]] AND c.fecha_inicio = CONVERT(datetime2(3), N~[[ini1]]~, 126) AND EXISTS (SELECT 1 FROM dbo.linea_captura AS l WHERE l.id_cita = c.id_cita)) = 1';
EXEC #rej N'A1: otra cita pendiente con el mismo medico da 51005', 'PENDING_WITH_SAME_DOCTOR', N'DECLARE @ini datetimeoffset(3) = TODATETIMEOFFSET(CONVERT(datetime2(3), N~[[ini3]]~, 126), ~+00:00~); EXEC dbo.usp_agendar_cita_recepcion @hash_token = @tREC, @id_paciente = [[pBook]], @id_doctor = [[d1]], @id_especialidad = [[eMGE]], @fecha_inicio = @ini;';
EXEC #q N'A1: el mensaje de 51005 trae el folio de la cita pendiente', N'(SELECT mensaje FROM #ult) LIKE N~%CIT-%~';
EXEC #c N'A1: un menor con un medico que atiende menores se agenda', 0, N'DECLARE @ini datetimeoffset(3) = TODATETIMEOFFSET(CONVERT(datetime2(3), N~[[ini2]]~, 126), ~+00:00~); EXEC dbo.usp_agendar_cita_recepcion @hash_token = @tREC, @id_paciente = [[pMinorBook]], @id_doctor = [[d1]], @id_especialidad = [[eMGE]], @fecha_inicio = @ini;';
EXEC #rej N'A1: un menor con un medico que no atiende menores da 51006', 'AGE_SPECIALTY_MISMATCH', N'DECLARE @ini datetimeoffset(3) = TODATETIMEOFFSET(CONVERT(datetime2(3), N~[[ini3]]~, 126), ~+00:00~); EXEC dbo.usp_agendar_cita_recepcion @hash_token = @tREC, @id_paciente = [[pMinorBook]], @id_doctor = [[d3]], @id_especialidad = [[eCAR]], @fecha_inicio = @ini;';
EXEC #rej N'A1: un paciente inactivo da 51007', 'PATIENT_INACTIVE', N'DECLARE @ini datetimeoffset(3) = TODATETIMEOFFSET(CONVERT(datetime2(3), N~[[ini3]]~, 126), ~+00:00~); EXEC dbo.usp_agendar_cita_recepcion @hash_token = @tREC, @id_paciente = [[pInact]], @id_doctor = [[d1]], @id_especialidad = [[eMGE]], @fecha_inicio = @ini;';
EXEC #rej N'A1: un paciente que no existe da 51242', 'PATIENT_RECORD_NOT_FOUND', N'DECLARE @ini datetimeoffset(3) = TODATETIMEOFFSET(CONVERT(datetime2(3), N~[[ini3]]~, 126), ~+00:00~); EXEC dbo.usp_agendar_cita_recepcion @hash_token = @tREC, @id_paciente = 2147000000, @id_doctor = [[d1]], @id_especialidad = [[eMGE]], @fecha_inicio = @ini;';
EXEC #rej N'A1: el cajero da 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'DECLARE @ini datetimeoffset(3) = TODATETIMEOFFSET(CONVERT(datetime2(3), N~[[ini3]]~, 126), ~+00:00~); EXEC dbo.usp_agendar_cita_recepcion @hash_token = @tCAJ, @id_paciente = [[pA]], @id_doctor = [[d1]], @id_especialidad = [[eMGE]], @fecha_inicio = @ini;';
EXEC #rej N'A1: sin fecha da 51009', 'VALIDATION_ERROR', N'EXEC dbo.usp_agendar_cita_recepcion @hash_token = @tREC, @id_paciente = [[pA]], @id_doctor = [[d1]], @id_especialidad = [[eMGE]], @fecha_inicio = NULL;';
GO

-- ============================================================ xd
-- M1: registro de un menor por recepcion con un tutor existente (D-124) xd
-- ============================================================ xd
CREATE TABLE #m (patientId int, fullName nvarchar(300), guardianId int, guardianName nvarchar(300));
GO
EXEC #c N'M1: recepcion registra a un menor con un tutor que es paciente adulto activo con cuenta', 0, N'DECLARE @nac date = DATEADD(year, -6, CAST(SYSUTCDATETIME() AS date)); DELETE FROM #m; INSERT INTO #m EXEC dbo.usp_registrar_menor_recepcion_con_referencia @hash_token = @tREC, @id_paciente_tutor = [[tutOk]], @curp = ~[[curpM]]~, @nombre = N~  Luisito ~, @apellido_paterno = N~Menor~, @apellido_materno = N~B5~, @fecha_nacimiento = @nac, @genero = ~male~, @parentesco = N~Padre~, @ip_cliente = ~10.3.3.3~, @fecha_referencia = @R;';
EXEC #q N'M1: el resultado trae el paciente, el nombre limpio y el tutor', N'(SELECT COUNT(*) FROM #m WHERE fullName = N~Luisito Menor B5~ AND guardianId IS NOT NULL AND guardianName LIKE N~%B5tutOk[[run]]%~) = 1';
EXEC #q N'M1: el menor no tiene cuenta, lo registro la recepcionista y su vinculo esta activo', N'(SELECT COUNT(*) FROM dbo.paciente AS p JOIN dbo.paciente_tutor AS pt ON pt.id_paciente = p.id_paciente WHERE p.curp = ~[[curpM]]~ AND p.id_cuenta_usuario IS NULL AND p.id_cuenta_registro = [[rec]] AND p.activo = 1 AND pt.activo = 1 AND pt.parentesco = N~Padre~ AND pt.id_cuenta_vincula = [[rec]]) = 1';
EXEC #q N'M1: la fila de tutor del paciente tutor se creo una sola vez', N'(SELECT COUNT(*) FROM dbo.tutor WHERE id_cuenta_usuario = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = [[tutOk]])) = 1';
EXEC #q N'M1: un evento record_registered con id_paciente, la IP y sin cuenta', N'(SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta AS b JOIN dbo.paciente AS p ON p.id_paciente = b.id_paciente WHERE p.curp = ~[[curpM]]~ AND b.tipo_evento = ~record_registered~ AND b.id_cuenta_usuario IS NULL AND b.ip_cliente = ~10.3.3.3~ AND b.tipo_actor = ~receptionist~) = 1';
EXEC #c N'M1: un segundo menor del mismo tutor reusa su fila de tutor (envoltorio)', 0, N'DECLARE @nac date = DATEADD(year, -3, CAST(SYSUTCDATETIME() AS date)); EXEC dbo.usp_registrar_menor_recepcion @hash_token = @tREC, @id_paciente_tutor = [[tutOk]], @curp = ~[[curpM2]]~, @nombre = N~Anita~, @apellido_paterno = N~Menor~, @fecha_nacimiento = @nac, @genero = ~female~, @parentesco = N~Madre~;';
EXEC #q N'M1: una sola fila de tutor y dos menores activos', N'(SELECT COUNT(*) FROM dbo.tutor WHERE id_cuenta_usuario = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = [[tutOk]])) = 1 AND (SELECT COUNT(*) FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor WHERE t.id_cuenta_usuario = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = [[tutOk]]) AND pt.activo = 1) = 2';
GO
CREATE PROCEDURE #menor @caso nvarchar(250), @nombre varchar(40), @tutor varchar(20), @curp nvarchar(30), @extra nvarchar(200) = N'', @token nvarchar(10) = N'@tREC'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t nvarchar(max) = N'DECLARE @nac date = DATEADD(year, -6, CAST(SYSUTCDATETIME() AS date)); EXEC dbo.usp_registrar_menor_recepcion_con_referencia @hash_token = ' + @token
        + N', @id_paciente_tutor = ' + @tutor + N', @curp = ~' + @curp + N'~, @nombre = N~X~, @apellido_paterno = N~Y~, @fecha_nacimiento = @nac, @genero = ~male~, @parentesco = N~Padre~, @fecha_referencia = @R;';
    IF @extra <> N'' SET @t = REPLACE(@t, N'@nac,', @extra + N',');
    EXEC #rej @caso, @nombre, @t;
END;
GO
EXEC #menor N'M1: la misma CURP con un vinculo activo da 51252', 'MINOR_OTHER_GUARDIAN', N'[[tutOk]]', N'[[curpM]]';
EXEC #menor N'M1: la CURP de un menor ya vinculado a otro tutor da 51252', 'MINOR_OTHER_GUARDIAN', N'[[tutOk]]', N'[[curpPMS]]';
EXEC #menor N'M1: la CURP de un paciente ya registrado sin vinculo da 51065', 'PATIENT_ALREADY_REGISTERED', N'[[tutOk]]', N'[[curpME]]';
EXEC #menor N'M1: una persona mayor de edad da 51251', 'MINOR_ADULT', N'[[tutOk]]', N'RMBD000001HABCDEA0', N'~1990-01-01~';
EXEC #menor N'M1: una CURP mal formada da 51250', 'MINOR_INVALID', N'[[tutOk]]', N'NOVALIDA';
EXEC #menor N'M1: un tutor sin cuenta da 51344', 'GUARDIAN_NOT_ELIGIBLE', N'[[tutNoAcc]]', N'RMBF000001HABCDEA0';
EXEC #menor N'M1: un tutor inactivo da 51344', 'GUARDIAN_NOT_ELIGIBLE', N'[[tutInact]]', N'RMBF000002HABCDEA0';
EXEC #menor N'M1: un tutor con la cuenta inactiva da 51344', 'GUARDIAN_NOT_ELIGIBLE', N'[[tutAccInact]]', N'RMBF000003HABCDEA0';
EXEC #menor N'M1: un menor sin cuenta como tutor da 51344', 'GUARDIAN_NOT_ELIGIBLE', N'[[pMS]]', N'RMBF000004HABCDEA0';
-- Un menor con cuenta activa y paciente activo: la unica condicion que lo rechaza es la edad, asi que prueba la rama de mayoria de edad del tutor xd
DECLARE @runM int = (SELECT valor FROM #k WHERE nombre = 'run'), @nacMenorCta date = DATEADD(year, -10, CAST(SYSUTCDATETIME() AS date)), @idMenorCta int;
EXEC #mk_pac 'tMinCta', @runM, @nacMenorCta, 1, 1, NULL, @idMenorCta OUTPUT;
EXEC #g 'tMinCta', @idMenorCta;
EXEC #q N'M1: el menor del caso siguiente tiene cuenta activa y paciente activo', N'(SELECT COUNT(*) FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario WHERE p.id_paciente = [[tMinCta]] AND p.activo = 1 AND cu.activo = 1 AND dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(SYSUTCDATETIME() AS date)) < 18) = 1';
EXEC #menor N'M1: un menor con cuenta activa como tutor da 51344 (rama de la edad)', 'GUARDIAN_NOT_ELIGIBLE', N'[[tMinCta]]', N'RMBF000007HABCDEA0';
-- 034 redefinido en 042: un tutor con la cuenta activa y paciente.activo = 0 (la baja ya confirmada) no vincula a un menor desde el portal: 51082 y ninguna fila de vinculo, solo la relectura dentro de la transaccion lo rechaza xd
DECLARE @idGInact int, @ctaGInact int;
EXEC #mk_pac 'gInactCta', @runM, '1985-05-05', 1, 0, NULL, @idGInact OUTPUT, @ctaGInact OUTPUT;
EXEC #g 'gInactCta', @idGInact;
EXEC #q N'M1: el tutor del caso siguiente tiene la cuenta activa y el paciente inactivo', N'(SELECT COUNT(*) FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario WHERE p.id_paciente = [[gInactCta]] AND p.activo = 0 AND cu.activo = 1) = 1';
EXEC #rej N'M1: vincular un menor desde el portal con el paciente tutor inactivo y la cuenta activa da 51082', 'PATIENT_ACCESS_DENIED', N'DECLARE @cta int = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = [[gInactCta]]), @nac date = DATEADD(year, -5, CAST(SYSUTCDATETIME() AS date)); EXEC dbo.usp_vincular_menor_tutor @id_cuenta_actor = @cta, @curp = ~RMBF000008HABCDEA0~, @nombre = N~Menor~, @apellido_paterno = N~Inactivo~, @fecha_nacimiento = @nac, @genero = ~male~, @parentesco = N~Padre~;';
EXEC #q N'M1: no quedo ni el menor ni su vinculo', N'NOT EXISTS (SELECT 1 FROM dbo.paciente WHERE curp = ~RMBF000008HABCDEA0~) AND NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor WHERE t.id_cuenta_usuario = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = [[gInactCta]]))';
EXEC #menor N'M1: un tutor que no existe da 51242', 'PATIENT_RECORD_NOT_FOUND', N'2147000000', N'RMBF000005HABCDEA0';
EXEC #menor N'M1: el cajero da 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'[[tutOk]]', N'RMBF000006HABCDEA0', N'', N'@tCAJ';
GO

-- ============================================================ xd
-- Fixtures de R1, D1, I1 e I2 xd
-- ============================================================ xd
CREATE PROCEDURE #mk_i @n int, @dias int, @llega bit
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @R datetime2(3) = CONVERT(datetime2(3), (SELECT valor FROM #k WHERE nombre = 'R'), 126), @run int = (SELECT valor FROM #k WHERE nombre = 'run');
    DECLARE @d1 int = (SELECT valor FROM #k WHERE nombre = 'd1'), @r1 smallint = (SELECT valor FROM #k WHERE nombre = 'r1'), @eMGE smallint = (SELECT valor FROM #k WHERE nombre = 'eMGE'), @rec int = (SELECT valor FROM #k WHERE nombre = 'rec');
    DECLARE @p int, @idc int, @fol varchar(20), @s datetime2(3) = DATEADD(day, @dias, @R), @nom varchar(20) = 'pI' + CAST(@n AS varchar(2)), @etq varchar(20) = 'folI' + CAST(@n AS varchar(2)), @tutor int;
    EXEC #mk_pac @nom, @run, '1985-05-05', 0, 1, NULL, @p OUTPUT;
    EXEC #mk_cita @p, @d1, @eMGE, @r1, @s, 2, @rec, @idc OUTPUT, 0, 0, @fol OUTPUT;
    IF @llega = 1 EXEC #llega_cita @idc, @rec, @s;
    EXEC #g @etq, @fol;
    EXEC #g @nom, @p;
END;
GO
EXEC #mk_i 1, 20, 1;
EXEC #mk_i 2, 21, 0;
EXEC #mk_i 3, 22, 1;
EXEC #mk_i 4, 23, 1;
GO

-- ============================================================ xd
-- R1: registro de llegadas con servicios (D-130) xd
-- ============================================================ xd
CREATE PROCEDURE #reg @caso nvarchar(250), @ref nvarchar(200), @id nvarchar(40), @cond nvarchar(1000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t nvarchar(max) = N'(SELECT COUNT(*) FROM dbo.fn_registro_llegadas(' + @ref + N') AS x WHERE x.kind = ~service~ AND x.itemId = ' + @id + N' AND ' + @cond + N') = 1';
    EXEC #q @caso, @t;
END;
GO
EXEC #reg N'R1: servicio cobrado en caja y por realizar, antes de la ventana', N'DATEADD(minute, -20, DATEADD(day, 5, @R))', N'[[ssC]]', N'x.folio = N~[[folC]]~ AND x.statusCode = ~to_perform~ AND x.paid = 1 AND x.isFree = 0 AND x.channel = ~reception~ AND x.windowState = ~before~ AND x.doctor IS NULL AND x.[service] = N~[[svc]]~ AND x.place = N~Laboratorio de Servicios generales~ AND x.isMinor = 0 AND x.guardianId IS NULL AND x.technician IS NULL';
EXEC #reg N'R1: a 10 minutos del inicio la ventana esta abierta', N'DATEADD(minute, -10, DATEADD(day, 5, @R))', N'[[ssC]]', N'x.windowState = ~open~';
EXEC #reg N'R1: pasada la ventana sin llegada el servicio es No acudio y la ventana no aplica', N'DATEADD(minute, 30, DATEADD(day, 5, @R))', N'[[ssC]]', N'x.statusCode = ~no_show~ AND x.windowState = ~not_applicable~';
EXEC #reg N'R1: servicio en linea con llegada: arrived, tecnico y hora de llegada', N'@R', N'[[ssD]]', N'x.statusCode = ~arrival_registered~ AND x.windowState = ~arrived~ AND x.channel = ~online~ AND x.technician IS NOT NULL AND x.arrivedAt IS NOT NULL AND x.paid = 1';
EXEC #reg N'R1: servicio sin pagar no aplica a la ventana', N'@R', N'[[ssSinPago]]', N'x.paid = 0 AND x.windowState = ~not_applicable~';
EXEC #reg N'R1: servicio de un menor trae a su tutor activo', N'@R', N'[[ssMS]]', N'x.isMinor = 1 AND x.guardianId = [[tMS]] AND x.guardianName IS NOT NULL AND x.channel = ~online~';
EXEC #reg N'R1: servicio de un cliente sin cuenta menor trae su tutor', N'@R', N'[[ssCli]]', N'x.isMinor = 1 AND x.guardianId = [[tutCli]] AND x.guardianName LIKE N~TutorCli%~ AND x.patient LIKE N~ClienteMenor%~ AND x.channel = ~reception~';
EXEC #reg N'R1: un cliente sin cuenta que cumple 18 antes del servicio es adulto: sin tutor, como en la llegada de 036', N'@R', N'[[ssCliAdulto]]', N'x.isMinor = 0 AND x.guardianId IS NULL AND x.guardianName IS NULL AND x.patient LIKE N~ClienteCumple%~';
EXEC #reg N'R1: un paciente adulto con un vinculo activo no muestra tutor en el registro', N'@R', N'[[ssAdLink]]', N'x.isMinor = 0 AND x.guardianId IS NULL AND x.guardianName IS NULL AND x.patient LIKE N~%pAdLink%~';
EXEC #q N'R1: los servicios del registro son los de fn_servicios_recepcion, y al reves', N'NOT EXISTS ((SELECT requestId, localDate FROM dbo.fn_servicios_recepcion(@R)) EXCEPT (SELECT itemId, localDate FROM dbo.fn_registro_llegadas(@R) WHERE kind = ~service~)) AND NOT EXISTS ((SELECT itemId, localDate FROM dbo.fn_registro_llegadas(@R) WHERE kind = ~service~) EXCEPT (SELECT requestId, localDate FROM dbo.fn_servicios_recepcion(@R)))';
GO
-- Copia literal de fn_registro_llegadas de 017 (la que existia antes de 042), solo para comparar la rama de consultas fila por fila; se borra al terminar xd
CREATE OR ALTER FUNCTION dbo.fn_registro_llegadas_ref017 (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT CAST('consultation' AS varchar(12)) AS kind,
       c.id_cita AS itemId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(m.es_menor AS bit) AS isMinor,
       CASE WHEN m.es_menor = 1 THEN g.id_tutor END AS guardianId,
       CASE WHEN m.es_menor = 1 THEN g.nombre_tutor END AS guardianName,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       CAST(NULL AS nvarchar(120)) AS [service],
       co.codigo AS place,
       CAST(NULL AS nvarchar(180)) AS technician,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS localDate,
       t.nombre AS shift,
       CAST(ef.id_estado AS varchar(18)) AS statusCode,
       ec.nombre AS [status],
       CAST(CASE WHEN c.precio = 0
                 OR EXISTS (SELECT 1 FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
                            WHERE lc.id_cita = c.id_cita)
                 THEN 1 ELSE 0 END AS bit) AS paid,
       CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree,
       CAST(CASE r.codigo WHEN 'patient' THEN 'online' WHEN 'receptionist' THEN 'reception' END AS varchar(10)) AS channel,
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN l.id_llegada IS NOT NULL THEN 'arrived'
                 WHEN ef.id_estado <> 2 THEN 'not_applicable'
                 WHEN @ref < DATEADD(minute, -15, c.fecha_inicio) THEN 'before'
                 WHEN @ref <= DATEADD(minute, 15, c.fecha_inicio) THEN 'open'
                 ELSE 'closed' END AS varchar(14)) AS windowState
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
JOIN dbo.turno AS t ON t.id_turno = c.id_turno
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = c.id_cuenta_agenda
JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT TOP (1) tu.id_tutor AS id_tutor,
                    tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
             FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
             WHERE pt.id_paciente = c.id_paciente AND pt.activo = 1
             ORDER BY pt.id_paciente_tutor) AS g;
GO
EXEC #q N'R1: la rama de consultas devuelve exactamente lo mismo que la funcion de 017 en cuatro instantes (todas las columnas, en los dos sentidos)', N'NOT EXISTS ((SELECT * FROM dbo.fn_registro_llegadas_ref017(@R) EXCEPT SELECT * FROM dbo.fn_registro_llegadas(@R) WHERE kind = ~consultation~) UNION ALL (SELECT * FROM dbo.fn_registro_llegadas(@R) WHERE kind = ~consultation~ EXCEPT SELECT * FROM dbo.fn_registro_llegadas_ref017(@R))) AND NOT EXISTS ((SELECT * FROM dbo.fn_registro_llegadas_ref017(DATEADD(day, 20, @R)) EXCEPT SELECT * FROM dbo.fn_registro_llegadas(DATEADD(day, 20, @R)) WHERE kind = ~consultation~) UNION ALL (SELECT * FROM dbo.fn_registro_llegadas(DATEADD(day, 20, @R)) WHERE kind = ~consultation~ EXCEPT SELECT * FROM dbo.fn_registro_llegadas_ref017(DATEADD(day, 20, @R)))) AND NOT EXISTS ((SELECT * FROM dbo.fn_registro_llegadas_ref017(DATEADD(day, 90, @R)) EXCEPT SELECT * FROM dbo.fn_registro_llegadas(DATEADD(day, 90, @R)) WHERE kind = ~consultation~) UNION ALL (SELECT * FROM dbo.fn_registro_llegadas(DATEADD(day, 90, @R)) WHERE kind = ~consultation~ EXCEPT SELECT * FROM dbo.fn_registro_llegadas_ref017(DATEADD(day, 90, @R)))) AND NOT EXISTS ((SELECT * FROM dbo.fn_registro_llegadas_ref017(SYSUTCDATETIME()) EXCEPT SELECT * FROM dbo.fn_registro_llegadas(SYSUTCDATETIME()) WHERE kind = ~consultation~) UNION ALL (SELECT * FROM dbo.fn_registro_llegadas(SYSUTCDATETIME()) WHERE kind = ~consultation~ EXCEPT SELECT * FROM dbo.fn_registro_llegadas_ref017(SYSUTCDATETIME()))) AND (SELECT COUNT(*) FROM dbo.fn_registro_llegadas_ref017(@R)) > 5';
EXEC #q N'R1: una fila de consulta por cita, sin duplicados de la rama de servicios', N'(SELECT COUNT(*) FROM dbo.fn_registro_llegadas(@R) WHERE kind = ~consultation~) = (SELECT COUNT(*) FROM dbo.cita)';
EXEC #q N'R1: la rama de consultas conserva sus columnas (cita pagada de pB)', N'(SELECT COUNT(*) FROM dbo.fn_registro_llegadas(@R) AS x WHERE x.kind = ~consultation~ AND x.folio = N~[[folB]]~ AND x.statusCode = ~2~ AND x.paid = 1 AND x.isFree = 0 AND x.channel = ~reception~ AND x.[service] IS NULL AND x.technician IS NULL AND x.windowState = ~before~) = 1';
EXEC #q N'R1: la vista trae las dos clases de fila', N'EXISTS (SELECT 1 FROM dbo.vw_registro_llegadas WHERE kind = ~service~ AND itemId = [[ssC]]) AND EXISTS (SELECT 1 FROM dbo.vw_registro_llegadas WHERE kind = ~consultation~ AND folio = N~[[folB]]~)';
EXEC #q N'R1: la vista trae las 22 columnas en el orden de 017', N'(SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N~dbo.vw_registro_llegadas~)) = 22 AND (SELECT name FROM sys.columns WHERE object_id = OBJECT_ID(N~dbo.vw_registro_llegadas~) AND column_id = 1) = ~kind~ AND (SELECT name FROM sys.columns WHERE object_id = OBJECT_ID(N~dbo.vw_registro_llegadas~) AND column_id = 22) = ~windowState~';
DROP FUNCTION dbo.fn_registro_llegadas_ref017;
GO

-- ============================================================ xd
-- I1 e I2: consulta nunca iniciada (D-140) y barrido de la ventana clinica xd
-- ============================================================ xd
CREATE TABLE #en (folio varchar(20), patient nvarchar(300), doctor nvarchar(300), room varchar(20), startAt datetime2(3), startedAt datetime2(3), windowEndsAt datetime2(3), canDeclare bit, arrivedAt datetime2(3));
GO
EXEC #q N'I1: la vista de consultas en curso trae la consulta nunca iniciada con llegada, sin inicio y sin poder declarar antes de la hora', N'(SELECT COUNT(*) FROM dbo.vw_consultas_en_curso_recepcion WHERE folio = N~[[folI1]]~ AND startedAt IS NULL AND canDeclare = 0 AND arrivedAt IS NOT NULL) = 1';
EXEC #q N'I1: la cita sin llegada no esta en la vista', N'NOT EXISTS (SELECT 1 FROM dbo.vw_consultas_en_curso_recepcion WHERE folio = N~[[folI2]]~)';
EXEC #q N'I1: la vista conserva sus columnas y suma arrivedAt al final', N'(SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N~dbo.vw_consultas_en_curso_recepcion~)) = 9 AND (SELECT name FROM sys.columns WHERE object_id = OBJECT_ID(N~dbo.vw_consultas_en_curso_recepcion~) AND column_id = 9) = ~arrivedAt~';
EXEC #rej N'I1: antes de la hora de inicio da 51146', 'INCOMPLETE_DECLARATION_NOT_ALLOWED', N'DECLARE @x datetime2(3) = DATEADD(hour, -1, (SELECT fecha_inicio FROM dbo.cita WHERE folio = N~[[folI1]]~)); EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = N~[[folI1]]~, @id_cuenta = [[rec]], @tipo = ~receptionist~, @motivo = N~Prueba~, @atencion = ~none~, @fecha_referencia = @x;';
EXEC #rej N'I1: con la hora cumplida pero sin llegada da 51146', 'INCOMPLETE_DECLARATION_NOT_ALLOWED', N'DECLARE @x datetime2(3) = DATEADD(hour, 1, (SELECT fecha_inicio FROM dbo.cita WHERE folio = N~[[folI2]]~)); EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = N~[[folI2]]~, @id_cuenta = [[rec]], @tipo = ~receptionist~, @motivo = N~Prueba~, @atencion = ~none~, @fecha_referencia = @x;';
EXEC #rej N'I1: el medico no declara sin consulta iniciada, da 51146', 'INCOMPLETE_DECLARATION_NOT_ALLOWED', N'DECLARE @x datetime2(3) = DATEADD(hour, 1, (SELECT fecha_inicio FROM dbo.cita WHERE folio = N~[[folI1]]~)); EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = N~[[folI1]]~, @id_cuenta = [[c1]], @tipo = ~doctor~, @motivo = N~Prueba~, @atencion = ~none~, @fecha_referencia = @x;';
EXEC #rej N'I1: sin consulta iniciada la atencion partial da 51009', 'VALIDATION_ERROR', N'DECLARE @x datetime2(3) = DATEADD(hour, 1, (SELECT fecha_inicio FROM dbo.cita WHERE folio = N~[[folI1]]~)); EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = N~[[folI1]]~, @id_cuenta = [[rec]], @tipo = ~receptionist~, @motivo = N~Prueba~, @atencion = ~partial~, @fecha_referencia = @x;';
EXEC #c N'I1: recepcion declara incompleta una consulta pagada con llegada que nunca se inicio', 0, N'DECLARE @x datetime2(3) = DATEADD(hour, 1, (SELECT fecha_inicio FROM dbo.cita WHERE folio = N~[[folI1]]~)); EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = N~[[folI1]]~, @id_cuenta = [[rec]], @tipo = ~receptionist~, @motivo = N~No se presento el medico~, @atencion = ~none~, @ip_cliente = ~10.4.4.4~, @fecha_referencia = @x;';
EXEC #q N'I1: la cita queda en estado 8 y el caso sin receta ni atencion', N'(SELECT id_estado_cita FROM dbo.cita WHERE folio = N~[[folI1]]~) = 8 AND (SELECT COUNT(*) FROM dbo.caso_seguimiento_consulta AS k JOIN dbo.cita AS c ON c.id_cita = k.id_cita WHERE c.folio = N~[[folI1]]~ AND k.id_receta IS NULL AND k.atencion_brindada = ~none~) = 1';
EXEC #q N'I1: ya no sale en la vista de consultas en curso', N'NOT EXISTS (SELECT 1 FROM dbo.vw_consultas_en_curso_recepcion WHERE folio = N~[[folI1]]~)';
EXEC #cn N'I1: con la ventana de 24 h vencida da 51144 y deja la cita en 8', 'INCOMPLETE_WINDOW_CLOSED', N'DECLARE @x datetime2(3) = DATEADD(hour, 25, (SELECT fecha_inicio FROM dbo.cita WHERE folio = N~[[folI3]]~)); EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = N~[[folI3]]~, @id_cuenta = [[rec]], @tipo = ~receptionist~, @motivo = N~Prueba~, @atencion = ~none~, @fecha_referencia = @x;';
EXEC #q N'I1: la cita de la ventana vencida quedo en estado 8', N'(SELECT id_estado_cita FROM dbo.cita WHERE folio = N~[[folI3]]~) = 8';
EXEC #c N'I2: el barrido de la ventana clinica marca la consulta nunca iniciada de 25 h', 0, N'DECLARE @x datetime2(3) = DATEADD(hour, 25, (SELECT fecha_inicio FROM dbo.cita WHERE folio = N~[[folI4]]~)), @m int; EXEC dbo.usp_barrer_ventana_clinica @fecha_referencia = @x, @marcadas = @m OUTPUT; IF @m < 1 THROW 50001, N~el barrido no marco nada~, 1;';
EXEC #q N'I2: la consulta quedo en estado 8 y la que no tenia llegada sigue en 2', N'(SELECT id_estado_cita FROM dbo.cita WHERE folio = N~[[folI4]]~) = 8 AND (SELECT id_estado_cita FROM dbo.cita WHERE folio = N~[[folI2]]~) = 2';
GO

-- ============================================================ xd
-- D1: detalle de una cita y de un servicio xd
-- ============================================================ xd
CREATE TABLE #dc (folio varchar(20), patientId int, patient nvarchar(300), isMinor bit, guardianName nvarchar(300), specialty nvarchar(100), doctor nvarchar(300), room varchar(20), startAt datetime2(3), endAt datetime2(3), statusCode varchar(18), [status] nvarchar(60), isFree bit, paid bit, paidAt datetime2(3), paymentDeadline datetime2(3), refundState varchar(12), arrivedAt datetime2(3), arrivalRegisteredBy nvarchar(300), identityDocumentType varchar(20), arrivalGuardianName nvarchar(300), replacesFolio varchar(20), replacementFolio varchar(20));
CREATE TABLE #dh (seq int IDENTITY(1,1) NOT NULL, fromStatus nvarchar(60), toStatus nvarchar(60), changedAt datetime2(3), actor nvarchar(100));
CREATE TABLE #dq (requestedAt datetime2(3), reason nvarchar(400), decision varchar(20), decidedAt datetime2(3));
CREATE TABLE #ds (requestId int, folio varchar(20), customer nvarchar(300), customerKind varchar(10), isMinor bit, guardianName nvarchar(300), [service] nvarchar(120), laboratory nvarchar(120), startAt datetime2(3), endAt datetime2(3), statusCode varchar(18), [status] nvarchar(40), paid bit, paymentChannel varchar(10), paidAt datetime2(3), bookingChannel varchar(10), purchasedAt datetime2(3), arrivedAt datetime2(3), arrivalRegisteredBy nvarchar(300), identityDocumentType varchar(20), technician nvarchar(300));
GO
CREATE PROCEDURE #dcita @caso nvarchar(250), @folio nvarchar(40), @cond nvarchar(1000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @t nvarchar(max) = N'DELETE FROM #dc; INSERT INTO #dc EXEC dbo.usp_detalle_cita_recepcion @hash_token = @tREC, @folio_cita = N~' + @folio + N'~, @conjunto = 1;';
    EXEC #c @caso, 0, @t;
    DECLARE @c2 nvarchar(250) = @caso + N' (resultado)';
    EXEC #q @c2, @cond;
END;
GO
EXEC #dcita N'D1: cita pendiente de pago: plazo, sin pago, sin llegada', N'[[folA]]', N'(SELECT COUNT(*) FROM #dc WHERE statusCode = ~1~ AND paid = 0 AND paidAt IS NULL AND paymentDeadline IS NOT NULL AND arrivedAt IS NULL AND refundState IS NULL AND isFree = 0 AND room IS NOT NULL AND specialty IS NOT NULL) = 1';
EXEC #dcita N'D1: cita pagada: fecha de pago y sin plazo', N'[[folB]]', N'(SELECT COUNT(*) FROM #dc WHERE statusCode = ~2~ AND paid = 1 AND paidAt IS NOT NULL AND paymentDeadline IS NULL AND isMinor = 0) = 1';
EXEC #dcita N'D1: cita con llegada trae documento y quien la registro', N'[[folI1]]', N'(SELECT COUNT(*) FROM #dc WHERE arrivedAt IS NOT NULL AND identityDocumentType = ~ine~ AND statusCode = ~8~) = 1';
EXEC #dcita N'D1: la inasistencia con reposicion trae el folio de la gratuita', N'[[folUsada]]', N'(SELECT COUNT(*) FROM #dc WHERE replacementFolio = N~[[folGr]]~ AND replacesFolio IS NULL) = 1';
EXEC #dcita N'D1: la cita gratuita trae el folio de la que reemplaza y es gratuita', N'[[folGr]]', N'(SELECT COUNT(*) FROM #dc WHERE replacesFolio = N~[[folUsada]]~ AND isFree = 1 AND replacementFolio IS NULL) = 1';
EXEC #c N'D1: historial de estados de una cita que pasa de 2 a 8', 0, N'DELETE FROM #dh; INSERT INTO #dh (fromStatus, toStatus, changedAt, actor) EXEC dbo.usp_detalle_cita_recepcion @hash_token = @tREC, @folio_cita = N~[[folI1]]~, @conjunto = 2;';
-- El INSERT ... EXEC de arriba nombra las 4 columnas del conjunto 2 (fromStatus, toStatus, changedAt, actor): si agregara una (por ejemplo el motivo) fallaria; seq da el orden de llegada xd
EXEC #q N'D1: el historial esta en orden ascendente, termina en el paso de Pagada pendiente por atender a Atencion incompleta y cada fila lleva su actor', N'(SELECT COUNT(*) FROM #dh) >= 1 AND NOT EXISTS (SELECT 1 FROM #dh WHERE actor IS NULL OR LTRIM(RTRIM(actor)) = N~~ OR toStatus IS NULL OR changedAt IS NULL) AND NOT EXISTS (SELECT 1 FROM #dh AS a JOIN #dh AS b ON b.seq > a.seq AND b.changedAt < a.changedAt) AND (SELECT TOP (1) toStatus FROM #dh ORDER BY seq DESC) = N~Atención incompleta~ AND (SELECT TOP (1) fromStatus FROM #dh ORDER BY seq DESC) = N~Pagada pendiente por atender~';
EXEC #c N'D1: una solicitud de cancelacion del doctor sobre la cita pagada', 0, N'INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo) SELECT c.id_cita, c.id_doctor, N~Motivo de prueba del doctor~ FROM dbo.cita AS c WHERE c.folio = N~[[folB]]~;';
EXEC #c N'D1: solicitudes de cancelacion de una cita (conjunto 3)', 0, N'DELETE FROM #dq; INSERT INTO #dq EXEC dbo.usp_detalle_cita_recepcion @hash_token = @tREC, @folio_cita = N~[[folB]]~, @conjunto = 3;';
EXEC #q N'D1: el conjunto 3 trae la solicitud pendiente con su motivo y sin decision', N'(SELECT COUNT(*) FROM #dq WHERE reason = N~Motivo de prueba del doctor~ AND decision = ~pending~ AND decidedAt IS NULL AND requestedAt IS NOT NULL) = 1';
EXEC #rej N'D1: una cita que no existe da 51019', 'APPOINTMENT_NOT_FOUND', N'EXEC dbo.usp_detalle_cita_recepcion @hash_token = @tREC, @folio_cita = N~CIT-0000-000000~;';
EXEC #rej N'D1: el cajero da 51079 en la cita', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_detalle_cita_recepcion @hash_token = @tCAJ, @folio_cita = N~[[folB]]~;';
EXEC #rej N'D1: el doctor da 51079 en la cita', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_detalle_cita_recepcion @hash_token = @tDOC, @folio_cita = N~[[folB]]~;';
EXEC #c N'D1: detalle del servicio cobrado en caja', 0, N'DELETE FROM #ds; INSERT INTO #ds EXEC dbo.usp_detalle_servicio_recepcion @hash_token = @tREC, @id_solicitud_servicio = [[ssC]];';
EXEC #q N'D1: servicio de caja: reservado y cobrado en recepcion y caja, sin llegada', N'(SELECT COUNT(*) FROM #ds WHERE folio = N~[[folC]]~ AND customerKind = ~patient~ AND statusCode = ~to_perform~ AND paid = 1 AND paymentChannel = ~cashier~ AND bookingChannel = ~reception~ AND paidAt IS NOT NULL AND purchasedAt IS NOT NULL AND arrivedAt IS NULL AND technician IS NULL AND isMinor = 0) = 1';
EXEC #c N'D1: detalle del servicio en linea con llegada', 0, N'DELETE FROM #ds; INSERT INTO #ds EXEC dbo.usp_detalle_servicio_recepcion @hash_token = @tREC, @id_solicitud_servicio = [[ssD]];';
EXEC #q N'D1: servicio en linea: pagado y reservado en linea, con llegada, documento y tecnico', N'(SELECT COUNT(*) FROM #ds WHERE statusCode = ~arrival_registered~ AND paymentChannel = ~online~ AND bookingChannel = ~online~ AND arrivedAt IS NOT NULL AND identityDocumentType = ~ine~ AND technician IS NOT NULL) = 1';
EXEC #c N'D1: detalle del servicio de un cliente sin cuenta menor', 0, N'DELETE FROM #ds; INSERT INTO #ds EXEC dbo.usp_detalle_servicio_recepcion @hash_token = @tREC, @id_solicitud_servicio = [[ssCli]];';
EXEC #q N'D1: cliente sin cuenta menor con su tutor', N'(SELECT COUNT(*) FROM #ds WHERE customerKind = ~walk_in~ AND isMinor = 1 AND guardianName LIKE N~TutorCli%~ AND customer LIKE N~ClienteMenor%~) = 1';
EXEC #c N'D1: detalle del servicio de un menor con tutor', 0, N'DELETE FROM #ds; INSERT INTO #ds EXEC dbo.usp_detalle_servicio_recepcion @hash_token = @tREC, @id_solicitud_servicio = [[ssMS]];';
EXEC #q N'D1: paciente menor con su tutor activo', N'(SELECT COUNT(*) FROM #ds WHERE customerKind = ~patient~ AND isMinor = 1 AND guardianName IS NOT NULL AND bookingChannel = ~online~) = 1';
EXEC #c N'D1: detalle del servicio de un cliente que cumple 18 antes del servicio', 0, N'DELETE FROM #ds; INSERT INTO #ds EXEC dbo.usp_detalle_servicio_recepcion @hash_token = @tREC, @id_solicitud_servicio = [[ssCliAdulto]];';
EXEC #q N'D1: ese cliente es adulto el dia del servicio y no trae tutor', N'(SELECT COUNT(*) FROM #ds WHERE customerKind = ~walk_in~ AND isMinor = 0 AND guardianName IS NULL AND customer LIKE N~ClienteCumple%~) = 1';
EXEC #c N'D1: detalle del servicio de un paciente adulto con vinculo activo', 0, N'DELETE FROM #ds; INSERT INTO #ds EXEC dbo.usp_detalle_servicio_recepcion @hash_token = @tREC, @id_solicitud_servicio = [[ssAdLink]];';
EXEC #q N'D1: ese paciente adulto no trae tutor ni es menor, igual que el registro', N'(SELECT COUNT(*) FROM #ds WHERE customerKind = ~patient~ AND isMinor = 0 AND guardianName IS NULL) = 1';
EXEC #rej N'D1: una solicitud que no existe da 51125', 'SERVICE_PURCHASE_NOT_FOUND', N'EXEC dbo.usp_detalle_servicio_recepcion @hash_token = @tREC, @id_solicitud_servicio = 2147000000;';
EXEC #rej N'D1: el cajero da 51079 en el servicio', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_detalle_servicio_recepcion @hash_token = @tCAJ, @id_solicitud_servicio = [[ssC]];';
GO

-- ============================================================ xd
-- S1: seguimiento sin "Sin llegada a 15 minutos" (D-131) xd
-- ============================================================ xd
-- Citas de hoy para la vista de seguimiento (reloj real): con llegada y ya terminada, y sin llegada xd
DECLARE @n datetime2(3) = SYSUTCDATETIME();
DECLARE @h datetime2(3) = DATETIMEFROMPARTS(YEAR(@n), MONTH(@n), DAY(@n), DATEPART(hour, @n), 0, 0, 0);
DECLARE @s1 datetime2(3) = DATEADD(hour, -3, @h), @s2 datetime2(3) = DATEADD(hour, -5, @h);
DECLARE @run int = (SELECT valor FROM #k WHERE nombre = 'run'), @d1 int = (SELECT valor FROM #k WHERE nombre = 'd1'), @r1 smallint = (SELECT valor FROM #k WHERE nombre = 'r1'), @eMGE smallint = (SELECT valor FROM #k WHERE nombre = 'eMGE'), @rec int = (SELECT valor FROM #k WHERE nombre = 'rec');
DECLARE @p int, @idc int, @fol varchar(20);
EXEC #mk_pac 'pS2', @run, '1985-05-05', 0, 1, NULL, @p OUTPUT;
EXEC #mk_cita @p, @d1, @eMGE, @r1, @s1, 2, @rec, @idc OUTPUT, 0, 0, @fol OUTPUT;
EXEC #llega_cita @idc, @rec, @s1;
EXEC #g 'folSegCon', @fol;
EXEC #mk_pac 'pS3', @run, '1985-05-05', 0, 1, NULL, @p OUTPUT;
EXEC #mk_cita @p, @d1, @eMGE, @r1, @s2, 2, @rec, @idc OUTPUT, 0, 0, @fol OUTPUT;
EXEC #g 'folSegSin', @fol;
GO
EXEC #q N'S1: el unico tipo de seguimiento es Pagada sin desenlace y la vista conserva sus 9 columnas (el tipo Sin llegada ya no se define; con la ventana de D-131 una cita pagada sin llegada pasa a No acudio antes, asi que la vista nunca la trae)', N'NOT EXISTS (SELECT 1 FROM dbo.vw_seguimiento_recepcion WHERE tipo_seguimiento <> N~Pagada sin desenlace~) AND (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N~dbo.vw_seguimiento_recepcion~)) = 9 AND (SELECT name FROM sys.columns WHERE object_id = OBJECT_ID(N~dbo.vw_seguimiento_recepcion~) AND column_id = 1) = ~tipo_seguimiento~';
EXEC #q N'S1: la cita con llegada y ya terminada sigue como Pagada sin desenlace', N'(SELECT COUNT(*) FROM dbo.vw_seguimiento_recepcion WHERE folio = N~[[folSegCon]]~ AND tipo_seguimiento = N~Pagada sin desenlace~) = 1';
EXEC #q N'S1: la cita sin llegada y pasada no aparece', N'NOT EXISTS (SELECT 1 FROM dbo.vw_seguimiento_recepcion WHERE folio = N~[[folSegSin]]~)';
GO

-- ============================================================ xd
-- E1: casos que faltaban: reembolso en el detalle, orden de folios de 51340, reactivar con la cuenta activa y reposiciones ordenadas xd
-- ============================================================ xd
DECLARE @R datetime2(3) = CONVERT(datetime2(3), (SELECT valor FROM #k WHERE nombre = 'R'), 126), @run int = (SELECT valor FROM #k WHERE nombre = 'run');
DECLARE @d1 int = (SELECT valor FROM #k WHERE nombre = 'd1'), @r1 smallint = (SELECT valor FROM #k WHERE nombre = 'r1'), @eMGE smallint = (SELECT valor FROM #k WHERE nombre = 'eMGE'), @rec int = (SELECT valor FROM #k WHERE nombre = 'rec'), @caj int = (SELECT valor FROM #k WHERE nombre = 'cajSemilla');
DECLARE @p int, @idc int, @fol varchar(20), @s datetime2(3), @pg int, @s2 datetime2(3), @rs int, @rsf varchar(20), @ss int, @svc nvarchar(80) = (SELECT valor FROM #k WHERE nombre = 'svc');
-- Dos citas con reembolso: una completada y una en proceso xd
EXEC #mk_pac 'pRf', @run, '1985-05-05', 0, 1, NULL, @p OUTPUT;
SET @s = DATEADD(day, 30, @R);
EXEC #mk_cita @p, @d1, @eMGE, @r1, @s, 6, @rec, @idc OUTPUT, 0, 0, @fol OUTPUT;
SET @pg = (SELECT TOP (1) pg.id_pago_en_linea FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @idc);
INSERT INTO dbo.solicitud_reembolso (id_cita, id_pago_en_linea, monto, origen, estado, fecha_ejecucion) SELECT @idc, @pg, c.precio, 'patient_cancellation', 'completed', @s FROM dbo.cita AS c WHERE c.id_cita = @idc;
EXEC #g 'folRf1', @fol;
SET @s = DATEADD(day, 31, @R);
EXEC #mk_cita @p, @d1, @eMGE, @r1, @s, 6, @rec, @idc OUTPUT, 0, 0, @fol OUTPUT;
SET @pg = (SELECT TOP (1) pg.id_pago_en_linea FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @idc);
INSERT INTO dbo.solicitud_reembolso (id_cita, id_pago_en_linea, monto, origen, estado) SELECT @idc, @pg, c.precio, 'patient_cancellation', 'pending' FROM dbo.cita AS c WHERE c.id_cita = @idc;
EXEC #g 'folRf2', @fol;
-- Un paciente con una cita pendiente y un servicio por realizar: la cita sale antes que el servicio xd
EXEC #mk_pac 'pMix', @run, '1985-05-05', 0, 1, NULL, @p OUTPUT;
SET @s = DATEADD(day, 40, @R);
EXEC #mk_cita @p, @d1, @eMGE, @r1, @s, 2, @rec, @idc OUTPUT, 0, 0, @fol OUTPUT;
EXEC #g 'folMixC', @fol;
SET @s2 = DATEADD(day, 6, @R);
DECLARE @a1 datetime2(3) = DATEADD(hour, -2, @s2), @a2 datetime2(3) = DATEADD(hour, -1, @s2);
EXEC #mk_reserva 'cashier', @p, NULL, @caj, @a1, @rs OUTPUT, @rsf OUTPUT;
EXEC #mk_sol @rs, @svc, 'to_perform', @s2, NULL, NULL, NULL, @a1, @ss OUTPUT;
EXEC #pagar_caja @ss, @caj, @a2;
EXEC #g 'folMixS', @rsf; EXEC #g 'pMix', @p;
-- Una segunda inasistencia (mas reciente) para comprobar el orden por plazo xd
EXEC #mk_pac 'pFree2', @run, '1985-05-05', 0, 1, NULL, @p OUTPUT;
SET @s = DATEADD(hour, -3, @R);
EXEC #mk_cita @p, @d1, @eMGE, @r1, @s, 7, @rec, @idc OUTPUT, 0, 1, @fol OUTPUT;
EXEC #g 'folFree2', @fol;
GO
EXEC #dcita N'E1: cita con reembolso completado', N'[[folRf1]]', N'(SELECT COUNT(*) FROM #dc WHERE refundState = ~completed~) = 1';
EXEC #dcita N'E1: cita con reembolso pendiente se ve en proceso', N'[[folRf2]]', N'(SELECT COUNT(*) FROM #dc WHERE refundState = ~processing~) = 1';
EXEC #rej N'E1: la baja con cita y servicio pendientes lista primero la CIT y luego el SRV', 'PATIENT_DEACTIVATION_PENDING', N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pMix]], @activar = 0, @motivo = N~Prueba~, @fecha_referencia = @R;';
EXEC #q N'E1: el mensaje trae CIT, coma y SRV en ese orden', N'(SELECT mensaje FROM #ult) LIKE N~%[[folMixC]],[[folMixS]]%~';
EXEC #c N'E1: reactivar un paciente inactivo con la cuenta ya activa', 0, N'EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @tREC, @id_paciente = [[pInact]], @activar = 1, @motivo = N~Regresa~, @fecha_referencia = @R;';
EXEC #q N'E1: queda un record_reactivated con id_paciente y la cuenta, y el paciente activo', N'(SELECT activo FROM dbo.paciente WHERE id_paciente = [[pInact]]) = 1 AND (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_paciente = [[pInact]] AND tipo_evento = ~record_reactivated~ AND id_cuenta_usuario IS NOT NULL) = 1';
GO

-- ============================================================ xd
-- G1: reposiciones gratuitas pendientes xd
-- ============================================================ xd
CREATE TABLE #rp (ord int IDENTITY(1,1), folio varchar(20), reason varchar(20), patientId int, specialtyId int, specialty nvarchar(100), originalDoctorId int, originalDoctor nvarchar(300), originalStartAt datetime2(3), openedAt datetime2(3), deadline datetime2(3), [state] varchar(20), freeFolio varchar(20), canBook bit, caseReason nvarchar(400), declaredBy varchar(20), choiceAt datetime2(3), patient nvarchar(300), isMinor bit, guardianName nvarchar(300));
GO
EXEC #c N'G1: reposiciones pendientes de todos los pacientes', 0, N'DELETE FROM #rp; INSERT INTO #rp (folio, reason, patientId, specialtyId, specialty, originalDoctorId, originalDoctor, originalStartAt, openedAt, deadline, [state], freeFolio, canBook, caseReason, declaredBy, choiceAt, patient, isMinor, guardianName) EXEC dbo.usp_listar_reposiciones_recepcion_con_referencia @hash_token = @tREC, @fecha_referencia = @R;';
EXEC #q N'G1: la inasistencia dentro del plazo sale disponible y reservable, con su paciente', N'(SELECT COUNT(*) FROM #rp WHERE folio = N~[[folFree]]~ AND reason = ~no_show~ AND [state] = ~available~ AND canBook = 1 AND patientId = [[pFree]] AND patient IS NOT NULL AND isMinor = 0 AND freeFolio IS NULL) = 1';
EXEC #q N'G1: la que ya uso su reposicion no sale', N'NOT EXISTS (SELECT 1 FROM #rp WHERE folio = N~[[folUsada]]~)';
EXEC #q N'G1: la de plazo vencido de pH no sale', N'NOT EXISTS (SELECT 1 FROM #rp WHERE patientId = [[pH]])';
EXEC #q N'G1: solo hay disponibles por inasistencia, con las dos de prueba y ordenadas por plazo', N'NOT EXISTS (SELECT 1 FROM #rp WHERE reason <> ~no_show~ OR [state] <> ~available~) AND NOT EXISTS (SELECT 1 FROM #rp AS a JOIN #rp AS b ON a.ord < b.ord AND a.deadline > b.deadline) AND (SELECT COUNT(*) FROM #rp WHERE folio IN (N~[[folFree]]~, N~[[folFree2]]~)) = 2';
EXEC #rej N'G1: el cajero da 51079', 'ACCOUNT_ACTION_NOT_ALLOWED', N'EXEC dbo.usp_listar_reposiciones_recepcion_con_referencia @hash_token = @tCAJ, @fecha_referencia = @R;';
EXEC #c N'G1: el envoltorio sin referencia corre', 0, N'EXEC dbo.usp_listar_reposiciones_recepcion @hash_token = @tREC;';
GO

-- ============================================================ xd
-- Permisos (D-51) xd
-- ============================================================ xd
EXEC #q N'Permisos: rol_portal_paciente ejecuta los diez envoltorios', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N~rol_portal_paciente~) AND dp.permission_name = ~EXECUTE~ AND dp.state IN (~G~, ~W~) AND dp.major_id IN (OBJECT_ID(N~dbo.usp_cambiar_estado_paciente~), OBJECT_ID(N~dbo.usp_cambiar_estado_tecnico~), OBJECT_ID(N~dbo.usp_buscar_pacientes_recepcion~), OBJECT_ID(N~dbo.usp_ficha_paciente_recepcion~), OBJECT_ID(N~dbo.usp_agendar_cita_recepcion~), OBJECT_ID(N~dbo.usp_registrar_menor_recepcion~), OBJECT_ID(N~dbo.usp_detalle_cita_recepcion~), OBJECT_ID(N~dbo.usp_detalle_servicio_recepcion~), OBJECT_ID(N~dbo.usp_listar_reposiciones_recepcion~), OBJECT_ID(N~dbo.usp_listar_beneficios_gratuitos_recepcion~))) = 10';
EXEC #q N'Permisos: no se concede ningun *_con_referencia nuevo', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N~rol_portal_paciente~) AND dp.state IN (~G~, ~W~) AND dp.major_id IN (OBJECT_ID(N~dbo.usp_cambiar_estado_paciente_con_referencia~), OBJECT_ID(N~dbo.usp_cambiar_estado_tecnico_con_referencia~), OBJECT_ID(N~dbo.usp_registrar_menor_recepcion_con_referencia~), OBJECT_ID(N~dbo.usp_listar_reposiciones_recepcion_con_referencia~))) = 0';
EXEC #q N'Permisos: las vistas redefinidas conservan su SELECT', N'(SELECT COUNT(*) FROM sys.database_permissions AS dp WHERE dp.grantee_principal_id = DATABASE_PRINCIPAL_ID(N~rol_portal_paciente~) AND dp.permission_name = ~SELECT~ AND dp.state IN (~G~, ~W~) AND dp.major_id IN (OBJECT_ID(N~dbo.vw_registro_llegadas~), OBJECT_ID(N~dbo.vw_consultas_en_curso_recepcion~), OBJECT_ID(N~dbo.vw_seguimiento_recepcion~))) = 3';
GO

-- ============================================================ xd
-- Resumen xd
-- ============================================================ xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total - @fallas, N' casos OK, ', @fallas, N' FALLA');
IF @fallas > 0 THROW 50000, N'Hay casos que fallaron.', 1;
GO
