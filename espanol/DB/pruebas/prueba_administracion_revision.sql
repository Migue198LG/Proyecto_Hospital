/*
  prueba_administracion_revision.sql xd
  Prueba autocontenida de 030_administracion_revision.sql tras 035: comprueba que las anulaciones de venta y la cola de revision del administrador
  ya no existen (D-119 puntos 2 y 5; la solicitud, la decision, la lista del cajero y la cola de 030 se retiraron con sus casos), el expediente de un
  paciente para el administrador con las exclusiones de D-42 (SPEC-018) y la bitacora de cambios del catalogo de servicios (ADM-28) xd
  Crea sus propios datos (ano 2096, prefijo de la corrida): una venta, citas, recetas y servicios nuevos; no cambia filas de la semilla. Las filas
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
CREATE TABLE #e8 (folio varchar(20), soldAt datetime2(3), cashierId varchar(20), total decimal(12,2));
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
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', CONCAT(N'Revision', @run), '1985-05-05');
DECLARE @pac int = SCOPE_IDENTITY();
-- Una venta finalizada del paciente: el expediente la lista completa (D-119 punto 2: una venta cobrada es final) xd
INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_paciente, estado, monto_total, fecha_finalizacion)
VALUES (CONCAT('VTA-2096-', RIGHT(CONCAT('000000', CAST(@run AS int) * 10 + 1), 6)), @cta_caj, @pac, 'finalized', 101.00, DATEADD(minute, -1, SYSUTCDATETIME()));
-- Una linea que cuadra con el monto (bloque 6, xd): una venta finalizada sin lineas rompia la invariante monto = suma de lineas que revisa CA-17 de prueba_ventas_caja.sql
-- cuando las pruebas corren en orden sobre la misma base. Sin movimiento de inventario: ningun disparador lo crea xd
INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, cantidad, precio_unitario)
SELECT SCOPE_IDENTITY(), 1, (SELECT TOP (1) id_medicamento FROM dbo.medicamento WHERE es_antibiotico = 0 ORDER BY id_medicamento), 1, 101.00;
INSERT INTO #ctx (k, v) VALUES ('adm', @adm), ('rec', @rec), ('caj', @caj), ('usuario_app', @usuario), ('pac', CAST(@pac AS nvarchar(10))), ('run', @run);
SET @ok = CASE WHEN @usuario IS NOT NULL AND @cta_caj IS NOT NULL AND @cta_adm IS NOT NULL AND (SELECT COUNT(*) FROM dbo.venta WHERE id_paciente = @pac) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Preparacion: usuario de la aplicacion, un cajero, un administrador y una venta propia', @ok, N'faltan datos de la semilla';
GO

-- ===== Retiros de D-119 (anulaciones, incidencias de venta y cola de revision) xd
DECLARE @ok bit, @n int = 0;
SET @ok = CASE WHEN OBJECT_ID(N'dbo.solicitud_anulacion_venta', N'U') IS NULL AND OBJECT_ID(N'dbo.incidencia_venta', N'U') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-119 punto 2 y 5: las tablas solicitud_anulacion_venta e incidencia_venta ya no existen', @ok, N'una tabla sigue viva';
SET @ok = CASE WHEN OBJECT_ID(N'dbo.usp_solicitar_anulacion_venta') IS NULL AND OBJECT_ID(N'dbo.usp_decidir_anulacion_venta') IS NULL
              AND OBJECT_ID(N'dbo.usp_listar_anulaciones_caja') IS NULL AND OBJECT_ID(N'dbo.usp_listar_cola_revision') IS NULL
              AND OBJECT_ID(N'dbo.usp_revisar_incidencia_venta') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-119 punto 2 y 5: los cinco procedimientos de anulacion y de revision ya no existen', @ok, N'un procedimiento sigue vivo';
SET @ok = CASE WHEN OBJECT_ID(N'dbo.vw_admin_cola_revision') IS NULL AND OBJECT_ID(N'dbo.vw_revision_administrador') IS NULL
              AND OBJECT_ID(N'dbo.fn_venta_anulada') IS NULL AND OBJECT_ID(N'dbo.fn_folio_anulacion') IS NULL
              AND OBJECT_ID(N'dbo.trg_solicitud_anulacion_venta_inmutable') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-119 punto 2 y 5: las dos vistas, las dos funciones y el disparador de la anulacion ya no existen', @ok, N'un objeto sigue vivo';
EXEC #esperar N'D-119 punto 5: la cola de revision no responde (2812, procedimiento inexistente)', N'EXEC dbo.usp_listar_cola_revision @identificador_administrador = ''{adm}'';', 2812;
EXEC #esperar N'D-119 punto 2: la solicitud de anulacion no responde (2812, procedimiento inexistente)', N'EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = ''{caj}'', @folio_venta = ''VTA-2096-000001'', @motivo = N''x'';', 2812;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.sql_modules AS m JOIN sys.objects AS o ON o.object_id = m.object_id
                                WHERE m.definition LIKE N'%solicitud[_]anulacion[_]venta%' OR m.definition LIKE N'%incidencia[_]venta%' OR m.definition LIKE N'%fn[_]venta[_]anulada%'
                                   OR m.definition LIKE N'%fn[_]folio[_]anulacion%' OR m.definition LIKE N'%accion[_]documento%' OR m.definition LIKE N'%vigencia[_]y[_]saldo%') THEN 1 ELSE 0 END;
EXEC #verificar N'D-119: ningun modulo vivo nombra lo retirado de caja y revision', @ok, N'un modulo nombra lo retirado';
SET @ok = CASE WHEN COL_LENGTH(N'dbo.verificacion_receta_venta', N'accion_documento') IS NULL AND COL_LENGTH(N'dbo.verificacion_receta_venta', N'vigencia_y_saldo_confirmados') IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'D-119 punto 3: la verificacion de receta ya no guarda el destino del documento ni la vigencia y el saldo', @ok, N'una columna sigue viva';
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
UPDATE dbo.receta SET estado = 'issued', folio = CONCAT('RCT-2095-', RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_receta AS varchar(6)), 6)),
       fecha_emision = DATEADD(minute, 90, CAST('2095-03-04T16:00:00' AS datetime2(3))), desenlace = N'completed', nombre_doctor_congelado = N'Doctor de prueba',
       cedula_doctor_congelada = 'CED1234567', nombre_paciente_congelado = N'Paciente de prueba', edad_paciente_anios = 40, duracion_tratamiento = N'7 dias'
WHERE id_receta = @r_emi;
INSERT INTO dbo.registro_salud_autorreportado (id_paciente, estatura_cm, peso_kg, contexto_registro, id_cuenta_reporta) VALUES (@pac, 165.0, 60.00, 'profile_update', @cta_rec);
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
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #e8) = 1 AND (SELECT total FROM #e8) = 101.00 THEN 1 ELSE 0 END;
EXEC #verificar N'D-119 punto 2: la venta del paciente sale completa, sin marca de anulacion, con su total', @ok, N'ventas del expediente';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.columns AS c WHERE c.object_id = OBJECT_ID(N'dbo.fn_ticket_paciente') AND c.name = N'voided') THEN 1 ELSE 0 END;
EXEC #verificar N'D-118 superada: fn_ticket_paciente ya no tiene la columna voided (el conjunto 8 del expediente se lee con cuatro columnas)', @ok, N'columna voided';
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
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND operacion = 'insert' AND campo <> 'specialty_link') = 7
              AND (SELECT valor_nuevo FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'name') = @pref
              AND (SELECT valor_nuevo FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo = 'price') = N'120.00'
              AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND operacion = 'insert' AND campo <> 'specialty_link' AND valor_anterior IS NOT NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: dar de alta un servicio registra sus siete campos con el valor nuevo', @ok, N'filas del alta';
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
-- D-119 y D-123: la bandera de pago posterior y la marca del servicio personalizado ya no existen, asi que la bitacora no las registra xd
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo WHERE id_entidad = @svc AND campo IN ('is_custom', 'payment_before_fulfillment')) THEN 1 ELSE 0 END;
EXEC #verificar N'ADM-28: el catalogo de servicios ya no registra la bandera de pago posterior ni la marca de personalizado', @ok, N'filas de campos retirados';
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
