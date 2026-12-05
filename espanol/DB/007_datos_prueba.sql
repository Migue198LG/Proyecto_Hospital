-- 007_datos_prueba.sql: datos de prueba ficticios de la segunda evaluación (al menos 10 filas por tabla; catálogos fijos exentos, IQ-06). xd
-- Las fechas se anclan a la fecha de ejecución; las citas futuras se crean con usp_agendar_cita_con_referencia. xd
-- Se ejecuta una sola vez sobre una base recién creada con 001–006; los nombres de personas son ficticios y vienen de los lienzos (D-86). xd
-- Módulos: A personas, personal, catálogos y horarios; B citas, pagos y clínica; C servicios, ventas e inventario. xd
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ===== Módulo A ===== xd
-- ============================================================ xd
-- 007 (fragmento A): datos de prueba de personas, personal, catalogos y agenda xd
-- Datos ficticios y deterministas anclados a la fecha de ejecucion (hoy en hora local). xd
-- Correr una sola vez sobre una base con 001 a 006 y sin filas de prueba; si ya existe EMP-00001 se aborta. xd
-- Convenciones: todas las cuentas comparten el hash Argon2id de la contrasena de demostracion publicada en el README (app/README.md, seccion de cuentas); el token de acceso_tutor conserva su marcador; numero_empleado EMP-00001 a EMP-00048 (ADM, REC, CAJ y 41 doctores). xd
-- Existencias finales de medicamento (el modulo C escribe movimientos que suman exactamente esto): ver el INSERT de medicamento. xd
-- El CURP de pacientes se arma con su prefijo de 4 letras + fecha de nacimiento relativa a hoy, por eso se busca por LEFT(curp,4) o por correo. xd
-- ============================================================ xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para los indices filtrados xd
GO

-- Aborta si el fragmento ya se cargo antes xd
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'EMP-00001')
    RAISERROR(N'Los datos de prueba del fragmento A ya existen.', 16, 1);
GO

-- Reinicia las secuencias de acceso solo si todavia no hay cuentas de ese rol xd
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_rol = 2) ALTER SEQUENCE dbo.seq_acceso_doctor RESTART WITH 1;
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_rol = 3) ALTER SEQUENCE dbo.seq_acceso_recepcionista RESTART WITH 1;
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_rol = 4) ALTER SEQUENCE dbo.seq_acceso_cajero RESTART WITH 1;
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_rol = 5) ALTER SEQUENCE dbo.seq_acceso_administrador RESTART WITH 1;
GO

-- Personal: tabla de trabajo con los 48 empleados con cuenta (1 ADM, 3 REC, 3 CAJ, 41 doctores) xd
CREATE TABLE #a_personal
(
    orden int NOT NULL, num_empleado varchar(20) NOT NULL, id_rol tinyint NOT NULL,
    nombre nvarchar(60) NOT NULL, apellido_paterno nvarchar(60) NOT NULL, apellido_materno nvarchar(60) NULL,
    curp char(18) NOT NULL, correo nvarchar(254) NOT NULL, telefono varchar(20) NOT NULL,
    codigo_esp char(3) NULL, activo bit NOT NULL, atiende_menores bit NOT NULL, orden_doctor int NULL,
    consecutivo int NULL, identificador varchar(20) NULL
);
INSERT INTO #a_personal (orden, num_empleado, id_rol, nombre, apellido_paterno, apellido_materno, curp, correo, telefono, codigo_esp, activo, atiende_menores, orden_doctor) VALUES
    (1, 'EMP-00001', 5, N'Gabriela', N'Soriano', N'Lemus', 'SOLG730608MDFRNMA1', N'gabriela.soriano@hospital.demo', '5541007311', NULL, 1, 0, NULL),
    (2, 'EMP-00002', 3, N'Carmen', N'Aguilar', N'Ponce', 'AUPC761115MDFGLRA2', N'carmen.aguilar@hospital.demo', '5541014622', NULL, 1, 0, NULL),
    (3, 'EMP-00003', 3, N'Jorge', N'Medina', N'Rivas', 'MERJ790422HDFDNVA3', N'jorge.medina@hospital.demo', '5541021933', NULL, 1, 0, NULL),
    (4, 'EMP-00004', 3, N'Leticia', N'Frías', N'Montoya', 'FIML820901MDFRSNA4', N'leticia.frias@hospital.demo', '5541029244', NULL, 0, 0, NULL),
    (5, 'EMP-00005', 4, N'Raúl', N'Domínguez', N'Prado', 'DOPR850208HDFMNGA5', N'raul.dominguez@hospital.demo', '5541036555', NULL, 1, 0, NULL),
    (6, 'EMP-00006', 4, N'Mónica', N'Serrano', N'Díaz', 'SEDM880715MDFRRNA6', N'monica.serrano@hospital.demo', '5541043866', NULL, 1, 0, NULL),
    (7, 'EMP-00007', 4, N'Esteban', N'Quiroz', N'Bravo', 'QUBE911222HDFRZRA7', N'esteban.quiroz@hospital.demo', '5541051177', NULL, 0, 0, NULL),
    (8, 'EMP-00008', 2, N'Marisol', N'Treviño', N'Cárdenas', 'TECM940501MDFRVXA8', N'marisol.trevixo@hospital.demo', '5541058488', 'CAR', 1, 0, 1),
    (9, 'EMP-00009', 2, N'Joaquín', N'Ibarra', N'Luna', 'IALJ721008HDFBRRA9', N'joaquin.ibarra@hospital.demo', '5541065799', 'CAR', 1, 0, 2),
    (10, 'EMP-00010', 2, N'Elena', N'Prieto', N'Garza', 'PIGE750315MDFRTRA0', N'elena.prieto@hospital.demo', '5541073110', 'CAR', 1, 1, 3),
    (11, 'EMP-00011', 2, N'Rodolfo', N'Arce', N'Villanueva', 'AEVR780822HDFRCLA1', N'rodolfo.arce@hospital.demo', '5541080421', 'CAR', 1, 0, 4),
    (12, 'EMP-00012', 2, N'Fernanda', N'Aranda', N'Coronado', 'AACF810101MDFRNDA2', N'fernanda.aranda@hospital.demo', '5541087732', 'DER', 1, 0, 5),
    (13, 'EMP-00013', 2, N'Mauricio', N'Lozano', N'Trejo', 'LOTM840608HDFZNRA3', N'mauricio.lozano@hospital.demo', '5541095043', 'DER', 1, 0, 6),
    (14, 'EMP-00014', 2, N'Ximena', N'Barrera', N'Olmos', 'BAOX871115MDFRRRA4', N'ximena.barrera@hospital.demo', '5541102354', 'DER', 1, 1, 7),
    (15, 'EMP-00015', 2, N'Octavio', N'Rangel', N'Sosa', 'RASO900422HDFNGLA5', N'octavio.rangel@hospital.demo', '5541109665', 'DER', 1, 0, 8),
    (16, 'EMP-00016', 2, N'Patricia', N'Robles', N'Méndez', 'ROMP930901MDFBLSA6', N'patricia.robles@hospital.demo', '5541116976', 'GIN', 1, 0, 9),
    (17, 'EMP-00017', 2, N'Adriana', N'Luján', N'Castro', 'LUCA710208MDFJNSA7', N'adriana.lujan@hospital.demo', '5541124287', 'GIN', 1, 0, 10),
    (18, 'EMP-00018', 2, N'Fabián', N'Villalobos', N'Duarte', 'VIDF740715HDFLLLA8', N'fabian.villalobos@hospital.demo', '5541131598', 'GIN', 1, 0, 11),
    (19, 'EMP-00019', 2, N'Rebeca', N'Montaño', N'Ruiz', 'MORR771222MDFNTXA9', N'rebeca.montaxo@hospital.demo', '5541138909', 'GIN', 1, 0, 12),
    (20, 'EMP-00020', 2, N'Gilberto', N'Cuevas', N'Barrios', 'CUBG800501HDFVSRA0', N'gilberto.cuevas@hospital.demo', '5541146220', 'DER', 0, 0, 13),
    (21, 'EMP-00021', 2, N'Andrés', N'Salas', N'Quiroga', 'SAQA831008HDFLSRA1', N'andres.salas@hospital.demo', '5541153531', 'MGE', 1, 0, 14),
    (22, 'EMP-00022', 2, N'Inés', N'Ochoa', N'Villar', 'OOVI860315MDFCHLA2', N'ines.ochoa@hospital.demo', '5541160842', 'MGE', 1, 0, 15),
    (23, 'EMP-00023', 2, N'Leonel', N'Carrillo', N'Bustos', 'CABL890822HDFRRLA3', N'leonel.carrillo@hospital.demo', '5541168153', 'MGE', 1, 0, 16),
    (24, 'EMP-00024', 2, N'Jimena', N'Arellano', N'Nava', 'AENJ920101MDFRLLA4', N'jimena.arellano@hospital.demo', '5541175464', 'MGE', 1, 0, 17),
    (25, 'EMP-00025', 2, N'Héctor', N'Camacho', N'Ríos', 'CARH700608HDFMCHA5', N'hector.camacho@hospital.demo', '5541182775', 'NEF', 1, 0, 18),
    (26, 'EMP-00026', 2, N'Paulina', N'Esquivel', N'Roa', 'EURP731115MDFSQVA6', N'paulina.esquivel@hospital.demo', '5541190086', 'NEF', 1, 0, 19),
    (27, 'EMP-00027', 2, N'Saúl', N'Guerrero', N'Mata', 'GUMS760422HDFRRRA7', N'saul.guerrero@hospital.demo', '5541197397', 'NEF', 1, 0, 20),
    (28, 'EMP-00028', 2, N'Noemí', N'Cordero', N'Lugo', 'COLN790901MDFRDRA8', N'noemi.cordero@hospital.demo', '5541204708', 'NEF', 1, 0, 21),
    (29, 'EMP-00029', 2, N'Daniela', N'Zamora', N'Pineda', 'ZAPD820208MDFMRNA9', N'daniela.zamora@hospital.demo', '5541212019', 'NUT', 1, 0, 22),
    (30, 'EMP-00030', 2, N'Ulises', N'Tapia', N'Meléndez', 'TAMU850715HDFPLNA0', N'ulises.tapia@hospital.demo', '5541219330', 'NUT', 1, 1, 23),
    (31, 'EMP-00031', 2, N'Mariana', N'Sepúlveda', N'Ortiz', 'SEOM881222MDFPLVA1', N'mariana.sepulveda@hospital.demo', '5541226641', 'NUT', 1, 0, 24),
    (32, 'EMP-00032', 2, N'Abel', N'Fonseca', N'Rivas', 'FORA910501HDFNSCA2', N'abel.fonseca@hospital.demo', '5541233952', 'NUT', 1, 0, 25),
    (33, 'EMP-00033', 2, N'Sofía', N'Quintero', N'Lara', 'QULS941008MDFNTRA3', N'sofia.quintero@hospital.demo', '5541241263', 'OFT', 1, 1, 26),
    (34, 'EMP-00034', 2, N'Germán', N'Alcántara', N'Peña', 'AAPG720315HDFLCNA4', N'german.alcantara@hospital.demo', '5541248574', 'OFT', 1, 0, 27),
    (35, 'EMP-00035', 2, N'Lorena', N'Vázquez', N'Tello', 'VATL750822MDFZQZA5', N'lorena.vazquez@hospital.demo', '5541255885', 'OFT', 1, 0, 28),
    (36, 'EMP-00036', 2, N'Rubén', N'Zavala', N'Ávila', 'ZAAR780101HDFVLVA6', N'ruben.zavala@hospital.demo', '5541263196', 'OFT', 1, 0, 29),
    (37, 'EMP-00037', 2, N'Emilio', N'Navarro', N'Fuentes', 'NAFE810608HDFVRRA7', N'emilio.navarro@hospital.demo', '5541270507', 'ONC', 1, 0, 30),
    (38, 'EMP-00038', 2, N'Carolina', N'Bermúdez', N'Sáenz', 'BESC841115MDFRMDA8', N'carolina.bermudez@hospital.demo', '5541277818', 'ONC', 1, 0, 31),
    (39, 'EMP-00039', 2, N'Ignacio', N'Palacios', N'Rentería', 'PARI870422HDFLCSA9', N'ignacio.palacios@hospital.demo', '5541285129', 'ONC', 1, 0, 32),
    (40, 'EMP-00040', 2, N'Miriam', N'Escalante', N'Vera', 'EAVM900901MDFSCLA0', N'miriam.escalante@hospital.demo', '5541292440', 'ONC', 1, 0, 33),
    (41, 'EMP-00041', 2, N'Tomás', N'Vega', N'Arriaga', 'VEAT930208HDFGRRA1', N'tomas.vega@hospital.demo', '5541299751', 'ORT', 1, 0, 34),
    (42, 'EMP-00042', 2, N'Brenda', N'Galindo', N'Sierra', 'GASB710715MDFLNDA2', N'brenda.galindo@hospital.demo', '5541307062', 'ORT', 1, 1, 35),
    (43, 'EMP-00043', 2, N'Marcos', N'Espinosa', N'Lira', 'EILM741222HDFSPNA3', N'marcos.espinosa@hospital.demo', '5541314373', 'ORT', 1, 0, 36),
    (44, 'EMP-00044', 2, N'Yolanda', N'Merino', N'Cano', 'MECY770501MDFRNNA4', N'yolanda.merino@hospital.demo', '5541321684', 'ORT', 1, 0, 37),
    (45, 'EMP-00045', 2, N'Ramiro', N'Luna', N'Estrada', 'LUER801008HDFNSTA5', N'ramiro.luna@hospital.demo', '5541328995', 'PED', 1, 0, 38),
    (46, 'EMP-00046', 2, N'Alejandra', N'Pacheco', N'Varela', 'PAVA830315MDFCHCA6', N'alejandra.pacheco@hospital.demo', '5541336306', 'PED', 1, 0, 39),
    (47, 'EMP-00047', 2, N'Julio', N'Santana', N'Mejía', 'SAMJ860822HDFNTNA7', N'julio.santana@hospital.demo', '5541343617', 'PED', 1, 0, 40),
    (48, 'EMP-00048', 2, N'Verónica', N'Rosales', N'Guzmán', 'ROGV890101MDFSLSA8', N'veronica.rosales@hospital.demo', '5541350928', 'PED', 1, 0, 41);
GO

-- Consecutivos de acceso por rol, en el orden de la lista (el doctor inactivo de Dermatologia recibe el 13) xd
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_doctor OVER (ORDER BY orden) AS n INTO #a_sec_doc FROM #a_personal WHERE id_rol = 2;
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_recepcionista OVER (ORDER BY orden) AS n INTO #a_sec_rec FROM #a_personal WHERE id_rol = 3;
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_cajero OVER (ORDER BY orden) AS n INTO #a_sec_caj FROM #a_personal WHERE id_rol = 4;
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_administrador OVER (ORDER BY orden) AS n INTO #a_sec_adm FROM #a_personal WHERE id_rol = 5;
UPDATE p SET consecutivo = s.n FROM #a_personal p JOIN #a_sec_doc s ON s.orden = p.orden;
UPDATE p SET consecutivo = s.n FROM #a_personal p JOIN #a_sec_rec s ON s.orden = p.orden;
UPDATE p SET consecutivo = s.n FROM #a_personal p JOIN #a_sec_caj s ON s.orden = p.orden;
UPDATE p SET consecutivo = s.n FROM #a_personal p JOIN #a_sec_adm s ON s.orden = p.orden;
UPDATE p SET identificador =
    (CASE p.id_rol WHEN 2 THEN 'DOC-' + p.codigo_esp WHEN 3 THEN 'REC' WHEN 4 THEN 'CAJ' ELSE 'ADM' END)
    + '-' + RIGHT('00000' + CAST(p.consecutivo AS varchar(5)), 5)
FROM #a_personal p;
DROP TABLE #a_sec_doc, #a_sec_rec, #a_sec_caj, #a_sec_adm;
GO

-- Cuentas del personal; las inactivas se desactivaron hace dos meses xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, fecha_desactivacion)
SELECT id_rol, NULL, identificador, '$argon2id$v=19$m=19456,t=2,p=1$fhQu09UXN3kVRrV/lrd/bA$MQkI5gIBGYCpw3ARpI/HlvST3SxzF7WbGMOfcvaDuQU', activo, DATEADD(month, -8, @ahora),
       CASE WHEN activo = 0 THEN DATEADD(month, -2, @ahora) END
FROM #a_personal ORDER BY orden;
GO

-- Empleados: el administrador no tiene quien lo registre; recepcionistas los registra el administrador; el resto, REC-00001 xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @hoy date = CAST(dbo.fn_hora_local(@ahora) AS date);
DECLARE @cta_adm int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001');
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, activo, fecha_creacion)
SELECT c.id_cuenta_usuario, p.num_empleado, p.nombre, p.apellido_paterno, p.apellido_materno, p.curp,
       DATEADD(day, -(300 + p.orden * 5), @hoy), p.correo, p.telefono,
       CASE p.id_rol WHEN 5 THEN NULL WHEN 3 THEN @cta_adm ELSE @cta_rec1 END, p.activo, DATEADD(month, -8, @ahora)
FROM #a_personal p JOIN dbo.cuenta_usuario c ON c.identificador_institucional = p.identificador
ORDER BY p.orden;
GO

-- Doctores: cedula de 8 digitos, especialidad y especialidad del identificador iguales xd
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo, fecha_creacion)
SELECT e.id_empleado, CAST(10000000 + p.orden_doctor * 7919 AS varchar(20)), s.id_especialidad, s.id_especialidad, p.atiende_menores, p.activo, DATEADD(month, -8, SYSUTCDATETIME())
FROM #a_personal p
JOIN dbo.empleado e ON e.numero_empleado = p.num_empleado
JOIN dbo.especialidad s ON s.codigo_institucional = p.codigo_esp
WHERE p.id_rol = 2 ORDER BY p.orden_doctor;
GO

-- Consultorios: 22 activos y uno inactivo (399) sin bloques xd
INSERT INTO dbo.consultorio (codigo, nombre, piso, activo) VALUES
    ('101', N'Consultorio 101', 1, 1),
    ('102', N'Consultorio 102', 1, 1),
    ('103', N'Consultorio 103', 1, 1),
    ('104', N'Consultorio 104', 1, 1),
    ('105', N'Consultorio 105', 1, 1),
    ('108', N'Consultorio 108', 1, 1),
    ('110', N'Consultorio 110', 1, 1),
    ('112', N'Consultorio 112', 1, 1),
    ('201', N'Consultorio 201', 2, 1),
    ('202', N'Consultorio 202', 2, 1),
    ('204', N'Consultorio 204', 2, 1),
    ('206', N'Consultorio 206', 2, 1),
    ('208', N'Consultorio 208', 2, 1),
    ('212', N'Consultorio 212', 2, 1),
    ('301', N'Consultorio 301', 3, 1),
    ('302', N'Consultorio 302', 3, 1),
    ('303', N'Consultorio 303', 3, 1),
    ('304', N'Consultorio 304', 3, 1),
    ('305', N'Consultorio 305', 3, 1),
    ('308', N'Consultorio 308', 3, 1),
    ('310', N'Consultorio 310', 3, 1),
    ('311', N'Consultorio 311', 3, 1),
    ('399', N'Consultorio 399', 3, 0);
GO

-- Bloques semanales: un turno completo por doctor, dia y turno; vigentes desde hace seis meses y sin fin xd
-- Un consultorio por doctor y turno; ningun consultorio se repite en el mismo dia y turno (D-73) xd
CREATE TABLE #a_bloque (num_empleado varchar(20) NOT NULL, id_turno tinyint NOT NULL, codigo_consultorio varchar(10) NOT NULL, dia_ini tinyint NOT NULL, dia_fin tinyint NOT NULL);
INSERT INTO #a_bloque VALUES
    ('EMP-00008', 1, '204', 1, 5),
    ('EMP-00010', 1, '206', 2, 4),
    ('EMP-00010', 2, '206', 2, 4),
    ('EMP-00017', 1, '212', 1, 5),
    ('EMP-00025', 1, '208', 1, 5),
    ('EMP-00041', 1, '112', 1, 4),
    ('EMP-00045', 1, '101', 1, 5),
    ('EMP-00045', 2, '101', 1, 5),
    ('EMP-00009', 2, '102', 1, 6),
    ('EMP-00011', 2, '103', 1, 5),
    ('EMP-00012', 1, '102', 1, 5),
    ('EMP-00013', 2, '104', 1, 5),
    ('EMP-00014', 1, '103', 2, 6),
    ('EMP-00015', 2, '105', 1, 4),
    ('EMP-00016', 2, '108', 1, 5),
    ('EMP-00018', 1, '104', 1, 6),
    ('EMP-00019', 2, '110', 2, 6),
    ('EMP-00021', 1, '105', 1, 6),
    ('EMP-00022', 2, '201', 2, 6),
    ('EMP-00023', 2, '202', 1, 5),
    ('EMP-00024', 1, '108', 1, 5),
    ('EMP-00026', 2, '301', 1, 5),
    ('EMP-00027', 1, '110', 1, 5),
    ('EMP-00028', 2, '302', 1, 4),
    ('EMP-00029', 2, '303', 1, 5),
    ('EMP-00030', 1, '201', 1, 5),
    ('EMP-00031', 1, '202', 2, 6),
    ('EMP-00032', 2, '304', 1, 4),
    ('EMP-00033', 1, '301', 2, 6),
    ('EMP-00034', 2, '305', 1, 5),
    ('EMP-00035', 1, '302', 1, 5),
    ('EMP-00036', 2, '308', 1, 4),
    ('EMP-00037', 1, '310', 1, 4),
    ('EMP-00037', 2, '310', 1, 4),
    ('EMP-00038', 1, '303', 1, 5),
    ('EMP-00039', 2, '311', 1, 5),
    ('EMP-00040', 1, '304', 5, 6),
    ('EMP-00042', 2, '112', 1, 5),
    ('EMP-00043', 1, '305', 1, 5),
    ('EMP-00044', 2, '204', 2, 6),
    ('EMP-00046', 1, '308', 1, 5),
    ('EMP-00047', 2, '208', 1, 5),
    ('EMP-00048', 1, '311', 2, 6);
