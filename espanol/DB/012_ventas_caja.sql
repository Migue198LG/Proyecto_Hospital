/*
  012_ventas_caja.sql xd
  Venta de medicamentos en caja y verificacion de receta (SPEC-015, modulo M7): la verificacion pasa de las lineas de venta a una fila por venta,
  folio de recibo con formato, token de cobro idempotente, disparadores de solo insercion, vistas del cajero y cobro atomico de la venta xd
  Se puede volver a correr: cada cambio de esquema tiene su guarda y lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos: 51028 el total a los precios actuales difiere del total que mostro la pantalla, 51030 existencias insuficientes,
  51031 verificacion de receta faltante, sin confirmar, incompleta o mal formada, 51032 la receta del hospital no existe o no esta emitida,
  51033 el medicamento no existe o esta inactivo, 51034 el token de cobro ya se uso en otra venta, 51035 venta no encontrada (la responde la ruta del
  recibo; ningun procedimiento de esta migracion la lanza), 51037 la cuenta del cajero de la demostracion no esta disponible (D-87),
  51038 el comprador no existe, 51039 registro inmutable (actualizar o borrar un movimiento, una linea, una verificacion o una venta finalizada).
  51029 queda sin usar y 51036 reservado para la solicitud de anulacion (SPEC-016); 51007, 51009 y 51010 se reusan con su significado registrado xd
  Errores internos que no llegan a la aplicacion: 50004 el folio de un recibo existente no cumple el formato, 50005 las lineas verificadas de una venta
  se contradicen, 50006 la secuencia de folios paso de 999999 xd
  Reglas: RN-16, RN-17, RN-21, RN-22, RN-31, RN-33 (precio congelado), RN-34, RN-55, RN-60 y RN-61 (receta por fraccion; ventas e inventario solo
  de insercion), RN-66, D-04, D-24 (dinero con dos decimales; la existencia solo cambia por movimientos), D-38 (cobro simulado y atomico), D-39,
  D-41, D-45, D-49 (verificacion academica, no una afirmacion legal), D-51 (la aplicacion solo ejecuta procedimientos y lee vistas),
  D-56, D-70, D-83, D-86 y D-87 (el cajero de la demostracion es CAJ-00001, indicado por identificador institucional) xd
  Orden de candados de todo el modulo: L1 candado de aplicacion del token, busqueda del token, L2 los renglones de medicamento en orden de id con
  UPDLOCK y HOLDLOCK, reloj, validaciones y escrituras. Despues de L2 ninguna sentencia recorre venta, linea_venta ni medicamento xd
  Fuera de esta migracion: cobro de compras de servicios (fase 9, SPEC-007), solicitud de anulacion (SPEC-016), resumen del dia (CAJ-17) y reportes de
  incidencias (CAJ-16) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Comprobaciones previas (antes de cualquier cambio de esquema) xd
-- ============================================================ xd

-- P1: dos comprobaciones; THROW termina solo este lote. Los datos de los dos casos son los que detienen la migracion xd
DECLARE @conteo int = 0;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints AS cc WHERE cc.name = N'ck_venta_folio_formato' AND cc.parent_object_id = OBJECT_ID(N'dbo.venta'))
   AND EXISTS (SELECT 1 FROM dbo.venta AS v WHERE v.folio_recibo IS NOT NULL
               AND v.folio_recibo COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]')
    THROW 50004, N'Hay recibos cuyo folio no cumple VTA-AAAA-NNNNNN; corrija los datos antes de crear ck_venta_folio_formato.', 1;
IF COL_LENGTH(N'dbo.linea_venta', N'origen_receta') IS NOT NULL
BEGIN
    -- Las columnas viejas solo se nombran en SQL dinamico: el lote compila aunque ya no existan xd
    EXEC sys.sp_executesql
        N'SELECT @c = (SELECT COUNT(*) FROM (SELECT lv.id_venta FROM dbo.linea_venta AS lv WHERE lv.origen_receta IS NOT NULL GROUP BY lv.id_venta
                       HAVING COUNT(DISTINCT CONCAT(lv.origen_receta, N'':'', ISNULL(lv.id_receta, 0))) > 1) AS a)
                    + (SELECT COUNT(DISTINCT lv.id_venta) FROM dbo.linea_venta AS lv JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
                       WHERE m.es_antibiotico = 1 AND lv.accion_documento IS NULL
                         AND EXISTS (SELECT 1 FROM dbo.linea_venta AS v2 WHERE v2.id_venta = lv.id_venta AND v2.origen_receta IS NOT NULL));',
        N'@c int OUTPUT', @c = @conteo OUTPUT;
    IF @conteo > 0
        THROW 50005, N'Hay ventas cuyas lineas verificadas se contradicen (dos origenes o recetas, o un antibiotico sin accion sobre el documento); corrija los datos antes de migrar.', 1;
END;
GO

-- P2: repite las dos comprobaciones y, si alguna falla, apaga la ejecucion: los lotes siguientes solo se compilan y ningun cambio de esquema ocurre.
-- Nunca se enciende SET NOEXEC OFF aqui: desharia la guarda de 001 dentro de hospital_completo.sql. Tras una detencion la sesion sigue con NOEXEC
-- encendido hasta que quien prueba lo apague o corra 000 xd
DECLARE @conteo2 int = 0, @detener bit = 0;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints AS cc WHERE cc.name = N'ck_venta_folio_formato' AND cc.parent_object_id = OBJECT_ID(N'dbo.venta'))
   AND EXISTS (SELECT 1 FROM dbo.venta AS v WHERE v.folio_recibo IS NOT NULL
               AND v.folio_recibo COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]')
    SET @detener = 1;
IF COL_LENGTH(N'dbo.linea_venta', N'origen_receta') IS NOT NULL
BEGIN
    EXEC sys.sp_executesql
        N'SELECT @c = (SELECT COUNT(*) FROM (SELECT lv.id_venta FROM dbo.linea_venta AS lv WHERE lv.origen_receta IS NOT NULL GROUP BY lv.id_venta
                       HAVING COUNT(DISTINCT CONCAT(lv.origen_receta, N'':'', ISNULL(lv.id_receta, 0))) > 1) AS a)
                    + (SELECT COUNT(DISTINCT lv.id_venta) FROM dbo.linea_venta AS lv JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
                       WHERE m.es_antibiotico = 1 AND lv.accion_documento IS NULL
                         AND EXISTS (SELECT 1 FROM dbo.linea_venta AS v2 WHERE v2.id_venta = lv.id_venta AND v2.origen_receta IS NOT NULL));',
        N'@c int OUTPUT', @c = @conteo2 OUTPUT;
    IF @conteo2 > 0 SET @detener = 1;
END;
IF @detener = 1
BEGIN
    PRINT N'012 se detiene antes de cualquier cambio de esquema: corrija los datos que reporto el lote anterior. xd';
    SET NOEXEC ON;
END;
GO

-- ============================================================ xd
-- 1a. Verificacion de receta por venta xd
-- ============================================================ xd

-- Una fila por venta que lleva verificacion de receta (RN-60, D-49); no guarda prescriptor, cedula ni fecha de la receta xd
-- Regla fuera del CHECK, existencia: la fila existe cuando alguna linea pide receta (fracciones I a IV) y puede existir sin ello; la regla entre
-- tablas la aplica usp_cobrar_venta_con_referencia xd
-- Regla fuera del CHECK, campos de antibiotico: los tres presentes exactamente cuando alguna linea de la venta es un antibiotico (fraccion IV); el CHECK
-- solo exige que los tres vayan juntos y la regla entre tablas la aplica el procedimiento de cobro xd
IF OBJECT_ID(N'dbo.verificacion_receta_venta', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.verificacion_receta_venta
    (
        id_venta int NOT NULL,
        origen_receta varchar(10) NOT NULL,
        id_receta int NULL,
        id_cuenta_verifica int NOT NULL,
        fecha_verificacion datetime2(3) NOT NULL CONSTRAINT df_verificacion_receta_venta_fecha_verificacion DEFAULT SYSUTCDATETIME(),
        registro_antibiotico_anotado bit NULL,
        vigencia_y_saldo_confirmados bit NULL,
        accion_documento varchar(16) NULL,
        CONSTRAINT pk_verificacion_receta_venta PRIMARY KEY (id_venta),
        CONSTRAINT fk_verificacion_receta_venta_id_venta FOREIGN KEY (id_venta) REFERENCES dbo.venta (id_venta),
        CONSTRAINT fk_verificacion_receta_venta_id_receta FOREIGN KEY (id_receta) REFERENCES dbo.receta (id_receta),
        CONSTRAINT fk_verificacion_receta_venta_id_cuenta_verifica FOREIGN KEY (id_cuenta_verifica) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
        CONSTRAINT ck_verificacion_receta_venta_origen_valido CHECK (origen_receta IN ('hospital', 'external')),
        CONSTRAINT ck_verificacion_receta_venta_receta_si_hospital CHECK ((origen_receta = 'hospital' AND id_receta IS NOT NULL) OR (origen_receta <> 'hospital' AND id_receta IS NULL)),
        CONSTRAINT ck_verificacion_receta_venta_registro_marcado CHECK (registro_antibiotico_anotado IS NULL OR registro_antibiotico_anotado = 1),
        CONSTRAINT ck_verificacion_receta_venta_vigencia_marcada CHECK (vigencia_y_saldo_confirmados IS NULL OR vigencia_y_saldo_confirmados = 1),
        CONSTRAINT ck_verificacion_receta_venta_accion_valida CHECK (accion_documento IS NULL OR accion_documento IN ('stamped_returned', 'retained')),
        CONSTRAINT ck_verificacion_receta_venta_antibiotico_completo CHECK (
            (registro_antibiotico_anotado IS NULL AND vigencia_y_saldo_confirmados IS NULL AND accion_documento IS NULL)
            OR (registro_antibiotico_anotado IS NOT NULL AND vigencia_y_saldo_confirmados IS NOT NULL AND accion_documento IS NOT NULL))
    );
END;
GO

-- ============================================================ xd
-- 1b. Migracion de la verificacion guardada en las lineas xd
-- ============================================================ xd

-- Un solo lote y una sola transaccion, solo si las columnas viejas existen; toda sentencia que nombra una columna vieja corre por SQL dinamico para que
-- el lote compile cuando ya no existan. Con los datos de 007 quedan cinco filas (las ventas de Losartan, Metformina con Paracetamol, Amoxicilina,
-- Omeprazol con Acido acetilsalicilico y Salbutamol), todas externas, y solo la de Amoxicilina conserva retained y las dos marcas xd
SET XACT_ABORT ON;
IF COL_LENGTH(N'dbo.linea_venta', N'origen_receta') IS NOT NULL
BEGIN
    BEGIN TRANSACTION;
    DECLARE @conf int = 0, @sql nvarchar(max) = N'';
    -- Segunda guarda del conflicto: la comprobacion previa ya detuvo la migracion antes de cualquier cambio si los datos eran contradictorios xd
    EXEC sys.sp_executesql
        N'SELECT @c = (SELECT COUNT(*) FROM (SELECT lv.id_venta FROM dbo.linea_venta AS lv WHERE lv.origen_receta IS NOT NULL GROUP BY lv.id_venta
                       HAVING COUNT(DISTINCT CONCAT(lv.origen_receta, N'':'', ISNULL(lv.id_receta, 0))) > 1) AS a)
                    + (SELECT COUNT(DISTINCT lv.id_venta) FROM dbo.linea_venta AS lv JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
                       WHERE m.es_antibiotico = 1 AND lv.accion_documento IS NULL
                         AND EXISTS (SELECT 1 FROM dbo.linea_venta AS v2 WHERE v2.id_venta = lv.id_venta AND v2.origen_receta IS NOT NULL));',
        N'@c int OUTPUT', @c = @conf OUTPUT;
    IF @conf > 0
        THROW 50005, N'Hay ventas cuyas lineas verificadas se contradicen; no se migra.', 1;

    -- Una fila por venta con al menos una linea verificada, sin repetir las que ya la tienen xd
    EXEC (N'
    INSERT INTO dbo.verificacion_receta_venta
        (id_venta, origen_receta, id_receta, id_cuenta_verifica, fecha_verificacion, registro_antibiotico_anotado, vigencia_y_saldo_confirmados, accion_documento)
    SELECT g.id_venta, g.origen_receta, g.id_receta,
           (SELECT TOP (1) l.id_cuenta_verifica_receta FROM dbo.linea_venta AS l WHERE l.id_venta = g.id_venta AND l.origen_receta IS NOT NULL ORDER BY l.numero_linea),
           g.fecha_verificacion,
           CASE WHEN a.id_venta IS NOT NULL THEN CAST(1 AS bit) END,
           CASE WHEN a.id_venta IS NOT NULL THEN CAST(1 AS bit) END,
           CASE WHEN a.id_venta IS NOT NULL THEN CASE a.accion_documento WHEN ''retained'' THEN ''retained'' ELSE ''stamped_returned'' END END
    FROM (SELECT lv.id_venta, MIN(lv.origen_receta) AS origen_receta, MAX(lv.id_receta) AS id_receta, MIN(lv.fecha_verificacion_receta) AS fecha_verificacion
          FROM dbo.linea_venta AS lv WHERE lv.origen_receta IS NOT NULL GROUP BY lv.id_venta) AS g
    OUTER APPLY (SELECT TOP (1) l.id_venta, l.accion_documento
                 FROM dbo.linea_venta AS l JOIN dbo.medicamento AS m ON m.id_medicamento = l.id_medicamento
                 WHERE l.id_venta = g.id_venta AND m.es_antibiotico = 1 ORDER BY l.numero_linea) AS a
    WHERE NOT EXISTS (SELECT 1 FROM dbo.verificacion_receta_venta AS x WHERE x.id_venta = g.id_venta);');

    -- Se quitan las restricciones de linea_venta que nombran una columna que se va: CHECK por el texto de su definicion y llaves foraneas por sus columnas xd
    DECLARE @viejas TABLE (c sysname NOT NULL PRIMARY KEY);
    INSERT INTO @viejas (c) VALUES (N'origen_receta'), (N'id_receta'), (N'nombre_prescriptor'), (N'cedula_prescriptor'), (N'fecha_prescripcion'),
                                   (N'accion_documento'), (N'id_cuenta_verifica_receta'), (N'fecha_verificacion_receta');
    SELECT @sql += N'ALTER TABLE dbo.linea_venta DROP CONSTRAINT ' + QUOTENAME(cc.name) + N';'
    FROM sys.check_constraints AS cc
    WHERE cc.parent_object_id = OBJECT_ID(N'dbo.linea_venta')
      AND EXISTS (SELECT 1 FROM @viejas AS v WHERE CHARINDEX(N'[' + v.c + N']', cc.definition) > 0);
    SELECT @sql += N'ALTER TABLE dbo.linea_venta DROP CONSTRAINT ' + QUOTENAME(fk.name) + N';'
    FROM sys.foreign_keys AS fk
    WHERE fk.parent_object_id = OBJECT_ID(N'dbo.linea_venta')
      AND EXISTS (SELECT 1 FROM sys.foreign_key_columns AS fkc
                  JOIN sys.columns AS col ON col.object_id = fkc.parent_object_id AND col.column_id = fkc.parent_column_id
                  JOIN @viejas AS v ON v.c = col.name
                  WHERE fkc.constraint_object_id = fk.object_id);
    IF @sql <> N'' EXEC (@sql);

    -- fn_total_venta esta ligada a linea_venta con SCHEMABINDING pero solo usa cantidad y precio_unitario, asi que quitar estas columnas se permite xd
    EXEC (N'ALTER TABLE dbo.linea_venta DROP COLUMN origen_receta, id_receta, nombre_prescriptor, cedula_prescriptor, fecha_prescripcion,
                                                    accion_documento, id_cuenta_verifica_receta, fecha_verificacion_receta;');
    COMMIT TRANSACTION;
END;
GO

-- ============================================================ xd
-- 1c. Token de cobro de la venta xd
-- ============================================================ xd

-- Regla fuera del CHECK, token_cobro: lo manda el navegador por intento de cobro y hace idempotente el cobro; las ventas de la semilla lo dejan nulo xd
-- Intercalacion binaria: la unicidad y la busqueda distinguen mayusculas igual que el candado de aplicacion (sp_getapplock), revision de Codex de la PR 8 xd
IF COL_LENGTH(N'dbo.venta', N'token_cobro') IS NULL
    ALTER TABLE dbo.venta ADD token_cobro varchar(40) COLLATE Latin1_General_BIN2 NULL;
GO
-- Una corrida anterior pudo crear la columna con la intercalacion de la base: se convierte sin perder datos (el indice se vuelve a crear abajo) xd
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.venta') AND name = N'token_cobro' AND collation_name <> N'Latin1_General_BIN2')
BEGIN
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_venta_token_cobro' AND object_id = OBJECT_ID(N'dbo.venta'))
        DROP INDEX uq_venta_token_cobro ON dbo.venta;
    ALTER TABLE dbo.venta ALTER COLUMN token_cobro varchar(40) COLLATE Latin1_General_BIN2 NULL;
END;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_venta_token_cobro' AND object_id = OBJECT_ID(N'dbo.venta'))
    -- Por SQL dinamico: tras una detencion previa la columna no existe y el lote solo se compila xd
    EXEC (N'CREATE UNIQUE NONCLUSTERED INDEX uq_venta_token_cobro ON dbo.venta (token_cobro) WHERE token_cobro IS NOT NULL;');
GO

-- ============================================================ xd
-- 1d. Formato del folio del recibo (CAJ-11) xd
-- ============================================================ xd

-- Segunda guarda: la comprobacion previa ya detuvo la migracion con datos fuera de formato; aqui no se cambia ni se borra ninguna fila xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints AS cc WHERE cc.name = N'ck_venta_folio_formato' AND cc.parent_object_id = OBJECT_ID(N'dbo.venta'))
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.venta AS v WHERE v.folio_recibo IS NOT NULL
               AND v.folio_recibo COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]')
        THROW 50004, N'Hay recibos cuyo folio no cumple VTA-AAAA-NNNNNN; corrija los datos antes de crear ck_venta_folio_formato.', 1;
    ALTER TABLE dbo.venta WITH CHECK ADD CONSTRAINT ck_venta_folio_formato
        CHECK (folio_recibo IS NULL OR folio_recibo COLLATE Latin1_General_BIN2 LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]');
END;
GO

-- ============================================================ xd
-- 1e. Disparadores de solo insercion (RN-17, RN-61, D-38) xd
-- ============================================================ xd

-- Rechazan toda actualizacion o borrado para cualquier identidad, incluido el dueno de la base; no se apagan ni se esquivan xd
CREATE OR ALTER TRIGGER dbo.trg_movimiento_inventario_solo_insercion ON dbo.movimiento_inventario INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51039, N'Los movimientos de inventario no se actualizan ni se borran.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_linea_venta_solo_insercion ON dbo.linea_venta INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51039, N'Las lineas de venta no se actualizan ni se borran.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_verificacion_receta_venta_solo_insercion ON dbo.verificacion_receta_venta INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51039, N'La verificacion de receta de una venta no se actualiza ni se borra.', 1;
END;
GO

-- Una venta finalizada no cambia ni se borra; los borradores de la semilla siguen siendo editables xd
CREATE OR ALTER TRIGGER dbo.trg_venta_finalizada_inmutable ON dbo.venta AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted WHERE estado = 'finalized')
        THROW 51039, N'Una venta finalizada no se actualiza ni se borra.', 1;
END;
GO

-- ============================================================ xd
-- 1f. Ayudantes internos (no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Cuenta del cajero activo con ese identificador institucional; nulo si no existe, esta inactiva o es de otro rol xd
CREATE OR ALTER FUNCTION dbo.fn_cuenta_cajero (@identificador varchar(20))
RETURNS int
AS
BEGIN
    DECLARE @cuenta int;
    SELECT @cuenta = cu.id_cuenta_usuario
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE cu.identificador_institucional = @identificador AND cu.activo = 1 AND r.codigo = 'cashier';
    RETURN @cuenta;
END;
GO

-- Sin identificador es dato faltante; si no es un cajero activo se rechaza antes de leer o escribir (D-87) xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_cajero
    @identificador varchar(20),
    @cuenta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador IS NULL THROW 51009, N'Falta el identificador del cajero.', 1;
    SET @cuenta = dbo.fn_cuenta_cajero(@identificador);
    IF @cuenta IS NULL THROW 51037, N'La cuenta del cajero de la demostración no está disponible.', 1;
END;
GO

-- ============================================================ xd
-- 1g. Vistas del cajero xd
-- ============================================================ xd

-- UI-K06: medicamentos activos con su existencia, solo lectura xd
CREATE OR ALTER VIEW dbo.vw_existencias_caja
AS
SELECT m.id_medicamento AS medicationId, m.nombre AS name, m.presentacion AS presentation, m.unidad_venta AS saleUnit,
       m.clase_dispensacion AS fraction, m.requiere_receta AS prescriptionRequired, m.es_antibiotico AS antibiotic,
       m.precio_unitario AS unitPrice, m.existencia AS stock
FROM dbo.medicamento AS m
WHERE m.activo = 1;
GO

-- CAJ-09: busqueda de paciente, solo identificador, nombre completo y correo de acceso; ningun dato clinico xd
CREATE OR ALTER VIEW dbo.vw_busqueda_paciente_caja
AS
SELECT p.id_paciente AS patientId,
       CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS fullName,
       cu.correo_acceso AS email
FROM dbo.paciente AS p
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario
WHERE p.activo = 1;
GO

-- UI-K03, UI-K04: recibos de ventas finalizadas (incluye las ventas de servicios de la semilla); el estado sale de la ultima solicitud de anulacion xd
CREATE OR ALTER VIEW dbo.vw_recibos_caja
AS
SELECT v.id_venta AS saleId, v.folio_recibo AS folio, v.fecha_finalizacion AS soldAt, cj.identificador_institucional AS cashierId,
       CASE WHEN v.id_paciente IS NOT NULL
            THEN CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END)
            WHEN v.id_cliente_sin_cuenta IS NOT NULL
            THEN CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END)
            ELSE v.nombre_cliente END AS buyer,
       CAST(CASE WHEN v.id_paciente IS NOT NULL THEN 'patient' WHEN v.id_cliente_sin_cuenta IS NOT NULL THEN 'walk_in' ELSE 'name' END AS varchar(10)) AS buyerKind,
       vr.origen_receta AS prescriptionSource, r.folio AS prescriptionFolio, vr.accion_documento AS documentAction,
       (SELECT COUNT(*) FROM dbo.linea_venta AS lv WHERE lv.id_venta = v.id_venta) AS lineCount,
       v.monto_total AS total,
       CASE ult.estado WHEN 'pending' THEN N'Anulación solicitada' WHEN 'approved' THEN N'Anulación aprobada' WHEN 'rejected' THEN N'Anulación rechazada' ELSE N'Cobrada' END AS status
FROM dbo.venta AS v
JOIN dbo.cuenta_usuario AS cj ON cj.id_cuenta_usuario = v.id_cuenta_cajero
LEFT JOIN dbo.paciente AS p ON p.id_paciente = v.id_paciente
LEFT JOIN dbo.cliente_sin_cuenta AS c ON c.id_cliente_sin_cuenta = v.id_cliente_sin_cuenta
LEFT JOIN dbo.verificacion_receta_venta AS vr ON vr.id_venta = v.id_venta
LEFT JOIN dbo.receta AS r ON r.id_receta = vr.id_receta
OUTER APPLY (SELECT TOP (1) s.estado FROM dbo.solicitud_anulacion_venta AS s WHERE s.id_venta = v.id_venta
             ORDER BY s.fecha_solicitud DESC, s.id_solicitud_anulacion_venta DESC) AS ult
WHERE v.estado = 'finalized';
GO

-- UI-K04: lineas de los recibos con el precio congelado de cada linea xd
CREATE OR ALTER VIEW dbo.vw_lineas_recibo_caja
AS
SELECT v.id_venta AS saleId, v.folio_recibo AS folio, lv.numero_linea AS lineNumber,
       CAST(CASE WHEN lv.id_medicamento IS NOT NULL THEN 'medication' ELSE 'service' END AS varchar(10)) AS itemKind,
       ISNULL(lv.id_medicamento, lv.id_servicio) AS itemId,
       ISNULL(m.nombre, s.nombre) AS itemName,
       m.presentacion AS presentation,
       m.unidad_venta AS saleUnit,
       lv.cantidad AS quantity, lv.precio_unitario AS unitPrice,
       CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)) AS lineTotal
FROM dbo.linea_venta AS lv
JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
LEFT JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
LEFT JOIN dbo.servicio AS s ON s.id_servicio = lv.id_servicio;
GO

-- CA-14: la existencia en cache debe ser la suma de los movimientos; la diferencia es cero en todo medicamento. No se concede a la aplicacion xd
CREATE OR ALTER VIEW dbo.vw_conciliacion_inventario
AS
SELECT m.id_medicamento AS medicationId, m.nombre AS name, m.existencia AS stock,
       ISNULL(mv.suma, 0) AS movementSum, m.existencia - ISNULL(mv.suma, 0) AS difference
FROM dbo.medicamento AS m
LEFT JOIN (SELECT id_medicamento, SUM(CAST(cantidad AS bigint)) AS suma FROM dbo.movimiento_inventario GROUP BY id_medicamento) AS mv
       ON mv.id_medicamento = m.id_medicamento;
GO

-- ============================================================ xd
-- 1h. Procedimientos xd
-- ============================================================ xd

-- UI-K01: busca una receta emitida por folio y devuelve solo folio, numero de linea y nombre del medicamento (RN-31); un folio inexistente no da filas xd
CREATE OR ALTER PROCEDURE dbo.usp_buscar_receta_caja
    @identificador_cajero varchar(20),
    @folio varchar(8000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_cajero @identificador = @identificador_cajero, @cuenta = @cuenta OUTPUT;
    SET @folio = dbo.fn_texto_limpio(@folio);
    IF @folio IS NULL OR @folio = '' THROW 51009, N'Falta el folio de la receta.', 1;
    IF LEN(@folio) > 20 THROW 51009, N'El folio de la receta admite hasta 20 caracteres.', 1;
    SELECT r.folio AS folio, pr.numero_linea AS lineNumber, pr.texto_medicamento AS medicationName
    FROM dbo.receta AS r
    LEFT JOIN dbo.partida_receta AS pr ON pr.id_receta = r.id_receta
    WHERE r.folio = @folio AND r.estado = 'issued'
    ORDER BY pr.numero_linea;
END;
GO

-- Cobro atomico e idempotente de una venta de medicamentos. Interno: recibe la cuenta ya resuelta y la referencia de tiempo para poder probarlo; no se
-- concede a la aplicacion. El orden de candados y la regla "ninguna lectura de venta, linea_venta ni medicamento despues de L2" estan en el encabezado xd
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
    @vigencia_y_saldo_confirmados bit = NULL,
    @accion_documento varchar(8000) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LOCK_TIMEOUT 5000;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n int, @rc int, @id int, @id_venta int, @ref datetime2(3), @total decimal(38,2), @numero int, @folio varchar(20), @id_receta int;
    DECLARE @recurso nvarchar(255), @requiere bit, @antibiotico bit, @cant int, @num_error int;
    DECLARE @mismo bit, @v_origen varchar(10), @v_folio varchar(20), @v_reg bit, @v_vig bit, @v_accion varchar(16), @hay_verif bit = 0;
    DECLARE @m_nombre nvarchar(120), @m_precio decimal(12,2), @m_existencia int, @m_req bit, @m_anti bit, @m_activo bit;
    -- Lineas crudas del JSON, pares ya convertidos y lineas del cobro por medicamento (el ordinal conserva el orden del arreglo) xd
    DECLARE @crudo TABLE (ordinal int NOT NULL, llave nvarchar(100) COLLATE Latin1_General_BIN2 NOT NULL, tipo int NOT NULL, largo int NOT NULL, valor nvarchar(20) NULL);
    DECLARE @pares TABLE (ordinal int NOT NULL PRIMARY KEY, id_medicamento int NOT NULL, cantidad int NOT NULL);
    DECLARE @lin TABLE (id_medicamento int NOT NULL PRIMARY KEY, ordinal int NOT NULL, cantidad int NOT NULL, nombre nvarchar(120) NULL,
                        precio_unitario decimal(12,2) NULL, existencia int NULL, requiere_receta bit NULL, es_antibiotico bit NULL);
    DECLARE @nuevas TABLE (id_linea_venta int NOT NULL, id_medicamento int NOT NULL, cantidad int NOT NULL);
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
        IF CASE WHEN @id_paciente IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN @id_cliente_sin_cuenta IS NOT NULL THEN 1 ELSE 0 END
           + CASE WHEN @nombre_cliente IS NOT NULL THEN 1 ELSE 0 END <> 1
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
        -- Cada objeto lleva exactamente las llaves idMedicamento y cantidad, una vez cada una; cualquier otra llave (un servicio, una consulta) se rechaza xd
        IF (SELECT COUNT(*) FROM (SELECT ordinal FROM @crudo GROUP BY ordinal
                                  HAVING COUNT(*) = 2 AND SUM(CASE WHEN llave = N'idMedicamento' THEN 1 ELSE 0 END) = 1
                                     AND SUM(CASE WHEN llave = N'cantidad' THEN 1 ELSE 0 END) = 1) AS ok) <> @n
            THROW 51009, N'Cada línea lleva solo idMedicamento y cantidad.', 1;
        IF EXISTS (SELECT 1 FROM @crudo WHERE tipo <> 2 OR largo = 0 OR largo > 10 OR valor COLLATE Latin1_General_BIN2 LIKE N'%[^0-9]%' OR TRY_CONVERT(int, valor) IS NULL)
            THROW 51009, N'El medicamento y la cantidad deben ser números enteros.', 1;
        INSERT INTO @pares (ordinal, id_medicamento, cantidad)
        SELECT a.ordinal, TRY_CONVERT(int, a.valor), TRY_CONVERT(int, b.valor)
        FROM @crudo AS a JOIN @crudo AS b ON b.ordinal = a.ordinal AND b.llave = N'cantidad'
        WHERE a.llave = N'idMedicamento';
        IF EXISTS (SELECT 1 FROM @pares WHERE id_medicamento < 1 OR cantidad < 1) THROW 51009, N'El medicamento y la cantidad deben ser enteros positivos.', 1;
        IF EXISTS (SELECT 1 FROM @pares GROUP BY id_medicamento HAVING COUNT(*) > 1) THROW 51009, N'Un medicamento no puede repetirse en la venta.', 1;
        INSERT INTO @lin (id_medicamento, ordinal, cantidad) SELECT id_medicamento, ordinal, cantidad FROM @pares;

        SET @receta_confirmada = ISNULL(@receta_confirmada, 0);
        SET @folio_receta = NULLIF(dbo.fn_texto_limpio(@folio_receta), N'');
        IF LEN(@folio_receta) > 20 THROW 51009, N'El folio de la receta admite hasta 20 caracteres.', 1;
        IF @origen_receta IS NOT NULL AND @origen_receta COLLATE Latin1_General_BIN2 NOT IN ('hospital', 'external') THROW 51031, N'El origen de la receta no es válido.', 1;
        IF @origen_receta = 'hospital' AND @folio_receta IS NULL THROW 51031, N'Falta el folio de la receta del hospital.', 1;
        IF @origen_receta = 'external' AND @folio_receta IS NOT NULL THROW 51031, N'Una receta externa no lleva folio del hospital.', 1;
        -- Parametros anchos y comparacion binaria: un valor mas largo o con otras mayusculas no se trunca ni se acepta (revision de Codex de la PR 8) xd
        IF @accion_documento IS NOT NULL AND @accion_documento COLLATE Latin1_General_BIN2 NOT IN ('stamped_returned', 'retained') THROW 51031, N'El destino del documento no es válido.', 1;
        IF @origen_receta IS NULL AND (@folio_receta IS NOT NULL OR @registro_antibiotico_anotado IS NOT NULL OR @vigencia_y_saldo_confirmados IS NOT NULL OR @accion_documento IS NOT NULL)
            THROW 51031, N'Los datos de la verificación llegaron sin el origen de la receta.', 1;

        -- ---- Paso 2: la cuenta debe ser un cajero activo ---- xd
        IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_cajero AND cu.activo = 1 AND r.codigo = 'cashier')
            THROW 51037, N'La cuenta del cajero de la demostración no está disponible.', 1;

        -- ---- Pasos 3 y 4: transaccion y candado L1 del token ---- xd
        IF @propia = 1 BEGIN TRANSACTION;
        SET @recurso = N'venta_token_' + @token_cobro;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'El cobro está ocupado; intente de nuevo.', 1;

        -- ---- Paso 5: el token ya cobrado devuelve el recibo original o se rechaza si la venta es otra ---- xd
        SELECT @id_venta = v.id_venta FROM dbo.venta AS v WHERE v.token_cobro = @token_cobro AND v.token_cobro IS NOT NULL;
        IF @id_venta IS NOT NULL
        BEGIN
            SELECT @mismo = CASE WHEN v.id_cuenta_cajero = @id_cuenta_cajero
                                  AND ISNULL(v.id_paciente, -1) = ISNULL(@id_paciente, -1)
                                  AND ISNULL(v.id_cliente_sin_cuenta, -1) = ISNULL(@id_cliente_sin_cuenta, -1)
                                  AND ISNULL(v.nombre_cliente COLLATE Latin1_General_BIN2, N'') = ISNULL(@nombre_cliente COLLATE Latin1_General_BIN2, N'')
                                 THEN 1 ELSE 0 END
            FROM dbo.venta AS v WHERE v.id_venta = @id_venta;
            IF @mismo = 1 AND (EXISTS (SELECT lv.id_medicamento, lv.cantidad FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta
                                       EXCEPT SELECT l.id_medicamento, l.cantidad FROM @lin AS l)
                               OR EXISTS (SELECT l.id_medicamento, l.cantidad FROM @lin AS l
                                          EXCEPT SELECT lv.id_medicamento, lv.cantidad FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta))
                SET @mismo = 0;
            SELECT @hay_verif = 1, @v_origen = x.origen_receta, @v_folio = r.folio, @v_reg = x.registro_antibiotico_anotado,
                   @v_vig = x.vigencia_y_saldo_confirmados, @v_accion = x.accion_documento
            FROM dbo.verificacion_receta_venta AS x LEFT JOIN dbo.receta AS r ON r.id_receta = x.id_receta
            WHERE x.id_venta = @id_venta;
            IF @mismo = 1 AND NOT ((@hay_verif = 0 AND @origen_receta IS NULL)
                                   OR (@hay_verif = 1 AND ISNULL(@origen_receta, '') = @v_origen AND ISNULL(@folio_receta, '') = ISNULL(@v_folio, '')
                                       AND ISNULL(CAST(@registro_antibiotico_anotado AS int), -1) = ISNULL(CAST(@v_reg AS int), -1)
                                       AND ISNULL(CAST(@vigencia_y_saldo_confirmados AS int), -1) = ISNULL(CAST(@v_vig AS int), -1)
                                       AND ISNULL(@accion_documento, '') = ISNULL(@v_accion, '')))
                SET @mismo = 0;
            IF @mismo = 0 THROW 51034, N'El token de cobro ya se usó en otra venta.', 1;
            IF @propia = 1 COMMIT TRANSACTION;
            SELECT r.*, CAST(1 AS bit) AS alreadyCollected FROM dbo.vw_recibos_caja AS r WHERE r.saleId = @id_venta;
            RETURN;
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
        IF @antibiotico = 1 AND (ISNULL(@registro_antibiotico_anotado, 0) <> 1 OR ISNULL(@vigencia_y_saldo_confirmados, 0) <> 1 OR @accion_documento IS NULL)
            THROW 51031, N'La venta incluye un antibiótico: faltan las dos comprobaciones o el destino del documento.', 1;
        IF @antibiotico = 0 AND (@registro_antibiotico_anotado IS NOT NULL OR @vigencia_y_saldo_confirmados IS NOT NULL OR @accion_documento IS NOT NULL)
            THROW 51031, N'La venta no incluye antibióticos: no se aceptan datos de antibiótico.', 1;

        -- ---- Paso 9: receta del hospital ---- xd
        IF @origen_receta = 'hospital'
        BEGIN
            SELECT @id_receta = r.id_receta FROM dbo.receta AS r WHERE r.folio = @folio_receta AND r.estado = 'issued';
            IF @id_receta IS NULL THROW 51032, N'La receta del hospital no existe o no está emitida.', 1;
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

        -- ---- Paso 11: existencias, total y total mostrado, todo antes de escribir ---- xd
        IF EXISTS (SELECT 1 FROM @lin WHERE cantidad > existencia) THROW 51030, N'Existencias insuficientes para una de las líneas.', 1;
        SELECT @total = SUM(CAST(cantidad AS decimal(38,2)) * precio_unitario) FROM @lin;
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

        INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
        OUTPUT inserted.id_linea_venta, inserted.id_medicamento, inserted.cantidad INTO @nuevas (id_linea_venta, id_medicamento, cantidad)
        SELECT @id_venta, ROW_NUMBER() OVER (ORDER BY l.ordinal), l.id_medicamento, NULL, NULL, l.cantidad, l.precio_unitario FROM @lin AS l;

        IF @origen_receta IS NOT NULL
            INSERT INTO dbo.verificacion_receta_venta (id_venta, origen_receta, id_receta, id_cuenta_verifica, fecha_verificacion,
                                                       registro_antibiotico_anotado, vigencia_y_saldo_confirmados, accion_documento)
            VALUES (@id_venta, @origen_receta, @id_receta, @id_cuenta_cajero, @ref, @registro_antibiotico_anotado, @vigencia_y_saldo_confirmados, @accion_documento);

        INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
        SELECT nv.id_medicamento, 'sale', -nv.cantidad, nv.id_linea_venta, NULL, 'account', @id_cuenta_cajero, @ref FROM @nuevas AS nv;

        SELECT @id = MIN(id_medicamento) FROM @lin;
        WHILE @id IS NOT NULL
        BEGIN
            SELECT @cant = cantidad FROM @lin WHERE id_medicamento = @id;
            UPDATE dbo.medicamento SET existencia = existencia - @cant WHERE id_medicamento = @id;
            SELECT @id = MIN(id_medicamento) FROM @lin WHERE id_medicamento > @id;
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

-- Cobro de una venta de medicamentos (UI-K01, UI-K03): resuelve el cajero por su identificador institucional (D-87) y llama al procedimiento interno xd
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
    @registro_antibiotico_anotado bit = NULL,
    @vigencia_y_saldo_confirmados bit = NULL,
    @accion_documento varchar(8000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_cajero @identificador = @identificador_cajero, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_cobrar_venta_con_referencia
        @id_cuenta_cajero = @cuenta, @token_cobro = @token_cobro, @id_paciente = @id_paciente, @id_cliente_sin_cuenta = @id_cliente_sin_cuenta,
        @nombre_cliente = @nombre_cliente, @lineas = @lineas, @total_esperado = @total_esperado, @origen_receta = @origen_receta,
        @folio_receta = @folio_receta, @receta_confirmada = @receta_confirmada, @registro_antibiotico_anotado = @registro_antibiotico_anotado,
        @vigencia_y_saldo_confirmados = @vigencia_y_saldo_confirmados, @accion_documento = @accion_documento, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- 1i. Permisos (D-51): la aplicacion ejecuta los envoltorios y lee solo las vistas del cajero xd
-- ============================================================ xd

GRANT EXECUTE ON OBJECT::dbo.usp_buscar_receta_caja TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cobrar_venta TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_existencias_caja TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_busqueda_paciente_caja TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_recibos_caja TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_lineas_recibo_caja TO rol_portal_paciente;
-- Cinturon y tirantes: las ventas, sus lineas, sus verificaciones y los movimientos no se cambian ni se borran xd
DENY UPDATE, DELETE ON OBJECT::dbo.venta TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.linea_venta TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.movimiento_inventario TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.verificacion_receta_venta TO rol_portal_paciente;
GO
