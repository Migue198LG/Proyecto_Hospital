/*
  019_servicios.sql xd
  Servicios, parte compartida y en linea (carril servicios-a, 2026-12-06): el esquema de D-94 (E1 a E8 de la nota de diseno de D-94, seccion 2.3; E9 no se agrega), las
  funciones compartidas, el paso de incidencias del sistema (P4, D-105), las guardas y la bandera del catalogo (011, D-94 punto 2, D-108), la compra en
  linea pagada en el mismo paso y las lecturas del paciente (M6; D-83, D-96), y la llegada con tecnico, el barrido de realizacion y el resultado simulado
  (D-84, D-110, D-48, D-100). La compra en el hospital, el cobro en caja, la reprogramacion y la revision de incidencias son de 021 (D-94, PR-C) xd
  Se puede volver a correr: los cambios de esquema son idempotentes y todo lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos: solo el bloque 51160 a 51179 (glosario.md, "Registro de errores"); internos 50020 (la migracion se detiene: hay datos que
  no cumplen E6) y 50022 (P4 llamado sin una transaccion con agenda_citas), con el significado de la nota de diseno de D-94 (seccion 3.6) xd
  Reglas: D-83, D-84, D-94, D-96, D-100, D-105 a D-111; RN-22, RN-33, RN-35, RN-36, RN-39, RN-48, RN-50, RN-51, RN-65, RN-68; SPEC-003 y SPEC-007 xd
  Lecturas PROVISIONALES (nunca decisiones; cada una lleva su id en el codigo):
    PROVISIONAL (RN-39): una compra que recepcion registra nace pending_collection con la bandera encendida y to_perform con la bandera apagada xd
    PROVISIONAL (D-109): una compra prepagada no cobrada pasado inicio + 15 no llega a No acudio; queda pending_collection con la etiqueta derivada
      "Cobro vencido" xd
    PROVISIONAL (P-07): una venta con la anulacion aprobada sigue contando como pagada (igual que D-118) xd
    PROVISIONAL (P-24): un servicio cabe en un solo turno; 13:30 y 20:30 no se ofrecen xd
    PROVISIONAL (A-1 de la nota de M6): el siguiente espacio es el estrictamente posterior a la referencia xd
    PROVISIONAL (RN-36): ni la compra ni la llegada verifican la receta de un servicio que la requiere; falta como registrar esa verificacion xd
    PROVISIONAL (PD-4 de SPEC-012, 51079): fuera de la cuenta propia solo el tutor de un menor compra en linea, igual que el pago de citas de 014 xd
    PROVISIONAL (P-30): el resultado simulado lleva un resumen, una referencia de PDF y una grafica de forma fija, iguales para todo servicio xd
    PROVISIONAL (sin ID 12 de la nota de D-94): cambiar la bandera de un servicio no cambia las compras ya registradas xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- 0. Comprobaciones previas (antes de cualquier cambio de esquema), patron de 012 xd
-- ============================================================ xd

-- E6: una reserva del hospital la hace una recepcionista o un cajero.
-- THROW termina solo este lote; el siguiente repite la comprobacion y apaga la ejecucion xd
IF EXISTS (SELECT 1 FROM dbo.reserva_servicio AS r
           JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = r.id_cuenta_reserva
           JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
           WHERE r.canal_reserva = 'cashier' AND ro.codigo NOT IN ('receptionist', 'cashier'))
    THROW 50020, N'Hay reservas del hospital hechas por una cuenta que no es de recepcion ni de caja; corrija los datos antes de migrar.', 1;
GO
DECLARE @detener bit = 0;
IF EXISTS (SELECT 1 FROM dbo.reserva_servicio AS r
           JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = r.id_cuenta_reserva
           JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
           WHERE r.canal_reserva = 'cashier' AND ro.codigo NOT IN ('receptionist', 'cashier'))
    SET @detener = 1;
IF @detener = 1
BEGIN
    -- Igual que 012: nunca SET NOEXEC OFF aqui, para no deshacer la guarda de 001 dentro de hospital_completo.sql xd
    PRINT N'019 se detiene antes de cualquier cambio de esquema: corrija los datos que reporto el lote anterior. xd';
    SET NOEXEC ON;
END;
GO

-- ============================================================ xd
-- 1. Esquema (E1 a E8 de la nota de diseno de D-94, mas el laboratorio de 100 caracteres y dos indices de M6) xd
-- ============================================================ xd

-- E1: servicio.se_paga_antes ("Se paga antes de realizarse", D-94 punto 2); las filas existentes toman 1, la semantica de D-83 xd
-- La sesion recuerda si la columna nace en esta corrida, para aplicar una sola vez los datos de prueba de D-111 (seccion 6) xd
IF COL_LENGTH(N'dbo.servicio', N'se_paga_antes') IS NULL
BEGIN
    ALTER TABLE dbo.servicio ADD se_paga_antes bit NOT NULL CONSTRAINT df_servicio_se_paga_antes DEFAULT 1;
    EXEC sys.sp_set_session_context @key = N'servicios_a_bandera_nueva', @value = 1;
END;
GO
-- D-108: el servicio personalizado siempre se paga en la venta que lo agrega, asi que su bandera queda fija en 1 xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_servicio_personalizado_paga_antes' AND parent_object_id = OBJECT_ID(N'dbo.servicio'))
    EXEC (N'ALTER TABLE dbo.servicio WITH CHECK ADD CONSTRAINT ck_servicio_personalizado_paga_antes CHECK (es_personalizado = 0 OR se_paga_antes = 1);');
GO

-- E2: turno.caja_vende_servicios (D-94 punto 1; D-106): la caja de noche vende solo medicamentos. Una sola marca rige los dos predicados de noche xd
IF COL_LENGTH(N'dbo.turno', N'caja_vende_servicios') IS NULL
    ALTER TABLE dbo.turno ADD caja_vende_servicios bit NOT NULL CONSTRAINT df_turno_caja_vende_servicios DEFAULT 1;
GO
EXEC (N'UPDATE dbo.turno SET caja_vende_servicios = 0 WHERE codigo = ''night'' AND caja_vende_servicios = 1;');
GO
-- El catalogo de turnos es fijo (IQ-06): la noche nunca vende servicios en caja xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_turno_caja_noche' AND parent_object_id = OBJECT_ID(N'dbo.turno'))
    EXEC (N'ALTER TABLE dbo.turno WITH CHECK ADD CONSTRAINT ck_turno_caja_noche CHECK (codigo <> ''night'' OR caja_vende_servicios = 0);');
GO

-- E4: el horario de una solicitud puede ser nulo (CAJ-05, D-110: el servicio que agrega la caja recibe su horario al llegar). Las CHECK y la FK
-- que nombran esas columnas se quitan, la columna se vuelve nula y se crean de nuevo con el mismo nombre y la misma regla xd
IF COLUMNPROPERTY(OBJECT_ID(N'dbo.solicitud_servicio'), N'fecha_inicio_programado', 'AllowsNull') = 0
BEGIN
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_inicio_rejilla;
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_fin_una_hora;
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_desenlace_realizado;
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_desenlace_no_acudio;
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS fk_solicitud_servicio_id_turno_programado;
    ALTER TABLE dbo.solicitud_servicio ALTER COLUMN fecha_inicio_programado datetime2(3) NULL;
    ALTER TABLE dbo.solicitud_servicio ALTER COLUMN fecha_fin_programado datetime2(3) NULL;
    ALTER TABLE dbo.solicitud_servicio ALTER COLUMN id_turno_programado tinyint NULL;
END;
GO
-- Laboratorio de hasta 100 caracteres: "Laboratorio de " mas un nombre de especialidad de 80 no cabia en 80 (S2 de la nota de M6) xd
IF COL_LENGTH(N'dbo.solicitud_servicio', N'nombre_laboratorio_congelado') = 160
    ALTER TABLE dbo.solicitud_servicio ALTER COLUMN nombre_laboratorio_congelado nvarchar(100) NOT NULL;
GO
IF OBJECT_ID(N'dbo.fk_solicitud_servicio_id_turno_programado', N'F') IS NULL
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT fk_solicitud_servicio_id_turno_programado FOREIGN KEY (id_turno_programado) REFERENCES dbo.turno (id_turno);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_inicio_rejilla' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_inicio_rejilla CHECK (DATEPART(minute, fecha_inicio_programado) IN (0, 30) AND DATEPART(second, fecha_inicio_programado) = 0 AND DATEPART(millisecond, fecha_inicio_programado) = 0);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_fin_una_hora' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_fin_una_hora CHECK (fecha_fin_programado = DATEADD(minute, 60, fecha_inicio_programado));
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_desenlace_realizado' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_desenlace_realizado CHECK (estado_cumplimiento <> 'performed' OR fecha_desenlace >= fecha_fin_programado);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_desenlace_no_acudio' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_desenlace_no_acudio CHECK (estado_cumplimiento <> 'no_show' OR fecha_desenlace > DATEADD(minute, 15, fecha_inicio_programado));
-- Las tres columnas del horario van juntas: las tres nulas o las tres presentes xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_horario_completo' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_horario_completo CHECK ((fecha_inicio_programado IS NULL AND fecha_fin_programado IS NULL AND id_turno_programado IS NULL) OR (fecha_inicio_programado IS NOT NULL AND fecha_fin_programado IS NOT NULL AND id_turno_programado IS NOT NULL));
GO

-- E3: estado nuevo pending_collection ("Pendiente de cobro", D-94 punto 3), antes de to_perform. Se recrea la CHECK si aun no lo admite xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_estado_valido' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio')
                 AND definition LIKE N'%pending_collection%')
BEGIN
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_estado_valido;
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_estado_valido CHECK (estado_cumplimiento IN ('pending_collection', 'to_perform', 'arrival_registered', 'performed', 'no_show'));
END;
GO
-- E4 (segunda parte): sin horario solo se esta por realizar; Realizado, No acudio, la llegada y el pendiente de cobro siempre tienen horario xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_sin_horario_por_realizar' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_sin_horario_por_realizar CHECK (fecha_inicio_programado IS NOT NULL OR estado_cumplimiento = 'to_perform');
GO
-- Indices: la lista de caja de lo pendiente de cobro (E3), el barrido por estado e inicio (S3 de M6) y las lecturas del paciente (S4 de M6) xd
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_solicitud_servicio_pendiente_cobro' AND object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    CREATE NONCLUSTERED INDEX ix_solicitud_servicio_pendiente_cobro ON dbo.solicitud_servicio (id_reserva_servicio) INCLUDE (fecha_inicio_programado, precio_unitario) WHERE estado_cumplimiento = 'pending_collection';
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_solicitud_servicio_estado_inicio' AND object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    CREATE NONCLUSTERED INDEX ix_solicitud_servicio_estado_inicio ON dbo.solicitud_servicio (estado_cumplimiento, fecha_inicio_programado) INCLUDE (fecha_fin_programado, id_reserva_servicio);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_reserva_servicio_id_paciente' AND object_id = OBJECT_ID(N'dbo.reserva_servicio'))
    CREATE NONCLUSTERED INDEX ix_reserva_servicio_id_paciente ON dbo.reserva_servicio (id_paciente) INCLUDE (folio, canal_reserva, fecha_creacion) WHERE id_paciente IS NOT NULL;
GO

-- E5: clave de registro de la compra que hace recepcion (idempotencia, SKILLS.md "Durable operation identifiers"); intercalacion binaria como venta.token_cobro xd
IF COL_LENGTH(N'dbo.reserva_servicio', N'clave_registro') IS NULL
    ALTER TABLE dbo.reserva_servicio ADD clave_registro varchar(40) COLLATE Latin1_General_BIN2 NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_reserva_servicio_clave_registro' AND object_id = OBJECT_ID(N'dbo.reserva_servicio'))
    EXEC (N'CREATE UNIQUE NONCLUSTERED INDEX uq_reserva_servicio_clave_registro ON dbo.reserva_servicio (clave_registro) WHERE clave_registro IS NOT NULL;');
GO
-- E6 no cambia el esquema: con canal cashier ("en el hospital"), id_cuenta_reserva es de una recepcionista o de un cajero (lo aplican los procedimientos;
-- la comprobacion previa de arriba detiene la migracion si los datos no lo cumplen) xd

-- E7: la bitacora de la solicitud registra tambien el pago (cobro, incidencia, pago posterior y revision) xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_bitacora_solicitud_servicio_aspecto_valido' AND parent_object_id = OBJECT_ID(N'dbo.bitacora_solicitud_servicio')
                 AND definition LIKE N'%payment%')
BEGIN
    ALTER TABLE dbo.bitacora_solicitud_servicio DROP CONSTRAINT IF EXISTS ck_bitacora_solicitud_servicio_aspecto_valido;
    ALTER TABLE dbo.bitacora_solicitud_servicio WITH CHECK ADD CONSTRAINT ck_bitacora_solicitud_servicio_aspecto_valido CHECK (aspecto IN ('request', 'fulfillment', 'correction', 'payment'));
END;
GO

-- E8: incidencia "Servicio realizado sin pagar" (D-94 punto 2; D-105 a D-107). Una por solicitud, para siempre; la registra solo el sistema (D-105);
-- la cierra el cobro (paid_later) o la revisa el administrador (reviewed), y la revision no perdona la deuda (D-107) xd
IF OBJECT_ID(N'dbo.incidencia_servicio_sin_pagar', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.incidencia_servicio_sin_pagar
    (
        id_incidencia_servicio_sin_pagar int IDENTITY(1,1) NOT NULL,
        id_solicitud_servicio int NOT NULL,
        monto_adeudado decimal(12,2) NOT NULL,
        tipo_registra varchar(10) NOT NULL CONSTRAINT df_incidencia_servicio_sin_pagar_tipo_registra DEFAULT 'system',
        id_cuenta_registra int NULL,
        fecha_registro datetime2(3) NOT NULL CONSTRAINT df_incidencia_servicio_sin_pagar_fecha_registro DEFAULT SYSUTCDATETIME(),
        motivo nvarchar(300) NOT NULL,
        estado varchar(12) NOT NULL CONSTRAINT df_incidencia_servicio_sin_pagar_estado DEFAULT 'pending',
        id_venta_pago int NULL,
        fecha_pago datetime2(3) NULL,
        id_cuenta_revisa int NULL,
        fecha_revision datetime2(3) NULL,
        motivo_revision nvarchar(500) NULL,
        CONSTRAINT pk_incidencia_servicio_sin_pagar PRIMARY KEY (id_incidencia_servicio_sin_pagar),
        CONSTRAINT fk_incidencia_servicio_sin_pagar_id_solicitud_servicio FOREIGN KEY (id_solicitud_servicio) REFERENCES dbo.solicitud_servicio (id_solicitud_servicio),
        CONSTRAINT fk_incidencia_servicio_sin_pagar_id_cuenta_registra FOREIGN KEY (id_cuenta_registra) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
        CONSTRAINT fk_incidencia_servicio_sin_pagar_id_venta_pago FOREIGN KEY (id_venta_pago) REFERENCES dbo.venta (id_venta),
        CONSTRAINT fk_incidencia_servicio_sin_pagar_id_cuenta_revisa FOREIGN KEY (id_cuenta_revisa) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
        CONSTRAINT uq_incidencia_servicio_sin_pagar_solicitud UNIQUE (id_solicitud_servicio),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_monto_positivo CHECK (monto_adeudado > 0),
        -- D-105: solo el sistema registra la incidencia; el cajero nunca la registra xd
        CONSTRAINT ck_incidencia_servicio_sin_pagar_tipo_registra_valido CHECK (tipo_registra IN ('system')),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_cuenta_registra CHECK ((tipo_registra = 'system' AND id_cuenta_registra IS NULL) OR (tipo_registra <> 'system' AND id_cuenta_registra IS NOT NULL)),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_motivo_no_vacio CHECK (LEN(LTRIM(RTRIM(motivo))) > 0),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_estado_valido CHECK (estado IN ('pending', 'paid_later', 'reviewed')),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_pago_segun_estado CHECK ((estado = 'paid_later' AND id_venta_pago IS NOT NULL AND fecha_pago IS NOT NULL) OR (estado <> 'paid_later' AND id_venta_pago IS NULL AND fecha_pago IS NULL)),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_fecha_pago CHECK (fecha_pago IS NULL OR fecha_pago >= fecha_registro),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_revision_completa CHECK ((id_cuenta_revisa IS NULL AND fecha_revision IS NULL AND motivo_revision IS NULL) OR (id_cuenta_revisa IS NOT NULL AND fecha_revision IS NOT NULL AND motivo_revision IS NOT NULL AND LEN(LTRIM(RTRIM(motivo_revision))) > 0)),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_revisada CHECK (estado <> 'reviewed' OR id_cuenta_revisa IS NOT NULL),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_fecha_revision CHECK (fecha_revision IS NULL OR fecha_revision >= fecha_registro)
    );
    CREATE NONCLUSTERED INDEX ix_incidencia_servicio_sin_pagar_pendiente ON dbo.incidencia_servicio_sin_pagar (fecha_registro) WHERE estado = 'pending';
END;
GO

-- Transiciones de la incidencia: nunca se borra; su solicitud, monto, quien la registra, fecha y motivo no cambian; solo pending -> paid_later,
-- pending -> reviewed y reviewed -> paid_later (D-107: la revision no perdona la deuda y una venta posterior la pasa a pagada despues). Una fila
-- paid_later ya no cambia, y una reviewed no se revisa otra vez xd
CREATE OR ALTER TRIGGER dbo.trg_incidencia_servicio_sin_pagar_transiciones ON dbo.incidencia_servicio_sin_pagar AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF NOT EXISTS (SELECT 1 FROM inserted)
        THROW 51039, N'Las incidencias de servicio sin pagar no se borran.', 1;
    IF EXISTS (SELECT 1 FROM deleted AS d LEFT JOIN inserted AS i ON i.id_incidencia_servicio_sin_pagar = d.id_incidencia_servicio_sin_pagar
               WHERE i.id_incidencia_servicio_sin_pagar IS NULL
                  OR EXISTS (SELECT d.id_solicitud_servicio, d.monto_adeudado, d.tipo_registra, d.id_cuenta_registra, d.fecha_registro, d.motivo
                             EXCEPT
                             SELECT i.id_solicitud_servicio, i.monto_adeudado, i.tipo_registra, i.id_cuenta_registra, i.fecha_registro, i.motivo))
        THROW 51039, N'La solicitud, el monto, el registro y el motivo de una incidencia no cambian.', 1;
    IF EXISTS (SELECT 1 FROM deleted AS d JOIN inserted AS i ON i.id_incidencia_servicio_sin_pagar = d.id_incidencia_servicio_sin_pagar
               WHERE NOT ((d.estado = 'pending' AND i.estado IN ('paid_later', 'reviewed'))
                          OR (d.estado = 'reviewed' AND i.estado = 'paid_later'))
                 AND EXISTS (SELECT d.estado, d.id_venta_pago, d.fecha_pago, d.id_cuenta_revisa, d.fecha_revision, d.motivo_revision
                             EXCEPT
                             SELECT i.estado, i.id_venta_pago, i.fecha_pago, i.id_cuenta_revisa, i.fecha_revision, i.motivo_revision))
        THROW 51039, N'La incidencia solo pasa de pendiente a pagada después o a revisada, y de revisada a pagada después.', 1;
    -- Al pasar de revisada a pagada despues, la revision se conserva tal cual xd
    IF EXISTS (SELECT 1 FROM deleted AS d JOIN inserted AS i ON i.id_incidencia_servicio_sin_pagar = d.id_incidencia_servicio_sin_pagar
               WHERE d.estado = 'reviewed'
                 AND EXISTS (SELECT d.id_cuenta_revisa, d.fecha_revision, d.motivo_revision EXCEPT SELECT i.id_cuenta_revisa, i.fecha_revision, i.motivo_revision))
        THROW 51039, N'La revisión de una incidencia no cambia.', 1;
END;
GO

-- E9 (lectura D-86 CAJ-23, ck_linea_venta_servicio_cantidad_uno) NO se agrega: la prueba existente prueba_ventas_caja.sql (CA-17) cuenta exactamente
-- cinco CHECK en linea_venta y una sexta la romperia. Los procedimientos que escriben lineas de servicio usan cantidad 1 (021) xd

-- ============================================================ xd
-- 2. Funciones compartidas (internas: no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Turno que contiene un instante (hora local): inicio inclusivo y fin exclusivo; el nocturno cruza la medianoche. Las 21:00:00.000 son de noche,
-- las 20:59:59.999 y las 07:00:00.000 no. Unico lugar de los predicados de noche (N1 y N2 de la nota de D-94) xd
CREATE OR ALTER FUNCTION dbo.fn_turno_de_instante (@utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT t.id_turno, t.codigo, t.caja_vende_servicios
FROM dbo.turno AS t
CROSS APPLY (SELECT CAST(dbo.fn_hora_local(@utc) AS time(3)) AS h) AS x
WHERE (t.cruza_medianoche = 0 AND x.h >= CAST(t.hora_inicio AS time(3)) AND x.h < CAST(t.hora_fin AS time(3)))
   OR (t.cruza_medianoche = 1 AND (x.h >= CAST(t.hora_inicio AS time(3)) OR x.h < CAST(t.hora_fin AS time(3))));
GO

-- Pago derivado de una solicitud (seccion 2.1 de la nota de D-94; unica fuente del dato): pagada si su reserva tiene un pago en linea o si una linea de
-- una venta finalizada la cobra. PROVISIONAL (P-07): una venta con la anulacion aprobada sigue contando como pagada (igual que D-118). Siempre devuelve
-- una fila; canal_pago es online, cashier o nulo xd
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

-- Primer inicio de la rejilla de 30 minutos estrictamente posterior a la referencia. PROVISIONAL (A-1 de la nota de M6): con la referencia justo en la
-- rejilla (10:00:00.000) el siguiente es 10:30. El desfase local es de horas enteras (fn_hora_local), asi que la rejilla UTC es la local xd
CREATE OR ALTER FUNCTION dbo.fn_primer_inicio_servicio (@referencia_utc datetime2(3))
RETURNS datetime2(3)
AS
BEGIN
    DECLARE @base datetime2(3) = CAST('20000101' AS datetime2(3));
    RETURN DATEADD(minute, (DATEDIFF(minute, @base, @referencia_utc) / 30 + 1) * 30, @base);
END;
GO

-- Turno de un servicio: el turno que admite servicios y cuyo intervalo local contiene [inicio, inicio + 60), el nocturno cruzando la medianoche; nulo si
-- el intervalo abarca dos turnos. PROVISIONAL (P-24): 13:30 y 20:30 dan nulo; 06:30 da nulo por RN-47 (decidido) xd
CREATE OR ALTER FUNCTION dbo.fn_turno_servicio (@inicio_utc datetime2(3))
RETURNS tinyint
AS
BEGIN
    DECLARE @id tinyint;
    DECLARE @m int = DATEDIFF(minute, CAST('00:00:00' AS time(0)), CAST(dbo.fn_hora_local(@inicio_utc) AS time(0)));
    SELECT TOP (1) @id = t.id_turno
    FROM dbo.turno AS t
    CROSS APPLY (SELECT DATEDIFF(minute, CAST('00:00:00' AS time(0)), t.hora_inicio) AS hi,
                        DATEDIFF(minute, CAST('00:00:00' AS time(0)), t.hora_fin) AS hf) AS b
    CROSS APPLY (SELECT CASE WHEN t.cruza_medianoche = 1 AND @m < b.hf THEN @m + 1440 ELSE @m END AS m2) AS c
    WHERE t.permite_servicios = 1
      AND ((t.cruza_medianoche = 0 AND @m >= b.hi AND @m + 60 <= b.hf)
           OR (t.cruza_medianoche = 1 AND c.m2 >= b.hi AND c.m2 + 60 <= 1440 + b.hf))
    ORDER BY t.id_turno;
    RETURN @id;
END;
GO

-- Horario que asigna la llegada a un servicio que la caja agrego sin horario (D-110): el primer inicio de la rejilla estrictamente posterior a la llegada,
-- del mismo dia local, cuya hora completa cabe en un turno de dia (uno cuya caja vende servicios: manana o tarde). Sin fila si ya no queda ninguno ese
-- dia (la llegada se rechaza y la persona vuelve otro dia). P-24 sigue abierta: un inicio que abarca dos turnos no cabe en ninguno xd
CREATE OR ALTER FUNCTION dbo.fn_horario_al_llegar (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT TOP (1) c.inicio, DATEADD(minute, 60, c.inicio) AS fin, t.id_turno
FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23),
             (24),(25),(26),(27),(28),(29),(30),(31),(32),(33),(34),(35),(36),(37),(38),(39),(40),(41),(42),(43),(44),(45),(46),(47)) AS n (k)
CROSS APPLY (SELECT dbo.fn_utc_desde_local(DATEADD(minute, n.k * 30, CAST(CAST(dbo.fn_hora_local(@ref) AS date) AS datetime2(3)))) AS inicio) AS c
CROSS APPLY (SELECT dbo.fn_turno_servicio(c.inicio) AS id_turno) AS ts
JOIN dbo.turno AS t ON t.id_turno = ts.id_turno
WHERE c.inicio > @ref AND t.caja_vende_servicios = 1 AND t.cruza_medianoche = 0
ORDER BY c.inicio;
GO

-- Laboratorio de un servicio (D-83, D-96): Laboratorio de Servicios generales para uno general (sin especialidad); para uno de especialidad, el de la
-- especialidad elegida, solo con su liga vigente y activa y la especialidad activa; nulo en cualquier otro caso. El nombre congelado identifica la
-- especialidad de la reserva (D-104) xd
CREATE OR ALTER FUNCTION dbo.fn_laboratorio_servicio (@id_servicio smallint, @id_especialidad smallint)
RETURNS nvarchar(100)
AS
BEGIN
    DECLARE @ambito varchar(10), @lab nvarchar(100);
    SELECT @ambito = s.ambito FROM dbo.servicio AS s WHERE s.id_servicio = @id_servicio;
    IF @ambito = 'general'
        RETURN CASE WHEN @id_especialidad IS NULL THEN N'Laboratorio de Servicios generales' END;
    IF @ambito = 'specialty' AND @id_especialidad IS NOT NULL
        SELECT @lab = N'Laboratorio de ' + e.nombre
        FROM dbo.especialidad_servicio AS es
        JOIN dbo.especialidad AS e ON e.id_especialidad = es.id_especialidad
        WHERE es.id_servicio = @id_servicio AND es.id_especialidad = @id_especialidad
          AND es.activo = 1 AND es.fecha_retiro IS NULL AND e.activo = 1;
    RETURN @lab;
END;
GO

-- Si una solicitud ocupa todavia su laboratorio (guardas del catalogo, H3 de la nota de D-94): por realizarse sin horario (la agrego la caja, D-110;
-- no vence); pendiente de cobro siempre, tambien con el cobro vencido (D-109: la compra nunca vence ni se cancela y recepcion la reprograma en
-- su laboratorio); por realizarse hasta inicio + 15 minutos inclusive; con la llegada registrada hasta el fin de su hora xd
CREATE OR ALTER FUNCTION dbo.fn_solicitud_ocupa_laboratorio (@estado varchar(18), @inicio datetime2(3), @fin datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CAST(CASE WHEN @estado = 'to_perform' AND @inicio IS NULL THEN 1
                     WHEN @estado = 'pending_collection' THEN 1
                     WHEN @estado = 'to_perform' AND DATEADD(minute, 15, @inicio) >= @ref THEN 1
                     WHEN @estado = 'arrival_registered' AND @fin > @ref THEN 1
                     ELSE 0 END AS bit);
END;
GO

-- Instante desde el que un servicio realizado y sin pagar se vuelve incidencia (D-105): el inicio del turno de noche (la caja deja de vender servicios)
-- del dia local en que quedo Realizado, o el propio instante de Realizado si ya era de noche. La hora se lee de turno, nunca se escribe 21:00 xd
CREATE OR ALTER FUNCTION dbo.fn_momento_incidencia_sin_pago (@fecha_desenlace datetime2(3))
RETURNS datetime2(3)
AS
BEGIN
    IF @fecha_desenlace IS NULL RETURN NULL;
    IF EXISTS (SELECT 1 FROM dbo.fn_turno_de_instante(@fecha_desenlace) AS t WHERE t.caja_vende_servicios = 0)
        RETURN @fecha_desenlace;
    DECLARE @hora time(0);
    SELECT TOP (1) @hora = t.hora_inicio FROM dbo.turno AS t WHERE t.caja_vende_servicios = 0 ORDER BY t.id_turno;
    RETURN dbo.fn_utc_desde_local(DATEADD(second, DATEDIFF(second, CAST('00:00:00' AS time(0)), @hora),
                                          CAST(CAST(dbo.fn_hora_local(@fecha_desenlace) AS date) AS datetime2(3))));
END;
GO

-- ============================================================ xd
-- 3. P4: registro de las incidencias "Servicio realizado sin pagar" por el sistema (D-105) xd
-- ============================================================ xd
-- Interno (no se concede). Debe llamarse dentro de una transaccion que ya tenga el candado agenda_citas (50022 si no). Registra una incidencia por cada
-- solicitud Realizada, de una compra del hospital, sin pagar (fn_pago_solicitud), sin incidencia, cuyo momento (fn_momento_incidencia_sin_pago) ya llego.
-- Idempotente: uq_incidencia_servicio_sin_pagar_solicitud y el NOT EXISTS. Antes de ese momento la caja lee "Realizado, por cobrar" (derivado, sin
-- incidencia). Un pago en linea o en una venta impide la incidencia; No acudio nunca la produce (no se realizo y no debe nada, D-105) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_incidencias_sin_pago_con_referencia
    @fecha_referencia datetime2(3),
    @id_solicitud_servicio int = NULL,
    @id_paciente int = NULL,
    @registradas int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT = 0 OR ISNULL(APPLOCK_MODE(N'public', N'agenda_citas', N'Transaction'), N'NoLock') <> N'Exclusive'
        THROW 50022, N'Las incidencias de servicio sin pagar se registran dentro de una transaccion que ya tenga el candado agenda_citas.', 1;
    IF @fecha_referencia IS NULL
        THROW 50022, N'Falta la referencia de tiempo de las incidencias de servicio sin pagar.', 1;
    DECLARE @nuevas TABLE (id_incidencia int NOT NULL, id_solicitud_servicio int NOT NULL, monto decimal(12,2) NOT NULL);
    INSERT INTO dbo.incidencia_servicio_sin_pagar (id_solicitud_servicio, monto_adeudado, tipo_registra, id_cuenta_registra, fecha_registro, motivo, estado)
    OUTPUT inserted.id_incidencia_servicio_sin_pagar, inserted.id_solicitud_servicio, inserted.monto_adeudado INTO @nuevas
    SELECT ss.id_solicitud_servicio, CAST(ss.precio_unitario * ss.cantidad AS decimal(12,2)), 'system', NULL, @fecha_referencia,
           N'Servicio realizado sin pagar al cerrar la caja de servicios del día', 'pending'
    FROM dbo.solicitud_servicio AS ss
    JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    -- D-105: solo una compra que registro recepcion; la que agrega la caja se paga en esa venta y la de linea se paga antes xd
    JOIN dbo.cuenta_usuario AS cr ON cr.id_cuenta_usuario = r.id_cuenta_reserva
    JOIN dbo.rol AS ro ON ro.id_rol = cr.id_rol AND ro.codigo = 'receptionist'
    CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pg
    WHERE ss.estado_cumplimiento = 'performed'
      AND r.canal_reserva = 'cashier'
      AND (@id_solicitud_servicio IS NULL OR ss.id_solicitud_servicio = @id_solicitud_servicio)
      AND (@id_paciente IS NULL OR r.id_paciente = @id_paciente)
      AND ss.precio_unitario * ss.cantidad > 0
      AND pg.pagada = 0
      AND @fecha_referencia >= dbo.fn_momento_incidencia_sin_pago(ss.fecha_desenlace)
      AND NOT EXISTS (SELECT 1 FROM dbo.incidencia_servicio_sin_pagar AS i WITH (UPDLOCK, HOLDLOCK) WHERE i.id_solicitud_servicio = ss.id_solicitud_servicio);
    SET @registradas = @@ROWCOUNT;
    INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
    SELECT n.id_solicitud_servicio, 'payment', NULL, 'pending',
           N'Incidencia «Servicio realizado sin pagar» registrada por el sistema por ' + CONVERT(nvarchar(20), n.monto) + N' MXN',
           'system', NULL, NULL, @fecha_referencia
    FROM @nuevas AS n;
END;
GO

-- ============================================================ xd
-- 4. Catalogo (011): la bandera "Se paga antes de realizarse" y las guardas con pending_collection y el horario nulo (H3 de la nota de D-94).
-- Se redefinen con CREATE OR ALTER conservando firma (los parametros nuevos van al final con valor por omision), conjuntos de resultados, permisos
-- y guardas; las demas reglas son las de 011 sin cambio xd
-- ============================================================ xd

-- Alta de una especialidad activa; el codigo institucional de tres letras no cambia despues xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_especialidad
    @identificador_administrador varchar(20),
    @nombre nvarchar(200),
    @codigo varchar(20),
    @precio decimal(12,2)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id smallint;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        IF @nombre IS NULL OR @nombre = N'' OR @codigo IS NULL OR @precio IS NULL
            THROW 51041, N'Faltan datos obligatorios de la especialidad.', 1;
        IF LEN(@nombre) > 80 THROW 51041, N'El nombre de la especialidad admite hasta 80 caracteres.', 1;
        IF @codigo COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z]'
            THROW 51041, N'El código institucional debe tener tres letras mayúsculas.', 1;
        IF @precio <= 0 THROW 51041, N'El precio de la consulta debe ser mayor que cero.', 1;
        -- 'Servicios generales' es el laboratorio de los servicios generales (D-83): una especialidad con ese nombre tendria el mismo laboratorio xd
        IF @nombre COLLATE Latin1_General_CI_AI = N'Servicios generales' THROW 51043, N'Ese nombre está reservado para el laboratorio de servicios generales.', 1;
        IF EXISTS (SELECT 1 FROM dbo.especialidad AS e WHERE e.nombre = @nombre OR e.codigo_institucional = @codigo)
            THROW 51043, N'Ya existe una especialidad con ese nombre o con ese código.', 1;
        -- D-104: una reserva por realizarse identifica su especialidad por el laboratorio congelado. Si una especialidad se renombro, ese nombre no
        -- se da a otra mientras la reserva siga por realizarse; si no, la otra se volveria duena de la reserva y la renombrada dejaria de estar
        -- protegida (CA-15) xd
        DECLARE @ref datetime2(3) = SYSUTCDATETIME();
        IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                   WHERE ss.nombre_laboratorio_congelado = N'Laboratorio de ' + @nombre
                     AND dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1)
            THROW 51043, N'Ese nombre es el de un laboratorio con servicios pagados por realizarse; no se usa hasta que se realicen.', 1;

        BEGIN TRANSACTION;
        INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta, activo) VALUES (@nombre, @codigo, @precio, 1);
        SET @id = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
        SELECT @id AS specialtyId, @nombre AS name, @codigo AS code, @precio AS price, CAST(1 AS bit) AS active;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera con otra alta xd
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51043, N'Ya existe una especialidad con ese nombre o con ese código.', 1;
        THROW;
    END CATCH;
END;
GO

-- Cambia el nombre y el precio; un valor nulo deja el campo como esta. El codigo no cambia: un codigo distinto se rechaza xd
-- El precio nuevo solo aplica a citas nuevas: cada cita conserva el precio con que se agendo (RN-19) xd
CREATE OR ALTER PROCEDURE dbo.usp_editar_especialidad
    @identificador_administrador varchar(20),
    @id_especialidad smallint,
    @nombre nvarchar(200) = NULL,
    @precio decimal(12,2) = NULL,
    @codigo varchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @nombre_ant nvarchar(80), @precio_ant decimal(12,2), @codigo_ant char(3), @cambia_nombre bit = 0;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @id_especialidad IS NULL THROW 51041, N'Falta la especialidad.', 1;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        IF @nombre = N'' THROW 51041, N'El nombre de la especialidad no puede quedar vacío.', 1;
        IF LEN(@nombre) > 80 THROW 51041, N'El nombre de la especialidad admite hasta 80 caracteres.', 1;
        IF @precio IS NOT NULL AND @precio <= 0 THROW 51041, N'El precio de la consulta debe ser mayor que cero.', 1;

        BEGIN TRANSACTION;
        SELECT @nombre_ant = e.nombre, @precio_ant = e.precio_consulta, @codigo_ant = e.codigo_institucional
        FROM dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_especialidad = @id_especialidad;
        IF @codigo_ant IS NULL THROW 51042, N'La especialidad no existe.', 1;
        IF @codigo IS NOT NULL AND @codigo COLLATE Latin1_General_BIN2 <> @codigo_ant COLLATE Latin1_General_BIN2
            THROW 51043, N'El código institucional no cambia después de crearse.', 1;
        -- Un cambio solo de mayusculas o acentos tambien es un cambio (comparacion binaria); la unicidad sigue siendo sin distinguir mayusculas xd
        IF @nombre IS NOT NULL AND @nombre COLLATE Latin1_General_BIN2 <> @nombre_ant COLLATE Latin1_General_BIN2 SET @cambia_nombre = 1;
        IF @cambia_nombre = 1 AND @nombre COLLATE Latin1_General_CI_AI = N'Servicios generales'
            THROW 51043, N'Ese nombre está reservado para el laboratorio de servicios generales.', 1;
        IF @cambia_nombre = 1
           AND EXISTS (SELECT 1 FROM dbo.especialidad AS e WHERE e.nombre = @nombre AND e.id_especialidad <> @id_especialidad)
            THROW 51043, N'Ya existe una especialidad con ese nombre o con ese código.', 1;
        -- D-104: el mismo resguardo que el alta. El laboratorio actual de esta especialidad queda fuera (un cambio solo de mayusculas o acentos
        -- conserva sus reservas); volver al nombre anterior tras renombrar se rechaza mientras haya reservas por realizarse con ese nombre xd
        IF @cambia_nombre = 1
        BEGIN
            DECLARE @ref datetime2(3) = SYSUTCDATETIME();
            IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                       WHERE ss.nombre_laboratorio_congelado = N'Laboratorio de ' + @nombre
                         AND ss.nombre_laboratorio_congelado <> N'Laboratorio de ' + @nombre_ant
                         AND dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1)
                THROW 51043, N'Ese nombre es el de un laboratorio con servicios pagados por realizarse; no se usa hasta que se realicen.', 1;
            -- Revision 2026-12-06: la llegada compara el laboratorio VIGENTE del tecnico con el CONGELADO de la solicitud; renombrar la especialidad
            -- con compras vivas en su laboratorio las dejaria sin llegada posible (51172) y el barrido las volveria No acudio. Se rechaza el
            -- renombre (51045, regla de servicios) mientras alguna solicitud viva tenga congelado el laboratorio con el nombre anterior; un cambio
            -- solo de mayusculas o acentos sigue permitido porque la comparacion de la llegada no los distingue xd
            IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                       WHERE ss.nombre_laboratorio_congelado = N'Laboratorio de ' + @nombre_ant
                         AND ss.nombre_laboratorio_congelado <> N'Laboratorio de ' + @nombre
                         AND dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1)
                THROW 51045, N'La especialidad tiene servicios por realizarse o pendientes de cobro en su laboratorio; no se renombra hasta que se realicen.', 1;
        END;

        IF @cambia_nombre = 1
        BEGIN
            UPDATE dbo.especialidad SET nombre = @nombre WHERE id_especialidad = @id_especialidad;
        END;
        IF @precio IS NOT NULL AND @precio <> @precio_ant
        BEGIN
            UPDATE dbo.especialidad SET precio_consulta = @precio WHERE id_especialidad = @id_especialidad;
        END;
        COMMIT TRANSACTION;
        SELECT e.id_especialidad AS specialtyId, e.nombre AS name, e.codigo_institucional AS code, e.precio_consulta AS price, e.activo AS active
        FROM dbo.especialidad AS e WHERE e.id_especialidad = @id_especialidad;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51043, N'Ya existe una especialidad con ese nombre o con ese código.', 1;
        THROW;
    END CATCH;
END;
GO

-- Desactiva o reactiva con referencia de tiempo explicita. Con el candado agenda_citas, igual que el agendado, para que una cita
-- nueva no entre mientras se cuentan las citas futuras. La desactivacion se rechaza con doctores activos, con citas futuras
-- pagadas o agendadas con el plazo de pago vigente (una retencion vencida que aun no barrio el proceso periodico no cuenta), si quedarian
-- menos de diez especialidades activas (RN-18), con servicios activos cuya unica liga vigente a una especialidad activa es la suya (D-104:
-- si tienen otra, solo se retira esta liga), tecnicos activos o servicios pagados por realizarse en su laboratorio (no se cancelan, D-78;
-- el tecnico pertenece a un laboratorio, D-84). Interno: no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_especialidad_con_referencia
    @identificador_administrador varchar(20),
    @id_especialidad smallint,
    @activo bit,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @rc int, @ref datetime2(3), @actual bit, @activas int, @nombre_esp nvarchar(80);
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @id_especialidad IS NULL OR @activo IS NULL THROW 51041, N'Faltan datos obligatorios del cambio de estado.', 1;

        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        SELECT @actual = e.activo, @nombre_esp = e.nombre FROM dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_especialidad = @id_especialidad;
        IF @actual IS NULL THROW 51042, N'La especialidad no existe.', 1;

        IF @actual <> @activo
        BEGIN
            IF @activo = 0
            BEGIN
                IF EXISTS (SELECT 1 FROM dbo.doctor AS d WHERE d.id_especialidad = @id_especialidad AND d.activo = 1)
                    THROW 51044, N'La especialidad tiene doctores activos y no se puede desactivar.', 1;
                IF EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_especialidad = @id_especialidad AND c.fecha_inicio > @ref
                             AND (c.id_estado_cita = 2 OR (c.id_estado_cita = 1 AND c.fecha_limite_pago >= @ref)))
                    THROW 51044, N'La especialidad tiene citas futuras agendadas o pagadas y no se puede desactivar.', 1;
                SELECT @activas = COUNT(*) FROM dbo.especialidad AS e WHERE e.activo = 1;
                IF @activas - 1 < 10 THROW 51044, N'Debe haber al menos diez especialidades activas.', 1;
                -- D-104: un servicio activo con otra liga vigente a una especialidad activa solo pierde esta liga (abajo); el que no tiene otra
                -- (o cuyas otras ligas apuntan a especialidades inactivas) bloquea la baja xd
                IF EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS es JOIN dbo.servicio AS s ON s.id_servicio = es.id_servicio
                           WHERE es.id_especialidad = @id_especialidad AND es.activo = 1 AND s.activo = 1
                             AND NOT EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS o JOIN dbo.especialidad AS eo ON eo.id_especialidad = o.id_especialidad
                                             WHERE o.id_servicio = es.id_servicio AND o.id_especialidad <> @id_especialidad
                                               AND o.activo = 1 AND o.fecha_retiro IS NULL AND eo.activo = 1))
                    THROW 51044, N'La especialidad tiene servicios activos y no se puede desactivar.', 1;
                IF EXISTS (SELECT 1 FROM dbo.tecnico AS tc JOIN dbo.empleado AS em ON em.id_empleado = tc.id_tecnico
                           WHERE tc.id_especialidad = @id_especialidad AND em.activo = 1)
                    THROW 51044, N'La especialidad tiene técnicos activos y no se puede desactivar.', 1;
                IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                           -- Ciclo del servicio (D-83; RN-39): por realizarse protege hasta inicio + 15 minutos inclusive (No acudio solo despues);
                           -- con la llegada registrada protege hasta el fin de su hora (Realizado al terminarla) xd
                           WHERE dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1
                             -- D-104: se mira el laboratorio congelado en la reserva. El de esta especialidad protege; una reserva en el laboratorio de
                             -- otra especialidad del servicio no. Un nombre congelado que ya no es el laboratorio de ninguna especialidad vigente (la
                             -- especialidad se renombro) sigue protegiendo a la especialidad con liga vigente al servicio, como antes xd
                             AND (ss.nombre_laboratorio_congelado = N'Laboratorio de ' + @nombre_esp
                                  OR (EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS es WHERE es.id_servicio = ss.id_servicio AND es.id_especialidad = @id_especialidad AND es.fecha_retiro IS NULL)
                                      AND ss.nombre_laboratorio_congelado <> N'Laboratorio de Servicios generales'
                                      AND NOT EXISTS (SELECT 1 FROM dbo.especialidad AS ev WHERE N'Laboratorio de ' + ev.nombre = ss.nombre_laboratorio_congelado))))
                    THROW 51044, N'La especialidad tiene servicios pagados por realizarse en su laboratorio y no se puede desactivar.', 1;
                -- D-104: con todas las guardias superadas, retira (nunca borra) la liga de esta especialidad en los servicios activos que
                -- siguen ligados a otra especialidad activa; en la misma transaccion xd
                UPDATE es SET activo = 0, fecha_retiro = @ref
                FROM dbo.especialidad_servicio AS es JOIN dbo.servicio AS s ON s.id_servicio = es.id_servicio
                WHERE es.id_especialidad = @id_especialidad AND es.activo = 1 AND es.fecha_retiro IS NULL AND s.activo = 1;
            END;
            UPDATE dbo.especialidad SET activo = @activo WHERE id_especialidad = @id_especialidad;
        END;
        COMMIT TRANSACTION;
        SELECT e.id_especialidad AS specialtyId, e.nombre AS name, e.activo AS active FROM dbo.especialidad AS e WHERE e.id_especialidad = @id_especialidad;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Alta de un servicio. Ambito general: ninguna liga; ambito especialidad: una o varias (@ids_especialidad, arreglo JSON de enteros, D-96), todas
-- existentes y activas. El laboratorio de un servicio de especialidad es el de la especialidad que se elige al reservarlo (D-96): esa reserva
-- es del modulo M6 y no esta construida. Todo se valida antes de escribir y se escribe en una transaccion, para no dejar ligas a medias.
-- El personalizado existe una sola vez, de modo que aqui no se crea otro. La marca requiere_receta (RN-36) se indica al crear.
-- Devuelve specialtyIds, la lista normalizada de las especialidades ligadas xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_servicio
    @identificador_administrador varchar(20),
    @nombre nvarchar(200),
    @descripcion nvarchar(4000) = NULL,
    @precio decimal(12,2),
    @ambito varchar(10),
    @ids_especialidad nvarchar(4000) = NULL,
    @reservable_en_linea bit = 0,
    @es_personalizado bit = 0,
    @requiere_receta bit = 0,
    @se_paga_antes bit = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id smallint, @lista nvarchar(4000), @n int, @existen int, @inactivas int;
    DECLARE @ids TABLE (id_especialidad smallint NOT NULL PRIMARY KEY);
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @descripcion = NULLIF(dbo.fn_texto_limpio(@descripcion), N'');
        SET @reservable_en_linea = ISNULL(@reservable_en_linea, 0);
        SET @requiere_receta = ISNULL(@requiere_receta, 0);
        -- D-94 punto 2: la bandera "Se paga antes de realizarse"; sin indicarla queda encendida (la semantica de D-83) xd
        SET @se_paga_antes = ISNULL(@se_paga_antes, 1);
        IF @nombre IS NULL OR @nombre = N'' OR @precio IS NULL OR @ambito IS NULL THROW 51041, N'Faltan datos obligatorios del servicio.', 1;
        IF @precio <= 0 THROW 51041, N'El precio del servicio debe ser mayor que cero.', 1;
        IF LEN(@nombre) > 80 OR LEN(@descripcion) > 300 THROW 51041, N'El nombre admite hasta 80 caracteres y la descripción hasta 300.', 1;
        IF ISNULL(@es_personalizado, 0) = 1 THROW 51045, N'El servicio personalizado existe una sola vez y no se crea otro.', 1;
        IF @ambito NOT IN ('general', 'specialty') THROW 51045, N'El ámbito del servicio no es válido.', 1;
        EXEC dbo.usp_leer_ids_especialidad @lista = @ids_especialidad, @normalizada = @lista OUTPUT, @cuantas = @n OUTPUT;
        IF @ambito = 'general' AND @n > 0 THROW 51045, N'Un servicio general no se liga a ninguna especialidad.', 1;
        IF @ambito = 'specialty' AND @n = 0 THROW 51045, N'Un servicio de especialidad se liga al menos a una especialidad.', 1;
        IF EXISTS (SELECT 1 FROM dbo.servicio AS s WHERE s.nombre = @nombre) THROW 51043, N'Ya existe un servicio con ese nombre.', 1;
        INSERT INTO @ids (id_especialidad) SELECT CAST(j.[value] AS smallint) FROM OPENJSON(@lista) AS j;

        BEGIN TRANSACTION;
        -- Las filas de las especialidades se bloquean para que una desactivacion simultanea vea el servicio nuevo o este alta vea la especialidad inactiva xd
        IF @ambito = 'specialty'
        BEGIN
            SELECT @existen = COUNT(*), @inactivas = ISNULL(SUM(CASE WHEN e.activo = 0 THEN 1 ELSE 0 END), 0)
            FROM dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_especialidad IN (SELECT i.id_especialidad FROM @ids AS i);
            IF @existen < @n THROW 51042, N'La especialidad no existe.', 1;
            IF @inactivas > 0 THROW 51045, N'La especialidad está inactiva y no admite servicios nuevos.', 1;
        END;
        INSERT INTO dbo.servicio (nombre, precio, ambito, descripcion, reservable_en_linea, requiere_receta, es_personalizado, activo, se_paga_antes)
        VALUES (@nombre, @precio, @ambito, @descripcion, @reservable_en_linea, @requiere_receta, 0, 1, @se_paga_antes);
        SET @id = SCOPE_IDENTITY();
        INSERT INTO dbo.especialidad_servicio (id_especialidad, id_servicio, activo)
        SELECT i.id_especialidad, @id, 1 FROM @ids AS i WHERE @ambito = 'specialty';
        COMMIT TRANSACTION;
        SELECT @id AS serviceId, @nombre AS name, @precio AS price, @ambito AS scope, ISNULL(@lista, N'[]') AS specialtyIds;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51043, N'Ya existe un servicio con ese nombre.', 1;
        THROW;
    END CATCH;
END;
GO

-- Edita un servicio; un valor nulo deja el campo como esta. @ids_especialidad (arreglo JSON de enteros, D-96) es la lista completa de las
-- especialidades del servicio: nula la deja como esta; una lista nueva retira las ligas que ya no estan y crea o reactiva las que se agregan.
-- Pasar a ambito general retira todas las ligas; pasar a ambito especialidad pide la lista (al menos una, todas activas). Las ligas no se
-- borran: la retirada queda con activo = 0 y fecha_retiro, y las vigentes siguen el estado del servicio (activo o inactivo), asi que un servicio
-- inactivo no se ofrece en el laboratorio de sus especialidades. Cambiar el ambito se rechaza con servicios pagados por realizarse (quedarian en
-- el laboratorio anterior); quitar una especialidad se rechaza con servicios por realizarse congelados en el laboratorio de ESA especialidad
-- (mismas ventanas que la desactivacion de la especialidad; agregar una es libre); y cambiar el ambito o la lista con el servicio inactivo se
-- rechaza (reactivalo en la misma llamada o antes). Una especialidad inactiva no recibe ligas al agregarla; al reactivar un servicio (D-104)
-- basta una liga a una especialidad activa y las ligas a especialidades inactivas quedan retiradas. Desactivar se rechaza si quedarian menos de tres servicios activos
-- distintos del personalizado (RN-18). El servicio personalizado solo admite cambiar la descripcion: su precio de 100.00, su nombre, su ambito,
-- su marca de receta, su bandera de reserva en linea y su estado quedan fijos. Los cambios aplican a ventas y reservas nuevas.
-- Devuelve specialtyIds, la lista vigente despues del cambio xd
CREATE OR ALTER PROCEDURE dbo.usp_editar_servicio
    @identificador_administrador varchar(20),
    @id_servicio smallint,
    @nombre nvarchar(200) = NULL,
    @descripcion nvarchar(4000) = NULL,
    @precio decimal(12,2) = NULL,
    @ambito varchar(10) = NULL,
    @ids_especialidad nvarchar(4000) = NULL,
    @reservable_en_linea bit = NULL,
    @activo bit = NULL,
    @requiere_receta bit = NULL,
    @se_paga_antes bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @n_ant nvarchar(80), @p_ant decimal(12,2), @a_ant varchar(10), @d_ant nvarchar(300), @r_ant bit, @act_ant bit, @pers bit, @rr_ant bit, @spa_ant bit;
    DECLARE @a_nuevo varchar(10), @act_nuevo bit, @id_encontrado smallint;
    DECLARE @rc int, @mueve bit, @cambia_lista bit, @activos int, @lista nvarchar(4000), @n int, @existen int, @inactivas int, @ref datetime2(3), @toca_ligas bit;
    DECLARE @ant TABLE (id_especialidad smallint NOT NULL PRIMARY KEY);
    DECLARE @nuevas TABLE (id_especialidad smallint NOT NULL PRIMARY KEY);
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @id_servicio IS NULL THROW 51041, N'Falta el servicio.', 1;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @descripcion = dbo.fn_texto_limpio(@descripcion);
        IF @nombre = N'' THROW 51041, N'El nombre del servicio no puede quedar vacío.', 1;
        IF LEN(@nombre) > 80 OR LEN(@descripcion) > 300 THROW 51041, N'El nombre admite hasta 80 caracteres y la descripción hasta 300.', 1;
        IF @precio IS NOT NULL AND @precio <= 0 THROW 51041, N'El precio del servicio debe ser mayor que cero.', 1;
        IF @ambito IS NOT NULL AND @ambito NOT IN ('general', 'specialty') THROW 51045, N'El ámbito del servicio no es válido.', 1;
        EXEC dbo.usp_leer_ids_especialidad @lista = @ids_especialidad, @normalizada = @lista OUTPUT, @cuantas = @n OUTPUT;

        BEGIN TRANSACTION;
        -- D-104, protocolo unico de candados: agenda_citas es siempre el primero (lo toman el agendado, las cancelaciones y la desactivacion de una
        -- especialidad), antes de cualquier fila o candado de catalogo. Un cambio que toca ligas, ambito o estado lo toma aqui, antes de leer las ligas
        -- y hasta confirmar, para que no corra a la vez que la desactivacion de una especialidad que decide con ese mismo conjunto de ligas xd
        -- Solo una llamada que toca ligas, ambito o estado escribe ligas (abajo): una edicion de nombre, precio u otro dato no las reescribe con
        -- una lectura que una desactivacion concurrente pudo dejar vieja xd
        SET @toca_ligas = CASE WHEN @ids_especialidad IS NOT NULL OR @ambito IS NOT NULL OR @activo IS NOT NULL THEN 1 ELSE 0 END;
        IF @toca_ligas = 1
        BEGIN
            EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        END;
        -- Quien desactiva servicios se serializa, para que dos desactivaciones simultaneas no dejen menos de tres activos xd
        IF @activo = 0
        BEGIN
            EXEC @rc = sys.sp_getapplock @Resource = 'catalogo_servicios', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        END;
        SELECT @id_encontrado = s.id_servicio, @n_ant = s.nombre, @p_ant = s.precio, @a_ant = s.ambito, @d_ant = s.descripcion,
               @r_ant = s.reservable_en_linea, @act_ant = s.activo, @pers = s.es_personalizado, @rr_ant = s.requiere_receta,
               @spa_ant = s.se_paga_antes
        FROM dbo.servicio AS s WITH (UPDLOCK, HOLDLOCK) WHERE s.id_servicio = @id_servicio;
        IF @id_encontrado IS NULL THROW 51042, N'El servicio no existe.', 1;

        -- Servicio personalizado: solo la descripcion cambia xd
        IF @pers = 1 AND (@nombre IS NOT NULL OR @precio IS NOT NULL OR @ambito IS NOT NULL OR @ids_especialidad IS NOT NULL
                          OR @reservable_en_linea IS NOT NULL OR @activo IS NOT NULL OR @requiere_receta IS NOT NULL
                          -- D-108: su bandera "Se paga antes de realizarse" queda fija en 1 xd
                          OR @se_paga_antes IS NOT NULL)
            THROW 51045, N'El servicio personalizado conserva su nombre, su precio de 100.00, su ámbito y su estado, y no se reserva en línea.', 1;

        -- Especialidades vigentes: sus ligas sin fecha_retiro, este el servicio activo o inactivo xd
        INSERT INTO @ant (id_especialidad) SELECT es.id_especialidad FROM dbo.especialidad_servicio AS es
        WHERE es.id_servicio = @id_servicio AND es.fecha_retiro IS NULL;
        SET @a_nuevo = ISNULL(@ambito, @a_ant);
        SET @act_nuevo = ISNULL(@activo, @act_ant);
        IF @a_nuevo = 'general' AND @n > 0 THROW 51045, N'Un servicio general no se liga a ninguna especialidad.', 1;
        -- Lista nueva: la indicada, o la vigente si no se indica (un servicio que sigue siendo de especialidad conserva sus ligas) xd
        IF @a_nuevo = 'specialty'
        BEGIN
            IF @lista IS NOT NULL
                INSERT INTO @nuevas (id_especialidad) SELECT CAST(j.[value] AS smallint) FROM OPENJSON(@lista) AS j;
            ELSE IF @a_ant = 'specialty'
                INSERT INTO @nuevas (id_especialidad) SELECT a.id_especialidad FROM @ant AS a;
            IF NOT EXISTS (SELECT 1 FROM @nuevas) THROW 51045, N'Un servicio de especialidad se liga al menos a una especialidad.', 1;
            SELECT @existen = COUNT(*) FROM dbo.especialidad AS e WHERE e.id_especialidad IN (SELECT x.id_especialidad FROM @nuevas AS x);
            IF @existen < (SELECT COUNT(*) FROM @nuevas) THROW 51042, N'La especialidad no existe.', 1;
        END;
        SET @mueve = CASE WHEN @a_nuevo <> @a_ant THEN 1 ELSE 0 END;
        SET @cambia_lista = CASE WHEN EXISTS (SELECT id_especialidad FROM @ant EXCEPT SELECT id_especialidad FROM @nuevas)
                                   OR EXISTS (SELECT id_especialidad FROM @nuevas EXCEPT SELECT id_especialidad FROM @ant) THEN 1 ELSE 0 END;
        IF (@mueve = 1 OR @cambia_lista = 1) AND @act_ant = 0 AND @act_nuevo = 0
            THROW 51045, N'Reactiva el servicio antes de cambiar su ámbito o sus especialidades.', 1;
        IF @mueve = 1 AND EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss WHERE ss.id_servicio = @id_servicio AND (ss.estado_cumplimiento IN ('to_perform', 'arrival_registered')
                                                                                                                OR dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, SYSUTCDATETIME()) = 1))
            THROW 51045, N'El servicio tiene reservas pagadas por realizarse; no se cambia su ámbito hasta que se realicen.', 1;
        -- Quitar una especialidad: ninguna reserva por realizarse congelada en su laboratorio (ciclo del servicio, D-83; RN-39: por realizarse protege
        -- hasta inicio + 15 minutos inclusive; con la llegada registrada, hasta el fin de su hora; las mismas ventanas que la desactivacion de la especialidad) xd
        IF @mueve = 0 AND @a_ant = 'specialty' AND @cambia_lista = 1
        BEGIN
            SET @ref = SYSUTCDATETIME();
            IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                       WHERE ss.id_servicio = @id_servicio
                         AND dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1
                         AND (ss.nombre_laboratorio_congelado IN (SELECT N'Laboratorio de ' + e.nombre FROM dbo.especialidad AS e
                                                                   WHERE e.id_especialidad IN (SELECT id_especialidad FROM @ant EXCEPT SELECT id_especialidad FROM @nuevas))
                              -- Igual que la desactivacion: un nombre congelado que ya no es el laboratorio de ninguna especialidad (se renombro) protege
                              -- a toda especialidad con liga vigente, asi que ninguna se quita xd
                              OR (EXISTS (SELECT id_especialidad FROM @ant EXCEPT SELECT id_especialidad FROM @nuevas)
                                  AND ss.nombre_laboratorio_congelado <> N'Laboratorio de Servicios generales'
                                  AND NOT EXISTS (SELECT 1 FROM dbo.especialidad AS ev WHERE N'Laboratorio de ' + ev.nombre = ss.nombre_laboratorio_congelado))))
                THROW 51045, N'El servicio tiene reservas pagadas por realizarse en el laboratorio de una especialidad que se quita; no se quita hasta que se realicen.', 1;
        END;
        -- D-104: reactivar un servicio de especialidad pide al menos una liga vigente a una especialidad activa, no todas, con la lista omitida
        -- o indicada igual; las ligas vigentes a especialidades inactivas quedan fuera de la lista y se retiran abajo. Solo una especialidad
        -- inactiva AGREGADA se rechaza (abajo) xd
        IF @a_nuevo = 'specialty' AND @mueve = 0 AND @act_ant = 0 AND @act_nuevo = 1
        BEGIN
            DELETE x FROM @nuevas AS x JOIN dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK) ON e.id_especialidad = x.id_especialidad
            WHERE e.activo = 0 AND x.id_especialidad IN (SELECT a.id_especialidad FROM @ant AS a);
            IF NOT EXISTS (SELECT 1 FROM @nuevas) THROW 51045, N'La especialidad está inactiva y no admite servicios.', 1;
        END;
        -- Una especialidad inactiva no recibe ligas: ni al agregarla ni al reactivar un servicio con una lista indicada xd
        IF @a_nuevo = 'specialty' AND (@mueve = 1 OR @cambia_lista = 1 OR (@act_ant = 0 AND @act_nuevo = 1))
        BEGIN
            SELECT @inactivas = COUNT(*) FROM dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK)
            WHERE e.activo = 0 AND e.id_especialidad IN (SELECT id_especialidad FROM @nuevas
                                                         WHERE @mueve = 1 OR (@act_ant = 0 AND @act_nuevo = 1)
                                                            OR id_especialidad NOT IN (SELECT id_especialidad FROM @ant));
            IF @inactivas > 0 THROW 51045, N'La especialidad está inactiva y no admite servicios.', 1;
        END;
        IF @nombre IS NOT NULL AND @nombre COLLATE Latin1_General_BIN2 <> @n_ant COLLATE Latin1_General_BIN2
           AND EXISTS (SELECT 1 FROM dbo.servicio AS s WHERE s.nombre = @nombre AND s.id_servicio <> @id_servicio)
            THROW 51043, N'Ya existe un servicio con ese nombre.', 1;
        -- RN-18: al menos tres servicios activos ademas de las consultas y los medicamentos (el personalizado no cuenta) xd
        IF @activo = 0 AND @act_ant = 1
        BEGIN
            SELECT @activos = COUNT(*) FROM dbo.servicio AS s WHERE s.activo = 1 AND s.es_personalizado = 0;
            IF @activos - 1 < 3 THROW 51045, N'Debe haber al menos tres servicios activos además de las consultas y los medicamentos.', 1;
        END;

        IF @nombre IS NOT NULL AND @nombre COLLATE Latin1_General_BIN2 <> @n_ant COLLATE Latin1_General_BIN2
        BEGIN
            UPDATE dbo.servicio SET nombre = @nombre WHERE id_servicio = @id_servicio;
        END;
        -- Comparacion binaria: un cambio solo de mayusculas o acentos tambien es un cambio xd
        IF @descripcion IS NOT NULL AND @descripcion COLLATE Latin1_General_BIN2 <> ISNULL(@d_ant, N'') COLLATE Latin1_General_BIN2
        BEGIN
            UPDATE dbo.servicio SET descripcion = NULLIF(@descripcion, N'') WHERE id_servicio = @id_servicio;
        END;
        IF @precio IS NOT NULL AND @precio <> @p_ant
        BEGIN
            UPDATE dbo.servicio SET precio = @precio WHERE id_servicio = @id_servicio;
        END;
        IF @reservable_en_linea IS NOT NULL AND @reservable_en_linea <> @r_ant
        BEGIN
            UPDATE dbo.servicio SET reservable_en_linea = @reservable_en_linea WHERE id_servicio = @id_servicio;
        END;
        IF @requiere_receta IS NOT NULL AND @requiere_receta <> @rr_ant
        BEGIN
            UPDATE dbo.servicio SET requiere_receta = @requiere_receta WHERE id_servicio = @id_servicio;
        END;
        -- D-94 punto 2: el cambio de la bandera aplica solo a compras nuevas; las vivas conservan el estado con que nacieron (sin ID 12 de la nota de D-94) xd
        IF @se_paga_antes IS NOT NULL AND @se_paga_antes <> @spa_ant
        BEGIN
            UPDATE dbo.servicio SET se_paga_antes = @se_paga_antes WHERE id_servicio = @id_servicio;
        END;
        IF @act_nuevo <> @act_ant
        BEGIN
            UPDATE dbo.servicio SET activo = @act_nuevo WHERE id_servicio = @id_servicio;
        END;
        IF @a_nuevo <> @a_ant
        BEGIN
            UPDATE dbo.servicio SET ambito = @a_nuevo WHERE id_servicio = @id_servicio;
        END;
        -- Ligas (nunca se borran): general ninguna vigente; especialidad, una vigente por cada especialidad de la lista, con el estado del servicio;
        -- las demas quedan retiradas (activo = 0 y fecha_retiro) y una liga retirada que vuelve a la lista recupera fecha_retiro nula xd
        IF @toca_ligas = 1
        BEGIN
            UPDATE dbo.especialidad_servicio SET activo = 0, fecha_retiro = SYSUTCDATETIME()
            WHERE id_servicio = @id_servicio AND fecha_retiro IS NULL AND id_especialidad NOT IN (SELECT id_especialidad FROM @nuevas);
            UPDATE es SET activo = @act_nuevo, fecha_retiro = NULL
            FROM dbo.especialidad_servicio AS es
            WHERE es.id_servicio = @id_servicio AND es.id_especialidad IN (SELECT id_especialidad FROM @nuevas) AND (es.activo <> @act_nuevo OR es.fecha_retiro IS NOT NULL);
            INSERT INTO dbo.especialidad_servicio (id_especialidad, id_servicio, activo)
            SELECT x.id_especialidad, @id_servicio, @act_nuevo FROM @nuevas AS x
            WHERE NOT EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS es WHERE es.id_servicio = @id_servicio AND es.id_especialidad = x.id_especialidad);
        END;
        COMMIT TRANSACTION;
        SELECT s.id_servicio AS serviceId, s.nombre AS name, s.precio AS price, s.ambito AS scope,
               N'[' + ISNULL((SELECT STRING_AGG(CAST(x.id_especialidad AS nvarchar(5)), N',') WITHIN GROUP (ORDER BY x.id_especialidad) FROM @nuevas AS x), N'') + N']' AS specialtyIds,
               s.reservable_en_linea AS onlineBookable, s.activo AS active
        FROM dbo.servicio AS s WHERE s.id_servicio = @id_servicio;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51043, N'Ya existe un servicio con ese nombre.', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER VIEW dbo.vw_admin_servicios
AS
SELECT s.id_servicio AS serviceId,
       s.nombre AS name,
       s.descripcion AS description,
       s.precio AS price,
       s.ambito AS scope,
       ISNULL(l.ids, N'[]') AS specialtyIds,
       l.nombres AS specialties,
       s.reservable_en_linea AS onlineBookable,
       s.requiere_receta AS prescriptionRequired,
       s.es_personalizado AS isCustom,
       s.activo AS active,
       l.activas AS linkActive,
       l.especialidades_activas AS specialtyActive,
       s.se_paga_antes AS payBeforeService
FROM dbo.servicio AS s
-- Una sola fila por servicio, con sus ligas vigentes (sin fecha_retiro; D-96): los identificadores como arreglo JSON, los nombres separados por
-- coma, si todas las ligas estan activas y si todas las especialidades ligadas lo estan; las ligas retiradas no se muestran. Un servicio general
-- no tiene ligas (arreglo vacio, nombres y banderas nulos) xd
OUTER APPLY (SELECT N'[' + STRING_AGG(CAST(es.id_especialidad AS nvarchar(5)), N',') WITHIN GROUP (ORDER BY es.id_especialidad) + N']' AS ids,
                    STRING_AGG(e.nombre, N', ') WITHIN GROUP (ORDER BY es.id_especialidad) AS nombres,
                    CAST(MIN(CAST(es.activo AS int)) AS bit) AS activas,
                    CAST(MIN(CAST(e.activo AS int)) AS bit) AS especialidades_activas
             FROM dbo.especialidad_servicio AS es
             JOIN dbo.especialidad AS e ON e.id_especialidad = es.id_especialidad
             WHERE es.id_servicio = s.id_servicio AND es.fecha_retiro IS NULL) AS l;
GO
-- ============================================================ xd
-- 5. Compra en linea pagada en el mismo paso y lecturas del paciente (M6; D-83, D-96, D-38, D-50, RN-33, RN-35, RN-39, RN-48) xd
-- ============================================================ xd

-- Catalogo en linea (concedido): una fila por servicio y laboratorio ofrecido. Un servicio general tiene una fila (Laboratorio de Servicios generales);
-- uno de especialidad, una por cada especialidad ligada y activa (D-96: el laboratorio es el de la especialidad elegida). No expone requiere_receta
-- (PAC-31) ni la bandera: en linea siempre se paga antes (D-94 punto 2) xd
CREATE OR ALTER VIEW dbo.vw_servicios_en_linea
AS
SELECT s.id_servicio AS serviceId,
       s.nombre AS name,
       s.descripcion AS description,
       s.precio AS price,
       s.ambito AS scope,
       CAST(NULL AS smallint) AS specialtyId,
       CAST(N'Servicios generales' AS nvarchar(80)) AS area,
       CAST(N'Laboratorio de Servicios generales' AS nvarchar(100)) AS laboratory
FROM dbo.servicio AS s
WHERE s.activo = 1 AND s.reservable_en_linea = 1 AND s.es_personalizado = 0 AND s.ambito = 'general'
UNION ALL
SELECT s.id_servicio, s.nombre, s.descripcion, s.precio, s.ambito, e.id_especialidad, e.nombre, CAST(N'Laboratorio de ' + e.nombre AS nvarchar(100))
FROM dbo.servicio AS s
JOIN dbo.especialidad_servicio AS es ON es.id_servicio = s.id_servicio AND es.activo = 1 AND es.fecha_retiro IS NULL
JOIN dbo.especialidad AS e ON e.id_especialidad = es.id_especialidad AND e.activo = 1
WHERE s.activo = 1 AND s.reservable_en_linea = 1 AND s.es_personalizado = 0 AND s.ambito = 'specialty';
GO

-- Horarios ofrecidos de un dia local (rejilla de 30 minutos, una hora): desde el siguiente espacio estrictamente posterior a la referencia (PROVISIONAL A-1)
-- hasta tres meses (D-74, RN-48), en cualquier turno que admita servicios y sin abarcar dos (PROVISIONAL P-24). Sin capacidad (D-83). Interna xd
CREATE OR ALTER FUNCTION dbo.fn_horarios_servicio (@fecha_local date, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.inicio AS startAt, DATEADD(minute, 60, c.inicio) AS endAt, t.id_turno AS shiftId, t.nombre AS shift
FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23),
             (24),(25),(26),(27),(28),(29),(30),(31),(32),(33),(34),(35),(36),(37),(38),(39),(40),(41),(42),(43),(44),(45),(46),(47)) AS n (k)
CROSS APPLY (SELECT dbo.fn_utc_desde_local(DATEADD(minute, n.k * 30, CAST(@fecha_local AS datetime2(3)))) AS inicio) AS c
CROSS APPLY (SELECT dbo.fn_turno_servicio(c.inicio) AS id_turno) AS ts
JOIN dbo.turno AS t ON t.id_turno = ts.id_turno
WHERE c.inicio >= dbo.fn_primer_inicio_servicio(@referencia_utc)
  AND c.inicio < dbo.fn_limite_tres_meses(@referencia_utc);
GO

-- Envoltura concedida con el reloj real; una fecha nula es dato faltante (51009) xd
CREATE OR ALTER PROCEDURE dbo.usp_horarios_servicio
    @fecha date
AS
BEGIN
    SET NOCOUNT ON;
    IF @fecha IS NULL THROW 51009, N'Falta la fecha de los horarios.', 1;
    SELECT h.startAt, h.endAt, h.shiftId, h.shift
    FROM dbo.fn_horarios_servicio(@fecha, CAST(SYSUTCDATETIME() AS datetime2(3))) AS h
    ORDER BY h.startAt;
END;
GO

-- Estado efectivo de una solicitud al leer (D-89), sin escribir: No acudio pasado inicio + 15 sin llegada y Realizado al terminar la hora con llegada (D-83).
-- pending_collection nunca llega a No acudio (PROVISIONAL (D-109)); un por realizar sin horario no cambia. collectionOverdue es la etiqueta derivada
-- "Cobro vencido" de una compra prepagada no cobrada pasado inicio + 15 (D-109). Interna xd
CREATE OR ALTER FUNCTION dbo.fn_estado_efectivo_solicitud (@estado varchar(18), @inicio datetime2(3), @fin datetime2(3), @hay_llegada bit, @ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT CAST(CASE WHEN @estado = 'to_perform' AND @inicio IS NOT NULL AND @ref > DATEADD(minute, 15, @inicio) AND @hay_llegada = 0 THEN 'no_show'
                 WHEN @estado = 'arrival_registered' AND @ref >= @fin THEN 'performed'
                 ELSE @estado END AS varchar(18)) AS estado,
       CAST(CASE WHEN @estado = 'pending_collection' AND @ref > DATEADD(minute, 15, @inicio) THEN 1 ELSE 0 END AS bit) AS cobro_vencido;
GO

-- Solicitudes con su compra, su pago derivado y su estado efectivo; base de las lecturas del paciente. No se concede: la leen los procedimientos que
-- revisan la cuenta (D-51). Sin resultado ni dato clinico: el resultado se lee aparte, solo para la persona de la reserva (RN-14, RN-53) xd
CREATE OR ALTER FUNCTION dbo.fn_servicios_paciente (@id_paciente int, @ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT ss.id_solicitud_servicio AS requestId,
       r.folio AS folio,
       ss.nombre_servicio_congelado AS [service],
       ss.nombre_laboratorio_congelado AS laboratory,
       ss.fecha_inicio_programado AS startAt,
       ss.fecha_fin_programado AS endAt,
       t.nombre AS shift,
       ef.estado AS [state],
       CAST(CASE ef.estado WHEN 'pending_collection' THEN CASE WHEN ef.cobro_vencido = 1 THEN N'Cobro vencido' ELSE N'Pendiente de cobro' END
                           WHEN 'to_perform' THEN N'Por realizar' WHEN 'arrival_registered' THEN N'Llegada registrada'
                           WHEN 'performed' THEN N'Realizado' WHEN 'no_show' THEN N'No acudió' END AS nvarchar(30)) AS stateLabel,
       ef.cobro_vencido AS collectionOverdue,
       em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician,
       l.fecha_llegada AS arrivedAt,
       ss.fecha_desenlace AS outcomeAt,
       pg.pagada AS paid,
       pg.canal_pago AS paymentChannel,
       pg.fecha_pago AS paidAt,
       ss.precio_unitario * ss.cantidad AS price,
       r.canal_reserva AS bookingChannel,
       r.fecha_creacion AS purchasedAt,
       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.resultado_servicio AS rs WHERE rs.id_solicitud_servicio = ss.id_solicitud_servicio) THEN 1 ELSE 0 END AS bit) AS resultAvailable
FROM dbo.reserva_servicio AS r
JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = r.id_reserva_servicio
LEFT JOIN dbo.turno AS t ON t.id_turno = ss.id_turno_programado
LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
LEFT JOIN dbo.empleado AS em ON em.id_empleado = ss.id_tecnico_realiza
CROSS APPLY dbo.fn_estado_efectivo_solicitud(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado,
                                             CAST(CASE WHEN l.id_llegada IS NULL THEN 0 ELSE 1 END AS bit), @ref) AS ef
CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pg
WHERE r.id_paciente = @id_paciente;
GO

-- ============================================================ xd
-- 5b. Barrido de realizacion y resultado simulado (D-83, D-48, D-89, D-100, D-105; RN-39, RN-53) xd
-- ============================================================ xd
-- Interno (no se concede). Toma agenda_citas (reentrante; respeta la transaccion de quien llama y solo deshace la suya) y lee el reloj despues del candado.
-- No acudio: por realizar CON horario, pasado inicio + 15 minutos (estricto) y sin llegada; nunca toca pending_collection (PROVISIONAL (D-109): no llega
-- a No acudio, queda con la etiqueta "Cobro vencido") ni un servicio sin horario (lo agrego la caja y no vence, D-110). Realizado: con la llegada
-- registrada, al terminar su hora. fecha_desenlace es el instante de la regla (el fin de la hora; el primer milisegundo despues de inicio + 15), como
-- dice el diccionario de outcome_at, para que un barrido tardio o una lectura (D-89) no muevan el dia del desenlace ni el momento de la incidencia
-- (D-105). Al quedar Realizado se genera el resultado simulado version 1 en la misma operacion (D-48): resumen, referencia del informe PDF simulado y
-- datos de una grafica simulada; su contenido por servicio sigue abierto (PROVISIONAL (P-30)). Un cliente sin cuenta lo recibe impreso en el
-- laboratorio y no tiene portal (D-100); recepcion y caja nunca lo leen (RN-14). Despues llama a P4 (D-105) en cada corrida xd
CREATE OR ALTER PROCEDURE dbo.usp_realizar_servicios_con_referencia
    @fecha_referencia datetime2(3) = NULL,
    @id_paciente int = NULL,
    @id_solicitud_servicio int = NULL,
    @realizados int = NULL OUTPUT,
    @no_acudio int = NULL OUTPUT,
    @incidencias int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @ref datetime2(3);
    DECLARE @na TABLE (id_solicitud_servicio int NOT NULL PRIMARY KEY);
    DECLARE @hechos TABLE (id_solicitud_servicio int NOT NULL PRIMARY KEY);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        UPDATE ss SET estado_cumplimiento = 'no_show', fecha_desenlace = DATEADD(millisecond, 1, DATEADD(minute, 15, ss.fecha_inicio_programado))
        OUTPUT inserted.id_solicitud_servicio INTO @na
        FROM dbo.solicitud_servicio AS ss
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE ss.estado_cumplimiento = 'to_perform' AND ss.fecha_inicio_programado IS NOT NULL
          AND @ref > DATEADD(minute, 15, ss.fecha_inicio_programado)
          AND NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_solicitud_servicio = ss.id_solicitud_servicio)
          AND (@id_paciente IS NULL OR r.id_paciente = @id_paciente)
          AND (@id_solicitud_servicio IS NULL OR ss.id_solicitud_servicio = @id_solicitud_servicio);
        SET @no_acudio = @@ROWCOUNT;

        UPDATE ss SET estado_cumplimiento = 'performed', fecha_desenlace = ss.fecha_fin_programado
        OUTPUT inserted.id_solicitud_servicio INTO @hechos
        FROM dbo.solicitud_servicio AS ss
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE ss.estado_cumplimiento = 'arrival_registered' AND @ref >= ss.fecha_fin_programado
          AND EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_solicitud_servicio = ss.id_solicitud_servicio)
          AND (@id_paciente IS NULL OR r.id_paciente = @id_paciente)
          AND (@id_solicitud_servicio IS NULL OR ss.id_solicitud_servicio = @id_solicitud_servicio);
        SET @realizados = @@ROWCOUNT;

        -- Resultado simulado version 1 (D-48); la grafica es una serie simulada fija, igual en forma para todos los servicios (PROVISIONAL (P-30)) xd
        INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, codigo_plantilla, resumen_resultado, referencia_documento_informe, datos_grafica,
                                            es_simulado, tipo_genera, id_cuenta_genera, fecha_generacion)
        SELECT h.id_solicitud_servicio, 1, 'SIMULADO-GENERAL',
               N'Resultado simulado de ' + ss.nombre_servicio_congelado + N': dentro de los valores de referencia.',
               N'informes/' + r.folio + N'-' + CAST(h.id_solicitud_servicio AS nvarchar(12)) + N'-v1.pdf',
               N'{"simulado":true,"tipo":"barras","etiquetas":["Medición 1","Medición 2","Medición 3"],"valores":['
                   + CAST(40 + h.id_solicitud_servicio % 20 AS nvarchar(5)) + N',' + CAST(55 + h.id_solicitud_servicio % 15 AS nvarchar(5)) + N','
                   + CAST(50 + h.id_solicitud_servicio % 10 AS nvarchar(5)) + N'],"referencia":[40,70]}',
               1, 'system', NULL, @ref
        FROM @hechos AS h
        JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = h.id_solicitud_servicio
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE NOT EXISTS (SELECT 1 FROM dbo.resultado_servicio AS rs WHERE rs.id_solicitud_servicio = h.id_solicitud_servicio);

        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
        SELECT n.id_solicitud_servicio, 'fulfillment', 'to_perform', 'no_show', N'No acudió dentro de los 15 minutos posteriores al inicio', 'system', NULL, NULL, @ref FROM @na AS n
        UNION ALL
        SELECT h.id_solicitud_servicio, 'fulfillment', 'arrival_registered', 'performed', N'Servicio realizado al terminar su hora; resultado simulado versión 1', 'system', NULL, NULL, @ref FROM @hechos AS h;

        -- P4 en cada corrida (D-105), con el mismo alcance xd
        EXEC dbo.usp_registrar_incidencias_sin_pago_con_referencia @fecha_referencia = @ref, @id_solicitud_servicio = @id_solicitud_servicio,
             @id_paciente = @id_paciente, @registradas = @incidencias OUTPUT;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ============================================================ xd
-- 5c. Llegada a un servicio con tecnico, registrada por recepcion (D-83, D-84, D-94, D-110; RN-51) xd
-- ============================================================ xd
-- Interno con referencia de tiempo (no se concede). Candados: agenda_citas (serializa con el barrido y con el cobro) y luego la solicitud; el reloj
-- despues. Reglas, gana la primera que falle: datos y documento (51009); solicitud y recepcionista (51009); pendiente de cobro (51167: primero se cobra en
-- caja, D-94 punto 3); llegada ya registrada (51168); No acudio, escrito o efectivo, responde como fuera de ventana (51170), igual que la consulta (008);
-- otro estado distinto de por realizar (51169); con horario, la ventana de 15 minutos antes a 15 despues del inicio (51170); sin horario (la caja lo
-- agrego, D-110), el primer inicio de la rejilla estrictamente posterior cuya hora cabe en un turno de dia (51171 si ya no queda ese dia; sin ventana);
-- el menor llega con su tutor (51015, D-70); el tecnico es activo, de ese laboratorio (D-84) y no atiende otro servicio que se traslape (51172).
-- Un servicio que se paga despues (bandera apagada) llega sin pagar: la llegada no mira el pago, solo el pendiente de cobro xd
-- PROVISIONAL (RN-36): la llegada no verifica la receta de un servicio con requiere_receta = 1 (por ejemplo Inyeccion); como se registra esa
-- verificacion antes de realizarlo no esta definido en el esquema ni en la nota de diseno; queda abierto y se reporta xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_llegada_servicio_con_referencia
    @id_solicitud_servicio int,
    @id_tecnico int,
    @tipo_documento varchar(10),
    @documento_otro nvarchar(60) = NULL,
    @id_tutor int = NULL,
    @notas nvarchar(300) = NULL,
    @id_cuenta_recepcion int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3), @recepcion int, @estado varchar(18), @inicio datetime2(3), @fin datetime2(3), @turno tinyint;
    DECLARE @lab nvarchar(100), @id_pac int, @id_cli int, @nacimiento date, @tutor_cli int, @es_menor bit, @asigna bit = 0, @folio varchar(20);
    DECLARE @tec_lab nvarchar(100), @tec_activo bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        IF @id_solicitud_servicio IS NULL OR @id_tecnico IS NULL OR @tipo_documento IS NULL OR @id_cuenta_recepcion IS NULL
            THROW 51009, N'Faltan datos obligatorios para registrar la llegada al servicio.', 1;
        SET @recurso = N'solicitud_servicio_' + CAST(@id_solicitud_servicio AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        IF @tipo_documento NOT IN ('ine', 'passport', 'other') THROW 51009, N'El tipo de documento de identidad no es válido.', 1;
        SET @documento_otro = NULLIF(LTRIM(RTRIM(@documento_otro)), N'');
        IF (@tipo_documento = 'other' AND @documento_otro IS NULL) OR (@tipo_documento <> 'other' AND @documento_otro IS NOT NULL)
            THROW 51009, N'El nombre de la identificación se exige solo cuando el tipo de documento es otro.', 1;

        SELECT @estado = ss.estado_cumplimiento, @inicio = ss.fecha_inicio_programado, @fin = ss.fecha_fin_programado, @lab = ss.nombre_laboratorio_congelado,
               @id_pac = r.id_paciente, @id_cli = r.id_cliente_sin_cuenta, @folio = r.folio
        FROM dbo.solicitud_servicio AS ss WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE ss.id_solicitud_servicio = @id_solicitud_servicio;
        IF @estado IS NULL THROW 51009, N'La solicitud de servicio no existe.', 1;
        SELECT @recepcion = cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_recepcion AND cu.activo = 1 AND ro.codigo = 'receptionist';
        IF @recepcion IS NULL THROW 51009, N'La cuenta no es de una recepcionista activa.', 1;

        IF @estado = 'pending_collection' THROW 51167, N'El servicio está pendiente de cobro: primero se cobra en caja.', 1;
        IF EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_solicitud_servicio = @id_solicitud_servicio)
            THROW 51168, N'La llegada de este servicio ya fue registrada.', 1;
        IF (@estado = 'no_show') OR (@estado = 'to_perform' AND @inicio IS NOT NULL AND @ref > DATEADD(minute, 15, @inicio))
            THROW 51170, N'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.', 1;
        IF @estado <> 'to_perform' THROW 51169, N'El servicio no está en estado para registrar la llegada.', 1;
        IF @inicio IS NOT NULL AND @ref < DATEADD(minute, -15, @inicio)
            THROW 51170, N'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.', 1;
        IF @inicio IS NULL
        BEGIN
            -- D-110: la llegada y la asignacion del horario son un solo paso xd
            SELECT @inicio = h.inicio, @fin = h.fin, @turno = h.id_turno FROM dbo.fn_horario_al_llegar(@ref) AS h;
            IF @inicio IS NULL THROW 51171, N'Ya no queda un horario de día para realizar el servicio hoy. Acuda otro día.', 1;
            SET @asigna = 1;
        END;

        -- Menor de edad en la fecha del servicio: llega con el tutor de su vinculo activo (paciente) o con el tutor del registro (cliente sin cuenta) xd
        IF @id_pac IS NOT NULL
            SELECT @nacimiento = p.fecha_nacimiento FROM dbo.paciente AS p WHERE p.id_paciente = @id_pac;
        ELSE
            SELECT @nacimiento = c.fecha_nacimiento, @tutor_cli = c.id_tutor FROM dbo.cliente_sin_cuenta AS c WHERE c.id_cliente_sin_cuenta = @id_cli;
        SET @es_menor = CASE WHEN dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@inicio) AS date)) < 18 THEN 1 ELSE 0 END;
        IF @es_menor = 0 AND @id_tutor IS NOT NULL THROW 51009, N'Una persona adulta no lleva tutor en la llegada.', 1;
        IF @es_menor = 1
           AND (@id_tutor IS NULL
                OR (@id_pac IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = @id_pac AND pt.id_tutor = @id_tutor AND pt.activo = 1))
                OR (@id_pac IS NULL AND ISNULL(@tutor_cli, -1) <> @id_tutor))
            THROW 51015, N'Un menor solo registra su llegada con su tutor presente.', 1;

        -- Tecnico del laboratorio del servicio (D-84): su especialidad, o ninguna para el Laboratorio de Servicios generales xd
        SELECT @tec_activo = em.activo,
               @tec_lab = CASE WHEN tc.id_especialidad IS NULL THEN N'Laboratorio de Servicios generales' ELSE N'Laboratorio de ' + e.nombre END
        FROM dbo.tecnico AS tc
        JOIN dbo.empleado AS em ON em.id_empleado = tc.id_tecnico
        LEFT JOIN dbo.especialidad AS e ON e.id_especialidad = tc.id_especialidad
        WHERE tc.id_tecnico = @id_tecnico;
        IF @tec_activo IS NULL OR @tec_activo = 0 OR @tec_lab <> @lab
            THROW 51172, N'El técnico no está activo, no es del laboratorio del servicio o ya atiende otro servicio a esa hora.', 1;
        IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS o
                   WHERE o.id_tecnico_realiza = @id_tecnico AND o.estado_cumplimiento = 'arrival_registered' AND o.id_solicitud_servicio <> @id_solicitud_servicio
                     AND o.fecha_inicio_programado < @fin AND o.fecha_fin_programado > @inicio)
            THROW 51172, N'El técnico no está activo, no es del laboratorio del servicio o ya atiende otro servicio a esa hora.', 1;

        INSERT INTO dbo.llegada (id_cita, id_solicitud_servicio, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, documento_identidad_otro, id_tutor, notas)
        VALUES (NULL, @id_solicitud_servicio, @recepcion, @ref, @tipo_documento, @documento_otro, @id_tutor, @notas);
        UPDATE dbo.solicitud_servicio
        SET estado_cumplimiento = 'arrival_registered', id_tecnico_realiza = @id_tecnico, fecha_asignacion_tecnico = @ref, id_cuenta_asigna_tecnico = @recepcion,
            fecha_inicio_programado = @inicio, fecha_fin_programado = @fin, id_turno_programado = ISNULL(@turno, id_turno_programado)
        WHERE id_solicitud_servicio = @id_solicitud_servicio;
        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
        VALUES (@id_solicitud_servicio, 'fulfillment', 'to_perform', 'arrival_registered',
                N'Llegada registrada con el técnico ' + CAST(@id_tecnico AS nvarchar(12))
                    + CASE WHEN @asigna = 1 THEN N'; horario asignado al llegar ' + CONVERT(nvarchar(30), dbo.fn_hora_local(@inicio), 120) ELSE N'' END,
                'receptionist', @recepcion, NULL, @ref);

        SELECT ss.id_solicitud_servicio AS requestId, @folio AS folio,
               COALESCE(p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''), c.nombre + N' ' + c.apellido_paterno + ISNULL(N' ' + c.apellido_materno, N'')) AS customer,
               ss.nombre_servicio_congelado AS [service], ss.nombre_laboratorio_congelado AS laboratory,
               em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician,
               ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt, @ref AS arrivedAt, @asigna AS slotAssigned
        FROM dbo.solicitud_servicio AS ss
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        LEFT JOIN dbo.paciente AS p ON p.id_paciente = r.id_paciente
        LEFT JOIN dbo.cliente_sin_cuenta AS c ON c.id_cliente_sin_cuenta = r.id_cliente_sin_cuenta
        JOIN dbo.empleado AS em ON em.id_empleado = ss.id_tecnico_realiza
        WHERE ss.id_solicitud_servicio = @id_solicitud_servicio;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @numero int = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera por la misma llegada xd
        IF @numero IN (2601, 2627) THROW 51168, N'La llegada de este servicio ya fue registrada.', 1;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada concedido: resuelve a la recepcionista activa por su identificador institucional, igual que usp_registrar_llegada (008; D-87) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_llegada_servicio
    @id_solicitud_servicio int,
    @id_tecnico int,
    @tipo_documento varchar(10),
    @documento_otro nvarchar(60) = NULL,
    @id_tutor int = NULL,
    @notas nvarchar(300) = NULL,
    @identificador_recepcion varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NULL THROW 51009, N'Falta el identificador de la recepcionista.', 1;
    SELECT @cuenta = cu.id_cuenta_usuario
    FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    EXEC dbo.usp_registrar_llegada_servicio_con_referencia
        @id_solicitud_servicio = @id_solicitud_servicio, @id_tecnico = @id_tecnico, @tipo_documento = @tipo_documento, @documento_otro = @documento_otro,
        @id_tutor = @id_tutor, @notas = @notas, @id_cuenta_recepcion = @cuenta, @fecha_referencia = NULL;
END;
GO

-- Servicios para recepcion con el estado efectivo (D-89) y el pago derivado; sin resultado ni dato clinico (RN-14). "Realizado, por cobrar" es la etiqueta
-- derivada de un servicio que se paga despues, realizado y sin pagar (D-105). localDate es el dia local del inicio; un servicio sin horario (lo agrego la
-- caja, D-110) tiene localDate nula y se lista mientras espera. Interna xd
CREATE OR ALTER FUNCTION dbo.fn_servicios_recepcion (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT ss.id_solicitud_servicio AS requestId,
       r.folio AS folio,
       COALESCE(p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''), c.nombre + N' ' + c.apellido_paterno + ISNULL(N' ' + c.apellido_materno, N'')) AS customer,
       CAST(CASE WHEN r.id_paciente IS NULL THEN 'walk_in' ELSE 'patient' END AS varchar(10)) AS customerKind,
       ss.nombre_servicio_congelado AS [service],
       ss.nombre_laboratorio_congelado AS laboratory,
       ss.fecha_inicio_programado AS startAt,
       ss.fecha_fin_programado AS endAt,
       CAST(dbo.fn_hora_local(ss.fecha_inicio_programado) AS date) AS localDate,
       ef.estado AS [state],
       CAST(CASE ef.estado WHEN 'pending_collection' THEN CASE WHEN ef.cobro_vencido = 1 THEN N'Cobro vencido' ELSE N'Pendiente de cobro' END
                           WHEN 'to_perform' THEN N'Por realizar' WHEN 'arrival_registered' THEN N'Llegada registrada'
                           WHEN 'performed' THEN CASE WHEN pg.pagada = 0 THEN N'Realizado, por cobrar' ELSE N'Realizado' END
                           WHEN 'no_show' THEN N'No acudió' END AS nvarchar(30)) AS stateLabel,
       pg.pagada AS paid,
       l.fecha_llegada AS arrivedAt,
       em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician
FROM dbo.solicitud_servicio AS ss
JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
LEFT JOIN dbo.paciente AS p ON p.id_paciente = r.id_paciente
LEFT JOIN dbo.cliente_sin_cuenta AS c ON c.id_cliente_sin_cuenta = r.id_cliente_sin_cuenta
LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
LEFT JOIN dbo.empleado AS em ON em.id_empleado = ss.id_tecnico_realiza
CROSS APPLY dbo.fn_estado_efectivo_solicitud(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado,
                                             CAST(CASE WHEN l.id_llegada IS NULL THEN 0 ELSE 1 END AS bit), @ref) AS ef
CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pg;
GO
CREATE OR ALTER VIEW dbo.vw_servicios_recepcion
AS
SELECT requestId, folio, customer, customerKind, [service], laboratory, startAt, endAt, localDate, [state], stateLabel, paid, arrivedAt, technician
FROM dbo.fn_servicios_recepcion(CAST(SYSUTCDATETIME() AS datetime2(3)));
GO

-- Tecnicos activos con su laboratorio (D-84), para elegir al registrar la llegada; sin datos de contacto xd
CREATE OR ALTER VIEW dbo.vw_tecnicos_laboratorio
AS
SELECT tc.id_tecnico AS technicianId,
       em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS name,
       CAST(CASE WHEN tc.id_especialidad IS NULL THEN N'Laboratorio de Servicios generales' ELSE N'Laboratorio de ' + e.nombre END AS nvarchar(100)) AS laboratory
FROM dbo.tecnico AS tc
JOIN dbo.empleado AS em ON em.id_empleado = tc.id_tecnico
LEFT JOIN dbo.especialidad AS e ON e.id_especialidad = tc.id_especialidad
WHERE em.activo = 1;
GO

-- Compra en linea interna, con referencia de tiempo y resultado forzable para las pruebas (no se concede). La paga el paciente o el tutor de un menor en el
-- mismo paso (D-83, D-38): si el pago se rechaza no se crea nada salvo el evento (D-50) y no se usa THROW para no deshacerlo. Una misma clave devuelve el
-- resultado guardado; con otro contenido es 51162 (SKILLS.md "Durable operation identifiers"). @lineas es un arreglo JSON de 1 a 10 objetos
-- {"idServicio":5,"idEspecialidad":3,"inicio":"2027-03-10T16:30:00Z"} (idEspecialidad nulo u omitido para un servicio general). La compra no lee requiere_receta
-- (lectura del lienzo PAC-31: sin aviso de receta en linea; RN-36 se verifica antes de realizar el servicio, PROVISIONAL (RN-36) en la llegada). Candados: la clave
-- (servicio_pago_<clave>), luego agenda_citas (revision 2026-12-06: el mismo protocolo que las guardas del catalogo de 011/019 y que 021, D-104,
-- para que una desactivacion de especialidad o de liga no se cruce con la lectura del catalogo) y luego el paciente (servicio_paciente_<id>).
-- @total_esperado es el total que vio la pantalla: tras congelar los precios, si difiere es 51028 y no se escribe nada; entra en la huella de la clave.
-- Un solo conjunto de resultados, una fila por solicitud con los datos de la compra repetidos (con declined, una fila sin solicitud) xd
CREATE OR ALTER PROCEDURE dbo.usp_comprar_servicios_en_linea_con_referencia
    @id_paciente int,
    @id_cuenta_actor int,
    @lineas nvarchar(max),
    @clave_idempotencia uniqueidentifier,
    @resultado_simulado varchar(10) = 'approved',
    @fecha_referencia datetime2(3) = NULL,
    @total_esperado decimal(12,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3), @guid varchar(36), @clave varchar(100), @hash varchar(64), @n int;
    DECLARE @id_evento bigint, @ev_resultado varchar(12), @carga_ev nvarchar(max), @ya bit = 0, @id_reserva int, @folio varchar(20);
    DECLARE @nacimiento date, @cta_paciente int, @activo bit, @total decimal(12,2), @txn varchar(60), @num int;
    DECLARE @l TABLE (k int NOT NULL PRIMARY KEY, id_servicio int NULL, id_especialidad int NULL, inicio_texto nvarchar(100) NULL, inicio datetime2(3) NULL,
                      nombre nvarchar(80) NULL, precio decimal(12,2) NULL, laboratorio nvarchar(100) NULL, id_turno tinyint NULL, id_solicitud int NULL);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        -- 1. Forma (51009), antes de cualquier escritura y de los candados xd
        IF @id_paciente IS NULL OR @id_cuenta_actor IS NULL OR @clave_idempotencia IS NULL OR @lineas IS NULL
           OR @resultado_simulado IS NULL OR @resultado_simulado NOT IN ('approved', 'declined')
            THROW 51009, N'Faltan datos obligatorios o no son válidos para comprar servicios.', 1;
        IF ISJSON(@lineas) <> 1 OR LEFT(LTRIM(@lineas), 1) <> N'['
            THROW 51009, N'Las líneas de la compra deben ser un arreglo JSON.', 1;
        INSERT INTO @l (k, id_servicio, id_especialidad, inicio_texto)
        SELECT CAST(j.[key] AS int),
               CASE WHEN JSON_VALUE(j.[value], '$.idServicio') NOT LIKE N'%[^0-9]%' AND LEN(JSON_VALUE(j.[value], '$.idServicio')) BETWEEN 1 AND 5
                    THEN CAST(JSON_VALUE(j.[value], '$.idServicio') AS int) END,
               CASE WHEN JSON_VALUE(j.[value], '$.idEspecialidad') NOT LIKE N'%[^0-9]%' AND LEN(JSON_VALUE(j.[value], '$.idEspecialidad')) BETWEEN 1 AND 5
                    THEN CAST(JSON_VALUE(j.[value], '$.idEspecialidad') AS int) END,
               JSON_VALUE(j.[value], '$.inicio')
        FROM OPENJSON(@lineas) AS j
        WHERE j.[type] = 5;
        SET @n = (SELECT COUNT(*) FROM OPENJSON(@lineas));
        IF @n < 1 OR @n > 10 OR @n <> (SELECT COUNT(*) FROM @l)
            THROW 51009, N'La compra lleva de 1 a 10 líneas, cada una un objeto.', 1;
        -- Una especialidad indicada que no es un entero, o un idServicio ausente, es dato no valido xd
        IF EXISTS (SELECT 1 FROM @l AS x CROSS APPLY OPENJSON(@lineas) AS j
                   WHERE CAST(j.[key] AS int) = x.k
                     AND (x.id_servicio IS NULL OR x.id_servicio < 1 OR x.id_servicio > 32767
                          OR (JSON_VALUE(j.[value], '$.idEspecialidad') IS NOT NULL AND (x.id_especialidad IS NULL OR x.id_especialidad < 1 OR x.id_especialidad > 32767))
                          OR (JSON_QUERY(j.[value], '$.idEspecialidad') IS NOT NULL)))
            THROW 51009, N'Cada línea lleva un idServicio entero y, si aplica, un idEspecialidad entero.', 1;
        UPDATE @l SET inicio = CAST(SWITCHOFFSET(TRY_CAST(inicio_texto AS datetimeoffset(3)), '+00:00') AS datetime2(3));
        IF EXISTS (SELECT 1 FROM @l WHERE inicio IS NULL OR inicio_texto NOT LIKE N'%[Zz+-]__:__' AND inicio_texto NOT LIKE N'%[Zz]')
            THROW 51009, N'Cada línea lleva un inicio con fecha, hora y zona horaria.', 1;
        IF EXISTS (SELECT 1 FROM @l WHERE DATEPART(minute, inicio) NOT IN (0, 30) OR DATEPART(second, inicio) <> 0 OR DATEPART(millisecond, inicio) <> 0)
            THROW 51009, N'El inicio de cada servicio va en la rejilla de 30 minutos.', 1;
        IF EXISTS (SELECT 1 FROM @l GROUP BY id_servicio, inicio HAVING COUNT(*) > 1)
            THROW 51009, N'La compra repite el mismo servicio en el mismo inicio.', 1;
        -- Huella del contenido normalizado (paciente y lineas en orden), para reconocer la repeticion de una misma compra xd
        IF @total_esperado IS NOT NULL AND @total_esperado <= 0 THROW 51009, N'El total que mostró la pantalla no es válido.', 1;
        SET @hash = CONVERT(varchar(64), HASHBYTES('SHA2_256', CONCAT(@id_paciente, N'|', ISNULL(CAST(@total_esperado AS nvarchar(20)), N'-'), N'|',
                        (SELECT STRING_AGG(CONCAT(id_servicio, N':', ISNULL(CAST(id_especialidad AS nvarchar(6)), N'-'), N':', CONVERT(nvarchar(30), inicio, 126)), N';')
                                WITHIN GROUP (ORDER BY id_servicio, inicio, id_especialidad) FROM @l))), 2);
        SET @guid = LOWER(CONVERT(char(36), @clave_idempotencia));
        SET @clave = 'SRV:' + @guid;

        BEGIN TRANSACTION;
        -- 2. Candado de la clave xd
        SET @recurso = N'servicio_pago_' + @guid;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        -- 3. La cuenta debe poder ver al paciente (la propia o la del tutor de su vinculo activo), antes de revelar nada xd
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
            THROW 51082, N'No tiene acceso a este paciente.', 1;
        -- 4. Repeticion de la misma clave xd
        SELECT @id_evento = e.id_evento_proveedor_pago, @ev_resultado = e.resultado_coincidencia, @carga_ev = e.carga_cruda
        FROM dbo.evento_proveedor_pago AS e WHERE e.clave_deduplicacion = @clave;
        IF @id_evento IS NOT NULL
        BEGIN
            IF ISNULL(JSON_VALUE(@carga_ev, '$.hash'), '') <> @hash OR ISNULL(JSON_VALUE(@carga_ev, '$.idPaciente'), '') <> CAST(@id_paciente AS varchar(12))
               OR (CASE WHEN @resultado_simulado = 'declined' THEN 'declined' ELSE 'matched' END) <> @ev_resultado
                THROW 51162, N'Esta compra ya se envió con otros datos.', 1;
            SET @ya = 1;
            SELECT @id_reserva = p.id_reserva_servicio FROM dbo.pago_en_linea AS p WHERE p.id_evento_proveedor_pago = @id_evento;
        END
        ELSE
        BEGIN
            -- 5. Candado de la agenda (antes de leer el catalogo), del paciente y reloj, despues de los candados xd
            EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
            SET @recurso = N'servicio_paciente_' + CAST(@id_paciente AS nvarchar(12));
            EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
            SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
            -- 6. Persona: activa; fuera de la cuenta propia solo el tutor de un menor compra (PROVISIONAL PD-4, igual que el pago de citas de 014) xd
            SELECT @nacimiento = p.fecha_nacimiento, @cta_paciente = p.id_cuenta_usuario, @activo = p.activo FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
            IF @activo = 0 THROW 51007, N'El paciente no está activo.', 1;
            IF dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) >= 18 AND @id_cuenta_actor <> ISNULL(@cta_paciente, 0)
                THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
            -- 7. Lineas: servicio en linea con su laboratorio (D-96) y el inicio dentro de la regla (D-74, RN-48; PROVISIONAL A-1 y P-24) xd
            UPDATE x SET nombre = s.nombre, precio = s.precio,
                         laboratorio = CASE WHEN s.activo = 1 AND s.reservable_en_linea = 1 AND s.es_personalizado = 0
                                            THEN dbo.fn_laboratorio_servicio(s.id_servicio, x.id_especialidad) END,
                         id_turno = dbo.fn_turno_servicio(x.inicio)
            FROM @l AS x JOIN dbo.servicio AS s ON s.id_servicio = x.id_servicio;
            IF EXISTS (SELECT 1 FROM @l WHERE laboratorio IS NULL)
                THROW 51160, N'Un servicio de la compra no se reserva en línea o su especialidad no lo ofrece.', 1;
            IF EXISTS (SELECT 1 FROM @l WHERE inicio < dbo.fn_primer_inicio_servicio(@ref) OR inicio >= dbo.fn_limite_tres_meses(@ref) OR id_turno IS NULL)
                THROW 51161, N'El horario elegido ya no está disponible: va desde el siguiente espacio hasta tres meses, en un solo turno.', 1;
            SET @total = (SELECT SUM(precio) FROM @l);
            -- Revision 2026-12-06: el precio vivo se compara con el total que vio la pantalla, como la venta de caja (51028); nada se escribe xd
            IF @total_esperado IS NOT NULL AND @total <> @total_esperado
                THROW 51028, N'El total cambió respecto del que mostró la pantalla; no se cobró nada.', 1;

            -- 8. Pago simulado: un evento por intento (D-50); un rechazo no se verifica xd
            SET @ev_resultado = CASE WHEN @resultado_simulado = 'declined' THEN 'declined' ELSE 'matched' END;
            SET @txn = CASE WHEN @ev_resultado = 'matched' THEN 'SIM-SRV-' + REPLACE(@guid, '-', '') END;
            INSERT INTO dbo.evento_proveedor_pago
                (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor, fecha_recepcion,
                 fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
            VALUES (NULL, @clave, @txn, NULL, @total, 'MXN', CASE WHEN @ev_resultado = 'matched' THEN @ref END, @ref,
                    CASE WHEN @ev_resultado = 'matched' THEN @ref END,
                    N'{"simulador":"servicios-en-linea","idPaciente":"' + CAST(@id_paciente AS nvarchar(12)) + N'","hash":"' + @hash + N'","total":'
                        + CAST(@total AS nvarchar(20)) + N',"estatus":"' + CASE WHEN @ev_resultado = 'matched' THEN N'aprobado' ELSE N'rechazado' END + N'"}',
                    @ev_resultado, 'system', @ref, CASE WHEN @ev_resultado = 'matched' THEN 'applied' ELSE 'discarded' END);
            SET @id_evento = SCOPE_IDENTITY();

            IF @ev_resultado = 'matched'
            BEGIN
                -- 9. Folio SRV por compra (C-32), reserva, solicitudes congeladas (nombre, precio, laboratorio), pago y bitacora xd
                SET @num = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
                IF @num > 999999 THROW 50021, N'La secuencia de folios de servicio pasó de 999999.', 1;
                SET @folio = 'SRV-' + CAST(YEAR(dbo.fn_hora_local(@ref)) AS char(4)) + '-' + RIGHT('000000' + CAST(@num AS varchar(6)), 6);
                INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cliente_sin_cuenta, id_cuenta_reserva, fecha_creacion)
                VALUES (@folio, 'online', @id_paciente, NULL, @id_cuenta_actor, @ref);
                SET @id_reserva = SCOPE_IDENTITY();
                INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado,
                                                    fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento, fecha_creacion)
                SELECT x.id_servicio, x.nombre, @id_reserva, 1, x.precio, x.inicio, DATEADD(minute, 60, x.inicio), x.id_turno, x.laboratorio, 'to_perform', @ref
                FROM @l AS x ORDER BY x.k;
                INSERT INTO dbo.pago_en_linea (id_linea_captura, id_reserva_servicio, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda,
                                               fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (NULL, @id_reserva, @id_evento, @txn, @total, 'MXN', @ref, @ref, @ref);
                -- La cuenta de un tutor tambien es del rol paciente (D-01) xd
                INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
                SELECT ss.id_solicitud_servicio, 'request', NULL, 'to_perform', N'Compra en línea ' + @folio + N' pagada en el mismo paso', 'patient', @id_cuenta_actor, NULL, @ref
                FROM dbo.solicitud_servicio AS ss WHERE ss.id_reserva_servicio = @id_reserva;
            END;
        END;

        -- 10. Resultado: una fila por solicitud (o una sola fila con declined) xd
        IF @ev_resultado = 'matched'
            SELECT CAST('matched' AS varchar(12)) AS outcome, r.folio AS folio, p.fecha_verificacion AS paidAt, p.monto AS total, p.id_transaccion_proveedor AS transactionId,
                   @ya AS alreadyProcessed, ss.id_solicitud_servicio AS requestId, ss.nombre_servicio_congelado AS [service], ss.nombre_laboratorio_congelado AS laboratory,
                   ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt, t.nombre AS shift, ss.precio_unitario AS price
            FROM dbo.reserva_servicio AS r
            JOIN dbo.pago_en_linea AS p ON p.id_reserva_servicio = r.id_reserva_servicio
            JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = r.id_reserva_servicio
            LEFT JOIN dbo.turno AS t ON t.id_turno = ss.id_turno_programado
            WHERE r.id_reserva_servicio = @id_reserva
            ORDER BY ss.id_solicitud_servicio;
        ELSE
            SELECT CAST('declined' AS varchar(12)) AS outcome, CAST(NULL AS varchar(20)) AS folio, CAST(NULL AS datetime2(3)) AS paidAt, CAST(NULL AS decimal(12,2)) AS total,
                   CAST(NULL AS varchar(60)) AS transactionId, @ya AS alreadyProcessed, CAST(NULL AS int) AS requestId, CAST(NULL AS nvarchar(80)) AS [service],
                   CAST(NULL AS nvarchar(100)) AS laboratory, CAST(NULL AS datetime2(3)) AS startAt, CAST(NULL AS datetime2(3)) AS endAt, CAST(NULL AS nvarchar(30)) AS shift,
                   CAST(NULL AS decimal(12,2)) AS price;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @numero int = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave repetida solo puede venir de una carrera por la misma clave: el reintento con la misma clave devuelve el resultado guardado xd
        IF @numero IN (2601, 2627, 1205, 1222) THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada concedido: la cuenta es la de la sesion (nunca se deduce del paciente) y el resultado siempre es aprobado; como se dispara un rechazo
-- de demostracion sigue abierto (PAC-14, pregunta n.º 8 del informe de SPEC-012) xd
CREATE OR ALTER PROCEDURE dbo.usp_comprar_servicios_en_linea
    @id_paciente int,
    @id_cuenta_actor int,
    @lineas nvarchar(max),
    @clave_idempotencia uniqueidentifier,
    @total_esperado decimal(12,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- La aplicacion siempre manda el total que vio la pantalla (revision 2026-12-06); sin el es dato faltante xd
    IF @total_esperado IS NULL THROW 51009, N'Falta el total que mostró la pantalla.', 1;
    EXEC dbo.usp_comprar_servicios_en_linea_con_referencia
        @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor, @lineas = @lineas, @clave_idempotencia = @clave_idempotencia,
        @resultado_simulado = 'approved', @fecha_referencia = NULL, @total_esperado = @total_esperado;
END;
GO

-- Lecturas del paciente (concedidas). La cuenta de la sesion debe poder ver al paciente (51082). Interna con referencia para las pruebas xd
CREATE OR ALTER PROCEDURE dbo.usp_servicios_paciente_con_referencia
    @id_paciente int,
    @id_cuenta_actor int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL OR @id_cuenta_actor IS NULL THROW 51009, N'Faltan datos obligatorios para leer los servicios.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    SELECT v.requestId, v.folio, v.[service], v.laboratory, v.startAt, v.endAt, v.shift, v.[state], v.stateLabel, v.collectionOverdue, v.technician,
           v.arrivedAt, v.outcomeAt, v.paid, v.paymentChannel, v.paidAt, v.price, v.bookingChannel, v.purchasedAt, v.resultAvailable
    FROM dbo.fn_servicios_paciente(@id_paciente, @ref) AS v
    ORDER BY CASE WHEN v.startAt IS NULL THEN 0 ELSE 1 END, v.startAt DESC, v.requestId DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_servicios_paciente
    @id_paciente int,
    @id_cuenta_actor int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_servicios_paciente_con_referencia @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor, @fecha_referencia = NULL;
END;
GO

-- Detalle de una compra del paciente (datos del comprobante de UI-P10): una fila por solicitud con los datos de la compra repetidos. Un folio ajeno o
-- inexistente da el mismo error (51165), como 51019 en las citas xd
CREATE OR ALTER PROCEDURE dbo.usp_compra_servicio_paciente_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @folio IS NULL OR @id_paciente IS NULL OR @id_cuenta_actor IS NULL THROW 51009, N'Faltan datos obligatorios para leer la compra.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.reserva_servicio AS r WHERE r.folio = @folio AND r.id_paciente = @id_paciente)
        THROW 51165, N'La compra no existe para este paciente.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    SELECT r.folio AS folio,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patientName,
           r.fecha_creacion AS purchasedAt,
           r.canal_reserva AS bookingChannel,
           (SELECT SUM(x.precio_unitario * x.cantidad) FROM dbo.solicitud_servicio AS x WHERE x.id_reserva_servicio = r.id_reserva_servicio) AS total,
           pl.id_transaccion_proveedor AS transactionId,
           v.requestId, v.[service], v.laboratory, v.startAt, v.endAt, v.shift, v.[state], v.stateLabel, v.collectionOverdue, v.paid, v.paymentChannel, v.paidAt, v.price
    FROM dbo.reserva_servicio AS r
    JOIN dbo.paciente AS p ON p.id_paciente = r.id_paciente
    LEFT JOIN dbo.pago_en_linea AS pl ON pl.id_reserva_servicio = r.id_reserva_servicio
    JOIN dbo.fn_servicios_paciente(@id_paciente, @ref) AS v ON v.folio = r.folio
    WHERE r.folio = @folio AND r.id_paciente = @id_paciente
    ORDER BY v.requestId;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_compra_servicio_paciente
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_compra_servicio_paciente_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor, @fecha_referencia = NULL;
END;
GO

-- Resultado de un servicio, solo para la persona de la reserva (o el tutor de su vinculo activo; RN-14, RN-53): la version mas alta. Recepcion y caja no
-- tienen ningun procedimiento que lo devuelva. Ajeno o inexistente: 51165; sin resultado todavia (no Realizado): 51166 xd
CREATE OR ALTER PROCEDURE dbo.usp_resultado_servicio_paciente_con_referencia
    @id_paciente int,
    @id_cuenta_actor int,
    @id_solicitud_servicio int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @id_paciente IS NULL OR @id_cuenta_actor IS NULL OR @id_solicitud_servicio IS NULL THROW 51009, N'Faltan datos obligatorios para leer el resultado.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
                   WHERE ss.id_solicitud_servicio = @id_solicitud_servicio AND r.id_paciente = @id_paciente)
        THROW 51165, N'El servicio no existe para este paciente.', 1;
    -- D-89: la lectura aplica el barrido a esa solicitud, para que un servicio cuya hora ya termino tenga su resultado al leerlo xd
    DECLARE @r1 int, @r2 int, @r3 int;
    EXEC dbo.usp_realizar_servicios_con_referencia @fecha_referencia = @fecha_referencia, @id_solicitud_servicio = @id_solicitud_servicio,
         @realizados = @r1 OUTPUT, @no_acudio = @r2 OUTPUT, @incidencias = @r3 OUTPUT;
    IF NOT EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss JOIN dbo.resultado_servicio AS rs ON rs.id_solicitud_servicio = ss.id_solicitud_servicio
                   WHERE ss.id_solicitud_servicio = @id_solicitud_servicio AND ss.estado_cumplimiento = 'performed')
        THROW 51166, N'El resultado estará disponible cuando el servicio quede realizado.', 1;
    SELECT TOP (1) ss.id_solicitud_servicio AS requestId, r.folio AS folio, ss.nombre_servicio_congelado AS [service], ss.nombre_laboratorio_congelado AS laboratory,
           em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician,
           ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt, l.fecha_llegada AS arrivedAt, rs.fecha_generacion AS generatedAt,
           rs.numero_version AS [version], rs.resumen_resultado AS summary, rs.es_simulado AS isSimulated, rs.referencia_documento_informe AS reportReference,
           rs.datos_grafica AS chartData
    FROM dbo.solicitud_servicio AS ss
    JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    JOIN dbo.resultado_servicio AS rs ON rs.id_solicitud_servicio = ss.id_solicitud_servicio
    LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
    LEFT JOIN dbo.empleado AS em ON em.id_empleado = ss.id_tecnico_realiza
    WHERE ss.id_solicitud_servicio = @id_solicitud_servicio
    ORDER BY rs.numero_version DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_resultado_servicio_paciente
    @id_paciente int,
    @id_cuenta_actor int,
    @id_solicitud_servicio int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_resultado_servicio_paciente_con_referencia @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor,
         @id_solicitud_servicio = @id_solicitud_servicio, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- 6. Datos de prueba que dependen de este esquema (007 corre antes de 019 y no puede nombrar las columnas nuevas) xd
-- ============================================================ xd
-- D-111: la bandera queda en 0 solo para Vacunacion infantil, Examen de agudeza visual y Antropometria completa; todo lo demas, el personalizado
-- incluido (D-108), queda en 1. Se aplica una sola vez, en la corrida que crea la columna, para no deshacer despues un cambio del administrador xd
IF CAST(SESSION_CONTEXT(N'servicios_a_bandera_nueva') AS int) = 1
BEGIN
    EXEC (N'UPDATE dbo.servicio SET se_paga_antes = 0
            WHERE es_personalizado = 0 AND nombre IN (N''Vacunación infantil'', N''Examen de agudeza visual'', N''Antropometría completa'');');
    -- Casos de la etapa 3 (solo si estan los datos de 007: tecnicos EMP-00051 y EMP-00059, y las cuentas de recepcion). Anclados al momento de la corrida xd
    IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'EMP-00059') AND EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'EMP-00051')
       AND EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00002')
    BEGIN
        DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
        DECLARE @hoy date = CAST(dbo.fn_hora_local(@ahora) AS date);
        DECLARE @rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
        DECLARE @rec2 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00002');
        DECLARE @sofia int = (SELECT TOP (1) id_paciente FROM dbo.paciente WHERE LEFT(curp, 4) = 'MECS' AND nombre = N'Sofía');
        DECLARE @javier int = (SELECT TOP (1) id_paciente FROM dbo.paciente WHERE LEFT(curp, 4) = 'RASJ' AND nombre = N'Javier');
        DECLARE @mateo int = (SELECT TOP (1) id_paciente FROM dbo.paciente WHERE LEFT(curp, 4) = 'HEOM' AND nombre = N'Mateo');
        DECLARE @tutor_mateo int = (SELECT TOP (1) pt.id_tutor FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = @mateo AND pt.activo = 1);
        DECLARE @nut smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'NUT');
        DECLARE @ped smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'PED');
        DECLARE @antro smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Antropometría completa');
        DECLARE @vac smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Vacunación infantil');
        DECLARE @qs smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'Química sanguínea');
        DECLARE @tec_ped int = (SELECT id_empleado FROM dbo.empleado WHERE numero_empleado = 'EMP-00051');
        DECLARE @ini datetime2(3), @r int, @s int, @n int, @folio varchar(20), @creacion datetime2(3);
        -- Revision 2026-12-06: recepcion no registra compras de noche (PROVISIONAL sin ID 9 de 021), asi que las compras sembradas como registradas
        -- por recepcion se fechan en un instante de dia que no pasa de la corrida: de dia, la corrida menos 20 o 10 minutos (nunca antes de las 07:00);
        -- de noche, las 20:30 y 20:40 del ultimo dia (hoy si ya son las 21:00, ayer si aun no son las 07:00) xd
        DECLARE @hora_local time(3) = CAST(dbo.fn_hora_local(@ahora) AS time(3)), @creacion_b datetime2(3), @creacion_c datetime2(3);
        IF @hora_local >= '07:00' AND @hora_local < '21:00'
        BEGIN
            DECLARE @siete datetime2(3) = dbo.fn_utc_desde_local(DATEADD(hour, 7, CAST(@hoy AS datetime2(3))));
            SET @creacion_b = CASE WHEN DATEADD(minute, -20, @ahora) < @siete THEN @siete ELSE DATEADD(minute, -20, @ahora) END;
            SET @creacion_c = CASE WHEN DATEADD(minute, -10, @ahora) < @siete THEN @siete ELSE DATEADD(minute, -10, @ahora) END;
        END
        ELSE
        BEGIN
            DECLARE @dia_tarde date = CASE WHEN @hora_local >= '21:00' THEN @hoy ELSE DATEADD(day, -1, @hoy) END;
            SET @creacion_b = dbo.fn_utc_desde_local(DATEADD(minute, 20 * 60 + 30, CAST(@dia_tarde AS datetime2(3))));
            SET @creacion_c = dbo.fn_utc_desde_local(DATEADD(minute, 20 * 60 + 40, CAST(@dia_tarde AS datetime2(3))));
        END;

        -- (a) D-110: el servicio personalizado que la caja agrego a una venta (R15, por realizar y sin llegada) espera su horario: se asigna al llegar xd
        UPDATE ss SET fecha_inicio_programado = NULL, fecha_fin_programado = NULL, id_turno_programado = NULL
        FROM dbo.solicitud_servicio AS ss
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = r.id_cuenta_reserva
        JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
        WHERE r.canal_reserva = 'cashier' AND ro.codigo = 'cashier' AND ss.estado_cumplimiento = 'to_perform'
          AND NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_solicitud_servicio = ss.id_solicitud_servicio);

        -- (b) Compra que recepcion registro hoy de un servicio que se paga despues (bandera apagada): por realizar y sin pagar; llega sin pagar
        -- (PROVISIONAL (RN-39): nace to_perform). Inicio: el primer espacio de dia que empieza al menos una hora despues de la corrida, o manana a las 10:00 xd
        SELECT @ini = h.inicio FROM dbo.fn_horario_al_llegar(DATEADD(minute, 60, @ahora)) AS h;
        IF @ini IS NULL SET @ini = dbo.fn_utc_desde_local(DATEADD(hour, 10, CAST(DATEADD(day, 1, @hoy) AS datetime2(3))));
        SET @creacion = @creacion_b;
        SET @n = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
        SET @folio = 'SRV-' + CAST(YEAR(dbo.fn_hora_local(@creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
        INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva, fecha_creacion, clave_registro)
        VALUES (@folio, 'cashier', @sofia, @rec1, @creacion, 'DEMO-PAGO-DESPUES-HOY');
        SET @r = SCOPE_IDENTITY();
        INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado, fecha_fin_programado,
                                            id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento, fecha_creacion)
        SELECT s.id_servicio, s.nombre, @r, 1, s.precio, @ini, DATEADD(minute, 60, @ini), dbo.fn_turno_servicio(@ini), dbo.fn_laboratorio_servicio(s.id_servicio, @nut), 'to_perform', @creacion
        FROM dbo.servicio AS s WHERE s.id_servicio = @antro;
        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, fecha_registro)
        VALUES (SCOPE_IDENTITY(), 'request', NULL, 'to_perform', N'Compra ' + @folio + N' registrada por recepción; se paga después de realizarse', 'receptionist', @rec1, @creacion);

        -- (c) Compra que recepcion registro de un servicio que se paga antes: "Pendiente de cobro" hasta que la caja la cobre (D-94 punto 3), manana 09:00 xd
        SET @ini = dbo.fn_utc_desde_local(DATEADD(hour, 9, CAST(DATEADD(day, 1, @hoy) AS datetime2(3))));
        SET @creacion = @creacion_c;
        SET @n = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
        SET @folio = 'SRV-' + CAST(YEAR(dbo.fn_hora_local(@creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
        INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva, fecha_creacion, clave_registro)
        VALUES (@folio, 'cashier', @javier, @rec2, @creacion, 'DEMO-PENDIENTE-COBRO');
        SET @r = SCOPE_IDENTITY();
        INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado, fecha_fin_programado,
                                            id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento, fecha_creacion)
        SELECT s.id_servicio, s.nombre, @r, 1, s.precio, @ini, DATEADD(minute, 60, @ini), dbo.fn_turno_servicio(@ini), dbo.fn_laboratorio_servicio(s.id_servicio, NULL), 'pending_collection', @creacion
        FROM dbo.servicio AS s WHERE s.id_servicio = @qs;
        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, fecha_registro)
        VALUES (SCOPE_IDENTITY(), 'request', NULL, 'pending_collection', N'Compra ' + @folio + N' registrada por recepción; pendiente de cobro en caja', 'receptionist', @rec2, @creacion);

        -- (d) Servicio que se paga despues, realizado ayer de 16:00 a 17:00 y sin pagar: "Realizado, por cobrar"; el primer barrido lo vuelve la incidencia
        -- "Servicio realizado sin pagar" (D-105), porque ya pasaron las 21:00 de ese dia. Lleva su resultado simulado, como lo deja el barrido (D-48) xd
        SET @ini = dbo.fn_utc_desde_local(DATEADD(hour, 16, CAST(DATEADD(day, -1, @hoy) AS datetime2(3))));
        SET @creacion = DATEADD(hour, -2, @ini);
        SET @n = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
        SET @folio = 'SRV-' + CAST(YEAR(dbo.fn_hora_local(@creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
        INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cuenta_reserva, fecha_creacion, clave_registro)
        VALUES (@folio, 'cashier', @mateo, @rec1, @creacion, 'DEMO-REALIZADO-SIN-PAGAR');
        SET @r = SCOPE_IDENTITY();
        INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado, fecha_fin_programado,
                                            id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento, id_tecnico_realiza, fecha_asignacion_tecnico,
                                            id_cuenta_asigna_tecnico, fecha_desenlace, fecha_creacion)
        SELECT s.id_servicio, s.nombre, @r, 1, s.precio, @ini, DATEADD(minute, 60, @ini), dbo.fn_turno_servicio(@ini), dbo.fn_laboratorio_servicio(s.id_servicio, @ped), 'performed',
               @tec_ped, DATEADD(minute, -2, @ini), @rec1, DATEADD(minute, 60, @ini), @creacion
        FROM dbo.servicio AS s WHERE s.id_servicio = @vac;
        SET @s = SCOPE_IDENTITY();
        INSERT INTO dbo.llegada (id_cita, id_solicitud_servicio, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, id_tutor, notas)
        VALUES (NULL, @s, @rec1, DATEADD(minute, -2, @ini), 'ine', @tutor_mateo, N'Acude con su madre');
        INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, codigo_plantilla, resumen_resultado, referencia_documento_informe, datos_grafica, es_simulado, tipo_genera, fecha_generacion)
        VALUES (@s, 1, 'SIMULADO-GENERAL', N'Resultado simulado de Vacunación infantil: dentro de los valores de referencia.', N'informes/' + @folio + N'-v1.pdf',
                N'{"simulado":true,"tipo":"barras","etiquetas":["Medición 1","Medición 2","Medición 3"],"valores":[48,61,55],"referencia":[40,70]}', 1, 'system', DATEADD(minute, 60, @ini));
        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, fecha_registro)
        VALUES (@s, 'request', NULL, 'to_perform', N'Compra ' + @folio + N' registrada por recepción; se paga después de realizarse', 'receptionist', @rec1, @creacion),
               (@s, 'fulfillment', 'to_perform', 'arrival_registered', N'Llegada registrada con el técnico EMP-00051', 'receptionist', @rec1, DATEADD(minute, -2, @ini)),
               (@s, 'fulfillment', 'arrival_registered', 'performed', N'Servicio realizado al terminar su hora; resultado simulado versión 1', 'system', NULL, DATEADD(minute, 60, @ini));
    END;
    EXEC sys.sp_set_session_context @key = N'servicios_a_bandera_nueva', @value = 0;
END;
GO

-- ============================================================ xd
-- 7. Permisos (D-51): al final, porque 006 corre antes. Las funciones y los _con_referencia no se conceden xd
-- ============================================================ xd
-- La incidencia solo la escriben los procedimientos (encadenamiento de propiedad); la aplicacion nunca la cambia ni la borra xd
DENY UPDATE, DELETE ON OBJECT::dbo.incidencia_servicio_sin_pagar TO rol_portal_paciente;
-- Compra en linea y lecturas del paciente (las rutas del paciente; la cuenta de la sesion se revisa dentro, D-51) xd
GRANT SELECT ON OBJECT::dbo.vw_servicios_en_linea TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_horarios_servicio TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_comprar_servicios_en_linea TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_servicios_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_compra_servicio_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_resultado_servicio_paciente TO rol_portal_paciente;
-- Recepcion: llegada con tecnico, servicios del dia y tecnicos por laboratorio (la ruta exige la red del hospital y el rol, D-41) xd
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_llegada_servicio TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_servicios_recepcion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_tecnicos_laboratorio TO rol_portal_paciente;
-- La llegada es definitiva (REC-15, como en 008) y el resultado lo escribe solo el barrido xd
DENY UPDATE, DELETE ON OBJECT::dbo.resultado_servicio TO rol_portal_paciente;
GO
PRINT N'019_servicios: aplicada';
GO
