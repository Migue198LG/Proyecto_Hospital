/*
  042_personal_demo.sql xd
  Datos de la demostracion de la 3a entrega: completa cinco cuentas activas de personal por rol (administrador, recepcionista y cajero; los doctores ya son 40) xd
  Agrega 4 administradores (ADM-00002 a 00005), 3 recepcionistas (REC-00004 a 00006) y 3 cajeros (CAJ-00004 a 00006), con la misma contrasena publica de xd
  demostracion de 007 (hash Argon2id, D-88) y sin cambio obligatorio de contrasena, para entrar directo en la demostracion. Los identificadores salen de las xd
  secuencias de acceso de cada rol, como en 007. Datos ficticios. Se puede volver a correr: solo inserta a quien todavia no existe (por CURP) xd
  No cambia tablas, columnas, procedimientos ni permisos xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Personal nuevo; los administradores los da de alta el sistema, los recepcionistas ADM-00001 y los cajeros REC-00001, igual que en 007 xd
CREATE TABLE #p042
(
    orden int NOT NULL, num_empleado varchar(20) NOT NULL, id_rol tinyint NOT NULL,
    nombre nvarchar(60) NOT NULL, apellido_paterno nvarchar(60) NOT NULL, apellido_materno nvarchar(60) NOT NULL,
    curp char(18) NOT NULL, correo nvarchar(254) NOT NULL, telefono varchar(20) NOT NULL, identificador varchar(20) NULL
);
INSERT INTO #p042 (orden, num_empleado, id_rol, nombre, apellido_paterno, apellido_materno, curp, correo, telefono) VALUES
    (1,  'EMP-00061', 5, N'Ricardo', N'Benítez', N'Olvera', 'BEOR750312HDFNLCA1', N'ricardo.benitez@hospital.demo', '5541401011'),
    (2,  'EMP-00062', 5, N'Silvia', N'Navarrete', N'Campos', 'NACS780519MDFVMLA2', N'silvia.navarrete@hospital.demo', '5541401022'),
    (3,  'EMP-00063', 5, N'Arturo', N'Cisneros', N'Peralta', 'CIPA810726HDFSRRA3', N'arturo.cisneros@hospital.demo', '5541401033'),
    (4,  'EMP-00064', 5, N'Gloria', N'Valdés', N'Ochoa', 'VAOG840903MDFLCLA4', N'gloria.valdes@hospital.demo', '5541401044'),
    (5,  'EMP-00065', 3, N'Beatriz', N'Lozano', N'Ugalde', 'LOUB870110MDFZGTA5', N'beatriz.lozano@hospital.demo', '5541401055'),
    (6,  'EMP-00066', 3, N'Óscar', N'Herrera', N'Mora', 'HEMO900217HDFRRSA6', N'oscar.herrera@hospital.demo', '5541401066'),
    (7,  'EMP-00067', 3, N'Natalia', N'Cervantes', N'Rojo', 'CERN930424MDFRJTA7', N'natalia.cervantes@hospital.demo', '5541401077'),
    (8,  'EMP-00068', 4, N'Felipe', N'Ordaz', N'Nieto', 'OANF860628HDFRTLA8', N'felipe.ordaz@hospital.demo', '5541401088'),
    (9,  'EMP-00069', 4, N'Claudia', N'Rubio', N'Esparza', 'RUEC890808MDFBSLA9', N'claudia.rubio@hospital.demo', '5541401099'),
    (10, 'EMP-00070', 4, N'Sergio', N'Medrano', N'Ruiz', 'MERS921015HDFDZRA0', N'sergio.medrano@hospital.demo', '5541401100');
-- Quien ya existe no se vuelve a insertar xd
DELETE p FROM #p042 p WHERE EXISTS (SELECT 1 FROM dbo.empleado e WHERE e.curp = p.curp OR e.numero_empleado = p.num_empleado);

-- Identificadores por rol desde las secuencias de acceso, en el orden de la lista xd
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_recepcionista OVER (ORDER BY orden) AS n INTO #s_rec FROM #p042 WHERE id_rol = 3;
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_cajero OVER (ORDER BY orden) AS n INTO #s_caj FROM #p042 WHERE id_rol = 4;
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_administrador OVER (ORDER BY orden) AS n INTO #s_adm FROM #p042 WHERE id_rol = 5;
UPDATE p SET identificador = 'REC-' + RIGHT('00000' + CAST(s.n AS varchar(5)), 5) FROM #p042 p JOIN #s_rec s ON s.orden = p.orden;
UPDATE p SET identificador = 'CAJ-' + RIGHT('00000' + CAST(s.n AS varchar(5)), 5) FROM #p042 p JOIN #s_caj s ON s.orden = p.orden;
UPDATE p SET identificador = 'ADM-' + RIGHT('00000' + CAST(s.n AS varchar(5)), 5) FROM #p042 p JOIN #s_adm s ON s.orden = p.orden;

BEGIN TRANSACTION;
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @hoy date = CAST(dbo.fn_hora_local(@ahora) AS date);
DECLARE @cta_adm int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001');
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');

-- Cuentas con la contrasena publica de demostracion de 007 xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, debe_cambiar_contrasena)
SELECT id_rol, NULL, identificador, '$argon2id$v=19$m=19456,t=2,p=1$fhQu09UXN3kVRrV/lrd/bA$MQkI5gIBGYCpw3ARpI/HlvST3SxzF7WbGMOfcvaDuQU', 1, DATEADD(month, -3, @ahora), 0
FROM #p042 ORDER BY orden;

-- Empleados xd
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, activo, fecha_creacion)
SELECT c.id_cuenta_usuario, p.num_empleado, p.nombre, p.apellido_paterno, p.apellido_materno, p.curp, DATEADD(day, -(90 + p.orden), @hoy), p.correo, p.telefono,
       CASE p.id_rol WHEN 5 THEN NULL WHEN 3 THEN @cta_adm ELSE @cta_rec1 END, 1, DATEADD(month, -3, @ahora)
FROM #p042 p JOIN dbo.cuenta_usuario c ON c.identificador_institucional = p.identificador
ORDER BY p.orden;

-- Bitacora de cuentas: alta e identificador de cada cuenta, como en 007 xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, e.id_empleado, v.tipo, NULL,
       CASE v.tipo WHEN 'account_created' THEN r.codigo ELSE c.identificador_institucional END,
       CASE p.id_rol WHEN 5 THEN 'system' WHEN 3 THEN 'administrator' ELSE 'receptionist' END,
       CASE p.id_rol WHEN 5 THEN NULL WHEN 3 THEN @cta_adm ELSE @cta_rec1 END,
       '10.0.0.' + CAST(60 + p.orden AS varchar(3)), NULL, c.fecha_creacion
FROM #p042 p
JOIN dbo.cuenta_usuario c ON c.identificador_institucional = p.identificador
JOIN dbo.empleado e ON e.id_cuenta_usuario = c.id_cuenta_usuario
JOIN dbo.rol r ON r.id_rol = p.id_rol
CROSS JOIN (VALUES ('account_created'), ('identifier_issued')) v(tipo);
COMMIT TRANSACTION;

DROP TABLE #p042, #s_rec, #s_caj, #s_adm;
GO

PRINT N'042_personal_demo: aplicada';
GO
