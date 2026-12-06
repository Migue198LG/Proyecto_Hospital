/*
  028_perfil_alta_paciente.sql xd
  Perfil de salud del paciente (SPEC-010; D-46, D-61, D-66): lo que el paciente, o el tutor de un menor con vinculo activo, ve y declara de si mismo: estatura y peso
  (cada valor nuevo conserva los anteriores), alergias autodeclaradas (se agregan y se retiran con motivo, nunca se borran), y el telefono y el genero (D-64).
  Se lee ademas, de solo lectura: las alergias del medico, los padecimientos previos que solo registra un medico (D-66), las medidas de las recetas emitidas y el
  tipo de sangre del expediente. Recepcion y caja no tienen ninguno de estos procedimientos: solo se concede a rol_portal_paciente y cada uno revisa la cuenta
  contra el paciente (51082) xd
  Se puede volver a correr: todo es CREATE OR ALTER y no hay cambios de esquema xd
  Errores (bloque 51210 a 51219): 51210 la alergia no existe para este paciente, 51211 la alergia no se puede retirar (la registro un medico o ya esta retirada),
  51212 la cuenta puede ver al paciente pero no declarar sus datos (un tutor sobre alguien de 18 anos o mas, o un tutor sin vinculo: el vinculo termina o el menor cumple
  18; CA-13), 51213 el tipo de sangre ya esta registrado. Se reusan 51009 (datos no validos), 51010 (candado) y 51082 (la cuenta no puede ver al paciente) xd
  Lecturas PROVISIONALES (sin ID; el dueno autorizo construir sobre ellas en el plan del 2026-12-06): (a) el tipo de sangre no tiene origen ni historial en el esquema,
  asi que el paciente solo lo ve y lo registra UNA vez cuando esta vacio; despues este carril no lo cambia (ningun procedimiento lo escribe todavia: un valor mal capturado no tiene correccion hasta que el dueno decida quien lo corrige) y nunca se sobrescribe; (b) una alergia autodeclarada activa con la
  misma descripcion (sin distinguir mayusculas) no se agrega dos veces (51009); (c) estatura de 20 a 260 cm y peso de 0.5 a 500 kg; (d) el paciente adulto puede retirar
  una alergia autodeclarada aunque la haya reportado su tutor cuando era menor, y el tutor la retira mientras el menor tenga menos de 18 anos xd
  La alta propia del paciente (usp_registrar_paciente_con_cuenta, 016) no cambia aqui: la ruta publica unifica los errores de conflicto sin tocar el procedimiento,
  y el detalle queda solo en el registro del servidor. PERMISOS REPUESTOS: 025 retiro de rol_portal_paciente el EXECUTE de usp_registrar_paciente_con_cuenta,
  usp_registrar_paciente_recepcion y usp_registrar_tecnico porque ninguna ruta los usaba; este carril construye esas rutas (registration.ts), asi que 028 vuelve a
  concederlos (no se concede vw_pacientes_recepcion: ninguna ruta de este carril la lee). Una migracion posterior que los vuelva a retirar rompe las rutas xd
  Interno que no llega a la aplicacion: los *_con_referencia y fn_puede_declarar_salud (no se conceden; la funcion devuelve una tabla y el rol no la lee) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Una fila si la cuenta puede declarar datos de salud del paciente en la fecha local @hoy: la cuenta del propio paciente, o la del tutor con vinculo activo mientras
-- el paciente tenga menos de 18 anos (CA-13: el dia 18 el tutor solo ve). La cuenta debe ser un paciente activo xd
CREATE OR ALTER FUNCTION dbo.fn_puede_declarar_salud (@id_cuenta int, @id_paciente int, @hoy date)
RETURNS TABLE
AS
RETURN
(
    SELECT CAST(1 AS bit) AS permitido
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    JOIN dbo.paciente AS p ON p.id_paciente = @id_paciente
    WHERE cu.id_cuenta_usuario = @id_cuenta AND cu.activo = 1 AND r.codigo = 'patient'
      AND (p.id_cuenta_usuario = cu.id_cuenta_usuario
           OR (dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18
               AND EXISTS (SELECT 1
                           FROM dbo.paciente_tutor AS pt
                           JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                           WHERE pt.id_paciente = p.id_paciente AND pt.activo = 1 AND t.id_cuenta_usuario = cu.id_cuenta_usuario)))
);
GO

-- ============================================================ xd
-- Lectura del perfil (D-61, D-66) xd
-- ============================================================ xd

-- @conjunto (solo para las pruebas) devuelve uno solo de los cuatro; NULL devuelve los cuatro. Cuatro conjuntos: 1 el perfil (isOwn, canReport, phone, gender, bloodType, allergiesStatus), 2 las alergias con su origen y quien las reporto, 3 las medidas
-- (autodeclaradas y de recetas emitidas, la mas reciente primero), 4 los padecimientos previos (solo lectura, los registra un medico). La cuenta debe poder ver al
-- paciente (51082); el tutor sigue viendo despues de los 18 (D-67) pero entonces canReport es 0 xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_salud_paciente_con_referencia
    @id_cuenta_actor int,
    @id_paciente int,
    @fecha_referencia datetime2(3) = NULL,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @hoy date = CAST(dbo.fn_hora_local(ISNULL(@fecha_referencia, SYSUTCDATETIME())) AS date);
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @conjunto NOT BETWEEN 1 AND 4 THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    DECLARE @puede bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_puede_declarar_salud(@id_cuenta_actor, @id_paciente, @hoy)) THEN 1 ELSE 0 END;
    IF @conjunto IS NULL OR @conjunto = 1
    SELECT p.id_paciente AS patientId,
           CAST(CASE WHEN p.id_cuenta_usuario = @id_cuenta_actor THEN 1 ELSE 0 END AS bit) AS isOwn,
           @puede AS canReport,
           p.telefono AS phone, p.genero AS gender, em.tipo_sangre AS bloodType, ISNULL(em.estado_alergias, 'unknown') AS allergiesStatus
    FROM dbo.paciente AS p
    LEFT JOIN dbo.expediente_medico AS em ON em.id_paciente = p.id_paciente
    WHERE p.id_paciente = @id_paciente;
    IF @conjunto IS NULL OR @conjunto = 2
    SELECT a.id_alergia_paciente AS allergyId, a.descripcion AS [description], a.origen AS [source],
           CASE WHEN a.origen = 'clinician' THEN 'doctor' WHEN a.id_cuenta_reporta = p.id_cuenta_usuario THEN 'patient' ELSE 'guardian' END AS reportedBy,
           a.fecha_registro AS recordedAt, a.activo AS active, a.fecha_inactivacion AS deactivatedAt, a.motivo_inactivacion AS deactivationReason,
           CAST(CASE WHEN a.origen = 'self_reported' AND a.activo = 1 AND @puede = 1 THEN 1 ELSE 0 END AS bit) AS withdrawable
    FROM dbo.alergia_paciente AS a
    JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = a.id_expediente_medico
    JOIN dbo.paciente AS p ON p.id_paciente = em.id_paciente
    WHERE em.id_paciente = @id_paciente
    ORDER BY a.fecha_registro DESC, a.id_alergia_paciente DESC;
    IF @conjunto IS NULL OR @conjunto = 3
    SELECT m.heightCm, m.weightKg, m.[source], m.reportedBy, m.recordedAt
    FROM (
        SELECT r.estatura_cm AS heightCm, r.peso_kg AS weightKg, 'self_reported' AS [source],
               CASE WHEN r.id_cuenta_reporta = p.id_cuenta_usuario THEN 'patient' ELSE 'guardian' END AS reportedBy, r.fecha_reporte AS recordedAt
        FROM dbo.registro_salud_autorreportado AS r
        JOIN dbo.paciente AS p ON p.id_paciente = r.id_paciente
        WHERE r.id_paciente = @id_paciente
        UNION ALL
        SELECT rc.estatura_cm, rc.peso_kg, 'clinician', 'doctor', rc.fecha_emision
        FROM dbo.receta AS rc
        JOIN dbo.cita AS c ON c.id_cita = rc.id_cita
        WHERE c.id_paciente = @id_paciente AND rc.estado = 'issued' AND (rc.peso_kg IS NOT NULL OR rc.estatura_cm IS NOT NULL)
    ) AS m
    ORDER BY m.recordedAt DESC;
    IF @conjunto IS NULL OR @conjunto = 4
    SELECT pp.descripcion AS [description], emp.nombre + N' ' + emp.apellido_paterno + ISNULL(N' ' + emp.apellido_materno, N'') AS recordedBy,
           pp.fecha_registro AS recordedAt, pp.activo AS active
    FROM dbo.padecimiento_paciente AS pp
    JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = pp.id_expediente_medico
    JOIN dbo.empleado AS emp ON emp.id_empleado = pp.id_doctor_registra
    WHERE em.id_paciente = @id_paciente
    ORDER BY pp.fecha_registro DESC, pp.id_padecimiento_paciente DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_obtener_salud_paciente
    @id_cuenta_actor int,
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_obtener_salud_paciente_con_referencia @id_cuenta_actor = @id_cuenta_actor, @id_paciente = @id_paciente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Telefono y genero (D-64): solo el propio paciente xd
-- ============================================================ xd

-- El paciente edita su telefono y su genero (D-63, D-64); nombre, fecha de nacimiento y CURP no se tocan aqui. Un tutor no edita los de un menor: la correccion es en
-- recepcion (SPEC-011). @cambiar_telefono y @cambiar_genero en 1 aplican el valor, aunque sea NULL (borrarlo); en 0 lo dejan como esta xd
CREATE OR ALTER PROCEDURE dbo.usp_actualizar_contacto_paciente
    @id_cuenta_actor int,
    @id_paciente int,
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @cambiar_telefono bit = 0,
    @cambiar_genero bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
    SET @genero = NULLIF(LTRIM(RTRIM(@genero)), '');
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR (ISNULL(@cambiar_telefono, 0) = 0 AND ISNULL(@cambiar_genero, 0) = 0)
       OR (@cambiar_telefono = 1 AND @telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
       OR (@cambiar_genero = 1 AND @genero IS NOT NULL AND @genero NOT IN ('female', 'male', 'other', 'undisclosed'))
        THROW 51009, N'Los datos del perfil no son válidos.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente AND p.id_cuenta_usuario = @id_cuenta_actor)
        THROW 51212, N'Solo se pueden declarar datos propios o de un menor de 18 años con vínculo activo.', 1;
    UPDATE dbo.paciente
    SET telefono = CASE WHEN @cambiar_telefono = 1 THEN @telefono ELSE telefono END,
        genero = CASE WHEN @cambiar_genero = 1 THEN @genero ELSE genero END
    WHERE id_paciente = @id_paciente;
    SELECT p.telefono AS phone, p.genero AS gender FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
END;
GO

-- ============================================================ xd
-- Estatura y peso (D-46, D-61, D-66) xd
-- ============================================================ xd

-- Agrega un valor nuevo de estatura (cm) y/o peso (kg) con la cuenta que lo reporta; los anteriores se conservan (la tabla es de solo insercion). El tutor reporta los de
-- un menor mientras tenga menos de 18 anos en la fecha local (51212 el dia 18); la etiqueta "tutor" o "paciente" sale de comparar la cuenta que reporta con la del
-- paciente (CA-14) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_medida_autorreportada_con_referencia
    @id_cuenta_actor int,
    @id_paciente int,
    @estatura_cm decimal(5,1) = NULL,
    @peso_kg decimal(5,2) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @hoy date;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR (@estatura_cm IS NULL AND @peso_kg IS NULL)
       OR (@estatura_cm IS NOT NULL AND (@estatura_cm < 20 OR @estatura_cm > 260)) OR (@peso_kg IS NOT NULL AND (@peso_kg < 0.5 OR @peso_kg > 500))
        THROW 51009, N'La estatura o el peso no son válidos.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_puede_declarar_salud(@id_cuenta_actor, @id_paciente, @hoy))
        THROW 51212, N'Solo se pueden declarar datos propios o de un menor de 18 años con vínculo activo.', 1;
    INSERT INTO dbo.registro_salud_autorreportado (id_paciente, estatura_cm, peso_kg, contexto_registro, id_cuenta_reporta, fecha_reporte)
    VALUES (@id_paciente, @estatura_cm, @peso_kg, 'profile_update', @id_cuenta_actor, @ref);
    SELECT @ref AS reportedAt;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_medida_autorreportada
    @id_cuenta_actor int,
    @id_paciente int,
    @estatura_cm decimal(5,1) = NULL,
    @peso_kg decimal(5,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_medida_autorreportada_con_referencia @id_cuenta_actor = @id_cuenta_actor, @id_paciente = @id_paciente,
        @estatura_cm = @estatura_cm, @peso_kg = @peso_kg, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Alergias autodeclaradas (D-61, D-66) xd
-- ============================================================ xd

-- Agrega una alergia autodeclarada. El expediente se crea si falta y se toma con UPDLOCK, HOLDLOCK (como 018), de modo que dos altas simultaneas obtienen numeros de
-- linea distintos. Una alergia activa con la misma descripcion es 51009. El estado de alergias del expediente pasa a "recorded" xd
CREATE OR ALTER PROCEDURE dbo.usp_agregar_alergia_autorreportada_con_referencia
    @id_cuenta_actor int,
    @id_paciente int,
    @descripcion nvarchar(4000),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @hoy date, @id_expediente int, @linea smallint, @id_alergia int, @numero int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    SET @descripcion = dbo.fn_texto_limpio(@descripcion);
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @descripcion IS NULL OR @descripcion = N'' OR LEN(@descripcion) > 200
        THROW 51009, N'La alergia no es válida.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_puede_declarar_salud(@id_cuenta_actor, @id_paciente, @hoy))
        THROW 51212, N'Solo se pueden declarar datos propios o de un menor de 18 años con vínculo activo.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @id_expediente = em.id_expediente_medico FROM dbo.expediente_medico AS em WITH (UPDLOCK, HOLDLOCK) WHERE em.id_paciente = @id_paciente;
        IF @id_expediente IS NULL
        BEGIN
            INSERT INTO dbo.expediente_medico (id_paciente, fecha_creacion) VALUES (@id_paciente, @ref);
            SET @id_expediente = SCOPE_IDENTITY();
        END;
        IF EXISTS (SELECT 1 FROM dbo.alergia_paciente AS a WHERE a.id_expediente_medico = @id_expediente AND a.activo = 1 AND a.descripcion = @descripcion COLLATE Latin1_General_CI_AI)
            THROW 51009, N'Esa alergia ya está registrada.', 1;
        SELECT @linea = CAST(ISNULL(MAX(a.numero_linea), 0) + 1 AS smallint) FROM dbo.alergia_paciente AS a WHERE a.id_expediente_medico = @id_expediente;
        INSERT INTO dbo.alergia_paciente (id_expediente_medico, numero_linea, descripcion, origen, id_cuenta_reporta, fecha_registro, activo)
        VALUES (@id_expediente, @linea, @descripcion, 'self_reported', @id_cuenta_actor, @ref, 1);
        SET @id_alergia = SCOPE_IDENTITY();
        UPDATE dbo.expediente_medico SET estado_alergias = 'recorded' WHERE id_expediente_medico = @id_expediente;
        COMMIT TRANSACTION;
        SELECT @id_alergia AS allergyId;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera por el mismo expediente xd
        IF @numero IN (2601, 2627) THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_agregar_alergia_autorreportada
    @id_cuenta_actor int,
    @id_paciente int,
    @descripcion nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_agregar_alergia_autorreportada_con_referencia @id_cuenta_actor = @id_cuenta_actor, @id_paciente = @id_paciente, @descripcion = @descripcion, @fecha_referencia = NULL;
END;
GO

-- Retira ("Ya no la tengo") una alergia autodeclarada: queda inactiva con la fecha y el motivo obligatorio, y se conserva en el historial. Solo una alergia
-- autodeclarada activa del expediente de ese paciente: la de otro paciente o la que no existe es 51210 (sin decir cual), la que registro un medico o ya esta retirada es 51211 xd
CREATE OR ALTER PROCEDURE dbo.usp_retirar_alergia_autorreportada_con_referencia
    @id_cuenta_actor int,
    @id_paciente int,
    @id_alergia int,
    @motivo nvarchar(4000),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @hoy date, @origen varchar(14), @activa bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    SET @motivo = dbo.fn_texto_limpio(@motivo);
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @id_alergia IS NULL OR @motivo IS NULL OR @motivo = N'' OR LEN(@motivo) > 300
        THROW 51009, N'El motivo es obligatorio y tiene hasta 300 caracteres.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_puede_declarar_salud(@id_cuenta_actor, @id_paciente, @hoy))
        THROW 51212, N'Solo se pueden declarar datos propios o de un menor de 18 años con vínculo activo.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @origen = a.origen, @activa = a.activo
        FROM dbo.alergia_paciente AS a WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = a.id_expediente_medico
        WHERE a.id_alergia_paciente = @id_alergia AND em.id_paciente = @id_paciente;
        IF @origen IS NULL THROW 51210, N'La alergia no existe para este paciente.', 1;
        IF @origen <> 'self_reported' OR @activa = 0 THROW 51211, N'Esa alergia no se puede retirar: la registró el médico o ya está retirada.', 1;
        UPDATE dbo.alergia_paciente SET activo = 0, fecha_inactivacion = @ref, motivo_inactivacion = @motivo WHERE id_alergia_paciente = @id_alergia;
        COMMIT TRANSACTION;
        SELECT @id_alergia AS allergyId, @ref AS deactivatedAt;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_retirar_alergia_autorreportada
    @id_cuenta_actor int,
    @id_paciente int,
    @id_alergia int,
    @motivo nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_retirar_alergia_autorreportada_con_referencia @id_cuenta_actor = @id_cuenta_actor, @id_paciente = @id_paciente, @id_alergia = @id_alergia,
        @motivo = @motivo, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Tipo de sangre (PROVISIONAL, sin ID) xd
-- ============================================================ xd

-- El tipo de sangre no tiene origen ni historial, asi que solo se registra cuando el expediente no lo tiene (51213 si ya hay uno) y nunca se sobrescribe; no hay
-- todavia un procedimiento que lo corrija (pregunta para el dueno). Crea el expediente si falta, con el mismo candado que las alergias xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_tipo_sangre_autorreportado_con_referencia
    @id_cuenta_actor int,
    @id_paciente int,
    @tipo_sangre varchar(3),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @hoy date, @id_expediente int, @actual varchar(3), @numero int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
    SET @tipo_sangre = UPPER(LTRIM(RTRIM(@tipo_sangre)));
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @tipo_sangre IS NULL OR @tipo_sangre NOT IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')
        THROW 51009, N'El tipo de sangre no es válido.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_puede_declarar_salud(@id_cuenta_actor, @id_paciente, @hoy))
        THROW 51212, N'Solo se pueden declarar datos propios o de un menor de 18 años con vínculo activo.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @id_expediente = em.id_expediente_medico, @actual = em.tipo_sangre FROM dbo.expediente_medico AS em WITH (UPDLOCK, HOLDLOCK) WHERE em.id_paciente = @id_paciente;
        IF @id_expediente IS NULL
        BEGIN
            INSERT INTO dbo.expediente_medico (id_paciente, tipo_sangre, fecha_creacion) VALUES (@id_paciente, @tipo_sangre, @ref);
        END
        ELSE
        BEGIN
            IF @actual IS NOT NULL THROW 51213, N'El tipo de sangre ya está registrado.', 1;
            UPDATE dbo.expediente_medico SET tipo_sangre = @tipo_sangre WHERE id_expediente_medico = @id_expediente;
        END;
        COMMIT TRANSACTION;
        SELECT @tipo_sangre AS bloodType;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_tipo_sangre_autorreportado
    @id_cuenta_actor int,
    @id_paciente int,
    @tipo_sangre varchar(3)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_tipo_sangre_autorreportado_con_referencia @id_cuenta_actor = @id_cuenta_actor, @id_paciente = @id_paciente, @tipo_sangre = @tipo_sangre, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Permisos (D-51): solo EXECUTE sobre los envoltorios xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_salud_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_actualizar_contacto_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_medida_autorreportada TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_agregar_alergia_autorreportada TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_retirar_alergia_autorreportada TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_tipo_sangre_autorreportado TO rol_portal_paciente;
-- Se reponen los tres de 016 que 025 retiro; la ruta publica y las de recepcion los llaman (routes/registration.ts) xd
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_paciente_con_cuenta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_paciente_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_tecnico TO rol_portal_paciente;
GO
PRINT N'028_perfil_alta_paciente: aplicada';
GO
