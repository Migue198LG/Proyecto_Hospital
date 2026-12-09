/*
  041_medico_paciente_publico.sql xd
  Bloque 4: medico, paciente y rutas publicas (D-24, D-57, D-68, D-79, D-81, D-114, D-117, D-120, D-121, D-122, D-137, D-139, D-142, D-150) xd
  Se puede volver a correr: tabla nueva solo si falta, todo lo demas es CREATE OR ALTER y GRANT idempotente xd
  Tabla nueva: partida_alergia_receta (alergias que agrega una consulta; al cerrar pasan a alergia_paciente como entradas del clinico, D-120) con su disparador de inmutabilidad xd
  Nuevos del medico: usp_perfil_doctor, usp_expediente_doctor (+ _con_referencia), usp_resultado_servicio_doctor (+ _con_referencia), usp_caso_incompleto_doctor, fn_doctor_puede_leer_expediente xd
  Nuevos del paciente y publicos: usp_cuenta_propia_paciente, usp_elegir_reembolso_consulta_incompleta (+ _con_referencia), usp_consultar_pago_publico, usp_pagar_cita_publico,
  usp_consultar_exmenor, usp_activar_cuenta_exmenor (+ _con_referencia), usp_habilitar_portal_paciente (+ _con_referencia) y fn_motivo_caso_incompleto xd
  Redefine (fuente vigente entre parentesis): usp_guardar_consulta_con_referencia y usp_guardar_consulta (018; @alergias al final), usp_cerrar_consulta_con_referencia (032),
  usp_resultado_consulta y usp_resultado_receta (018; patientId, outcome y un conjunto de alergias), fn_consultas_doctor (025) y vw_consultas_doctor (017; patientId),
  fn_beneficios_gratuitos y usp_listar_beneficios_gratuitos_con_referencia (029; caseReason, declaredBy y choiceAt al final), vw_citas_paciente (009) y usp_listar_citas_paciente (013;
  paidAt, doctorId, specialtyId, cancelledAt y cancellationReason al final), usp_horarios_doctor (005; roomId y room al final) y usp_pagar_cita_simulado_con_referencia (014; @codigo_publico al final) xd
  Ya construidos por 038 y que este bloque NO repite: usp_listar_recetas_doctor (recetas del medico), el GRANT de usp_listar_bitacora_citas_paciente (bitacora del paciente) xd
  Errores de este bloque (reservado 51300-51319): 51300 reservado sin usar (los rangos de fechas usan 51180 de 020); 51301 el expediente del paciente no esta disponible para este medico;
  51302 el resultado de servicio no existe o no esta disponible; 51303 alergia repetida en la consulta; 51304 la consulta no tiene caso de atencion incompleta;
  51305 el caso ya tiene un seguimiento elegido; 51306 la cita no tiene pago en linea que reembolsar; 51307 pago publico: la pareja folio y linea de captura no coincide (unico error de busqueda);
  51308 la CURP ya no puede activar una cuenta; 51309 no se puede habilitar el portal para este registro; 51310 la cita del expediente no existe o no es de este medico (RECORD_APPOINTMENT_NOT_FOUND);
  51311 la cita es de este medico pero esta fuera de su ventana de D-24 (RECORD_NOT_OPEN); 51319 solo construccion: falta aplicar 037 antes. 51312 a 51318 sin usar xd
  Se reusan 51009, 51019, 51022, 51061, 51075, 51078, 51079, 51082, 51143, 51150, 51180, 51181 y 51242 xd
  Lecturas PROVISIONALES, sin decision del dueno: (1) el expediente del medico lista las 3 ultimas consultas ATENDIDAS (estado 6) y, aparte, las de atencion incompleta (estado 8) como
  metadatos rotulados por statusCode que no cuentan entre las tres (las que empiezan desde la mas antigua de las tres, o todas si hay menos de tres); (2) un registro sin CURP no se habilita
  al portal (51309, la restriccion ck_paciente_curp_con_cuenta lo exigiria); (3) el estado 'canceled' de una linea de captura se muestra como canceled en el pago publico xd
  Depende de 001, 005, 009, 013, 014, 016, 018, 019, 025, 028, 029, 032, 033, 034, 036, 037 y 038 xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================
-- Comprobacion previa a cualquier cambio (patron de 036: P1 lanza, P2 apaga la ejecucion sin volver a encenderla)
-- ============================================================ xd

-- 51319: 037 retira usp_obtener_receta_paciente; si sigue viva, 037 no corrio y esta migracion se detiene sin cambiar nada xd
IF OBJECT_ID(N'tempdb..#guarda_041') IS NOT NULL DROP PROCEDURE #guarda_041;
GO
CREATE PROCEDURE #guarda_041 @numero int OUTPUT, @mensaje nvarchar(2048) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @numero = NULL, @mensaje = NULL;
    IF OBJECT_ID(N'dbo.usp_obtener_receta_paciente', N'P') IS NOT NULL
        SELECT @numero = 51319, @mensaje = N'Falta aplicar 037 antes de 041.';
END;
GO

-- P1: si algo falla, THROW con su numero; termina solo este lote xd
DECLARE @numero int, @mensaje nvarchar(2048);
EXEC #guarda_041 @numero = @numero OUTPUT, @mensaje = @mensaje OUTPUT;
IF @numero IS NOT NULL THROW @numero, @mensaje, 1;
GO

-- P2: repite la comprobacion y, si falla, apaga la ejecucion: los lotes siguientes solo se compilan y nada cambia. Nunca se enciende
-- SET NOEXEC OFF aqui: desharia la guarda de 001 dentro de hospital_completo.sql xd
DECLARE @numero2 int, @mensaje2 nvarchar(2048);
EXEC #guarda_041 @numero = @numero2 OUTPUT, @mensaje = @mensaje2 OUTPUT;
IF @numero2 IS NOT NULL
BEGIN
    PRINT N'041 se detiene antes de cualquier cambio: falta aplicar 037. xd';
    SET NOEXEC ON;
END;
GO
DROP PROCEDURE IF EXISTS #guarda_041;
GO

-- ============================================================
-- 1. Alergias que agrega una consulta (D-120)
-- ============================================================ xd

-- Plantilla: partida_servicio_receta. Guarda lo que esta consulta agrega; al cerrar se copia a alergia_paciente como entradas del clinico y la tabla queda como
-- constancia inmutable de que consulta las agrego (alergia_paciente no lleva id_receta). La lee solo el procedimiento de resultado; no se concede a la aplicacion xd
IF OBJECT_ID(N'dbo.partida_alergia_receta', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.partida_alergia_receta
    (
        id_partida_alergia_receta int IDENTITY(1,1) NOT NULL,
        id_receta int NOT NULL,
        numero_linea smallint NOT NULL,
        descripcion nvarchar(200) NOT NULL,
        CONSTRAINT pk_partida_alergia_receta PRIMARY KEY (id_partida_alergia_receta),
        CONSTRAINT fk_partida_alergia_receta_id_receta FOREIGN KEY (id_receta) REFERENCES dbo.receta (id_receta),
        CONSTRAINT ck_partida_alergia_receta_numero_linea_positivo CHECK (numero_linea > 0),
        CONSTRAINT ck_partida_alergia_receta_descripcion_no_vacia CHECK (LEN(LTRIM(RTRIM(descripcion))) > 0),
        CONSTRAINT uq_partida_alergia_receta_receta_linea UNIQUE (id_receta, numero_linea),
        CONSTRAINT uq_partida_alergia_receta_receta_descripcion UNIQUE (id_receta, descripcion)
    );
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_partida_alergia_receta_inmutable ON dbo.partida_alergia_receta AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM (SELECT id_receta FROM inserted UNION SELECT id_receta FROM deleted) AS x
               JOIN dbo.receta AS r ON r.id_receta = x.id_receta WHERE r.estado <> 'in_progress')
        THROW 51150, N'Las alergias de una receta emitida o incompleta no se cambian.', 1;
END;
GO

-- Texto del motivo de un caso de atencion incompleta: lo que escribio quien lo declaro; el sistema (ventana de 24 h vencida) tiene un texto fijo (D-79) xd
CREATE OR ALTER FUNCTION dbo.fn_motivo_caso_incompleto (@tipo_declara varchar(12), @motivo nvarchar(300))
RETURNS nvarchar(300)
AS
BEGIN
    RETURN CASE WHEN @tipo_declara = 'system' THEN N'No se cerró dentro de la ventana clínica de 24 horas.' ELSE @motivo END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_guardar_consulta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta_doctor int,
    @revision varchar(18),
    @peso_kg decimal(5,2) = NULL,
    @estatura_m decimal(4,2) = NULL,
    @hallazgos nvarchar(max) = NULL,
    @diagnostico nvarchar(max) = NULL,
    @tratamiento nvarchar(max) = NULL,
    @duracion nvarchar(100) = NULL,
    @observaciones nvarchar(max) = NULL,
    @desenlace nvarchar(4000) = NULL,
    @medicamentos nvarchar(max),
    @servicios nvarchar(max),
    @fecha_referencia datetime2(3) = NULL,
    @alergias nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @id_receta int, @estado_receta varchar(12), @cerro bit, @v binary(8);
    DECLARE @err int, @err_msg nvarchar(2048);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        -- Forma de los datos, antes de abrir la transaccion (51009) xd
        IF @folio_cita IS NULL OR @id_cuenta_doctor IS NULL OR @revision IS NULL THROW 51009, N'Faltan el folio de la cita, la cuenta del doctor o la revisión.', 1;
        IF LEN(@revision) <> 18 OR LEFT(@revision, 2) COLLATE Latin1_General_BIN2 <> '0x' OR SUBSTRING(@revision, 3, 16) COLLATE Latin1_General_BIN2 LIKE '%[^0-9A-Fa-f]%'
            THROW 51009, N'La revisión no tiene el formato esperado.', 1;
        IF @peso_kg IS NOT NULL AND @peso_kg <= 0 THROW 51009, N'El peso debe ser mayor que cero.', 1;
        IF @estatura_m IS NOT NULL AND @estatura_m <= 0 THROW 51009, N'La estatura debe ser mayor que cero.', 1;
        IF LEN(@desenlace) > 300 OR LEN(@duracion) > 100 THROW 51009, N'El desenlace admite 300 caracteres y la duración 100.', 1;
        IF @medicamentos IS NULL OR ISJSON(@medicamentos) <> 1 OR LEFT(LTRIM(@medicamentos), 1) <> N'[' OR @servicios IS NULL OR ISJSON(@servicios) <> 1 OR LEFT(LTRIM(@servicios), 1) <> N'['
            THROW 51009, N'Los medicamentos y los servicios deben ser arreglos JSON.', 1;
        IF (SELECT COUNT(*) FROM OPENJSON(@medicamentos)) > 30 OR (SELECT COUNT(*) FROM OPENJSON(@servicios)) > 30
            THROW 51009, N'Se admiten hasta 30 medicamentos y 30 servicios.', 1;
        -- JSON_VALUE da nulo si el texto pasa de 4000 caracteres o no es una cadena: cuenta como en blanco y se rechaza xd
        IF EXISTS (SELECT 1 FROM OPENJSON(@medicamentos) AS j CROSS APPLY (SELECT JSON_VALUE(j.value, '$.text') AS t, JSON_VALUE(j.value, '$.instructions') AS i) AS x
                   WHERE dbo.fn_texto_en_blanco(x.t) = 1 OR dbo.fn_texto_en_blanco(x.i) = 1 OR LEN(LTRIM(RTRIM(x.t))) > 200 OR LEN(LTRIM(RTRIM(x.i))) > 300)
            THROW 51009, N'Cada medicamento lleva nombre (hasta 200 caracteres) e instrucciones (hasta 300).', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@servicios) AS j CROSS APPLY (SELECT JSON_VALUE(j.value, '$.text') AS t, JSON_VALUE(j.value, '$.indication') AS i) AS x
                   WHERE dbo.fn_texto_en_blanco(x.t) = 1 OR dbo.fn_texto_en_blanco(x.i) = 1 OR LEN(LTRIM(RTRIM(x.t))) > 200 OR LEN(LTRIM(RTRIM(x.i))) > 300)
            THROW 51009, N'Cada servicio indicado lleva texto (hasta 200 caracteres) e indicación (hasta 300).', 1;
        -- D-120: alergias que agrega esta consulta (arreglo JSON de cadenas). NULL no toca lo guardado; [] borra las lineas de esta consulta. Hasta 20, de 1 a 200 caracteres xd
        IF @alergias IS NOT NULL
        BEGIN
            IF ISJSON(@alergias) <> 1 OR LEFT(LTRIM(@alergias), 1) <> N'['
                THROW 51009, N'Las alergias deben ser un arreglo JSON de textos.', 1;
            IF (SELECT COUNT(*) FROM OPENJSON(@alergias)) > 20
                THROW 51009, N'Se admiten hasta 20 alergias por consulta.', 1;
            IF EXISTS (SELECT 1 FROM OPENJSON(@alergias) AS j WHERE j.[type] <> 1 OR dbo.fn_texto_en_blanco(j.value) = 1 OR LEN(LTRIM(RTRIM(j.value))) > 200)
                THROW 51009, N'Cada alergia es un texto de 1 a 200 caracteres.', 1;
            -- OPENJSON da el valor en BIN2; se compara con la intercalacion de la base, la misma de la restriccion unica de la tabla xd
            IF EXISTS (SELECT 1 FROM OPENJSON(@alergias) AS j GROUP BY LTRIM(RTRIM(j.value)) COLLATE DATABASE_DEFAULT HAVING COUNT(*) > 1)
                THROW 51303, N'La alergia está repetida en esta consulta.', 1;
        END;
        SET @v = CONVERT(binary(8), @revision, 1);

        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        BEGIN TRANSACTION;
        EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        IF @cerro = 1
        BEGIN
            COMMIT TRANSACTION;
            THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
        END;
        SELECT @estado = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @id_receta = r.id_receta, @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @id_receta IS NULL OR @estado_receta <> 'in_progress' THROW 51143, N'No hay una consulta en curso para esta cita.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;

        -- El UPDATE condicional va siempre primero: la version de fila cambia en cada guardado aunque solo cambien las lineas xd
        UPDATE dbo.receta
        SET peso_kg = @peso_kg,
            estatura_cm = CAST(@estatura_m * 100 AS decimal(5,1)),
            hallazgos = NULLIF(LTRIM(RTRIM(@hallazgos)), N''),
            diagnostico = NULLIF(LTRIM(RTRIM(@diagnostico)), N''),
            tratamiento = NULLIF(LTRIM(RTRIM(@tratamiento)), N''),
            duracion_tratamiento = NULLIF(LTRIM(RTRIM(@duracion)), N''),
            observaciones = NULLIF(LTRIM(RTRIM(@observaciones)), N''),
            desenlace = NULLIF(LTRIM(RTRIM(@desenlace)), N''),
            fecha_ultimo_guardado = @ref
        WHERE id_receta = @id_receta AND estado = 'in_progress' AND version_fila = @v;
        IF @@ROWCOUNT = 0 THROW 51142, N'No se guardó: hay una versión más reciente de la consulta.', 1;

        DELETE FROM dbo.partida_receta WHERE id_receta = @id_receta;
        DELETE FROM dbo.partida_servicio_receta WHERE id_receta = @id_receta;
        INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones)
        SELECT @id_receta, CAST(CAST(j.[key] AS int) + 1 AS smallint), LTRIM(RTRIM(JSON_VALUE(j.value, '$.text'))), LTRIM(RTRIM(JSON_VALUE(j.value, '$.instructions')))
        FROM OPENJSON(@medicamentos) AS j;
        INSERT INTO dbo.partida_servicio_receta (id_receta, numero_linea, texto_servicio, indicacion)
        SELECT @id_receta, CAST(CAST(j.[key] AS int) + 1 AS smallint), LTRIM(RTRIM(JSON_VALUE(j.value, '$.text'))), LTRIM(RTRIM(JSON_VALUE(j.value, '$.indication')))
        FROM OPENJSON(@servicios) AS j;

        -- D-120: las alergias de esta consulta se reemplazan completas; al cerrar pasan a alergia_paciente como entradas del clinico xd
        IF @alergias IS NOT NULL
        BEGIN
            DELETE FROM dbo.partida_alergia_receta WHERE id_receta = @id_receta;
            INSERT INTO dbo.partida_alergia_receta (id_receta, numero_linea, descripcion)
            SELECT @id_receta, CAST(CAST(j.[key] AS int) + 1 AS smallint), CAST(LTRIM(RTRIM(j.value)) AS nvarchar(200))
            FROM OPENJSON(@alergias) AS j;
        END;

        SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) AS revision, r.fecha_ultimo_guardado AS savedAt FROM dbo.receta AS r WHERE r.id_receta = @id_receta;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @err = ERROR_NUMBER();
        SET @err_msg = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada de las alergias solo llega aqui si dos textos chocan con la intercalacion; es el mismo error de la validacion xd
        IF @err IN (2601, 2627) AND @err_msg LIKE N'%partida_alergia_receta%' THROW 51303, N'La alergia está repetida en esta consulta.', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_guardar_consulta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20),
    @revision varchar(18),
    @peso_kg decimal(5,2) = NULL,
    @estatura_m decimal(4,2) = NULL,
    @hallazgos nvarchar(max) = NULL,
    @diagnostico nvarchar(max) = NULL,
    @tratamiento nvarchar(max) = NULL,
    @duracion nvarchar(100) = NULL,
    @observaciones nvarchar(max) = NULL,
    @desenlace nvarchar(4000) = NULL,
    @medicamentos nvarchar(max),
    @servicios nvarchar(max),
    @alergias nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @revision = @revision, @peso_kg = @peso_kg,
        @estatura_m = @estatura_m, @hallazgos = @hallazgos, @diagnostico = @diagnostico, @tratamiento = @tratamiento, @duracion = @duracion,
        @observaciones = @observaciones, @desenlace = @desenlace, @medicamentos = @medicamentos, @servicios = @servicios, @fecha_referencia = NULL, @alergias = @alergias;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_cerrar_consulta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta_doctor int,
    @revision varchar(18),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @cerro bit, @v binary(8);
    DECLARE @id_receta int, @estado_receta varchar(12), @version binary(8), @dx nvarchar(max), @tx nvarchar(max), @desenlace nvarchar(300), @dur nvarchar(100);
    DECLARE @numero int, @folio varchar(20), @nombre_doctor nvarchar(200), @cedula varchar(20), @nombre_paciente nvarchar(240), @edad int, @faltan nvarchar(200);
    DECLARE @id_paciente int, @id_expediente int, @base_linea int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta_doctor IS NULL OR @revision IS NULL THROW 51009, N'Faltan el folio de la cita, la cuenta del doctor o la revisión.', 1;
        IF LEN(@revision) <> 18 OR LEFT(@revision, 2) COLLATE Latin1_General_BIN2 <> '0x' OR SUBSTRING(@revision, 3, 16) COLLATE Latin1_General_BIN2 LIKE '%[^0-9A-Fa-f]%'
            THROW 51009, N'La revisión no tiene el formato esperado.', 1;
        SET @v = CONVERT(binary(8), @revision, 1);
        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        BEGIN TRANSACTION;
        EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        IF @cerro = 1
        BEGIN
            COMMIT TRANSACTION;
            THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
        END;
        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @id_receta = r.id_receta, @estado_receta = r.estado, @version = r.version_fila, @dx = r.diagnostico, @tx = r.tratamiento, @desenlace = r.desenlace, @dur = r.duracion_tratamiento
        FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @id_receta IS NULL OR @estado_receta <> 'in_progress' THROW 51143, N'No hay una consulta en curso para esta cita.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;
        IF @version <> @v THROW 51142, N'No se cerró: hay una versión más reciente de la consulta.', 1;
        -- PROVISIONAL (MED-21): tampoco se cierra antes del inicio programado (RF-16) xd
        IF dbo.fn_inicio_consulta_permitido(@inicio, @ref) = 0 THROW 51151, N'La consulta no puede cerrarse antes de la hora programada.', 1;
        SET @faltan = CONCAT(CASE WHEN dbo.fn_texto_en_blanco(@dx) = 1 THEN N'diagnóstico, ' END,
                             CASE WHEN dbo.fn_texto_en_blanco(@tx) = 1 THEN N'tratamiento, ' END,
                             CASE WHEN dbo.fn_texto_en_blanco(@dur) = 1 THEN N'duración, ' END,
                             CASE WHEN dbo.fn_texto_en_blanco(@desenlace) = 1 THEN N'desenlace, ' END);
        IF LEN(@faltan) > 0 THROW 51145, N'Para cerrar la consulta faltan diagnóstico, tratamiento, duración o desenlace.', 1;

        -- Datos congelados: nunca se recortan en silencio xd
        SELECT @nombre_doctor = dbo.fn_nombre_doctor(d.id_doctor), @cedula = d.cedula_profesional FROM dbo.doctor AS d WHERE d.id_doctor = @id_doctor;
        SELECT @nombre_paciente = p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''),
               @edad = dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date))
        FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE c.id_cita = @id_cita;
        IF LEN(@nombre_doctor) > 200 OR LEN(@nombre_paciente) > 200 THROW 51153, N'Un nombre por congelar pasa de 200 caracteres.', 1;

        -- D-120: cada alergia que agrego esta consulta entra como entrada nueva del clinico en alergia_paciente; las anteriores se conservan y no se deduplica
        -- Va antes del cambio de estado, dentro de la misma transaccion: el cierre es todo o nada. El expediente se bloquea despues de la receta y la cita (orden de candados) xd
        IF EXISTS (SELECT 1 FROM dbo.partida_alergia_receta AS pa WHERE pa.id_receta = @id_receta)
        BEGIN
            SELECT @id_paciente = c.id_paciente FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
            SELECT @id_expediente = em.id_expediente_medico FROM dbo.expediente_medico AS em WITH (UPDLOCK, HOLDLOCK) WHERE em.id_paciente = @id_paciente;
            IF @id_expediente IS NULL
            BEGIN
                INSERT INTO dbo.expediente_medico (id_paciente, fecha_creacion) VALUES (@id_paciente, @ref);
                SET @id_expediente = SCOPE_IDENTITY();
            END;
            SELECT @base_linea = ISNULL(MAX(a.numero_linea), 0) FROM dbo.alergia_paciente AS a WHERE a.id_expediente_medico = @id_expediente;
            INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_doctor_registra, id_cuenta_reporta, fecha_registro, activo)
            SELECT @id_expediente, CAST(@base_linea + pa.numero_linea AS smallint), pa.descripcion, 'clinician', @id_doctor, NULL, @ref, 1
            FROM dbo.partida_alergia_receta AS pa WHERE pa.id_receta = @id_receta;
            -- Con una alergia registrada el estado pasa a 'recorded' desde cualquier otro ('unknown' o 'none_known'): un expediente con alergias no puede seguir diciendo que no hay ninguna conocida.
            -- CAMBIO frente a la especificacion del bloque, que copiaba la regla de 028 (solo desde 'unknown') xd
            UPDATE dbo.expediente_medico SET estado_alergias = 'recorded' WHERE id_expediente_medico = @id_expediente AND estado_alergias <> 'recorded';
        END;

        SET @numero = NEXT VALUE FOR dbo.seq_folio_receta;
        SET @folio = dbo.fn_folio_receta(YEAR(dbo.fn_hora_local(@ref)), @numero);
        UPDATE dbo.receta
        SET estado = 'issued', folio = @folio, fecha_emision = @ref,
            nombre_doctor_congelado = @nombre_doctor, cedula_doctor_congelada = @cedula, nombre_paciente_congelado = @nombre_paciente, edad_paciente_anios = @edad
        WHERE id_receta = @id_receta AND estado = 'in_progress' AND version_fila = @v;
        IF @@ROWCOUNT = 0 THROW 51142, N'No se cerró: hay una versión más reciente de la consulta.', 1;

        UPDATE dbo.cita SET id_estado_cita = 6 WHERE id_cita = @id_cita AND id_estado_cita = 2;
        IF @@ROWCOUNT = 0 THROW 51141, N'La cita no está en estado de consulta.', 1;

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        SELECT c.id_cita, c.folio, @ref, 2, 6, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 0, 'doctor', @id_cuenta_doctor,
               N'Consulta cerrada con receta emitida.'
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        INSERT INTO dbo.bitacora_historial_consulta
            (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
             desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
        SELECT 'doctor', @id_cuenta_doctor, @ip_cliente, c.id_cita, c.folio, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date), CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)),
               c.id_paciente, @folio, c.id_doctor, 'completed', c.id_especialidad, c.id_consultorio, @ref
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;

        SELECT @folio AS prescriptionFolio, @ref AS issuedAt, c.folio AS appointmentFolio, ec.nombre AS appointmentStatus
        FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_resultado_consulta
    @id_cita int,
    @ref datetime2(3),
    @ya_iniciada bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.folio AS folio,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
           p.fecha_nacimiento AS birthDate,
           dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) AS ageYears,
           p.genero AS gender,
           esp.nombre AS specialty,
           co.codigo AS room,
           c.fecha_inicio AS startAt,
           c.fecha_fin AS endAt,
           l.fecha_llegada AS arrivedAt,
           r.estado AS [state],
           CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) AS revision,
           r.fecha_inicio AS startedAt,
           r.fecha_ultimo_guardado AS lastSavedAt,
           dbo.fn_fin_ventana_clinica(c.fecha_inicio) AS windowEndsAt,
           CAST(CASE WHEN r.estado = 'in_progress' AND @ref >= c.fecha_fin THEN 1 ELSE 0 END AS bit) AS toClose,
           r.peso_kg AS weightKg,
           CAST(r.estatura_cm / 100.0 AS decimal(4,2)) AS heightM,
           r.hallazgos AS findings, r.diagnostico AS diagnosis, r.tratamiento AS treatment, r.duracion_tratamiento AS treatmentDuration,
           r.observaciones AS observations, r.desenlace AS outcome,
           r.folio AS prescriptionFolio, r.fecha_emision AS issuedAt,
           @ya_iniciada AS alreadyStarted,
           c.id_paciente AS patientId
    FROM dbo.cita AS c
    JOIN dbo.receta AS r ON r.id_cita = c.id_cita
    JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
    LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
    WHERE c.id_cita = @id_cita;
    SELECT pr.numero_linea AS lineNumber, pr.texto_medicamento AS [text], pr.instrucciones AS instructions
    FROM dbo.partida_receta AS pr JOIN dbo.receta AS r ON r.id_receta = pr.id_receta WHERE r.id_cita = @id_cita ORDER BY pr.numero_linea;
    SELECT ps.numero_linea AS lineNumber, ps.texto_servicio AS [text], ps.indicacion AS indication
    FROM dbo.partida_servicio_receta AS ps JOIN dbo.receta AS r ON r.id_receta = ps.id_receta WHERE r.id_cita = @id_cita ORDER BY ps.numero_linea;
    -- Conjunto 4 (D-120): las alergias que agrega esta consulta; sin receta sale vacio con las mismas columnas xd
    SELECT pa.numero_linea AS lineNumber, pa.descripcion AS [description]
    FROM dbo.partida_alergia_receta AS pa JOIN dbo.receta AS r ON r.id_receta = pa.id_receta WHERE r.id_cita = @id_cita ORDER BY pa.numero_linea;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_resultado_receta
    @id_receta int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT r.folio AS prescriptionFolio, r.fecha_emision AS issuedAt, c.folio AS appointmentFolio, esp.nombre AS specialty,
           r.nombre_doctor_congelado AS doctor, r.cedula_doctor_congelada AS doctorLicense,
           r.nombre_paciente_congelado AS patient, r.edad_paciente_anios AS patientAgeYears,
           r.peso_kg AS weightKg, CAST(r.estatura_cm / 100.0 AS decimal(4,2)) AS heightM,
           r.hallazgos AS findings, r.diagnostico AS diagnosis, r.tratamiento AS treatment, r.duracion_tratamiento AS treatmentDuration, r.observaciones AS observations,
           r.desenlace AS outcome, c.id_paciente AS patientId
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    WHERE r.id_receta = @id_receta;
    SELECT pr.numero_linea AS lineNumber, pr.texto_medicamento AS [text], pr.instrucciones AS instructions
    FROM dbo.partida_receta AS pr WHERE pr.id_receta = @id_receta ORDER BY pr.numero_linea;
    SELECT ps.numero_linea AS lineNumber, ps.texto_servicio AS [text], ps.indicacion AS indication
    FROM dbo.partida_servicio_receta AS ps WHERE ps.id_receta = @id_receta ORDER BY ps.numero_linea;
    -- Conjunto 4 (D-120): las alergias que agrego la consulta xd
    SELECT pa.numero_linea AS lineNumber, pa.descripcion AS [description]
    FROM dbo.partida_alergia_receta AS pa WHERE pa.id_receta = @id_receta ORDER BY pa.numero_linea;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_consultas_doctor (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.id_cita AS appointmentId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       c.id_paciente AS patientId,
       CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS localDate,
       co.codigo AS room,
       CAST(ef.id_estado AS varchar(18)) AS statusCode,
       ec.nombre AS [status],
       CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree,
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN rc.estado IS NULL AND ef.id_estado IN (1, 3, 4, 5, 7) THEN 'not_applicable' -- sin pagar tampoco hay consulta que iniciar xd
                 WHEN ef.id_estado = 8 AND rc.estado IS NULL THEN 'incomplete' -- atencion incompleta ya cerrada sin fila de receta (007) xd
                 WHEN rc.estado IS NULL THEN 'not_started'
                 WHEN rc.estado = 'issued' THEN 'closed'
                 WHEN rc.estado = 'incomplete' THEN 'incomplete'
                 WHEN @ref < c.fecha_fin THEN 'in_progress'
                 WHEN @ref < DATEADD(hour, 24, c.fecha_inicio) THEN 'to_close'
                 ELSE 'window_expired' END AS varchar(14)) AS consultationState,
       cd.identificador_institucional AS identificador_doctor
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
JOIN dbo.empleado AS ed ON ed.id_empleado = c.id_doctor
JOIN dbo.cuenta_usuario AS cd ON cd.id_cuenta_usuario = ed.id_cuenta_usuario
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
LEFT JOIN dbo.receta AS rc ON rc.id_cita = c.id_cita;
GO

CREATE OR ALTER VIEW dbo.vw_consultas_doctor
AS
SELECT appointmentId, folio, patient, patientId, isMinor, startAt, endAt, localDate, room, statusCode, [status], isFree, arrivedAt, consultationState, identificador_doctor
FROM dbo.fn_consultas_doctor(CAST(SYSUTCDATETIME() AS datetime2(3)));
GO

CREATE OR ALTER FUNCTION dbo.fn_beneficios_gratuitos (@id_paciente int, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.id_cita AS id_cita_original,
       c.folio AS folio,
       CASE WHEN ef.id_estado = 8 THEN 'incomplete_consultation' ELSE 'no_show' END AS reason,
       c.id_paciente AS patientId,
       c.id_especialidad AS specialtyId,
       esp.nombre AS specialty,
       c.id_doctor AS originalDoctorId,
       dbo.fn_nombre_doctor(c.id_doctor) AS originalDoctor,
       c.fecha_inicio AS originalStartAt,
       d.apertura AS openedAt,
       DATEADD(hour, 48, d.apertura) AS deadline,
       CASE WHEN f.id_cita IS NOT NULL AND f.id_estado_cita = 4 THEN 'forfeited'
            WHEN f.id_cita IS NOT NULL THEN 'used'
            WHEN cs.eleccion_paciente = 'refund' THEN 'refund_chosen'
            WHEN @referencia_utc > DATEADD(hour, 48, d.apertura) THEN 'expired'
            ELSE 'available' END AS state,
       f.folio AS freeFolio,
       dbo.fn_motivo_caso_incompleto(cs.tipo_declara, cs.motivo) AS caseReason,
       cs.tipo_declara AS declaredBy,
       cs.fecha_eleccion_paciente AS choiceAt
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @referencia_utc) AS ef
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
LEFT JOIN dbo.caso_seguimiento_consulta AS cs ON cs.id_cita = c.id_cita
LEFT JOIN dbo.reemplazo_cita AS rp ON rp.id_cita_reemplazada = c.id_cita
LEFT JOIN dbo.cita AS f ON f.id_cita = rp.id_reemplazo_cita
CROSS APPLY (SELECT CASE WHEN ef.id_estado = 8 THEN cs.fecha_apertura ELSE DATEADD(minute, 15, c.fecha_inicio) END AS apertura) AS d
WHERE c.id_paciente = @id_paciente
  AND ef.id_estado IN (7, 8)
  AND (ef.id_estado = 7 OR cs.id_caso_seguimiento_consulta IS NOT NULL)
  AND NOT EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS r WHERE r.id_reemplazo_cita = c.id_cita);
GO

CREATE OR ALTER PROCEDURE dbo.usp_listar_beneficios_gratuitos_con_referencia
    @id_cuenta_actor int,
    @id_paciente int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
       AND NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1 AND r.codigo = 'receptionist')
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    -- canBook: quien agenda es recepcion, el propio paciente o el tutor activo de un menor (la misma regla del agendado); el tutor de un adulto solo lee xd
    DECLARE @puede bit = CASE WHEN EXISTS (
        SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol JOIN dbo.paciente AS p ON p.id_paciente = @id_paciente
        WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1
          AND (r.codigo = 'receptionist'
               OR p.id_cuenta_usuario = cu.id_cuenta_usuario
               OR (dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18
                   AND EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                               WHERE pt.id_paciente = @id_paciente AND pt.activo = 1 AND t.id_cuenta_usuario = cu.id_cuenta_usuario)))) THEN 1 ELSE 0 END;
    SELECT b.folio, b.reason, b.patientId, b.specialtyId, b.specialty, b.originalDoctorId, b.originalDoctor, b.originalStartAt, b.openedAt, b.deadline, b.state, b.freeFolio,
           CAST(CASE WHEN b.state = 'available' THEN @puede ELSE 0 END AS bit) AS canBook,
           b.caseReason, b.declaredBy, b.choiceAt
    FROM dbo.fn_beneficios_gratuitos(@id_paciente, @ref) AS b
    ORDER BY b.openedAt DESC, b.folio;
END;
GO

CREATE OR ALTER VIEW dbo.vw_citas_paciente
AS
SELECT c.id_paciente AS id_paciente,
       c.folio AS folio,
       esp.nombre AS specialty,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       N'Consultorio ' + co.codigo AS room,
       ec.nombre AS status,
       CASE WHEN ef.id_estado = 1 THEN lc.codigo_referencia END AS paymentReference,
       CASE WHEN ef.id_estado = 1 THEN c.fecha_limite_pago END AS paymentDeadline,
       c.precio AS price,
       -- Columnas nuevas al final (041): hora del pago aplicado, doctor y especialidad por llave, y fecha y motivo de cancelacion xd
       pg.fecha_verificacion AS paidAt,
       c.id_doctor AS doctorId,
       c.id_especialidad AS specialtyId,
       c.fecha_cancelacion AS cancelledAt,
       c.motivo_cancelacion AS cancellationReason
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
OUTER APPLY (SELECT TOP (1) l.codigo_referencia
             FROM dbo.linea_captura AS l
             WHERE l.id_cita = c.id_cita
             ORDER BY l.id_linea_captura DESC) AS lc
-- Solo un pago aplicado (linea paid): un pago tardio o sin aplicar no cuenta como pagada la cita, igual que vw_estado_pago_cita xd
OUTER APPLY (SELECT TOP (1) p.fecha_verificacion
             FROM dbo.linea_captura AS l2
             JOIN dbo.pago_en_linea AS p ON p.id_linea_captura = l2.id_linea_captura
             WHERE l2.id_cita = c.id_cita AND l2.estado = 'paid'
             ORDER BY p.id_pago_en_linea) AS pg;
GO

CREATE OR ALTER PROCEDURE dbo.usp_listar_citas_paciente
    @id_cuenta_actor int,
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    SELECT v.folio, v.specialty, v.doctor, v.startAt, v.endAt, v.room, v.status, v.paymentReference, v.paymentDeadline, v.price,
           v.paidAt, v.doctorId, v.specialtyId, v.cancelledAt, v.cancellationReason
    FROM dbo.vw_citas_paciente AS v
    WHERE v.id_paciente = @id_paciente
    ORDER BY v.startAt DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_horarios_doctor
    @id_doctor int,
    @fecha date
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
    -- Si el dia local completo no puede contener un inicio reservable (48 horas a 3 meses), devuelve el mismo conjunto de columnas vacio; evita el desbordamiento de fechas lejanas xd
    IF @fecha IS NULL
       OR @fecha < CAST(dbo.fn_hora_local(DATEADD(hour, 48, @ahora)) AS date)
       OR @fecha >= CAST(dbo.fn_hora_local(dbo.fn_limite_tres_meses(@ahora)) AS date)
    BEGIN
        SELECT CAST(NULL AS datetime2(3)) AS startAt, CAST(NULL AS datetime2(3)) AS endAt, CAST(NULL AS smallint) AS roomId, CAST(NULL AS varchar(10)) AS room WHERE 1 = 0;
        RETURN;
    END;
    SELECT h.fecha_inicio AS startAt, h.fecha_fin AS endAt, h.id_consultorio AS roomId, co.codigo AS room
    FROM dbo.fn_horarios_doctor(
            @id_doctor,
            dbo.fn_utc_desde_local(CAST(@fecha AS datetime2(3))),
            dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(@fecha AS datetime2(3)))),
            SYSUTCDATETIME()) AS h
    JOIN dbo.consultorio AS co ON co.id_consultorio = h.id_consultorio
    ORDER BY h.fecha_inicio;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_pagar_cita_simulado_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int,
    @clave_idempotencia uniqueidentifier,
    @resultado_simulado varchar(10) = 'approved',
    @fecha_referencia datetime2(3) = NULL,
    @codigo_reportado char(20) = NULL,
    @monto_reportado decimal(12,2) = NULL,
    @moneda_reportada char(3) = NULL,
    @codigo_publico char(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3);
    DECLARE @id_cita int, @estado tinyint, @inicio datetime2(3), @limite datetime2(3), @politica smallint, @precio decimal(12,2), @id_esp smallint;
    DECLARE @nacimiento date, @cta_paciente int, @es_menor bit;
    DECLARE @id_linea int, @codigo char(20), @monto decimal(12,2), @moneda char(3), @estado_linea varchar(12);
    DECLARE @clave varchar(100), @txn varchar(60), @carga nvarchar(max), @guid varchar(36);
    DECLARE @id_evento bigint, @ev_resultado varchar(12), @ev_codigo char(20), @ev_monto decimal(12,2), @ev_moneda char(3);
    DECLARE @cod_ev char(20), @monto_ev decimal(12,2), @moneda_ev char(3), @codigo_ajeno bit, @otra_linea int;
    DECLARE @id_pago int, @id_reembolso int, @replayed bit = 0;
    DECLARE @r_estado nvarchar(100), @r_pago varchar(12), @r_pagado datetime2(3), @carga_ev nvarchar(max);
    -- Siempre abre su propia transaccion (anidada si quien llama ya tenia una) y solo deshace si es suya, igual que usp_cancelar_cita_con_referencia xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        BEGIN TRANSACTION;

        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- D-139: con @codigo_publico no hay cuenta (el pagador es anonimo y su prueba es el codigo de la linea de captura); cuenta y codigo juntos no son validos,
        -- y el codigo reportado (que clasificaria unmatched o untrusted y escribiria un evento) no se combina con el codigo publico xd
        IF @folio IS NULL OR @id_paciente IS NULL OR (@id_cuenta_actor IS NULL AND @codigo_publico IS NULL) OR (@id_cuenta_actor IS NOT NULL AND @codigo_publico IS NOT NULL)
           OR (@codigo_publico IS NOT NULL AND @codigo_reportado IS NOT NULL) OR @clave_idempotencia IS NULL
           OR @resultado_simulado IS NULL OR @resultado_simulado NOT IN ('approved', 'declined')
            THROW 51009, N'Faltan datos obligatorios o no son válidos para pagar la cita.', 1;
        -- La cuenta se revisa contra el paciente antes de buscar el folio, para no revelar los folios de un paciente ajeno xd
        IF @codigo_publico IS NULL AND NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
            THROW 51082, N'No tiene acceso a este paciente.', 1;
        -- Una cita ajena o inexistente da el mismo error xd
        SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio AND c.id_paciente = @id_paciente;
        -- Con codigo publico todo fallo de busqueda es el mismo 51307, con el mismo texto xd
        IF @id_cita IS NULL AND @codigo_publico IS NOT NULL THROW 51307, N'No encontramos una cita pendiente de pago con ese folio y esa línea de captura.', 1;
        IF @id_cita IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Regla de edad del pagador (PROVISIONAL, PD-4): fuera de la cuenta propia, solo el tutor de un menor paga xd
        SELECT @nacimiento = p.fecha_nacimiento, @cta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        SET @es_menor = CASE WHEN dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18 THEN 1 ELSE 0 END;
        IF @codigo_publico IS NULL AND @es_menor = 0 AND @id_cuenta_actor <> ISNULL(@cta_paciente, 0)
            THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;

        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @limite = c.fecha_limite_pago, @politica = c.id_politica_cancelacion,
               @precio = c.precio, @id_esp = c.id_especialidad
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @id_linea = l.id_linea_captura, @codigo = l.codigo_referencia, @monto = l.monto, @moneda = l.moneda
        FROM dbo.linea_captura AS l WHERE l.id_cita = @id_cita;
        -- Una cita gratuita (seguimiento o reposicion, D-80) no tiene linea de captura xd
        IF @id_linea IS NULL AND @codigo_publico IS NOT NULL THROW 51307, N'No encontramos una cita pendiente de pago con ese folio y esa línea de captura.', 1;
        IF @id_linea IS NULL THROW 51111, N'Esta cita no tiene pago pendiente.', 1;
        -- D-139: un codigo que no es el de la linea de esta cita se rechaza antes de buscar la clave y antes de cualquier escritura, sin dejar evento xd
        IF @codigo_publico IS NOT NULL AND @codigo <> @codigo_publico THROW 51307, N'No encontramos una cita pendiente de pago con ese folio y esa línea de captura.', 1;

        -- Llave del evento: lleva el codigo de la linea de ESTA cita, asi una llave que manda el cliente nunca devuelve el resultado de otra cita xd
        SET @guid = LOWER(CONVERT(char(36), @clave_idempotencia));
        SET @clave = 'SIM-EVT-' + RTRIM(@codigo) + '-' + @guid;
        SET @cod_ev = ISNULL(@codigo_reportado, @codigo);
        SET @monto_ev = ISNULL(@monto_reportado, @monto);
        SET @moneda_ev = ISNULL(@moneda_reportada, @moneda);

        SELECT @id_evento = e.id_evento_proveedor_pago, @ev_resultado = e.resultado_coincidencia, @ev_codigo = e.codigo_referencia,
               @ev_monto = e.monto, @ev_moneda = e.moneda, @carga_ev = e.carga_cruda
        FROM dbo.evento_proveedor_pago AS e WHERE e.clave_deduplicacion = @clave;

        IF @id_evento IS NOT NULL
        BEGIN
            -- Reproduccion: la misma llave con el mismo contenido devuelve el resultado guardado sin escribir; con otro contenido es un error (RF-07) xd
            IF (CASE WHEN @resultado_simulado = 'declined' THEN 1 ELSE 0 END) <> (CASE WHEN @ev_resultado = 'declined' THEN 1 ELSE 0 END)
               OR @cod_ev <> ISNULL(@ev_codigo, '') OR @monto_ev <> ISNULL(@ev_monto, -1) OR @moneda_ev <> ISNULL(@ev_moneda, '')
                THROW 51110, N'Esta solicitud de pago ya se usó con otros datos.', 1;
            SET @replayed = 1;
            -- El resultado de un intento es estable (SPEC-012/CA-04): se lee de la instantanea guardada con el evento, nunca del estado actual de la cita xd
            SET @r_estado = JSON_VALUE(@carga_ev, '$.respuesta.estadoCita');
            SET @r_pago = JSON_VALUE(@carga_ev, '$.respuesta.estadoPago');
            SET @r_pagado = TRY_CONVERT(datetime2(3), JSON_VALUE(@carga_ev, '$.respuesta.pagadoEn'), 126);
        END
        ELSE
        BEGIN
            -- Vencimiento perezoso (D-89): la cita del paciente con el plazo vencido pasa a 3 antes de decidir xd
            EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_paciente = @id_paciente;
            SELECT @estado = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
            SELECT @estado_linea = l.estado FROM dbo.linea_captura AS l WHERE l.id_linea_captura = @id_linea;

            SET @codigo_ajeno = CASE WHEN @codigo_reportado IS NOT NULL AND @codigo_reportado <> @codigo THEN 1 ELSE 0 END;
            IF @codigo_ajeno = 1
                SELECT @otra_linea = l.id_linea_captura FROM dbo.linea_captura AS l WHERE l.codigo_referencia = @codigo_reportado;

            -- Clasificacion: gana la primera que aplica xd
            SET @ev_resultado = CASE
                WHEN @resultado_simulado = 'declined' THEN 'declined'
                WHEN @codigo_ajeno = 1 AND @otra_linea IS NULL THEN 'unmatched'
                WHEN @codigo_ajeno = 1 THEN 'untrusted'
                WHEN @monto_ev <> @monto OR @moneda_ev <> @moneda THEN 'untrusted'
                WHEN EXISTS (SELECT 1 FROM dbo.pago_en_linea AS p WHERE p.id_linea_captura = @id_linea) THEN 'duplicate'
                WHEN @estado_linea = 'issued' AND @estado = 1 AND @ref <= @limite THEN 'matched'
                ELSE 'late' END;

            -- Instantanea de la respuesta de ESTE intento (estado de la cita y del pago, y hora del pago, tal como quedan al terminar); el evento es de solo
            -- insercion, por eso se calcula antes de insertarlo. Una transicion posterior de la cita (por ejemplo su cancelacion) no la cambia xd
            SELECT @r_estado = CASE WHEN @ev_resultado = 'matched' THEN (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 2) ELSE ec.nombre END,
                   @r_pago = CAST(CASE WHEN @ev_resultado = 'matched' THEN 'paid' WHEN l.estado = 'issued' AND ef.id_estado = 3 THEN 'expired' ELSE l.estado END AS varchar(12)),
                   @r_pagado = CASE WHEN @ev_resultado = 'matched' THEN @ref ELSE pg.fecha_verificacion END
            FROM dbo.cita AS c
            CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
            JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
            JOIN dbo.linea_captura AS l ON l.id_linea_captura = @id_linea
            OUTER APPLY (SELECT p.fecha_verificacion FROM dbo.pago_en_linea AS p WHERE p.id_linea_captura = l.id_linea_captura AND l.estado = 'paid') AS pg
            WHERE c.id_cita = @id_cita;

            -- Transaccion simulada: unica por linea y llave, exactamente 60 caracteres xd
            SET @txn = 'SIMTXN-' + RTRIM(@codigo) + '-' + REPLACE(@guid, '-', '');
            -- Carga cruda del simulador, armada aqui y nunca devuelta al paciente xd
            SET @carga = N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(@cod_ev) + N'","monto":' + CAST(@monto_ev AS nvarchar(20))
                       + N',"estatus":"' + CASE WHEN @ev_resultado = 'declined' THEN N'rechazado' ELSE N'aprobado' END
                       + N'","respuesta":{"estadoCita":"' + STRING_ESCAPE(@r_estado, 'json') + N'","estadoPago":"' + @r_pago + N'","pagadoEn":'
                       + ISNULL(N'"' + CONVERT(nvarchar(30), @r_pagado, 126) + N'"', N'null') + N'}}';

            -- fecha_recepcion se escribe siempre: su valor por defecto es el reloj real y rompe la restriccion de verificacion posterior con fechas fijas xd
            INSERT INTO dbo.evento_proveedor_pago
                (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
                 fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
            VALUES
                (CASE WHEN @codigo_ajeno = 1 THEN NULL ELSE @id_linea END, @clave,
                 CASE WHEN @ev_resultado IN ('matched', 'late') THEN @txn END, @cod_ev, @monto_ev, @moneda_ev,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'unmatched') THEN @ref END,
                 @ref,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate') THEN @ref END,
                 @carga, @ev_resultado,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'declined') THEN 'system' END,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'declined') THEN @ref END,
                 CASE @ev_resultado WHEN 'matched' THEN 'applied' WHEN 'late' THEN 'refund_requested' WHEN 'duplicate' THEN 'discarded' WHEN 'declined' THEN 'discarded' END);
            SET @id_evento = SCOPE_IDENTITY();

            IF @ev_resultado = 'matched'
            BEGIN
                INSERT INTO dbo.pago_en_linea
                    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (@id_linea, @id_evento, @txn, @monto, @moneda, @ref, @ref, @ref);
                UPDATE dbo.linea_captura SET estado = 'paid', referencia_proveedor = 'SIM-' + RIGHT(@codigo, 8) WHERE id_linea_captura = @id_linea;
                UPDATE dbo.cita SET id_estado_cita = 2 WHERE id_cita = @id_cita;
                -- La bitacora lleva el actor del sistema: la etiqueta "Verificacion del pago en linea" sale de la vista (RN-17) xd
                INSERT INTO dbo.bitacora_estado_cita
                    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                     id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
                VALUES (@id_cita, @folio, @ref, 1, 2, @inicio, @id_esp, @precio, @politica, 0, 'system', NULL, N'Verificación del pago en línea');
            END
            ELSE IF @ev_resultado = 'late'
            BEGIN
                -- D-24: el pago verificado despues del plazo no reactiva la cita; se registra sobre la linea vencida o cancelada y se devuelve el 100 %
                -- por el flujo de reembolso en linea. Sin cambio de estado de la cita ni de la linea (la transicion 3 a 2 esta prohibida, RN-06) xd
                INSERT INTO dbo.pago_en_linea
                    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (@id_linea, @id_evento, @txn, @monto, @moneda, @ref, @ref, @ref);
                SET @id_pago = SCOPE_IDENTITY();
                EXEC dbo.usp_crear_reembolso
                    @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = 100.00, @origen = 'unapplied_payment',
                    @id_caso = NULL, @tipo_creador = 'system', @id_cuenta_creador = NULL, @ref = @ref, @id_reembolso = @id_reembolso OUTPUT;
            END;
        END;

        -- Resultado: sale de la instantanea del intento (la de ahora o la guardada), no del estado actual de la cita; el reembolso es solo el que este
        -- intento creo (un pago tardio), nunca el de una cancelacion posterior xd
        SELECT c.folio AS folio,
               @ev_resultado AS outcome,
               @r_estado AS appointmentStatus,
               CAST(@r_pago AS varchar(12)) AS paymentState,
               l.monto AS amount,
               @r_pagado AS paidAt,
               pe.id_transaccion_proveedor AS transactionId,
               rf.monto AS refundAmount,
               CAST(CASE WHEN rf.monto IS NOT NULL THEN 'processing' END AS varchar(12)) AS refundState,
               @replayed AS replayed
        FROM dbo.cita AS c
        JOIN dbo.linea_captura AS l ON l.id_linea_captura = @id_linea
        OUTER APPLY (SELECT p.id_transaccion_proveedor FROM dbo.pago_en_linea AS p WHERE p.id_evento_proveedor_pago = @id_evento) AS pe
        OUTER APPLY (SELECT r.monto FROM dbo.solicitud_reembolso AS r JOIN dbo.pago_en_linea AS p ON p.id_pago_en_linea = r.id_pago_en_linea
                     WHERE p.id_evento_proveedor_pago = @id_evento AND @ev_resultado = 'late' AND r.origen = 'unapplied_payment') AS rf
        WHERE c.id_cita = @id_cita;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        -- No se traducen 2601 ni 2627: con todo serializado bajo agenda_citas una llave repetida aqui es un error de programacion xd
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO


-- ============================================================
-- 2. Medico: ventana, perfil, expediente, resultado de servicio y caso incompleto
-- ============================================================ xd

-- D-24: ventana del medico sobre el expediente: una cita suya con el paciente, en estado efectivo 2 (pagada, sin cerrar), desde 24 h antes del inicio hasta el fin de
-- la ventana clinica. El cierre (6), la cancelacion (4, 5), la inasistencia (7) y la atencion incompleta (8) la terminan porque el estado deja de ser 2. Interna, sin GRANT.
-- Si hay varias citas que la abren, acceso_hasta es el fin de la ventana mas tardio xd
CREATE OR ALTER FUNCTION dbo.fn_doctor_puede_leer_expediente (@id_doctor int, @id_paciente int, @ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT TOP (1) c.id_cita AS id_cita, dbo.fn_fin_ventana_clinica(c.fecha_inicio) AS acceso_hasta
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
WHERE c.id_doctor = @id_doctor AND c.id_paciente = @id_paciente
  AND ef.id_estado = 2
  AND @ref >= DATEADD(hour, -24, c.fecha_inicio)
  AND @ref < dbo.fn_fin_ventana_clinica(c.fecha_inicio)
ORDER BY dbo.fn_fin_ventana_clinica(c.fecha_inicio) DESC, c.id_cita;
GO

-- Perfil propio del medico, solo lectura (D-121: el medico edita solo su correo de contacto, su telefono y su contrasena, por otras rutas). Dos conjuntos:
-- (1) una fila con el perfil y (2) su horario vigente y futuro con consultorio (vw_horario_doctor). @conjunto (1 o 2; otro valor, 51181) devuelve solo uno, para las pruebas xd
CREATE OR ALTER PROCEDURE dbo.usp_perfil_doctor
    @identificador_doctor varchar(20),
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    IF @conjunto IS NOT NULL AND @conjunto NOT IN (1, 2) THROW 51181, N'El conjunto del perfil es 1 o 2.', 1;
    IF @conjunto IS NULL OR @conjunto = 1
    SELECT cu.identificador_institucional AS identifier,
           e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS fullName,
           sp.nombre AS specialty,
           d.cedula_profesional AS license,
           e.curp AS curp,
           e.numero_empleado AS employeeNumber,
           CONVERT(varchar(10), e.fecha_contratacion, 23) AS hiredOn,
           d.atiende_menores AS seesMinors,
           e.correo_contacto AS email,
           e.telefono AS phone,
           d.id_especialidad AS specialtyId
    FROM dbo.doctor AS d
    JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
    JOIN dbo.especialidad AS sp ON sp.id_especialidad = d.id_especialidad
    WHERE d.id_doctor = @doctor;
    IF @conjunto IS NULL OR @conjunto = 2
    SELECT v.[weekday], v.weekdayName, v.shift, v.startTime, v.endTime, v.roomCode, v.validFrom, v.validTo, v.isCurrent, v.blockId, v.roomId, v.isFuture
    FROM dbo.vw_horario_doctor AS v
    WHERE v.doctorId = @doctor AND (v.isCurrent = 1 OR v.isFuture = 1)
    ORDER BY v.isCurrent DESC, v.validFrom, v.[weekday], v.startTime, v.blockId;
END;
GO

-- Expediente de una cita de este medico, para el contrato del front (DoctorPatientFile; D-24, D-114, D-122, D-142). Se lee por FOLIO de la cita (ya no por paciente): la cita tiene que ser de
-- este medico (si no existe o es de otro, 51310, la misma respuesta) y estar dentro de SU ventana de D-24 (estado efectivo 2, desde 24 h antes del inicio hasta el fin de la ventana clinica;
-- fuera de ella, 51311). Interno, con la referencia de tiempo explicita para que las pruebas fijen la ventana; no se concede. Cuatro conjuntos, siempre en este orden:
-- (1) encabezado, (2) salud (alergias, padecimientos y medidas con su fuente), (3) consultas anteriores y (4) resultados de servicios realizados. @fecha (fecha local) lista todas las del dia
-- en vez de las tres ultimas. De cualquier medico solo salen metadatos; el folio de la receta y el diagnostico solo si la receta emitida es de este medico (D-114, D-142).
-- PROVISIONAL: junto a las tres ultimas atendidas (estado 6) salen como metadatos las de atencion incompleta (estado 8) que empiezan desde la mas antigua de las tres (todas si hay menos
-- de tres), con statusCode 8 y sin contenido; no cuentan entre las tres (D-122, D-42). Sin bitacora de lectura (P-12 abierta). @conjunto (1 a 4) devuelve solo uno, para las pruebas xd
CREATE OR ALTER PROCEDURE dbo.usp_expediente_doctor_con_referencia
    @identificador_doctor varchar(20),
    @folio_cita varchar(20),
    @fecha date = NULL,
    @ref datetime2(3),
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int, @id_cita int, @id_paciente int, @inicio datetime2(3), @cuenta_paciente int, @desde_utc datetime2(3), @hasta_utc datetime2(3),
            @corte datetime2(3), @atendidas int, @fin_ventana datetime2(3);
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    IF @folio_cita IS NULL THROW 51009, N'Falta el folio de la cita.', 1;
    IF @ref IS NULL THROW 51009, N'Falta la referencia de tiempo.', 1;
    IF @conjunto IS NOT NULL AND @conjunto NOT BETWEEN 1 AND 4 THROW 51181, N'El conjunto del expediente va de 1 a 4.', 1;
    SELECT @id_cita = c.id_cita, @id_paciente = c.id_paciente, @inicio = c.fecha_inicio
    FROM dbo.cita AS c WHERE c.folio = @folio_cita AND c.id_doctor = @doctor;
    IF @id_cita IS NULL THROW 51310, N'La cita no existe para este médico.', 1;
    SET @fin_ventana = dbo.fn_fin_ventana_clinica(@inicio);
    IF NOT EXISTS (SELECT 1 FROM dbo.cita AS c CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
                   WHERE c.id_cita = @id_cita AND ef.id_estado = 2 AND @ref >= DATEADD(hour, -24, @inicio) AND @ref < @fin_ventana)
        THROW 51311, N'El expediente se abre 24 horas antes de una cita pagada y se cierra cuando termina la consulta.', 1;
    SELECT @cuenta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
    IF @fecha IS NOT NULL
        SELECT @desde_utc = dbo.fn_utc_desde_local(CAST(@fecha AS datetime2(3))), @hasta_utc = dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(@fecha AS datetime2(3))));

    IF @conjunto IS NULL OR @conjunto = 1
    SELECT p.id_paciente AS patientId,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS fullName,
           p.fecha_nacimiento AS birthDate,
           dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) AS age,
           p.genero AS gender,
           em.tipo_sangre AS bloodType,
           ISNULL(em.estado_alergias, 'unknown') AS allergyState,
           @fin_ventana AS accessUntil
    FROM dbo.paciente AS p
    LEFT JOIN dbo.expediente_medico AS em ON em.id_paciente = p.id_paciente
    WHERE p.id_paciente = @id_paciente;

    -- Alergias, padecimientos y medidas con su fuente y fecha; los valores anteriores se conservan (D-46, D-120) y cada fila dice si sigue vigente xd
    IF @conjunto IS NULL OR @conjunto = 2
    SELECT h.kind, h.[description], h.[source], h.recordedAt, h.active
    FROM (
        SELECT CAST('allergy' AS varchar(12)) AS kind, a.descripcion AS [description],
               CASE WHEN a.origen = 'clinician' THEN N'Registrado por el médico en consulta'
                    WHEN a.id_cuenta_reporta = @cuenta_paciente THEN N'Reportado por el paciente' ELSE N'Reportado por el tutor' END AS [source],
               a.fecha_registro AS recordedAt, CAST(a.activo AS bit) AS active
        FROM dbo.alergia_paciente AS a JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = a.id_expediente_medico
        WHERE em.id_paciente = @id_paciente
        UNION ALL
        SELECT 'condition', pp.descripcion, N'Registrado por el médico en consulta', pp.fecha_registro, CAST(pp.activo AS bit)
        FROM dbo.padecimiento_paciente AS pp JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = pp.id_expediente_medico
        WHERE em.id_paciente = @id_paciente
        UNION ALL
        SELECT 'measurement', CONCAT(CASE WHEN r.estatura_cm IS NULL THEN N'' ELSE CONCAT(N'Talla ', CONVERT(nvarchar(12), CONVERT(float, r.estatura_cm)), N' cm') END,
                                     CASE WHEN r.estatura_cm IS NOT NULL AND r.peso_kg IS NOT NULL THEN N', ' ELSE N'' END,
                                     CASE WHEN r.peso_kg IS NULL THEN N'' WHEN r.estatura_cm IS NULL THEN CONCAT(N'Peso ', CONVERT(nvarchar(12), CONVERT(float, r.peso_kg)), N' kg')
                                          ELSE CONCAT(N'peso ', CONVERT(nvarchar(12), CONVERT(float, r.peso_kg)), N' kg') END),
               CASE WHEN r.id_cuenta_reporta = @cuenta_paciente THEN N'Reportado por el paciente' ELSE N'Reportado por el tutor' END, r.fecha_reporte, CAST(1 AS bit)
        FROM dbo.registro_salud_autorreportado AS r WHERE r.id_paciente = @id_paciente
        UNION ALL
        -- Talla y peso que midio un medico al cerrar una consulta: viven en la receta emitida, sin su contenido clinico xd
        SELECT 'measurement', CONCAT(CASE WHEN rc.estatura_cm IS NULL THEN N'' ELSE CONCAT(N'Talla ', CONVERT(nvarchar(12), CONVERT(float, rc.estatura_cm)), N' cm') END,
                                     CASE WHEN rc.estatura_cm IS NOT NULL AND rc.peso_kg IS NOT NULL THEN N', ' ELSE N'' END,
                                     CASE WHEN rc.peso_kg IS NULL THEN N'' WHEN rc.estatura_cm IS NULL THEN CONCAT(N'Peso ', CONVERT(nvarchar(12), CONVERT(float, rc.peso_kg)), N' kg')
                                          ELSE CONCAT(N'peso ', CONVERT(nvarchar(12), CONVERT(float, rc.peso_kg)), N' kg') END),
               N'Registrado por el médico en consulta', rc.fecha_emision, CAST(1 AS bit)
        FROM dbo.receta AS rc JOIN dbo.cita AS c ON c.id_cita = rc.id_cita
        WHERE c.id_paciente = @id_paciente AND rc.estado = 'issued' AND (rc.estatura_cm IS NOT NULL OR rc.peso_kg IS NOT NULL)
    ) AS h
    ORDER BY h.recordedAt DESC, h.kind, h.[description];

    -- Consultas atendidas (estado 6) y de atencion incompleta (estado 8, solo metadatos). Sin @fecha: las tres ultimas atendidas y las incompletas desde la mas antigua de ellas xd
    IF @conjunto IS NULL OR @conjunto = 3
    BEGIN
        SELECT @atendidas = COUNT(*), @corte = MIN(t.fecha_inicio)
        FROM (SELECT TOP (3) c.fecha_inicio FROM dbo.cita AS c WHERE c.id_paciente = @id_paciente AND c.id_estado_cita = 6 ORDER BY c.fecha_inicio DESC, c.id_cita DESC) AS t;
        SELECT c.folio AS appointmentFolio, c.fecha_inicio AS startAt, esp.nombre AS specialty, dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
               CASE WHEN c.id_estado_cita = 6 AND r.id_receta IS NOT NULL THEN r.folio END AS prescriptionFolio,
               CASE WHEN c.id_estado_cita = 6 AND r.id_receta IS NOT NULL THEN r.diagnostico END AS diagnosis,
               ec.nombre AS [status], c.id_estado_cita AS statusCode
        FROM dbo.cita AS c
        JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita
        JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
        LEFT JOIN dbo.receta AS r ON r.id_cita = c.id_cita AND r.estado = 'issued' AND r.id_doctor = @doctor
        WHERE c.id_paciente = @id_paciente AND c.id_estado_cita IN (6, 8)
          AND ((@fecha IS NOT NULL AND c.fecha_inicio >= @desde_utc AND c.fecha_inicio < @hasta_utc)
               OR (@fecha IS NULL AND ((c.id_estado_cita = 6 AND c.id_cita IN (SELECT TOP (3) c3.id_cita FROM dbo.cita AS c3 WHERE c3.id_paciente = @id_paciente AND c3.id_estado_cita = 6 ORDER BY c3.fecha_inicio DESC, c3.id_cita DESC))
                                    OR (c.id_estado_cita = 8 AND (@atendidas < 3 OR c.fecha_inicio >= @corte)))))
        ORDER BY c.fecha_inicio DESC, c.id_cita DESC;
    END;

    -- Servicios realizados que tienen resultado (su version mas reciente): los tres ultimos o todos los del dia local de @fecha por su hora programada; el texto completo se lee con usp_resultado_servicio_doctor xd
    IF @conjunto IS NULL OR @conjunto = 4
    SELECT s.requestId, s.reservationFolio, s.[service], s.laboratory, s.startAt, s.generatedAt, s.[version], s.summary, s.isSimulated
    FROM (
        SELECT ss.id_solicitud_servicio AS requestId, rs.folio AS reservationFolio, ss.nombre_servicio_congelado AS [service], ss.nombre_laboratorio_congelado AS laboratory,
               ss.fecha_inicio_programado AS startAt, res.fecha_generacion AS generatedAt, res.numero_version AS [version], res.resumen_resultado AS summary, CAST(res.es_simulado AS bit) AS isSimulated,
               ROW_NUMBER() OVER (ORDER BY ss.fecha_inicio_programado DESC, ss.id_solicitud_servicio DESC) AS rn
        FROM dbo.reserva_servicio AS rs
        JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = rs.id_reserva_servicio
        CROSS APPLY (SELECT TOP (1) r.fecha_generacion, r.numero_version, r.resumen_resultado, r.es_simulado FROM dbo.resultado_servicio AS r
                     WHERE r.id_solicitud_servicio = ss.id_solicitud_servicio ORDER BY r.numero_version DESC, r.id_resultado_servicio DESC) AS res
        WHERE rs.id_paciente = @id_paciente AND ss.estado_cumplimiento = 'performed'
          AND (@fecha IS NULL OR (ss.fecha_inicio_programado >= @desde_utc AND ss.fecha_inicio_programado < @hasta_utc))
    ) AS s
    WHERE @fecha IS NOT NULL OR s.rn <= 3
    ORDER BY s.startAt DESC, s.requestId DESC;
END;
GO

-- Envoltorio concedido: la referencia de tiempo es siempre el reloj de la base xd
CREATE OR ALTER PROCEDURE dbo.usp_expediente_doctor
    @identificador_doctor varchar(20),
    @folio_cita varchar(20),
    @fecha date = NULL,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME();
    EXEC dbo.usp_expediente_doctor_con_referencia @identificador_doctor = @identificador_doctor, @folio_cita = @folio_cita, @fecha = @fecha, @ref = @ref, @conjunto = @conjunto;
END;
GO

-- "Ver resultado" de un servicio realizado del paciente, con la misma ventana del expediente (51301). La solicitud de otro paciente, una no realizada o una sin resultado dan 51302.
-- No ejecuta el barrido de servicios (usp_realizar_servicios_con_referencia): una lectura del medico no escribe; si el servicio aun no se marco como realizado, no esta en el expediente.
-- Mismas columnas que la lectura del paciente (usp_resultado_servicio_paciente_con_referencia, 036). Interno con referencia de tiempo xd
CREATE OR ALTER PROCEDURE dbo.usp_resultado_servicio_doctor_con_referencia
    @identificador_doctor varchar(20),
    @id_paciente int,
    @id_solicitud int,
    @ref datetime2(3)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    IF @id_paciente IS NULL OR @id_paciente < 1 OR @id_solicitud IS NULL OR @id_solicitud < 1 THROW 51181, N'El identificador del paciente o del resultado no es válido.', 1;
    IF @ref IS NULL THROW 51009, N'Falta la referencia de tiempo.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_doctor_puede_leer_expediente(@doctor, @id_paciente, @ref))
        THROW 51301, N'El expediente de este paciente no está disponible.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                   JOIN dbo.reserva_servicio AS rv ON rv.id_reserva_servicio = ss.id_reserva_servicio
                   JOIN dbo.resultado_servicio AS rs ON rs.id_solicitud_servicio = ss.id_solicitud_servicio
                   WHERE ss.id_solicitud_servicio = @id_solicitud AND rv.id_paciente = @id_paciente AND ss.estado_cumplimiento = 'performed')
        THROW 51302, N'El resultado no existe o no está disponible.', 1;
    SELECT TOP (1) ss.id_solicitud_servicio AS requestId, r.folio AS folio, ss.nombre_servicio_congelado AS [service], ss.nombre_laboratorio_congelado AS laboratory,
           em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician,
           ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt, l.fecha_llegada AS arrivedAt, rs.fecha_generacion AS generatedAt,
           rs.numero_version AS [version], rs.resumen_resultado AS summary, rs.es_simulado AS isSimulated, rs.referencia_documento_informe AS reportReference,
           rs.datos_grafica AS chartData
    FROM dbo.solicitud_servicio AS ss
    JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    JOIN dbo.resultado_servicio AS rs ON rs.id_solicitud_servicio = ss.id_solicitud_servicio
    LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
    LEFT JOIN dbo.empleado AS em ON em.id_empleado = ss.id_tecnico_realiza
    WHERE ss.id_solicitud_servicio = @id_solicitud AND r.id_paciente = @id_paciente
    ORDER BY rs.numero_version DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_resultado_servicio_doctor
    @identificador_doctor varchar(20),
    @id_paciente int,
    @id_solicitud int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME();
    EXEC dbo.usp_resultado_servicio_doctor_con_referencia @identificador_doctor = @identificador_doctor, @id_paciente = @id_paciente, @id_solicitud = @id_solicitud, @ref = @ref;
END;
GO

-- Detalle del caso de atencion incompleta de una cita del medico (D-57, D-79, D-81, D-140): quien lo declaro, cuando y por que. Funciona aunque la cita no tenga receta
-- (por ejemplo la que recepcion declaro sin iniciar, o las de la semilla); usp_obtener_consulta_con_referencia sigue dando 51143 sin receta. Una cita ajena o inexistente da 51019;
-- una sin caso, 51304. declaredBy es system, receptionist o doctor; declaredByName es NULL para system xd
CREATE OR ALTER PROCEDURE dbo.usp_caso_incompleto_doctor
    @identificador_doctor varchar(20),
    @folio_cita varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int, @id_cita int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    IF @folio_cita IS NULL THROW 51009, N'Falta el folio de la cita.', 1;
    SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio_cita AND c.id_doctor = @doctor;
    IF @id_cita IS NULL THROW 51019, N'La cita no existe para este doctor.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta AS cs WHERE cs.id_cita = @id_cita)
        THROW 51304, N'La consulta no tiene un caso de atención incompleta.', 1;
    SELECT c.folio AS folio,
           cs.tipo_declara AS declaredBy,
           CASE WHEN cs.tipo_declara = 'system' THEN NULL
                ELSE (SELECT e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') FROM dbo.empleado AS e WHERE e.id_cuenta_usuario = cs.id_cuenta_apertura) END AS declaredByName,
           cs.fecha_apertura AS declaredAt,
           dbo.fn_motivo_caso_incompleto(cs.tipo_declara, cs.motivo) AS reason,
           cs.atencion_brindada AS careProvided,
           cs.estado_caso AS caseState
    FROM dbo.caso_seguimiento_consulta AS cs
    JOIN dbo.cita AS c ON c.id_cita = cs.id_cita
    WHERE cs.id_cita = @id_cita;
END;
GO


-- ============================================================
-- 3. Paciente: cuenta propia y reembolso de la consulta incompleta
-- ============================================================ xd

-- Datos propios de la cuenta de paciente para GET /api/me: CURP y correo de acceso (ademas de nombre, nacimiento, correo de contacto y telefono).
-- Una cuenta que no es de paciente o esta inactiva da 51079; una de paciente sin registro de paciente ligado, 51082 xd
CREATE OR ALTER PROCEDURE dbo.usp_cuenta_propia_paciente
    @id_cuenta_actor int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL THROW 51009, N'Falta la cuenta.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                   WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1 AND r.codigo = 'patient')
        THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_cuenta_usuario = @id_cuenta_actor)
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    SELECT cu.id_cuenta_usuario AS accountId,
           p.id_paciente AS patientId,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS fullName,
           p.fecha_nacimiento AS birthDate,
           p.curp AS curp,
           cu.correo_acceso AS loginEmail,
           p.correo_contacto AS contactEmail,
           p.telefono AS phone
    FROM dbo.paciente AS p
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario
    WHERE p.id_cuenta_usuario = @id_cuenta_actor;
END;
GO

-- D-79: el paciente (o el tutor de un menor) elige el reembolso del 100 % de una consulta de atencion incompleta (estado 8), sin validacion del administrador y sin plazo (el limite de
-- 48 horas es solo del seguimiento). Interno con referencia de tiempo; no se concede. Orden de candados de 029: agenda_citas, cita_<id> y cita_paciente_<id>. Aplica antes la ventana clinica
-- (usp_aplicar_ventana_clinica) para que una consulta en curso pasada de 24 h abra su caso bajo demanda. Repetir la eleccion no escribe nada y responde replayed = 1; despues de un
-- seguimiento da 51305; una cita sin pago en linea (gratuita) da 51306; sin caso, 51304; una cita inexistente y la de otra cuenta dan la misma 51019 (el actor se comprueba antes del candado global). No agrega eventos nuevos a las bitacoras de pago.
-- El reembolso nace en proceso (como el de la cancelacion del doctor) y el barrido de reembolsos lo completa (009, 038). Salida: folio, caseState, choice, choiceAt, refundAmount, refundState, replayed xd
CREATE OR ALTER PROCEDURE dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia
    @id_cuenta_actor int,
    @folio_cita varchar(20),
    @ref datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @id_cita int, @id_paciente int, @id_caso int, @eleccion varchar(10), @fecha_eleccion datetime2(3), @cerro bit;
    DECLARE @id_pago int, @id_reembolso int, @replayed bit = 0, @nacimiento date, @cuenta_paciente int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @id_cuenta_actor IS NULL OR @folio_cita IS NULL THROW 51009, N'Faltan la cuenta o el folio de la cita.', 1;
        -- Una cita inexistente y la de otro paciente dan LA MISMA respuesta (51019, como 029: no revelar que existe). El actor se comprueba ANTES de tomar el candado global de la agenda,
        -- con una lectura sin candados que solo sirve para rechazar; despues se vuelve a comprobar con los candados tomados (el vinculo del tutor pudo cambiar entre las dos) xd
        SELECT @id_cita = c.id_cita, @id_paciente = c.id_paciente FROM dbo.cita AS c WHERE c.folio = @folio_cita;
        IF @id_cita IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;
        SELECT @nacimiento = p.fecha_nacimiento, @cuenta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1 AND r.codigo = 'patient'
                         AND (cu.id_cuenta_usuario = @cuenta_paciente
                              OR (dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(ISNULL(@ref, SYSUTCDATETIME())) AS date)) < 18
                                  AND EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                                              WHERE pt.id_paciente = @id_paciente AND pt.activo = 1 AND t.id_cuenta_usuario = cu.id_cuenta_usuario))))
            THROW 51019, N'La cita no existe para este paciente.', 1;

        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_paciente_' + CAST(@id_paciente AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@ref, SYSUTCDATETIME());

        -- Actor con los candados tomados: la cuenta propia del paciente o el tutor activo de un menor (la regla de 029); recepcion no elige (D-79); si ya no cumple, la misma 51019 xd
        SELECT @nacimiento = p.fecha_nacimiento, @cuenta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1 AND r.codigo = 'patient'
                         AND (cu.id_cuenta_usuario = @cuenta_paciente
                              OR (dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18
                                  AND EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                                              WHERE pt.id_paciente = @id_paciente AND pt.activo = 1 AND t.id_cuenta_usuario = cu.id_cuenta_usuario))))
            THROW 51019, N'La cita no existe para este paciente.', 1;

        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;

        SELECT @id_caso = cs.id_caso_seguimiento_consulta, @eleccion = cs.eleccion_paciente, @fecha_eleccion = cs.fecha_eleccion_paciente
        FROM dbo.caso_seguimiento_consulta AS cs WITH (UPDLOCK, HOLDLOCK) WHERE cs.id_cita = @id_cita;
        IF @id_caso IS NULL THROW 51304, N'La consulta no tiene un caso de atención incompleta.', 1;
        IF @eleccion = 'follow_up' THROW 51305, N'El caso ya tiene una elección registrada.', 1;

        SELECT @id_pago = pg.id_pago_en_linea
        FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura
        WHERE lc.id_cita = @id_cita AND lc.estado = 'paid';
        IF @id_pago IS NULL THROW 51306, N'Esta cita no tiene un pago en línea que reembolsar.', 1;

        IF @eleccion = 'refund'
            SET @replayed = 1;
        ELSE
        BEGIN
            -- Un reembolso ya existente para el pago no se vuelve a crear (51020 dentro de XACT_ABORT dejaria la transaccion inservible); solo se cierra el caso xd
            SELECT @id_reembolso = r.id_solicitud_reembolso FROM dbo.solicitud_reembolso AS r WHERE r.id_pago_en_linea = @id_pago;
            IF @id_reembolso IS NULL
                EXEC dbo.usp_crear_reembolso @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = 100.00, @origen = 'incomplete_consultation',
                     @id_caso = @id_caso, @tipo_creador = 'account', @id_cuenta_creador = @id_cuenta_actor, @ref = @ref, @id_reembolso = @id_reembolso OUTPUT;
            UPDATE dbo.caso_seguimiento_consulta
            SET eleccion_paciente = 'refund', fecha_eleccion_paciente = @ref, id_cuenta_eleccion_paciente = @id_cuenta_actor, estado_caso = 'closed'
            WHERE id_caso_seguimiento_consulta = @id_caso;
            SET @fecha_eleccion = @ref;
        END;

        SELECT c.folio AS folio, cs.estado_caso AS caseState, cs.eleccion_paciente AS choice, cs.fecha_eleccion_paciente AS choiceAt,
               rf.monto AS refundAmount,
               CAST(CASE WHEN rf.estado = 'completed' THEN 'completed' ELSE 'processing' END AS varchar(12)) AS refundState,
               @replayed AS replayed
        FROM dbo.cita AS c
        JOIN dbo.caso_seguimiento_consulta AS cs ON cs.id_cita = c.id_cita
        JOIN dbo.solicitud_reembolso AS rf ON rf.id_pago_en_linea = @id_pago
        WHERE c.id_cita = @id_cita;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Envoltorio concedido al paciente y a su tutor: la referencia es el reloj de la base; la cuenta es la de la sesion xd
CREATE OR ALTER PROCEDURE dbo.usp_elegir_reembolso_consulta_incompleta
    @id_cuenta_actor int,
    @folio_cita varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_elegir_reembolso_consulta_incompleta_con_referencia @id_cuenta_actor = @id_cuenta_actor, @folio_cita = @folio_cita, @ref = NULL;
END;
GO


-- ============================================================
-- 4. Pago publico por folio y linea de captura (D-139, D-04, D-38, D-138)
-- ============================================================ xd

-- La pagina publica solo muestra monto, fecha limite y estado: nunca nombre, CURP, medico, especialidad ni hora. Exige el folio y el codigo de la linea de captura JUNTOS. Un solo error de busqueda:
-- folio inexistente, codigo que no es de ese folio, formato no valido o cita sin linea (gratuita) dan 51307 con el mismo texto. Toda pareja que coincide devuelve su estado, sea cual sea.
-- Una sola lectura, sin barridos ni escrituras. status: pending (linea emitida y plazo vigente), paid, expired (linea vencida, o emitida con el plazo ya pasado aunque el barrido no corrio)
-- o canceled. Los parametros son varchar(100) para que un valor largo se rechace en vez de truncarse xd
CREATE OR ALTER PROCEDURE dbo.usp_consultar_pago_publico
    @folio varchar(100),
    @codigo_referencia varchar(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME();
    IF @folio IS NULL OR LEN(@folio) = 0 OR LEN(@folio) > 20 OR @codigo_referencia IS NULL OR LEN(@codigo_referencia) <> 20 OR @codigo_referencia COLLATE Latin1_General_BIN2 LIKE '%[^0-9]%'
        THROW 51307, N'No encontramos una cita pendiente de pago con ese folio y esa línea de captura.', 1;
    SELECT l.monto AS amount,
           l.moneda AS currency,
           c.fecha_limite_pago AS paymentDeadline,
           CAST(CASE l.estado
                    WHEN 'paid' THEN 'paid'
                    WHEN 'expired' THEN 'expired'
                    WHEN 'canceled' THEN 'canceled'
                    ELSE CASE WHEN ef.id_estado = 3 THEN 'expired' ELSE 'pending' END
                END AS varchar(10)) AS [status]
    FROM dbo.cita AS c
    JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    WHERE c.folio = @folio AND l.codigo_referencia = @codigo_referencia;
    IF @@ROWCOUNT = 0
        THROW 51307, N'No encontramos una cita pendiente de pago con ese folio y esa línea de captura.', 1;
END;
GO

-- Pago simulado sin sesion: valida la pareja (51307) y llama a usp_pagar_cita_simulado_con_referencia con EXEC simple (no INSERT ... EXEC: su ROLLBACK dentro seria el error 3915) con
-- @codigo_publico, que se valida antes de cualquier escritura: un codigo equivocado no deja ningun evento. El resultado es el del pago interno (folio, outcome, appointmentStatus,
-- paymentState, amount, paidAt, transactionId, refundAmount, refundState, replayed); el servidor solo manda al cliente outcome, paymentState, amount y paidAt (D-139). El rechazo
-- simulado no escribe nada (D-138) y lo resuelve el servidor sin llamar aqui. Un pago de una linea vencida o cancelada que coincide se clasifica late y se reembolsa al 100 % (014, D-24) xd
CREATE OR ALTER PROCEDURE dbo.usp_pagar_cita_publico
    @folio varchar(100),
    @codigo_referencia varchar(100),
    @clave_idempotencia uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_paciente int, @codigo char(20);
    IF @folio IS NULL OR LEN(@folio) = 0 OR LEN(@folio) > 20 OR @codigo_referencia IS NULL OR LEN(@codigo_referencia) <> 20 OR @codigo_referencia COLLATE Latin1_General_BIN2 LIKE '%[^0-9]%'
        THROW 51307, N'No encontramos una cita pendiente de pago con ese folio y esa línea de captura.', 1;
    IF @clave_idempotencia IS NULL THROW 51009, N'Falta la clave de idempotencia.', 1;
    SELECT @id_paciente = c.id_paciente, @codigo = l.codigo_referencia
    FROM dbo.cita AS c JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita
    WHERE c.folio = @folio AND l.codigo_referencia = @codigo_referencia;
    IF @id_paciente IS NULL
        THROW 51307, N'No encontramos una cita pendiente de pago con ese folio y esa línea de captura.', 1;
    EXEC dbo.usp_pagar_cita_simulado_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = NULL, @clave_idempotencia = @clave_idempotencia,
         @resultado_simulado = 'approved', @fecha_referencia = NULL, @codigo_publico = @codigo;
END;
GO


-- ============================================================
-- 5. "Active su cuenta" del exmenor y portal habilitado por recepcion (D-68, D-45, D-137, D-150)
-- ============================================================ xd

-- D-68: consulta sin escritura de una CURP. outcome, en este orden: no_record (no hay paciente activo con esa CURP), account_exists (ya tiene cuenta), under_18 (aun es menor), never_linked (nunca tuvo
-- vinculo de tutor: lo registra recepcion) o eligible, con fullName y birthDate (el formulario los muestra bloqueados; D-68 lo pide asi). Formato de CURP no valido: 51009.
-- @curp es varchar(100) para que un valor largo se rechace en vez de truncarse xd
CREATE OR ALTER PROCEDURE dbo.usp_consultar_exmenor
    @curp varchar(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date), @id_paciente int, @cuenta int, @nacimiento date, @nombre nvarchar(200), @vinculo bit, @outcome varchar(14);
    SET @curp = UPPER(LTRIM(RTRIM(@curp)));
    IF @curp IS NULL OR LEN(@curp) <> 18 OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
        THROW 51009, N'La CURP no es válida.', 1;
    -- Un registro inactivo (D-125) no se puede activar: se responde como si no existiera (no_record), la salida que menos revela; PROVISIONAL, el dueno puede preferir otro texto xd
    SELECT @id_paciente = p.id_paciente, @cuenta = p.id_cuenta_usuario, @nacimiento = p.fecha_nacimiento,
           @nombre = p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''),
           @vinculo = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = p.id_paciente) THEN 1 ELSE 0 END
    FROM dbo.paciente AS p WHERE p.curp = @curp AND p.activo = 1;
    SET @outcome = CASE WHEN @id_paciente IS NULL THEN 'no_record'
                        WHEN @cuenta IS NOT NULL THEN 'account_exists'
                        WHEN dbo.fn_edad_paciente(@nacimiento, @hoy) < 18 THEN 'under_18'
                        WHEN @vinculo = 0 THEN 'never_linked'
                        ELSE 'eligible' END;
    SELECT @outcome AS outcome,
           CASE WHEN @outcome = 'eligible' THEN @nombre END AS fullName,
           CASE WHEN @outcome = 'eligible' THEN @nacimiento END AS birthDate;
END;
GO

-- D-68, D-45: el exmenor que ya cumplio 18 activa su cuenta con su correo y su contrasena (el hash Argon2id lo calcula la aplicacion). Interno con referencia de tiempo; no se concede.
-- Candados: registro_curp_<CURP>, menor_curp_<CURP> (el de la vinculacion de 034, para que un vinculo nuevo espere a la activacion), correo_<SHA-256>; despues UPDLOCK, HOLDLOCK sobre el paciente y sus
-- vinculos, igual que usp_vincular_menor_tutor_con_referencia. Revalida dentro de la transaccion (51308 si ya no es elegible), crea la cuenta sin la marca de cambio de contrasena (la eligio la persona),
-- liga la cuenta, termina todo vinculo de tutor activo con motivo adult_account_linked y deja dos eventos: account_created y adult_account_linked. Correo ocupado: 51078. Salida: accountId y patientId xd
CREATE OR ALTER PROCEDURE dbo.usp_activar_cuenta_exmenor_con_referencia
    @curp varchar(100),
    @correo nvarchar(4000),
    @hash_contrasena varchar(8000),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @hoy date, @rc int, @recurso nvarchar(255), @id_paciente int, @id_cuenta int, @cuenta_existente int, @nacimiento date, @vinculos int, @numero int, @mensaje nvarchar(2048), @activo bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @correo = LOWER(LTRIM(RTRIM(@correo)));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @genero = NULLIF(LTRIM(RTRIM(@genero)), '');
        IF @curp IS NULL OR LEN(@curp) <> 18 OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR @correo IS NULL OR LEN(@correo) = 0 OR LEN(@correo) > 254 OR @correo COLLATE Latin1_General_BIN2 LIKE N'%[' + NCHAR(1) + N'-' + NCHAR(32) + NCHAR(127) + NCHAR(160) + NCHAR(8203) + NCHAR(65279) + N']%'
           OR LEN(@correo) - LEN(REPLACE(@correo, N'@', N'')) <> 1 OR @correo NOT LIKE N'_%@_%._%'
           OR @hash_contrasena IS NULL OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR (@genero IS NOT NULL AND @genero NOT IN ('female', 'male', 'other', 'undisclosed'))
            THROW 51009, N'Los datos de la cuenta no son válidos.', 1;
        BEGIN TRANSACTION;
        SET @recurso = N'registro_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'menor_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'correo_' + CONVERT(nvarchar(64), HASHBYTES('SHA2_256', @correo), 2);
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);

        -- Revalida bajo candado: sigue existiendo, sin cuenta, adulto y con al menos un vinculo de tutor en su historia xd
        SELECT @id_paciente = p.id_paciente, @cuenta_existente = p.id_cuenta_usuario, @nacimiento = p.fecha_nacimiento, @activo = p.activo
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.curp = @curp;
        SELECT @vinculos = COUNT(*) FROM dbo.paciente_tutor AS pt WITH (UPDLOCK, HOLDLOCK) WHERE pt.id_paciente = @id_paciente;
        -- Un registro inactivo (D-125) tampoco se activa: se revisa bajo el mismo candado xd
        IF @id_paciente IS NULL OR @activo = 0 OR @cuenta_existente IS NOT NULL OR dbo.fn_edad_paciente(@nacimiento, @hoy) < 18 OR @vinculos = 0
            THROW 51308, N'Esta CURP ya no puede activar una cuenta. Revise de nuevo.', 1;
        IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @correo) THROW 51078, N'Ya existe una cuenta con este correo.', 1;

        -- La contrasena la eligio la persona: sin la marca de cambio obligatorio (D-150) xd
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, debe_cambiar_contrasena)
        SELECT r.id_rol, @correo, NULL, @hash_contrasena, 1, @ref, 0 FROM dbo.rol AS r WHERE r.codigo = 'patient';
        SET @id_cuenta = SCOPE_IDENTITY();
        UPDATE dbo.paciente
        SET id_cuenta_usuario = @id_cuenta, fecha_vinculacion_cuenta = @ref, telefono = ISNULL(@telefono, telefono), genero = ISNULL(@genero, genero)
        WHERE id_paciente = @id_paciente;
        -- D-45: todo vinculo de tutor activo termina al ligar la cuenta adulta xd
        UPDATE dbo.paciente_tutor
        SET activo = 0, fecha_desvinculacion = @ref, id_cuenta_desvincula = @id_cuenta, motivo_fin = 'adult_account_linked'
        WHERE id_paciente = @id_paciente AND activo = 1;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_paciente, 'account_created', 'patient', @id_cuenta, @ip_cliente, @ref);
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_paciente, 'adult_account_linked', N'cuenta adulta vinculada', 'patient', @id_cuenta, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_cuenta AS accountId, @id_paciente AS patientId;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_cuenta_usuario_correo_acceso%' THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_activar_cuenta_exmenor
    @curp varchar(100),
    @correo nvarchar(4000),
    @hash_contrasena varchar(8000),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_activar_cuenta_exmenor_con_referencia @curp = @curp, @correo = @correo, @hash_contrasena = @hash_contrasena, @telefono = @telefono, @genero = @genero,
         @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- D-137, D-150, D-136: recepcion habilita el portal de un registro adulto existente sin cuenta, con una identificacion oficial que se verifica en el mostrador (la base no la guarda: no hay donde
-- registrarla sin inventar una columna; queda como pregunta abierta). Patron de usp_registrar_paciente_recepcion_con_referencia (033): sesion de recepcion (51079 si no), candados registro_curp_<CURP>
-- y correo_<SHA-256>, UPDLOCK sobre el paciente. 51242 no existe; 51309 inactivo, menor, con cuenta o sin CURP (PROVISIONAL: la restriccion ck_paciente_curp_con_cuenta exige CURP con cuenta);
-- 51061 si tuvo vinculo de tutor y ya es adulto (va a "Active su cuenta", D-68); 51078 correo ocupado. La cuenta nace con debe_cambiar_contrasena = 1 (D-150) y el evento account_created del
-- actor receptionist. Interno con referencia de tiempo; no se concede. Salida: patientId, accountId y fullName xd
CREATE OR ALTER PROCEDURE dbo.usp_habilitar_portal_paciente_con_referencia
    @hash_token binary(32),
    @id_paciente int,
    @correo_acceso nvarchar(4000),
    @hash_contrasena varchar(8000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @hoy date, @rc int, @recurso nvarchar(255), @id_actor int, @rol varchar(20), @id_sesion bigint, @id_cuenta int;
    DECLARE @curp char(18), @nacimiento date, @activo bit, @cuenta_existente int, @vinculos int, @nombre nvarchar(200), @numero int, @mensaje nvarchar(2048);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @correo_acceso = LOWER(LTRIM(RTRIM(@correo_acceso)));
        IF @id_paciente IS NULL OR @id_paciente < 1
           OR @correo_acceso IS NULL OR LEN(@correo_acceso) = 0 OR LEN(@correo_acceso) > 254
           OR @correo_acceso COLLATE Latin1_General_BIN2 LIKE N'%[' + NCHAR(1) + N'-' + NCHAR(32) + NCHAR(127) + NCHAR(160) + NCHAR(8203) + NCHAR(65279) + N']%'
           OR LEN(@correo_acceso) - LEN(REPLACE(@correo_acceso, N'@', N'')) <> 1 OR @correo_acceso NOT LIKE N'_%@_%._%'
           OR @hash_contrasena IS NULL OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'
            THROW 51009, N'Los datos de acceso no son válidos.', 1;
        SELECT @curp = p.curp FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente) THROW 51242, N'El paciente no existe.', 1;
        IF @curp IS NULL THROW 51309, N'No se puede habilitar el portal para este registro.', 1;
        BEGIN TRANSACTION;
        SET @recurso = N'registro_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'correo_' + CONVERT(nvarchar(64), HASHBYTES('SHA2_256', @correo_acceso), 2);
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        -- La sesion de la recepcionista sigue vigente bajo los candados xd
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
        SELECT @nacimiento = p.fecha_nacimiento, @activo = p.activo, @cuenta_existente = p.id_cuenta_usuario,
               @nombre = p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'')
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.id_paciente = @id_paciente;
        IF @cuenta_existente IS NOT NULL OR @activo = 0 OR dbo.fn_edad_paciente(@nacimiento, @hoy) < 18
            THROW 51309, N'No se puede habilitar el portal para este registro.', 1;
        SELECT @vinculos = COUNT(*) FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = @id_paciente;
        IF @vinculos > 0 THROW 51061, N'Esta CURP pertenece a un menor que ya es adulto; debe activar su cuenta.', 1;
        IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @correo_acceso) THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, debe_cambiar_contrasena)
        SELECT r.id_rol, @correo_acceso, NULL, @hash_contrasena, 1, @ref, 1 FROM dbo.rol AS r WHERE r.codigo = 'patient';
        SET @id_cuenta = SCOPE_IDENTITY();
        UPDATE dbo.paciente SET id_cuenta_usuario = @id_cuenta, fecha_vinculacion_cuenta = @ref WHERE id_paciente = @id_paciente;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_paciente, 'account_created', 'receptionist', @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_paciente AS patientId, @id_cuenta AS accountId, @nombre AS fullName;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_cuenta_usuario_correo_acceso%' THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_habilitar_portal_paciente
    @hash_token binary(32),
    @id_paciente int,
    @correo_acceso nvarchar(4000),
    @hash_contrasena varchar(8000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_habilitar_portal_paciente_con_referencia @hash_token = @hash_token, @id_paciente = @id_paciente, @correo_acceso = @correo_acceso,
         @hash_contrasena = @hash_contrasena, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================
-- 6. Permisos de la aplicacion (D-51): solo los procedimientos sin referencia de tiempo; ninguna tabla, funcion ni procedimiento interno
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_perfil_doctor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_expediente_doctor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_resultado_servicio_doctor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_caso_incompleto_doctor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cuenta_propia_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_elegir_reembolso_consulta_incompleta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_consultar_pago_publico TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_pagar_cita_publico TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_consultar_exmenor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_activar_cuenta_exmenor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_habilitar_portal_paciente TO rol_portal_paciente;
GO
PRINT N'041_medico_paciente_publico: aplicada';
GO
