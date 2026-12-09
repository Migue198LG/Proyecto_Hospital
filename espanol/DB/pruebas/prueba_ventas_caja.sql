/*
  prueba_ventas_caja.sql xd
  Prueba autocontenida de la venta de medicamentos en caja (012_ventas_caja.sql, SPEC-015): busqueda de receta, cobro atomico e idempotente,
  verificacion de receta, folio, movimientos de inventario, vistas del cajero, permisos de la aplicacion, disparadores de solo insercion y
  la migracion de las ventas de la semilla y, tras 035, la venta con receta del hospital a nombre del paciente de la receta (D-119 punto 3) xd
  Crea sus propias filas con el prefijo 'PruebaCaja' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_ventas_caja.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema
  (con -d, que es obligatorio, se elige la base). Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta.
  No desactiva disparadores ni restricciones ni borra filas: las ventas, lineas, verificaciones y movimientos son de solo insercion y la prueba lo comprueba xd
  Casos de SPEC-015: CA-01 a CA-07, CA-09 a CA-11, CA-13, CA-14, CA-16 a CA-21 y CA-23; CA-12 (red del hospital, rol y sesion) es del paso de la API;
  CA-17 (totales) solo mira ventas con lineas, asi que el orden de las suites sobre una misma base no lo cambia (bloque 6, xd).
  CA-15 se comprueba en la pantalla; CA-08 y CA-22 estan en prueba_concurrencia_caja.sh; la detencion previa de CA-17 y CA-20 esta en
  prueba_migracion_ventas_caja.sh xd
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

-- Tablas temporales de la corrida: resultados, valores compartidos y receptores de los conjuntos de resultados xd
CREATE TABLE #res (caso nvarchar(200) NOT NULL, ok bit NOT NULL);
CREATE TABLE #ctx (k varchar(30) NOT NULL PRIMARY KEY, v nvarchar(600) NULL);
CREATE TABLE #s_med (id int, nombre nvarchar(120), fraccion varchar(3), receta bit, antibiotico bit, existencia int);
CREATE TABLE #s_med3 (id int, nombre nvarchar(120), activo bit);
CREATE TABLE #s_med9 (id int, nombre nvarchar(120), precio decimal(12,2), unidad nvarchar(30), fraccion varchar(3), receta bit, antibiotico bit, existencia int, activo bit);
CREATE TABLE #s_stock (id int, existencia int);
CREATE TABLE #s_rec (folio varchar(20), numero smallint, medicamento nvarchar(200));
CREATE TABLE #rec (saleId int, folio varchar(20), soldAt datetime2(3), cashierId varchar(20), buyer nvarchar(400), buyerKind varchar(10), prescriptionSource varchar(10),
                   prescriptionFolio varchar(20), lineCount int, total decimal(12,2), status nvarchar(30), alreadyCollected bit);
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

-- Sustituye {clave} por su valor de #ctx, ejecuta, compara el numero de error esperado (0 = exito) y, si se pide, que el mensaje contenga un texto.
-- @como_app = 1 ejecuta como el usuario de la aplicacion xd
CREATE PROCEDURE #esperar @caso nvarchar(200), @sql nvarchar(max), @esperado int, @contiene nvarchar(100) = NULL, @como_app bit = 0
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
    DECLARE @ok bit = CASE WHEN @n = @esperado AND (@contiene IS NULL OR @msg LIKE N'%' + @contiene + N'%') THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 140));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Cobra por el envoltorio de la aplicacion. @lineas, @total, @comprador, @verif y @cajero son texto SQL; las comillas del JSON se duplican aqui.
-- Un exito (@esperado = 0) guarda el recibo en #rec (no se hace con la aplicacion, que no ve las tablas temporales; un rechazo no usa INSERT EXEC porque
-- el procedimiento deshace su transaccion y el motor no lo permite dentro de INSERT EXEC) xd
CREATE PROCEDURE #venta @caso nvarchar(200), @esperado int, @token nvarchar(60), @lineas nvarchar(max), @total nvarchar(40),
    @comprador nvarchar(200) = N'@id_paciente = {pac}', @verif nvarchar(600) = N'', @cajero nvarchar(60) = N'''CAJ-00001''',
    @como_app bit = 0, @contiene nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @tk nvarchar(120) = CASE WHEN @token IS NULL THEN N'NULL' ELSE N'''' + REPLACE(@token, N'''', N'''''') + N'''' END;
    DECLARE @sql nvarchar(max) = CASE WHEN @esperado = 0 AND @como_app = 0 THEN N'DELETE FROM #rec; INSERT INTO #rec EXEC ' ELSE N'EXEC ' END
        + N'dbo.usp_cobrar_venta @identificador_cajero = ' + @cajero + N', @token_cobro = ' + @tk + N', ' + @comprador
        + N', @lineas = ' + CASE WHEN @lineas IS NULL THEN N'NULL' ELSE N'N''' + REPLACE(@lineas, N'''', N'''''') + N'''' END + N', @total_esperado = ' + @total
        + CASE WHEN @verif = N'' THEN N'' ELSE N', ' + @verif END + N';';
    EXEC #esperar @caso, @sql, @esperado, @contiene, @como_app;
END;
GO

-- Fotografia de lo que un rechazo no debe tocar: numero de filas y una huella SHA-256 del contenido exacto de venta, linea_venta, verificacion_receta_venta
-- y movimiento_inventario (cada fila completa, en orden de su primera columna, la llave), y la existencia de cada medicamento por id. Un cambio dentro de
-- una fila, una fila cambiada por otra o una existencia que se compensa con otra cambian la huella (revision de Codex de la PR 8) xd
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @v nvarchar(600) = CONCAT(
        (SELECT COUNT(*) FROM dbo.venta), N'/', (SELECT COUNT(*) FROM dbo.linea_venta), N'/',
        (SELECT COUNT(*) FROM dbo.verificacion_receta_venta), N'/', (SELECT COUNT(*) FROM dbo.movimiento_inventario), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.venta ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.linea_venta ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.verificacion_receta_venta ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.movimiento_inventario ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), N'/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT id_medicamento, existencia FROM dbo.medicamento ORDER BY id_medicamento FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2));
    DELETE FROM #ctx WHERE k = @nombre;
    INSERT INTO #ctx (k, v) VALUES (@nombre, @v);
END;
GO

-- Compara la fotografia guardada con el estado actual; con @solo_resultado = 1 no registra el caso y deja el resultado (1 igual, 0 distinto) en #ctx '#igual' xd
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
    EXEC #verificar @caso, @ok, N'el rechazo escribio ventas, lineas, verificaciones, movimientos o cambio una existencia';
END;
GO

-- Compara los nombres de columna de un resultado con una lista exacta xd
CREATE PROCEDURE #columnas @caso nvarchar(200), @consulta nvarchar(400), @esperadas nvarchar(400)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @reales nvarchar(400) = (SELECT STRING_AGG(CAST(name AS nvarchar(max)), N',') WITHIN GROUP (ORDER BY column_ordinal)
                                     FROM sys.dm_exec_describe_first_result_set(@consulta, NULL, 0));
    DECLARE @ok bit = CASE WHEN @reales = @esperadas THEN 1 ELSE 0 END;
    EXEC #verificar @caso, @ok, @reales;
END;
GO

-- ===== Preparacion xd
DECLARE @sql nvarchar(max), @ok bit;
DECLARE @adm varchar(20) = 'ADM-00001', @rec varchar(20) = 'REC-00001', @caj varchar(20) = 'CAJ-00001';
DECLARE @run int = ABS(CHECKSUM(NEWID())) % 9000 + 1000;
WHILE EXISTS (SELECT 1 FROM dbo.medicamento WHERE nombre LIKE N'PruebaCaja' + CAST(@run AS nvarchar(4)) + N'%')
   OR EXISTS (SELECT 1 FROM dbo.venta WHERE folio_recibo = 'VTA-9999-00' + CAST(@run AS varchar(4)))
    SET @run = ABS(CHECKSUM(NEWID())) % 9000 + 1000;
DECLARE @pref nvarchar(20) = N'PruebaCaja' + CAST(@run AS nvarchar(4));
DECLARE @usuario sysname = (SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
                            JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id AND r.name = N'rol_portal_paciente'
                            JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id ORDER BY dp.name);
INSERT INTO #ctx (k, v) VALUES ('adm', @adm), ('rec', @rec), ('caj', @caj), ('run', CAST(@run AS nvarchar(10))), ('pref', @pref), ('usuario_app', @usuario),
    ('tk', 'pc' + CAST(@run AS varchar(4)));
SET @ok = CASE WHEN @usuario IS NOT NULL
              AND EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.identificador_institucional = 'CAJ-00001' AND cu.activo = 1 AND r.codigo = 'cashier')
              AND EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.identificador_institucional = 'CAJ-00002' AND cu.activo = 1 AND r.codigo = 'cashier')
              AND EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.identificador_institucional = 'CAJ-00003' AND cu.activo = 0 AND r.codigo = 'cashier')
              AND EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = @adm AND activo = 1)
              AND EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = @rec AND activo = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: existen un usuario de la aplicacion y las cuentas CAJ-00001, CAJ-00002, CAJ-00003 (inactiva), ADM-00001 y REC-00001', @ok, N'faltan cuentas de la semilla o el usuario de la aplicacion';

-- Medicamentos de la corrida: fracciones IV sin antibiotico, IV antibiotico, V y VI, uno de existencia corta y uno que se desactiva; todos con una entrada de 100 (3 el corto) xd
DECLARE @mid int;
SET @sql = N'INSERT INTO #s_med EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}M3'', @presentacion = N''caja'', @unidad_venta = N''caja'', @precio_unitario = 25.50, @clase_dispensacion = ''IV'';';
EXEC #esperar N'Preparacion: medicamento de fraccion IV sin antibiotico', @sql, 0;
SET @sql = N'INSERT INTO #s_med EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}A4'', @presentacion = N''caja'', @unidad_venta = N''caja'', @precio_unitario = 40.25, @clase_dispensacion = ''IV'', @es_antibiotico = 1;';
EXEC #esperar N'Preparacion: antibiotico de fraccion IV', @sql, 0;
SET @sql = N'INSERT INTO #s_med EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}M5'', @presentacion = N''caja'', @unidad_venta = N''pieza'', @precio_unitario = 10.00, @clase_dispensacion = ''V'';';
EXEC #esperar N'Preparacion: medicamento de fraccion V', @sql, 0;
SET @sql = N'INSERT INTO #s_med EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}M6'', @presentacion = N''caja'', @unidad_venta = N''pieza'', @precio_unitario = 7.75, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Preparacion: medicamento de fraccion VI', @sql, 0;
SET @sql = N'INSERT INTO #s_med EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}MZ'', @presentacion = N''caja'', @unidad_venta = N''pieza'', @precio_unitario = 12.00, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Preparacion: medicamento de existencia corta', @sql, 0;
SET @sql = N'INSERT INTO #s_med EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}MI'', @presentacion = N''caja'', @unidad_venta = N''pieza'', @precio_unitario = 5.00, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Preparacion: medicamento que se desactiva', @sql, 0;
INSERT INTO #ctx (k, v)
SELECT RIGHT(nombre, 2), CAST(id AS nvarchar(20)) FROM #s_med WHERE nombre LIKE @pref + N'%';
UPDATE #ctx SET k = LOWER(k) WHERE k IN ('M3', 'A4', 'M5', 'M6', 'MZ', 'MI');
DECLARE @m3 int = (SELECT v FROM #ctx WHERE k = 'm3'), @a4 int = (SELECT v FROM #ctx WHERE k = 'a4'), @m5 int = (SELECT v FROM #ctx WHERE k = 'm5'),
        @m6 int = (SELECT v FROM #ctx WHERE k = 'm6'), @mz int = (SELECT v FROM #ctx WHERE k = 'mz'), @mi int = (SELECT v FROM #ctx WHERE k = 'mi');
SET @ok = CASE WHEN @m3 IS NOT NULL AND @a4 IS NOT NULL AND @m5 IS NOT NULL AND @m6 IS NOT NULL AND @mz IS NOT NULL AND @mi IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: se crearon los seis medicamentos de la corrida', @ok, N'faltan medicamentos';
DECLARE @i int = 1, @qty int;
WHILE @i <= 6
BEGIN
    SET @mid = CHOOSE(@i, @m3, @a4, @m5, @m6, @mz, @mi);
    SET @qty = CASE WHEN @i = 5 THEN 3 ELSE 100 END;
    INSERT INTO #ctx (k, v) VALUES ('mid', CAST(@mid AS nvarchar(20))), ('qty', CAST(@qty AS nvarchar(20)));
    SET @sql = N'INSERT INTO #s_stock EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {mid}, @cantidad = {qty}, @motivo = N''Entrada de prueba'';';
    EXEC #esperar N'Preparacion: entrada de inventario del medicamento de la corrida', @sql, 0;
    DELETE FROM #ctx WHERE k IN ('mid', 'qty');
    SET @i += 1;
END;
SET @sql = N'INSERT INTO #s_med3 EXEC dbo.usp_cambiar_estado_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {mi}, @activo = 0;';
EXEC #esperar N'Preparacion: se desactiva el medicamento MI', @sql, 0;

-- Compradores: un paciente con cuenta, uno inactivo y un cliente sin cuenta xd
DECLARE @cta int, @pac int, @pac_off int, @cli int, @id_rec int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @rec);
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'cj' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, curp)
VALUES (@cta, N'Prueba', @pref + N'P', N'Materno', '1990-01-01', 'PRCM' + CAST(@run AS char(4)) + '01HABCDEA0');
SET @pac = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp, activo)
VALUES (N'Prueba', @pref + N'I', '1991-01-01', 'PRCN' + CAST(@run AS char(4)) + '01HABCDEA0', 0);
SET @pac_off = SCOPE_IDENTITY();
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, genero, fecha_nacimiento, telefono, id_cuenta_registro)
VALUES (N'Prueba', @pref + N'C', 'female', '1992-01-01', '5550000000', @id_rec);
SET @cli = SCOPE_IDENTITY();
INSERT INTO #ctx (k, v) VALUES ('pac', CAST(@pac AS nvarchar(20))), ('pac_off', CAST(@pac_off AS nvarchar(20))), ('cli', CAST(@cli AS nvarchar(20)));
SET @ok = CASE WHEN @pac IS NOT NULL AND @pac_off IS NOT NULL AND @cli IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: paciente con cuenta, paciente inactivo y cliente sin cuenta', @ok, N'faltan compradores';

-- Una receta emitida de la semilla, con sus partidas xd
DECLARE @folio_h varchar(20) = (SELECT TOP (1) r.folio FROM dbo.receta AS r WHERE r.estado = 'issued'
                                AND EXISTS (SELECT 1 FROM dbo.partida_receta AS p WHERE p.id_receta = r.id_receta) ORDER BY r.id_receta DESC);
DECLARE @id_rec_h int = (SELECT id_receta FROM dbo.receta WHERE folio = @folio_h);
-- D-119 punto 3: la venta con receta del hospital es del paciente de la receta. pac_h es el de folio_h; folio_a es una receta emitida con partidas de
-- un paciente activo de 18 anios o mas distinto de pac_h (pac_a); folio_m es una de un menor activo con tutor activo y pac_tutor el paciente con la
-- cuenta de ese tutor, si la tiene xd
DECLARE @pac_h int = (SELECT c.id_paciente FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE r.id_receta = @id_rec_h);
DECLARE @folio_a varchar(20) = (SELECT TOP (1) r.folio FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
                                WHERE r.estado = 'issued' AND p.activo = 1 AND c.id_paciente <> @pac_h AND dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(SYSUTCDATETIME() AS date)) >= 18
                                  AND EXISTS (SELECT 1 FROM dbo.partida_receta AS x WHERE x.id_receta = r.id_receta) ORDER BY r.id_receta DESC);
DECLARE @pac_a int = (SELECT c.id_paciente FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE r.folio = @folio_a);
DECLARE @folio_m varchar(20), @pac_tutor int;
SELECT TOP (1) @folio_m = r.folio, @pac_tutor = pt2.id_paciente
FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente AND p.activo = 1
JOIN dbo.paciente_tutor AS vt ON vt.id_paciente = p.id_paciente AND vt.activo = 1 JOIN dbo.tutor AS t ON t.id_tutor = vt.id_tutor
JOIN dbo.paciente AS pt2 ON pt2.id_cuenta_usuario = t.id_cuenta_usuario AND pt2.activo = 1
WHERE r.estado = 'issued' AND dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(SYSUTCDATETIME() AS date)) < 18
  AND EXISTS (SELECT 1 FROM dbo.partida_receta AS x WHERE x.id_receta = r.id_receta) ORDER BY r.id_receta DESC;
DECLARE @n_part int = (SELECT COUNT(*) FROM dbo.partida_receta WHERE id_receta = @id_rec_h);
INSERT INTO #ctx (k, v) VALUES ('folio_h', @folio_h), ('pac_h', CAST(@pac_h AS nvarchar(20))), ('folio_a', @folio_a), ('pac_a', CAST(@pac_a AS nvarchar(20))),
                               ('folio_m', @folio_m), ('pac_tutor', CAST(@pac_tutor AS nvarchar(20)));
SET @ok = CASE WHEN @folio_h IS NOT NULL AND @n_part > 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: existe una receta emitida con partidas', @ok, N'no hay receta emitida';
SET @ok = CASE WHEN @pac_h IS NOT NULL AND @pac_h <> @pac_a AND @folio_a IS NOT NULL AND @folio_m IS NOT NULL AND @pac_tutor IS NOT NULL AND @pac_tutor <> @pac_h THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: hay recetas emitidas de un adulto, de un menor con tutor y el paciente del tutor', @ok, N'faltan recetas o pacientes de la semilla';
EXEC #foto 'f0';
-- Autoprueba de la fotografia: un cambio dentro de una transaccion que se deshace debe hacer fallar la comparacion, y deshacerlo debe devolverla a igual xd
BEGIN TRANSACTION;
UPDATE dbo.medicamento SET existencia = existencia + 1 WHERE id_medicamento = @m3;
EXEC #igual N'', 'f0', 1;
SET @ok = CASE WHEN (SELECT v FROM #ctx WHERE k = '#igual') = N'0' THEN 1 ELSE 0 END;
ROLLBACK TRANSACTION;
EXEC #verificar N'Autoprueba: un cambio de existencia por id hace fallar la comparacion de la fotografia', @ok, N'la fotografia no detecto el cambio';
EXEC #igual N'', 'f0', 1;
SET @ok = CASE WHEN (SELECT v FROM #ctx WHERE k = '#igual') = N'1' THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: tras deshacer el cambio la fotografia vuelve a ser igual', @ok, N'la fotografia no volvio a ser igual';

-- ===== CA-01 y CA-02: busqueda de receta por folio (solo folio, linea y nombre del medicamento) xd
SET @sql = N'INSERT INTO #s_rec EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''{caj}'', @folio = ''{folio_h}'';';
EXEC #esperar N'CA-01: el cajero busca una receta emitida por su folio', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #s_rec) = @n_part AND NOT EXISTS (SELECT 1 FROM #s_rec WHERE folio <> @folio_h OR numero IS NULL OR medicamento IS NULL)
                AND (SELECT COUNT(*) FROM #s_rec AS s JOIN dbo.partida_receta AS p ON p.id_receta = @id_rec_h AND p.numero_linea = s.numero AND p.texto_medicamento = s.medicamento) = @n_part THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: devuelve el folio, el numero de linea y el nombre de cada partida', @ok, N'las filas no coinciden con las partidas';
EXEC #columnas N'CA-01: el resultado solo tiene folio, lineNumber y medicationName (sin diagnostico, instrucciones, doctor, paciente, peso ni estatura)',
    N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''CAJ-00001'', @folio = ''RCT-2026-000001''', N'folio,lineNumber,medicationName';
DELETE FROM #s_rec;
SET @sql = N'INSERT INTO #s_rec EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''{caj}'', @folio = ''REC-9999-999999'';';
EXEC #esperar N'CA-02: un folio inexistente no lanza error', @sql, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #s_rec) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: un folio inexistente no devuelve filas (la pantalla muestra "receta no encontrada")', @ok, N'devolvio filas';
SET @sql = N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''{rec}'', @folio = ''{folio_h}'';';
EXEC #esperar N'CA-12: recepcion no busca recetas en caja (51037)', @sql, 51037;
SET @sql = N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''{adm}'', @folio = ''{folio_h}'';';
EXEC #esperar N'CA-12: un administrador no busca recetas en caja (51037)', @sql, 51037;
SET @sql = N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''CAJ-00003'', @folio = ''{folio_h}'';';
EXEC #esperar N'CA-12: un cajero inactivo no busca recetas (51037)', @sql, 51037;
SET @sql = N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = NULL, @folio = ''{folio_h}'';';
EXEC #esperar N'CA-12: sin identificador de cajero es dato faltante (51009)', @sql, 51009;
SET @sql = N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''{caj}'', @folio = NULL;';
EXEC #esperar N'CA-01: un folio nulo es dato faltante (51009)', @sql, 51009;
SET @sql = N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''{caj}'', @folio = N''  '';';
EXEC #esperar N'CA-01: un folio en blanco es dato faltante (51009)', @sql, 51009;
EXEC #igual N'CA-01 y CA-02: las busquedas no escribieron nada', 'f0';

-- ===== CA-03: un medicamento con receta no se cobra sin verificacion xd
DECLARE @c_h nvarchar(200) = N'@id_paciente = {pac_h}';
DECLARE @l_m3 nvarchar(200) = N'[{"idMedicamento":{m3},"cantidad":1}]', @l_a4 nvarchar(200) = N'[{"idMedicamento":{a4},"cantidad":1}]',
        @l_m5 nvarchar(200) = N'[{"idMedicamento":{m5},"cantidad":1}]';
EXEC #venta N'CA-03: fraccion IV sin antibiotico sin verificacion (51031)', 51031, N'{tk}-v1', @l_m3, N'25.50';
EXEC #venta N'CA-03: fraccion IV sin antibiotico con origen pero sin confirmacion (51031)', 51031, N'{tk}-v2', @l_m3, N'25.50', @verif = N'@origen_receta = ''external''';
EXEC #venta N'CA-03: fraccion IV sin antibiotico con confirmacion en cero (51031)', 51031, N'{tk}-v3', @l_m3, N'25.50', @verif = N'@origen_receta = ''external'', @receta_confirmada = 0';
EXEC #venta N'CA-03: fraccion IV sin antibiotico con confirmacion pero sin origen (51031)', 51031, N'{tk}-v4', @l_m3, N'25.50', @verif = N'@receta_confirmada = 1';
EXEC #venta N'CA-03: origen que no es hospital ni external (51031)', 51031, N'{tk}-v5', @l_m3, N'25.50', @verif = N'@origen_receta = ''paper'', @receta_confirmada = 1';
EXEC #venta N'CA-03: origen hospital sin folio (51031)', 51031, N'{tk}-v6', @l_m3, N'25.50', @verif = N'@origen_receta = ''hospital'', @receta_confirmada = 1';
EXEC #venta N'CA-03: origen external con folio del hospital (51031)', 51031, N'{tk}-v7', @l_m3, N'25.50', @verif = N'@origen_receta = ''external'', @folio_receta = ''{folio_h}'', @receta_confirmada = 1';
EXEC #venta N'CA-03: folio del hospital sin origen (51031)', 51031, N'{tk}-v8', @l_m5, N'10.00', @verif = N'@folio_receta = ''{folio_h}''';
EXEC #venta N'CA-03: origen sin confirmar aunque la venta no lo exija (51031)', 51031, N'{tk}-v10', @l_m5, N'10.00', @verif = N'@origen_receta = ''external'', @receta_confirmada = 0';
EXEC #igual N'CA-03: ninguna de esas ventas escribio ni movio existencias', 'f0';

-- ===== CA-04: antibiotico de fraccion IV; solo se exige la anotacion en el registro de antibioticos (D-119 punto 3) xd
EXEC #venta N'CA-04: antibiotico sin la anotacion del registro (51031)', 51031, N'{tk}-a1', @l_a4, N'40.25', @verif = N'@origen_receta = ''external'', @receta_confirmada = 1';
EXEC #venta N'CA-04: antibiotico con la anotacion del registro en cero (51031)', 51031, N'{tk}-a5', @l_a4, N'40.25', @verif = N'@origen_receta = ''external'', @receta_confirmada = 1, @registro_antibiotico_anotado = 0';
EXEC #venta N'CA-04: sin antibiotico, la anotacion del registro se rechaza (51031)', 51031, N'{tk}-a6', @l_m3, N'25.50', @verif = N'@origen_receta = ''external'', @receta_confirmada = 1, @registro_antibiotico_anotado = 1';
EXEC #venta N'CA-04: la anotacion del registro sin origen de receta (51031)', 51031, N'{tk}-a8', @l_a4, N'40.25', @verif = N'@registro_antibiotico_anotado = 1';
EXEC #igual N'CA-04: ninguno de esos rechazos escribio', 'f0';
EXEC #venta N'CA-04: antibiotico con la anotacion del registro (se cobra)', 0, N'{tk}-a9', @l_a4, N'40.25',
    @verif = N'@origen_receta = ''external'', @receta_confirmada = 1, @registro_antibiotico_anotado = 1';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.venta AS v JOIN dbo.verificacion_receta_venta AS x ON x.id_venta = v.id_venta
                            WHERE v.token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-a9' AND x.origen_receta = 'external' AND x.id_receta IS NULL AND x.registro_antibiotico_anotado = 1
                              AND x.id_cuenta_verifica = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001')
                              AND x.fecha_verificacion = v.fecha_finalizacion) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04: la fila de verificacion guarda origen, la anotacion del registro, al cajero y el instante', @ok, N'la verificacion no coincide';

-- ===== CA-05: fracciones V y VI no exigen verificacion xd
EXEC #venta N'CA-05: fraccion V sin verificacion (se cobra)', 0, N'{tk}-s1', @l_m5, N'10.00';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #rec WHERE prescriptionSource IS NULL AND total = 10.00) = 1
                AND NOT EXISTS (SELECT 1 FROM dbo.verificacion_receta_venta AS x JOIN dbo.venta AS v ON v.id_venta = x.id_venta WHERE v.token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-s1') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: no existe fila de verificacion para esa venta', @ok, N'hay una fila de verificacion';
EXEC #venta N'CA-05: fraccion V con una verificacion externa confirmada (se cobra y la guarda)', 0, N'{tk}-s2', @l_m5, N'10.00', @verif = N'@origen_receta = ''external'', @receta_confirmada = 1';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.venta AS v JOIN dbo.verificacion_receta_venta AS x ON x.id_venta = v.id_venta
                            WHERE v.token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-s2' AND x.origen_receta = 'external' AND x.registro_antibiotico_anotado IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: la verificacion opcional tiene vacia la marca de antibiotico', @ok, N'la marca de antibiotico no esta vacia';
EXEC #foto 'f1';
EXEC #venta N'CA-02: una venta con receta del hospital inexistente (51032)', 51032, N'{tk}-h1', @l_m5, N'10.00', @verif = N'@origen_receta = ''hospital'', @folio_receta = ''REC-9999-999999'', @receta_confirmada = 1';
EXEC #venta N'CA-02: la receta del hospital sin confirmar no se acepta (51031)', 51031, N'{tk}-h2', @l_m5, N'10.00', @verif = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_h}''';
EXEC #igual N'CA-02: los rechazos 51032 y 51031 no escribieron ni movieron existencias', 'f1';
EXEC #venta N'CA-02: una venta con la receta emitida del hospital, a nombre del paciente de la receta (se cobra)', 0, N'{tk}-h3', @l_m3, N'25.50', @comprador = @c_h, @verif = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_h}'', @receta_confirmada = 1';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE prescriptionSource = 'hospital' AND prescriptionFolio = @folio_h)
                AND EXISTS (SELECT 1 FROM dbo.venta AS v JOIN dbo.verificacion_receta_venta AS x ON x.id_venta = v.id_venta
                            WHERE v.token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-h3' AND x.id_receta = @id_rec_h AND x.origen_receta = 'hospital' AND v.id_paciente = @pac_h) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: el recibo y la verificacion llevan el folio de la receta del hospital y la venta es del paciente de la receta', @ok, N'la receta no coincide';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.partida_receta WHERE id_receta = @id_rec_h) = @n_part AND (SELECT estado FROM dbo.receta WHERE id_receta = @id_rec_h) = 'issued' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: la venta no cambia la receta (RN-34)', @ok, N'la receta cambio';

-- ===== D-119 punto 3 (RN-31): la venta con receta del hospital es del paciente de la receta; sin comprador se deriva de la receta xd
DECLARE @v_h nvarchar(300) = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_h}'', @receta_confirmada = 1';
EXEC #foto 'fp0';
EXEC #venta N'D-119: receta del hospital con otro paciente como comprador (51260)', 51260, N'{tk}-p1', @l_m3, N'25.50', @verif = @v_h;
EXEC #venta N'D-119: receta del hospital con un nombre suelto como comprador (51260)', 51260, N'{tk}-p2', @l_m3, N'25.50', @comprador = N'@nombre_cliente = N''Cliente de prueba''', @verif = @v_h;
EXEC #venta N'D-119: receta del hospital con un cliente sin cuenta como comprador (51260)', 51260, N'{tk}-p3', @l_m3, N'25.50', @comprador = N'@id_cliente_sin_cuenta = {cli}', @verif = @v_h;
EXEC #venta N'D-119: la receta de otro paciente adulto con el paciente de la receta anterior (51260)', 51260, N'{tk}-p4', @l_m3, N'25.50', @comprador = @c_h,
    @verif = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_a}'', @receta_confirmada = 1';
EXEC #venta N'D-119: la receta de un menor con el paciente de su tutor como comprador (51260)', 51260, N'{tk}-p5', @l_m3, N'25.50', @comprador = N'@id_paciente = {pac_tutor}',
    @verif = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_m}'', @receta_confirmada = 1';
EXEC #venta N'D-119: dos compradores a la vez siguen siendo 51009', 51009, N'{tk}-p6', @l_m3, N'25.50', @comprador = N'@id_paciente = {pac_h}, @nombre_cliente = N''Otro''', @verif = @v_h;
EXEC #venta N'D-119: sin comprador y sin receta del hospital sigue siendo 51009', 51009, N'{tk}-p7', @l_m5, N'10.00', @comprador = N'@id_paciente = NULL';
EXEC #venta N'D-119: sin comprador y con una receta externa sigue siendo 51009', 51009, N'{tk}-p8', @l_m3, N'25.50', @comprador = N'@id_paciente = NULL', @verif = N'@origen_receta = ''external'', @receta_confirmada = 1';
EXEC #venta N'D-119: sin comprador y con un folio del hospital inexistente (51032)', 51032, N'{tk}-p9', @l_m3, N'25.50', @comprador = N'@id_paciente = NULL',
    @verif = N'@origen_receta = ''hospital'', @folio_receta = ''REC-9999-999999'', @receta_confirmada = 1';
EXEC #igual N'D-119: ninguno de esos rechazos escribio ni movio existencias', 'fp0';
EXEC #venta N'D-119: la receta de otro paciente adulto, a nombre de su paciente (se cobra)', 0, N'{tk}-pa', @l_m3, N'25.50', @comprador = N'@id_paciente = {pac_a}',
    @verif = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_a}'', @receta_confirmada = 1';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.venta AS v WHERE v.token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-pa' AND v.id_paciente = @pac_a AND v.id_cliente_sin_cuenta IS NULL AND v.nombre_cliente IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-119: la venta con la receta del adulto quedo a nombre de su paciente', @ok, N'comprador distinto';
EXEC #venta N'D-119: sin comprador, la receta del hospital deriva el comprador (se cobra)', 0, N'{tk}-pd', @l_m3, N'25.50', @comprador = N'@id_paciente = NULL', @verif = @v_h;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE buyerKind = 'patient' AND prescriptionSource = 'hospital' AND prescriptionFolio = @folio_h AND alreadyCollected = 0)
                AND EXISTS (SELECT 1 FROM dbo.venta AS v WHERE v.token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-pd' AND v.id_paciente = @pac_h AND v.id_cliente_sin_cuenta IS NULL AND v.nombre_cliente IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-119: la venta sin comprador quedo a nombre del paciente de la receta', @ok, N'no se derivo el comprador';
EXEC #foto 'fp1';
EXEC #venta N'D-119: el reenvio sin comprador devuelve el recibo original', 0, N'{tk}-pd', @l_m3, N'25.50', @comprador = N'@id_paciente = NULL', @verif = @v_h;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE alreadyCollected = 1 AND prescriptionFolio = @folio_h) THEN 1 ELSE 0 END;
EXEC #verificar N'D-119: el reenvio sin comprador marca alreadyCollected = 1', @ok, N'no devolvio el recibo original';
EXEC #venta N'D-119: el reenvio con el paciente de la receta devuelve el mismo recibo', 0, N'{tk}-pd', @l_m3, N'25.50', @comprador = @c_h, @verif = @v_h;
EXEC #venta N'D-119: el reenvio con otro comprador (51034)', 51034, N'{tk}-pd', @l_m3, N'25.50', @verif = @v_h;
EXEC #igual N'D-119: los reenvios no escribieron', 'fp1';
SET @sql = N'EXEC dbo.usp_cobrar_venta @identificador_cajero = ''CAJ-00001'', @token_cobro = ''x'', @id_paciente = 1, @lineas = N''[]'', @total_esperado = 1, @accion_documento = ''retained'';';
EXEC #esperar N'D-119: usp_cobrar_venta ya no tiene el parametro accion_documento (8145)', @sql, 8145;
SET @sql = N'EXEC dbo.usp_cobrar_venta @identificador_cajero = ''CAJ-00001'', @token_cobro = ''x'', @id_paciente = 1, @lineas = N''[]'', @total_esperado = 1, @vigencia_y_saldo_confirmados = 1;';
EXEC #esperar N'D-119: usp_cobrar_venta ya no tiene el parametro vigencia_y_saldo_confirmados (8145)', @sql, 8145;
SET @ok = CASE WHEN COL_LENGTH('dbo.verificacion_receta_venta', 'accion_documento') IS NULL AND COL_LENGTH('dbo.verificacion_receta_venta', 'vigencia_y_saldo_confirmados') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-119: la verificacion de receta ya no tiene accion_documento ni vigencia_y_saldo_confirmados', @ok, N'quedan columnas';
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}F3'', @presentacion = N''caja'', @unidad_venta = N''caja'', @precio_unitario = 1.00, @clase_dispensacion = ''III'';';
EXEC #esperar N'D-119: crear un medicamento de fraccion III se rechaza (51046)', @sql, 51046;
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}F2'', @presentacion = N''caja'', @unidad_venta = N''caja'', @precio_unitario = 1.00, @clase_dispensacion = ''II'';';
EXEC #esperar N'D-119: crear un medicamento de fraccion II se rechaza (51046)', @sql, 51046;
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}F1'', @presentacion = N''caja'', @unidad_venta = N''caja'', @precio_unitario = 1.00, @clase_dispensacion = ''I'';';
EXEC #esperar N'D-119: crear un medicamento de fraccion I se rechaza (51046)', @sql, 51046;
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {m5}, @clase_dispensacion = ''III'';';
EXEC #esperar N'D-119: editar un medicamento a la fraccion III se rechaza (51046)', @sql, 51046;
SET @sql = N'INSERT INTO dbo.medicamento (nombre, presentacion, unidad_venta, precio_unitario, existencia, clase_dispensacion, requiere_receta, es_antibiotico, activo) VALUES (N''{pref}F3'', N''caja'', N''caja'', 1.00, 0, ''III'', 1, 0, 1);';
EXEC #esperar N'D-119: un INSERT directo de fraccion III se rechaza con el CHECK (547)', @sql, 547, N'ck_medicamento_clase_valida';
SET @sql = N'INSERT INTO dbo.medicamento (nombre, presentacion, unidad_venta, precio_unitario, existencia, clase_dispensacion, requiere_receta, es_antibiotico, activo) VALUES (N''{pref}F4'', N''caja'', N''caja'', 1.00, 0, ''IV'', 0, 0, 1);';
EXEC #esperar N'D-119: la fraccion IV sin receta se rechaza con el CHECK (547)', @sql, 547, N'ck_medicamento_receta_segun_clase';

-- ===== CA-06: venta valida con dos lineas xd
DECLARE @s5 int = (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @m5), @s6 int = (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @m6);
EXEC #venta N'CA-06: venta de 2 unidades y 1 unidad de dos medicamentos (se cobra)', 0, N'{tk}-b1', N'[{"idMedicamento":{m5},"cantidad":2},{"idMedicamento":{m6},"cantidad":1}]', N'27.75';
DECLARE @sale int = (SELECT TOP (1) saleId FROM #rec);
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #rec) = 1 AND EXISTS (SELECT 1 FROM #rec WHERE folio LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]' AND total = 27.75
                       AND lineCount = 2 AND alreadyCollected = 0 AND status = N'Cobrada' AND cashierId = 'CAJ-00001' AND buyerKind = 'patient') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: se asigna un folio VTA, el recibo trae el total, dos lineas y alreadyCollected = 0', @ok, N'el recibo no coincide';
SET @ok = CASE WHEN (SELECT monto_total FROM dbo.venta WHERE id_venta = @sale) = 27.75 AND dbo.fn_total_venta(@sale) = 27.75 AND (SELECT estado FROM dbo.venta WHERE id_venta = @sale) = 'finalized' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: el total guardado es la suma de cantidad por precio congelado y coincide con fn_total_venta', @ok, N'el total no coincide';
SET @ok = CASE WHEN (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @m5) = @s5 - 2 AND (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @m6) = @s6 - 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: la existencia baja 2 y 1', @ok, N'la existencia no bajo lo esperado';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.movimiento_inventario AS mv JOIN dbo.linea_venta AS lv ON lv.id_linea_venta = mv.id_linea_venta
                     WHERE lv.id_venta = @sale AND mv.tipo_movimiento = 'sale' AND mv.cantidad = -lv.cantidad AND mv.id_medicamento = lv.id_medicamento AND mv.tipo_creador = 'account'
                       AND mv.id_cuenta_creacion = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001')) = 2
                AND (SELECT COUNT(*) FROM dbo.linea_venta WHERE id_venta = @sale) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: hay un movimiento sale por linea, con el id de la linea y el cajero', @ok, N'los movimientos no coinciden';
SET @ok = CASE WHEN (SELECT numero_linea FROM dbo.linea_venta WHERE id_venta = @sale AND id_medicamento = @m5) = 1 AND (SELECT numero_linea FROM dbo.linea_venta WHERE id_venta = @sale AND id_medicamento = @m6) = 2
                AND (SELECT precio_unitario FROM dbo.linea_venta WHERE id_venta = @sale AND id_medicamento = @m5) = 10.00 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: las lineas conservan el orden de la peticion y el precio congelado', @ok, N'las lineas no coinciden';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.venta WHERE id_venta = @sale AND folio_recibo = (SELECT folio FROM #rec) AND token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-b1') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: la venta guarda el folio y el token de cobro', @ok, N'folio o token no coinciden';
EXEC #venta N'CA-06: venta al cliente sin cuenta (se cobra)', 0, N'{tk}-b2', @l_m5, N'10.00', @comprador = N'@id_cliente_sin_cuenta = {cli}';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE buyerKind = 'walk_in' AND buyer = N'Prueba ' + @pref + N'C') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: el recibo muestra al cliente sin cuenta', @ok, N'el comprador no coincide';
EXEC #venta N'CA-06: venta a un nombre suelto con espacios en los extremos (se cobra)', 0, N'{tk}-b3', @l_m5, N'10.00', @comprador = N'@nombre_cliente = N''   Comprador Mostrador   ''';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE buyerKind = 'name' AND buyer = N'Comprador Mostrador') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: el nombre se guarda limpio y el recibo lo muestra', @ok, N'el nombre no coincide';
-- Folios y consecutivos: los recibos de la corrida tienen folios distintos xd
SET @ok = CASE WHEN (SELECT COUNT(DISTINCT folio_recibo) FROM dbo.venta WHERE token_cobro LIKE 'pc' + CAST(@run AS varchar(4)) + '-%') = (SELECT COUNT(*) FROM dbo.venta WHERE token_cobro LIKE 'pc' + CAST(@run AS varchar(4)) + '-%') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: dos ventas nunca comparten folio', @ok, N'hay folios repetidos';

-- ===== CA-07: cantidades y existencias xd
EXEC #foto 'f2';
EXEC #venta N'CA-07: una cantidad mayor que la existencia (51030)', 51030, N'{tk}-q1', N'[{"idMedicamento":{m5},"cantidad":1000000}]', N'10000000.00';
EXEC #venta N'CA-07: una linea buena y otra por encima de la existencia no cobra ninguna (51030)', 51030, N'{tk}-q2', N'[{"idMedicamento":{m6},"cantidad":1},{"idMedicamento":{m5},"cantidad":1000000}]', N'10000007.75';
EXEC #venta N'CA-07: cantidad cero (51009)', 51009, N'{tk}-q3', N'[{"idMedicamento":{m5},"cantidad":0}]', N'10.00';
EXEC #venta N'CA-07: cantidad negativa (51009)', 51009, N'{tk}-q4', N'[{"idMedicamento":{m5},"cantidad":-1}]', N'10.00';
EXEC #venta N'CA-07: cantidad no entera (51009)', 51009, N'{tk}-q5', N'[{"idMedicamento":{m5},"cantidad":1.5}]', N'10.00';
EXEC #venta N'CA-07: cantidad como texto (51009)', 51009, N'{tk}-q6', N'[{"idMedicamento":{m5},"cantidad":"2"}]', N'10.00';
EXEC #venta N'CA-07: cantidad nula (51009)', 51009, N'{tk}-q7', N'[{"idMedicamento":{m5},"cantidad":null}]', N'10.00';
EXEC #venta N'CA-07: cantidad en notacion exponencial (51009)', 51009, N'{tk}-q8', N'[{"idMedicamento":{m5},"cantidad":1e2}]', N'10.00';
EXEC #venta N'CA-07: cantidad que no cabe en un entero (51009)', 51009, N'{tk}-q9', N'[{"idMedicamento":{m5},"cantidad":99999999999}]', N'10.00';
EXEC #igual N'CA-07: ninguna de esas ventas escribio ni movio existencias', 'f2';
-- Existencia justa: se vende todo y despues una unidad mas no pasa; la existencia nunca baja de cero xd
EXEC #venta N'CA-07: se vende toda la existencia del medicamento corto (se cobra)', 0, N'{tk}-z1', N'[{"idMedicamento":{mz},"cantidad":3}]', N'36.00';
SET @ok = CASE WHEN (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @mz) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: la existencia queda en cero', @ok, N'la existencia no es cero';
EXEC #venta N'CA-07: una unidad mas ya no hay (51030)', 51030, N'{tk}-z2', N'[{"idMedicamento":{mz},"cantidad":1}]', N'12.00';
SET @ok = CASE WHEN (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @mz) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: la existencia sigue en cero y nunca negativa', @ok, N'la existencia no es cero';

-- ===== CA-09 y CA-18: cobro idempotente y reutilizacion del token xd
EXEC #venta N'CA-09: primer cobro con el token de la prueba de idempotencia', 0, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m6},"cantidad":2}]', N'25.50';
DECLARE @sale_i int = (SELECT TOP (1) saleId FROM #rec), @folio_i varchar(20) = (SELECT TOP (1) folio FROM #rec);
SELECT @s5 = existencia FROM dbo.medicamento WHERE id_medicamento = @m5;
SELECT @s6 = existencia FROM dbo.medicamento WHERE id_medicamento = @m6;
EXEC #foto 'f3';
EXEC #venta N'CA-09: el mismo token y la misma venta devuelven el recibo original', 0, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m6},"cantidad":2}]', N'25.50';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE saleId = @sale_i AND folio = @folio_i AND alreadyCollected = 1 AND total = 25.50) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-09: el recibo es el original y alreadyCollected = 1', @ok, N'no devolvio el recibo original';
EXEC #igual N'CA-09: el reenvio no creo otra venta ni descontó otra vez', 'f3';
EXEC #venta N'CA-09: el mismo token con las lineas en otro orden sigue siendo la misma venta', 0, N'{tk}-i1', N'[{"idMedicamento":{m6},"cantidad":2},{"idMedicamento":{m5},"cantidad":1}]', N'25.50';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE saleId = @sale_i AND alreadyCollected = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-09: el orden de las lineas no cuenta en la comparacion', @ok, N'no devolvio el recibo original';
EXEC #venta N'CA-09: el total que mostro la pantalla no cuenta en la comparacion', 0, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m6},"cantidad":2}]', N'999.99';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE saleId = @sale_i AND alreadyCollected = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-09: un total distinto en el reenvio devuelve igual el recibo original', @ok, N'no devolvio el recibo original';
EXEC #igual N'CA-09: ninguno de los reenvios escribio', 'f3';
EXEC #venta N'CA-18: el mismo token con otro cajero (51034)', 51034, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m6},"cantidad":2}]', N'25.50', @cajero = N'''CAJ-00002''';
EXEC #venta N'CA-18: el mismo token con otro comprador (51034)', 51034, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m6},"cantidad":2}]', N'25.50', @comprador = N'@id_cliente_sin_cuenta = {cli}';
EXEC #venta N'CA-18: el mismo token con un nombre suelto en lugar del paciente (51034)', 51034, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m6},"cantidad":2}]', N'25.50', @comprador = N'@nombre_cliente = N''Otro''';
EXEC #venta N'CA-18: el mismo token con otra cantidad (51034)', 51034, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":2},{"idMedicamento":{m6},"cantidad":2}]', N'45.50';
EXEC #venta N'CA-18: el mismo token con otro conjunto de lineas (51034)', 51034, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1}]', N'10.00';
EXEC #venta N'CA-18: el mismo token con una linea de mas (51034)', 51034, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m6},"cantidad":2},{"idMedicamento":{mz},"cantidad":1}]', N'37.50';
EXEC #venta N'CA-18: el mismo token con una verificacion que la venta no tiene (51034)', 51034, N'{tk}-i1', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m6},"cantidad":2}]', N'25.50', @verif = N'@origen_receta = ''external'', @receta_confirmada = 1';
EXEC #igual N'CA-18: ningun rechazo 51034 escribio', 'f3';
-- Venta con verificacion: un reenvio con otro origen, otro folio o sin la anotacion del registro es otra venta xd
EXEC #venta N'CA-18: se cobra una venta de antibiotico con la receta del hospital', 0, N'{tk}-i2', @l_a4, N'40.25', @comprador = @c_h,
    @verif = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_h}'', @receta_confirmada = 1, @registro_antibiotico_anotado = 1';
EXEC #foto 'f4';
EXEC #venta N'CA-09: el reenvio con la misma verificacion devuelve el recibo original', 0, N'{tk}-i2', @l_a4, N'40.25', @comprador = @c_h,
    @verif = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_h}'', @receta_confirmada = 1, @registro_antibiotico_anotado = 1';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE alreadyCollected = 1 AND prescriptionFolio = @folio_h) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-09: el recibo original conserva la receta', @ok, N'no devolvio el recibo original';
EXEC #venta N'CA-18: el reenvio sin la anotacion del registro de antibiotico (51034)', 51034, N'{tk}-i2', @l_a4, N'40.25', @comprador = @c_h,
    @verif = N'@origen_receta = ''hospital'', @folio_receta = ''{folio_h}'', @receta_confirmada = 1';
EXEC #venta N'CA-18: el reenvio con origen externo (51034)', 51034, N'{tk}-i2', @l_a4, N'40.25', @comprador = @c_h,
    @verif = N'@origen_receta = ''external'', @receta_confirmada = 1, @registro_antibiotico_anotado = 1';
EXEC #venta N'CA-18: el reenvio sin verificacion (51034)', 51034, N'{tk}-i2', @l_a4, N'40.25', @comprador = @c_h;
EXEC #igual N'CA-18: los rechazos de la venta con verificacion no escribieron', 'f4';
-- Venta con verificacion externa y sin antibiotico (fracciones IV y V): reenviarla sin verificacion tambien es otra venta (la comparacion es segura ante nulos) xd
EXEC #venta N'CA-18: se cobra una venta de fraccion IV sin antibiotico con verificacion externa', 0, N'{tk}-i3', @l_m3, N'25.50', @verif = N'@origen_receta = ''external'', @receta_confirmada = 1';
EXEC #foto 'f4b';
EXEC #venta N'CA-18: el reenvio de la fraccion IV sin antibiotico con la misma verificacion devuelve el recibo original', 0, N'{tk}-i3', @l_m3, N'25.50', @verif = N'@origen_receta = ''external'', @receta_confirmada = 1';
EXEC #venta N'CA-18: el reenvio de la fraccion IV sin antibiotico sin verificacion (51034)', 51034, N'{tk}-i3', @l_m3, N'25.50';
EXEC #venta N'CA-18: el reenvio de la fraccion V con verificacion externa, sin verificacion (51034)', 51034, N'{tk}-s2', @l_m5, N'10.00';
EXEC #igual N'CA-18: los reenvios sin verificacion de ventas con verificacion externa no escribieron', 'f4b';

-- Longitudes: un token de mas de 40 caracteres o un folio de mas de 20 se rechaza (51009) en lugar de truncarse xd
EXEC #foto 'f4c';
EXEC #venta N'CA-18: un token de 41 caracteres (51009)', 51009, N'{tk}-0123456789012345678901234567890123', @l_m5, N'10.00';
EXEC #venta N'CA-18: otro token de 41 caracteres que comparte 40 con el anterior (51009)', 51009, N'{tk}-0123456789012345678901234567890129', @l_m5, N'10.00';
EXEC #venta N'CA-01: un folio de receta del hospital de 21 caracteres (51009)', 51009, N'{tk}-l1', @l_m3, N'25.50', @verif = N'@origen_receta = ''hospital'', @folio_receta = ''REC-9999-9999999999999'', @receta_confirmada = 1';
SET @sql = N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''{caj}'', @folio = ''REC-9999-9999999999999'';';
EXEC #esperar N'CA-01: un folio de 21 caracteres en la busqueda (51009)', @sql, 51009;
EXEC #igual N'CA-01 y CA-18: los rechazos por longitud no escribieron', 'f4c';
EXEC #foto 'f4';

-- ===== CA-10 y CA-21: comprador, formas de las lineas y existencia de medicamento y comprador xd
EXEC #venta N'CA-10: sin comprador (51009)', 51009, N'{tk}-c1', @l_m5, N'10.00', @comprador = N'@id_paciente = NULL';
EXEC #venta N'CA-10: un nombre en blanco cuenta como sin comprador (51009)', 51009, N'{tk}-c2', @l_m5, N'10.00', @comprador = N'@nombre_cliente = N'' ''';
EXEC #venta N'CA-10: dos compradores, paciente y cliente (51009)', 51009, N'{tk}-c3', @l_m5, N'10.00', @comprador = N'@id_paciente = {pac}, @id_cliente_sin_cuenta = {cli}';
EXEC #venta N'CA-10: dos compradores, paciente y nombre (51009)', 51009, N'{tk}-c4', @l_m5, N'10.00', @comprador = N'@id_paciente = {pac}, @nombre_cliente = N''Alguien''';
EXEC #venta N'CA-10: tres compradores (51009)', 51009, N'{tk}-c5', @l_m5, N'10.00', @comprador = N'@id_paciente = {pac}, @id_cliente_sin_cuenta = {cli}, @nombre_cliente = N''Alguien''';
EXEC #venta N'CA-10: sin lineas (51009)', 51009, N'{tk}-c6', N'[]', N'10.00';
EXEC #venta N'CA-10: nombre del comprador de mas de 150 caracteres (51009)', 51009, N'{tk}-c7', @l_m5, N'10.00', @comprador = N'@nombre_cliente = N''ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ''';
EXEC #venta N'CA-21: un objeto en lugar de un arreglo (51009)', 51009, N'{tk}-l1', N'{"idMedicamento":{m5},"cantidad":1}', N'10.00';
EXEC #venta N'CA-21: un texto que no es JSON (51009)', 51009, N'{tk}-l2', N'no es json', N'10.00';
EXEC #venta N'CA-21: un numero suelto (51009)', 51009, N'{tk}-l3', N'5', N'10.00';
EXEC #venta N'CA-21: un arreglo de numeros (51009)', 51009, N'{tk}-l4', N'[1,2]', N'10.00';
EXEC #venta N'CA-21: un arreglo de arreglos (51009)', 51009, N'{tk}-l5', N'[[{m5},1]]', N'10.00';
EXEC #venta N'CA-21: lineas nulas (51009)', 51009, N'{tk}-l6', NULL, N'10.00';
EXEC #venta N'CA-21: un objeto vacio en el arreglo (51009)', 51009, N'{tk}-l7', N'[{}]', N'10.00';
EXEC #venta N'CA-21: falta idMedicamento (51009)', 51009, N'{tk}-l8', N'[{"cantidad":1}]', N'10.00';
EXEC #venta N'CA-21: falta cantidad (51009)', 51009, N'{tk}-l9', N'[{"idMedicamento":{m5}}]', N'10.00';
EXEC #venta N'CA-21: idMedicamento no entero (51009)', 51009, N'{tk}-l10', N'[{"idMedicamento":1.5,"cantidad":1}]', N'10.00';
EXEC #venta N'CA-21: idMedicamento como texto (51009)', 51009, N'{tk}-l11', N'[{"idMedicamento":"{m5}","cantidad":1}]', N'10.00';
EXEC #venta N'CA-21: idMedicamento cero (51009)', 51009, N'{tk}-l12', N'[{"idMedicamento":0,"cantidad":1}]', N'10.00';
EXEC #venta N'CA-21: idMedicamento negativo (51009)', 51009, N'{tk}-l13', N'[{"idMedicamento":-4,"cantidad":1}]', N'10.00';
EXEC #venta N'CA-21: el mismo medicamento dos veces (51009)', 51009, N'{tk}-l14', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{m5},"cantidad":2}]', N'30.00';
EXEC #venta N'CA-21: una llave repetida en una linea (51009)', 51009, N'{tk}-l15', N'[{"idMedicamento":{m5},"idMedicamento":{m6},"cantidad":1}]', N'10.00';
EXEC #venta N'CA-21: la llave cantidad repetida (51009)', 51009, N'{tk}-l16', N'[{"idMedicamento":{m5},"cantidad":1,"cantidad":2}]', N'10.00';
EXEC #venta N'CA-21: una llave con otras mayusculas (51009)', 51009, N'{tk}-l17', N'[{"idmedicamento":{m5},"cantidad":1}]', N'10.00';
-- Mas de 50 lineas: 51 medicamentos distintos (ids 1 a 51); se rechaza antes de buscar ninguno xd
DECLARE @l51 nvarchar(max) = N'[' + (SELECT STRING_AGG(CAST(N'{"idMedicamento":' + CAST(n AS nvarchar(10)) + N',"cantidad":1}' AS nvarchar(max)), N',') FROM (SELECT TOP (51) ROW_NUMBER() OVER (ORDER BY object_id) AS n FROM sys.all_objects) AS t) + N']';
EXEC #venta N'CA-21: mas de 50 lineas (51009)', 51009, N'{tk}-l18', @l51, N'100.00';
EXEC #venta N'CA-21: un medicamento que no existe (51033)', 51033, N'{tk}-l19', N'[{"idMedicamento":2000000000,"cantidad":1}]', N'10.00';
EXEC #venta N'CA-21: un medicamento inactivo (51033)', 51033, N'{tk}-l20', N'[{"idMedicamento":{mi},"cantidad":1}]', N'5.00';
EXEC #venta N'CA-21: una linea buena y un medicamento inactivo no cobra ninguna (51033)', 51033, N'{tk}-l21', N'[{"idMedicamento":{m5},"cantidad":1},{"idMedicamento":{mi},"cantidad":1}]', N'15.00';
EXEC #venta N'CA-21: un paciente que no existe (51038)', 51038, N'{tk}-l22', @l_m5, N'10.00', @comprador = N'@id_paciente = 2000000000';
EXEC #venta N'CA-21: un cliente sin cuenta que no existe (51038)', 51038, N'{tk}-l23', @l_m5, N'10.00', @comprador = N'@id_cliente_sin_cuenta = 2000000000';
EXEC #venta N'CA-21: un paciente inactivo no compra (51007)', 51007, N'{tk}-l24', @l_m5, N'10.00', @comprador = N'@id_paciente = {pac_off}';
EXEC #igual N'CA-10 y CA-21: ninguno de esos rechazos escribio ni movio existencias', 'f4';

-- ===== Token de cobro: forma y caracteres xd
EXEC #venta N'CA-21: un token nulo (51009)', 51009, NULL, @l_m5, N'10.00';
EXEC #venta N'CA-21: un token vacio (51009)', 51009, N'', @l_m5, N'10.00';
EXEC #venta N'CA-21: un token con espacios (51009)', 51009, N'tok con espacio', @l_m5, N'10.00';
EXEC #venta N'CA-21: un token con un signo que no se acepta (51009)', 51009, N'tok!1', @l_m5, N'10.00';
EXEC #venta N'CA-21: un token con comillas (51009)', 51009, N'tok''1', @l_m5, N'10.00';
EXEC #venta N'CA-21: un token con acento (51009)', 51009, N'tokén1', @l_m5, N'10.00';
EXEC #venta N'CA-21: un token con guion y guion bajo se acepta', 0, N'{tk}-g_1', @l_m5, N'10.00';
EXEC #foto 'f5';

-- ===== Total esperado, cajero de la demostracion (CA-12, nivel base de datos) y CA-23 xd
EXEC #venta N'CA-23: un total esperado nulo (51009)', 51009, N'{tk}-t1', @l_m5, N'NULL';
EXEC #venta N'CA-23: un total esperado en cero (51009)', 51009, N'{tk}-t2', @l_m5, N'0';
EXEC #venta N'CA-23: un total esperado negativo (51009)', 51009, N'{tk}-t3', @l_m5, N'-10.00';
EXEC #venta N'CA-23: un total distinto del de los precios actuales (51028)', 51028, N'{tk}-t4', @l_m5, N'10.01';
EXEC #venta N'CA-12: recepcion no cobra (51037)', 51037, N'{tk}-u1', @l_m5, N'10.00', @cajero = N'''REC-00001''';
EXEC #venta N'CA-12: un administrador no cobra (51037)', 51037, N'{tk}-u2', @l_m5, N'10.00', @cajero = N'''ADM-00001''';
EXEC #venta N'CA-12: un cajero inactivo no cobra (51037)', 51037, N'{tk}-u3', @l_m5, N'10.00', @cajero = N'''CAJ-00003''';
-- El identificador desconocido se elige libre en esta base (de 99999 hacia abajo), porque otras suites corridas antes sobre la misma copia pueden
-- haber creado cajeros; asi el caso no depende del orden de las suites xd
DECLARE @caj_n int = 99999;
WHILE EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-' + RIGHT('0000' + CAST(@caj_n AS varchar(5)), 5)) SET @caj_n -= 1;
DECLARE @caj_libre nvarchar(40) = N'''CAJ-' + RIGHT(N'0000' + CAST(@caj_n AS nvarchar(5)), 5) + N'''';
EXEC #venta N'CA-12: un identificador desconocido no cobra (51037)', 51037, N'{tk}-u4', @l_m5, N'10.00', @cajero = @caj_libre;
EXEC #venta N'CA-12: sin identificador es dato faltante (51009)', 51009, N'{tk}-u5', @l_m5, N'10.00', @cajero = N'NULL';
EXEC #venta N'CA-12: un identificador de paciente no es un cajero (51037)', 51037, N'{tk}-u6', @l_m5, N'10.00', @cajero = N'''PAC-00001''';
SET @sql = N'DECLARE @c int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = ''{adm}''); EXEC dbo.usp_cobrar_venta_con_referencia @id_cuenta_cajero = @c, @token_cobro = ''{tk}-u7'', @id_paciente = {pac}, @lineas = N''[{"idMedicamento":{m5},"cantidad":1}]'', @total_esperado = 10.00;';
EXEC #esperar N'CA-12: el procedimiento interno vuelve a comprobar que la cuenta sea un cajero activo (51037)', @sql, 51037;
SET @sql = N'EXEC dbo.usp_cobrar_venta_con_referencia @id_cuenta_cajero = NULL, @token_cobro = ''{tk}-u8'', @id_paciente = {pac}, @lineas = N''[{"idMedicamento":{m5},"cantidad":1}]'', @total_esperado = 10.00;';
EXEC #esperar N'CA-12: el procedimiento interno sin cuenta es dato faltante (51009)', @sql, 51009;
EXEC #igual N'CA-12, CA-21 y CA-23: los rechazos de esta seccion no escribieron', 'f5';
-- CA-23: el administrador cambia el precio entre la consulta del cajero y el cobro xd
DECLARE @s3 int = (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @m3);
SET @sql = N'INSERT INTO #s_med9 EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {m5}, @precio_unitario = 11.00;';
EXEC #esperar N'CA-23: el administrador sube el precio de M5 a 11.00', @sql, 0;
EXEC #foto 'f6';
EXEC #venta N'CA-23: el cobro con el total viejo se rechaza (51028)', 51028, N'{tk}-p1', N'[{"idMedicamento":{m5},"cantidad":2}]', N'20.00';
EXEC #igual N'CA-23: el rechazo 51028 no creo venta, folio, linea, verificacion ni movimiento y no movio la existencia', 'f6';
EXEC #venta N'CA-23: con el total nuevo se cobra al precio nuevo', 0, N'{tk}-p2', N'[{"idMedicamento":{m5},"cantidad":2}]', N'22.00';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE total = 22.00) AND EXISTS (SELECT 1 FROM dbo.linea_venta AS lv JOIN dbo.venta AS v ON v.id_venta = lv.id_venta
                                                                              WHERE v.token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-p2' AND lv.precio_unitario = 11.00) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-23: la linea congela el precio nuevo', @ok, N'el precio congelado no coincide';
EXEC #venta N'CA-23: el mismo token con el total viejo, ya cobrada la venta, devuelve el recibo original', 0, N'{tk}-p2', N'[{"idMedicamento":{m5},"cantidad":2}]', N'20.00';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #rec WHERE total = 22.00 AND alreadyCollected = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-23: el reenvio con un total distinto no cobra otra vez', @ok, N'no devolvio el recibo original';
EXEC #venta N'CA-23: con un token nuevo y el total nuevo tambien se cobra', 0, N'{tk}-p3', N'[{"idMedicamento":{m5},"cantidad":1}]', N'11.00';

-- ===== CA-11: un cambio de precio posterior no toca el recibo viejo xd
SET @sql = N'INSERT INTO #s_med9 EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {m5}, @precio_unitario = 15.00;';
EXEC #esperar N'CA-11: el administrador cambia otra vez el precio de M5 a 15.00', @sql, 0;
SET @ok = CASE WHEN (SELECT lineTotal FROM dbo.vw_lineas_recibo_caja WHERE saleId = @sale AND itemId = @m5) = 20.00
                AND (SELECT unitPrice FROM dbo.vw_lineas_recibo_caja WHERE saleId = @sale AND itemId = @m5) = 10.00
                AND (SELECT total FROM dbo.vw_recibos_caja WHERE saleId = @sale) = 27.75 AND dbo.fn_total_venta(@sale) = 27.75 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-11: el recibo viejo conserva el precio, el total de la linea y el total de la venta', @ok, N'el recibo cambio';
SET @sql = N'INSERT INTO #s_med9 EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {m5}, @precio_unitario = 10.00;';
EXEC #esperar N'CA-11: el precio de M5 vuelve a 10.00', @sql, 0;

-- ===== Vistas del cajero xd
EXEC #columnas N'Vista: vw_existencias_caja', N'SELECT * FROM dbo.vw_existencias_caja', N'medicationId,name,presentation,saleUnit,fraction,prescriptionRequired,antibiotic,unitPrice,stock';
EXEC #columnas N'Vista: vw_busqueda_paciente_caja solo da identificador, nombre y correo (CAJ-09)', N'SELECT * FROM dbo.vw_busqueda_paciente_caja', N'patientId,fullName,email';
EXEC #columnas N'Vista: vw_recibos_caja', N'SELECT * FROM dbo.vw_recibos_caja',
    N'saleId,folio,soldAt,cashierId,buyer,buyerKind,prescriptionSource,prescriptionFolio,lineCount,total,status';
EXEC #columnas N'Vista: vw_lineas_recibo_caja', N'SELECT * FROM dbo.vw_lineas_recibo_caja', N'saleId,folio,lineNumber,itemKind,itemId,itemName,presentation,saleUnit,quantity,unitPrice,lineTotal';
EXEC #columnas N'Vista: vw_conciliacion_inventario', N'SELECT * FROM dbo.vw_conciliacion_inventario', N'medicationId,name,stock,movementSum,difference';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_existencias_caja WHERE medicationId = @m3 AND stock = @s3 AND unitPrice = 25.50 AND fraction = 'IV' AND prescriptionRequired = 1 AND antibiotic = 0)
                AND EXISTS (SELECT 1 FROM dbo.vw_existencias_caja WHERE medicationId = @a4 AND antibiotic = 1 AND fraction = 'IV')
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_existencias_caja WHERE medicationId = @mi) THEN 1 ELSE 0 END;
EXEC #verificar N'UI-K06: la lista de existencias trae los activos con fraccion, receta, antibiotico, precio y existencia, y no trae los inactivos', @ok, N'la lista no coincide';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_busqueda_paciente_caja WHERE patientId = @pac AND fullName = N'Prueba ' + @pref + N'P Materno' AND email = 'cj' + CAST(@run AS varchar(4)) + '@prueba.local')
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_busqueda_paciente_caja WHERE patientId = @pac_off) THEN 1 ELSE 0 END;
EXEC #verificar N'CAJ-09: la busqueda trae nombre completo y correo de acceso del paciente activo y no trae al inactivo', @ok, N'la busqueda no coincide';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.vw_recibos_caja AS r JOIN dbo.venta AS v ON v.id_venta = r.saleId) = (SELECT COUNT(*) FROM dbo.venta WHERE estado = 'finalized')
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_recibos_caja WHERE status <> N'Cobrada') THEN 1 ELSE 0 END;
EXEC #verificar N'UI-K03: la lista de recibos trae las ventas finalizadas y todas en estado Cobrada (D-119 punto 2: una venta cobrada es final)', @ok, N'la lista de recibos no coincide';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_lineas_recibo_caja WHERE itemKind = 'service' AND presentation IS NULL) AND EXISTS (SELECT 1 FROM dbo.vw_lineas_recibo_caja WHERE itemKind = 'medication' AND presentation IS NOT NULL)
                AND (SELECT COUNT(*) FROM dbo.vw_lineas_recibo_caja) = (SELECT COUNT(*) FROM dbo.linea_venta AS lv JOIN dbo.venta AS v ON v.id_venta = lv.id_venta WHERE v.estado = 'finalized') THEN 1 ELSE 0 END;
EXEC #verificar N'UI-K04: las lineas de los recibos incluyen las ventas de servicios de la semilla, de solo lectura', @ok, N'las lineas no coinciden';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.vw_recibos_caja AS r JOIN dbo.vw_lineas_recibo_caja AS l ON l.saleId = r.saleId
                                GROUP BY r.saleId, r.total, r.lineCount HAVING SUM(l.lineTotal) <> r.total OR COUNT(*) <> r.lineCount) THEN 1 ELSE 0 END;
EXEC #verificar N'UI-K04: el total de cada recibo es la suma de sus lineas y lineCount es su numero de lineas', @ok, N'hay recibos que no cuadran';

-- ===== CA-14: conciliacion de existencias xd
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.vw_conciliacion_inventario) = (SELECT COUNT(*) FROM dbo.medicamento)
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_conciliacion_inventario WHERE difference <> 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-14: despues de la semilla y de las ventas de la prueba, la existencia es la suma de los movimientos en cada medicamento', @ok, N'hay diferencias';

-- ===== Revision de Codex de la PR 8: tokens que solo difieren en mayusculas son dos cobros; el origen no cambia de mayusculas xd
EXEC #venta N'Token en minusculas (se cobra)', 0, N'{tk}-case', @l_m5, N'10.00';
EXEC #venta N'El mismo token en mayusculas es otro cobro (se cobra)', 0, N'{tk}-CASE', @l_m5, N'10.00';
SET @ok = CASE WHEN (SELECT COUNT(DISTINCT v.id_venta) FROM dbo.venta AS v
                     WHERE v.token_cobro IN ('pc' + CAST(@run AS varchar(4)) + '-case', 'pc' + CAST(@run AS varchar(4)) + '-CASE')) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Dos tokens que solo difieren en mayusculas guardan dos ventas distintas', @ok, N'se trataron como el mismo cobro';
EXEC #foto 'fcx';
EXEC #venta N'Un origen de receta con otras mayusculas se rechaza (51031)', 51031, N'{tk}-a13', @l_m5, N'10.00', @verif = N'@origen_receta = ''EXTERNAL'', @receta_confirmada = 1';
EXEC #igual N'Esos rechazos no escribieron nada', 'fcx';

-- ===== CA-16: ninguna linea de servicio ni de consulta xd
EXEC #foto 'f6b';
EXEC #venta N'CA-16: una linea con idServicio y sin medicamento (51009)', 51009, N'{tk}-r1', N'[{"idServicio":1,"cantidad":1}]', N'100.00';
EXEC #venta N'CA-16: una linea de medicamento con una llave de servicio de mas (51009)', 51009, N'{tk}-r2', N'[{"idMedicamento":{m5},"cantidad":1,"idServicio":1}]', N'10.00';
EXEC #venta N'CA-16: una linea de consulta (51009)', 51009, N'{tk}-r3', N'[{"idMedicamento":{m5},"cantidad":1,"idCita":1}]', N'10.00';
EXEC #venta N'CA-16: una linea con un precio propuesto por el cliente (51009)', 51009, N'{tk}-r4', N'[{"idMedicamento":{m5},"cantidad":1,"precioUnitario":1}]', N'1.00';
EXEC #venta N'CA-16: una linea con la llave de verificacion de la receta (51009)', 51009, N'{tk}-r5', N'[{"idMedicamento":{m5},"cantidad":1,"origenReceta":"external"}]', N'10.00';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.parameters AS p JOIN sys.objects AS o ON o.object_id = p.object_id WHERE o.name IN (N'usp_cobrar_venta', N'usp_cobrar_venta_con_referencia') AND p.name LIKE N'%servicio%') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-16: el cobro no tiene parametro de servicio ni procedimiento de consulta (RN-22, D-04)', @ok, N'hay parametros de servicio';
EXEC #igual N'CA-16: ninguno de esos rechazos escribio', 'f6b';

-- ===== CA-13: permisos de la aplicacion (D-51) xd
SET @sql = N'UPDATE dbo.venta SET monto_total = monto_total WHERE id_venta = ' + CAST(@sale AS nvarchar(20)) + N';';
EXEC #esperar N'CA-13: la aplicacion no actualiza una venta (229)', @sql, 229, NULL, 1;
SET @sql = N'DELETE FROM dbo.venta WHERE id_venta = ' + CAST(@sale AS nvarchar(20)) + N';';
EXEC #esperar N'CA-13: la aplicacion no borra una venta (229)', @sql, 229, NULL, 1;
SET @sql = N'UPDATE dbo.linea_venta SET cantidad = cantidad WHERE id_venta = ' + CAST(@sale AS nvarchar(20)) + N';';
EXEC #esperar N'CA-13: la aplicacion no actualiza una linea de venta (229)', @sql, 229, NULL, 1;
SET @sql = N'DELETE FROM dbo.linea_venta WHERE id_venta = ' + CAST(@sale AS nvarchar(20)) + N';';
EXEC #esperar N'CA-13: la aplicacion no borra una linea de venta (229)', @sql, 229, NULL, 1;
SET @sql = N'UPDATE dbo.verificacion_receta_venta SET registro_antibiotico_anotado = registro_antibiotico_anotado;';
EXEC #esperar N'CA-13: la aplicacion no actualiza una verificacion (229)', @sql, 229, NULL, 1;
SET @sql = N'DELETE FROM dbo.verificacion_receta_venta;';
EXEC #esperar N'CA-13: la aplicacion no borra una verificacion (229)', @sql, 229, NULL, 1;
SET @sql = N'UPDATE dbo.movimiento_inventario SET cantidad = cantidad;';
EXEC #esperar N'CA-13: la aplicacion no actualiza un movimiento (229)', @sql, 229, NULL, 1;
SET @sql = N'DELETE FROM dbo.movimiento_inventario;';
EXEC #esperar N'CA-13: la aplicacion no borra un movimiento (229)', @sql, 229, NULL, 1;
SET @sql = N'INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, motivo, tipo_creador, id_cuenta_creacion) VALUES (1, ''adjustment'', 1, N''x'', ''account'', 1);';
EXEC #esperar N'CA-13: la aplicacion no inserta movimientos directo (229)', @sql, 229, NULL, 1;
SET @sql = N'SELECT COUNT(*) FROM dbo.venta;';
EXEC #esperar N'CA-13: la aplicacion no lee la tabla venta (229)', @sql, 229, NULL, 1;
SET @sql = N'SELECT COUNT(*) FROM dbo.verificacion_receta_venta;';
EXEC #esperar N'CA-13: la aplicacion no lee la tabla de verificaciones (229)', @sql, 229, NULL, 1;
SET @sql = N'SELECT COUNT(*) FROM dbo.vw_conciliacion_inventario;';
EXEC #esperar N'CA-13: la aplicacion no lee la vista de conciliacion (229)', @sql, 229, NULL, 1;
SET @sql = N'EXEC dbo.usp_cobrar_venta_con_referencia @id_cuenta_cajero = 1, @token_cobro = ''x'', @id_paciente = 1, @lineas = N''[]'', @total_esperado = 1;';
EXEC #esperar N'CA-13: la aplicacion no ejecuta el procedimiento interno de cobro (229)', @sql, 229, NULL, 1;
SET @sql = N'DECLARE @c int; EXEC dbo.usp_resolver_cajero @identificador = ''CAJ-00001'', @cuenta = @c OUTPUT;';
EXEC #esperar N'CA-13: la aplicacion no ejecuta el ayudante que resuelve al cajero (229)', @sql, 229, NULL, 1;
SET @sql = N'SELECT dbo.fn_cuenta_cajero(''CAJ-00001'');';
EXEC #esperar N'CA-13: la aplicacion no usa la funcion interna del cajero (229)', @sql, 229, NULL, 1;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = 1, @tipo_movimiento = ''adjustment'', @cantidad = 1, @motivo = N''x'', @id_cuenta_actor = 1;';
EXEC #esperar N'CA-13: la aplicacion no mueve inventario por el procedimiento interno (229)', @sql, 229, NULL, 1;
SET @sql = N'DECLARE @x int; SELECT TOP (1) @x = medicationId FROM dbo.vw_existencias_caja; SELECT TOP (1) @x = patientId FROM dbo.vw_busqueda_paciente_caja; SELECT TOP (1) @x = saleId FROM dbo.vw_recibos_caja; SELECT TOP (1) @x = saleId FROM dbo.vw_lineas_recibo_caja;';
EXEC #esperar N'CA-13: la aplicacion lee las cuatro vistas del cajero', @sql, 0, NULL, 1;
SET @sql = N'EXEC dbo.usp_buscar_receta_caja @identificador_cajero = ''{caj}'', @folio = ''{folio_h}'';';
EXEC #esperar N'CA-13: la aplicacion ejecuta la busqueda de receta', @sql, 0, NULL, 1;
EXEC #venta N'CA-13: la aplicacion ejecuta el cobro de la venta', 0, N'{tk}-app1', @l_m5, N'10.00', @como_app = 1;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.venta WHERE token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-app1' AND estado = 'finalized') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-13: el cobro hecho por la aplicacion dejo la venta finalizada', @ok, N'no hay venta';
EXEC #venta N'CA-13: la aplicacion repite el cobro y recibe un rechazo del procedimiento (51034)', 51034, N'{tk}-app1', N'[{"idMedicamento":{m6},"cantidad":1}]', N'7.75', @como_app = 1;

-- ===== CA-19: solo insercion para cualquier identidad, incluido el dueno (se prueba como dbo) xd
DECLARE @id_caj int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001');
DECLARE @folio_o varchar(20) = 'VTA-9999-00' + CAST(@run AS varchar(4)), @venta_o int;
SET @sql = N'UPDATE dbo.venta SET monto_total = monto_total WHERE id_venta = ' + CAST(@sale AS nvarchar(20)) + N';';
EXEC #esperar N'CA-19: ni el dueno actualiza una venta finalizada (51039)', @sql, 51039;
-- Una venta finalizada sin lineas (solo para esta prueba) deja probar el borrado sin que la llave foranea responda antes xd
INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado, monto_total, fecha_finalizacion)
VALUES (@folio_o, @id_caj, N'Venta de prueba sin lineas', 'finalized', 0, SYSUTCDATETIME());
SET @venta_o = SCOPE_IDENTITY();
INSERT INTO #ctx (k, v) VALUES ('venta_o', CAST(@venta_o AS nvarchar(20)));
EXEC #foto 'f7';
SET @sql = N'DELETE FROM dbo.venta WHERE id_venta = {venta_o};';
EXEC #esperar N'CA-19: ni el dueno borra una venta finalizada (51039)', @sql, 51039;
SET @sql = N'UPDATE dbo.linea_venta SET cantidad = cantidad WHERE id_venta = ' + CAST(@sale AS nvarchar(20)) + N';';
EXEC #esperar N'CA-19: nadie actualiza una linea de venta (51039)', @sql, 51039;
SET @sql = N'DELETE FROM dbo.linea_venta WHERE id_venta = ' + CAST(@sale AS nvarchar(20)) + N';';
EXEC #esperar N'CA-19: nadie borra una linea de venta (51039)', @sql, 51039;
SET @sql = N'UPDATE dbo.linea_venta SET precio_unitario = precio_unitario + 1;';
EXEC #esperar N'CA-19: nadie reescribe los precios congelados (51039)', @sql, 51039;
SET @sql = N'UPDATE dbo.verificacion_receta_venta SET registro_antibiotico_anotado = registro_antibiotico_anotado;';
EXEC #esperar N'CA-19: nadie actualiza una verificacion (51039)', @sql, 51039;
SET @sql = N'DELETE FROM dbo.verificacion_receta_venta;';
EXEC #esperar N'CA-19: nadie borra una verificacion (51039)', @sql, 51039;
SET @sql = N'UPDATE dbo.movimiento_inventario SET cantidad = cantidad;';
EXEC #esperar N'CA-19: nadie actualiza un movimiento de inventario (51039)', @sql, 51039;
SET @sql = N'DELETE FROM dbo.movimiento_inventario;';
EXEC #esperar N'CA-19: nadie borra un movimiento de inventario (51039)', @sql, 51039;
SET @sql = N'UPDATE dbo.movimiento_inventario SET motivo = N''x'' WHERE id_movimiento_inventario = (SELECT MIN(id_movimiento_inventario) FROM dbo.movimiento_inventario);';
EXEC #esperar N'CA-19: ni un movimiento de la semilla se actualiza (51039)', @sql, 51039;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.venta WHERE estado = 'draft') >= 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-19: la semilla trae borradores de venta', @ok, N'no hay borradores';
SET @sql = N'UPDATE dbo.venta SET fecha_creacion = fecha_creacion WHERE estado = ''draft'';';
EXEC #esperar N'CA-19: un borrador de venta todavia se puede actualizar', @sql, 0;
EXEC #igual N'CA-19: los rechazos no cambiaron nada (salvo la venta de prueba sin lineas)', 'f7';

-- ===== CA-20: formato del folio xd
SET @sql = N'INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado) VALUES (''VTA-26-000001'', ' + CAST(@id_caj AS nvarchar(20)) + N', N''x'', ''draft'');';
EXEC #esperar N'CA-20: un folio con el ano de dos digitos se rechaza (547)', @sql, 547, N'ck_venta_folio_formato';
SET @sql = N'INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado) VALUES (''vta-9999-000001'', ' + CAST(@id_caj AS nvarchar(20)) + N', N''x'', ''draft'');';
EXEC #esperar N'CA-20: un folio en minusculas se rechaza (547)', @sql, 547, N'ck_venta_folio_formato';
SET @sql = N'INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado) VALUES (''VTA-2026-00001A'', ' + CAST(@id_caj AS nvarchar(20)) + N', N''x'', ''draft'');';
EXEC #esperar N'CA-20: un folio con una letra entre los digitos se rechaza (547)', @sql, 547, N'ck_venta_folio_formato';
SET @sql = N'INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado) VALUES (''VTA-2026-0000011'', ' + CAST(@id_caj AS nvarchar(20)) + N', N''x'', ''draft'');';
EXEC #esperar N'CA-20: un folio con un digito de mas se rechaza (547)', @sql, 547, N'ck_venta_folio_formato';
SET @sql = N'INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado) VALUES (''RCT-2026-000001'', ' + CAST(@id_caj AS nvarchar(20)) + N', N''x'', ''draft'');';
EXEC #esperar N'CA-20: un folio con otro prefijo se rechaza (547)', @sql, 547, N'ck_venta_folio_formato';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.venta WHERE folio_recibo IS NOT NULL AND folio_recibo COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]')
                AND EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_venta_folio_formato' AND parent_object_id = OBJECT_ID(N'dbo.venta') AND is_not_trusted = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-20: todos los folios guardados cumplen el formato y la restriccion es de confianza', @ok, N'hay folios fuera de formato';

-- ===== Restricciones de verificacion_receta_venta y del token (insertando como dbo; cada caso falla en una base sin la restriccion) xd
DECLARE @s1id int = (SELECT id_venta FROM dbo.venta WHERE token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-s1'),
        @h3id int = (SELECT id_venta FROM dbo.venta WHERE token_cobro = 'pc' + CAST(@run AS varchar(4)) + '-h3');
INSERT INTO #ctx (k, v) VALUES ('s1id', CAST(@s1id AS nvarchar(20))), ('h3id', CAST(@h3id AS nvarchar(20))), ('rid', CAST(@id_rec_h AS nvarchar(20))), ('cajid', CAST(@id_caj AS nvarchar(20)));
SET @sql = N'INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_receta, id_cuenta_verifica) VALUES ({s1id}, ''paper'', NULL, {cajid});';
EXEC #esperar N'CK: un origen que no es hospital ni external se rechaza (547)', @sql, 547, N'ck_verificacion_receta_venta_origen_valido';
SET @sql = N'INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_receta, id_cuenta_verifica) VALUES ({s1id}, ''hospital'', NULL, {cajid});';
EXEC #esperar N'CK: origen hospital sin receta se rechaza (547)', @sql, 547, N'ck_verificacion_receta_venta_receta_si_hospital';
SET @sql = N'INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_receta, id_cuenta_verifica) VALUES ({s1id}, ''external'', {rid}, {cajid});';
EXEC #esperar N'CK: origen external con receta se rechaza (547)', @sql, 547, N'ck_verificacion_receta_venta_receta_si_hospital';
SET @sql = N'INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_cuenta_verifica, registro_antibiotico_anotado) VALUES ({s1id}, ''external'', {cajid}, 0);';
EXEC #esperar N'CK: la anotacion del registro de antibiotico en cero se rechaza (547)', @sql, 547, N'ck_verificacion_receta_venta_registro_marcado';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID(N'dbo.verificacion_receta_venta')
                                AND name IN (N'ck_verificacion_receta_venta_vigencia_marcada', N'ck_verificacion_receta_venta_accion_valida', N'ck_verificacion_receta_venta_antibiotico_completo')) THEN 1 ELSE 0 END;
EXEC #verificar N'CK: los tres CHECK de la vigencia, el destino y el conjunto de antibiotico ya no existen (D-119 punto 3)', @ok, N'quedan CHECK retirados';
SET @sql = N'INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_cuenta_verifica) VALUES ({h3id}, ''external'', {cajid});';
EXEC #esperar N'PK: una segunda verificacion para la misma venta se rechaza (2627)', @sql, 2627, N'pk_verificacion_receta_venta';
SET @sql = N'INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_cuenta_verifica) VALUES (2000000000, ''external'', {cajid});';
EXEC #esperar N'FK: una verificacion de una venta que no existe se rechaza (547)', @sql, 547, N'fk_verificacion_receta_venta_id_venta';
SET @sql = N'INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_cuenta_verifica) VALUES ({s1id}, ''external'', 2000000000);';
EXEC #esperar N'FK: una verificacion de una cuenta que no existe se rechaza (547)', @sql, 547, N'fk_verificacion_receta_venta_id_cuenta_verifica';
SET @sql = N'INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado, token_cobro) VALUES (NULL, {cajid}, N''x'', ''draft'', ''{tk}-s1'');';
EXEC #esperar N'UQ: un token de cobro repetido se rechaza con el indice unico (2601)', @sql, 2601, N'uq_venta_token_cobro';
SET @sql = N'INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado, token_cobro) VALUES (NULL, {cajid}, N''x'', ''draft'', NULL), (NULL, {cajid}, N''y'', ''draft'', NULL);';
EXEC #esperar N'UQ: varias ventas sin token siguen permitidas (el indice es filtrado)', @sql, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.verificacion_receta_venta WHERE id_venta = @s1id) THEN 1 ELSE 0 END;
EXEC #verificar N'CK y FK: ninguno de los rechazos dejo una fila de verificacion nueva', @ok, N'quedo una fila';

-- ===== CA-17: migracion de las ventas de la semilla (ventas sin token de cobro) xd
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.verificacion_receta_venta AS x JOIN dbo.venta AS v ON v.id_venta = x.id_venta WHERE v.token_cobro IS NULL) = 5 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-17: las ventas de la semilla con lineas verificadas tienen exactamente una fila de verificacion cada una (cinco)', @ok, N'no son cinco';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.verificacion_receta_venta AS x JOIN dbo.venta AS v ON v.id_venta = x.id_venta
                                WHERE v.token_cobro IS NULL AND (x.origen_receta <> 'external' OR x.id_receta IS NOT NULL OR x.id_cuenta_verifica <> v.id_cuenta_cajero))
                AND (SELECT COUNT(*) FROM dbo.verificacion_receta_venta AS x JOIN dbo.venta AS v ON v.id_venta = x.id_venta WHERE v.token_cobro IS NULL AND x.registro_antibiotico_anotado IS NOT NULL) = 1
                AND EXISTS (SELECT 1 FROM dbo.verificacion_receta_venta AS x JOIN dbo.venta AS v ON v.id_venta = x.id_venta
                            JOIN dbo.linea_venta AS lv ON lv.id_venta = v.id_venta JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
                            WHERE v.token_cobro IS NULL AND m.nombre = N'Amoxicilina' AND x.registro_antibiotico_anotado = 1)
                THEN 1 ELSE 0 END;
EXEC #verificar N'CA-17: todas son externas sin receta y solo la de Amoxicilina lleva la anotacion del registro (D-119 punto 3 retiro el destino y la vigencia)', @ok, N'las filas migradas no coinciden';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.verificacion_receta_venta AS x JOIN dbo.venta AS v ON v.id_venta = x.id_venta
                            JOIN dbo.linea_venta AS lv ON lv.id_venta = v.id_venta JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
                            WHERE v.token_cobro IS NULL AND m.nombre = N'Metformina' AND x.fecha_verificacion = DATEADD(minute, -2, v.fecha_finalizacion)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-17: el instante de verificacion es el de las lineas verificadas', @ok, N'el instante no coincide';
SET @ok = CASE WHEN COL_LENGTH('dbo.linea_venta', 'origen_receta') IS NULL AND COL_LENGTH('dbo.linea_venta', 'id_receta') IS NULL AND COL_LENGTH('dbo.linea_venta', 'nombre_prescriptor') IS NULL
                AND COL_LENGTH('dbo.linea_venta', 'cedula_prescriptor') IS NULL AND COL_LENGTH('dbo.linea_venta', 'fecha_prescripcion') IS NULL AND COL_LENGTH('dbo.linea_venta', 'accion_documento') IS NULL
                AND COL_LENGTH('dbo.linea_venta', 'id_cuenta_verifica_receta') IS NULL AND COL_LENGTH('dbo.linea_venta', 'fecha_verificacion_receta') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'CA-17: linea_venta ya no tiene las ocho columnas de verificacion', @ok, N'quedan columnas viejas';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID(N'dbo.linea_venta') AND (name LIKE N'ck[_]linea[_]venta[_]%receta%' OR name LIKE N'ck[_]linea[_]venta[_]%prescriptor%' OR name = N'ck_linea_venta_accion_valida' OR name LIKE N'ck[_]linea[_]venta[_]%verifica%'))
                AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'dbo.linea_venta') AND name IN (N'fk_linea_venta_id_receta', N'fk_linea_venta_id_cuenta_verifica_receta'))
                AND (SELECT COUNT(*) FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID(N'dbo.linea_venta')) = 5 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-17: se fueron las diez restricciones CHECK y las dos llaves foraneas de esas columnas; quedan las cinco de la linea', @ok, N'quedan restricciones viejas';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.triggers WHERE name IN (N'trg_movimiento_inventario_solo_insercion', N'trg_linea_venta_solo_insercion', N'trg_verificacion_receta_venta_solo_insercion', N'trg_venta_finalizada_inmutable') AND is_disabled = 0) = 4 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-19: los cuatro disparadores de solo insercion existen y estan activos', @ok, N'faltan disparadores';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_venta_token_cobro' AND object_id = OBJECT_ID(N'dbo.venta') AND is_unique = 1 AND has_filter = 1)
                AND COL_LENGTH('dbo.venta', 'token_cobro') = 40 THEN 1 ELSE 0 END;
EXEC #verificar N'El token de cobro es varchar(40) con un indice unico filtrado', @ok, N'falta el token o su indice';
-- Solo cuentan las ventas con lineas (bloque 6, xd): la migracion 012 solo toca ventas con lineas, asi que una venta de prueba sin lineas no es un total que cambio la migracion.
-- No se acota por el ano del folio: otras pruebas crean VTA-2027, VTA-2095 o VTA-2096. Antes se excluian a mano VTA-9999 y VTA-2096 xd
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.venta WHERE token_cobro IS NULL AND estado = 'finalized'
                                AND EXISTS (SELECT 1 FROM dbo.linea_venta AS l WHERE l.id_venta = venta.id_venta)
                                AND monto_total <> dbo.fn_total_venta(id_venta)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-17: la migracion no cambio los totales de la semilla', @ok, N'hay totales que no cuadran';

-- ===== El rol de la sesion de la aplicacion no cambia: el tiempo de espera de bloqueos sigue como estaba (la aplicacion reusa conexiones) xd
DECLARE @lt_antes int = @@LOCK_TIMEOUT, @lt_exito int, @lt_error int, @tk_lt varchar(40) = 'pc' + CAST(@run AS varchar(4)) + '-lt', @json nvarchar(200) = N'[{"idMedicamento":' + CAST(@m5 AS nvarchar(10)) + N',"cantidad":1}]';
DELETE FROM #rec;
INSERT INTO #rec EXEC dbo.usp_cobrar_venta @identificador_cajero = 'CAJ-00001', @token_cobro = @tk_lt, @id_paciente = @pac, @lineas = @json, @total_esperado = 10.00;
SET @lt_exito = @@LOCK_TIMEOUT;
BEGIN TRY
    EXEC dbo.usp_cobrar_venta @identificador_cajero = 'CAJ-00001', @token_cobro = @tk_lt, @id_paciente = @pac, @lineas = @json, @total_esperado = 10.00, @origen_receta = 'external';
END TRY
BEGIN CATCH
END CATCH;
SET @lt_error = @@LOCK_TIMEOUT;
SET @ok = CASE WHEN @lt_antes = @lt_exito AND @lt_antes = @lt_error THEN 1 ELSE 0 END;
DECLARE @det_lt nvarchar(100) = CONCAT(@lt_antes, N' ', @lt_exito, N' ', @lt_error);
EXEC #verificar N'El cobro no cambia @@LOCK_TIMEOUT de la sesion que llama, ni con exito ni con rechazo', @ok, @det_lt;

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
