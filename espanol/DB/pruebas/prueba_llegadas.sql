/*
  prueba_llegadas.sql xd
  Prueba autocontenida del registro de llegadas (008_llegadas.sql) con fechas de referencia fijas xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <copia de prueba> -i prueba_llegadas.sql (termina con error si algun caso falla) xd
  NUNCA correr esta prueba en la base desde la que se presenta: va en una copia de prueba. Al final borra sus citas de hoy
  y desactiva sus doctores, consultorios, pacientes y cuentas, para no dejar filas visibles, pero no sustituye a la copia xd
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

-- Tablas temporales de la corrida: resultados y ultimo resultado del procedimiento xd
CREATE TABLE #res (caso nvarchar(200) NOT NULL, ok bit NOT NULL);
CREATE TABLE #ult (folio varchar(20) NULL, patient nvarchar(200) NULL, doctor nvarchar(200) NULL, room varchar(10) NULL, arrivedAt datetime2(3) NULL);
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

-- Intenta registrar una llegada con referencia fija y compara el numero de error con el esperado (0 = exito) xd
CREATE PROCEDURE #llegar
    @caso nvarchar(200), @cita int, @tipo varchar(10), @tutor int, @cuenta int, @ref datetime2(3), @esperado int, @otro nvarchar(60) = N'~auto'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    -- Sin dato, el nombre de la identificacion se completa solo con el tipo otro; un nulo explicito prueba la falta (REC-14) xd
    IF @otro = N'~auto' SET @otro = CASE WHEN @tipo = 'other' THEN N'Cédula profesional' END;
    DELETE FROM #ult;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #ult (folio, patient, doctor, room, arrivedAt)
            EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @cita, @tipo_documento = @tipo, @documento_otro = @otro, @id_tutor = @tutor, @notas = NULL, @id_cuenta_recepcion = @cuenta, @fecha_referencia = @ref;
        ELSE
            EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @cita, @tipo_documento = @tipo, @documento_otro = @otro, @id_tutor = @tutor, @notas = NULL, @id_cuenta_recepcion = @cuenta, @fecha_referencia = @ref;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    -- El ROLLBACK del procedimiento dentro de INSERT-EXEC da 3915 y oculta el error real: se repite con EXEC simple xd
    IF @n = 3915
    BEGIN
        BEGIN TRY
            EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @cita, @tipo_documento = @tipo, @documento_otro = @otro, @id_tutor = @tutor, @notas = NULL, @id_cuenta_recepcion = @cuenta, @fecha_referencia = @ref;
        END TRY
        BEGIN CATCH
            SET @n = ERROR_NUMBER();
            SET @msg = ERROR_MESSAGE();
        END CATCH;
    END;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Igual que #llegar pero por el punto de entrada de la aplicacion (con el identificador de la recepcionista) xd
CREATE PROCEDURE #llegar_app
    @caso nvarchar(200), @cita int, @tipo varchar(10), @tutor int, @ident varchar(20), @esperado int, @otro nvarchar(60) = N'~auto'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    -- Sin dato, el nombre de la identificacion se completa solo con el tipo otro; un nulo explicito prueba la falta (REC-14) xd
    IF @otro = N'~auto' SET @otro = CASE WHEN @tipo = 'other' THEN N'Cédula profesional' END;
    DELETE FROM #ult;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #ult (folio, patient, doctor, room, arrivedAt)
            EXEC dbo.usp_registrar_llegada @id_cita = @cita, @tipo_documento = @tipo, @documento_otro = @otro, @id_tutor = @tutor, @notas = NULL, @identificador_recepcion = @ident;
        ELSE
            EXEC dbo.usp_registrar_llegada @id_cita = @cita, @tipo_documento = @tipo, @documento_otro = @otro, @id_tutor = @tutor, @notas = NULL, @identificador_recepcion = @ident;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Paciente de prueba, sin cuenta xd
CREATE PROCEDURE #mk_pac @clave varchar(12), @run int, @nac date, @id int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento)
    VALUES (N'Prueba', N'Paciente' + @clave + CAST(@run AS varchar(6)), @nac);
    SET @id = SCOPE_IDENTITY();
END;
GO

-- Tutor sin cuenta; con vinculo activo con el paciente si se indica uno (@id_pac no nulo) xd
CREATE PROCEDURE #mk_tutor @clave varchar(12), @run int, @id_pac int, @id_cta_vincula int, @id_tutor int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.tutor (nombre, apellido_paterno, fecha_nacimiento)
    VALUES (N'Prueba', N'Tutor' + @clave + CAST(@run AS varchar(6)), '1980-01-01');
    SET @id_tutor = SCOPE_IDENTITY();
    IF @id_pac IS NOT NULL
        INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula)
        VALUES (@id_pac, @id_tutor, N'Madre', @id_cta_vincula);
END;
GO

-- Cita pagada (o del estado indicado) insertada directo con sus datos congelados; la llegada no depende de la agenda xd
CREATE PROCEDURE #mk_cita
    @pac int, @doc int, @esp smallint, @room smallint, @inicio datetime2(3), @estado tinyint, @cuenta int, @id int OUTPUT,
    @vencida bit = 0, @sinpago bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @folio varchar(20) = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    -- Estado 1 vigente: creada una hora antes (plazo de 8 horas aun abierto); estado 1 vencida y los demas: creada 3 dias antes xd
    DECLARE @creacion datetime2(3) = CASE WHEN @estado = 1 AND @vencida = 0 THEN DATEADD(hour, -1, @inicio) ELSE DATEADD(day, -3, @inicio) END;
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    SELECT @folio, @pac, @doc, @esp, @room, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
           (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
           @estado, @inicio, DATEADD(minute, 120, @inicio), e.precio_consulta, DATEADD(hour, 8, @creacion), @cuenta, @creacion
    FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp;
    SET @id = SCOPE_IDENTITY();
    -- Una cita en estado 2 nace con su linea de captura y su pago en linea, como en la aplicacion; @sinpago lo omite xd
    IF @estado = 2 AND @sinpago = 0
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

-- Doctor de prueba con su propio consultorio; @n lo distingue dentro de la corrida xd
CREATE PROCEDURE #mk_doc @run int, @n int, @esp smallint, @id int OUTPUT, @room smallint OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn char(2) = RIGHT('0' + CAST(@n AS varchar(2)), 2);
    INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('L' + CAST(@run AS varchar(4)) + @nn, N'Consultorio de prueba de llegadas', 1);
    SET @room = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES ('PRL-' + CAST(@run AS varchar(4)) + '-' + @nn, N'Prueba', N'DoctorLlegada' + @nn + CAST(@run AS varchar(4)),
            'PRUL' + CAST(@run AS char(4)) + @nn + 'HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores)
    VALUES (@id, 'PRL' + CAST(@run AS varchar(4)) + @nn, @esp, @esp, 1);
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRL-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

-- Instantes fijos: el inicio es miercoles 2027-03-03 10:00 hora local (16:00 UTC) xd
DECLARE @s datetime2(3) = '2027-03-03T16:00:00';
DECLARE @r_dentro datetime2(3) = '2027-03-03T16:05:00';

DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');

-- Cuentas: dos recepcionistas (una activa y otra inactiva), un paciente (no es recepcion) xd
DECLARE @id_rec_rol tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist');
DECLARE @ident_ok varchar(20), @ident_off varchar(20), @n1 int = 90000 + ABS(CHECKSUM(NEWID())) % 5000, @n2 int;
WHILE EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional IN ('REC-' + CAST(@n1 AS varchar(5)), 'REC-' + CAST(@n1 + 5000 AS varchar(5))))
    SET @n1 = 90000 + ABS(CHECKSUM(NEWID())) % 5000;
SET @n2 = @n1 + 5000;
SET @ident_ok = 'REC-' + CAST(@n1 AS varchar(5));
SET @ident_off = 'REC-' + CAST(@n2 AS varchar(5));
DECLARE @rec int, @rec_off int, @cta_pac int;
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES (@id_rec_rol, @ident_ok, 'x');
SET @rec = SCOPE_IDENTITY();
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena, activo) VALUES (@id_rec_rol, @ident_off, 'x', 0);
SET @rec_off = SCOPE_IDENTITY();
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'llp' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta_pac = SCOPE_IDENTITY();

-- Doctores y consultorios propios: el primero para los casos de fechas fijas, el segundo para el menor de la hora real xd
DECLARE @room smallint, @doc int, @room2 smallint, @doc2 int;
EXEC #mk_doc @run, 1, @e_mge, @doc OUTPUT, @room OUTPUT;
EXEC #mk_doc @run, 2, @e_mge, @doc2 OUTPUT, @room2 OUTPUT;
DECLARE @room3 smallint, @doc3 int, @room4 smallint, @doc4 int;
EXEC #mk_doc @run, 3, @e_mge, @doc3 OUTPUT, @room3 OUTPUT;
EXEC #mk_doc @run, 4, @e_mge, @doc4 OUTPUT, @room4 OUTPUT;
DECLARE @room5 smallint, @doc5 int, @room6 smallint, @doc6 int;
EXEC #mk_doc @run, 5, @e_mge, @doc5 OUTPUT, @room5 OUTPUT;
EXEC #mk_doc @run, 6, @e_mge, @doc6 OUTPUT, @room6 OUTPUT;

-- Pacientes: un adulto por caso, menores en los casos de tutor y los dos bordes de los 18 anios xd
DECLARE @pa_ok int, @pa_lo int, @pa_hi int, @pa_lo1 int, @pa_hi1 int, @pa_unp int, @pa_dup int, @pa_st6 int, @pa_st3 int, @pa_x1 int, @pa_x2 int, @pa_x3 int, @pa_x4 int, @pa_x5 int, @pa_x6 int, @pa_exp int;
DECLARE @pm_ajeno int, @pm_ok int, @pm_sin int, @pm_otro int, @pm_inact int, @pm_ant int, @p18_hoy int, @p18_ayer int;
DECLARE @tm_ok int, @tm_otro int, @tm_inact int, @tm_ant int, @tm_adulto int, @t18 int;
EXEC #mk_pac 'ok', @run, '1990-05-15', @pa_ok OUTPUT;
EXEC #mk_pac 'lo', @run, '1990-05-16', @pa_lo OUTPUT;
EXEC #mk_pac 'hi', @run, '1990-05-17', @pa_hi OUTPUT;
EXEC #mk_pac 'lo1', @run, '1990-05-18', @pa_lo1 OUTPUT;
EXEC #mk_pac 'hi1', @run, '1990-05-19', @pa_hi1 OUTPUT;
EXEC #mk_pac 'unp', @run, '1990-05-20', @pa_unp OUTPUT;
EXEC #mk_pac 'dup', @run, '1990-05-21', @pa_dup OUTPUT;
EXEC #mk_pac 'st6', @run, '1990-05-22', @pa_st6 OUTPUT;
EXEC #mk_pac 'st3', @run, '1990-05-23', @pa_st3 OUTPUT;
EXEC #mk_pac 'x1', @run, '1990-06-01', @pa_x1 OUTPUT;
EXEC #mk_pac 'x2', @run, '1990-06-02', @pa_x2 OUTPUT;
EXEC #mk_pac 'x3', @run, '1990-06-03', @pa_x3 OUTPUT;
EXEC #mk_pac 'x4', @run, '1990-06-04', @pa_x4 OUTPUT;
EXEC #mk_pac 'x5', @run, '1990-06-05', @pa_x5 OUTPUT;
EXEC #mk_pac 'x6', @run, '1990-06-06', @pa_x6 OUTPUT;
EXEC #mk_pac 'exp', @run, '1990-06-07', @pa_exp OUTPUT;
EXEC #mk_pac 'mok', @run, '2015-06-10', @pm_ok OUTPUT;
EXEC #mk_pac 'msin', @run, '2015-06-11', @pm_sin OUTPUT;
EXEC #mk_pac 'majeno', @run, '2015-06-15', @pm_ajeno OUTPUT;   -- el menor del tutor ajeno, sin cita xd
EXEC #mk_pac 'motro', @run, '2015-06-12', @pm_otro OUTPUT;
EXEC #mk_pac 'minact', @run, '2015-06-13', @pm_inact OUTPUT;
EXEC #mk_pac 'mant', @run, '2015-06-14', @pm_ant OUTPUT;
-- Cumple 18 el mismo dia local de la cita (adulto) y un dia despues (aun menor) xd
EXEC #mk_pac 'p18hoy', @run, '2009-03-03', @p18_hoy OUTPUT;
EXEC #mk_pac 'p18ayer', @run, '2009-03-04', @p18_ayer OUTPUT;
EXEC #mk_tutor 'tok', @run, @pm_ok, @rec, @tm_ok OUTPUT;
EXEC #mk_tutor 'totro', @run, @pm_ajeno, @rec, @tm_otro OUTPUT;   -- tutor activo de otro menor xd
EXEC #mk_tutor 'tsin', @run, NULL, @rec, @tm_adulto OUTPUT;      -- sin vinculo con nadie xd
EXEC #mk_tutor 'tinact', @run, @pm_inact, @rec, @tm_inact OUTPUT;
UPDATE dbo.paciente_tutor SET activo = 0, fecha_desvinculacion = SYSUTCDATETIME(), id_cuenta_desvincula = @rec, motivo_fin = 'unlinked'
WHERE id_paciente = @pm_inact AND id_tutor = @tm_inact;
EXEC #mk_tutor 'tant', @run, @pm_ant, @rec, @tm_ant OUTPUT;
EXEC #mk_tutor 't18', @run, @p18_ayer, @rec, @t18 OUTPUT;

-- Citas: cada caso usa su propio paciente y su propio inicio (el doctor y el consultorio son los mismos) xd
DECLARE @c_ok int, @c_lo int, @c_hi int, @c_lo1 int, @c_hi1 int, @c_unp int, @c_st6 int, @c_st3 int;
DECLARE @c_exp int;
DECLARE @c_x1 int, @c_x2 int, @c_x3 int, @c_x4 int, @c_x5 int, @c_x6 int;
DECLARE @c_mok int, @c_msin int, @c_motro int, @c_minact int, @c_mant int, @c_18hoy int, @c_18ayer int, @c_mok2 int;
DECLARE @i1 datetime2(3) = @s;
DECLARE @i2 datetime2(3) = DATEADD(minute, 30, @s);
DECLARE @i3 datetime2(3) = DATEADD(minute, 60, @s);
DECLARE @i4 datetime2(3) = DATEADD(minute, 90, @s);
DECLARE @i5 datetime2(3) = DATEADD(minute, 120, @s);
DECLARE @i6 datetime2(3) = DATEADD(minute, 150, @s);
DECLARE @i7 datetime2(3) = DATEADD(minute, 180, @s);
DECLARE @i8 datetime2(3) = DATEADD(minute, 210, @s);
DECLARE @i9 datetime2(3) = DATEADD(minute, 240, @s);
DECLARE @i10 datetime2(3) = DATEADD(minute, 270, @s);
DECLARE @i11 datetime2(3) = DATEADD(minute, 300, @s);
DECLARE @i12 datetime2(3) = DATEADD(minute, 330, @s);
DECLARE @i13 datetime2(3) = DATEADD(minute, 360, @s);
DECLARE @i14 datetime2(3) = DATEADD(minute, 390, @s);
DECLARE @i15 datetime2(3) = DATEADD(minute, 420, @s);
DECLARE @i16 datetime2(3) = DATEADD(minute, 450, @s);
DECLARE @i17 datetime2(3) = DATEADD(minute, 480, @s);
DECLARE @i18 datetime2(3) = DATEADD(minute, 510, @s);
DECLARE @i19 datetime2(3) = DATEADD(minute, 540, @s);
DECLARE @i20 datetime2(3) = DATEADD(minute, 570, @s);
DECLARE @i21 datetime2(3) = DATEADD(minute, 600, @s);
DECLARE @i22 datetime2(3) = DATEADD(minute, 630, @s);
DECLARE @i23 datetime2(3) = DATEADD(minute, 660, @s);
DECLARE @i24 datetime2(3) = DATEADD(minute, 690, @s);
DECLARE @i25 datetime2(3) = DATEADD(minute, 720, @s);
EXEC #mk_cita @pa_ok, @doc, @e_mge, @room, @i1, 2, @cta_pac, @c_ok OUTPUT;
EXEC #mk_cita @pa_lo, @doc, @e_mge, @room, @i2, 2, @cta_pac, @c_lo OUTPUT;
EXEC #mk_cita @pa_hi, @doc, @e_mge, @room, @i3, 2, @cta_pac, @c_hi OUTPUT;
EXEC #mk_cita @pa_lo1, @doc, @e_mge, @room, @i4, 2, @cta_pac, @c_lo1 OUTPUT;
EXEC #mk_cita @pa_hi1, @doc, @e_mge, @room, @i5, 2, @cta_pac, @c_hi1 OUTPUT;
EXEC #mk_cita @pa_unp, @doc, @e_mge, @room, @i6, 1, @cta_pac, @c_unp OUTPUT;
EXEC #mk_cita @pa_st6, @doc, @e_mge, @room, @i7, 6, @cta_pac, @c_st6 OUTPUT;
EXEC #mk_cita @pa_st3, @doc, @e_mge, @room, @i8, 3, @cta_pac, @c_st3 OUTPUT;
EXEC #mk_cita @pa_x1, @doc, @e_mge, @room, @i9, 2, @cta_pac, @c_x1 OUTPUT;
EXEC #mk_cita @pa_x2, @doc, @e_mge, @room, @i10, 2, @cta_pac, @c_x2 OUTPUT;
EXEC #mk_cita @pa_x3, @doc, @e_mge, @room, @i11, 2, @cta_pac, @c_x3 OUTPUT;
EXEC #mk_cita @pa_x4, @doc, @e_mge, @room, @i12, 2, @cta_pac, @c_x4 OUTPUT;
EXEC #mk_cita @pa_x5, @doc, @e_mge, @room, @i13, 2, @cta_pac, @c_x5 OUTPUT;
EXEC #mk_cita @pa_x6, @doc, @e_mge, @room, @i14, 2, @cta_pac, @c_x6 OUTPUT;
EXEC #mk_cita @pa_exp, @doc, @e_mge, @room, @i22, 1, @cta_pac, @c_exp OUTPUT, @vencida = 1;
EXEC #mk_cita @pm_ok, @doc, @e_mge, @room, @i15, 2, @cta_pac, @c_mok OUTPUT;
EXEC #mk_cita @pm_sin, @doc, @e_mge, @room, @i16, 2, @cta_pac, @c_msin OUTPUT;
EXEC #mk_cita @pm_otro, @doc, @e_mge, @room, @i17, 2, @cta_pac, @c_motro OUTPUT;
EXEC #mk_cita @pm_inact, @doc, @e_mge, @room, @i18, 2, @cta_pac, @c_minact OUTPUT;
EXEC #mk_cita @pm_ant, @doc, @e_mge, @room, @i19, 2, @cta_pac, @c_mant OUTPUT;
EXEC #mk_cita @p18_hoy, @doc, @e_mge, @room, @i20, 2, @cta_pac, @c_18hoy OUTPUT;
EXEC #mk_cita @p18_ayer, @doc, @e_mge, @room, @i21, 2, @cta_pac, @c_18ayer OUTPUT;

DECLARE @c bit, @det nvarchar(300), @n_ll int;

-- ===== Llegada valida y formato del resultado xd
-- Los casos de ventana usan citas de inicios distintos; la referencia de cada caso se calcula desde su propio inicio xd
EXEC #llegar N'Llegada valida (adulto, 5 minutos despues del inicio)', @c_ok, 'ine', NULL, @rec, @r_dentro, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #ult AS u JOIN dbo.cita AS ci ON ci.folio = u.folio
                           WHERE ci.id_cita = @c_ok AND u.patient = N'Prueba Paciente' + N'ok' + CAST(@run AS nvarchar(6))
                             AND u.doctor = dbo.fn_nombre_doctor(@doc) AND u.room = 'L' + CAST(@run AS varchar(4)) + '01'
                             AND u.arrivedAt = @r_dentro) THEN 1 ELSE 0 END;
EXEC #verificar N'Resultado de la llegada: folio, paciente, doctor, consultorio y hora', @c, N'el resultado no cumple el formato';
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l JOIN dbo.cita AS ci ON ci.id_cita = l.id_cita
                           WHERE l.id_cita = @c_ok AND l.id_cuenta_registra = @rec AND l.fecha_llegada = @r_dentro
                             AND l.tipo_documento_identidad = 'ine' AND l.id_tutor IS NULL AND l.id_solicitud_servicio IS NULL
                             AND ci.id_estado_cita = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'Fila creada: llegada de la recepcionista y la cita sigue en estado 2', @c, N'la fila no coincide';

-- ===== Extremos exactos de la ventana (D-43) xd
EXEC #llegar N'Ventana: 15 minutos antes exactos pasa', @c_lo, 'passport', NULL, @rec, '2027-03-03T16:15:00', 0;   -- inicio de @i2 es 16:30 xd
EXEC #llegar N'Ventana: 15 minutos despues exactos pasa', @c_hi, 'other', NULL, @rec, '2027-03-03T17:15:00', 0;     -- inicio de @i3 es 17:00 xd
EXEC #llegar N'51014 falla: 15 minutos antes menos 1 ms', @c_lo1, 'ine', NULL, @rec, '2027-03-03T17:14:59.999', 51014;  -- inicio de @i4 es 17:30 xd
EXEC #llegar N'51014 falla: 15 minutos despues mas 1 ms', @c_hi1, 'ine', NULL, @rec, '2027-03-03T18:15:00.001', 51014;  -- inicio de @i5 es 18:00 xd
SET @c = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita IN (@c_lo1, @c_hi1)) THEN 1 ELSE 0 END;
EXEC #verificar N'51014 no deja ninguna fila de llegada', @c, N'hay llegadas fuera de la ventana';
EXEC #llegar N'Ventana: cita de 17:30 con referencia justo en su limite inferior pasa (misma cita tras el fallo)', @c_lo1, 'ine', NULL, @rec, '2027-03-03T17:15:00', 0;
EXEC #llegar N'Ventana: cita de 18:00 con referencia justo en su limite superior pasa (misma cita tras el fallo)', @c_hi1, 'other', NULL, @rec, '2027-03-03T18:15:00', 0, N'  Licencia de conducir  ';
-- REC-14: con el tipo otro el nombre de la identificacion se guarda sin espacios sobrantes xd
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @c_hi1 AND tipo_documento_identidad = 'other' AND documento_identidad_otro = N'Licencia de conducir') THEN 1 ELSE 0 END;
EXEC #verificar N'REC-14 pasa: tipo otro con nombre guarda el nombre recortado', @c, N'el nombre no se guardo recortado';
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @c_ok AND documento_identidad_otro IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'REC-14 pasa: tipo ine guarda el nombre nulo', @c, N'el nombre no es nulo';

-- ===== 51011 cita no pagada xd
EXEC #llegar N'51011 falla: cita en estado 1 sin pagar', @c_unp, 'ine', NULL, @rec, '2027-03-03T18:30:00', 51011;

-- ===== Estado 1 con el plazo vencido: se vence en el acto y se rechaza con 51013, no con 51011 (D-24, D-89) xd
EXEC #llegar N'51013 falla: cita en estado 1 con el plazo de pago vencido', @c_exp, 'ine', NULL, @rec, '2027-03-04T02:30:00', 51013;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c_exp AND id_estado_cita = 3)
               AND NOT EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @c_exp) THEN 1 ELSE 0 END;
EXEC #verificar N'El rechazo por plazo vencido deja la cita en estado 3 y sin llegada', @c, N'la cita no quedo vencida';
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c_exp AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 3) THEN 1 ELSE 0 END;
EXEC #verificar N'El vencimiento deja su renglon de bitacora 1 a 3', @c, N'falta la bitacora';

-- ===== 51012 llegada ya registrada xd
EXEC #llegar N'51012 falla: segunda llegada de la misma cita', @c_ok, 'ine', NULL, @rec, @r_dentro, 51012;
SET @n_ll = (SELECT COUNT(*) FROM dbo.llegada WHERE id_cita = @c_ok);
SET @c = CASE WHEN @n_ll = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'51012 deja una sola llegada', @c, N'hay mas de una fila';

-- ===== 51013 estado distinto de 1 y 2 xd
EXEC #llegar N'51013 falla: cita en estado 6 (atendida)', @c_st6, 'ine', NULL, @rec, '2027-03-03T19:00:00', 51013;
EXEC #llegar N'51013 falla: cita en estado 3 (cancelada por falta de pago)', @c_st3, 'ine', NULL, @rec, '2027-03-03T19:30:00', 51013;

-- ===== 51015 menor y tutor (D-70) xd
EXEC #llegar N'51015 falla: menor sin tutor', @c_msin, 'ine', NULL, @rec, '2027-03-03T23:30:00', 51015;
EXEC #llegar N'51015 falla: menor con el tutor de otro menor', @c_motro, 'ine', @tm_otro, @rec, '2027-03-04T00:00:00', 51015;
EXEC #llegar N'51015 falla: menor con un tutor cuyo vinculo ya no esta activo', @c_minact, 'ine', @tm_inact, @rec, '2027-03-04T00:30:00', 51015;
EXEC #llegar N'51015 falla: menor con un tutor inexistente', @c_mant, 'ine', 2147000000, @rec, '2027-03-04T01:00:00', 51015;
SET @c = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita IN (@c_msin, @c_motro, @c_minact, @c_mant)) THEN 1 ELSE 0 END;
EXEC #verificar N'51015 no deja ninguna fila de llegada', @c, N'hay llegadas de menores sin tutor';
EXEC #llegar N'Menor con su tutor del vinculo activo pasa', @c_mok, 'ine', @tm_ok, @rec, '2027-03-03T23:00:00', 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @c_mok AND id_tutor = @tm_ok) THEN 1 ELSE 0 END;
EXEC #verificar N'La llegada del menor guarda al tutor presente', @c, N'no se guardo el tutor';
-- Bordes de los 18 anios: se mide en la fecha local del inicio de la cita xd
EXEC #llegar N'Cumple 18 el dia de la cita: adulto, pasa sin tutor', @c_18hoy, 'ine', NULL, @rec, '2027-03-04T01:30:00', 0;
EXEC #llegar N'Cumple 18 al dia siguiente: aun menor, 51015 sin tutor', @c_18ayer, 'ine', NULL, @rec, '2027-03-04T02:00:00', 51015;
EXEC #llegar N'Cumple 18 al dia siguiente: aun menor, pasa con su tutor', @c_18ayer, 'ine', @t18, @rec, '2027-03-04T02:00:00', 0;

-- ===== 51009 parametros y cuenta xd
EXEC #llegar N'51009 falla: cita nula', NULL, 'ine', NULL, @rec, @r_dentro, 51009;
EXEC #llegar N'51009 falla: tipo de documento nulo', @c_x1, NULL, NULL, @rec, '2027-03-03T20:00:00', 51009;
EXEC #llegar N'51009 falla: cuenta de recepcion nula', @c_x1, 'ine', NULL, NULL, '2027-03-03T20:00:00', 51009;
EXEC #llegar N'51009 falla: tipo de documento fuera del catalogo', @c_x1, 'dni', NULL, @rec, '2027-03-03T20:00:00', 51009;
EXEC #llegar N'51009 falla: cita inexistente', 2147000000, 'ine', NULL, @rec, '2027-03-03T20:00:00', 51009;
EXEC #llegar N'51009 falla: recepcionista inactiva', @c_x1, 'ine', NULL, @rec_off, '2027-03-03T20:00:00', 51009;
EXEC #llegar N'51009 falla: la cuenta es de un paciente, no de recepcion', @c_x1, 'ine', NULL, @cta_pac, '2027-03-03T20:00:00', 51009;
EXEC #llegar N'51009 falla: cuenta inexistente', @c_x1, 'ine', NULL, 2147000000, '2027-03-03T20:00:00', 51009;
EXEC #llegar N'51009 falla: adulto con tutor', @c_x1, 'ine', @tm_ok, @rec, '2027-03-03T20:00:00', 51009;
EXEC #llegar N'51009 falla: tipo otro sin nombre de la identificacion (REC-14)', @c_x1, 'other', NULL, @rec, '2027-03-03T20:00:00', 51009, NULL;
EXEC #llegar N'51009 falla: tipo otro con nombre en blanco (REC-14)', @c_x1, 'other', NULL, @rec, '2027-03-03T20:00:00', 51009, N'   ';
EXEC #llegar N'51009 falla: tipo ine con nombre de la identificacion (REC-14)', @c_x1, 'ine', NULL, @rec, '2027-03-03T20:00:00', 51009, N'Licencia';
EXEC #llegar N'51009 falla: tipo passport con nombre de la identificacion (REC-14)', @c_x1, 'passport', NULL, @rec, '2027-03-03T20:00:00', 51009, N'Licencia';
SET @c = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @c_x1) THEN 1 ELSE 0 END;
EXEC #verificar N'51009 no deja ninguna fila de llegada', @c, N'hay llegadas con parametros invalidos';
-- Una cita que falla por 51009 y 51011 a la vez: gana 51009 (la validacion de forma va primero) xd
EXEC #llegar N'51009 gana a 51011: cita sin pagar con tipo de documento invalido', @c_unp, 'dni', NULL, @rec, '2027-03-03T18:30:00', 51009;
-- Una cita con llegada que ademas esta fuera de ventana: gana 51012 sobre 51014 xd
EXEC #llegar N'51012 gana a 51014: llegada repetida fuera de ventana', @c_ok, 'ine', NULL, @rec, '2027-03-03T23:59:00', 51012;
-- Una cita sin pagar y fuera de ventana: gana 51011 sobre 51014 xd
EXEC #llegar N'51011 gana a 51014: sin pagar (plazo vigente) y fuera de ventana', @c_unp, 'ine', NULL, @rec, '2027-03-03T23:00:00', 51011;
-- Un menor sin tutor fuera de ventana: gana 51014 sobre 51015 xd
EXEC #llegar N'51014 gana a 51015: menor sin tutor y fuera de ventana', @c_msin, 'ine', NULL, @rec, '2027-03-04T09:00:00', 51014;

-- ===== Punto de entrada de la aplicacion: resolucion de la recepcionista por identificador xd
-- Citas con inicio en la rejilla mas cercana a ahora, para que la ventana real este abierta xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @inicio_ahora datetime2(3) = DATEADD(minute, ((DATEDIFF(minute, '2000-01-01', @ahora) + 15) / 30) * 30, CAST('2000-01-01' AS datetime2(3)));
DECLARE @pwa int, @twa int, @pwe int, @cwa int, @cwe int, @pwg int, @pwu int, @cwg int, @cwu int;
DECLARE @pw1 int, @pw2 int, @pw3 int, @pw4 int, @pwm int, @twm int;
DECLARE @cw1 int, @cw2 int, @cw3 int, @cw4 int, @cwm int;
EXEC #mk_pac 'w1', @run, '1991-01-01', @pw1 OUTPUT;
EXEC #mk_pac 'w2', @run, '1991-01-02', @pw2 OUTPUT;
EXEC #mk_pac 'w3', @run, '1991-01-03', @pw3 OUTPUT;
EXEC #mk_pac 'w4', @run, '1991-01-04', @pw4 OUTPUT;
DECLARE @nac_wm date = DATEADD(year, -9, CAST(@ahora AS date));
EXEC #mk_pac 'wm', @run, @nac_wm, @pwm OUTPUT;
EXEC #mk_tutor 'twm', @run, @pwm, @rec, @twm OUTPUT;
EXEC #mk_cita @pw1, @doc, @e_mge, @room, @inicio_ahora, 2, @cta_pac, @cw1 OUTPUT;
DECLARE @ini_w2 datetime2(3) = DATEADD(day, 1, @inicio_ahora), @ini_w3 datetime2(3) = DATEADD(day, 2, @inicio_ahora), @ini_w4 datetime2(3) = DATEADD(day, 3, @inicio_ahora);
EXEC #mk_cita @pw2, @doc, @e_mge, @room, @ini_w2, 2, @cta_pac, @cw2 OUTPUT;
EXEC #mk_cita @pw3, @doc, @e_mge, @room, @ini_w3, 2, @cta_pac, @cw3 OUTPUT;
EXEC #mk_cita @pw4, @doc, @e_mge, @room, @ini_w4, 2, @cta_pac, @cw4 OUTPUT;
EXEC #mk_cita @pwm, @doc2, @e_mge, @room2, @inicio_ahora, 2, @cta_pac, @cwm OUTPUT;
-- Un adulto con un vinculo de tutor activo (no debe mostrar tutor) y una cita en estado 1 con el plazo vencido xd
EXEC #mk_pac 'wa', @run, '1991-01-05', @pwa OUTPUT;
EXEC #mk_tutor 'twa', @run, @pwa, @rec, @twa OUTPUT;
EXEC #mk_pac 'we', @run, '1991-01-06', @pwe OUTPUT;
EXEC #mk_cita @pwa, @doc3, @e_mge, @room3, @inicio_ahora, 2, @cta_pac, @cwa OUTPUT;
EXEC #mk_cita @pwe, @doc4, @e_mge, @room4, @inicio_ahora, 1, @cta_pac, @cwe OUTPUT, @vencida = 1;

-- Una cita gratuita (precio 0, estado 2, sin linea de captura) y una sin pagar (estado 1 vigente) xd
EXEC #mk_pac 'wg', @run, '1991-01-07', @pwg OUTPUT;
EXEC #mk_pac 'wu', @run, '1991-01-08', @pwu OUTPUT;
EXEC #mk_cita @pwg, @doc5, @e_mge, @room5, @inicio_ahora, 2, @cta_pac, @cwg OUTPUT, @sinpago = 1;
UPDATE dbo.cita SET precio = 0 WHERE id_cita = @cwg;
EXEC #mk_cita @pwu, @doc6, @e_mge, @room6, @inicio_ahora, 1, @cta_pac, @cwu OUTPUT;

-- La vista, antes de registrar: la cita de ahora y la del menor aparecen (si su dia local es hoy); las futuras no xd
DECLARE @dia_ok bit = CASE WHEN CAST(dbo.fn_hora_local(@inicio_ahora) AS date) = CAST(dbo.fn_hora_local(@ahora) AS date) THEN 1 ELSE 0 END;
IF @dia_ok = 0
    PRINT N'OMITIDO vista de llegadas del dia: la corrida cae cerca de la medianoche local';
ELSE
BEGIN
    DECLARE @v_n int, @v_win bit, @v_paid bit, @v_arr datetime2(3), @v_menor bit, @v_gid int, @v_gname nvarchar(200), @v_adulto_gid int, @v_fut int;
    SELECT @v_n = COUNT(*), @v_win = MAX(CAST(windowOpen AS int)), @v_paid = MAX(CAST(paid AS int)), @v_arr = MAX(arrivedAt),
           @v_menor = MAX(CAST(isMinor AS int)), @v_adulto_gid = MAX(guardianId)
    FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cw1;
    SELECT @v_fut = COUNT(*) FROM dbo.vw_llegadas_recepcion WHERE appointmentId IN (@cw2, @cw3, @cw4);
    SET @c = CASE WHEN @v_n = 1 AND @v_win = 1 AND @v_paid = 1 AND @v_arr IS NULL AND @v_menor = 0 AND @v_adulto_gid IS NULL AND @v_fut = 0 THEN 1 ELSE 0 END;
    EXEC #verificar N'Vista: la cita de ahora sale pagada, con la ventana abierta, sin llegada y sin tutor; las de otros dias no salen', @c,
        N'la vista no devolvio lo esperado';
    -- Un adulto con vinculo activo no muestra tutor; una cita en estado 1 vencida sale como estado 3, sin pagar y sin ventana xd
    DECLARE @v_a_gid int, @v_a_gname nvarchar(200), @v_e_status nvarchar(100), @v_e_win bit, @v_e_paid bit, @v_a_n int, @v_e_n int;
    SELECT @v_a_n = COUNT(*), @v_a_gid = MAX(guardianId), @v_a_gname = MAX(guardianName) FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cwa;
    SELECT @v_e_n = COUNT(*), @v_e_status = MAX(status), @v_e_win = MAX(CAST(windowOpen AS int)), @v_e_paid = MAX(CAST(paid AS int))
    FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cwe;
    SET @c = CASE WHEN @v_a_n = 1 AND @v_a_gid IS NULL AND @v_a_gname IS NULL THEN 1 ELSE 0 END;
    EXEC #verificar N'Vista: un adulto con vinculo de tutor activo sale con guardianId y guardianName nulos', @c, N'el adulto muestra tutor';
    SET @c = CASE WHEN @v_e_n = 1 AND @v_e_win = 0 AND @v_e_paid = 0 AND @v_e_status = N'Cancelada por falta de pago' THEN 1 ELSE 0 END;
    SET @det = ISNULL(@v_e_status, N'sin estado');
    EXEC #verificar N'Vista: la cita en estado 1 vencida sale cancelada por falta de pago, sin pagar y con windowOpen 0', @c, @det;
    -- paid: la cita gratuita sale pagada y la de estado 1 vigente sin pagar xd
    DECLARE @v_g_paid bit, @v_g_n int, @v_u_paid bit, @v_u_n int;
    SELECT @v_g_n = COUNT(*), @v_g_paid = MAX(CAST(paid AS int)) FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cwg;
    SELECT @v_u_n = COUNT(*), @v_u_paid = MAX(CAST(paid AS int)) FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cwu;
    SET @c = CASE WHEN @v_g_n = 1 AND @v_g_paid = 1 THEN 1 ELSE 0 END;
    EXEC #verificar N'Vista: una cita gratuita (precio 0, estado 2) sale con paid 1', @c, N'la cita gratuita sale sin pagar';
    SET @c = CASE WHEN @v_u_n = 1 AND @v_u_paid = 0 THEN 1 ELSE 0 END;
    EXEC #verificar N'Vista: una cita en estado 1 vigente sin pago sale con paid 0', @c, N'la cita sin pagar sale pagada';
    SELECT @v_n = COUNT(*), @v_menor = MAX(CAST(isMinor AS int)), @v_gid = MAX(guardianId), @v_gname = MAX(guardianName)
    FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cwm;
    SET @c = CASE WHEN @v_n = 1 AND @v_menor = 1 AND @v_gid = @twm AND @v_gname = N'Prueba Tutortwm' + CAST(@run AS nvarchar(6)) THEN 1 ELSE 0 END;
    SET @det = ISNULL(@v_gname, N'sin nombre de tutor');
    EXEC #verificar N'Vista: el menor sale con su tutor activo (id y nombre)', @c, @det;
END;

-- Resolucion por identificador (la hora es la real, dentro de la ventana de la cita de ahora) xd
EXEC #llegar_app N'Aplicacion: recepcionista inactiva da 51016', @cw1, 'ine', NULL, @ident_off, 51016;
EXEC #llegar_app N'Aplicacion: identificador inexistente da 51016', @cw1, 'ine', NULL, 'REC-99999', 51016;
EXEC #llegar_app N'Aplicacion: identificador nulo da 51009', @cw1, 'ine', NULL, NULL, 51009;
EXEC #llegar_app N'Aplicacion: identificador de otro rol da 51016', @cw1, 'ine', NULL, 'ADM-00001', 51016;
SET @c = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @cw1) THEN 1 ELSE 0 END;
EXEC #verificar N'Aplicacion: los rechazos no dejan llegada', @c, N'hay una llegada tras un rechazo';
EXEC #llegar_app N'Aplicacion: recepcionista activa registra la llegada', @cw1, 'ine', NULL, @ident_ok, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @cw1 AND id_cuenta_registra = @rec AND fecha_llegada >= @ahora) THEN 1 ELSE 0 END;
EXEC #verificar N'Aplicacion: la llegada queda a nombre de la cuenta resuelta y con la hora real', @c, N'la llegada no coincide';
EXEC #llegar_app N'Aplicacion: repetirla da 51012', @cw1, 'ine', NULL, @ident_ok, 51012;
EXEC #llegar_app N'Aplicacion: el menor sin tutor da 51015', @cwm, 'ine', NULL, @ident_ok, 51015;
EXEC #llegar_app N'Aplicacion: el menor con su tutor registra su llegada', @cwm, 'ine', @twm, @ident_ok, 0;
IF @dia_ok = 1
BEGIN
    SELECT @v_arr = MAX(arrivedAt) FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cw1;
    SET @c = CASE WHEN @v_arr IS NOT NULL THEN 1 ELSE 0 END;
    EXEC #verificar N'Vista: la cita registrada ahora muestra su hora de llegada', @c, N'arrivedAt vacio';
    -- La cita pagada con llegada de hoy pasa a estado 6 (completada): sigue en la vista y sigue pagada xd
    UPDATE dbo.cita SET id_estado_cita = 6 WHERE id_cita = @cw1;
    DECLARE @v_6_n int, @v_6_paid bit, @v_6_win bit;
    SELECT @v_6_n = COUNT(*), @v_6_paid = MAX(CAST(paid AS int)), @v_6_win = MAX(CAST(windowOpen AS int)) FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cw1;
    SET @c = CASE WHEN @v_6_n = 1 AND @v_6_paid = 1 AND @v_6_win = 0 THEN 1 ELSE 0 END;
    SET @det = CONCAT(N'filas ', @v_6_n, N' paid ', @v_6_paid, N' windowOpen ', @v_6_win);
    EXEC #verificar N'Vista: una cita pagada con llegada de hoy que pasa a estado 6 sigue con paid 1 y windowOpen 0', @c, @det;
END;

-- ===== Limpieza: la prueba no deja filas visibles en las listas de hoy ni en el selector de citas xd
DELETE FROM dbo.llegada WHERE id_cita IN (@cw1, @cw2, @cw3, @cw4, @cwm, @cwa, @cwe, @cwg, @cwu);
DELETE FROM dbo.pago_en_linea WHERE id_linea_captura IN (SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita IN (@cw1, @cw2, @cw3, @cw4, @cwm, @cwa, @cwe, @cwg, @cwu));
DELETE FROM dbo.evento_proveedor_pago WHERE id_linea_captura IN (SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita IN (@cw1, @cw2, @cw3, @cw4, @cwm, @cwa, @cwe, @cwg, @cwu));
DELETE FROM dbo.linea_captura WHERE id_cita IN (@cw1, @cw2, @cw3, @cw4, @cwm, @cwa, @cwe, @cwg, @cwu);
DELETE FROM dbo.cita WHERE id_cita IN (@cw1, @cw2, @cw3, @cw4, @cwm, @cwa, @cwe, @cwg, @cwu);
UPDATE dbo.doctor SET activo = 0 WHERE id_doctor IN (@doc, @doc2, @doc3, @doc4, @doc5, @doc6);
UPDATE dbo.empleado SET activo = 0 WHERE id_empleado IN (@doc, @doc2, @doc3, @doc4, @doc5, @doc6);
UPDATE dbo.consultorio SET activo = 0 WHERE id_consultorio IN (@room, @room2, @room3, @room4, @room5, @room6);
UPDATE dbo.paciente SET activo = 0 WHERE nombre = N'Prueba' AND apellido_paterno LIKE N'Paciente%' + CAST(@run AS nvarchar(6));
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE id_cuenta_usuario IN (@rec, @cta_pac);

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
