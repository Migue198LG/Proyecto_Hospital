/*
  032_correcciones_escaneo.sql xd
  Correcciones del escaneo de Claude Security sobre main (bc7189f, 2026-12-07). Se puede volver a correr: ALTER condicionados, CREATE OR ALTER e
  indices creados solo si faltan. No abre errores nuevos xd
  1) Hallazgo F14: el nombre del paciente que se congela en la receta es nombre + apellido paterno + apellido materno con dos espacios, hasta
     60 + 1 + 60 + 1 + 60 = 182 caracteres, y el del doctor lleva ademas el titulo (fn_nombre_doctor, hasta 189 con "Dr(a)."). Las columnas eran nvarchar(180) y
     usp_cerrar_consulta_con_referencia (018) rechazaba con 51153 todo nombre de mas de 180, asi que la consulta de un paciente con nombres largos
     nunca podia cerrarse: caducaba a estado 8 y daba una cita gratuita. Ahora las dos columnas son nvarchar(200) y el limite del cierre es 200;
     el cierre sigue sin recortar nombres en silencio. Ampliar una columna variable con restricciones CHECK que la mencionan esta permitido xd
  2) Hallazgos F7 y F20: fn_bloqueo_acceso y fn_intentos_fallidos_recientes (013) filtran bitacora_evento_cuenta por tipo de evento y acceso
     intentado, y buscan el ultimo login_succeeded de la cuenta; la tabla solo tenia su llave primaria, asi que cada inicio de sesion la recorria
     entera y crecia con cada intento fallido anonimo. Dos indices no unicos lo resuelven sin cambiar la regla (D-103: la racha no tiene limite de
     tiempo, por eso no se agrega ningun filtro por fecha) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- F14: nombres congelados de hasta 200 caracteres en la receta xd
IF COL_LENGTH(N'dbo.receta', N'nombre_doctor_congelado') = 360
    ALTER TABLE dbo.receta ALTER COLUMN nombre_doctor_congelado nvarchar(200) NULL;
GO
IF COL_LENGTH(N'dbo.receta', N'nombre_paciente_congelado') = 360
    ALTER TABLE dbo.receta ALTER COLUMN nombre_paciente_congelado nvarchar(200) NULL;
GO

-- F14: misma definicion que 018 salvo el limite de 51153, que pasa de 180 a 200 caracteres xd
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
        IF LEN(@nombre_doctor) > 200 OR LEN(@nombre_paciente) > 200 THROW 51153, N'Un nombre por congelar pasa de 200 caracteres.', 1;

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
GO

-- F7/F20: indices de la bitacora de eventos de cuenta para el bloqueo de acceso (013) xd
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_bitacora_evento_cuenta_tipo_acceso' AND object_id = OBJECT_ID(N'dbo.bitacora_evento_cuenta'))
    CREATE NONCLUSTERED INDEX ix_bitacora_evento_cuenta_tipo_acceso
        ON dbo.bitacora_evento_cuenta (tipo_evento, acceso_intentado, id_bitacora_evento_cuenta)
        INCLUDE (fecha_registro, ip_cliente);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_bitacora_evento_cuenta_tipo_cuenta' AND object_id = OBJECT_ID(N'dbo.bitacora_evento_cuenta'))
    CREATE NONCLUSTERED INDEX ix_bitacora_evento_cuenta_tipo_cuenta
        ON dbo.bitacora_evento_cuenta (tipo_evento, id_cuenta_usuario, id_bitacora_evento_cuenta);
GO
PRINT N'032_correcciones_escaneo: aplicada';
GO
