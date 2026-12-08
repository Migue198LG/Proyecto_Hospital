/*
  10_trigger_bitacora_catalogo.sql xd
  OPCIONAL. Demuestra el trigger que REGISTRA (no rechaza): trg_servicio_bitacora_catalogo (030, redefinido en 036), AFTER INSERT, UPDATE sobre dbo.servicio, escribe un
  renglon en dbo.bitacora_cambio_catalogo por cada campo que cambia. Un UPDATE de precio dentro de una transaccion que se deshace muestra el renglon y no deja
  ningun cambio: el precio y la bitacora quedan como estaban xd
  PROVISIONAL. No necesita preparar nada; se puede correr las veces que se quiera xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

DECLARE @id int, @precio decimal(12,2);
SELECT TOP (1) @id = s.id_servicio, @precio = s.precio FROM dbo.servicio AS s WHERE s.activo = 1 ORDER BY s.id_servicio;
IF @id IS NULL
BEGIN
    PRINT N'AVISO: no hay servicios activos en el catalogo. xd';
    RETURN;
END;
DECLARE @antes int = (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE entidad = 'service' AND id_entidad = @id);

PRINT N'=== ANTES: el servicio y los renglones de su bitacora de catalogo ===';
SELECT s.id_servicio, s.nombre, s.precio, @antes AS renglones_bitacora FROM dbo.servicio AS s WHERE s.id_servicio = @id;

PRINT N'=== UPDATE del precio dentro de una transaccion (se deshace al final) ===';
BEGIN TRANSACTION;
UPDATE dbo.servicio SET precio = @precio + 1 WHERE id_servicio = @id;
SELECT TOP (3) b.entidad, b.id_entidad, b.operacion, b.campo, b.valor_anterior, b.valor_nuevo, b.id_cuenta_actor
FROM dbo.bitacora_cambio_catalogo AS b WHERE b.entidad = 'service' AND b.id_entidad = @id ORDER BY b.id_bitacora_cambio_catalogo DESC;
ROLLBACK TRANSACTION;

PRINT N'=== DESPUES del ROLLBACK: el precio y la bitacora quedaron como estaban ===';
SELECT s.id_servicio, s.nombre, s.precio, (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo WHERE entidad = 'service' AND id_entidad = @id) AS renglones_bitacora
FROM dbo.servicio AS s WHERE s.id_servicio = @id;
GO