GO

INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, fecha_vigencia_fin, id_cuenta_creacion, fecha_creacion)
SELECT e.id_empleado, b.id_turno, d.n, t.hora_inicio, t.hora_fin, k.id_consultorio,
       DATEADD(month, -6, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)), NULL,
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'),
       DATEADD(month, -6, SYSUTCDATETIME())
FROM #a_bloque b
JOIN dbo.empleado e ON e.numero_empleado = b.num_empleado
JOIN dbo.turno t ON t.id_turno = b.id_turno
JOIN dbo.consultorio k ON k.codigo = b.codigo_consultorio
JOIN (VALUES (1),(2),(3),(4),(5),(6),(7)) d(n) ON d.n BETWEEN b.dia_ini AND b.dia_fin;
DROP TABLE #a_bloque;
GO

-- Indisponibilidades: dias completos, pasados y futuros; los doctores de la demo (Treviño, Ibarra, Luna) quedan libres 3 semanas xd
INSERT INTO dbo.indisponibilidad_doctor (id_doctor, fecha_inicio, fecha_fin, motivo, id_cuenta_creacion, fecha_creacion)
SELECT e.id_empleado, DATEADD(day, v.d1, h.hoy), DATEADD(day, v.d2, h.hoy), v.motivo, c.id_cuenta_usuario, DATEADD(day, -45, SYSUTCDATETIME())
FROM (VALUES
    ('EMP-00012', -40, -38, N'Congreso de dermatología'),
    ('EMP-00013', -20, -20, N'Cita médica personal'),
    ('EMP-00016', -12, -10, N'Capacitación institucional'),
    ('EMP-00017', -5, -5, N'Permiso administrativo'),
    ('EMP-00025', -30, -26, N'Vacaciones'),
    ('EMP-00029', 24, 26, N'Congreso de nutrición'),
    ('EMP-00034', 28, 35, N'Vacaciones'),
    ('EMP-00038', 22, 22, N'Capacitación institucional'),
    ('EMP-00041', -3, -2, N'Incapacidad médica'),
    ('EMP-00046', 30, 31, N'Permiso por duelo')
) v(num, d1, d2, motivo)
CROSS JOIN (SELECT CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date) AS hoy) h
JOIN dbo.empleado e ON e.numero_empleado = v.num
JOIN dbo.cuenta_usuario c ON c.identificador_institucional = 'REC-00001';
GO

-- Servicios: 4 generales, 26 de especialidad y el servicio personalizado (31); Crioterapia queda inactivo xd
INSERT INTO dbo.servicio (nombre, precio, ambito, descripcion, reservable_en_linea, requiere_receta, es_personalizado, activo) VALUES
    (N'Análisis de sangre (Biometría hemática)', 180.00, 'general', N'Conteo de células de la sangre.', 1, 0, 0, 1),
    (N'Química sanguínea', 320.00, 'general', N'Glucosa, urea, creatinina y colesterol.', 1, 0, 0, 1),
    (N'Examen general de orina', 150.00, 'general', N'Análisis físico, químico y microscópico de la orina.', 1, 0, 0, 1),
    (N'Radiografía de tórax', 420.00, 'general', N'Imagen de tórax en dos proyecciones.', 1, 0, 0, 1),
    (N'Electrocardiograma', 450.00, 'specialty', N'Registro de la actividad eléctrica del corazón.', 1, 0, 0, 1),
    (N'Ecocardiograma', 1800.00, 'specialty', N'Ultrasonido del corazón.', 1, 0, 0, 1),
    (N'Prueba de esfuerzo', 1500.00, 'specialty', N'Electrocardiograma durante ejercicio controlado.', 1, 0, 0, 1),
    (N'Biopsia de piel', 1200.00, 'specialty', N'Toma de muestra de piel para estudio.', 1, 0, 0, 1),
    (N'Crioterapia', 600.00, 'specialty', N'Tratamiento de lesiones con nitrógeno líquido.', 1, 0, 0, 0),
    (N'Dermatoscopia', 500.00, 'specialty', N'Revisión de lesiones con dermatoscopio.', 1, 0, 0, 1),
    (N'Papanicolaou', 380.00, 'specialty', N'Citología cervical.', 1, 0, 0, 1),
    (N'Ultrasonido pélvico', 900.00, 'specialty', N'Ultrasonido de útero y ovarios.', 1, 0, 0, 1),
    (N'Colposcopia', 1100.00, 'specialty', N'Exploración del cuello uterino.', 1, 0, 0, 1),
    (N'Depuración de creatinina', 480.00, 'specialty', N'Medición de la función renal en orina de 24 horas.', 1, 0, 0, 1),
    (N'Ultrasonido renal', 850.00, 'specialty', N'Ultrasonido de riñones y vías urinarias.', 1, 0, 0, 1),
    (N'Electrolitos séricos', 360.00, 'specialty', N'Sodio, potasio, cloro y calcio.', 1, 0, 0, 1),
    (N'Bioimpedancia', 350.00, 'specialty', N'Composición corporal por bioimpedancia.', 1, 0, 0, 1),
    (N'Plan de alimentación', 700.00, 'specialty', N'Plan personalizado de alimentación.', 1, 0, 0, 1),
    (N'Antropometría completa', 300.00, 'specialty', N'Medidas corporales y pliegues cutáneos.', 1, 0, 0, 1),
    (N'Examen de agudeza visual', 250.00, 'specialty', N'Medición de la agudeza visual.', 1, 0, 0, 1),
    (N'Tonometría', 400.00, 'specialty', N'Medición de la presión intraocular.', 1, 0, 0, 1),
    (N'Fondo de ojo', 650.00, 'specialty', N'Revisión de la retina con dilatación.', 1, 0, 0, 1),
    (N'Marcadores tumorales', 2500.00, 'specialty', N'Panel de marcadores tumorales en sangre.', 1, 0, 0, 1),
    (N'Mastografía', 1300.00, 'specialty', N'Estudio de imagen de mama.', 1, 0, 0, 1),
    (N'Radiografía de rodilla', 480.00, 'specialty', N'Imagen de la rodilla en dos proyecciones.', 1, 0, 0, 1),
    (N'Densitometría ósea', 1400.00, 'specialty', N'Medición de la densidad de los huesos.', 1, 0, 0, 1),
    (N'Rehabilitación física', 550.00, 'specialty', N'Sesión de rehabilitación con terapeuta.', 1, 0, 0, 1),
    (N'Tamiz neonatal', 950.00, 'specialty', N'Detección de enfermedades metabólicas del recién nacido.', 1, 0, 0, 1),
    (N'Vacunación infantil', 400.00, 'specialty', N'Aplicación del esquema de vacunación.', 1, 0, 0, 1),
    (N'Inyección', 150.00, 'specialty', N'Aplicación de medicamento inyectable indicado por receta.', 1, 1, 0, 1),
    (N'Servicio personalizado', 100.00, 'general', N'Servicio fuera del catálogo que describe el paciente o recepción.', 0, 0, 1, 1);
GO

-- Especialidad de cada servicio de especialidad (26 filas; la de Crioterapia queda inactiva por ser un servicio inactivo) xd
INSERT INTO dbo.especialidad_servicio (id_especialidad, id_servicio, activo, fecha_creacion)
SELECT e.id_especialidad, s.id_servicio, v.activo, DATEADD(month, -6, SYSUTCDATETIME())
FROM (VALUES
    ('CAR', N'Electrocardiograma', 1),
    ('CAR', N'Ecocardiograma', 1),
    ('CAR', N'Prueba de esfuerzo', 1),
    ('DER', N'Biopsia de piel', 1),
    ('DER', N'Crioterapia', 0),
    ('DER', N'Dermatoscopia', 1),
    ('GIN', N'Papanicolaou', 1),
    ('GIN', N'Ultrasonido pélvico', 1),
    ('GIN', N'Colposcopia', 1),
    ('NEF', N'Depuración de creatinina', 1),
    ('NEF', N'Ultrasonido renal', 1),
    ('NEF', N'Electrolitos séricos', 1),
    ('NUT', N'Bioimpedancia', 1),
    ('NUT', N'Plan de alimentación', 1),
    ('NUT', N'Antropometría completa', 1),
    ('OFT', N'Examen de agudeza visual', 1),
    ('OFT', N'Tonometría', 1),
    ('OFT', N'Fondo de ojo', 1),
    ('ONC', N'Marcadores tumorales', 1),
    ('ONC', N'Mastografía', 1),
    ('ORT', N'Radiografía de rodilla', 1),
    ('ORT', N'Densitometría ósea', 1),
    ('ORT', N'Rehabilitación física', 1),
    ('PED', N'Tamiz neonatal', 1),
    ('PED', N'Vacunación infantil', 1),
    ('PED', N'Inyección', 1)
) v(codigo, nombre, activo)
JOIN dbo.especialidad e ON e.codigo_institucional = v.codigo
JOIN dbo.servicio s ON s.nombre = v.nombre;
GO

-- Medicamentos con la existencia FINAL; el modulo C inserta entradas y ventas cuya suma por medicamento es exactamente esta existencia xd
INSERT INTO dbo.medicamento (nombre, presentacion, unidad_venta, precio_unitario, existencia, clase_dispensacion, requiere_receta, es_antibiotico, activo) VALUES
    (N'Losartán', N'Tabletas 50 mg, caja con 30', N'Caja', 185.00, 42, 'III', 1, 0, 1),
    (N'Metformina', N'Tabletas 850 mg, caja con 30', N'Caja', 70.00, 60, 'III', 1, 0, 1),
    (N'Amoxicilina', N'Cápsulas 500 mg, caja con 12', N'Caja', 120.00, 81, 'IV', 1, 1, 1),
    (N'Cefalexina', N'Cápsulas 500 mg, caja con 12', N'Caja', 210.00, 0, 'IV', 1, 1, 1),
    (N'Omeprazol', N'Cápsulas 20 mg, caja con 14', N'Caja', 95.00, 75, 'III', 1, 0, 1),
    (N'Ibuprofeno', N'Tabletas 400 mg, caja con 20', N'Caja', 60.00, 120, 'V', 0, 0, 1),
    (N'Paracetamol', N'Tabletas 500 mg, caja con 20', N'Caja', 45.00, 150, 'VI', 0, 0, 1),
    (N'Ácido acetilsalicílico', N'Tabletas 100 mg, caja con 30', N'Caja', 40.00, 90, 'VI', 0, 0, 1),
    (N'Loratadina', N'Tabletas 10 mg, caja con 10', N'Caja', 80.00, 55, 'V', 0, 0, 1),
    (N'Salbutamol', N'Inhalador 100 mcg, 200 dosis', N'Pieza', 165.00, 18, 'III', 1, 0, 1);
GO

-- Pacientes: tabla de trabajo; las edades son relativas a hoy (Lucia 34, Mateo 8, Valeria 18 anos y 2 meses) xd
CREATE TABLE #a_pac
(
    clave varchar(12) NOT NULL, nombre nvarchar(60) NOT NULL, apellido_paterno nvarchar(60) NOT NULL, apellido_materno nvarchar(60) NULL,
    meses_edad int NOT NULL, dias_extra int NOT NULL, sexo char(1) NOT NULL, curp_pre char(4) NOT NULL, curp_post char(7) NOT NULL,
    correo nvarchar(254) NULL, telefono varchar(20) NOT NULL, activo bit NOT NULL, registro varchar(12) NOT NULL,
    id_paciente int NULL, id_cuenta int NULL
);
INSERT INTO #a_pac (clave, nombre, apellido_paterno, apellido_materno, meses_edad, dias_extra, sexo, curp_pre, curp_post, correo, telefono, activo, registro) VALUES
    ('lucia', N'Lucía', N'Hernández', N'Ortega', 411, 5, 'M', 'HEOL', 'DFRNNA0', N'lucia.hernandez@correo.demo', '5542462200', 1, 'self'),
    ('mateo', N'Mateo', N'Hernández', N'Ortega', 100, 9, 'H', 'HEOM', 'DFRNNA1', NULL, '5542469511', 1, 'lucia'),
    ('valeria', N'Valeria', N'Hernández', N'Ortega', 218, 3, 'M', 'HEOV', 'DFRNNA2', NULL, '5542476822', 1, 'lucia'),
    ('javier', N'Javier', N'Ramírez', N'Soto', 547, 12, 'H', 'RASJ', 'DFMRZA3', N'javier.ramirez@correo.demo', '5542484133', 1, 'self'),
    ('teresa', N'Teresa', N'Galindo', N'Ruiz', 745, 20, 'M', 'GART', 'DFLNDA4', NULL, '5542491444', 1, 'rec'),
    ('rodrigo', N'Rodrigo', N'Paredes', N'Luna', 477, 2, 'H', 'PALR', 'DFRDSA5', N'rodrigo.paredes@correo.demo', '5542498755', 0, 'self'),
    ('sofia', N'Sofía', N'Mendoza', N'Cruz', 353, 17, 'M', 'MECS', 'DFNDZA6', N'sofia.mendoza@correo.demo', '5542506066', 1, 'self'),
    ('emilio', N'Emilio', N'Castañeda', N'Vidal', 626, 8, 'H', 'CAVE', 'DFSTXA7', N'emilio.castaneda@correo.demo', '5542513377', 1, 'self'),
    ('camila', N'Camila', N'Ríos', N'Barrera', 503, 25, 'M', 'RIBC', 'DFSRRA8', N'camila.rios@correo.demo', '5542520688', 1, 'self'),
    ('diego', N'Diego', N'Salazar', N'Núñez', 462, 14, 'H', 'SAND', 'DFLZRA9', N'diego.salazar@correo.demo', '5542527999', 1, 'self'),
    ('anapaula', N'Ana Paula', N'Ibáñez', N'Roldán', 332, 6, 'M', 'IARA', 'DFBXZA0', N'anapaula.ibanez@correo.demo', '5542535310', 1, 'self'),
    ('hugo', N'Hugo', N'Barajas', N'Téllez', 807, 19, 'H', 'BATH', 'DFRJSA1', N'hugo.barajas@correo.demo', '5542542621', 1, 'self'),
    ('fernanda', N'Fernanda', N'Castañeda', N'Ruiz', 232, 11, 'M', 'CARF', 'DFSTXA2', N'fernanda.castaneda@correo.demo', '5542549932', 1, 'self'),
    ('isabela', N'Isabela', N'Montes', N'Pérez', 150, 22, 'M', 'MOPI', 'DFNTSA3', NULL, '5542557243', 1, 'rec'),
    ('santiago', N'Santiago', N'Ríos', N'Barrera', 63, 10, 'H', 'RIBS', 'DFSRRA4', NULL, '5542564554', 1, 'camila'),
    ('leonardo', N'Leonardo', N'Ramírez', N'Aguirre', 181, 4, 'H', 'RAAL', 'DFMRZA5', NULL, '5542571865', 1, 'javier'),
    ('paula', N'Paula', N'Salazar', N'Gil', 118, 28, 'M', 'SAGP', 'DFLZRA6', NULL, '5542579176', 1, 'diego'),
    ('bruno', N'Bruno', N'Ibáñez', N'Rojas', 86, 16, 'H', 'IARB', 'DFBXZA7', NULL, '5542586487', 1, 'anapaula'),
    ('dulce', N'Dulce', N'Barajas', N'Mora', 128, 7, 'M', 'BAMD', 'DFRJSA8', NULL, '5542593798', 1, 'hugo');
GO

-- Cuentas de paciente (las de personas sin cuenta no existen); Rodrigo queda inactivo xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, fecha_desactivacion)
SELECT 1, correo, NULL, '$argon2id$v=19$m=19456,t=2,p=1$fhQu09UXN3kVRrV/lrd/bA$MQkI5gIBGYCpw3ARpI/HlvST3SxzF7WbGMOfcvaDuQU', activo, DATEADD(month, -7, SYSUTCDATETIME()),
       CASE WHEN activo = 0 THEN DATEADD(month, -1, SYSUTCDATETIME()) END
FROM #a_pac WHERE correo IS NOT NULL ORDER BY clave;
UPDATE p SET id_cuenta = c.id_cuenta_usuario FROM #a_pac p JOIN dbo.cuenta_usuario c ON c.correo_acceso = p.correo;
GO

-- Pacientes: genero y CURP segun el sexo y la fecha de nacimiento; los menores y las personas registradas por recepcion no tienen cuenta xd
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, correo_contacto, telefono, id_cuenta_registro, fecha_vinculacion_cuenta, activo, fecha_creacion)
SELECT p.id_cuenta, p.nombre, p.apellido_paterno, p.apellido_materno,
       DATEADD(day, -p.dias_extra, DATEADD(month, -p.meses_edad, @hoy)),
       CASE p.sexo WHEN 'M' THEN 'female' ELSE 'male' END,
       p.curp_pre + CONVERT(char(6), DATEADD(day, -p.dias_extra, DATEADD(month, -p.meses_edad, @hoy)), 12) + p.sexo + p.curp_post,
       p.correo, p.telefono,
       CASE WHEN p.registro = 'self' THEN NULL WHEN p.registro = 'rec' THEN @cta_rec1 ELSE (SELECT t.id_cuenta FROM #a_pac t WHERE t.clave = p.registro) END,
       CASE WHEN p.id_cuenta IS NOT NULL THEN DATEADD(month, -7, SYSUTCDATETIME()) END,
       p.activo, DATEADD(month, -7, SYSUTCDATETIME())
FROM #a_pac p ORDER BY p.clave;
UPDATE p SET id_paciente = x.id_paciente FROM #a_pac p JOIN dbo.paciente x ON LEFT(x.curp, 4) = p.curp_pre;
GO

-- Tutores (10): con cuenta los de Lucia, Camila, Javier, Diego, Ana Paula, Hugo, Emilio y Sofia; sin cuenta Teresa y Marcos Pineda Sol xd
CREATE TABLE #a_tut (clave varchar(12) NOT NULL, id_tutor int NULL);
INSERT INTO #a_tut (clave) VALUES ('lucia'), ('teresa'), ('camila'), ('javier'), ('diego'), ('anapaula'), ('hugo'), ('emilio'), ('sofia'), ('marcos');
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
SELECT p.id_cuenta, p.nombre, p.apellido_paterno, p.apellido_materno, x.fecha_nacimiento, x.genero, p.correo, CASE WHEN p.correo IS NULL THEN p.telefono END,
       CASE WHEN p.id_cuenta IS NULL THEN @cta_rec1 END, DATEADD(month, -7, SYSUTCDATETIME())
FROM #a_tut t JOIN #a_pac p ON p.clave = t.clave JOIN dbo.paciente x ON x.id_paciente = p.id_paciente ORDER BY t.clave;
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
VALUES (NULL, N'Marcos', N'Pineda', N'Sol', DATEADD(year, -36, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)), 'male', NULL, '5551234567', @cta_rec1, DATEADD(month, -5, SYSUTCDATETIME()));
-- Identificador de tutor por clave: con cuenta por cuenta, sin cuenta por nombre xd
UPDATE t SET id_tutor = u.id_tutor FROM #a_tut t JOIN #a_pac p ON p.clave = t.clave JOIN dbo.tutor u ON u.id_cuenta_usuario = p.id_cuenta WHERE p.id_cuenta IS NOT NULL;
UPDATE t SET id_tutor = u.id_tutor FROM #a_tut t JOIN #a_pac p ON p.clave = t.clave JOIN dbo.tutor u ON u.id_cuenta_usuario IS NULL AND u.nombre = p.nombre AND u.apellido_paterno = p.apellido_paterno WHERE p.id_cuenta IS NULL;
UPDATE t SET id_tutor = (SELECT id_tutor FROM dbo.tutor WHERE apellido_paterno = N'Pineda' AND nombre = N'Marcos') FROM #a_tut t WHERE t.clave = 'marcos';
GO

-- Vinculos menor-tutor: 8 activos y 3 terminados (desvinculado, y Fernanda al vincular su cuenta adulta) xd
-- Valeria cumplio 18 anos y su vinculo sigue activo: el agendado debe rechazarlo xd
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, fecha_vinculacion, id_cuenta_vincula, fecha_desvinculacion, id_cuenta_desvincula, motivo_fin)
SELECT m.id_paciente, t.id_tutor, v.parentesco, v.activo, DATEADD(day, -v.dias_vinc, SYSUTCDATETIME()),
       COALESCE(tp.id_cuenta, @cta_rec1),
       CASE WHEN v.activo = 0 THEN DATEADD(day, -v.dias_fin, SYSUTCDATETIME()) END,
       CASE WHEN v.activo = 0 THEN COALESCE(tp.id_cuenta, @cta_rec1) END,
       v.motivo
