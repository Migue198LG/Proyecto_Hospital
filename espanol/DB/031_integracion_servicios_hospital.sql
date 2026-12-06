/*
  031_integracion_servicios_hospital.sql xd
  Integracion de la compra de servicios en el hospital (D-94, PR-C) con lo que definen 012 a 030. Va al final para que ninguna migracion posterior la
  pise (030 puede redefinir lecturas de caja). Se puede volver a correr: todo es CREATE OR ALTER y GRANT. No abre errores nuevos (usa el bloque de 021) xd
  1) vw_lineas_recibo_caja (012): la linea de servicio muestra el nombre CONGELADO de la solicitud, no el nombre vivo del catalogo (hallazgo H1 de
     diseno-d94: renombrar un servicio cambiaba un recibo ya emitido). Las once columnas de 012 no cambian (prueba_ventas_caja las fija); el folio SRV,
     el laboratorio y el horario de cada linea de servicio estan en vw_lineas_servicio_recibo_caja (021) xd
  vw_recibos_caja, fn_venta_anulada y fn_ticket_paciente (012, 025) no cambian: el ticket ya lee las solicitudes pagadas por una linea de venta y las
  ventas anuladas siguen la regla de D-118 xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- UI-K04: lineas de los recibos con el precio congelado de cada linea; en las de servicio, el nombre congelado de la solicitud xd
CREATE OR ALTER VIEW dbo.vw_lineas_recibo_caja
AS
SELECT v.id_venta AS saleId, v.folio_recibo AS folio, lv.numero_linea AS lineNumber,
       CAST(CASE WHEN lv.id_medicamento IS NOT NULL THEN 'medication' ELSE 'service' END AS varchar(10)) AS itemKind,
       ISNULL(lv.id_medicamento, lv.id_servicio) AS itemId,
       ISNULL(m.nombre, ISNULL(ss.nombre_servicio_congelado, s.nombre)) AS itemName,
       m.presentacion AS presentation,
       m.unidad_venta AS saleUnit,
       lv.cantidad AS quantity, lv.precio_unitario AS unitPrice,
       CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)) AS lineTotal
FROM dbo.linea_venta AS lv
JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
LEFT JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
LEFT JOIN dbo.servicio AS s ON s.id_servicio = lv.id_servicio
LEFT JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio;
GO
GRANT SELECT ON OBJECT::dbo.vw_lineas_recibo_caja TO rol_portal_paciente;
GO
PRINT N'031_integracion_servicios_hospital: aplicada';
GO
