/*
  045_ticket_cliente_y_compra.sql
  Ticket del cliente sin cuenta y ticket de una compra de servicios (D-151; UI-R07, UI-R08):
  - dbo.fn_ticket_cliente_sin_cuenta: lo que ya pagó un cliente sin cuenta, igual que dbo.fn_ticket_paciente (servicios pagados y ventas de medicamentos cobradas).
  - dbo.usp_emitir_ticket_cliente_sin_cuenta: igual que dbo.usp_emitir_ticket_paciente (038): recepción o administración; un cliente que no existe es 51372.
  - dbo.usp_ticket_compra_servicios: el ticket de una compra de servicios por su folio (SRV-), con cada servicio, su estado de pago y el total a pagar
    en caja o ya pagado; recepción o administración; un folio que no existe es 51373. Los servicios no se cancelan ni se reembolsan (D-78).
  No cambia tablas ni columnas. Agrega el permiso EXECUTE de los dos procedimientos para la aplicación. Se puede volver a correr.
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Servicios pagados (en línea o cobrados en caja) y medicamentos de ventas cobradas de un cliente sin cuenta, con el total en cada fila
CREATE OR ALTER FUNCTION dbo.fn_ticket_cliente_sin_cuenta (@id_cliente_sin_cuenta int)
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
        WHERE r.id_cliente_sin_cuenta = @id_cliente_sin_cuenta
          AND EXISTS (SELECT 1 FROM dbo.linea_venta AS l2 JOIN dbo.venta AS v2 ON v2.id_venta = l2.id_venta AND v2.estado = 'finalized'
                      WHERE l2.id_solicitud_servicio = ss.id_solicitud_servicio)
        UNION ALL
        SELECT 'medication', v.folio_recibo, m.nombre, lv.cantidad, lv.precio_unitario,
               CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)), v.fecha_finalizacion
        FROM dbo.linea_venta AS lv
        JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
        JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
        WHERE v.id_cliente_sin_cuenta = @id_cliente_sin_cuenta AND lv.id_medicamento IS NOT NULL
    )
    SELECT l.kind, l.reference, l.itemName, l.quantity, l.unitPrice, l.lineTotal, l.createdAt,
           CAST(SUM(l.lineTotal) OVER () AS decimal(12,2)) AS ticketTotal
    FROM lineas AS l
);
GO

-- La cuenta que emite un ticket: recepción o administración activa (51016 si no; sin identificador, 51009)
CREATE OR ALTER PROCEDURE dbo.usp_validar_emisor_ticket
    @identificador_personal varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador_personal IS NULL THROW 51009, N'Falta el identificador del personal.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                   WHERE cu.identificador_institucional = @identificador_personal AND cu.activo = 1 AND r.codigo IN ('receptionist', 'administrator'))
        THROW 51016, N'La cuenta de personal no está disponible para emitir el ticket.', 1;
END;
GO

-- Dos conjuntos: (1) customerId, customerName y total; (2) las líneas de dbo.fn_ticket_cliente_sin_cuenta
CREATE OR ALTER PROCEDURE dbo.usp_emitir_ticket_cliente_sin_cuenta
    @identificador_personal varchar(20),
    @id_cliente_sin_cuenta int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_validar_emisor_ticket @identificador_personal = @identificador_personal;
    IF @id_cliente_sin_cuenta IS NULL OR @id_cliente_sin_cuenta < 1 THROW 51181, N'El identificador del cliente no es válido.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.cliente_sin_cuenta WHERE id_cliente_sin_cuenta = @id_cliente_sin_cuenta) THROW 51372, N'El cliente sin cuenta no existe.', 1;

    SELECT c.id_cliente_sin_cuenta AS customerId,
           CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END) AS customerName,
           CAST(ISNULL((SELECT SUM(t.lineTotal) FROM dbo.fn_ticket_cliente_sin_cuenta(c.id_cliente_sin_cuenta) AS t), 0) AS decimal(12,2)) AS total
    FROM dbo.cliente_sin_cuenta AS c
    WHERE c.id_cliente_sin_cuenta = @id_cliente_sin_cuenta;

    SELECT t.kind, t.reference, t.itemName, t.quantity, t.unitPrice, t.lineTotal, t.createdAt
    FROM dbo.fn_ticket_cliente_sin_cuenta(@id_cliente_sin_cuenta) AS t
    ORDER BY t.createdAt, t.reference, t.kind, t.itemName;
END;
GO

-- Ticket de una compra de servicios: (1) folio, persona, estado de la compra, total, lo pagado y lo que falta pagar en caja;
-- (2) cada servicio con su laboratorio, horario, precio y si ya está pagado (en línea o en una venta cobrada)
CREATE OR ALTER PROCEDURE dbo.usp_ticket_compra_servicios
    @identificador_personal varchar(20),
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_reserva int;
    EXEC dbo.usp_validar_emisor_ticket @identificador_personal = @identificador_personal;
    SELECT @id_reserva = r.id_reserva_servicio FROM dbo.reserva_servicio AS r WHERE r.folio = @folio;
    IF @id_reserva IS NULL THROW 51373, N'No existe una compra de servicios con ese folio.', 1;

    DECLARE @lineas TABLE (requestId int, service nvarchar(80), laboratory nvarchar(100), startAt datetime2(3), endAt datetime2(3),
                           quantity int, unitPrice decimal(12,2), lineTotal decimal(12,2), paid bit, receipt varchar(20));
    INSERT INTO @lineas
    SELECT ss.id_solicitud_servicio, ss.nombre_servicio_congelado, ss.nombre_laboratorio_congelado, ss.fecha_inicio_programado, ss.fecha_fin_programado,
           ss.cantidad, ss.precio_unitario, CAST(ss.cantidad * ss.precio_unitario AS decimal(12,2)),
           CASE WHEN pl.id_reserva_servicio IS NOT NULL OR vc.folio_recibo IS NOT NULL THEN 1 ELSE 0 END,
           vc.folio_recibo
    FROM dbo.solicitud_servicio AS ss
    OUTER APPLY (SELECT TOP (1) p.id_reserva_servicio FROM dbo.pago_en_linea AS p WHERE p.id_reserva_servicio = ss.id_reserva_servicio) AS pl
    OUTER APPLY (SELECT TOP (1) v.folio_recibo FROM dbo.linea_venta AS l JOIN dbo.venta AS v ON v.id_venta = l.id_venta AND v.estado = 'finalized'
                 WHERE l.id_solicitud_servicio = ss.id_solicitud_servicio) AS vc
    WHERE ss.id_reserva_servicio = @id_reserva;

    SELECT e.folio, e.registeredAt, e.customer, e.customerKind, e.status,
           CAST(SUM(l.lineTotal) AS decimal(12,2)) AS total,
           CAST(SUM(CASE WHEN l.paid = 1 THEN l.lineTotal ELSE 0 END) AS decimal(12,2)) AS paidTotal,
           CAST(SUM(CASE WHEN l.paid = 0 THEN l.lineTotal ELSE 0 END) AS decimal(12,2)) AS dueTotal
    FROM dbo.fn_estado_compra_servicio(SYSUTCDATETIME()) AS e
    CROSS JOIN @lineas AS l
    WHERE e.folio = @folio
    GROUP BY e.folio, e.registeredAt, e.customer, e.customerKind, e.status;

    SELECT requestId, service, laboratory, startAt, endAt, quantity, unitPrice, lineTotal, paid, receipt
    FROM @lineas
    ORDER BY startAt, requestId;
END;
GO

GRANT EXECUTE ON OBJECT::dbo.usp_emitir_ticket_cliente_sin_cuenta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_ticket_compra_servicios TO rol_portal_paciente;
GO
