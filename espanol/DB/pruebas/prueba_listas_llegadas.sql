/*
  prueba_listas_llegadas.sql xd
  Prueba autocontenida de las listas del dia de M4-C (017_listas_llegadas.sql): fn_registro_llegadas y fn_consultas_doctor con instantes fijos,
  mas las vistas con el reloj, los permisos y la ausencia de columnas clinicas xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <copia de prueba> -i prueba_listas_llegadas.sql (termina con error si algun caso falla) xd
  NUNCA correr esta prueba en la base desde la que se presenta: va en una copia de prueba xd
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
-- Fila de fn_registro_llegadas de un folio con una referencia dada xd
CREATE TABLE #rg (n int NOT NULL, kind varchar(12) NULL, patient nvarchar(200) NULL, isMinor bit NULL, guardianId int NULL, guardianName nvarchar(200) NULL, doctor nvarchar(200) NULL,
                  [service] nvarchar(120) NULL, place varchar(10) NULL, technician nvarchar(180) NULL, localDate date NULL, shift nvarchar(40) NULL, statusCode varchar(18) NULL,
                  paid bit NULL, isFree bit NULL, channel varchar(10) NULL, arrivedAt datetime2(3) NULL, windowState varchar(14) NULL);
CREATE TABLE #cd (n int NOT NULL, statusCode varchar(18) NULL, arrivedAt datetime2(3) NULL, consultationState varchar(14) NULL, isFree bit NULL, isMinor bit NULL, room varchar(10) NULL);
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

CREATE PROCEDURE #rg_leer @folio varchar(20), @ref datetime2(3)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #rg;
    INSERT INTO #rg
    SELECT COUNT(*) OVER (), kind, patient, isMinor, guardianId, guardianName, doctor, [service], place, technician, localDate, shift, statusCode, paid, isFree, channel, arrivedAt, windowState
    FROM dbo.fn_registro_llegadas(@ref) WHERE folio = @folio;
END;
GO

-- Compara el estado efectivo y la ventana de una cita con una referencia dada xd
CREATE PROCEDURE #reg_estado @caso nvarchar(200), @folio varchar(20), @ref datetime2(3), @codigo varchar(18), @ventana varchar(14)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #rg_leer @folio, @ref;
    DECLARE @c bit = CASE WHEN EXISTS (SELECT 1 FROM #rg WHERE n = 1 AND statusCode = @codigo AND windowState = @ventana) THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'filas ', (SELECT COUNT(*) FROM #rg), N' estado ', (SELECT TOP (1) statusCode FROM #rg), N' ventana ', (SELECT TOP (1) windowState FROM #rg));
    EXEC #verificar @caso, @c, @det;
END;
GO

CREATE PROCEDURE #cd_leer @folio varchar(20), @ref datetime2(3), @ident varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #cd;
    INSERT INTO #cd SELECT COUNT(*) OVER (), statusCode, arrivedAt, consultationState, isFree, isMinor, room
    FROM dbo.fn_consultas_doctor(@ref) WHERE folio = @folio AND identificador_doctor = @ident;
END;
GO

CREATE PROCEDURE #doc_estado @caso nvarchar(200), @folio varchar(20), @ref datetime2(3), @ident varchar(20), @estado varchar(14)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #cd_leer @folio, @ref, @ident;
    DECLARE @c bit = CASE WHEN EXISTS (SELECT 1 FROM #cd WHERE n = 1 AND consultationState = @estado) THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @c, CONCAT(N'filas ', (SELECT COUNT(*) FROM #cd), N' estado ', (SELECT TOP (1) consultationState FROM #cd));
END;
GO

CREATE PROCEDURE #mk_pac @clave varchar(12), @run int, @nac date, @id int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', N'Paciente' + @clave + CAST(@run AS varchar(6)), @nac);
    SET @id = SCOPE_IDENTITY();
END;
GO

CREATE PROCEDURE #mk_tutor @clave varchar(12), @run int, @id_pac int, @id_cta_vincula int, @id_tutor int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.tutor (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', N'Tutor' + @clave + CAST(@run AS varchar(6)), '1980-01-01');
    SET @id_tutor = SCOPE_IDENTITY();
    IF @id_pac IS NOT NULL
        INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@id_pac, @id_tutor, N'Madre', @id_cta_vincula);
END;
GO

-- Cita insertada directo con sus datos congelados; en estado 2 con linea de captura pagada, como en la aplicacion xd
CREATE PROCEDURE #mk_cita @pac int, @doc int, @esp smallint, @room smallint, @inicio datetime2(3), @estado tinyint, @cuenta int, @id int OUTPUT, @folio varchar(20) OUTPUT, @vencida bit = 0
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
    IF @estado IN (2, 6)
    BEGIN
        DECLARE @lc int, @ev bigint, @monto decimal(12,2) = (SELECT precio FROM dbo.cita WHERE id_cita = @id);
        IF @monto > 0
        BEGIN
            INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
            VALUES (@id, '9' + RIGHT('0000000000000000000' + CAST(@id AS varchar(19)), 19), @monto, DATEADD(day, -3, @inicio), DATEADD(hour, -64, @inicio), 'paid');
            SET @lc = SCOPE_IDENTITY();
            INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
            VALUES (@lc, 'prl-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', DATEADD(day, -3, @inicio), DATEADD(day, -3, @inicio));
            SET @ev = SCOPE_IDENTITY();
            INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
            VALUES (@lc, @ev, 'PRL-' + CAST(NEWID() AS varchar(36)), @monto, DATEADD(day, -3, @inicio), DATEADD(day, -3, @inicio));
        END;
    END;
END;
GO

-- Doctor con su cuenta DOC-<letra>-<corrida>, su consultorio y su empleado; @n distingue dentro de la corrida xd
CREATE PROCEDURE #mk_doc @run int, @n int, @esp smallint, @id int OUTPUT, @room smallint OUTPUT, @ident varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn char(2) = RIGHT('0' + CAST(@n AS varchar(2)), 2), @cta int;
    SET @ident = 'DOC-L' + CHAR(64 + @n) + 'Z-0' + CAST(@run AS varchar(4));
    INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'doctor'), @ident, 'x');
    SET @cta = SCOPE_IDENTITY();
    INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('M' + CAST(@run AS varchar(4)) + @nn, N'Consultorio de prueba de listas', 1);
    SET @room = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES (@cta, 'PRM-' + CAST(@run AS varchar(4)) + '-' + @nn, N'Prueba', N'DoctorLista' + @nn + CAST(@run AS varchar(4)),
            'PRUM' + CAST(@run AS char(4)) + @nn + 'HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores)
    VALUES (@id, 'PRM' + CAST(@run AS varchar(4)) + @nn, @esp, @esp, 1);
END;
GO

-- Receta de una cita con el estado dado; la emitida lleva todos sus datos congelados xd
CREATE PROCEDURE #mk_receta @cita int, @doc int, @pac int, @estado varchar(12), @inicio datetime2(3)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @exp int = (SELECT id_expediente_medico FROM dbo.expediente_medico WHERE id_paciente = @pac);
    IF @exp IS NULL BEGIN INSERT INTO dbo.expediente_medico (id_paciente) VALUES (@pac); SET @exp = SCOPE_IDENTITY(); END;
    IF @estado = 'issued'
        INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico, estado, folio, fecha_inicio, fecha_ultimo_guardado, fecha_emision, diagnostico, tratamiento, desenlace,
                                nombre_doctor_congelado, cedula_doctor_congelada, nombre_paciente_congelado, edad_paciente_anios)
        VALUES (@cita, @doc, @exp, 'issued', 'REC-' + RIGHT('000000000' + CAST(@cita AS varchar(9)), 9), DATEADD(minute, 5, @inicio), DATEADD(minute, 10, @inicio), DATEADD(minute, 30, @inicio),
                N'Prueba', N'Prueba', N'Prueba', N'Dr. Prueba', 'CED0001', N'Paciente Prueba', 30);
    ELSE
        INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico, estado, fecha_inicio, fecha_ultimo_guardado)
        VALUES (@cita, @doc, @exp, @estado, DATEADD(minute, 5, @inicio), DATEADD(minute, 10, @inicio));
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRM-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

-- Instantes fijos: miercoles 2027-03-03, 10:00 hora local = 16:00 UTC; cada cita usa su propia media hora xd
DECLARE @s datetime2(3) = '2027-03-03T16:00:00';
DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');

-- Cuentas: recepcionista, paciente (agenda en linea) y otra recepcionista inactiva no se usa xd
DECLARE @rec int, @cta_pac int, @n1 int = 90000 + ABS(CHECKSUM(NEWID())) % 5000;
WHILE EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-' + CAST(@n1 AS varchar(5)))
    SET @n1 = 90000 + ABS(CHECKSUM(NEWID())) % 5000;
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), 'REC-' + CAST(@n1 AS varchar(5)), 'x');
SET @rec = SCOPE_IDENTITY();
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'lst' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta_pac = SCOPE_IDENTITY();

DECLARE @doc int, @room smallint, @ident varchar(20), @doc2 int, @room2 smallint, @ident2 varchar(20);
EXEC #mk_doc @run, 1, @e_mge, @doc OUTPUT, @room OUTPUT, @ident OUTPUT;
EXEC #mk_doc @run, 2, @e_mge, @doc2 OUTPUT, @room2 OUTPUT, @ident2 OUTPUT;

-- Pacientes: uno por cita; un menor con tutor activo y un adulto xd
DECLARE @p1 int, @p2 int, @p3 int, @p4 int, @p5 int, @p6 int, @p7 int, @p8 int, @p9 int, @p10 int, @p11 int, @pm int, @tm int;
EXEC #mk_pac 'a1', @run, '1990-05-15', @p1 OUTPUT;
EXEC #mk_pac 'a2', @run, '1990-05-16', @p2 OUTPUT;
EXEC #mk_pac 'a3', @run, '1990-05-17', @p3 OUTPUT;
EXEC #mk_pac 'a4', @run, '1990-05-18', @p4 OUTPUT;
EXEC #mk_pac 'a5', @run, '1990-05-19', @p5 OUTPUT;
EXEC #mk_pac 'a6', @run, '1990-05-20', @p6 OUTPUT;
EXEC #mk_pac 'a7', @run, '1990-05-21', @p7 OUTPUT;
EXEC #mk_pac 'a8', @run, '1990-05-22', @p8 OUTPUT;
EXEC #mk_pac 'a9', @run, '1990-05-23', @p9 OUTPUT;
EXEC #mk_pac 'a10', @run, '1990-05-24', @p10 OUTPUT;
EXEC #mk_pac 'a11', @run, '1990-05-25', @p11 OUTPUT;
EXEC #mk_pac 'menor', @run, '2015-06-15', @pm OUTPUT;
EXEC #mk_tutor 'tut', @run, @pm, @rec, @tm OUTPUT;

-- Citas: el numero indica la media hora desde 10:00 local xd
DECLARE @c1 int, @f1 varchar(20), @c2 int, @f2 varchar(20), @c3 int, @f3 varchar(20), @c4 int, @f4 varchar(20), @c5 int, @f5 varchar(20), @c6 int, @f6 varchar(20);
DECLARE @c7 int, @f7 varchar(20), @c8 int, @f8 varchar(20), @c9 int, @f9 varchar(20), @c10 int, @f10 varchar(20), @c11 int, @f11 varchar(20), @cm int, @fm varchar(20), @cx int, @fx varchar(20);
DECLARE @s1 datetime2(3) = @s, @s2 datetime2(3) = DATEADD(minute, 30, @s), @s3 datetime2(3) = DATEADD(minute, 60, @s), @s4 datetime2(3) = DATEADD(minute, 90, @s), @s5 datetime2(3) = DATEADD(minute, 120, @s),
        @s6 datetime2(3) = DATEADD(minute, 150, @s), @s7 datetime2(3) = DATEADD(minute, 180, @s), @s8 datetime2(3) = DATEADD(minute, 210, @s), @s9 datetime2(3) = DATEADD(minute, 240, @s),
        @s10 datetime2(3) = DATEADD(minute, 270, @s), @s11 datetime2(3) = DATEADD(minute, 300, @s), @sm = DATEADD(minute, 330, @s), @sx = DATEADD(minute, 360, @s);
EXEC #mk_cita @p1, @doc, @e_mge, @room, @s1, 2, @cta_pac, @c1 OUTPUT, @f1 OUTPUT;   -- pagada en linea, sin llegada xd
EXEC #mk_cita @p2, @doc, @e_mge, @room, @s2, 2, @rec, @c2 OUTPUT, @f2 OUTPUT;       -- pagada, agendada por recepcion; recibe llegada xd
EXEC #mk_cita @p3, @doc, @e_mge, @room, @s3, 1, @cta_pac, @c3 OUTPUT, @f3 OUTPUT;   -- pendiente de pago, plazo abierto xd
EXEC #mk_cita @p4, @doc, @e_mge, @room, @s4, 1, @cta_pac, @c4 OUTPUT, @f4 OUTPUT, 1; -- pendiente con plazo vencido xd
EXEC #mk_cita @p5, @doc, @e_mge, @room, @s5, 4, @cta_pac, @c5 OUTPUT, @f5 OUTPUT;   -- cancelada por el paciente xd
EXEC #mk_cita @p6, @doc, @e_mge, @room, @s6, 2, @cta_pac, @c6 OUTPUT, @f6 OUTPUT;   -- pagada con receta en curso xd
EXEC #mk_cita @p7, @doc, @e_mge, @room, @s7, 6, @cta_pac, @c7 OUTPUT, @f7 OUTPUT;   -- atendida con receta emitida xd
EXEC #mk_cita @p8, @doc, @e_mge, @room, @s8, 8, @cta_pac, @c8 OUTPUT, @f8 OUTPUT;   -- atencion incompleta xd
EXEC #mk_cita @p9, @doc, @e_mge, @room, @s9, 2, @cta_pac, @c9 OUTPUT, @f9 OUTPUT;   -- pagada, sin receta, sin llegada xd
EXEC #mk_cita @p10, @doc2, @e_mge, @room2, @s1, 2, @cta_pac, @c10 OUTPUT, @f10 OUTPUT; -- de otro doctor, a la misma hora xd
EXEC #mk_cita @p11, @doc, @e_mge, @room, @s10, 2, @cta_pac, @c11 OUTPUT, @f11 OUTPUT; -- gratuita xd
UPDATE dbo.cita SET precio = 0 WHERE id_cita = @c11;
EXEC #mk_cita @pm, @doc, @e_mge, @room, @s11, 2, @cta_pac, @cm OUTPUT, @fm OUTPUT;   -- menor con tutor xd

-- Instantes de referencia derivados xd
DECLARE @r_dentro datetime2(3) = DATEADD(minute, 35, @s); -- dentro de la ventana de la cita 2 (inicio 10:30 local) xd

-- ===== fn_registro_llegadas: ventana y estado efectivo de la cita 1 (inicio @s) =====
EXEC #reg_estado N'Registro: 16 minutos antes del inicio, la cita pagada esta en before', @f1, DATEADD(minute, -16, @s1), '2', 'before';
EXEC #reg_estado N'Registro: a 15 minutos antes, la ventana esta open', @f1, DATEADD(minute, -15, @s1), '2', 'open';
EXEC #reg_estado N'Registro: al inicio, la ventana esta open', @f1, @s1, '2', 'open';
EXEC #reg_estado N'Registro: a 15 minutos despues, la ventana sigue open (limite inclusivo)', @f1, DATEADD(minute, 15, @s1), '2', 'open';
EXEC #reg_estado N'Registro: a 16 minutos sin llegada es inasistencia (estado 7) y la ventana no aplica (D-91)', @f1, DATEADD(minute, 16, @s1), '7', 'not_applicable';

-- ===== datos de la fila, con la cita 1 =====
EXEC #rg_leer @f1, @s1;
DECLARE @c bit, @det nvarchar(300);
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #rg WHERE n = 1 AND kind = 'consultation' AND [service] IS NULL AND technician IS NULL AND place = (SELECT codigo FROM dbo.consultorio WHERE id_consultorio = @room)
                           AND localDate = '2027-03-03' AND shift = N'Matutino' AND paid = 1 AND isFree = 0 AND arrivedAt IS NULL AND isMinor = 0 AND guardianId IS NULL AND guardianName IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: la fila trae kind consultation, columnas de servicio vacias, consultorio, fecha local, turno, pagada y sin llegada', @c;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #rg WHERE channel = 'online') THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: una cita agendada por una cuenta de paciente es del canal online (REC-12)', @c;
EXEC #rg_leer @f2, @s2;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #rg WHERE channel = 'reception') THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: una cita agendada por recepcion es del canal reception (REC-12)', @c;

-- ===== llegada registrada: la lista la muestra y el estado sigue en 2 =====
EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @c2, @tipo_documento = 'ine', @documento_otro = NULL, @id_tutor = NULL, @notas = NULL, @id_cuenta_recepcion = @rec, @fecha_referencia = @r_dentro;
EXEC #rg_leer @f2, @r_dentro;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #rg WHERE n = 1 AND windowState = 'arrived' AND arrivedAt IS NOT NULL AND statusCode = '2') THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: con llegada registrada la ventana es arrived, trae la hora de llegada y el estado sigue en 2', @c;
EXEC #reg_estado N'Registro: una cita con llegada no pasa a inasistencia aunque pasen los 15 minutos', @f2, DATEADD(minute, 90, @s2), '2', 'arrived';

-- ===== otros estados =====
EXEC #reg_estado N'Registro: pendiente de pago con plazo abierto es estado 1 y la ventana no aplica', @f3, @s3, '1', 'not_applicable';
EXEC #rg_leer @f3, @s3;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #rg WHERE paid = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: una cita pendiente de pago no esta pagada', @c;
EXEC #reg_estado N'Registro: pendiente con plazo vencido se lee como cancelada por falta de pago (estado 3)', @f4, @s4, '3', 'not_applicable';
EXEC #reg_estado N'Registro: una cita cancelada por el paciente (4) sigue en la lista, sin ventana', @f5, @s5, '4', 'not_applicable';
EXEC #rg_leer @f11, @s10;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #rg WHERE isFree = 1 AND paid = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: una cita sin costo es gratuita y cuenta como pagada', @c;
EXEC #rg_leer @fm, @sm;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #rg WHERE isMinor = 1 AND guardianId = @tm AND guardianName LIKE N'Prueba Tutor%') THEN 1 ELSE 0 END;
EXEC #verificar N'Registro: un menor trae su tutor activo', @c;
EXEC #rg_leer @f1, @s1;
DECLARE @filas int = (SELECT COUNT(*) FROM dbo.fn_registro_llegadas(@s1) WHERE folio IN (@f1, @f2, @f3, @f4, @f5, @f6, @f7, @f8, @f9, @f10, @f11, @fm));
EXEC #verificar N'Registro: las doce citas de la corrida salen una vez cada una', CASE WHEN @filas = 12 THEN 1 ELSE 0 END, @filas;

-- ===== la lista no escribe nada =====
DECLARE @antes bigint = (SELECT CHECKSUM_AGG(CHECKSUM(id_cita, id_estado_cita)) FROM dbo.cita) + (SELECT COUNT(*) FROM dbo.llegada) + (SELECT COUNT(*) FROM dbo.bitacora_estado_cita);
DECLARE @tmp int = (SELECT COUNT(*) FROM dbo.fn_registro_llegadas(DATEADD(day, 1, @s))) + (SELECT COUNT(*) FROM dbo.fn_consultas_doctor(DATEADD(day, 1, @s)));
DECLARE @despues bigint = (SELECT CHECKSUM_AGG(CHECKSUM(id_cita, id_estado_cita)) FROM dbo.cita) + (SELECT COUNT(*) FROM dbo.llegada) + (SELECT COUNT(*) FROM dbo.bitacora_estado_cita);
EXEC #verificar N'Registro: leer las listas, incluso con un instante que derivaria inasistencias, no cambia estados, llegadas ni bitacora', CASE WHEN @antes = @despues THEN 1 ELSE 0 END;

-- ===== las vistas con el reloj y los permisos =====
DECLARE @hoy int = (SELECT COUNT(*) FROM dbo.vw_registro_llegadas WHERE folio IN (@f1, @f2));
EXEC #verificar N'Vista: vw_registro_llegadas responde con el reloj (las citas de 2027 no son de hoy, pero la vista las devuelve: no filtra periodo)', CASE WHEN @hoy = 2 THEN 1 ELSE 0 END, @hoy;
DECLARE @vd int = (SELECT COUNT(*) FROM dbo.vw_consultas_doctor WHERE identificador_doctor = @ident);
EXEC #verificar N'Vista: vw_consultas_doctor devuelve las citas del doctor de la sesion', CASE WHEN @vd >= 8 THEN 1 ELSE 0 END, @vd;
DECLARE @p_vista int = (SELECT COUNT(*) FROM sys.database_permissions AS dp JOIN sys.database_principals AS pr ON pr.principal_id = dp.grantee_principal_id
                        WHERE pr.name = N'rol_portal_paciente' AND dp.permission_name = N'SELECT' AND dp.state_desc = N'GRANT'
                          AND dp.major_id IN (OBJECT_ID(N'dbo.vw_registro_llegadas'), OBJECT_ID(N'dbo.vw_consultas_doctor')));
EXEC #verificar N'Permisos: la aplicacion tiene SELECT sobre las dos vistas', CASE WHEN @p_vista = 2 THEN 1 ELSE 0 END, @p_vista;
DECLARE @p_fn int = (SELECT COUNT(*) FROM sys.database_permissions AS dp JOIN sys.database_principals AS pr ON pr.principal_id = dp.grantee_principal_id
                     WHERE pr.name = N'rol_portal_paciente' AND dp.major_id IN (OBJECT_ID(N'dbo.fn_registro_llegadas'), OBJECT_ID(N'dbo.fn_consultas_doctor')));
EXEC #verificar N'Permisos: las funciones con referencia de tiempo no se conceden a la aplicacion', CASE WHEN @p_fn = 0 THEN 1 ELSE 0 END, @p_fn;
DECLARE @clin int = (SELECT COUNT(*) FROM sys.columns WHERE object_id IN (OBJECT_ID(N'dbo.vw_registro_llegadas'), OBJECT_ID(N'dbo.vw_consultas_doctor'))
                     AND (name LIKE N'%diagn%' OR name LIKE N'%hallazg%' OR name LIKE N'%tratam%' OR name LIKE N'%observ%' OR name LIKE N'%receta%' OR name LIKE N'%resultado%' OR name LIKE N'%expediente%'
                          OR name LIKE N'%alergia%' OR name LIKE N'%desenlace%' OR name LIKE N'%peso%' OR name LIKE N'%estatura%' OR name LIKE N'%medic%'));
EXEC #verificar N'Sin datos clinicos: ninguna columna de las dos vistas es clinica (RN-14, SPEC-005/CA-13)', CASE WHEN @clin = 0 THEN 1 ELSE 0 END, @clin;

-- ===== fn_consultas_doctor =====
EXEC #doc_estado N'Doctor: una cita pagada sin receta esta en not_started', @f1, @s1, @ident, 'not_started';
EXEC #cd_leer @f1, @s1, @ident;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #cd WHERE n = 1 AND statusCode = '2' AND arrivedAt IS NULL AND isFree = 0 AND isMinor = 0 AND room = (SELECT codigo FROM dbo.consultorio WHERE id_consultorio = @room)) THEN 1 ELSE 0 END;
EXEC #verificar N'Doctor: la fila trae estado, consultorio, sin llegada y sin costo falso', @c;
EXEC #cd_leer @f1, @s1, @ident2;
EXEC #verificar N'Doctor: otro doctor no ve la cita de este (filtro por identificador)', CASE WHEN (SELECT COUNT(*) FROM #cd) = 0 THEN 1 ELSE 0 END;
EXEC #cd_leer @f10, @s1, @ident;
EXEC #verificar N'Doctor: el doctor no ve la cita de otro doctor a la misma hora', CASE WHEN (SELECT COUNT(*) FROM #cd) = 0 THEN 1 ELSE 0 END;
EXEC #doc_estado N'Doctor: el otro doctor si ve la suya', @f10, @s1, @ident2, 'not_started';
EXEC #cd_leer @f2, @r_dentro, @ident;
EXEC #verificar N'Doctor: la cita con llegada trae la hora de llegada', CASE WHEN EXISTS (SELECT 1 FROM #cd WHERE arrivedAt IS NOT NULL AND statusCode = '2') THEN 1 ELSE 0 END;
EXEC #doc_estado N'Doctor: una cita cancelada sin receta es not_applicable', @f5, @s5, @ident, 'not_applicable';
EXEC #doc_estado N'Doctor: una cita pendiente de pago vencida (3) sin receta es not_applicable', @f4, @s4, @ident, 'not_applicable';
EXEC #cd_leer @f11, @s10, @ident;
EXEC #verificar N'Doctor: una cita sin costo trae isFree', CASE WHEN EXISTS (SELECT 1 FROM #cd WHERE isFree = 1) THEN 1 ELSE 0 END;
EXEC #cd_leer @fm, @sm, @ident;
EXEC #verificar N'Doctor: el menor trae isMinor', CASE WHEN EXISTS (SELECT 1 FROM #cd WHERE isMinor = 1) THEN 1 ELSE 0 END;
EXEC #doc_estado N'Doctor: sin llegada pasados los 15 minutos la cita es inasistencia (estado 7) y no aplica', @f9, DATEADD(minute, 16, @s9), @ident, 'not_applicable';

-- Recetas: en curso, emitida e incompleta; el estado de la consulta sigue a la receta xd
EXEC #mk_receta @c6, @doc, @p6, 'in_progress', @s6;
EXEC #mk_receta @c7, @doc, @p7, 'issued', @s7;
EXEC #mk_receta @c8, @doc, @p8, 'incomplete', @s8;
EXEC #doc_estado N'Doctor: con receta en curso y antes del fin, in_progress', @f6, DATEADD(minute, 60, @s6), @ident, 'in_progress';
EXEC #doc_estado N'Doctor: justo al fin de la cita la receta en curso pasa a to_close (Por cerrar)', @f6, DATEADD(minute, 120, @s6), @ident, 'to_close';
EXEC #doc_estado N'Doctor: a 24 horas menos un minuto del inicio sigue to_close', @f6, DATEADD(minute, -1, DATEADD(hour, 24, @s6)), @ident, 'to_close';
EXEC #doc_estado N'Doctor: a 24 horas del inicio la receta en curso es window_expired (D-57)', @f6, DATEADD(hour, 24, @s6), @ident, 'window_expired';
EXEC #doc_estado N'Doctor: una receta emitida es closed', @f7, DATEADD(minute, 200, @s7), @ident, 'closed';
EXEC #doc_estado N'Doctor: una receta incompleta es incomplete', @f8, DATEADD(minute, 200, @s8), @ident, 'incomplete';
EXEC #cd_leer @f8, @s8, @ident;
EXEC #verificar N'Doctor: la atencion incompleta conserva el estado 8 de la cita', CASE WHEN EXISTS (SELECT 1 FROM #cd WHERE statusCode = '8') THEN 1 ELSE 0 END;
DECLARE @clin_dr int = (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.fn_consultas_doctor') AND name IN (N'diagnostico', N'hallazgos', N'tratamiento', N'observaciones'));
EXEC #verificar N'Doctor: la lista no expone el contenido de la receta', CASE WHEN @clin_dr = 0 THEN 1 ELSE 0 END;

-- ===== Limpieza xd
DELETE FROM dbo.receta WHERE id_cita IN (@c6, @c7, @c8);
DELETE FROM dbo.llegada WHERE id_cita IN (@c1, @c2, @c3, @c4, @c5, @c6, @c7, @c8, @c9, @c10, @c11, @cm);
DELETE FROM dbo.pago_en_linea WHERE id_linea_captura IN (SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita IN (@c1, @c2, @c3, @c4, @c5, @c6, @c7, @c8, @c9, @c10, @c11, @cm));
DELETE FROM dbo.evento_proveedor_pago WHERE id_linea_captura IN (SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita IN (@c1, @c2, @c3, @c4, @c5, @c6, @c7, @c8, @c9, @c10, @c11, @cm));
DELETE FROM dbo.linea_captura WHERE id_cita IN (@c1, @c2, @c3, @c4, @c5, @c6, @c7, @c8, @c9, @c10, @c11, @cm);
DELETE FROM dbo.cita WHERE id_cita IN (@c1, @c2, @c3, @c4, @c5, @c6, @c7, @c8, @c9, @c10, @c11, @cm);
UPDATE dbo.doctor SET activo = 0 WHERE id_doctor IN (@doc, @doc2);
UPDATE dbo.empleado SET activo = 0 WHERE id_empleado IN (@doc, @doc2);
UPDATE dbo.consultorio SET activo = 0 WHERE id_consultorio IN (@room, @room2);
UPDATE dbo.paciente SET activo = 0 WHERE nombre = N'Prueba' AND apellido_paterno LIKE N'Paciente%' + CAST(@run AS nvarchar(6));
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE identificador_institucional IN (@ident, @ident2) OR id_cuenta_usuario IN (@rec, @cta_pac);

DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
