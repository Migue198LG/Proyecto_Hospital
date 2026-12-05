/*
  prueba_pagos_en_linea.sql xd
  Prueba autocontenida del pago simulado por linea de captura, el vencimiento del plazo y el pago tardio (014_pagos_en_linea.sql; SPEC-012, modulo M3) con fechas fijas xd
  Crea sus propias filas con el prefijo 'PruebaPago' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_pagos_en_linea.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema (con -d, que es obligatorio, se
  elige la base). Deja sus filas de prueba en esa copia; nunca en la base que se presenta. La bitacora de estados es de solo insercion (RN-17): la prueba no
  desactiva disparadores ni restricciones ni borra filas. Los barridos se filtran por los doctores de la corrida para no tocar los datos de otras pruebas xd
  Los numeros de error nuevos (bloque PROVISIONAL 51110 a 51119, interno 50012) y los de M1 que se reusan salen de la tabla #cod; si el integrador los
  mueve solo cambia esa tabla xd
  Casos de SPEC-012: CA-01 a CA-12 (CA-10 solo los datos del comprobante, sin PDF), TC-03 (a) a (c) y (e), TC-03b y TC-10 del diseno de M3. Las carreras (pago contra
  pago, misma llave, pago contra barrido, pago contra cancelacion, barrido contra barrido y TC-03 (d)) estan en prueba_concurrencia_pagos.sh.
  Rotulados como pendientes: PD-4 (el tutor de un paciente de 18 anos o mas no paga: regla provisional) y PD-5 (paciente sin cuenta: nadie puede pagar, P-02 y P-31).
  El usuario de la aplicacion se busca como miembro de rol_portal_paciente; si no existe es una falla xd
*/
-- Guardia: nunca en la base de presentacion ni en las del sistema; sin -d la conexion cae en master y se rechaza xd
IF DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb')
BEGIN
    -- NOEXEC detiene el resto del script tambien en SSMS o en sqlcmd sin -b xd
    DECLARE @base nvarchar(128) = DB_NAME();
    RAISERROR(N'Esta prueba no corre en la base %s; use -d con una copia de prueba.', 16, 1, @base) WITH NOWAIT;
    SET NOEXEC ON;
END;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- Tablas temporales de la corrida: resultados, ultimo resultado del pago, errores, usuario de la aplicacion y numeros de error xd
CREATE TABLE #res (caso nvarchar(200) NOT NULL, ok bit NOT NULL);
CREATE TABLE #pago (folio varchar(20) NULL, outcome varchar(12) NULL, appointmentStatus nvarchar(100) NULL, paymentState varchar(12) NULL, amount decimal(12,2) NULL,
                    paidAt datetime2(3) NULL, transactionId varchar(60) NULL, refundAmount decimal(12,2) NULL, refundState varchar(12) NULL, replayed bit NULL);
CREATE TABLE #err (numero int NOT NULL, mensaje nvarchar(2048) NULL);
CREATE TABLE #cfg (usuario sysname NULL);
CREATE TABLE #cod (nombre varchar(40) NOT NULL PRIMARY KEY, numero int NOT NULL);
-- Bloque provisional de M3 (diseno de M3, seccion 4.9) y numeros reusados de M1 y de 009; si el integrador los mueve, solo cambia esta tabla xd
INSERT INTO #cod (nombre, numero) VALUES
    ('PAYMENT_KEY_REUSED', 51110), ('PAYMENT_NOT_APPLICABLE', 51111), ('RECEIPT_NOT_AVAILABLE', 51112), ('MIGRATION_STOP', 50012),
    ('ACCOUNT_ACTION_NOT_ALLOWED', 51079), ('PATIENT_ACCESS_DENIED', 51082), ('VALIDATION_ERROR', 51009), ('AGENDA_BUSY', 51010),
    ('APPOINTMENT_NOT_FOUND', 51019), ('IMMUTABLE_RECORD', 51100);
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