FROM (VALUES
    ('mateo',    'lucia',    N'Madre',  1, 200, NULL, NULL),
    ('valeria',  'lucia',    N'Madre',  1, 200, NULL, NULL),
    ('isabela',  'teresa',   N'Abuela', 1, 150, NULL, NULL),
    ('santiago', 'camila',   N'Madre',  1, 180, NULL, NULL),
    ('leonardo', 'javier',   N'Padre',  1, 160, NULL, NULL),
    ('paula',    'diego',    N'Padre',  1, 140, NULL, NULL),
    ('bruno',    'anapaula', N'Madre',  1, 120, NULL, NULL),
    ('dulce',    'hugo',     N'Abuelo', 1, 100, NULL, NULL),
    ('isabela',  'hugo',     N'Abuelo', 0, 190, 160, 'unlinked'),
    ('santiago', 'sofia',    N'Tía',    0, 175, 150, 'unlinked'),
    ('fernanda', 'emilio',   N'Padre',  0, 210,  90, 'adult_account_linked')
) v(menor, tutor, parentesco, activo, dias_vinc, dias_fin, motivo)
JOIN #a_pac m ON m.clave = v.menor JOIN #a_tut t ON t.clave = v.tutor JOIN #a_pac tp ON tp.clave = v.tutor;
GO

-- Registros de salud autorreportados: uno por paciente con quien reporta (el menor lo reporta su tutor) y cuatro actualizaciones xd
INSERT INTO dbo.registro_salud_autorreportado (id_paciente, estatura_cm, peso_kg, contexto_registro, id_cuenta_reporta, fecha_reporte)
SELECT p.id_paciente, v.estatura, v.peso, v.contexto,
       COALESCE(p.id_cuenta, (SELECT r.id_cuenta FROM #a_pac r WHERE r.clave = p.registro), (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001')),
       DATEADD(day, -v.dias, SYSUTCDATETIME())
FROM (VALUES
    ('lucia', 163.0, 64.50, 'registration', 210), ('mateo', 128.0, 26.00, 'registration', 200), ('valeria', 165.0, 58.00, 'registration', 200),
    ('javier', 176.5, 82.30, 'registration', 190), ('rodrigo', 172.0, 90.10, 'registration', 180), ('sofia', 160.0, 55.00, 'registration', 175),
    ('emilio', 170.0, 78.40, 'registration', 170), ('camila', 158.5, 61.20, 'registration', 165), ('diego', 180.0, 85.00, 'registration', 160),
    ('anapaula', 166.0, 59.90, 'registration', 150), ('hugo', 168.0, 72.60, 'registration', 140), ('fernanda', 162.0, 57.30, 'registration', 130),
    ('santiago', 108.0, 18.50, 'registration', 120), ('paula', 135.0, 31.00, 'registration', 110),
    ('lucia', 163.0, 63.80, 'profile_update', 60), ('javier', 176.5, 80.90, 'profile_update', 45), ('mateo', 130.0, 27.50, 'profile_update', 30), ('hugo', 168.0, 71.80, 'profile_update', 20)
) v(clave, estatura, peso, contexto, dias)
JOIN #a_pac p ON p.clave = v.clave;
GO

-- Expedientes: uno por paciente; los que tienen alergias registradas llevan estado 'recorded' (el modulo B inserta sus alergias) xd
INSERT INTO dbo.expediente_medico (id_paciente, tipo_sangre, estado_alergias, fecha_creacion)
SELECT p.id_paciente, v.sangre, v.alergias, DATEADD(month, -7, SYSUTCDATETIME())
FROM (VALUES
    ('lucia','O+','recorded'), ('mateo','O+','recorded'), ('valeria','A+','none_known'), ('javier','B+','recorded'), ('teresa','A-','recorded'),
    ('rodrigo','O-','none_known'), ('sofia','AB+','recorded'), ('emilio','A+','recorded'), ('camila','O+','recorded'), ('diego','B-','recorded'),
    ('anapaula','O+','recorded'), ('hugo','A+','recorded'), ('fernanda','O+','unknown'), ('isabela','B+','none_known'), ('santiago','O+','unknown'),
    ('leonardo','A+','none_known'), ('paula','O-','unknown'), ('bruno','AB-','unknown'), ('dulce','O+','none_known')
) v(clave, sangre, alergias)
JOIN #a_pac p ON p.clave = v.clave;
GO

-- Clientes sin cuenta (10): nueve adultos con un solo medio de contacto y un menor con tutor Marcos Pineda Sol xd
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, apellido_materno, genero, fecha_nacimiento, telefono, correo_contacto, id_tutor, parentesco_tutor, id_cuenta_registro, fecha_creacion)
SELECT v.nombre, v.pat, v.mat, v.genero, DATEADD(year, -v.anios, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)), v.tel, v.correo,
       CASE WHEN v.tutor = 1 THEN (SELECT id_tutor FROM dbo.tutor WHERE apellido_paterno = N'Pineda' AND nombre = N'Marcos') END,
       CASE WHEN v.tutor = 1 THEN N'Padre' END,
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = CASE WHEN v.cuenta_rec = 2 THEN 'REC-00002' ELSE 'REC-00001' END),
       DATEADD(day, -v.dias, SYSUTCDATETIME())
