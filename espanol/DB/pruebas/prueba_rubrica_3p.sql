/*
  prueba_rubrica_3p.sql xd
  Prueba autocontenida de 038_rubrica_3p.sql (bloque de rubrica 3P): (a) la aplicacion ejecuta la bitacora del medico y no lee la vista ni la tabla; (b) la busqueda de
  recetas por medico sin acentos y usp_listar_recetas_doctor; (c) usp_emitir_ticket_paciente para recepcion y administracion; (e) usp_citas_por_nombre_medico con titulo,
  etiqueta del catalogo y pendientes vencidas; y usp_listar_reembolsos_paciente con estado efectivo, sin escribir y sin candado xd
  Las identidades de la aplicacion corren con EXECUTE AS USER del miembro de rol_portal_paciente, nunca como sa. Lo que necesita filas nuevas (una receta en curso,
  un reembolso en proceso) se hace dentro de una transaccion que se deshace: la prueba no deja filas xd
  Se puede correr dos veces. Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_rubrica_3p.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema xd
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
CREATE TABLE #ctx (k varchar(30) NOT NULL PRIMARY KEY, v nvarchar(200) NULL);
CREATE TABLE #tot (k varchar(30) NOT NULL PRIMARY KEY, v int NULL);
CREATE TABLE #r_doc (logId bigint, loggedAt datetime2(3), folio varchar(20), appointmentAt datetime2(3), status nvarchar(100), doctor nvarchar(200),
                     specialty nvarchar(100), cost decimal(12,2), patient nvarchar(300), diagnosis nvarchar(max));
CREATE TABLE #r_med (prescriptionFolio varchar(20), issuedAt datetime2(3), appointmentFolio varchar(20), patient nvarchar(180), patientAgeYears tinyint, doctor nvarchar(180),
                     doctorLicense varchar(20), diagnosis nvarchar(max), lineNumber int, medication nvarchar(max), instructions nvarchar(max), treatment nvarchar(max),
                     treatmentDuration nvarchar(max), observations nvarchar(max));
CREATE TABLE #r_rec (prescriptionFolio varchar(20), issuedAt datetime2(3), appointmentFolio varchar(20), patientId int, patient nvarchar(180), patientAgeYears tinyint,
                     doctor nvarchar(180), doctorLicense varchar(20), diagnosis nvarchar(max), treatment nvarchar(max), treatmentDuration nvarchar(max),
                     observations nvarchar(max), medications nvarchar(max));
CREATE TABLE #r_t1 (patientId int, patientName nvarchar(300), total decimal(12,2));
CREATE TABLE #r_t2 (kind varchar(10), reference nvarchar(40), itemName nvarchar(200), quantity int, unitPrice decimal(12,2), lineTotal decimal(12,2), createdAt datetime2(3));
CREATE TABLE #r_mc (folio varchar(20), fh datetime2(3), paciente nvarchar(200), especialidad nvarchar(80), consultorio varchar(10), estado nvarchar(60), ident varchar(20), medico nvarchar(200));
CREATE TABLE #r_ref (refundId int, folio varchar(20), specialty nvarchar(100), doctor nvarchar(200), paidAmount decimal(12,2), [percent] decimal(5,2), amount decimal(12,2),
                     origin varchar(28), [state] varchar(10), requestedAt datetime2(3), executedAt datetime2(3));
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

-- Sustituye {clave} por su valor de #ctx, ejecuta, compara el numero de error esperado (0 = exito); @como_app = 1 ejecuta como el usuario de la aplicacion xd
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

-- Ejecuta una sentencia como el usuario de la aplicacion; sustituye {clave} por su valor de #ctx; los errores se propagan y siempre vuelve a su identidad xd
CREATE PROCEDURE #app @sql nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @usuario sysname = (SELECT v FROM #ctx WHERE k = 'usuario_app');
    SELECT @sql = REPLACE(@sql, N'{' + k + N'}', ISNULL(v, N'NULL')) FROM #ctx;
    BEGIN TRY
        EXECUTE AS USER = @usuario;
        EXEC sys.sp_executesql @sql;
        REVERT;
    END TRY
    BEGIN CATCH
        IF USER_NAME() = @usuario REVERT;
        THROW;
    END CATCH;
END;
GO

-- ===== Preparacion xd
DECLARE @ok bit;
DECLARE @usuario sysname = (SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
                            JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id AND r.name = N'rol_portal_paciente'
                            JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id ORDER BY dp.name);
INSERT INTO #ctx (k, v) VALUES ('usuario_app', @usuario);
SET @ok = CASE WHEN @usuario IS NOT NULL
              AND (SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE identificador_institucional IN ('DOC-MGE-00014', 'DOC-CAR-00001', 'REC-00001', 'ADM-00001', 'REC-00003', 'CAJ-00001')) = 6 THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: usuario de la aplicacion y las seis cuentas de la semilla', @ok, N'faltan datos de la semilla';
GO

-- ===== (a) Bitacora del medico: la aplicacion ejecuta el procedimiento y no lee ni la vista ni la tabla (RN-17, D-51) xd
DECLARE @ok bit;
EXEC #esperar N'(a) La aplicacion ejecuta usp_listar_bitacora_citas_paciente', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''DOC-MGE-00014'', @id_paciente = 12, @total = @t OUTPUT', 0, NULL, 1;
EXEC #esperar N'(a) SELECT sobre vw_doctor_bitacora_citas se rechaza (229)', N'SELECT TOP (1) * FROM dbo.vw_doctor_bitacora_citas', 229, NULL, 1;
EXEC #esperar N'(a) SELECT sobre bitacora_estado_cita se rechaza (229)', N'SELECT TOP (1) * FROM dbo.bitacora_estado_cita', 229, NULL, 1;
DELETE FROM #r_doc; DELETE FROM #tot;
EXEC #app N'DECLARE @t int; INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''DOC-MGE-00014'', @id_paciente = 12, @tamano = 100, @total = @t OUTPUT; INSERT INTO #tot VALUES (''t'', @t);';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_doc) = 14 AND (SELECT v FROM #tot WHERE k = 't') = 14 THEN 1 ELSE 0 END;
EXEC #verificar N'(a) DOC-MGE-00014 con el paciente 12: las 14 filas de D-114 (confirmado sobre 001-038)', @ok, N'filas distintas de 14';
DELETE FROM #r_doc; DELETE FROM #tot;
EXEC #app N'DECLARE @t int; INSERT INTO #r_doc EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''DOC-CAR-00001'', @id_paciente = 12, @tamano = 100, @total = @t OUTPUT; INSERT INTO #tot VALUES (''t'', @t);';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_doc) = 0 AND (SELECT v FROM #tot WHERE k = 't') = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'(a) DOC-CAR-00001 con el paciente 12: 0 filas y total 0 (D-117)', @ok, N'devolvio filas';
EXEC #esperar N'(a) Identificador y nombre a la vez: 51181', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''DOC-MGE-00014'', @id_paciente = 12, @nombre_paciente = N''Lucia Hernandez''', 51181, NULL, 1;
EXEC #esperar N'(a) Medico inactivo: 51022', N'EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = ''DOC-DER-00013'', @id_paciente = 12', 51022, NULL, 1;
GO

-- ===== (b) Recetas por medico, SSMS: busqueda sin acentos, el historial completo y sin acceso de la aplicacion xd
DECLARE @ok bit, @n int;
DELETE FROM #r_med;
INSERT INTO #r_med EXEC dbo.usp_recetas_emitidas_medico @nombre_completo = N'Andrés Salas Quiroga';
SET @n = (SELECT COUNT(*) FROM #r_med);
DELETE FROM #r_med;
INSERT INTO #r_med EXEC dbo.usp_recetas_emitidas_medico @nombre_completo = N'andres salas quiroga';
SET @ok = CASE WHEN @n > 0 AND (SELECT COUNT(*) FROM #r_med) = @n THEN 1 ELSE 0 END;
EXEC #verificar N'(b) usp_recetas_emitidas_medico: "andres salas quiroga" da las mismas filas que "Andrés Salas Quiroga"', @ok, N'filas distintas';
-- La cedula de Salas se lee de la base (007: 10000000 + orden_doctor * 7919), nunca se escribe a mano xd
DECLARE @ced varchar(20) = (SELECT d.cedula_profesional FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
                            JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE cu.identificador_institucional = 'DOC-MGE-00014');
DELETE FROM #ctx WHERE k = 'ced_salas';
INSERT INTO #ctx (k, v) VALUES ('ced_salas', @ced);
DELETE FROM #r_med;
INSERT INTO #r_med EXEC dbo.usp_recetas_emitidas_medico @cedula = @ced;
SET @n = (SELECT COUNT(*) FROM dbo.receta WHERE estado = 'issued' AND cedula_doctor_congelada = @ced);
-- Una fila por linea de medicamento: se cuentan los folios distintos xd
SET @ok = CASE WHEN @ced IS NOT NULL AND @n >= 1 AND (SELECT COUNT(DISTINCT prescriptionFolio) FROM #r_med) = @n
                AND NOT EXISTS (SELECT 1 FROM #r_med WHERE doctorLicense <> @ced) THEN 1 ELSE 0 END;
EXEC #verificar N'(b) La cedula de DOC-MGE-00014 (leida de la base) da todas sus recetas emitidas y solo las suyas', @ok, N'filas distintas';
-- Historial completo: la receta emitida mas antigua, de hace mas de 30 dias, tambien sale por la cedula de quien la emitio (ambas se leen de la base) xd
DECLARE @ced_vieja varchar(20), @folio_viejo varchar(30);
SELECT TOP (1) @ced_vieja = cedula_doctor_congelada, @folio_viejo = folio FROM dbo.receta
WHERE estado = 'issued' AND fecha_emision < DATEADD(day, -30, SYSUTCDATETIME()) ORDER BY fecha_emision, id_receta;
DELETE FROM #r_med;
IF @ced_vieja IS NOT NULL INSERT INTO #r_med EXEC dbo.usp_recetas_emitidas_medico @cedula = @ced_vieja;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #r_med WHERE prescriptionFolio = @folio_viejo) THEN 1 ELSE 0 END;
EXEC #verificar N'(b) La receta emitida mas antigua (de hace mas de 30 dias) sale por la cedula de su medico', @ok, N'sin la receta antigua';
EXEC #esperar N'(b) Sin cedula ni nombre: 51009', N'EXEC dbo.usp_recetas_emitidas_medico', 51009;
EXEC #esperar N'(b) La aplicacion no ejecuta usp_recetas_emitidas_medico (229)', N'EXEC dbo.usp_recetas_emitidas_medico @cedula = ''{ced_salas}''', 229, NULL, 1;
GO

-- ===== usp_listar_recetas_doctor xd
DECLARE @ok bit, @n int, @doc_id int, @t_antes int, @t_en_curso int, @pac_texto nvarchar(180), @cita_sin int, @exp int;
SET @doc_id = (SELECT e.id_empleado FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE cu.identificador_institucional = 'DOC-MGE-00014');
DELETE FROM #r_rec; DELETE FROM #tot;
EXEC #app N'DECLARE @t int; INSERT INTO #r_rec EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @tamano = 100, @total = @t OUTPUT; INSERT INTO #tot VALUES (''t'', @t);';
SET @n = (SELECT COUNT(*) FROM dbo.receta WHERE estado = 'issued' AND id_doctor = @doc_id);
SET @ok = CASE WHEN @n >= 2 AND (SELECT COUNT(*) FROM #r_rec) = @n AND (SELECT v FROM #tot WHERE k = 't') = @n
              AND NOT EXISTS (SELECT 1 FROM #r_rec WHERE doctorLicense <> (SELECT cedula_profesional FROM dbo.doctor WHERE id_doctor = @doc_id))
              AND NOT EXISTS (SELECT 1 FROM #r_rec AS x JOIN dbo.receta AS r ON r.folio = x.prescriptionFolio WHERE r.estado <> 'issued' OR r.id_doctor <> @doc_id) THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: salen solo las emitidas y propias (ninguna incompleta ni de otro medico)', @ok, N'filas o total distintos de las recetas emitidas del medico';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #r_rec WHERE issuedAt < DATEADD(day, -30, SYSUTCDATETIME()) AND ISJSON(medications) = 1 AND patientId > 0 AND patientAgeYears IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: una receta de hace mas de 30 dias sale, con su arreglo de medicamentos y la edad', @ok, N'sin receta antigua';
SET @ok = CASE WHEN (SELECT TOP (1) x.prescriptionFolio FROM #r_rec AS x) = (SELECT TOP (1) r.folio FROM dbo.receta AS r WHERE r.estado = 'issued' AND r.id_doctor = @doc_id ORDER BY r.fecha_emision DESC, r.id_receta DESC) THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: la primera fila es la mas reciente', @ok, N'orden';

-- Una receta en curso del mismo medico, creada dentro de una transaccion que se deshace, no sale ni cambia el total xd
SET @t_antes = (SELECT v FROM #tot WHERE k = 't');
SET @cita_sin = (SELECT TOP (1) c.id_cita FROM dbo.cita AS c WHERE NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita) ORDER BY c.id_cita);
SET @exp = (SELECT em.id_expediente_medico FROM dbo.cita AS c JOIN dbo.expediente_medico AS em ON em.id_paciente = c.id_paciente WHERE c.id_cita = @cita_sin);
BEGIN TRANSACTION;
INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico, estado) VALUES (@cita_sin, @doc_id, @exp, 'in_progress');
SET @n = (SELECT COUNT(*) FROM dbo.receta WHERE estado = 'in_progress' AND id_doctor = @doc_id);
EXEC #app N'DECLARE @t int; EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @tamano = 100, @total = @t OUTPUT; INSERT INTO #tot VALUES (''t2'', @t);';
SET @t_en_curso = (SELECT v FROM #tot WHERE k = 't2');
ROLLBACK TRANSACTION;
SET @ok = CASE WHEN @cita_sin IS NOT NULL AND @exp IS NOT NULL AND @n >= 1 AND @t_en_curso = @t_antes THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: una receta en curso no sale', @ok, N'el total cambio con la receta en curso';

-- Una incompleta (estado 8) tampoco sale xd
DECLARE @inc_doc varchar(20) = (SELECT TOP (1) cu.identificador_institucional FROM dbo.receta AS r JOIN dbo.empleado AS e ON e.id_empleado = r.id_doctor
                                JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE r.estado = 'incomplete' ORDER BY r.id_receta);
DECLARE @inc_folio varchar(20) = (SELECT TOP (1) c.folio FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE r.estado = 'incomplete' ORDER BY r.id_receta);
DELETE FROM #r_rec;
INSERT INTO #ctx (k, v) VALUES ('inc_doc', @inc_doc);
EXEC #app N'DECLARE @t int; INSERT INTO #r_rec EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''{inc_doc}'', @tamano = 100, @total = @t OUTPUT;';
SET @ok = CASE WHEN @inc_doc IS NOT NULL AND @inc_folio IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #r_rec WHERE appointmentFolio = @inc_folio) THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: una receta incompleta (estado 8) no sale', @ok, N'salio una receta incompleta';

-- Texto sin acentos: el nombre del paciente de una receta, escrito sin acentos y en minusculas xd
DELETE FROM #r_rec;
SET @pac_texto = (SELECT TOP (1) LOWER(TRANSLATE(r.nombre_paciente_congelado, N'áéíóúÁÉÍÓÚñÑ', N'aeiouAEIOUnN')) FROM dbo.receta AS r
                  WHERE r.estado = 'issued' AND r.id_doctor = @doc_id ORDER BY r.id_receta);
INSERT INTO #ctx (k, v) VALUES ('texto', @pac_texto);
EXEC #app N'DECLARE @t int; INSERT INTO #r_rec EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @texto = N''{texto}'', @total = @t OUTPUT; INSERT INTO #tot VALUES (''t3'', @t);';
SET @ok = CASE WHEN @pac_texto IS NOT NULL AND (SELECT COUNT(*) FROM #r_rec) >= 1 AND (SELECT COUNT(*) FROM #r_rec) = (SELECT v FROM #tot WHERE k = 't3')
              AND NOT EXISTS (SELECT 1 FROM #r_rec WHERE patient COLLATE Latin1_General_CI_AI NOT LIKE N'%' + @pac_texto + N'%') THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: @texto sin acentos y en minusculas encuentra al paciente', @ok, N'sin filas o filas de otro paciente';

-- Folio de cita xd
DELETE FROM #r_rec;
DECLARE @fol_cita varchar(20) = (SELECT TOP (1) c.folio FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE r.estado = 'issued' AND r.id_doctor = @doc_id ORDER BY r.id_receta);
INSERT INTO #ctx (k, v) VALUES ('fol_cita', @fol_cita);
EXEC #app N'DECLARE @t int; INSERT INTO #r_rec EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @texto = N''{fol_cita}'', @total = @t OUTPUT;';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_rec) = 1 AND (SELECT TOP (1) appointmentFolio FROM #r_rec) = @fol_cita THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: @texto con el folio de la cita devuelve esa receta', @ok, N'filas distintas de una';

-- Periodo: un solo dia con los dos extremos incluidos, y un periodo sin recetas xd
DELETE FROM #r_rec;
DECLARE @dia_ult date = (SELECT CAST(dbo.fn_hora_local(MAX(r.fecha_emision)) AS date) FROM dbo.receta AS r WHERE r.estado = 'issued' AND r.id_doctor = @doc_id);
INSERT INTO #ctx (k, v) VALUES ('dia_ult', CONVERT(varchar(10), @dia_ult, 23)), ('lejos', CONVERT(varchar(10), DATEADD(day, 400, @dia_ult), 23));
EXEC #app N'DECLARE @t int; INSERT INTO #r_rec EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @desde = ''{dia_ult}'', @hasta = ''{dia_ult}'', @total = @t OUTPUT;';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_rec) >= 1 AND NOT EXISTS (SELECT 1 FROM #r_rec WHERE CAST(dbo.fn_hora_local(issuedAt) AS date) <> @dia_ult) THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: el periodo incluye sus dos extremos (un solo dia)', @ok, N'filas fuera del dia';
DELETE FROM #r_rec;
EXEC #app N'DECLARE @t int; INSERT INTO #r_rec EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @desde = ''{lejos}'', @total = @t OUTPUT;';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_rec) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: un periodo sin recetas devuelve cero filas', @ok, N'devolvio filas';
DELETE FROM #r_rec;
EXEC #app N'DECLARE @t int; INSERT INTO #r_rec EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @pagina = 2, @tamano = 1, @total = @t OUTPUT; INSERT INTO #tot VALUES (''t4'', @t);';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #r_rec) = 1 AND (SELECT v FROM #tot WHERE k = 't4') = @t_antes THEN 1 ELSE 0 END;
EXEC #verificar N'Recetas del medico: la pagina 2 de tamano 1 trae una fila y el total no cambia', @ok, N'paginacion';
EXEC #esperar N'Recetas del medico: @desde posterior a @hasta (51180)', N'EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @desde = ''2026-12-02'', @hasta = ''2026-12-01''', 51180, NULL, 1;
EXEC #esperar N'Recetas del medico: tamano 101 (51181)', N'EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014'', @tamano = 101', 51181, NULL, 1;
EXEC #esperar N'Recetas del medico: medico inactivo (51022)', N'EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-DER-00013''', 51022, NULL, 1;
EXEC #esperar N'Recetas del medico: sin identificador (51009)', N'EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = NULL', 51009, NULL, 1;
EXEC #esperar N'Recetas del medico: la aplicacion ejecuta el procedimiento', N'EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = ''DOC-MGE-00014''', 0, NULL, 1;
EXEC #esperar N'Recetas del medico: la aplicacion no lee la tabla receta (229)', N'SELECT TOP (1) id_receta FROM dbo.receta', 229, NULL, 1;
EXEC #esperar N'Recetas del medico: la aplicacion no lee partida_receta (229)', N'SELECT TOP (1) id_receta FROM dbo.partida_receta', 229, NULL, 1;
GO

-- ===== (c) Ticket para recepcion y administracion, como la aplicacion xd
DECLARE @ok bit, @perm int;
-- Los importes literales (2555.00 y 1080.00) valen sobre la semilla intacta (17 ventas, 21 compras de servicio y 80 pagos en linea); si otra prueba ya escribio en la copia, solo se exige que el total sea la suma de las lineas xd
DECLARE @intacta bit = CASE WHEN (SELECT COUNT(*) FROM dbo.venta) = 17 AND (SELECT COUNT(*) FROM dbo.solicitud_servicio) = 21 AND (SELECT COUNT(*) FROM dbo.pago_en_linea) = 80 THEN 1 ELSE 0 END;
DELETE FROM #r_t1; DELETE FROM #r_t2;
EXEC #app N'INSERT INTO #r_t1 EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = 10, @conjunto = 1; INSERT INTO #r_t2 EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = 10, @conjunto = 2;';
SET @ok = CASE WHEN (@intacta = 0 OR ((SELECT total FROM #r_t1) = 2555.00 AND (SELECT COUNT(*) FROM #r_t2) = 5)) AND (SELECT patientId FROM #r_t1) = 10
              AND (SELECT SUM(lineTotal) FROM #r_t2) = (SELECT total FROM #r_t1) AND (SELECT total FROM #r_t1) = dbo.fn_total_ticket_paciente(10) THEN 1 ELSE 0 END;
EXEC #verificar N'(c) REC-00001 con el paciente 10: 2555.00 y 5 lineas (confirmado sobre 001-038)', @ok, N'total o lineas distintos';
DELETE FROM #r_t1; DELETE FROM #r_t2;
EXEC #app N'INSERT INTO #r_t1 EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''ADM-00001'', @id_paciente = 12, @conjunto = 1; INSERT INTO #r_t2 EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''ADM-00001'', @id_paciente = 12, @conjunto = 2;';
SET @ok = CASE WHEN (@intacta = 0 OR ((SELECT total FROM #r_t1) = 1080.00 AND (SELECT COUNT(*) FROM #r_t2) = 5)) AND (SELECT SUM(lineTotal) FROM #r_t2) = (SELECT total FROM #r_t1) THEN 1 ELSE 0 END;
EXEC #verificar N'(c) ADM-00001 con el paciente 12: 1080.00 y 5 lineas (confirmado sobre 001-038)', @ok, N'total o lineas distintos';
SET @ok = CASE WHEN (SELECT TOP (1) reference FROM #r_t2 ORDER BY createdAt, reference, kind, itemName) = (SELECT TOP (1) reference FROM dbo.fn_ticket_paciente(12) ORDER BY createdAt, reference, kind, itemName) THEN 1 ELSE 0 END;
EXEC #verificar N'(c) Las lineas salen ordenadas por fecha, referencia, tipo y nombre', @ok, N'orden';
DELETE FROM #r_t1; DELETE FROM #r_t2;
-- El paciente 2 en la semilla intacta; si otra prueba ya le vendio, cualquier paciente sin compras pagadas xd
INSERT INTO #ctx (k, v) VALUES ('sin_compras', CAST(COALESCE((SELECT TOP (1) p.id_paciente FROM dbo.paciente AS p WHERE p.id_paciente = 2 AND NOT EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(p.id_paciente))),
                                                             (SELECT TOP (1) p.id_paciente FROM dbo.paciente AS p WHERE NOT EXISTS (SELECT 1 FROM dbo.fn_ticket_paciente(p.id_paciente)) ORDER BY p.id_paciente)) AS nvarchar(12)));
EXEC #app N'INSERT INTO #r_t1 EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = {sin_compras}, @conjunto = 1; INSERT INTO #r_t2 EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = {sin_compras}, @conjunto = 2;';
SET @ok = CASE WHEN (SELECT total FROM #r_t1) = 0 AND (SELECT COUNT(*) FROM #r_t2) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'(c) Un paciente sin compras pagadas (el 2 en la semilla) da .00 y 0 lineas', @ok, N'total o lineas distintos de cero';
EXEC #esperar N'(c) Caja no emite el ticket (51016)', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''CAJ-00001'', @id_paciente = 10', 51016, NULL, 1;
EXEC #esperar N'(c) Un doctor no emite el ticket (51016)', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''DOC-MGE-00014'', @id_paciente = 10', 51016, NULL, 1;
EXEC #esperar N'(c) Recepcion inactiva (REC-00003): 51016', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00003'', @id_paciente = 10', 51016, NULL, 1;
EXEC #esperar N'(c) Identificador desconocido: 51016', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-99999'', @id_paciente = 10', 51016, NULL, 1;
EXEC #esperar N'(c) Sin identificador: 51009', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = NULL, @id_paciente = 10', 51009, NULL, 1;
EXEC #esperar N'(c) Paciente 9999: 51242', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = 9999', 51242, NULL, 1;
EXEC #esperar N'(c) Paciente 0: 51181', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = 0', 51181, NULL, 1;
EXEC #esperar N'(c) Paciente nulo: 51181', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = NULL', 51181, NULL, 1;
EXEC #esperar N'(c) Conjunto 3: 51181', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = 10, @conjunto = 3', 51181, NULL, 1;
EXEC #esperar N'(c) Sin conjunto devuelve los dos y la aplicacion lo ejecuta', N'EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = ''REC-00001'', @id_paciente = 10', 0, NULL, 1;
DECLARE @usr sysname = (SELECT v FROM #ctx WHERE k = 'usuario_app');
EXECUTE AS USER = @usr;
SET @perm = HAS_PERMS_BY_NAME('dbo.paciente', 'OBJECT', 'SELECT');
REVERT;
SET @ok = CASE WHEN @perm = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'(c) La aplicacion no tiene SELECT sobre dbo.paciente (HAS_PERMS_BY_NAME = 0)', @ok, N'tiene SELECT sobre paciente';
EXEC #esperar N'(c) La aplicacion no lee fn_ticket_paciente (229)', N'SELECT * FROM dbo.fn_ticket_paciente(10)', 229, NULL, 1;
GO

-- ===== (e) Citas del medico por nombre (SSMS) xd
DECLARE @ok bit, @ini datetime2(3), @fin datetime2(3), @folio_v varchar(20), @nombre_v nvarchar(200), @ref_fuera datetime2(3), @ref_dentro datetime2(3);
DECLARE @nom_titulo nvarchar(200) = (SELECT TOP (1) dbo.fn_nombre_doctor(c.id_doctor) FROM dbo.cita AS c WHERE c.id_estado_cita = 6 ORDER BY c.id_cita);
DELETE FROM #r_mc;
INSERT INTO #r_mc EXEC dbo.usp_citas_por_nombre_medico @nombre_completo = @nom_titulo;
SET @ok = CASE WHEN @nom_titulo LIKE N'Dr%.%' AND (SELECT COUNT(*) FROM #r_mc) >= 1 THEN 1 ELSE 0 END;
EXEC #verificar N'(e) Con el titulo (Dr. o Dra.) la busqueda da filas', @ok, N'sin filas con el titulo';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #r_mc WHERE estado = N'Atendida') AND NOT EXISTS (SELECT 1 FROM #r_mc WHERE estado = N'Completada') THEN 1 ELSE 0 END;
EXEC #verificar N'(e) El estado 6 sale como "Atendida" (etiqueta del catalogo)', @ok, N'etiqueta distinta';
-- Una cita en estado 2 con llegada y sin receta (la llegada se agrega dentro de una transaccion que se deshace si la cita no la tiene): con la ventana vencida no sale;
-- con una referencia dentro de la ventana, si sale xd
DECLARE @id_cita int, @n_ll int;
SELECT TOP (1) @id_cita = c.id_cita, @folio_v = c.folio, @ini = c.fecha_inicio, @nombre_v = dbo.fn_nombre_doctor(c.id_doctor)
FROM dbo.cita AS c
WHERE c.id_estado_cita = 2 AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita)
  AND EXISTS (SELECT 1 FROM dbo.empleado AS e3 WHERE e3.id_empleado = c.id_doctor AND e3.id_cuenta_usuario IS NOT NULL)
  AND NOT EXISTS (SELECT 1 FROM dbo.empleado AS e2 JOIN dbo.doctor AS d2 ON d2.id_doctor = e2.id_empleado
                  WHERE d2.id_doctor <> c.id_doctor AND dbo.fn_nombre_doctor(d2.id_doctor) = dbo.fn_nombre_doctor(c.id_doctor))
ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita) THEN 0 ELSE 1 END, c.id_cita;
SET @fin = dbo.fn_fin_ventana_clinica(@ini);
SET @ref_fuera = DATEADD(minute, 1, @fin);
SET @ref_dentro = DATEADD(hour, 1, @ini);
BEGIN TRANSACTION;
IF NOT EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @id_cita)
    INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad)
    VALUES (@id_cita, (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), DATEADD(minute, -10, @ini), 'ine');
DELETE FROM #r_mc;
INSERT INTO #r_mc EXEC dbo.usp_citas_por_nombre_medico @nombre_completo = @nombre_v, @fecha_referencia = @ref_fuera;
SET @ok = CASE WHEN @folio_v IS NOT NULL AND NOT EXISTS (SELECT 1 FROM #r_mc WHERE folio = @folio_v) THEN 1 ELSE 0 END;
DECLARE @ok_fuera bit = @ok;
DELETE FROM #r_mc;
INSERT INTO #r_mc EXEC dbo.usp_citas_por_nombre_medico @nombre_completo = @nombre_v, @fecha_referencia = @ref_dentro;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #r_mc WHERE folio = @folio_v) THEN 1 ELSE 0 END;
ROLLBACK TRANSACTION;
EXEC #verificar N'(e) Una cita en estado 2 con llegada y la ventana vencida no sale', @ok_fuera, N'salio una pendiente vencida';
EXEC #verificar N'(e) La misma cita con una referencia dentro de la ventana si sale', @ok, N'no salio dentro de la ventana';
EXEC #esperar N'(e) Nombre en blanco: 51009', N'EXEC dbo.usp_citas_por_nombre_medico @nombre_completo = N''  ''', 51009;
EXEC #esperar N'(e) La aplicacion no ejecuta usp_citas_por_nombre_medico (229)', N'EXEC dbo.usp_citas_por_nombre_medico @nombre_completo = N''x''', 229, NULL, 1;
GO

-- ===== Reembolsos: estado efectivo sin escribir (la fila de la semilla pasa a "en proceso, hace 6 minutos" dentro de una transaccion que se deshace) xd
DECLARE @ok bit, @pac int, @cta int, @ajena int, @id int, @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @n_ref int, @n_bit int, @n_ref2 int, @n_bit2 int, @estado_bd varchar(12), @ejec_bd datetime2(3), @ok1 bit, @ok2 bit, @ok3 bit, @ok4 bit;
SELECT TOP (1) @id = r.id_solicitud_reembolso, @pac = c.id_paciente, @cta = p.id_cuenta_usuario
FROM dbo.solicitud_reembolso AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
WHERE p.id_cuenta_usuario IS NOT NULL ORDER BY CASE WHEN r.estado = 'pending' THEN 0 ELSE 1 END, r.id_solicitud_reembolso;
DECLARE @estado_orig varchar(12) = (SELECT estado FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @id);
DECLARE @ejec_orig datetime2(3) = (SELECT fecha_ejecucion FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @id);
SET @ajena = (SELECT TOP (1) p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_cuenta_usuario IS NOT NULL AND p.id_cuenta_usuario <> @cta
              AND NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(p.id_cuenta_usuario, @pac)) ORDER BY p.id_paciente);
INSERT INTO #ctx (k, v) VALUES ('cta', CAST(@cta AS nvarchar(12))), ('pac', CAST(@pac AS nvarchar(12))), ('ajena', CAST(@ajena AS nvarchar(12)));
SET @ok = CASE WHEN @id IS NOT NULL AND @cta IS NOT NULL AND @ajena IS NOT NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolsos: hay un reembolso de un paciente con cuenta y una cuenta ajena', @ok, N'faltan datos de la semilla';

BEGIN TRANSACTION;
UPDATE dbo.solicitud_reembolso SET estado = 'processing', fecha_ejecucion = NULL, fecha_solicitud = DATEADD(minute, -6, @ahora) WHERE id_solicitud_reembolso = @id;
SELECT @n_ref = COUNT(*), @n_bit = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) FROM dbo.solicitud_reembolso;
-- Con retraso 5: sale completed y executedAt = solicitud + 5 xd
DELETE FROM #r_ref;
EXEC #app N'INSERT INTO #r_ref EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = {cta}, @id_paciente = {pac}, @retraso_minutos = 5;';
SET @ok1 = CASE WHEN EXISTS (SELECT 1 FROM #r_ref WHERE refundId = @id AND [state] = 'completed' AND executedAt = DATEADD(minute, 5, DATEADD(minute, -6, @ahora))) THEN 1 ELSE 0 END;
-- Con NULL: sale como hoy (en proceso, sin fecha de ejecucion) xd
DELETE FROM #r_ref;
EXEC #app N'INSERT INTO #r_ref EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = {cta}, @id_paciente = {pac}, @retraso_minutos = NULL;';
SET @ok2 = CASE WHEN EXISTS (SELECT 1 FROM #r_ref WHERE refundId = @id AND [state] = 'processing' AND executedAt IS NULL) THEN 1 ELSE 0 END;
-- Sin el parametro: igual que con NULL xd
DELETE FROM #r_ref;
EXEC #app N'INSERT INTO #r_ref EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = {cta}, @id_paciente = {pac};';
SET @ok3 = CASE WHEN EXISTS (SELECT 1 FROM #r_ref WHERE refundId = @id AND [state] = 'processing' AND executedAt IS NULL) THEN 1 ELSE 0 END;
-- Con retraso 10 (la fila tiene 6 minutos): sigue en proceso xd
DELETE FROM #r_ref;
EXEC #app N'INSERT INTO #r_ref EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = {cta}, @id_paciente = {pac}, @retraso_minutos = 10;';
SET @ok4 = CASE WHEN EXISTS (SELECT 1 FROM #r_ref WHERE refundId = @id AND [state] = 'processing' AND executedAt IS NULL) THEN 1 ELSE 0 END;
-- Ninguna escritura: ni los conteos ni la fila cambian xd
SELECT @n_ref2 = COUNT(*), @n_bit2 = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) FROM dbo.solicitud_reembolso;
SELECT @estado_bd = estado, @ejec_bd = fecha_ejecucion FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @id;
ROLLBACK TRANSACTION;
EXEC #verificar N'Reembolsos: un "processing" de hace 6 min sale completed con retraso 5 y executedAt = solicitud + 5', @ok1, N'estado o fecha de ejecucion distintos';
EXEC #verificar N'Reembolsos: con NULL sale como hoy (processing, sin fecha de ejecucion)', @ok2, N'cambio con NULL';
EXEC #verificar N'Reembolsos: sin el parametro sale igual que con NULL', @ok3, N'cambio sin el parametro';
EXEC #verificar N'Reembolsos: con retraso 10 una fila de 6 minutos sigue en proceso', @ok4, N'se completo antes de tiempo';
SET @ok = CASE WHEN @n_ref = @n_ref2 AND @n_bit = @n_bit2 AND @estado_bd = 'processing' AND @ejec_bd IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolsos: la lectura no escribe (conteos de solicitud_reembolso y de la bitacora, estado y fecha de la fila)', @ok, N'la lectura escribio';
SET @ok = CASE WHEN (SELECT estado FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @id) = @estado_orig
              AND ISNULL((SELECT fecha_ejecucion FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @id), '1900-01-01') = ISNULL(@ejec_orig, '1900-01-01') THEN 1 ELSE 0 END;
EXEC #verificar N'Reembolsos: la transaccion de la prueba se deshizo (la fila vuelve a su estado y fecha de ejecucion)', @ok, N'quedaron cambios';
EXEC #esperar N'Reembolsos: retraso 0 (51009)', N'EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = {cta}, @id_paciente = {pac}, @retraso_minutos = 0', 51009, NULL, 1;
EXEC #esperar N'Reembolsos: retraso 1441 (51009)', N'EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = {cta}, @id_paciente = {pac}, @retraso_minutos = 1441', 51009, NULL, 1;
EXEC #esperar N'Reembolsos: una cuenta ajena (51082)', N'EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = {ajena}, @id_paciente = {pac}, @retraso_minutos = 5', 51082, NULL, 1;
EXEC #esperar N'Reembolsos: las llamadas por posicion de 013 siguen sirviendo', N'EXEC dbo.usp_listar_reembolsos_paciente {cta}, {pac}', 0, NULL, 1;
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
