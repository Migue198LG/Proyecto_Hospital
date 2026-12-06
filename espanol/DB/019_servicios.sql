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
-- no vence); por realizarse o pendiente de cobro hasta inicio + 15 minutos inclusive (PROVISIONAL (D-109): un pendiente de cobro vencido no
-- protege); con la llegada registrada hasta el fin de su hora xd
CREATE OR ALTER FUNCTION dbo.fn_solicitud_ocupa_laboratorio (@estado varchar(18), @inicio datetime2(3), @fin datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CAST(CASE WHEN @estado = 'to_perform' AND @inicio IS NULL THEN 1
                     WHEN @estado IN ('to_perform', 'pending_collection') AND DATEADD(minute, 15, @inicio) >= @ref THEN 1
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
-- 6. Datos de prueba que dependen de este esquema (007 corre antes de 019 y no puede nombrar las columnas nuevas) xd
-- ============================================================ xd
-- D-111: la bandera queda en 0 solo para Vacunacion infantil, Examen de agudeza visual y Antropometria completa; todo lo demas, el personalizado
-- incluido (D-108), queda en 1. Se aplica una sola vez, en la corrida que crea la columna, para no deshacer despues un cambio del administrador xd
IF CAST(SESSION_CONTEXT(N'servicios_a_bandera_nueva') AS int) = 1
BEGIN
    EXEC (N'UPDATE dbo.servicio SET se_paga_antes = 0
            WHERE es_personalizado = 0 AND nombre IN (N''Vacunación infantil'', N''Examen de agudeza visual'', N''Antropometría completa'');');
    EXEC sys.sp_set_session_context @key = N'servicios_a_bandera_nueva', @value = 0;
END;
GO

-- ============================================================ xd
-- 7. Permisos (D-51): al final, porque 006 corre antes. Las funciones y los _con_referencia no se conceden xd
-- ============================================================ xd
-- La incidencia solo la escriben los procedimientos (encadenamiento de propiedad); la aplicacion nunca la cambia ni la borra xd
DENY UPDATE, DELETE ON OBJECT::dbo.incidencia_servicio_sin_pagar TO rol_portal_paciente;
GO
PRINT N'019_servicios: aplicada';
GO