FROM (VALUES
    (N'Aurelio', N'Becerra', N'Lara', 'male', 47, '5552001001', NULL, 0, 1, 120),
    (N'Beatriz', N'Cabrera', N'Soto', 'female', 33, NULL, N'beatriz.cabrera@correo.demo', 0, 2, 110),
    (N'Cristian', N'Dávila', N'Mora', 'male', 28, '5552001003', NULL, 0, 1, 100),
    (N'Dalia', N'Estrada', N'Pons', 'female', 55, NULL, N'dalia.estrada@correo.demo', 0, 2, 90),
    (N'Ernesto', N'Fierro', N'Gil', 'male', 61, '5552001005', NULL, 0, 1, 80),
    (N'Flor', N'Granados', N'Ibarra', 'female', 24, NULL, N'flor.granados@correo.demo', 0, 1, 70),
    (N'Gonzalo', N'Heredia', N'Cano', 'male', 72, '5552001007', NULL, 0, 2, 60),
    (N'Helena', N'Iturbe', N'Salas', 'female', 39, NULL, N'helena.iturbe@correo.demo', 0, 1, 50),
    (N'Iván', N'Jaramillo', N'Ortiz', 'male', 19, '5552001009', NULL, 0, 2, 40),
    (N'Joel', N'Pineda', N'Vera', 'male', 6, NULL, NULL, 1, 1, 30)
) v(nombre, pat, mat, genero, anios, tel, correo, tutor, cuenta_rec, dias);
GO
-- Bitacora de cuentas: alta e identificador de cada cuenta del personal (96 filas); el administrador lo da de alta el sistema xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, e.id_empleado, v.tipo, NULL,
       CASE v.tipo WHEN 'account_created' THEN r.codigo ELSE c.identificador_institucional END,
       CASE p.id_rol WHEN 5 THEN 'system' WHEN 3 THEN 'administrator' ELSE 'receptionist' END,
       CASE p.id_rol WHEN 5 THEN NULL WHEN 3 THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001')
            ELSE (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001') END,
       '10.0.0.' + CAST(10 + p.orden % 40 AS varchar(3)), NULL, c.fecha_creacion
FROM #a_personal p
JOIN dbo.cuenta_usuario c ON c.identificador_institucional = p.identificador
JOIN dbo.empleado e ON e.id_cuenta_usuario = c.id_cuenta_usuario
JOIN dbo.rol r ON r.id_rol = p.id_rol
CROSS JOIN (VALUES ('account_created'), ('identifier_issued')) v(tipo);
GO

-- Bitacora: doctores que atienden menores, desactivaciones con motivo, registro y vinculacion de pacientes xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, e.id_empleado, NULL, 'attends_minors_set', '0', '1', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, DATEADD(month, -8, SYSUTCDATETIME())
FROM dbo.doctor d JOIN dbo.empleado e ON e.id_empleado = d.id_doctor JOIN dbo.cuenta_usuario c ON c.id_cuenta_usuario = e.id_cuenta_usuario
WHERE d.atiende_menores = 1;

INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, e.id_empleado, NULL, 'deactivated', 'activa', 'inactiva',
       CASE WHEN c.identificador_institucional LIKE 'REC-%' THEN 'administrator' ELSE 'receptionist' END,
       CASE WHEN c.identificador_institucional LIKE 'REC-%' THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001')
            ELSE (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001') END,
       '10.0.0.15', N'Baja del personal de prueba', c.fecha_desactivacion
FROM dbo.cuenta_usuario c JOIN dbo.empleado e ON e.id_cuenta_usuario = c.id_cuenta_usuario
WHERE c.activo = 0 AND c.id_rol IN (2, 3, 4);

INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, p.id_paciente, 'deactivated', 'activa', 'inactiva', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.15',
       N'El paciente pidió cerrar su cuenta', c.fecha_desactivacion
FROM dbo.paciente p JOIN dbo.cuenta_usuario c ON c.id_cuenta_usuario = p.id_cuenta_usuario WHERE p.activo = 0;

-- Alta presencial de Teresa Galindo Ruiz y vinculacion de la cuenta adulta de Fernanda Castaneda Ruiz xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT NULL, p.id_paciente, 'record_registered', N'paciente sin cuenta', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, p.fecha_creacion
FROM #a_pac a JOIN dbo.paciente p ON p.id_paciente = a.id_paciente WHERE a.clave IN ('teresa', 'isabela');
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT p.id_cuenta_usuario, p.id_paciente, 'adult_account_linked', N'cuenta adulta vinculada', 'patient', p.id_cuenta_usuario, '189.203.10.20', NULL, DATEADD(day, -90, SYSUTCDATETIME())
FROM #a_pac a JOIN dbo.paciente p ON p.id_paciente = a.id_paciente WHERE a.clave = 'fernanda';
GO

DROP TABLE #a_personal, #a_pac, #a_tut;
GO

-- ===== Módulo B ===== xd
-- ============================================================ xd
-- 007 (fragmento B): datos de prueba de citas, pagos, consultas y cuentas de seguimiento xd
-- Datos ficticios y deterministas anclados a la fecha de ejecucion (hoy en hora local). xd
-- Requiere 001 a 006 y el fragmento A ya cargado; correr una sola vez, si ya hay citas de los pacientes de prueba se aborta. xd
-- Las citas futuras se crean solo con usp_agendar_cita_con_referencia y horarios de fn_horarios_doctor; las pasadas se insertan con datos congelados. xd
-- Pacientes y doctores se buscan por prefijo de CURP (4 letras) e identificador institucional, nunca por llaves numericas. xd
-- Los pacientes de la demostracion quedan libres: Lucia sin citas activas con Trevino, Ibarra ni Luna, y Mateo sin citas con Luna. xd
-- Las tablas #b_* son de trabajo y se borran al final. xd
-- ============================================================ xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para los indices filtrados xd
GO

-- Aborta si el fragmento ya se cargo antes xd
IF EXISTS (SELECT 1 FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
           WHERE p.nombre NOT LIKE N'Prueba%'
             AND LEFT(p.curp, 4) IN ('HEOL','RASJ','PALR','MECS','CAVE','RIBC','SAND','IARA','BATH','CARF','HEOM','GART','MOPI','RIBS','RAAL','SAGP','IARB','BAMD'))
    RAISERROR(N'Los datos de prueba del fragmento B ya existen.', 16, 1);
GO

-- Busquedas de trabajo: cuentas de recepcion, pacientes y doctores xd
CREATE TABLE #b_n (n int NOT NULL PRIMARY KEY);
INSERT INTO #b_n (n)
SELECT TOP (400) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b;

CREATE TABLE #b_cta (clave varchar(20) NOT NULL PRIMARY KEY, id_cuenta int NOT NULL);
INSERT INTO #b_cta (clave, id_cuenta)
SELECT identificador_institucional, id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional IN ('ADM-00001', 'REC-00001', 'REC-00002');

CREATE TABLE #b_pac
(
    prefijo char(4) NOT NULL PRIMARY KEY, id_paciente int NOT NULL, id_expediente int NOT NULL, nacimiento date NOT NULL,
    nombre_completo nvarchar(180) NOT NULL, id_cuenta_propia int NULL, id_tutor int NULL, id_cuenta_tutor int NULL,
    id_cuenta_agenda int NOT NULL, es_recepcion bit NOT NULL, es_menor bit NOT NULL
);
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
DECLARE @rec1 int = (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001');
INSERT INTO #b_pac (prefijo, id_paciente, id_expediente, nacimiento, nombre_completo, id_cuenta_propia, id_tutor, id_cuenta_tutor, id_cuenta_agenda, es_recepcion, es_menor)
SELECT LEFT(p.curp, 4), p.id_paciente, e.id_expediente_medico, p.fecha_nacimiento,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''),
       p.id_cuenta_usuario, t.id_tutor, t.id_cuenta_usuario,
       CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN COALESCE(t.id_cuenta_usuario, @rec1)
            ELSE COALESCE(p.id_cuenta_usuario, @rec1) END,
       CASE WHEN COALESCE(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN t.id_cuenta_usuario ELSE p.id_cuenta_usuario END, 0) = 0 THEN 1 ELSE 0 END,
       CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END
FROM dbo.paciente AS p
JOIN dbo.expediente_medico AS e ON e.id_paciente = p.id_paciente
LEFT JOIN dbo.paciente_tutor AS pt ON pt.id_paciente = p.id_paciente AND pt.activo = 1
LEFT JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
WHERE p.nombre NOT LIKE N'Prueba%'
  AND LEFT(p.curp, 4) IN ('HEOL','RASJ','PALR','MECS','CAVE','RIBC','SAND','IARA','BATH','CARF','HEOM','GART','MOPI','RIBS','RAAL','SAGP','IARB','BAMD');
IF (SELECT COUNT(*) FROM #b_pac) <> 18 RAISERROR(N'No se encontraron los 18 pacientes de prueba del fragmento A.', 16, 1);

CREATE TABLE #b_doc
(
    ident varchar(20) NOT NULL PRIMARY KEY, id_doctor int NOT NULL, id_especialidad smallint NOT NULL, codigo char(3) NOT NULL,
    id_cuenta int NOT NULL, cedula varchar(20) NOT NULL, nombre nvarchar(200) NOT NULL
);
INSERT INTO #b_doc (ident, id_doctor, id_especialidad, codigo, id_cuenta, cedula, nombre)
SELECT cu.identificador_institucional, d.id_doctor, d.id_especialidad, s.codigo_institucional, cu.id_cuenta_usuario, d.cedula_profesional, dbo.fn_nombre_doctor(d.id_doctor)
FROM dbo.doctor AS d
JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad
WHERE cu.identificador_institucional LIKE 'DOC-%';
GO

-- Plan de las citas pasadas: estado final, paciente, doctor, dias minimos hacia atras y hora local de inicio xd
-- h: horas antes del inicio de la cancelacion; pg: 0 sin pago, 1 pagada, 2 pago tardio; caso: aw en espera, fu seguimiento, rf reembolso xd
CREATE TABLE #b_plan
(
    k int NOT NULL PRIMARY KEY, estado tinyint NOT NULL, pac char(4) NOT NULL, doc varchar(20) NOT NULL, dmin smallint NOT NULL, hhmm char(5) NOT NULL,
    h smallint NULL, pg tinyint NOT NULL, caso char(2) NULL, tipo varchar(12) NULL, parcial bit NOT NULL, repl bit NOT NULL, rej bit NOT NULL
);
INSERT INTO #b_plan (k, estado, pac, doc, dmin, hhmm, h, pg, caso, tipo, parcial, repl, rej) VALUES
    -- Atendidas (6) xd
    (1, 6, 'HEOL', 'DOC-MGE-00014', 20, '09:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (2, 6, 'HEOL', 'DOC-GIN-00010', 45, '08:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (3, 6, 'RASJ', 'DOC-CAR-00004', 12, '15:00', NULL, 1, NULL, NULL, 0, 0, 1),
    (4, 6, 'RASJ', 'DOC-MGE-00017', 40, '10:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (5, 6, 'CAVE', 'DOC-NEF-00018', 9, '08:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (6, 6, 'CAVE', 'DOC-MGE-00014', 33, '11:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (7, 6, 'BATH', 'DOC-ONC-00030', 15, '10:00', NULL, 1, NULL, NULL, 0, 0, 1),
    (8, 6, 'BATH', 'DOC-CAR-00003', 28, '16:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (9, 6, 'RIBC', 'DOC-DER-00005', 11, '09:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (10, 6, 'MECS', 'DOC-GIN-00009', 7, '14:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (11, 6, 'SAND', 'DOC-ORT-00036', 18, '07:30', NULL, 1, NULL, NULL, 0, 0, 1),
    (12, 6, 'GART', 'DOC-ORT-00037', 25, '17:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (13, 6, 'HEOM', 'DOC-PED-00039', 14, '09:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (15, 6, 'MOPI', 'DOC-PED-00040', 21, '15:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (16, 6, 'RIBS', 'DOC-PED-00041', 16, '08:00', NULL, 1, NULL, NULL, 0, 0, 1),
    (17, 6, 'RAAL', 'DOC-ORT-00035', 30, '14:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (18, 6, 'SAGP', 'DOC-PED-00039', 35, '11:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (19, 6, 'IARB', 'DOC-PED-00040', 10, '16:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (20, 6, 'BAMD', 'DOC-NUT-00023', 24, '09:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (21, 6, 'IARA', 'DOC-NUT-00022', 13, '14:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (22, 6, 'CARF', 'DOC-OFT-00028', 19, '10:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (23, 6, 'PALR', 'DOC-MGE-00016', 60, '15:00', NULL, 1, NULL, NULL, 0, 0, 0),
    -- No acudio (7); las seis primeras tienen cita de reemplazo xd
    (24, 7, 'RIBC', 'DOC-CAR-00004', 6, '16:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (25, 7, 'SAND', 'DOC-NEF-00019', 8, '14:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (26, 7, 'CARF', 'DOC-GIN-00011', 5, '09:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (27, 7, 'MECS', 'DOC-NUT-00025', 4, '15:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (28, 7, 'RIBS', 'DOC-NUT-00023', 9, '10:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (29, 7, 'MOPI', 'DOC-OFT-00026', 3, '08:30', NULL, 1, NULL, NULL, 0, 1, 0),
    (30, 7, 'BATH', 'DOC-OFT-00027', 22, '17:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (31, 7, 'PALR', 'DOC-ONC-00031', 70, '09:00', NULL, 1, NULL, NULL, 0, 0, 0),
    -- Atencion incompleta (8) xd
    (32, 8, 'HEOL', 'DOC-MGE-00014', 2, '09:00', NULL, 1, 'aw', 'doctor', 1, 0, 0),
    (33, 8, 'RASJ', 'DOC-MGE-00017', 3, '10:30', NULL, 1, 'aw', 'receptionist', 0, 0, 0),
    (34, 8, 'CAVE', 'DOC-CAR-00003', 20, '10:00', NULL, 1, 'fu', 'doctor', 1, 1, 0),
    (35, 8, 'BATH', 'DOC-NEF-00020', 26, '09:00', NULL, 1, 'fu', 'receptionist', 0, 1, 0),
    (36, 8, 'RIBC', 'DOC-MGE-00015', 17, '16:00', NULL, 1, 'fu', 'doctor', 1, 1, 0),
    (37, 8, 'GART', 'DOC-GIN-00012', 31, '15:30', NULL, 1, 'fu', 'receptionist', 0, 1, 0),
    (38, 8, 'HEOM', 'DOC-PED-00041', 23, '09:30', NULL, 1, 'fu', 'doctor', 1, 1, 0),
    (39, 8, 'BAMD', 'DOC-PED-00039', 29, '08:30', NULL, 1, 'rf', 'doctor', 1, 0, 0),
    (40, 8, 'IARA', 'DOC-ORT-00034', 34, '08:00', NULL, 1, 'rf', 'system', 1, 0, 0),
    (41, 8, 'RAAL', 'DOC-ORT-00035', 38, '16:00', NULL, 1, 'rf', 'doctor', 1, 0, 0),
    (42, 8, 'MECS', 'DOC-ONC-00032', 44, '15:00', NULL, 1, 'rf', 'system', 1, 0, 0),
    -- Canceladas por el doctor (5), aprobadas por recepcion xd
    (43, 5, 'SAND', 'DOC-DER-00006', 5, '14:30', 44, 1, NULL, NULL, 0, 0, 0),
    (44, 5, 'RASJ', 'DOC-OFT-00029', 12, '16:00', 44, 1, NULL, NULL, 0, 0, 0),
    (45, 5, 'CARF', 'DOC-ORT-00037', 27, '18:00', 44, 1, NULL, NULL, 0, 0, 0),
    (46, 5, 'RIBS', 'DOC-PED-00040', 7, '14:00', 44, 1, NULL, NULL, 0, 0, 0),
    (47, 5, 'SAGP', 'DOC-PED-00041', 19, '11:30', 44, 1, NULL, NULL, 0, 0, 0),
    (48, 5, 'HEOL', 'DOC-DER-00008', 36, '17:00', -1, 1, NULL, NULL, 0, 0, 0),
    -- Canceladas por el paciente (4): cuatro ya pagadas y tres sin pago xd
    (49, 4, 'MECS', 'DOC-GIN-00009', 15, '16:00', 60, 1, NULL, NULL, 0, 0, 0),
    (50, 4, 'RIBC', 'DOC-DER-00005', 32, '10:00', 30, 1, NULL, NULL, 0, 0, 0),
    (51, 4, 'IARB', 'DOC-PED-00039', 26, '09:00', 60, 1, NULL, NULL, 0, 0, 0),
    (52, 4, 'BATH', 'DOC-NUT-00025', 8, '16:00', 10, 1, NULL, NULL, 0, 0, 0),
    (53, 4, 'SAND', 'DOC-MGE-00016', 14, '14:30', NULL, 0, NULL, NULL, 0, 0, 0),
    (54, 4, 'CAVE', 'DOC-ONC-00031', 22, '08:00', NULL, 0, NULL, NULL, 0, 0, 0),
    (55, 4, 'MOPI', 'DOC-PED-00041', 37, '10:00', NULL, 0, NULL, NULL, 0, 0, 0),
    -- Canceladas por falta de pago (3); la primera recibio un pago tardio xd
    (56, 3, 'RASJ', 'DOC-NEF-00018', 16, '11:00', NULL, 2, NULL, NULL, 0, 0, 0),
    (57, 3, 'CARF', 'DOC-OFT-00027', 10, '18:00', NULL, 0, NULL, NULL, 0, 0, 0),
    (58, 3, 'GART', 'DOC-MGE-00017', 41, '12:00', NULL, 0, NULL, NULL, 0, 0, 0),
    (59, 3, 'RAAL', 'DOC-ORT-00035', 11, '14:30', NULL, 0, NULL, NULL, 0, 0, 0),
    (60, 3, 'BAMD', 'DOC-PED-00040', 5, '17:00', NULL, 0, NULL, NULL, 0, 0, 0),
    (61, 3, 'PALR', 'DOC-ORT-00036', 55, '10:30', NULL, 0, NULL, NULL, 0, 0, 0);
GO

-- Resuelve fecha, consultorio y turno de cada cita pasada con fn_bloque_para_inicio (el primer dia valido desde dmin hacia atras) xd
CREATE TABLE #b_c
(
    k int NOT NULL PRIMARY KEY, estado tinyint NOT NULL, id_paciente int NOT NULL, id_expediente int NOT NULL,
    id_doctor int NOT NULL, id_cuenta_doctor int NOT NULL, id_especialidad smallint NOT NULL,
    id_consultorio smallint NOT NULL, id_turno tinyint NOT NULL, inicio datetime2(3) NOT NULL, creacion datetime2(3) NULL,
    limite datetime2(3) NULL, precio decimal(12,2) NOT NULL, id_cuenta_agenda int NOT NULL, es_recepcion bit NOT NULL,
    id_politica smallint NOT NULL, pg tinyint NOT NULL, folio varchar(20) NULL, id_cita int NULL, id_linea int NULL, codigo char(20) NULL,
    pago_en datetime2(3) NULL, cancel_en datetime2(3) NULL, cancel_cuenta int NULL, cancel_motivo nvarchar(300) NULL,
    evidencia nvarchar(300) NULL, derecho decimal(12,2) NULL, llegada_en datetime2(3) NULL, consulta_ini datetime2(3) NULL,
    emision datetime2(3) NULL, apertura datetime2(3) NULL, eleccion datetime2(3) NULL, id_receta int NULL, id_caso int NULL
);
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
DECLARE @pol smallint = (SELECT TOP (1) pc.id_politica_cancelacion FROM dbo.politica_cancelacion AS pc
                         WHERE pc.fecha_vigencia_inicio <= @hoy AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= @hoy)
                         ORDER BY pc.fecha_vigencia_inicio DESC);
INSERT INTO #b_c (k, estado, id_paciente, id_expediente, id_doctor, id_cuenta_doctor, id_especialidad, id_consultorio, id_turno, inicio, precio, id_cuenta_agenda, es_recepcion, id_politica, pg)
SELECT p.k, p.estado, pa.id_paciente, pa.id_expediente, d.id_doctor, d.id_cuenta, d.id_especialidad, x.id_consultorio, x.id_turno, x.inicio,
       s.precio_consulta, pa.id_cuenta_agenda, pa.es_recepcion, @pol, p.pg
FROM #b_plan AS p
JOIN #b_pac AS pa ON pa.prefijo = p.pac
JOIN #b_doc AS d ON d.ident = p.doc
JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad
CROSS APPLY (
    SELECT TOP (1) c.inicio, b.id_consultorio, b.id_turno
    FROM (SELECT v.n, dbo.fn_utc_desde_local(DATEADD(minute, DATEDIFF(minute, '00:00:00', CAST(p.hhmm AS time(0))), CAST(DATEADD(day, -v.n, @hoy) AS datetime2(3)))) AS inicio
          FROM #b_n AS v WHERE v.n >= p.dmin AND v.n < p.dmin + 70) AS c
    CROSS APPLY dbo.fn_bloque_para_inicio(d.id_doctor, c.inicio) AS b
    ORDER BY c.n
) AS x;
IF (SELECT COUNT(*) FROM #b_c) <> (SELECT COUNT(*) FROM #b_plan) RAISERROR(N'Alguna cita pasada no encontro un dia valido en la agenda del doctor.', 16, 1);

-- Fechas derivadas: creacion 5 dias antes, pago a los 25 a 45 minutos, llegada de 5 a 14 minutos antes xd
UPDATE c SET
    creacion = DATEADD(hour, -(120 + (c.k % 4) * 6), c.inicio),
    llegada_en = DATEADD(minute, -(5 + c.k % 10), c.inicio),
    consulta_ini = DATEADD(minute, 5 + c.k % 10, c.inicio)
FROM #b_c AS c;
UPDATE c SET
    limite = DATEADD(hour, 8, c.creacion),
    pago_en = CASE c.pg WHEN 1 THEN DATEADD(minute, 25 + c.k % 20, c.creacion) WHEN 2 THEN DATEADD(minute, 540 + c.k, c.creacion) END,
    emision = DATEADD(minute, 40 + (c.k % 5) * 5, c.consulta_ini)
FROM #b_c AS c;
-- Apertura del caso de atencion incompleta y eleccion del paciente (seguimiento dentro de 48 horas) xd
UPDATE c SET
    apertura = CASE p.tipo WHEN 'doctor' THEN DATEADD(minute, 125, c.inicio) WHEN 'receptionist' THEN DATEADD(minute, 150, c.inicio) WHEN 'system' THEN DATEADD(hour, 24, c.inicio) END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado = 8;
UPDATE c SET
    eleccion = CASE p.caso WHEN 'fu' THEN DATEADD(hour, 8 + c.k % 30, c.apertura) WHEN 'rf' THEN DATEADD(hour, 3 + c.k % 60, c.apertura) END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado = 8;
-- Cancelaciones: el paciente (o su tutor) cancela las de estado 4; recepcion aprueba las del doctor (estado 5) xd
UPDATE c SET
    cancel_en = CASE WHEN c.estado = 4 AND p.pg = 1 THEN DATEADD(hour, -p.h, c.inicio)
                     WHEN c.estado = 4 THEN DATEADD(minute, 120 + c.k, c.creacion)
                     WHEN c.estado = 5 THEN DATEADD(hour, -p.h, c.inicio) END,
    cancel_cuenta = CASE WHEN c.estado = 4 THEN c.id_cuenta_agenda
                         WHEN c.estado = 5 THEN (SELECT id_cuenta FROM #b_cta WHERE clave = CASE WHEN c.k % 2 = 0 THEN 'REC-00001' ELSE 'REC-00002' END) END,
    cancel_motivo = CASE WHEN c.estado = 4 THEN N'El paciente no podrá asistir en la fecha de la cita.'
                         WHEN c.estado = 5 THEN N'Cancelación solicitada por el doctor y aprobada por recepción.' END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado IN (4, 5);
UPDATE c SET
    evidencia = CASE WHEN c.estado = 5 AND c.cancel_en >= c.inicio THEN N'Constancia de incapacidad médica del doctor (documento ficticio).' END,
    derecho = CASE WHEN c.estado = 4 AND c.pg = 1 THEN CAST(ROUND(c.precio * dbo.fn_porcentaje_reembolso(c.cancel_en, c.inicio, c.id_politica) / 100.0, 2) AS decimal(12,2))
                   WHEN c.estado = 5 THEN c.precio END
FROM #b_c AS c WHERE c.estado IN (4, 5);

-- Folios y lineas de captura con las mismas secuencias que usa el procedimiento de agenda xd
CREATE TABLE #b_f (k int NOT NULL PRIMARY KEY, n int NOT NULL, nl bigint NOT NULL);
INSERT INTO #b_f (k, n, nl)
SELECT c.k, NEXT VALUE FOR dbo.seq_folio_cita OVER (ORDER BY c.creacion, c.k), NEXT VALUE FOR dbo.seq_linea_captura OVER (ORDER BY c.creacion, c.k)
FROM #b_c AS c;
UPDATE c SET
    folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(c.creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(f.n AS varchar(6)), 6),
    codigo = '048261203301' + RIGHT('00000000' + CAST(f.nl AS varchar(20)), 8)
FROM #b_c AS c JOIN #b_f AS f ON f.k = c.k;
GO

-- Alta de las citas pasadas y de sus lineas de captura xd
INSERT INTO dbo.cita
    (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
     fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_cancelacion, id_cuenta_cancelacion,
     motivo_cancelacion, evidencia_cancelacion, derecho_reembolso, fecha_creacion)
SELECT c.folio, c.id_paciente, c.id_doctor, c.id_especialidad, c.id_consultorio, c.id_turno, c.id_politica, c.estado,
       c.inicio, DATEADD(minute, 120, c.inicio), c.precio, c.limite, c.id_cuenta_agenda, c.cancel_en, c.cancel_cuenta,
       c.cancel_motivo, c.evidencia, c.derecho, c.creacion
FROM #b_c AS c ORDER BY c.creacion, c.k;
UPDATE c SET id_cita = x.id_cita FROM #b_c AS c JOIN dbo.cita AS x ON x.folio = c.folio;

INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado, referencia_proveedor)
SELECT c.id_cita, c.codigo, c.precio, 'MXN', c.creacion, c.limite,
       CASE WHEN c.pg = 1 THEN 'paid' WHEN c.estado = 4 THEN 'canceled' ELSE 'expired' END,
       CASE WHEN c.pg = 1 THEN 'SIM-' + RIGHT(c.codigo, 8) END
FROM #b_c AS c ORDER BY c.creacion, c.k;
UPDATE c SET id_linea = l.id_linea_captura FROM #b_c AS c JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita;
GO

-- Citas futuras: solo con usp_agendar_cita_con_referencia y horarios libres de fn_horarios_doctor xd
-- ref_h: horas antes de ahora para la referencia; salto: cuantos horarios libres se saltan; pagar: 1 si el simulador de pago ya la liquido xd
CREATE TABLE #b_fut
(
    k int NOT NULL PRIMARY KEY, pac char(4) NOT NULL, doc varchar(20) NOT NULL, ref_h smallint NOT NULL, salto smallint NOT NULL,
    pagar bit NOT NULL, solicita_cancelar bit NOT NULL, folio varchar(20) NULL, id_cita int NULL, ref datetime2(3) NULL
);
INSERT INTO #b_fut (k, pac, doc, ref_h, salto, pagar, solicita_cancelar) VALUES
    (1, 'RASJ', 'DOC-CAR-00004', -1, 0, 0, 0),
    (2, 'MECS', 'DOC-GIN-00009', -3, 1, 1, 1),
    (3, 'CAVE', 'DOC-NEF-00018', -1, 2, 0, 0),
    (4, 'RIBC', 'DOC-DER-00005', -4, 0, 1, 0),
    (5, 'SAND', 'DOC-MGE-00014', -3, 1, 1, 1),
    (6, 'IARA', 'DOC-NUT-00022', -5, 2, 1, 1),
    (7, 'BATH', 'DOC-ONC-00030', -3, 3, 1, 0),
    (8, 'CARF', 'DOC-OFT-00028', -4, 0, 1, 0),
    (9, 'GART', 'DOC-ORT-00036', -3, 1, 1, 0),
    (10, 'MOPI', 'DOC-PED-00039', -3, 0, 1, 0),
    (11, 'HEOM', 'DOC-PED-00040', -4, 1, 1, 0),
    (12, 'RIBS', 'DOC-PED-00041', -3, 2, 1, 0),
    (13, 'RAAL', 'DOC-ORT-00035', -1, 0, 0, 0),
    (14, 'SAGP', 'DOC-PED-00039', -5, 4, 1, 0),
    (15, 'HEOL', 'DOC-MGE-00015', -3, 0, 1, 0);

CREATE TABLE #b_res (folio varchar(20), status nvarchar(100), paymentReference char(20), paymentDeadline datetime2(3), price decimal(12,2));
DECLARE @k int, @ref datetime2(3), @idp int, @idd int, @ide smallint, @cta int, @salto int, @ini datetime2(3);
WHILE EXISTS (SELECT 1 FROM #b_fut WHERE folio IS NULL)
BEGIN
    SELECT TOP (1) @k = f.k, @ref = DATEADD(hour, f.ref_h, SYSUTCDATETIME()), @idp = pa.id_paciente, @idd = d.id_doctor,
           @ide = d.id_especialidad, @cta = CASE WHEN pa.es_recepcion = 1 THEN pa.id_cuenta_agenda END, @salto = f.salto
    FROM #b_fut AS f JOIN #b_pac AS pa ON pa.prefijo = f.pac JOIN #b_doc AS d ON d.ident = f.doc
    WHERE f.folio IS NULL ORDER BY f.k;
    SET @ini = NULL;
    SELECT @ini = h.fecha_inicio
    FROM dbo.fn_horarios_doctor(@idd, DATEADD(day, 3, @ref), DATEADD(day, 40, @ref), @ref) AS h
    WHERE NOT EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = @idp AND c.id_estado_cita IN (1, 2)
                      AND c.fecha_inicio < h.fecha_fin AND c.fecha_fin > h.fecha_inicio)
    ORDER BY h.fecha_inicio OFFSET @salto ROWS FETCH NEXT 1 ROWS ONLY;
    IF @ini IS NULL THROW 50000, N'No hay un horario libre para una cita futura de prueba.', 1;
    DELETE FROM #b_res;
    INSERT INTO #b_res EXEC dbo.usp_agendar_cita_con_referencia
        @id_paciente = @idp, @id_doctor = @idd, @id_especialidad = @ide, @fecha_inicio_utc = @ini, @fecha_referencia = @ref, @id_cuenta_agenda = @cta;
    UPDATE #b_fut SET folio = (SELECT TOP (1) folio FROM #b_res), ref = @ref WHERE k = @k;
END;
UPDATE f SET id_cita = c.id_cita FROM #b_fut AS f JOIN dbo.cita AS c ON c.folio = f.folio;
GO

-- Pagos del simulador: evento, pago verificado, linea pagada y cita en estado 2 xd
CREATE TABLE #b_pg (id_cita int NOT NULL, id_linea int NOT NULL, folio varchar(20) NOT NULL, codigo char(20) NOT NULL, monto decimal(12,2) NOT NULL, pago_en datetime2(3) NOT NULL, tardio bit NOT NULL, futura bit NOT NULL);
INSERT INTO #b_pg (id_cita, id_linea, folio, codigo, monto, pago_en, tardio, futura)
SELECT c.id_cita, c.id_linea, c.folio, c.codigo, c.precio, c.pago_en, CASE WHEN c.pg = 2 THEN 1 ELSE 0 END, 0
FROM #b_c AS c WHERE c.pg > 0;
INSERT INTO #b_pg (id_cita, id_linea, folio, codigo, monto, pago_en, tardio, futura)
SELECT f.id_cita, l.id_linea_captura, f.folio, l.codigo_referencia, l.monto, DATEADD(minute, 20 + f.k, f.ref), 0, 1
FROM #b_fut AS f JOIN dbo.linea_captura AS l ON l.id_cita = f.id_cita WHERE f.pagar = 1;

INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
SELECT g.id_linea, 'SIM-EVT-' + g.folio, 'SIMTXN-' + RIGHT(g.codigo, 12), g.codigo, g.monto, 'MXN', g.pago_en,
       DATEADD(second, 20, g.pago_en), DATEADD(second, 45, g.pago_en),
       N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(g.codigo) + N'","monto":' + CAST(g.monto AS nvarchar(20)) + N',"estatus":"aprobado"}',
       CASE WHEN g.tardio = 1 THEN 'late' ELSE 'matched' END, 'system', DATEADD(second, 45, g.pago_en),
       CASE WHEN g.tardio = 1 THEN 'refund_requested' ELSE 'applied' END
FROM #b_pg AS g ORDER BY g.pago_en, g.id_cita;

INSERT INTO dbo.pago_en_linea
    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
SELECT g.id_linea, e.id_evento_proveedor_pago, e.id_transaccion_proveedor, g.monto, 'MXN', g.pago_en, e.fecha_verificacion, e.fecha_verificacion
FROM #b_pg AS g JOIN dbo.evento_proveedor_pago AS e ON e.clave_deduplicacion = 'SIM-EVT-' + g.folio
ORDER BY g.pago_en, g.id_cita;

-- Las citas futuras pagadas pasan a estado 2 y su linea a pagada; las pasadas ya se insertaron con su estado final xd
UPDATE l SET estado = 'paid', referencia_proveedor = 'SIM-' + RIGHT(l.codigo_referencia, 8)
FROM dbo.linea_captura AS l JOIN #b_pg AS g ON g.id_linea = l.id_linea_captura WHERE g.futura = 1;
UPDATE c SET id_estado_cita = 2 FROM dbo.cita AS c JOIN #b_pg AS g ON g.id_cita = c.id_cita WHERE g.futura = 1;

-- Eventos especiales: pago rechazado (PAC-14), notificacion duplicada y pago sin linea conocida xd
INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
SELECT l.id_linea_captura, 'SIM-EVT-DECL-' + f.folio, NULL, l.codigo_referencia, l.monto, 'MXN', NULL,
       DATEADD(minute, 30, f.ref), NULL,
       N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(l.codigo_referencia) + N'","estatus":"rechazado","motivo":"fondos insuficientes"}',
       'declined', 'system', NULL, DATEADD(minute, 31, f.ref), 'discarded'
FROM #b_fut AS f JOIN dbo.linea_captura AS l ON l.id_cita = f.id_cita WHERE f.k = 1;
INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
SELECT e.id_linea_captura, 'SIM-EVT-DUP-' + f.folio, e.id_transaccion_proveedor, e.codigo_referencia, e.monto, 'MXN', e.fecha_pago_proveedor,
       DATEADD(minute, 3, e.fecha_recepcion), DATEADD(minute, 3, e.fecha_verificacion), e.carga_cruda,
       'duplicate', 'system', NULL, DATEADD(minute, 3, e.fecha_verificacion), 'discarded'
FROM #b_fut AS f JOIN dbo.evento_proveedor_pago AS e ON e.clave_deduplicacion = 'SIM-EVT-' + f.folio WHERE f.k = 2;
INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
VALUES (NULL, 'SIM-EVT-SINREF-0001', 'SIMTXN-SINREF0001', '04826120330199999999', 450.00, 'MXN', DATEADD(day, -3, SYSUTCDATETIME()),
        DATEADD(day, -3, SYSUTCDATETIME()), NULL,
        N'{"simulador":"pago-en-linea","referencia":"04826120330199999999","monto":450.00,"estatus":"aprobado"}',
        'unmatched', 'account', (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001'), DATEADD(day, -2, SYSUTCDATETIME()), 'discarded');
GO

-- Bitacora de estado de las citas pasadas: creacion, pago y estado final xd
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio, c.creacion, NULL, 1, c.inicio, c.id_especialidad, c.precio, c.id_politica, 0,
       CASE WHEN c.es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END, c.id_cuenta_agenda,
       CASE WHEN c.es_recepcion = 1 THEN N'Agendada por recepción; plazo de pago de 8 horas.' ELSE N'Agendada en línea; plazo de pago de 8 horas.' END
FROM #b_c AS c;

-- Pago verificado (1 a 2) de todas las citas pagadas, pasadas y futuras; el pago tardio no cambia el estado xd
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT x.id_cita, x.folio, DATEADD(second, 45, g.pago_en), 1, 2, x.fecha_inicio, x.id_especialidad, x.precio, x.id_politica_cancelacion, 0,
       'system', NULL, N'Verificación del pago en línea'
FROM #b_pg AS g JOIN dbo.cita AS x ON x.id_cita = g.id_cita WHERE g.tardio = 0;

-- Estado final de cada cita pasada xd
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio,
       CASE c.estado WHEN 3 THEN c.limite WHEN 4 THEN c.cancel_en WHEN 5 THEN c.cancel_en WHEN 6 THEN c.emision
                     WHEN 7 THEN DATEADD(minute, 130, c.inicio) WHEN 8 THEN c.apertura END,
       CASE WHEN c.estado IN (3, 4) AND c.pg <> 1 THEN 1 ELSE 2 END, c.estado, c.inicio, c.id_especialidad, c.precio, c.id_politica,
       CASE WHEN c.estado IN (4, 5) THEN ISNULL(c.derecho, 0) ELSE 0 END,
       CASE WHEN c.estado IN (3, 7) THEN 'system'
            WHEN c.estado = 4 THEN CASE WHEN c.es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END
            WHEN c.estado = 5 THEN 'receptionist'
            WHEN c.estado = 6 THEN 'doctor'
            WHEN c.estado = 8 THEN CASE p.tipo WHEN 'doctor' THEN 'doctor' WHEN 'receptionist' THEN 'receptionist' ELSE 'system' END END,
       CASE WHEN c.estado IN (3, 7) THEN NULL
            WHEN c.estado IN (4, 5) THEN c.cancel_cuenta
            WHEN c.estado = 6 THEN c.id_cuenta_doctor
            WHEN c.estado = 8 THEN CASE p.tipo WHEN 'doctor' THEN c.id_cuenta_doctor WHEN 'receptionist' THEN (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001') END END,
       CASE c.estado WHEN 3 THEN N'Vencimiento del plazo de pago de 8 horas.'
                     WHEN 4 THEN N'Cancelación solicitada por el paciente.'
                     WHEN 5 THEN N'Cancelación del doctor aprobada por recepción.'
                     WHEN 6 THEN N'Consulta cerrada con receta emitida.'
                     WHEN 7 THEN N'El paciente no acudió dentro de la ventana de la cita.'
                     WHEN 8 THEN N'Consulta declarada incompleta.' END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k;
GO

-- Catalogo de textos clinicos por especialidad para las recetas de prueba xd
CREATE TABLE #b_clin
(
    codigo char(3) NOT NULL PRIMARY KEY, hallazgos nvarchar(400), diagnostico nvarchar(300), tratamiento nvarchar(400), observaciones nvarchar(300),
    desenlace nvarchar(300), med1 nvarchar(200), ins1 nvarchar(300), med2 nvarchar(200), ins2 nvarchar(300), serv nvarchar(200), indic nvarchar(300)
);
INSERT INTO #b_clin VALUES
    ('CAR', N'Ritmo cardiaco regular y presión arterial elevada en reposo.', N'Hipertensión arterial sistémica leve', N'Antihipertensivo y reducción de sodio en la dieta.', N'Registrar la presión arterial en casa dos veces al día.', N'Alta con tratamiento y control en tres meses', N'Losartán 50 mg tabletas', N'Una tableta cada 24 horas por la mañana.', N'Ácido acetilsalicílico 100 mg tabletas', N'Una tableta cada 24 horas después del desayuno.', N'Electrocardiograma', N'Realizar antes de la próxima cita.'),
    ('DER', N'Placas eritematosas con descamación leve en codos y cuello.', N'Dermatitis atópica', N'Emoliente diario y corticoide tópico de baja potencia por siete días.', N'Evitar jabones perfumados y baños calientes.', N'Alta con tratamiento tópico', N'Hidrocortisona crema 1%', N'Aplicar una capa fina dos veces al día por siete días.', N'Loratadina 10 mg tabletas', N'Una tableta cada 24 horas si hay comezón.', N'Biopsia de piel', N'Solo si no mejora en cuatro semanas.'),
    ('GIN', N'Exploración sin hallazgos agudos; flujo vaginal escaso.', N'Vaginosis bacteriana', N'Antimicrobiano oral por siete días y seguimiento.', N'Abstinencia durante el tratamiento.', N'Alta con tratamiento y control opcional', N'Metronidazol 500 mg tabletas', N'Una tableta cada 12 horas por siete días.', N'Probiótico vaginal', N'Un óvulo cada noche por cinco días.', N'Papanicolaou', N'Realizar en el siguiente control anual.'),
    ('MGE', N'Faringe eritematosa, temperatura de 37.8 grados.', N'Faringitis aguda', N'Analgésico y antiinflamatorio, líquidos abundantes y reposo.', N'Regresar si hay fiebre mayor de 39 grados.', N'Alta con tratamiento sintomático', N'Paracetamol 500 mg tabletas', N'Una tableta cada 8 horas por tres días.', N'Ibuprofeno 400 mg tabletas', N'Una tableta cada 8 horas con alimentos.', N'Química sanguínea', N'Realizar en ayuno de ocho horas.'),
    ('NEF', N'Edema leve en tobillos y presión arterial en el límite alto.', N'Enfermedad renal crónica estadio 2', N'Control de presión y dieta baja en sodio y proteínas.', N'Evitar antiinflamatorios no esteroideos.', N'Control en seis semanas con laboratorios', N'Losartán 50 mg tabletas', N'Una tableta cada 24 horas.', N'Bicarbonato de sodio 650 mg', N'Una tableta cada 12 horas con agua.', N'Examen general de orina', N'Muestra de la primera orina de la mañana.'),
    ('NUT', N'Índice de masa corporal de 29 con circunferencia abdominal aumentada.', N'Sobrepeso', N'Plan de alimentación de 1800 kilocalorías y actividad física moderada.', N'Registrar los alimentos durante siete días.', N'Alta con plan de alimentación', N'Vitamina D3 1000 UI cápsulas', N'Una cápsula cada 24 horas con el desayuno.', N'Fibra soluble en polvo', N'Una cucharada en agua antes de la comida.', N'Bioimpedancia', N'Traer ropa ligera a la próxima cita.'),
    ('OFT', N'Agudeza visual 20/40 en ojo derecho, fondo de ojo normal.', N'Miopía leve', N'Corrección óptica y descansos visuales frecuentes.', N'Limitar el tiempo continuo de pantalla.', N'Alta con receta de lentes', N'Lágrimas artificiales 0.4%', N'Una gota en cada ojo cada 8 horas por diez días.', N'Solución salina oftálmica', N'Una gota por la noche si hay resequedad.', N'Examen de agudeza visual', N'Repetir en seis meses.'),
    ('ONC', N'Estudios previos sin evidencia de actividad tumoral.', N'Seguimiento oncológico en vigilancia', N'Vigilancia clínica y estudios de control semestrales.', N'Mantener actividad física y revisión de signos de alarma.', N'Control en seis meses', N'Omeprazol 20 mg cápsulas', N'Una cápsula cada 24 horas en ayunas.', N'Ácido fólico 5 mg tabletas', N'Una tableta cada 24 horas.', N'Marcadores tumorales', N'Realizar dos semanas antes del control.'),
    ('ORT', N'Dolor a la palpación lumbar sin déficit neurológico.', N'Lumbalgia mecánica', N'Analgésico, medidas posturales y ejercicios de estiramiento.', N'Evitar cargar objetos pesados por dos semanas.', N'Alta con tratamiento y rehabilitación', N'Naproxeno 500 mg tabletas', N'Una tableta cada 12 horas con alimentos por cinco días.', N'Complejo B inyectable', N'Una ampolleta cada 48 horas, tres dosis.', N'Radiografía de rodilla', N'Solo si el dolor persiste después de dos semanas.'),
    ('PED', N'Temperatura de 38 grados, garganta enrojecida, buen estado general.', N'Infección viral de vías respiratorias altas', N'Hidratación, reposo y control de la fiebre.', N'Vigilar datos de dificultad para respirar.', N'Alta con tratamiento sintomático', N'Paracetamol suspensión 160 mg/5 ml', N'La dosis indicada por peso cada 8 horas si hay fiebre.', N'Solución salina nasal', N'Dos gotas en cada fosa nasal cada 8 horas.', N'Vacunación infantil', N'Revisar el esquema en la próxima visita.');
GO

-- Recetas: emitidas (estado 6) e incompletas con atencion parcial (estado 8) xd
CREATE TABLE #b_rf (k int NOT NULL PRIMARY KEY, n int NOT NULL);
INSERT INTO #b_rf (k, n)
SELECT c.k, NEXT VALUE FOR dbo.seq_folio_receta OVER (ORDER BY c.emision, c.k) FROM #b_c AS c WHERE c.estado = 6;

INSERT INTO dbo.receta
    (id_cita, id_doctor, id_expediente_medico, estado, folio, fecha_inicio, fecha_ultimo_guardado, fecha_emision, peso_kg, estatura_cm,
     hallazgos, diagnostico, tratamiento, observaciones, desenlace, nombre_doctor_congelado, cedula_doctor_congelada, nombre_paciente_congelado, edad_paciente_anios)
SELECT c.id_cita, c.id_doctor, c.id_expediente, 'issued',
       'REC-' + CAST(YEAR(dbo.fn_hora_local(c.emision)) AS char(4)) + '-' + RIGHT('000000' + CAST(f.n AS varchar(6)), 6),
       c.consulta_ini, c.emision, c.emision,
       CAST(CASE WHEN dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date)) < 18
                 THEN 10 + dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date)) * 2.8 ELSE 55 + (c.k * 7) % 35 END AS decimal(5,2)),
       CAST(CASE WHEN dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date)) < 18
                 THEN 80 + dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date)) * 6 ELSE 150 + (c.k * 11) % 30 END AS decimal(5,1)),
       t.hallazgos, t.diagnostico, t.tratamiento, t.observaciones, t.desenlace,
       d.nombre, d.cedula, pa.nombre_completo, dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date))
FROM #b_c AS c
JOIN #b_rf AS f ON f.k = c.k
JOIN #b_pac AS pa ON pa.id_paciente = c.id_paciente
JOIN #b_doc AS d ON d.id_doctor = c.id_doctor
JOIN #b_clin AS t ON t.codigo = d.codigo
WHERE c.estado = 6 ORDER BY c.emision, c.k;

-- Consulta que quedo incompleta con atencion parcial: sin folio ni datos congelados xd
INSERT INTO dbo.receta
    (id_cita, id_doctor, id_expediente_medico, estado, folio, fecha_inicio, fecha_ultimo_guardado, fecha_emision, hallazgos)
SELECT c.id_cita, c.id_doctor, c.id_expediente, 'incomplete', NULL, c.consulta_ini, DATEADD(minute, 20, c.consulta_ini), NULL, t.hallazgos
FROM #b_c AS c
JOIN #b_plan AS p ON p.k = c.k AND p.parcial = 1
JOIN #b_doc AS d ON d.id_doctor = c.id_doctor
JOIN #b_clin AS t ON t.codigo = d.codigo
WHERE c.estado = 8;
UPDATE c SET id_receta = r.id_receta FROM #b_c AS c JOIN dbo.receta AS r ON r.id_cita = c.id_cita;

-- Lineas de medicamentos y de servicios indicados, escritas como texto xd
INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones)
SELECT c.id_receta, 1, t.med1, t.ins1 FROM #b_c AS c JOIN #b_doc AS d ON d.id_doctor = c.id_doctor JOIN #b_clin AS t ON t.codigo = d.codigo WHERE c.estado = 6;
INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones)
SELECT c.id_receta, 2, t.med2, t.ins2 FROM #b_c AS c JOIN #b_doc AS d ON d.id_doctor = c.id_doctor JOIN #b_clin AS t ON t.codigo = d.codigo WHERE c.estado = 6 AND c.k % 2 = 0;
INSERT INTO dbo.partida_servicio_receta (id_receta, numero_linea, texto_servicio, indicacion)
SELECT c.id_receta, 1, t.serv, t.indic FROM #b_c AS c JOIN #b_doc AS d ON d.id_doctor = c.id_doctor JOIN #b_clin AS t ON t.codigo = d.codigo WHERE c.estado = 6 AND c.k % 2 = 1;

-- Adendas con motivo sobre recetas emitidas xd
INSERT INTO dbo.adenda_receta (id_receta, id_doctor, texto_adenda, motivo, fecha_creacion)
SELECT c.id_receta, c.id_doctor, N'Se aclara que la indicación del medicamento se mantiene hasta la siguiente revisión.',
       N'Aclaración de la duración del tratamiento', DATEADD(hour, 2 + c.k % 5, c.emision)
FROM #b_c AS c WHERE c.estado = 6 AND (c.k % 2 = 0 OR c.k = 1);

-- Llegadas verificadas por recepcion (la INE del paciente adulto o, de un menor, la de su tutor presente) xd
INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, documento_identidad_otro, id_tutor, notas)
SELECT c.id_cita, (SELECT id_cuenta FROM #b_cta WHERE clave = CASE WHEN c.k % 2 = 0 THEN 'REC-00001' ELSE 'REC-00002' END),
       c.llegada_en, 'ine', NULL, CASE WHEN pa.es_menor = 1 THEN pa.id_tutor END,
       CASE WHEN c.k % 5 = 0 THEN N'Llegó acompañado de un familiar.' END
FROM #b_c AS c JOIN #b_pac AS pa ON pa.id_paciente = c.id_paciente
WHERE c.estado IN (6, 8) ORDER BY c.llegada_en, c.k;
GO

-- Historial de consultas (solo insercion): desenlace de cada cita atendida, ausente, incompleta, cancelada por el doctor o con solicitud rechazada xd
INSERT INTO dbo.bitacora_historial_consulta
    (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
     desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
SELECT CASE c.estado WHEN 6 THEN 'doctor' WHEN 7 THEN 'system' WHEN 5 THEN 'receptionist'
                     WHEN 8 THEN CASE p.tipo WHEN 'doctor' THEN 'doctor' WHEN 'receptionist' THEN 'receptionist' ELSE 'system' END END,
       CASE c.estado WHEN 6 THEN c.id_cuenta_doctor WHEN 7 THEN NULL WHEN 5 THEN c.cancel_cuenta
                     WHEN 8 THEN CASE p.tipo WHEN 'doctor' THEN c.id_cuenta_doctor WHEN 'receptionist' THEN (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001') END END,
       CASE WHEN c.estado = 7 OR (c.estado = 8 AND p.tipo = 'system') THEN NULL ELSE '10.20.1.' + CAST(10 + c.k AS varchar(3)) END,
       c.id_cita, c.folio, CAST(dbo.fn_hora_local(c.inicio) AS date), CAST(dbo.fn_hora_local(c.inicio) AS time(0)), c.id_paciente,
       r.folio, c.id_doctor,
       CASE c.estado WHEN 6 THEN 'completed' WHEN 7 THEN 'no_show' WHEN 5 THEN 'canceled_by_doctor' WHEN 8 THEN 'incomplete' END,
       c.id_especialidad, c.id_consultorio,
       CASE c.estado WHEN 6 THEN c.emision WHEN 7 THEN DATEADD(minute, 130, c.inicio) WHEN 5 THEN c.cancel_en WHEN 8 THEN c.apertura END
FROM #b_c AS c
JOIN #b_plan AS p ON p.k = c.k
LEFT JOIN dbo.receta AS r ON r.id_cita = c.id_cita AND r.estado = 'issued'
WHERE c.estado IN (5, 6, 7, 8);
-- Solicitudes de cancelacion del doctor rechazadas por recepcion sobre citas que si se atendieron xd
INSERT INTO dbo.bitacora_historial_consulta
    (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
     desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
SELECT 'receptionist', (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00002'), '10.20.1.5',
       c.id_cita, c.folio, CAST(dbo.fn_hora_local(c.inicio) AS date), CAST(dbo.fn_hora_local(c.inicio) AS time(0)), c.id_paciente,
       NULL, c.id_doctor, 'request_rejected', c.id_especialidad, c.id_consultorio, DATEADD(hour, -50, c.inicio)
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE p.rej = 1;
GO

-- Casos de atencion incompleta con la eleccion del paciente xd
INSERT INTO dbo.caso_seguimiento_consulta
    (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, eleccion_paciente,
     fecha_eleccion_paciente, id_cuenta_eleccion_paciente, estado_caso)
SELECT c.id_cita, c.id_receta, p.tipo,
       CASE p.tipo WHEN 'doctor' THEN c.id_cuenta_doctor WHEN 'receptionist' THEN (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001') END,
       c.apertura,
       CASE p.tipo WHEN 'doctor' THEN N'El doctor tuvo que interrumpir la consulta por una urgencia en el hospital.'
                   WHEN 'receptionist' THEN N'Recepción declaró la consulta incompleta porque el doctor no pudo atender al paciente.'
                   ELSE N'La consulta no se cerró dentro de la ventana clínica de 24 horas.' END,
       CASE WHEN p.parcial = 1 THEN 'partial' ELSE 'none' END,
       CASE p.caso WHEN 'fu' THEN 'follow_up' WHEN 'rf' THEN 'refund' END,
       c.eleccion, CASE WHEN p.caso IN ('fu', 'rf') THEN c.id_cuenta_agenda END,
       CASE WHEN p.caso = 'aw' THEN 'awaiting_choice' ELSE 'closed' END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado = 8 ORDER BY c.apertura, c.k;
UPDATE c SET id_caso = s.id_caso_seguimiento_consulta FROM #b_c AS c JOIN dbo.caso_seguimiento_consulta AS s ON s.id_cita = c.id_cita;
GO

-- Citas gratuitas de reemplazo (precio 0, estado 2, sin linea de captura ni plazo): horario futuro libre del mismo doctor xd
DECLARE @k int, @idp int, @idd int, @ide smallint, @cta int, @ini datetime2(3), @ref datetime2(3), @creacion datetime2(3), @salto int;
DECLARE @cons smallint, @turno tinyint, @pol smallint, @n int, @folio varchar(20), @id int, @orig int, @caso int, @motivo varchar(24), @actor varchar(12), @es_rec bit;
SET @ref = SYSUTCDATETIME();
CREATE TABLE #b_rp (k int NOT NULL PRIMARY KEY, hecho bit NOT NULL);
INSERT INTO #b_rp (k, hecho) SELECT p.k, 0 FROM #b_plan AS p WHERE p.repl = 1;
WHILE EXISTS (SELECT 1 FROM #b_rp WHERE hecho = 0)
BEGIN
    SELECT TOP (1) @k = r.k FROM #b_rp AS r WHERE r.hecho = 0 ORDER BY r.k;
    SELECT @idp = c.id_paciente, @idd = c.id_doctor, @ide = c.id_especialidad, @cta = c.id_cuenta_agenda, @es_rec = c.es_recepcion,
           @orig = c.id_cita, @caso = c.id_caso, @pol = c.id_politica,
           @creacion = CASE WHEN c.estado = 7 THEN DATEADD(hour, 6 + c.k % 30, c.inicio) ELSE c.eleccion END,
           @motivo = CASE WHEN c.estado = 7 THEN 'no_show' ELSE 'incomplete_consultation' END,
           @salto = c.k % 4
    FROM #b_c AS c WHERE c.k = @k;
    SET @ini = NULL; SET @cons = NULL;
    SELECT @ini = h.fecha_inicio, @cons = h.id_consultorio
    FROM dbo.fn_horarios_doctor(@idd, DATEADD(day, 3, @ref), DATEADD(day, 45, @ref), @ref) AS h
    WHERE NOT EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = @idp AND c.id_estado_cita IN (1, 2)
                      AND c.fecha_inicio < h.fecha_fin AND c.fecha_fin > h.fecha_inicio)
    ORDER BY h.fecha_inicio OFFSET @salto ROWS FETCH NEXT 1 ROWS ONLY;
    IF @ini IS NULL THROW 50000, N'No hay un horario libre para una cita de reemplazo de prueba.', 1;
    SELECT @turno = b.id_turno FROM dbo.fn_bloque_para_inicio(@idd, @ini) AS b;
    SET @n = NEXT VALUE FOR dbo.seq_folio_cita;
    SET @folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(@creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@folio, @idp, @idd, @ide, @cons, @turno, @pol, 2, @ini, DATEADD(minute, 120, @ini), 0, NULL, @cta, @creacion);
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo, id_caso_seguimiento_consulta)
    VALUES (@id, @orig, @motivo, CASE WHEN @motivo = 'incomplete_consultation' THEN @caso END);
    INSERT INTO dbo.bitacora_estado_cita
        (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
         id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
    VALUES (@id, @folio, @creacion, NULL, 2, @ini, @ide, 0, @pol, 0,
            CASE WHEN @es_rec = 1 THEN 'receptionist' ELSE 'patient' END, @cta,
            CASE WHEN @motivo = 'no_show' THEN N'Reemplazo gratuito por inasistencia; sin cobro.' ELSE N'Seguimiento gratuito por consulta incompleta; sin cobro.' END);
    UPDATE #b_rp SET hecho = 1 WHERE k = @k;
END;
GO

-- Solicitudes de cancelacion del doctor: aprobadas (estado 5), rechazadas (atendidas) y pendientes (citas futuras pagadas) xd
INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado, id_cuenta_decide, fecha_decision, nota_decision)
SELECT c.id_cita, c.id_doctor,
       CASE WHEN c.k % 2 = 0 THEN N'Incapacidad médica del doctor.' ELSE N'Asistencia obligatoria a un congreso médico.' END,
       DATEADD(hour, -3, c.cancel_en), 'approved', c.cancel_cuenta, c.cancel_en, N'Se avisa al paciente y se genera el reembolso completo.'
FROM #b_c AS c WHERE c.estado = 5;
INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado, id_cuenta_decide, fecha_decision, nota_decision)
SELECT c.id_cita, c.id_doctor, N'Cita de capacitación interna en el mismo horario.', DATEADD(hour, -60, c.inicio), 'rejected',
       (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00002'), DATEADD(hour, -50, c.inicio), N'No hay otro doctor disponible; la cita se mantiene.'
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE p.rej = 1;
INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado)
SELECT f.id_cita, c.id_doctor, N'Asunto familiar urgente del doctor.', DATEADD(minute, -30, SYSUTCDATETIME()), 'pending'
FROM #b_fut AS f JOIN dbo.cita AS c ON c.id_cita = f.id_cita WHERE f.solicita_cancelar = 1;
GO

-- Solicitudes de reembolso en linea: cancelacion del paciente, del doctor, atencion incompleta y pago sin aplicar xd
CREATE TABLE #b_rm
(
    cod int NOT NULL PRIMARY KEY, id_cita int NOT NULL, id_caso int NULL, folio varchar(20) NOT NULL, monto decimal(12,2) NOT NULL,
    origen varchar(28) NOT NULL, solicitada datetime2(3) NOT NULL, tipo_creador varchar(10) NOT NULL, id_cuenta int NULL
);
INSERT INTO #b_rm (cod, id_cita, id_caso, folio, monto, origen, solicitada, tipo_creador, id_cuenta)
SELECT c.k, c.id_cita, NULL, c.folio, c.derecho, 'patient_cancellation', c.cancel_en, 'account', c.id_cuenta_agenda
FROM #b_c AS c WHERE c.estado = 4 AND c.pg = 1 AND c.derecho > 0
UNION ALL
SELECT c.k, c.id_cita, NULL, c.folio, c.precio, 'doctor_cancellation', DATEADD(minute, 10, c.cancel_en), 'system', NULL
FROM #b_c AS c WHERE c.estado = 5
UNION ALL
SELECT c.k, c.id_cita, c.id_caso, c.folio, c.precio, 'incomplete_consultation', c.eleccion, 'account', c.id_cuenta_agenda
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado = 8 AND p.caso = 'rf'
UNION ALL
SELECT c.k, c.id_cita, NULL, c.folio, c.precio, 'unapplied_payment', DATEADD(hour, 1, c.pago_en), 'system', NULL
FROM #b_c AS c WHERE c.pg = 2;

INSERT INTO dbo.solicitud_reembolso
    (id_cita, id_caso_seguimiento_consulta, id_pago_en_linea, clave_operacion, monto, origen, estado, fecha_solicitud, fecha_ejecucion,
     id_reembolso_proveedor, referencia_evidencia, motivo_falla, tipo_creador, id_cuenta_creacion)
SELECT m.id_cita, m.id_caso, pg.id_pago_en_linea,
       CAST(CAST(HASHBYTES('MD5', N'reembolso-' + m.folio) AS binary(16)) AS uniqueidentifier),
       m.monto, m.origen,
       CASE WHEN m.cod = 44 THEN 'failed' WHEN m.cod = 46 THEN 'processing' WHEN m.cod = 56 THEN 'pending' ELSE 'completed' END,
       m.solicitada,
       CASE WHEN m.cod IN (44, 46, 56) THEN NULL ELSE DATEADD(hour, 20 + m.cod % 20, m.solicitada) END,
       CASE WHEN m.cod IN (44, 46, 56) THEN NULL ELSE 'SIMRFD-' + RIGHT(m.folio, 11) END,
       CASE WHEN m.cod IN (44, 46, 56) THEN NULL ELSE N'Comprobante de reembolso simulado ' + m.folio END,
       CASE WHEN m.cod = 44 THEN N'La tarjeta original fue cancelada; el simulador pide reintentar.' END,
       m.tipo_creador, m.id_cuenta
FROM #b_rm AS m
JOIN dbo.linea_captura AS l ON l.id_cita = m.id_cita
JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = l.id_linea_captura
ORDER BY m.solicitada, m.cod;
GO

-- Acceso temporal de tutores al estado de pago de las citas de menores (propuesta) xd
INSERT INTO dbo.acceso_tutor
    (id_cita, id_paciente, id_tutor, contacto_tutor, fecha_verificacion_contacto, hash_token, fecha_emision, fecha_vencimiento, fecha_revocacion, id_cuenta_emision)
SELECT c.id_cita, c.id_paciente, pa.id_tutor, COALESCE(t.correo_contacto, t.telefono, N'tutor.demo@correo.demo'),
       DATEADD(minute, -5, DATEADD(minute, 30, c.fecha_creacion)), 'demo-hash-no-valido-' + c.folio,
       DATEADD(minute, 30, c.fecha_creacion), DATEADD(hour, 24, DATEADD(minute, 30, c.fecha_creacion)),
       CASE WHEN c.id_estado_cita IN (4, 5) THEN c.fecha_cancelacion END, c.id_cuenta_agenda
FROM dbo.cita AS c
JOIN #b_pac AS pa ON pa.id_paciente = c.id_paciente AND pa.es_menor = 1 AND pa.id_tutor IS NOT NULL
JOIN dbo.tutor AS t ON t.id_tutor = pa.id_tutor
WHERE c.id_estado_cita IN (1, 2, 3, 4, 5) AND c.precio > 0
ORDER BY c.fecha_creacion, c.id_cita;
GO

-- Alergias del expediente (version 1 y correcciones) de los diez pacientes con estado recorded xd
CREATE TABLE #b_al (pac char(4) NOT NULL, linea smallint NOT NULL, descripcion nvarchar(200) NOT NULL, origen varchar(14) NOT NULL, doc varchar(20) NULL, dias int NOT NULL, activo bit NOT NULL, motivo nvarchar(300) NULL);
INSERT INTO #b_al (pac, linea, descripcion, origen, doc, dias, activo, motivo) VALUES
    ('HEOL', 1, N'Penicilina', 'clinician', 'DOC-MGE-00014', 200, 1, NULL),
    ('HEOL', 2, N'Nueces de árbol', 'clinician', 'DOC-MGE-00014', 60, 1, NULL),
    ('HEOM', 1, N'Polen de gramíneas', 'clinician', 'DOC-PED-00039', 90, 1, NULL),
    ('RASJ', 1, N'Sulfonamidas', 'clinician', 'DOC-MGE-00017', 300, 0, N'Reacción descartada con prueba cutánea.'),
    ('RASJ', 2, N'Sulfonamidas (reacción cutánea leve confirmada)', 'clinician', 'DOC-MGE-00017', 40, 1, NULL),
    ('GART', 1, N'Ibuprofeno', 'clinician', 'DOC-MGE-00017', 120, 1, NULL),
    ('MECS', 1, N'Látex', 'self_reported', NULL, 150, 1, NULL),
    ('CAVE', 1, N'Mariscos', 'clinician', 'DOC-NEF-00018', 80, 1, NULL),
    ('RIBC', 1, N'Ácido acetilsalicílico', 'clinician', 'DOC-DER-00005', 70, 1, NULL),
    ('SAND', 1, N'Cacahuate', 'clinician', 'DOC-MGE-00016', 110, 1, NULL),
    ('IARA', 1, N'Polvo doméstico', 'self_reported', NULL, 95, 1, NULL),
    ('BATH', 1, N'Yodo', 'clinician', 'DOC-ONC-00030', 130, 1, NULL),
    ('BATH', 2, N'Penicilina', 'self_reported', NULL, 20, 1, NULL);
INSERT INTO dbo.alergia_paciente
    (id_expediente_medico, numero_linea, descripcion, origen, id_doctor_registra, id_cuenta_reporta, fecha_registro, activo, fecha_inactivacion, motivo_inactivacion)
SELECT pa.id_expediente, a.linea, a.descripcion, a.origen, d.id_doctor, CASE WHEN a.origen = 'self_reported' THEN pa.id_cuenta_propia END,
       DATEADD(day, -a.dias, SYSUTCDATETIME()), a.activo, CASE WHEN a.activo = 0 THEN DATEADD(day, -a.dias + 260, SYSUTCDATETIME()) END, a.motivo
FROM #b_al AS a JOIN #b_pac AS pa ON pa.prefijo = a.pac LEFT JOIN #b_doc AS d ON d.ident = a.doc
ORDER BY a.dias DESC, a.pac, a.linea;
-- La version 2 de Javier reemplaza a la version 1 (mismo expediente y mismo origen) xd
UPDATE n SET id_alergia_paciente_reemplazada = v.id_alergia_paciente
FROM dbo.alergia_paciente AS n
JOIN #b_pac AS pa ON pa.id_expediente = n.id_expediente_medico AND pa.prefijo = 'RASJ' AND n.numero_linea = 2
JOIN dbo.alergia_paciente AS v ON v.id_expediente_medico = n.id_expediente_medico AND v.numero_linea = 1;

-- Padecimientos previos registrados por doctores xd
CREATE TABLE #b_pd (pac char(4) NOT NULL, linea smallint NOT NULL, descripcion nvarchar(200) NOT NULL, doc varchar(20) NOT NULL, dias int NOT NULL, activo bit NOT NULL, motivo nvarchar(300) NULL);
INSERT INTO #b_pd (pac, linea, descripcion, doc, dias, activo, motivo) VALUES
    ('RASJ', 1, N'Hipertensión arterial', 'DOC-MGE-00017', 280, 1, NULL),
    ('CAVE', 1, N'Diabetes mellitus tipo 2', 'DOC-NEF-00018', 250, 1, NULL),
    ('CAVE', 2, N'Enfermedad renal crónica estadio 2', 'DOC-NEF-00018', 60, 1, NULL),
    ('BATH', 1, N'Hiperlipidemia', 'DOC-ONC-00030', 210, 1, NULL),
    ('RIBC', 1, N'Migraña', 'DOC-DER-00005', 140, 1, NULL),
    ('HEOL', 1, N'Asma leve', 'DOC-MGE-00014', 220, 1, NULL),
    ('HEOL', 2, N'Bronquitis recurrente', 'DOC-MGE-00014', 400, 0, N'Resuelta sin recurrencias en dos años.'),
    ('GART', 1, N'Artrosis de rodilla', 'DOC-ORT-00037', 160, 1, NULL),
    ('SAND', 1, N'Gastritis crónica', 'DOC-MGE-00016', 100, 1, NULL),
    ('HEOM', 1, N'Asma infantil', 'DOC-PED-00039', 75, 1, NULL),
    ('MECS', 1, N'Hipotiroidismo', 'DOC-GIN-00009', 190, 1, NULL),
    ('IARA', 1, N'Rinitis alérgica', 'DOC-NUT-00022', 85, 1, NULL),
    ('PALR', 1, N'Lumbalgia crónica', 'DOC-MGE-00016', 170, 1, NULL);
INSERT INTO dbo.padecimiento_paciente
    (id_expediente_medico, numero_linea, descripcion, id_doctor_registra, fecha_registro, activo, fecha_inactivacion, motivo_inactivacion)
SELECT pa.id_expediente, x.linea, x.descripcion, d.id_doctor, DATEADD(day, -x.dias, SYSUTCDATETIME()), x.activo,
       CASE WHEN x.activo = 0 THEN DATEADD(day, -x.dias + 330, SYSUTCDATETIME()) END, x.motivo
FROM #b_pd AS x JOIN #b_pac AS pa ON pa.prefijo = x.pac JOIN #b_doc AS d ON d.ident = x.doc
ORDER BY x.dias DESC, x.pac, x.linea;
GO

-- Limpieza de las tablas de trabajo xd
DROP TABLE #b_pd, #b_al, #b_rm, #b_rp, #b_rf, #b_clin, #b_pg, #b_res, #b_fut, #b_f, #b_c, #b_plan, #b_doc, #b_pac, #b_cta, #b_n;
GO

-- ===== Módulo C ===== xd
-- ============================================================ xd
-- 007 (fragmento C): datos de prueba de tecnicos, servicios, ventas, inventario y bitacora de cuentas xd
-- Datos ficticios y deterministas anclados a la fecha de ejecucion (hoy en hora local). xd
-- Requiere 001 a 006 y el fragmento A (pacientes, personal, servicios y medicamentos); si ya existe EMP-00049 se aborta. xd
-- Tecnicos EMP-00049 a EMP-00060 (empleados sin cuenta): CAR 49-50, PED 51-53, ORT 54-55, generales 56-58, NUT 59-60 (60 inactivo). xd
-- Reservas R01 a R19: 12 en linea con pago verificado y 7 en caja con venta; ventas 1-7 (servicios), 8-15 (medicamentos), 16-17 (borradores). xd
-- Las existencias de medicamento no se tocan: las entradas se calculan para que la suma de movimientos sea exactamente medicamento.existencia. xd
-- Las anulaciones aprobadas devuelven al inventario sus piezas con un ajuste positivo; la venta no tiene estado anulada en el esquema. xd
-- ============================================================ xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para los indices filtrados xd
GO

-- Aborta si el fragmento ya se cargo antes xd
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'EMP-00049')
    RAISERROR(N'Los datos de prueba del fragmento C ya existen.', 16, 1);
GO

-- Tecnicos: tabla de trabajo con los 12 empleados sin cuenta y su laboratorio (NULL = Servicios generales) xd
CREATE TABLE #c_tec
(
    num varchar(20) NOT NULL, nombre nvarchar(60) NOT NULL, ap nvarchar(60) NOT NULL, am nvarchar(60) NULL,
    curp char(18) NOT NULL, correo nvarchar(254) NOT NULL, tel varchar(20) NOT NULL, codigo_esp char(3) NULL,
    activo bit NOT NULL, nota nvarchar(300) NULL, dias_contrato int NOT NULL
);
INSERT INTO #c_tec (num, nombre, ap, am, curp, correo, tel, codigo_esp, activo, nota, dias_contrato) VALUES
    ('EMP-00049', N'Daniel', N'Fierro', N'Lozano', 'FILD900314HDFRZNA1', N'daniel.fierro@hospital.demo', '5543010101', 'CAR', 1, N'Técnico en electrocardiografía y ecocardiografía.', 900),
    ('EMP-00050', N'Brisa', N'Cantú', N'Ayala', 'CAAB921105MDFNYRA2', N'brisa.cantu@hospital.demo', '5543010202', 'CAR', 1, N'Técnica en pruebas de esfuerzo.', 820),
    ('EMP-00051', N'Pablo', N'Orozco', N'Nieto', 'OONP880722HDFRZBA3', N'pablo.orozco@hospital.demo', '5543010303', 'PED', 1, N'Técnico en vacunación infantil.', 760),
    ('EMP-00052', N'Karla', N'Meza', N'Bernal', 'MEBK950218MDFZRRA4', N'karla.meza@hospital.demo', '5543010404', 'PED', 1, N'Técnica en tamiz neonatal.', 700),
    ('EMP-00053', N'Luis Ángel', N'Soto', N'Pardo', 'SOPL870930HDFTRSA5', N'luis.soto@hospital.demo', '5543010505', 'PED', 1, N'Cambió de Servicios generales al laboratorio de Pediatría.', 640),
    ('EMP-00054', N'Natalia', N'Quezada', N'Rubio', 'QURN910612MDFZBTA6', N'natalia.quezada@hospital.demo', '5543010606', 'ORT', 1, N'Técnica en densitometría y rehabilitación.', 580),
    ('EMP-00055', N'Gael', N'Paniagua', N'Soria', 'PASG930827HDFNRLA7', N'gael.paniagua@hospital.demo', '5543010707', 'ORT', 1, N'Técnico en radiografía de extremidades.', 520),
    ('EMP-00056', N'Itzel', N'Barragán', N'Toro', 'BATI940103MDFRRTA8', N'itzel.barragan@hospital.demo', '5543010808', NULL, 1, N'Técnica de laboratorio clínico general.', 480),
    ('EMP-00057', N'Mario', N'Cisneros', N'Pat', 'CIPM860519HDFSTRA9', N'mario.cisneros@hospital.demo', '5543010909', NULL, 1, N'Técnico en radiología general.', 440),
    ('EMP-00058', N'Rosa Elena', N'Valdés', N'Cuna', 'VACR890411MDFLNSA0', N'rosa.valdes@hospital.demo', '5543011010', NULL, 1, N'Técnica de toma de muestras.', 400),
    ('EMP-00059', N'Alan', N'Curiel', N'Mora', 'CUMA960225HDFRRLA1', N'alan.curiel@hospital.demo', '5543011111', 'NUT', 1, N'Técnico en antropometría y bioimpedancia.', 360),
    ('EMP-00060', N'Beatriz', N'Ocampo', N'Vite', 'OOVB830808MDFCTRA2', N'beatriz.ocampo@hospital.demo', '5543011212', 'NUT', 0, N'Técnica de nutrición, dada de baja.', 330);
GO

-- Empleados tecnicos (sin cuenta), registrados por REC-00001; el ultimo esta inactivo xd
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, activo, fecha_creacion)
SELECT NULL, t.num, t.nombre, t.ap, t.am, t.curp,
       DATEADD(day, -t.dias_contrato, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)), t.correo, t.tel,
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'),
       t.activo, DATEADD(day, -120, SYSUTCDATETIME())
FROM #c_tec t ORDER BY t.num;
GO

-- Tecnicos: su laboratorio es su especialidad; NULL atiende en Servicios generales xd
INSERT INTO dbo.tecnico (id_tecnico, id_especialidad, nota_calificacion, fecha_creacion)
SELECT e.id_empleado, s.id_especialidad, t.nota, DATEADD(day, -120, SYSUTCDATETIME())
FROM #c_tec t
JOIN dbo.empleado e ON e.numero_empleado = t.num
LEFT JOIN dbo.especialidad s ON s.codigo_institucional = t.codigo_esp
ORDER BY t.num;
GO

-- Pacientes que intervienen: se buscan por prefijo de CURP y nombre (el CURP completo depende de la fecha) xd
CREATE TABLE #c_pac (clave varchar(12) NOT NULL, curp_pre char(4) NOT NULL, nombre nvarchar(60) NOT NULL, id_paciente int NULL, id_cuenta int NULL);
INSERT INTO #c_pac (clave, curp_pre, nombre) VALUES
    ('lucia', 'HEOL', N'Lucía'), ('mateo', 'HEOM', N'Mateo'), ('javier', 'RASJ', N'Javier'), ('sofia', 'MECS', N'Sofía'),
    ('emilio', 'CAVE', N'Emilio'), ('camila', 'RIBC', N'Camila'), ('diego', 'SAND', N'Diego'), ('anapaula', 'IARA', N'Ana Paula'),
    ('hugo', 'BATH', N'Hugo'), ('fernanda', 'CARF', N'Fernanda'), ('teresa', 'GART', N'Teresa');
UPDATE c SET id_paciente = p.id_paciente, id_cuenta = p.id_cuenta_usuario
FROM #c_pac c JOIN dbo.paciente p ON LEFT(p.curp, 4) = c.curp_pre AND p.nombre = c.nombre;
GO

-- Solicitudes de servicio: una fila por servicio solicitado; dia es el desfase en dias del hoy local y minutos la hora local xd
-- La fila 11 (minutos NULL) empieza 90 minutos antes del momento de ejecucion, redondeado a la media hora xd
CREATE TABLE #c_sol
(
    k int NOT NULL PRIMARY KEY, rk varchar(6) NOT NULL, canal varchar(10) NOT NULL, pac varchar(12) NULL,
    cli_nom nvarchar(60) NULL, cli_ap nvarchar(60) NULL, cuenta_ref varchar(12) NOT NULL, serv nvarchar(80) NOT NULL,
    descr nvarchar(300) NULL, dia int NOT NULL, minutos int NULL, estado varchar(18) NOT NULL, tec varchar(20) NULL,
    id_paciente int NULL, id_cliente int NULL, id_cta_reserva int NULL, id_servicio smallint NULL, precio decimal(12,2) NULL,
    nombre nvarchar(80) NULL, lab nvarchar(80) NULL, start_local datetime2(3) NULL, start_utc datetime2(3) NULL,
    id_turno tinyint NULL, creacion_utc datetime2(3) NULL, llegada_utc datetime2(3) NULL, desenlace_utc datetime2(3) NULL,
    id_cta_recep int NULL, id_tecnico int NULL, id_reserva int NULL, id_solicitud int NULL
);
INSERT INTO #c_sol (k, rk, canal, pac, cli_nom, cli_ap, cuenta_ref, serv, descr, dia, minutos, estado, tec) VALUES
    (1,  'R01', 'online',  'lucia',    NULL, NULL, 'self',      N'Química sanguínea', NULL, -20, 540, 'performed', 'EMP-00056'),
    (2,  'R02', 'online',  'lucia',    NULL, NULL, 'self',      N'Electrocardiograma', NULL, 5, 630, 'to_perform', NULL),
    (3,  'R03', 'online',  'javier',   NULL, NULL, 'self',      N'Radiografía de tórax', NULL, -35, 660, 'performed', 'EMP-00057'),
    (4,  'R03', 'online',  'javier',   NULL, NULL, 'self',      N'Examen general de orina', NULL, -35, 720, 'performed', 'EMP-00057'),
    (5,  'R04', 'online',  'mateo',    NULL, NULL, 'lucia',     N'Vacunación infantil', NULL, -12, 960, 'performed', 'EMP-00051'),
    (6,  'R05', 'online',  'sofia',    NULL, NULL, 'self',      N'Examen de agudeza visual', NULL, 9, 900, 'to_perform', NULL),
    (7,  'R06', 'online',  'emilio',   NULL, NULL, 'self',      N'Densitometría ósea', NULL, -8, 600, 'performed', 'EMP-00054'),
    (8,  'R07', 'online',  'camila',   NULL, NULL, 'self',      N'Bioimpedancia', NULL, -15, 510, 'no_show', NULL),
    (9,  'R08', 'online',  'diego',    NULL, NULL, 'self',      N'Análisis de sangre (Biometría hemática)', NULL, -50, 480, 'performed', 'EMP-00058'),
    (10, 'R09', 'online',  'anapaula', NULL, NULL, 'self',      N'Plan de alimentación', NULL, 3, 810, 'to_perform', NULL),
    (11, 'R10', 'online',  'hugo',     NULL, NULL, 'self',      N'Prueba de esfuerzo', NULL, 0, NULL, 'arrival_registered', 'EMP-00049'),
    (12, 'R11', 'online',  'sofia',    NULL, NULL, 'self',      N'Examen general de orina', NULL, -28, 870, 'performed', 'EMP-00056'),
    (13, 'R12', 'online',  'fernanda', NULL, NULL, 'self',      N'Electrocardiograma', NULL, -3, 1020, 'performed', 'EMP-00050'),
    (14, 'R13', 'cashier', 'teresa',   NULL, NULL, 'CAJ-00001', N'Servicio personalizado', N'Toma de presión arterial y glucosa capilar', -14, 570, 'performed', 'EMP-00057'),
    (15, 'R14', 'cashier', NULL, N'Aurelio', N'Becerra', 'CAJ-00002', N'Servicio personalizado', N'Toma de presión arterial y glucosa capilar', -9, 600, 'performed', 'EMP-00058'),
    (16, 'R15', 'cashier', 'hugo',      NULL, NULL, 'CAJ-00001', N'Servicio personalizado', N'toma de presión arterial y glucosa capilar', 1, 660, 'to_perform', NULL),
    (17, 'R16', 'cashier', NULL, N'Beatriz', N'Cabrera', 'CAJ-00002', N'Rehabilitación física', NULL, -6, 960, 'performed', 'EMP-00055'),
    (18, 'R17', 'cashier', NULL, N'Cristian', N'Dávila', 'CAJ-00001', N'Electrocardiograma', NULL, -4, 750, 'performed', 'EMP-00049'),
    (19, 'R18', 'cashier', 'javier',    NULL, NULL, 'CAJ-00002', N'Ecocardiograma', NULL, -18, 930, 'performed', 'EMP-00050'),
    (20, 'R19', 'cashier', NULL, N'Dalia', N'Estrada', 'CAJ-00001', N'Química sanguínea', NULL, -2, 510, 'performed', 'EMP-00056');
GO

-- Resolucion de claves: cliente, cuenta que reserva, servicio, laboratorio, tecnico y recepcionista que registra la llegada xd
UPDATE s SET id_paciente = p.id_paciente FROM #c_sol s JOIN #c_pac p ON p.clave = s.pac;
UPDATE s SET id_cliente = c.id_cliente_sin_cuenta FROM #c_sol s JOIN dbo.cliente_sin_cuenta c ON c.nombre = s.cli_nom AND c.apellido_paterno = s.cli_ap;
UPDATE s SET id_cta_reserva = CASE
        WHEN s.cuenta_ref LIKE 'CAJ-%' THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = s.cuenta_ref)
        WHEN s.cuenta_ref = 'self' THEN p.id_cuenta
        ELSE (SELECT q.id_cuenta FROM #c_pac q WHERE q.clave = s.cuenta_ref) END
FROM #c_sol s LEFT JOIN #c_pac p ON p.clave = s.pac;
UPDATE s SET id_servicio = v.id_servicio, precio = v.precio, nombre = v.nombre,
             lab = CASE WHEN v.ambito = 'general' THEN N'Laboratorio de Servicios generales'
                        ELSE N'Laboratorio de ' + (SELECT TOP (1) e.nombre FROM dbo.especialidad_servicio es JOIN dbo.especialidad e ON e.id_especialidad = es.id_especialidad
                                                   WHERE es.id_servicio = v.id_servicio AND es.activo = 1) END
FROM #c_sol s JOIN dbo.servicio v ON v.nombre = s.serv;
UPDATE s SET id_tecnico = e.id_empleado FROM #c_sol s JOIN dbo.empleado e ON e.numero_empleado = s.tec;
UPDATE s SET id_cta_recep = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = CASE WHEN s.k % 2 = 0 THEN 'REC-00002' ELSE 'REC-00001' END)
FROM #c_sol s;
GO

-- Tiempos: inicio local en la rejilla de 30 minutos, UTC, turno, creacion de la reserva, llegada y desenlace xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @ahora_l datetime2(3) = dbo.fn_hora_local(@ahora);
DECLARE @base datetime2(3) = CAST(CAST(@ahora_l AS date) AS datetime2(3));
UPDATE #c_sol SET start_local = CASE WHEN minutos IS NULL
        THEN DATEADD(minute, CAST(FLOOR(DATEDIFF(minute, @base, DATEADD(minute, -90, @ahora_l)) / 30.0) AS int) * 30, @base)
        ELSE DATEADD(minute, minutos, DATEADD(day, dia, @base)) END;
UPDATE #c_sol SET start_utc = dbo.fn_utc_desde_local(start_local),
                  id_turno = CASE WHEN DATEPART(hour, start_local) BETWEEN 7 AND 13 THEN 1 WHEN DATEPART(hour, start_local) BETWEEN 14 AND 20 THEN 2 ELSE 3 END;
UPDATE #c_sol SET creacion_utc = CASE WHEN start_utc > @ahora THEN DATEADD(hour, -(k + 1), @ahora)
                                      WHEN canal = 'online' THEN DATEADD(day, -2, start_utc) ELSE DATEADD(hour, -2, start_utc) END;
-- Todas las solicitudes de una reserva comparten la fecha de creacion xd
UPDATE s SET creacion_utc = m.minimo FROM #c_sol s JOIN (SELECT rk, MIN(creacion_utc) AS minimo FROM #c_sol GROUP BY rk) m ON m.rk = s.rk;
UPDATE #c_sol SET llegada_utc = CASE WHEN estado IN ('arrival_registered', 'performed') THEN DATEADD(minute, (k % 7) - 3, start_utc) END,
                  desenlace_utc = CASE estado WHEN 'performed' THEN DATEADD(minute, 70 + (k % 20), start_utc)
                                              WHEN 'no_show' THEN DATEADD(minute, 30, start_utc) END;
GO

-- Reservas: una por clave R, con folio SRV-<anio>-<6 digitos> de la secuencia, en orden de clave xd
CREATE TABLE #c_res
(
    rk varchar(6) NOT NULL PRIMARY KEY, canal varchar(10) NOT NULL, id_paciente int NULL, id_cliente int NULL, id_cuenta int NOT NULL,
    creacion datetime2(3) NOT NULL, monto decimal(12,2) NULL, folio varchar(20) NULL, id_reserva int NULL, id_evento bigint NULL
);
INSERT INTO #c_res (rk, canal, id_paciente, id_cliente, id_cuenta, creacion, monto)
SELECT rk, MAX(canal), MAX(id_paciente), MAX(id_cliente), MAX(id_cta_reserva), MIN(creacion_utc), SUM(CAST(precio AS decimal(12,2)))
FROM #c_sol GROUP BY rk;
SELECT rk, NEXT VALUE FOR dbo.seq_folio_reserva_servicio OVER (ORDER BY rk) AS n INTO #c_seqres FROM #c_res;
UPDATE r SET folio = 'SRV-' + CAST(YEAR(dbo.fn_hora_local(r.creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(q.n AS varchar(6)), 6)
FROM #c_res r JOIN #c_seqres q ON q.rk = r.rk;
DROP TABLE #c_seqres;
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cliente_sin_cuenta, id_cuenta_reserva, fecha_creacion)
SELECT folio, canal, id_paciente, id_cliente, id_cuenta, creacion FROM #c_res ORDER BY rk;
UPDATE r SET id_reserva = x.id_reserva_servicio FROM #c_res r JOIN dbo.reserva_servicio x ON x.folio = r.folio;
UPDATE s SET id_reserva = r.id_reserva FROM #c_sol s JOIN #c_res r ON r.rk = s.rk;
GO

-- Solicitudes de servicio: precio y nombre congelados, una hora en la rejilla, tecnico solo si hubo llegada xd
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, descripcion_personalizada, motivo_personalizado,
                                    fecha_inicio_programado, fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento,
                                    id_tecnico_realiza, fecha_asignacion_tecnico, id_cuenta_asigna_tecnico, fecha_desenlace, fecha_creacion)
SELECT s.id_servicio, s.nombre, s.id_reserva, 1, s.precio, s.descr,
       CASE WHEN s.descr IS NOT NULL THEN N'Control de rutina pedido por el cliente' END,
       s.start_utc, DATEADD(minute, 60, s.start_utc), s.id_turno, s.lab, s.estado,
       s.id_tecnico, CASE WHEN s.id_tecnico IS NOT NULL THEN s.llegada_utc END, CASE WHEN s.id_tecnico IS NOT NULL THEN s.id_cta_recep END,
       s.desenlace_utc, s.creacion_utc
FROM #c_sol s ORDER BY s.k;
UPDATE s SET id_solicitud = x.id_solicitud_servicio FROM #c_sol s JOIN dbo.solicitud_servicio x ON x.id_reserva_servicio = s.id_reserva AND x.id_servicio = s.id_servicio;
GO

-- Pagos en linea de las reservas en linea: evento del proveedor verificado y su pago; el pago llega 3 minutos despues de reservar xd
INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor, fecha_recepcion, fecha_verificacion,
                                       carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
SELECT NULL, 'DEMO-' + r.folio, 'TXN-' + r.folio, NULL, r.monto, 'MXN', DATEADD(minute, 3, r.creacion), DATEADD(minute, 4, r.creacion), DATEADD(minute, 5, r.creacion),
       N'{"referencia":"' + r.folio + N'","estado":"approved","monto":' + CAST(r.monto AS nvarchar(20)) + N',"moneda":"MXN"}',
       'matched', 'system', NULL, DATEADD(minute, 5, r.creacion), 'applied'
FROM #c_res r WHERE r.canal = 'online' ORDER BY r.rk;
UPDATE r SET id_evento = e.id_evento_proveedor_pago FROM #c_res r JOIN dbo.evento_proveedor_pago e ON e.clave_deduplicacion = 'DEMO-' + r.folio;
INSERT INTO dbo.pago_en_linea (id_linea_captura, id_reserva_servicio, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
SELECT NULL, r.id_reserva, r.id_evento, 'TXN-' + r.folio, r.monto, 'MXN', DATEADD(minute, 3, r.creacion), DATEADD(minute, 5, r.creacion), DATEADD(minute, 5, r.creacion)
FROM #c_res r WHERE r.canal = 'online' ORDER BY r.rk;
GO

-- Llegadas de servicio: dentro de 15 minutos del inicio; el menor llega con su tutor y el documento rota entre INE, pasaporte y otro xd
INSERT INTO dbo.llegada (id_cita, id_solicitud_servicio, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, documento_identidad_otro, id_tutor, notas)
SELECT NULL, s.id_solicitud, s.id_cta_recep, s.llegada_utc, CASE s.k % 3 WHEN 0 THEN 'ine' WHEN 1 THEN 'passport' ELSE 'other' END,
       CASE WHEN s.k % 3 = 2 THEN N'Licencia de conducir' END,
       CASE WHEN s.pac = 'mateo' THEN (SELECT t.id_tutor FROM dbo.tutor t JOIN #c_pac p ON p.clave = 'lucia' AND t.id_cuenta_usuario = p.id_cuenta) END,
       CASE WHEN s.pac = 'mateo' THEN N'Acude con su madre' END
FROM #c_sol s WHERE s.estado IN ('arrival_registered', 'performed') ORDER BY s.k;
GO

-- Resultados simulados de los servicios realizados; las solicitudes 1 y 9 llevan ademas una version 2 corregida por recepcion xd
INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, codigo_plantilla, resumen_resultado, referencia_documento_informe, datos_grafica, es_simulado, tipo_genera, id_cuenta_genera, fecha_generacion)
SELECT s.id_solicitud, 1, 'PLANTILLA-SIMPLE', N'Resultado de ' + s.nombre + N' dentro de los valores de referencia (simulado).',
       N'informes/' + r.folio + N'-v1.pdf', NULL, 1, 'system', NULL, DATEADD(minute, 10, s.desenlace_utc)
FROM #c_sol s JOIN #c_res r ON r.rk = s.rk WHERE s.estado = 'performed' ORDER BY s.k;
INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, codigo_plantilla, resumen_resultado, referencia_documento_informe, datos_grafica, es_simulado, tipo_genera, id_cuenta_genera, fecha_generacion)
SELECT s.id_solicitud, 2, 'PLANTILLA-SIMPLE', N'Resultado de ' + s.nombre + N' corregido: se aclaró el resumen capturado (simulado).',
       N'informes/' + r.folio + N'-v2.pdf', NULL, 1, 'account', s.id_cta_recep, DATEADD(day, 1, s.desenlace_utc)
FROM #c_sol s JOIN #c_res r ON r.rk = s.rk WHERE s.k IN (1, 9) ORDER BY s.k;
GO

-- Bitacora de solicitudes: alta, llegada, realizacion, inasistencia y correccion xd
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'request', NULL, 'to_perform', N'Reserva ' + r.folio + N' de ' + s.nombre,
       CASE s.canal WHEN 'online' THEN 'patient' ELSE 'cashier' END, s.id_cta_reserva, NULL, s.creacion_utc
FROM #c_sol s JOIN #c_res r ON r.rk = s.rk;
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'fulfillment', 'to_perform', 'arrival_registered', N'Llegada registrada; técnico ' + s.tec, 'receptionist', s.id_cta_recep, NULL, s.llegada_utc
FROM #c_sol s WHERE s.estado IN ('arrival_registered', 'performed');
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'fulfillment', 'arrival_registered', 'performed', N'Servicio realizado', 'receptionist', s.id_cta_recep, NULL, s.desenlace_utc
FROM #c_sol s WHERE s.estado = 'performed';
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'fulfillment', 'to_perform', 'no_show', N'El paciente no acudió dentro de los 15 minutos', 'system', NULL, NULL, s.desenlace_utc
FROM #c_sol s WHERE s.estado = 'no_show';
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'correction', N'versión 1', N'versión 2', N'Se emitió la versión 2 del resultado', 'receptionist', s.id_cta_recep, N'Corrección del resumen capturado', DATEADD(day, 1, s.desenlace_utc)
FROM #c_sol s WHERE s.k IN (1, 9);
GO


-- Ventas: 1 a 7 son las compras en caja de servicios (una por reserva en caja), 8 a 15 de medicamentos y 16 y 17 borradores xd
-- La venta 15 la hizo CAJ-00003 antes de su baja; el resto, CAJ-00001 o CAJ-00002 xd
CREATE TABLE #c_v
(
    vk int NOT NULL PRIMARY KEY, tipo varchar(5) NOT NULL, cajero varchar(20) NOT NULL, pac varchar(12) NULL, cli_nom nvarchar(60) NULL, cli_ap nvarchar(60) NULL,
    nombre_cliente nvarchar(150) NULL, dias int NULL, rk varchar(6) NULL, estado varchar(10) NOT NULL,
    id_cuenta int NULL, id_paciente int NULL, id_cliente int NULL, creacion datetime2(3) NULL, finalizacion datetime2(3) NULL, folio varchar(20) NULL, id_venta int NULL
);
INSERT INTO #c_v (vk, tipo, cajero, pac, cli_nom, cli_ap, nombre_cliente, dias, rk, estado) VALUES
    (1,  'svc',   'CAJ-00001', 'teresa', NULL, NULL, NULL, NULL, 'R13', 'finalized'),
    (2,  'svc',   'CAJ-00002', NULL, N'Aurelio', N'Becerra', NULL, NULL, 'R14', 'finalized'),
    (3,  'svc',   'CAJ-00001', 'hugo', NULL, NULL, NULL, NULL, 'R15', 'finalized'),
    (4,  'svc',   'CAJ-00002', NULL, N'Beatriz', N'Cabrera', NULL, NULL, 'R16', 'finalized'),
    (5,  'svc',   'CAJ-00001', NULL, N'Cristian', N'Dávila', NULL, NULL, 'R17', 'finalized'),
    (6,  'svc',   'CAJ-00002', 'javier', NULL, NULL, NULL, NULL, 'R18', 'finalized'),
    (7,  'svc',   'CAJ-00001', NULL, N'Dalia', N'Estrada', NULL, NULL, 'R19', 'finalized'),
    (8,  'med',   'CAJ-00001', 'lucia', NULL, NULL, NULL, 40, NULL, 'finalized'),
    (9,  'med',   'CAJ-00001', 'javier', NULL, NULL, NULL, 33, NULL, 'finalized'),
    (10, 'med',   'CAJ-00002', NULL, N'Aurelio', N'Becerra', NULL, 26, NULL, 'finalized'),
    (11, 'med',   'CAJ-00002', NULL, NULL, NULL, N'Cliente de mostrador', 21, NULL, 'finalized'),
    (12, 'med',   'CAJ-00001', 'camila', NULL, NULL, NULL, 17, NULL, 'finalized'),
    (13, 'med',   'CAJ-00002', 'hugo', NULL, NULL, NULL, 10, NULL, 'finalized'),
    (14, 'med',   'CAJ-00001', 'sofia', NULL, NULL, NULL, 5, NULL, 'finalized'),
    (15, 'med',   'CAJ-00003', 'lucia', NULL, NULL, NULL, 95, NULL, 'finalized'),
    (16, 'draft', 'CAJ-00001', NULL, NULL, NULL, N'Cliente en espera', 0, NULL, 'draft'),
    (17, 'draft', 'CAJ-00002', 'javier', NULL, NULL, NULL, 0, NULL, 'draft');
UPDATE v SET id_cuenta = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = v.cajero) FROM #c_v v;
UPDATE v SET id_paciente = p.id_paciente FROM #c_v v JOIN #c_pac p ON p.clave = v.pac;
UPDATE v SET id_cliente = c.id_cliente_sin_cuenta FROM #c_v v JOIN dbo.cliente_sin_cuenta c ON c.nombre = v.cli_nom AND c.apellido_paterno = v.cli_ap;
GO

-- Fechas de las ventas: las de servicio siguen la creacion de su reserva; las de medicamento, los dias atras; los borradores, hace 30 min y 3 h xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
UPDATE v SET creacion = r.creacion, finalizacion = DATEADD(minute, 6, r.creacion) FROM #c_v v JOIN #c_res r ON r.rk = v.rk WHERE v.tipo = 'svc';
UPDATE #c_v SET finalizacion = DATEADD(minute, -(vk * 7), DATEADD(day, -dias, @ahora)), creacion = DATEADD(minute, -(vk * 7) - 8, DATEADD(day, -dias, @ahora)) WHERE tipo = 'med';
UPDATE #c_v SET creacion = DATEADD(minute, -30, @ahora) WHERE vk = 16;
UPDATE #c_v SET creacion = DATEADD(hour, -3, @ahora) WHERE vk = 17;
SELECT vk, NEXT VALUE FOR dbo.seq_folio_recibo_venta OVER (ORDER BY finalizacion, vk) AS n INTO #c_seqv FROM #c_v WHERE estado = 'finalized';
UPDATE v SET folio = 'VTA-' + CAST(YEAR(dbo.fn_hora_local(v.finalizacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(q.n AS varchar(6)), 6)
FROM #c_v v JOIN #c_seqv q ON q.vk = v.vk;
DROP TABLE #c_seqv;
INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_paciente, id_cliente_sin_cuenta, nombre_cliente, estado, monto_total, fecha_finalizacion, fecha_creacion)
SELECT folio, id_cuenta, id_paciente, id_cliente, nombre_cliente, estado, CASE WHEN estado = 'finalized' THEN 0 END, finalizacion, creacion
FROM #c_v ORDER BY vk;
UPDATE v SET id_venta = x.id_venta FROM #c_v v JOIN dbo.venta x ON x.id_cuenta_cajero = v.id_cuenta AND x.fecha_creacion = v.creacion;
GO

-- Lineas de venta de servicios: una por solicitud pagada en caja, con el precio congelado xd
INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
SELECT v.id_venta, ROW_NUMBER() OVER (PARTITION BY v.vk ORDER BY s.k), NULL, s.id_servicio, s.id_solicitud, 1, s.precio
FROM #c_v v JOIN #c_sol s ON s.rk = v.rk WHERE v.tipo = 'svc' ORDER BY v.vk, s.k;
GO

-- Lineas de venta de medicamentos; los que exigen receta llevan una receta externa verificada por el cajero xd
-- accion: NULL sin receta; stamped = sellada y devuelta, returned = devuelta, retained = retenida (antibiotico) xd
CREATE TABLE #c_ml (vk int NOT NULL, n smallint NOT NULL, med nvarchar(100) NOT NULL, cant int NOT NULL, accion varchar(10) NULL);
INSERT INTO #c_ml (vk, n, med, cant, accion) VALUES
    (8, 1, N'Losartán', 1, 'stamped'),
    (9, 1, N'Metformina', 2, 'stamped'), (9, 2, N'Paracetamol', 1, NULL),
    (10, 1, N'Amoxicilina', 1, 'retained'),
    (11, 1, N'Ibuprofeno', 3, NULL), (11, 2, N'Paracetamol', 2, NULL),
    (12, 1, N'Omeprazol', 1, 'returned'), (12, 2, N'Ácido acetilsalicílico', 2, NULL),
    (13, 1, N'Loratadina', 2, NULL), (13, 2, N'Ibuprofeno', 1, NULL),
    (14, 1, N'Salbutamol', 2, 'stamped'),
    (15, 1, N'Paracetamol', 1, NULL), (15, 2, N'Loratadina', 1, NULL),
    (16, 1, N'Ibuprofeno', 1, NULL);
INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario, origen_receta, id_receta,
                             nombre_prescriptor, cedula_prescriptor, fecha_prescripcion, accion_documento, id_cuenta_verifica_receta, fecha_verificacion_receta)
SELECT v.id_venta, l.n, m.id_medicamento, NULL, NULL, l.cant, m.precio_unitario,
       CASE WHEN l.accion IS NOT NULL THEN 'external' END, NULL,
       CASE WHEN l.accion IS NOT NULL THEN CHOOSE(v.vk % 3 + 1, N'Dr. Álvaro Mendiola Reyes', N'Dra. Silvia Corona Beltrán', N'Dr. Gerardo Palma Ocaña') END,
       CASE WHEN l.accion IS NOT NULL THEN CAST(7000000 + v.vk * 1111 AS varchar(20)) END,
       CASE WHEN l.accion IS NOT NULL THEN DATEADD(day, -2, CAST(dbo.fn_hora_local(v.finalizacion) AS date)) END,
       l.accion,
       CASE WHEN l.accion IS NOT NULL THEN v.id_cuenta END,
       CASE WHEN l.accion IS NOT NULL THEN DATEADD(minute, -2, v.finalizacion) END
FROM #c_ml l JOIN #c_v v ON v.vk = l.vk JOIN dbo.medicamento m ON m.nombre = l.med
ORDER BY l.vk, l.n;
-- Total de cada venta finalizada: la suma de sus lineas xd
UPDATE x SET monto_total = dbo.fn_total_venta(x.id_venta) FROM dbo.venta x JOIN #c_v v ON v.id_venta = x.id_venta WHERE v.estado = 'finalized';
GO

-- Anulaciones de venta: 3 aprobadas (medicamentos), 4 pendientes y 5 rechazadas (los servicios no se anulan, D-78); las decide ADM-00001 xd
CREATE TABLE #c_an (n int NOT NULL PRIMARY KEY, vk int NOT NULL, estado varchar(10) NOT NULL, motivo nvarchar(300) NOT NULL, evidencia nvarchar(300) NULL, nota nvarchar(500) NULL);
INSERT INTO #c_an (n, vk, estado, motivo, evidencia, nota) VALUES
    (1, 8,  'approved', N'El paciente devolvió la caja sin abrir por un error de dosis', N'Ticket y caja sellada', N'Devolución aprobada; las piezas regresan al inventario.'),
    (2, 9,  'approved', N'Duplicidad de cobro detectada al cerrar la caja', N'Corte de caja del día', N'Cobro duplicado confirmado; las piezas regresan al inventario.'),
    (3, 14, 'approved', N'El médico cambió el tratamiento antes de salir de la farmacia', N'Receta corregida', N'Cambio de tratamiento confirmado; las piezas regresan al inventario.'),
    (4, 3,  'pending',  N'El cliente pidió corregir el servicio comprado', NULL, NULL),
    (5, 10, 'pending',  N'Receta retenida con una fecha ilegible', N'Foto de la receta', NULL),
    (6, 11, 'pending',  N'Cantidad capturada de más en el mostrador', NULL, NULL),
    (7, 13, 'pending',  N'Cobro con el precio de otra presentación', N'Ticket impreso', NULL),
    (8, 1,  'rejected', N'El cliente no desea el servicio personalizado', NULL, N'Los servicios pagados no se cancelan ni se reembolsan (D-78).'),
    (9, 2,  'rejected', N'El cliente quiere cambiar la fecha del servicio', NULL, N'Los servicios pagados no se cancelan ni se reembolsan (D-78).'),
    (10, 4, 'rejected', N'El paciente se arrepintió de la rehabilitación', NULL, N'Los servicios pagados no se cancelan ni se reembolsan (D-78).'),
    (11, 12, 'rejected', N'El cliente alega que el medicamento era otro', N'Sin evidencia', N'La receta verificada coincide con lo vendido.'),
    (12, 15, 'rejected', N'Reclamo fuera del plazo de revisión', NULL, N'Pasaron más de 90 días desde la venta.');
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
INSERT INTO dbo.solicitud_anulacion_venta (id_venta, id_cuenta_solicita, fecha_solicitud, motivo, referencia_evidencia, estado, id_cuenta_decide, fecha_decision, nota_decision)
SELECT v.id_venta, v.id_cuenta, s.fecha, a.motivo, a.evidencia, a.estado,
       CASE WHEN a.estado <> 'pending' THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001') END,
       CASE WHEN a.estado <> 'pending' THEN DATEADD(hour, 2, s.fecha) END,
       a.nota
FROM #c_an a JOIN #c_v v ON v.vk = a.vk
CROSS APPLY (SELECT CASE WHEN DATEADD(day, 1, v.finalizacion) > @ahora THEN DATEADD(minute, 20, v.finalizacion) ELSE DATEADD(day, 1, v.finalizacion) END AS fecha) s
ORDER BY a.n;
GO

-- Incidencias de venta: 5 abiertas, 4 revisadas y 3 cerradas; las revisa ADM-00001 xd
CREATE TABLE #c_inc (n int NOT NULL PRIMARY KEY, vk int NOT NULL, estado varchar(12) NOT NULL, descr nvarchar(500) NOT NULL, resultado nvarchar(500) NULL);
INSERT INTO #c_inc (n, vk, estado, descr, resultado) VALUES
    (1,  9,  'open',     N'Faltó una pieza al contar los medicamentos entregados', NULL),
    (2,  11, 'open',     N'El ticket salió con un precio distinto al del anaquel', NULL),
    (3,  13, 'open',     N'El cliente pidió factura y el sistema no la emitió', NULL),
    (4,  5,  'open',     N'El servicio se cobró sin registrar el teléfono del cliente', NULL),
    (5,  7,  'open',     N'La caja marcó una diferencia de cinco pesos al cierre', NULL),
    (6,  8,  'reviewed', N'La receta externa no tenía sello de la farmacia', N'Se capacitó al cajero en el sellado de recetas.'),
    (7,  12, 'reviewed', N'La existencia no coincidía con el conteo físico', N'Se hizo un ajuste de inventario y se documentó.'),
    (8,  4,  'reviewed', N'El cliente reclamó el horario del servicio', N'Recepción confirmó el horario con el cliente.'),
    (9,  15, 'reviewed', N'Comprobante extraviado por el paciente', N'Se reimprimió el comprobante.'),
    (10, 1,  'closed',   N'El servicio personalizado se capturó con otra descripción', N'Se corrigió la descripción antes de la realización.'),
    (11, 2,  'closed',   N'El cliente sin cuenta no recibió su recibo', N'Se entregó el recibo en el siguiente visita.'),
    (12, 14, 'closed',   N'El inhalador se entregó sin instructivo', N'Se entregó el instructivo y se cerró el caso.');
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
INSERT INTO dbo.incidencia_venta (id_venta, id_cuenta_reporta, fecha_reporte, descripcion, estado_revision, id_cuenta_revisa, fecha_revision, resultado_revision)
SELECT v.id_venta, v.id_cuenta, DATEADD(minute, 30, v.finalizacion), i.descr, i.estado,
       CASE WHEN i.estado <> 'open' THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001') END,
       CASE WHEN i.estado <> 'open' THEN DATEADD(hour, 20, v.finalizacion) END,
       i.resultado
FROM #c_inc i JOIN #c_v v ON v.vk = i.vk ORDER BY i.n;
GO

-- Movimientos de inventario: ventas (descuentos de las lineas), ajustes y entradas; la suma por medicamento es medicamento.existencia xd
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT lv.id_medicamento, 'sale', -lv.cantidad, lv.id_linea_venta, NULL, 'account', v.id_cuenta, v.finalizacion
FROM dbo.linea_venta lv JOIN #c_v v ON v.id_venta = lv.id_venta
WHERE v.tipo = 'med' AND v.estado = 'finalized' AND lv.id_medicamento IS NOT NULL
ORDER BY lv.id_linea_venta;
-- Reingreso de las piezas de las anulaciones aprobadas (ajuste positivo) xd
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT lv.id_medicamento, 'adjustment', lv.cantidad, NULL, N'Reingreso por anulación aprobada de la venta ' + v.folio, 'account',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001'),
       (SELECT s.fecha_decision FROM dbo.solicitud_anulacion_venta s WHERE s.id_venta = v.id_venta AND s.estado = 'approved')
FROM dbo.linea_venta lv JOIN #c_v v ON v.id_venta = lv.id_venta JOIN #c_an a ON a.vk = v.vk AND a.estado = 'approved'
WHERE lv.id_medicamento IS NOT NULL ORDER BY lv.id_linea_venta;
-- Mermas y ajustes por conteo fisico xd
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT m.id_medicamento, 'adjustment', v.cant, NULL, v.motivo, 'account',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001'), DATEADD(day, -v.dias, SYSUTCDATETIME())
FROM (VALUES (N'Cefalexina', -15, N'Merma por caducidad de un lote', 60), (N'Ibuprofeno', -4, N'Ajuste por conteo físico del inventario', 45)) v(nombre, cant, motivo, dias)
JOIN dbo.medicamento m ON m.nombre = v.nombre;
-- Entradas: dos recepciones por medicamento (hace 150 y 120 dias) que cuadran la suma con la existencia xd
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT x.id_medicamento, 'entry', x.primera, NULL, N'Recepción del primer lote', 'account',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001'), DATEADD(day, -150, SYSUTCDATETIME())
FROM (SELECT m.id_medicamento, (m.existencia - ISNULL(s.suma, 0)) / 2 AS primera FROM dbo.medicamento m
      LEFT JOIN (SELECT id_medicamento, SUM(cantidad) AS suma FROM dbo.movimiento_inventario GROUP BY id_medicamento) s ON s.id_medicamento = m.id_medicamento
      WHERE m.nombre IN (N'Losartán', N'Metformina', N'Amoxicilina', N'Cefalexina', N'Omeprazol', N'Ibuprofeno', N'Paracetamol', N'Ácido acetilsalicílico', N'Loratadina', N'Salbutamol')) x
WHERE x.primera > 0;
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT m.id_medicamento, 'entry', m.existencia - s.suma, NULL, N'Recepción del segundo lote', 'account',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001'), DATEADD(day, -120, SYSUTCDATETIME())
FROM dbo.medicamento m JOIN (SELECT id_medicamento, SUM(cantidad) AS suma FROM dbo.movimiento_inventario GROUP BY id_medicamento) s ON s.id_medicamento = m.id_medicamento
WHERE m.nombre IN (N'Losartán', N'Metformina', N'Amoxicilina', N'Cefalexina', N'Omeprazol', N'Ibuprofeno', N'Paracetamol', N'Ácido acetilsalicílico', N'Loratadina', N'Salbutamol')
  AND m.existencia - s.suma > 0;
GO

-- Bitacora de cuentas: altas de tecnicos, cambio de laboratorio, baja, cambios de horario e inicios de sesion xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT NULL, e.id_empleado, NULL, 'record_registered', NULL, NULL, N'técnico ' + t.num, 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, e.fecha_creacion
FROM #c_tec t JOIN dbo.empleado e ON e.numero_empleado = t.num;
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT NULL, e.id_empleado, NULL, 'technician_laboratory_changed', NULL, N'Laboratorio de Servicios generales', N'Laboratorio de Pediatría', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, DATEADD(day, -100, SYSUTCDATETIME())
FROM dbo.empleado e WHERE e.numero_empleado = 'EMP-00053';
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT NULL, e.id_empleado, NULL, 'record_deactivated', NULL, N'activo', N'inactivo', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.15', N'Terminó su contrato de servicio', DATEADD(day, -45, SYSUTCDATETIME())
FROM dbo.empleado e WHERE e.numero_empleado = 'EMP-00060';
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT e.id_cuenta_usuario, e.id_empleado, NULL, 'schedule_changed', NULL, NULL, N'Bloque semanal vigente desde hace seis meses', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, DATEADD(day, -30 - e.id_empleado % 7, SYSUTCDATETIME())
FROM dbo.empleado e WHERE e.numero_empleado IN ('EMP-00008', 'EMP-00025', 'EMP-00041');
-- Inicios de sesion correctos de pacientes y personal, y dos intentos fallidos xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, NULL, NULL, 'login_succeeded', NULL, NULL, NULL, v.actor, c.id_cuenta_usuario, v.ip, NULL, DATEADD(day, -v.dias, SYSUTCDATETIME())
FROM (VALUES ('lucia.hernandez@correo.demo', NULL, 'patient', '189.203.10.20', 1), ('javier.ramirez@correo.demo', NULL, 'patient', '189.203.10.21', 2),
             ('sofia.mendoza@correo.demo', NULL, 'patient', '189.203.10.22', 3), (NULL, 'CAJ-00001', 'cashier', '10.0.0.30', 1),
             (NULL, 'REC-00002', 'receptionist', '10.0.0.31', 2), (NULL, 'ADM-00001', 'administrator', '10.0.0.32', 4)) v(correo, ident, actor, ip, dias)
JOIN dbo.cuenta_usuario c ON c.correo_acceso = v.correo OR c.identificador_institucional = v.ident;
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
VALUES (NULL, NULL, NULL, 'login_failed', N'desconocido@correo.demo', NULL, NULL, 'system', NULL, '189.203.10.99', NULL, DATEADD(day, -2, SYSUTCDATETIME())),
       (NULL, NULL, NULL, 'login_failed', N'CAJ-99999', NULL, NULL, 'system', NULL, '10.0.0.33', NULL, DATEADD(day, -1, SYSUTCDATETIME()));
GO

DROP TABLE #c_tec, #c_pac, #c_sol, #c_res, #c_v, #c_ml, #c_an, #c_inc;
GO

-- ===== Módulo D: seguimiento de recepción ===== xd
-- ============================================================ xd
-- 007 (fragmento D): cuatro citas pasadas pagadas en estado 2 para vw_seguimiento_recepcion xd
-- Dos sin llegada tras 15 minutos y dos con llegada y sin receta emitida, ancladas a la fecha de ejecucion (hoy en hora local). xd
-- Requiere 001 a 006 y los fragmentos A y B; las citas se insertan con datos congelados, igual que las pasadas del fragmento B. xd
-- ============================================================ xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para los indices filtrados xd
GO

-- Aborta si el fragmento ya se cargo antes xd
IF EXISTS (SELECT 1 FROM dbo.cita WHERE id_estado_cita = 2 AND fecha_inicio < SYSUTCDATETIME()
           AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = cita.id_cita))
    RAISERROR(N'Los datos de prueba del fragmento D ya existen.', 16, 1);
GO

-- Plan: tipo 'a' sin llegada; tipo 'b' con llegada y sin receta; dias hacia atras minimos y hora local de inicio xd
CREATE TABLE #d_plan (k int NOT NULL PRIMARY KEY, tipo char(1) NOT NULL, pac char(4) NOT NULL, doc varchar(20) NOT NULL, dmin smallint NOT NULL, hhmm char(5) NOT NULL);
INSERT INTO #d_plan (k, tipo, pac, doc, dmin, hhmm) VALUES
    (1, 'a', 'SAND', 'DOC-OFT-00026', 1, '08:00'),
    (2, 'a', 'BATH', 'DOC-NUT-00022', 1, '15:00'),
    (3, 'b', 'CARF', 'DOC-DER-00006', 2, '15:00'),
    (4, 'b', 'RIBC', 'DOC-ORT-00034', 2, '09:00');

CREATE TABLE #d_c
(
    k int NOT NULL PRIMARY KEY, tipo char(1) NOT NULL, id_paciente int NOT NULL, id_doctor int NOT NULL, id_especialidad smallint NOT NULL,
    id_consultorio smallint NOT NULL, id_turno tinyint NOT NULL, inicio datetime2(3) NOT NULL, creacion datetime2(3) NOT NULL,
    limite datetime2(3) NOT NULL, precio decimal(12,2) NOT NULL, id_cuenta_agenda int NOT NULL, es_recepcion bit NOT NULL, id_politica smallint NOT NULL,
    pago_en datetime2(3) NOT NULL, llegada_en datetime2(3) NOT NULL, folio varchar(20) NULL, codigo char(20) NULL, id_cita int NULL, id_linea int NULL
);
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
DECLARE @rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
DECLARE @pol smallint = (SELECT TOP (1) pc.id_politica_cancelacion FROM dbo.politica_cancelacion AS pc
                         WHERE pc.fecha_vigencia_inicio <= @hoy AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= @hoy)
                         ORDER BY pc.fecha_vigencia_inicio DESC);
INSERT INTO #d_c (k, tipo, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, inicio, creacion, limite, precio, id_cuenta_agenda, es_recepcion, id_politica, pago_en, llegada_en)
SELECT p.k, p.tipo, pa.id_paciente, d.id_doctor, d.id_especialidad, x.id_consultorio, x.id_turno, x.inicio,
       DATEADD(hour, -(120 + p.k * 6), x.inicio), DATEADD(hour, 8, DATEADD(hour, -(120 + p.k * 6), x.inicio)),
       s.precio_consulta, COALESCE(pa.id_cuenta_usuario, @rec1), CASE WHEN pa.id_cuenta_usuario IS NULL THEN 1 ELSE 0 END, @pol,
       DATEADD(minute, 25 + p.k * 3, DATEADD(hour, -(120 + p.k * 6), x.inicio)), DATEADD(minute, -(5 + p.k), x.inicio)
FROM #d_plan AS p
JOIN dbo.paciente AS pa ON pa.nombre NOT LIKE N'Prueba%' AND LEFT(pa.curp, 4) = p.pac
JOIN (SELECT d2.id_doctor, d2.id_especialidad, cu.identificador_institucional AS ident FROM dbo.doctor AS d2
      JOIN dbo.empleado AS e ON e.id_empleado = d2.id_doctor
      JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario) AS d ON d.ident = p.doc
JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad
CROSS APPLY (
    SELECT TOP (1) c.inicio, b.id_consultorio, b.id_turno
    FROM (SELECT v.n, dbo.fn_utc_desde_local(DATEADD(minute, DATEDIFF(minute, '00:00:00', CAST(p.hhmm AS time(0))), CAST(DATEADD(day, -v.n, @hoy) AS datetime2(3)))) AS inicio
          FROM (SELECT TOP (70) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n FROM sys.all_objects) AS v
          WHERE v.n >= p.dmin) AS c
    CROSS APPLY dbo.fn_bloque_para_inicio(d.id_doctor, c.inicio) AS b
    ORDER BY c.n
) AS x;
IF (SELECT COUNT(*) FROM #d_c) <> 4 RAISERROR(N'No se resolvieron las cuatro citas del fragmento D.', 16, 1);

CREATE TABLE #d_f (k int NOT NULL PRIMARY KEY, n int NOT NULL, nl bigint NOT NULL);
INSERT INTO #d_f (k, n, nl)
SELECT c.k, NEXT VALUE FOR dbo.seq_folio_cita OVER (ORDER BY c.creacion, c.k), NEXT VALUE FOR dbo.seq_linea_captura OVER (ORDER BY c.creacion, c.k) FROM #d_c AS c;
UPDATE c SET
    folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(c.creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(f.n AS varchar(6)), 6),
    codigo = '048261203301' + RIGHT('00000000' + CAST(f.nl AS varchar(20)), 8)
FROM #d_c AS c JOIN #d_f AS f ON f.k = c.k;
GO

-- Citas en estado 2 con su linea de captura pagada xd
INSERT INTO dbo.cita
    (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
     fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
SELECT c.folio, c.id_paciente, c.id_doctor, c.id_especialidad, c.id_consultorio, c.id_turno, c.id_politica, 2,
       c.inicio, DATEADD(minute, 120, c.inicio), c.precio, c.limite, c.id_cuenta_agenda, c.creacion
FROM #d_c AS c ORDER BY c.creacion, c.k;
UPDATE c SET id_cita = x.id_cita FROM #d_c AS c JOIN dbo.cita AS x ON x.folio = c.folio;
INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado, referencia_proveedor)
SELECT c.id_cita, c.codigo, c.precio, 'MXN', c.creacion, c.limite, 'paid', 'SIM-' + RIGHT(c.codigo, 8) FROM #d_c AS c ORDER BY c.creacion, c.k;
UPDATE c SET id_linea = l.id_linea_captura FROM #d_c AS c JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita;

-- Pago verificado antes del plazo xd
INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
SELECT c.id_linea, 'SIM-EVT-' + c.folio, 'SIMTXN-' + RIGHT(c.codigo, 12), c.codigo, c.precio, 'MXN', c.pago_en,
       DATEADD(second, 20, c.pago_en), DATEADD(second, 45, c.pago_en),
       N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(c.codigo) + N'","monto":' + CAST(c.precio AS nvarchar(20)) + N',"estatus":"aprobado"}',
       'matched', 'system', DATEADD(second, 45, c.pago_en), 'applied'
FROM #d_c AS c ORDER BY c.pago_en, c.k;
INSERT INTO dbo.pago_en_linea
    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
SELECT c.id_linea, e.id_evento_proveedor_pago, e.id_transaccion_proveedor, c.precio, 'MXN', c.pago_en, e.fecha_verificacion, e.fecha_verificacion
FROM #d_c AS c JOIN dbo.evento_proveedor_pago AS e ON e.clave_deduplicacion = 'SIM-EVT-' + c.folio ORDER BY c.pago_en, c.k;

-- Bitacora de estado: creacion (NULL a 1) y pago verificado (1 a 2) xd
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio, c.creacion, NULL, 1, c.inicio, c.id_especialidad, c.precio, c.id_politica, 0,
       CASE WHEN c.es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END, c.id_cuenta_agenda,
       CASE WHEN c.es_recepcion = 1 THEN N'Agendada por recepción; plazo de pago de 8 horas.' ELSE N'Agendada en línea; plazo de pago de 8 horas.' END
FROM #d_c AS c;
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio, DATEADD(second, 45, c.pago_en), 1, 2, c.inicio, c.id_especialidad, c.precio, c.id_politica, 0,
       'system', NULL, N'Verificación del pago en línea'
FROM #d_c AS c;

-- Llegada registrada por recepcion solo en las citas de tipo b (pacientes adultos con INE) xd
INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, id_tutor, notas)
SELECT c.id_cita, (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), c.llegada_en, 'ine', NULL, NULL
FROM #d_c AS c WHERE c.tipo = 'b' ORDER BY c.llegada_en, c.k;
GO

DROP TABLE #d_f, #d_c, #d_plan;
GO
