/*
  prueba_compras_servicios_hospital.sql xd
  Prueba autocontenida de la compra de servicios en el hospital (021_d94_servicios_hospital.sql y 031, D-94 fase 9, D-105 a D-111, SPEC-007 seccion
  «Compra en el hospital (D-94)»): registro por recepcion (P1), reprogramacion (P2), venta de caja con servicios (P3), revision de la incidencia (P5),
  lecturas de caja, recepcion y administracion, y permisos de la aplicacion (D-51) xd
  Crea sus propios servicios, especialidad, medicamento, pacientes y cliente con el prefijo 'PruebaCatD94' (prueba_catalogos_admin tolera los servicios inactivos 'PruebaCat%') y un numero de corrida nuevo, asi que se puede correr varias
  veces. Toda regla de tiempo se prueba por los procedimientos _con_referencia con instantes fijos en UTC (dia local 2030-03-04 y siguientes, hora
  local = UTC - 6), nunca con el reloj de pared. La llegada, el Realizado y la incidencia del sistema se siembran como dbo: son del carril servicios-a xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_compras_servicios_hospital.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. No desactiva disparadores ni
  restricciones ni borra filas xd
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
CREATE TABLE #ctx (k varchar(30) NOT NULL PRIMARY KEY, v nvarchar(600) NULL);
CREATE TABLE #rec (saleId int, folio varchar(20), soldAt datetime2(3), cashierId varchar(20), buyer nvarchar(400), buyerKind varchar(10), prescriptionSource varchar(10),
                   prescriptionFolio varchar(20), documentAction varchar(16), lineCount int, total decimal(12,2), status nvarchar(30), alreadyCollected bit);
CREATE TABLE #s_med (id int, nombre nvarchar(120), fraccion varchar(3), receta bit, antibiotico bit, existencia int);
CREATE TABLE #s_stock (id int, existencia int);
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

-- Sustituye {clave} por su valor de #ctx, ejecuta y compara el numero de error esperado (0 = exito); @como_app = 1 ejecuta como el usuario de la aplicacion xd
CREATE PROCEDURE #esperar @caso nvarchar(200), @sql nvarchar(max), @esperado int, @como_app bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @usuario sysname = (SELECT v FROM #ctx WHERE k = 'usuario_app');
    SELECT @sql = REPLACE(@sql, N'{' + k + N'}', ISNULL(v, N'NULL')) FROM #ctx;
    BEGIN TRY
        IF @como_app = 1 EXECUTE AS USER = @usuario;
        EXEC sys.sp_executesql @sql;
        IF @como_app = 1 REVERT;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
        IF @como_app = 1 AND USER_NAME() = @usuario REVERT;
    END CATCH;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 160));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Registro de una compra (P1) por el procedimiento interno con la recepcionista REC-00001 y una referencia fija xd
CREATE PROCEDURE #registro @caso nvarchar(200), @esperado int, @clave nvarchar(60), @persona nvarchar(200), @lineas nvarchar(max), @total nvarchar(40), @ref nvarchar(40)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sql nvarchar(max) = N'EXEC dbo.usp_registrar_compra_servicios_con_referencia @id_cuenta_recepcion = {rc}, @clave_registro = '''
        + REPLACE(@clave, N'''', N'''''') + N''', ' + @persona + N', @lineas = N''' + REPLACE(@lineas, N'''', N'''''') + N''', @total_esperado = ' + @total
        + N', @fecha_referencia = ''' + @ref + N''';';
    EXEC #esperar @caso, @sql, @esperado;
END;
GO

-- Venta (P3) por el procedimiento interno con el cajero CAJ-00001 y una referencia fija; un exito guarda el recibo en #rec xd
CREATE PROCEDURE #cobro @caso nvarchar(200), @esperado int, @token nvarchar(60), @comprador nvarchar(200), @lineas nvarchar(max), @total nvarchar(40), @ref nvarchar(40)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @sql nvarchar(max) = CASE WHEN @esperado = 0 THEN N'DELETE FROM #rec; INSERT INTO #rec EXEC ' ELSE N'EXEC ' END
        + N'dbo.usp_cobrar_venta_con_referencia @id_cuenta_cajero = {cj}, @token_cobro = ''' + REPLACE(@token, N'''', N'''''') + N''', ' + @comprador
        + N', @lineas = N''' + REPLACE(@lineas, N'''', N'''''') + N''', @total_esperado = ' + @total + N', @fecha_referencia = ''' + @ref + N''';';
    EXEC #esperar @caso, @sql, @esperado;
END;
GO

-- Fotografia de todo lo que un rechazo no debe tocar: filas y huella SHA-256 del contenido de las tablas de ventas y de servicios y la existencia por id xd
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @v nvarchar(800) = CONCAT(
        (SELECT COUNT(*) FROM dbo.venta), N'/', (SELECT COUNT(*) FROM dbo.linea_venta), N'/', (SELECT COUNT(*) FROM dbo.reserva_servicio), N'/',
        (SELECT COUNT(*) FROM dbo.solicitud_servicio), N'/', (SELECT COUNT(*) FROM dbo.incidencia_servicio_sin_pagar), N'/', (SELECT COUNT(*) FROM dbo.bitacora_solicitud_servicio), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.venta ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.linea_venta ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.reserva_servicio ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.solicitud_servicio ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.incidencia_servicio_sin_pagar ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.bitacora_solicitud_servicio ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT id_medicamento, existencia FROM dbo.medicamento ORDER BY id_medicamento FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2));
    DELETE FROM #ctx WHERE k = @nombre;
    INSERT INTO #ctx (k, v) VALUES (@nombre, @v);
END;
GO

CREATE PROCEDURE #igual @caso nvarchar(200), @nombre varchar(30), @solo_resultado bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #foto '#actual';
    DECLARE @ok bit = CASE WHEN (SELECT v FROM #ctx WHERE k = @nombre) = (SELECT v FROM #ctx WHERE k = '#actual') THEN 1 ELSE 0 END;
    IF @solo_resultado = 1
    BEGIN
        DELETE FROM #ctx WHERE k = '#igual';
        INSERT INTO #ctx (k, v) VALUES ('#igual', CAST(@ok AS nvarchar(1)));
        RETURN;
    END;
    EXEC #verificar @caso, @ok, N'el rechazo escribio ventas, compras, solicitudes, incidencias, bitacora o cambio una existencia';
END;
GO

-- Guarda el id de la solicitud de una compra (por su clave de registro y su servicio) en #ctx con el nombre dado xd
CREATE PROCEDURE #solicitud @nombre varchar(30), @clave nvarchar(60), @servicio varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id int = (SELECT TOP (1) ss.id_solicitud_servicio FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
                       WHERE r.clave_registro = @clave AND ss.id_servicio = CAST((SELECT v FROM #ctx WHERE k = @servicio) AS int));
    DELETE FROM #ctx WHERE k = @nombre;
    INSERT INTO #ctx (k, v) VALUES (@nombre, CAST(@id AS nvarchar(20)));
END;
GO

-- Compara los nombres de columna de un resultado con una lista exacta xd
CREATE PROCEDURE #columnas @caso nvarchar(200), @consulta nvarchar(400), @esperadas nvarchar(800)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @reales nvarchar(800) = (SELECT STRING_AGG(CAST(name AS nvarchar(max)), N',') WITHIN GROUP (ORDER BY column_ordinal)
                                     FROM sys.dm_exec_describe_first_result_set(@consulta, NULL, 0));
    DECLARE @ok bit = CASE WHEN @reales = @esperadas THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @ok, @reales;
END;
GO

-- ===== Preparacion xd
DECLARE @ok bit, @sql nvarchar(max);
DECLARE @run int = ABS(CHECKSUM(NEWID())) % 9000 + 1000;
WHILE EXISTS (SELECT 1 FROM dbo.servicio WHERE nombre LIKE N'PruebaCatD94' + CAST(@run AS nvarchar(4)) + N'%')
    SET @run = ABS(CHECKSUM(NEWID())) % 9000 + 1000;
DECLARE @pref nvarchar(20) = N'PruebaCatD94' + CAST(@run AS nvarchar(4));
DECLARE @usuario sysname = (SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
                            JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id AND r.name = N'rol_portal_paciente'
                            JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id ORDER BY dp.name);
DECLARE @rc int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001' AND activo = 1);
DECLARE @cj int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001' AND activo = 1);
DECLARE @ad int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001' AND activo = 1);
DECLARE @tec int = (SELECT TOP (1) t.id_tecnico FROM dbo.tecnico AS t JOIN dbo.empleado AS e ON e.id_empleado = t.id_tecnico WHERE e.activo = 1 ORDER BY t.id_tecnico);
-- Especialidad propia de la corrida (activa durante la prueba, inactiva al final) para no ligar servicios de prueba a una de la semilla; @esp2 es de la semilla xd
DECLARE @codigo char(3) = CHAR(65 + @run % 26) + CHAR(65 + (@run / 26) % 26) + 'Q';
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @codigo)
    SET @codigo = CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + 'Q';
INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta, activo) VALUES (@pref + N'E', @codigo, 500.00, 1);
DECLARE @esp int = SCOPE_IDENTITY();
DECLARE @esp2 int = (SELECT TOP (1) id_especialidad FROM dbo.especialidad WHERE activo = 1 AND id_especialidad <> @esp ORDER BY id_especialidad);
DECLARE @sp int = (SELECT id_servicio FROM dbo.servicio WHERE es_personalizado = 1 AND activo = 1);
INSERT INTO #ctx (k, v) VALUES ('run', CAST(@run AS nvarchar(10))), ('pref', @pref), ('usuario_app', @usuario), ('rc', CAST(@rc AS nvarchar(20))),
    ('cj', CAST(@cj AS nvarchar(20))), ('ad', CAST(@ad AS nvarchar(20))), ('esp', CAST(@esp AS nvarchar(20))), ('esp2', CAST(@esp2 AS nvarchar(20))),
    ('sp', CAST(@sp AS nvarchar(20)));
SET @ok = CASE WHEN @usuario IS NOT NULL AND @rc IS NOT NULL AND @cj IS NOT NULL AND @ad IS NOT NULL AND @tec IS NOT NULL AND @esp2 IS NOT NULL AND @sp IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: usuario de la aplicacion, REC-00001, CAJ-00001, ADM-00001, un tecnico, dos especialidades y el servicio personalizado', @ok,
    N'faltan cuentas, tecnico, especialidades o el personalizado de la semilla';

-- Servicios de la corrida: S1 general que se paga antes (150), S0 general de pago despues (80, bandera apagada), SE de especialidad ligado a @esp (200),
-- SI inactivo. Se insertan como dbo para no depender del catalogo de 007 xd
INSERT INTO dbo.servicio (nombre, precio, ambito, reservable_en_linea, se_paga_antes, activo) VALUES (@pref + N'S1', 150.00, 'general', 0, 1, 1);
INSERT INTO #ctx (k, v) VALUES ('s1', CAST(SCOPE_IDENTITY() AS nvarchar(20)));
INSERT INTO dbo.servicio (nombre, precio, ambito, reservable_en_linea, se_paga_antes, activo) VALUES (@pref + N'S0', 80.00, 'general', 0, 0, 1);
INSERT INTO #ctx (k, v) VALUES ('s0', CAST(SCOPE_IDENTITY() AS nvarchar(20)));
INSERT INTO dbo.servicio (nombre, precio, ambito, reservable_en_linea, se_paga_antes, activo) VALUES (@pref + N'SE', 200.00, 'specialty', 0, 1, 1);
INSERT INTO #ctx (k, v) VALUES ('se', CAST(SCOPE_IDENTITY() AS nvarchar(20)));
INSERT INTO dbo.especialidad_servicio (id_especialidad, id_servicio, activo) VALUES (@esp, CAST((SELECT v FROM #ctx WHERE k = 'se') AS int), 1);
INSERT INTO dbo.servicio (nombre, precio, ambito, reservable_en_linea, se_paga_antes, activo) VALUES (@pref + N'SI', 60.00, 'general', 0, 1, 0);
INSERT INTO #ctx (k, v) VALUES ('si', CAST(SCOPE_IDENTITY() AS nvarchar(20)));

-- Medicamento de fraccion VI (10.00) con 100 piezas, por los procedimientos del administrador xd
SET @sql = N'INSERT INTO #s_med EXEC dbo.usp_crear_medicamento @identificador_administrador = ''ADM-00001'', @nombre = N''{pref}M'', @presentacion = N''caja'', @unidad_venta = N''pieza'', @precio_unitario = 10.00, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Preparacion: medicamento de la corrida', @sql, 0;
INSERT INTO #ctx (k, v) SELECT 'm', CAST(id AS nvarchar(20)) FROM #s_med;
SET @sql = N'INSERT INTO #s_stock EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = ''ADM-00001'', @id_medicamento = {m}, @cantidad = 100, @motivo = N''Entrada de prueba'';';
EXEC #esperar N'Preparacion: entrada de inventario del medicamento', @sql, 0;

-- Personas: paciente P, paciente P2, paciente inactivo y un cliente sin cuenta xd
DECLARE @cta int, @id int;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'd94' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (@cta, N'Prueba', @pref + N'P', '1990-01-01', 'PRDA' + CAST(@run AS char(4)) + '01HABCDEA0');
INSERT INTO #ctx (k, v) VALUES ('p', CAST(SCOPE_IDENTITY() AS nvarchar(20)));
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (N'Prueba', @pref + N'Q', '1990-02-01', 'PRDB' + CAST(@run AS char(4)) + '01HABCDEA0');
INSERT INTO #ctx (k, v) VALUES ('p2', CAST(SCOPE_IDENTITY() AS nvarchar(20)));
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp, activo) VALUES (N'Prueba', @pref + N'I', '1990-03-01', 'PRDC' + CAST(@run AS char(4)) + '01HABCDEA0', 0);
INSERT INTO #ctx (k, v) VALUES ('poff', CAST(SCOPE_IDENTITY() AS nvarchar(20)));
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, genero, fecha_nacimiento, telefono, id_cuenta_registro) VALUES (N'Prueba', @pref + N'C', 'female', '1992-01-01', '5550000000', @rc);
INSERT INTO #ctx (k, v) VALUES ('c', CAST(SCOPE_IDENTITY() AS nvarchar(20)));

EXEC #foto 'f0';
BEGIN TRANSACTION;
UPDATE dbo.solicitud_servicio SET precio_unitario = precio_unitario WHERE id_solicitud_servicio = (SELECT MIN(id_solicitud_servicio) FROM dbo.solicitud_servicio);
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_nuevo, tipo_actor, fecha_registro)
SELECT MIN(id_solicitud_servicio), 'request', N'x', 'system', '2030-01-01' FROM dbo.solicitud_servicio;
EXEC #igual N'', 'f0', 1;
SET @ok = CASE WHEN (SELECT v FROM #ctx WHERE k = '#igual') = N'0' THEN 1 ELSE 0 END;
ROLLBACK TRANSACTION;
EXEC #verificar N'Autoprueba: una fila nueva de bitacora hace fallar la comparacion de la fotografia', @ok, N'la fotografia no detecto el cambio';
EXEC #igual N'', 'f0', 1;
SET @ok = CASE WHEN (SELECT v FROM #ctx WHERE k = '#igual') = N'1' THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: tras deshacer el cambio la fotografia vuelve a ser igual', @ok, N'no volvio a ser igual';
GO

-- ===== P1: forma y reglas del registro (todas antes de escribir) xd
-- Dia D = 2030-03-04 local; 10:00 local = 16:00 UTC. Inicio de 12:00 local = '2030-03-04T12:00:00-06:00' xd
EXEC #foto 'f1';
EXEC #registro N'P1 forma: clave con espacio (51009)', 51009, N'clave mala', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 forma: paciente y cliente a la vez (51009)', 51009, N'{run}-x1', N'@id_paciente = {p}, @id_cliente_sin_cuenta = {c}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 forma: ninguna persona (51009)', 51009, N'{run}-x2', N'@id_paciente = NULL', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 forma: arreglo vacio (51009)', 51009, N'{run}-x3', N'@id_paciente = {p}', N'[]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 forma: llave desconocida (51009)', 51009, N'{run}-x4', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00","cantidad":1}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 forma: inicio sin desfase (51009)', 51009, N'{run}-x5', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 forma: el mismo servicio dos veces en el mismo horario (51009)', 51009, N'{run}-x6', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"},{"idServicio":{s1},"inicio":"2030-03-04T18:00:00Z"}]', N'300.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 rejilla: inicio a las 12:10 (51131)', 51131, N'{run}-x7', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:10:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'D-94-1 N1: recepcion a las 21:00:00.000 local no registra (51120, PROVISIONAL sin ID 9)', 51120, N'{run}-x8', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-05T12:00:00-06:00"}]', N'150.00', N'2030-03-05T03:00:00';
EXEC #registro N'D-94-1 N1: recepcion a las 06:59:59.999 local no registra (51120)', 51120, N'{run}-x9', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-05T12:00:00-06:00"}]', N'150.00', N'2030-03-05T12:59:59.999';
EXEC #registro N'P1 persona: paciente inactivo (51007)', 51007, N'{run}-xa', N'@id_paciente = {poff}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 persona: paciente inexistente (51038)', 51038, N'{run}-xb', N'@id_paciente = 2147483647', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 persona: cliente sin cuenta inexistente (51038)', 51038, N'{run}-xc', N'@id_cliente_sin_cuenta = 2147483647', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'D-108: recepcion no ofrece el Servicio personalizado (51130)', 51130, N'{run}-xd', N'@id_paciente = {p}', N'[{"idServicio":{sp},"inicio":"2030-03-04T12:00:00-06:00"}]', N'100.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 servicio inactivo (51130)', 51130, N'{run}-xe', N'@id_paciente = {p}', N'[{"idServicio":{si},"inicio":"2030-03-04T12:00:00-06:00"}]', N'60.00', N'2030-03-04T16:00:00';
EXEC #registro N'D-96: servicio de especialidad sin especialidad (51130)', 51130, N'{run}-xf', N'@id_paciente = {p}', N'[{"idServicio":{se},"inicio":"2030-03-04T12:00:00-06:00"}]', N'200.00', N'2030-03-04T16:00:00';
EXEC #registro N'D-96: servicio de especialidad con una especialidad no ligada (51130)', 51130, N'{run}-xg', N'@id_paciente = {p}', N'[{"idServicio":{se},"inicio":"2030-03-04T12:00:00-06:00","idEspecialidad":{esp2}}]', N'200.00', N'2030-03-04T16:00:00';
EXEC #registro N'D-96: servicio general con especialidad (51130)', 51130, N'{run}-xh', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00","idEspecialidad":{esp}}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 ventana: inicio antes del siguiente espacio (10:30 con referencia 10:15, 51131)', 51131, N'{run}-xi', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T10:00:00-06:00"}]', N'150.00', N'2030-03-04T16:15:00';
EXEC #registro N'P1 ventana: inicio a mas de tres meses (51131)', 51131, N'{run}-xj', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-06-05T12:00:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'D-94-1 N2: inicio a las 21:00 local solo en linea (51120)', 51120, N'{run}-xk', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T21:00:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P-24 provisional: inicio a las 13:30 abarca dos turnos (51131)', 51131, N'{run}-xl', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T13:30:00-06:00"}]', N'150.00', N'2030-03-04T16:00:00';
EXEC #registro N'P1 total distinto del de la pantalla (51028)', 51028, N'{run}-xm', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'149.00', N'2030-03-04T16:00:00';
EXEC #igual N'P1: ningun rechazo escribio nada (fotografia)', 'f1';
GO

-- ===== P1: compras validas xd
DECLARE @ok bit, @sql nvarchar(max), @clave varchar(40) = (SELECT v FROM #ctx WHERE k = 'run') + '-A';
-- Compra A del paciente P a las 20:59:59.999 local del dia anterior? No: a las 10:00 del dia D, tres servicios: S1 12:00, S0 12:00 y SE 13:00 (430.00) xd
EXEC #registro N'P1: recepcion registra la compra A (S1 y SE se pagan antes, S0 despues)', 0, N'{run}-A', N'@id_paciente = {p}',
    N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"},{"idServicio":{s0},"inicio":"2030-03-04T12:00:00-06:00"},{"idServicio":{se},"inicio":"2030-03-04T13:00:00-06:00","idEspecialidad":{esp}}]',
    N'430.00', N'2030-03-04T16:00:00';
EXEC #solicitud 'a1', @clave, 's1'; EXEC #solicitud 'a0', @clave, 's0'; EXEC #solicitud 'ae', @clave, 'se';
DECLARE @a1 int = (SELECT v FROM #ctx WHERE k = 'a1'), @a0 int = (SELECT v FROM #ctx WHERE k = 'a0'), @ae int = (SELECT v FROM #ctx WHERE k = 'ae');
DECLARE @rc int = (SELECT v FROM #ctx WHERE k = 'rc');
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.reserva_servicio WHERE clave_registro = @clave) = 1
                AND EXISTS (SELECT 1 FROM dbo.reserva_servicio WHERE clave_registro = @clave AND canal_reserva = 'cashier' AND id_cuenta_reserva = @rc
                            AND folio LIKE 'SRV-2030-[0-9][0-9][0-9][0-9][0-9][0-9]' AND fecha_creacion = '2030-03-04T16:00:00')
                AND (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @a1) = 'pending_collection'
                AND (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @ae) = 'pending_collection'
                AND (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @a0) = 'to_perform' THEN 1 ELSE 0 END;
EXEC #verificar N'D-94-3: la compra nace con folio SRV del ano local; Pendiente de cobro con la bandera encendida y Por realizar sin pago con la bandera apagada', @ok, N'estado o folio inesperado';
SET @ok = CASE WHEN (SELECT precio_unitario FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @a1) = 150.00
                AND (SELECT precio_unitario FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @ae) = 200.00
                AND (SELECT nombre_laboratorio_congelado FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @a1) = N'Laboratorio de Servicios generales'
                AND (SELECT nombre_laboratorio_congelado FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @ae)
                    = N'Laboratorio de ' + (SELECT nombre FROM dbo.especialidad WHERE id_especialidad = CAST((SELECT v FROM #ctx WHERE k = 'esp') AS int))
                AND (SELECT fecha_inicio_programado FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @ae) = '2030-03-04T19:00:00'
                AND (SELECT fecha_fin_programado FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @ae) = '2030-03-04T20:00:00' THEN 1 ELSE 0 END;
EXEC #verificar N'D-109: precio, laboratorio y horario congelados al registrar', @ok, N'precio, laboratorio u horario inesperado';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_solicitud_servicio WHERE id_solicitud_servicio IN (@a1, @a0, @ae) AND aspecto = 'request'
                     AND tipo_actor = 'receptionist' AND id_cuenta_actor = @rc) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'P1: una fila request de bitacora por solicitud con la recepcionista', @ok, N'bitacora incompleta';
-- Idempotencia xd
EXEC #foto 'f2';
EXEC #registro N'Idempotencia: la misma clave y el mismo contenido devuelve la compra guardada', 0, N'{run}-A', N'@id_paciente = {p}',
    N'[{"idServicio":{se},"inicio":"2030-03-04T19:00:00Z","idEspecialidad":{esp}},{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"},{"idServicio":{s0},"inicio":"2030-03-04T12:00:00-06:00"}]',
    N'430.00', N'2030-03-04T16:05:00';
EXEC #igual N'Idempotencia: la repeticion no escribio nada', 'f2';
EXEC #registro N'Idempotencia: la misma clave con otro contenido (51126)', 51126, N'{run}-A', N'@id_paciente = {p}', N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'150.00', N'2030-03-04T16:05:00';
EXEC #registro N'Idempotencia: la misma clave con otra persona (51126)', 51126, N'{run}-A', N'@id_paciente = {p2}',
    N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"},{"idServicio":{s0},"inicio":"2030-03-04T12:00:00-06:00"},{"idServicio":{se},"inicio":"2030-03-04T13:00:00-06:00","idEspecialidad":{esp}}]',
    N'430.00', N'2030-03-04T16:05:00';
EXEC #igual N'Idempotencia: los rechazos 51126 no escribieron nada', 'f2';
-- Compra B (P, S1 a las 12:00) a las 20:59:59.999 local del dia anterior: el limite de la noche es exclusivo a las 21:00 xd
EXEC #registro N'D-94-1: a las 20:59:59.999 local recepcion si registra (compra B, S1 del dia D a las 12:00)', 0, N'{run}-B', N'@id_paciente = {p}',
    N'[{"idServicio":{s1},"inicio":"2030-03-04T12:00:00-06:00"}]', N'150.00', N'2030-03-04T02:59:59.999';
DECLARE @clave_b nvarchar(60) = (SELECT v FROM #ctx WHERE k = 'run') + N'-B', @clave_c nvarchar(60) = (SELECT v FROM #ctx WHERE k = 'run') + N'-C';
EXEC #solicitud 'b1', @clave_b, 's1';
-- Compra C del cliente sin cuenta: S0 de pago despues (PROVISIONAL sin ID 4 (a)) y S1 a las 07:00:00.000 local del dia D xd
EXEC #registro N'Sin ID 4 (a) PROVISIONAL: un cliente sin cuenta compra un servicio de pago despues; a las 07:00:00.000 local ya es de dia', 0, N'{run}-C', N'@id_cliente_sin_cuenta = {c}',
    N'[{"idServicio":{s0},"inicio":"2030-03-04T12:00:00-06:00"},{"idServicio":{s1},"inicio":"2030-03-04T15:00:00-06:00"}]', N'230.00', N'2030-03-04T13:00:00';
EXEC #solicitud 'c0', @clave_c, 's0';
EXEC #solicitud 'c1', @clave_c, 's1';
SET @ok = CASE WHEN (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = CAST((SELECT v FROM #ctx WHERE k = 'c0') AS int)) = 'to_perform'
                AND EXISTS (SELECT 1 FROM dbo.reserva_servicio WHERE clave_registro = ((SELECT v FROM #ctx WHERE k = 'run') + '-C') COLLATE Latin1_General_BIN2 AND id_cliente_sin_cuenta = CAST((SELECT v FROM #ctx WHERE k = 'c') AS int)) THEN 1 ELSE 0 END;
EXEC #verificar N'Sin ID 4 (a): la compra del cliente sin cuenta queda a su nombre y S0 nace Por realizar sin pago', @ok, N'compra C inesperada';
GO

-- ===== Lecturas de caja y recepcion (funciones con @ref) xd
DECLARE @ok bit, @a1 int = (SELECT v FROM #ctx WHERE k = 'a1'), @ae int = (SELECT v FROM #ctx WHERE k = 'ae'), @a0 int = (SELECT v FROM #ctx WHERE k = 'a0');
DECLARE @folioA varchar(20) = (SELECT folio FROM dbo.reserva_servicio WHERE clave_registro = ((SELECT v FROM #ctx WHERE k = 'run') + '-A') COLLATE Latin1_General_BIN2);
INSERT INTO #ctx (k, v) VALUES ('folioA', @folioA);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-04T18:15:00') WHERE requestId = @a1 AND payBefore = 1 AND stateLabel = N'Pendiente de cobro'
                            AND collectibleUntil = '2030-03-04T18:15:00' AND price = 150.00)
                AND NOT EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-04T18:15:00.001') WHERE requestId = @a1)
                AND EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-04T18:15:00.001') WHERE requestId = @ae) THEN 1 ELSE 0 END;
EXEC #verificar N'D-94-5: la caja ve la linea Pendiente de cobro hasta s+15 inclusive y no en s+15:00.001', @ok, N'ventana de la lista de caja';
SET @ok = CASE WHEN (SELECT status FROM dbo.fn_estado_compra_servicio('2030-03-04T17:00:00') WHERE folio = @folioA) = N'Pendiente de cobro'
                AND (SELECT status FROM dbo.fn_estado_compra_servicio('2030-03-04T18:15:00.001') WHERE folio = @folioA) = N'Cobro vencido'
                AND (SELECT amount FROM dbo.fn_caja_compras_por_cobrar('2030-03-04T17:00:00') WHERE folio = @folioA) = 430.00
                AND (SELECT pendingCount FROM dbo.fn_caja_compras_por_cobrar('2030-03-04T17:00:00') WHERE folio = @folioA) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'REC-23 y D-109: la etiqueta derivada pasa de Pendiente de cobro a Cobro vencido; la caja suma 430.00 en 3 lineas', @ok, N'etiqueta o suma inesperada';
EXEC #columnas N'Vista: vw_caja_lineas_por_cobrar', N'SELECT * FROM dbo.vw_caja_lineas_por_cobrar',
    N'folio,requestId,patientId,customerId,customer,serviceId,service,laboratory,startAt,endAt,price,payBefore,state,stateLabel,collectibleUntil,incidentId,incidentState,mandatory';
EXEC #columnas N'Vista: vw_caja_compras_por_cobrar', N'SELECT * FROM dbo.vw_caja_compras_por_cobrar',
    N'folio,registeredAt,patientId,customerId,customer,customerKind,amount,pendingCount,mandatoryCount';
EXEC #columnas N'Vista: vw_estado_compra_servicio', N'SELECT * FROM dbo.vw_estado_compra_servicio',
    N'folio,registeredAt,patientId,customerId,customer,customerKind,bookedByRole,requestCount,total,status,paidAt';
EXEC #columnas N'Vista: vw_admin_incidencias_servicio', N'SELECT * FROM dbo.vw_admin_incidencias_servicio',
    N'incidentId,folio,requestId,customer,customerKind,service,laboratory,technician,performedAt,amount,state,stateLabel,recordedBy,recordedAt,reason,paidSaleFolio,paidAt,reviewer,reviewedAt,reviewReason';
EXEC #columnas N'Vista: vw_lineas_servicio_recibo_caja', N'SELECT * FROM dbo.vw_lineas_servicio_recibo_caja',
    N'saleId,folio,lineNumber,requestId,serviceFolio,service,laboratory,startAt,endAt,state,unitPrice';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.columns AS c WHERE c.object_id IN (OBJECT_ID(N'dbo.vw_caja_lineas_por_cobrar'), OBJECT_ID(N'dbo.vw_caja_compras_por_cobrar'),
                                    OBJECT_ID(N'dbo.vw_estado_compra_servicio'), OBJECT_ID(N'dbo.vw_lineas_servicio_recibo_caja'))
                                AND (c.name LIKE N'%result%' OR c.name LIKE N'%diagn%' OR c.name LIKE N'%finding%' OR c.name LIKE N'%clinic%' OR c.name LIKE N'%summary%')) THEN 1 ELSE 0 END;
EXEC #verificar N'RN-14, RN-31: ninguna vista de caja o recepcion tiene columnas de resultado o datos clinicos', @ok, N'columna clinica';
GO

-- ===== P3: venta de caja con servicios xd
DECLARE @ok bit, @a1 int = (SELECT v FROM #ctx WHERE k = 'a1'), @m int = (SELECT v FROM #ctx WHERE k = 'm'), @cj int = (SELECT v FROM #ctx WHERE k = 'cj');
DECLARE @stock0 int = (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @m);
EXEC #foto 'f3';
EXEC #cobro N'P3 forma: idServicio con cantidad, como CA-16 de SPEC-015 (51009)', 51009, N'{run}-v0', N'@id_paciente = {p}', N'[{"idServicio":{s1},"cantidad":1}]', N'150.00', N'2030-03-04T17:00:00';
EXEC #cobro N'P3 forma: medicamento con una llave de servicio de mas (51009)', 51009, N'{run}-v0', N'@id_paciente = {p}', N'[{"idMedicamento":{m},"cantidad":1,"idSolicitudServicio":{a1}}]', N'160.00', N'2030-03-04T17:00:00';
EXEC #cobro N'P3 forma: la misma solicitud dos veces (51009)', 51009, N'{run}-v0', N'@id_paciente = {p}', N'[{"idSolicitudServicio":{a1}},{"idSolicitudServicio":{a1}}]', N'300.00', N'2030-03-04T17:00:00';
EXEC #cobro N'H9 y RN-16: un comprador que solo da su nombre no compra servicios (51124)', 51124, N'{run}-v0', N'@nombre_cliente = N''Comprador''', N'[{"idSolicitudServicio":{a1}}]', N'150.00', N'2030-03-04T17:00:00';
EXEC #cobro N'P3: otra persona no cobra la compra de P (51124)', 51124, N'{run}-v0', N'@id_paciente = {p2}', N'[{"idSolicitudServicio":{a1}}]', N'150.00', N'2030-03-04T17:00:00';
EXEC #cobro N'P3: solicitud inexistente (51125)', 51125, N'{run}-v0', N'@id_paciente = {p}', N'[{"idSolicitudServicio":2147483647}]', N'150.00', N'2030-03-04T17:00:00';
EXEC #cobro N'D-94-1 y D-106: de noche (22:00 local) la caja no cobra servicios (51120)', 51120, N'{run}-v0', N'@id_paciente = {p}', N'[{"idSolicitudServicio":{a1}}]', N'150.00', N'2030-03-05T04:00:00';
EXEC #cobro N'D-94-5: cobro de un Pendiente de cobro en s+15:00.001 (51121)', 51121, N'{run}-v0', N'@id_paciente = {p}', N'[{"idSolicitudServicio":{a1}}]', N'150.00', N'2030-03-04T18:15:00.001';
EXEC #cobro N'P3: total distinto del de la pantalla (51028)', 51028, N'{run}-v0', N'@id_paciente = {p}', N'[{"idSolicitudServicio":{a1}}]', N'149.00', N'2030-03-04T17:00:00';
EXEC #igual N'P3: ningun rechazo escribio nada (fotografia)', 'f3';
-- Venta 1: cobra S1 de la compra A y dos piezas del medicamento; s+15 inclusivo en 12:15:00.000 local xd
EXEC #cobro N'D-94-3: la caja cobra la compra Pendiente de cobro junto con un medicamento, en s+15:00.000 exacto', 0, N'{run}-v1', N'@id_paciente = {p}',
    N'[{"idSolicitudServicio":{a1}},{"idMedicamento":{m},"cantidad":2}]', N'170.00', N'2030-03-04T18:15:00';
DECLARE @v1 int = (SELECT saleId FROM #rec);
INSERT INTO #ctx (k, v) VALUES ('v1', CAST(@v1 AS nvarchar(20)));
SET @ok = CASE WHEN (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @a1) = 'to_perform'
                AND EXISTS (SELECT 1 FROM dbo.linea_venta WHERE id_venta = @v1 AND id_solicitud_servicio = @a1 AND id_servicio IS NOT NULL AND cantidad = 1 AND precio_unitario = 150.00 AND numero_linea = 1)
                AND EXISTS (SELECT 1 FROM dbo.linea_venta WHERE id_venta = @v1 AND id_medicamento = @m AND cantidad = 2 AND numero_linea = 2)
                AND (SELECT monto_total FROM dbo.venta WHERE id_venta = @v1) = 170.00
                AND (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @m) = @stock0 - 2
                AND (SELECT pagada FROM dbo.fn_pago_solicitud(@a1)) = 1
                AND EXISTS (SELECT 1 FROM dbo.bitacora_solicitud_servicio WHERE id_solicitud_servicio = @a1 AND aspecto = 'payment' AND tipo_actor = 'cashier' AND id_cuenta_actor = @cj
                            AND valor_anterior = N'pending_collection' AND valor_nuevo = N'to_perform')
                AND NOT EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-04T18:15:00') WHERE requestId = @a1) THEN 1 ELSE 0 END;
EXEC #verificar N'D-94-3: el cobro pasa la solicitud a Por realizar, una linea de cantidad 1 con el precio congelado, bitacora payment y sale de la lista de caja', @ok, N'efectos del cobro';
EXEC #foto 'f4';
EXEC #cobro N'Idempotencia: el mismo token con la misma venta devuelve el recibo', 0, N'{run}-v1', N'@id_paciente = {p}',
    N'[{"idMedicamento":{m},"cantidad":2},{"idSolicitudServicio":{a1}}]', N'170.00', N'2030-03-04T18:20:00';
SET @ok = CASE WHEN (SELECT alreadyCollected FROM #rec) = 1 AND (SELECT saleId FROM #rec) = @v1 THEN 1 ELSE 0 END;
EXEC #verificar N'Idempotencia: alreadyCollected = 1 y la misma venta', @ok, N'otro recibo';
EXEC #cobro N'H2: el mismo token sin el servicio (51034)', 51034, N'{run}-v1', N'@id_paciente = {p}', N'[{"idMedicamento":{m},"cantidad":2}]', N'20.00', N'2030-03-04T18:20:00';
EXEC #cobro N'RN-33: el servicio ya cobrado no se cobra otra vez con otro token (51123)', 51123, N'{run}-v2', N'@id_paciente = {p}', N'[{"idSolicitudServicio":{a1}}]', N'150.00', N'2030-03-04T18:20:00';
EXEC #igual N'P3: la repeticion y los rechazos no escribieron nada', 'f4';
-- H1: renombrar el servicio despues de la venta no cambia el recibo xd
UPDATE dbo.servicio SET nombre = nombre + N'R' WHERE id_servicio = CAST((SELECT v FROM #ctx WHERE k = 's1') AS int);
SET @ok = CASE WHEN (SELECT itemName FROM dbo.vw_lineas_recibo_caja WHERE saleId = @v1 AND lineNumber = 1) = (SELECT v FROM #ctx WHERE k = 'pref') + N'S1'
                AND (SELECT serviceFolio FROM dbo.vw_lineas_servicio_recibo_caja WHERE saleId = @v1 AND requestId = @a1) = (SELECT v FROM #ctx WHERE k = 'folioA') THEN 1 ELSE 0 END;
EXEC #verificar N'H1 (031): el recibo muestra el nombre congelado aunque se renombre el servicio, y la linea de servicio lleva su folio SRV', @ok, N'nombre vivo o folio faltante';
UPDATE dbo.servicio SET nombre = LEFT(nombre, LEN(nombre) - 1) WHERE id_servicio = CAST((SELECT v FROM #ctx WHERE k = 's1') AS int);
-- La venta solo de medicamentos de noche sigue (D-94 punto 1: de noche la caja vende medicamentos) xd
EXEC #cobro N'D-94-1: a las 22:00 local la venta solo de medicamentos se completa', 0, N'{run}-v3', N'@id_paciente = {p2}', N'[{"idMedicamento":{m},"cantidad":1}]', N'10.00', N'2030-03-05T04:00:00';
GO

-- ===== C-27 / D-109: compra vencida, reprogramacion (P2) y cobro en el horario nuevo xd
DECLARE @ok bit, @ae int = (SELECT v FROM #ctx WHERE k = 'ae'), @rc int = (SELECT v FROM #ctx WHERE k = 'rc');
EXEC #foto 'f5';
SET NOCOUNT ON;
DECLARE @sql nvarchar(max);
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = {ae}, @nuevo_inicio = ''2030-03-04T15:00:00-06:00'', @fecha_referencia = ''2030-03-04T19:15:00'';';
EXEC #esperar N'PROVISIONAL (lectura de D-109): no se reprograma antes de que venza el cobro, en s+15 exacto (51129)', @sql, 51129;
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = {a0}, @nuevo_inicio = ''2030-03-04T15:00:00-06:00'', @fecha_referencia = ''2030-03-04T19:20:00'';';
EXEC #esperar N'P2: una solicitud Por realizar no se reprograma (51129)', @sql, 51129;
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = 2147483647, @nuevo_inicio = ''2030-03-04T15:00:00-06:00'', @fecha_referencia = ''2030-03-04T19:20:00'';';
EXEC #esperar N'P2: solicitud inexistente (51125)', @sql, 51125;
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = {ae}, @nuevo_inicio = ''2030-03-04T21:00:00-06:00'', @fecha_referencia = ''2030-03-04T19:20:00'';';
EXEC #esperar N'P2 N2: un horario nuevo de noche (51120)', @sql, 51120;
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = {ae}, @nuevo_inicio = ''2030-03-04T20:30:00-06:00'', @fecha_referencia = ''2030-03-04T19:20:00'';';
EXEC #esperar N'P2: un horario nuevo que abarca dos turnos (51131)', @sql, 51131;
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = {ae}, @nuevo_inicio = ''2030-03-04T13:00:00-06:00'', @fecha_referencia = ''2030-03-04T19:20:00'';';
EXEC #esperar N'P2: un horario nuevo antes del siguiente espacio (51131)', @sql, 51131;
EXEC #igual N'P2: ningun rechazo escribio nada', 'f5';
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = {ae}, @nuevo_inicio = ''2030-03-04T15:00:00-06:00'', @fecha_referencia = ''2030-03-04T19:15:00.001'';';
EXEC #esperar N'D-109: recepcion reprograma la compra vencida al mismo renglon', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @ae AND estado_cumplimiento = 'pending_collection'
                            AND fecha_inicio_programado = '2030-03-04T21:00:00' AND fecha_fin_programado = '2030-03-04T22:00:00' AND precio_unitario = 200.00 AND id_turno_programado = 2)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_solicitud_servicio WHERE id_solicitud_servicio = @ae AND aspecto = 'correction' AND tipo_actor = 'receptionist'
                            AND id_cuenta_actor = @rc AND motivo IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-109: mismo folio, precio congelado, horario nuevo y bitacora correction con motivo', @ok, N'reprogramacion inesperada';
EXEC #cobro N'D-94-5: la compra reprogramada se cobra en su horario nuevo', 0, N'{run}-v4', N'@id_paciente = {p}', N'[{"idSolicitudServicio":{ae}}]', N'200.00', N'2030-03-04T20:50:00';
-- La compra B (S1 de 12:00) vencida no se cobra; reprogramada si xd
EXEC #cobro N'D-94-5: la compra B vencida no se cobra (51121)', 51121, N'{run}-v5', N'@id_paciente = {p}', N'[{"idSolicitudServicio":{b1}}]', N'150.00', N'2030-03-04T20:50:00';
GO

-- ===== Revision 2026-12-06: una compra Cobro vencido protege su laboratorio (D-109), la especialidad con compras vivas no se renombra, y la
-- reprogramacion valida el laboratorio y ya no depende de la hora de la referencia xd
DECLARE @sql nvarchar(max), @ok bit, @clave_e nvarchar(60) = (SELECT v FROM #ctx WHERE k = 'run') + N'-E';
EXEC #registro N'Revision: recepcion registra la compra E de P2 (SE a las 12:00)', 0, N'{run}-E', N'@id_paciente = {p2}',
    N'[{"idServicio":{se},"inicio":"2030-03-04T12:00:00-06:00","idEspecialidad":{esp}}]', N'200.00', N'2030-03-04T16:00:00';
EXEC #solicitud 'e1', @clave_e, 'se';
SET @ok = CASE WHEN dbo.fn_solicitud_ocupa_laboratorio('pending_collection', '2030-03-04T18:00:00', '2030-03-04T19:00:00', '2030-06-01T00:00:00') = 1
                AND dbo.fn_solicitud_ocupa_laboratorio('to_perform', '2030-03-04T18:00:00', '2030-03-04T19:00:00', '2030-03-04T18:15:00.001') = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Revision 2 (D-109): un Pendiente de cobro protege su laboratorio aunque el cobro haya vencido; un por realizar vencido no', @ok, N'proteccion';
-- Una segunda liga activa del servicio SE, para que la desactivacion no se rechace por ser su unica liga (D-104) xd
INSERT INTO dbo.especialidad_servicio (id_especialidad, id_servicio, activo) VALUES (CAST((SELECT v FROM #ctx WHERE k = 'esp2') AS int), CAST((SELECT v FROM #ctx WHERE k = 'se') AS int), 1);
EXEC #foto 'f5b';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''ADM-00001'', @id_especialidad = {esp}, @activo = 0, @fecha_referencia = ''2030-03-05T16:00:00'';';
EXEC #esperar N'Revision 2 (D-109): con una compra Cobro vencido en su laboratorio la especialidad no se desactiva (51044)', @sql, 51044;
UPDATE dbo.especialidad_servicio SET activo = 0 WHERE id_servicio = CAST((SELECT v FROM #ctx WHERE k = 'se') AS int) AND id_especialidad = CAST((SELECT v FROM #ctx WHERE k = 'esp2') AS int);
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''ADM-00001'', @id_especialidad = {esp}, @nombre = N''{pref}Renombrada'';';
EXEC #esperar N'Revision 1: con compras vivas en su laboratorio la especialidad no se renombra (51045)', @sql, 51045;
SET @ok = CASE WHEN (SELECT nombre FROM dbo.especialidad WHERE id_especialidad = CAST((SELECT v FROM #ctx WHERE k = 'esp') AS int)) = (SELECT v FROM #ctx WHERE k = 'pref') + N'E' THEN 1 ELSE 0 END;
EXEC #verificar N'Revision 1: el nombre de la especialidad no cambio', @ok, N'se renombro';
EXEC #igual N'Revision 1 y 2: los rechazos no escribieron nada', 'f5b';
-- Sin liga vigente el laboratorio congelado ya no ofrece el servicio: la reprogramacion se rechaza (51130) xd
UPDATE dbo.especialidad_servicio SET activo = 0 WHERE id_servicio = CAST((SELECT v FROM #ctx WHERE k = 'se') AS int) AND id_especialidad = CAST((SELECT v FROM #ctx WHERE k = 'esp') AS int);
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = {e1}, @nuevo_inicio = ''2030-03-05T10:00:00-06:00'', @fecha_referencia = ''2030-03-04T19:20:00'';';
EXEC #esperar N'Revision 5: sin liga vigente a su laboratorio la compra no se reprograma (51130)', @sql, 51130;
UPDATE dbo.especialidad_servicio SET activo = 1 WHERE id_servicio = CAST((SELECT v FROM #ctx WHERE k = 'se') AS int) AND id_especialidad = CAST((SELECT v FROM #ctx WHERE k = 'esp') AS int);
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = {e1}, @nuevo_inicio = ''2030-03-05T10:00:00-06:00'', @fecha_referencia = ''2030-03-05T04:00:00'';';
EXEC #esperar N'Revision 5: recepcion reprograma de noche (22:00 local) una compra vencida a un inicio de dia', @sql, 0;
SET @ok = CASE WHEN (SELECT fecha_inicio_programado FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = CAST((SELECT v FROM #ctx WHERE k = 'e1') AS int)) = '2030-03-05T16:00:00' THEN 1 ELSE 0 END;
EXEC #verificar N'Revision 5: la compra E quedo en su horario nuevo', @ok, N'horario';
GO

-- ===== D-94 punto 2, D-105, D-107: servicio de pago despues, Realizado, por cobrar, incidencia, cargo obligatorio y revision xd
DECLARE @ok bit, @sql nvarchar(max), @a0 int = (SELECT v FROM #ctx WHERE k = 'a0'), @rc int = (SELECT v FROM #ctx WHERE k = 'rc'), @ad int = (SELECT v FROM #ctx WHERE k = 'ad');
DECLARE @tec int = (SELECT TOP (1) t.id_tecnico FROM dbo.tecnico AS t JOIN dbo.empleado AS e ON e.id_empleado = t.id_tecnico WHERE e.activo = 1 ORDER BY t.id_tecnico);
-- Llegada y Realizado sembrados como dbo (la llegada y el barrido son de servicios-a): llega 11:55 local, termina 13:00 local xd
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'arrival_registered', id_tecnico_realiza = @tec, fecha_asignacion_tecnico = '2030-03-04T17:55:00', id_cuenta_asigna_tecnico = @rc
WHERE id_solicitud_servicio = @a0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-04T18:30:00') WHERE requestId = @a0 AND stateLabel = N'En atención, por cobrar' AND payBefore = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'D-94-2: un servicio de pago despues en atencion aparece por cobrar en caja', @ok, N'no aparece';
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'performed', fecha_desenlace = '2030-03-04T19:00:00' WHERE id_solicitud_servicio = @a0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-04T20:00:00') WHERE requestId = @a0 AND stateLabel = N'Realizado, por cobrar' AND mandatory = 0 AND incidentId IS NULL)
                AND (SELECT status FROM dbo.fn_estado_compra_servicio('2030-03-04T20:00:00') WHERE folio = (SELECT v FROM #ctx WHERE k = 'folioA')) = N'Realizado, por cobrar' THEN 1 ELSE 0 END;
EXEC #verificar N'D-105: antes de las 21:00 el servicio realizado sin pagar es Realizado, por cobrar, sin incidencia ni cargo obligatorio', @ok, N'etiqueta o cargo';
EXEC #cobro N'D-105: antes de la incidencia la venta solo de medicamentos del comprador se completa', 0, N'{run}-v6', N'@id_paciente = {p}', N'[{"idMedicamento":{m},"cantidad":1}]', N'10.00', N'2030-03-04T20:30:00';
-- Incidencia del sistema registrada a las 21:00 local (D-105), sembrada como dbo xd
INSERT INTO dbo.incidencia_servicio_sin_pagar (id_solicitud_servicio, monto_adeudado, tipo_registra, fecha_registro, motivo)
VALUES (@a0, 80.00, 'system', '2030-03-05T03:00:00', N'Servicio realizado sin pagar');
DECLARE @inc int = SCOPE_IDENTITY();
INSERT INTO #ctx (k, v) VALUES ('inc', CAST(@inc AS nvarchar(20)));
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-05T16:00:00') WHERE requestId = @a0 AND mandatory = 1 AND incidentState = 'pending')
                AND (SELECT mandatoryCount FROM dbo.fn_caja_compras_por_cobrar('2030-03-05T16:00:00') WHERE folio = (SELECT v FROM #ctx WHERE k = 'folioA')) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Sin ID 16 (a): con la incidencia pending la linea es obligatoria en la lista de caja', @ok, N'mandatory';
EXEC #foto 'f6';
EXEC #cobro N'Sin ID 16 (a) PROVISIONAL: de dia la venta solo de medicamentos del comprador con incidencia pending (51132)', 51132, N'{run}-v7', N'@id_paciente = {p}', N'[{"idMedicamento":{m},"cantidad":1}]', N'10.00', N'2030-03-05T16:00:00';
EXEC #cobro N'D-106: de noche no se cobra el servicio realizado sin pagar (51120)', 51120, N'{run}-v7', N'@id_paciente = {p}', N'[{"idSolicitudServicio":{a0}}]', N'80.00', N'2030-03-05T04:30:00';
EXEC #igual N'Sin ID 16 y D-106: los rechazos no escribieron nada', 'f6';
EXEC #cobro N'D-106: de noche la venta solo de medicamentos del comprador no exige el cargo y se completa', 0, N'{run}-v8', N'@id_paciente = {p}', N'[{"idMedicamento":{m},"cantidad":1}]', N'10.00', N'2030-03-05T04:30:00';
-- P5: revision del administrador xd
EXEC #foto 'f7';
SET @sql = N'EXEC dbo.usp_revisar_incidencia_servicio_con_referencia @id_cuenta_administrador = {ad}, @id_incidencia = {inc}, @motivo_revision = N''   '', @fecha_referencia = ''2030-03-05T16:30:00'';';
EXEC #esperar N'D-107: la revision sin motivo (51009)', @sql, 51009;
SET @sql = N'EXEC dbo.usp_revisar_incidencia_servicio_con_referencia @id_cuenta_administrador = {ad}, @id_incidencia = 2147483647, @motivo_revision = N''Revisada'', @fecha_referencia = ''2030-03-05T16:30:00'';';
EXEC #esperar N'P5: incidencia inexistente (51127)', @sql, 51127;
SET @sql = N'EXEC dbo.usp_revisar_incidencia_servicio_con_referencia @id_cuenta_administrador = {rc}, @id_incidencia = {inc}, @motivo_revision = N''Revisada'', @fecha_referencia = ''2030-03-05T16:30:00'';';
EXEC #esperar N'D-107: solo el administrador revisa; una cuenta de recepcion (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_revisar_incidencia_servicio @identificador_administrador = ''REC-00001'', @id_incidencia = {inc}, @motivo_revision = N''Revisada'';';
EXEC #esperar N'D-107: la envoltura con un identificador de recepcion (51040)', @sql, 51040;
EXEC #igual N'P5: ningun rechazo escribio nada', 'f7';
SET @sql = N'EXEC dbo.usp_revisar_incidencia_servicio_con_referencia @id_cuenta_administrador = {ad}, @id_incidencia = {inc}, @motivo_revision = N''  El paciente se comprometio a pagar mañana  '', @fecha_referencia = ''2030-03-05T16:30:00'';';
EXEC #esperar N'D-107: el administrador revisa la incidencia con motivo', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.incidencia_servicio_sin_pagar WHERE id_incidencia_servicio_sin_pagar = @inc AND estado = 'reviewed' AND id_cuenta_revisa = @ad
                            AND fecha_revision = '2030-03-05T16:30:00' AND motivo_revision = N'El paciente se comprometio a pagar mañana')
                AND EXISTS (SELECT 1 FROM dbo.bitacora_solicitud_servicio WHERE id_solicitud_servicio = @a0 AND aspecto = 'payment' AND tipo_actor = 'administrator' AND valor_nuevo = N'reviewed')
                AND (SELECT stateLabel FROM dbo.vw_admin_incidencias_servicio WHERE incidentId = @inc) = N'Revisada'
                AND (SELECT pagada FROM dbo.fn_pago_solicitud(@a0)) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'D-107: Revisada guarda quien, cuando y el motivo limpio; la deuda sigue sin pagar', @ok, N'revision inesperada';
EXEC #esperar N'D-107: una segunda revision (51128)', @sql, 51128;
EXEC #cobro N'Sin ID 16 (a): con la incidencia reviewed la venta de dia sigue exigiendo el servicio (51132)', 51132, N'{run}-v9', N'@id_paciente = {p}', N'[{"idMedicamento":{m},"cantidad":1}]', N'10.00', N'2030-03-05T17:00:00';
EXEC #cobro N'D-107: de dia la venta cobra el servicio realizado y sin pagar con un medicamento', 0, N'{run}-v9', N'@id_paciente = {p}',
    N'[{"idMedicamento":{m},"cantidad":1},{"idSolicitudServicio":{a0}}]', N'90.00', N'2030-03-05T17:00:00';
DECLARE @v9 int = (SELECT saleId FROM #rec);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.incidencia_servicio_sin_pagar WHERE id_incidencia_servicio_sin_pagar = @inc AND estado = 'paid_later' AND id_venta_pago = @v9
                            AND fecha_pago = '2030-03-05T17:00:00' AND id_cuenta_revisa = @ad)
                AND (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @a0) = 'performed'
                AND (SELECT stateLabel FROM dbo.vw_admin_incidencias_servicio WHERE incidentId = @inc) = N'Pagada después'
                AND (SELECT paidSaleFolio FROM dbo.vw_admin_incidencias_servicio WHERE incidentId = @inc) = (SELECT folio_recibo FROM dbo.venta WHERE id_venta = @v9)
                AND NOT EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-05T17:00:00') WHERE requestId = @a0) THEN 1 ELSE 0 END;
EXEC #verificar N'D-107: reviewed -> paid_later con la venta y la hora; la revision se conserva; el servicio sigue Realizado', @ok, N'incidencia no paso a paid_later';
EXEC #esperar N'D-107: una incidencia pagada no se revisa (51128)', @sql, 51128;
EXEC #cobro N'D-107: tras pagarse la incidencia la venta solo de medicamentos se completa', 0, N'{run}-va', N'@id_paciente = {p}', N'[{"idMedicamento":{m},"cantidad":1}]', N'10.00', N'2030-03-05T17:10:00';
-- No acudio de un servicio de pago despues: no debe nada (D-105; PROVISIONAL sin ID 14) xd
EXEC #cobro N'Sin ID 14 (a) PROVISIONAL: pago despues sin llegada pasado s+15 es No acudio efectivo y no se cobra (51123)', 51123, N'{run}-vb', N'@id_cliente_sin_cuenta = {c}', N'[{"idSolicitudServicio":{c0}}]', N'80.00', N'2030-03-04T18:15:00.001';
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'no_show', fecha_desenlace = '2030-03-04T18:16:00' WHERE id_solicitud_servicio = CAST((SELECT v FROM #ctx WHERE k = 'c0') AS int);
EXEC #cobro N'D-105: un servicio de pago despues en No acudio no se cobra (51123)', 51123, N'{run}-vb', N'@id_cliente_sin_cuenta = {c}', N'[{"idSolicitudServicio":{c0}}]', N'80.00', N'2030-03-04T19:00:00';
EXEC #cobro N'P3: el cliente sin cuenta paga su compra Pendiente de cobro', 0, N'{run}-vc', N'@id_cliente_sin_cuenta = {c}', N'[{"idSolicitudServicio":{c1}}]', N'150.00', N'2030-03-04T19:00:00';
GO

-- ===== D-105: el mismo dia, el servicio de pago despues en atencion y luego Realizado, por cobrar, se cobra sin incidencia xd
DECLARE @ok bit, @rc int = (SELECT v FROM #ctx WHERE k = 'rc');
DECLARE @tec int = (SELECT TOP (1) t.id_tecnico FROM dbo.tecnico AS t JOIN dbo.empleado AS e ON e.id_empleado = t.id_tecnico WHERE e.activo = 1 ORDER BY t.id_tecnico);
DECLARE @clave_d nvarchar(60) = (SELECT v FROM #ctx WHERE k = 'run') + N'-D';
EXEC #registro N'D-94-2: recepcion registra la compra D de P2 (S0 de pago despues a las 15:00)', 0, N'{run}-D', N'@id_paciente = {p2}', N'[{"idServicio":{s0},"inicio":"2030-03-04T15:00:00-06:00"}]', N'80.00', N'2030-03-04T16:00:00';
EXEC #solicitud 'd0', @clave_d, 's0';
DECLARE @d0 int = (SELECT v FROM #ctx WHERE k = 'd0');
DECLARE @folioD varchar(20) = (SELECT folio FROM dbo.reserva_servicio WHERE clave_registro = @clave_d COLLATE Latin1_General_BIN2);
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'arrival_registered', id_tecnico_realiza = @tec, fecha_asignacion_tecnico = '2030-03-04T20:55:00', id_cuenta_asigna_tecnico = @rc
WHERE id_solicitud_servicio = @d0;
SET @ok = CASE WHEN (SELECT status FROM dbo.fn_estado_compra_servicio('2030-03-04T21:05:00') WHERE folio = @folioD) = N'Pendiente de cobro' THEN 1 ELSE 0 END;
EXEC #verificar N'D-105: en atencion y sin pagar la etiqueta de recepcion es Pendiente de cobro, no Realizado, por cobrar', @ok, N'etiqueta en atencion';
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'performed', fecha_desenlace = '2030-03-04T22:00:00' WHERE id_solicitud_servicio = @d0;
SET @ok = CASE WHEN (SELECT status FROM dbo.fn_estado_compra_servicio('2030-03-04T22:10:00') WHERE folio = @folioD) = N'Realizado, por cobrar' THEN 1 ELSE 0 END;
EXEC #verificar N'D-105: ya Realizado y sin pagar la etiqueta es Realizado, por cobrar', @ok, N'etiqueta realizado';
EXEC #cobro N'D-105: el mismo dia (16:30 local) la caja cobra el servicio Realizado, por cobrar sin incidencia', 0, N'{run}-vd', N'@id_paciente = {p2}', N'[{"idSolicitudServicio":{d0}}]', N'80.00', N'2030-03-04T22:30:00';
SET @ok = CASE WHEN (SELECT pagada FROM dbo.fn_pago_solicitud(@d0)) = 1
                AND (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @d0) = 'performed'
                AND NOT EXISTS (SELECT 1 FROM dbo.incidencia_servicio_sin_pagar WHERE id_solicitud_servicio = @d0)
                AND (SELECT status FROM dbo.fn_estado_compra_servicio('2030-03-04T22:40:00') WHERE folio = @folioD) = N'Cobrada' THEN 1 ELSE 0 END;
EXEC #verificar N'D-105: cobrado el mismo dia queda pagado, Realizado, sin incidencia y la compra Cobrada', @ok, N'efectos del cobro del mismo dia';
GO

-- ===== D-94 punto 4, D-108, D-110: servicios que agrega la caja xd
DECLARE @ok bit, @cj int = (SELECT v FROM #ctx WHERE k = 'cj');
EXEC #foto 'f8';
EXEC #cobro N'D-108: el personalizado sin motivo (51009)', 51009, N'{run}-w1', N'@id_paciente = {p2}', N'[{"idServicio":{sp},"descripcion":"Toma de glucosa"}]', N'100.00', N'2030-03-04T17:00:00';
EXEC #cobro N'D-108: el personalizado con descripcion en blanco (51009)', 51009, N'{run}-w1', N'@id_paciente = {p2}', N'[{"idServicio":{sp},"descripcion":"   ","motivo":"Indicacion verbal"}]', N'100.00', N'2030-03-04T17:00:00';
EXEC #cobro N'P3: un servicio del catalogo con descripcion (51009)', 51009, N'{run}-w1', N'@id_paciente = {p2}', N'[{"idServicio":{s1},"descripcion":"x","motivo":"y"}]', N'150.00', N'2030-03-04T17:00:00';
EXEC #cobro N'D-96: servicio de especialidad con especialidad no ligada (51130)', 51130, N'{run}-w1', N'@id_paciente = {p2}', N'[{"idServicio":{se},"idEspecialidad":{esp2}}]', N'200.00', N'2030-03-04T17:00:00';
EXEC #cobro N'P3: servicio inactivo (51130)', 51130, N'{run}-w1', N'@id_paciente = {p2}', N'[{"idServicio":{si}}]', N'60.00', N'2030-03-04T17:00:00';
EXEC #cobro N'H9: comprador con solo nombre y un servicio agregado (51124)', 51124, N'{run}-w1', N'@nombre_cliente = N''Comprador''', N'[{"idServicio":{s1}}]', N'150.00', N'2030-03-04T17:00:00';
EXEC #cobro N'D-94-1: de noche la caja no agrega servicios (51120)', 51120, N'{run}-w1', N'@id_paciente = {p2}', N'[{"idServicio":{s1}}]', N'150.00', N'2030-03-05T04:00:00';
EXEC #igual N'Altas: ningun rechazo escribio nada', 'f8';
EXEC #cobro N'D-94-4: la caja agrega un servicio del catalogo, uno de especialidad y el personalizado a 100.00 (D-108)', 0, N'{run}-w2', N'@id_paciente = {p2}',
    N'[{"idServicio":{s1}},{"idServicio":{se},"idEspecialidad":{esp}},{"idServicio":{sp},"descripcion":"Toma de glucosa capilar","motivo":"Indicacion verbal del medico"}]', N'450.00', N'2030-03-04T17:00:00';
DECLARE @w2 int = (SELECT saleId FROM #rec);
DECLARE @res int = (SELECT TOP (1) ss.id_reserva_servicio FROM dbo.linea_venta AS lv JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio WHERE lv.id_venta = @w2);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.reserva_servicio WHERE id_reserva_servicio = @res AND canal_reserva = 'cashier' AND id_cuenta_reserva = @cj AND clave_registro IS NULL
                            AND id_paciente = CAST((SELECT v FROM #ctx WHERE k = 'p2') AS int) AND folio LIKE 'SRV-2030-%')
                AND (SELECT COUNT(*) FROM dbo.solicitud_servicio WHERE id_reserva_servicio = @res AND estado_cumplimiento = 'to_perform'
                     AND fecha_inicio_programado IS NULL AND fecha_fin_programado IS NULL AND id_turno_programado IS NULL) = 3
                AND (SELECT COUNT(*) FROM dbo.linea_venta WHERE id_venta = @w2 AND id_servicio IS NOT NULL AND cantidad = 1) = 3
                AND EXISTS (SELECT 1 FROM dbo.solicitud_servicio WHERE id_reserva_servicio = @res AND id_servicio = CAST((SELECT v FROM #ctx WHERE k = 'sp') AS int)
                            AND precio_unitario = 100.00 AND descripcion_personalizada = N'Toma de glucosa capilar' AND motivo_personalizado = N'Indicacion verbal del medico')
                AND (SELECT COUNT(*) FROM dbo.bitacora_solicitud_servicio AS b JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = b.id_solicitud_servicio
                     WHERE ss.id_reserva_servicio = @res AND b.tipo_actor = 'cashier' AND b.id_cuenta_actor = @cj) = 6
                AND NOT EXISTS (SELECT 1 FROM dbo.fn_caja_lineas_por_cobrar('2030-03-04T17:00:00') AS l JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = l.requestId WHERE ss.id_reserva_servicio = @res)
                AND (SELECT COUNT(*) FROM dbo.vw_lineas_servicio_recibo_caja WHERE saleId = @w2 AND startAt IS NULL) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'D-94-4 y D-110: una reserva cashier del cajero, tres solicitudes Por realizar sin horario, pagadas en la venta, con bitacora request y payment', @ok, N'altas inesperadas';
EXEC #foto 'f9';
EXEC #cobro N'Idempotencia de altas: el mismo token con los mismos servicios devuelve el recibo', 0, N'{run}-w2', N'@id_paciente = {p2}',
    N'[{"idServicio":{sp},"descripcion":"Toma de glucosa capilar","motivo":"Indicacion verbal del medico"},{"idServicio":{s1}},{"idServicio":{se},"idEspecialidad":{esp}}]', N'450.00', N'2030-03-04T17:05:00';
SET @ok = CASE WHEN (SELECT alreadyCollected FROM #rec) = 1 AND (SELECT saleId FROM #rec) = @w2 THEN 1 ELSE 0 END;
EXEC #verificar N'Idempotencia de altas: alreadyCollected = 1', @ok, N'otro recibo';
EXEC #cobro N'Revision 7: el mismo token con el mismo servicio de especialidad en otra especialidad (51034)', 51034, N'{run}-w2', N'@id_paciente = {p2}',
    N'[{"idServicio":{sp},"descripcion":"Toma de glucosa capilar","motivo":"Indicacion verbal del medico"},{"idServicio":{s1}},{"idServicio":{se},"idEspecialidad":{esp2}}]', N'450.00', N'2030-03-04T17:05:00';
EXEC #cobro N'H2: el mismo token con otro servicio agregado (51034)', 51034, N'{run}-w2', N'@id_paciente = {p2}', N'[{"idServicio":{s1}},{"idServicio":{se},"idEspecialidad":{esp}}]', N'350.00', N'2030-03-04T17:05:00';
EXEC #igual N'Idempotencia de altas: la repeticion y el rechazo no escribieron nada', 'f9';
GO

-- ===== D-51: la aplicacion solo ejecuta las envolturas y lee las vistas xd
DECLARE @sql nvarchar(max);
SET @sql = N'EXEC dbo.usp_registrar_compra_servicios @identificador_recepcion = ''REC-00001'', @clave_registro = ''{run}-app'', @id_paciente = {p}, @lineas = N''[]'', @total_esperado = 1;';
EXEC #esperar N'D-51: la aplicacion ejecuta la envoltura del registro (llega a la forma: 51009)', @sql, 51009, 1;
SET @sql = N'EXEC dbo.usp_registrar_compra_servicios @identificador_recepcion = ''CAJ-00001'', @clave_registro = ''{run}-app'', @id_paciente = {p}, @lineas = N''[]'', @total_esperado = 1;';
EXEC #esperar N'D-87: la envoltura del registro con un identificador de caja (51016)', @sql, 51016, 1;
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente @identificador_recepcion = ''CAJ-00001'', @id_solicitud_servicio = 1, @nuevo_inicio = ''2030-03-04T15:00:00-06:00'';';
EXEC #esperar N'D-87: la envoltura de la reprogramacion con un identificador de caja (51016)', @sql, 51016, 1;
SET @sql = N'EXEC dbo.usp_revisar_incidencia_servicio @identificador_administrador = ''ADM-00001'', @id_incidencia = {inc}, @motivo_revision = N''x'';';
EXEC #esperar N'D-51: la aplicacion ejecuta la envoltura de la revision (incidencia ya pagada: 51128)', @sql, 51128, 1;
SET @sql = N'EXEC dbo.usp_registrar_compra_servicios_con_referencia @id_cuenta_recepcion = {rc}, @clave_registro = ''x'', @id_paciente = {p}, @lineas = N''[]'', @total_esperado = 1;';
EXEC #esperar N'D-51: la aplicacion no ejecuta el registro interno (229)', @sql, 229, 1;
SET @sql = N'EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = {rc}, @id_solicitud_servicio = 1, @nuevo_inicio = ''2030-03-04T15:00:00-06:00'';';
EXEC #esperar N'D-51: la aplicacion no ejecuta la reprogramacion interna (229)', @sql, 229, 1;
SET @sql = N'EXEC dbo.usp_revisar_incidencia_servicio_con_referencia @id_cuenta_administrador = {ad}, @id_incidencia = 1, @motivo_revision = N''x'';';
EXEC #esperar N'D-51: la aplicacion no ejecuta la revision interna (229)', @sql, 229, 1;
SET @sql = N'EXEC dbo.usp_cobrar_venta_con_referencia @id_cuenta_cajero = {cj}, @token_cobro = ''x'', @id_paciente = {p}, @lineas = N''[]'', @total_esperado = 1;';
EXEC #esperar N'D-51: la aplicacion no ejecuta la venta interna (229)', @sql, 229, 1;
SET @sql = N'DECLARE @x int; SELECT TOP (1) @x = id_incidencia_servicio_sin_pagar FROM dbo.incidencia_servicio_sin_pagar;';
EXEC #esperar N'D-51: la aplicacion no lee la tabla de incidencias (229)', @sql, 229, 1;
SET @sql = N'UPDATE dbo.incidencia_servicio_sin_pagar SET motivo = motivo WHERE id_incidencia_servicio_sin_pagar = {inc};';
EXEC #esperar N'D-51: la aplicacion no actualiza incidencias (229)', @sql, 229, 1;
SET @sql = N'DECLARE @x int; SELECT TOP (1) @x = requestId FROM dbo.vw_caja_lineas_por_cobrar; SELECT TOP (1) @x = pendingCount FROM dbo.vw_caja_compras_por_cobrar;
             SELECT TOP (1) @x = requestCount FROM dbo.vw_estado_compra_servicio; SELECT TOP (1) @x = incidentId FROM dbo.vw_admin_incidencias_servicio;
             SELECT TOP (1) @x = saleId FROM dbo.vw_lineas_servicio_recibo_caja; SELECT TOP (1) @x = saleId FROM dbo.vw_lineas_recibo_caja;';
EXEC #esperar N'D-51: la aplicacion lee las seis vistas', @sql, 0, 1;
SET @sql = N'DECLARE @x int; SELECT TOP (1) @x = requestId FROM dbo.fn_caja_lineas_por_cobrar(SYSUTCDATETIME());';
EXEC #esperar N'D-51: la aplicacion no llama las funciones con referencia (229)', @sql, 229, 1;
GO

-- ===== Limpieza de la bandera: S0 vuelve a la bandera encendida para que la regla de D-111 (solo tres servicios de la semilla con la bandera apagada) siga
-- valiendo en la copia de prueba si otra prueba la comprueba despues; sus solicitudes conservan el estado con que nacieron (sin ID 12) xd
UPDATE dbo.servicio SET se_paga_antes = 1 WHERE nombre = (SELECT v FROM #ctx WHERE k = 'pref') + N'S0';
-- prueba_catalogos_admin cuenta diez especialidades activas, los servicios activos de la semilla (RN-18) y tolera solo los servicios inactivos 'PruebaCat%':
-- la especialidad y los servicios de la corrida quedan inactivos xd
UPDATE dbo.especialidad SET activo = 0 WHERE id_especialidad = CAST((SELECT v FROM #ctx WHERE k = 'esp') AS int);
UPDATE dbo.servicio SET activo = 0 WHERE nombre LIKE (SELECT v FROM #ctx WHERE k = 'pref') + N'S_';
GO

-- ===== Resultado xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total - @fallas, N' casos OK, ', @fallas, N' FALLA');
IF @fallas > 0 THROW 50000, N'prueba_compras_servicios_hospital: hay casos que fallan.', 1;
GO
