/*
  038_rubrica_3p.sql xd
  Bloque de rubrica 3P: lecturas del medico y del ticket para la aplicacion, la busqueda sin acentos y el candado de /refunds xd
  Se puede volver a correr: todo es CREATE OR ALTER y los GRANT son idempotentes xd
  Concede (ninguna tabla ni vista): usp_listar_bitacora_citas_paciente (020, sin redefinir; RN-17, D-51: nada sobre vw_doctor_bitacora_citas ni bitacora_estado_cita),
  usp_listar_recetas_doctor y usp_emitir_ticket_paciente (nuevos) xd
  Nuevos: usp_listar_recetas_doctor (D-122, D-142, UI-D04: historial completo de recetas emitidas del medico) y usp_emitir_ticket_paciente (D-147, D-51: ticket
  para recepcion y administracion; la suma la hace la base) xd
  Redefine: usp_recetas_emitidas_medico (018; la busqueda por nombre ya no distingue acentos), usp_citas_por_nombre_medico (017; acepta el titulo, usa la etiqueta
  del catalogo y excluye las pendientes con la ventana clinica vencida) y usp_listar_reembolsos_paciente (013; parametro nuevo @retraso_minutos al final, estado
  efectivo sin escribir ni tomar candados) xd
  Errores: se reusan 51009, 51016, 51022, 51082, 51180, 51181 y 51242. Su bloque provisional 51300-51309 no se uso y paso al bloque 4; la reserva de este archivo es 51320-51339 (glosario.md) xd
  Retirados y no reutilizables: 51120, 51127, 51128, 51171, 51132, 51194, 51195 y 51230-51240 xd
  No cambia ninguna tabla ni columna: docs/07-data-model.md y los generados de exports/ siguen igual xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- 1. (a) Bitacora del medico: la aplicacion ejecuta el procedimiento de 020, que no se redefine xd
-- ============================================================ xd

-- Sin GRANT sobre vw_doctor_bitacora_citas ni sobre bitacora_estado_cita: el encadenamiento de propiedad deja pasar al procedimiento y nada mas xd
GRANT EXECUTE ON OBJECT::dbo.usp_listar_bitacora_citas_paciente TO rol_portal_paciente;
GO

-- ============================================================ xd
-- 2. (b) Recetas emitidas por medico: busqueda por nombre sin distinguir acentos (018, solo SSMS, sin GRANT) xd
-- ============================================================ xd

-- Rubrica 3P: todas las recetas EMITIDAS de un medico (issuedAt en hora local, porque se lee en SSMS), por su cedula profesional o por su nombre completo (con o sin titulo).
-- Solo un objeto SQL: sin GRANT ni ruta (la lee quien tiene acceso a SQL Server). Una fila por medicamento; una receta sin medicamentos sale con una fila de medicamento nulo.
-- Los datos son los congelados al emitir. Nunca devuelve una consulta en curso ni una incompleta. 038: el nombre se compara sin distinguir mayusculas ni acentos xd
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
           OR (@nombre_completo IS NOT NULL AND (r.nombre_doctor_congelado = @nombre_completo COLLATE Latin1_General_CI_AI
                OR e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') = @nombre_completo COLLATE Latin1_General_CI_AI)))
    ORDER BY r.fecha_emision DESC, r.id_receta DESC, pr.numero_linea;
END;
GO

-- ============================================================ xd
-- 3. (b) Recetas del medico para la aplicacion (D-122, D-142, UI-D04): historial completo, sin limite de 30 dias xd
-- ============================================================ xd

-- Una fila por receta EMITIDA y propia (nunca una en curso, una incompleta ni la de otro medico). El medico sale de su identificador (51022 si no esta activo);
-- el periodo son fechas locales con los dos extremos incluidos (51180) y la pagina va de 1 a 100 filas (51181). @texto busca sin acentos ni mayusculas en el folio
-- de la receta, el de la cita y el nombre del paciente. medications es un arreglo JSON (NULL sin medicamentos; el servidor lo vuelve []). issuedAt va en UTC xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_recetas_doctor
    @identificador_doctor varchar(20),
    @desde date = NULL,
    @hasta date = NULL,
    @texto nvarchar(200) = NULL,
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @doctor int, @desde_utc datetime2(3), @hasta_utc datetime2(3);
    IF @identificador_doctor IS NULL THROW 51009, N'Falta el identificador del doctor.', 1;
    SET @doctor = dbo.fn_doctor_activo(@identificador_doctor);
    IF @doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
    EXEC dbo.usp_validar_filtros_lectura @desde = @desde, @hasta = @hasta, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    SET @texto = dbo.fn_texto_limpio(@texto);
    IF @texto = N'' SET @texto = NULL;

    SELECT @total = COUNT(*)
    FROM dbo.receta AS r
    JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    WHERE r.estado = 'issued' AND r.id_doctor = @doctor
      AND (@desde_utc IS NULL OR r.fecha_emision >= @desde_utc)
      AND (@hasta_utc IS NULL OR r.fecha_emision < @hasta_utc)
      AND (@texto IS NULL
           OR CHARINDEX(@texto, r.folio COLLATE Latin1_General_CI_AI) > 0
           OR CHARINDEX(@texto, c.folio COLLATE Latin1_General_CI_AI) > 0
           OR CHARINDEX(@texto, r.nombre_paciente_congelado COLLATE Latin1_General_CI_AI) > 0);

    SELECT r.folio AS prescriptionFolio, r.fecha_emision AS issuedAt, c.folio AS appointmentFolio, c.id_paciente AS patientId,
           r.nombre_paciente_congelado AS patient, r.edad_paciente_anios AS patientAgeYears,
           r.nombre_doctor_congelado AS doctor, r.cedula_doctor_congelada AS doctorLicense,
           r.diagnostico AS diagnosis, r.tratamiento AS treatment, r.duracion_tratamiento AS treatmentDuration, r.observaciones AS observations,
           CAST((SELECT pr.numero_linea AS lineNumber, pr.texto_medicamento AS [text], pr.instrucciones AS instructions
                 FROM dbo.partida_receta AS pr WHERE pr.id_receta = r.id_receta ORDER BY pr.numero_linea FOR JSON PATH) AS nvarchar(max)) AS medications
    FROM dbo.receta AS r
    JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    WHERE r.estado = 'issued' AND r.id_doctor = @doctor
      AND (@desde_utc IS NULL OR r.fecha_emision >= @desde_utc)
      AND (@hasta_utc IS NULL OR r.fecha_emision < @hasta_utc)
      AND (@texto IS NULL
           OR CHARINDEX(@texto, r.folio COLLATE Latin1_General_CI_AI) > 0
           OR CHARINDEX(@texto, c.folio COLLATE Latin1_General_CI_AI) > 0
           OR CHARINDEX(@texto, r.nombre_paciente_congelado COLLATE Latin1_General_CI_AI) > 0)
    ORDER BY r.fecha_emision DESC, r.id_receta DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

GRANT EXECUTE ON OBJECT::dbo.usp_listar_recetas_doctor TO rol_portal_paciente;
GO

-- ============================================================ xd
-- 4. (c) Ticket del paciente para recepcion y administracion (D-147, D-51) xd
-- ============================================================ xd

-- Solo una cuenta activa de recepcion o de administracion (51016 si no; sin identificador, 51009). Devuelve dos conjuntos: (1) patientId, patientName y total
-- (dbo.fn_total_ticket_paciente: la suma la hace la base) y (2) las lineas de dbo.fn_ticket_paciente. Un paciente que no existe es 51242; un identificador nulo
-- o menor que 1, 51181. @conjunto (1 o 2; otro valor, 51181) devuelve solo uno de los dos conjuntos, para las pruebas (como usp_expediente_paciente); la ruta no lo usa.
-- PENDIENTE DEL DUENO (D-147): si el ticket muestra la referencia (folio) y la fecha de cada linea queda por confirmar xd
CREATE OR ALTER PROCEDURE dbo.usp_emitir_ticket_paciente
    @identificador_personal varchar(20),
    @id_paciente int,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador_personal IS NULL THROW 51009, N'Falta el identificador del personal.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                   WHERE cu.identificador_institucional = @identificador_personal AND cu.activo = 1 AND r.codigo IN ('receptionist', 'administrator'))
        THROW 51016, N'La cuenta de personal no está disponible para emitir el ticket.', 1;
    IF @id_paciente IS NULL OR @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    IF @conjunto IS NOT NULL AND @conjunto NOT IN (1, 2) THROW 51181, N'El conjunto del ticket es 1 o 2.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente) THROW 51242, N'El paciente no existe.', 1;

    IF @conjunto IS NULL OR @conjunto = 1
    SELECT p.id_paciente AS patientId,
           CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS patientName,
           dbo.fn_total_ticket_paciente(p.id_paciente) AS total
    FROM dbo.paciente AS p
    WHERE p.id_paciente = @id_paciente;

    -- PENDIENTE DEL DUENO (D-147): reference y createdAt se muestran por omision xd
    IF @conjunto IS NULL OR @conjunto = 2
    SELECT t.kind, t.reference, t.itemName, t.quantity, t.unitPrice, t.lineTotal, t.createdAt
    FROM dbo.fn_ticket_paciente(@id_paciente) AS t
    ORDER BY t.createdAt, t.reference, t.kind, t.itemName;
END;
GO

GRANT EXECUTE ON OBJECT::dbo.usp_emitir_ticket_paciente TO rol_portal_paciente;
GO

-- ============================================================ xd
-- 5. (e) Citas del medico por nombre (017, solo SSMS, sin GRANT): titulo, etiqueta del catalogo y pendientes vencidas xd
-- ============================================================ xd

-- "Mostrar solo las citas del Medico": recibe el nombre completo, con o sin titulo (sin distinguir mayusculas ni acentos), y devuelve las citas atendidas (estado 6,
-- con la etiqueta del catalogo, "Atendida") y las pendientes por atender (estado efectivo 2, pagadas). Una cita en estado 2 con llegada, sin receta emitida y con la ventana
-- clinica vencida (D-57, D-81) ya es incompleta aunque el barrido no la haya escrito, y no sale como pendiente. @fecha_referencia por omision es la hora actual.
-- Si dos medicos tienen el mismo nombre completo, devuelve las citas de ambos con su identificador institucional (no lanza error). Sin columnas clinicas xd
CREATE OR ALTER PROCEDURE dbo.usp_citas_por_nombre_medico
    @nombre_completo nvarchar(200),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nombre nvarchar(200) = LTRIM(RTRIM(@nombre_completo));
    IF @nombre IS NULL OR @nombre = N'' THROW 51009, N'Escriba el nombre completo del médico.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, CAST(SYSUTCDATETIME() AS datetime2(3)));
    SELECT c.folio AS folio,
           dbo.fn_hora_local(c.fecha_inicio) AS fecha_hora_local,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
           esp.nombre AS especialidad,
           co.codigo AS consultorio,
           ec.nombre AS estado,
           cd.identificador_institucional AS identificador_doctor,
           e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS medico
    FROM dbo.empleado AS e
    JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    JOIN dbo.cuenta_usuario AS cd ON cd.id_cuenta_usuario = e.id_cuenta_usuario
    JOIN dbo.cita AS c ON c.id_doctor = d.id_doctor
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
    WHERE ef.id_estado IN (2, 6)
      AND ((e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'')) = @nombre COLLATE Latin1_General_CI_AI
           OR dbo.fn_nombre_doctor(d.id_doctor) COLLATE Latin1_General_CI_AI = @nombre)
      AND NOT (ef.id_estado = 2
               AND EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
               AND NOT EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = c.id_cita AND rc.estado = 'issued')
               AND @ref >= dbo.fn_fin_ventana_clinica(c.fecha_inicio))
    ORDER BY c.fecha_inicio, c.folio;
END;
GO

-- ============================================================ xd
-- 6. /refunds sin candado: usp_listar_reembolsos_paciente con estado efectivo (013; el GRANT de 013 se conserva) xd
-- ============================================================ xd

-- Parametro nuevo al final: @retraso_minutos (nulo, o de 1 a 1440; si no, 51009). Con NULL devuelve exactamente lo de antes. Con un valor, una fila pendiente o en proceso que
-- cumple el mismo criterio del barrido usp_procesar_reembolsos (fecha_solicitud <= ahora - retraso) sale ya como completed, con executedAt = solicitud + retraso, SIN escribir
-- nada y SIN tomar el candado agenda_citas: el barrido sigue siendo quien la completa en la base. La hora guardada por el barrido puede ser hasta 60 s posterior a la mostrada xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_reembolsos_paciente
    @id_cuenta_actor int,
    @id_paciente int,
    @retraso_minutos int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF @retraso_minutos IS NOT NULL AND (@retraso_minutos < 1 OR @retraso_minutos > 1440)
        THROW 51009, N'El retraso de los reembolsos debe estar entre 1 y 1440 minutos.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME();
    SELECT v.refundId, v.folio, v.specialty, v.doctor, v.paidAmount, v.[percent], v.amount, v.origin,
           CAST(CASE WHEN v.state = 'completed' OR (@retraso_minutos IS NOT NULL AND r.estado IN ('pending', 'processing')
                                                     AND r.fecha_solicitud <= DATEADD(minute, -@retraso_minutos, @ref))
                     THEN 'completed' ELSE v.state END AS varchar(10)) AS state,
           v.requestedAt,
           CASE WHEN v.state = 'completed' THEN v.executedAt
                WHEN @retraso_minutos IS NOT NULL AND r.estado IN ('pending', 'processing') AND r.fecha_solicitud <= DATEADD(minute, -@retraso_minutos, @ref)
                THEN DATEADD(minute, @retraso_minutos, r.fecha_solicitud)
                ELSE v.executedAt END AS executedAt
    FROM dbo.vw_reembolsos_paciente AS v
    JOIN dbo.solicitud_reembolso AS r ON r.id_solicitud_reembolso = v.refundId
    WHERE v.id_paciente = @id_paciente
    ORDER BY v.requestedAt DESC, v.refundId DESC;
END;
GO
