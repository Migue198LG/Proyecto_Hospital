/*
  035_retirar_anulaciones_incidencias_venta.sql xd
  Retiros de caja de D-119: sin anulaciones de venta (punto 2), sin incidencias de venta ni seccion de revision (punto 5), sin servicios que agrega
  el cajero (punto 1; D-144: se siguen cobrando las compras que registra recepcion), venta con receta del hospital a nombre del paciente de la
  receta (punto 3; RN-31), sin destino del documento ni bandera de vigencia y saldo, y catalogo solo de fracciones IV a VI (punto 3). D-118 queda
  superada: el ticket y el expediente ya no marcan ventas anuladas. Sin regla de noche (D-83, D-128): la caja cobra servicios a cualquier hora xd
  Redefine (ultima version de cada uno): usp_crear_medicamento y usp_editar_medicamento (011), vw_recibos_caja (012), fn_ticket_paciente y
  usp_ticket_paciente (025), usp_expediente_paciente (030), fn_pago_solicitud (019, solo comentario), usp_cobrar_venta_con_referencia (021) y
  usp_cobrar_venta (012). Crea fn_buscar_cliente_caja (busqueda del cliente sin cuenta por nombre o telefono, D-119 punto 1). Despues quita
  objetos, restricciones y columnas en el orden de dependencias. Se puede volver a correr xd
  Comprador de la venta con receta del hospital: si no se envia, es el paciente de la receta (si es menor, el menor); si se envia otro paciente, un
  cliente sin cuenta o un nombre, 51260. Una receta externa conserva cualquier comprador xd
  Errores: 51260 el comprador no es el paciente de la receta del hospital; 51261 la migracion se detiene porque hay medicamentos de fraccion I a III;
  51262 la migracion se detiene porque otra tabla apunta a las tablas retiradas; 51263 la comprobacion final encontro algo retirado que sigue vivo;
  51264 a 51269 quedan sin usar. Se reusan 51009, 51031, 51032, 51046, 51121, 51123, 51124, 51125 y 51038; quedan retirados 51120 y 51132 (sin regla de noche
  ni cargo obligatorio) y 51230 a 51240 (anulaciones y revision de incidencias de venta), que no se reutilizan xd
  Depende de 001, 003, 011, 012, 019, 021, 025, 030 y 031 xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Comprobaciones previas (antes de cualquier cambio) xd
-- ============================================================ xd

-- P1: dos comprobaciones; THROW termina solo este lote. Los datos de los dos casos son los que detienen la migracion xd
IF EXISTS (SELECT 1 FROM dbo.medicamento WHERE clase_dispensacion IN ('I', 'II', 'III'))
    THROW 51261, N'La migracion 035 se detiene: hay medicamentos de fraccion I a III; corrija su origen antes de construir.', 1;
IF EXISTS (SELECT 1 FROM sys.foreign_keys AS fk
           WHERE fk.referenced_object_id IN (OBJECT_ID(N'dbo.solicitud_anulacion_venta'), OBJECT_ID(N'dbo.incidencia_venta'))
             AND fk.parent_object_id NOT IN (OBJECT_ID(N'dbo.solicitud_anulacion_venta'), OBJECT_ID(N'dbo.incidencia_venta')))
    THROW 51262, N'La migracion 035 se detiene: otra tabla apunta a solicitud_anulacion_venta o a incidencia_venta; quite esa llave antes de construir.', 1;
GO

-- P2: repite las dos comprobaciones y, si alguna falla, apaga la ejecucion: los lotes siguientes solo se compilan y ningun cambio ocurre. xd
-- Nunca se enciende SET NOEXEC OFF aqui: desharia la guarda de 001 dentro de hospital_completo.sql. Tras una detencion la sesion sigue con NOEXEC xd
-- encendido hasta que quien prueba lo apague o corra 000 xd
IF EXISTS (SELECT 1 FROM dbo.medicamento WHERE clase_dispensacion IN ('I', 'II', 'III'))
   OR EXISTS (SELECT 1 FROM sys.foreign_keys AS fk
              WHERE fk.referenced_object_id IN (OBJECT_ID(N'dbo.solicitud_anulacion_venta'), OBJECT_ID(N'dbo.incidencia_venta'))
                AND fk.parent_object_id NOT IN (OBJECT_ID(N'dbo.solicitud_anulacion_venta'), OBJECT_ID(N'dbo.incidencia_venta')))
BEGIN
    PRINT N'035 se detiene antes de cualquier cambio: corrija los datos que reporto el lote anterior. xd';
    SET NOEXEC ON;
END;
GO

-- ============================================================ xd
-- Redefiniciones: ningun modulo sigue leyendo lo retirado xd
-- ============================================================ xd

-- Alta de un medicamento con existencia cero; el catalogo academico vende solo las fracciones IV a VI (D-119 punto 3): la IV pide receta, la V y la xd
-- VI no, y la marca de antibiotico solo se acepta en la fraccion IV xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_medicamento
    @identificador_administrador varchar(20),
    @nombre nvarchar(400),
    @presentacion nvarchar(400),
    @unidad_venta nvarchar(400),
    @precio_unitario decimal(12,2),
    @clase_dispensacion varchar(10),
    @es_antibiotico bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id int, @receta bit;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @presentacion = dbo.fn_texto_limpio(@presentacion);
        SET @unidad_venta = dbo.fn_texto_limpio(@unidad_venta);
        SET @es_antibiotico = ISNULL(@es_antibiotico, 0);
        IF ISNULL(@nombre, N'') = N'' OR ISNULL(@presentacion, N'') = N'' OR ISNULL(@unidad_venta, N'') = N'' OR @precio_unitario IS NULL OR @clase_dispensacion IS NULL
            THROW 51041, N'Faltan datos obligatorios del medicamento.', 1;
        IF @precio_unitario <= 0 THROW 51041, N'El precio del medicamento debe ser mayor que cero.', 1;
        IF LEN(@nombre) > 120 OR LEN(@presentacion) > 80 OR LEN(@unidad_venta) > 30 THROW 51041, N'El nombre admite hasta 120 caracteres, la presentación 80 y la unidad de venta 30.', 1;
        IF @clase_dispensacion NOT IN ('IV', 'V', 'VI') THROW 51046, N'La fracción del medicamento no es válida.', 1;
        IF @es_antibiotico = 1 AND @clase_dispensacion <> 'IV' THROW 51046, N'La marca de antibiótico solo se acepta en la fracción IV.', 1;
        IF EXISTS (SELECT 1 FROM dbo.medicamento AS m WHERE m.nombre = @nombre AND m.presentacion = @presentacion)
            THROW 51043, N'Ya existe un medicamento con ese nombre y esa presentación.', 1;
        SET @receta = CASE WHEN @clase_dispensacion = 'IV' THEN 1 ELSE 0 END;

        INSERT INTO dbo.medicamento (nombre, presentacion, unidad_venta, precio_unitario, existencia, clase_dispensacion, requiere_receta, es_antibiotico, activo)
        VALUES (@nombre, @presentacion, @unidad_venta, @precio_unitario, 0, @clase_dispensacion, @receta, @es_antibiotico, 1);
        SET @id = SCOPE_IDENTITY();
        SELECT @id AS medicationId, @nombre AS name, @clase_dispensacion AS fraction, @receta AS prescriptionRequired, @es_antibiotico AS antibiotic, CAST(0 AS int) AS stock;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51043, N'Ya existe un medicamento con ese nombre y esa presentación.', 1;
        THROW;
    END CATCH;
END;
GO

-- Edita precio, unidad de venta, fraccion y marca de antibiotico; un valor nulo deja el campo como esta. La fraccion es IV, V o VI (D-119 punto 3); xd
-- la receta se vuelve a derivar de la fraccion resultante (solo la IV la pide) y la marca de antibiotico se valida contra esa fraccion (si la fraccion xd
-- deja de ser IV, hay que enviar la marca en 0). El precio nuevo aplica a ventas nuevas; la existencia no se toca aqui xd
CREATE OR ALTER PROCEDURE dbo.usp_editar_medicamento
    @identificador_administrador varchar(20),
    @id_medicamento int,
    @precio_unitario decimal(12,2) = NULL,
    @unidad_venta nvarchar(400) = NULL,
    @clase_dispensacion varchar(10) = NULL,
    @es_antibiotico bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id int, @precio_ant decimal(12,2), @unidad_ant nvarchar(30), @clase_ant varchar(3), @anti_ant bit, @clase varchar(3), @anti bit, @receta bit;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @id_medicamento IS NULL THROW 51041, N'Falta el medicamento.', 1;
        SET @unidad_venta = dbo.fn_texto_limpio(@unidad_venta);
        IF @unidad_venta = N'' THROW 51041, N'La unidad de venta no puede quedar vacía.', 1;
        IF LEN(@unidad_venta) > 30 THROW 51041, N'La unidad de venta admite hasta 30 caracteres.', 1;
        IF @precio_unitario IS NOT NULL AND @precio_unitario <= 0 THROW 51041, N'El precio del medicamento debe ser mayor que cero.', 1;
        IF @clase_dispensacion IS NOT NULL AND @clase_dispensacion NOT IN ('IV', 'V', 'VI') THROW 51046, N'La fracción del medicamento no es válida.', 1;

        BEGIN TRANSACTION;
        SELECT @id = m.id_medicamento, @precio_ant = m.precio_unitario, @unidad_ant = m.unidad_venta, @clase_ant = m.clase_dispensacion, @anti_ant = m.es_antibiotico
        FROM dbo.medicamento AS m WITH (UPDLOCK, HOLDLOCK) WHERE m.id_medicamento = @id_medicamento;
        IF @id IS NULL THROW 51042, N'El medicamento no existe.', 1;
        SET @clase = ISNULL(@clase_dispensacion, @clase_ant);
        SET @anti = ISNULL(@es_antibiotico, @anti_ant);
        IF @anti = 1 AND @clase <> 'IV' THROW 51046, N'La marca de antibiótico solo se acepta en la fracción IV.', 1;
        SET @receta = CASE WHEN @clase = 'IV' THEN 1 ELSE 0 END;
        UPDATE dbo.medicamento
        SET precio_unitario = ISNULL(@precio_unitario, @precio_ant), unidad_venta = ISNULL(@unidad_venta, @unidad_ant),
            clase_dispensacion = @clase, requiere_receta = @receta, es_antibiotico = @anti
        WHERE id_medicamento = @id_medicamento;
        COMMIT TRANSACTION;
        SELECT m.id_medicamento AS medicationId, m.nombre AS name, m.precio_unitario AS unitPrice, m.unidad_venta AS saleUnit, m.clase_dispensacion AS fraction,
               m.requiere_receta AS prescriptionRequired, m.es_antibiotico AS antibiotic, m.existencia AS stock, m.activo AS active
        FROM dbo.medicamento AS m WHERE m.id_medicamento = @id_medicamento;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- UI-K03, UI-K04: recibos de ventas finalizadas (incluye las ventas de servicios de la semilla); una venta cobrada es final (D-119 punto 2), por eso status xd
-- siempre vale Cobrada xd
CREATE OR ALTER VIEW dbo.vw_recibos_caja
AS
SELECT v.id_venta AS saleId, v.folio_recibo AS folio, v.fecha_finalizacion AS soldAt, cj.identificador_institucional AS cashierId,
       CASE WHEN v.id_paciente IS NOT NULL
            THEN CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END)
            WHEN v.id_cliente_sin_cuenta IS NOT NULL
            THEN CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END)
            ELSE v.nombre_cliente END AS buyer,
       CAST(CASE WHEN v.id_paciente IS NOT NULL THEN 'patient' WHEN v.id_cliente_sin_cuenta IS NOT NULL THEN 'walk_in' ELSE 'name' END AS varchar(10)) AS buyerKind,
       vr.origen_receta AS prescriptionSource, r.folio AS prescriptionFolio,
       (SELECT COUNT(*) FROM dbo.linea_venta AS lv WHERE lv.id_venta = v.id_venta) AS lineCount,
       v.monto_total AS total,
       CAST(N'Cobrada' AS nvarchar(30)) AS status
FROM dbo.venta AS v
JOIN dbo.cuenta_usuario AS cj ON cj.id_cuenta_usuario = v.id_cuenta_cajero
LEFT JOIN dbo.paciente AS p ON p.id_paciente = v.id_paciente
LEFT JOIN dbo.cliente_sin_cuenta AS c ON c.id_cliente_sin_cuenta = v.id_cliente_sin_cuenta
LEFT JOIN dbo.verificacion_receta_venta AS vr ON vr.id_venta = v.id_venta
LEFT JOIN dbo.receta AS r ON r.id_receta = vr.id_receta
WHERE v.estado = 'finalized';
GO

-- D-119 punto 2: una venta cobrada es final y entra completa en el ticket; ya no hay ventas anuladas que marcar (D-118 queda superada) xd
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
-- 4. Expediente de un paciente para el administrador (SPEC-018, UI-A09; D-35, D-42) xd
-- ============================================================ xd

-- Ocho conjuntos de resultados (con @conjunto = 1 a 8 sale solo uno, para las pruebas), siempre en este orden: (1) encabezado, (2) datos de salud con su fuente, (3) citas, (4) recetas emitidas, xd
-- (5) lineas de las recetas emitidas, (6) servicios, (7) pagos y reembolsos, (8) ventas. D-42: de una consulta en curso solo sale la cita con el texto xd
-- fijo "Consulta en curso — visible solo para el médico asignado"; de una incompleta solo sus datos de caso, sin motivo ni contenido; de una receta que no esta xd
-- emitida no sale ninguna columna ni partida. P-12 abierta: la lectura no deja bitacora. Un paciente que no existe es 51242 xd
CREATE OR ALTER PROCEDURE dbo.usp_expediente_paciente
    @identificador_administrador varchar(20),
    @id_paciente int,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @ref datetime2(3) = SYSUTCDATETIME(), @cuenta_paciente int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    IF @id_paciente IS NULL OR @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    IF @conjunto IS NOT NULL AND @conjunto NOT BETWEEN 1 AND 8 THROW 51181, N'El conjunto del expediente va de 1 a 8.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente) THROW 51242, N'El paciente no existe.', 1;
    SELECT @cuenta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;

    -- (1) encabezado xd
    IF @conjunto IS NULL OR @conjunto = 1
    SELECT p.id_paciente AS patientId,
           CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS fullName,
           p.fecha_nacimiento AS birthDate, dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) AS age,
           p.genero AS gender, p.correo_contacto AS email, p.telefono AS phone, em.tipo_sangre AS bloodType,
           CAST(CASE WHEN p.id_cuenta_usuario IS NOT NULL THEN 1 ELSE 0 END AS bit) AS hasAccount,
           CAST(p.activo AS bit) AS active
    FROM dbo.paciente AS p
    LEFT JOIN dbo.expediente_medico AS em ON em.id_paciente = p.id_paciente
    WHERE p.id_paciente = @id_paciente;

    -- (2) alergias, padecimientos y mediciones, cada uno con su fuente y fecha (D-61): lo mas reciente primero xd
    IF @conjunto IS NULL OR @conjunto = 2
    SELECT h.kind, h.description, h.source, h.recordedAt, h.active
    FROM (SELECT CAST('allergy' AS varchar(12)) AS kind, a.descripcion AS description,
                 CASE WHEN a.origen = 'clinician' THEN N'Registrado por el médico en consulta'
                      WHEN a.id_cuenta_reporta = @cuenta_paciente THEN N'Reportado por el paciente' ELSE N'Reportado por el tutor' END AS source,
                 a.fecha_registro AS recordedAt, CAST(a.activo AS bit) AS active
          FROM dbo.alergia_paciente AS a JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = a.id_expediente_medico
          WHERE em.id_paciente = @id_paciente
          UNION ALL
          SELECT 'condition', c.descripcion, N'Registrado por el médico en consulta', c.fecha_registro, CAST(c.activo AS bit)
          FROM dbo.padecimiento_paciente AS c JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = c.id_expediente_medico
          WHERE em.id_paciente = @id_paciente
          UNION ALL
          SELECT 'measurement', CONCAT(CASE WHEN r.estatura_cm IS NULL THEN N'' ELSE CONCAT(N'Estatura ', CONVERT(nvarchar(10), r.estatura_cm), N' cm') END,
                                       CASE WHEN r.estatura_cm IS NOT NULL AND r.peso_kg IS NOT NULL THEN N', ' ELSE N'' END,
                                       CASE WHEN r.peso_kg IS NULL THEN N'' ELSE CONCAT(N'Peso ', CONVERT(nvarchar(10), r.peso_kg), N' kg') END),
                 CASE WHEN r.id_cuenta_reporta = @cuenta_paciente THEN N'Reportado por el paciente' ELSE N'Reportado por el tutor' END,
                 r.fecha_reporte, CAST(1 AS bit)
          FROM dbo.registro_salud_autorreportado AS r WHERE r.id_paciente = @id_paciente) AS h
    ORDER BY h.recordedAt DESC, h.kind;

    -- (3) citas con su estado efectivo (D-91) y el estado de la consulta sin contenido clinico xd
    IF @conjunto IS NULL OR @conjunto = 3
    SELECT c.id_cita AS appointmentId, c.folio, c.fecha_inicio AS startAt, dbo.fn_nombre_doctor(c.id_doctor) AS doctor, e.nombre AS specialty,
           ec.nombre AS [status], CAST(ef.id_estado AS int) AS statusCode, c.precio AS price, x.consultationState,
           CASE WHEN x.consultationState = 'in_progress' THEN N'Consulta en curso — visible solo para el médico asignado' END AS consultationNote,
           CASE WHEN x.consultationState = 'issued' THEN rc.folio END AS prescriptionFolio,
           CASE WHEN x.consultationState = 'incomplete' THEN cs.tipo_declara END AS caseDeclaredBy,
           CASE WHEN x.consultationState = 'incomplete' THEN cs.atencion_brindada END AS careProvided,
           CASE WHEN x.consultationState = 'incomplete' THEN cs.eleccion_paciente END AS patientChoice,
           CASE WHEN x.consultationState = 'incomplete' THEN cs.estado_caso END AS caseState
    FROM dbo.cita AS c
    JOIN dbo.especialidad AS e ON e.id_especialidad = c.id_especialidad
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    OUTER APPLY (SELECT TOP (1) r.estado, r.folio FROM dbo.receta AS r WHERE r.id_cita = c.id_cita ORDER BY r.id_receta DESC) AS rc
    OUTER APPLY (SELECT TOP (1) k.tipo_declara, k.atencion_brindada, k.eleccion_paciente, k.estado_caso FROM dbo.caso_seguimiento_consulta AS k
                 WHERE k.id_cita = c.id_cita ORDER BY k.id_caso_seguimiento_consulta DESC) AS cs
    CROSS APPLY (SELECT CAST(CASE WHEN rc.estado = 'in_progress' THEN 'in_progress'
                                  WHEN rc.estado = 'issued' THEN 'issued'
                                  WHEN rc.estado = 'incomplete' OR cs.tipo_declara IS NOT NULL THEN 'incomplete' END AS varchar(12)) AS consultationState) AS x
    WHERE c.id_paciente = @id_paciente
    ORDER BY c.fecha_inicio DESC, c.id_cita DESC;

    -- (4) recetas emitidas: nunca una en curso ni una incompleta xd
    IF @conjunto IS NULL OR @conjunto = 4
    SELECT r.id_receta AS prescriptionId, r.folio, c.folio AS appointmentFolio, r.fecha_emision AS issuedAt, r.nombre_doctor_congelado AS doctor,
           r.peso_kg AS weightKg, r.estatura_cm AS heightCm, r.hallazgos AS findings, r.diagnostico AS diagnosis, r.tratamiento AS treatment,
           r.duracion_tratamiento AS treatmentDuration, r.observaciones AS notes
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    WHERE c.id_paciente = @id_paciente AND r.estado = 'issued'
    ORDER BY r.fecha_emision DESC, r.id_receta DESC;

    -- (5) lineas de esas recetas: medicamentos y servicios indicados xd
    IF @conjunto IS NULL OR @conjunto = 5
    SELECT l.prescriptionFolio, l.kind, l.lineNumber, l.itemText, l.instructions
    FROM (SELECT r.folio AS prescriptionFolio, CAST('medication' AS varchar(12)) AS kind, pr.numero_linea AS lineNumber, pr.texto_medicamento AS itemText,
                 pr.instrucciones AS instructions, r.id_receta AS rid
          FROM dbo.partida_receta AS pr JOIN dbo.receta AS r ON r.id_receta = pr.id_receta JOIN dbo.cita AS c ON c.id_cita = r.id_cita
          WHERE c.id_paciente = @id_paciente AND r.estado = 'issued'
          UNION ALL
          SELECT r.folio, 'service', ps.numero_linea, ps.texto_servicio, ps.indicacion, r.id_receta
          FROM dbo.partida_servicio_receta AS ps JOIN dbo.receta AS r ON r.id_receta = ps.id_receta JOIN dbo.cita AS c ON c.id_cita = r.id_cita
          WHERE c.id_paciente = @id_paciente AND r.estado = 'issued') AS l
    ORDER BY l.rid DESC, l.kind, l.lineNumber;

    -- (6) servicios comprados, con el resumen del resultado si ya hay uno xd
    IF @conjunto IS NULL OR @conjunto = 6
    SELECT rs.folio AS reservationFolio, ss.id_solicitud_servicio AS serviceRequestId, ss.nombre_servicio_congelado AS serviceName,
           ss.nombre_laboratorio_congelado AS laboratory, ss.precio_unitario AS unitPrice, ss.cantidad AS quantity, ss.fecha_inicio_programado AS scheduledAt,
           ss.estado_cumplimiento AS fulfillment, res.resumen_resultado AS resultSummary
    FROM dbo.reserva_servicio AS rs
    JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = rs.id_reserva_servicio
    OUTER APPLY (SELECT TOP (1) r.resumen_resultado FROM dbo.resultado_servicio AS r WHERE r.id_solicitud_servicio = ss.id_solicitud_servicio
                 ORDER BY r.id_resultado_servicio DESC) AS res
    WHERE rs.id_paciente = @id_paciente
    ORDER BY ss.fecha_inicio_programado DESC, ss.id_solicitud_servicio DESC;

    -- (7) pagos en linea de consultas y de servicios, y reembolsos de consultas xd
    IF @conjunto IS NULL OR @conjunto = 7
    SELECT m.kind, m.reference, m.amount, m.occurredAt, m.[status]
    FROM (SELECT CAST('consultation_payment' AS varchar(24)) AS kind, c.folio AS reference, p.monto AS amount, p.fecha_pago_proveedor AS occurredAt,
                 CAST('paid' AS varchar(12)) AS [status]
          FROM dbo.pago_en_linea AS p JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = p.id_linea_captura JOIN dbo.cita AS c ON c.id_cita = lc.id_cita
          WHERE c.id_paciente = @id_paciente
          UNION ALL
          SELECT 'service_payment', rs.folio, p.monto, p.fecha_pago_proveedor, 'paid'
          FROM dbo.pago_en_linea AS p JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = p.id_reserva_servicio
          WHERE rs.id_paciente = @id_paciente
          UNION ALL
          SELECT 'refund', c.folio, sr.monto, ISNULL(sr.fecha_ejecucion, sr.fecha_solicitud), sr.estado
          FROM dbo.solicitud_reembolso AS sr JOIN dbo.cita AS c ON c.id_cita = sr.id_cita
          WHERE c.id_paciente = @id_paciente) AS m
    ORDER BY m.occurredAt DESC, m.kind;

    -- (8) ventas finalizadas; una venta cobrada es final y entra completa (D-119 punto 2) xd
    IF @conjunto IS NULL OR @conjunto = 8
    SELECT v.folio_recibo AS folio, v.fecha_finalizacion AS soldAt, cj.identificador_institucional AS cashierId, v.monto_total AS total
    FROM dbo.venta AS v JOIN dbo.cuenta_usuario AS cj ON cj.id_cuenta_usuario = v.id_cuenta_cajero
    WHERE v.id_paciente = @id_paciente AND v.estado = 'finalized'
    ORDER BY v.fecha_finalizacion DESC, v.id_venta DESC;
END;
GO

-- Pago derivado de una solicitud (seccion 2.1 de la nota de D-94; unica fuente del dato): pagada si su reserva tiene un pago en linea o si una linea de xd
-- una venta finalizada la cobra; una venta finalizada es final y no se anula (D-119 punto 2). Siempre devuelve una fila; canal_pago es online, xd
-- cashier o nulo xd
CREATE OR ALTER FUNCTION dbo.fn_pago_solicitud (@id_solicitud_servicio int)
RETURNS TABLE
AS
RETURN
SELECT CAST(CASE WHEN pl.fecha_verificacion IS NOT NULL OR vt.id_venta IS NOT NULL THEN 1 ELSE 0 END AS bit) AS pagada,
       CAST(CASE WHEN pl.fecha_verificacion IS NOT NULL THEN 'online' WHEN vt.id_venta IS NOT NULL THEN 'cashier' END AS varchar(10)) AS canal_pago,
       CASE WHEN pl.fecha_verificacion IS NULL THEN vt.id_venta END AS id_venta,
       COALESCE(pl.fecha_verificacion, vt.fecha_finalizacion) AS fecha_pago
FROM (SELECT 1 AS uno) AS d
OUTER APPLY (SELECT TOP (1) p.fecha_verificacion
             FROM dbo.solicitud_servicio AS ss
             JOIN dbo.pago_en_linea AS p ON p.id_reserva_servicio = ss.id_reserva_servicio
             WHERE ss.id_solicitud_servicio = @id_solicitud_servicio) AS pl
OUTER APPLY (SELECT TOP (1) v.id_venta, v.fecha_finalizacion
             FROM dbo.linea_venta AS lv
             JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
             WHERE lv.id_solicitud_servicio = @id_solicitud_servicio
             ORDER BY v.fecha_finalizacion, v.id_venta) AS vt;
GO

-- P3: venta de caja (D-94 puntos 1, 3 y 5; D-119 puntos 1 a 3; D-144). Clases de linea en @lineas: medicamento {idMedicamento, cantidad} y cobro xd
-- {idSolicitudServicio} de una compra que registro recepcion, en estado Pendiente de cobro. El cajero no agrega servicios (D-119 punto 1) y la caja xd
-- cobra a cualquier hora (D-83, D-128). Una venta con receta del hospital es del paciente de la receta (D-119 punto 3; RN-31): sin comprador se xd
-- deriva de la receta, con otro comprador se rechaza con 51260. El resultado es una fila de vw_recibos_caja mas alreadyCollected; las lineas de xd
-- servicio se leen en vw_lineas_recibo_caja (031) xd
CREATE OR ALTER PROCEDURE dbo.usp_cobrar_venta_con_referencia
    @id_cuenta_cajero int,
    @token_cobro varchar(8000),
    @id_paciente int = NULL,
    @id_cliente_sin_cuenta int = NULL,
    @nombre_cliente nvarchar(4000) = NULL,
    @lineas nvarchar(max),
    @total_esperado decimal(12,2),
    @origen_receta varchar(8000) = NULL,
    @folio_receta varchar(8000) = NULL,
    @receta_confirmada bit = 0,
    @registro_antibiotico_anotado bit = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LOCK_TIMEOUT 5000;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n int, @rc int, @id int, @id_venta int, @ref datetime2(3), @total decimal(38,2), @numero int, @folio varchar(20), @id_receta int, @id_paciente_receta int;
    DECLARE @recurso nvarchar(255), @requiere bit, @antibiotico bit, @cant int, @num_error int;
    DECLARE @mismo bit, @v_origen varchar(10), @v_folio varchar(20), @v_reg bit, @hay_verif bit = 0;
    DECLARE @m_nombre nvarchar(120), @m_precio decimal(12,2), @m_existencia int, @m_req bit, @m_anti bit, @m_activo bit;
    DECLARE @hay_serv bit = 0;
    DECLARE @crudo TABLE (ordinal int NOT NULL, llave nvarchar(100) COLLATE Latin1_General_BIN2 NOT NULL, tipo int NOT NULL, largo int NOT NULL, valor nvarchar(20) NULL);
    DECLARE @clase TABLE (ordinal int NOT NULL PRIMARY KEY, clase varchar(6) NOT NULL);
    DECLARE @pares TABLE (ordinal int NOT NULL PRIMARY KEY, id_medicamento int NOT NULL, cantidad int NOT NULL);
    DECLARE @lin TABLE (id_medicamento int NOT NULL PRIMARY KEY, ordinal int NOT NULL, cantidad int NOT NULL, nombre nvarchar(120) NULL,
                        precio_unitario decimal(12,2) NULL, existencia int NULL, requiere_receta bit NULL, es_antibiotico bit NULL);
    DECLARE @nuevas TABLE (id_linea_venta int NOT NULL, id_medicamento int NOT NULL, cantidad int NOT NULL);
    -- Cobros de solicitudes existentes (compras Pendiente de cobro que registro recepcion) xd
    DECLARE @cob TABLE (id_solicitud int NOT NULL PRIMARY KEY, ordinal int NOT NULL, existe bit NOT NULL DEFAULT 0, estado varchar(18) NULL,
                        inicio datetime2(3) NULL, precio decimal(12,2) NULL, cantidad int NULL, id_servicio int NULL, id_paciente int NULL, id_cliente int NULL,
                        pagada bit NULL);
    BEGIN TRY
        -- ---- Paso 1: forma de los datos, antes de cualquier transaccion ---- xd
        IF @id_cuenta_cajero IS NULL OR @token_cobro IS NULL THROW 51009, N'Faltan datos obligatorios del cobro.', 1;
        IF @total_esperado IS NULL OR @total_esperado <= 0 THROW 51009, N'Falta el total que mostró la pantalla.', 1;
        IF LEN(@token_cobro) > 40 THROW 51009, N'El token de cobro admite hasta 40 caracteres.', 1;
        IF @token_cobro = '' OR @token_cobro COLLATE Latin1_General_BIN2 LIKE '%[^-A-Za-z0-9_]%'
            THROW 51009, N'El token de cobro debe tener de 1 a 40 letras, dígitos, guion o guion bajo.', 1;
        SET @nombre_cliente = dbo.fn_texto_limpio(@nombre_cliente);
        IF @nombre_cliente = N'' SET @nombre_cliente = NULL;
        IF LEN(@nombre_cliente) > 150 THROW 51009, N'El nombre del comprador admite hasta 150 caracteres.', 1;
        -- D-119 punto 3: solo una venta con receta del hospital puede llegar sin comprador; entonces se deriva de la receta (mas abajo) xd
        IF CASE WHEN @id_paciente IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN @id_cliente_sin_cuenta IS NOT NULL THEN 1 ELSE 0 END
           + CASE WHEN @nombre_cliente IS NOT NULL THEN 1 ELSE 0 END <> 1
           AND NOT (@id_paciente IS NULL AND @id_cliente_sin_cuenta IS NULL AND @nombre_cliente IS NULL AND ISNULL(@origen_receta, '') COLLATE Latin1_General_BIN2 = 'hospital')
            THROW 51009, N'La venta necesita exactamente un comprador.', 1;

        IF @lineas IS NULL OR ISJSON(@lineas) = 0 THROW 51009, N'Las líneas de la venta no son un arreglo JSON válido.', 1;
        IF SUBSTRING(@lineas, PATINDEX(N'%[^ ' + NCHAR(9) + NCHAR(10) + NCHAR(13) + N']%', @lineas), 1) <> N'['
            THROW 51009, N'Las líneas de la venta deben ser un arreglo.', 1;
        SELECT @n = COUNT(*) FROM OPENJSON(@lineas);
        IF @n = 0 OR @n > 50 THROW 51009, N'La venta lleva de 1 a 50 líneas.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@lineas) WHERE [type] <> 5) THROW 51009, N'Cada línea de la venta debe ser un objeto.', 1;
        INSERT INTO @crudo (ordinal, llave, tipo, largo, valor)
        SELECT CAST(e.[key] AS int), LEFT(k.[key], 100), k.[type], ISNULL(LEN(k.[value]), 0), LEFT(k.[value], 20)
        FROM OPENJSON(@lineas) AS e CROSS APPLY OPENJSON(e.[value]) AS k;
        -- Cada objeto pertenece a una sola clase con sus llaves exactas, cada llave una vez; cualquier otra combinacion (por ejemplo idMedicamento con xd
        -- una llave de servicio, o un objeto con idServicio) se rechaza como en 012 (SPEC-015 CA-16) xd
        INSERT INTO @clase (ordinal, clase)
        SELECT c.ordinal,
               CASE WHEN COUNT(*) = 2 AND SUM(CASE WHEN c.llave = N'idMedicamento' THEN 1 ELSE 0 END) = 1 AND SUM(CASE WHEN c.llave = N'cantidad' THEN 1 ELSE 0 END) = 1 THEN 'med'
                    WHEN COUNT(*) = 1 AND SUM(CASE WHEN c.llave = N'idSolicitudServicio' THEN 1 ELSE 0 END) = 1 THEN 'cobro'
                    ELSE 'x' END
        FROM @crudo AS c GROUP BY c.ordinal;
        IF (SELECT COUNT(*) FROM @clase WHERE clase <> 'x') <> @n
            THROW 51009, N'Cada línea lleva solo idMedicamento y cantidad, o solo idSolicitudServicio.', 1;
        IF EXISTS (SELECT 1 FROM @crudo WHERE tipo <> 2 OR largo = 0 OR largo > 10 OR valor COLLATE Latin1_General_BIN2 LIKE N'%[^0-9]%' OR TRY_CONVERT(int, valor) IS NULL)
            THROW 51009, N'El medicamento y la cantidad deben ser números enteros.', 1;
        INSERT INTO @pares (ordinal, id_medicamento, cantidad)
        SELECT a.ordinal, TRY_CONVERT(int, a.valor), TRY_CONVERT(int, b.valor)
        FROM @crudo AS a JOIN @crudo AS b ON b.ordinal = a.ordinal AND b.llave = N'cantidad'
        WHERE a.llave = N'idMedicamento';
        IF EXISTS (SELECT 1 FROM @pares WHERE id_medicamento < 1 OR cantidad < 1) THROW 51009, N'El medicamento y la cantidad deben ser enteros positivos.', 1;
        IF EXISTS (SELECT 1 FROM @pares GROUP BY id_medicamento HAVING COUNT(*) > 1) THROW 51009, N'Un medicamento no puede repetirse en la venta.', 1;
        INSERT INTO @lin (id_medicamento, ordinal, cantidad) SELECT id_medicamento, ordinal, cantidad FROM @pares;

        IF EXISTS (SELECT 1 FROM @crudo WHERE llave = N'idSolicitudServicio' GROUP BY TRY_CONVERT(int, valor) HAVING COUNT(*) > 1)
            THROW 51009, N'Una solicitud de servicio no puede repetirse en la venta.', 1;
        INSERT INTO @cob (id_solicitud, ordinal)
        SELECT TRY_CONVERT(int, c.valor), c.ordinal FROM @crudo AS c WHERE c.llave = N'idSolicitudServicio';
        IF EXISTS (SELECT 1 FROM @cob WHERE id_solicitud < 1) THROW 51009, N'La solicitud de servicio debe ser un entero positivo.', 1;
        IF EXISTS (SELECT 1 FROM @cob) SET @hay_serv = 1;
        -- RN-16 y H9: un comprador que solo da su nombre no compra servicios (la reserva exige paciente o cliente sin cuenta) xd
        IF @hay_serv = 1 AND @nombre_cliente IS NOT NULL
            THROW 51124, N'Para cobrar servicios el comprador debe ser un paciente o un cliente sin cuenta registrado.', 1;

        SET @receta_confirmada = ISNULL(@receta_confirmada, 0);
        SET @folio_receta = NULLIF(dbo.fn_texto_limpio(@folio_receta), N'');
        IF LEN(@folio_receta) > 20 THROW 51009, N'El folio de la receta admite hasta 20 caracteres.', 1;
        IF @origen_receta IS NOT NULL AND @origen_receta COLLATE Latin1_General_BIN2 NOT IN ('hospital', 'external') THROW 51031, N'El origen de la receta no es válido.', 1;
        IF @origen_receta = 'hospital' AND @folio_receta IS NULL THROW 51031, N'Falta el folio de la receta del hospital.', 1;
        IF @origen_receta = 'external' AND @folio_receta IS NOT NULL THROW 51031, N'Una receta externa no lleva folio del hospital.', 1;
        IF @origen_receta IS NULL AND (@folio_receta IS NOT NULL OR @registro_antibiotico_anotado IS NOT NULL)
            THROW 51031, N'Los datos de la verificación llegaron sin el origen de la receta.', 1;
        -- D-119 punto 3: sin comprador, la venta con receta del hospital queda a nombre del paciente de la receta (si es menor, del menor); la existencia xd
        -- y el estado de la receta se vuelven a comprobar en el paso 9 xd
        IF @id_paciente IS NULL AND @id_cliente_sin_cuenta IS NULL AND @nombre_cliente IS NULL
        BEGIN
            SELECT @id_paciente = ci.id_paciente FROM dbo.receta AS re JOIN dbo.cita AS ci ON ci.id_cita = re.id_cita
            WHERE re.folio = @folio_receta AND re.estado = 'issued';
            IF @id_paciente IS NULL THROW 51032, N'La receta del hospital no existe o no está emitida.', 1;
        END;

        -- ---- Paso 2: la cuenta debe ser un cajero activo ---- xd
        IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_cajero AND cu.activo = 1 AND r.codigo = 'cashier')
            THROW 51037, N'La cuenta del cajero de la demostración no está disponible.', 1;

        -- ---- Pasos 3 y 4: transaccion y candado L1 del token ---- xd
        IF @propia = 1 BEGIN TRANSACTION;
        SET @recurso = N'venta_token_' + @token_cobro;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'El cobro está ocupado; intente de nuevo.', 1;

        -- ---- Paso 5: el token ya cobrado devuelve el recibo original o se rechaza si la venta es otra (H2: tambien compara los servicios) ---- xd
        SELECT @id_venta = v.id_venta FROM dbo.venta AS v WHERE v.token_cobro = @token_cobro AND v.token_cobro IS NOT NULL;
        IF @id_venta IS NOT NULL
        BEGIN
            SELECT @mismo = CASE WHEN v.id_cuenta_cajero = @id_cuenta_cajero
                                  AND ISNULL(v.id_paciente, -1) = ISNULL(@id_paciente, -1)
                                  AND ISNULL(v.id_cliente_sin_cuenta, -1) = ISNULL(@id_cliente_sin_cuenta, -1)
                                  AND ISNULL(v.nombre_cliente COLLATE Latin1_General_BIN2, N'') = ISNULL(@nombre_cliente COLLATE Latin1_General_BIN2, N'')
                                 THEN 1 ELSE 0 END
            FROM dbo.venta AS v WHERE v.id_venta = @id_venta;
            IF @mismo = 1 AND (EXISTS (SELECT lv.id_medicamento, lv.cantidad FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta AND lv.id_medicamento IS NOT NULL
                                       EXCEPT SELECT l.id_medicamento, l.cantidad FROM @lin AS l)
                               OR EXISTS (SELECT l.id_medicamento, l.cantidad FROM @lin AS l
                                          EXCEPT SELECT lv.id_medicamento, lv.cantidad FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta AND lv.id_medicamento IS NOT NULL))
                SET @mismo = 0;
            -- Servicios cobrados: las solicitudes de la venta y las de @cob, en los dos sentidos xd
            IF @mismo = 1 AND (EXISTS (SELECT lv.id_solicitud_servicio FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta AND lv.id_solicitud_servicio IS NOT NULL
                                       EXCEPT SELECT c.id_solicitud FROM @cob AS c)
                               OR EXISTS (SELECT c.id_solicitud FROM @cob AS c
                                          EXCEPT SELECT lv.id_solicitud_servicio FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta AND lv.id_solicitud_servicio IS NOT NULL))
                SET @mismo = 0;
            SELECT @hay_verif = 1, @v_origen = x.origen_receta, @v_folio = r.folio, @v_reg = x.registro_antibiotico_anotado
            FROM dbo.verificacion_receta_venta AS x LEFT JOIN dbo.receta AS r ON r.id_receta = x.id_receta
            WHERE x.id_venta = @id_venta;
            IF @mismo = 1 AND NOT ((@hay_verif = 0 AND @origen_receta IS NULL)
                                   OR (@hay_verif = 1 AND ISNULL(@origen_receta, '') = @v_origen AND ISNULL(@folio_receta, '') = ISNULL(@v_folio, '')
                                       AND ISNULL(CAST(@registro_antibiotico_anotado AS int), -1) = ISNULL(CAST(@v_reg AS int), -1)))
                SET @mismo = 0;
            IF @mismo = 0 THROW 51034, N'El token de cobro ya se usó en otra venta.', 1;
            IF @propia = 1 COMMIT TRANSACTION;
            SELECT r.*, CAST(1 AS bit) AS alreadyCollected FROM dbo.vw_recibos_caja AS r WHERE r.saleId = @id_venta;
            RETURN;
        END;

        -- ---- Paso 5b (solo con lineas de servicio): agenda y cada solicitud en orden ascendente ---- xd
        IF @hay_serv = 1
        BEGIN
            EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada; intente de nuevo.', 1;
            SELECT @id = MIN(id_solicitud) FROM @cob;
            WHILE @id IS NOT NULL
            BEGIN
                SET @recurso = N'solicitud_servicio_' + CAST(@id AS nvarchar(20));
                EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
                IF @rc < 0 THROW 51010, N'La solicitud está ocupada; intente de nuevo.', 1;
                UPDATE c SET existe = 1, estado = ss.estado_cumplimiento, inicio = ss.fecha_inicio_programado, precio = ss.precio_unitario, cantidad = ss.cantidad,
                             id_servicio = ss.id_servicio, id_paciente = rs.id_paciente, id_cliente = rs.id_cliente_sin_cuenta
                FROM @cob AS c
                JOIN dbo.solicitud_servicio AS ss WITH (UPDLOCK, HOLDLOCK) ON ss.id_solicitud_servicio = c.id_solicitud
                JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                WHERE c.id_solicitud = @id;
                UPDATE c SET pagada = p.pagada FROM @cob AS c CROSS APPLY dbo.fn_pago_solicitud(c.id_solicitud) AS p WHERE c.id_solicitud = @id;
                SELECT @id = MIN(id_solicitud) FROM @cob WHERE id_solicitud > @id;
            END;
        END;

        -- ---- Paso 6: candado L2 sobre los medicamentos, en orden de id, un renglon por busqueda de llave ---- xd
        SELECT @id = MIN(id_medicamento) FROM @lin;
        WHILE @id IS NOT NULL
        BEGIN
            SET @m_nombre = NULL; SET @m_precio = NULL; SET @m_existencia = NULL; SET @m_req = NULL; SET @m_anti = NULL; SET @m_activo = NULL;
            SELECT @m_nombre = m.nombre, @m_precio = m.precio_unitario, @m_existencia = m.existencia, @m_req = m.requiere_receta, @m_anti = m.es_antibiotico, @m_activo = m.activo
            FROM dbo.medicamento AS m WITH (UPDLOCK, HOLDLOCK) WHERE m.id_medicamento = @id;
            IF @m_activo IS NULL OR @m_activo = 0 THROW 51033, N'El medicamento no existe o está inactivo.', 1;
            UPDATE @lin SET nombre = @m_nombre, precio_unitario = @m_precio, existencia = @m_existencia, requiere_receta = @m_req, es_antibiotico = @m_anti
            WHERE id_medicamento = @id;
            SELECT @id = MIN(id_medicamento) FROM @lin WHERE id_medicamento > @id;
        END;

        -- ---- Paso 7: reloj ---- xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- ---- Paso 8: reglas de la verificacion segun lo que se vende ---- xd
        SELECT @requiere = CASE WHEN EXISTS (SELECT 1 FROM @lin WHERE requiere_receta = 1) THEN 1 ELSE 0 END,
               @antibiotico = CASE WHEN EXISTS (SELECT 1 FROM @lin WHERE es_antibiotico = 1) THEN 1 ELSE 0 END;
        IF @requiere = 1 AND (@origen_receta IS NULL OR @receta_confirmada <> 1)
            THROW 51031, N'La venta incluye medicamentos con receta: falta la verificación confirmada.', 1;
        IF @origen_receta IS NOT NULL AND @receta_confirmada <> 1 THROW 51031, N'La verificación de la receta no está confirmada.', 1;
        IF @antibiotico = 1 AND ISNULL(@registro_antibiotico_anotado, 0) <> 1
            THROW 51031, N'La venta incluye un antibiótico: falta la anotación en el registro de antibióticos.', 1;
        IF @antibiotico = 0 AND @registro_antibiotico_anotado IS NOT NULL
            THROW 51031, N'La venta no incluye antibióticos: no se aceptan datos de antibiótico.', 1;

        -- ---- Paso 9: receta del hospital ---- xd
        IF @origen_receta = 'hospital'
        BEGIN
            SELECT @id_receta = r.id_receta FROM dbo.receta AS r WHERE r.folio = @folio_receta AND r.estado = 'issued';
            IF @id_receta IS NULL THROW 51032, N'La receta del hospital no existe o no está emitida.', 1;
            -- D-119 punto 3: la venta con receta del hospital es del paciente de la receta; si es menor, del menor (compra el tutor). Rechaza a otro xd
            -- paciente, a un cliente sin cuenta y a un comprador solo con nombre; va antes del paso 10 xd
            SELECT @id_paciente_receta = ci.id_paciente FROM dbo.receta AS re JOIN dbo.cita AS ci ON ci.id_cita = re.id_cita WHERE re.id_receta = @id_receta;
            IF @id_paciente IS NULL OR @id_paciente <> @id_paciente_receta
                THROW 51260, N'La venta con receta del hospital se registra a nombre del paciente de la receta: deje el comprador vacío o elija a ese paciente.', 1;
        END;

        -- ---- Paso 10: comprador ---- xd
        IF @id_paciente IS NOT NULL
        BEGIN
            SET @n = NULL;
            SELECT @n = CAST(p.activo AS int) FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
            IF @n IS NULL THROW 51038, N'El comprador no existe.', 1;
            IF @n = 0 THROW 51007, N'El paciente no está activo.', 1;
        END
        ELSE IF @id_cliente_sin_cuenta IS NOT NULL
            IF NOT EXISTS (SELECT 1 FROM dbo.cliente_sin_cuenta AS c WHERE c.id_cliente_sin_cuenta = @id_cliente_sin_cuenta)
                THROW 51038, N'El comprador no existe.', 1;

        -- ---- Paso 10c: solicitudes que se cobran ---- xd
        IF EXISTS (SELECT 1 FROM @cob WHERE existe = 0) THROW 51125, N'La solicitud de servicio no existe.', 1;
        IF EXISTS (SELECT 1 FROM @cob WHERE ISNULL(id_paciente, -1) <> ISNULL(@id_paciente, -1) OR ISNULL(id_cliente, -1) <> ISNULL(@id_cliente_sin_cuenta, -1))
            THROW 51124, N'El comprador de la venta no es la persona de la compra del servicio.', 1;
        -- RN-33: un servicio pagado (en linea o en otra venta) nunca se cobra otra vez xd
        IF EXISTS (SELECT 1 FROM @cob WHERE pagada = 1) THROW 51123, N'El servicio ya está pagado.', 1;
        -- D-119 punto 1 y D-144: la caja solo cobra compras Pendiente de cobro que registro recepcion xd
        IF EXISTS (SELECT 1 FROM @cob WHERE estado <> 'pending_collection') THROW 51123, N'Solo se cobran compras Pendiente de cobro.', 1;
        -- D-94 punto 5 y D-109: una compra Pendiente de cobro no se cobra despues de su inicio + 15 min (inclusivo en s+15); recepcion la reprograma xd
        IF EXISTS (SELECT 1 FROM @cob WHERE estado = 'pending_collection' AND @ref > DATEADD(minute, 15, inicio))
            THROW 51121, N'El cobro venció: pase a recepción para reservar un horario nuevo.', 1;

        -- ---- Paso 11: existencias, total y total mostrado, todo antes de escribir ---- xd
        IF EXISTS (SELECT 1 FROM @lin WHERE cantidad > existencia) THROW 51030, N'Existencias insuficientes para una de las líneas.', 1;
        SELECT @total = ISNULL((SELECT SUM(CAST(cantidad AS decimal(38,2)) * precio_unitario) FROM @lin), 0)
                      + ISNULL((SELECT SUM(CAST(cantidad AS decimal(38,2)) * precio) FROM @cob), 0);
        IF @total > 9999999999.99 THROW 51009, N'El total de la venta excede el máximo permitido.', 1;
        IF @total <> @total_esperado THROW 51028, N'El total cambió respecto del que mostró la pantalla; no se cobró nada.', 1;

        -- ---- Paso 12: folio del recibo ---- xd
        SET @numero = NEXT VALUE FOR dbo.seq_folio_recibo_venta;
        IF @numero > 999999 THROW 50006, N'La secuencia de folios de recibo pasó de 999999.', 1;
        SET @folio = 'VTA-' + CAST(YEAR(dbo.fn_hora_local(@ref)) AS char(4)) + '-' + RIGHT('000000' + CAST(@numero AS varchar(10)), 6);

        -- ---- Paso 13: escrituras; ninguna lee venta, linea_venta ni medicamento de vuelta ---- xd
        INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_paciente, id_cliente_sin_cuenta, nombre_cliente, estado, monto_total, fecha_finalizacion, fecha_creacion, token_cobro)
        VALUES (@folio, @id_cuenta_cajero, @id_paciente, @id_cliente_sin_cuenta, @nombre_cliente, 'finalized', CAST(@total AS decimal(12,2)), @ref, @ref, @token_cobro);
        SET @id_venta = SCOPE_IDENTITY();

        -- El numero de linea sigue el orden del arreglo; en una venta solo de medicamentos es el mismo de 012 xd
        INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
        OUTPUT inserted.id_linea_venta, inserted.id_medicamento, inserted.cantidad INTO @nuevas (id_linea_venta, id_medicamento, cantidad)
        SELECT @id_venta, ROW_NUMBER() OVER (ORDER BY l.ordinal), l.id_medicamento, NULL, NULL, l.cantidad, l.precio_unitario FROM @lin AS l
        WHERE @hay_serv = 0;
        IF @hay_serv = 1
            INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
            OUTPUT inserted.id_linea_venta, inserted.id_medicamento, inserted.cantidad INTO @nuevas (id_linea_venta, id_medicamento, cantidad)
            SELECT @id_venta, l.ordinal + 1, l.id_medicamento, NULL, NULL, l.cantidad, l.precio_unitario FROM @lin AS l;

        IF @origen_receta IS NOT NULL
            INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_receta, id_cuenta_verifica, fecha_verificacion,
                                                       registro_antibiotico_anotado)
            VALUES (@id_venta, @origen_receta, @id_receta, @id_cuenta_cajero, @ref, @registro_antibiotico_anotado);

        INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
        SELECT nv.id_medicamento, 'sale', -nv.cantidad, nv.id_linea_venta, NULL, 'account', @id_cuenta_cajero, @ref FROM @nuevas AS nv;

        SELECT @id = MIN(id_medicamento) FROM @lin;
        WHILE @id IS NOT NULL
        BEGIN
            SELECT @cant = cantidad FROM @lin WHERE id_medicamento = @id;
            UPDATE dbo.medicamento SET existencia = existencia - @cant WHERE id_medicamento = @id;
            SELECT @id = MIN(id_medicamento) FROM @lin WHERE id_medicamento > @id;
        END;

        IF @hay_serv = 1
        BEGIN
            -- Una linea por servicio, cantidad 1 y el precio congelado de la solicitud xd
            INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
            SELECT @id_venta, c.ordinal + 1, NULL, c.id_servicio, c.id_solicitud, c.cantidad, c.precio FROM @cob AS c;

            -- Pendiente de cobro pasa a Por realizar al cobrarse (D-94 punto 3; D-83: Por realizar lo pone el sistema al pagarse) xd
            UPDATE ss SET estado_cumplimiento = 'to_perform'
            FROM dbo.solicitud_servicio AS ss JOIN @cob AS c ON c.id_solicitud = ss.id_solicitud_servicio
            WHERE ss.estado_cumplimiento = 'pending_collection';

            -- Bitacora de pago por solicitud, actor cajero; el paso 10c ya garantiza que todas estaban Pendiente de cobro xd
            INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
            SELECT c.id_solicitud, 'payment', c.estado, 'to_perform', CONCAT(N'Cobrada en caja, recibo ', @folio), 'cashier', @id_cuenta_cajero, NULL, @ref
            FROM @cob AS c;
        END;

        -- ---- Paso 14: se confirma y solo entonces se lee el recibo ---- xd
        IF @propia = 1 COMMIT TRANSACTION;
        SELECT r.*, CAST(0 AS bit) AS alreadyCollected FROM dbo.vw_recibos_caja AS r WHERE r.saleId = @id_venta;
    END TRY
    BEGIN CATCH
        -- ---- Paso 15 ---- xd
        SET @num_error = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- 1222 espera de candado, 1205 interbloqueo (solo respaldo: el diseno no deja ciclos) y 2601 o 2627 token o folio repetido xd
        IF @num_error IN (1222, 1205, 2601, 2627) THROW 51010, N'El cobro está ocupado; intente de nuevo.', 1;
        THROW;
    END CATCH;
END;
GO

-- Cobro de una venta (UI-K01, UI-K03): resuelve el cajero por su identificador institucional (D-87) y llama al procedimiento interno xd
CREATE OR ALTER PROCEDURE dbo.usp_cobrar_venta
    @identificador_cajero varchar(20),
    @token_cobro varchar(8000),
    @id_paciente int = NULL,
    @id_cliente_sin_cuenta int = NULL,
    @nombre_cliente nvarchar(4000) = NULL,
    @lineas nvarchar(max),
    @total_esperado decimal(12,2),
    @origen_receta varchar(8000) = NULL,
    @folio_receta varchar(8000) = NULL,
    @receta_confirmada bit = 0,
    @registro_antibiotico_anotado bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_cajero @identificador = @identificador_cajero, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_cobrar_venta_con_referencia
        @id_cuenta_cajero = @cuenta, @token_cobro = @token_cobro, @id_paciente = @id_paciente, @id_cliente_sin_cuenta = @id_cliente_sin_cuenta,
        @nombre_cliente = @nombre_cliente, @lineas = @lineas, @total_esperado = @total_esperado, @origen_receta = @origen_receta,
        @folio_receta = @folio_receta, @receta_confirmada = @receta_confirmada, @registro_antibiotico_anotado = @registro_antibiotico_anotado,
        @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Retiros, en orden de dependencias xd
-- ============================================================ xd

-- Los procedimientos y las vistas de la cola de revision y de las anulaciones (D-119 puntos 2 y 5); la vista de la cola lee vw_revision_administrador, xd
-- por eso se quita antes xd
DROP PROCEDURE IF EXISTS dbo.usp_listar_cola_revision;
DROP VIEW IF EXISTS dbo.vw_admin_cola_revision;
DROP VIEW IF EXISTS dbo.vw_revision_administrador;
DROP PROCEDURE IF EXISTS dbo.usp_revisar_incidencia_venta;
DROP PROCEDURE IF EXISTS dbo.usp_decidir_anulacion_venta;
DROP PROCEDURE IF EXISTS dbo.usp_solicitar_anulacion_venta;
DROP PROCEDURE IF EXISTS dbo.usp_listar_anulaciones_caja;
GO

-- Las funciones y el disparador de la anulacion; fn_venta_anulada ya no la llama ningun modulo (R4 a R6) xd
DROP FUNCTION IF EXISTS dbo.fn_folio_anulacion;
DROP FUNCTION IF EXISTS dbo.fn_venta_anulada;
DROP TRIGGER IF EXISTS dbo.trg_solicitud_anulacion_venta_inmutable;
GO

-- Las dos tablas, con sus PK, FK, CHECK y DEFAULT; sus filas de la semilla se van con ellas. La guarda va en el mismo lote del DROP: un THROW fuera de xd
-- TRY termina el lote y la tabla no se toca xd
IF EXISTS (SELECT 1 FROM sys.foreign_keys AS fk
           WHERE fk.referenced_object_id IN (OBJECT_ID(N'dbo.solicitud_anulacion_venta'), OBJECT_ID(N'dbo.incidencia_venta'))
             AND fk.parent_object_id NOT IN (OBJECT_ID(N'dbo.solicitud_anulacion_venta'), OBJECT_ID(N'dbo.incidencia_venta')))
    THROW 51262, N'La migracion 035 se detiene: otra tabla apunta a solicitud_anulacion_venta o a incidencia_venta; quite esa llave antes de construir.', 1;
DROP TABLE IF EXISTS dbo.solicitud_anulacion_venta;
DROP TABLE IF EXISTS dbo.incidencia_venta;
GO

-- La verificacion de receta sin destino del documento ni bandera de vigencia y saldo; para un antibiotico solo queda la marca del registro (el CHECK xd
-- registro_marcado ya la cubre). Primero los CHECK que nombran las columnas, despues las columnas xd
ALTER TABLE dbo.verificacion_receta_venta DROP CONSTRAINT IF EXISTS ck_verificacion_receta_venta_antibiotico_completo;
ALTER TABLE dbo.verificacion_receta_venta DROP CONSTRAINT IF EXISTS ck_verificacion_receta_venta_accion_valida;
ALTER TABLE dbo.verificacion_receta_venta DROP CONSTRAINT IF EXISTS ck_verificacion_receta_venta_vigencia_marcada;
ALTER TABLE dbo.verificacion_receta_venta DROP COLUMN IF EXISTS accion_documento;
ALTER TABLE dbo.verificacion_receta_venta DROP COLUMN IF EXISTS vigencia_y_saldo_confirmados;
GO

-- El catalogo academico vende solo las fracciones IV a VI (D-119 punto 3). La guarda va primero y en el mismo lote: si hay una fraccion I a III, el xd
-- THROW termina el lote antes de quitar los CHECK y medicamento nunca queda sin ellos xd
IF EXISTS (SELECT 1 FROM dbo.medicamento WHERE clase_dispensacion IN ('I', 'II', 'III'))
    THROW 51261, N'La migracion 035 se detiene: hay medicamentos de fraccion I a III; corrija su origen antes de construir.', 1;
ALTER TABLE dbo.medicamento DROP CONSTRAINT IF EXISTS ck_medicamento_receta_segun_clase;
ALTER TABLE dbo.medicamento DROP CONSTRAINT IF EXISTS ck_medicamento_clase_valida;
ALTER TABLE dbo.medicamento WITH CHECK ADD CONSTRAINT ck_medicamento_clase_valida CHECK (clase_dispensacion IN ('IV', 'V', 'VI'));
ALTER TABLE dbo.medicamento WITH CHECK ADD CONSTRAINT ck_medicamento_receta_segun_clase
    CHECK ((requiere_receta = 1 AND clase_dispensacion = 'IV') OR (requiere_receta = 0 AND clase_dispensacion IN ('V', 'VI')));
GO

-- ============================================================ xd
-- Busqueda de cliente sin cuenta en caja por nombre o telefono (D-119 punto 1) xd
-- ============================================================ xd

-- UI-K02: la caja busca el registro que hizo recepcion por nombre o por telefono y ve sus compras Pendiente de cobro. Devuelve solo el identificador xd
-- y el nombre completo, como vw_busqueda_cliente_caja: el telefono solo filtra y nunca sale. @patron es un LIKE ya escapado con \ (nombre); xd
-- @digitos son solo digitos (4 a 15) y buscan dentro del telefono registrado; NULL no busca por telefono. Maximo 20 filas xd
CREATE OR ALTER FUNCTION dbo.fn_buscar_cliente_caja (@patron nvarchar(300), @digitos varchar(15))
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (20) v.customerId, v.fullName
    FROM dbo.vw_busqueda_cliente_caja AS v
    JOIN dbo.cliente_sin_cuenta AS c ON c.id_cliente_sin_cuenta = v.customerId
    WHERE v.fullName LIKE @patron ESCAPE '\'
       OR (@digitos IS NOT NULL AND LEN(@digitos) BETWEEN 4 AND 15 AND @digitos NOT LIKE '%[^0-9]%'
           AND c.telefono LIKE '%' + @digitos + '%')
    ORDER BY v.fullName, v.customerId
);
GO

-- ============================================================ xd
-- Permisos xd
-- ============================================================ xd

-- CREATE OR ALTER conserva los permisos y cada DROP se llevo los suyos; solo se repite el del envoltorio del cobro (igual que 012) xd
GRANT EXECUTE ON OBJECT::dbo.usp_cobrar_venta TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.fn_buscar_cliente_caja TO rol_portal_paciente;
GO

-- ============================================================ xd
-- Comprobacion final: nada de lo retirado sigue vivo; si algo queda, THROW 51263 xd
-- ============================================================ xd

DECLARE @quedan nvarchar(max) = N'';
-- Objetos retirados xd
SELECT @quedan += N' ' + x.nombre
FROM (VALUES (N'solicitud_anulacion_venta'), (N'incidencia_venta'), (N'trg_solicitud_anulacion_venta_inmutable'), (N'fn_folio_anulacion'),
             (N'usp_solicitar_anulacion_venta'), (N'usp_decidir_anulacion_venta'), (N'usp_listar_anulaciones_caja'), (N'vw_admin_cola_revision'),
             (N'usp_listar_cola_revision'), (N'usp_revisar_incidencia_venta'), (N'vw_revision_administrador'), (N'fn_venta_anulada')) AS x (nombre)
WHERE OBJECT_ID(N'dbo.' + x.nombre) IS NOT NULL;
-- Columnas retiradas xd
IF COL_LENGTH(N'dbo.verificacion_receta_venta', N'accion_documento') IS NOT NULL SET @quedan += N' verificacion_receta_venta.accion_documento';
IF COL_LENGTH(N'dbo.verificacion_receta_venta', N'vigencia_y_saldo_confirmados') IS NOT NULL SET @quedan += N' verificacion_receta_venta.vigencia_y_saldo_confirmados';
-- Ningun modulo de la base nombra lo retirado (cadena exacta: incidencia_servicio_sin_pagar no coincide con incidencia_venta) xd
SELECT @quedan += N' ' + o.name
FROM sys.sql_modules AS m JOIN sys.objects AS o ON o.object_id = m.object_id
WHERE m.definition LIKE N'%solicitud[_]anulacion[_]venta%' OR m.definition LIKE N'%incidencia[_]venta%' OR m.definition LIKE N'%fn[_]venta[_]anulada%'
   OR m.definition LIKE N'%fn[_]folio[_]anulacion%' OR m.definition LIKE N'%accion[_]documento%' OR m.definition LIKE N'%vigencia[_]y[_]saldo%'
   OR m.definition LIKE N'%vw[_]revision[_]administrador%' OR m.definition LIKE N'%vw[_]admin[_]cola[_]revision%';
-- El cobro de caja y su envoltorio ya no leen lo de servicios que se retira en 036 ni la regla de noche; se busca con el guion bajo escapado y sin xd
-- escapar, para atrapar tambien los comentarios (en LIKE el guion bajo es un comodin) xd
SELECT @quedan += N' ' + o.name
FROM sys.sql_modules AS m JOIN sys.objects AS o ON o.object_id = m.object_id
WHERE o.name IN (N'usp_cobrar_venta_con_referencia', N'usp_cobrar_venta')
  AND (m.definition LIKE N'%incidencia[_]servicio[_]sin[_]pagar%' OR m.definition LIKE N'%se[_]paga[_]antes%' OR m.definition LIKE N'%es[_]personalizado%'
       OR m.definition LIKE N'%descripcion[_]personalizada%' OR m.definition LIKE N'%motivo[_]personalizado%' OR m.definition LIKE N'%caja[_]vende[_]servicios%'
       OR m.definition LIKE N'%fn[_]turno[_]de[_]instante%'
       OR m.definition LIKE N'%incidencia_servicio_sin_pagar%' OR m.definition LIKE N'%se_paga_antes%' OR m.definition LIKE N'%es_personalizado%'
       OR m.definition LIKE N'%descripcion_personalizada%' OR m.definition LIKE N'%motivo_personalizado%' OR m.definition LIKE N'%caja_vende_servicios%'
       OR m.definition LIKE N'%fn_turno_de_instante%');
IF @quedan <> N'' THROW 51263, N'La migracion 035 termino pero lo retirado sigue vivo; revise la comprobacion final.', 1;
GO
