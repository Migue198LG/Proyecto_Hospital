/*
  039_datos_rubrica_minimos.sql xd
  Rubrica 3P, "al menos diez registros por tabla, cuando aplique" (5 %): completa las tres tablas que una base recien construida deja con menos de diez filas xd
  y que no son catalogos fijos (IQ-06 exenta rol, turno, estado_cita y politica_cancelacion) xd
  - verificacion_receta_venta: una verificacion de receta externa para las ventas finalizadas sin una (primero las que tienen medicamentos), hasta llegar a diez xd
  - bitacora_cambio_catalogo: el alta historica de diez servicios del catalogo, que se sembraron antes de que existiera el disparador de la bitacora (ADM-28) xd
  - sesion_usuario: diez sesiones pasadas ya cerradas (logout); el hash es el SHA-256 de un texto de semilla, nunca un token que sirva para entrar xd
  Datos ficticios. Se puede volver a correr: cada bloque solo inserta lo que falta para llegar a diez. No cambia tablas, columnas ni permisos xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. Verificaciones de receta (una por venta, PK id_venta); la cuenta que verifica es la del cajero que cobro la venta xd
DECLARE @faltan int = 10 - (SELECT COUNT(*) FROM dbo.verificacion_receta_venta);
IF @faltan > 0
    INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_receta, id_cuenta_verifica, fecha_verificacion)
    SELECT TOP (@faltan) v.id_venta, 'external', NULL, v.id_cuenta_cajero, ISNULL(v.fecha_finalizacion, v.fecha_creacion)
    FROM dbo.venta AS v
    WHERE v.estado = 'finalized'
      AND NOT EXISTS (SELECT 1 FROM dbo.verificacion_receta_venta AS x WHERE x.id_venta = v.id_venta)
    ORDER BY CASE WHEN EXISTS (SELECT 1 FROM dbo.linea_venta AS l WHERE l.id_venta = v.id_venta AND l.id_medicamento IS NOT NULL) THEN 0 ELSE 1 END, v.id_venta;
GO

-- 2. Alta historica de servicios en la bitacora del catalogo, a nombre del primer administrador, con fecha de un mes atras xd
DECLARE @faltan int = 10 - (SELECT COUNT(*) FROM dbo.bitacora_cambio_catalogo);
DECLARE @admin int = (SELECT MIN(c.id_cuenta_usuario) FROM dbo.cuenta_usuario AS c JOIN dbo.rol AS r ON r.id_rol = c.id_rol WHERE r.codigo = 'administrator');
IF @faltan > 0
    INSERT INTO dbo.bitacora_cambio_catalogo (entidad, id_entidad, operacion, campo, valor_anterior, valor_nuevo, id_cuenta_actor, motivo, fecha_registro)
    SELECT TOP (@faltan) 'service', s.id_servicio, 'insert', 'price', NULL, CONVERT(nvarchar(400), s.precio), @admin,
           N'Alta inicial del catálogo (registro histórico de la semilla)', DATEADD(day, -30, SYSUTCDATETIME())
    FROM dbo.servicio AS s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.bitacora_cambio_catalogo AS b WHERE b.entidad = 'service' AND b.id_entidad = s.id_servicio)
    ORDER BY s.id_servicio;
GO

-- 3. Sesiones pasadas, ya cerradas por logout, de las primeras diez cuentas activas xd
DECLARE @faltan int = 10 - (SELECT COUNT(*) FROM dbo.sesion_usuario);
IF @faltan > 0
    INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, fecha_revocacion, motivo_revocacion, ip_cliente)
    SELECT TOP (@faltan) c.id_cuenta_usuario,
           HASHBYTES('SHA2_256', CONCAT(N'semilla-039-sesion-', c.id_cuenta_usuario)),
           DATEADD(hour, -48, SYSUTCDATETIME()), DATEADD(hour, -47, SYSUTCDATETIME()), DATEADD(hour, -40, SYSUTCDATETIME()),
           DATEADD(hour, -47, SYSUTCDATETIME()), 'logout', '127.0.0.1'
    FROM dbo.cuenta_usuario AS c
    WHERE c.activo = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s WHERE s.hash_token = HASHBYTES('SHA2_256', CONCAT(N'semilla-039-sesion-', c.id_cuenta_usuario)))
    ORDER BY c.id_cuenta_usuario;
GO

PRINT N'039_datos_rubrica_minimos: aplicada';
GO
