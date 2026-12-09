/*
  025_revision_final.sql xd
  Arreglos de la revision final del proyecto (SPEC-009, SPEC-011 y SPEC-005). No edita las migraciones 001-024: todo es CREATE OR ALTER, GRANT y REVOKE
  idempotentes, asi que se puede correr dos veces. No abre errores nuevos. Depende de 009, 012, 013, 015, 016, 017 y 020. xd
  1) Retira de rol_portal_paciente lo concedido en 016 a funciones que el dueno recorto y que ninguna ruta usa: la autoalta (usp_registrar_paciente_con_cuenta, que
     ademas dejaba enumerar CURP por sus errores distintos), el alta de paciente por recepcion, el alta de tecnico y vw_pacientes_recepcion. Los procedimientos
     siguen existiendo y los llama dbo en las pruebas; vw_personal_recepcion y usp_registrar_empleado se quedan. xd
  2) usp_vista_previa_cancelacion: el interno recibe la cuenta de la sesion y aplica la regla de usp_cancelar_cita_con_referencia (la propia cuenta o, solo por
     un menor, la del tutor activo); el envoltorio de 015 se la pasa. El tutor de un adulto con cuenta propia ve cancelable = 0, no 1 y luego 51021. xd
  4) D-117: usp_listar_bitacora_citas_paciente y vw_doctor_bitacora_citas (020); 5) D-118: fn_ticket_paciente, fn_total_ticket_paciente, usp_ticket_paciente y fn_venta_anulada.
  3) fn_consultas_doctor: una cita sin pagar (estado 1) sale not_applicable, no not_started, porque no hay consulta que iniciar. xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- 1) Concesiones de lo recortado xd
-- ============================================================ xd
REVOKE EXECUTE ON OBJECT::dbo.usp_registrar_paciente_con_cuenta FROM rol_portal_paciente;
REVOKE EXECUTE ON OBJECT::dbo.usp_registrar_paciente_recepcion FROM rol_portal_paciente;
REVOKE EXECUTE ON OBJECT::dbo.usp_registrar_tecnico FROM rol_portal_paciente;
REVOKE SELECT ON OBJECT::dbo.vw_pacientes_recepcion FROM rol_portal_paciente;
GO

-- ============================================================ xd
-- 2) Vista previa de la cancelacion con la cuenta de la sesion xd
-- ============================================================ xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @fecha_referencia datetime2(3) = NULL,
    @conjunto tinyint = NULL,
    @id_cuenta_actor int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    DECLARE @id_cita int, @id_pac_cita int, @estado_bd tinyint, @estado tinyint, @inicio datetime2(3), @politica smallint, @limite datetime2(3);
    DECLARE @pagado decimal(12,2) = 0, @cancelable bit, @motivo nvarchar(120), @porcentaje decimal(5,2);
    DECLARE @hay_pago bit = 0, @cuenta int, @cta_paciente int, @cta_tutor int, @es_menor bit;

    IF @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan datos obligatorios para la vista previa de la cancelación.', 1;
    SELECT @id_cita = c.id_cita, @id_pac_cita = c.id_paciente, @estado_bd = c.id_estado_cita, @inicio = c.fecha_inicio,
           @politica = c.id_politica_cancelacion, @limite = c.fecha_limite_pago
    FROM dbo.cita AS c WHERE c.folio = @folio;
    -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
    IF @id_cita IS NULL OR @id_pac_cita <> @id_paciente THROW 51019, N'La cita no existe para este paciente.', 1;

    -- Estado efectivo: una cita en estado 1 con el plazo vencido ya es de estado 3 (D-24, D-89), aunque el barrido aun no la haya vencido xd
    -- y, con D-91, una cita en estado 2 pasada de inicio + 15 minutos sin llegada ni receta ya es de estado 7 xd
    SELECT @estado = ef.id_estado FROM dbo.fn_estado_efectivo_cita(@id_cita, @estado_bd, @limite, @inicio, @ref) AS ef;
    SET @cancelable = CASE WHEN @estado IN (1, 2) AND @ref < @inicio THEN 1 ELSE 0 END;
    SET @motivo = CASE
        WHEN @cancelable = 1 THEN NULL
        WHEN @estado = 3 THEN N'La cita venció por falta de pago.'
        WHEN @estado = 4 THEN N'La cita ya fue cancelada.'
        WHEN @estado = 5 THEN N'La cita fue cancelada por el doctor.'
        WHEN @estado = 6 THEN N'La cita ya fue atendida.'
        WHEN @estado = 7 THEN N'La cita ya pasó y el paciente no acudió.'
        WHEN @estado = 8 THEN N'La atención de la cita quedó incompleta.'
        ELSE N'La cita ya comenzó' END;
    -- Sin una cuenta autorizada (propia o de tutor activo) la cancelacion fallaria, asi que no se ofrece xd
    IF @cancelable = 1
    BEGIN
        IF @id_cuenta_actor IS NULL
            SELECT @cuenta = f.id_cuenta_usuario FROM dbo.fn_cuenta_cancelacion_paciente(@id_pac_cita, @ref) AS f;
        ELSE
        BEGIN
            -- Con la cuenta de la sesion (015) se aplica la misma regla que usp_cancelar_cita_con_referencia: la propia cuenta del paciente o, solo por un
            -- menor, la del tutor activo. El tutor de un adulto con cuenta propia ya no ve cancelable = 1 (revision final) xd
            SELECT @cta_paciente = p.id_cuenta_usuario,
                   @es_menor = CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18 THEN 1 ELSE 0 END
            FROM dbo.paciente AS p WHERE p.id_paciente = @id_pac_cita;
            SELECT @cta_tutor = t.id_cuenta_usuario
            FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
            WHERE pt.id_paciente = @id_pac_cita AND pt.activo = 1;
            SELECT @cuenta = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu
            WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1
              AND (cu.id_cuenta_usuario = @cta_paciente OR (cu.id_cuenta_usuario = @cta_tutor AND @es_menor = 1));
        END;
        IF @cuenta IS NULL
            SELECT @cancelable = 0, @motivo = N'No hay una cuenta activa que pueda cancelar esta cita.';
    END;
    IF @estado = 2
        SELECT @pagado = pg.monto, @hay_pago = 1
        FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
        WHERE lc.id_cita = @id_cita;
    SET @porcentaje = dbo.fn_porcentaje_reembolso(@ref, @inicio, @politica);

    IF @conjunto IS NULL OR @conjunto = 1
        SELECT c.folio AS folio,
               ec.nombre AS status,
               @cancelable AS cancelable,
               @motivo AS reason,
               c.fecha_inicio AS startAt,
               @pagado AS paidAmount,
               @hay_pago AS refundable,
               -- Sin pago verificado (cita sin pagar o gratuita, D-80) no se reembolsa nada, aunque la banda sea de 100 % xd
               CASE WHEN @cancelable = 1 THEN CASE WHEN @hay_pago = 1 THEN @porcentaje ELSE CAST(0 AS decimal(5,2)) END END AS currentPercent,
               CASE WHEN @cancelable = 1 THEN dbo.fn_monto_reembolso(@pagado, CASE WHEN @hay_pago = 1 THEN @porcentaje ELSE CAST(0 AS decimal(5,2)) END) END AS estimatedRefund
        FROM dbo.cita AS c
        JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = @estado
        WHERE c.id_cita = @id_cita;

    -- Solo se listan las bandas cuando la cita se puede cancelar y hay un pago que reembolsar xd
    IF @conjunto IS NULL OR @conjunto = 2
        SELECT b.porcentaje AS [percent], b.desde_utc AS fromAt, b.hasta_utc AS toAt, b.es_actual AS isCurrent
        FROM dbo.fn_bandas_cancelacion(@inicio, @politica, @ref) AS b
        WHERE @cancelable = 1 AND @hay_pago = 1
        ORDER BY b.orden;
END;
GO

-- Envoltorio de 015 con la cuenta de la sesion: ademas de comprobar que la cuenta ve al paciente, se la pasa al interno para que cancelable coincida con
-- lo que usp_cancelar_cita aceptaria xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion
    @id_cuenta_actor int,
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan datos obligatorios para la vista previa de la cancelación.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51019, N'La cita no existe para este paciente.', 1;
    EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = NULL, @conjunto = NULL, @id_cuenta_actor = @id_cuenta_actor;
END;
GO
GRANT EXECUTE ON OBJECT::dbo.usp_vista_previa_cancelacion TO rol_portal_paciente;
GO


-- ============================================================ xd
-- 3) Consultas del medico: una cita sin pagar (estado 1) es not_applicable xd
-- ============================================================ xd
CREATE OR ALTER FUNCTION dbo.fn_consultas_doctor (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.id_cita AS appointmentId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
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

-- ============================================================ xd
-- 4) D-117: el historial de citas del medico exige una cita en estado 2, 5, 6 u 8 con el paciente xd
-- ============================================================ xd
-- D-117 (reemplaza la lectura provisional de 020): el doctor ve los movimientos de TODAS las citas de un paciente con el que tiene al menos una cita en estado
-- 2, 5, 6 u 8; el filtro esta en usp_listar_bitacora_citas_paciente porque la vista no conoce al doctor. El diagnostico solo de sus recetas emitidas (D-114) xd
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
    DECLARE @doctor int, @desde_utc datetime2(3), @hasta_utc datetime2(3), @ref datetime2(3) = SYSUTCDATETIME();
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
    -- Alcance (D-117): solo pacientes con los que el doctor tiene al menos una cita en estado efectivo 2, 5, 6 u 8 (D-91: una cita en 2 vencida sin llegada ni receta ya es 7); una cita en estado 1 o 3 no abre el historial. D-114: el diagnostico solo de las recetas emitidas por este doctor; las demas, el guion largo xd
    SELECT @total = COUNT(*) FROM dbo.vw_doctor_bitacora_citas AS v
    WHERE (v.patientId = @id_paciente OR v.patient = @nombre_paciente COLLATE Latin1_General_CI_AI)
      AND EXISTS (SELECT 1 FROM dbo.cita AS c CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
                  WHERE c.id_paciente = v.patientId AND c.id_doctor = @doctor AND ef.id_estado IN (2, 5, 6, 8));
    SELECT v.logId, v.loggedAt, v.folio, v.appointmentAt, v.status, v.doctor, v.specialty, v.cost, v.patient,
           CASE WHEN v.issuerId = @doctor THEN v.issuedDiagnosis ELSE CAST(N'—' AS nvarchar(max)) END AS diagnosis
    FROM dbo.vw_doctor_bitacora_citas AS v
    WHERE (v.patientId = @id_paciente OR v.patient = @nombre_paciente COLLATE Latin1_General_CI_AI)
      AND EXISTS (SELECT 1 FROM dbo.cita AS c CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
                  WHERE c.id_paciente = v.patientId AND c.id_doctor = @doctor AND ef.id_estado IN (2, 5, 6, 8))
    ORDER BY v.loggedAt DESC, v.logId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO
-- ============================================================ xd
-- 5) D-118: el ticket del paciente marca las ventas anuladas y no las resta del total mientras P-07 siga abierta xd
-- ============================================================ xd
-- D-118: una venta esta anulada si su solicitud de anulacion mas reciente esta aprobada (la misma regla de vw_recibos_caja); sin concesion xd
CREATE OR ALTER FUNCTION dbo.fn_venta_anulada (@id_venta int)
RETURNS bit
AS
BEGIN
    RETURN CAST(CASE WHEN EXISTS (SELECT 1 FROM (SELECT TOP (1) s.estado FROM dbo.solicitud_anulacion_venta AS s WHERE s.id_venta = @id_venta
                                                 ORDER BY s.fecha_solicitud DESC, s.id_solicitud_anulacion_venta DESC) AS u WHERE u.estado = 'approved')
                     THEN 1 ELSE 0 END AS bit);
END;
GO

-- D-118: una venta con la anulacion aprobada sigue en el desglose con voided = 1 y NO se resta del total mientras P-07 siga abierta: el total no cambia xd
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
               ss.fecha_creacion AS createdAt,
               -- Un servicio pagado en linea no se anula (D-78); el cobrado en caja se marca si la venta que lo cobra tiene la anulacion aprobada (D-118) xd
               CAST(CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pl WHERE pl.id_reserva_servicio = ss.id_reserva_servicio)
                          AND EXISTS (SELECT 1 FROM dbo.linea_venta AS l3 WHERE l3.id_solicitud_servicio = ss.id_solicitud_servicio AND dbo.fn_venta_anulada(l3.id_venta) = 1)
                         THEN 1 ELSE 0 END AS bit) AS voided
        FROM dbo.solicitud_servicio AS ss
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE r.id_paciente = @id_paciente
          AND (EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pl WHERE pl.id_reserva_servicio = ss.id_reserva_servicio)
               OR EXISTS (SELECT 1 FROM dbo.linea_venta AS l2 JOIN dbo.venta AS v2 ON v2.id_venta = l2.id_venta AND v2.estado = 'finalized'
                          WHERE l2.id_solicitud_servicio = ss.id_solicitud_servicio))
        UNION ALL
        SELECT 'medication', v.folio_recibo, m.nombre, lv.cantidad, lv.precio_unitario,
               CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)), v.fecha_finalizacion, dbo.fn_venta_anulada(v.id_venta)
        FROM dbo.linea_venta AS lv
        JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
        JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
        WHERE v.id_paciente = @id_paciente AND lv.id_medicamento IS NOT NULL
    )
    SELECT l.kind, l.reference, l.itemName, l.quantity, l.unitPrice, l.lineTotal, l.createdAt,
           CAST(SUM(l.lineTotal) OVER () AS decimal(12,2)) AS ticketTotal,
           l.voided
    FROM lineas AS l
);
GO
CREATE OR ALTER FUNCTION dbo.fn_total_ticket_paciente (@id_paciente int)
RETURNS decimal(12,2)
AS
BEGIN
    RETURN ISNULL((SELECT SUM(t.lineTotal) FROM dbo.fn_ticket_paciente(@id_paciente) AS t), 0);
END;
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
    SELECT t.kind, t.reference, t.itemName, t.quantity, t.unitPrice, t.lineTotal, t.createdAt, t.ticketTotal, t.voided
    FROM dbo.fn_ticket_paciente(@id_paciente) AS t
    ORDER BY t.createdAt, t.reference;
END;
GO
PRINT N'025_revision_final: aplicada';
GO
