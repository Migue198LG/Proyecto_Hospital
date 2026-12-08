/*
  prueba_servicios.sql xd
  Prueba autocontenida de 019_servicios.sql (carril servicios-a; esquema, funciones compartidas, catalogo, compra en linea y lecturas del paciente, M6;
  llegada con tecnico, barrido de realizacion y resultado simulado, D-84, D-48), de su conexion en 026_integracion_servicios.sql y de los retiros de
  036_retirar_pago_posterior_servicio_personalizado.sql (D-119, D-123, D-128: sin pago posterior, incidencias de servicio, servicio personalizado, regla
  de noche ni horario al llegar), con fechas fijas en UTC (nunca el reloj de pared para una regla de tiempo) xd
  Crea sus propias filas con un numero de corrida nuevo, asi que se puede correr varias veces; no borra filas ni desactiva disparadores xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_servicios.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema xd
  Los numeros de error salen de la tabla #cod; si el integrador los mueve solo cambia esa tabla. El usuario de la aplicacion se busca como miembro
  de rol_portal_paciente; si no existe es una falla xd
*/
-- Guardia: nunca en la base de presentacion ni en las del sistema; sin -d la conexion cae en master y se rechaza xd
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
CREATE TABLE #ctx (k varchar(40) NOT NULL PRIMARY KEY, v int NULL);
CREATE TABLE #cod (nombre varchar(40) NOT NULL PRIMARY KEY, numero int NOT NULL);
INSERT INTO #cod (nombre, numero) VALUES
    ('VALIDATION_ERROR', 51009), ('AGENDA_BUSY', 51010), ('PATIENT_INACTIVE', 51007), ('GUARDIAN_REQUIRED', 51015), ('IMMUTABLE_RECORD', 51039),
    ('SPECIALTY_IN_USE', 51044), ('SERVICE_RULE', 51045), ('ADMIN_ACTOR', 51040), ('RECEPTION_ACTOR', 51016),
    ('NOT_BOOKABLE', 51160), ('START_RULE', 51161), ('KEY_REUSED', 51162), ('ACCOUNT_UNAUTHORIZED', 51163), ('ADULT_NO_ACCOUNT', 51164),
    ('PURCHASE_NOT_FOUND', 51165), ('RESULT_NOT_AVAILABLE', 51166), ('NOT_COLLECTED', 51167), ('CHECKIN_DONE', 51168),
    ('CHECKIN_STATE', 51169), ('CHECKIN_WINDOW', 51170), ('CHECKIN_NO_SLOT', 51171), ('TECHNICIAN', 51172),
    ('INTERNAL_LOCK', 50022);
INSERT INTO #ctx (k, v) VALUES ('run', ABS(CHECKSUM(NEWID())) % 90000 + 10000);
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
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 150));
    EXEC #verificar @caso, @ok, @det;
END;
GO
-- Ejecuta una sentencia como dbo y compara el error esperado (0 = exito); si se espera exito y falla, el mensaje queda en el detalle xd
CREATE PROCEDURE #ejecutar @caso nvarchar(250), @sql nvarchar(max), @esperado int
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
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO
-- Ejecuta una sentencia como el usuario de la aplicacion (el de #cfg) y compara el error esperado (0 = exito) xd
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
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO
-- Fotografia de lo que un rechazo no debe tocar: huella SHA-256 del contenido exacto de las tablas de servicios xd
CREATE PROCEDURE #huella @h varchar(400) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @h = CONCAT(
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.reserva_servicio ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), '/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.solicitud_servicio ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), '/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.bitacora_solicitud_servicio ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), '/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.evento_proveedor_pago ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), '/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.pago_en_linea ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), '/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.llegada ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2), '/',
        CONVERT(varchar(64), HASHBYTES('SHA2_256', CAST((SELECT * FROM dbo.resultado_servicio ORDER BY 1 FOR XML RAW, BINARY BASE64) AS nvarchar(max))), 2));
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

-- Cobra una solicitud en caja como dbo (fixture): una venta finalizada con su linea; todo servicio se paga antes de realizarse (D-83, D-119) xd
CREATE PROCEDURE #pagar @sol int, @cajero int, @fecha datetime2(3)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @v int, @nf int = NEXT VALUE FOR dbo.seq_folio_recibo_venta, @pac int, @precio decimal(12,2);
    SELECT @pac = r.id_paciente, @precio = ss.precio_unitario FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    WHERE ss.id_solicitud_servicio = @sol;
    INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_paciente, estado, monto_total, fecha_finalizacion, fecha_creacion)
    VALUES ('VTA-2027-' + RIGHT('000000' + CAST(@nf AS varchar(6)), 6), @cajero, @pac, 'finalized', @precio, @fecha, DATEADD(minute, -1, @fecha));
    SET @v = SCOPE_IDENTITY();
    INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
    SELECT @v, 1, id_servicio, id_solicitud_servicio, 1, precio_unitario FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @sol;
END;
GO

-- Usuario de la aplicacion y actores de la semilla xd
INSERT INTO #cfg (usuario)
SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id
JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id
WHERE r.name = N'rol_portal_paciente' ORDER BY dp.name;
INSERT INTO #ctx (k, v)
SELECT 'recep', id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'
UNION ALL SELECT 'cajero', id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001'
UNION ALL SELECT 'tec_gen', MIN(t.id_tecnico) FROM dbo.tecnico AS t JOIN dbo.empleado AS e ON e.id_empleado = t.id_tecnico WHERE t.id_especialidad IS NULL AND e.activo = 1
UNION ALL SELECT 'pac', MIN(p.id_paciente) FROM dbo.paciente AS p WHERE p.activo = 1 AND p.id_cuenta_usuario IS NOT NULL AND dbo.fn_edad_paciente(p.fecha_nacimiento, '20270101') >= 18;
GO

-- ============================================================ xd
-- Etapa 1. Esquema y retiros de 036 (D-119, D-123, D-128) xd
-- ============================================================ xd
DECLARE @ok bit;
SET @ok = CASE WHEN COL_LENGTH('dbo.reserva_servicio', 'clave_registro') IS NOT NULL AND (SELECT COUNT(*) FROM dbo.turno) = 3
                AND COLUMNPROPERTY(OBJECT_ID('dbo.solicitud_servicio'), 'fecha_inicio_programado', 'AllowsNull') = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Esquema: existen la clave de registro de la compra y los tres turnos', @ok, N'falta un objeto';
SET @ok = CASE WHEN COL_LENGTH('dbo.servicio', 'se_paga_antes') IS NULL AND COL_LENGTH('dbo.servicio', 'es_personalizado') IS NULL
                AND COL_LENGTH('dbo.solicitud_servicio', 'descripcion_personalizada') IS NULL AND COL_LENGTH('dbo.solicitud_servicio', 'motivo_personalizado') IS NULL
                AND COL_LENGTH('dbo.turno', 'caja_vende_servicios') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'036 (D-119, D-123, D-128): ya no existen la bandera de pago posterior, la marca de personalizado, sus dos columnas de la solicitud ni la marca de caja del turno', @ok, N'queda una columna retirada';
SET @ok = CASE WHEN OBJECT_ID('dbo.incidencia_servicio_sin_pagar', 'U') IS NULL AND OBJECT_ID('dbo.trg_incidencia_servicio_sin_pagar_transiciones') IS NULL
                AND OBJECT_ID('dbo.usp_registrar_incidencias_sin_pago_con_referencia') IS NULL AND OBJECT_ID('dbo.usp_revisar_incidencia_servicio') IS NULL
                AND OBJECT_ID('dbo.usp_revisar_incidencia_servicio_con_referencia') IS NULL AND OBJECT_ID('dbo.vw_admin_incidencias_servicio') IS NULL
                AND OBJECT_ID('dbo.fn_momento_incidencia_sin_pago') IS NULL AND OBJECT_ID('dbo.fn_horario_al_llegar') IS NULL AND OBJECT_ID('dbo.fn_turno_de_instante') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'036: ya no existen la tabla de incidencias de servicio, su disparador, su registro, su revision, su vista ni las funciones de momento, horario al llegar y turno de instante', @ok, N'queda un objeto retirado';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_servicio_personalizado')
                AND NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name IN (N'ck_servicio_personalizado_paga_antes', N'ck_servicio_personalizado_no_en_linea', N'ck_turno_caja_noche', N'ck_solicitud_servicio_sin_horario_por_realizar'))
                AND NOT EXISTS (SELECT 1 FROM sys.default_constraints WHERE name IN (N'df_servicio_es_personalizado', N'df_servicio_se_paga_antes', N'df_turno_caja_vende_servicios'))
                AND NOT EXISTS (SELECT 1 FROM sys.sql_modules WHERE definition LIKE N'%incidencia[_]servicio[_]sin[_]pagar%' OR definition LIKE N'%es[_]personalizado%' OR definition LIKE N'%se[_]paga[_]antes%'
                                   OR definition LIKE N'%descripcion[_]personalizada%' OR definition LIKE N'%motivo[_]personalizado%' OR definition LIKE N'%caja[_]vende[_]servicios%'
                                   OR definition LIKE N'%fn[_]turno[_]de[_]instante%') THEN 1 ELSE 0 END;
