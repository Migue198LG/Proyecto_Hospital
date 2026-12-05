/*
  020_administracion_lecturas.sql xd
  Lecturas del administrador y del doctor sobre las bitacoras (SPEC-018 minimo, modulo M8; rubrica "historial de las citas de sus pacientes") y la
  busqueda de clientes sin cuenta del cajero (SPEC-015) xd
  Sin cambios de esquema y sin disparadores nuevos: solo vistas, un ayudante y procedimientos de lectura. Se puede volver a correr (CREATE OR ALTER) xd
  Errores de negocio nuevos, bloque 51180 a 51189: 51180 periodo no valido (el fin antes del inicio o una fecha fuera de 2000-01-01 a 2999-12-31),
  51181 filtro, folio, pagina o busqueda no validos; los demas del bloque quedan sin usar. Se reusan 51040 y 51041 (administrador no disponible o
  sin identificador, 011), 51022 y 51009 (doctor no disponible o sin identificador, 010 y 005) con su significado registrado xd
  Reglas: RN-17 (las bitacoras son de solo insercion: la aplicacion no las lee ni las cambia, solo ejecuta estos procedimientos), RN-58 y D-42 (ninguna
  columna clinica en las bitacoras del administrador; la receta solo se nombra si el desenlace es completed y esta emitida), D-35 (el administrador lee
  todo salvo una consulta en curso y el contenido de una incompleta), D-51 (la aplicacion solo ejecuta procedimientos y lee vistas), D-87 (el actor se
  indica por identificador institucional). Lecturas provisionales: PROVISIONAL (pregunta abierta, P-12) la lectura del administrador no se registra en
  ninguna bitacora; PROVISIONAL (rubrica) el doctor ve el diagnostico solo de las citas que atendio o atiende y solo de una receta emitida, nunca el de
  una consulta en curso ni el de una incompleta (D-42), y solo las citas con el propio doctor: un paciente sin citas con el no devuelve filas xd
  Contrato con el servidor: cada procedimiento devuelve un solo conjunto de resultados, el mas reciente primero, y el total de filas del filtro en el
  parametro de salida @total. Un periodo cubre dias locales completos con los dos extremos incluidos (fn_utc_desde_local) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Cajero: busqueda de clientes sin cuenta (012 solo trae pacientes) xd
-- ============================================================ xd

-- Identificador y nombre completo; ningun dato de contacto xd
CREATE OR ALTER VIEW dbo.vw_busqueda_cliente_caja
AS
SELECT c.id_cliente_sin_cuenta AS customerId,
       CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END) AS fullName
FROM dbo.cliente_sin_cuenta AS c;
GO

-- ============================================================ xd
-- Vistas de las bitacoras (solo las leen los procedimientos de este archivo; no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Bitacora de estado de cita con el costo, que vw_bitacora_estado_cita no trae; reutiliza sus textos de estado, politica, banda y actor xd
CREATE OR ALTER VIEW dbo.vw_admin_bitacora_estado_cita
AS
SELECT v.id_bitacora_estado_cita AS logId,
       v.fecha_registro AS loggedAt,
       v.fecha_local AS localAt,
       v.folio_cita AS folio,
       v.estado_anterior AS previousStatus,
       v.estado_nuevo AS newStatus,
       b.precio AS cost,
       v.politica AS policy,
       v.banda_aplicada AS band,
       v.monto_reembolsado AS refundedAmount,
       v.actor AS actor,
       v.motivo AS reason
FROM dbo.vw_bitacora_estado_cita AS v
JOIN dbo.bitacora_estado_cita AS b ON b.id_bitacora_estado_cita = v.id_bitacora_estado_cita;
GO

-- Historial de consultas: sin diagnostico, hallazgos, tratamiento ni instrucciones (D-42). El folio de la receta solo sale si el desenlace es completed
-- y la receta esta emitida: una consulta incompleta o en curso no muestra receta aunque la fila de bitacora guarde un folio xd
CREATE OR ALTER VIEW dbo.vw_admin_bitacora_historial_consulta
AS
SELECT b.id_bitacora_historial_consulta AS logId,
       b.fecha_registro AS loggedAt,
       CAST(dbo.fn_hora_local(b.fecha_registro) AS datetime2(0)) AS localAt,
       ISNULL(cu.identificador_institucional, cu.correo_acceso) AS username,
       ISNULL(ro.nombre, N'Sistema') AS role,
       b.ip_cliente AS ip,
       b.folio_cita AS folio,
       dbo.fn_nombre_doctor(b.id_doctor) AS doctor,
       CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS patient,
       r.folio AS prescriptionFolio,
       b.desenlace_consulta AS outcome,
       e.nombre AS specialty,
       co.codigo AS room
FROM dbo.bitacora_historial_consulta AS b
JOIN dbo.paciente AS p ON p.id_paciente = b.id_paciente
JOIN dbo.especialidad AS e ON e.id_especialidad = b.id_especialidad
JOIN dbo.consultorio AS co ON co.id_consultorio = b.id_consultorio
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = b.id_cuenta_actor
LEFT JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
LEFT JOIN dbo.receta AS r ON r.folio = b.folio_receta AND r.estado = 'issued' AND b.desenlace_consulta = 'completed';
GO

-- Rubrica: historial de las citas de un paciente para su doctor (una vista en lugar de disparadores). Una fila por movimiento de estado de cita.
-- D-114: el diagnostico solo aparece en las recetas EMITIDAS por el medico que consulta; en las demas se muestra el guion largo. D-42: nunca el de una
-- consulta en curso ni el de una incompleta. La vista no decide quien consulta: expone el medico que emitio la receta (issuerId, nulo si la receta no esta
-- emitida) y el diagnostico de una receta emitida, y el procedimiento los enmascara segun el doctor de la sesion; por eso la vista no se concede.
-- PROVISIONAL (pregunta abierta, rubrica): el doctor ve los movimientos de TODAS las citas de un paciente con el que tiene o tuvo una cita (no solo las
-- suyas), pero el diagnostico solo de sus propias recetas emitidas xd
CREATE OR ALTER VIEW dbo.vw_doctor_bitacora_citas
AS
SELECT b.id_bitacora_estado_cita AS logId,
       b.fecha_registro AS loggedAt,
       c.id_paciente AS patientId,
       b.folio_cita AS folio,
       b.fecha_inicio_cita AS appointmentAt,
       en.nombre AS status,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       e.nombre AS specialty,
       b.precio AS cost,
       CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS patient,
       CASE WHEN r.estado = 'issued' THEN r.id_doctor END AS issuerId,
       CASE WHEN r.estado = 'issued' THEN r.diagnostico END AS issuedDiagnosis
FROM dbo.bitacora_estado_cita AS b
JOIN dbo.cita AS c ON c.id_cita = b.id_cita
JOIN dbo.estado_cita AS en ON en.id_estado_cita = b.id_estado_cita_nuevo
JOIN dbo.especialidad AS e ON e.id_especialidad = b.id_especialidad
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
LEFT JOIN dbo.receta AS r ON r.id_cita = b.id_cita;
GO

-- ============================================================ xd
-- Ayudantes internos (no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Doctor activo (cuenta, empleado y doctor activos) con ese identificador institucional; nulo si no existe, esta inactivo o es de otro rol xd
CREATE OR ALTER FUNCTION dbo.fn_doctor_activo (@identificador varchar(20))
RETURNS int
AS
BEGIN
    DECLARE @doctor int;
    SELECT @doctor = d.id_doctor
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
    JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    WHERE cu.identificador_institucional = @identificador AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
    RETURN @doctor;
END;
GO

-- Valida el periodo (51180), la pagina y el tamano (51181) y devuelve los limites UTC del periodo (el fin es exclusivo) xd
CREATE OR ALTER PROCEDURE dbo.usp_validar_filtros_lectura
    @desde date,
    @hasta date,
    @pagina int OUTPUT,
    @tamano int OUTPUT,
    @desde_utc datetime2(3) OUTPUT,
    @hasta_utc datetime2(3) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @desde IS NOT NULL AND (@desde < '2000-01-01' OR @desde > '2999-12-31') THROW 51180, N'El inicio del periodo está fuera del intervalo permitido.', 1;
    IF @hasta IS NOT NULL AND (@hasta < '2000-01-01' OR @hasta > '2999-12-31') THROW 51180, N'El fin del periodo está fuera del intervalo permitido.', 1;
    IF @desde IS NOT NULL AND @hasta IS NOT NULL AND @hasta < @desde THROW 51180, N'El fin del periodo es anterior a su inicio.', 1;
    SET @pagina = ISNULL(@pagina, 1);
    SET @tamano = ISNULL(@tamano, 25);
    IF @pagina < 1 OR @pagina > 1000000 THROW 51181, N'La página no es válida.', 1;
    IF @tamano < 1 OR @tamano > 100 THROW 51181, N'El tamaño de página va de 1 a 100.', 1;
    SET @desde_utc = CASE WHEN @desde IS NULL THEN NULL ELSE dbo.fn_utc_desde_local(CAST(@desde AS datetime2(3))) END;
    SET @hasta_utc = CASE WHEN @hasta IS NULL THEN NULL ELSE dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(@hasta AS datetime2(3)))) END;
END;
GO

-- Folio de cita exacto: nulo sin filtro; en blanco o con otro formato es un filtro no valido (51181) xd
CREATE OR ALTER PROCEDURE dbo.usp_validar_folio_lectura
    @folio varchar(8000) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @folio IS NULL RETURN;
    SET @folio = dbo.fn_texto_limpio(@folio);
    IF @folio = '' OR LEN(@folio) > 20 OR @folio COLLATE Latin1_General_BIN2 NOT LIKE 'CIT-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'
        THROW 51181, N'El folio de la cita no tiene el formato CIT-AAAA-NNNNNN.', 1;
END;
GO

-- ============================================================ xd
-- Procedimientos del administrador (lectura) xd
-- ============================================================ xd

-- Bitacora de estado de cita (ADM-25): periodo local con los dos extremos incluidos, folio exacto, pagina y total; lo mas reciente primero xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_bitacora_estado_cita
    @identificador_administrador varchar(20),
    @desde date = NULL,
    @hasta date = NULL,
    @folio varchar(8000) = NULL,
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @desde_utc datetime2(3), @hasta_utc datetime2(3);
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_validar_filtros_lectura @desde = @desde, @hasta = @hasta, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    EXEC dbo.usp_validar_folio_lectura @folio = @folio OUTPUT;
    SELECT @total = COUNT(*) FROM dbo.vw_admin_bitacora_estado_cita AS v
    WHERE (@desde_utc IS NULL OR v.loggedAt >= @desde_utc) AND (@hasta_utc IS NULL OR v.loggedAt < @hasta_utc) AND (@folio IS NULL OR v.folio = @folio);
    SELECT v.logId, v.loggedAt, v.folio, v.previousStatus, v.newStatus, v.cost, v.policy, v.band, v.refundedAmount, v.actor, v.reason
    FROM dbo.vw_admin_bitacora_estado_cita AS v
    WHERE (@desde_utc IS NULL OR v.loggedAt >= @desde_utc) AND (@hasta_utc IS NULL OR v.loggedAt < @hasta_utc) AND (@folio IS NULL OR v.folio = @folio)
    ORDER BY v.loggedAt DESC, v.logId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- Historial de consultas (ADM-27): sin ninguna columna clinica; la receta solo si el desenlace es completed y esta emitida (D-42) xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_historial_consulta
    @identificador_administrador varchar(20),
    @desde date = NULL,
    @hasta date = NULL,
    @folio varchar(8000) = NULL,
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @desde_utc datetime2(3), @hasta_utc datetime2(3);
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_validar_filtros_lectura @desde = @desde, @hasta = @hasta, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    EXEC dbo.usp_validar_folio_lectura @folio = @folio OUTPUT;
    SELECT @total = COUNT(*) FROM dbo.vw_admin_bitacora_historial_consulta AS v
    WHERE (@desde_utc IS NULL OR v.loggedAt >= @desde_utc) AND (@hasta_utc IS NULL OR v.loggedAt < @hasta_utc) AND (@folio IS NULL OR v.folio = @folio);
    SELECT v.logId, v.loggedAt, v.username, v.role, v.ip, v.folio, v.doctor, v.patient, v.prescriptionFolio, v.outcome, v.specialty, v.room
    FROM dbo.vw_admin_bitacora_historial_consulta AS v
    WHERE (@desde_utc IS NULL OR v.loggedAt >= @desde_utc) AND (@hasta_utc IS NULL OR v.loggedAt < @hasta_utc) AND (@folio IS NULL OR v.folio = @folio)
    ORDER BY v.loggedAt DESC, v.logId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- ============================================================ xd
-- Doctor: historial de las citas de sus pacientes (rubrica) xd
-- ============================================================ xd

-- Exactamente uno de @id_paciente o @nombre_paciente (nombre completo, sin distinguir mayusculas ni acentos). El doctor sale de su identificador, nunca
-- de un parametro; un paciente sin citas con ese doctor da cero filas, igual que uno que no existe (RNF-11) xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_bitacora_citas_paciente
    @identificador_doctor varchar(20),
    @id_paciente int = NULL,
    @nombre_paciente nvarchar(4000) = NULL,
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
    EXEC dbo.usp_validar_filtros_lectura @desde = NULL, @hasta = NULL, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    SET @nombre_paciente = dbo.fn_texto_limpio(@nombre_paciente);
    IF (@id_paciente IS NULL AND @nombre_paciente IS NULL) OR (@id_paciente IS NOT NULL AND @nombre_paciente IS NOT NULL)
        THROW 51181, N'Indique el paciente por su identificador o por su nombre completo, no por los dos.', 1;
    IF @id_paciente IS NOT NULL AND @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    IF @nombre_paciente IS NOT NULL AND (LEN(@nombre_paciente) < 3 OR LEN(@nombre_paciente) > 200) THROW 51181, N'El nombre del paciente lleva de 3 a 200 caracteres.', 1;
    -- Alcance: solo pacientes con los que el doctor tiene o tuvo una cita. D-114: el diagnostico solo de las recetas emitidas por este doctor; las demas, el guion largo xd
    SELECT @total = COUNT(*) FROM dbo.vw_doctor_bitacora_citas AS v
    WHERE (v.patientId = @id_paciente OR v.patient = @nombre_paciente COLLATE Latin1_General_CI_AI)
      AND EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = v.patientId AND c.id_doctor = @doctor);
    SELECT v.logId, v.loggedAt, v.folio, v.appointmentAt, v.status, v.doctor, v.specialty, v.cost, v.patient,
           CASE WHEN v.issuerId = @doctor THEN v.issuedDiagnosis ELSE CAST(N'—' AS nvarchar(max)) END AS diagnosis
    FROM dbo.vw_doctor_bitacora_citas AS v
    WHERE (v.patientId = @id_paciente OR v.patient = @nombre_paciente COLLATE Latin1_General_CI_AI)
      AND EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = v.patientId AND c.id_doctor = @doctor)
    ORDER BY v.loggedAt DESC, v.logId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- ============================================================ xd
-- Ticket del paciente (D-113: total ya pagado, solo lectura) xd
-- ============================================================ xd

-- D-113: el ticket del paciente es de solo lectura y trae SOLO lo ya pagado: las compras de servicios pagadas (solicitud_servicio, con el precio
-- congelado; 012 rechaza las lineas de servicio, asi que el precio sale de la solicitud y no de linea_venta) mas las lineas de las ventas de
-- medicamentos finalizadas cuyo comprador es el paciente. Un servicio esta pagado si su reserva tiene pago en linea o si una linea de una venta
-- finalizada lo cobra en caja; una venta en borrador y un servicio sin pago no cuentan. Lo adeudado bajo D-94 queda fuera mientras no exista la fase 9.
-- ticketTotal es la suma de lineTotal de las filas, repetida en cada una; sin filas el total es cero (usar fn_total_ticket_paciente) xd
CREATE OR ALTER FUNCTION dbo.fn_ticket_paciente (@id_paciente int)
RETURNS TABLE
AS
RETURN
(
    WITH lineas AS (
        SELECT CAST('service' AS varchar(10)) AS kind,
               r.folio AS reference,
               ss.nombre_servicio_congelado AS itemName,
               CAST(ss.cantidad AS int) AS quantity,
               ss.precio_unitario AS unitPrice,
               CAST(ss.cantidad * ss.precio_unitario AS decimal(12,2)) AS lineTotal,
               ss.fecha_creacion AS createdAt
        FROM dbo.solicitud_servicio AS ss
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE r.id_paciente = @id_paciente
          AND (EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pl WHERE pl.id_reserva_servicio = ss.id_reserva_servicio)
               OR EXISTS (SELECT 1 FROM dbo.linea_venta AS l2 JOIN dbo.venta AS v2 ON v2.id_venta = l2.id_venta AND v2.estado = 'finalized'
                          WHERE l2.id_solicitud_servicio = ss.id_solicitud_servicio))
        UNION ALL
        SELECT 'medication', v.folio_recibo, m.nombre, lv.cantidad, lv.precio_unitario,
               CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)), v.fecha_finalizacion
        FROM dbo.linea_venta AS lv
        JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
        JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
        WHERE v.id_paciente = @id_paciente AND lv.id_medicamento IS NOT NULL
    )
    SELECT l.kind, l.reference, l.itemName, l.quantity, l.unitPrice, l.lineTotal, l.createdAt,
           CAST(SUM(l.lineTotal) OVER () AS decimal(12,2)) AS ticketTotal
    FROM lineas AS l
);
GO

-- Total ya pagado del paciente: la suma del desglose; cero si no hay compras pagadas xd
CREATE OR ALTER FUNCTION dbo.fn_total_ticket_paciente (@id_paciente int)
RETURNS decimal(12,2)
AS
BEGIN
    RETURN ISNULL((SELECT SUM(t.lineTotal) FROM dbo.fn_ticket_paciente(@id_paciente) AS t), 0);
END;
GO

-- Envoltorio del ticket: lo emite solo el administrador (usp_resolver_administrador: recepcion, caja y doctores reciben 51040) y devuelve el desglose
-- con el total en cada fila. Sin concesion y sin ruta por ahora: no se llama desde la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_ticket_paciente
    @identificador_administrador varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    IF @id_paciente IS NULL OR @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    SELECT t.kind, t.reference, t.itemName, t.quantity, t.unitPrice, t.lineTotal, t.createdAt, t.ticketTotal
    FROM dbo.fn_ticket_paciente(@id_paciente) AS t
    ORDER BY t.createdAt, t.reference;
END;
GO

-- ============================================================ xd
-- Permisos (D-51): solo EXECUTE de los dos procedimientos del administrador y SELECT de la busqueda de clientes del cajero. Ni las bitacoras ni sus
-- vistas se leen directamente, y los ayudantes no se conceden. El historial de citas del doctor, las funciones del ticket y su envoltorio quedan SIN concesion
-- y sin ruta hasta que el dueno decida (prioridad de la rubrica) xd
-- ============================================================ xd

GRANT EXECUTE ON OBJECT::dbo.usp_listar_bitacora_estado_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_historial_consulta TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_busqueda_cliente_caja TO rol_portal_paciente;
GO
