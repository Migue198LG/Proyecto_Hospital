/*
  prueba_corte_identidad.sql xd
  Prueba autocontenida del corte de identidad de M1 (015_corte_identidad.sql; SPEC-009, paso 7; D-87 termina): los envoltorios usp_agendar_cita,
  usp_vista_previa_cancelacion y usp_cancelar_cita exigen la cuenta de la sesion y comprueban con dbo.fn_cuenta_puede_ver_paciente que puede ver al paciente. Un
  paciente no agenda ni cancela por otro, el tutor con vinculo activo si lo hace por su menor, y la aplicacion ya no llama a los puntos viejos (error 229). xd
  Crea sus propias filas con el prefijo 'PruebaCorte' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_corte_identidad.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. No desactiva disparadores ni
  restricciones ni borra filas. Los rechazos se demuestran con fotografias de las tablas de citas, bitacora, lineas de captura y reembolsos: no escriben nada xd
  El usuario de la aplicacion se busca como miembro de rol_portal_paciente; si no existe es una falla xd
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
CREATE TABLE #fotos (nombre varchar(30) NOT NULL PRIMARY KEY, citas int, estados bigint, bitacora int, lineas int, reembolsos int, huella bigint);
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

-- Ejecuta una sentencia con la sesion del dueno de la prueba y compara el error (0 = exito). Los resultados que devuelva la sentencia se descartan en el cliente xd
CREATE PROCEDURE #ejec @caso nvarchar(200), @sql nvarchar(max), @esperado int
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
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- La misma sentencia como el usuario de la aplicacion (el de #cfg) xd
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

-- Fotografia de las tablas que un rechazo no debe tocar (citas y su estado, bitacora de estados, lineas de captura, reembolsos) xd
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #fotos WHERE nombre = @nombre;
    INSERT INTO #fotos (nombre, citas, estados, bitacora, lineas, reembolsos, huella)
    SELECT @nombre, (SELECT COUNT(*) FROM dbo.cita), (SELECT SUM(CAST(id_estado_cita AS bigint)) FROM dbo.cita), (SELECT COUNT(*) FROM dbo.bitacora_estado_cita),
           (SELECT COUNT(*) FROM dbo.linea_captura), (SELECT COUNT(*) FROM dbo.solicitud_reembolso),
           (SELECT SUM(CAST(id_cita AS bigint) * id_estado_cita + ISNULL(DATEDIFF(second, '2020-01-01', fecha_cancelacion), 0)) FROM dbo.cita);
END;
GO
CREATE PROCEDURE #igual @caso nvarchar(200), @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ok bit = CASE WHEN EXISTS (
        SELECT 1 FROM #fotos AS f
        WHERE f.nombre = @nombre
          AND f.citas = (SELECT COUNT(*) FROM dbo.cita) AND f.estados = (SELECT SUM(CAST(id_estado_cita AS bigint)) FROM dbo.cita)
          AND f.bitacora = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) AND f.lineas = (SELECT COUNT(*) FROM dbo.linea_captura)
          AND f.reembolsos = (SELECT COUNT(*) FROM dbo.solicitud_reembolso)
          AND f.huella = (SELECT SUM(CAST(id_cita AS bigint) * id_estado_cita + ISNULL(DATEDIFF(second, '2020-01-01', fecha_cancelacion), 0)) FROM dbo.cita)) THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @ok, N'el rechazo cambio citas, bitacora, lineas de captura o reembolsos';
END;
GO

-- Paciente de prueba, con cuenta propia si @cuenta = 1 (correo y CURP unicos de la corrida) xd
CREATE PROCEDURE #paciente @run int, @n int, @nac date, @cuenta bit, @pac int OUTPUT, @cta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn varchar(3) = CAST(@n AS varchar(3)), @nn2 varchar(2) = RIGHT('0' + CAST(@n AS varchar(3)), 2);
    SET @cta = NULL;
    IF @cuenta = 1
    BEGIN
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
        VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'co' + CAST(@run AS varchar(4)) + '-' + @nn + '@prueba.local', 'x');
        SET @cta = SCOPE_IDENTITY();
    END;
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
    VALUES (@cta, N'Prueba', N'PruebaCorteP' + @nn + N'x' + CAST(@run AS varchar(4)), @nac,
            CASE WHEN @cuenta = 1 THEN 'PRUC' + CAST(@run AS char(4)) + @nn2 + 'HABCDEA0' END);
    SET @pac = SCOPE_IDENTITY();
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
WHILE EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso LIKE 'co' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @adulto date = '1990-01-01', @menor date = DATEADD(year, -8, CAST(SYSUTCDATETIME() AS date));
DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @e_ped smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'PED');

-- Doctores con agenda de los datos de prueba: uno de medicina general (adultos) y uno de pediatria (menores). Se usa el primer horario de cada dia, para que
-- las citas de la prueba no se traslapen xd
DECLARE @dg int = (SELECT TOP (1) d.id_doctor FROM dbo.doctor AS d JOIN dbo.empleado AS em ON em.id_empleado = d.id_doctor
                   WHERE d.id_especialidad = @e_mge AND d.activo = 1 AND em.activo = 1
                     AND (SELECT COUNT(DISTINCT CAST(h.fecha_inicio AS date)) FROM dbo.fn_horarios_doctor(d.id_doctor, DATEADD(hour, 48, @ahora), DATEADD(day, 80, @ahora), @ahora) AS h) >= 8
                   ORDER BY d.id_doctor);
DECLARE @dp int = (SELECT TOP (1) d.id_doctor FROM dbo.doctor AS d JOIN dbo.empleado AS em ON em.id_empleado = d.id_doctor
                   WHERE d.id_especialidad = @e_ped AND d.activo = 1 AND em.activo = 1
                     AND (SELECT COUNT(DISTINCT CAST(h.fecha_inicio AS date)) FROM dbo.fn_horarios_doctor(d.id_doctor, DATEADD(hour, 48, @ahora), DATEADD(day, 80, @ahora), @ahora) AS h) >= 8
                   ORDER BY d.id_doctor);
DECLARE @slots_g TABLE (n int PRIMARY KEY, inicio datetime2(3) NOT NULL);
DECLARE @slots_p TABLE (n int PRIMARY KEY, inicio datetime2(3) NOT NULL);
INSERT INTO @slots_g (n, inicio)
SELECT ROW_NUMBER() OVER (ORDER BY x.dia), x.inicio FROM (SELECT CAST(h.fecha_inicio AS date) AS dia, MIN(h.fecha_inicio) AS inicio
    FROM dbo.fn_horarios_doctor(@dg, DATEADD(hour, 48, @ahora), DATEADD(day, 80, @ahora), @ahora) AS h GROUP BY CAST(h.fecha_inicio AS date)) AS x;
INSERT INTO @slots_p (n, inicio)
SELECT ROW_NUMBER() OVER (ORDER BY x.dia), x.inicio FROM (SELECT CAST(h.fecha_inicio AS date) AS dia, MIN(h.fecha_inicio) AS inicio
    FROM dbo.fn_horarios_doctor(@dp, DATEADD(hour, 48, @ahora), DATEADD(day, 80, @ahora), @ahora) AS h GROUP BY CAST(h.fecha_inicio AS date)) AS x;

DECLARE @ok bit;
SET @ok = CASE WHEN @dg IS NOT NULL AND @dp IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Infraestructura: hay un doctor de medicina general y uno de pediatria con agenda en los datos de prueba', @ok, N'faltan doctores con agenda';

-- Cuentas y pacientes: A y B adultos con cuenta propia; M un menor sin cuenta con el tutor T (cuenta propia) y vinculo activo; M2 un menor con el vinculo inactivo;
-- AT un adulto con el vinculo activo del mismo tutor; la recepcionista y el doctor de los datos de prueba xd
DECLARE @pa int, @ca int, @pb int, @cb int, @pm int, @cm int, @pm2 int, @cm2 int, @pat int, @cat int, @pad int, @cad int;
EXEC #paciente @run, 1, @adulto, 1, @pa OUTPUT, @ca OUTPUT;
EXEC #paciente @run, 2, @adulto, 1, @pb OUTPUT, @cb OUTPUT;
EXEC #paciente @run, 3, @menor, 0, @pm OUTPUT, @cm OUTPUT;
EXEC #paciente @run, 4, @menor, 0, @pm2 OUTPUT, @cm2 OUTPUT;
EXEC #paciente @run, 5, @adulto, 0, @pat OUTPUT, @cat OUTPUT;
EXEC #paciente @run, 6, @adulto, 1, @pad OUTPUT, @cad OUTPUT; -- adulto con cuenta propia y vinculo activo del tutor T (revision final) xd
DECLARE @cta_t int, @tut int;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'co' + CAST(@run AS varchar(4)) + '-tutor@prueba.local', 'x');
SET @cta_t = SCOPE_IDENTITY();
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento) VALUES (@cta_t, N'Prueba', N'PruebaCorteT' + CAST(@run AS nvarchar(4)), '1980-03-03');
SET @tut = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pm, @tut, N'Madre', @cta_t);
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pat, @tut, N'Madre', @cta_t);
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pad, @tut, N'Madre', @cta_t);
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula, activo, fecha_desvinculacion, id_cuenta_desvincula, motivo_fin)
VALUES (@pm2, @tut, N'Madre', @cta_t, 0, DATEADD(second, 1, SYSUTCDATETIME()), @cta_t, 'unlinked');
DECLARE @rec int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol WHERE ro.codigo = 'receptionist' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
DECLARE @med int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol WHERE ro.codigo = 'doctor' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
SET @ok = CASE WHEN @rec IS NOT NULL AND @med IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Infraestructura: hay una cuenta de recepcion y una de doctor en los datos de prueba', @ok, N'faltan cuentas de personal';

DECLARE @s nvarchar(max), @e int, @f1 varchar(20), @f2 varchar(20), @f3 varchar(20), @inicio datetime2(3);
DECLARE @bk TABLE (folio varchar(20), status nvarchar(100), paymentReference char(20), paymentDeadline datetime2(3), price decimal(12,2));

-- ===== Agendar: la cuenta de la sesion agenda por su paciente y nada mas xd
SET @inicio = (SELECT inicio FROM @slots_g WHERE n = 1);
INSERT INTO @bk EXEC dbo.usp_agendar_cita @id_cuenta_actor = @ca, @id_paciente = @pa, @id_doctor = @dg, @id_especialidad = @e_mge, @fecha_inicio = @inicio;
SET @f1 = (SELECT TOP (1) folio FROM @bk);
SET @ok = CASE WHEN @f1 IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.cita WHERE folio = @f1 AND id_paciente = @pa AND id_cuenta_agenda = @ca AND id_estado_cita = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Agendar: el paciente con cuenta agenda su propia cita y queda la cuenta como quien agenda', @ok, N'no se creo la cita';

EXEC #foto 'agendar1';
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @ca, N', @id_paciente = ', @pb, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''',
                CONVERT(varchar(30), (SELECT inicio FROM @slots_g WHERE n = 2), 126), N'+00:00'';');
EXEC #ejec N'Agendar: un paciente no agenda por otro paciente adulto (51009)', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @ca, N', @id_paciente = ', @pm, N', @id_doctor = ', @dp, N', @id_especialidad = ', @e_ped, N', @fecha_inicio = ''',
                CONVERT(varchar(30), (SELECT inicio FROM @slots_p WHERE n = 1), 126), N'+00:00'';');
EXEC #ejec N'Agendar: un paciente sin vinculo no agenda por un menor ajeno (51009)', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = NULL, @id_paciente = ', @pa, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''',
                CONVERT(varchar(30), (SELECT inicio FROM @slots_g WHERE n = 2), 126), N'+00:00'';');
EXEC #ejec N'Agendar: sin cuenta de la sesion da 51009', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @rec, N', @id_paciente = ', @pa, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''',
                CONVERT(varchar(30), (SELECT inicio FROM @slots_g WHERE n = 2), 126), N'+00:00'';');
EXEC #ejec N'Agendar: la cuenta de recepcion no usa este envoltorio (51009)', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @med, N', @id_paciente = ', @pa, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''',
                CONVERT(varchar(30), (SELECT inicio FROM @slots_g WHERE n = 2), 126), N'+00:00'';');
EXEC #ejec N'Agendar: la cuenta de un doctor no agenda por un paciente (51009)', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @cb, N', @id_paciente = NULL, @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''',
                CONVERT(varchar(30), (SELECT inicio FROM @slots_g WHERE n = 2), 126), N'+00:00'';');
EXEC #ejec N'Agendar: sin paciente da 51009', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @cta_t, N', @id_paciente = ', @pm2, N', @id_doctor = ', @dp, N', @id_especialidad = ', @e_ped, N', @fecha_inicio = ''',
                CONVERT(varchar(30), (SELECT inicio FROM @slots_p WHERE n = 1), 126), N'+00:00'';');
EXEC #ejec N'Agendar: el tutor con el vinculo inactivo no agenda por el menor (51009)', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @cta_t, N', @id_paciente = ', @pat, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''',
                CONVERT(varchar(30), (SELECT inicio FROM @slots_g WHERE n = 3), 126), N'+00:00'';');
EXEC #ejec N'Agendar: el tutor no agenda por un paciente de 18 anos o mas aunque el vinculo siga activo (51009, la regla de reserva del interno)', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @ca, N', @id_paciente = ', @pa, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = NULL;');
EXEC #ejec N'Agendar: sin fecha de inicio da 51009', @s, 51009;
EXEC #igual N'Agendar: ninguno de los rechazos escribio una cita, una bitacora, una linea de captura ni un reembolso', 'agendar1';

DELETE FROM @bk;
SET @inicio = (SELECT inicio FROM @slots_p WHERE n = 1);
INSERT INTO @bk EXEC dbo.usp_agendar_cita @id_cuenta_actor = @cta_t, @id_paciente = @pm, @id_doctor = @dp, @id_especialidad = @e_ped, @fecha_inicio = @inicio;
SET @f2 = (SELECT TOP (1) folio FROM @bk);
SET @ok = CASE WHEN @f2 IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.cita WHERE folio = @f2 AND id_paciente = @pm AND id_cuenta_agenda = @cta_t AND id_estado_cita = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Agendar: el tutor con vinculo activo agenda por su menor y queda su cuenta como quien agenda', @ok, N'no se creo la cita del menor';

DELETE FROM @bk;
SET @inicio = (SELECT inicio FROM @slots_g WHERE n = 2);
INSERT INTO @bk EXEC dbo.usp_agendar_cita @id_cuenta_actor = @cb, @id_paciente = @pb, @id_doctor = @dg, @id_especialidad = @e_mge, @fecha_inicio = @inicio;
SET @f3 = (SELECT TOP (1) folio FROM @bk);
SET @ok = CASE WHEN @f3 IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.cita WHERE folio = @f3 AND id_paciente = @pb AND id_cuenta_agenda = @cb) THEN 1 ELSE 0 END;
EXEC #verificar N'Agendar: el otro paciente agenda la suya (cita de B para las pruebas siguientes)', @ok, N'no se creo la cita de B';

-- ===== Vista previa de la cancelacion xd
EXEC #foto 'previa';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = @ca, @folio = @f1, @id_paciente = @pa; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: el paciente ve la de su propia cita', @ok, N'sin fila o con error';
SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = ', @ca, N', @folio = ''', @f3, N''', @id_paciente = ', @pb, N';');
EXEC #ejec N'Vista previa: un paciente no ve la cancelacion de otro, ni con el paciente de la cita (51019)', @s, 51019;
SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = ', @ca, N', @folio = ''', @f3, N''', @id_paciente = ', @pa, N';');
EXEC #ejec N'Vista previa: ni con su propio paciente y el folio de otro (51019)', @s, 51019;
SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = ', @ca, N', @folio = ''', @f2, N''', @id_paciente = ', @pm, N';');
EXEC #ejec N'Vista previa: el paciente sin vinculo no ve la del menor ajeno (51019)', @s, 51019;
SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = ', @rec, N', @folio = ''', @f1, N''', @id_paciente = ', @pa, N';');
EXEC #ejec N'Vista previa: la cuenta de recepcion no usa este envoltorio (51019)', @s, 51019;
SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = NULL, @folio = ''', @f1, N''', @id_paciente = ', @pa, N';');
EXEC #ejec N'Vista previa: sin cuenta de la sesion da 51009', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = ', @ca, N', @folio = ''', @f1, N''', @id_paciente = NULL;');
EXEC #ejec N'Vista previa: sin paciente da 51009', @s, 51009;
SET @e = 0;
BEGIN TRY EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = @cta_t, @folio = @f2, @id_paciente = @pm; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: el tutor con vinculo activo ve la de su menor', @ok, N'sin fila o con error';
EXEC #igual N'Vista previa: ninguna llamada escribio una cita, una bitacora, una linea de captura ni un reembolso', 'previa';

-- ===== Vista previa y cancelacion del tutor de un adulto con cuenta propia (revision final): el tutor no la cancela, asi que la vista previa no la ofrece xd
DECLARE @fad varchar(20);
DELETE FROM @bk;
SET @inicio = (SELECT inicio FROM @slots_g WHERE n = 5);
INSERT INTO @bk EXEC dbo.usp_agendar_cita @id_cuenta_actor = @cad, @id_paciente = @pad, @id_doctor = @dg, @id_especialidad = @e_mge, @fecha_inicio = @inicio;
SET @fad = (SELECT TOP (1) folio FROM @bk);
SET @ok = CASE WHEN @fad IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa adulto: el adulto con cuenta propia agenda su cita (base de los casos del tutor)', @ok, N'no se creo la cita';
CREATE TABLE #vp (folio varchar(20), status nvarchar(100), cancelable bit, reason nvarchar(120), startAt datetime2(3), paidAmount decimal(12,2), refundable bit, currentPercent decimal(5,2), estimatedRefund decimal(12,2));
DECLARE @cn bit, @cn_t bit, @rz nvarchar(120);
INSERT INTO #vp EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @fad, @id_paciente = @pad, @fecha_referencia = NULL, @conjunto = 1, @id_cuenta_actor = @cad;
SET @cn = (SELECT TOP (1) cancelable FROM #vp);
DELETE FROM #vp;
INSERT INTO #vp EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @fad, @id_paciente = @pad, @fecha_referencia = NULL, @conjunto = 1, @id_cuenta_actor = @cta_t;
SELECT @cn_t = cancelable, @rz = reason FROM #vp;
SET @ok = CASE WHEN @cn = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa adulto: la cuenta propia del adulto ve cancelable = 1', @ok, N'no es cancelable para su dueno';
SET @ok = CASE WHEN @cn_t = 0 AND @rz IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa adulto: el tutor con vinculo activo de un adulto con cuenta propia ve cancelable = 0 con motivo', @ok, N'sigue ofreciendo la cancelacion';
EXEC #foto 'tutor_adulto';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = @cta_t, @folio = @fad, @id_paciente = @pad; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa adulto: el envoltorio responde al tutor sin error (la vista previa es de lectura)', @ok, N'error en el envoltorio';
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @cta_t, N', @folio = ''', @fad, N''', @id_paciente = ', @pad, N';');
EXEC #ejec N'Cancelar adulto: el tutor de un adulto con cuenta propia no cancela (51021)', @s, 51021;
EXEC #igual N'Cancelar adulto: la vista previa y el rechazo del tutor no escribieron nada', 'tutor_adulto';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE folio = @fad AND id_estado_cita = 1 AND fecha_cancelacion IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Cancelar adulto: la cita del adulto sigue en estado 1', @ok, N'la cita cambio';
DROP TABLE #vp;

-- ===== Cancelar xd
EXEC #foto 'cancelar1';
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @ca, N', @folio = ''', @f3, N''', @id_paciente = ', @pb, N';');
EXEC #ejec N'Cancelar: un paciente no cancela la cita de otro paciente (51021)', @s, 51021;
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @cb, N', @folio = ''', @f1, N''', @id_paciente = ', @pb, N';');
EXEC #ejec N'Cancelar: ni con su propio paciente y el folio de otro (51019)', @s, 51019;
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @ca, N', @folio = ''', @f2, N''', @id_paciente = ', @pm, N';');
EXEC #ejec N'Cancelar: el paciente sin vinculo no cancela la cita de un menor ajeno (51021)', @s, 51021;
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @rec, N', @folio = ''', @f1, N''', @id_paciente = ', @pa, N';');
EXEC #ejec N'Cancelar: la cuenta de recepcion no usa este envoltorio (51021)', @s, 51021;
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @med, N', @folio = ''', @f1, N''', @id_paciente = ', @pa, N';');
EXEC #ejec N'Cancelar: la cuenta de un doctor no cancela (51021)', @s, 51021;
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = NULL, @folio = ''', @f1, N''', @id_paciente = ', @pa, N';');
EXEC #ejec N'Cancelar: sin cuenta de la sesion da 51009', @s, 51009;
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @cta_t, N', @folio = ''', @f1, N''', @id_paciente = ', @pa, N';');
EXEC #ejec N'Cancelar: el tutor de otros pacientes no cancela la cita de un adulto sin vinculo (51021)', @s, 51021;
SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @cta_t, N', @folio = ''', @f2, N''', @id_paciente = ', @pm2, N';');
EXEC #ejec N'Cancelar: el tutor con el vinculo inactivo no cancela por ese menor (51021)', @s, 51021;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.cita WHERE folio IN (@f1, @f2, @f3) AND id_estado_cita = 1 AND fecha_cancelacion IS NULL) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'Cancelar: las tres citas siguen en estado 1 despues de los rechazos', @ok, N'una cita cambio';
EXEC #igual N'Cancelar: ninguno de los rechazos escribio una cita, una bitacora, una linea de captura ni un reembolso', 'cancelar1';

DECLARE @cx TABLE (folio varchar(20), status nvarchar(100), refundPercent decimal(5,2), refundAmount decimal(12,2), refundState nvarchar(40));
SET @e = 0;
BEGIN TRY INSERT INTO @cx EXEC dbo.usp_cancelar_cita @id_cuenta_actor = @cta_t, @folio = @f2, @id_paciente = @pm; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 0 AND EXISTS (SELECT 1 FROM @cx WHERE folio = @f2)
               AND EXISTS (SELECT 1 FROM dbo.cita WHERE folio = @f2 AND id_estado_cita = 4)
               AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita
                           WHERE c.folio = @f2 AND b.id_estado_cita_nuevo = 4 AND b.id_cuenta_actor = @cta_t) THEN 1 ELSE 0 END;
SET @s = CONCAT(N'cancelar tutor: error ', @e, N' estado ', (SELECT id_estado_cita FROM dbo.cita WHERE folio = @f2));
EXEC #verificar N'Cancelar: el tutor con vinculo activo cancela la cita de su menor y queda su cuenta en la bitacora', @ok, @s;
DELETE FROM @cx;
SET @e = 0;
BEGIN TRY INSERT INTO @cx EXEC dbo.usp_cancelar_cita @id_cuenta_actor = @ca, @folio = @f1, @id_paciente = @pa; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 0 AND EXISTS (SELECT 1 FROM dbo.cita WHERE folio = @f1 AND id_estado_cita = 4)
               AND EXISTS (SELECT 1 FROM dbo.cita WHERE folio = @f3 AND id_estado_cita = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Cancelar: el paciente cancela la suya y la de B no cambia', @ok, N'no cancelo o toco la de B';

-- ===== Permisos: la aplicacion usa los tres envoltorios con actor y ya no llega a los puntos viejos xd
INSERT INTO #cfg (usuario)
SELECT TOP (1) m.name
FROM sys.database_role_members AS rm
JOIN sys.database_principals AS ro ON ro.principal_id = rm.role_principal_id AND ro.name = N'rol_portal_paciente'
JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id AND m.type = 'S'
ORDER BY m.name;
IF EXISTS (SELECT 1 FROM #cfg WHERE usuario IS NOT NULL)
BEGIN
    EXEC #foto 'app1';
    SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @ca, N', @id_paciente = ', @pb, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''',
                    CONVERT(varchar(30), (SELECT inicio FROM @slots_g WHERE n = 4), 126), N'+00:00'';');
    EXEC #como_app N'Aplicacion: agendar por otro paciente da 51009, no 229', @s, 51009;
    SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = ', @ca, N', @folio = ''', @f3, N''', @id_paciente = ', @pb, N';');
    EXEC #como_app N'Aplicacion: la vista previa de la cita de otro da 51019, no 229', @s, 51019;
    SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @ca, N', @folio = ''', @f3, N''', @id_paciente = ', @pb, N';');
    EXEC #como_app N'Aplicacion: cancelar la cita de otro da 51021, no 229', @s, 51021;
    EXEC #igual N'Aplicacion: los rechazos como usuario de la aplicacion no escribieron nada', 'app1';
    SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ', @cb, N', @folio = ''', @f3, N''', @id_paciente = ', @pb, N';');
    EXEC #como_app N'Aplicacion: cancelar la propia cita funciona como usuario de la aplicacion', @s, 0;
    SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @cb, N', @id_paciente = ', @pb, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''',
                    CONVERT(varchar(30), (SELECT inicio FROM @slots_g WHERE n = 4), 126), N'+00:00'';');
    EXEC #como_app N'Aplicacion: agendar la propia cita funciona como usuario de la aplicacion', @s, 0;
    SET @s = CONCAT(N'EXEC dbo.usp_listar_citas_paciente @id_cuenta_actor = ', @ca, N', @id_paciente = ', @pa, N';');
    EXEC #como_app N'Aplicacion: la lista de citas pasa por usp_listar_citas_paciente', @s, 0;
    SET @s = CONCAT(N'EXEC dbo.usp_listar_citas_paciente @id_cuenta_actor = ', @ca, N', @id_paciente = ', @pb, N';');
    EXEC #como_app N'Aplicacion: la lista de citas de otro paciente da 51082', @s, 51082;

    -- Firmas viejas: sin la cuenta de la sesion el envoltorio ya no se puede llamar (201, falta el parametro obligatorio) xd
    SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita @id_paciente = ', @pa, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio = ''2027-01-01'';');
    EXEC #como_app N'Aplicacion: la firma vieja de usp_agendar_cita, sin cuenta, da 201', @s, 201;
    SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita @folio = ''', @f3, N''', @id_paciente = ', @pb, N';');
    EXEC #como_app N'Aplicacion: la firma vieja de usp_cancelar_cita, sin cuenta, da 201', @s, 201;
    SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion @folio = ''', @f3, N''', @id_paciente = ', @pb, N';');
    EXEC #como_app N'Aplicacion: la firma vieja de usp_vista_previa_cancelacion, sin cuenta, da 201', @s, 201;

    -- Los internos, que aceptaban un paciente o una cuenta que manda quien llama, no son ejecutables por la aplicacion xd
    SET @s = CONCAT(N'EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = ', @pb, N', @id_doctor = ', @dg, N', @id_especialidad = ', @e_mge, N', @fecha_inicio_utc = ''2027-01-01'', @fecha_referencia = ''2026-12-01'', @id_cuenta_agenda = ', @ca, N';');
    EXEC #como_app N'Aplicacion: no ejecuta usp_agendar_cita_con_referencia (229)', @s, 229;
    SET @s = CONCAT(N'EXEC dbo.usp_cancelar_cita_con_referencia @folio = ''', @f3, N''', @id_paciente = ', @pb, N', @id_cuenta_actor = ', @ca, N', @fecha_referencia = NULL;');
    EXEC #como_app N'Aplicacion: no ejecuta usp_cancelar_cita_con_referencia (229)', @s, 229;
    SET @s = CONCAT(N'EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = ''', @f3, N''', @id_paciente = ', @pb, N', @fecha_referencia = NULL, @conjunto = NULL;');
    EXEC #como_app N'Aplicacion: no ejecuta usp_vista_previa_cancelacion_con_referencia (229)', @s, 229;

    -- Las tres vistas del paciente ya no se leen directo: con el REVOKE dan 229 xd
    SET @s = N'SELECT COUNT(*) FROM dbo.vw_pacientes_demo;';
    EXEC #como_app N'Aplicacion: vw_pacientes_demo ya no se lee directo (229)', @s, 229;
    SET @s = N'SELECT COUNT(*) FROM dbo.vw_citas_paciente;';
    EXEC #como_app N'Aplicacion: vw_citas_paciente ya no se lee directo (229)', @s, 229;
    SET @s = N'SELECT COUNT(*) FROM dbo.vw_reembolsos_paciente;';
    EXEC #como_app N'Aplicacion: vw_reembolsos_paciente ya no se lee directo (229)', @s, 229;
    SET @s = N'INSERT INTO dbo.cita (folio) VALUES (''x'');';
    EXEC #como_app N'Aplicacion: no escribe cita directo (229)', @s, 229;

    -- Permisos de metadatos: el rol conserva EXECUTE sobre los tres envoltorios y no tiene SELECT sobre las tres vistas xd
    SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.database_permissions AS dp JOIN sys.database_principals AS pr ON pr.principal_id = dp.grantee_principal_id
                         WHERE pr.name = N'rol_portal_paciente' AND dp.permission_name = N'EXECUTE' AND dp.state = 'G'
                           AND dp.major_id IN (OBJECT_ID(N'dbo.usp_agendar_cita'), OBJECT_ID(N'dbo.usp_cancelar_cita'), OBJECT_ID(N'dbo.usp_vista_previa_cancelacion'))) = 3
                    AND NOT EXISTS (SELECT 1 FROM sys.database_permissions AS dp JOIN sys.database_principals AS pr ON pr.principal_id = dp.grantee_principal_id
                                    WHERE pr.name = N'rol_portal_paciente' AND dp.permission_name = N'SELECT' AND dp.state = 'G'
                                      AND dp.major_id IN (OBJECT_ID(N'dbo.vw_pacientes_demo'), OBJECT_ID(N'dbo.vw_citas_paciente'), OBJECT_ID(N'dbo.vw_reembolsos_paciente'))) THEN 1 ELSE 0 END;
    EXEC #verificar N'Permisos: EXECUTE de los tres envoltorios concedido y SELECT de las tres vistas del paciente retirado', @ok, N'los permisos del rol no son los esperados';
END
ELSE
    EXEC #verificar N'Permisos: hay un usuario de la aplicacion en rol_portal_paciente para comprobar los permisos', 0, N'sin usuario de la aplicacion en rol_portal_paciente; las comprobaciones de permisos no corrieron';

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