EXEC #verificar N'036: ninguna restriccion, indice ni valor por omision retirado sigue vivo y ningun modulo nombra lo retirado', @ok, N'queda algo retirado';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.servicio WHERE nombre = N'Servicio personalizado') AND NOT EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE name = N'Servicio personalizado')
                AND COL_LENGTH('dbo.vw_admin_servicios', 'isCustom') IS NULL AND COL_LENGTH('dbo.vw_admin_servicios', 'payBeforeService') IS NULL
                AND COL_LENGTH('dbo.vw_caja_lineas_por_cobrar', 'payBefore') IS NULL AND COL_LENGTH('dbo.vw_caja_lineas_por_cobrar', 'incidentState') IS NULL
                AND COL_LENGTH('dbo.vw_caja_lineas_por_cobrar', 'mandatory') IS NULL AND COL_LENGTH('dbo.vw_caja_compras_por_cobrar', 'mandatoryCount') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'036: ningun servicio se llama Servicio personalizado y las vistas de catalogo y de caja ya no traen isCustom, payBeforeService, payBefore, incidentState ni mandatory', @ok, N'columnas de vista retiradas';
GO
EXEC #ejecutar N'E3: un estado desconocido de la solicitud se rechaza (547)', N'UPDATE TOP (1) dbo.solicitud_servicio SET estado_cumplimiento = ''canceled'' WHERE estado_cumplimiento = ''to_perform'';', 547;
EXEC #ejecutar N'E4: un horario parcial se rechaza (547)', N'UPDATE TOP (1) dbo.solicitud_servicio SET id_turno_programado = NULL WHERE estado_cumplimiento = ''to_perform'' AND fecha_inicio_programado IS NOT NULL;', 547;
EXEC #ejecutar N'036 (D-83): una solicitud por realizar sin horario se rechaza (547): toda solicitud tiene su horario completo', N'UPDATE TOP (1) dbo.solicitud_servicio SET fecha_inicio_programado = NULL, fecha_fin_programado = NULL, id_turno_programado = NULL WHERE estado_cumplimiento = ''to_perform'' AND fecha_inicio_programado IS NOT NULL;', 547;
EXEC #ejecutar N'E4: un Realizado sin horario se rechaza (547)', N'UPDATE TOP (1) dbo.solicitud_servicio SET fecha_inicio_programado = NULL, fecha_fin_programado = NULL, id_turno_programado = NULL WHERE estado_cumplimiento = ''performed'';', 547;
GO
-- E3 y E7 aceptan sus casos nuevos; todo dentro de una transaccion que se deshace xd
DECLARE @n int = 0, @msg nvarchar(2048) = N'';
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE TOP (1) dbo.solicitud_servicio SET estado_cumplimiento = 'pending_collection' WHERE estado_cumplimiento = 'to_perform' AND fecha_inicio_programado IS NOT NULL;
    INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, tipo_actor) SELECT TOP (1) id_solicitud_servicio, 'payment', NULL, 'paid', 'system' FROM dbo.solicitud_servicio;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SET @n = ERROR_NUMBER(); SET @msg = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;
EXEC #comparar N'E3 y E7: se aceptan pending_collection y el aspecto payment', @n, @msg, 0;
GO

-- Fixture: un servicio Realizado sin resultado todavia, de una reserva del hospital; lo usan las lecturas y el resultado xd
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @recep int = (SELECT v FROM #ctx WHERE k = 'recep');
DECLARE @tec int = (SELECT v FROM #ctx WHERE k = 'tec_gen'), @r int, @f varchar(20), @s int;
DECLARE @ini datetime2(3) = dbo.fn_utc_desde_local('2027-03-01T10:00:00');
EXEC #mk_reserva 'cashier', @pac, @recep, '2027-02-28T10:00:00', @r OUTPUT, @f OUTPUT;
EXEC #mk_sol @r, N'Química sanguínea', 'performed', @ini, @tec, @recep, '2027-03-01T17:30:00', '2027-02-28T10:00:00', @s OUTPUT;
INSERT INTO #ctx (k, v) VALUES ('e8_sol', @s);
GO

-- ============================================================ xd
-- Etapa 1. Funciones compartidas xd
-- ============================================================ xd
DECLARE @ok bit;
SET @ok = CASE WHEN dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-10T10:00:00')) = 1 AND dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-10T13:00:00')) = 1
                AND dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-10T13:30:00')) IS NULL AND dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-10T20:00:00')) = 2
                AND dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-10T20:30:00')) IS NULL AND dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-10T21:00:00')) = 3
                AND dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-10T23:30:00')) = 3 AND dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-11T06:00:00')) = 3
                AND dbo.fn_turno_servicio(dbo.fn_utc_desde_local('2027-03-11T06:30:00')) IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'fn_turno_servicio: 10:00 y 13:00 manana, 20:00 tarde, 21:00, 23:30 y 06:00 noche; 13:30, 20:30 (P-24) y 06:30 (RN-47) sin turno', @ok, N'turno incorrecto';
SET @ok = CASE WHEN dbo.fn_primer_inicio_servicio('2027-03-10T16:00:00.000') = '2027-03-10T16:30:00.000'
                AND dbo.fn_primer_inicio_servicio('2027-03-10T15:59:59.999') = '2027-03-10T16:00:00.000'
                AND dbo.fn_primer_inicio_servicio('2027-03-10T16:00:00.001') = '2027-03-10T16:30:00.000' THEN 1 ELSE 0 END;
EXEC #verificar N'fn_primer_inicio_servicio: estrictamente posterior (PROVISIONAL A-1)', @ok, N'inicio incorrecto';
DECLARE @gen smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Química sanguínea');
DECLARE @esp smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Electrocardiograma');
DECLARE @car smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR');
DECLARE @der smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'DER');
SET @ok = CASE WHEN dbo.fn_laboratorio_servicio(@gen, NULL) = N'Laboratorio de Servicios generales' AND dbo.fn_laboratorio_servicio(@gen, @car) IS NULL
                AND dbo.fn_laboratorio_servicio(@esp, @car) = N'Laboratorio de ' + (SELECT nombre FROM dbo.especialidad WHERE id_especialidad = @car)
                AND dbo.fn_laboratorio_servicio(@esp, @der) IS NULL AND dbo.fn_laboratorio_servicio(@esp, NULL) IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'fn_laboratorio_servicio (D-96): general sin especialidad; de especialidad solo con una especialidad ligada', @ok, N'laboratorio incorrecto';
