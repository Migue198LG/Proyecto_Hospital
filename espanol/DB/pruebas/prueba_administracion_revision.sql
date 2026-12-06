/*
  prueba_administracion_revision.sql xd
  Prueba autocontenida de 030_administracion_revision.sql: solicitud y decision de anulacion de venta (SPEC-016: sin mover dinero ni inventario,
  la ultima solicitud manda, registro inmutable), cola de revision del administrador, revision de incidencias, expediente de un paciente para el
  administrador con las exclusiones de D-42 (SPEC-018) y bitacora de cambios del catalogo de servicios (ADM-28) xd
  Crea sus propios datos (ano 2096, prefijo de la corrida): ventas, citas, recetas y servicios nuevos; no cambia filas de la semilla. Las filas
  de solo insercion quedan en la copia de prueba, que se borra xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_administracion_revision.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema. No desactiva disparadores
  ni restricciones ni borra filas de bitacora xd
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
CREATE TABLE #q (kind varchar(24), kindLabel nvarchar(40), referenceId int, folio varchar(20), createdAt datetime2(3), description nvarchar(500), occurrences int,
                 [status] varchar(10), saleFolio varchar(20), saleTotal decimal(12,2), requester varchar(20), evidence nvarchar(300));
CREATE TABLE #own (requestId int, folio varchar(20), saleFolio varchar(20), saleTotal decimal(12,2), requestedAt datetime2(3), reason nvarchar(300),
                   evidence nvarchar(300), [status] varchar(10), decidedAt datetime2(3), decisionReason nvarchar(500));
CREATE TABLE #sol (requestId int, folio varchar(20), saleFolio varchar(20), [status] varchar(10), requestedAt datetime2(3));
CREATE TABLE #dec (requestId int, folio varchar(20), saleFolio varchar(20), [status] varchar(10), decidedAt datetime2(3), decisionReason nvarchar(500), saleVoided bit);
CREATE TABLE #inc (incidentId int, [status] varchar(12), reviewedAt datetime2(3), reviewReason nvarchar(500));
CREATE TABLE #e1 (patientId int, fullName nvarchar(300), birthDate date, age int, gender varchar(20), email nvarchar(254), phone varchar(20), bloodType varchar(3), hasAccount bit, active bit);
CREATE TABLE #e2 (kind varchar(12), description nvarchar(300), source nvarchar(60), recordedAt datetime2(3), active bit);
CREATE TABLE #e3 (appointmentId int, folio varchar(20), startAt datetime2(3), doctor nvarchar(200), specialty nvarchar(100), [status] nvarchar(60), statusCode int, price decimal(12,2),
                  consultationState varchar(12), consultationNote nvarchar(100), prescriptionFolio varchar(20), caseDeclaredBy varchar(12), careProvided varchar(8),
                  patientChoice varchar(10), caseState varchar(20));
CREATE TABLE #e4 (prescriptionId int, folio varchar(20), appointmentFolio varchar(20), issuedAt datetime2(3), doctor nvarchar(200), weightKg decimal(5,2), heightCm decimal(5,1),
                  findings nvarchar(max), diagnosis nvarchar(max), treatment nvarchar(max), treatmentDuration nvarchar(100), notes nvarchar(max));
CREATE TABLE #e5 (prescriptionFolio varchar(20), kind varchar(12), lineNumber smallint, itemText nvarchar(200), instructions nvarchar(300));
CREATE TABLE #e6 (reservationFolio varchar(20), serviceRequestId int, serviceName nvarchar(80), laboratory nvarchar(80), unitPrice decimal(12,2), quantity smallint,
                  scheduledAt datetime2(3), fulfillment varchar(18), resultSummary nvarchar(500));
CREATE TABLE #e7 (kind varchar(24), reference varchar(20), amount decimal(12,2), occurredAt datetime2(3), [status] varchar(12));
CREATE TABLE #e8 (folio varchar(20), soldAt datetime2(3), cashierId varchar(20), total decimal(12,2), voided bit);
CREATE TABLE #log (logId bigint, loggedAt datetime2(3), entity varchar(24), entityId int, entityName nvarchar(80), operation varchar(10), field varchar(40),
                   previousValue nvarchar(400), newValue nvarchar(400), actor nvarchar(60), reason nvarchar(300));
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

-- ===== Preparacion: datos propios xd
DECLARE @ok bit, @n int;
DECLARE @adm varchar(20) = 'ADM-00001', @rec varchar(20) = 'REC-00001', @caj varchar(20) = 'CAJ-00001';
DECLARE @usuario sysname = (SELECT TOP (1) dp.name FROM sys.database_role_members AS rm
                            JOIN sys.database_principals AS r ON r.principal_id = rm.role_principal_id AND r.name = N'rol_portal_paciente'
                            JOIN sys.database_principals AS dp ON dp.principal_id = rm.member_principal_id ORDER BY dp.name);
DECLARE @run varchar(8) = RIGHT(CONVERT(varchar(20), ABS(CHECKSUM(NEWID()))), 6);
DECLARE @cta_caj int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @caj);
DECLARE @cta_adm int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @adm);
DECLARE @caj2 varchar(20) = (SELECT TOP (1) cu.identificador_institucional FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                             WHERE r.codigo = 'cashier' AND cu.activo = 1 AND cu.identificador_institucional <> @caj ORDER BY cu.identificador_institucional);
DECLARE @cta_caj2 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = @caj2);
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', CONCAT(N'Revision', @run), '1985-05-05');
DECLARE @pac int = SCOPE_IDENTITY();
-- Ocho ventas finalizadas del cajero 1 (una con paciente), una del cajero 2 y un borrador xd
CREATE TABLE #v (n int NOT NULL PRIMARY KEY, id_venta int NOT NULL, folio varchar(20) NOT NULL);
DECLARE @i int = 1, @idv int, @fol varchar(20);
WHILE @i <= 10
BEGIN
    SET @fol = CONCAT('VTA-2096-', RIGHT(CONCAT('000000', CAST(@run AS int) * 10 + @i), 6));
    IF @i <= 8
        INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_paciente, nombre_cliente, estado, monto_total, fecha_finalizacion)
        VALUES (@fol, @cta_caj, CASE WHEN @i = 1 THEN @pac END, CASE WHEN @i = 1 THEN NULL ELSE N'Cliente de prueba' END, 'finalized', 100.00 + @i, DATEADD(minute, -@i, SYSUTCDATETIME()));
    ELSE IF @i = 9
        INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado, monto_total, fecha_finalizacion)
        VALUES (@fol, @cta_caj2, N'Cliente de otro cajero', 'finalized', 50.00, DATEADD(minute, -9, SYSUTCDATETIME()));
    ELSE
        INSERT INTO dbo.venta (id_cuenta_cajero, nombre_cliente, estado) VALUES (@cta_caj, N'Borrador', 'draft');
    SET @idv = SCOPE_IDENTITY();
    INSERT INTO #v (n, id_venta, folio) VALUES (@i, @idv, CASE WHEN @i = 10 THEN 'VTA-2096-999999' ELSE @fol END);
    SET @i += 1;
END;
-- El borrador no tiene folio de recibo: se pide por un folio inexistente xd
INSERT INTO #ctx (k, v) VALUES ('adm', @adm), ('rec', @rec), ('caj', @caj), ('caj2', @caj2), ('usuario_app', @usuario), ('pac', CAST(@pac AS nvarchar(10))), ('run', @run);
INSERT INTO #ctx (k, v) SELECT CONCAT('f', n), folio FROM #v;
SET @ok = CASE WHEN @usuario IS NOT NULL AND @caj2 IS NOT NULL AND @cta_caj IS NOT NULL AND @cta_adm IS NOT NULL AND (SELECT COUNT(*) FROM #v) = 10 THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: usuario de la aplicacion, dos cajeros, un administrador y diez ventas propias', @ok, N'faltan datos de la semilla';
GO

-- ===== Solicitud de anulacion xd
-- Huella de lo que una anulacion no debe tocar: ventas, lineas, movimientos y existencias xd
DECLARE @h0 bigint = (SELECT CHECKSUM_AGG(CHECKSUM(v.id_venta, v.estado, v.monto_total, v.folio_recibo)) FROM dbo.venta AS v), @l0 int = (SELECT COUNT(*) FROM dbo.linea_venta),
        @m0 int = (SELECT COUNT(*) FROM dbo.movimiento_inventario), @s0 decimal(18,2) = (SELECT SUM(existencia) FROM dbo.medicamento);
INSERT INTO #ctx (k, v) VALUES ('h0', CAST(@h0 AS nvarchar(30))), ('l0', CAST(@l0 AS nvarchar(30))), ('m0', CAST(@m0 AS nvarchar(30))), ('s0', CAST(@s0 AS nvarchar(30)));
DECLARE @ok bit, @f1v varchar(20) = (SELECT v FROM #ctx WHERE k = 'f1');
DELETE FROM #sol;
INSERT INTO #sol EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = 'CAJ-00001', @folio_venta = @f1v, @motivo = N'  Cobro duplicado  ', @referencia_evidencia = N'ticket-1.pdf';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #sol) = 1 AND (SELECT [status] FROM #sol) = 'pending' AND (SELECT folio FROM #sol) LIKE 'ANU-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'
              AND (SELECT saleFolio FROM #sol) = (SELECT v FROM #ctx WHERE k = 'f1') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: la solicitud del cajero queda pendiente con su folio ANU-AAAA-NNNNNN', @ok, N'respuesta de la solicitud';
INSERT INTO #ctx (k, v) SELECT 'anu1', folio FROM #sol;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_anulacion_venta AS s JOIN #v ON #v.id_venta = s.id_venta AND #v.n = 1
                            WHERE s.estado = 'pending' AND s.motivo = N'Cobro duplicado' AND s.referencia_evidencia = N'ticket-1.pdf' AND s.id_cuenta_solicita = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001')
                              AND dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) = (SELECT folio FROM #sol)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: la fila guarda motivo limpio, evidencia, solicitante y el folio derivado', @ok, N'fila de la solicitud';
SET @ok = CASE WHEN (SELECT CHECKSUM_AGG(CHECKSUM(v.id_venta, v.estado, v.monto_total, v.folio_recibo)) FROM dbo.venta AS v) = @h0 AND (SELECT COUNT(*) FROM dbo.linea_venta) = @l0
              AND (SELECT COUNT(*) FROM dbo.movimiento_inventario) = @m0 AND (SELECT SUM(existencia) FROM dbo.medicamento) = @s0 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: la venta, sus lineas, los movimientos y las existencias no cambian con la solicitud', @ok, N'huella cambiada';
SET @ok = CASE WHEN dbo.fn_venta_anulada((SELECT id_venta FROM #v WHERE n = 1)) = 0 AND (SELECT status FROM dbo.vw_recibos_caja WHERE folio = (SELECT v FROM #ctx WHERE k = 'f1')) = N'Anulación solicitada' THEN 1 ELSE 0 END;
EXEC #verificar N'Pendiente: la venta aun no esta anulada y el recibo dice "Anulación solicitada"', @ok, N'estado del recibo';

-- Un identificador de mas de seis cifras no repite el folio de otro (el folio no se trunca) xd
SET @ok = CASE WHEN dbo.fn_folio_anulacion(1234567, '2026-12-05T12:00:00') = 'ANU-2026-1234567' AND dbo.fn_folio_anulacion(234567, '2026-12-05T12:00:00') = 'ANU-2026-234567'
              AND dbo.fn_folio_anulacion(1234567, '2026-12-05T12:00:00') <> dbo.fn_folio_anulacion(234567, '2026-12-05T12:00:00') THEN 1 ELSE 0 END;
EXEC #verificar N'El folio ANU de mas de seis cifras no se trunca ni se repite', @ok, N'folio truncado';
-- Rechazos: ninguna escribe nada xd
DECLARE @c0 int = (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta);
EXEC #esperar N'CA-02: un motivo solo de espacios se rechaza (51230)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f2}'', @motivo = N''   '';', 51230;
EXEC #esperar N'CA-02: un motivo solo de tabuladores y saltos se rechaza (51230)', N'DECLARE @m nvarchar(50) = NCHAR(9) + NCHAR(10) + NCHAR(13); EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f2}'', @motivo = @m;', 51230;
EXEC #esperar N'CA-02: sin motivo (nulo) se rechaza (51230)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f2}'', @motivo = NULL;', 51230;
EXEC #esperar N'Un motivo de 301 caracteres se rechaza (51230)', N'DECLARE @m nvarchar(400) = N''x'' + REPLICATE(N''y'', 300); EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f2}'', @motivo = @m;', 51230;
EXEC #esperar N'Una evidencia de 301 caracteres se rechaza (51230)', N'DECLARE @m nvarchar(400) = REPLICATE(N''e'', 301); EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f2}'', @motivo = N''ok'', @referencia_evidencia = @m;', 51230;
EXEC #esperar N'Un folio de venta mal formado se rechaza (51230)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''abc'', @motivo = N''ok'';', 51230;
EXEC #esperar N'Sin folio de venta se rechaza (51230)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = NULL, @motivo = N''ok'';', 51230;
EXEC #esperar N'Una venta que no existe se rechaza (51231)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''VTA-2096-999999'', @motivo = N''ok'';', 51231;
EXEC #esperar N'PROVISIONAL (SPEC-016): la venta de otro cajero se responde como inexistente (51231)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f9}'', @motivo = N''ok'';', 51231;
EXEC #esperar N'CA-03: una segunda solicitud con la primera pendiente se rechaza (51232)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f1}'', @motivo = N''otra vez'';', 51232;
EXEC #esperar N'Sin identificador del cajero (51009)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = NULL, @folio_venta = ''{f2}'', @motivo = N''ok'';', 51009;
EXEC #esperar N'El administrador no puede solicitar como cajero (51037)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{adm}'', @folio_venta = ''{f2}'', @motivo = N''ok'';', 51037;
EXEC #esperar N'Recepcion no puede solicitar una anulacion (51037)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{rec}'', @folio_venta = ''{f2}'', @motivo = N''ok'';', 51037;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta) = @c0 AND (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta s JOIN #v ON #v.id_venta = s.id_venta AND #v.n = 1 WHERE s.estado = 'pending') = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02 y CA-03: ningun rechazo escribio una fila y sigue una sola pendiente de la venta', @ok, N'filas distintas';
SET @ok = CASE WHEN (SELECT CHECKSUM_AGG(CHECKSUM(v.id_venta, v.estado, v.monto_total, v.folio_recibo)) FROM dbo.venta AS v) = @h0 AND (SELECT COUNT(*) FROM dbo.linea_venta) = @l0 THEN 1 ELSE 0 END;
EXEC #verificar N'Los rechazos tampoco tocan las ventas', @ok, N'huella';
GO

-- ===== Decision xd
DECLARE @ok bit;
DECLARE @f1 varchar(20) = (SELECT v FROM #ctx WHERE k = 'f1'), @a1 varchar(20) = (SELECT v FROM #ctx WHERE k = 'anu1'), @f5v varchar(20) = (SELECT v FROM #ctx WHERE k = 'f6');
EXEC #esperar N'Una decision sin motivo se rechaza al aprobar (51237)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''{anu1}'', @decision = ''approved'', @motivo = N''  '';', 51237;
EXEC #esperar N'CA-06: una decision sin motivo se rechaza al rechazar (51237)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''{anu1}'', @decision = ''rejected'', @motivo = NULL;', 51237;
EXEC #esperar N'Una decision distinta de aprobar o rechazar se rechaza (51237)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''{anu1}'', @decision = ''pending'', @motivo = N''x'';', 51237;
EXEC #esperar N'Un motivo de decision de 501 caracteres se rechaza (51237)', N'DECLARE @m nvarchar(600) = REPLICATE(N''m'', 501); EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''{anu1}'', @decision = ''approved'', @motivo = @m;', 51237;
EXEC #esperar N'Un folio ANU mal formado no existe (51234)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''ANU-1'', @decision = ''approved'', @motivo = N''x'';', 51234;
EXEC #esperar N'Un folio ANU con identificador de ocho cifras no existe y no se confunde con otro (51234)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''ANU-2026-99999999'', @decision = ''approved'', @motivo = N''x'';', 51234;
EXEC #esperar N'Un folio ANU con letras al final no existe (51234)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''ANU-2026-000001x'', @decision = ''approved'', @motivo = N''x'';', 51234;
EXEC #esperar N'Un folio ANU inexistente no existe (51234)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''ANU-2096-999999'', @decision = ''approved'', @motivo = N''x'';', 51234;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta s JOIN dbo.venta v ON v.id_venta = s.id_venta WHERE v.folio_recibo = @f1 AND s.estado = 'pending') = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Los rechazos de la decision dejan la solicitud pendiente', @ok, N'estado cambiado';
-- CA-10: quien no es administrador no decide xd
EXEC #esperar N'CA-10: el cajero no decide una anulacion (51040)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{caj}'', @folio_anulacion = ''{anu1}'', @decision = ''approved'', @motivo = N''x'';', 51040;
EXEC #esperar N'CA-10: recepcion no decide una anulacion (51040)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{rec}'', @folio_anulacion = ''{anu1}'', @decision = ''approved'', @motivo = N''x'';', 51040;
EXEC #esperar N'Sin identificador del administrador (51041)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = NULL, @folio_anulacion = ''{anu1}'', @decision = ''approved'', @motivo = N''x'';', 51041;
-- Aprobar: solo marca xd
DELETE FROM #dec;
INSERT INTO #dec EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = 'ADM-00001', @folio_anulacion = @a1, @decision = 'approved', @motivo = N'  Se cobro dos veces  ';
SET @ok = CASE WHEN (SELECT [status] FROM #dec) = 'approved' AND (SELECT saleVoided FROM #dec) = 1 AND (SELECT decisionReason FROM #dec) = N'Se cobro dos veces' AND (SELECT saleFolio FROM #dec) = @f1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: aprobar con motivo registra la decision y la venta queda anulada', @ok, N'respuesta de la decision';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_anulacion_venta s WHERE s.estado = 'approved' AND dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) = @a1
                            AND s.id_cuenta_decide = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001') AND s.nota_decision = N'Se cobro dos veces' AND s.fecha_decision >= s.fecha_solicitud) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: la fila guarda quien decide, cuando y el motivo', @ok, N'fila de la decision';
SET @ok = CASE WHEN (SELECT status FROM dbo.vw_recibos_caja WHERE folio = @f1) = N'Anulación aprobada' AND dbo.fn_venta_anulada((SELECT id_venta FROM #v WHERE n = 1)) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'D-118: el recibo dice "Anulación aprobada" y fn_venta_anulada la marca', @ok, N'marca de anulada';
SET @ok = CASE WHEN (SELECT CHECKSUM_AGG(CHECKSUM(v.id_venta, v.estado, v.monto_total, v.folio_recibo)) FROM dbo.venta AS v) = (SELECT CAST(v AS bigint) FROM #ctx WHERE k = 'h0') AND (SELECT COUNT(*) FROM dbo.linea_venta) = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'l0')
              AND (SELECT COUNT(*) FROM dbo.movimiento_inventario) = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'm0') AND (SELECT SUM(existencia) FROM dbo.medicamento) = (SELECT CAST(v AS decimal(18,2)) FROM #ctx WHERE k = 's0') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05 y D-118: aprobar no devuelve dinero ni inventario: ventas, lineas, movimientos y existencias igual que al inicio (P-07 abierta)', @ok, N'huella cambiada';
EXEC #esperar N'CA-07: decidir de nuevo una aprobada se rechaza (51235)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''{anu1}'', @decision = ''rejected'', @motivo = N''cambio de opinion'';', 51235;
SET @ok = CASE WHEN (SELECT s.estado FROM dbo.solicitud_anulacion_venta s WHERE dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) = @a1) = 'approved' AND (SELECT nota_decision FROM dbo.solicitud_anulacion_venta s WHERE dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) = @a1) = N'Se cobro dos veces' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: la primera decision se conserva', @ok, N'decision cambiada';
EXEC #esperar N'PROVISIONAL (SPEC-016): una venta ya anulada no admite otra solicitud (51233)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f1}'', @motivo = N''otra'';', 51233;
-- Rechazar y la ultima solicitud manda xd
DECLARE @a2 varchar(20), @a3 varchar(20), @f2v varchar(20) = (SELECT v FROM #ctx WHERE k = 'f2');
DELETE FROM #sol;
INSERT INTO #sol EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = 'CAJ-00001', @folio_venta = @f2v, @motivo = N'Producto equivocado';
SET @a2 = (SELECT folio FROM #sol);
DELETE FROM #dec;
INSERT INTO #dec EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = 'ADM-00001', @folio_anulacion = @a2, @decision = 'rejected', @motivo = N'La receta coincide';
SET @ok = CASE WHEN (SELECT [status] FROM #dec) = 'rejected' AND (SELECT saleVoided FROM #dec) = 0 AND (SELECT status FROM dbo.vw_recibos_caja WHERE folio = (SELECT v FROM #ctx WHERE k = 'f2')) = N'Anulación rechazada' THEN 1 ELSE 0 END;
EXEC #verificar N'Rechazar con motivo: la venta no queda anulada y el recibo dice "Anulación rechazada"', @ok, N'rechazo';
DELETE FROM #sol;
INSERT INTO #sol EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = 'CAJ-00001', @folio_venta = @f2v, @motivo = N'Segunda solicitud tras el rechazo';
SET @a3 = (SELECT folio FROM #sol);
SET @ok = CASE WHEN @a3 <> @a2 AND (SELECT status FROM dbo.vw_recibos_caja WHERE folio = (SELECT v FROM #ctx WHERE k = 'f2')) = N'Anulación solicitada' THEN 1 ELSE 0 END;
EXEC #verificar N'La ultima solicitud manda: tras un rechazo se admite otra y el recibo dice "Anulación solicitada"', @ok, N'ultima solicitud';
DELETE FROM #dec;
INSERT INTO #dec EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = 'ADM-00001', @folio_anulacion = @a3, @decision = 'approved', @motivo = N'Ahora si procede';
SET @ok = CASE WHEN (SELECT saleVoided FROM #dec) = 1 AND (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta s JOIN #v ON #v.id_venta = s.id_venta AND #v.n = 2) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'La venta con un rechazo y luego una aprobacion queda anulada y conserva las dos solicitudes', @ok, N'dos solicitudes';
-- CA-09: quien solicito no decide xd
INSERT INTO dbo.solicitud_anulacion_venta (id_venta, id_cuenta_solicita, motivo, estado) SELECT id_venta, (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001'), N'Solicitud del propio administrador', 'pending' FROM #v WHERE n = 3;
DECLARE @a_adm varchar(20) = (SELECT TOP (1) dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) FROM dbo.solicitud_anulacion_venta s JOIN #v ON #v.id_venta = s.id_venta AND #v.n = 3);
INSERT INTO #ctx (k, v) VALUES ('anu_adm', @a_adm);
EXEC #esperar N'CA-09: el administrador que solicito no decide su propia solicitud (51236)', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''{anu_adm}'', @decision = ''approved'', @motivo = N''x'';', 51236;
-- Inmutabilidad xd
EXEC #esperar N'RN-17: una solicitud decidida no se cambia (51238)', N'UPDATE dbo.solicitud_anulacion_venta SET motivo = N''cambiado'' WHERE estado = ''approved'' AND id_solicitud_anulacion_venta = (SELECT MIN(id_solicitud_anulacion_venta) FROM dbo.solicitud_anulacion_venta WHERE estado = ''approved'');', 51238;
EXEC #esperar N'RN-17: una solicitud decidida no vuelve a pendiente (51238)', N'UPDATE dbo.solicitud_anulacion_venta SET estado = ''pending'' WHERE estado = ''rejected'';', 51238;
EXEC #esperar N'RN-17: una solicitud pendiente no cambia su motivo (51238)', N'UPDATE dbo.solicitud_anulacion_venta SET motivo = N''cambiado'' WHERE estado = ''pending'';', 51238;
EXEC #esperar N'RN-17: ninguna solicitud se borra (51238)', N'DELETE FROM dbo.solicitud_anulacion_venta WHERE estado = ''pending'';', 51238;
EXEC #esperar N'RN-17: ninguna solicitud decidida se borra (51238)', N'DELETE FROM dbo.solicitud_anulacion_venta WHERE estado = ''approved'';', 51238;
EXEC #esperar N'CA-15: la aplicacion no actualiza las solicitudes (permiso denegado, 229)', N'UPDATE dbo.solicitud_anulacion_venta SET motivo = N''x'';', 229, NULL, 1;
EXEC #esperar N'CA-15: la aplicacion no borra solicitudes (229)', N'DELETE FROM dbo.solicitud_anulacion_venta;', 229, NULL, 1;
EXEC #esperar N'CA-15: la aplicacion no lee las tablas de solicitudes directo (229)', N'SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta;', 229, NULL, 1;
EXEC #esperar N'CA-15: la aplicacion no lee la vista de la cola directo (229)', N'SELECT COUNT(*) FROM dbo.vw_admin_cola_revision;', 229, NULL, 1;
EXEC #esperar N'CA-15: la aplicacion si ejecuta la solicitud (envoltorio) como cajero', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''{f4}'', @motivo = N''Desde la aplicacion'';', 0, NULL, 1;
-- La decision tambien corre como la aplicacion: un cajero pide, el administrador decide, y la aplicacion no tiene permiso de UPDATE sobre la tabla xd
DECLARE @a_app varchar(20);
DELETE FROM #sol;
INSERT INTO #sol EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = 'CAJ-00001', @folio_venta = @f5v, @motivo = N'Para decidir como la aplicacion';
SET @a_app = (SELECT folio FROM #sol);
INSERT INTO #ctx (k, v) VALUES ('anu_app', @a_app);
EXEC #esperar N'CA-15: la aplicacion si ejecuta la decision (envoltorio) como administrador', N'EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = ''{adm}'', @folio_anulacion = ''{anu_app}'', @decision = ''rejected'', @motivo = N''No procede'';', 0, NULL, 1;
SET @ok = CASE WHEN (SELECT s.estado FROM dbo.solicitud_anulacion_venta s WHERE dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) = @a_app) = 'rejected' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-15: la decision tomada como la aplicacion quedo guardada por el procedimiento', @ok, N'decision de la aplicacion';
GO

-- ===== Lista propia del cajero xd
DECLARE @ok bit, @t int, @t2 int, @caj2v varchar(20) = (SELECT v FROM #ctx WHERE k = 'caj2');
DELETE FROM #own;
INSERT INTO #own EXEC dbo.usp_listar_anulaciones_caja @identificador_cajero = 'CAJ-00001', @pagina = 1, @tamano = 100, @total = @t OUTPUT;
SET @ok = CASE WHEN @t = (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta s JOIN dbo.cuenta_usuario cu ON cu.id_cuenta_usuario = s.id_cuenta_solicita WHERE cu.identificador_institucional = 'CAJ-00001')
              AND (SELECT COUNT(*) FROM #own) = CASE WHEN @t > 100 THEN 100 ELSE @t END AND EXISTS (SELECT 1 FROM #own WHERE folio = (SELECT v FROM #ctx WHERE k = 'anu1') AND [status] = 'approved' AND evidence = N'ticket-1.pdf') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10 y CA-04: el cajero lista solo sus solicitudes, con su estado y evidencia', @ok, N'lista propia';
DELETE FROM #own;
INSERT INTO #own EXEC dbo.usp_listar_anulaciones_caja @identificador_cajero = @caj2v, @total = @t2 OUTPUT;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #own WHERE folio = (SELECT v FROM #ctx WHERE k = 'anu1')) AND @t2 = (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta s JOIN dbo.cuenta_usuario cu ON cu.id_cuenta_usuario = s.id_cuenta_solicita WHERE cu.identificador_institucional = (SELECT v FROM #ctx WHERE k = 'caj2')) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10: otro cajero no ve las solicitudes del primero', @ok, N'fuga entre cajeros';
DELETE FROM #own;
INSERT INTO #own EXEC dbo.usp_listar_anulaciones_caja @identificador_cajero = 'CAJ-00001', @pagina = 2, @tamano = 2, @total = @t2 OUTPUT;
SET @ok = CASE WHEN @t2 = @t AND (SELECT COUNT(*) FROM #own) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'Lista propia: la pagina 2 de tamano 2 trae dos filas y el total no cambia', @ok, N'paginacion';
EXEC #esperar N'CA-10: el administrador no usa la lista del cajero (51037)', N'DECLARE @t int; EXEC dbo.usp_listar_anulaciones_caja @identificador_cajero = ''{adm}'', @total = @t OUTPUT;', 51037;
EXEC #esperar N'Lista propia: un tamano de pagina fuera de rango se rechaza (51181)', N'DECLARE @t int; EXEC dbo.usp_listar_anulaciones_caja @identificador_cajero = ''{caj}'', @tamano = 101, @total = @t OUTPUT;', 51181;
GO

-- ===== Cola de revision e incidencias xd
DECLARE @ok bit, @t int, @t2 int, @n0 int;
DECLARE @a_pend varchar(20) = (SELECT TOP (1) dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) FROM dbo.solicitud_anulacion_venta s JOIN #v ON #v.id_venta = s.id_venta AND #v.n = 4 WHERE s.estado = 'pending');
DELETE FROM #q;
INSERT INTO #q EXEC dbo.usp_listar_cola_revision @identificador_administrador = 'ADM-00001', @pagina = 1, @tamano = 100, @total = @t OUTPUT;
SET @ok = CASE WHEN @t = (SELECT COUNT(*) FROM dbo.vw_admin_cola_revision) AND @t > 0 AND (SELECT COUNT(*) FROM #q) = CASE WHEN @t > 100 THEN 100 ELSE @t END THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12: el total de la cola es el de la vista y la pagina trae sus filas', @ok, N'total de la cola';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #q WHERE kind = 'void_request' AND folio = @a_pend AND saleFolio = (SELECT v FROM #ctx WHERE k = 'f4') AND saleTotal = 104.00 AND requester = 'CAJ-00001' AND [status] = 'pending') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12: una solicitud pendiente aparece con su folio ANU, el folio de la venta, el total y quien la pidio', @ok, N'fila de la solicitud';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM #q WHERE folio = (SELECT v FROM #ctx WHERE k = 'anu1')) AND NOT EXISTS (SELECT 1 FROM #q WHERE kind = 'void_request' AND [status] <> 'pending') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12: una solicitud ya decidida no esta en la cola', @ok, N'decidida en la cola';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #q WHERE kind = 'void_request') = (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta WHERE estado = 'pending')
              AND (SELECT COUNT(*) FROM #q WHERE kind = 'sale_incident') = (SELECT COUNT(*) FROM dbo.incidencia_venta WHERE estado_revision = 'open')
              AND (SELECT COUNT(*) FROM #q WHERE kind = 'custom_service_repeat') = (SELECT COUNT(*) FROM dbo.vw_revision_administrador WHERE tipo_revision = N'Servicio personalizado repetido') THEN 1 ELSE 0 END;
EXEC #verificar N'Cola: cada tipo trae exactamente sus pendientes (anulaciones, incidencias abiertas y servicios personalizados repetidos)', @ok, N'conteo por tipo';
DELETE FROM #q;
INSERT INTO #q EXEC dbo.usp_listar_cola_revision @identificador_administrador = 'ADM-00001', @tipo = 'void_request', @tamano = 100, @total = @t2 OUTPUT;
SET @ok = CASE WHEN @t2 = (SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta WHERE estado = 'pending') AND NOT EXISTS (SELECT 1 FROM #q WHERE kind <> 'void_request') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12: el filtro por tipo devuelve solo anulaciones y su total', @ok, N'filtro por tipo';
EXEC #esperar N'Cola: un tipo desconocido se rechaza (51181)', N'DECLARE @t int; EXEC dbo.usp_listar_cola_revision @identificador_administrador = ''{adm}'', @tipo = ''otro'', @total = @t OUTPUT;', 51181;
EXEC #esperar N'Cola: el cajero no la lee (51040)', N'DECLARE @t int; EXEC dbo.usp_listar_cola_revision @identificador_administrador = ''{caj}'', @total = @t OUTPUT;', 51040;
EXEC #esperar N'Cola: recepcion no la lee (51040)', N'DECLARE @t int; EXEC dbo.usp_listar_cola_revision @identificador_administrador = ''{rec}'', @total = @t OUTPUT;', 51040;
EXEC #esperar N'Cola: una pagina 0 se rechaza (51181)', N'DECLARE @t int; EXEC dbo.usp_listar_cola_revision @identificador_administrador = ''{adm}'', @pagina = 0, @total = @t OUTPUT;', 51181;
-- La cola publica no cambia: vw_revision_administrador conserva sus seis columnas xd
SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.vw_revision_administrador')) = 6 THEN 1 ELSE 0 END;
EXEC #verificar N'vw_revision_administrador conserva sus seis columnas (la sigue leyendo /admin-review)', @ok, N'columnas';
-- Una decision saca el elemento de la cola xd
SET @n0 = @t;
EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = 'ADM-00001', @folio_anulacion = @a_pend, @decision = 'rejected', @motivo = N'No procede';
DELETE FROM #q;
INSERT INTO #q EXEC dbo.usp_listar_cola_revision @identificador_administrador = 'ADM-00001', @tamano = 100, @total = @t2 OUTPUT;
SET @ok = CASE WHEN @t2 = (SELECT COUNT(*) FROM dbo.vw_admin_cola_revision) AND NOT EXISTS (SELECT 1 FROM #q WHERE folio = @a_pend) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12: tras decidir, el conteo de la cola sigue siendo el de la vista y el elemento ya no esta', @ok, N'cola despues de decidir';
-- Incidencias xd
INSERT INTO dbo.incidencia_venta (id_venta, id_cuenta_reporta, descripcion) SELECT id_venta, (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001'), N'Faltante de prueba' FROM #v WHERE n = 5;
DECLARE @inc int = SCOPE_IDENTITY();
INSERT INTO #ctx (k, v) VALUES ('inc', CAST(@inc AS nvarchar(10)));
DELETE FROM #q;
INSERT INTO #q EXEC dbo.usp_listar_cola_revision @identificador_administrador = 'ADM-00001', @tipo = 'sale_incident', @tamano = 100, @total = @t OUTPUT;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #q WHERE referenceId = @inc AND [status] = 'open' AND description = N'Faltante de prueba') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12: la incidencia abierta aparece en la cola', @ok, N'incidencia';
EXEC #esperar N'CA-14: revisar una incidencia sin motivo se rechaza (51237)', N'EXEC dbo.usp_revisar_incidencia_venta @identificador_administrador = ''{adm}'', @id_incidencia = {inc}, @motivo = N'' '';', 51237;
EXEC #esperar N'Revisar una incidencia que no existe (51239)', N'EXEC dbo.usp_revisar_incidencia_venta @identificador_administrador = ''{adm}'', @id_incidencia = 2147483647, @motivo = N''x'';', 51239;
EXEC #esperar N'El cajero no revisa incidencias (51040)', N'EXEC dbo.usp_revisar_incidencia_venta @identificador_administrador = ''{caj}'', @id_incidencia = {inc}, @motivo = N''x'';', 51040;
SET @ok = CASE WHEN (SELECT estado_revision FROM dbo.incidencia_venta WHERE id_incidencia_venta = @inc) = 'open' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-14: los rechazos dejan la incidencia abierta', @ok, N'incidencia cambiada';
DELETE FROM #inc;
INSERT INTO #inc EXEC dbo.usp_revisar_incidencia_venta @identificador_administrador = 'ADM-00001', @id_incidencia = @inc, @motivo = N'Se corrigio el conteo';
SET @ok = CASE WHEN (SELECT [status] FROM #inc) = 'reviewed' AND EXISTS (SELECT 1 FROM dbo.incidencia_venta WHERE id_incidencia_venta = @inc AND estado_revision = 'reviewed' AND resultado_revision = N'Se corrigio el conteo'
                   AND id_cuenta_revisa = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001') AND fecha_revision IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-14: con motivo la incidencia queda revisada con quien la reviso y cuando', @ok, N'incidencia revisada';
EXEC #esperar N'Una incidencia ya revisada no se revisa otra vez (51240)', N'EXEC dbo.usp_revisar_incidencia_venta @identificador_administrador = ''{adm}'', @id_incidencia = {inc}, @motivo = N''otra'';', 51240;
DELETE FROM #q;
INSERT INTO #q EXEC dbo.usp_listar_cola_revision @identificador_administrador = 'ADM-00001', @tipo = 'sale_incident', @tamano = 100, @total = @t2 OUTPUT;
SET @ok = CASE WHEN @t2 = @t - 1 AND NOT EXISTS (SELECT 1 FROM #q WHERE referenceId = @inc) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-14: la incidencia revisada sale del conteo pendiente', @ok, N'conteo de incidencias';
GO

-- ===== Expediente (SPEC-018, D-42) xd
DECLARE @ok bit, @n int, @e int;
DECLARE @pac int = (SELECT CAST(v AS int) FROM #ctx WHERE k = 'pac'), @run varchar(8) = (SELECT v FROM #ctx WHERE k = 'run');
DECLARE @doc int = (SELECT TOP (1) d.id_doctor FROM dbo.doctor AS d ORDER BY d.id_doctor);
DECLARE @esp smallint = (SELECT TOP (1) id_especialidad FROM dbo.doctor WHERE id_doctor = @doc);
IF @esp IS NULL SET @esp = (SELECT TOP (1) id_especialidad FROM dbo.especialidad ORDER BY id_especialidad);
DECLARE @room smallint = (SELECT TOP (1) id_consultorio FROM dbo.consultorio ORDER BY id_consultorio);
DECLARE @turno tinyint = (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning');
DECLARE @pol smallint = (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC);
DECLARE @cta_rec int = (SELECT TOP (1) id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.expediente_medico (id_paciente, tipo_sangre) VALUES (@pac, 'O+');
DECLARE @exp int = SCOPE_IDENTITY();
INSERT INTO dbo.padecimiento_paciente (id_expediente_medico, numero_linea, descripcion, id_doctor_registra) VALUES (@exp, 1, N'Hipertension de prueba', @doc);
INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_doctor_registra) VALUES (@exp, 1, N'Penicilina de prueba', 'clinician', @doc);
INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_cuenta_reporta) VALUES (@exp, 2, N'Polen de prueba', 'self_reported', @cta_rec);
-- Tres citas: una con consulta en curso, una incompleta y una emitida; cada receta no emitida lleva un centinela en cada columna de contenido xd
CREATE TABLE #ci (n int PRIMARY KEY, id_cita int, folio varchar(20));
DECLARE @k int = 1, @estado tinyint, @ini datetime2(3), @idc int, @fc varchar(20);
WHILE @k <= 3
BEGIN
    SET @estado = CASE @k WHEN 1 THEN 2 WHEN 2 THEN 8 ELSE 6 END;
    SET @ini = DATEADD(day, @k, CAST('2095-03-01T16:00:00' AS datetime2(3)));
    SET @fc = CONCAT('CIT-2095-', RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6));
    INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita, fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@fc, @pac, @doc, @esp, @room, @turno, @pol, @estado, @ini, DATEADD(minute, 120, @ini), 300.00, DATEADD(hour, 8, DATEADD(day, -3, @ini)), @cta_rec, DATEADD(day, -3, @ini));
    SET @idc = SCOPE_IDENTITY();
    INSERT INTO #ci (n, id_cita, folio) VALUES (@k, @idc, @fc);
    SET @k += 1;
END;
INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico, estado, peso_kg, estatura_cm, hallazgos, diagnostico, tratamiento, observaciones, duracion_tratamiento)
SELECT id_cita, @doc, @exp, 'in_progress', 91.1, 181.1, N'SENTINELA-HALLAZGO-EN-CURSO', N'SENTINELA-DIAGNOSTICO-EN-CURSO', N'SENTINELA-TRATAMIENTO-EN-CURSO', N'SENTINELA-NOTAS-EN-CURSO', N'SENTINELA-DURACION-EN-CURSO' FROM #ci WHERE n = 1;
INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico, estado, peso_kg, estatura_cm, hallazgos, diagnostico, tratamiento, observaciones, duracion_tratamiento)
SELECT id_cita, @doc, @exp, 'in_progress', 92.2, 182.2, N'SENTINELA-HALLAZGO-INCOMPLETA', N'SENTINELA-DIAGNOSTICO-INCOMPLETA', N'SENTINELA-TRATAMIENTO-INCOMPLETA', N'SENTINELA-NOTAS-INCOMPLETA', N'SENTINELA-DURACION-INCOMPLETA' FROM #ci WHERE n = 2;
DECLARE @r_inc int = (SELECT r.id_receta FROM dbo.receta r JOIN #ci ON #ci.id_cita = r.id_cita AND #ci.n = 2);
DECLARE @r_cur int = (SELECT r.id_receta FROM dbo.receta r JOIN #ci ON #ci.id_cita = r.id_cita AND #ci.n = 1);
INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones) VALUES (@r_inc, 1, N'SENTINELA-MEDICAMENTO-INCOMPLETA', N'SENTINELA-INSTRUCCION-INCOMPLETA'), (@r_cur, 1, N'SENTINELA-MEDICAMENTO-EN-CURSO', N'SENTINELA-INSTRUCCION-EN-CURSO');
INSERT INTO dbo.partida_servicio_receta (id_receta, numero_linea, texto_servicio, indicacion) VALUES (@r_inc, 1, N'SENTINELA-SERVICIO-INCOMPLETA', N'SENTINELA-INDICACION-INCOMPLETA'), (@r_cur, 1, N'SENTINELA-SERVICIO-EN-CURSO', N'SENTINELA-INDICACION-EN-CURSO');
UPDATE dbo.receta SET estado = 'incomplete' WHERE id_receta = @r_inc;
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, estado_caso)
SELECT id_cita, @r_inc, 'doctor', (SELECT TOP (1) cu.id_cuenta_usuario FROM dbo.empleado e JOIN dbo.cuenta_usuario cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE e.id_empleado = @doc), DATEADD(day, 2, CAST('2095-03-01T18:00:00' AS datetime2(3))), N'SENTINELA-MOTIVO-CASO', 'partial', 'awaiting_choice' FROM #ci WHERE n = 2;
INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico, estado, peso_kg, estatura_cm, hallazgos, diagnostico, tratamiento, observaciones)
SELECT id_cita, @doc, @exp, 'in_progress', 70.5, 170.5, N'Hallazgo emitido', N'DIAGNOSTICO-EMITIDA', N'Tratamiento emitido', N'Notas emitidas' FROM #ci WHERE n = 3;
DECLARE @r_emi int = (SELECT r.id_receta FROM dbo.receta r JOIN #ci ON #ci.id_cita = r.id_cita AND #ci.n = 3);
INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones) VALUES (@r_emi, 1, N'MEDICAMENTO-EMITIDA', N'INSTRUCCION-EMITIDA');
UPDATE dbo.receta SET estado = 'issued', folio = CONCAT('REC-2095-', RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_receta AS varchar(6)), 6)),
       fecha_emision = DATEADD(minute, 90, CAST('2095-03-04T16:00:00' AS datetime2(3))), desenlace = N'completed', nombre_doctor_congelado = N'Doctor de prueba',
       cedula_doctor_congelada = 'CED1234567', nombre_paciente_congelado = N'Paciente de prueba', edad_paciente_anios = 40, duracion_tratamiento = N'7 dias'
WHERE id_receta = @r_emi;
INSERT INTO dbo.registro_salud_autorreportado (id_paciente, estatura_cm, peso_kg, contexto_registro, id_cuenta_reporta) VALUES (@pac, 165.0, 60.00, 'profile_update', @cta_rec);
-- Una venta anulada del paciente (la numero 1 de las ventas) ya esta anulada arriba xd
DECLARE @bita int = (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta) + (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) + (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta) + (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
INSERT INTO #ctx (k, v) VALUES ('bita', CAST(@bita AS nvarchar(20)));
DECLARE @json nvarchar(max) = N'';
DELETE FROM #e1; INSERT INTO #e1 EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac, @conjunto = 1;
DELETE FROM #e2; INSERT INTO #e2 EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac, @conjunto = 2;
DELETE FROM #e3; INSERT INTO #e3 EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac, @conjunto = 3;
DELETE FROM #e4; INSERT INTO #e4 EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac, @conjunto = 4;
DELETE FROM #e5; INSERT INTO #e5 EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac, @conjunto = 5;
DELETE FROM #e6; INSERT INTO #e6 EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac, @conjunto = 6;
DELETE FROM #e7; INSERT INTO #e7 EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac, @conjunto = 7;
DELETE FROM #e8; INSERT INTO #e8 EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac, @conjunto = 8;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #e1) = 1 AND (SELECT fullName FROM #e1) = CONCAT(N'Prueba Revision', @run) AND (SELECT bloodType FROM #e1) = 'O+' AND (SELECT hasAccount FROM #e1) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06 y UI-A09: el encabezado trae nombre, tipo de sangre y si tiene cuenta', @ok, N'encabezado';
SET @ok = CASE WHEN (SELECT source FROM #e2 WHERE description = N'Penicilina de prueba') = N'Registrado por el médico en consulta'
              AND (SELECT source FROM #e2 WHERE description = N'Hipertension de prueba') = N'Registrado por el médico en consulta'
              AND (SELECT source FROM #e2 WHERE description = N'Polen de prueba') = N'Reportado por el tutor'
              AND (SELECT source FROM #e2 WHERE kind = 'measurement') = N'Reportado por el tutor'
              AND (SELECT description FROM #e2 WHERE kind = 'measurement') = N'Estatura 165.0 cm, Peso 60.00 kg' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-12 y D-61: cada dato de salud lleva su fuente (medico en consulta o reportado) y su medicion', @ok, N'fuentes de salud';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #e3) = 3 AND (SELECT consultationNote FROM #e3 WHERE consultationState = 'in_progress') = N'Consulta en curso — visible solo para el médico asignado'
              AND (SELECT prescriptionFolio FROM #e3 WHERE consultationState = 'in_progress') IS NULL AND (SELECT caseState FROM #e3 WHERE consultationState = 'in_progress') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: la consulta en curso sale solo como cita con el texto fijo, sin folio de receta ni datos de caso', @ok, N'consulta en curso';
SET @ok = CASE WHEN (SELECT caseState FROM #e3 WHERE consultationState = 'incomplete') = 'awaiting_choice' AND (SELECT careProvided FROM #e3 WHERE consultationState = 'incomplete') = 'partial'
              AND (SELECT prescriptionFolio FROM #e3 WHERE consultationState = 'incomplete') IS NULL AND (SELECT consultationNote FROM #e3 WHERE consultationState = 'incomplete') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: la consulta incompleta muestra su estado y los datos del caso, sin folio de receta ni contenido', @ok, N'consulta incompleta';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #e4) = 1 AND (SELECT diagnosis FROM #e4) = N'DIAGNOSTICO-EMITIDA' AND (SELECT prescriptionFolio FROM #e3 WHERE consultationState = 'issued') = (SELECT folio FROM #e4)
              AND (SELECT COUNT(*) FROM #e5) = 1 AND (SELECT itemText FROM #e5) = N'MEDICAMENTO-EMITIDA' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-08: solo la receta emitida sale, con su diagnostico y sus lineas', @ok, N'receta emitida';
SET @json = CONCAT((SELECT * FROM #e1 FOR JSON AUTO), (SELECT * FROM #e2 FOR JSON AUTO), (SELECT * FROM #e3 FOR JSON AUTO), (SELECT * FROM #e4 FOR JSON AUTO), (SELECT * FROM #e5 FOR JSON AUTO),
                   (SELECT * FROM #e6 FOR JSON AUTO), (SELECT * FROM #e7 FOR JSON AUTO), (SELECT * FROM #e8 FOR JSON AUTO));
SET @ok = CASE WHEN @json NOT LIKE N'%SENTINELA%' AND @json NOT LIKE N'%91.1%' AND @json NOT LIKE N'%92.2%' AND @json NOT LIKE N'%181.1%' AND @json NOT LIKE N'%182.2%' AND @json LIKE N'%DIAGNOSTICO-EMITIDA%' THEN 1 ELSE 0 END;
EXEC #verificar N'D-42: ningun centinela de la consulta en curso ni de la incompleta aparece en ninguno de los ocho conjuntos', @ok, N'un centinela salio';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #e8) = 1 AND (SELECT voided FROM #e8) = 1 AND (SELECT total FROM #e8) = 101.00 THEN 1 ELSE 0 END;
EXEC #verificar N'D-118: la venta anulada del paciente sale marcada y su total no se resta', @ok, N'ventas del expediente';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta) + (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) + (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta) + (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo) = @bita THEN 1 ELSE 0 END;
EXEC #verificar N'CA-15: leer un expediente no deja filas de bitacora (P-12 abierta)', @ok, N'la lectura escribio';
-- La lectura completa (sin @conjunto) tambien corre xd
BEGIN TRY
    EXEC dbo.usp_expediente_paciente @identificador_administrador = 'ADM-00001', @id_paciente = @pac;
    EXEC #verificar N'La lectura completa del expediente corre sin error', 1;
END TRY
BEGIN CATCH
    EXEC #verificar N'La lectura completa del expediente corre sin error', 0, N'fallo';
END CATCH;
INSERT INTO #ctx (k, v) VALUES ('pac_exp', CAST(@pac AS nvarchar(10)));
EXEC #esperar N'Un paciente que no existe (51242)', N'EXEC dbo.usp_expediente_paciente @identificador_administrador = ''{adm}'', @id_paciente = 2147483647;', 51242;
EXEC #esperar N'Un identificador de paciente no valido (51181)', N'EXEC dbo.usp_expediente_paciente @identificador_administrador = ''{adm}'', @id_paciente = 0;', 51181;
EXEC #esperar N'Un conjunto fuera de 1 a 8 (51181)', N'EXEC dbo.usp_expediente_paciente @identificador_administrador = ''{adm}'', @id_paciente = {pac}, @conjunto = 9;', 51181;
EXEC #esperar N'CA-03: el cajero no lee expedientes (51040)', N'EXEC dbo.usp_expediente_paciente @identificador_administrador = ''{caj}'', @id_paciente = {pac};', 51040;
EXEC #esperar N'CA-03: recepcion no lee expedientes (51040)', N'EXEC dbo.usp_expediente_paciente @identificador_administrador = ''{rec}'', @id_paciente = {pac};', 51040;
EXEC #esperar N'CA-15: la aplicacion si ejecuta el expediente', N'EXEC dbo.usp_expediente_paciente @identificador_administrador = ''{adm}'', @id_paciente = {pac}, @conjunto = 1;', 0, NULL, 1;
GO

-- ===== Bitacora de cambios del catalogo de servicios (ADM-28) xd
DECLARE @ok bit, @t int, @n int, @svc int, @esp smallint, @b0 bigint;
SET @esp = (SELECT TOP (1) id_especialidad FROM dbo.especialidad WHERE activo = 1 ORDER BY id_especialidad);
INSERT INTO #ctx (k, v) VALUES ('esp', CAST(@esp AS nvarchar(10)));
DECLARE @pref nvarchar(20) = CONCAT(N'Bit', (SELECT v FROM #ctx WHERE k = 'run'));
INSERT INTO #ctx (k, v) VALUES ('pref', @pref);
DECLARE @prefx nvarchar(80) = @pref + N'x';
CREATE TABLE #sv (serviceId smallint, name nvarchar(80), price decimal(12,2), scope varchar(10), specialtyIds nvarchar(4000));
SET @b0 = (SELECT ISNULL(MAX(id_bitacora_cambio_catalogo), 0) FROM dbo.bitacora_cambio_catalogo);
INSERT INTO #sv EXEC dbo.usp_crear_servicio @identificador_administrador = 'ADM-00001', @nombre = @pref, @descripcion = N'Servicio de prueba', @precio = 120.00, @ambito = 'specialty', @ids_especialidad = N'[1]', @reservable_en_linea = 1;
SET @svc = (SELECT serviceId FROM #sv);
INSERT INTO #ctx (k, v) VALUES ('svc', CAST(@svc AS nvarchar(10)));
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND operacion = 'insert' AND campo <> 'specialty_link') = 9
              AND (SELECT valor_nuevo FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'name') = @pref
              AND (SELECT valor_nuevo FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'price') = N'120.00'
              AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND operacion = 'insert' AND campo <> 'specialty_link' AND valor_anterior IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: dar de alta un servicio registra sus nueve campos con el valor nuevo', @ok, N'filas del alta';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'specialty_link' AND operacion = 'insert' AND valor_nuevo IS NOT NULL AND valor_anterior IS NULL) >= 1 THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: la liga con la especialidad del alta tambien se registra', @ok, N'liga del alta';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND id_cuenta_actor IS NULL)
              AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND id_cuenta_actor <> (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001')) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: el actor de cada fila es el administrador que hizo el cambio', @ok, N'actor';
SET @n = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @precio = 150.00;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo) = @n + 1 AND EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'price' AND operacion = 'update' AND valor_anterior = N'120.00' AND valor_nuevo = N'150.00') THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: cambiar el precio registra una sola fila con el valor anterior y el nuevo', @ok, N'fila del cambio de precio';
SET @n = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @precio = 150.00;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo) = @n THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: una edicion sin cambios no registra nada', @ok, N'fila de una edicion sin cambios';
-- La bandera «Se paga antes de realizarse» (D-94, 019) tambien se registra al cambiarla xd
SET @n = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @se_paga_antes = 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo) = @n + 1 AND EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'payment_before_fulfillment' AND operacion = 'update' AND valor_anterior = N'1' AND valor_nuevo = N'0') THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: cambiar la bandera Se paga antes registra una sola fila con el valor anterior y el nuevo', @ok, N'fila del cambio de la bandera';
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @se_paga_antes = 1;
-- Quitar y volver a ligar una especialidad (la liga conserva su fila): la liga 1 se retira, la 2 se agrega, y al volver a [1] la 1 se vuelve a ligar xd
DECLARE @cod1 nvarchar(10) = (SELECT CAST(codigo_institucional AS nvarchar(10)) FROM dbo.especialidad WHERE id_especialidad = 1), @n_lig int = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'specialty_link');
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @ids_especialidad = N'[2]';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'specialty_link') = @n_lig + 2
              AND EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'specialty_link' AND operacion = 'update' AND valor_anterior = @cod1 AND valor_nuevo IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: cambiar la liga de la especialidad 1 a la 2 registra el retiro de la 1 y la liga nueva de la 2', @ok, N'retiro de la liga';
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @ids_especialidad = N'[1]';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'specialty_link') = @n_lig + 4
              AND EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'specialty_link' AND operacion = 'update' AND valor_nuevo = @cod1 AND valor_anterior IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: volver a ligar la especialidad 1 (fecha_retiro vuelve a nulo) se registra con el codigo como valor nuevo', @ok, N'liga vuelta a ligar';
-- Ningun otro modulo escribe en servicio ni en especialidad_servicio: los unicos son los procedimientos de catalogo de 011 (y los mismos nombres en 019) y los dos disparadores xd
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.sql_modules AS m JOIN sys.objects AS o ON o.object_id = m.object_id
        WHERE o.name NOT IN (N'usp_crear_servicio', N'usp_editar_servicio', N'usp_cambiar_estado_especialidad_con_referencia', N'trg_servicio_bitacora_catalogo', N'trg_especialidad_servicio_bitacora_catalogo')
          AND (m.definition LIKE N'%INSERT INTO dbo.servicio[ (]%' OR m.definition LIKE N'%UPDATE dbo.servicio[ ]%' OR m.definition LIKE N'%DELETE FROM dbo.servicio[ ]%' OR m.definition LIKE N'%DELETE dbo.servicio[ ]%'
            OR m.definition LIKE N'%INSERT INTO dbo.especialidad_servicio[ (]%' OR m.definition LIKE N'%UPDATE dbo.especialidad_servicio[ ]%' OR m.definition LIKE N'%DELETE FROM dbo.especialidad_servicio[ ]%'
            OR m.definition LIKE N'%MERGE dbo.servicio[ ]%' OR m.definition LIKE N'%MERGE dbo.especialidad_servicio[ ]%'
            OR (m.definition LIKE N'%UPDATE [a-z]% SET %FROM dbo.especialidad_servicio%') OR (m.definition LIKE N'%UPDATE [a-z]% SET %FROM dbo.servicio %'))) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: ningun modulo fuera de la lista permitida escribe en servicio o especialidad_servicio (sus cambios no quedarian en la bitacora)', @ok, N'hay un escritor no permitido';
SET @ok = CASE WHEN OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_resolver_administrador')) LIKE N'%CONTEXT_INFO%' THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: usp_resolver_administrador conserva la marca de CONTEXT_INFO que lee el disparador (si otra migracion lo redefine sin ella, el actor se pierde)', @ok, N'sin CONTEXT_INFO';
SET @n = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @nombre = @prefx, @activo = 0;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo) >= @n + 2 AND EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'active' AND valor_anterior = N'1' AND valor_nuevo = N'0')
              AND EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'name' AND valor_anterior = @pref AND valor_nuevo = @pref + N'x') THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: cambiar el nombre y desactivar registran una fila por campo', @ok, N'filas del cambio multiple';
-- Un cambio rechazado no deja bitacora xd
SET @n = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
EXEC #esperar N'ADM-28: una edicion rechazada (precio negativo, 51041) no deja filas', N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{adm}'', @id_servicio = {svc}, @precio = -1;', 51041;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo) = @n THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: el rechazo no escribio en la bitacora', @ok, N'fila de un rechazo';
-- El cajero no cambia el catalogo; la edicion con otro actor se registra con ese actor xd
EXEC #esperar N'ADM-28: recepcion no edita servicios (51040)', N'EXEC dbo.usp_editar_servicio @identificador_administrador = ''{rec}'', @id_servicio = {svc}, @precio = 1;', 51040;
-- Sin marca vigente el actor queda nulo xd
DECLARE @vieja varbinary(128) = 0x41444D32 + CAST(1 AS binary(4)) + CAST(CAST(0 AS bigint) AS binary(8));
SET CONTEXT_INFO @vieja;
SET @n = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
UPDATE dbo.servicio SET descripcion = N'Cambio sin marca' WHERE id_servicio = @svc;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo) = @n + 1 AND (SELECT TOP (1) id_cuenta_actor FROM dbo.bitacora_cambio_catalogo ORDER BY id_bitacora_cambio_catalogo DESC) IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: un cambio sin marca de administrador vigente se registra con actor nulo', @ok, N'actor sin marca';
-- Solo insercion xd
EXEC #esperar N'RN-17: la bitacora del catalogo no se actualiza (51244)', N'UPDATE dbo.bitacora_cambio_catalogo SET campo = ''x'';', 51244;
EXEC #esperar N'RN-17: la bitacora del catalogo no se borra (51244)', N'DELETE FROM dbo.bitacora_cambio_catalogo;', 51244;
EXEC #esperar N'CA-15: la aplicacion no actualiza la bitacora del catalogo (229)', N'UPDATE dbo.bitacora_cambio_catalogo SET campo = ''x'';', 229, NULL, 1;
EXEC #esperar N'CA-15: la aplicacion no lee la bitacora del catalogo directo (229)', N'SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo;', 229, NULL, 1;
-- Lectura xd
DELETE FROM #log;
INSERT INTO #log EXEC dbo.usp_listar_bitacora_catalogo @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @pagina = 1, @tamano = 100, @total = @t OUTPUT;
SET @ok = CASE WHEN @t = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc) AND NOT EXISTS (SELECT 1 FROM #log WHERE entityId <> @svc) AND EXISTS (SELECT 1 FROM #log WHERE actor = 'ADM-00001' AND entityName = @pref + N'x') THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: la lectura filtra por servicio y trae actor y nombre', @ok, N'lectura por servicio';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #log WHERE actor LIKE N'Sin actor (cambio fuera de la aplicaci%n)' AND field = 'description') AND NOT EXISTS (SELECT 1 FROM #log WHERE actor IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: un cambio sin actor se muestra como "Sin actor (cambio fuera de la aplicacion)"', @ok, N'actor nulo sin texto';
SET @ok = CASE WHEN (SELECT TOP (1) logId FROM #log ORDER BY loggedAt DESC, logId DESC) = (SELECT MAX(logId) FROM #log) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: lo mas reciente primero', @ok, N'orden';
DELETE FROM #log;
INSERT INTO #log EXEC dbo.usp_listar_bitacora_catalogo @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @pagina = 2, @tamano = 3, @total = @n OUTPUT;
SET @ok = CASE WHEN @n = @t AND (SELECT COUNT(*) FROM #log) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: la pagina 2 de tamano 3 trae tres filas y el total no cambia', @ok, N'paginacion';
DELETE FROM #log;
INSERT INTO #log EXEC dbo.usp_listar_bitacora_catalogo @identificador_administrador = 'ADM-00001', @desde = '2096-01-01', @hasta = '2096-01-02', @total = @n OUTPUT;
SET @ok = CASE WHEN @n = 0 AND NOT EXISTS (SELECT 1 FROM #log) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: un periodo sin cambios da una lista vacia, no un error', @ok, N'periodo vacio';
EXEC #esperar N'ADM-28: un periodo invertido se rechaza (51180)', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_catalogo @identificador_administrador = ''{adm}'', @desde = ''2026-02-02'', @hasta = ''2026-02-01'', @total = @t OUTPUT;', 51180;
EXEC #esperar N'ADM-28: un identificador de servicio no valido se rechaza (51181)', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_catalogo @identificador_administrador = ''{adm}'', @id_servicio = 0, @total = @t OUTPUT;', 51181;
EXEC #esperar N'ADM-28: el cajero no lee la bitacora del catalogo (51040)', N'DECLARE @t int; EXEC dbo.usp_listar_bitacora_catalogo @identificador_administrador = ''{caj}'', @total = @t OUTPUT;', 51040;
-- Un cambio de existencia por una venta o un ajuste no es un cambio de servicio xd
SET @n = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
UPDATE dbo.medicamento SET existencia = existencia WHERE id_medicamento = (SELECT MIN(id_medicamento) FROM dbo.medicamento);
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo) = @n THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: tocar la existencia de un medicamento no escribe en la bitacora del catalogo de servicios', @ok, N'medicamento';
-- El servicio de la prueba vuelve a quedar activo para no alterar las pruebas de catalogos que corran despues sobre la misma copia xd
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @svc, @activo = 1;
GO

-- ===== Resultado xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, ', @fallas, N' FALLA');
IF @fallas > 0 RAISERROR(N'Hay casos que fallan.', 16, 1);
GO
