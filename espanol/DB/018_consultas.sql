/*
  018_consultas.sql xd
  Consulta en curso, autoguardado con revision, cierre atomico con receta final, atencion incompleta y lecturas de la receta (modulo M5, carril L4;
  D-30, D-42, D-52, D-54, D-57, D-76, D-77, D-81, D-92, RN-45, RN-67). Se puede volver a correr: CREATE OR ALTER y cambios de esquema idempotentes xd
  Errores de este modulo (bloque 51140 a 51159 del glosario): 51140 falta la llegada, 51141 la cita no esta en estado 2, 51142 revision vieja,
  51143 no hay consulta en curso, 51144 ventana clinica cerrada, 51145 faltan campos para cerrar, 51146 declaracion de incompleta no procede,
  51147 receta no encontrada para este lector, 51150 receta o partida inmutable (disparadores), 51151 la consulta no empieza antes de la hora programada;
  51152 y 51153 son internos (mal uso del marcador interno, nombre congelado de mas de 180 caracteres) y llegan a la aplicacion como error interno.
  Se reusan 51009, 51010, 51016 y 51022 (actor de demostracion o sesion), 51019 (la cita no existe para este doctor) y 51082 (acceso al paciente) xd
  Lecturas provisionales (cada una vive en una sola funcion o predicado para que la respuesta del duenio cambie una linea):
  - MED-21 (iniciar antes de la hora): no antes del inicio programado aunque la llegada sea anticipada; fn_inicio_consulta_permitido xd
  - P-05 (limite exacto de 24 h): la ventana clinica termina a las 24 h exactas del inicio programado y el limite no se incluye; fn_ventana_clinica_abierta xd
  - Q-8 (llegada sin consulta iniciada): al vencer la ventana pasa a atencion incompleta (estado 8) sin atencion brindada; usp_aplicar_ventana_clinica xd
  - MED-07 / REC-30 (recepcion declara): solo una consulta iniciada, el dia local en que empezo la consulta (D-92) y con la ventana abierta; fn_recepcion_puede_declarar xd
  - D-92 (resolvio C-35): quien declara elige Sin atencion o Atencion parcial, tambien con una receta en curso; el caso guarda id_receta siempre que haya receta y 018
    reemplaza la CK que ataba la atencion parcial a la receta; una declaracion del sistema al terminar la ventana registra atencion parcial xd
  - C-34: el doctor lee y escribe la estatura en metros; la columna guarda centimetros xd
  - MED-04 (alergias), MED-05 (padecimientos) y MED-09 (contenido del PDF): fuera del cierre; el cierre no escribe alergias ni padecimientos xd
  - D-112: la receta lleva la duracion del tratamiento a nivel de receta (dbo.receta.duracion_tratamiento): la escribe el doctor en la consulta con el autoguardado,
    es obligatoria al emitir como diagnostico y tratamiento, se congela al cierre y sale en las lecturas de la receta emitida y en usp_recetas_emitidas_medico xd
  - Rubrica 3P: usp_recetas_emitidas_medico es solo un objeto SQL (sin GRANT ni ruta); el administrador no lee recetas emitidas por ahi, PROVISIONAL xd
  Ventana clinica: 24 h desde la hora de inicio programada. El barrido interno usp_barrer_ventana_clinica lo conecta el integrador a usp_ejecutar_barridos xd
  Orden de candados de todo escritor: agenda_citas y luego cita_<id>; la referencia de tiempo se toma despues de los candados xd
  Las recetas emitidas no se pueden cambiar ni borrar (D-30, D-76): los disparadores lo exigen aun para dbo xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Esquema xd
-- ============================================================ xd

-- Duracion del tratamiento (D-112): texto corto escrito por el doctor, obligatorio al emitir como diagnostico y tratamiento xd
IF COL_LENGTH(N'dbo.receta', N'duracion_tratamiento') IS NULL
    ALTER TABLE dbo.receta ADD duracion_tratamiento nvarchar(100) NULL;
GO

-- Las recetas emitidas antes de D-112 no tienen duracion: se completan con un texto neutral (dato de prueba de 007, no una indicacion real) antes de crear la restriccion xd
-- Solo corre si hay filas por completar;
-- en una segunda corrida ya no hay ninguna y el disparador de inmutabilidad (mas abajo) no se alcanza xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_receta_duracion_si_emitida' AND parent_object_id = OBJECT_ID(N'dbo.receta'))
BEGIN
    EXEC (N'UPDATE dbo.receta SET duracion_tratamiento = N''Según indicación médica'' WHERE estado = ''issued'' AND duracion_tratamiento IS NULL;');
    EXEC (N'ALTER TABLE dbo.receta WITH CHECK ADD CONSTRAINT ck_receta_duracion_si_emitida CHECK (NOT (estado = ''issued'') OR duracion_tratamiento IS NOT NULL);');
END;
GO

-- D-92: la atencion brindada ya no se ata a la receta (sin atencion o atencion parcial, con o sin receta en curso). Se reemplaza la CK de 001 por una que solo
-- valida los valores; idempotente y sin deshabilitar nada xd
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_caso_seguimiento_consulta_atencion_parcial_con_receta' AND parent_object_id = OBJECT_ID(N'dbo.caso_seguimiento_consulta'))
    ALTER TABLE dbo.caso_seguimiento_consulta DROP CONSTRAINT ck_caso_seguimiento_consulta_atencion_parcial_con_receta;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_caso_seguimiento_consulta_atencion_sin_ligar_receta' AND parent_object_id = OBJECT_ID(N'dbo.caso_seguimiento_consulta'))
    ALTER TABLE dbo.caso_seguimiento_consulta WITH CHECK ADD CONSTRAINT ck_caso_seguimiento_consulta_atencion_sin_ligar_receta CHECK (atencion_brindada IN ('none', 'partial'));
GO

-- ============================================================ xd
-- Funciones (cada regla abierta vive en una sola) xd
-- ============================================================ xd

-- Texto vacio o solo blancos (espacio, tabulador, salto de linea) xd
CREATE OR ALTER FUNCTION dbo.fn_texto_en_blanco (@texto nvarchar(max))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN @texto IS NULL OR LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@texto, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) = 0 THEN 1 ELSE 0 END;
END;
GO

-- Folio de la receta: RCT-AAAA-NNNNNN (PAC-06, MED-14); el anio es el local de la emision xd
CREATE OR ALTER FUNCTION dbo.fn_folio_receta (@anio int, @numero int)
RETURNS varchar(20)
AS
BEGIN
    RETURN 'RCT-' + CAST(@anio AS char(4)) + '-' + RIGHT('000000' + CAST(@numero AS varchar(10)), 6);
END;
GO

-- Fin de la ventana clinica: 24 horas desde el inicio programado (D-57) xd
CREATE OR ALTER FUNCTION dbo.fn_fin_ventana_clinica (@inicio datetime2(3))
RETURNS datetime2(3)
AS
BEGIN
    RETURN DATEADD(hour, 24, @inicio);
END;
GO

-- PROVISIONAL (P-05): la ventana esta abierta antes del instante exacto de las 24 h; el limite no se incluye xd
CREATE OR ALTER FUNCTION dbo.fn_ventana_clinica_abierta (@inicio datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN @ref < dbo.fn_fin_ventana_clinica(@inicio) THEN 1 ELSE 0 END;
END;
GO

-- PROVISIONAL (MED-21): la consulta no empieza ni se cierra antes del inicio programado (RF-16, D-24) xd
CREATE OR ALTER FUNCTION dbo.fn_inicio_consulta_permitido (@inicio datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN @ref >= @inicio THEN 1 ELSE 0 END;
END;
GO

-- D-92 (MED-07 / REC-30): recepcion declara una consulta que empezo hoy (el dia local de receta.fecha_inicio) y con la ventana de 24 h abierta xd
CREATE OR ALTER FUNCTION dbo.fn_recepcion_puede_declarar (@inicio datetime2(3), @inicio_consulta datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN CAST(dbo.fn_hora_local(@inicio_consulta) AS date) = CAST(dbo.fn_hora_local(@ref) AS date) AND dbo.fn_ventana_clinica_abierta(@inicio, @ref) = 1
                THEN 1 ELSE 0 END;
END;
GO

-- ============================================================ xd
-- Inmutabilidad (D-30, D-76: nada reabre una receta cerrada) xd
-- ============================================================ xd

-- Una receta emitida o incompleta no se actualiza y ninguna receta se borra; solo se actualiza una en curso xd
CREATE OR ALTER TRIGGER dbo.trg_receta_inmutable ON dbo.receta AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted AS d WHERE d.estado IN ('issued', 'incomplete'))
       OR (NOT EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted))
        THROW 51150, N'Una receta emitida o incompleta no se cambia ni se borra, y ninguna receta se borra.', 1;
END;
GO

-- Las lineas de una receta solo se escriben mientras la receta esta en curso xd
CREATE OR ALTER TRIGGER dbo.trg_partida_receta_inmutable ON dbo.partida_receta AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM (SELECT id_receta FROM inserted UNION SELECT id_receta FROM deleted) AS x
               JOIN dbo.receta AS r ON r.id_receta = x.id_receta WHERE r.estado <> 'in_progress')
        THROW 51150, N'Las lineas de una receta emitida o incompleta no se cambian.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_partida_servicio_receta_inmutable ON dbo.partida_servicio_receta AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM (SELECT id_receta FROM inserted UNION SELECT id_receta FROM deleted) AS x
               JOIN dbo.receta AS r ON r.id_receta = x.id_receta WHERE r.estado <> 'in_progress')
        THROW 51150, N'Las lineas de servicios de una receta emitida o incompleta no se cambian.', 1;
END;
GO

-- ============================================================ xd
-- Ayudantes internos (no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Resuelve la cuenta y el doctor activos por su identificador institucional; nulo es dato faltante (51009) y uno desconocido, inactivo o de otro rol,
-- una configuracion erronea del actor (51022, que la aplicacion trata como sesion no valida) xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_doctor_consulta
    @identificador varchar(20),
    @id_cuenta int OUTPUT,
    @id_doctor int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador IS NULL THROW 51009, N'Falta el identificador del doctor.', 1;
    SELECT @id_cuenta = cu.id_cuenta_usuario, @id_doctor = d.id_doctor
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
    JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    WHERE cu.identificador_institucional = @identificador AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
    IF @id_cuenta IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
END;
GO

-- Marca una consulta incompleta (estado 8, D-81): receta en curso a incompleta, bitacora de estado, caso abierto e historial con el actor y la IP.
-- Debe llamarse dentro de una transaccion que ya tenga agenda_citas y cita_<id>; si no, es un error de programacion (51152). No crea reembolsos (D-79) xd
CREATE OR ALTER PROCEDURE dbo.usp_marcar_consulta_incompleta
    @id_cita int,
    @tipo_declara varchar(12),
    @id_cuenta int,
    @motivo nvarchar(300),
    @atencion varchar(8),
    @ip_cliente varchar(45),
    @ref datetime2(3),
    @id_caso int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @recurso nvarchar(255) = N'cita_' + CAST(@id_cita AS nvarchar(12)), @id_receta int;
    IF @@TRANCOUNT = 0
       OR ISNULL(APPLOCK_MODE('public', 'agenda_citas', 'Transaction'), 'NoLock') <> 'Exclusive'
       OR ISNULL(APPLOCK_MODE('public', @recurso, 'Transaction'), 'NoLock') <> 'Exclusive'
        THROW 51152, N'La consulta incompleta debe marcarse dentro de una transaccion con los candados de la agenda y de la cita.', 1;

    UPDATE dbo.receta SET estado = 'incomplete' WHERE id_cita = @id_cita AND estado = 'in_progress';
    SELECT @id_receta = r.id_receta FROM dbo.receta AS r WHERE r.id_cita = @id_cita AND r.estado = 'incomplete';

    UPDATE dbo.cita SET id_estado_cita = 8 WHERE id_cita = @id_cita AND id_estado_cita = 2;
    IF @@ROWCOUNT = 0 THROW 51141, N'La cita no está en estado de consulta.', 1;

    INSERT INTO dbo.bitacora_estado_cita
        (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
         id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
    SELECT c.id_cita, c.folio, @ref, 2, 8, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 0, @tipo_declara, @id_cuenta, @motivo
    FROM dbo.cita AS c WHERE c.id_cita = @id_cita;

    INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada)
    VALUES (@id_cita, @id_receta, @tipo_declara, @id_cuenta, @ref, @motivo, @atencion);
    SET @id_caso = SCOPE_IDENTITY();

    INSERT INTO dbo.bitacora_historial_consulta
        (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
         desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
    SELECT @tipo_declara, @id_cuenta, @ip_cliente, c.id_cita, c.folio, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date), CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)),
           c.id_paciente, NULL, c.id_doctor, 'incomplete', c.id_especialidad, c.id_consultorio, @ref
    FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
END;
GO

-- Aplica la ventana clinica a una cita (D-57, D-89): si la cita sigue en estado 2, la ventana cerro y hay una receta en curso, o hay llegada y ninguna
-- receta (PROVISIONAL Q-8), la marca incompleta por el sistema. @cerro = 1 avisa al llamador que debe confirmar y rechazar con 51144.
-- Requiere los dos candados, como el marcador xd
CREATE OR ALTER PROCEDURE dbo.usp_aplicar_ventana_clinica
    @id_cita int,
    @ref datetime2(3),
    @cerro bit OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @inicio datetime2(3), @estado tinyint, @hay_receta bit, @estado_receta varchar(12), @hay_llegada bit, @atencion varchar(8), @id_caso int;
    SET @cerro = 0;
    SELECT @inicio = c.fecha_inicio, @estado = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
    IF @estado <> 2 OR dbo.fn_ventana_clinica_abierta(@inicio, @ref) = 1 RETURN;
    SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
    SET @hay_llegada = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita) THEN 1 ELSE 0 END;
    IF @estado_receta = 'in_progress' SET @atencion = 'partial';
    ELSE IF @estado_receta IS NULL AND @hay_llegada = 1 SET @atencion = 'none';
    ELSE RETURN;
    EXEC dbo.usp_marcar_consulta_incompleta @id_cita = @id_cita, @tipo_declara = 'system', @id_cuenta = NULL,
        @motivo = N'La consulta no se cerró dentro de la ventana clínica de 24 horas.', @atencion = @atencion, @ip_cliente = NULL, @ref = @ref, @id_caso = @id_caso OUTPUT;
    SET @cerro = 1;
END;
GO

-- Toma los candados en el orden de M0: primero agenda_citas, luego la cita (se busca por folio con el candado global ya tomado). Con @id_doctor, una cita
-- ajena o inexistente da el mismo 51019 (no revela su existencia); sin el, una cita inexistente es 51009 xd
CREATE OR ALTER PROCEDURE dbo.usp_candados_consulta
    @folio_cita varchar(20),
    @id_doctor int,
    @id_cita int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @rc int, @recurso nvarchar(255), @id_doctor_cita int;
    EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
    IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
    SELECT @id_cita = c.id_cita, @id_doctor_cita = c.id_doctor FROM dbo.cita AS c WHERE c.folio = @folio_cita;
    IF @id_doctor IS NULL AND @id_cita IS NULL THROW 51009, N'La cita no existe.', 1;
    IF @id_doctor IS NOT NULL AND (@id_cita IS NULL OR @id_doctor_cita <> @id_doctor) THROW 51019, N'La cita no existe para este doctor.', 1;
    SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
    EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
    IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
END;
GO

-- Resultado de la consulta del doctor: tres conjuntos (consulta, medicamentos, servicios). Los alias son los del contrato de la API. La revision es el
-- texto 0x... de la version de fila, que la pantalla solo devuelve tal cual. Un doctor ve aqui lo guardado de una receta en curso, emitida o incompleta xd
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
           @ya_iniciada AS alreadyStarted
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
END;
GO


-- ============================================================ xd
-- Iniciar y leer la consulta xd
-- ============================================================ xd

-- Inicia la consulta de una cita del doctor: llegada registrada, estado 2, ventana abierta y no antes del inicio programado (MED-21). Es idempotente:
-- si la receta en curso ya existe, la devuelve con alreadyStarted = 1. Interno, con referencia de tiempo; no se concede xd
-- Resultado: la consulta (usp_resultado_consulta: tres conjuntos) xd
CREATE OR ALTER PROCEDURE dbo.usp_iniciar_consulta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta_doctor int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @id_paciente int, @id_expediente int;
    DECLARE @estado_receta varchar(12), @cerro bit, @numero int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta_doctor IS NULL THROW 51009, N'Faltan el folio de la cita o la cuenta del doctor.', 1;
        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        BEGIN TRANSACTION;
        EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Con la ventana vencida la consulta ya es incompleta: se marca, se confirma y se rechaza (D-57, D-89) xd
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        IF @cerro = 1
        BEGIN
            COMMIT TRANSACTION;
            THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
        END;

        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @id_paciente = c.id_paciente FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @estado_receta = 'in_progress'
        BEGIN
            EXEC dbo.usp_resultado_consulta @id_cita = @id_cita, @ref = @ref, @ya_iniciada = 1;
            COMMIT TRANSACTION;
            RETURN;
        END;
        IF @estado_receta IS NOT NULL THROW 51143, N'La consulta ya no está en curso.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita) THROW 51140, N'Recepción aún no registra la llegada del paciente.', 1;
        -- PROVISIONAL (MED-21): no antes del inicio programado xd
        IF dbo.fn_inicio_consulta_permitido(@inicio, @ref) = 0 THROW 51151, N'La consulta no puede empezar antes de la hora programada.', 1;

        -- El expediente del paciente se crea la primera vez que lo atiende un doctor xd
        SELECT @id_expediente = em.id_expediente_medico FROM dbo.expediente_medico AS em WITH (UPDLOCK, HOLDLOCK) WHERE em.id_paciente = @id_paciente;
        IF @id_expediente IS NULL
        BEGIN
            INSERT INTO dbo.expediente_medico (id_paciente) VALUES (@id_paciente);
            SET @id_expediente = SCOPE_IDENTITY();
        END;
        INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico, fecha_inicio, fecha_ultimo_guardado)
        VALUES (@id_cita, @id_doctor, @id_expediente, @ref, @ref);

        EXEC dbo.usp_resultado_consulta @id_cita = @id_cita, @ref = @ref, @ya_iniciada = 0;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera por la misma consulta xd
        IF @numero IN (2601, 2627) THROW 51143, N'La consulta ya está iniciada o cerrada.', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_iniciar_consulta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @fecha_referencia = NULL;
END;
GO

-- Lee la consulta del doctor asignado (en curso, emitida o incompleta). Solo ese doctor: el administrador no lee una consulta en curso ni el contenido de una
-- incompleta (D-42) y recepcion nunca ve recetas; ninguna vista concedida expone el contenido. Si la ventana vencio, primero marca la consulta (D-57) xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_consulta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta_doctor int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @estado_receta varchar(12), @cerro bit, @hay_llegada bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta_doctor IS NULL THROW 51009, N'Faltan el folio de la cita o la cuenta del doctor.', 1;
        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        SELECT @id_cita = c.id_cita, @estado = c.id_estado_cita, @inicio = c.fecha_inicio FROM dbo.cita AS c WHERE c.folio = @folio_cita AND c.id_doctor = @id_doctor;
        IF @id_cita IS NULL THROW 51019, N'La cita no existe para este doctor.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        SET @hay_llegada = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita) THEN 1 ELSE 0 END;

        -- Lectura sin candados salvo que haya que marcar la consulta por la ventana vencida xd
        IF @estado = 2 AND dbo.fn_ventana_clinica_abierta(@inicio, @ref) = 0 AND (@estado_receta = 'in_progress' OR (@estado_receta IS NULL AND @hay_llegada = 1))
        BEGIN
            BEGIN TRANSACTION;
            EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
            SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
            EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
            COMMIT TRANSACTION;
            IF @cerro = 1 THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
            SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        END;
        IF @estado_receta IS NULL THROW 51143, N'No hay una consulta iniciada para esta cita.', 1;
        EXEC dbo.usp_resultado_consulta @id_cita = @id_cita, @ref = @ref, @ya_iniciada = NULL;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_obtener_consulta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_obtener_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Autoguardado con revision (D-30, RN-45) xd
-- ============================================================ xd

-- Guarda la consulta en curso en el servidor. @revision es el texto 0x... que devolvio la lectura o el guardado anterior; si otro guardado llego antes,
-- no escribe nada y lanza 51142. Reemplaza las lineas completas. No escribe historial ni cambia la cita (guardar no completa la cita) xd
-- Las lineas llegan como arreglos JSON: [{"text":"...","instructions":"..."}] y [{"text":"...","indication":"..."}], de 0 a 30 elementos xd
-- Resultado: revision (nueva) y savedAt xd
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
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @id_receta int, @estado_receta varchar(12), @cerro bit, @v binary(8);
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

        SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) AS revision, r.fecha_ultimo_guardado AS savedAt FROM dbo.receta AS r WHERE r.id_receta = @id_receta;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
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
    @servicios nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @revision = @revision, @peso_kg = @peso_kg,
        @estatura_m = @estatura_m, @hallazgos = @hallazgos, @diagnostico = @diagnostico, @tratamiento = @tratamiento, @duracion = @duracion,
        @observaciones = @observaciones, @desenlace = @desenlace, @medicamentos = @medicamentos, @servicios = @servicios, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Cierre atomico: la receta final (D-30, D-76, RN-45) xd
-- ============================================================ xd

-- Cierra la consulta: crea la receta final con folio RCT, congela los datos del doctor y del paciente, pasa la cita de 2 a 6, escribe la bitacora de estado
-- y el historial de consultas con la IP, todo o nada. Nada reabre una receta cerrada (51143 al repetir). Orden de las comprobaciones: ventana (51144),
-- consulta en curso (51143), estado de la cita (51141), revision (51142: una pestania vieja recarga primero), inicio programado (51151, MED-21) y
-- campos obligatorios (51145: diagnostico, tratamiento, duracion (D-112) y desenlace; los medicamentos no son obligatorios) xd
-- Resultado: prescriptionFolio, issuedAt, appointmentFolio y appointmentStatus xd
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
        IF LEN(@nombre_doctor) > 180 OR LEN(@nombre_paciente) > 180 THROW 51153, N'Un nombre por congelar pasa de 180 caracteres.', 1;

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

CREATE OR ALTER PROCEDURE dbo.usp_cerrar_consulta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20),
    @revision varchar(18),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @revision = @revision, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Atencion incompleta declarada (D-92, D-81) xd
-- ============================================================ xd

-- Declara incompleta una consulta iniciada, por el doctor asignado (@tipo 'doctor') o por recepcion (@tipo 'receptionist', PROVISIONAL MED-07).
-- La cita pasa a estado 8 y se abre el caso; no se crean reembolsos (D-79). Con receta en curso procede sin atencion o con atencion parcial (D-92);
-- sin consulta iniciada no procede (51146; la llegada sin consulta la resuelve el barrido al vencer la ventana, Q-8). Interno; no se concede xd
-- Resultado: caseId, appointmentFolio, appointmentStatus xd
CREATE OR ALTER PROCEDURE dbo.usp_declarar_consulta_incompleta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta int,
    @tipo varchar(12),
    @motivo nvarchar(4000),
    @atencion varchar(8),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @cerro bit, @estado_receta varchar(12), @id_caso int, @valida int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta IS NULL OR @tipo NOT IN ('doctor', 'receptionist') THROW 51009, N'Faltan el folio de la cita o la cuenta.', 1;
        SET @motivo = LTRIM(RTRIM(@motivo));
        IF dbo.fn_texto_en_blanco(@motivo) = 1 THROW 51009, N'El motivo de la declaración es obligatorio.', 1;
        IF LEN(@motivo) > 300 THROW 51009, N'El motivo no puede pasar de 300 caracteres.', 1;
        IF @atencion IS NULL OR @atencion NOT IN ('none', 'partial') THROW 51009, N'La atención brindada debe ser none o partial.', 1;

        IF @tipo = 'doctor'
        BEGIN
            SELECT @id_doctor = d.id_doctor
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
            WHERE cu.id_cuenta_usuario = @id_cuenta AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
            IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
        END
        ELSE
        BEGIN
            SELECT @valida = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            WHERE cu.id_cuenta_usuario = @id_cuenta AND cu.activo = 1 AND r.codigo = 'receptionist';
            IF @valida IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
        END;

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
        SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @estado_receta IS NOT NULL AND @estado_receta <> 'in_progress' THROW 51143, N'La consulta ya no está en curso.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;
        IF @estado_receta IS NULL THROW 51146, N'No hay una consulta iniciada que declarar incompleta.', 1;
        IF @tipo = 'receptionist' AND dbo.fn_recepcion_puede_declarar(@inicio, (SELECT r.fecha_inicio FROM dbo.receta AS r WHERE r.id_cita = @id_cita), @ref) = 0
            THROW 51146, N'Recepción declara solo consultas iniciadas el día de la cita y dentro de la ventana clínica.', 1;

        EXEC dbo.usp_marcar_consulta_incompleta @id_cita = @id_cita, @tipo_declara = @tipo, @id_cuenta = @id_cuenta, @motivo = @motivo, @atencion = @atencion,
            @ip_cliente = @ip_cliente, @ref = @ref, @id_caso = @id_caso OUTPUT;

        SELECT @id_caso AS caseId, c.folio AS appointmentFolio, ec.nombre AS appointmentStatus
        FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_declarar_consulta_incompleta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20),
    @motivo nvarchar(4000),
    @atencion varchar(8),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = @folio_cita, @id_cuenta = @cuenta, @tipo = 'doctor', @motivo = @motivo,
        @atencion = @atencion, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_declarar_consulta_incompleta_recepcion
    @folio_cita varchar(20),
    @identificador_recepcion varchar(20),
    @motivo nvarchar(4000),
    @atencion varchar(8),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    IF @identificador_recepcion IS NULL THROW 51009, N'Falta el identificador de la recepcionista.', 1;
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = @folio_cita, @id_cuenta = @cuenta, @tipo = 'receptionist', @motivo = @motivo,
        @atencion = @atencion, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Barrido de la ventana clinica (D-57; P-05 y Q-8 provisionales) xd
-- ============================================================ xd

-- Interno; no se concede. Marca incompleta, por el sistema, toda cita en estado 2 cuya ventana de 24 h ya cerro y que tiene una receta en curso (atencion
-- parcial) o una llegada sin consulta iniciada (Q-8, sin atencion). Lo conecta el integrador a usp_ejecutar_barridos: EXEC dbo.usp_barrer_ventana_clinica
-- @fecha_referencia = @ref, @marcadas = @incompletas OUTPUT. Una segunda corrida marca cero. Toma agenda_citas y luego cada cita, como los demas escritores xd
CREATE OR ALTER PROCEDURE dbo.usp_barrer_ventana_clinica
    @fecha_referencia datetime2(3) = NULL,
    @marcadas int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int, @ref datetime2(3), @id int, @recurso nvarchar(255), @cerro bit;
    DECLARE @pend TABLE (id_cita int NOT NULL PRIMARY KEY);
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SET @marcadas = 0;
        INSERT INTO @pend (id_cita)
        SELECT c.id_cita FROM dbo.cita AS c
        WHERE c.id_estado_cita = 2 AND dbo.fn_ventana_clinica_abierta(c.fecha_inicio, @ref) = 0
          AND (EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita AND r.estado = 'in_progress')
               OR (NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita) AND EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)));
        SELECT @id = MIN(id_cita) FROM @pend;
        WHILE @id IS NOT NULL
        BEGIN
            SET @recurso = N'cita_' + CAST(@id AS nvarchar(12));
            EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
            EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id, @ref = @ref, @cerro = @cerro OUTPUT;
            IF @cerro = 1 SET @marcadas += 1;
            SELECT @id = MIN(id_cita) FROM @pend WHERE id_cita > @id;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ============================================================ xd
-- Lecturas de la receta final xd
-- ============================================================ xd

-- Resultado de una receta emitida: tres conjuntos (receta, medicamentos, servicios indicados como texto, D-77). Interno xd
CREATE OR ALTER PROCEDURE dbo.usp_resultado_receta
    @id_receta int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT r.folio AS prescriptionFolio, r.fecha_emision AS issuedAt, c.folio AS appointmentFolio, esp.nombre AS specialty,
           r.nombre_doctor_congelado AS doctor, r.cedula_doctor_congelada AS doctorLicense,
           r.nombre_paciente_congelado AS patient, r.edad_paciente_anios AS patientAgeYears,
           r.peso_kg AS weightKg, CAST(r.estatura_cm / 100.0 AS decimal(4,2)) AS heightM,
           r.hallazgos AS findings, r.diagnostico AS diagnosis, r.tratamiento AS treatment, r.duracion_tratamiento AS treatmentDuration, r.observaciones AS observations
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    WHERE r.id_receta = @id_receta;
    SELECT pr.numero_linea AS lineNumber, pr.texto_medicamento AS [text], pr.instrucciones AS instructions
    FROM dbo.partida_receta AS pr WHERE pr.id_receta = @id_receta ORDER BY pr.numero_linea;
    SELECT ps.numero_linea AS lineNumber, ps.texto_servicio AS [text], ps.indicacion AS indication
    FROM dbo.partida_servicio_receta AS ps WHERE ps.id_receta = @id_receta ORDER BY ps.numero_linea;
END;
GO

-- Lista de las recetas finales del paciente, o de su menor con tutor activo (RN-67). Sin acceso al paciente: 51082 como las demas lecturas xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_recetas_paciente
    @id_cuenta_actor int,
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    SELECT c.folio AS appointmentFolio, r.folio AS prescriptionFolio, r.fecha_emision AS issuedAt, r.nombre_doctor_congelado AS doctor, esp.nombre AS specialty
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    WHERE c.id_paciente = @id_paciente AND r.estado = 'issued'
    ORDER BY r.fecha_emision DESC, r.id_receta DESC;
END;
GO

-- Una receta final del paciente (o de su menor con tutor activo). Una receta ajena, inexistente, en curso o incompleta da el mismo 51147, sin revelar si
-- existe (RN-67). Acepta el folio de la receta (RCT-...) o el de la cita (CIT-...). No registra la lectura (P-12) xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_receta_paciente
    @id_cuenta_actor int,
    @id_paciente int,
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_receta int;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @folio IS NULL THROW 51009, N'Faltan la cuenta, el paciente o el folio.', 1;
    SELECT @id_receta = r.id_receta
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    WHERE (r.folio = @folio OR c.folio = @folio) AND r.estado = 'issued' AND c.id_paciente = @id_paciente
      AND EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente));
    IF @id_receta IS NULL THROW 51147, N'La receta no existe.', 1;
    EXEC dbo.usp_resultado_receta @id_receta = @id_receta;
END;
GO

-- Una receta final propia del doctor (por el folio de la receta o el de la cita), para verla o descargarla como PDF; la ajena o la que no esta emitida
-- da 51147 xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_receta_doctor
    @identificador_doctor varchar(20),
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int, @id_receta int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    IF @folio IS NULL THROW 51009, N'Falta el folio.', 1;
    SELECT @id_receta = r.id_receta FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    WHERE (r.folio = @folio OR c.folio = @folio) AND r.estado = 'issued' AND r.id_doctor = @doctor;
    IF @id_receta IS NULL THROW 51147, N'La receta no existe para este doctor.', 1;
    EXEC dbo.usp_resultado_receta @id_receta = @id_receta;
END;
GO

-- Rubrica 3P: todas las recetas EMITIDAS de un medico (issuedAt en hora local, porque se lee en SSMS), por su cedula profesional o por su nombre completo (con o sin titulo). Solo un objeto SQL: sin GRANT
-- ni ruta (la lee quien tiene acceso a SQL Server). Una fila por medicamento (un registro por medicamento); una receta sin medicamentos sale con una fila de
-- medicamento nulo. Los datos son los congelados al emitir (doctor, cedula, paciente) mas diagnostico, tratamiento y observaciones. Nunca devuelve una
-- consulta en curso ni una incompleta. PROVISIONAL: si el administrador ve recetas emitidas por esta via queda por decidir (D-42) xd
CREATE OR ALTER PROCEDURE dbo.usp_recetas_emitidas_medico
    @cedula varchar(20) = NULL,
    @nombre_completo nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @nombre_completo = NULLIF(LTRIM(RTRIM(@nombre_completo)), N'');
    SET @cedula = NULLIF(LTRIM(RTRIM(@cedula)), '');
    IF @nombre_completo IS NULL AND @cedula IS NULL THROW 51009, N'Indique la cédula del médico o su nombre completo.', 1;
    SELECT r.folio AS prescriptionFolio, dbo.fn_hora_local(r.fecha_emision) AS issuedAt, c.folio AS appointmentFolio, r.nombre_paciente_congelado AS patient, r.edad_paciente_anios AS patientAgeYears,
           r.nombre_doctor_congelado AS doctor, r.cedula_doctor_congelada AS doctorLicense, r.diagnostico AS diagnosis,
           pr.numero_linea AS lineNumber, pr.texto_medicamento AS medication, pr.instrucciones AS instructions,
           r.tratamiento AS treatment, r.duracion_tratamiento AS treatmentDuration, r.observaciones AS observations
    FROM dbo.receta AS r
    JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    JOIN dbo.empleado AS e ON e.id_empleado = r.id_doctor
    LEFT JOIN dbo.partida_receta AS pr ON pr.id_receta = r.id_receta
    WHERE r.estado = 'issued'
      AND ((@cedula IS NOT NULL AND r.cedula_doctor_congelada = @cedula)
           OR (@nombre_completo IS NOT NULL AND (r.nombre_doctor_congelado = @nombre_completo
                OR e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') = @nombre_completo)))
    ORDER BY r.fecha_emision DESC, r.id_receta DESC, pr.numero_linea;
END;
GO

-- ============================================================ xd
-- Vista de recepcion (sin contenido clinico) xd
-- ============================================================ xd

-- Consultas en curso para que recepcion pueda declararlas incompletas: folio, paciente, doctor y horas; nunca diagnostico, hallazgos ni lineas xd
CREATE OR ALTER VIEW dbo.vw_consultas_en_curso_recepcion
AS
SELECT c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS room,
       c.fecha_inicio AS startAt,
       r.fecha_inicio AS startedAt,
       dbo.fn_fin_ventana_clinica(c.fecha_inicio) AS windowEndsAt,
       CAST(CASE WHEN c.id_estado_cita = 2 AND dbo.fn_recepcion_puede_declarar(c.fecha_inicio, r.fecha_inicio, SYSUTCDATETIME()) = 1 THEN 1 ELSE 0 END AS bit) AS canDeclare
FROM dbo.receta AS r
JOIN dbo.cita AS c ON c.id_cita = r.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
WHERE r.estado = 'in_progress';
GO

-- ============================================================ xd
-- Permisos xd
-- ============================================================ xd

-- Solo los procedimientos publicos y la vista; ningun permiso sobre tablas. Los procedimientos internos (_con_referencia, marcador, ventana, barrido,
-- resultados y candados) y usp_recetas_emitidas_medico (SQL Server) no se conceden xd
GRANT EXECUTE ON OBJECT::dbo.usp_iniciar_consulta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_consulta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_guardar_consulta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cerrar_consulta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_declarar_consulta_incompleta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_declarar_consulta_incompleta_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_recetas_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_receta_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_receta_doctor TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_consultas_en_curso_recepcion TO rol_portal_paciente;
-- La aplicacion no lee ni escribe las tablas de la receta; solo los procedimientos (D-30, D-42, RN-67) xd
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.receta TO rol_portal_paciente;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.partida_receta TO rol_portal_paciente;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.partida_servicio_receta TO rol_portal_paciente;
GO