-- Pago derivado: una reserva en linea pagada de la semilla, una cobrada en caja y una solicitud sin pagar (el fixture) xd
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
                            CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS p WHERE r.canal_reserva = 'online' AND p.pagada = 1 AND p.canal_pago = 'online' AND p.id_venta IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.linea_venta AS lv CROSS APPLY dbo.fn_pago_solicitud(lv.id_solicitud_servicio) AS p WHERE p.pagada = 1 AND p.canal_pago = 'cashier' AND p.id_venta = lv.id_venta)
                AND (SELECT pagada FROM dbo.fn_pago_solicitud((SELECT v FROM #ctx WHERE k = 'e8_sol'))) = 0
                AND (SELECT COUNT(*) FROM dbo.fn_pago_solicitud(-1)) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'fn_pago_solicitud: pagada en linea, cobrada en caja con su venta, sin pagar, y siempre una fila', @ok, N'pago derivado incorrecto';
GO

-- ============================================================ xd
-- Huella: la fotografia de lo que un rechazo no debe tocar xd
-- ============================================================ xd
DECLARE @h1 varchar(400), @h2 varchar(400);
EXEC #huella @h1 OUTPUT;
-- Autoprueba de la huella: una mutacion dentro de una transaccion que se deshace la cambia, y al deshacerla vuelve a ser igual xd
BEGIN TRANSACTION;
UPDATE TOP (1) dbo.reserva_servicio SET fecha_creacion = DATEADD(millisecond, 3, fecha_creacion);
EXEC #huella @h2 OUTPUT;
ROLLBACK TRANSACTION;
DECLARE @okc2 bit = CASE WHEN @h1 <> @h2 THEN 1 ELSE 0 END;
EXEC #verificar N'Huella: una fila cambiada la cambia', @okc2, N'la huella no vio el cambio';
EXEC #huella @h2 OUTPUT;
DECLARE @okc3 bit = CASE WHEN @h1 = @h2 THEN 1 ELSE 0 END;
EXEC #verificar N'Huella: tras deshacer vuelve a ser igual', @okc3, N'la huella no volvio';
GO

-- ============================================================ xd
-- Etapa 1. Catalogo (sin bandera de pago posterior ni servicio personalizado, D-119, D-123) y las guardas con pending_collection (H3) xd
-- ============================================================ xd
CREATE TABLE #svc5 (id smallint, nombre nvarchar(80), precio decimal(12,2), ambito varchar(10), ids_especialidad nvarchar(200));
CREATE TABLE #svc7 (id smallint, nombre nvarchar(80), precio decimal(12,2), ambito varchar(10), ids_especialidad nvarchar(200), en_linea bit, activo bit);
CREATE TABLE #esp (id smallint, nombre nvarchar(80), codigo char(3), precio decimal(12,2), activo bit);
GO
DECLARE @run int = (SELECT v FROM #ctx WHERE k = 'run'), @ok bit, @nom nvarchar(80), @id smallint;
SET @nom = CONCAT(N'PruebaServ', @run, N' Gen');
INSERT INTO #svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = 'ADM-00001', @nombre = @nom, @precio = 120.00, @ambito = 'general', @reservable_en_linea = 1;
SET @id = (SELECT id FROM #svc5 WHERE nombre = @nom);
INSERT INTO #ctx (k, v) VALUES ('svc_gen', @id);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_admin_servicios WHERE serviceId = @id AND price = 120.00 AND scope = 'general' AND onlineBookable = 1 AND active = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Catalogo: usp_crear_servicio crea el servicio y vw_admin_servicios lo muestra sin la bandera ni isCustom', @ok, N'servicio no guardado';
INSERT INTO #svc7 EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @id, @precio = 125.00;
SET @ok = CASE WHEN (SELECT precio FROM dbo.servicio WHERE id_servicio = @id) = 125.00 THEN 1 ELSE 0 END;
EXEC #verificar N'Catalogo: usp_editar_servicio cambia el precio', @ok, N'precio sin cambio';
GO
DECLARE @id smallint = (SELECT v FROM #ctx WHERE k = 'svc_gen'), @sql nvarchar(max);
SET @sql = CONCAT(N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''ADM-00001'', @id_servicio = ', @id, N', @se_paga_antes = 1;');
EXEC #ejecutar N'036: usp_editar_servicio ya no tiene el parametro de la bandera de pago posterior (8145)', @sql, 8145;
SET @sql = N'EXEC dbo.usp_crear_servicio @identificador_administrador = ''ADM-00001'', @nombre = N''x'', @precio = 1.00, @ambito = ''general'', @es_personalizado = 0;';
EXEC #ejecutar N'036: usp_crear_servicio ya no tiene el parametro del servicio personalizado (8145)', @sql, 8145;
GO
-- Guardas: una especialidad nueva con un servicio inactivo ligado y una compra pendiente de cobro o un servicio pagado por realizar en su laboratorio xd
DECLARE @run int = (SELECT v FROM #ctx WHERE k = 'run'), @nom nvarchar(80), @cod varchar(3), @e smallint, @sv smallint, @lista nvarchar(20);
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @recep int = (SELECT v FROM #ctx WHERE k = 'recep'), @r int, @f varchar(20), @s int;
DECLARE @k int = 1;
WHILE @k <= 2
BEGIN
    SET @nom = CONCAT(N'PruebaServEsp', @run, N'-', @k);
    -- Codigo de tres letras unico de la corrida (dos intentos con letras derivadas del numero) xd
    SET @cod = CHAR(65 + (@run + @k * 7) % 26) + CHAR(65 + (@run / 26 + @k) % 26) + CHAR(65 + (@run / 676 + @k * 3) % 26);
    WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @cod) SET @cod = CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
    INSERT INTO #esp EXEC dbo.usp_crear_especialidad @identificador_administrador = 'ADM-00001', @nombre = @nom, @codigo = @cod, @precio = 500.00;
    SET @e = (SELECT id FROM #esp WHERE nombre = @nom);
    SET @lista = CONCAT(N'[', @e, N']');
    INSERT INTO #svc5 EXEC dbo.usp_crear_servicio @identificador_administrador = 'ADM-00001', @nombre = @nom, @precio = 200.00, @ambito = 'specialty', @ids_especialidad = @lista;
    SET @sv = (SELECT id FROM #svc5 WHERE nombre = @nom);
    INSERT INTO #ctx (k, v) VALUES (CONCAT('g_esp', @k), @e), (CONCAT('g_svc', @k), @sv);
    EXEC #mk_reserva 'cashier', @pac, @recep, '2027-05-01T12:00:00', @r OUTPUT, @f OUTPUT;
    IF @k = 1
        EXEC #mk_sol @r, @nom, 'pending_collection', '2027-05-10T16:00:00', NULL, NULL, NULL, '2027-05-01T12:00:00', @s OUTPUT;
    ELSE
        EXEC #mk_sol @r, @nom, 'to_perform', '2027-05-10T17:00:00', NULL, NULL, NULL, '2027-05-01T12:00:00', @s OUTPUT;
    INSERT INTO #ctx (k, v) VALUES (CONCAT('g_sol', @k), @s);
    SET @k += 1;
END;
GO
DECLARE @sql nvarchar(max), @ok bit, @sv1 smallint = (SELECT v FROM #ctx WHERE k = 'g_svc1'), @e1 smallint = (SELECT v FROM #ctx WHERE k = 'g_esp1'), @e2 smallint = (SELECT v FROM #ctx WHERE k = 'g_esp2');
DECLARE @sv2 smallint = (SELECT v FROM #ctx WHERE k = 'g_svc2');
SET @sql = CONCAT(N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''ADM-00001'', @id_servicio = ', @sv1, N', @ambito = ''general'';');
EXEC #ejecutar N'H3: con una compra pendiente de cobro vigente el servicio no cambia de ambito (51045)', @sql, 51045;
SET @sql = CONCAT(N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''ADM-00001'', @id_servicio = ', @sv1, N', @activo = 0;');
EXEC #ejecutar N'Fixture: el servicio de la primera especialidad se desactiva', @sql, 0;
SET @sql = CONCAT(N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''ADM-00001'', @id_servicio = ', @sv2, N', @activo = 0;');
EXEC #ejecutar N'Fixture: el servicio de la segunda especialidad se desactiva', @sql, 0;
DECLARE @h1 varchar(400), @h2 varchar(400);
EXEC #huella @h1 OUTPUT;
SET @sql = CONCAT(N'EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''ADM-00001'', @id_especialidad = ', @e1, N', @activo = 0, @fecha_referencia = ''2027-05-10T16:15:00'';');
EXEC #ejecutar N'H3: una compra pendiente de cobro hasta inicio + 15 inclusive protege su laboratorio (51044)', @sql, 51044;
SET @sql = CONCAT(N'EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''ADM-00001'', @id_especialidad = ', @e2, N', @activo = 0, @fecha_referencia = ''2027-05-10T17:15:00'';');
EXEC #ejecutar N'H3: un servicio pagado por realizar protege su laboratorio hasta inicio + 15 inclusive (51044)', @sql, 51044;
EXEC #huella @h2 OUTPUT;
DECLARE @okc4 bit = CASE WHEN @h1 = @h2 THEN 1 ELSE 0 END;
EXEC #verificar N'H3: los dos rechazos no escriben nada (huella igual)', @okc4, N'la huella cambio';
SET @sql = CONCAT(N'EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''ADM-00001'', @id_especialidad = ', @e1, N', @activo = 0, @fecha_referencia = ''2027-05-10T16:15:00.001'';');
EXEC #ejecutar N'H3 (revision 2026-12-06, D-109): una compra pendiente de cobro vencida sigue protegiendo su laboratorio (51044)', @sql, 51044;
SET @sql = CONCAT(N'EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = ''ADM-00001'', @id_especialidad = ', @e1, N', @activo = 0, @fecha_referencia = ''2030-01-01T00:00:00'';');
EXEC #ejecutar N'H3 (D-109): la compra pendiente nunca vence; meses despues sigue protegiendo (51044)', @sql, 51044;
-- La especialidad de la prueba queda inactiva como antes, ahora como dbo, para no cambiar las cuentas de especialidades activas de otras pruebas xd
UPDATE dbo.especialidad SET activo = 0 WHERE id_especialidad = @e1;
SET @ok = CASE WHEN (SELECT activo FROM dbo.especialidad WHERE id_especialidad = @e1) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'H3: la especialidad de la prueba queda inactiva al final', @ok, N'sigue activa';
GO

-- ============================================================ xd
-- Etapa 2. Catalogo en linea y horarios (D-83, D-96, RN-48) xd
-- ============================================================ xd
DECLARE @ok bit;
DECLARE @car smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR');
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_servicios_en_linea WHERE name = N'Electrocardiograma' AND specialtyId = @car AND laboratory = N'Laboratorio de ' + (SELECT nombre FROM dbo.especialidad WHERE id_especialidad = @car))
                AND (SELECT COUNT(*) FROM dbo.vw_servicios_en_linea WHERE name = N'Química sanguínea' AND specialtyId IS NULL AND laboratory = N'Laboratorio de Servicios generales') = 1
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_servicios_en_linea WHERE name IN (N'Crioterapia', N'Servicio personalizado'))
                AND NOT EXISTS (SELECT 1 FROM dbo.servicio WHERE nombre = N'Servicio personalizado') THEN 1 ELSE 0 END;
EXEC #verificar N'M6: el catalogo en linea da un laboratorio por especialidad ligada, uno general y omite el inactivo; ningun servicio se llama Servicio personalizado (D-123)', @ok, N'catalogo incorrecto';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.fn_horarios_servicio('2027-03-10', '2027-03-01T12:00:00')) = 45
                AND NOT EXISTS (SELECT 1 FROM dbo.fn_horarios_servicio('2027-03-10', '2027-03-01T12:00:00') WHERE startAt IN (dbo.fn_utc_desde_local('2027-03-10T13:30:00'), dbo.fn_utc_desde_local('2027-03-10T20:30:00'), dbo.fn_utc_desde_local('2027-03-10T06:30:00')))
                AND (SELECT MIN(startAt) FROM dbo.fn_horarios_servicio('2027-03-10', dbo.fn_utc_desde_local('2027-03-10T10:00:00'))) = dbo.fn_utc_desde_local('2027-03-10T10:30:00')
                AND NOT EXISTS (SELECT 1 FROM dbo.fn_horarios_servicio('2027-06-11', '2027-03-10T12:00:00')) THEN 1 ELSE 0 END;
EXEC #verificar N'M6: 45 horarios en un dia (sin 06:30, 13:30 ni 20:30), desde el siguiente espacio y no mas alla de tres meses', @ok, N'horarios incorrectos';
GO

-- ============================================================ xd
-- Etapa 2. Compra en linea pagada en el mismo paso (D-83, D-38, D-50) xd
-- ============================================================ xd
CREATE TABLE #compra (outcome varchar(12), folio varchar(20), paidAt datetime2(3), total decimal(12,2), transactionId varchar(60), alreadyProcessed bit,
                      requestId int, service nvarchar(80), laboratory nvarchar(100), startAt datetime2(3), endAt datetime2(3), shift nvarchar(30), price decimal(12,2));
GO
CREATE PROCEDURE #comprar @caso nvarchar(250), @pac int, @cta int, @lineas nvarchar(max), @clave uniqueidentifier, @res varchar(10), @ref datetime2(3), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #compra;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #compra EXEC dbo.usp_comprar_servicios_en_linea_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @lineas = @lineas,
                 @clave_idempotencia = @clave, @resultado_simulado = @res, @fecha_referencia = @ref;
        ELSE
            EXEC dbo.usp_comprar_servicios_en_linea_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @lineas = @lineas,
                 @clave_idempotencia = @clave, @resultado_simulado = @res, @fecha_referencia = @ref;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER(); SET @msg = ERROR_MESSAGE();
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO
INSERT INTO #ctx (k, v) SELECT 'pac_cta', id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = (SELECT v FROM #ctx WHERE k = 'pac');
INSERT INTO #ctx (k, v) SELECT TOP (1) 'otra_cta', p.id_cuenta_usuario FROM dbo.paciente AS p
WHERE p.id_cuenta_usuario IS NOT NULL AND p.id_paciente <> (SELECT v FROM #ctx WHERE k = 'pac')
  AND NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor WHERE pt.id_paciente = (SELECT v FROM #ctx WHERE k = 'pac') AND t.id_cuenta_usuario = p.id_cuenta_usuario)
ORDER BY p.id_paciente;
-- Un menor con tutor de vinculo activo y cuenta del tutor (la semilla tiene a Mateo con Lucia) xd
INSERT INTO #ctx (k, v) SELECT TOP (1) 'menor', pt.id_paciente FROM dbo.paciente_tutor AS pt JOIN dbo.paciente AS p ON p.id_paciente = pt.id_paciente JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
WHERE pt.activo = 1 AND p.activo = 1 AND t.id_cuenta_usuario IS NOT NULL AND dbo.fn_edad_paciente(p.fecha_nacimiento, '20270301') < 18 ORDER BY pt.id_paciente;
INSERT INTO #ctx (k, v) SELECT TOP (1) 'tutor_cta', t.id_cuenta_usuario FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
WHERE pt.id_paciente = (SELECT v FROM #ctx WHERE k = 'menor') AND pt.activo = 1 ORDER BY pt.id_paciente_tutor;
GO
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @cta int = (SELECT v FROM #ctx WHERE k = 'pac_cta'), @otra int = (SELECT v FROM #ctx WHERE k = 'otra_cta');
DECLARE @car smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'CAR'), @der smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'DER');
DECLARE @qs smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Química sanguínea'), @ecg smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Electrocardiograma');
DECLARE @crio smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Crioterapia');
DECLARE @ref datetime2(3) = '2027-03-01T18:00:00', @h1 varchar(400), @h2 varchar(400), @l nvarchar(max);
-- Claves de la corrida: la prueba se puede volver a correr sobre la misma base sin repetir una compra guardada xd
DECLARE @pfx varchar(24) = '6f1c1d2e-' + RIGHT('0000' + CAST((SELECT v FROM #ctx WHERE k = 'run') AS varchar(5)), 4) + '-4000-8000-';
DECLARE @k2 uniqueidentifier = CAST(@pfx + '000000000002' AS uniqueidentifier), @k3 uniqueidentifier = CAST(@pfx + '000000000003' AS uniqueidentifier),
        @k4 uniqueidentifier = CAST(@pfx + '000000000004' AS uniqueidentifier);
EXEC #huella @h1 OUTPUT;
EXEC #comprar N'Compra: lineas que no son JSON (51009)', @pac, @cta, N'no es json', '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51009;
EXEC #comprar N'Compra: arreglo vacio (51009)', @pac, @cta, N'[]', '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51009;
SET @l = N'[' + REPLICATE(CONCAT(N'{"idServicio":', @qs, N',"inicio":"2027-03-10T16:30:00Z"},'), 10) + CONCAT(N'{"idServicio":', @qs, N',"inicio":"2027-03-10T17:30:00Z"}]');
EXEC #comprar N'Compra: mas de 10 lineas (51009)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51009;
EXEC #comprar N'Compra: linea sin idServicio (51009)', @pac, @cta, N'[{"inicio":"2027-03-10T16:30:00Z"}]', '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51009;
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-10T16:30:00"}]');
EXEC #comprar N'Compra: inicio sin zona horaria (51009)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51009;
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-10T16:15:00Z"}]');
EXEC #comprar N'Compra: inicio fuera de la rejilla (51009)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51009;
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-10T16:30:00Z"},{"idServicio":', @qs, N',"inicio":"2027-03-10T10:30:00-06:00"}]');
EXEC #comprar N'Compra: el mismo servicio en el mismo inicio con otra zona (51009)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51009;
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-10T16:30:00Z"}]');
EXEC #comprar N'Compra: una cuenta que no ve al paciente (51082)', @pac, @otra, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51082;
SET @l = CONCAT(N'[{"idServicio":', @crio, N',"idEspecialidad":', @der, N',"inicio":"2027-03-10T16:30:00Z"}]');
EXEC #comprar N'Compra: un servicio inactivo (51160)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51160;
SET @l = CONCAT(N'[{"idServicio":', @ecg, N',"idEspecialidad":', @der, N',"inicio":"2027-03-10T16:30:00Z"}]');
EXEC #comprar N'Compra: una especialidad que no ofrece el servicio (D-96, 51160)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51160;
SET @l = CONCAT(N'[{"idServicio":', @ecg, N',"inicio":"2027-03-10T16:30:00Z"}]');
EXEC #comprar N'Compra: un servicio de especialidad sin especialidad elegida (51160)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51160;
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"idEspecialidad":', @car, N',"inicio":"2027-03-10T16:30:00Z"}]');
EXEC #comprar N'Compra: un servicio general con especialidad (51160)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51160;
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-01T18:00:00Z"}]');
EXEC #comprar N'Compra: el espacio de la referencia ya no se ofrece (estrictamente posterior, 51161)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51161;
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-06-02T16:00:00Z"}]');
EXEC #comprar N'Compra: mas alla de tres meses (51161)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51161;
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-10T13:30:00-06:00"}]');
EXEC #comprar N'Compra: 13:30 abarca dos turnos (PROVISIONAL P-24, 51161)', @pac, @cta, @l, '6f1c1d2e-0000-4000-8000-000000000001', 'approved', @ref, 51161;
-- Revision 2026-12-06: el total que vio la pantalla se compara con el precio vivo (51028) y la envoltura lo exige (51009); ninguno escribe nada xd
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-10T10:30:00-06:00"}]');
DECLARE @nt int = 0, @mt nvarchar(2048) = N'';
BEGIN TRY
    EXEC dbo.usp_comprar_servicios_en_linea_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @lineas = @l, @clave_idempotencia = '6f1c1d2e-0000-4000-8000-000000000002',
         @resultado_simulado = 'approved', @fecha_referencia = @ref, @total_esperado = 1.00;
END TRY
BEGIN CATCH
    SET @nt = ERROR_NUMBER(); SET @mt = ERROR_MESSAGE();
END CATCH;
EXEC #comparar N'Compra: un total distinto del de la pantalla (51028)', @nt, @mt, 51028;
SET @nt = 0; SET @mt = N'';
BEGIN TRY
    EXEC dbo.usp_comprar_servicios_en_linea @id_paciente = @pac, @id_cuenta_actor = @cta, @lineas = @l, @clave_idempotencia = '6f1c1d2e-0000-4000-8000-000000000003';
END TRY
BEGIN CATCH
    SET @nt = ERROR_NUMBER(); SET @mt = ERROR_MESSAGE();
END CATCH;
EXEC #comparar N'Compra: la envoltura sin el total de la pantalla (51009)', @nt, @mt, 51009;
EXEC #huella @h2 OUTPUT;
DECLARE @okh bit = CASE WHEN @h1 = @h2 THEN 1 ELSE 0 END;
EXEC #verificar N'Compra: ninguno de los rechazos escribe nada, ni el evento (huella igual)', @okh, N'la huella cambio';
-- Aprobada: un servicio general de dia y uno de especialidad de noche (todo servicio se reserva y se paga a cualquier hora, D-83, D-128) xd
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-10T10:30:00-06:00"},{"idServicio":', @ecg, N',"idEspecialidad":', @car, N',"inicio":"2027-03-11T03:00:00Z"}]');
EXEC #comprar N'Compra: aprobada con dos lineas (una de noche)', @pac, @cta, @l, @k2, 'approved', @ref, 0;
DECLARE @folio varchar(20) = (SELECT TOP (1) folio FROM #compra), @r int;
SELECT @r = id_reserva_servicio FROM dbo.reserva_servicio WHERE folio = @folio;
INSERT INTO #ctx (k, v) VALUES ('m6_res', @r);
DECLARE @ok bit = CASE WHEN (SELECT COUNT(*) FROM #compra WHERE outcome = 'matched' AND alreadyProcessed = 0 AND total = 770.00) = 2
                AND EXISTS (SELECT 1 FROM dbo.reserva_servicio WHERE id_reserva_servicio = @r AND canal_reserva = 'online' AND id_paciente = @pac AND id_cuenta_reserva = @cta AND fecha_creacion = @ref)
                AND (SELECT COUNT(*) FROM dbo.solicitud_servicio WHERE id_reserva_servicio = @r AND estado_cumplimiento = 'to_perform') = 2
                AND EXISTS (SELECT 1 FROM dbo.solicitud_servicio WHERE id_reserva_servicio = @r AND id_servicio = @qs AND fecha_inicio_programado = '2027-03-10T16:30:00' AND id_turno_programado = 1
                            AND nombre_laboratorio_congelado = N'Laboratorio de Servicios generales' AND precio_unitario = 320.00)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_servicio WHERE id_reserva_servicio = @r AND id_servicio = @ecg AND id_turno_programado = 3
                            AND nombre_laboratorio_congelado = N'Laboratorio de ' + (SELECT nombre FROM dbo.especialidad WHERE id_especialidad = @car))
                AND EXISTS (SELECT 1 FROM dbo.pago_en_linea AS p JOIN dbo.evento_proveedor_pago AS e ON e.id_evento_proveedor_pago = p.id_evento_proveedor_pago
                            WHERE p.id_reserva_servicio = @r AND p.monto = 770.00 AND e.resultado_coincidencia = 'matched' AND e.clave_deduplicacion = 'SRV:' + LOWER(CONVERT(char(36), @k2)))
                AND (SELECT COUNT(*) FROM dbo.bitacora_solicitud_servicio AS b JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = b.id_solicitud_servicio
                     WHERE ss.id_reserva_servicio = @r AND b.aspecto = 'request' AND b.tipo_actor = 'patient' AND b.id_cuenta_actor = @cta) = 2
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS p WHERE ss.id_reserva_servicio = @r AND (p.pagada = 0 OR p.canal_pago <> 'online'))
                THEN 1 ELSE 0 END;
EXEC #verificar N'Compra (D-83, RN-33): una reserva en linea, dos solicitudes por realizar con nombre, precio, turno y laboratorio congelados, un pago verificado y su bitacora', @ok, N'compra incorrecta';
EXEC #huella @h1 OUTPUT;
EXEC #comprar N'Compra: la misma clave con el mismo contenido devuelve lo guardado', @pac, @cta, @l, @k2, 'approved', '2027-03-02T00:00:00', 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #compra WHERE alreadyProcessed = 1 AND folio = @folio) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Compra: la repeticion trae alreadyProcessed = 1 y el mismo folio', @ok, N'repeticion incorrecta';
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-10T17:30:00Z"}]');
EXEC #comprar N'Compra: la misma clave con otro contenido (51162)', @pac, @cta, @l, @k2, 'approved', @ref, 51162;
EXEC #huella @h2 OUTPUT;
SET @okh = CASE WHEN @h1 = @h2 THEN 1 ELSE 0 END;
EXEC #verificar N'Compra: la repeticion y la clave reusada no escriben nada (huella igual)', @okh, N'la huella cambio';
-- Rechazada (D-50): queda el evento y nada mas xd
DECLARE @res0 int = (SELECT COUNT(*) FROM dbo.reserva_servicio);
EXEC #comprar N'Compra: el pago rechazado no crea la compra', @pac, @cta, @l, @k3, 'declined', @ref, 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #compra WHERE outcome = 'declined' AND folio IS NULL) = 1 AND (SELECT COUNT(*) FROM dbo.reserva_servicio) = @res0
                AND EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE clave_deduplicacion = 'SRV:' + LOWER(CONVERT(char(36), @k3)) AND resultado_coincidencia = 'declined' AND fecha_verificacion IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Compra (D-50): el rechazo deja solo el evento, sin reserva ni pago', @ok, N'rechazo incorrecto';
-- El tutor compra para su menor (D-34, D-45) xd
DECLARE @menor int = (SELECT v FROM #ctx WHERE k = 'menor'), @tutor int = (SELECT v FROM #ctx WHERE k = 'tutor_cta');
SET @l = CONCAT(N'[{"idServicio":', @qs, N',"inicio":"2027-03-12T16:00:00Z"}]');
EXEC #comprar N'Compra: el tutor del vinculo activo compra para el menor', @menor, @tutor, @l, @k4, 'approved', @ref, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.reserva_servicio WHERE folio = (SELECT TOP (1) folio FROM #compra) AND id_paciente = @menor AND id_cuenta_reserva = @tutor) THEN 1 ELSE 0 END;
EXEC #verificar N'Compra: la reserva del menor queda a su nombre y la hace la cuenta del tutor', @ok, N'reserva incorrecta';
GO

-- ============================================================ xd
-- Etapa 2. Lecturas del paciente (pago derivado, estado efectivo, D-109) xd
-- ============================================================ xd
CREATE TABLE #lista (requestId int, folio varchar(20), service nvarchar(80), laboratory nvarchar(100), startAt datetime2(3), endAt datetime2(3), shift nvarchar(30),
                     state varchar(18), stateLabel nvarchar(30), collectionOverdue bit, technician nvarchar(200), arrivedAt datetime2(3), outcomeAt datetime2(3), paid bit,
                     paymentChannel varchar(10), paidAt datetime2(3), price decimal(12,2), bookingChannel varchar(10), purchasedAt datetime2(3), resultAvailable bit);
GO
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @cta int = (SELECT v FROM #ctx WHERE k = 'pac_cta'), @r int = (SELECT v FROM #ctx WHERE k = 'm6_res'), @ok bit;
DECLARE @g1 int = (SELECT v FROM #ctx WHERE k = 'g_sol1'), @h1 varchar(400), @h2 varchar(400);
EXEC #huella @h1 OUTPUT;
INSERT INTO #lista EXEC dbo.usp_servicios_paciente_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @fecha_referencia = '2027-03-10T16:45:00';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #lista AS l JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = l.requestId
                     WHERE ss.id_reserva_servicio = @r AND l.state = 'to_perform' AND l.paid = 1 AND l.paymentChannel = 'online' AND l.bookingChannel = 'online') = 2
                AND EXISTS (SELECT 1 FROM #lista WHERE requestId = @g1 AND state = 'pending_collection' AND stateLabel = N'Pendiente de cobro' AND collectionOverdue = 0 AND paid = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'Lecturas: la compra en linea se lee pagada en linea y por realizar; la pendiente de cobro, sin pagar', @ok, N'lectura incorrecta';
DELETE FROM #lista;
INSERT INTO #lista EXEC dbo.usp_servicios_paciente_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @fecha_referencia = '2027-03-10T16:45:00.001';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #lista AS l JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = l.requestId
                            WHERE ss.id_reserva_servicio = @r AND ss.fecha_inicio_programado = '2027-03-10T16:30:00' AND l.state = 'no_show' AND l.stateLabel = N'No acudió') THEN 1 ELSE 0 END;
EXEC #verificar N'Lecturas (D-89): pasado inicio + 15 sin llegada se lee No acudio sin escribir', @ok, N'estado efectivo incorrecto';
DELETE FROM #lista;
INSERT INTO #lista EXEC dbo.usp_servicios_paciente_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @fecha_referencia = '2027-05-10T16:15:00.001';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #lista WHERE requestId = @g1 AND state = 'pending_collection' AND stateLabel = N'Cobro vencido' AND collectionOverdue = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Lecturas PROVISIONAL (D-109): una compra prepagada no cobrada pasado inicio + 15 sigue pendiente de cobro con la etiqueta Cobro vencido', @ok, N'etiqueta incorrecta';
EXEC #huella @h2 OUTPUT;
DECLARE @okh bit = CASE WHEN @h1 = @h2 THEN 1 ELSE 0 END;
EXEC #verificar N'Lecturas: leer no escribe (huella igual)', @okh, N'la huella cambio';
GO
CREATE TABLE #detalle (folio varchar(20), patientName nvarchar(200), purchasedAt datetime2(3), bookingChannel varchar(10), total decimal(12,2), transactionId varchar(60),
                       requestId int, service nvarchar(80), laboratory nvarchar(100), startAt datetime2(3), endAt datetime2(3), shift nvarchar(30), state varchar(18),
                       stateLabel nvarchar(30), collectionOverdue bit, paid bit, paymentChannel varchar(10), paidAt datetime2(3), price decimal(12,2));
CREATE TABLE #resultado (requestId int, folio varchar(20), service nvarchar(80), laboratory nvarchar(100), technician nvarchar(200), startAt datetime2(3), endAt datetime2(3),
                         arrivedAt datetime2(3), generatedAt datetime2(3), version smallint, summary nvarchar(500), isSimulated bit, reportReference nvarchar(260), chartData nvarchar(max));
GO
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @cta int = (SELECT v FROM #ctx WHERE k = 'pac_cta'), @r int = (SELECT v FROM #ctx WHERE k = 'm6_res'), @ok bit, @sql nvarchar(max);
DECLARE @folio varchar(20) = (SELECT folio FROM dbo.reserva_servicio WHERE id_reserva_servicio = @r);
INSERT INTO #detalle EXEC dbo.usp_compra_servicio_paciente_con_referencia @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cta, @fecha_referencia = '2027-03-02T00:00:00';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #detalle WHERE folio = @folio AND total = 770.00 AND transactionId LIKE 'SIM-SRV-%' AND bookingChannel = 'online' AND paid = 1) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Detalle: la compra trae su total, la transaccion simulada y sus dos solicitudes', @ok, N'detalle incorrecto';
DECLARE @ajeno varchar(20) = (SELECT TOP (1) folio FROM dbo.reserva_servicio WHERE id_paciente <> @pac AND id_paciente IS NOT NULL ORDER BY id_reserva_servicio);
SET @sql = CONCAT(N'EXEC dbo.usp_compra_servicio_paciente_con_referencia @folio = ''', @ajeno, N''', @id_paciente = ', @pac, N', @id_cuenta_actor = ', @cta, N';');
EXEC #ejecutar N'Detalle: un folio de otro paciente da el mismo error que uno inexistente (51165)', @sql, 51165;
-- Resultado: solo de un servicio propio y realizado con resultado; la version mas alta xd
DECLARE @e8 int = (SELECT v FROM #ctx WHERE k = 'e8_sol'), @una int = (SELECT MIN(ss.id_solicitud_servicio) FROM dbo.solicitud_servicio AS ss WHERE ss.id_reserva_servicio = @r);
SET @sql = CONCAT(N'EXEC dbo.usp_resultado_servicio_paciente_con_referencia @id_paciente = ', @pac, N', @id_cuenta_actor = ', @cta, N', @id_solicitud_servicio = ', @e8, N';');
EXEC #ejecutar N'Resultado: un realizado sin resultado todavia (51166)', @sql, 51166;
SET @sql = CONCAT(N'EXEC dbo.usp_resultado_servicio_paciente_con_referencia @id_paciente = ', @pac, N', @id_cuenta_actor = ', @cta, N', @id_solicitud_servicio = ', @una, N';');
EXEC #ejecutar N'Resultado: un servicio por realizar no tiene resultado (51166)', @sql, 51166;
DECLARE @otro int = (SELECT MIN(ss.id_solicitud_servicio) FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio WHERE r.id_paciente <> @pac);
SET @sql = CONCAT(N'EXEC dbo.usp_resultado_servicio_paciente_con_referencia @id_paciente = ', @pac, N', @id_cuenta_actor = ', @cta, N', @id_solicitud_servicio = ', @otro, N';');
EXEC #ejecutar N'Resultado: el servicio de otro paciente (51165)', @sql, 51165;
INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, resumen_resultado, es_simulado, tipo_genera, fecha_generacion) VALUES (@e8, 1, N'Resultado simulado v1', 1, 'system', '2027-03-01T17:30:00');
INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, resumen_resultado, es_simulado, tipo_genera, fecha_generacion) VALUES (@e8, 2, N'Resultado simulado v2', 1, 'system', '2027-03-02T17:30:00');
INSERT INTO #resultado EXEC dbo.usp_resultado_servicio_paciente_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @id_solicitud_servicio = @e8;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #resultado WHERE requestId = @e8 AND version = 2 AND summary = N'Resultado simulado v2' AND isSimulated = 1 AND technician IS NOT NULL) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Resultado: la persona de la reserva lee la version mas alta, con el tecnico', @ok, N'resultado incorrecto';
GO


-- ============================================================ xd
-- Etapa 3. Llegada con tecnico (D-84, D-83) xd
-- ============================================================ xd
CREATE TABLE #llegada (requestId int, folio varchar(20), customer nvarchar(200), service nvarchar(80), laboratory nvarchar(100), technician nvarchar(200),
                       startAt datetime2(3), endAt datetime2(3), arrivedAt datetime2(3));
GO
CREATE PROCEDURE #llegar @caso nvarchar(250), @sol int, @tec int, @doc varchar(10), @otro nvarchar(60), @tutor int, @ref datetime2(3), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @recep int = (SELECT v FROM #ctx WHERE k = 'recep');
    DELETE FROM #llegada;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #llegada EXEC dbo.usp_registrar_llegada_servicio_con_referencia @id_solicitud_servicio = @sol, @id_tecnico = @tec, @tipo_documento = @doc,
                 @documento_otro = @otro, @id_tutor = @tutor, @id_cuenta_recepcion = @recep, @fecha_referencia = @ref;
        ELSE
            EXEC dbo.usp_registrar_llegada_servicio_con_referencia @id_solicitud_servicio = @sol, @id_tecnico = @tec, @tipo_documento = @doc,
                 @documento_otro = @otro, @id_tutor = @tutor, @id_cuenta_recepcion = @recep, @fecha_referencia = @ref;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER(); SET @msg = ERROR_MESSAGE();
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO
-- Fixtures: S = 2027-07-05 10:00 local. Tecnicos de la semilla: Nutricion activo (EMP-00059) e inactivo (EMP-00060), Pediatria (EMP-00051), general (tec_gen) xd
INSERT INTO #ctx (k, v)
SELECT 'tec_nut', id_empleado FROM dbo.empleado WHERE numero_empleado = 'EMP-00059'
UNION ALL SELECT 'tec_nut_inactivo', id_empleado FROM dbo.empleado WHERE numero_empleado = 'EMP-00060'
UNION ALL SELECT 'tec_ped', id_empleado FROM dbo.empleado WHERE numero_empleado = 'EMP-00051'
UNION ALL SELECT TOP (1) 'tutor_id', pt.id_tutor FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = (SELECT v FROM #ctx WHERE k = 'menor') AND pt.activo = 1;
GO
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @recep int = (SELECT v FROM #ctx WHERE k = 'recep'), @caj int = (SELECT v FROM #ctx WHERE k = 'cajero');
DECLARE @menor int = (SELECT v FROM #ctx WHERE k = 'menor'), @tec int = (SELECT v FROM #ctx WHERE k = 'tec_gen');
DECLARE @S0 datetime2(3) = dbo.fn_utc_desde_local('2027-07-05T10:00:00'), @cre datetime2(3) = '2027-07-01T15:00:00', @r int, @f varchar(20), @s int;
EXEC #mk_reserva 'cashier', @pac, @recep, @cre, @r OUTPUT, @f OUTPUT;
EXEC #mk_sol @r, N'Antropometría completa', 'to_perform', @S0, NULL, NULL, NULL, @cre, @s OUTPUT;
EXEC #pagar @s, @caj, @cre;
INSERT INTO #ctx (k, v) VALUES ('l_antro', @s);
EXEC #mk_sol @r, N'Antropometría completa', 'pending_collection', '2027-07-05T19:00:00', NULL, NULL, NULL, @cre, @s OUTPUT;
INSERT INTO #ctx (k, v) VALUES ('l_pend', @s);
-- Mismo tecnico, horario que se traslapa (10:30 local) xd
EXEC #mk_sol @r, N'Bioimpedancia', 'to_perform', '2027-07-05T16:30:00', NULL, NULL, NULL, @cre, @s OUTPUT;
EXEC #pagar @s, @caj, @cre;
INSERT INTO #ctx (k, v) VALUES ('l_traslape', @s);
-- Sin llegada para el No acudio (12:00 local) xd
EXEC #mk_sol @r, N'Química sanguínea', 'to_perform', '2027-07-05T18:00:00', NULL, NULL, NULL, @cre, @s OUTPUT;
EXEC #pagar @s, @caj, @cre;
INSERT INTO #ctx (k, v) VALUES ('l_noshow', @s);
-- Un Realizado sin llegada (dato fuera de regla, solo para 51169) xd
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado, fecha_fin_programado, id_turno_programado,
                                    nombre_laboratorio_congelado, estado_cumplimiento, id_tecnico_realiza, fecha_asignacion_tecnico, id_cuenta_asigna_tecnico, fecha_desenlace, fecha_creacion)
SELECT id_servicio, nombre, @r, 1, precio, '2027-07-05T20:00:00', '2027-07-05T21:00:00', 2, N'Laboratorio de Servicios generales', 'performed', @tec, '2027-07-05T20:00:00', @recep, '2027-07-05T21:00:00', @cre
FROM dbo.servicio WHERE nombre = N'Química sanguínea';
INSERT INTO #ctx (k, v) VALUES ('l_hecho', SCOPE_IDENTITY());
-- Un servicio con la llegada ya registrada, pagado en caja; las lecturas lo ven Realizado al terminar su hora (D-89) xd
EXEC #mk_sol @r, N'Química sanguínea', 'arrival_registered', '2027-07-05T16:30:00', @tec, @recep, NULL, @cre, @s OUTPUT;
EXEC #pagar @s, @caj, @cre;
INSERT INTO #ctx (k, v) VALUES ('l_lee', @s);
-- Un menor (Pediatria) xd
EXEC #mk_reserva 'cashier', @menor, @recep, @cre, @r OUTPUT, @f OUTPUT;
EXEC #mk_sol @r, N'Vacunación infantil', 'to_perform', '2027-07-05T17:00:00', NULL, NULL, NULL, @cre, @s OUTPUT;
EXEC #pagar @s, @caj, @cre;
INSERT INTO #ctx (k, v) VALUES ('l_menor', @s);
GO
DECLARE @S0 datetime2(3) = dbo.fn_utc_desde_local('2027-07-05T10:00:00'), @h1 varchar(400), @h2 varchar(400);
DECLARE @antro int = (SELECT v FROM #ctx WHERE k = 'l_antro'), @pend int = (SELECT v FROM #ctx WHERE k = 'l_pend'), @hecho int = (SELECT v FROM #ctx WHERE k = 'l_hecho');
DECLARE @nut int = (SELECT v FROM #ctx WHERE k = 'tec_nut'), @nut0 int = (SELECT v FROM #ctx WHERE k = 'tec_nut_inactivo'), @gen int = (SELECT v FROM #ctx WHERE k = 'tec_gen');
DECLARE @menor_s int = (SELECT v FROM #ctx WHERE k = 'l_menor'), @ped int = (SELECT v FROM #ctx WHERE k = 'tec_ped'), @tutor int = (SELECT v FROM #ctx WHERE k = 'tutor_id');
EXEC #huella @h1 OUTPUT;
EXEC #llegar N'Llegada: pendiente de cobro se rechaza antes que todo (D-94 punto 3, 51167)', @pend, @nut, 'ine', NULL, NULL, '2027-07-05T19:00:00', 51167;
EXEC #llegar N'Llegada: 15 minutos y 1 ms antes del inicio (51170)', @antro, @nut, 'ine', NULL, NULL, '2027-07-05T15:44:59.999', 51170;
EXEC #llegar N'Llegada: inicio + 15 minutos y 1 ms, No acudio efectivo (51170)', @antro, @nut, 'ine', NULL, NULL, '2027-07-05T16:15:00.001', 51170;
EXEC #llegar N'Llegada: tecnico de otro laboratorio (D-84, 51172)', @antro, @gen, 'ine', NULL, NULL, @S0, 51172;
EXEC #llegar N'Llegada: tecnico inactivo de ese laboratorio (51172)', @antro, @nut0, 'ine', NULL, NULL, @S0, 51172;
EXEC #llegar N'Llegada: documento otro sin nombre (51009)', @antro, @nut, 'other', NULL, NULL, @S0, 51009;
EXEC #llegar N'Llegada: adulto con tutor (51009)', @antro, @nut, 'ine', NULL, @tutor, @S0, 51009;
EXEC #llegar N'Llegada: un Realizado no admite llegada (51169)', @hecho, @gen, 'ine', NULL, NULL, '2027-07-05T20:00:00', 51169;
EXEC #llegar N'Llegada: un menor sin su tutor (D-70, 51015)', @menor_s, @ped, 'ine', NULL, NULL, '2027-07-05T17:00:00', 51015;
EXEC #huella @h2 OUTPUT;
DECLARE @okh bit = CASE WHEN @h1 = @h2 THEN 1 ELSE 0 END;
EXEC #verificar N'Llegada: ninguno de los rechazos escribe nada (huella igual)', @okh, N'la huella cambio';
-- Se acepta a los 15 minutos antes exactos, ya pagado (todo servicio se paga antes de realizarse, D-83, D-119) xd
EXEC #llegar N'Llegada: un servicio pagado llega con su tecnico, en el limite inclusivo de 15 minutos antes', @antro, @nut, 'other', N'Licencia de conducir', NULL, '2027-07-05T15:45:00', 0;
DECLARE @ok bit = CASE WHEN EXISTS (SELECT 1 FROM #llegada WHERE requestId = @antro AND startAt = @S0 AND technician IS NOT NULL)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @antro AND estado_cumplimiento = 'arrival_registered' AND id_tecnico_realiza = @nut
                            AND fecha_asignacion_tecnico = '2027-07-05T15:45:00' AND id_cuenta_asigna_tecnico = (SELECT v FROM #ctx WHERE k = 'recep'))
                AND EXISTS (SELECT 1 FROM dbo.llegada WHERE id_solicitud_servicio = @antro AND tipo_documento_identidad = 'other' AND documento_identidad_otro = N'Licencia de conducir')
                AND EXISTS (SELECT 1 FROM dbo.bitacora_solicitud_servicio WHERE id_solicitud_servicio = @antro AND aspecto = 'fulfillment' AND valor_nuevo = 'arrival_registered' AND tipo_actor = 'receptionist')
                AND (SELECT pagada FROM dbo.fn_pago_solicitud(@antro)) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Llegada: queda Llegada registrada con el tecnico, la llegada, la bitacora y pagada', @ok, N'llegada incorrecta';
EXEC #llegar N'Llegada: una segunda llegada (51168)', @antro, @nut, 'ine', NULL, NULL, @S0, 51168;
DECLARE @tr int = (SELECT v FROM #ctx WHERE k = 'l_traslape');
EXEC #llegar N'Llegada: el mismo tecnico en un servicio que se traslapa (51172)', @tr, @nut, 'ine', NULL, NULL, '2027-07-05T16:30:00', 51172;
EXEC #llegar N'Llegada: el menor con el tutor de su vinculo activo', @menor_s, @ped, 'ine', NULL, @tutor, '2027-07-05T17:00:00', 0;
-- Se realiza al terminar su hora, para que otra corrida pueda usar el mismo tecnico a la misma hora xd
DECLARE @rm1 int, @rm2 int;
EXEC dbo.usp_realizar_servicios_con_referencia @fecha_referencia = '2027-07-05T18:00:00', @id_solicitud_servicio = @menor_s, @realizados = @rm1 OUTPUT, @no_acudio = @rm2 OUTPUT;
GO
-- ============================================================ xd
-- Etapa 3. Barrido de realizacion y resultado simulado (D-83, D-48) xd
-- ============================================================ xd
CREATE PROCEDURE #barrer @ref datetime2(3), @pac int, @hechos int OUTPUT, @na int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_realizar_servicios_con_referencia @fecha_referencia = @ref, @id_paciente = @pac, @realizados = @hechos OUTPUT, @no_acudio = @na OUTPUT;
END;
GO
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @antro int = (SELECT v FROM #ctx WHERE k = 'l_antro'), @noshow int = (SELECT v FROM #ctx WHERE k = 'l_noshow');
DECLARE @pend int = (SELECT v FROM #ctx WHERE k = 'l_pend'), @g1 int = (SELECT v FROM #ctx WHERE k = 'g_sol1');
DECLARE @hechos int, @na int, @ok bit;
-- Un instante antes del fin de la hora (10:59:59.999 local): nada se realiza xd
EXEC #barrer '2027-07-05T16:59:59.999', @pac, @hechos OUTPUT, @na OUTPUT;
SET @ok = CASE WHEN (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @antro) = 'arrival_registered'
                AND NOT EXISTS (SELECT 1 FROM dbo.resultado_servicio WHERE id_solicitud_servicio = @antro) THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido: antes del fin de la hora la llegada sigue registrada y sin resultado', @ok, N'realizado antes de tiempo';
-- Al fin de la hora: Realizado con su resultado simulado version 1, el desenlace en el fin de la hora y la bitacora del sistema xd
EXEC #barrer '2027-07-05T17:00:00', @pac, @hechos OUTPUT, @na OUTPUT;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @antro AND estado_cumplimiento = 'performed' AND fecha_desenlace = '2027-07-05T17:00:00')
                AND EXISTS (SELECT 1 FROM dbo.resultado_servicio WHERE id_solicitud_servicio = @antro AND numero_version = 1 AND es_simulado = 1 AND tipo_genera = 'system'
                            AND referencia_documento_informe LIKE N'informes/SRV-%-v1.pdf' AND ISJSON(datos_grafica) = 1 AND JSON_VALUE(datos_grafica, '$.simulado') = 'true')
                AND EXISTS (SELECT 1 FROM dbo.bitacora_solicitud_servicio WHERE id_solicitud_servicio = @antro AND valor_nuevo = 'performed' AND tipo_actor = 'system') THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido (D-48): Realizado al terminar la hora con su resultado (PDF y grafica simulados) y la bitacora del sistema', @ok, N'realizacion incorrecta';
-- No acudio: inicio + 15 exactos no; 1 ms despues si; nunca el pendiente de cobro xd
EXEC #barrer '2027-07-05T18:15:00', @pac, @hechos OUTPUT, @na OUTPUT;
SET @ok = CASE WHEN (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @noshow) = 'to_perform' THEN 1 ELSE 0 END;
EXEC #barrer '2027-07-05T18:15:00.001', @pac, @hechos OUTPUT, @na OUTPUT;
SET @ok = CASE WHEN @ok = 1 AND EXISTS (SELECT 1 FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @noshow AND estado_cumplimiento = 'no_show' AND fecha_desenlace = '2027-07-05T18:15:00.001')
                AND EXISTS (SELECT 1 FROM dbo.bitacora_solicitud_servicio WHERE id_solicitud_servicio = @noshow AND valor_nuevo = 'no_show' AND tipo_actor = 'system') THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido: No acudio solo pasado inicio + 15 (estricto), con su bitacora', @ok, N'No acudio incorrecto';
EXEC #barrer '2027-08-01T00:00:00', @pac, @hechos OUTPUT, @na OUTPUT;
SET @ok = CASE WHEN (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @pend) = 'pending_collection'
                AND (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @g1) = 'pending_collection' THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido: el pendiente de cobro vencido no llega a No acudio, queda con la etiqueta Cobro vencido', @ok, N'el barrido toco lo que no debia';
EXEC #barrer '2027-08-01T00:00:00', @pac, @hechos OUTPUT, @na OUTPUT;
SET @ok = CASE WHEN @hechos = 0 AND @na = 0 AND (SELECT COUNT(*) FROM dbo.resultado_servicio WHERE id_solicitud_servicio = @antro) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Barrido: es idempotente (otra corrida no cambia nada)', @ok, N'cambio de mas';
GO
-- Lecturas despues de realizar: el paciente lee su resultado; recepcion ve la etiqueta sin el resultado (RN-14) xd
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @cta int = (SELECT v FROM #ctx WHERE k = 'pac_cta'), @antro int = (SELECT v FROM #ctx WHERE k = 'l_antro'), @ok bit;
DELETE FROM #resultado;
INSERT INTO #resultado EXEC dbo.usp_resultado_servicio_paciente_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @id_solicitud_servicio = @antro;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #resultado WHERE requestId = @antro AND version = 1 AND isSimulated = 1 AND chartData IS NOT NULL AND reportReference IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Resultado: la persona lee el resultado simulado que dejo el barrido', @ok, N'sin resultado';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_servicios_recepcion('2027-07-05T20:00:00') WHERE requestId = @antro AND stateLabel = N'Realizado' AND paid = 1)
                AND NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.vw_servicios_recepcion')
                                AND (name LIKE '%result%' OR name LIKE '%summary%' OR name LIKE '%chart%' OR name LIKE '%report%' OR name LIKE '%diagn%'))
                AND NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('dbo.vw_tecnicos_laboratorio') AND name NOT IN ('technicianId', 'name', 'laboratory')) THEN 1 ELSE 0 END;
EXEC #verificar N'Recepcion (RN-14): un servicio pagado y realizado se ve Realizado y ninguna columna de resultado', @ok, N'lectura de recepcion incorrecta';
GO
-- El resultado se genera al leerlo si el barrido aun no corrio (D-89) xd
DECLARE @pac int = (SELECT v FROM #ctx WHERE k = 'pac'), @cta int = (SELECT v FROM #ctx WHERE k = 'pac_cta'), @c1 int = (SELECT v FROM #ctx WHERE k = 'l_lee'), @ok bit;
DELETE FROM #resultado;
INSERT INTO #resultado EXEC dbo.usp_resultado_servicio_paciente_con_referencia @id_paciente = @pac, @id_cuenta_actor = @cta, @id_solicitud_servicio = @c1, @fecha_referencia = '2027-07-05T17:30:00';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #resultado WHERE requestId = @c1 AND version = 1)
                AND (SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = @c1) = 'performed' THEN 1 ELSE 0 END;
EXEC #verificar N'Resultado (D-89): leerlo al terminar la hora lo genera', @ok, N'lectura sin barrido';
GO
-- usp_ejecutar_barridos (026) conserva su unico conjunto de tres columnas xd
CREATE TABLE #bar (expiredCount int, noShowCount int, completedRefunds int);
DECLARE @n int = 0, @msg nvarchar(2048) = N'';
BEGIN TRY
    INSERT INTO #bar (expiredCount, noShowCount, completedRefunds) EXEC dbo.usp_ejecutar_barridos;
END TRY
BEGIN CATCH
    SET @n = ERROR_NUMBER(); SET @msg = ERROR_MESSAGE();
END CATCH;
EXEC #comparar N'026: usp_ejecutar_barridos corre con el paso de servicios y devuelve sus tres columnas', @n, @msg, 0;
DECLARE @ok bit = CASE WHEN (SELECT COUNT(*) FROM #bar) = 1 AND OBJECT_DEFINITION(OBJECT_ID('dbo.usp_ejecutar_barridos')) LIKE N'%usp_realizar_servicios_con_referencia%' THEN 1 ELSE 0 END;
EXEC #verificar N'026: el barrido periodico incluye el de servicios', @ok, N'falta el paso';
GO

-- ============================================================ xd
-- Permisos (D-51) xd
-- ============================================================ xd
IF EXISTS (SELECT 1 FROM #cfg WHERE usuario IS NOT NULL)
BEGIN
    EXEC #como_app N'036: el registro de incidencias del sistema ya no existe (2812)', N'DECLARE @r int; EXEC dbo.usp_registrar_incidencias_sin_pago_con_referencia @fecha_referencia = ''2027-01-01'', @registradas = @r OUTPUT;', 2812;
    EXEC #como_app N'036: la revision de incidencias del administrador ya no existe (2812)', N'EXEC dbo.usp_revisar_incidencia_servicio @identificador_administrador = ''ADM-00001'', @id_incidencia = 1, @motivo = N''x'';', 2812;
    EXEC #como_app N'036: la vista de incidencias del administrador ya no existe (208)', N'SELECT COUNT(*) FROM dbo.vw_admin_incidencias_servicio;', 208;
    EXEC #como_app N'036: la tabla de incidencias de servicio ya no existe (208)', N'SELECT COUNT(*) FROM dbo.incidencia_servicio_sin_pagar;', 208;
    EXEC #como_app N'D-51: la aplicacion no lee las funciones internas (229)', N'SELECT * FROM dbo.fn_pago_solicitud(1);', 229;
    EXEC #como_app N'D-51: la aplicacion lee el catalogo en linea', N'SELECT COUNT(*) FROM dbo.vw_servicios_en_linea;', 0;
    EXEC #como_app N'D-51: la aplicacion lee los horarios por la envoltura', N'EXEC dbo.usp_horarios_servicio @fecha = ''2027-03-10'';', 0;
    EXEC #como_app N'D-51: la aplicacion no ejecuta la compra interna (229)', N'EXEC dbo.usp_comprar_servicios_en_linea_con_referencia @id_paciente = 1, @id_cuenta_actor = 1, @lineas = N''[]'', @clave_idempotencia = ''6f1c1d2e-0000-4000-8000-0000000000ff'';', 229;
    EXEC #como_app N'D-51: la aplicacion no lee fn_servicios_paciente (229)', N'SELECT COUNT(*) FROM dbo.fn_servicios_paciente(1, SYSUTCDATETIME());', 229;
    EXEC #como_app N'D-51: la envoltura de lectura revisa la cuenta (51082)', N'EXEC dbo.usp_servicios_paciente @id_paciente = 1, @id_cuenta_actor = -1;', 51082;
    EXEC #como_app N'D-51: la aplicacion no ejecuta la llegada interna (229)', N'EXEC dbo.usp_registrar_llegada_servicio_con_referencia @id_solicitud_servicio = 1, @id_tecnico = 1, @tipo_documento = ''ine'', @id_cuenta_recepcion = 1;', 229;
    EXEC #como_app N'D-51: la aplicacion no ejecuta el barrido de servicios (229)', N'EXEC dbo.usp_realizar_servicios_con_referencia;', 229;
    EXEC #como_app N'D-51: la envoltura de la llegada resuelve a la recepcionista (51016)', N'EXEC dbo.usp_registrar_llegada_servicio @id_solicitud_servicio = 1, @id_tecnico = 1, @tipo_documento = ''ine'', @identificador_recepcion = ''REC-99999'';', 51016;
    EXEC #como_app N'D-51: la aplicacion lee los servicios de recepcion y los tecnicos', N'SELECT COUNT(*) FROM dbo.vw_servicios_recepcion; SELECT COUNT(*) FROM dbo.vw_tecnicos_laboratorio;', 0;
    EXEC #como_app N'D-51: la aplicacion no cambia resultados (229)', N'UPDATE dbo.resultado_servicio SET resumen_resultado = N''x'' WHERE 1 = 0;', 229;
END
ELSE
    EXEC #verificar N'D-51: hay un usuario de la aplicacion en rol_portal_paciente para comprobar los permisos', 0, N'sin usuario de la aplicacion';
GO

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