-- Compara el error obtenido con el esperado (0 = exito) xd
CREATE PROCEDURE #comparar @caso nvarchar(200), @n int, @msg nvarchar(2048), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    INSERT INTO #err (numero, mensaje) VALUES (@n, @msg);
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Pago con referencia de tiempo fija y resultados forzables (procedimiento interno); el resultado queda en #pago xd
CREATE PROCEDURE #pagar
    @caso nvarchar(200), @folio varchar(20), @pac int, @cta int, @clave uniqueidentifier, @res varchar(10), @ref datetime2(3), @esperado int,
    @codigo char(20) = NULL, @monto decimal(12,2) = NULL, @moneda char(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #pago;
    BEGIN TRY
        -- INSERT ... EXEC solo cuando se espera exito: un error dentro de un INSERT ... EXEC da 3915 en lugar del numero real xd
        IF @esperado = 0
            INSERT INTO #pago (folio, outcome, appointmentStatus, paymentState, amount, paidAt, transactionId, refundAmount, refundState, replayed)
            EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cta, @clave_idempotencia = @clave,
                 @resultado_simulado = @res, @fecha_referencia = @ref, @codigo_reportado = @codigo, @monto_reportado = @monto, @moneda_reportada = @moneda;
        ELSE
            EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cta, @clave_idempotencia = @clave,
                 @resultado_simulado = @res, @fecha_referencia = @ref, @codigo_reportado = @codigo, @monto_reportado = @monto, @moneda_reportada = @moneda;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Punto de entrada del paciente con el reloj real; el resultado queda en #pago xd
CREATE PROCEDURE #pagar_w @caso nvarchar(200), @folio varchar(20), @pac int, @cta int, @clave uniqueidentifier, @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #pago;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #pago (folio, outcome, appointmentStatus, paymentState, amount, paidAt, transactionId, refundAmount, refundState, replayed)
            EXEC dbo.usp_pagar_cita_simulado @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cta, @clave_idempotencia = @clave;
        ELSE
            EXEC dbo.usp_pagar_cita_simulado @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cta, @clave_idempotencia = @clave;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Ejecuta una sentencia como el usuario de la aplicacion (el de #cfg) y compara el error esperado (0 = exito) xd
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

-- Doctor de prueba con su consultorio xd
CREATE PROCEDURE #mk_doc @run int, @k int, @esp smallint, @id int OUTPUT, @room smallint OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @kk varchar(2) = RIGHT('0' + CAST(@k AS varchar(2)), 2);
    INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES ('PGO-' + CAST(@run AS varchar(4)) + '-' + @kk, N'Prueba', N'PruebaPagoD' + @kk + N'x' + CAST(@run AS nvarchar(4)),
            'PRUD' + CAST(@run AS char(4)) + @kk + 'HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores)
    VALUES (@id, 'PGO' + CAST(@run AS varchar(4)) + @kk, @esp, @esp, 1);
    INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('P' + CAST(@run AS varchar(4)) + CAST(@k AS varchar(1)), N'Consultorio de prueba de pagos ' + @kk);
    SET @room = SCOPE_IDENTITY();
END;
GO

-- Paciente y cita de prueba creados en @r (el plazo es @r mas 8 horas, como lo exige ck_cita_fecha_limite_pago). @n da el nombre y el inicio (@ini o 30 minutos por unidad).
-- @lin es el estado de la linea de captura: issued, paid (con su evento y su pago verificados), expired o canceled; none crea una cita gratuita de reemplazo
-- por inasistencia (D-80), sin linea ni plazo. @nac es la fecha de nacimiento; @cuenta = 1 le da cuenta propia (correo y CURP unicos de la corrida) xd
CREATE PROCEDURE #nuevo
    @run int, @n int, @estado tinyint, @lin varchar(12), @doc int, @esp smallint, @room smallint, @r datetime2(3), @nac date, @cuenta bit,
    @pac int OUTPUT, @cta int OUTPUT, @cita int OUTPUT, @folio varchar(20) OUTPUT, @codigo char(20) OUTPUT, @monto decimal(12,2) OUTPUT, @ini datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn varchar(3) = CAST(@n AS varchar(3)), @nn2 varchar(2) = RIGHT('0' + CAST(@n AS varchar(3)), 2);
    DECLARE @lc int, @ev bigint, @orig int, @creacion datetime2(3) = @r;
    DECLARE @turno tinyint = (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning');
    DECLARE @pol smallint = (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC);
    DECLARE @agenda int = (SELECT TOP (1) id_cuenta_usuario FROM dbo.cuenta_usuario ORDER BY id_cuenta_usuario);
    DECLARE @inicio datetime2(3) = ISNULL(@ini, DATEADD(minute, 30 * @n, '2027-03-03T16:00:00'));
    SET @monto = CASE WHEN @lin = 'none' THEN 0.00 ELSE (SELECT e.precio_consulta FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp) END;
    SET @cta = NULL;
    IF @cuenta = 1
    BEGIN
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
        VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'pg' + CAST(@run AS varchar(4)) + '-' + @nn + '@prueba.local', 'x');
        SET @cta = SCOPE_IDENTITY();
    END;
    INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
    VALUES (@cta, N'Prueba', N'PruebaPagoP' + @nn + N'x' + CAST(@run AS varchar(4)), @nac,
            CASE WHEN @cuenta = 1 THEN 'PRUM' + CAST(@run AS char(4)) + @nn2 + 'HABCDEA0' END);
    SET @pac = SCOPE_IDENTITY();
    IF @lin = 'none'
    BEGIN
        -- La cita original de la inasistencia, en estado 7, un dia antes xd
        INSERT INTO dbo.cita
            (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
             fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
        VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @doc, @esp, @room, @turno, @pol, 7,
                DATEADD(day, -1, @inicio), DATEADD(minute, 120, DATEADD(day, -1, @inicio)),
                (SELECT e.precio_consulta FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp), DATEADD(hour, 8, @creacion), @agenda, @creacion);
        SET @orig = SCOPE_IDENTITY();
    END;
    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@folio, @pac, @doc, @esp, @room, @turno, @pol, @estado, @inicio, DATEADD(minute, 120, @inicio), @monto,
            CASE WHEN @lin = 'none' THEN NULL ELSE DATEADD(hour, 8, @creacion) END, @agenda, @creacion);
    SET @cita = SCOPE_IDENTITY();
    IF @lin = 'none'
    BEGIN
        INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo) VALUES (@cita, @orig, 'no_show');
        SET @codigo = NULL;
    END
    ELSE
    BEGIN
        SET @codigo = '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19);
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
        VALUES (@cita, @codigo, @monto, @creacion, DATEADD(hour, 8, @creacion), @lin);
        SET @lc = SCOPE_IDENTITY();
        IF @lin = 'paid'
        BEGIN
            INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
            VALUES (@lc, 'pgt-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @creacion, @creacion);
            SET @ev = SCOPE_IDENTITY();
            INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
            VALUES (@lc, @ev, 'PGT-' + CAST(NEWID() AS varchar(36)), @monto, @creacion, @creacion);
        END;
    END;
END;
GO

-- Comprueba de una vez el estado de la cita, el de su linea y los conteos de eventos del modulo (llave SIM-EVT-), pagos y reembolsos de esa cita xd
CREATE PROCEDURE #chk @caso nvarchar(200), @cita int, @estado tinyint, @linea varchar(12), @eventos int, @pagos int, @reembolsos int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @e tinyint = (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cita);
    DECLARE @l varchar(12) = (SELECT estado FROM dbo.linea_captura WHERE id_cita = @cita);
    DECLARE @ne int = (SELECT COUNT(*) FROM dbo.evento_proveedor_pago AS ev JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = ev.id_linea_captura
                       WHERE lc.id_cita = @cita AND ev.clave_deduplicacion LIKE 'SIM-EVT-%');
    DECLARE @np int = (SELECT COUNT(*) FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @cita);
    DECLARE @nr int = (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @cita);
    DECLARE @ok bit = CASE WHEN @e = @estado AND @l = @linea AND @ne = @eventos AND @np = @pagos AND @nr = @reembolsos THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @ok, @caso;
    IF @ok = 0 PRINT CONCAT(N'  obtenido: estado ', @e, N', linea ', @l, N', eventos ', @ne, N', pagos ', @np, N', reembolsos ', @nr);
END;
GO

-- Fotografia de las tablas del pago: una fila por cada fila de cada tabla, con el SHA-256 de su texto XML completo (todas las columnas, con las cadenas,
-- fechas, decimales exactos; el nulo se nota porque la columna falta). El hash binario se compara byte a byte, sin sensibilidad a la intercalacion de la
-- base, y la comparacion va en los dos sentidos (faltan, sobran o cambiaron). Un rechazo no escribe nada si la fotografia posterior es igual xd
CREATE TABLE #snap (nombre varchar(30) NOT NULL, tabla varchar(30) NOT NULL, h binary(32) NOT NULL);
GO

-- Toma una fotografia con ese nombre xd
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #snap WHERE nombre = @nombre;
    INSERT INTO #snap (nombre, tabla, h)
    SELECT @nombre, 'cita', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.cita AS t
    UNION ALL
    SELECT @nombre, 'linea_captura', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.linea_captura AS t
    UNION ALL
    SELECT @nombre, 'evento_proveedor_pago', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.evento_proveedor_pago AS t
    UNION ALL
    SELECT @nombre, 'pago_en_linea', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.pago_en_linea AS t
    UNION ALL
    SELECT @nombre, 'solicitud_reembolso', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.solicitud_reembolso AS t
    UNION ALL
    SELECT @nombre, 'bitacora_estado_cita', HASHBYTES('SHA2_256', CONVERT(nvarchar(max), (SELECT t.* FOR XML RAW, BINARY BASE64))) FROM dbo.bitacora_estado_cita AS t;
END;
GO

-- Cuenta las filas que difieren entre la fotografia guardada y el estado actual. @excluir es una lista de tablas entre comas (',evento_proveedor_pago,')
-- que el caso permite cambiar. Su fotografia '#actual' es temporal, asi que la autoprueba puede correrla dentro de una transaccion que luego deshace;
-- -1 si no existe la fotografia guardada xd
CREATE PROCEDURE #difer @nombre varchar(30), @distintas int OUTPUT, @excluir varchar(200) = ','
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #foto '#actual';
    SELECT @distintas = (SELECT COUNT(*) FROM (SELECT tabla, h FROM #snap WHERE nombre = @nombre AND CHARINDEX(',' + tabla + ',', @excluir) = 0
                                               EXCEPT SELECT tabla, h FROM #snap WHERE nombre = '#actual' AND CHARINDEX(',' + tabla + ',', @excluir) = 0) AS faltan)
                      + (SELECT COUNT(*) FROM (SELECT tabla, h FROM #snap WHERE nombre = '#actual' AND CHARINDEX(',' + tabla + ',', @excluir) = 0
                                               EXCEPT SELECT tabla, h FROM #snap WHERE nombre = @nombre AND CHARINDEX(',' + tabla + ',', @excluir) = 0) AS sobran);
    IF NOT EXISTS (SELECT 1 FROM #snap WHERE nombre = @nombre) SET @distintas = -1;
END;
GO

-- Comprueba que el estado actual es igual a la fotografia guardada (salvo las tablas excluidas) xd
CREATE PROCEDURE #igual @caso nvarchar(200), @nombre varchar(30), @excluir varchar(200) = ','
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int;
    EXEC #difer @nombre, @n OUTPUT, @excluir;
    DECLARE @ok bit = CASE WHEN @n = 0 THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'cambio el contenido de las tablas del pago (filas distintas: ', @n, N')');
    EXEC #verificar @caso, @ok, @det;
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PGO-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

-- Instante fijo de la creacion de las citas; el plazo L es 8 horas despues xd
DECLARE @r datetime2(3) = '2027-03-01T12:00:00';
DECLARE @L datetime2(3) = DATEADD(hour, 8, @r);
DECLARE @adulto date = '1990-01-01', @menor date = DATEADD(year, -8, CAST(SYSUTCDATETIME() AS date));

DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @e_mge);
DECLARE @doc int, @room smallint, @doc2 int, @room2 smallint;
EXEC #mk_doc @run, 1, @e_mge, @doc OUTPUT, @room OUTPUT;
EXEC #mk_doc @run, 2, @e_mge, @doc2 OUTPUT, @room2 OUTPUT;

-- Cuentas de personal de los datos de prueba (rol distinto de patient: la funcion de revision exige el rol patient) xd
DECLARE @rec int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol WHERE ro.codigo = 'receptionist' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
DECLARE @caj int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol WHERE ro.codigo = 'cashier' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);
DECLARE @med int = (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol WHERE ro.codigo = 'doctor' AND cu.activo = 1 ORDER BY cu.id_cuenta_usuario);

-- Variables de trabajo xd
DECLARE @p int, @a int, @c int, @f varchar(20), @cd char(20), @m decimal(12,2);
DECLARE @p2 int, @a2 int, @c2 int, @f2 varchar(20), @cd2 char(20), @m2 decimal(12,2);
DECLARE @p3 int, @a3 int, @c3 int, @f3 varchar(20), @cd3 char(20), @m3 decimal(12,2);
DECLARE @rn1 datetime2(3) = DATEADD(minute, -470, SYSUTCDATETIME()), @rn2 datetime2(3) = DATEADD(minute, -481, SYSUTCDATETIME()), @rn3 datetime2(3) = DATEADD(minute, -10, SYSUTCDATETIME());
DECLARE @cs nvarchar(200), @i10 datetime2(3) = DATEADD(hour, 10, '2027-03-01T12:00:00'), @ini20 datetime2(3) = DATEADD(minute, 30 * 20, '2027-03-03T16:00:00');
DECLARE @ok bit, @x int, @k uniqueidentifier, @k2 uniqueidentifier, @txn varchar(60), @txn2 varchar(60), @t datetime2(3);
DECLARE @eMIG int = (SELECT numero FROM #cod WHERE nombre = 'MIGRATION_STOP');
DECLARE @eK int = (SELECT numero FROM #cod WHERE nombre = 'PAYMENT_KEY_REUSED'), @eNA int = (SELECT numero FROM #cod WHERE nombre = 'PAYMENT_NOT_APPLICABLE');
DECLARE @eRC int = (SELECT numero FROM #cod WHERE nombre = 'RECEIPT_NOT_AVAILABLE'), @eAA int = (SELECT numero FROM #cod WHERE nombre = 'ACCOUNT_ACTION_NOT_ALLOWED');
DECLARE @eAD int = (SELECT numero FROM #cod WHERE nombre = 'PATIENT_ACCESS_DENIED'), @eV int = (SELECT numero FROM #cod WHERE nombre = 'VALIDATION_ERROR');
DECLARE @eNF int = (SELECT numero FROM #cod WHERE nombre = 'APPOINTMENT_NOT_FOUND'), @eIM int = (SELECT numero FROM #cod WHERE nombre = 'IMMUTABLE_RECORD');
-- El numero interno solo se lee para comprobar que la tabla de numeros esta completa; la migracion lo usa antes de crear las restricciones xd
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #cod) = 10 AND @eMIG = 50012 THEN 1 ELSE 0 END;
EXEC #verificar N'Infraestructura: la tabla de numeros de error tiene los diez nombres', @ok, N'faltan numeros en #cod';

-- ===== Restricciones propuestas (SPEC-012, tarea 3): existen y rechazan lo que deben xd
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_evento_proveedor_pago_rechazo_sin_verificacion' AND parent_object_id = OBJECT_ID(N'dbo.evento_proveedor_pago'))
                AND EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_evento_proveedor_pago_aplicado_verificado' AND parent_object_id = OBJECT_ID(N'dbo.evento_proveedor_pago')) THEN 1 ELSE 0 END;
EXEC #verificar N'Restricciones: las dos restricciones de los eventos existen', @ok, N'falta una restriccion';
EXEC #nuevo @run, 60, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @x = 0;
BEGIN TRY
    INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
    VALUES ((SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita = @c), 'pgt-ck1-' + CAST(NEWID() AS varchar(36)), N'{}', 'declined', @r, @r);
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'Restricciones: un evento rechazado no puede llevar fecha de verificacion (547)', @x, N'', 547;
SET @x = 0;
BEGIN TRY
    INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
    VALUES ((SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita = @c), 'pgt-ck2-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @r, NULL);
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'Restricciones: un evento aplicado sin fecha de verificacion se rechaza (547)', @x, N'', 547;
SET @x = 0;
BEGIN TRY
    INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
    VALUES ((SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita = @c), 'pgt-ck3-' + CAST(NEWID() AS varchar(36)), N'{}', 'late', @r, NULL);
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'Restricciones: un evento tardio sin fecha de verificacion se rechaza (547)', @x, N'', 547;

-- ===== CA-01: pago aprobado antes del plazo xd
EXEC #nuevo @run, 1, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID(); SET @t = DATEADD(hour, -1, @L);
EXEC #pagar N'CA-01: el pago aprobado antes del plazo se acepta', @f, @p, @a, @k, 'approved', @t, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE folio = @f AND outcome = 'matched' AND paymentState = 'paid' AND amount = @precio AND paidAt = @t AND transactionId IS NOT NULL
                            AND refundAmount IS NULL AND refundState IS NULL AND replayed = 0 AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 2)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: el resultado trae matched, paid, el monto, la hora del pago y la transaccion, sin reembolso ni reproduccion', @ok, N'la fila de resultado no cumple el formato';
EXEC #chk N'CA-01: cita en 2, linea paid, un evento, un pago y ningun reembolso', @c, 2, 'paid', 1, 1, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago AS e JOIN dbo.linea_captura AS l ON l.id_linea_captura = e.id_linea_captura
                            WHERE l.id_cita = @c AND e.clave_deduplicacion LIKE 'SIM-EVT-' + RTRIM(@cd) + '-%' AND e.resultado_coincidencia = 'matched'
                              AND e.fecha_verificacion = @t AND e.fecha_recepcion = @t AND e.fecha_pago_proveedor = @t AND e.tipo_resuelve = 'system'
                              AND e.resultado_resolucion = 'applied' AND e.fecha_resolucion = @t AND e.id_cuenta_resuelve IS NULL AND e.codigo_referencia = @cd AND e.monto = @m) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: el evento matched lleva las fechas, el sistema como resolutor y su resolucion applied', @ok, N'el evento no quedo como se esperaba';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.linea_captura WHERE id_cita = @c AND estado = 'paid' AND referencia_proveedor = 'SIM-' + RIGHT(@cd, 8))
                AND EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS l ON l.id_linea_captura = pg.id_linea_captura
                            WHERE l.id_cita = @c AND pg.monto = @m AND pg.fecha_verificacion = @t AND pg.fecha_creacion = @t AND pg.id_transaccion_proveedor LIKE 'SIMTXN-' + RTRIM(@cd) + '-%'
                              AND LEN(pg.id_transaccion_proveedor) = 60) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: la linea queda paid con la referencia del proveedor y el pago lleva la transaccion simulada de 60 caracteres', @ok, N'la linea o el pago no quedaron como se esperaba';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c) = 1
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 2 AND tipo_actor = 'system'
                            AND id_cuenta_actor IS NULL AND fecha_registro = @t AND monto_reembolsado = 0 AND precio = @m AND motivo = N'Verificación del pago en línea')
                AND EXISTS (SELECT 1 FROM dbo.vw_bitacora_estado_cita WHERE folio_cita = @f AND actor = N'Verificación del pago en línea') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: una fila de bitacora 1 a 2 del sistema, sin cuenta, y la vista la etiqueta Verificacion del pago en linea', @ok, N'la bitacora no quedo como se esperaba';

-- ===== CA-02: el plazo es inclusivo; un pago posterior es tardio y se devuelve (D-24) xd
EXEC #nuevo @run, 2, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID();
EXEC #pagar N'CA-02 (a): el pago exactamente en el plazo se acepta', @f, @p, @a, @k, 'approved', @L, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched' AND paymentState = 'paid') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02 (a): el resultado es matched (el plazo es inclusivo)', @ok, N'no fue matched';

EXEC #nuevo @run, 3, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID(); SET @t = DATEADD(millisecond, 1, @L);
EXEC #pagar N'CA-02 (b): el pago un milisegundo despues del plazo se procesa como tardio', @f, @p, @a, @k, 'approved', @t, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'late' AND paymentState = 'expired' AND amount = @m AND paidAt IS NULL AND transactionId IS NOT NULL
                            AND refundAmount = @m AND refundState = 'processing' AND replayed = 0
                            AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 3)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02 (b): el resultado es late, la linea expired, la cita cancelada por falta de pago y un reembolso del monto completo en proceso', @ok, N'la fila de resultado no cumple el formato';
EXEC #chk N'CA-02 (b): cita en 3, linea expired, un evento, un pago sobre la linea vencida y un reembolso', @c, 3, 'expired', 1, 1, 1;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago AS e JOIN dbo.linea_captura AS l ON l.id_linea_captura = e.id_linea_captura
                            WHERE l.id_cita = @c AND e.clave_deduplicacion LIKE 'SIM-EVT-%' AND e.resultado_coincidencia = 'late' AND e.tipo_resuelve = 'system'
                              AND e.resultado_resolucion = 'refund_requested' AND e.fecha_resolucion = @t AND e.fecha_verificacion = @t AND e.fecha_recepcion = @t) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02 (b): el evento late lo resuelve el sistema con refund_requested y su fecha de resolucion', @ok, N'el evento no quedo como se esperaba';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c AND origen = 'unapplied_payment' AND monto = @m AND estado = 'processing'
                            AND tipo_creador = 'system' AND id_cuenta_creacion IS NULL AND fecha_solicitud = @t AND id_caso_seguimiento_consulta IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02 (b): el reembolso es unapplied_payment del 100 %, en proceso y creado por el sistema (D-24, PAC-15)', @ok, N'el reembolso no quedo como se esperaba';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 3 AND tipo_actor = 'system')
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_nuevo = 2)
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02 (b): solo la fila 1 a 3 del vencimiento; nunca 3 a 2 ni 1 a 2', @ok, N'la bitacora no quedo como se esperaba';
SET @k2 = NEWID();
EXEC #pagar N'CA-02 (b): un segundo intento con otra llave da duplicate (resultado)', @f, @p, @a, @k2, 'approved', @t, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'duplicate' AND refundAmount IS NULL AND replayed = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02 (b): el segundo intento es duplicate y no crea otro reembolso', @ok, N'no fue duplicate';
EXEC #chk N'CA-02 (b): tras el segundo intento, un solo pago y un solo reembolso', @c, 3, 'expired', 2, 1, 1;

-- Autoprueba de la fotografia: sin mutacion la comparacion no encuentra diferencias, y cada mutacion deliberada, dentro de una transaccion que se
-- deshace, debe hacer que la encuentre (cada tabla fotografiada, los dos sentidos y un cambio solo de mayusculas). Asi se demuestra que #igual puede
-- fallar; una mutacion que no se pueda aplicar es una falla de la autoprueba xd
EXEC #foto 'auto';
DECLARE @fd int, @fmut nvarchar(max), @fcaso nvarchar(200), @fok bit, @fnom nvarchar(300);
EXEC #difer 'auto', @fd OUTPUT;
SET @fok = CASE WHEN @fd = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: sin mutacion la comparacion no encuentra diferencias', @fok, N'la fotografia no es estable';
DECLARE @fmuts TABLE (n int IDENTITY(1,1), caso nvarchar(200), sentencia nvarchar(max));
INSERT INTO @fmuts (caso, sentencia) VALUES
    (N'un centavo del precio de una cita', N'UPDATE TOP (1) dbo.cita SET precio = precio + 0.01;'),
    (N'la referencia del proveedor de una linea de captura', N'UPDATE TOP (1) dbo.linea_captura SET referencia_proveedor = ISNULL(referencia_proveedor, '''') + ''x'';'),
    (N'la carga cruda de un evento', N'UPDATE TOP (1) dbo.evento_proveedor_pago SET carga_cruda = carga_cruda + N''x'';'),
    (N'las mayusculas de la llave de un evento', N'UPDATE TOP (1) dbo.evento_proveedor_pago SET clave_deduplicacion = CASE WHEN clave_deduplicacion COLLATE Latin1_General_BIN2 = UPPER(clave_deduplicacion) THEN LOWER(clave_deduplicacion) ELSE UPPER(clave_deduplicacion) END;'),
    (N'un centavo de un pago en linea', N'UPDATE TOP (1) dbo.pago_en_linea SET monto = monto + 0.01;'),
    (N'un centavo de un reembolso', N'UPDATE TOP (1) dbo.solicitud_reembolso SET monto = monto + 0.01;'),
    (N'una fila de bitacora nueva (sobra)', N'INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo) SELECT TOP (1) id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo FROM dbo.bitacora_estado_cita;'),
    (N'un evento borrado (falta)', N'DELETE TOP (1) FROM dbo.evento_proveedor_pago WHERE NOT EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pg WHERE pg.id_evento_proveedor_pago = dbo.evento_proveedor_pago.id_evento_proveedor_pago);');
DECLARE @fi int = 1, @fmax int = (SELECT COUNT(*) FROM @fmuts);
WHILE @fi <= @fmax
BEGIN
    SELECT @fcaso = caso, @fmut = sentencia FROM @fmuts WHERE n = @fi;
    SET @fd = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @fmut;
        EXEC #difer 'auto', @fd OUTPUT;
        ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @fd = -2;
    END CATCH;
    SET @fok = CASE WHEN @fd > 0 THEN 1 ELSE 0 END;
    SET @fnom = CONCAT(N'Autoprueba: la comparacion detecta un cambio en ', @fcaso);
    EXEC #verificar @fnom, @fok, N'la mutacion no se detecto o no se pudo aplicar';
    SET @fi += 1;
END;
-- Con la tabla de eventos excluida, un cambio solo en ella no cuenta xd
SET @fd = NULL;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE TOP (1) dbo.evento_proveedor_pago SET carga_cruda = carga_cruda + N'x';
    EXEC #difer 'auto', @fd OUTPUT, ',evento_proveedor_pago,';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SET @fd = -2;
END CATCH;
SET @fok = CASE WHEN @fd = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: una tabla excluida no cuenta como diferencia', @fok, N'la exclusion no funciona';
EXEC #difer 'auto', @fd OUTPUT;
SET @fok = CASE WHEN @fd = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: tras deshacer las mutaciones la fotografia vuelve a ser igual', @fok, N'una mutacion no se deshizo';

-- ===== CA-03: un rechazo no cambia nada y se puede pagar despues xd
EXEC #nuevo @run, 4, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID(); SET @t = DATEADD(hour, -2, @L);
EXEC #foto 'f03';
EXEC #pagar N'CA-03: un pago rechazado se registra', @f, @p, @a, @k, 'declined', @t, 0;
EXEC #igual N'CA-03: el pago rechazado solo agrego su evento (cita, linea, pagos, reembolsos y bitacora iguales)', 'f03', ',evento_proveedor_pago,';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'declined' AND paymentState = 'issued' AND paidAt IS NULL AND transactionId IS NULL AND refundAmount IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-03: el resultado es declined con la linea issued y sin transaccion', @ok, N'la fila de resultado no cumple el formato';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago AS e JOIN dbo.linea_captura AS l ON l.id_linea_captura = e.id_linea_captura
                            WHERE l.id_cita = @c AND e.clave_deduplicacion LIKE 'SIM-EVT-%' AND e.resultado_coincidencia = 'declined' AND e.fecha_verificacion IS NULL
                              AND e.fecha_pago_proveedor IS NULL AND e.tipo_resuelve = 'system' AND e.resultado_resolucion = 'discarded' AND e.fecha_resolucion = @t
                              AND e.id_transaccion_proveedor IS NULL AND e.fecha_recepcion = @t) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-03: el evento declined queda sin verificar, resuelto como discarded por el sistema', @ok, N'el evento no quedo como se esperaba';
EXEC #chk N'CA-03: la cita sigue en 1, la linea issued, sin pago ni reembolso y sin cambio de bitacora', @c, 1, 'issued', 1, 0, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-03: el rechazo no escribe bitacora', @ok, N'hay filas de bitacora';
SET @k2 = NEWID(); SET @t = DATEADD(hour, -1, @L);
EXEC #pagar N'CA-03: despues del rechazo se puede pagar antes del plazo con otra llave', @f, @p, @a, @k2, 'approved', @t, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched' AND paymentState = 'paid') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-03: el segundo intento es matched', @ok, N'no fue matched';
EXEC #chk N'CA-03: despues del pago, cita en 2, dos eventos y un pago', @c, 2, 'paid', 2, 1, 0;

-- ===== CA-04: idempotencia xd
EXEC #nuevo @run, 5, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID(); SET @t = DATEADD(hour, -3, @L);
EXEC #pagar N'CA-04 (a): la primera llamada paga', @f, @p, @a, @k, 'approved', @t, 0;
SET @txn = (SELECT TOP (1) transactionId FROM #pago);
EXEC #pagar N'CA-04 (a): la misma llave otra vez devuelve el resultado guardado', @f, @p, @a, @k, 'approved', @L, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched' AND replayed = 1 AND transactionId = @txn AND paymentState = 'paid') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04 (a): la reproduccion trae replayed 1 y la misma transaccion', @ok, N'no se reprodujo el resultado guardado';
EXEC #chk N'CA-04 (a): un solo evento y un solo pago', @c, 2, 'paid', 1, 1, 0;
EXEC #foto 'f04';
EXEC #pagar N'CA-04 (b): la misma llave con otro contenido (declined) da el error de llave reutilizada', @f, @p, @a, @k, 'declined', @L, @eK;
EXEC #chk N'CA-04 (b): el error no escribe un evento nuevo', @c, 2, 'paid', 1, 1, 0;
EXEC #pagar N'CA-04 (b): la misma llave con otro monto reportado da el error de llave reutilizada', @f, @p, @a, @k, 'approved', @L, @eK, NULL, 1.00, NULL;
EXEC #igual N'CA-04 (b): los dos errores de llave reutilizada no cambiaron ninguna fila de las tablas del pago', 'f04';
SET @k2 = NEWID();
EXEC #pagar N'CA-04 (c): otra llave sobre una linea ya pagada da duplicate', @f, @p, @a, @k2, 'approved', @L, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'duplicate' AND replayed = 0 AND paymentState = 'paid') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04 (c): el resultado es duplicate', @ok, N'no fue duplicate';
EXEC #chk N'CA-04 (c): dos eventos, un pago y la cita sigue en 2', @c, 2, 'paid', 2, 1, 0;
-- La llave se une al codigo de la linea: la misma llave en otra cita es otro evento, no la reproduccion de la primera xd
EXEC #nuevo @run, 6, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
EXEC #pagar N'CA-04 (d): la misma llave en otra cita paga esa cita y no devuelve el resultado de la primera', @f2, @p2, @a2, @k, 'approved', @L, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE folio = @f2 AND outcome = 'matched' AND replayed = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04 (d): el resultado es de la segunda cita y no es una reproduccion', @ok, N'la llave de otra cita se confundio';

-- Regresion del PR #10 (hallazgo de Codex): el resultado guardado es estable. Pagar con K, cancelar la cita y repetir K devuelve el resultado original
-- del intento (el reembolso de la cancelacion no es del intento de pago) y solo cambia replayed xd
EXEC #nuevo @run, 70, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID(); SET @t = DATEADD(hour, -2, @L);
EXEC #pagar N'CA-04 (e): pagar con la llave K antes de cancelar', @f, @p, @a, @k, 'approved', @t, 0;
DROP TABLE IF EXISTS #pago_ini;
SELECT * INTO #pago_ini FROM #pago;
EXEC dbo.usp_cancelar_cita_con_referencia @folio = @f, @id_paciente = @p, @id_cuenta_actor = @a, @fecha_referencia = @L;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @c) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04 (e): la cancelacion de la cita pagada creo su reembolso', @ok, N'no hay un reembolso de la cancelacion';
EXEC #pagar N'CA-04 (e): repetir la llave K despues de cancelar devuelve el resultado guardado', @f, @p, @a, @k, 'approved', @L, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #pago) = 1 AND EXISTS (
        SELECT 1 FROM #pago AS n JOIN #pago_ini AS i ON i.folio = n.folio
        WHERE n.replayed = 1 AND i.replayed = 0
          AND ISNULL(n.outcome, '') = ISNULL(i.outcome, '') AND ISNULL(n.appointmentStatus, N'') = ISNULL(i.appointmentStatus, N'')
          AND ISNULL(n.paymentState, '') = ISNULL(i.paymentState, '') AND ISNULL(n.amount, -1) = ISNULL(i.amount, -1)
          AND ISNULL(n.paidAt, '1900-01-01') = ISNULL(i.paidAt, '1900-01-01') AND ISNULL(n.transactionId, '') = ISNULL(i.transactionId, '')
          AND ISNULL(n.refundAmount, -1) = ISNULL(i.refundAmount, -1) AND ISNULL(n.refundState, '') = ISNULL(i.refundState, '')) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04 (e): la reproduccion es igual al resultado original en todos los campos salvo replayed (sin el reembolso de la cancelacion)', @ok, N'la reproduccion cambio con el estado actual de la cita';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE refundAmount IS NULL AND refundState IS NULL AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 2)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04 (e): la reproduccion sigue diciendo pagada pendiente por atender y sin reembolso', @ok, N'la reproduccion trae el estado o el reembolso actual';

-- ===== CA-05: pagos que no coinciden o no son confiables solo se alcanzan con los parametros reportados xd
EXEC #nuevo @run, 7, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID();
EXEC #pagar N'CA-05 (a): un codigo que no existe en ninguna linea queda sin coincidencia', @f, @p, @a, @k, 'approved', @L, 0, '99999999999999999999';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'unmatched' AND paymentState = 'issued' AND transactionId IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05 (a): el resultado es unmatched y la linea sigue issued', @ok, N'no fue unmatched';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE clave_deduplicacion = 'SIM-EVT-' + RTRIM(@cd) + '-' + LOWER(CONVERT(char(36), @k))
                            AND id_linea_captura IS NULL AND resultado_coincidencia = 'unmatched' AND codigo_referencia = '99999999999999999999' AND fecha_verificacion IS NULL
                            AND tipo_resuelve IS NULL AND resultado_resolucion IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05 (a): el evento unmatched queda sin linea, sin verificar y sin resolver, para la conciliacion', @ok, N'el evento no quedo como se esperaba';
EXEC #chk N'CA-05 (a): la cita sigue en 1, sin pago ni reembolso (el evento no tiene linea)', @c, 1, 'issued', 0, 0, 0;

EXEC #nuevo @run, 8, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID();
EXEC #pagar N'CA-05 (b): un monto distinto del de la linea no es confiable', @f, @p, @a, @k, 'approved', @L, 0, NULL, 1.00, NULL;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'untrusted' AND paymentState = 'issued') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05 (b): el resultado es untrusted', @ok, N'no fue untrusted';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago AS e JOIN dbo.linea_captura AS l ON l.id_linea_captura = e.id_linea_captura
                            WHERE l.id_cita = @c AND e.resultado_coincidencia = 'untrusted' AND e.fecha_pago_proveedor IS NULL AND e.fecha_verificacion IS NULL AND e.monto = 1.00) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05 (b): el evento untrusted no inventa la hora del pago ni la verificacion', @ok, N'el evento no quedo como se esperaba';
EXEC #chk N'CA-05 (b): sin pago, la linea sigue issued', @c, 1, 'issued', 1, 0, 0;
SET @k = NEWID();
EXEC #pagar N'CA-05 (b): una moneda distinta tambien es untrusted', @f, @p, @a, @k, 'approved', @L, 0, NULL, NULL, 'USD';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'untrusted') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05 (b): el resultado de la moneda distinta es untrusted', @ok, N'no fue untrusted';

EXEC #nuevo @run, 9, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
SET @k = NEWID();
EXEC #pagar N'CA-05 (c): el codigo de otra cita no es confiable', @f, @p, @a, @k, 'approved', @L, 0, @cd2;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'untrusted') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05 (c): el resultado es untrusted', @ok, N'no fue untrusted';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE clave_deduplicacion = 'SIM-EVT-' + RTRIM(@cd) + '-' + LOWER(CONVERT(char(36), @k))
                            AND id_linea_captura IS NULL AND resultado_coincidencia = 'untrusted' AND codigo_referencia = @cd2) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05 (c): el evento untrusted queda sin linea', @ok, N'el evento no quedo como se esperaba';
EXEC #chk N'CA-05 (c): la primera cita no cambia (solo los dos eventos untrusted de (b), sin pago)', @c, 1, 'issued', 2, 0, 0;
EXEC #chk N'CA-05 (c): la otra cita tampoco cambia', @c2, 1, 'issued', 0, 0, 0;

-- ===== CA-06: quien puede pagar; el pagador sale de la cuenta de la sesion xd
EXEC #nuevo @run, 10, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
EXEC #nuevo @run, 11, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
SET @k = NEWID();
EXEC #foto 'f06';
EXEC #pagar N'CA-06: el folio de otro paciente con la cuenta propia da cita inexistente', @f2, @p, @a, @k, 'approved', @L, @eNF;
EXEC #pagar N'CA-06: una cuenta de paciente sin relacion con el paciente pedido da acceso denegado', @f2, @p2, @a, @k, 'approved', @L, @eAD;
EXEC #pagar N'CA-06: la cuenta de recepcion da acceso denegado', @f, @p, @rec, @k, 'approved', @L, @eAD;
EXEC #pagar N'CA-06: la cuenta de caja da acceso denegado', @f, @p, @caj, @k, 'approved', @L, @eAD;
EXEC #pagar N'CA-06: la cuenta de un doctor da acceso denegado', @f, @p, @med, @k, 'approved', @L, @eAD;
EXEC #pagar N'CA-06: una cuenta inexistente da acceso denegado', @f, @p, 2147483000, @k, 'approved', @L, @eAD;
EXEC #pagar N'CA-06: sin cuenta da dato faltante', @f, @p, NULL, @k, 'approved', @L, @eV;
EXEC #pagar N'CA-06: sin paciente da dato faltante', @f, NULL, @a, @k, 'approved', @L, @eV;
EXEC #pagar N'CA-06: sin llave da dato faltante', @f, @p, @a, NULL, 'approved', @L, @eV;
EXEC #pagar N'CA-06: un resultado simulado no valido da dato faltante', @f, @p, @a, @k, 'maybe', @L, @eV;
EXEC #pagar N'CA-06: sin folio da dato faltante', NULL, @p, @a, @k, 'approved', @L, @eV;
EXEC #chk N'CA-06: ningun intento no autorizado deja evento, pago ni cambio', @c, 1, 'issued', 0, 0, 0;
EXEC #chk N'CA-06: la cita ajena tampoco cambia', @c2, 1, 'issued', 0, 0, 0;
-- Envoltorio con el reloj real: la cuenta es obligatoria xd
EXEC #pagar_w N'CA-06: el envoltorio sin cuenta da dato faltante', @f, @p, NULL, @k, @eV;
EXEC #pagar_w N'CA-06: el envoltorio con la cuenta de recepcion da acceso denegado', @f, @p, @rec, @k, @eAD;
EXEC #igual N'CA-06: ningun intento no autorizado o incompleto cambio una fila de las tablas del pago', 'f06';

-- Tutor con cuenta: la cuenta del tutor, un menor con vinculo activo, un menor con el vinculo inactivo y un paciente de 18 anos o mas con vinculo activo xd
DECLARE @cta_t int, @tut int, @pm int, @cm int, @fm varchar(20), @cdm char(20), @mm decimal(12,2), @pm2 int, @cm2 int, @fm2 varchar(20), @cdm2 char(20), @mm2 decimal(12,2), @am int;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'pg' + CAST(@run AS varchar(4)) + '-tutor@prueba.local', 'x');
SET @cta_t = SCOPE_IDENTITY();
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento) VALUES (@cta_t, N'Prueba', N'PruebaPagoT' + CAST(@run AS nvarchar(4)), '1980-03-03');
SET @tut = SCOPE_IDENTITY();
EXEC #nuevo @run, 12, 1, 'issued', @doc, @e_mge, @room, @r, @menor, 0, @pm OUTPUT, @am OUTPUT, @cm OUTPUT, @fm OUTPUT, @cdm OUTPUT, @mm OUTPUT;
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pm, @tut, N'Madre', @cta_t);
SET @k = NEWID();
EXEC #pagar N'CA-06: el tutor activo de un menor paga la cita del menor', @fm, @pm, @cta_t, @k, 'approved', @L, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: el pago del tutor es matched', @ok, N'no fue matched';
EXEC #nuevo @run, 13, 1, 'issued', @doc, @e_mge, @room, @r, @menor, 0, @pm2 OUTPUT, @am OUTPUT, @cm2 OUTPUT, @fm2 OUTPUT, @cdm2 OUTPUT, @mm2 OUTPUT;
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula, activo, fecha_desvinculacion, id_cuenta_desvincula, motivo_fin)
VALUES (@pm2, @tut, N'Madre', @cta_t, 0, DATEADD(second, 1, SYSUTCDATETIME()), @cta_t, 'unlinked');
SET @k = NEWID();
EXEC #foto 'f06b';
EXEC #pagar N'CA-06: el tutor con el vinculo inactivo da acceso denegado', @fm2, @pm2, @cta_t, @k, 'approved', @L, @eAD;
EXEC #igual N'CA-06: el rechazo por vinculo inactivo no cambio una fila de las tablas del pago', 'f06b';
EXEC #chk N'CA-06: la cita del menor sin vinculo no cambia', @cm2, 1, 'issued', 0, 0, 0;
-- Regla provisional PD-4: el tutor de un paciente de 18 anos o mas no paga xd
EXEC #nuevo @run, 14, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p3 OUTPUT, @a3 OUTPUT, @c3 OUTPUT, @f3 OUTPUT, @cd3 OUTPUT, @m3 OUTPUT;
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@p3, @tut, N'Madre', @cta_t);
SET @k = NEWID();
EXEC #foto 'f06c';
EXEC #pagar N'CA-06 (regla provisional, PD-4): el tutor de un paciente de 18 anos o mas no paga (ACCOUNT_ACTION_NOT_ALLOWED)', @f3, @p3, @cta_t, @k, 'approved', @L, @eAA;
EXEC #igual N'CA-06 (regla provisional, PD-4): el rechazo del tutor no cambio una fila de las tablas del pago', 'f06c';
EXEC #chk N'CA-06 (regla provisional, PD-4): la cita del adulto no cambia', @c3, 1, 'issued', 0, 0, 0;
EXEC #pagar N'CA-06 (regla provisional, PD-4): la cuenta propia del adulto si paga', @f3, @p3, @a3, @k, 'approved', @L, 0;
-- Paciente registrado por recepcion sin cuenta (REC-03): ninguna cuenta puede verlo, asi que nadie puede pagar xd
EXEC #nuevo @run, 15, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 0, @p3 OUTPUT, @a3 OUTPUT, @c3 OUTPUT, @f3 OUTPUT, @cd3 OUTPUT, @m3 OUTPUT;
SET @k = NEWID();
EXEC #foto 'f06d';
EXEC #pagar N'CA-06 (comportamiento actual, pendiente de P-02 y P-31, PD-5): un paciente sin cuenta no tiene quien pague (cuenta de otro paciente)', @f3, @p3, @a, @k, 'approved', @L, @eAD;
EXEC #pagar N'CA-06 (comportamiento actual, pendiente de P-02 y P-31, PD-5): un paciente sin cuenta no tiene quien pague (recepcion)', @f3, @p3, @rec, @k, 'approved', @L, @eAD;
EXEC #igual N'CA-06 (PD-5): los dos rechazos del paciente sin cuenta no cambiaron una fila de las tablas del pago', 'f06d';
EXEC #chk N'CA-06 (PD-5): la cita del paciente sin cuenta sigue pendiente', @c3, 1, 'issued', 0, 0, 0;

-- ===== CA-07 y TC-03: vencimiento por el barrido (filtrado por los doctores de la corrida) xd
EXEC #nuevo @run, 20, 1, 'issued', @doc2, @e_mge, @room2, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @t = DATEADD(millisecond, 1, @L);
SET @ok = CASE WHEN (SELECT id_estado FROM dbo.fn_estado_efectivo_cita(0, 1, @L, DATEADD(day, 30, @t), @t)) = 3 AND (SELECT id_estado FROM dbo.fn_estado_efectivo_cita(0, 1, @L, DATEADD(day, 30, @t), @L)) = 1
                AND (SELECT id_estado FROM dbo.fn_estado_efectivo_cita(0, 2, @L, DATEADD(day, 30, @t), @t)) = 2 AND (SELECT id_estado FROM dbo.fn_estado_efectivo_cita(0, 1, NULL, DATEADD(day, 30, @t), @t)) = 1 THEN 1 ELSE 0 END;
-- La funcion es la de 009 (D-91): cinco parametros; aqui sin cita (id 0) y con inicio lejano, para que la inasistencia no intervenga xd
EXEC #verificar N'TC-03b: la funcion de estado efectivo es inclusiva en el plazo (1 en L, 3 en L mas 1 ms), no toca el estado 2 y deja en 1 el que no tiene plazo', @ok, N'la funcion no cumple';
SET @ok = CASE WHEN (SELECT id_estado FROM dbo.fn_estado_efectivo_cita(@c, (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @c), (SELECT fecha_limite_pago FROM dbo.cita WHERE id_cita = @c), (SELECT fecha_inicio FROM dbo.cita WHERE id_cita = @c), @t)) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'TC-03b: antes del barrido la funcion ya dice 3 para la cita vencida', @ok, N'la funcion no dice 3';
EXEC dbo.usp_vencer_citas @fecha_referencia = @t, @id_doctor = @doc2;
EXEC #chk N'CA-07 y TC-03 (a): el barrido vence la cita: estado 3 y linea expired, sin pago ni reembolso', @c, 3, 'expired', 0, 0, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 3 AND derecho_reembolso = 0.00 AND fecha_cancelacion = @t)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 3 AND tipo_actor = 'system'
                            AND motivo = N'Vencimiento del plazo de pago de 8 horas.' AND fecha_registro = @t)
                AND EXISTS (SELECT 1 FROM dbo.vw_bitacora_estado_cita WHERE folio_cita = @f AND actor = N'Proceso automático') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07 y TC-03 (a): derecho de reembolso cero, fecha de cancelacion y una fila 1 a 3 del proceso automatico', @ok, N'el vencimiento no quedo como se esperaba';
SET @ok = CASE WHEN (SELECT id_estado FROM dbo.fn_estado_efectivo_cita(@c, (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @c), (SELECT fecha_limite_pago FROM dbo.cita WHERE id_cita = @c), (SELECT fecha_inicio FROM dbo.cita WHERE id_cita = @c), @t)) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'TC-03b: el estado efectivo coincide con el estado almacenado despues del barrido', @ok, N'no coinciden';
EXEC dbo.usp_vencer_citas @fecha_referencia = @t, @id_doctor = @doc2;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'TC-03 (b): un segundo barrido no agrega filas (es idempotente)', @ok, N'hay mas de una fila';
-- El horario vencido queda libre: otra cita del mismo doctor y el mismo inicio se puede insertar xd
SET @x = 0;
BEGIN TRY
    EXEC #nuevo @run, 50, 1, 'issued', @doc2, @e_mge, @room2, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT, @ini20;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-07: el horario de una cita vencida se puede volver a agendar', @x, N'', 0;

-- TC-03 (c): el filtro por doctor une el filtro por paciente; lo que queda fuera de los dos no cambia xd
EXEC #nuevo @run, 21, 1, 'issued', @doc2, @e_mge, @room2, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
EXEC #nuevo @run, 22, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
EXEC #nuevo @run, 23, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p3 OUTPUT, @a3 OUTPUT, @c3 OUTPUT, @f3 OUTPUT, @cd3 OUTPUT, @m3 OUTPUT;
EXEC dbo.usp_vencer_citas @fecha_referencia = @t, @id_doctor = @doc2, @id_paciente = @p2;
EXEC #chk N'TC-03 (c): vence la cita del doctor filtrado', @c, 3, 'expired', 0, 0, 0;
EXEC #chk N'TC-03 (c): vence la cita del paciente filtrado', @c2, 3, 'expired', 0, 0, 0;
EXEC #chk N'TC-03 (c): la cita fuera de los filtros no cambia', @c3, 1, 'issued', 0, 0, 0;
-- TC-03 (e): un barrido dentro de una transaccion que se deshace no deja nada xd
EXEC #nuevo @run, 24, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
EXEC #foto 'f3e';
BEGIN TRANSACTION;
EXEC dbo.usp_vencer_citas @fecha_referencia = @t, @id_paciente = @p;
ROLLBACK TRANSACTION;
EXEC #igual N'TC-03 (e): el barrido deshecho dejo las tablas del pago exactamente como estaban', 'f3e';
EXEC #chk N'TC-03 (e): el barrido deshecho no deja cambios', @c, 1, 'issued', 0, 0, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'TC-03 (e): el barrido deshecho no deja bitacora', @ok, N'quedo una fila de bitacora';

-- ===== TC-03b: el detalle con el reloj real informa el estado efectivo sin escribir xd
EXEC #nuevo @run, 25, 1, 'issued', @doc, @e_mge, @room, @rn1, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
EXEC #nuevo @run, 26, 1, 'issued', @doc, @e_mge, @room, @rn2, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
EXEC #foto 'f3b';
DELETE FROM #pago;
CREATE TABLE #det (folio varchar(20), appointmentStatus nvarchar(100), paymentState varchar(12), paymentReference char(20), paymentDeadline datetime2(3), amount decimal(12,2),
                   currency char(3), paidAt datetime2(3), receiptAvailable bit, isFree bit);
INSERT INTO #det EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = @a, @id_paciente = @p, @folio = @f;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #det WHERE folio = @f AND paymentState = 'issued' AND paymentReference = @cd AND paymentDeadline IS NOT NULL AND amount = @m AND currency = 'MXN'
                            AND paidAt IS NULL AND receiptAvailable = 0 AND isFree = 0 AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 1)) THEN 1 ELSE 0 END;
EXEC #verificar N'TC-03b: el detalle de una cita con 10 minutos de plazo es issued con su referencia y su plazo', @ok, N'el detalle no cumple';
DELETE FROM #det;
INSERT INTO #det EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = @a2, @id_paciente = @p2, @folio = @f2;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #det WHERE paymentState = 'expired' AND paymentReference IS NULL AND paymentDeadline IS NULL AND receiptAvailable = 0
                            AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 3)) THEN 1 ELSE 0 END;
EXEC #verificar N'TC-03b: el detalle de una cita vencida hace un minuto es expired, sin referencia ni plazo y en estado 3, sin escribir', @ok, N'el detalle no cumple';
EXEC #chk N'TC-03b: el detalle no escribe: la cita vencida sigue en 1 en la base', @c2, 1, 'issued', 0, 0, 0;
SET @x = 0;
BEGIN TRY
    DELETE FROM #det;
    INSERT INTO #det EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = @a, @id_paciente = @p, @folio = @f2;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'Detalle: el folio de otro paciente da cita inexistente', @x, N'', @eNF;
SET @x = 0;
BEGIN TRY
    INSERT INTO #det EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = @a2, @id_paciente = @p, @folio = @f;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'Detalle: una cuenta sin relacion da acceso denegado', @x, N'', @eAD;
SET @x = 0;
BEGIN TRY
    INSERT INTO #det EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = @rec, @id_paciente = @p, @folio = @f;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'Detalle: la cuenta de recepcion da acceso denegado', @x, N'', @eAD;
SET @x = 0;
BEGIN TRY
    INSERT INTO #det EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = NULL, @id_paciente = @p, @folio = @f;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'Detalle: sin cuenta da dato faltante', @x, N'', @eV;
EXEC #igual N'TC-03b: el detalle (con el reloj real, con cita vencida y con sus errores) no cambio una fila de las tablas del pago', 'f3b';
-- D-67: el tutor ve lo mismo que el paciente aun despues de los 18 anos (la regla de pago de PD-4 no aplica a la lectura) xd
EXEC #nuevo @run, 27, 1, 'issued', @doc, @e_mge, @room, @rn1, @adulto, 1, @p3 OUTPUT, @a3 OUTPUT, @c3 OUTPUT, @f3 OUTPUT, @cd3 OUTPUT, @m3 OUTPUT;
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@p3, @tut, N'Madre', @cta_t);
DELETE FROM #det;
INSERT INTO #det EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = @cta_t, @id_paciente = @p3, @folio = @f3;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #det) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Detalle: el tutor activo de un paciente de 18 anos o mas lo ve (D-67)', @ok, N'no devolvio una fila';
-- El pago real con el reloj de la corrida: el envoltorio paga una cita creada hace 10 minutos xd
EXEC #nuevo @run, 28, 1, 'issued', @doc, @e_mge, @room, @rn3, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID();
EXEC #pagar_w N'Envoltorio: el pago con el reloj real de una cita creada hace 10 minutos es aprobado', @f, @p, @a, @k, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched' AND paymentState = 'paid' AND replayed = 0 AND ABS(DATEDIFF_BIG(second, paidAt, SYSUTCDATETIME())) < 120) THEN 1 ELSE 0 END;
EXEC #verificar N'Envoltorio: el resultado es matched con la hora del reloj real', @ok, N'no fue matched con la hora actual';
EXEC #pagar_w N'Envoltorio: la misma llave otra vez devuelve el resultado guardado', @f, @p, @a, @k, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched' AND replayed = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Envoltorio: la reproduccion trae replayed 1', @ok, N'no se reprodujo';

-- ===== TC-10: el plazo es la creacion mas 8 horas, nunca la hora de la cita xd
EXEC #nuevo @run, 29, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT, @i10;
SET @k = NEWID();
EXEC #pagar N'TC-10: una cita que empieza a 10 horas de la reserva se paga en el plazo de 8 horas', @f, @p, @a, @k, 'approved', @L, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched') THEN 1 ELSE 0 END;
EXEC #verificar N'TC-10: el resultado es matched aunque el inicio quede a menos de 48 horas', @ok, N'no fue matched';

-- ===== CA-09: el pago en cada estado de la cita xd
DECLARE @est tinyint = 2, @lin varchar(12), @nn int = 30;
WHILE @est <= 8
BEGIN
    SET @lin = CASE WHEN @est IN (2, 6, 7, 8) THEN 'paid' WHEN @est = 3 THEN 'expired' ELSE 'canceled' END;
    EXEC #nuevo @run, @nn, @est, @lin, @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
    SET @k = NEWID();
    SET @cs = CONCAT(N'CA-09: el pago en el estado ', @est);
    IF @est IN (2, 6, 7, 8)
    BEGIN
        EXEC #foto 'f09';
        EXEC #pagar @cs, @f, @p, @a, @k, 'approved', @L, 0;
        SET @cs = CONCAT(N'CA-09: el pago en el estado ', @est, N' solo agrego su evento duplicate (el resto de las tablas igual)');
        EXEC #igual @cs, 'f09', ',evento_proveedor_pago,';
        SET @cs = CONCAT(N'CA-09: el pago en el estado ', @est);
        SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'duplicate' AND paymentState = 'paid') THEN 1 ELSE 0 END;
        SET @cs = CONCAT(N'CA-09: el pago en el estado ', @est, N' da duplicate');
        EXEC #verificar @cs, @ok, N'no fue duplicate';
        SET @cs = CONCAT(N'CA-09: el estado ', @est, N' no cambia ni se cobra otra vez');
        EXEC #chk @cs, @c, @est, 'paid', 1, 1, 0;
    END
    ELSE
    BEGIN
        EXEC #pagar @cs, @f, @p, @a, @k, 'approved', @L, 0;
        SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'late' AND refundAmount = @m AND refundState = 'processing' AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = @est)) THEN 1 ELSE 0 END;
        SET @cs = CONCAT(N'CA-09: el pago en el estado ', @est, N' es late con el reembolso completo');
        EXEC #verificar @cs, @ok, N'no fue late con reembolso';
        SET @cs = CONCAT(N'CA-09: el estado ', @est, N' no cambia, la linea sigue como estaba y hay un pago y un reembolso');
        EXEC #chk @cs, @c, @est, @lin, 1, 1, 1;
        SET @k2 = NEWID();
        SET @cs = CONCAT(N'CA-09: un segundo intento en el estado ', @est);
        EXEC #foto 'f09b';
        EXEC #pagar @cs, @f, @p, @a, @k2, 'approved', @L, 0;
        SET @cs = CONCAT(N'CA-09: el segundo intento en el estado ', @est, N' solo agrego su evento duplicate (el resto de las tablas igual)');
        EXEC #igual @cs, 'f09b', ',evento_proveedor_pago,';
        SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'duplicate' AND refundAmount IS NULL) THEN 1 ELSE 0 END;
        SET @cs = CONCAT(N'CA-09: el segundo intento en el estado ', @est, N' da duplicate');
        EXEC #verificar @cs, @ok, N'no fue duplicate';
        SET @cs = CONCAT(N'CA-09: el segundo intento en el estado ', @est, N' no crea otro pago ni otro reembolso');
        EXEC #chk @cs, @c, @est, @lin, 2, 1, 1;
    END;
    SET @est += 1; SET @nn += 1;
END;
-- Cita gratuita (seguimiento o reposicion, D-80): no tiene linea xd
EXEC #nuevo @run, 40, 2, 'none', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID();
EXEC #foto 'f09g';
EXEC #pagar N'CA-09: una cita gratuita no tiene pago pendiente', @f, @p, @a, @k, 'approved', @L, @eNA;
EXEC #igual N'CA-09: el rechazo de la cita gratuita no cambio una fila de las tablas del pago', 'f09g';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE clave_deduplicacion LIKE '%' + LOWER(CONVERT(char(36), @k))) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-09: la cita gratuita no deja evento', @ok, N'hay un evento';
DELETE FROM #det;
INSERT INTO #det EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = @a, @id_paciente = @p, @folio = @f;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #det WHERE paymentState = 'none' AND isFree = 1 AND receiptAvailable = 0 AND paymentReference IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-09: el detalle de la cita gratuita es none y gratuita', @ok, N'el detalle no cumple';

-- ===== CA-10 (solo los datos; el PDF y su ruta esperan al dueno, PD-7): datos del comprobante xd
CREATE TABLE #comp (folio varchar(20), patient nvarchar(200), specialty nvarchar(100), doctor nvarchar(200), startAt datetime2(3), endAt datetime2(3), room nvarchar(60), appointmentStatus nvarchar(100),
                    amount decimal(12,2), currency char(3), paidAt datetime2(3), transactionId varchar(60), paymentReference char(20), policyName nvarchar(60),
                    fullRefundHours smallint, partialRefundHours smallint, fullRefundPercent decimal(5,2), partialRefundPercent decimal(5,2), lateRefundPercent decimal(5,2));
EXEC #nuevo @run, 41, 2, 'paid', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @a, @id_paciente = @p, @folio = @f;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #comp WHERE folio = @f AND amount = @m AND currency = 'MXN' AND paidAt = @r AND transactionId LIKE 'PGT-%' AND paymentReference = @cd
                            AND room = N'Consultorio ' + (SELECT codigo FROM dbo.consultorio WHERE id_consultorio = @room) AND fullRefundPercent = 100.00 AND doctor IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10 (datos): una cita pagada devuelve su comprobante con el monto, la transaccion, el consultorio y la politica', @ok, N'los datos del comprobante no cumplen';
-- Regresion (hallazgo de Codex): el comprobante dice el estado efectivo (D-91). Pasado inicio + 15 minutos sin llegada ni receta y antes de que el barrido guarde el 7, ya es No acudio xd
DELETE FROM #comp;
EXEC #nuevo @run, 72, 2, 'paid', @doc, @e_mge, @room, @r, @adulto, 1, @p3 OUTPUT, @a3 OUTPUT, @c3 OUTPUT, @f3 OUTPUT, @cd3 OUTPUT, @m3 OUTPUT, '2026-01-05T10:00:00';
SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @c3) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10 (datos): la cita pasada sigue guardada en 2 (el barrido no corrio)', @ok, N'la cita no esta en 2';
INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @a3, @id_paciente = @p3, @folio = @f3;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #comp WHERE folio = @f3 AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 7)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10 (datos): el comprobante de una cita pasada sin llegada ni receta dice No acudio antes del barrido (D-91)', @ok, N'el comprobante dice el estado guardado';
EXEC #nuevo @run, 42, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
SET @x = 0;
BEGIN TRY
    DELETE FROM #comp;
    INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @a2, @id_paciente = @p2, @folio = @f2;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-10 (datos): una cita sin pagar no tiene comprobante', @x, N'', @eRC;
EXEC #nuevo @run, 43, 3, 'expired', @doc, @e_mge, @room, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
SET @x = 0;
BEGIN TRY
    INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @a2, @id_paciente = @p2, @folio = @f2;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-10 (datos): una cita vencida no tiene comprobante', @x, N'', @eRC;
EXEC #nuevo @run, 44, 2, 'none', @doc, @e_mge, @room, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
EXEC #foto 'f10';
SET @x = 0;
BEGIN TRY
    INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @a2, @id_paciente = @p2, @folio = @f2;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-10 (datos): una cita gratuita no tiene comprobante', @x, N'', @eRC;
SET @x = 0;
BEGIN TRY
    INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @a2, @id_paciente = @p2, @folio = @f;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-10 (datos): el folio de otro paciente con la cuenta propia da cita inexistente', @x, N'', @eNF;
SET @x = 0;
BEGIN TRY
    INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @a2, @id_paciente = @p, @folio = @f;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-10 (datos): una cuenta sin relacion da acceso denegado', @x, N'', @eAD;
SET @x = 0;
BEGIN TRY
    INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @rec, @id_paciente = @p, @folio = @f;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-10 (datos): la cuenta de recepcion da acceso denegado', @x, N'', @eAD;
SET @x = 0;
BEGIN TRY
    INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @caj, @id_paciente = @p, @folio = @f;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-10 (datos): la cuenta de caja da acceso denegado', @x, N'', @eAD;
SET @x = 0;
BEGIN TRY
    INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = NULL, @id_paciente = @p, @folio = @f;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-10 (datos): sin cuenta da dato faltante', @x, N'', @eV;
EXEC #igual N'CA-10 (datos): los rechazos del comprobante no cambiaron una fila de las tablas del pago', 'f10';
-- El tutor de un paciente de 18 anos o mas descarga lo mismo que el paciente (D-67, D-52) xd
EXEC #nuevo @run, 45, 2, 'paid', @doc, @e_mge, @room, @r, @adulto, 1, @p3 OUTPUT, @a3 OUTPUT, @c3 OUTPUT, @f3 OUTPUT, @cd3 OUTPUT, @m3 OUTPUT;
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@p3, @tut, N'Madre', @cta_t);
DELETE FROM #comp;
INSERT INTO #comp EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = @cta_t, @id_paciente = @p3, @folio = @f3;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #comp) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10 (datos): el tutor activo de un paciente de 18 anos o mas obtiene el comprobante (D-67, D-52)', @ok, N'no devolvio una fila';
-- Ninguna columna clinica ni la carga cruda xd
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = 1, @id_paciente = 1, @folio = ''x''', NULL, 0))
                AND NOT EXISTS (SELECT 1 FROM sys.dm_exec_describe_first_result_set(N'EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = 1, @id_paciente = 1, @folio = ''x''', NULL, 0)
                                WHERE name LIKE '%carga%' OR name LIKE '%payload%' OR name LIKE '%diagn%' OR name LIKE '%receta%' OR name LIKE '%prescription%' OR name LIKE '%finding%' OR name LIKE '%hallazgo%'
                                   OR name LIKE '%motivo%' OR name LIKE '%record%' OR name LIKE '%expediente%') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10 (datos): el comprobante no trae columnas clinicas ni la carga cruda', @ok, N'hay columnas no permitidas';

-- ===== CA-12: atomicidad y retroceso xd
EXEC #nuevo @run, 46, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID();
EXEC #foto 'f12a';
BEGIN TRANSACTION;
EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = @f, @id_paciente = @p, @id_cuenta_actor = @a, @clave_idempotencia = @k, @resultado_simulado = 'approved', @fecha_referencia = @L;
ROLLBACK TRANSACTION;
EXEC #igual N'CA-12 (a): el pago deshecho dejo las tablas del pago exactamente como estaban', 'f12a';
EXEC #chk N'CA-12 (a): un pago deshecho no deja evento, pago ni cambio de estado', @c, 1, 'issued', 0, 0, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12 (a): el pago deshecho no deja bitacora', @ok, N'quedo una fila de bitacora';
EXEC #pagar N'CA-12 (a): despues del retroceso la misma llave paga una sola vez', @f, @p, @a, @k, 'approved', @L, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched' AND replayed = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12 (a): el resultado es matched y no una reproduccion', @ok, N'no fue matched';
EXEC #pagar N'CA-12 (a): repetirla devuelve la reproduccion', @f, @p, @a, @k, 'approved', @L, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pago WHERE outcome = 'matched' AND replayed = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12 (a): la repeticion es una reproduccion', @ok, N'no se reprodujo';
EXEC #chk N'CA-12 (a): un solo evento y un solo pago', @c, 2, 'paid', 1, 1, 0;
-- CA-12 (b): un choque tecnico (otro pago ya usa la transaccion que se generaria) sale como error y no deja nada xd
EXEC #nuevo @run, 47, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
EXEC #nuevo @run, 48, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p2 OUTPUT, @a2 OUTPUT, @c2 OUTPUT, @f2 OUTPUT, @cd2 OUTPUT, @m2 OUTPUT;
SET @k = NEWID();
SET @txn = 'SIMTXN-' + RTRIM(@cd) + '-' + REPLACE(LOWER(CONVERT(char(36), @k)), '-', '');
INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
VALUES ((SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita = @c2), 'pgt-choque-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @r, @r);
INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
VALUES ((SELECT id_linea_captura FROM dbo.linea_captura WHERE id_cita = @c2), SCOPE_IDENTITY(), @txn, @m2, @r, @r);
EXEC #foto 'f12b';
EXEC #pagar N'CA-12 (b): un choque de transaccion sale como error tecnico (2627)', @f, @p, @a, @k, 'approved', @L, 2627;
EXEC #igual N'CA-12 (b): el choque de transaccion no cambio una fila de las tablas del pago', 'f12b';
EXEC #chk N'CA-12 (b): el choque no deja evento, pago ni cambio de estado', @c, 1, 'issued', 0, 0, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE clave_deduplicacion = 'SIM-EVT-' + RTRIM(@cd) + '-' + LOWER(CONVERT(char(36), @k))) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12 (b): no queda un evento con esa llave', @ok, N'quedo un evento';

-- ===== RN-17: la bitacora del pago no se puede modificar ni borrar xd
EXEC #nuevo @run, 49, 1, 'issued', @doc, @e_mge, @room, @r, @adulto, 1, @p OUTPUT, @a OUTPUT, @c OUTPUT, @f OUTPUT, @cd OUTPUT, @m OUTPUT;
SET @k = NEWID();
EXEC #pagar N'RN-17: pago que genera la fila de bitacora', @f, @p, @a, @k, 'approved', @L, 0;
SET @x = 0;
BEGIN TRY
    UPDATE dbo.bitacora_estado_cita SET motivo = N'cambio' WHERE id_cita = @c AND id_estado_cita_nuevo = 2;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'RN-17: la fila de bitacora 1 a 2 no se actualiza (51100)', @x, N'', @eIM;
SET @x = 0;
BEGIN TRY
    DELETE FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_nuevo = 2;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'RN-17: la fila de bitacora 1 a 2 no se borra (51100)', @x, N'', @eIM;

-- ===== CA-11: la aplicacion ejecuta los tres puntos de entrada y nada mas xd
INSERT INTO #cfg (usuario)
SELECT TOP (1) m.name
FROM sys.database_role_members AS rm
JOIN sys.database_principals AS ro ON ro.principal_id = rm.role_principal_id AND ro.name = N'rol_portal_paciente'
JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id AND m.type = 'S'
ORDER BY m.name;
IF EXISTS (SELECT 1 FROM #cfg WHERE usuario IS NOT NULL)
BEGIN
    DECLARE @sql nvarchar(max);
    SET @sql = CONCAT(N'EXEC dbo.usp_pagar_cita_simulado @folio = ''CIT-2027-999999'', @id_paciente = ', @p, N', @id_cuenta_actor = ', @a, N', @clave_idempotencia = ''', CAST(NEWID() AS varchar(36)), N''';');
    EXEC #como_app N'CA-11: la aplicacion ejecuta usp_pagar_cita_simulado (da cita inexistente con una cuenta valida, no 229)', @sql, @eNF;
    SET @sql = CONCAT(N'EXEC dbo.usp_detalle_pago_cita @id_cuenta_actor = ', @a, N', @id_paciente = ', @p, N', @folio = ''CIT-2027-999999'';');
    EXEC #como_app N'CA-11: la aplicacion ejecuta usp_detalle_pago_cita (da cita inexistente, no 229)', @sql, @eNF;
    SET @sql = CONCAT(N'EXEC dbo.usp_datos_comprobante_cita @id_cuenta_actor = ', @a, N', @id_paciente = ', @p, N', @folio = ''CIT-2027-999999'';');
    EXEC #como_app N'CA-11: la aplicacion ejecuta usp_datos_comprobante_cita (da cita inexistente, no 229)', @sql, @eNF;
    SET @sql = N'SELECT COUNT(*) FROM dbo.vw_estado_pago_cita;';
    EXEC #como_app N'CA-11: la aplicacion no lee vw_estado_pago_cita (229)', @sql, 229;
    SET @sql = N'SELECT * FROM dbo.fn_estado_efectivo_cita(0, 1, NULL, NULL, NULL);';
    EXEC #como_app N'CA-11: la aplicacion no ejecuta fn_estado_efectivo_cita (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = ''CIT-2027-999999'', @id_paciente = 1, @id_cuenta_actor = 1, @clave_idempotencia = ''00000000-0000-0000-0000-000000000000'';';
    EXEC #como_app N'CA-11: la aplicacion no ejecuta usp_pagar_cita_simulado_con_referencia (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_crear_reembolso @id_cita = 1, @id_pago_en_linea = 1, @porcentaje = 100, @origen = ''unapplied_payment'', @id_caso = NULL, @tipo_creador = ''system'', @id_cuenta_creador = NULL, @ref = ''2027-01-01'';';
    EXEC #como_app N'CA-11: la aplicacion no ejecuta usp_crear_reembolso (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_vencer_citas;';
    EXEC #como_app N'CA-11: la aplicacion no ejecuta usp_vencer_citas (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = 1, @id_doctor = 1, @id_especialidad = 1, @fecha_inicio = ''2027-01-01'', @fecha_referencia = ''2026-12-01'';';
    EXEC #como_app N'CA-11: la aplicacion no ejecuta usp_agendar_cita_con_referencia (229)', @sql, 229;
    SET @sql = N'INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion) VALUES (1, 1, ''x'', 1, SYSUTCDATETIME(), SYSUTCDATETIME());';
    EXEC #como_app N'CA-11: la aplicacion no inserta en pago_en_linea (229)', @sql, 229;
    SET @sql = N'INSERT INTO dbo.evento_proveedor_pago (clave_deduplicacion, carga_cruda) VALUES (''x'', N''{}'');';
    EXEC #como_app N'CA-11: la aplicacion no inserta en evento_proveedor_pago (229)', @sql, 229;
    SET @sql = N'SELECT COUNT(*) FROM dbo.evento_proveedor_pago;';
    EXEC #como_app N'CA-11: la aplicacion no lee evento_proveedor_pago (229)', @sql, 229;
    SET @sql = N'UPDATE dbo.linea_captura SET estado = ''paid'' WHERE id_linea_captura = 0;';
    EXEC #como_app N'CA-11: la aplicacion no actualiza linea_captura (229)', @sql, 229;
    SET @sql = N'UPDATE dbo.cita SET id_estado_cita = 2 WHERE id_cita = 0;';
    EXEC #como_app N'CA-11: la aplicacion no escribe cita directo (229)', @sql, 229;
    SET @sql = N'UPDATE dbo.bitacora_estado_cita SET motivo = N''x'' WHERE id_bitacora_estado_cita = 0;';
    EXEC #como_app N'CA-11: la aplicacion no actualiza la bitacora de estados (229)', @sql, 229;
    SET @sql = N'DELETE FROM dbo.bitacora_estado_cita WHERE id_bitacora_estado_cita = 0;';
    EXEC #como_app N'CA-11: la aplicacion no borra de la bitacora de estados (229)', @sql, 229;
END
ELSE
    -- Sin usuario de la aplicacion las comprobaciones de permisos no corren: eso es una falla, no un caso omitido xd
    EXEC #verificar N'CA-11: hay un usuario de la aplicacion en rol_portal_paciente para comprobar los permisos', 0, N'sin usuario de la aplicacion en rol_portal_paciente; las comprobaciones de permisos no corrieron';

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
