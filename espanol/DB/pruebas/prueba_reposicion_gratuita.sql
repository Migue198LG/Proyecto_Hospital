/*
  prueba_reposicion_gratuita.sql xd
  Prueba autocontenida de la cita gratuita de seguimiento y de reposicion (029_reposicion_gratuita.sql; D-80, D-101, D-102, D-43, D-79, D-81, D-91; SPEC-006)
  con fechas de referencia fijas, salvo los envoltorios (que usan el reloj real) xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_reposicion_gratuita.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. No desactiva disparadores
  ni borra filas de bitacora; las citas originales (estado 7 u 8) se insertan directo, como en prueba_inasistencia y prueba_cancelaciones xd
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
CREATE TABLE #ult (folio varchar(20) NULL, status nvarchar(60) NULL, price decimal(12,2) NULL, originalFolio varchar(20) NULL, reason varchar(24) NULL, startAt datetime2(3) NULL);
CREATE TABLE #ben (folio varchar(20) NULL, reason varchar(24) NULL, patientId int NULL, specialtyId smallint NULL, specialty nvarchar(80) NULL, originalDoctorId int NULL,
                   originalDoctor nvarchar(200) NULL, originalStartAt datetime2(3) NULL, openedAt datetime2(3) NULL, deadline datetime2(3) NULL, state varchar(14) NULL, freeFolio varchar(20) NULL, canBook bit NULL,
                   caseReason nvarchar(300) NULL, declaredBy varchar(12) NULL, choiceAt datetime2(3) NULL); -- 041 agrega las tres ultimas columnas xd
CREATE TABLE #ordpac (n int IDENTITY(1,1) NOT NULL, x bit NULL);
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

-- Agenda la gratuita con referencia fija y compara el error esperado (0 = exito); el resultado queda en #ult xd
CREATE PROCEDURE #agendar
    @caso nvarchar(250), @folio_orig varchar(20), @doc int, @ini datetime2(3), @ref datetime2(3), @cuenta int, @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #ult;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #ult (folio, status, price, originalFolio, reason, startAt)
            EXEC dbo.usp_agendar_cita_gratuita_con_referencia @folio_orig, @doc, @ini, @cuenta, @ref;
        ELSE
            EXEC dbo.usp_agendar_cita_gratuita_con_referencia @folio_orig, @doc, @ini, @cuenta, @ref;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    -- El ROLLBACK del procedimiento dentro de INSERT-EXEC da 3915 y oculta el error real: se repite con EXEC simple xd
    IF @n = 3915
    BEGIN
        BEGIN TRY
            EXEC dbo.usp_agendar_cita_gratuita_con_referencia @folio_orig, @doc, @ini, @cuenta, @ref;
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

-- Ejecuta una sentencia y compara el error esperado (0 = exito) xd
CREATE PROCEDURE #intentar @caso nvarchar(250), @sql nvarchar(max), @esperado int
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
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Igual, como el usuario de la aplicacion (miembro de rol_portal_paciente; en una copia de prueba no se llama app_hospital) xd
CREATE PROCEDURE #como_app @caso nvarchar(250), @sql nvarchar(max), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DECLARE @u sysname = (SELECT TOP (1) m.name
                          FROM sys.database_role_members AS rm
                          JOIN sys.database_principals AS ro ON ro.principal_id = rm.role_principal_id AND ro.name = N'rol_portal_paciente'
                          JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id AND m.type = 'S'
                          ORDER BY m.name);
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
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Lectura de beneficios con referencia fija: deja el resultado en #ben y compara el error esperado (0 = exito) xd
CREATE PROCEDURE #leer @caso nvarchar(250), @cuenta int, @pac int, @ref datetime2(3), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #ben;
    BEGIN TRY
        INSERT INTO #ben (folio, reason, patientId, specialtyId, specialty, originalDoctorId, originalDoctor, originalStartAt, openedAt, deadline, state, freeFolio, canBook, caseReason, declaredBy, choiceAt)
        EXEC dbo.usp_listar_beneficios_gratuitos_con_referencia @cuenta, @pac, @ref;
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

-- Doctor de prueba con consultorio propio y bloques de turno matutino y vespertino los siete dias xd
CREATE PROCEDURE #mk_doc
    @run int, @n int, @cod char(3), @menores bit, @act_doc bit, @id_rec int, @id int OUTPUT, @id_cons smallint OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn char(2) = RIGHT('0' + CAST(@n AS varchar(2)), 2);
    DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = @cod);
    INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('G' + CAST(@run AS varchar(4)) + @nn, N'Consultorio de prueba de gratuitas ' + @nn, 1);
    SET @id_cons = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion, activo)
    VALUES ('PRG-' + CAST(@run AS varchar(4)) + '-' + @nn, N'Prueba', N'DoctorGratuita' + @nn + CAST(@run AS varchar(4)),
            'PRUG' + CAST(@run AS char(4)) + @nn + 'HABCDEA0', '2020-01-01', 1);
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo)
    VALUES (@id, 'PRG' + CAST(@run AS varchar(4)) + @nn, @esp, @esp, @menores, @act_doc);
    INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, id_cuenta_creacion)
    SELECT @id, t.id_turno, d.n, t.hora_inicio, t.hora_fin, @id_cons, '2026-01-01', @id_rec
    FROM (VALUES (1), (2), (3), (4), (5), (6), (7)) AS d(n)
    CROSS JOIN dbo.turno AS t
    WHERE t.codigo IN ('morning', 'afternoon');
END;
GO

-- Paciente (con cuenta propia salvo que sea menor) y su cita original en el estado dado, insertada directo. @apertura nulo = sin caso; con valor crea el
-- caso de consulta incompleta con esa apertura (estado_caso y eleccion como se indican; una eleccion lo deja cerrado) xd
CREATE PROCEDURE #nuevo_orig
    @run int, @n int, @estado tinyint, @inicio datetime2(3), @doc int, @esp smallint, @room smallint, @rec int, @nac date,
    @apertura datetime2(3), @estado_caso varchar(18), @eleccion varchar(10),
    @pac int OUTPUT, @cta int OUTPUT, @id int OUTPUT, @folio varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn varchar(3) = CAST(@n AS varchar(3)), @creacion datetime2(3) = DATEADD(day, -3, @inicio);
    SET @cta = NULL;
    IF @nac IS NULL
    BEGIN
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
        VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'rg' + @nn + '_' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
        SET @cta = SCOPE_IDENTITY();
        INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
        VALUES (@cta, N'Prueba', N'PacRG' + @nn + N'x' + CAST(@run AS varchar(4)), '1990-01-01', 'PRRG' + CAST(@run AS char(4)) + RIGHT('0' + @nn, 2) + 'HABCDEA0');
    END
    ELSE
        INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento)
        VALUES (N'Prueba', N'PacRG' + @nn + N'x' + CAST(@run AS varchar(4)), @nac);
    SET @pac = SCOPE_IDENTITY();

    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@folio, @pac, @doc, @esp, @room, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
            (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
            @estado, @inicio, DATEADD(minute, 120, @inicio), (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @esp),
            DATEADD(hour, 8, @creacion), @rec, @creacion);
    SET @id = SCOPE_IDENTITY();
    IF @apertura IS NOT NULL
        INSERT INTO dbo.caso_seguimiento_consulta
            (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada,
             eleccion_paciente, fecha_eleccion_paciente, id_cuenta_eleccion_paciente, estado_caso)
        VALUES (@id, NULL, 'receptionist', @rec, @apertura, N'Prueba de seguimiento gratuito', 'none',
                @eleccion, CASE WHEN @eleccion IS NULL THEN NULL ELSE DATEADD(hour, 1, @apertura) END, CASE WHEN @eleccion IS NULL THEN NULL ELSE @rec END, @estado_caso);
END;
GO

-- Huella SHA-256 de las citas de los pacientes de la corrida (@sufijo) y de lo que cuelga de ellas: demuestra que un rechazo no escribe nada xd
CREATE PROCEDURE #huella @sufijo nvarchar(10), @h varchar(64) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @x nvarchar(max) = CONCAT(
        (SELECT c.* FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno LIKE N'PacRG%' + @sufijo ORDER BY c.id_cita FOR XML PATH('cita'), BINARY BASE64),
        (SELECT r.* FROM dbo.reemplazo_cita AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita_reemplazada JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno LIKE N'PacRG%' + @sufijo ORDER BY r.id_reemplazo_cita FOR XML PATH('reemplazo'), BINARY BASE64),
        (SELECT s.* FROM dbo.caso_seguimiento_consulta AS s JOIN dbo.cita AS c ON c.id_cita = s.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno LIKE N'PacRG%' + @sufijo ORDER BY s.id_caso_seguimiento_consulta FOR XML PATH('caso'), BINARY BASE64),
        (SELECT b.* FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno LIKE N'PacRG%' + @sufijo ORDER BY b.id_bitacora_estado_cita FOR XML PATH('bitacora'), BINARY BASE64),
        (SELECT l.* FROM dbo.linea_captura AS l JOIN dbo.cita AS c ON c.id_cita = l.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno LIKE N'PacRG%' + @sufijo ORDER BY l.id_linea_captura FOR XML PATH('linea'), BINARY BASE64));
    SET @h = CONVERT(varchar(64), HASHBYTES('SHA2_256', ISNULL(@x, N'')), 2);
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRG-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));
DECLARE @sfx nvarchar(10) = CAST(@run AS nvarchar(4));

-- Referencia: lunes 2027-03-01 10:00 hora local (16:00 UTC); las citas gratuitas se agendan desde el viernes 2027-03-05, un dia distinto cada una xd
DECLARE @r datetime2(3) = '2027-03-01T16:00:00';
DECLARE @s0 datetime2(3) = '2027-03-05T16:00:00';
DECLARE @orig_viejo datetime2(3) = '2027-02-28T16:00:00';   -- el domingo anterior: No acudio hace un dia, plazo hasta el 2027-03-02 16:15 xd
DECLARE @mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @car smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR');

DECLARE @rec int;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), 'recrg' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @rec = SCOPE_IDENTITY();

DECLARE @d1 int, @r1 smallint, @d2 int, @r2 smallint, @d3 int, @r3 smallint, @d4 int, @r4 smallint;
EXEC #mk_doc @run, 1, 'MGE', 1, 1, @rec, @d1 OUTPUT, @r1 OUTPUT;
EXEC #mk_doc @run, 2, 'MGE', 1, 1, @rec, @d2 OUTPUT, @r2 OUTPUT;
EXEC #mk_doc @run, 3, 'CAR', 1, 1, @rec, @d3 OUTPUT, @r3 OUTPUT;
EXEC #mk_doc @run, 4, 'MGE', 1, 0, @rec, @d4 OUTPUT, @r4 OUTPUT;

DECLARE @pac int, @cta int, @id int, @folio varchar(20), @ok bit, @det nvarchar(300), @h1 varchar(64), @h2 varchar(64);

-- ===== Reposicion tras No acudio (D-80, D-43, D-91, D-102) xd
DECLARE @p1 int, @c1 int, @o1 int, @f1 varchar(20), @free1 varchar(20), @free1_id int;
EXEC #nuevo_orig @run, 1, 7, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p1 OUTPUT, @c1 OUTPUT, @o1 OUTPUT, @f1 OUTPUT;
EXEC #agendar N'D-80: el paciente agenda la reposicion gratuita tras un No acudio (D-102: dentro de 48 h del inicio + 15 min)', @f1, @d1, @s0, @r, @c1, 0;
SELECT @free1 = folio FROM #ult;
SELECT @free1_id = id_cita FROM dbo.cita WHERE folio = @free1;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE status = N'Pagada pendiente por atender' AND price = 0 AND originalFolio = @f1 AND reason = 'no_show' AND startAt = @s0) THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: responde estado 2, precio 0, la cita original, el motivo no_show y el inicio', @ok, N'respuesta distinta';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_cita = @free1_id AND c.id_estado_cita = 2 AND c.precio = 0 AND c.fecha_limite_pago IS NULL
                             AND c.id_paciente = @p1 AND c.id_especialidad = @mge AND c.id_doctor = @d1 AND c.id_cuenta_agenda = @c1)
                AND NOT EXISTS (SELECT 1 FROM dbo.linea_captura WHERE id_cita = @free1_id) THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: la cita queda en estado 2 a precio 0, sin plazo de pago ni linea de captura, misma persona y especialidad, con la cuenta que agenda', @ok, N'fila de cita distinta';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.reemplazo_cita WHERE id_reemplazo_cita = @free1_id AND id_cita_reemplazada = @o1 AND motivo_reemplazo = 'no_show' AND id_caso_seguimiento_consulta IS NULL)
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @o1) = 7 THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: la liga con la cita original queda en reemplazo_cita (no_show, sin caso) y la original sigue en No acudio', @ok, N'sin liga';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @free1_id) = 1
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @free1_id AND id_estado_cita_anterior IS NULL AND id_estado_cita_nuevo = 2 AND monto_reembolsado = 0
                            AND tipo_actor = 'patient' AND id_cuenta_actor = @c1) THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: una fila de bitacora NULL a 2 del paciente, sin reembolso', @ok, N'bitacora distinta';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita IN (@o1, @free1_id)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-43: la reposicion no crea reembolso ni cobro', @ok, N'hay reembolso';

DECLARE @x1 datetime2(3) = DATEADD(day, 1, @s0);
EXEC #agendar N'D-80: una sola gratuita por cita original (51221)', @f1, @d2, @x1, @r, @c1, 51221;
-- Mismo horario de la gratuita ya agendada, otra original: traslape del medico y del consultorio (51001) xd
DECLARE @p2 int, @c2 int, @o2 int, @f2 varchar(20);
EXEC #nuevo_orig @run, 2, 7, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p2 OUTPUT, @c2 OUTPUT, @o2 OUTPUT, @f2 OUTPUT;
EXEC #agendar N'RN-04: el mismo horario del mismo medico no se puede dar a otra gratuita (51001)', @f2, @d1, @s0, @r, @c2, 51001;

-- D-101: la gratuita que termina en No acudio no da otra. Se marca directo en estado 7; el efecto es el mismo que el del barrido xd
UPDATE dbo.cita SET id_estado_cita = 7 WHERE id_cita = @free1_id;
DECLARE @x2 datetime2(3) = DATEADD(day, 2, @s0);
EXEC #agendar N'D-101: si la gratuita termina en No acudio no hay otra gratuita (51220)', @free1, @d1, @x2, @r, @c1, 51220;

-- Estado efectivo (D-91): una cita pagada sin llegada pasados 15 minutos es No acudio aunque el barrido no corra; la aplicacion del estado la hace el agendado xd
DECLARE @p3 int, @c3 int, @o3 int, @f3 varchar(20);
EXEC #nuevo_orig @run, 3, 2, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p3 OUTPUT, @c3 OUTPUT, @o3 OUTPUT, @f3 OUTPUT;
DECLARE @x3 datetime2(3) = DATEADD(day, 3, @s0);
EXEC #agendar N'D-91: la cita en estado 2 sin llegada pasados 15 minutos ya es No acudio y da derecho a la reposicion', @f3, @d1, @x3, @r, @c3, 0;
SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @o3) = 7
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @o3 AND id_estado_cita_anterior = 2 AND id_estado_cita_nuevo = 7 AND tipo_actor = 'system') THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: el agendado deja la original en estado 7 con su fila de bitacora del sistema', @ok, N'original sin marcar';

DECLARE @p4 int, @c4 int, @o4 int, @f4 varchar(20);
EXEC #nuevo_orig @run, 4, 2, @r, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p4 OUTPUT, @c4 OUTPUT, @o4 OUTPUT, @f4 OUTPUT;
DECLARE @x4 datetime2(3) = DATEADD(day, 4, @s0);
EXEC #agendar N'D-91: una cita que apenas empieza (aun no pasan 15 minutos) no da derecho (51220)', @f4, @d1, @x4, @r, @c4, 51220;
DECLARE @p5 int, @c5 int, @o5 int, @f5 varchar(20);
EXEC #nuevo_orig @run, 5, 4, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p5 OUTPUT, @c5 OUTPUT, @o5 OUTPUT, @f5 OUTPUT;
DECLARE @x5 datetime2(3) = DATEADD(day, 4, @s0);
EXEC #agendar N'D-80: una cita cancelada no da derecho a la gratuita (51220)', @f5, @d1, @x5, @r, @c5, 51220;
DECLARE @p6 int, @c6 int, @o6 int, @f6 varchar(20);
EXEC #nuevo_orig @run, 6, 1, @s0, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p6 OUTPUT, @c6 OUTPUT, @o6 OUTPUT, @f6 OUTPUT;
DECLARE @x6 datetime2(3) = DATEADD(day, 4, @s0);
EXEC #agendar N'D-80: una cita sin pagar no da derecho a la gratuita (51220)', @f6, @d1, @x6, @r, @c6, 51220;

-- D-102: el plazo cuenta desde inicio + 15 minutos; en el limite exacto todavia se puede, un milisegundo despues ya no xd
DECLARE @orig_borde datetime2(3) = '2027-03-01T10:00:00';
DECLARE @r_borde datetime2(3) = '2027-03-03T10:15:00';
DECLARE @p7 int, @c7 int, @o7 int, @f7 varchar(20), @p8 int, @c8 int, @o8 int, @f8 varchar(20);
EXEC #nuevo_orig @run, 7, 7, @orig_borde, @d2, @mge, @r2, @rec, NULL, NULL, NULL, NULL, @p7 OUTPUT, @c7 OUTPUT, @o7 OUTPUT, @f7 OUTPUT;
EXEC #nuevo_orig @run, 8, 7, @orig_borde, @d2, @mge, @r2, @rec, NULL, NULL, NULL, NULL, @p8 OUTPUT, @c8 OUTPUT, @o8 OUTPUT, @f8 OUTPUT;
DECLARE @x7 datetime2(3) = DATEADD(day, 5, @s0);
EXEC #agendar N'D-102: en el limite exacto (inicio + 15 min + 48 h) todavia se puede agendar', @f7, @d2, @x7, @r_borde, @c7, 0;
DECLARE @x8 datetime2(3) = DATEADD(day, 5, @s0);
DECLARE @x9 datetime2(3) = DATEADD(millisecond, 1, @r_borde);
EXEC #agendar N'D-102: un milisegundo despues del limite vence el plazo (51222)', @f8, @d2, @x8, @x9, @c8, 51222;
DECLARE @p9 int, @c9 int, @o9 int, @f9 varchar(20);
DECLARE @x10 datetime2(3) = DATEADD(day, -3, @r);
EXEC #nuevo_orig @run, 9, 7, @x10, @d2, @mge, @r2, @rec, NULL, NULL, NULL, NULL, @p9 OUTPUT, @c9 OUTPUT, @o9 OUTPUT, @f9 OUTPUT;
DECLARE @x11 datetime2(3) = DATEADD(day, 6, @s0);
EXEC #agendar N'D-80: un No acudio de hace 3 dias ya no da la reposicion gratuita (51222)', @f9, @d2, @x11, @r, @c9, 51222;

-- ===== Seguimiento tras una consulta incompleta (D-80, D-79, D-81) xd
DECLARE @p10 int, @c10 int, @o10 int, @f10 varchar(20), @free10 varchar(20), @free10_id int, @caso10 int;
DECLARE @x12 datetime2(3) = DATEADD(hour, -47, @r);
EXEC #nuevo_orig @run, 10, 8, @orig_viejo, @d1, @mge, @r1, @rec, NULL, @x12, 'awaiting_choice', NULL, @p10 OUTPUT, @c10 OUTPUT, @o10 OUTPUT, @f10 OUTPUT;
SELECT @caso10 = id_caso_seguimiento_consulta FROM dbo.caso_seguimiento_consulta WHERE id_cita = @o10;
DECLARE @x13 datetime2(3) = DATEADD(day, 7, @s0);
EXEC #agendar N'D-80: el paciente agenda el seguimiento gratuito dentro de 48 h de la apertura del caso', @f10, @d1, @x13, @r, @c10, 0;
SELECT @free10 = folio FROM #ult;
SELECT @free10_id = id_cita FROM dbo.cita WHERE folio = @free10;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE reason = 'incomplete_consultation' AND price = 0 AND originalFolio = @f10) THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: la respuesta indica el motivo incomplete_consultation y precio 0', @ok, N'respuesta distinta';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.reemplazo_cita WHERE id_reemplazo_cita = @free10_id AND id_cita_reemplazada = @o10 AND motivo_reemplazo = 'incomplete_consultation' AND id_caso_seguimiento_consulta = @caso10)
                AND EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_caso_seguimiento_consulta = @caso10 AND eleccion_paciente = 'follow_up' AND estado_caso = 'closed'
                            AND fecha_eleccion_paciente = @r AND id_cuenta_eleccion_paciente = @c10)
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @o10) = 8 THEN 1 ELSE 0 END;
EXEC #verificar N'D-80, D-79: la liga lleva el caso, que queda cerrado con la eleccion follow_up del paciente; la original sigue en estado 8', @ok, N'caso sin cerrar';
DECLARE @x14 datetime2(3) = DATEADD(day, 8, @s0);
EXEC #agendar N'D-80: un caso con seguimiento ya elegido no admite otro (51221)', @f10, @d2, @x14, @r, @c10, 51221;

-- Borde del plazo del caso: 48 h exactas pasan (el CHECK del caso usa <=), 48 h y 1 ms no xd
DECLARE @p11 int, @c11 int, @o11 int, @f11 varchar(20), @p12 int, @c12 int, @o12 int, @f12 varchar(20);
DECLARE @x15 datetime2(3) = DATEADD(hour, -48, @r);
EXEC #nuevo_orig @run, 11, 8, @orig_viejo, @d2, @mge, @r2, @rec, NULL, @x15, 'awaiting_choice', NULL, @p11 OUTPUT, @c11 OUTPUT, @o11 OUTPUT, @f11 OUTPUT;
DECLARE @x16 datetime2(3) = DATEADD(millisecond, -1, DATEADD(hour, -48, @r));
EXEC #nuevo_orig @run, 12, 8, @orig_viejo, @d2, @mge, @r2, @rec, NULL, @x16, 'awaiting_choice', NULL, @p12 OUTPUT, @c12 OUTPUT, @o12 OUTPUT, @f12 OUTPUT;
DECLARE @x17 datetime2(3) = DATEADD(day, 9, @s0);
EXEC #agendar N'D-80: a 48 horas exactas de la apertura del caso todavia se puede', @f11, @d2, @x17, @r, @c11, 0;
DECLARE @x18 datetime2(3) = DATEADD(day, 10, @s0);
EXEC #agendar N'D-80: a 48 horas y 1 ms de la apertura el seguimiento vence (51222)', @f12, @d2, @x18, @r, @c12, 51222;

-- Caso con reembolso elegido (D-79), caso cerrado sin cita ligada, y estado 8 sin caso xd
DECLARE @p13 int, @c13 int, @o13 int, @f13 varchar(20), @p14 int, @c14 int, @o14 int, @f14 varchar(20), @p15 int, @c15 int, @o15 int, @f15 varchar(20);
DECLARE @x19 datetime2(3) = DATEADD(hour, -10, @r);
EXEC #nuevo_orig @run, 13, 8, @orig_viejo, @d2, @mge, @r2, @rec, NULL, @x19, 'closed', 'refund', @p13 OUTPUT, @c13 OUTPUT, @o13 OUTPUT, @f13 OUTPUT;
DECLARE @x20 datetime2(3) = DATEADD(hour, -10, @r);
EXEC #nuevo_orig @run, 14, 8, @orig_viejo, @d2, @mge, @r2, @rec, NULL, @x20, 'closed', 'follow_up', @p14 OUTPUT, @c14 OUTPUT, @o14 OUTPUT, @f14 OUTPUT;
EXEC #nuevo_orig @run, 15, 8, @orig_viejo, @d2, @mge, @r2, @rec, NULL, NULL, NULL, NULL, @p15 OUTPUT, @c15 OUTPUT, @o15 OUTPUT, @f15 OUTPUT;
DECLARE @x21 datetime2(3) = DATEADD(day, 11, @s0);
EXEC #agendar N'D-79: si el paciente eligio el reembolso ya no hay seguimiento gratuito (51223)', @f13, @d2, @x21, @r, @c13, 51223;
DECLARE @x22 datetime2(3) = DATEADD(day, 11, @s0);
EXEC #agendar N'D-80: un caso ya cerrado con seguimiento elegido da 51221', @f14, @d2, @x22, @r, @c14, 51221;
DECLARE @x23 datetime2(3) = DATEADD(day, 11, @s0);
EXEC #agendar N'D-81: una cita en estado 8 sin caso no da derecho (51220)', @f15, @d2, @x23, @r, @c15, 51220;

-- ===== Medico, cuentas y reglas normales de fecha xd
DECLARE @p16 int, @c16 int, @o16 int, @f16 varchar(20);
EXEC #nuevo_orig @run, 16, 7, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p16 OUTPUT, @c16 OUTPUT, @o16 OUTPUT, @f16 OUTPUT;
DECLARE @x24 datetime2(3) = DATEADD(day, 12, @s0);
EXEC #agendar N'D-80: un medico de otra especialidad no sirve (51224)', @f16, @d3, @x24, @r, @c16, 51224;
DECLARE @x25 datetime2(3) = DATEADD(day, 12, @s0);
EXEC #agendar N'D-80: el medico no existe (51009)', @f16, 999999, @x25, @r, @c16, 51009;
DECLARE @x26 datetime2(3) = DATEADD(day, 12, @s0);
EXEC #agendar N'D-80: un medico inactivo (51008)', @f16, @d4, @x26, @r, @c16, 51008;
DECLARE @x27 datetime2(3) = DATEADD(day, 12, @s0);
EXEC #agendar N'D-80: otro medico de la misma especialidad que el original si sirve (el original va preseleccionado pero es cambiable)', @f16, @d2, @x27, @r, @c16, 0;
SET @ok = CASE WHEN (SELECT c.id_doctor FROM dbo.cita AS c JOIN #ult AS u ON u.folio = c.folio) = @d2 AND (SELECT id_doctor FROM dbo.cita WHERE id_cita = @o16) = @d1 THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: la gratuita queda con el medico elegido, distinto del de la original', @ok, N'medico distinto';

-- Cuentas: otra cuenta, folio inexistente, datos faltantes xd
DECLARE @p17 int, @c17 int, @o17 int, @f17 varchar(20);
EXEC #nuevo_orig @run, 17, 7, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p17 OUTPUT, @c17 OUTPUT, @o17 OUTPUT, @f17 OUTPUT;
DECLARE @x28 datetime2(3) = DATEADD(day, 13, @s0);
EXEC #agendar N'SPEC-009: la cuenta de otro paciente recibe el error de una cita inexistente (51019)', @f17, @d1, @x28, @r, @c1, 51019;
DECLARE @x29 datetime2(3) = DATEADD(day, 13, @s0);
EXEC #agendar N'Un folio inexistente da 51019', 'CIT-2027-999999', @d1, @x29, @r, @c17, 51019;
DECLARE @x30 datetime2(3) = DATEADD(day, 13, @s0);
EXEC #agendar N'Sin cuenta que agenda (51009)', @f17, @d1, @x30, @r, NULL, 51009;
DECLARE @x31 datetime2(3) = DATEADD(minute, 10, DATEADD(day, 13, @s0));
EXEC #agendar N'Un inicio fuera de la rejilla de 30 minutos (51009)', @f17, @d1, @x31, @r, @c17, 51009;
EXEC #agendar N'RN-01: a menos de 48 horas (51003)', @f17, @d1, '2027-03-03T15:30:00', @r, @c17, 51003;
EXEC #agendar N'RN-01: a mas de 3 meses (51004)', @f17, @d1, '2027-06-15T16:00:00', @r, @c17, 51004;
DECLARE @x32 datetime2(3) = DATEADD(day, 13, '2027-03-05T03:00:00');
EXEC #agendar N'RN-02: fuera de la agenda del medico (51002)', @f17, @d1, @x32, @r, @c17, 51002;
-- Recepcion a nombre del paciente presente; la misma original, a exactamente 48 horas de anticipacion (borde de RN-01) xd
EXEC #agendar N'D-80: recepcion agenda a nombre del paciente presente; a 48 horas exactas de anticipacion todavia se puede (RN-01)', @f17, @d1, '2027-03-03T16:00:00', @r, @rec, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita AS b JOIN #ult AS u ON u.folio = b.folio_cita WHERE b.tipo_actor = 'receptionist' AND b.id_cuenta_actor = @rec AND b.id_estado_cita_nuevo = 2)
                AND EXISTS (SELECT 1 FROM dbo.cita AS c JOIN #ult AS u ON u.folio = c.folio WHERE c.id_paciente = @p17 AND c.id_cuenta_agenda = @rec) THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: la cita de recepcion es del paciente y su bitacora registra a la recepcionista', @ok, N'actor distinto';

-- RN-03: una cita pendiente por medico y paciente; el traslape con una cita propia del paciente xd
DECLARE @p18 int, @c18 int, @o18 int, @f18 varchar(20);
EXEC #nuevo_orig @run, 18, 7, @orig_viejo, @d2, @mge, @r2, @rec, NULL, NULL, NULL, NULL, @p18 OUTPUT, @c18 OUTPUT, @o18 OUTPUT, @f18 OUTPUT;
EXEC dbo.usp_agendar_cita_con_referencia @p18, @d1, @mge, '2027-03-20T16:00:00', @r, @c18;
EXEC #agendar N'RN-03: ya hay una cita pendiente del paciente con ese medico (51005)', @f18, @d1, '2027-03-22T16:00:00', @r, @c18, 51005;
EXEC #agendar N'RN-04: el paciente ya tiene otra cita en ese horario (51001)', @f18, @d2, '2027-03-20T16:00:00', @r, @c18, 51001;
EXEC #agendar N'RN-03: con otro medico de la misma especialidad si se puede', @f18, @d2, '2027-03-22T16:00:00', @r, @c18, 0;

-- Paciente inactivo, y un menor agendado por su tutor xd
DECLARE @p19 int, @c19 int, @o19 int, @f19 varchar(20);
EXEC #nuevo_orig @run, 19, 7, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p19 OUTPUT, @c19 OUTPUT, @o19 OUTPUT, @f19 OUTPUT;
UPDATE dbo.paciente SET activo = 0 WHERE id_paciente = @p19;
DECLARE @x33 datetime2(3) = DATEADD(day, 14, @s0);
EXEC #agendar N'D-80: un paciente inactivo no agenda (51007)', @f19, @d1, @x33, @r, @c19, 51007;

DECLARE @p20 int, @c20 int, @o20 int, @f20 varchar(20), @tut int;
EXEC #nuevo_orig @run, 20, 7, @orig_viejo, @d1, @mge, @r1, @rec, '2018-06-01', NULL, NULL, NULL, @p20 OUTPUT, @c20 OUTPUT, @o20 OUTPUT, @f20 OUTPUT;
EXEC #mk_tutor 'trg20', @run, @p20, @rec, @tut OUTPUT;
DECLARE @x34 datetime2(3) = DATEADD(day, 14, @s0);
EXEC #agendar N'D-80: otra cuenta no puede agendar por un menor (51019)', @f20, @d1, @x34, @r, @c1, 51019;
DECLARE @x35 datetime2(3) = DATEADD(day, 14, @s0);
EXEC #agendar N'D-80: el tutor activo agenda la gratuita de un menor ligado', @f20, @d1, @x35, @r, @tut, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita AS c JOIN #ult AS u ON u.folio = c.folio WHERE c.id_paciente = @p20 AND c.id_cuenta_agenda = @tut AND c.precio = 0 AND c.id_estado_cita = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: la cita del menor queda a su nombre, agendada con la cuenta del tutor', @ok, N'cuenta distinta';

-- ===== Cancelar la gratuita pierde el beneficio sin reembolso (D-80) xd
DECLARE @pc int, @cc int, @oc int, @fc varchar(20), @free_c varchar(20), @free_c_id int, @n_antes int;
EXEC #nuevo_orig @run, 21, 7, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @pc OUTPUT, @cc OUTPUT, @oc OUTPUT, @fc OUTPUT;
DECLARE @x36 datetime2(3) = DATEADD(day, 15, @s0);
EXEC #agendar N'D-80: agenda la gratuita que luego se cancela', @fc, @d2, @x36, @r, @cc, 0;
SELECT @free_c = folio FROM #ult;
SELECT @free_c_id = id_cita FROM dbo.cita WHERE folio = @free_c;
BEGIN TRY
    EXEC dbo.usp_cancelar_cita_con_referencia @folio = @free_c, @id_paciente = NULL, @id_cuenta_actor = @rec, @fecha_referencia = @r;
    SET @ok = 0;
    EXEC #verificar N'REC-33: recepcion no cancela una gratuita (51017)', @ok, N'no fallo';
END TRY
BEGIN CATCH
    SET @ok = CASE WHEN ERROR_NUMBER() = 51017 THEN 1 ELSE 0 END;
    EXEC #verificar N'REC-33: recepcion no cancela una gratuita (51017)', @ok, N'otro error';
END CATCH;
DECLARE @cancel TABLE (folio varchar(20), status nvarchar(100), refundPercent decimal(5,2), refundAmount decimal(12,2), refundState varchar(12));
INSERT INTO @cancel EXEC dbo.usp_cancelar_cita_con_referencia @folio = @free_c, @id_paciente = @pc, @id_cuenta_actor = @cc, @fecha_referencia = @r;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM @cancel WHERE refundAmount = 0 AND refundState IS NULL)
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @free_c_id) = 4
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @free_c_id) THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: el paciente cancela la gratuita y no hay reembolso (nada se pago)', @ok, N'hubo reembolso o no se cancelo';
DECLARE @x37 datetime2(3) = DATEADD(day, 16, @s0);
EXEC #agendar N'D-80: cancelada la gratuita se pierde el beneficio; no hay otra (51221)', @fc, @d1, @x37, @r, @cc, 51221;

-- ===== Lecturas del beneficio xd
EXEC #leer N'Lectura: el paciente ve su beneficio disponible con la fecha limite', @c17, @p17, @r, 0;
-- @p17 ya uso el suyo con recepcion: la lectura lo muestra como usado, con la gratuita ligada xd
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f17 AND state = 'used' AND freeFolio IS NOT NULL AND reason = 'no_show' AND deadline = DATEADD(hour, 48, DATEADD(minute, 15, @orig_viejo))) THEN 1 ELSE 0 END;
EXEC #verificar N'Lectura: un beneficio ya agendado sale used con el folio de la gratuita y el plazo de inicio + 15 min + 48 h', @ok, N'fila distinta';
DECLARE @p22 int, @c22 int, @o22 int, @f22 varchar(20);
EXEC #nuevo_orig @run, 22, 7, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p22 OUTPUT, @c22 OUTPUT, @o22 OUTPUT, @f22 OUTPUT;
EXEC #leer N'Lectura: un beneficio sin usar', @c22, @p22, @r, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #ben) = 1 AND EXISTS (SELECT 1 FROM #ben WHERE folio = @f22 AND state = 'available' AND freeFolio IS NULL AND originalDoctorId = @d1 AND specialtyId = @mge AND patientId = @p22) THEN 1 ELSE 0 END;
EXEC #verificar N'Lectura: available, con el medico original para preseleccionarlo, la especialidad y el paciente', @ok, N'fila distinta';
DECLARE @x38 datetime2(3) = DATEADD(minute, 1, DATEADD(hour, 48, DATEADD(minute, 15, @orig_viejo)));
EXEC #leer N'Lectura: pasado el plazo sale expired', @c22, @p22, @x38, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f22 AND state = 'expired') THEN 1 ELSE 0 END;
EXEC #verificar N'Lectura: expired una vez pasadas las 48 horas', @ok, N'fila distinta';
DECLARE @x39 datetime2(3) = DATEADD(hour, -40, @r);
EXEC #leer N'Lectura: el seguimiento incompleto abierto sale con la apertura y 48 horas', @c12, @p12, @x39, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f12 AND reason = 'incomplete_consultation' AND state = 'available'
                            AND openedAt = DATEADD(millisecond, -1, DATEADD(hour, -48, @r)) AND deadline = DATEADD(millisecond, -1, @r)) THEN 1 ELSE 0 END;
EXEC #verificar N'Lectura: seguimiento available con openedAt del caso y deadline +48 h', @ok, N'fila distinta';
EXEC #leer N'Lectura: reembolso elegido', @c13, @p13, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f13 AND state = 'refund_chosen') THEN 1 ELSE 0 END;
EXEC #verificar N'Lectura: el caso con reembolso elegido sale refund_chosen', @ok, N'fila distinta';
EXEC #leer N'Lectura: gratuita cancelada', @cc, @pc, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @fc AND state = 'forfeited' AND freeFolio = @free_c) THEN 1 ELSE 0 END;
EXEC #verificar N'Lectura: la gratuita cancelada deja el beneficio forfeited', @ok, N'fila distinta';
EXEC #leer N'Lectura: la gratuita que termino en No acudio no aparece como beneficio propio', @c1, @p1, @r, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #ben) = 1 AND EXISTS (SELECT 1 FROM #ben WHERE folio = @f1 AND state = 'used') AND NOT EXISTS (SELECT 1 FROM #ben WHERE folio = @free1) THEN 1 ELSE 0 END;
EXEC #verificar N'Lectura: solo la original sale en la lista de ese paciente', @ok, N'filas distintas';
EXEC #leer N'Lectura: recepcion lee los beneficios de un paciente', @rec, @p22, @r, 0;
EXEC #leer N'Lectura: otra cuenta no lee los beneficios del paciente (51082)', @c1, @p22, @r, 51082;
EXEC #leer N'Lectura: sin cuenta (51009)', NULL, @p22, @r, 51009;
EXEC #leer N'Lectura: el tutor lee los beneficios del menor', @tut, @p20, @r, 0;


-- ===== Revision independiente: ventana clinica bajo demanda, tutor de un adulto y gratuita en estado 8 xd
-- (1) Consulta con llegada, sin receta, pasada de 24 h y sin barrido: la lectura no escribe; el agendado abre el caso en el acto (D-57, Q-8) y agenda el seguimiento
DECLARE @p25 int, @c25 int, @o25 int, @f25 varchar(20), @antes int;
DECLARE @inicio25 datetime2(3) = DATEADD(day, -3, @r);
EXEC #nuevo_orig @run, 25, 2, @inicio25, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p25 OUTPUT, @c25 OUTPUT, @o25 OUTPUT, @f25 OUTPUT;
INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad) VALUES (@o25, @rec, DATEADD(minute, -5, @inicio25), 'ine');
EXEC #leer N'Ventana clinica: la lectura no abre casos (no escribe); el beneficio aun no se ve', @c25, @p25, @r, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #ben) AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @o25) = 2
                AND NOT EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @o25) THEN 1 ELSE 0 END;
EXEC #verificar N'Ventana clinica: tras la lectura la cita sigue en estado 2 y sin caso', @ok, N'la lectura escribio';
DECLARE @x_v1 datetime2(3) = DATEADD(day, 21, @s0);
EXEC #agendar N'Ventana clinica: el agendado abre el caso por la ventana de 24 h vencida y agenda el seguimiento', @f25, @d1, @x_v1, @r, @c25, 0;
SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @o25) = 8
                AND EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta WHERE id_cita = @o25 AND tipo_declara = 'system' AND fecha_apertura = @r AND eleccion_paciente = 'follow_up' AND estado_caso = 'closed')
                AND EXISTS (SELECT 1 FROM dbo.reemplazo_cita WHERE id_cita_reemplazada = @o25 AND motivo_reemplazo = 'incomplete_consultation') THEN 1 ELSE 0 END;
EXEC #verificar N'Ventana clinica: la original queda en estado 8, el caso abierto por el sistema en @ref y cerrado con follow_up', @ok, N'caso distinto';

-- (2) Tutor de un paciente adulto: la lista no le ofrece agendar (canBook 0) y el agendado da 51019; el tutor de un menor, el propio paciente y recepcion si pueden
DECLARE @p26 int, @c26 int, @o26 int, @f26 varchar(20), @tut26 int;
EXEC #nuevo_orig @run, 26, 7, @orig_viejo, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p26 OUTPUT, @c26 OUTPUT, @o26 OUTPUT, @f26 OUTPUT;
EXEC #mk_tutor 'trg26', @run, @p26, @rec, @tut26 OUTPUT;
EXEC #leer N'Tutor de un adulto: puede leer los beneficios (D-67)', @tut26, @p26, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f26 AND state = 'available' AND canBook = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'Tutor de un adulto: la lista trae canBook 0', @ok, N'canBook distinto';
DECLARE @x_t1 datetime2(3) = DATEADD(day, 22, @s0);
EXEC #agendar N'Tutor de un adulto: el agendado le da 51019', @f26, @d1, @x_t1, @r, @tut26, 51019;
EXEC #leer N'El propio paciente adulto: canBook 1', @c26, @p26, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f26 AND canBook = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'El propio paciente adulto lee canBook 1', @ok, N'canBook distinto';
EXEC #leer N'Recepcion lee los beneficios del adulto', @rec, @p26, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f26 AND canBook = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Recepcion lee canBook 1', @ok, N'canBook distinto';
DECLARE @p27 int, @c27 int, @o27 int, @f27 varchar(20), @tut27 int;
EXEC #nuevo_orig @run, 27, 7, @orig_viejo, @d1, @mge, @r1, @rec, '2018-06-01', NULL, NULL, NULL, @p27 OUTPUT, @c27 OUTPUT, @o27 OUTPUT, @f27 OUTPUT;
EXEC #mk_tutor 'trg27', @run, @p27, @rec, @tut27 OUTPUT;
EXEC #leer N'Tutor de un menor: lee los beneficios', @tut27, @p27, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f27 AND state = 'available' AND canBook = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Tutor de un menor: canBook 1', @ok, N'canBook distinto';
EXEC #leer N'Un beneficio ya usado trae canBook 0', @c1, @p1, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ben WHERE folio = @f1 AND state = 'used' AND canBook = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'canBook es 0 si el beneficio no esta available', @ok, N'canBook distinto';

-- (4) Una gratuita (reemplazo) que termina en estado 8 con su propio caso no da otra: 51220 y no aparece en la lista
DECLARE @caso_g int;
UPDATE dbo.cita SET id_estado_cita = 8 WHERE id_cita = @free10_id;
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada)
VALUES (@free10_id, NULL, 'receptionist', @rec, @r, N'Prueba: la gratuita termina incompleta', 'none');
DECLARE @x_g1 datetime2(3) = DATEADD(day, 23, @s0);
EXEC #agendar N'D-80: una gratuita en estado 8 con su caso no da otra gratuita (51220)', @free10, @d1, @x_g1, @r, @c10, 51220;
EXEC #leer N'La gratuita en estado 8 no aparece como beneficio propio', @c10, @p10, @r, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #ben WHERE folio = @free10) AND EXISTS (SELECT 1 FROM #ben WHERE folio = @f10) THEN 1 ELSE 0 END;
EXEC #verificar N'fn_beneficios_gratuitos: la gratuita en estado 8 esta ausente y solo queda su original', @ok, N'aparece';

-- ===== Un rechazo no escribe nada xd
EXEC #huella @sfx, @h1 OUTPUT;
DECLARE @x40 datetime2(3) = DATEADD(day, 20, @s0);
EXEC #agendar N'Un rechazo por plazo (51222) no escribe nada', @f9, @d2, @x40, @r, @c9, 51222;
DECLARE @x41 datetime2(3) = DATEADD(day, 20, @s0);
EXEC #agendar N'Un rechazo por beneficio usado (51221) no escribe nada', @f1, @d2, @x41, @r, @c1, 51221;
DECLARE @x42 datetime2(3) = DATEADD(day, 15, @s0);
EXEC #agendar N'Un rechazo por traslape (51001) no escribe nada', @f22, @d1, @x42, @r, @c22, 51001;
EXEC #agendar N'Un rechazo por anticipacion (51003) no escribe nada', @f22, @d1, '2027-03-03T15:30:00', @r, @c22, 51003;
DECLARE @x43 datetime2(3) = DATEADD(day, 20, @s0);
EXEC #agendar N'Un rechazo por cuenta ajena (51019) no escribe nada', @f22, @d1, @x43, @r, @c1, 51019;
EXEC #huella @sfx, @h2 OUTPUT;
SET @ok = CASE WHEN @h1 = @h2 THEN 1 ELSE 0 END;
EXEC #verificar N'Huella: citas, reemplazos, casos, bitacora y lineas de los pacientes de la corrida no cambian tras los rechazos', @ok, N'la huella cambio';

-- ===== Permisos de la aplicacion (D-51): solo los envoltorios xd
EXEC #como_app N'D-51: la aplicacion ejecuta la lectura del paciente', N'EXEC dbo.usp_listar_beneficios_gratuitos @id_cuenta_actor = -1, @id_paciente = -1', 51082;
EXEC #como_app N'D-51: la aplicacion no ejecuta el agendado interno', N'EXEC dbo.usp_agendar_cita_gratuita_con_referencia @folio_original = ''CIT-2027-000001'', @id_doctor = 1, @fecha_inicio_utc = ''2027-03-05T16:00:00'', @id_cuenta_agenda = 1', 229;
EXEC #como_app N'D-51: la aplicacion no ejecuta la lectura interna', N'EXEC dbo.usp_listar_beneficios_gratuitos_con_referencia @id_cuenta_actor = 1, @id_paciente = 1', 229;
EXEC #como_app N'D-51: la aplicacion no lee la funcion de beneficios', N'SELECT * FROM dbo.fn_beneficios_gratuitos(1, SYSUTCDATETIME())', 229;
EXEC #como_app N'D-51: la aplicacion no inserta en reemplazo_cita', N'INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo) VALUES (1, 2, ''no_show'')', 229;
EXEC #como_app N'D-51: la aplicacion no modifica el caso de seguimiento', N'UPDATE dbo.caso_seguimiento_consulta SET estado_caso = ''closed''', 229;
EXEC #como_app N'D-51: la aplicacion no inserta citas', N'INSERT INTO dbo.cita (folio) VALUES (''x'')', 229;

-- ===== Envoltorios con el reloj real xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @piso datetime2(3) = DATEADD(minute, (DATEDIFF(minute, '2000-01-01', @ahora) / 30) * 30, CAST('2000-01-01' AS datetime2(3)));
DECLARE @orig_real datetime2(3) = DATEADD(hour, -3, @piso);
DECLARE @nuevo_real datetimeoffset(3) = TODATETIMEOFFSET(DATEADD(hour, 16, DATEADD(day, 8, CAST(CAST(@ahora AS date) AS datetime2(3)))), '+00:00');
DECLARE @p23 int, @c23 int, @o23 int, @f23 varchar(20), @p24 int, @c24 int, @o24 int, @f24 varchar(20);
EXEC #nuevo_orig @run, 23, 7, @orig_real, @d1, @mge, @r1, @rec, NULL, NULL, NULL, NULL, @p23 OUTPUT, @c23 OUTPUT, @o23 OUTPUT, @f23 OUTPUT;
EXEC #nuevo_orig @run, 24, 7, @orig_real, @d2, @mge, @r2, @rec, NULL, NULL, NULL, NULL, @p24 OUTPUT, @c24 OUTPUT, @o24 OUTPUT, @f24 OUTPUT;
DECLARE @sql nvarchar(max);
SET @sql = N'EXEC dbo.usp_agendar_cita_gratuita @id_cuenta_actor = ' + CAST(@c1 AS nvarchar(12)) + N', @folio_original = ''' + @f23 + N''', @id_doctor = ' + CAST(@d1 AS nvarchar(12)) + N', @fecha_inicio = ''' + CONVERT(nvarchar(40), @nuevo_real, 127) + N'''';
EXEC #intentar N'Envoltorio del paciente: la cuenta de otro paciente da 51019', @sql, 51019;
SET @sql = N'EXEC dbo.usp_agendar_cita_gratuita @id_cuenta_actor = ' + CAST(@c23 AS nvarchar(12)) + N', @folio_original = ''' + @f23 + N''', @id_doctor = ' + CAST(@d1 AS nvarchar(12)) + N', @fecha_inicio = ''' + CONVERT(nvarchar(40), @nuevo_real, 127) + N'''';
EXEC #intentar N'Envoltorio del paciente: agenda con el reloj real (el paciente de la sesion)', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS rp JOIN dbo.cita AS c ON c.id_cita = rp.id_reemplazo_cita
                            WHERE rp.id_cita_reemplazada = @o23 AND c.id_estado_cita = 2 AND c.precio = 0 AND c.id_cuenta_agenda = @c23 AND c.id_doctor = @d1) THEN 1 ELSE 0 END;
EXEC #verificar N'Envoltorio del paciente: la cita gratuita quedo ligada a la original', @ok, N'sin cita';
EXEC #intentar N'Envoltorio del paciente: la segunda vez da 51221', @sql, 51221;
SET @sql = N'EXEC dbo.usp_agendar_cita_gratuita @id_cuenta_actor = ' + CAST(@c23 AS nvarchar(12)) + N', @folio_original = NULL, @id_doctor = 1, @fecha_inicio = ''2027-03-05T16:00:00+00:00''';
EXEC #intentar N'Envoltorio del paciente: sin folio da 51009', @sql, 51009;
DECLARE @ident varchar(20) = (SELECT TOP (1) cu.identificador_institucional FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                              WHERE r.codigo = 'receptionist' AND cu.activo = 1 AND cu.identificador_institucional IS NOT NULL ORDER BY cu.id_cuenta_usuario);
SET @sql = N'EXEC dbo.usp_agendar_cita_gratuita_recepcion @identificador_recepcion = ''' + ISNULL(@ident, 'x') + N''', @folio_original = ''' + @f24 + N''', @id_doctor = ' + CAST(@d2 AS nvarchar(12)) + N', @fecha_inicio = ''' + CONVERT(nvarchar(40), @nuevo_real, 127) + N'''';
EXEC #intentar N'Envoltorio de recepcion: agenda a nombre del paciente con la recepcionista de la sesion', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS rp JOIN dbo.cita AS c ON c.id_cita = rp.id_reemplazo_cita JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = c.id_cuenta_agenda
                            WHERE rp.id_cita_reemplazada = @o24 AND cu.identificador_institucional = @ident) THEN 1 ELSE 0 END;
EXEC #verificar N'Envoltorio de recepcion: la cita queda agendada con la cuenta de la recepcionista', @ok, N'cuenta distinta';
SET @sql = N'EXEC dbo.usp_agendar_cita_gratuita_recepcion @identificador_recepcion = ''NOEXISTE'', @folio_original = ''' + @f24 + N''', @id_doctor = ' + CAST(@d2 AS nvarchar(12)) + N', @fecha_inicio = ''' + CONVERT(nvarchar(40), @nuevo_real, 127) + N'''';
EXEC #intentar N'Envoltorio de recepcion: una recepcionista desconocida da 51016', @sql, 51016;
SET @sql = N'EXEC dbo.usp_listar_beneficios_gratuitos @id_cuenta_actor = ' + CAST(@c23 AS nvarchar(12)) + N', @id_paciente = ' + CAST(@p23 AS nvarchar(12));
EXEC #intentar N'Lectura del paciente con el reloj real', @sql, 0;
SET @sql = N'EXEC dbo.usp_listar_beneficios_gratuitos @id_cuenta_actor = ' + CAST(@c1 AS nvarchar(12)) + N', @id_paciente = ' + CAST(@p23 AS nvarchar(12));
EXEC #intentar N'Lectura del paciente: la cuenta de otro paciente da 51082', @sql, 51082;
SET @sql = N'EXEC dbo.usp_listar_beneficios_gratuitos_recepcion @identificador_recepcion = ''' + ISNULL(@ident, 'x') + N''', @id_paciente = ' + CAST(@p23 AS nvarchar(12));
EXEC #intentar N'Lectura de recepcion con el identificador de la sesion', @sql, 0;

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
