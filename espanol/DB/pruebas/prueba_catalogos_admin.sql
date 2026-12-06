/*
  prueba_catalogos_admin.sql xd
  Prueba autocontenida de los catalogos del administrador (011_catalogos_admin.sql, SPEC-017): especialidades, servicios y servicio
  personalizado, medicamentos (alta, edicion, estado), entradas y ajustes de existencia, consultorios, permisos de la aplicacion
  y lecturas de cada catalogo xd
  Crea sus propias filas con el prefijo 'PruebaCat' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_catalogos_admin.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema
  (con -d, que es obligatorio, se elige la base). Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta.
  No desactiva disparadores ni restricciones ni borra filas de bitacora.
  Para contar especialidades activas, al empezar desactiva las 'PruebaCat' que dejaron corridas anteriores (con una referencia lejana);
  una verificacion de doctores apaga y restaura la marca activo de los doctores de una especialidad de la semilla xd
  La carrera de dos sesiones sobre la existencia esta en prueba_concurrencia_catalogos.sh (CA-11) xd
  Casos de SPEC-017: CA-01 a CA-11, CA-14 a CA-16 (CA-12 espera la aceptacion de ADM-28, que no se construye); CA-13 queda fuera porque "Quitar bloque" espera a P-02 (ADM-11) xd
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
CREATE TABLE #ctx (k varchar(30) NOT NULL PRIMARY KEY, v nvarchar(200) NULL);
CREATE TABLE #s_esp5 (id smallint, nombre nvarchar(80), codigo varchar(10), precio decimal(12,2), activo bit);
CREATE TABLE #s_esp3 (id smallint, nombre nvarchar(80), activo bit);
CREATE TABLE #s_svc5 (id smallint, nombre nvarchar(80), precio decimal(12,2), ambito varchar(10), ids_especialidad nvarchar(200));
CREATE TABLE #s_svc7 (id smallint, nombre nvarchar(80), precio decimal(12,2), ambito varchar(10), ids_especialidad nvarchar(200), en_linea bit, activo bit);
CREATE TABLE #s_med6 (id int, nombre nvarchar(120), fraccion varchar(3), receta bit, antibiotico bit, existencia int);
CREATE TABLE #doc_off (id_doctor int NOT NULL);
CREATE TABLE #s_stock (id int, existencia int);
CREATE TABLE #s_med9 (id int, nombre nvarchar(120), precio decimal(12,2), unidad nvarchar(30), fraccion varchar(3), receta bit, antibiotico bit, existencia int, activo bit);
CREATE TABLE #s_med3 (id int, nombre nvarchar(120), activo bit);
CREATE TABLE #s_room5 (id smallint, codigo varchar(10), nombre nvarchar(60), piso smallint, activo bit);
CREATE TABLE #s_room3 (id smallint, codigo varchar(10), activo bit);
CREATE TABLE #svc_off (id_servicio smallint NOT NULL);
CREATE TABLE #s_book (folio varchar(20), estado nvarchar(100), referencia varchar(30), limite datetime2(3), precio decimal(12,2));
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

-- Sustituye {clave} por su valor de #ctx (sin comillas: la sentencia las pone), ejecuta, compara el numero de error esperado (0 = exito)
-- y, si se pide, que el mensaje contenga un texto. @como_app = 1 ejecuta como el usuario de la aplicacion xd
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

-- Fotografia de los catalogos: una fila de texto por cada fila protegida, con TODOS sus campos. Las cadenas van en hexadecimal binario (la
-- comparacion distingue mayusculas, acentos y espacios), los decimales con sus centavos exactos, las fechas completas y el nulo como '~' xd
CREATE TABLE #snap (nombre varchar(30) NOT NULL, tabla varchar(30) NOT NULL, fila nvarchar(max) NOT NULL);
GO

-- Toma una fotografia de los catalogos para comprobar que un rechazo no escribio nada xd
CREATE PROCEDURE #foto @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM #snap WHERE nombre = @nombre;
    INSERT INTO #snap (nombre, tabla, fila)
    SELECT @nombre, 'especialidad', CONCAT_WS('|', id_especialidad, CONVERT(varchar(max), CONVERT(varbinary(max), nombre), 2), CONVERT(varchar(max), CONVERT(varbinary(max), codigo_institucional), 2),
           CONVERT(varchar(40), precio_consulta), CONVERT(varchar(1), activo))
    FROM dbo.especialidad
    UNION ALL
    SELECT @nombre, 'servicio', CONCAT_WS('|', id_servicio, CONVERT(varchar(max), CONVERT(varbinary(max), nombre), 2), CONVERT(varchar(40), precio), CONVERT(varchar(max), CONVERT(varbinary(max), ambito), 2),
           ISNULL(CONVERT(varchar(max), CONVERT(varbinary(max), descripcion), 2), '~'), CONVERT(varchar(1), reservable_en_linea), CONVERT(varchar(1), requiere_receta),
           CONVERT(varchar(1), es_personalizado), CONVERT(varchar(1), activo))
    FROM dbo.servicio
    UNION ALL
    SELECT @nombre, 'especialidad_servicio', CONCAT_WS('|', id_especialidad_servicio, id_especialidad, id_servicio, CONVERT(varchar(1), activo),
           CONVERT(varchar(30), fecha_creacion, 121), ISNULL(CONVERT(varchar(30), fecha_retiro, 121), '~'))
    FROM dbo.especialidad_servicio
    UNION ALL
    SELECT @nombre, 'medicamento', CONCAT_WS('|', id_medicamento, CONVERT(varchar(max), CONVERT(varbinary(max), nombre), 2), CONVERT(varchar(max), CONVERT(varbinary(max), presentacion), 2),
           CONVERT(varchar(max), CONVERT(varbinary(max), unidad_venta), 2), CONVERT(varchar(40), precio_unitario), existencia, CONVERT(varchar(max), CONVERT(varbinary(max), clase_dispensacion), 2),
           CONVERT(varchar(1), requiere_receta), CONVERT(varchar(1), es_antibiotico), CONVERT(varchar(1), activo))
    FROM dbo.medicamento
    UNION ALL
    SELECT @nombre, 'movimiento_inventario', CONCAT_WS('|', id_movimiento_inventario, id_medicamento, CONVERT(varchar(max), CONVERT(varbinary(max), tipo_movimiento), 2), cantidad,
           ISNULL(CONVERT(varchar(20), id_linea_venta), '~'), ISNULL(CONVERT(varchar(max), CONVERT(varbinary(max), motivo), 2), '~'), CONVERT(varchar(max), CONVERT(varbinary(max), tipo_creador), 2),
           ISNULL(CONVERT(varchar(20), id_cuenta_creacion), '~'), CONVERT(varchar(30), fecha_creacion, 121))
    FROM dbo.movimiento_inventario
    UNION ALL
    SELECT @nombre, 'consultorio', CONCAT_WS('|', id_consultorio, CONVERT(varchar(max), CONVERT(varbinary(max), codigo), 2), CONVERT(varchar(max), CONVERT(varbinary(max), nombre), 2),
           ISNULL(CONVERT(varchar(10), piso), '~'), CONVERT(varchar(1), activo))
    FROM dbo.consultorio;
END;
GO

-- Cuenta las filas protegidas que difieren entre la fotografia guardada y el estado actual, en los dos sentidos (faltan, sobran o cambiaron).
-- Su fotografia '#actual' es temporal y por eso la autoprueba puede correrla dentro de una transaccion que luego deshace xd
CREATE PROCEDURE #comparar @nombre varchar(30), @distintas int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    EXEC #foto '#actual';
    SELECT @distintas = (SELECT COUNT(*) FROM (SELECT tabla, fila FROM #snap WHERE nombre = @nombre EXCEPT SELECT tabla, fila FROM #snap WHERE nombre = '#actual') AS faltan)
                      + (SELECT COUNT(*) FROM (SELECT tabla, fila FROM #snap WHERE nombre = '#actual' EXCEPT SELECT tabla, fila FROM #snap WHERE nombre = @nombre) AS sobran);
    IF NOT EXISTS (SELECT 1 FROM #snap WHERE nombre = @nombre) SET @distintas = -1;
END;
GO

-- Compara la fotografia guardada con el estado actual xd
CREATE PROCEDURE #igual @caso nvarchar(200), @nombre varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int;
    EXEC #comparar @nombre, @n OUTPUT;
    DECLARE @ok bit = CASE WHEN @n = 0 THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'el rechazo escribio algo en los catalogos (filas distintas: ', @n, N')');
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- ===== Preparacion xd
DECLARE @sql nvarchar(max), @ok bit;
DECLARE @adm varchar(20) = 'ADM-00001', @rec varchar(20) = 'REC-00001';
DECLARE @doc varchar(20) = (SELECT TOP (1) identificador_institucional FROM dbo.cuenta_usuario WHERE identificador_institucional LIKE 'DOC-%' ORDER BY identificador_institucional);
DECLARE @run int = ABS(CHECKSUM(NEWID())) % 9000 + 1000;
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE nombre LIKE N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'%')
    SET @run = ABS(CHECKSUM(NEWID())) % 9000 + 1000;
DECLARE @c1 char(3) = 'YAA', @c2 char(3) = 'XAA', @c3 char(3) = 'WAA', @c4 char(3) = 'VAA', @c5 char(3) = 'UAA';
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @c1)
    SET @c1 = 'Y' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @c2)
    SET @c2 = 'X' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @c3)
    SET @c3 = 'W' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @c4)
    SET @c4 = 'V' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @c5)
    SET @c5 = 'U' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
DECLARE @usuario sysname = (SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
                            JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id AND r.name = N'rol_portal_paciente'
                            JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id ORDER BY dp.name);
INSERT INTO #ctx (k, v) VALUES ('adm', @adm), ('rec', @rec), ('doc', @doc), ('run', CAST(@run AS nvarchar(10))), ('pref', N'PruebaCat' + CAST(@run AS nvarchar(4))),
    ('c1', @c1), ('c2', @c2), ('c3', @c3), ('c4', @c4), ('c5', @c5), ('usuario_app', @usuario),
    ('adm_id', CAST((SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @adm) AS nvarchar(20)));
SET @ok = CASE WHEN (SELECT v FROM #ctx WHERE k = 'adm_id') IS NOT NULL AND @doc IS NOT NULL AND @usuario IS NOT NULL
              AND EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.identificador_institucional = @rec AND r.codigo = 'receptionist') THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: existen el administrador, la recepcionista, un doctor y un usuario de la aplicacion', @ok, N'faltan cuentas de la semilla o el usuario de la aplicacion';

-- Limpieza de corridas anteriores: sin las especialidades PruebaCat activas, la cuenta de activas vuelve a la de la semilla. Antes se
-- desactivan sus servicios, tecnicos y doctores, que impiden desactivar una especialidad xd
DECLARE @lim smallint, @lim_s smallint;
WHILE 1 = 1
BEGIN
    SET @lim_s = NULL;
    SELECT TOP (1) @lim_s = s.id_servicio FROM dbo.servicio AS s WHERE s.activo = 1 AND s.nombre LIKE N'PruebaCat%';
    IF @lim_s IS NULL BREAK;
    EXEC dbo.usp_editar_servicio @identificador_administrador = @adm, @id_servicio = @lim_s, @activo = 0;
END;
UPDATE dbo.doctor SET activo = 0 WHERE id_doctor IN (SELECT id_empleado FROM dbo.empleado WHERE apellido_paterno LIKE N'PruebaCat%');
UPDATE dbo.empleado SET activo = 0 WHERE apellido_paterno LIKE N'PruebaCat%' AND activo = 1;
WHILE 1 = 1
BEGIN
    SET @lim = NULL;
    SELECT TOP (1) @lim = id_especialidad FROM dbo.especialidad WHERE activo = 1 AND nombre LIKE N'PruebaCat%';
    IF @lim IS NULL BREAK;
    EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = @adm, @id_especialidad = @lim, @activo = 0, @fecha_referencia = '2100-01-01';
END;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad WHERE activo = 1) = 10 THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: hay diez especialidades activas (la semilla) antes de los casos de RN-18', @ok, N'la base de prueba no parte de diez especialidades activas';

-- Autoprueba de la fotografia: cada mutacion deliberada, dentro de una transaccion que se deshace, debe hacer que la comparacion encuentre
-- diferencias, y sin mutacion no debe encontrar ninguna. Asi se demuestra que #igual puede fallar xd
EXEC #foto 'auto';
DECLARE @d int, @mut nvarchar(max), @caso_m nvarchar(200), @c bit, @nom_m nvarchar(200);
EXEC #comparar 'auto', @d OUTPUT;
SET @c = CASE WHEN @d = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: sin mutacion la comparacion no encuentra diferencias', @c, N'la fotografia no es estable';
DECLARE @muts TABLE (n int IDENTITY(1,1), caso nvarchar(200), sentencia nvarchar(max));
INSERT INTO @muts (caso, sentencia) VALUES
    (N'activo de una liga especialidad_servicio', N'UPDATE TOP (1) dbo.especialidad_servicio SET activo = 1 - activo;'),
    (N'fecha_retiro de una liga especialidad_servicio', N'UPDATE TOP (1) dbo.especialidad_servicio SET fecha_retiro = SYSUTCDATETIME() WHERE fecha_retiro IS NULL;'),
    (N'requiere_receta de un servicio', N'UPDATE TOP (1) dbo.servicio SET requiere_receta = 1 - requiere_receta;'),
    (N'ambito de un servicio', N'UPDATE TOP (1) dbo.servicio SET ambito = CASE ambito WHEN ''general'' THEN ''specialty'' ELSE ''general'' END;'),
    (N'campos del servicio personalizado', N'UPDATE dbo.servicio SET descripcion = ISNULL(descripcion, N'''') + N''x'' WHERE es_personalizado = 1;'),
    (N'un centavo del precio de un servicio', N'UPDATE TOP (1) dbo.servicio SET precio = precio + 0.01;'),
    (N'un centavo del precio de una consulta', N'UPDATE TOP (1) dbo.especialidad SET precio_consulta = precio_consulta + 0.01;'),
    (N'un centavo del precio de un medicamento', N'UPDATE TOP (1) dbo.medicamento SET precio_unitario = precio_unitario + 0.01;'),
    (N'las mayusculas del nombre de una especialidad', N'UPDATE TOP (1) dbo.especialidad SET nombre = UPPER(nombre);'),
    (N'una fila nueva (sobra)', N'INSERT INTO dbo.consultorio (codigo, nombre) VALUES (''ZZ-AUTO'', N''Autoprueba'');'),
    (N'una fila borrada (falta)', N'DELETE TOP (1) FROM dbo.especialidad_servicio;');
DECLARE @i int = 1, @max int = (SELECT COUNT(*) FROM @muts);
WHILE @i <= @max
BEGIN
    SELECT @caso_m = caso, @mut = sentencia FROM @muts WHERE n = @i;
    SET @d = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @mut;
        EXEC #comparar 'auto', @d OUTPUT;
        ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @d = -2;
    END CATCH;
    SET @c = CASE WHEN @d > 0 THEN 1 ELSE 0 END;
    SET @nom_m = CONCAT(N'Autoprueba: la comparacion detecta un cambio en ', @caso_m);
    EXEC #verificar @nom_m, @c, N'la mutacion no se detecto o no se pudo aplicar';
    SET @i += 1;
END;
EXEC #comparar 'auto', @d OUTPUT;
SET @c = CASE WHEN @d = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba: tras deshacer las mutaciones la fotografia vuelve a ser igual', @c, N'una mutacion no se deshizo';

DECLARE @e1 smallint, @e2 smallint, @esp_doc smallint;
EXEC #foto 'f0';

-- ===== CA-06: solo un administrador activo; se rechaza antes de leer o escribir xd
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{rec}'', @nombre = N''{pref}NoAdm'', @codigo = ''ZZZ'', @precio = 100;';
EXEC #esperar N'CA-06: recepcion no crea una especialidad (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{doc}'', @nombre = N''{pref}NoAdm'', @codigo = ''ZZZ'', @precio = 100;';
EXEC #esperar N'CA-06: un doctor no crea una especialidad (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{rec}'', @id_especialidad = 1, @precio = 1;';
EXEC #esperar N'CA-06: recepcion no edita una especialidad (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{rec}'', @id_especialidad = 1, @activo = 0;';
EXEC #esperar N'CA-06: recepcion no cambia el estado de una especialidad (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{rec}'', @nombre = N''{pref}NoAdm'', @precio = 10, @ambito = ''general'';';
EXEC #esperar N'CA-06: recepcion no crea un servicio (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{rec}'', @id_servicio = 1, @precio = 1;';
EXEC #esperar N'CA-06: recepcion no edita un servicio (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{rec}'', @nombre = N''{pref}NoAdm'', @presentacion = N''x'', @unidad_venta = N''caja'', @precio_unitario = 10, @clase_dispensacion = ''VI'';';
EXEC #esperar N'CA-06: recepcion no crea un medicamento (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''ADM-99999'', @nombre = N''{pref}NoAdm'', @codigo = ''ZZZ'', @precio = 100;';
EXEC #esperar N'CA-06: un identificador desconocido no crea nada (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = NULL, @nombre = N''{pref}NoAdm'', @codigo = ''ZZZ'', @precio = 100;';
EXEC #esperar N'CA-06: sin identificador es dato faltante (51041)', @sql, 51041;
-- Una cuenta de administrador inactiva tampoco cambia nada xd
DECLARE @id_ident varchar(20) = 'ADM-' + RIGHT('00000' + CAST(90000 + @run % 9000 AS varchar(5)), 5);
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = @id_ident)
    INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena, activo, fecha_creacion, fecha_desactivacion)
    VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'administrator'), @id_ident, 'x', 0, DATEADD(day, -2, SYSUTCDATETIME()), DATEADD(day, -1, SYSUTCDATETIME()));
INSERT INTO #ctx (k, v) VALUES ('adm_inactivo', @id_ident);
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm_inactivo}'', @nombre = N''{pref}NoAdm'', @codigo = ''ZZZ'', @precio = 100;';
EXEC #esperar N'CA-06: un administrador inactivo no crea una especialidad (51040)', @sql, 51040;
EXEC #igual N'CA-06: ninguno de esos rechazos escribio en los catalogos', 'f0';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.objects WHERE name IN (N'usp_quitar_bloque_horario', N'vw_admin_cambios_catalogo', N'usp_registrar_cambio_catalogo')) THEN 1 ELSE 0 END;
-- ADM-28 ya se construyo PROVISIONALMENTE en 030 con la tabla bitacora_cambio_catalogo (escrita por disparadores); este caso solo vigila los nombres que 011 no usa xd
EXEC #verificar N'No existen "Quitar bloque" (ADM-11) ni procedimientos o vistas de cambios del catalogo dentro de 011', @ok, N'existe un objeto fuera de alcance';

-- ===== Permisos de la aplicacion (CA-06 con la identidad de la aplicacion) xd
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{rec}'', @nombre = N''{pref}NoAdm'', @codigo = ''ZZZ'', @precio = 100;';
EXEC #esperar N'CA-06: la aplicacion con una cuenta que no es administrador recibe 51040', @sql, 51040, NULL, 1;
SET @sql = N'INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta) VALUES (N''x'', ''ZZZ'', 1);';
EXEC #esperar N'CA-06: la aplicacion no escribe especialidad directo (229)', @sql, 229, NULL, 1;
SET @sql = N'UPDATE dbo.servicio SET precio = 1 WHERE es_personalizado = 1;';
EXEC #esperar N'CA-06: la aplicacion no cambia el precio del personalizado directo (229)', @sql, 229, NULL, 1;
SET @sql = N'SELECT COUNT(*) FROM dbo.medicamento;';
EXEC #esperar N'CA-06: la aplicacion no lee medicamento directo (229)', @sql, 229, NULL, 1;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = 1, @tipo_movimiento = ''entry'', @cantidad = 1, @id_cuenta_actor = {adm_id};';
EXEC #esperar N'CA-06: la aplicacion no ejecuta usp_aplicar_movimiento_inventario (229)', @sql, 229, NULL, 1;
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = 1, @activo = 1;';
EXEC #esperar N'CA-06: la aplicacion no ejecuta el procedimiento de especialidades con referencia de tiempo (229)', @sql, 229, NULL, 1;
SET @sql = N'EXEC dbo.usp_cambiar_estado_consultorio_con_referencia @identificador_administrador = ''{adm}'', @id_consultorio = 1, @activo = 1;';
EXEC #esperar N'CA-06: la aplicacion no ejecuta el procedimiento de consultorios con referencia de tiempo (229)', @sql, 229, NULL, 1;
SET @sql = N'INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, motivo, tipo_creador, id_cuenta_creacion) VALUES (1, ''adjustment'', 1, N''x'', ''account'', {adm_id});';
EXEC #esperar N'CA-06: la aplicacion no inserta movimientos directo (229)', @sql, 229, NULL, 1;
SET @sql = N'UPDATE dbo.medicamento SET existencia = 999 WHERE id_medicamento = 1;';
EXEC #esperar N'CA-06: la aplicacion no cambia la existencia directo (229)', @sql, 229, NULL, 1;
SET @sql = N'UPDATE dbo.consultorio SET activo = 0;';
EXEC #esperar N'CA-06: la aplicacion no cambia consultorios directo (229)', @sql, 229, NULL, 1;
SET @sql = N'SELECT COUNT(*) FROM dbo.vw_admin_especialidades;';
EXEC #esperar N'La aplicacion lee vw_admin_especialidades', @sql, 0, NULL, 1;
SET @sql = N'EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{rec}'', @id_medicamento = 1, @cantidad = 1, @motivo = N''x'';';
EXEC #esperar N'CA-06: la aplicacion con una cuenta que no es administrador no ajusta inventario (51040)', @sql, 51040, NULL, 1;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.database_permissions AS p JOIN sys.objects AS o ON o.object_id = p.major_id
               JOIN sys.database_principals AS g ON g.principal_id = p.grantee_principal_id AND g.name = N'rol_portal_paciente'
               WHERE p.state = 'G' AND o.name IN (N'vw_admin_especialidades', N'vw_admin_servicios', N'vw_admin_medicamentos', N'vw_admin_movimientos_inventario',
                    N'vw_admin_consultorios', N'vw_admin_consultorios_ocupacion', N'vw_admin_horarios_doctor',
                    N'usp_crear_especialidad', N'usp_editar_especialidad', N'usp_cambiar_estado_especialidad', N'usp_crear_servicio', N'usp_editar_servicio',
                    N'usp_crear_medicamento', N'usp_editar_medicamento', N'usp_cambiar_estado_medicamento', N'usp_registrar_entrada_inventario',
                    N'usp_registrar_ajuste_inventario', N'usp_crear_consultorio', N'usp_editar_consultorio', N'usp_cambiar_estado_consultorio')) = 20
              AND NOT EXISTS (SELECT 1 FROM sys.database_permissions AS p JOIN sys.objects AS o ON o.object_id = p.major_id
               JOIN sys.database_principals AS g ON g.principal_id = p.grantee_principal_id AND g.name = N'rol_portal_paciente'
               WHERE p.state = 'G' AND o.name IN (N'usp_aplicar_movimiento_inventario', N'usp_cambiar_estado_especialidad_con_referencia', N'usp_cambiar_estado_consultorio_con_referencia',
                    N'usp_resolver_administrador', N'fn_cuenta_administrador', N'fn_texto_limpio')) THEN 1 ELSE 0 END;
EXEC #verificar N'La aplicacion tiene SELECT en las siete vistas y EXECUTE en los trece procedimientos de este modulo, y nada mas', @ok, N'la lista de permisos no coincide';

-- ===== Especialidades: CA-01, CA-02 xd
SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}Esp1'', @codigo = ''{c1}'', @precio = 640.00;';
EXEC #esperar N'CA-01: el administrador crea una especialidad', @sql, 0;
SELECT @e1 = id_especialidad FROM dbo.especialidad WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp1';
INSERT INTO #ctx (k, v) VALUES ('e1', CAST(@e1 AS nvarchar(10)));
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad WHERE id_especialidad = @e1 AND activo = 1 AND precio_consulta = 640.00 AND codigo_institucional = @c1)
                AND EXISTS (SELECT 1 FROM #s_esp5 WHERE id = @e1 AND activo = 1)
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_especialidades WHERE specialtyId = @e1 AND active = 1 AND price = 640.00 AND code = @c1 AND activeDoctors = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: la fila queda activa, con su precio y codigo, en la vista del administrador', @ok, N'la fila no coincide';
EXEC #foto 'f1';
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}Otra'', @codigo = ''{c1}'', @precio = 100;';
EXEC #esperar N'CA-02: un codigo repetido se rechaza (51043)', @sql, 51043;
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}Esp1'', @codigo = ''{c3}'', @precio = 100;';
EXEC #esperar N'CA-02: un nombre repetido se rechaza (51043)', @sql, 51043;
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @codigo = ''{c3}'';';
EXEC #esperar N'CA-02: cambiar el codigo se rechaza (51043)', @sql, 51043;
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}Mal'', @codigo = ''ab1'', @precio = 100;';
EXEC #esperar N'Un codigo que no son tres letras mayusculas se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}Mal'', @codigo = ''{c3}'', @precio = 0;';
EXEC #esperar N'Un precio de cero se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''   '', @codigo = ''{c3}'', @precio = 10;';
EXEC #esperar N'Un nombre vacio se rechaza (51041)', @sql, 51041;
EXEC #igual N'CA-02: ninguno de esos rechazos escribio nada', 'f1';
SET @ok = CASE WHEN (SELECT codigo_institucional FROM dbo.especialidad WHERE id_especialidad = @e1) = @c1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: el codigo no cambio', @ok, N'el codigo cambio';

-- Editar: nombre y precio; sin cambio no escribe; los rechazos no escriben xd
SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @nombre = N''{pref}Esp1b'', @precio = 700.00;';
EXEC #esperar N'El administrador edita nombre y precio', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad WHERE id_especialidad = @e1 AND nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp1b' AND precio_consulta = 700.00 AND codigo_institucional = @c1) THEN 1 ELSE 0 END;
EXEC #verificar N'El administrador cambio nombre y precio y el codigo quedo igual', @ok, N'la edicion no coincide';
EXEC #foto 'f2';
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @precio = 700.00, @codigo = ''{c1}'';';
EXEC #esperar N'Editar sin cambiar nada (mismo precio y mismo codigo) es aceptado', @sql, 0;
EXEC #igual N'Editar sin cambios deja los catalogos igual', 'f2';
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @precio = -1;';
EXEC #esperar N'Un precio negativo al editar se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = 32000, @precio = 10;';
EXEC #esperar N'Editar una especialidad que no existe (51042)', @sql, 51042;
SET @sql = N'DECLARE @otro nvarchar(80) = (SELECT TOP (1) nombre FROM dbo.especialidad WHERE id_especialidad <> {e1} ORDER BY id_especialidad); EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @nombre = @otro;';
EXEC #esperar N'Renombrar con el nombre de otra especialidad (51043)', @sql, 51043;
EXEC #igual N'Los rechazos de edicion no escribieron nada', 'f2';
SET @sql = N'DECLARE @n nvarchar(80) = (SELECT UPPER(nombre) FROM dbo.especialidad WHERE id_especialidad = {e1}); INSERT INTO #s_esp5 EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @nombre = @n;';
EXEC #esperar N'Corregir solo las mayusculas del nombre de una especialidad es un cambio', @sql, 0;
SET @ok = CASE WHEN (SELECT nombre FROM dbo.especialidad WHERE id_especialidad = @e1) COLLATE Latin1_General_BIN2 = N'PRUEBACAT' + CAST(@run AS nvarchar(4)) + N'ESP1B' THEN 1 ELSE 0 END;
EXEC #verificar N'El nombre quedo en mayusculas (comparacion binaria, no solo sin distinguir mayusculas)', @ok, N'el nombre no cambio';

-- ===== CA-05: la cita conserva el precio con que se agendo xd
-- Prepara un doctor de medicina general, un consultorio y un paciente propios, y una cita pagada de la especialidad nueva, dentro de 10 dias xd
DECLARE @esp_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @room smallint, @emp int, @cta int, @pac int, @cita int;
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('K' + CAST(@run AS varchar(4)) + '1', N'Consultorio de prueba de catalogos');
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRK-' + CAST(@run AS varchar(4)) + '-1', N'Prueba', N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D', 'PRUC' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
SET @emp = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador)
VALUES (@emp, 'PRK' + CAST(@run AS varchar(4)) + '1', @esp_mge, @esp_mge);
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'ck' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
VALUES (@cta, N'Prueba', N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'P', '1990-01-01', 'PRUD' + CAST(@run AS char(4)) + '01HABCDEA0');
SET @pac = SCOPE_IDENTITY();
DECLARE @ini datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 10, SYSUTCDATETIME()) AS date) AS datetime2(3)));
DECLARE @creacion datetime2(3) = DATEADD(day, -1, SYSUTCDATETIME());
INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
                      fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @emp, @e1, @room,
        (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
        2, @ini, DATEADD(minute, 120, @ini), 700.00, DATEADD(hour, 8, @creacion), @cta, @creacion);
SET @cita = SCOPE_IDENTITY();
INSERT INTO #ctx (k, v) VALUES ('room', CAST(@room AS nvarchar(10))), ('cita', CAST(@cita AS nvarchar(10))), ('cita_inicio', CONVERT(nvarchar(30), @ini, 121));
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @precio = 810.00;';
EXEC #esperar N'CA-05: el administrador cambia el precio de la especialidad con una cita agendada', @sql, 0;
SET @ok = CASE WHEN (SELECT precio FROM dbo.cita WHERE id_cita = @cita) = 700.00 AND (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @e1) = 810.00
                AND OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_agendar_cita_con_referencia')) LIKE N'%precio_consulta%' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: la cita conserva el precio anterior y el agendado toma el precio vigente de la especialidad', @ok, N'el precio de la cita cambio';

-- ===== CA-03 y CA-04: reglas de desactivacion xd
SELECT TOP (1) @esp_doc = d.id_especialidad FROM dbo.doctor AS d WHERE d.activo = 1 AND d.id_especialidad <> @esp_mge ORDER BY d.id_doctor;
INSERT INTO #ctx (k, v) VALUES ('esp_doc', CAST(@esp_doc AS nvarchar(10)));
EXEC #foto 'f3';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = {esp_doc}, @activo = 0, @fecha_referencia = ''2100-01-01'';';
EXEC #esperar N'CA-03: una especialidad con doctores activos no se desactiva (51044)', @sql, 51044, N'doctores activos';
SET @sql = N'DECLARE @r datetime2(3) = DATEADD(day, -1, ''{cita_inicio}''); EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @activo = 0, @fecha_referencia = @r;';
EXEC #esperar N'CA-03: una especialidad con una cita futura pagada no se desactiva (51044)', @sql, 51044, N'citas futuras';
EXEC #igual N'CA-03: esos rechazos no cambiaron nada', 'f3';
-- Con once activas (diez de la semilla mas la nueva) y sin citas futuras, se desactiva xd
SET @sql = N'DECLARE @r datetime2(3) = DATEADD(day, 1, ''{cita_inicio}''); EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @activo = 0, @fecha_referencia = @r;';
EXEC #esperar N'CA-04: con once activas se desactiva la especialidad nueva (sin citas futuras tras su fecha)', @sql, 0;
SET @ok = CASE WHEN (SELECT activo FROM dbo.especialidad WHERE id_especialidad = @e1) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04: la especialidad nueva queda inactiva y no se borra', @ok, N'no quedo inactiva';
-- Con diez activas se rechaza: se apagan los doctores de una especialidad de la semilla (se restauran al final) xd
INSERT INTO #doc_off (id_doctor) SELECT id_doctor FROM dbo.doctor WHERE id_especialidad = @esp_doc AND activo = 1;
UPDATE dbo.doctor SET activo = 0 WHERE id_doctor IN (SELECT id_doctor FROM #doc_off);
EXEC #foto 'f4';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = {esp_doc}, @activo = 0, @fecha_referencia = ''2100-01-01'';';
EXEC #esperar N'CA-04: con diez activas no se desactiva otra (51044, RN-18)', @sql, 51044, N'diez especialidades';
EXEC #igual N'CA-04: el rechazo no cambio nada', 'f4';
SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}Esp2'', @codigo = ''{c2}'', @precio = 500;';
EXEC #esperar N'Se crea una segunda especialidad de prueba (once activas)', @sql, 0;
SELECT @e2 = id_especialidad FROM dbo.especialidad WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp2';
INSERT INTO #ctx (k, v) VALUES ('e2', CAST(@e2 AS nvarchar(10)));
-- Doctor adicional (de medicina general) y una cita agendada sin pagar de la especialidad nueva, con el plazo de pago vigente xd
DECLARE @emp2 int, @cita2 int, @cre1 datetime2(3) = DATEADD(hour, -1, SYSUTCDATETIME());
DECLARE @fut datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 11, SYSUTCDATETIME()) AS date) AS datetime2(3)));
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRK-' + CAST(@run AS varchar(4)) + '-2', N'Prueba', N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D2', 'PRUC' + CAST(@run AS char(4)) + '02HABCDEA0', '2020-01-01');
SET @emp2 = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador)
VALUES (@emp2, 'PRK' + CAST(@run AS varchar(4)) + '2', @esp_mge, @esp_mge);
INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
                      fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @emp2, @e2, @room,
        (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
        1, @fut, DATEADD(minute, 120, @fut), 500.00, DATEADD(hour, 8, @cre1), @cta, @cre1);
SET @cita2 = SCOPE_IDENTITY();
INSERT INTO #ctx (k, v) VALUES ('cita2', CAST(@cita2 AS nvarchar(10))), ('emp2', CAST(@emp2 AS nvarchar(10)));
EXEC #foto 'f4b';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0;';
EXEC #esperar N'CA-03: una especialidad con una cita futura agendada (sin pagar) con plazo vigente no se desactiva (51044)', @sql, 51044, N'citas futuras';
EXEC #igual N'CA-03: ese rechazo no cambio nada', 'f4b';
-- Con el plazo de pago ya vencido y sin barrer, la retencion no cuenta: con once activas se desactiva xd
DECLARE @cre2 datetime2(3) = DATEADD(day, -2, SYSUTCDATETIME());
UPDATE dbo.cita SET fecha_creacion = @cre2, fecha_limite_pago = DATEADD(hour, 8, @cre2) WHERE id_cita = @cita2;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0;';
EXEC #esperar N'CA-04: con once activas y solo una retencion vencida sin barrer se desactiva la especialidad', @sql, 0;
SET @ok = CASE WHEN (SELECT activo FROM dbo.especialidad WHERE id_especialidad = @e2) = 0 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cita2) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04: quedo inactiva y la desactivacion no barrio la retencion vencida', @ok, N'el estado no coincide';
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 1;';
EXEC #esperar N'El administrador reactiva la segunda especialidad de prueba', @sql, 0;
EXEC #foto 'f5';
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 1;';
EXEC #esperar N'Reactivar una especialidad ya activa no cambia nada (0)', @sql, 0;
EXEC #igual N'Reactivar una especialidad ya activa no cambia nada', 'f5';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = 32000, @activo = 0;';
EXEC #esperar N'Cambiar el estado de una especialidad que no existe (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @activo = NULL;';
EXEC #esperar N'Cambiar el estado sin indicar activo es dato faltante (51041)', @sql, 51041;
UPDATE dbo.doctor SET activo = 1 WHERE id_doctor IN (SELECT id_doctor FROM #doc_off);
DELETE FROM #doc_off;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @activo = 1;';
EXEC #esperar N'El administrador reactiva la especialidad de prueba', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad WHERE activo = 1) = 12 THEN 1 ELSE 0 END;
EXEC #verificar N'Quedan doce activas (diez de la semilla y dos de prueba) y los doctores restaurados', @ok, N'la cuenta de activas no coincide';

-- ===== Servicios: CA-07, CA-08 xd
EXEC #foto 'f6';
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Gen'', @descripcion = N''Servicio general de prueba'', @precio = 120.00, @ambito = ''general'', @reservable_en_linea = 1;';
EXEC #esperar N'El administrador crea un servicio general', @sql, 0;
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Esp'', @precio = 260.00, @ambito = ''specialty'', @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'El administrador crea un servicio de especialidad con una liga', @sql, 0;
DECLARE @sg smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Gen');
DECLARE @se smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp');
INSERT INTO #ctx (k, v) VALUES ('sg', CAST(@sg AS nvarchar(10))), ('se', CAST(@se AS nvarchar(10)));
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sg) = 0
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND id_especialidad = @e1 AND activo = 1) = 1
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se) = 1
                AND EXISTS (SELECT 1 FROM dbo.servicio WHERE id_servicio = @sg AND es_personalizado = 0 AND activo = 1 AND reservable_en_linea = 1 AND precio = 120.00)
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @se AND specialtyIds = N'[' + CAST(@e1 AS nvarchar(5)) + N']' AND scope = 'specialty' AND isCustom = 0)
                THEN 1 ELSE 0 END;
EXEC #verificar N'CA-08: general sin ligas y de especialidad con exactamente una', @ok, N'las ligas no coinciden';
EXEC #foto 'f7';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Gen'', @precio = 10, @ambito = ''general'';';
EXEC #esperar N'CA-08: un nombre de servicio repetido se rechaza (51043)', @sql, 51043;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}X1'', @precio = 10, @ambito = ''otro'';';
EXEC #esperar N'CA-08: un ambito desconocido se rechaza (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}X1'', @precio = 0, @ambito = ''general'';';
EXEC #esperar N'CA-08: un precio de cero se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}X1'', @precio = -5, @ambito = ''general'';';
EXEC #esperar N'CA-08: un precio negativo se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}X1'', @precio = 10, @ambito = ''general'', @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'CA-08: un servicio general con liga a una especialidad se rechaza sin ligas parciales (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}X1'', @precio = 10, @ambito = ''specialty'';';
EXEC #esperar N'Un servicio de especialidad sin liga se rechaza (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}X1'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[32000]'';';
EXEC #esperar N'Un servicio ligado a una especialidad inexistente se rechaza sin servicio huerfano (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}X1'', @precio = 10, @ambito = ''general'', @es_personalizado = 1;';
EXEC #esperar N'CA-07: no se crea un segundo servicio personalizado (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''   '', @precio = 10, @ambito = ''general'';';
EXEC #esperar N'Un nombre de servicio vacio se rechaza (51041)', @sql, 51041;
EXEC #igual N'CA-08: ninguno de esos rechazos dejo servicios ni ligas', 'f7';

-- ===== Especialidades y servicios: una especialidad inactiva no recibe servicios; la desactivacion mira servicios, tecnicos y servicios pagados xd
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0;';
EXEC #esperar N'Se desactiva la segunda especialidad de prueba (doce activas, sin servicios ni tecnicos)', @sql, 0;
EXEC #foto 'f7b';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Inact'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[{e2}]'';';
EXEC #esperar N'Crear un servicio ligado a una especialidad inactiva se rechaza (51045)', @sql, 51045, N'inactiva';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sg}, @ambito = ''specialty'', @ids_especialidad = N''[{e2}]'';';
EXEC #esperar N'Mover un servicio a una especialidad inactiva se rechaza (51045)', @sql, 51045, N'inactiva';
EXEC #igual N'Esos rechazos no dejaron servicios ni ligas', 'f7b';
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 1;';
EXEC #esperar N'Se reactiva la segunda especialidad de prueba', @sql, 0;

-- Servicio activo de la especialidad: la bloquea; desactivarlo retira su liga y reactivarlo la devuelve (el laboratorio solo ve ligas activas) xd
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Blk'', @precio = 150.00, @ambito = ''specialty'', @ids_especialidad = N''[{e2}]'', @reservable_en_linea = 1, @requiere_receta = 1;';
EXEC #esperar N'Se crea un servicio de especialidad con la marca requiere_receta', @sql, 0;
DECLARE @sb smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Blk');
INSERT INTO #ctx (k, v) VALUES ('sb', CAST(@sb AS nvarchar(10)));
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @sb AND prescriptionRequired = 1 AND linkActive = 1 AND specialtyActive = 1 AND specialtyIds = N'[' + CAST(@e2 AS nvarchar(5)) + N']') THEN 1 ELSE 0 END;
EXEC #verificar N'La marca requiere_receta se guarda y la vista muestra la liga y la especialidad activas', @ok, N'la marca o la liga no coinciden';
EXEC #foto 'f7c';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0;';
EXEC #esperar N'Una especialidad con un servicio activo no se desactiva (51044)', @sql, 51044, N'servicios activos';
EXEC #igual N'Ese rechazo no cambio nada', 'f7c';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sb}, @activo = 0, @requiere_receta = 0;';
EXEC #esperar N'Desactivar un servicio de especialidad (y quitar la marca de receta)', @sql, 0;
SET @ok = CASE WHEN (SELECT activo FROM dbo.especialidad_servicio WHERE id_servicio = @sb AND id_especialidad = @e2) = 0
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @sb AND active = 0 AND linkActive = 0 AND specialtyIds = N'[' + CAST(@e2 AS nvarchar(5)) + N']' AND prescriptionRequired = 0)
                AND NOT EXISTS (SELECT 1 FROM dbo.servicio WHERE id_servicio = @sb AND activo = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'D-83: desactivar el servicio retira su liga (activo = 0) y la vista la sigue mostrando', @ok, N'la liga sigue activa';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sb}, @activo = 1;';
EXEC #esperar N'Reactivar el servicio', @sql, 0;
SET @ok = CASE WHEN (SELECT activo FROM dbo.especialidad_servicio WHERE id_servicio = @sb AND id_especialidad = @e2) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'D-83: reactivar el servicio devuelve su liga a activa', @ok, N'la liga sigue inactiva';
-- La reactivacion de un servicio inactivo de la semilla (Crioterapia) devuelve su liga y no deja un servicio en linea sin laboratorio xd
DECLARE @crio smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Crioterapia');
INSERT INTO #ctx (k, v) VALUES ('crio', CAST(@crio AS nvarchar(10)));
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {crio}, @activo = 1;';
EXEC #esperar N'Reactivar Crioterapia', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.servicio AS s JOIN dbo.especialidad_servicio AS es ON es.id_servicio = s.id_servicio AND es.activo = 1 WHERE s.id_servicio = @crio AND s.activo = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Crioterapia activa tiene una liga activa (el laboratorio se deriva)', @ok, N'sin liga activa';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {crio}, @activo = 0;';
EXEC #esperar N'Se deja Crioterapia como estaba (inactiva)', @sql, 0;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @crio AND activo = 1) AND EXISTS (SELECT 1 FROM dbo.servicio WHERE id_servicio = @crio AND activo = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'Crioterapia vuelve a inactiva con su liga inactiva', @ok, N'el estado no coincide';

-- Tecnico activo de la especialidad (D-84); el servicio se desactiva antes para aislar la regla xd
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sb}, @activo = 0;';
EXEC #esperar N'Se desactiva el servicio para aislar las reglas de tecnicos y de servicios pagados', @sql, 0;
DECLARE @emp_t int;
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRK-' + CAST(@run AS varchar(4)) + '-3', N'Prueba', N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'T', 'PRUT' + CAST(@run AS char(4)) + '03HABCDEA0', '2020-01-01');
SET @emp_t = SCOPE_IDENTITY();
INSERT INTO dbo.tecnico (id_tecnico, id_especialidad) VALUES (@emp_t, @e2);
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0;';
EXEC #esperar N'Una especialidad con un tecnico activo no se desactiva (51044)', @sql, 51044, N'técnicos activos';
UPDATE dbo.empleado SET activo = 0 WHERE id_empleado = @emp_t;
-- Servicio pagado por realizarse en su laboratorio (D-78: no se cancela) xd
DECLARE @res int, @st datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 10, SYSUTCDATETIME()) AS date) AS datetime2(3)));
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva) VALUES ('RSV-' + CAST(@run AS varchar(4)) + '-1', 'online', @pac, @cta);
SET @res = SCOPE_IDENTITY();
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, precio_unitario, fecha_inicio_programado, fecha_fin_programado,
                                    id_turno_programado, nombre_laboratorio_congelado)
VALUES (@sb, N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Blk', @res, 150.00, @st, DATEADD(minute, 60, @st),
        (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'), N'Laboratorio de PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp2');
INSERT INTO #ctx (k, v) VALUES ('st', CONVERT(nvarchar(30), @st, 121));
EXEC #foto 'f7d';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0;';
EXEC #esperar N'Una especialidad con un servicio pagado por realizarse en su laboratorio no se desactiva (51044)', @sql, 51044, N'pagados por realizarse';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sb}, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'Cambiar la especialidad de un servicio inactivo sin reactivarlo se rechaza (51045)', @sql, 51045, N'Reactiva';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sb}, @activo = 1, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'Cambiar la especialidad de un servicio con reservas pagadas por realizarse se rechaza (51045)', @sql, 51045, N'pagadas por realizarse';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sb}, @ambito = ''general'', @activo = 1;';
EXEC #esperar N'Pasar a general un servicio con reservas pagadas por realizarse se rechaza (51045)', @sql, 51045, N'pagadas por realizarse';
EXEC #igual N'Esos rechazos no cambiaron nada', 'f7d';
-- Revision de Codex de PR #7: la reserva por realizarse protege hasta inicio + 15 minutos inclusive (D-83; RN-39) y, con la llegada registrada, hasta el fin de su hora xd
SET @sql = N'DECLARE @r datetime2(3) = ''{st}''; EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0, @fecha_referencia = @r;';
EXEC #esperar N'A la hora de inicio del servicio pagado la especialidad no se desactiva (51044)', @sql, 51044, N'pagados por realizarse';
SET @sql = N'DECLARE @r datetime2(3) = DATEADD(minute, 15, CAST(''{st}'' AS datetime2(3))); EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0, @fecha_referencia = @r;';
EXEC #esperar N'En inicio + 15 minutos, aun dentro de la ventana de llegada, tampoco (51044)', @sql, 51044, N'pagados por realizarse';
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'arrival_registered', id_tecnico_realiza = @emp_t, fecha_asignacion_tecnico = @st, id_cuenta_asigna_tecnico = @cta
WHERE id_reserva_servicio = @res;
EXEC #foto 'f7x';
SET @sql = N'DECLARE @r datetime2(3) = DATEADD(minute, 45, CAST(''{st}'' AS datetime2(3))); EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0, @fecha_referencia = @r;';
EXEC #esperar N'Con la llegada registrada y la hora en curso la especialidad no se desactiva (51044)', @sql, 51044, N'pagados por realizarse';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sb}, @activo = 1, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'Con la llegada registrada tampoco cambia la especialidad del servicio (51045)', @sql, 51045, N'pagadas por realizarse';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sb}, @ambito = ''general'', @activo = 1;';
EXEC #esperar N'Con la llegada registrada tampoco pasa a general (51045)', @sql, 51045, N'pagadas por realizarse';
EXEC #igual N'Esos rechazos con la llegada registrada no cambiaron nada', 'f7x';
SET @sql = N'DECLARE @r datetime2(3) = DATEADD(day, 1, ''{st}''); INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 0, @fecha_referencia = @r;';
EXEC #esperar N'Pasada la fecha del servicio pagado, sin servicios ni tecnicos activos, se desactiva la especialidad', @sql, 0;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e2}, @activo = 1;';
EXEC #esperar N'Se reactiva la segunda especialidad de prueba', @sql, 0;

-- RN-18: al menos tres servicios activos distintos del personalizado; se desactivan todos menos tres y se restauran por el procedimiento xd
INSERT INTO #svc_off (id_servicio) SELECT id_servicio FROM dbo.servicio WHERE activo = 1 AND es_personalizado = 0;
DECLARE @k smallint;
WHILE (SELECT COUNT(*) FROM dbo.servicio WHERE activo = 1 AND es_personalizado = 0) > 3
BEGIN
    SELECT TOP (1) @k = id_servicio FROM dbo.servicio WHERE activo = 1 AND es_personalizado = 0 ORDER BY id_servicio;
    INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = @adm, @id_servicio = @k, @activo = 0;
END;
SELECT TOP (1) @k = id_servicio FROM dbo.servicio WHERE activo = 1 AND es_personalizado = 0 ORDER BY id_servicio;
INSERT INTO #ctx (k, v) VALUES ('k3', CAST(@k AS nvarchar(10)));
EXEC #foto 'f7e';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {k3}, @activo = 0;';
EXEC #esperar N'RN-18: con tres servicios activos no se desactiva otro (51045)', @sql, 51045, N'tres servicios';
EXEC #igual N'RN-18: el rechazo no cambio nada', 'f7e';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.servicio WHERE activo = 1 AND es_personalizado = 0) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'RN-18: quedan exactamente tres servicios activos', @ok, N'la cuenta no coincide';
WHILE EXISTS (SELECT 1 FROM #svc_off AS o JOIN dbo.servicio AS s ON s.id_servicio = o.id_servicio WHERE s.activo = 0)
BEGIN
    SELECT TOP (1) @k = o.id_servicio FROM #svc_off AS o JOIN dbo.servicio AS s ON s.id_servicio = o.id_servicio WHERE s.activo = 0 ORDER BY o.id_servicio;
    INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = @adm, @id_servicio = @k, @activo = 1;
END;
DELETE FROM #svc_off;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.servicio AS s WHERE s.activo = 0 AND s.es_personalizado = 0 AND s.nombre NOT IN (N'Crioterapia') AND s.nombre NOT LIKE N'PruebaCat%')
                AND NOT EXISTS (SELECT 1 FROM dbo.servicio AS s JOIN dbo.especialidad_servicio AS es ON es.id_servicio = s.id_servicio
                                WHERE s.activo = 1 AND s.ambito = 'specialty' AND es.activo = 0 AND NOT EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS e2 WHERE e2.id_servicio = s.id_servicio AND e2.activo = 1)) THEN 1 ELSE 0 END;
EXEC #verificar N'Los servicios de la semilla vuelven a estar activos, cada uno con su liga activa', @ok, N'no se restauraron';

-- Editar servicios: cambios, ligas y rechazos xd
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @precio = 300.00, @reservable_en_linea = 1, @descripcion = N''Nueva descripcion'';';
EXEC #esperar N'El administrador cambia precio, reserva en linea y descripcion de un servicio', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.servicio WHERE id_servicio = @se AND precio = 300.00 AND reservable_en_linea = 1 AND descripcion = N'Nueva descripcion') THEN 1 ELSE 0 END;
EXEC #verificar N'El servicio cambio de precio, de reserva en linea y de descripcion', @ok, N'la edicion no coincide';
EXEC #foto 'f8';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sg}, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'Ligar un servicio general sin cambiar su ambito se rechaza (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sg}, @ambito = ''specialty'';';
EXEC #esperar N'Pasar un servicio general a especialidad sin indicar cual (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @ambito = ''general'', @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'Pasar a general indicando una liga se rechaza (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @ids_especialidad = N''[32000]'';';
EXEC #esperar N'Ligar a una especialidad inexistente se rechaza (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @nombre = N''{pref}Gen'';';
EXEC #esperar N'Renombrar un servicio con el nombre de otro (51043)', @sql, 51043;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @precio = 0;';
EXEC #esperar N'Un precio de cero al editar un servicio se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @ambito = ''otro'';';
EXEC #esperar N'Un ambito desconocido al editar se rechaza (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = 32000, @precio = 10;';
EXEC #esperar N'Editar un servicio que no existe (51042)', @sql, 51042;
EXEC #igual N'Los rechazos de edicion de servicios no escribieron nada', 'f8';
SET @sql = N'DECLARE @n nvarchar(80) = (SELECT UPPER(nombre) FROM dbo.servicio WHERE id_servicio = {sg}); INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sg}, @nombre = @n;';
EXEC #esperar N'Corregir solo las mayusculas del nombre de un servicio es un cambio', @sql, 0;
SET @ok = CASE WHEN (SELECT nombre FROM dbo.servicio WHERE id_servicio = @sg) COLLATE Latin1_General_BIN2 = N'PRUEBACAT' + CAST(@run AS nvarchar(4)) + N'GEN' THEN 1 ELSE 0 END;
EXEC #verificar N'El nombre del servicio quedo en mayusculas', @ok, N'el nombre no cambio';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @ids_especialidad = N''[{e2}]'';';
EXEC #esperar N'Cambiar la liga de un servicio de especialidad a otra especialidad', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND activo = 1) = 1
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND id_especialidad = @e2 AND activo = 1) = 1
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND id_especialidad = @e1 AND activo = 0) = 1
                AND (SELECT fecha_creacion FROM dbo.especialidad_servicio WHERE id_servicio = @se AND id_especialidad = @e1) < (SELECT fecha_creacion FROM dbo.especialidad_servicio WHERE id_servicio = @se AND id_especialidad = @e2) THEN 1 ELSE 0 END;
EXEC #verificar N'D-R2: la liga anterior se retira (activo = 0) sin borrarse y queda exactamente una activa', @ok, N'la liga anterior se borro o hay mas de una activa';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @ambito = ''general'';';
EXEC #esperar N'Pasar un servicio de especialidad a general', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND activo = 1) = 0 AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se) = 2
                AND (SELECT ambito FROM dbo.servicio WHERE id_servicio = @se) = 'general' THEN 1 ELSE 0 END;
EXEC #verificar N'Un servicio general queda sin ligas activas y las anteriores se conservan retiradas', @ok, N'quedaron ligas activas o se borraron';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @ambito = ''specialty'', @ids_especialidad = N''[{e1}]'', @activo = 0;';
EXEC #esperar N'Pasar un servicio general a especialidad con su liga y desactivarlo', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se) = 2 AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND activo = 1) = 0
                AND (SELECT activo FROM dbo.especialidad_servicio WHERE id_servicio = @se AND id_especialidad = @e1) = 0 AND (SELECT activo FROM dbo.servicio WHERE id_servicio = @se) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Queda ligado a una sola especialidad, desactivado y con su liga inactiva (una liga reutilizada, ninguna borrada)', @ok, N'las ligas o el estado no coinciden';

-- Revision de PR #7: un servicio movido y desactivado conserva su especialidad (la liga vigente no se infiere de cuantas ligas hay) xd
-- Aqui @se esta inactivo, ligado a e1 (liga vigente) con la liga de e2 retirada; con la version anterior su especialidad quedaba nula xd
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @se AND active = 0 AND specialtyIds = N'[' + CAST(@e1 AS nvarchar(5)) + N']' AND specialties IS NOT NULL)
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND fecha_retiro IS NULL) = 1
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND fecha_retiro IS NOT NULL AND activo = 0) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Un servicio movido y desactivado conserva su especialidad en la vista y una sola liga vigente', @ok, N'la vista perdio la especialidad o hay mas de una liga vigente';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @precio = 310.00;';
EXEC #esperar N'Cambiar solo el precio de un servicio movido y desactivado no pide la especialidad (antes 51045)', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @activo = 1;';
EXEC #esperar N'Reactivar solo con activo = 1 un servicio movido y desactivado (antes 51045)', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @se AND active = 1 AND specialtyIds = N'[' + CAST(@e1 AS nvarchar(5)) + N']' AND linkActive = 1 AND price = 310.00)
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND activo = 1) = 1
                AND (SELECT activo FROM dbo.especialidad_servicio WHERE id_servicio = @se AND id_especialidad = @e2) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'La reactivacion devuelve el servicio a su especialidad original, con su liga activa y la retirada intacta', @ok, N'la especialidad o las ligas no coinciden';
-- Mover de vuelta a una especialidad anterior y desactivar: la liga reutilizada es la vigente aunque su identificador sea el menor xd
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @ids_especialidad = N''[{e2}]'';';
EXEC #esperar N'Mover el servicio a e2 y luego desactivarlo', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @activo = 0;';
EXEC #esperar N'Desactivar el servicio ya movido a e2', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {se}, @activo = 1, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'Reactivar indicando la especialidad anterior cuenta como un cambio de especialidad', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @se AND active = 1 AND specialtyIds = N'[' + CAST(@e1 AS nvarchar(5)) + N']')
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se AND fecha_retiro IS NULL) = 1
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @se) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Una liga retirada que vuelve a ser la vigente recupera su estado y sigue habiendo una sola vigente', @ok, N'las ligas no coinciden';

-- Revision de PR #7: la desactivacion de una especialidad no cuenta ligas retiradas. Servicio de e3 movido a e2 con una reserva pagada por
-- realizarse en el laboratorio de e2; con la version anterior la liga retirada de e3 bloqueaba la baja (51044 falso) xd
SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}Esp5'', @codigo = ''{c5}'', @precio = 500.00;';
EXEC #esperar N'Se crea una quinta especialidad de prueba', @sql, 0;
DECLARE @e5 smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp5');
INSERT INTO #ctx (k, v) VALUES ('e5', CAST(@e5 AS nvarchar(10)));
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Mov'', @precio = 180.00, @ambito = ''specialty'', @ids_especialidad = N''[{e5}]'';';
EXEC #esperar N'Se crea un servicio de la quinta especialidad', @sql, 0;
DECLARE @sm smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Mov');
INSERT INTO #ctx (k, v) VALUES ('sm', CAST(@sm AS nvarchar(10)));
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sm}, @ids_especialidad = N''[{e2}]'';';
EXEC #esperar N'El servicio pasa de la quinta especialidad a e2 (la liga de e5 queda retirada)', @sql, 0;
DECLARE @res3 int, @st3 datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 11, SYSUTCDATETIME()) AS date) AS datetime2(3)));
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva) VALUES ('RSV-' + CAST(@run AS varchar(4)) + '-3', 'online', @pac, @cta);
SET @res3 = SCOPE_IDENTITY();
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, precio_unitario, fecha_inicio_programado, fecha_fin_programado,
                                    id_turno_programado, nombre_laboratorio_congelado)
VALUES (@sm, N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Mov', @res3, 180.00, @st3, DATEADD(minute, 60, @st3),
        (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'), N'Laboratorio de PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp2');
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e5}, @activo = 0;';
EXEC #esperar N'Una reserva pagada en otro laboratorio no bloquea la baja de la especialidad de la que el servicio salio', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad WHERE id_especialidad = @e5 AND activo = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'La tercera especialidad queda inactiva', @ok, N'sigue activa';

-- Revision de PR #7: una edicion de descripcion solo de mayusculas o acentos tambien es un cambio (comparacion binaria) xd
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sg}, @descripcion = N''SERVICIO GENERAL DE PRUEBA'';';
EXEC #esperar N'Corregir solo las mayusculas de la descripcion de un servicio', @sql, 0;
SET @ok = CASE WHEN (SELECT descripcion FROM dbo.servicio WHERE id_servicio = @sg) COLLATE Latin1_General_BIN2 = N'SERVICIO GENERAL DE PRUEBA' THEN 1 ELSE 0 END;
EXEC #verificar N'La descripcion quedo en mayusculas (antes la edicion se descartaba sin error)', @ok, N'la descripcion no cambio';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sg}, @descripcion = N''Servicio general de prueba (revisión)'';';
EXEC #esperar N'Agregar un texto con acento a la descripcion', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sg}, @descripcion = N''Servicio general de prueba (revision)'';';
EXEC #esperar N'Quitar solo el acento de la descripcion', @sql, 0;
SET @ok = CASE WHEN (SELECT descripcion FROM dbo.servicio WHERE id_servicio = @sg) COLLATE Latin1_General_BIN2 = N'Servicio general de prueba (revision)' THEN 1 ELSE 0 END;
EXEC #verificar N'La descripcion quedo sin acento', @ok, N'la descripcion no cambio';

-- Revision de PR #7: ninguna especialidad se llama como el laboratorio de servicios generales (D-83), sin importar mayusculas ni acentos xd
EXEC #foto 'f9a';
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''Servicios generales'', @codigo = ''{c3}'', @precio = 400.00;';
EXEC #esperar N'No se crea una especialidad llamada Servicios generales (51043)', @sql, 51043, N'reservado';
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''SERVICIOS GENÉRALES'', @codigo = ''{c3}'', @precio = 400.00;';
EXEC #esperar N'Tampoco con otras mayusculas ni acentos (51043)', @sql, 51043, N'reservado';
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e1}, @nombre = N''servicios generales'';';
EXEC #esperar N'No se renombra una especialidad como Servicios generales (51043)', @sql, 51043, N'reservado';
EXEC #igual N'Esos rechazos no escribieron nada', 'f9a';

-- ===== D-96: un servicio de especialidad se liga a una o varias especialidades; su lista se edita sin borrar ligas xd
-- e1 y e2 estan activas; e5 esta inactiva. La lista se pasa como arreglo JSON de enteros; los rechazos no escriben nada xd
DECLARE @l12 nvarchar(40) = N'[' + CAST(CASE WHEN @e1 < @e2 THEN @e1 ELSE @e2 END AS nvarchar(5)) + N',' + CAST(CASE WHEN @e1 < @e2 THEN @e2 ELSE @e1 END AS nvarchar(5)) + N']';
INSERT INTO #ctx (k, v) VALUES ('l12', @l12);
EXEC #foto 'f9b';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Dup'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[{e1},{e1}]'';';
EXEC #esperar N'D-96: una lista con identificadores repetidos se rechaza (51041)', @sql, 51041, N'repetidos';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Vac'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[]'';';
EXEC #esperar N'D-96: una lista vacia para un servicio de especialidad se rechaza (51045)', @sql, 51045, N'al menos';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}GenL'', @precio = 10, @ambito = ''general'', @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'D-96: una lista para un servicio general se rechaza (51045)', @sql, 51045, N'ninguna';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js1'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[{e1},'';';
EXEC #esperar N'D-96: un JSON mal formado se rechaza (51041)', @sql, 51041, N'arreglo JSON';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js2'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''{{"id":1}}'';';
EXEC #esperar N'D-96: un objeto JSON en lugar de un arreglo se rechaza (51041)', @sql, 51041, N'arreglo JSON';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js3'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''["a"]'';';
EXEC #esperar N'D-96: elementos que no son numeros se rechazan (51041)', @sql, 51041, N'enteros';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js4'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[1.5]'';';
EXEC #esperar N'D-96: un numero con decimales se rechaza (51041)', @sql, 51041, N'enteros';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js5'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[0]'';';
EXEC #esperar N'D-96: el identificador cero se rechaza (51041)', @sql, 51041, N'no es válido';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js6'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[99999]'';';
EXEC #esperar N'D-96: un identificador fuera de smallint se rechaza (51041)', @sql, 51041, N'no es válido';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js7'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[' + REPLICATE(N'1,', 50) + N'1]'';';
EXEC #esperar N'D-96: mas de 50 elementos se rechazan (51041)', @sql, 51041, N'50';
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js8'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[{e1},32000]'';';
EXEC #esperar N'D-96: una especialidad inexistente en la lista se rechaza (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Js9'', @precio = 10, @ambito = ''specialty'', @ids_especialidad = N''[{e1},{e5}]'';';
EXEC #esperar N'D-96: una especialidad inactiva en la lista se rechaza (51045)', @sql, 51045, N'inactiva';
EXEC #igual N'D-96: los rechazos de alta con lista no escribieron nada', 'f9b';

SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}Dos'', @precio = 210.00, @ambito = ''specialty'', @ids_especialidad = N''[{e2}, {e1}]'';';
EXEC #esperar N'D-96: se crea un servicio de especialidad con dos especialidades', @sql, 0;
DECLARE @sd smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Dos');
INSERT INTO #ctx (k, v) VALUES ('sd', CAST(@sd AS nvarchar(10)));
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sd AND activo = 1 AND fecha_retiro IS NULL) = 2
                AND EXISTS (SELECT 1 FROM #s_svc5 WHERE id = @sd AND ids_especialidad = @l12)
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @sd AND specialtyIds = @l12 AND linkActive = 1 AND specialtyActive = 1 AND specialties IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-96: el servicio queda con dos ligas vigentes activas y la lista normalizada en el resultado y en la vista', @ok, N'las ligas no coinciden';

-- Edicion de la lista: una lista sin una especialidad la retira (activo = 0 y fecha_retiro, sin borrar) y una lista que la devuelve la reactiva xd
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'D-96: se quita una especialidad de la lista del servicio', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sd) = 2
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sd AND id_especialidad = @e2 AND activo = 0 AND fecha_retiro IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sd AND id_especialidad = @e1 AND activo = 1 AND fecha_retiro IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @sd AND specialtyIds = N'[' + CAST(@e1 AS nvarchar(5)) + N']') THEN 1 ELSE 0 END;
EXEC #verificar N'D-96: la liga quitada se conserva retirada (activo = 0, fecha_retiro) y la vista solo muestra la vigente', @ok, N'la liga no quedo retirada o se borro';
DECLARE @liga_e2 int = (SELECT id_especialidad_servicio FROM dbo.especialidad_servicio WHERE id_servicio = @sd AND id_especialidad = @e2);
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e2},{e1}]'';';
EXEC #esperar N'D-96: se agrega de nuevo la especialidad quitada', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sd) = 2
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_especialidad_servicio = @liga_e2 AND activo = 1 AND fecha_retiro IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @sd AND specialtyIds = @l12) THEN 1 ELSE 0 END;
EXEC #verificar N'D-96: agregar la especialidad reactiva su liga retirada (la misma fila) y no crea otra', @ok, N'la liga no se reactivo';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @precio = 215.00;';
EXEC #esperar N'D-96: editar solo el precio deja la lista como esta', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @sd AND specialtyIds = @l12 AND price = 215.00)
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sd AND activo = 1 AND fecha_retiro IS NULL) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'D-96: sin lista nueva las ligas vigentes siguen igual', @ok, N'las ligas cambiaron';

-- Rechazos de edicion: nada cambia xd
EXEC #foto 'f9c';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1},{e1}]'';';
EXEC #esperar N'D-96: al editar, una lista con repetidos se rechaza (51041)', @sql, 51041, N'repetidos';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[]'';';
EXEC #esperar N'D-96: al editar, una lista vacia para un servicio de especialidad se rechaza (51045)', @sql, 51045, N'al menos';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1},'';';
EXEC #esperar N'D-96: al editar, un JSON mal formado se rechaza (51041)', @sql, 51041, N'arreglo JSON';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ambito = ''general'', @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'D-96: al pasar a general, una lista se rechaza (51045)', @sql, 51045, N'ninguna';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sg}, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'D-96: una lista para un servicio general sin cambiar su ambito se rechaza (51045)', @sql, 51045, N'ninguna';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1},{e5}]'';';
EXEC #esperar N'D-96: agregar una especialidad inactiva se rechaza (51045)', @sql, 51045, N'inactiva';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1},32000]'';';
EXEC #esperar N'D-96: agregar una especialidad inexistente se rechaza (51042)', @sql, 51042;
EXEC #igual N'D-96: los rechazos de edicion de la lista no escribieron nada', 'f9c';

-- Reservas por realizarse: quitar una especialidad se rechaza si hay reservas congeladas en SU laboratorio; quitar otra o agregar es libre xd
DECLARE @res4 int, @st4 datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 12, SYSUTCDATETIME()) AS date) AS datetime2(3)));
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva) VALUES ('RSV-' + CAST(@run AS varchar(4)) + '-4', 'online', @pac, @cta);
SET @res4 = SCOPE_IDENTITY();
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, precio_unitario, fecha_inicio_programado, fecha_fin_programado,
                                    id_turno_programado, nombre_laboratorio_congelado)
VALUES (@sd, N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Dos', @res4, 215.00, @st4, DATEADD(minute, 60, @st4),
        (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'), N'Laboratorio de PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp2');
EXEC #foto 'f9d';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'D-96: quitar la especialidad con una reserva por realizarse en su laboratorio se rechaza (51045)', @sql, 51045, N'se quita';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ambito = ''general'';';
EXEC #esperar N'D-96: pasar a general con una reserva por realizarse sigue rechazado (51045)', @sql, 51045, N'pagadas por realizarse';
EXEC #igual N'D-96: esos rechazos no cambiaron nada', 'f9d';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e2}]'';';
EXEC #esperar N'D-96: quitar otra especialidad, sin reservas en su laboratorio, si se permite', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sd AND id_especialidad = @e1 AND activo = 0 AND fecha_retiro IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sd AND id_especialidad = @e2 AND activo = 1 AND fecha_retiro IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-96: la liga de e1 quedo retirada y la de e2, donde esta la reserva, sigue vigente', @ok, N'las ligas no coinciden';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1},{e2}]'';';
EXEC #esperar N'D-96: agregar una especialidad con reservas por realizarse es libre', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @sd AND specialtyIds = @l12) THEN 1 ELSE 0 END;
EXEC #verificar N'D-96: el servicio vuelve a tener las dos especialidades', @ok, N'la lista no coincide';
-- Pasada la ventana de la reserva (inicio + 15 minutos) ya no protege su laboratorio xd
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'no_show', fecha_desenlace = DATEADD(minute, 16, @st4) WHERE id_reserva_servicio = @res4 AND estado_cumplimiento = 'to_perform';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'D-96: sin reservas por realizarse en el laboratorio, la especialidad se puede quitar', @sql, 0;

-- Servicio inactivo: no se cambia su lista sin reactivarlo, y al reactivarlo todas sus especialidades deben estar activas xd
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @activo = 0;';
EXEC #esperar N'D-96: se desactiva el servicio de una especialidad', @sql, 0;
EXEC #foto 'f9e';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @ids_especialidad = N''[{e1},{e2}]'';';
EXEC #esperar N'D-96: cambiar la lista de un servicio inactivo sin reactivarlo se rechaza (51045)', @sql, 51045, N'Reactiva';
EXEC #igual N'D-96: ese rechazo no cambio nada', 'f9e';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sd}, @activo = 1, @ids_especialidad = N''[{e1},{e2}]'';';
EXEC #esperar N'D-96: reactivar y cambiar la lista en la misma llamada', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @sd AND active = 1 AND specialtyIds = @l12 AND linkActive = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'D-96: el servicio reactivado tiene sus dos ligas activas', @ok, N'las ligas no coinciden';

-- ===== CA-07: servicio personalizado xd
DECLARE @sp smallint = (SELECT id_servicio FROM dbo.servicio WHERE es_personalizado = 1);
INSERT INTO #ctx (k, v) VALUES ('sp', CAST(@sp AS nvarchar(10)));
DECLARE @snap_sp nvarchar(400) = (SELECT CONCAT(nombre, N'|', precio, N'|', ambito, N'|', reservable_en_linea, N'|', activo, N'|', (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sp)) FROM dbo.servicio WHERE id_servicio = @sp);
SET @ok = CASE WHEN @sp IS NOT NULL AND @snap_sp LIKE N'%|100.00|general|0|1|0' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: el servicio personalizado existe una vez con precio 100.00 y sin reserva en linea', @ok, @snap_sp;
EXEC #foto 'f9';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @precio = 99.00;';
EXEC #esperar N'CA-07: no se cambia el precio del personalizado (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @precio = 100.00;';
EXEC #esperar N'CA-07: tampoco se envia el precio del personalizado, aunque sea el mismo (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @reservable_en_linea = 1;';
EXEC #esperar N'CA-07: no se hace reservable en linea (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @nombre = N''{pref}Renombrado'';';
EXEC #esperar N'CA-07: no se renombra (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @activo = 0;';
EXEC #esperar N'CA-07: no se desactiva (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @requiere_receta = 1;';
EXEC #esperar N'CA-07: no se le pone la marca de receta (51045)', @sql, 51045;
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @ambito = ''specialty'', @ids_especialidad = N''[{e1}]'';';
EXEC #esperar N'CA-07: no cambia de ambito ni se liga (51045)', @sql, 51045;
EXEC #igual N'CA-07: esos rechazos no escribieron nada', 'f9';
SET @ok = CASE WHEN (SELECT CONCAT(nombre, N'|', precio, N'|', ambito, N'|', reservable_en_linea, N'|', activo, N'|', (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sp)) FROM dbo.servicio WHERE id_servicio = @sp) = @snap_sp THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: el servicio personalizado quedo igual', @ok, N'el personalizado cambio';
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @descripcion = N''Servicio fuera del catalogo (prueba)'';';
EXEC #esperar N'El personalizado solo admite cambiar su descripcion', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sp}, @descripcion = N''Servicio fuera del catálogo que describe el paciente o recepción.'';';
EXEC #esperar N'Se restaura la descripcion del personalizado', @sql, 0;

-- ===== Medicamentos: CA-09 xd
EXEC #foto 'f10';
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}Med'', @presentacion = N''Tabletas'', @unidad_venta = N''caja'', @precio_unitario = 50, @clase_dispensacion = ''V'', @es_antibiotico = 1;';
EXEC #esperar N'CA-09: un antibiotico de fraccion V se rechaza (51046)', @sql, 51046;
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}Med'', @presentacion = N''Tabletas'', @unidad_venta = N''caja'', @precio_unitario = 50, @clase_dispensacion = ''VII'';';
EXEC #esperar N'Una fraccion desconocida se rechaza (51046)', @sql, 51046;
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}Med'', @presentacion = N''Tabletas'', @unidad_venta = N''caja'', @precio_unitario = 0, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Un precio de cero del medicamento se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}Med'', @presentacion = N''   '', @unidad_venta = N''caja'', @precio_unitario = 5, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Una presentacion vacia se rechaza (51041)', @sql, 51041;
EXEC #igual N'CA-09: los rechazos de medicamentos no escribieron nada', 'f10';
SET @sql = N'INSERT INTO #s_med6 EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}Antibiotico'', @presentacion = N''Capsulas'', @unidad_venta = N''caja'', @precio_unitario = 120, @clase_dispensacion = ''IV'', @es_antibiotico = 1;';
EXEC #esperar N'CA-09: un antibiotico de fraccion IV se acepta', @sql, 0;
SET @sql = N'INSERT INTO #s_med6 EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}Libre'', @presentacion = N''Jarabe'', @unidad_venta = N''frasco'', @precio_unitario = 40, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Un medicamento de fraccion VI se acepta', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.medicamento WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Antibiotico' AND clase_dispensacion = 'IV' AND es_antibiotico = 1 AND requiere_receta = 1 AND existencia = 0)
                AND EXISTS (SELECT 1 FROM dbo.medicamento WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Libre' AND clase_dispensacion = 'VI' AND es_antibiotico = 0 AND requiere_receta = 0 AND existencia = 0)
                AND EXISTS (SELECT 1 FROM #s_med6 WHERE fraccion = 'IV' AND receta = 1 AND antibiotico = 1 AND existencia = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-09: IV con antibiotico exige receta; VI no; la existencia inicial es cero', @ok, N'las marcas no coinciden';
SET @sql = N'EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}Libre'', @presentacion = N''Jarabe'', @unidad_venta = N''frasco'', @precio_unitario = 40, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Un medicamento repetido (nombre y presentacion) se rechaza (51043)', @sql, 51043;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_medicamentos WHERE name = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Antibiotico' AND fraction = 'IV' AND prescriptionRequired = 1 AND antibiotic = 1 AND stock = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'La vista de medicamentos muestra el alta con sus alias de la API', @ok, N'la vista no coincide';

-- ===== Inventario: CA-10 y el procedimiento interno (sin permiso para la aplicacion) xd
DECLARE @med int = (SELECT id_medicamento FROM dbo.medicamento WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Libre');
INSERT INTO #ctx (k, v) VALUES ('med', CAST(@med AS nvarchar(10)));
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''entry'', @cantidad = 5, @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Una entrada de 5 sube la existencia a 5', @sql, 0;
SET @ok = CASE WHEN (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @med) = 5
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_movimientos_inventario WHERE medicationId = @med AND type = 'entry' AND quantity = 5 AND actor = 'ADM-00001') THEN 1 ELSE 0 END;
EXEC #verificar N'La entrada deja un movimiento y la existencia en cache coincide', @ok, N'la existencia no coincide';
EXEC #foto 'f11';
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''adjustment'', @cantidad = -6, @motivo = N''Merma'', @id_cuenta_actor = {adm_id};';
EXEC #esperar N'CA-10: un ajuste a la baja de 6 con existencia 5 se rechaza (51048)', @sql, 51048;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''adjustment'', @cantidad = -1, @motivo = NULL, @id_cuenta_actor = {adm_id};';
EXEC #esperar N'CA-10: un ajuste sin motivo se rechaza (51048)', @sql, 51048;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''adjustment'', @cantidad = -1, @motivo = N''   '', @id_cuenta_actor = {adm_id};';
EXEC #esperar N'CA-10: un ajuste con motivo en blanco se rechaza (51048)', @sql, 51048;
SET @sql = N'DECLARE @m nvarchar(10) = NCHAR(13) + NCHAR(10) + NCHAR(9); EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''adjustment'', @cantidad = -1, @motivo = @m, @id_cuenta_actor = {adm_id};';
EXEC #esperar N'CA-10: un motivo de solo tabulador y saltos de linea se rechaza (51048)', @sql, 51048;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''entry'', @cantidad = -1, @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Una entrada negativa se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''entry'', @cantidad = 0, @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Una entrada de cero se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''sale'', @cantidad = -1, @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Una venta no es un movimiento de este procedimiento (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = 2147000000, @tipo_movimiento = ''entry'', @cantidad = 1, @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Un medicamento que no existe (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''entry'', @cantidad = 1, @id_cuenta_actor = 2147000000;';
EXEC #esperar N'Una cuenta que no existe no mueve el inventario (51040)', @sql, 51040;
SET @sql = N'DECLARE @c int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = ''{adm_inactivo}''); EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''entry'', @cantidad = 1, @id_cuenta_actor = @c;';
EXEC #esperar N'Una cuenta inactiva no mueve el inventario (51040)', @sql, 51040;
EXEC #igual N'CA-10: los rechazos dejaron existencia y movimientos igual', 'f11';
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''adjustment'', @cantidad = -2, @motivo = N''Merma'', @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Un ajuste a la baja de 2 se acepta', @sql, 0;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''adjustment'', @cantidad = 4, @motivo = N''Conteo fisico'', @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Un ajuste al alza de 4 se acepta', @sql, 0;
SET @ok = CASE WHEN (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @med) = 7
                AND (SELECT SUM(cantidad) FROM dbo.movimiento_inventario WHERE id_medicamento = @med) = 7
                AND (SELECT COUNT(*) FROM dbo.movimiento_inventario WHERE id_medicamento = @med) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'La existencia en cache es la suma de los movimientos (5, -2 y 4 dan 7)', @ok, N'la existencia y los movimientos no coinciden';
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''adjustment'', @cantidad = -7, @motivo = N''Baja total'', @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Un ajuste que deja la existencia exactamente en cero se acepta', @sql, 0;
SET @sql = N'EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''adjustment'', @cantidad = -1, @motivo = N''Una mas'', @id_cuenta_actor = {adm_id};';
EXEC #esperar N'Con existencia cero, un ajuste a la baja se rechaza (51048)', @sql, 51048;
SET @ok = CASE WHEN (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @med) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'La existencia nunca baja de cero', @ok, N'la existencia no es cero';
-- Una transaccion externa se respeta: el procedimiento se une a ella y su rechazo se propaga xd
SET @sql = N'BEGIN TRANSACTION; EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = {med}, @tipo_movimiento = ''entry'', @cantidad = 9, @id_cuenta_actor = {adm_id}; ROLLBACK TRANSACTION;';
EXEC #esperar N'Dentro de una transaccion externa el movimiento se aplica y se puede deshacer', @sql, 0;
SET @ok = CASE WHEN (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @med) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'La transaccion externa deshecha dejo la existencia en cero', @ok, N'la existencia cambio';

-- ===== CA-14: consultorios de solo lectura xd
-- El consultorio de prueba lo usa un solo doctor en el turno matutino del lunes: la ocupacion muestra esa fila y ninguna otra xd
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, fecha_vigencia_fin, id_cuenta_creacion)
VALUES (@emp, (SELECT id_turno FROM dbo.turno WHERE codigo = 'morning'), 1, '07:00', '14:00', @room, CAST(SYSUTCDATETIME() AS date), NULL,
        (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @adm));
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.vw_admin_consultorios_ocupacion WHERE roomId = @room) = 1
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_consultorios_ocupacion WHERE roomId = @room AND doctorId = @emp AND shift = 'morning' AND weekday = 1 AND validTo IS NULL
                            AND doctor = dbo.fn_nombre_doctor(@emp))
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_horarios_doctor WHERE doctorId = @emp AND roomCode = 'K' + CAST(@run AS varchar(4)) + '1')
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_consultorios WHERE roomId = @room AND active = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-14: la ocupacion de un consultorio muestra a su doctor, turno y dia, y ninguna segunda asignacion', @ok, N'la ocupacion no coincide';
-- ===== Medicamentos: edicion y estado xd
EXEC #foto 'f12';
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{rec}'', @id_medicamento = {med}, @precio_unitario = 1;';
EXEC #esperar N'Recepcion no edita un medicamento (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_cambiar_estado_medicamento @identificador_administrador = ''{rec}'', @id_medicamento = {med}, @activo = 0;';
EXEC #esperar N'Recepcion no cambia el estado de un medicamento (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @precio_unitario = 0;';
EXEC #esperar N'Un precio de cero al editar un medicamento se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @unidad_venta = N''   '';';
EXEC #esperar N'Una unidad de venta vacia se rechaza (51041)', @sql, 51041;
SET @sql = N'DECLARE @r nvarchar(400) = REPLICATE(N''u'', 31); EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @unidad_venta = @r;';
EXEC #esperar N'Una unidad de venta de mas de 30 caracteres se rechaza en lugar de recortarse (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @clase_dispensacion = ''VII'';';
EXEC #esperar N'Una fraccion desconocida al editar se rechaza (51046)', @sql, 51046;
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @es_antibiotico = 1;';
EXEC #esperar N'Marcar antibiotico a un medicamento de fraccion VI se rechaza (51046)', @sql, 51046;
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = 2147000000, @precio_unitario = 5;';
EXEC #esperar N'Editar un medicamento que no existe (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_cambiar_estado_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = 2147000000, @activo = 0;';
EXEC #esperar N'Cambiar el estado de un medicamento que no existe (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_cambiar_estado_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @activo = NULL;';
EXEC #esperar N'Cambiar el estado sin indicar activo es dato faltante (51041)', @sql, 51041;
EXEC #igual N'Los rechazos de edicion de medicamentos no escribieron nada', 'f12';
SET @sql = N'INSERT INTO #s_med9 EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @precio_unitario = 45.50, @unidad_venta = N''frasco 120 ml'';';
EXEC #esperar N'El administrador cambia precio y unidad de venta', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_medicamentos WHERE medicationId = @med AND unitPrice = 45.50 AND saleUnit = N'frasco 120 ml' AND fraction = 'VI' AND prescriptionRequired = 0)
                AND EXISTS (SELECT 1 FROM #s_med9 WHERE id = @med AND precio = 45.50) THEN 1 ELSE 0 END;
EXEC #verificar N'La vista muestra el precio y la unidad nuevos y la fraccion queda igual', @ok, N'la edicion no coincide';
SET @sql = N'INSERT INTO #s_med9 EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @clase_dispensacion = ''IV'', @es_antibiotico = 1;';
EXEC #esperar N'Pasar a fraccion IV con marca de antibiotico', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.medicamento WHERE id_medicamento = @med AND clase_dispensacion = 'IV' AND requiere_receta = 1 AND es_antibiotico = 1 AND precio_unitario = 45.50) THEN 1 ELSE 0 END;
EXEC #verificar N'La receta se deriva de la fraccion IV y el antibiotico se acepta', @ok, N'las marcas no coinciden';
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @clase_dispensacion = ''V'';';
EXEC #esperar N'Salir de la fraccion IV conservando la marca de antibiotico se rechaza (51046)', @sql, 51046;
SET @sql = N'INSERT INTO #s_med9 EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @clase_dispensacion = ''V'', @es_antibiotico = 0;';
EXEC #esperar N'Pasar a fraccion V quitando la marca de antibiotico', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.medicamento WHERE id_medicamento = @med AND clase_dispensacion = 'V' AND requiere_receta = 0 AND es_antibiotico = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'La fraccion V no pide receta', @ok, N'las marcas no coinciden';
SET @sql = N'EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @clase_dispensacion = ''VI'', @es_antibiotico = 1;';
EXEC #esperar N'Antibiotico con fraccion VI al editar se rechaza (51046)', @sql, 51046;
SET @sql = N'INSERT INTO #s_med3 EXEC dbo.usp_cambiar_estado_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @activo = 0;';
EXEC #esperar N'El administrador desactiva un medicamento', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_medicamentos WHERE medicationId = @med AND active = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'El medicamento queda inactivo y no se borra', @ok, N'no quedo inactivo';
SET @sql = N'INSERT INTO #s_med3 EXEC dbo.usp_cambiar_estado_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @activo = 1;';
EXEC #esperar N'El administrador reactiva el medicamento', @sql, 0;
SET @sql = N'DECLARE @r nvarchar(400) = REPLICATE(N''m'', 121); EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = @r, @presentacion = N''x'', @unidad_venta = N''caja'', @precio_unitario = 5, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Un nombre de medicamento de mas de 120 caracteres se rechaza en lugar de recortarse (51041)', @sql, 51041;
SET @sql = N'DECLARE @r nvarchar(400) = REPLICATE(N''s'', 81); EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = @r, @precio = 10, @ambito = ''general'';';
EXEC #esperar N'Un nombre de servicio de mas de 80 caracteres se rechaza (51041)', @sql, 51041;
SET @sql = N'DECLARE @r nvarchar(400) = REPLICATE(N''e'', 81); EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = @r, @codigo = ''{c3}'', @precio = 10;';
EXEC #esperar N'Un nombre de especialidad de mas de 80 caracteres se rechaza (51041)', @sql, 51041;
-- Un texto de solo tabuladores o saltos de linea esta en blanco (LTRIM y RTRIM solo quitan espacios) xd
EXEC #foto 'f12b';
SET @sql = N'DECLARE @m nvarchar(10) = NCHAR(9) + NCHAR(10); EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = @m, @precio = 10, @ambito = ''general'';';
EXEC #esperar N'Un nombre de servicio de solo tabulador y salto de linea se rechaza (51041)', @sql, 51041;
SET @sql = N'DECLARE @m nvarchar(10) = NCHAR(9); EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = @m, @codigo = ''{c3}'', @precio = 10;';
EXEC #esperar N'Un nombre de especialidad de solo tabulador se rechaza (51041)', @sql, 51041;
SET @sql = N'DECLARE @m nvarchar(10) = NCHAR(13) + NCHAR(9); EXEC dbo.usp_crear_medicamento @identificador_administrador = ''{adm}'', @nombre = N''{pref}Tab'', @presentacion = @m, @unidad_venta = N''caja'', @precio_unitario = 5, @clase_dispensacion = ''VI'';';
EXEC #esperar N'Una presentacion de medicamento de solo tabulador y retorno se rechaza (51041)', @sql, 51041;
SET @sql = N'DECLARE @m varchar(10) = CHAR(9) + CHAR(10); EXEC dbo.usp_crear_consultorio @identificador_administrador = ''{adm}'', @codigo = @m, @nombre = N''x'';';
EXEC #esperar N'Un codigo de consultorio de solo tabulador y salto de linea se rechaza (51041)', @sql, 51041;
SET @sql = N'DECLARE @m nvarchar(10) = NCHAR(9); EXEC dbo.usp_editar_medicamento @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @unidad_venta = @m;';
EXEC #esperar N'Una unidad de venta de solo tabulador se rechaza al editar (51041)', @sql, 51041;
EXEC #igual N'Esos rechazos no escribieron nada', 'f12b';

-- ===== Entradas y ajustes por el administrador (envoltorios) xd
SET @sql = N'EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = ''{rec}'', @id_medicamento = {med}, @cantidad = 5;';
EXEC #esperar N'Recepcion no registra una entrada de inventario (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{doc}'', @id_medicamento = {med}, @cantidad = -1, @motivo = N''x'';';
EXEC #esperar N'Un doctor no registra un ajuste de inventario (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = NULL, @id_medicamento = {med}, @cantidad = 5;';
EXEC #esperar N'Sin identificador es dato faltante (51041)', @sql, 51041;
EXEC #foto 'f13';
SET @sql = N'EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = -4;';
EXEC #esperar N'Una entrada negativa por el envoltorio se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = ''{adm}'', @id_medicamento = 2147000000, @cantidad = 4;';
EXEC #esperar N'Una entrada a un medicamento que no existe (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = -1, @motivo = NULL;';
EXEC #esperar N'CA-10: un ajuste sin motivo por el envoltorio se rechaza (51048)', @sql, 51048;
SET @sql = N'EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = -1, @motivo = N''Merma'';';
EXEC #esperar N'CA-10: con existencia cero, un ajuste a la baja por el envoltorio se rechaza (51048)', @sql, 51048;
SET @sql = N'EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = 0, @motivo = N''Nada'';';
EXEC #esperar N'Un ajuste de cero se rechaza (51041)', @sql, 51041;
SET @sql = N'DECLARE @r nvarchar(400) = REPLICATE(N''m'', 301); EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = 1, @motivo = @r;';
EXEC #esperar N'Un motivo de mas de 300 caracteres se rechaza en lugar de recortarse (51041)', @sql, 51041;
EXEC #igual N'Los rechazos de entradas y ajustes no cambiaron existencia ni movimientos', 'f13';
SET @sql = N'INSERT INTO #s_stock EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = 10, @motivo = N''Recepcion de lote'';';
EXEC #esperar N'El administrador registra una entrada de 10', @sql, 0;
SET @sql = N'INSERT INTO #s_stock EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = -3, @motivo = N''Merma por caducidad'';';
EXEC #esperar N'El administrador registra un ajuste a la baja de 3 con motivo', @sql, 0;
SET @sql = N'EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = -8, @motivo = N''Demasiado'';';
EXEC #esperar N'CA-10: un ajuste que dejaria la existencia en -1 se rechaza (51048)', @sql, 51048;
SET @sql = N'INSERT INTO #s_stock EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = 2, @motivo = N''Conteo fisico'';';
EXEC #esperar N'El administrador registra un ajuste al alza de 2', @sql, 0;
SET @ok = CASE WHEN (SELECT existencia FROM dbo.medicamento WHERE id_medicamento = @med) = 9
                AND (SELECT SUM(cantidad) FROM dbo.movimiento_inventario WHERE id_medicamento = @med) = 9
                AND EXISTS (SELECT 1 FROM #s_stock WHERE existencia = 9)
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_movimientos_inventario WHERE medicationId = @med AND type = 'adjustment' AND quantity = -3 AND reason = N'Merma por caducidad' AND actor = 'ADM-00001')
                AND EXISTS (SELECT 1 FROM dbo.vw_admin_medicamentos WHERE medicationId = @med AND stock = 9) THEN 1 ELSE 0 END;
EXEC #verificar N'La existencia (9) es la suma de los movimientos (10, -3 y 2) y la vista muestra el motivo y el actor', @ok, N'la existencia y los movimientos no coinciden';
-- Una cantidad que desborda el entero se rechaza con un numero del modulo, no con el error 8115 del motor xd
EXEC #foto 'f13b';
SET @sql = N'EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = 2147483647;';
EXEC #esperar N'Una entrada que desborda la existencia se rechaza (51041, no 8115)', @sql, 51041, N'máximo';
SET @sql = N'EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = 2147483647, @motivo = N''Conteo'';';
EXEC #esperar N'Un ajuste al alza que desborda la existencia se rechaza (51041, no 8115)', @sql, 51041, N'máximo';
SET @sql = N'EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = ''{adm}'', @id_medicamento = {med}, @cantidad = -2147483647, @motivo = N''Conteo'';';
EXEC #esperar N'Un ajuste a la baja enorme se rechaza por existencia negativa (51048)', @sql, 51048;
EXEC #igual N'Esos rechazos no cambiaron existencia ni movimientos', 'f13b';

-- ===== Consultorios (D-73) xd
EXEC #foto 'f14';
SET @sql = N'EXEC dbo.usp_crear_consultorio @identificador_administrador = ''{rec}'', @codigo = ''ZR1'', @nombre = N''x'';';
EXEC #esperar N'Recepcion no crea un consultorio (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_cambiar_estado_consultorio @identificador_administrador = ''{rec}'', @id_consultorio = 1, @activo = 0;';
EXEC #esperar N'Recepcion no cambia el estado de un consultorio (51040)', @sql, 51040;
SET @sql = N'EXEC dbo.usp_crear_consultorio @identificador_administrador = ''{adm}'', @codigo = N''   '', @nombre = N''x'';';
EXEC #esperar N'Un codigo de consultorio vacio se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_crear_consultorio @identificador_administrador = ''{adm}'', @codigo = ''ABCDEFGHIJK'', @nombre = N''x'';';
EXEC #esperar N'Un codigo de consultorio de mas de 10 caracteres se rechaza (51041)', @sql, 51041;
SET @sql = N'DECLARE @r nvarchar(400) = REPLICATE(N''n'', 61); EXEC dbo.usp_crear_consultorio @identificador_administrador = ''{adm}'', @codigo = ''K{run}9'', @nombre = @r;';
EXEC #esperar N'Un nombre de consultorio de mas de 60 caracteres se rechaza (51041)', @sql, 51041;
SET @sql = N'EXEC dbo.usp_crear_consultorio @identificador_administrador = ''{adm}'', @codigo = ''K{run}1'', @nombre = N''Repetido'';';
EXEC #esperar N'Un codigo de consultorio repetido se rechaza (51043)', @sql, 51043;
SET @sql = N'EXEC dbo.usp_editar_consultorio @identificador_administrador = ''{adm}'', @id_consultorio = 32000, @nombre = N''x'';';
EXEC #esperar N'Editar un consultorio que no existe (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_cambiar_estado_consultorio @identificador_administrador = ''{adm}'', @id_consultorio = 32000, @activo = 0;';
EXEC #esperar N'Cambiar el estado de un consultorio que no existe (51042)', @sql, 51042;
SET @sql = N'EXEC dbo.usp_cambiar_estado_consultorio @identificador_administrador = ''{adm}'', @id_consultorio = {room}, @activo = NULL;';
EXEC #esperar N'Cambiar el estado de un consultorio sin indicar activo (51041)', @sql, 51041;
-- CA-14 y D-73: el consultorio de prueba lo usa un bloque vigente sin fecha de fin; no se desactiva en ninguna fecha xd
SET @sql = N'EXEC dbo.usp_cambiar_estado_consultorio_con_referencia @identificador_administrador = ''{adm}'', @id_consultorio = {room}, @activo = 0, @fecha_referencia = ''2100-01-01'';';
EXEC #esperar N'D-73: un consultorio con un bloque vigente sin fin no se desactiva (51047)', @sql, 51047;
SET @sql = N'EXEC dbo.usp_cambiar_estado_consultorio @identificador_administrador = ''{adm}'', @id_consultorio = {room}, @activo = 0;';
EXEC #esperar N'D-73: tampoco por el envoltorio con la hora actual (51047)', @sql, 51047;
EXEC #igual N'Los rechazos de consultorios no escribieron nada', 'f14';
SET @sql = N'INSERT INTO #s_room5 EXEC dbo.usp_crear_consultorio @identificador_administrador = ''{adm}'', @codigo = ''K{run}2'', @nombre = N''Consultorio de prueba 2'', @piso = 2;';
EXEC #esperar N'El administrador crea un consultorio', @sql, 0;
DECLARE @room2 smallint = (SELECT id_consultorio FROM dbo.consultorio WHERE codigo = 'K' + CAST(@run AS varchar(4)) + '2');
INSERT INTO #ctx (k, v) VALUES ('room2', CAST(@room2 AS nvarchar(10)));
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_consultorios WHERE roomId = @room2 AND active = 1 AND floor = 2 AND activeBlocks = 0 AND name = N'Consultorio de prueba 2')
                AND EXISTS (SELECT 1 FROM #s_room5 WHERE id = @room2 AND activo = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'El consultorio queda activo, sin bloques, en la vista del administrador', @ok, N'la fila no coincide';
SET @sql = N'INSERT INTO #s_room5 EXEC dbo.usp_editar_consultorio @identificador_administrador = ''{adm}'', @id_consultorio = {room2}, @nombre = N''Consultorio renombrado'', @piso = 3;';
EXEC #esperar N'El administrador edita nombre y piso', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.consultorio WHERE id_consultorio = @room2 AND nombre = N'Consultorio renombrado' AND piso = 3 AND codigo = 'K' + CAST(@run AS varchar(4)) + '2') THEN 1 ELSE 0 END;
EXEC #verificar N'La edicion cambio nombre y piso y dejo el codigo', @ok, N'la edicion no coincide';
SET @sql = N'EXEC dbo.usp_editar_consultorio @identificador_administrador = ''{adm}'', @id_consultorio = {room2}, @codigo = ''K{run}1'';';
EXEC #esperar N'Renombrar el codigo con el de otro consultorio (51043)', @sql, 51043;
-- Un bloque que termina dentro de 5 dias (hora local) bloquea la desactivacion hasta pasada su fecha de fin xd
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, fecha_vigencia_fin, id_cuenta_creacion)
VALUES (@emp, (SELECT id_turno FROM dbo.turno WHERE codigo = 'morning'), 3, '07:00', '14:00', @room2, DATEADD(day, -30, CAST(SYSUTCDATETIME() AS date)), DATEADD(day, 5, CAST(SYSUTCDATETIME() AS date)),
        (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @adm));
SET @sql = N'EXEC dbo.usp_cambiar_estado_consultorio_con_referencia @identificador_administrador = ''{adm}'', @id_consultorio = {room2}, @activo = 0;';
EXEC #esperar N'D-73: un bloque que aun no termina bloquea la desactivacion (51047)', @sql, 51047;
SET @sql = N'DECLARE @r datetime2(3) = DATEADD(day, 10, SYSUTCDATETIME()); INSERT INTO #s_room3 EXEC dbo.usp_cambiar_estado_consultorio_con_referencia @identificador_administrador = ''{adm}'', @id_consultorio = {room2}, @activo = 0, @fecha_referencia = @r;';
EXEC #esperar N'Con el bloque ya terminado (referencia 10 dias despues) el consultorio se desactiva', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_consultorios WHERE roomId = @room2 AND active = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'El consultorio queda inactivo y no se borra', @ok, N'no quedo inactivo';
SET @sql = N'INSERT INTO #s_room3 EXEC dbo.usp_cambiar_estado_consultorio @identificador_administrador = ''{adm}'', @id_consultorio = {room2}, @activo = 1;';
EXEC #esperar N'El administrador reactiva el consultorio', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_consultorios WHERE roomId = @room2 AND active = 1 AND activeBlocks = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Queda activo y la vista cuenta su bloque vigente', @ok, N'el estado o la cuenta no coincide';

-- ===== CA-05 (agendado nuevo): una cita agendada despues del cambio de precio toma el precio nuevo y la anterior conserva el suyo xd
-- Una especialidad propia con su doctor, su consultorio y un bloque del lunes por la manana; dos pacientes adultos agendan por el procedimiento de agendado xd
DECLARE @e3 smallint, @d3 int, @room3 smallint, @cta2 int, @pac2 int, @ref3 datetime2(3) = SYSUTCDATETIME();
SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}Esp3'', @codigo = ''{c4}'', @precio = 600.00;';
EXEC #esperar N'Se crea una tercera especialidad de prueba para el agendado', @sql, 0;
SELECT @e3 = id_especialidad FROM dbo.especialidad WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'Esp3';
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('K' + CAST(@run AS varchar(4)) + '3', N'Consultorio de prueba 3');
SET @room3 = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRK-' + CAST(@run AS varchar(4)) + '-4', N'Prueba', N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D3', 'PRUG' + CAST(@run AS char(4)) + '04HABCDEA0', '2020-01-01');
SET @d3 = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador)
VALUES (@d3, 'PRK' + CAST(@run AS varchar(4)) + '4', @e3, @e3);
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, fecha_vigencia_fin, id_cuenta_creacion)
VALUES (@d3, (SELECT id_turno FROM dbo.turno WHERE codigo = 'morning'), 1, '07:00', '14:00', @room3, DATEADD(day, -1, CAST(SYSUTCDATETIME() AS date)), NULL,
        (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @adm));
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'ck' + CAST(@run AS varchar(4)) + 'b@prueba.local', 'x');
SET @cta2 = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
VALUES (@cta2, N'Prueba', N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'P2', '1991-01-01', 'PRUF' + CAST(@run AS char(4)) + '01HABCDEA0');
SET @pac2 = SCOPE_IDENTITY();
-- El primer lunes local con al menos tres dias de anticipacion y el siguiente, a las 9:00 locales xd
DECLARE @dl date = DATEADD(day, 3, CAST(dbo.fn_hora_local(@ref3) AS date));
WHILE dbo.fn_dia_semana_iso(@dl) <> 1 SET @dl = DATEADD(day, 1, @dl);
DECLARE @i1 datetime2(3) = dbo.fn_utc_desde_local(DATEADD(hour, 9, CAST(@dl AS datetime2(3))));
DECLARE @i2 datetime2(3) = dbo.fn_utc_desde_local(DATEADD(hour, 9, CAST(DATEADD(day, 7, @dl) AS datetime2(3))));
INSERT INTO #ctx (k, v) VALUES ('e3', CAST(@e3 AS nvarchar(10))), ('d3', CAST(@d3 AS nvarchar(10))), ('pac', CAST(@pac AS nvarchar(10))), ('pac2', CAST(@pac2 AS nvarchar(10))),
    ('i1', CONVERT(nvarchar(30), @i1, 121)), ('i2', CONVERT(nvarchar(30), @i2, 121)), ('ref3', CONVERT(nvarchar(30), @ref3, 121));
SET @sql = N'INSERT INTO #s_book EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = {pac}, @id_doctor = {d3}, @id_especialidad = {e3}, @fecha_inicio_utc = ''{i1}'', @fecha_referencia = ''{ref3}'';';
EXEC #esperar N'CA-05: se agenda una cita de la especialidad nueva al precio de 600.00', @sql, 0;
SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {e3}, @precio = 810.00;';
EXEC #esperar N'CA-05: el administrador cambia el precio de la especialidad a 810.00', @sql, 0;
SET @sql = N'INSERT INTO #s_book EXEC dbo.usp_agendar_cita_con_referencia @id_paciente = {pac2}, @id_doctor = {d3}, @id_especialidad = {e3}, @fecha_inicio_utc = ''{i2}'', @fecha_referencia = ''{ref3}'';';
EXEC #esperar N'CA-05: se agenda otra cita despues del cambio de precio', @sql, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #s_book) = 2
                AND EXISTS (SELECT 1 FROM #s_book AS b JOIN dbo.cita AS c ON c.folio = b.folio WHERE c.id_paciente = @pac AND c.precio = 600.00 AND b.precio = 600.00)
                AND EXISTS (SELECT 1 FROM #s_book AS b JOIN dbo.cita AS c ON c.folio = b.folio WHERE c.id_paciente = @pac2 AND c.precio = 810.00 AND b.precio = 810.00) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: la cita anterior conserva 600.00 y la agendada despues del cambio toma 810.00', @ok, N'los precios de las citas no coinciden';
-- El doctor de esta corrida se apaga al final para que la limpieza de la siguiente pueda desactivar la especialidad xd
UPDATE dbo.doctor SET activo = 0 WHERE id_doctor IN (SELECT id_empleado FROM dbo.empleado WHERE apellido_paterno LIKE N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'%');

-- ===== D-104: desactivar una especialidad con un servicio que tiene otras especialidades solo retira esa liga; reactivar un servicio pide una liga activa xd
-- Diecisiete especialidades nuevas (A a Q) con codigos propios; las que quedan activas las desactiva la corrida siguiente xd
DECLARE @k104 TABLE (n tinyint NOT NULL PRIMARY KEY, cod char(3) NOT NULL);
DECLARE @n104 tinyint = 1, @cod104 char(3);
WHILE @n104 <= 17
BEGIN
    SET @cod104 = 'T' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
    IF NOT EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @cod104) AND NOT EXISTS (SELECT 1 FROM @k104 WHERE cod = @cod104)
    BEGIN
        INSERT INTO @k104 (n, cod) VALUES (@n104, @cod104);
        SET @n104 += 1;
    END;
END;
INSERT INTO #ctx (k, v) SELECT 'ck' + CAST(n AS varchar(2)), cod FROM @k104;
DECLARE @nm104 tinyint = 1;
WHILE @nm104 <= 17
BEGIN
    SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}D104' + CHAR(64 + @nm104)
             + N''', @codigo = ''{ck' + CAST(@nm104 AS varchar(2)) + N'}'', @precio = 500.00;';
    EXEC #esperar N'D-104: se crea una especialidad de prueba', @sql, 0;
    INSERT INTO #ctx (k, v) SELECT 'z' + CHAR(64 + @nm104), CAST(id_especialidad AS nvarchar(10)) FROM dbo.especialidad WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D104' + CHAR(64 + @nm104);
    SET @nm104 += 1;
END;
-- Servicio 1: ligado a A y B; desactivar A solo retira su liga
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D1'', @precio = 120.00, @ambito = ''specialty'', @ids_especialidad = N''[{zA},{zB}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a dos especialidades', @sql, 0;
DECLARE @sv1 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D1');
INSERT INTO #ctx (k, v) VALUES ('sv1', CAST(@sv1 AS nvarchar(10)));
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zA}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva una especialidad cuyo servicio tiene otra especialidad activa', @sql, 0;
DECLARE @xA smallint = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zA'), @xB smallint = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zB');
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad WHERE id_especialidad = @xA AND activo = 0)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv1 AND id_especialidad = @xA AND activo = 0 AND fecha_retiro IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv1 AND id_especialidad = @xB AND activo = 1 AND fecha_retiro IS NULL)
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sv1) = 2
                AND EXISTS (SELECT 1 FROM dbo.servicio WHERE id_servicio = @sv1 AND activo = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'D-104: la liga de A queda retirada con fecha_retiro, la de B vigente, nada se borra y el servicio sigue activo', @ok, N'las ligas no coinciden';
-- Servicio 2: ligado solo a C; desactivar C se rechaza y no escribe nada
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D2'', @precio = 130.00, @ambito = ''specialty'', @ids_especialidad = N''[{zC}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado solo a C', @sql, 0;
EXEC #foto 'f104a';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zC}, @activo = 0;';
EXEC #esperar N'D-104: una especialidad cuyo servicio activo no tiene otra liga no se desactiva (51044)', @sql, 51044, N'servicios activos';
EXEC #igual N'D-104: ese rechazo no escribio nada', 'f104a';
INSERT INTO #ctx (k, v) SELECT 'sv2', CAST(id_servicio AS nvarchar(10)) FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D2';
-- El servicio 2 se desactiva: asi el rechazo del servicio 3 lo decide solo el servicio 3 y no el 2 (que tambien bloquea a C)
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv2}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva el servicio ligado solo a C', @sql, 0;
-- Servicio 3: ligado a C y D, con D inactiva (se apaga a mano: por el procedimiento su liga se retiraria); desactivar C se rechaza
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D3'', @precio = 140.00, @ambito = ''specialty'', @ids_especialidad = N''[{zC},{zD}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a C y D', @sql, 0;
DECLARE @sv3 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D3');
INSERT INTO #ctx (k, v) VALUES ('sv3', CAST(@sv3 AS nvarchar(10)));
UPDATE dbo.especialidad SET activo = 0 WHERE id_especialidad = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zD');
EXEC #foto 'f104b';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zC}, @activo = 0;';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS es JOIN dbo.servicio AS s ON s.id_servicio = es.id_servicio
                                WHERE es.id_especialidad = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zC') AND es.activo = 1 AND s.activo = 1 AND s.id_servicio <> @sv3) THEN 1 ELSE 0 END;
EXEC #verificar N'D-104: el servicio 3 es el unico servicio activo ligado a C, asi que decide el rechazo', @ok, N'otro servicio activo tambien bloquea a C';
EXEC #esperar N'D-104: si la otra liga apunta a una especialidad inactiva, C tampoco se desactiva (51044)', @sql, 51044, N'servicios activos';
EXEC #igual N'D-104: ese rechazo tampoco escribio nada', 'f104b';
UPDATE dbo.especialidad SET activo = 1 WHERE id_especialidad = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zD');
-- Reactivacion: el servicio 3 se desactiva, D se desactiva (ya sin servicios activos) y reactivar el servicio recupera solo la liga de C
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv3}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva el servicio ligado a C y D', @sql, 0;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zD}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva D (su unico servicio esta inactivo)', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv3}, @activo = 1;';
EXEC #esperar N'D-104: reactivar un servicio con una liga a una especialidad activa y otra a una inactiva se acepta', @sql, 0;
DECLARE @xC smallint = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zC'), @xD smallint = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zD');
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.servicio WHERE id_servicio = @sv3 AND activo = 1)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv3 AND id_especialidad = @xC AND activo = 1 AND fecha_retiro IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv3 AND id_especialidad = @xD AND activo = 0 AND fecha_retiro IS NOT NULL)
                AND (SELECT COUNT(*) FROM dbo.especialidad_servicio WHERE id_servicio = @sv3) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'D-104: solo la liga de la especialidad activa queda vigente; la de la inactiva queda retirada', @ok, N'las ligas no coinciden';
-- Servicio 4: ligado a E y F, ambas inactivas al reactivarlo; se rechaza y no escribe nada
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D4'', @precio = 150.00, @ambito = ''specialty'', @ids_especialidad = N''[{zE},{zF}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a E y F', @sql, 0;
DECLARE @sv4 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D4');
INSERT INTO #ctx (k, v) VALUES ('sv4', CAST(@sv4 AS nvarchar(10)));
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv4}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva el servicio ligado a E y F', @sql, 0;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zE}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva E', @sql, 0;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zF}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva F', @sql, 0;
EXEC #foto 'f104c';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv4}, @activo = 1;';
EXEC #esperar N'D-104: reactivar un servicio con todas sus ligas en especialidades inactivas se rechaza (51045)', @sql, 51045, N'inactiva';
EXEC #igual N'D-104: ese rechazo no escribio nada', 'f104c';

-- Reactivar con la lista omitida y con la lista indicada igual es equivalente (revision de Codex): G activa, H e I inactivas
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D5'', @precio = 160.00, @ambito = ''specialty'', @ids_especialidad = N''[{zG},{zH}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a G y H', @sql, 0;
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D6'', @precio = 170.00, @ambito = ''specialty'', @ids_especialidad = N''[{zG},{zI}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a G e I', @sql, 0;
DECLARE @sv5 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D5');
DECLARE @sv6 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D6');
INSERT INTO #ctx (k, v) VALUES ('sv5', CAST(@sv5 AS nvarchar(10))), ('sv6', CAST(@sv6 AS nvarchar(10)));
DECLARE @xG smallint = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zG'), @xH smallint = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zH'), @xI smallint = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zI');
INSERT INTO #ctx (k, v) VALUES ('lGH', N'[' + CAST(CASE WHEN @xG < @xH THEN @xG ELSE @xH END AS nvarchar(5)) + N',' + CAST(CASE WHEN @xG < @xH THEN @xH ELSE @xG END AS nvarchar(5)) + N']');
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv5}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva el servicio 5', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv6}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva el servicio 6', @sql, 0;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zH}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva H', @sql, 0;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zI}, @activo = 0;';
EXEC #esperar N'D-104: se desactiva I', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv5}, @activo = 1, @ids_especialidad = N''{lGH}'';';
EXEC #esperar N'D-104: reactivar con la lista indicada igual a la vigente se acepta (G activa, H inactiva)', @sql, 0;
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv6}, @activo = 1;';
EXEC #esperar N'D-104: reactivar con la lista omitida se acepta (G activa, I inactiva)', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.servicio WHERE id_servicio = @sv5 AND activo = 1)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv5 AND id_especialidad = @xG AND activo = 1 AND fecha_retiro IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv5 AND id_especialidad = @xH AND activo = 0 AND fecha_retiro IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.servicio WHERE id_servicio = @sv6 AND activo = 1)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv6 AND id_especialidad = @xG AND activo = 1 AND fecha_retiro IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv6 AND id_especialidad = @xI AND activo = 0 AND fecha_retiro IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-104: la reactivacion con lista indicada y con lista omitida deja lo mismo (una liga vigente, la de la inactiva retirada)', @ok, N'los resultados no coinciden';
EXEC #foto 'f104d';
SET @sql = N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {sv6}, @ids_especialidad = N''{lGH}'';';
EXEC #esperar N'D-104: agregar una especialidad inactiva nueva sigue rechazandose (51045)', @sql, 51045, N'inactiva';
EXEC #igual N'D-104: ese rechazo no escribio nada', 'f104d';

-- Reservas pagadas por realizarse: solo cuenta el laboratorio congelado (revision de Codex). J y K con el servicio 7; L y M con el servicio 8
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D7'', @precio = 180.00, @ambito = ''specialty'', @ids_especialidad = N''[{zJ},{zK}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a J y K', @sql, 0;
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D8'', @precio = 190.00, @ambito = ''specialty'', @ids_especialidad = N''[{zL},{zM}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a L y M', @sql, 0;
DECLARE @sv7 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D7');
DECLARE @sv8 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D8');
DECLARE @st104 datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 12, SYSUTCDATETIME()) AS date) AS datetime2(3))), @rs104 int;
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva) VALUES ('RSV-' + CAST(@run AS varchar(4)) + '-71', 'online', @pac, @cta);
SET @rs104 = SCOPE_IDENTITY();
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, precio_unitario, fecha_inicio_programado, fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado)
VALUES (@sv7, N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D7', @rs104, 180.00, @st104, DATEADD(minute, 60, @st104), (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        N'Laboratorio de PruebaCat' + CAST(@run AS nvarchar(4)) + N'D104K');
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva) VALUES ('RSV-' + CAST(@run AS varchar(4)) + '-72', 'online', @pac, @cta);
SET @rs104 = SCOPE_IDENTITY();
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, precio_unitario, fecha_inicio_programado, fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado)
VALUES (@sv8, N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D8', @rs104, 190.00, @st104, DATEADD(minute, 60, @st104), (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        N'Laboratorio de PruebaCat' + CAST(@run AS nvarchar(4)) + N'D104L');
EXEC #foto 'f104e';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zL}, @activo = 0;';
EXEC #esperar N'D-104: una reserva pagada en el laboratorio de L bloquea desactivar L (51044)', @sql, 51044, N'pagados por realizarse';
EXEC #igual N'D-104: ese rechazo no escribio nada', 'f104e';
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zM}, @activo = 0;';
EXEC #esperar N'D-104: esa reserva en el laboratorio de L no bloquea desactivar M', @sql, 0;
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zJ}, @activo = 0;';
EXEC #esperar N'D-104: una reserva solo en el laboratorio de K no bloquea desactivar J', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv7 AND id_especialidad = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zJ') AND activo = 0 AND fecha_retiro IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv7 AND id_especialidad = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zK') AND activo = 1 AND fecha_retiro IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-104: la liga de J queda retirada y la de K vigente', @ok, N'las ligas no coinciden';

-- Nombre congelado huerfano: la especialidad del laboratorio de la reserva se renombro, y la reserva sigue protegiendo a las especialidades con
-- liga vigente al servicio (N y O con el servicio 9). Una reserva en el laboratorio de Servicios generales no protege a ninguna (P y Q, servicio 10) xd
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D9'', @precio = 200.00, @ambito = ''specialty'', @ids_especialidad = N''[{zN},{zO}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a N y O', @sql, 0;
SET @sql = N'INSERT INTO #s_svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = ''{adm}'', @nombre = N''{pref}D10'', @precio = 210.00, @ambito = ''specialty'', @ids_especialidad = N''[{zP},{zQ}]'';';
EXEC #esperar N'D-104: se crea un servicio ligado a P y Q', @sql, 0;
DECLARE @sv9 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D9');
DECLARE @sv10 smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D10');
-- Revision 2026-12-06 (019): una especialidad con compras vivas en su laboratorio ya no se renombra (51045), porque la llegada compara el nombre
-- vigente con el congelado; el nombre huerfano se obtiene renombrando N antes de sembrar la reserva con el nombre anterior xd
SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zN}, @nombre = N''{pref}D104Nren'';';
EXEC #esperar N'D-104: se renombra N; la reserva sembrada despues con su nombre anterior queda con un laboratorio congelado que ya no es de ninguna especialidad', @sql, 0;
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva) VALUES ('RSV-' + CAST(@run AS varchar(4)) + '-73', 'online', @pac, @cta);
SET @rs104 = SCOPE_IDENTITY();
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, precio_unitario, fecha_inicio_programado, fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado)
VALUES (@sv9, N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D9', @rs104, 200.00, @st104, DATEADD(minute, 60, @st104), (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        N'Laboratorio de PruebaCat' + CAST(@run AS nvarchar(4)) + N'D104N');
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva) VALUES ('RSV-' + CAST(@run AS varchar(4)) + '-74', 'online', @pac, @cta);
SET @rs104 = SCOPE_IDENTITY();
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, precio_unitario, fecha_inicio_programado, fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado)
VALUES (@sv10, N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'D10', @rs104, 210.00, @st104, DATEADD(minute, 60, @st104), (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        N'Laboratorio de Servicios generales');
EXEC #foto 'f104f';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zO}, @activo = 0;';
EXEC #esperar N'D-104: el nombre congelado huerfano sigue bloqueando a O, con liga vigente al servicio (51044)', @sql, 51044, N'pagados por realizarse';
EXEC #igual N'D-104: ese rechazo no escribio nada', 'f104f';
SET @sql = N'EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zN}, @activo = 0;';
EXEC #esperar N'D-104: y bloquea a N, la especialidad renombrada (51044)', @sql, 51044, N'pagados por realizarse';
EXEC #igual N'D-104: ese rechazo tampoco escribio nada', 'f104f';
SET @sql = N'INSERT INTO #s_esp3 EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zP}, @activo = 0;';
EXEC #esperar N'D-104: una reserva en el laboratorio de Servicios generales no bloquea desactivar P', @sql, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv10 AND id_especialidad = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zP') AND activo = 0 AND fecha_retiro IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio WHERE id_servicio = @sv10 AND id_especialidad = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zQ') AND activo = 1 AND fecha_retiro IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-104: la liga de P queda retirada y la de Q vigente', @ok, N'las ligas no coinciden';

-- Revision de Codex (ronda 2): el nombre anterior de N sigue congelado en la reserva por realizarse del servicio 9, asi que no se da a otra
-- especialidad (ni al crearla ni al renombrarla) y N tampoco vuelve a el mientras la reserva siga; un cambio solo de mayusculas de L conserva su
-- laboratorio y su reserva. Quitar una especialidad del servicio 9 tambien se rechaza por el nombre huerfano, igual que la desactivacion xd
EXEC #foto 'f104g';
DECLARE @cod104r char(3) = 'T' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @cod104r) SET @cod104r = 'T' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
SET @sql = N'EXEC dbo.usp_crear_especialidad @identificador_administrador = ''{adm}'', @nombre = N''{pref}D104N'', @codigo = ''' + @cod104r + N''', @precio = 500.00;';
EXEC #esperar N'D-104: no se crea una especialidad con el nombre anterior de N mientras su reserva siga por realizarse (51043)', @sql, 51043, N'pagados por realizarse';
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zQ}, @nombre = N''{pref}D104N'';';
EXEC #esperar N'D-104: ni se renombra otra especialidad (Q) con ese nombre (51043)', @sql, 51043, N'pagados por realizarse';
SET @sql = N'EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zN}, @nombre = N''{pref}D104N'';';
EXEC #esperar N'D-104: N tampoco vuelve a su nombre anterior mientras la reserva siga (51043)', @sql, 51043, N'pagados por realizarse';
SET @sql = N'DECLARE @l nvarchar(20) = N''['' + CAST({zN} AS nvarchar(5)) + N'']''; EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = ' + CAST(@sv9 AS nvarchar(5)) + N', @ids_especialidad = @l;';
EXEC #esperar N'D-104: quitar O del servicio 9 se rechaza por el nombre huerfano, igual que su desactivacion (51045)', @sql, 51045, N'que se quita';
EXEC #igual N'D-104: esos cuatro rechazos no escribieron nada', 'f104g';
SET @sql = N'INSERT INTO #s_esp5 EXEC dbo.usp_editar_especialidad @identificador_administrador = ''{adm}'', @id_especialidad = {zL}, @nombre = N''{pref}d104l'';';
EXEC #esperar N'D-104: un cambio solo de mayusculas de L se acepta aunque su laboratorio tenga una reserva por realizarse', @sql, 0;
-- L es ademas la ultima liga elegible del servicio 8 (M se retiro), asi que su baja se rechaza por esa otra razon; se comprueba directamente que
-- la reserva sigue reconociendo el laboratorio de L con la misma comparacion que usa la guarda xd
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss JOIN dbo.especialidad AS e ON e.id_especialidad = (SELECT CAST(v AS smallint) FROM #ctx WHERE k = 'zL')
                            WHERE ss.id_servicio = @sv8 AND ss.nombre_laboratorio_congelado = N'Laboratorio de ' + e.nombre
                              AND e.nombre COLLATE Latin1_General_BIN2 = (N'PruebaCat' + CAST(@run AS nvarchar(4)) + N'd104l') COLLATE Latin1_General_BIN2) THEN 1 ELSE 0 END;
EXEC #verificar N'D-104: tras el cambio de mayusculas la reserva sigue siendo del laboratorio de L', @ok, N'la reserva ya no reconoce el laboratorio de L';
-- Una edicion que no toca ligas, ambito ni estado no escribe ligas: el precio del servicio 7 cambia y sus ligas (J retirada, K vigente) quedan igual xd
DECLARE @ligas7 int = (SELECT CHECKSUM_AGG(CHECKSUM(id_especialidad, activo, fecha_retiro)) FROM dbo.especialidad_servicio WHERE id_servicio = @sv7);
SET @sql = N'INSERT INTO #s_svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = ' + CAST(@sv7 AS nvarchar(5)) + N', @precio = 185.00;';
EXEC #esperar N'D-104: una edicion solo de precio del servicio 7', @sql, 0;
SET @ok = CASE WHEN (SELECT CHECKSUM_AGG(CHECKSUM(id_especialidad, activo, fecha_retiro)) FROM dbo.especialidad_servicio WHERE id_servicio = @sv7) = @ligas7
                AND (SELECT precio FROM dbo.servicio WHERE id_servicio = @sv7) = 185.00 THEN 1 ELSE 0 END;
EXEC #verificar N'D-104: la edicion solo de precio no toco las ligas', @ok, N'las ligas cambiaron';


-- Revision de Codex de PR #7: fn_texto_limpio con 4000 caracteres conserva el texto (el centinela ya no se trunca) xd
SET @ok = CASE WHEN dbo.fn_texto_limpio(REPLICATE(N' ', 3997) + N'abc') = N'abc'
                AND dbo.fn_texto_limpio(N'abc' + REPLICATE(N' ', 3997)) = N'abc'
                AND dbo.fn_texto_limpio(NCHAR(9) + REPLICATE(N'a', 3998) + NCHAR(10)) = REPLICATE(N'a', 3998)
                AND LEN(dbo.fn_texto_limpio(N' ' + REPLICATE(N'b', 3998) + N' ')) = 3998
                AND dbo.fn_texto_limpio(REPLICATE(N' ', 4000)) = N'' THEN 1 ELSE 0 END;
EXEC #verificar N'fn_texto_limpio recorta bien un texto de 4000 caracteres con blancos al inicio o al final', @ok, N'el recorte de 4000 caracteres no coincide';

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
