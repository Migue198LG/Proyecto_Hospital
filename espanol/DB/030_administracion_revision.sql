/*
  030_administracion_revision.sql xd
  Anulaciones de venta y cola de revision del administrador (SPEC-016), expediente de un paciente para el administrador (SPEC-018) y bitacora de
  cambios del catalogo de servicios (ADM-28, SPEC-017) xd
  Se puede volver a correr: la unica tabla nueva tiene su guarda y todo lo demas se crea con CREATE OR ALTER. Sin cambios a tablas existentes xd
  Errores de negocio, bloque 51230 a 51249: 51230 solicitud de anulacion con datos faltantes o invalidos, 51231 la venta no existe, no esta finalizada o
  no es del cajero, 51232 ya hay una solicitud pendiente para la venta, 51233 la venta ya esta anulada (su ultima solicitud esta aprobada),
  51234 la solicitud no existe, 51235 la solicitud ya fue decidida, 51236 quien decide no puede ser quien solicito, 51237 decision o revision sin
  motivo o con datos invalidos, 51238 la solicitud de anulacion es un registro inmutable (no se borra ni se cambia una decidida), 51239 la incidencia
  de venta no existe, 51240 la incidencia ya fue revisada, 51242 el paciente no existe, 51244 la bitacora del catalogo es de solo insercion; los demas
  del bloque quedan sin usar. Se reusan con su significado registrado 51040 y 51041 (administrador no disponible o sin identificador, 011), 51009 y
  51037 (cajero sin identificador o no disponible, 012), 51180 y 51181 (periodo, filtro, pagina o tamano no validos, 020) xd
  Reglas: RN-17 (bitacoras y registros de solo insercion), RN-21 y D-41 (red del hospital, en el servidor), RN-62 (una venta finalizada no se edita),
  D-35 y D-42 (el administrador lee todo menos la consulta en curso y el contenido de una incompleta), D-47 (cola de revision), D-51 (la aplicacion solo
  ejecuta procedimientos), D-87 (el actor es el identificador institucional de la sesion), D-107 y D-118 (una venta aprobada solo se MARCA anulada: no
  devuelve dinero ni inventario y no se resta de nada mientras P-07 siga abierta), P-12 (abierta: la lectura de un expediente no deja bitacora) xd
  Lecturas PROVISIONALES de esta migracion (SPEC-016, SPEC-017 y SPEC-018 las listan): (1) el cajero solo solicita la anulacion de sus propias
  ventas (pregunta abierta de SPEC-016); (2) una venta cuya ultima solicitud esta aprobada no admite otra, porque la nueva pendiente seria la ultima y
  desharia la marca de anulada (propuesta de SPEC-016); tras un rechazo si se admite otra; (3) la evidencia es opcional (CAJ-13); (4) el folio ANU-AAAA-NNNNNN
  se deriva del identificador y del ano local de la solicitud, sin secuencia ni columna nuevas (CAJ-12); (5) la cola lista solo lo pendiente y las
  repeticiones de servicio personalizado no tienen cierre ni folio REV todavia (ADM-18, no construido); (6) ADM-28 se registra con disparadores sobre
  servicio y especialidad_servicio y no con una copia de los procedimientos de 011, para no pisar los cambios de otras migraciones; el actor sale del
  contexto de la conexion (CONTEXT_INFO) que fija usp_resolver_administrador, valido 10 segundos, y sin el queda nulo xd
  Cola y D-107: las incidencias "Servicio realizado sin pagar" las construye 021. Para entrar en la cola se agrega una rama UNION ALL a
  vw_admin_cola_revision con kind = 'unpaid_service' y las mismas doce columnas (referenceId, folio, createdAt, description, occurrences, status
  'pending'); usp_listar_cola_revision acepta ese tipo anadiendolo a su lista de tipos validos. Esta migracion no depende de ellas xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- 1. Bitacora de cambios del catalogo de servicios (ADM-28): tabla de solo insercion xd
-- ============================================================ xd

IF OBJECT_ID(N'dbo.bitacora_cambio_catalogo', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.bitacora_cambio_catalogo
    (
        id_bitacora_cambio_catalogo bigint IDENTITY(1,1) NOT NULL,
        entidad varchar(24) NOT NULL,
        id_entidad int NOT NULL,
        operacion varchar(10) NOT NULL,
        campo varchar(40) NOT NULL,
        valor_anterior nvarchar(400) NULL,
        valor_nuevo nvarchar(400) NULL,
        id_cuenta_actor int NULL,
        motivo nvarchar(300) NULL,
        fecha_registro datetime2(3) NOT NULL CONSTRAINT df_bitacora_cambio_catalogo_fecha_registro DEFAULT SYSUTCDATETIME(),
        CONSTRAINT pk_bitacora_cambio_catalogo PRIMARY KEY (id_bitacora_cambio_catalogo),
        CONSTRAINT fk_bitacora_cambio_catalogo_id_cuenta_actor FOREIGN KEY (id_cuenta_actor) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
        CONSTRAINT ck_bitacora_cambio_catalogo_entidad_valida CHECK (entidad IN ('service')),
        CONSTRAINT ck_bitacora_cambio_catalogo_operacion_valida CHECK (operacion IN ('insert', 'update'))
    );
    CREATE NONCLUSTERED INDEX ix_bitacora_cambio_catalogo_entidad ON dbo.bitacora_cambio_catalogo (entidad, id_entidad, fecha_registro);
END;
GO

-- RN-17: la bitacora solo admite inserciones xd
CREATE OR ALTER TRIGGER dbo.trg_bitacora_cambio_catalogo_solo_insercion ON dbo.bitacora_cambio_catalogo AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51244, N'La bitácora de cambios del catálogo es de solo inserción.', 1;
END;
GO

-- El actor del cambio: la cuenta que fijo usp_resolver_administrador en el contexto de la conexion (CONTEXT_INFO: 4 bytes de marca, la cuenta y los segundos desde
-- 2000-01-01), solo si la marca tiene menos de 10 segundos (las escrituras de un procedimiento ocurren en milisegundos tras llamar al resolvedor); si no, nulo. No se usa sp_set_session_context porque, al ser un procedimiento extendido, impide que
-- SQL Server describa el resultado de todo procedimiento que llame al resolvedor xd
CREATE OR ALTER FUNCTION dbo.fn_actor_cambio_catalogo ()
RETURNS int
AS
BEGIN
    DECLARE @c varbinary(128) = CONTEXT_INFO();
    IF @c IS NULL OR SUBSTRING(@c, 1, 4) <> 0x41444D32 RETURN NULL;
    DECLARE @segundos bigint = CAST(SUBSTRING(@c, 9, 8) AS bigint);
    IF DATEDIFF_BIG(second, '2000-01-01', SYSUTCDATETIME()) - @segundos NOT BETWEEN 0 AND 10 RETURN NULL;
    RETURN CAST(SUBSTRING(@c, 5, 4) AS int);
END;
GO

-- Misma firma, mensajes y orden de comprobaciones que en 011; agrega la marca del actor para ADM-28. Se llama al inicio de cada procedimiento del
-- administrador, antes de escribir, asi que la marca siempre es de la llamada en curso xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_administrador
    @identificador varchar(20),
    @cuenta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador IS NULL THROW 51041, N'Falta el identificador del administrador.', 1;
    SET @cuenta = dbo.fn_cuenta_administrador(@identificador);
    IF @cuenta IS NULL THROW 51040, N'La cuenta no está autorizada para cambiar los catálogos.', 1;
    DECLARE @contexto varbinary(128) = 0x41444D32 + CAST(@cuenta AS binary(4)) + CAST(DATEDIFF_BIG(second, '2000-01-01', SYSUTCDATETIME()) AS binary(8));
    SET CONTEXT_INFO @contexto;
END;
GO

-- Alta o cambio de un servicio: una fila por campo (en el alta, todos con su valor nuevo; en el cambio, solo los que difieren). Las existencias de
-- medicamentos y los demas catalogos no se registran aqui xd
CREATE OR ALTER TRIGGER dbo.trg_servicio_bitacora_catalogo ON dbo.servicio AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor int = dbo.fn_actor_cambio_catalogo();
    INSERT INTO dbo.bitacora_cambio_catalogo (entidad, id_entidad, operacion, campo, valor_anterior, valor_nuevo, id_cuenta_actor)
    SELECT 'service', i.id_servicio, CASE WHEN d.id_servicio IS NULL THEN 'insert' ELSE 'update' END, c.campo, c.anterior, c.nuevo, @actor
    FROM inserted AS i
    LEFT JOIN deleted AS d ON d.id_servicio = i.id_servicio
    CROSS APPLY (VALUES
        ('name', CAST(d.nombre AS nvarchar(400)), CAST(i.nombre AS nvarchar(400))),
        ('price', CONVERT(nvarchar(400), d.precio), CONVERT(nvarchar(400), i.precio)),
        ('scope', CAST(d.ambito AS nvarchar(400)), CAST(i.ambito AS nvarchar(400))),
        ('description', CAST(d.descripcion AS nvarchar(400)), CAST(i.descripcion AS nvarchar(400))),
        ('bookable_online', CONVERT(nvarchar(400), d.reservable_en_linea), CONVERT(nvarchar(400), i.reservable_en_linea)),
        ('requires_prescription', CONVERT(nvarchar(400), d.requiere_receta), CONVERT(nvarchar(400), i.requiere_receta)),
        ('is_custom', CONVERT(nvarchar(400), d.es_personalizado), CONVERT(nvarchar(400), i.es_personalizado)),
        ('active', CONVERT(nvarchar(400), d.activo), CONVERT(nvarchar(400), i.activo)),
        -- La bandera «Se paga antes de realizarse» de D-94 (columna de 019); la agrega el integrador al fusionar con servicios xd
        ('payment_before_fulfillment', CONVERT(nvarchar(400), d.se_paga_antes), CONVERT(nvarchar(400), i.se_paga_antes))
    ) AS c (campo, anterior, nuevo)
    WHERE d.id_servicio IS NULL
       OR ISNULL(c.anterior, N'') COLLATE Latin1_General_BIN2 <> ISNULL(c.nuevo, N'') COLLATE Latin1_General_BIN2
       OR (c.anterior IS NULL AND c.nuevo IS NOT NULL) OR (c.anterior IS NOT NULL AND c.nuevo IS NULL);
END;
GO

-- Ligas de un servicio con sus especialidades: una liga nueva o una liga que se vuelve a ligar (fecha_retiro vuelve a nulo) llevan el codigo de la
-- especialidad como valor nuevo; una liga que se retira lo lleva como valor anterior. Un cambio de activo sin retiro no se registra: sigue al estado del servicio, que ya queda en su propia fila xd
CREATE OR ALTER TRIGGER dbo.trg_especialidad_servicio_bitacora_catalogo ON dbo.especialidad_servicio AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actor int = dbo.fn_actor_cambio_catalogo();
    INSERT INTO dbo.bitacora_cambio_catalogo (entidad, id_entidad, operacion, campo, valor_anterior, valor_nuevo, id_cuenta_actor)
    SELECT 'service', i.id_servicio, CASE WHEN d.id_especialidad_servicio IS NULL THEN 'insert' ELSE 'update' END, 'specialty_link',
           CASE WHEN d.id_especialidad_servicio IS NULL OR i.fecha_retiro IS NULL THEN NULL ELSE CAST(e.codigo_institucional AS nvarchar(400)) END,
           CASE WHEN d.id_especialidad_servicio IS NULL OR i.fecha_retiro IS NULL THEN CAST(e.codigo_institucional AS nvarchar(400)) ELSE NULL END,
           @actor
    FROM inserted AS i
    JOIN dbo.especialidad AS e ON e.id_especialidad = i.id_especialidad
    LEFT JOIN deleted AS d ON d.id_especialidad_servicio = i.id_especialidad_servicio
    WHERE d.id_especialidad_servicio IS NULL
       OR (d.fecha_retiro IS NULL AND i.fecha_retiro IS NOT NULL)
       OR (d.fecha_retiro IS NOT NULL AND i.fecha_retiro IS NULL);
END;
GO

-- Lectura paginada: periodo local con los dos extremos incluidos, servicio opcional, lo mas reciente primero; el total sale en @total xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_bitacora_catalogo
    @identificador_administrador varchar(20),
    @desde date = NULL,
    @hasta date = NULL,
    @id_servicio int = NULL,
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @desde_utc datetime2(3), @hasta_utc datetime2(3);
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_validar_filtros_lectura @desde = @desde, @hasta = @hasta, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    IF @id_servicio IS NOT NULL AND @id_servicio < 1 THROW 51181, N'El identificador del servicio no es válido.', 1;
    SELECT @total = COUNT(*) FROM dbo.bitacora_cambio_catalogo AS b
    WHERE (@desde_utc IS NULL OR b.fecha_registro >= @desde_utc) AND (@hasta_utc IS NULL OR b.fecha_registro < @hasta_utc)
      AND (@id_servicio IS NULL OR (b.entidad = 'service' AND b.id_entidad = @id_servicio));
    SELECT b.id_bitacora_cambio_catalogo AS logId, b.fecha_registro AS loggedAt, b.entidad AS entity, b.id_entidad AS entityId,
           sv.nombre AS entityName, b.operacion AS operation, b.campo AS field, b.valor_anterior AS previousValue, b.valor_nuevo AS newValue,
           ISNULL(CAST(cu.identificador_institucional AS nvarchar(60)), N'Sin actor (cambio fuera de la aplicación)') AS actor, b.motivo AS reason
    FROM dbo.bitacora_cambio_catalogo AS b
    LEFT JOIN dbo.servicio AS sv ON b.entidad = 'service' AND sv.id_servicio = b.id_entidad
    LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = b.id_cuenta_actor
    WHERE (@desde_utc IS NULL OR b.fecha_registro >= @desde_utc) AND (@hasta_utc IS NULL OR b.fecha_registro < @hasta_utc)
      AND (@id_servicio IS NULL OR (b.entidad = 'service' AND b.id_entidad = @id_servicio))
    ORDER BY b.fecha_registro DESC, b.id_bitacora_cambio_catalogo DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- ============================================================ xd
-- 2. Solicitudes de anulacion de venta (SPEC-016): registro que se decide una vez y no se borra xd
-- ============================================================ xd

-- RN-17: una solicitud no se borra; una pendiente solo pasa a aprobada o rechazada (con quien decide, cuando y el motivo) sin tocar sus demas columnas,
-- y una decidida no cambia mas xd
CREATE OR ALTER TRIGGER dbo.trg_solicitud_anulacion_venta_inmutable ON dbo.solicitud_anulacion_venta AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted AS d WHERE NOT EXISTS (SELECT 1 FROM inserted AS i WHERE i.id_solicitud_anulacion_venta = d.id_solicitud_anulacion_venta))
        THROW 51238, N'Una solicitud de anulación no se puede borrar.', 1;
    IF EXISTS (SELECT 1 FROM deleted AS d JOIN inserted AS i ON i.id_solicitud_anulacion_venta = d.id_solicitud_anulacion_venta
               WHERE d.estado <> 'pending' OR i.estado = 'pending'
                  OR d.id_venta <> i.id_venta OR d.id_cuenta_solicita <> i.id_cuenta_solicita OR d.fecha_solicitud <> i.fecha_solicitud
                  OR d.motivo COLLATE Latin1_General_BIN2 <> i.motivo COLLATE Latin1_General_BIN2
                  OR ISNULL(d.referencia_evidencia, N'') COLLATE Latin1_General_BIN2 <> ISNULL(i.referencia_evidencia, N'') COLLATE Latin1_General_BIN2)
        THROW 51238, N'Una solicitud de anulación decidida no se cambia; una pendiente solo se aprueba o se rechaza.', 1;
END;
GO

-- Folio ANU-AAAA-NNNNNN: ano local de la solicitud e identificador con seis cifras (CAJ-12; lectura provisional: derivado, sin columna) xd
CREATE OR ALTER FUNCTION dbo.fn_folio_anulacion (@id int, @fecha_solicitud datetime2(3))
RETURNS varchar(20)
AS
BEGIN
    RETURN CONCAT('ANU-', YEAR(dbo.fn_hora_local(@fecha_solicitud)), '-', CASE WHEN @id > 999999 THEN CAST(@id AS varchar(10)) ELSE RIGHT(CONCAT('000000', @id), 6) END);
END;
GO

-- El cajero solicita la anulacion de UNA de sus ventas finalizadas, con motivo (y evidencia opcional). No toca venta, lineas, existencias ni
-- movimientos (P-07 abierta). Lecturas provisionales: solo ventas propias; una venta ya anulada no admite otra solicitud xd
CREATE OR ALTER PROCEDURE dbo.usp_solicitar_anulacion_venta
    @identificador_cajero varchar(20),
    @folio_venta varchar(8000),
    @motivo nvarchar(4000),
    @referencia_evidencia nvarchar(4000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id_venta int, @cajero_venta int, @ultimo varchar(10), @id int, @fecha datetime2(3) = SYSUTCDATETIME();
    BEGIN TRY
        EXEC dbo.usp_resolver_cajero @identificador = @identificador_cajero, @cuenta = @cuenta OUTPUT;
        SET @motivo = dbo.fn_texto_limpio(@motivo);
        SET @referencia_evidencia = NULLIF(dbo.fn_texto_limpio(@referencia_evidencia), N'');
        IF @motivo IS NULL OR @motivo = N'' THROW 51230, N'Indique el motivo de la anulación.', 1;
        IF LEN(@motivo) > 300 THROW 51230, N'El motivo admite hasta 300 caracteres.', 1;
        IF LEN(@referencia_evidencia) > 300 THROW 51230, N'La referencia de la evidencia admite hasta 300 caracteres.', 1;
        IF @folio_venta IS NULL OR @folio_venta COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'
            THROW 51230, N'El folio de la venta no tiene el formato VTA-AAAA-NNNNNN.', 1;
        BEGIN TRANSACTION;
        -- El candado de la venta serializa las solicitudes de una misma venta; una venta ajena o no finalizada se responde igual que una inexistente xd
        SELECT @id_venta = v.id_venta, @cajero_venta = v.id_cuenta_cajero
        FROM dbo.venta AS v WITH (UPDLOCK, HOLDLOCK)
        WHERE v.folio_recibo = @folio_venta AND v.estado = 'finalized';
        IF @id_venta IS NULL OR @cajero_venta <> @cuenta THROW 51231, N'La venta no existe, no está finalizada o no es del cajero.', 1;
        SELECT TOP (1) @ultimo = s.estado FROM dbo.solicitud_anulacion_venta AS s
        WHERE s.id_venta = @id_venta ORDER BY s.fecha_solicitud DESC, s.id_solicitud_anulacion_venta DESC;
        IF @ultimo = 'pending' THROW 51232, N'La venta ya tiene una solicitud de anulación pendiente.', 1;
        IF @ultimo = 'approved' THROW 51233, N'La venta ya está anulada.', 1;
        INSERT INTO dbo.solicitud_anulacion_venta (id_venta, id_cuenta_solicita, fecha_solicitud, motivo, referencia_evidencia, estado)
        VALUES (@id_venta, @cuenta, @fecha, @motivo, @referencia_evidencia, 'pending');
        SET @id = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
        SELECT @id AS requestId, dbo.fn_folio_anulacion(@id, @fecha) AS folio, @folio_venta AS saleFolio, CAST('pending' AS varchar(10)) AS [status],
               @fecha AS requestedAt;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Dos solicitudes simultaneas: la que pierde la carrera del indice unico de pendientes recibe el mismo error que la duplicada xd
        IF ERROR_NUMBER() IN (2601, 2627) AND ERROR_MESSAGE() LIKE N'%uq_solicitud_anulacion_venta_pendiente%'
            THROW 51232, N'La venta ya tiene una solicitud de anulación pendiente.', 1;
        THROW;
    END CATCH;
END;
GO

-- Decision del administrador, una sola vez y siempre con motivo. Aprobar solo marca la venta anulada (D-118: fn_venta_anulada la lee de la ultima
-- solicitud); no devuelve dinero ni inventario ni resta nada (P-07 abierta). La solicitud se identifica por su folio ANU xd
CREATE OR ALTER PROCEDURE dbo.usp_decidir_anulacion_venta
    @identificador_administrador varchar(20),
    @folio_anulacion varchar(8000),
    @decision varchar(8000),
    @motivo nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id int, @estado varchar(10), @solicita int, @fecha_sol datetime2(3), @id_venta int, @ahora datetime2(3), @folio_venta varchar(20);
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @decision IS NULL OR @decision COLLATE Latin1_General_BIN2 NOT IN ('approved', 'rejected') THROW 51237, N'La decisión debe ser aprobar o rechazar.', 1;
        SET @motivo = dbo.fn_texto_limpio(@motivo);
        IF @motivo IS NULL OR @motivo = N'' THROW 51237, N'Indique el motivo de la decisión.', 1;
        IF LEN(@motivo) > 500 THROW 51237, N'El motivo admite hasta 500 caracteres.', 1;
        -- El identificador sale de TODOS los digitos despues del ano (seis o mas), no de los ultimos seis, y el folio recalculado debe coincidir xd
        IF @folio_anulacion IS NULL OR LEN(@folio_anulacion) > 19 OR @folio_anulacion COLLATE Latin1_General_BIN2 NOT LIKE 'ANU-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]%'
           OR SUBSTRING(@folio_anulacion, 10, 20) LIKE '%[^0-9]%'
            THROW 51234, N'La solicitud de anulación no existe.', 1;
        DECLARE @id_grande bigint = TRY_CAST(SUBSTRING(@folio_anulacion, 10, 20) AS bigint);
        IF @id_grande IS NULL OR @id_grande > 2147483647 THROW 51234, N'La solicitud de anulación no existe.', 1;
        SET @id = CAST(@id_grande AS int);
        BEGIN TRANSACTION;
        SELECT @estado = s.estado, @solicita = s.id_cuenta_solicita, @fecha_sol = s.fecha_solicitud, @id_venta = s.id_venta
        FROM dbo.solicitud_anulacion_venta AS s WITH (UPDLOCK, HOLDLOCK)
        WHERE s.id_solicitud_anulacion_venta = @id;
        IF @estado IS NULL OR dbo.fn_folio_anulacion(@id, @fecha_sol) <> @folio_anulacion COLLATE Latin1_General_BIN2
            THROW 51234, N'La solicitud de anulación no existe.', 1;
        IF @estado <> 'pending' THROW 51235, N'La solicitud ya fue decidida.', 1;
        IF @solicita = @cuenta THROW 51236, N'Quien solicitó la anulación no puede decidirla.', 1;
        SET @ahora = SYSUTCDATETIME();
        IF @ahora < @fecha_sol SET @ahora = @fecha_sol;
        UPDATE dbo.solicitud_anulacion_venta
        SET estado = @decision, id_cuenta_decide = @cuenta, fecha_decision = @ahora, nota_decision = @motivo
        WHERE id_solicitud_anulacion_venta = @id AND estado = 'pending';
        IF @@ROWCOUNT <> 1 THROW 51235, N'La solicitud ya fue decidida.', 1;
        COMMIT TRANSACTION;
        SELECT @folio_venta = v.folio_recibo FROM dbo.venta AS v WHERE v.id_venta = @id_venta;
        SELECT @id AS requestId, @folio_anulacion AS folio, @folio_venta AS saleFolio, @decision AS [status], @ahora AS decidedAt, @motivo AS decisionReason,
               dbo.fn_venta_anulada(@id_venta) AS saleVoided;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Solicitudes propias del cajero (UI-K04, CA-10): solo las que el creo, lo mas reciente primero; el total sale en @total xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_anulaciones_caja
    @identificador_cajero varchar(20),
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @desde_utc datetime2(3), @hasta_utc datetime2(3), @sin date = NULL;
    EXEC dbo.usp_resolver_cajero @identificador = @identificador_cajero, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_validar_filtros_lectura @desde = @sin, @hasta = @sin, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    SELECT @total = COUNT(*) FROM dbo.solicitud_anulacion_venta AS s WHERE s.id_cuenta_solicita = @cuenta;
    SELECT s.id_solicitud_anulacion_venta AS requestId, dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) AS folio,
           v.folio_recibo AS saleFolio, v.monto_total AS saleTotal, s.fecha_solicitud AS requestedAt, s.motivo AS reason,
           s.referencia_evidencia AS evidence, s.estado AS [status], s.fecha_decision AS decidedAt, s.nota_decision AS decisionReason
    FROM dbo.solicitud_anulacion_venta AS s
    JOIN dbo.venta AS v ON v.id_venta = s.id_venta
    WHERE s.id_cuenta_solicita = @cuenta
    ORDER BY s.fecha_solicitud DESC, s.id_solicitud_anulacion_venta DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- ============================================================ xd
-- 3. Cola de revision del administrador (SPEC-016, D-47): solo lo pendiente xd
-- ============================================================ xd

-- Una sola vista alimenta la lista y el conteo del inicio (CA-12). Las dos primeras ramas leen las tablas; la tercera reutiliza el umbral de repeticion
-- de vw_revision_administrador (004). vw_revision_administrador no cambia: la sigue leyendo GET /api/staff/admin-review xd
CREATE OR ALTER VIEW dbo.vw_admin_cola_revision
AS
SELECT CAST('void_request' AS varchar(24)) AS kind, N'Anulación de venta' AS kindLabel, s.id_solicitud_anulacion_venta AS referenceId,
       dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) AS folio, s.fecha_solicitud AS createdAt,
       CAST(s.motivo AS nvarchar(500)) AS description, 1 AS occurrences, CAST('pending' AS varchar(10)) AS [status],
       v.folio_recibo AS saleFolio, v.monto_total AS saleTotal, cu.identificador_institucional AS requester, s.referencia_evidencia AS evidence
FROM dbo.solicitud_anulacion_venta AS s
JOIN dbo.venta AS v ON v.id_venta = s.id_venta
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_solicita
WHERE s.estado = 'pending'
UNION ALL
SELECT 'sale_incident', N'Incidencia de venta', i.id_incidencia_venta, CAST(NULL AS varchar(20)), i.fecha_reporte, i.descripcion, 1, 'open',
       v.folio_recibo, v.monto_total, cu.identificador_institucional, CAST(NULL AS nvarchar(300))
FROM dbo.incidencia_venta AS i
JOIN dbo.venta AS v ON v.id_venta = i.id_venta
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = i.id_cuenta_reporta
WHERE i.estado_revision = 'open'
UNION ALL
SELECT 'custom_service_repeat', N'Servicio personalizado repetido', r.id_referencia, CAST(NULL AS varchar(20)), r.fecha, r.descripcion, r.ocurrencias, 'repeated',
       CAST(NULL AS varchar(20)), CAST(NULL AS decimal(12,2)), CAST(NULL AS varchar(20)), CAST(NULL AS nvarchar(300))
FROM dbo.vw_revision_administrador AS r
WHERE r.tipo_revision = N'Servicio personalizado repetido';
GO

-- La cola (UI-A08) y su conteo (UI-A01, en @total): lo pendiente de todos los tipos o de uno, lo mas reciente primero xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_cola_revision
    @identificador_administrador varchar(20),
    @tipo varchar(8000) = NULL,
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @desde_utc datetime2(3), @hasta_utc datetime2(3), @sin date = NULL;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_validar_filtros_lectura @desde = @sin, @hasta = @sin, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    IF @tipo IS NOT NULL AND @tipo COLLATE Latin1_General_BIN2 NOT IN ('void_request', 'sale_incident', 'custom_service_repeat')
        THROW 51181, N'El tipo de la cola de revisión no es válido.', 1;
    SELECT @total = COUNT(*) FROM dbo.vw_admin_cola_revision AS q WHERE @tipo IS NULL OR q.kind = @tipo;
    SELECT q.kind, q.kindLabel, q.referenceId, q.folio, q.createdAt, q.description, q.occurrences, q.[status], q.saleFolio, q.saleTotal, q.requester, q.evidence
    FROM dbo.vw_admin_cola_revision AS q
    WHERE @tipo IS NULL OR q.kind = @tipo
    ORDER BY q.createdAt DESC, q.kind, q.referenceId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO


-- Revision de una incidencia de venta abierta (ADM-19): motivo obligatorio, la deja "reviewed" con quien la reviso y cuando; se hace una sola vez xd
CREATE OR ALTER PROCEDURE dbo.usp_revisar_incidencia_venta
    @identificador_administrador varchar(20),
    @id_incidencia int,
    @motivo nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @estado varchar(12), @fecha_reporte datetime2(3), @ahora datetime2(3);
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        SET @motivo = dbo.fn_texto_limpio(@motivo);
        IF @motivo IS NULL OR @motivo = N'' THROW 51237, N'Indique el motivo de la revisión.', 1;
        IF LEN(@motivo) > 500 THROW 51237, N'El motivo admite hasta 500 caracteres.', 1;
        IF @id_incidencia IS NULL OR @id_incidencia < 1 THROW 51239, N'La incidencia de venta no existe.', 1;
        BEGIN TRANSACTION;
        SELECT @estado = i.estado_revision, @fecha_reporte = i.fecha_reporte FROM dbo.incidencia_venta AS i WITH (UPDLOCK, HOLDLOCK)
        WHERE i.id_incidencia_venta = @id_incidencia;
        IF @estado IS NULL THROW 51239, N'La incidencia de venta no existe.', 1;
        IF @estado <> 'open' THROW 51240, N'La incidencia ya fue revisada.', 1;
        SET @ahora = SYSUTCDATETIME();
        IF @ahora < @fecha_reporte SET @ahora = @fecha_reporte;
        UPDATE dbo.incidencia_venta
        SET estado_revision = 'reviewed', id_cuenta_revisa = @cuenta, fecha_revision = @ahora, resultado_revision = @motivo
        WHERE id_incidencia_venta = @id_incidencia AND estado_revision = 'open';
        IF @@ROWCOUNT <> 1 THROW 51240, N'La incidencia ya fue revisada.', 1;
        COMMIT TRANSACTION;
        SELECT @id_incidencia AS incidentId, CAST('reviewed' AS varchar(12)) AS [status], @ahora AS reviewedAt, @motivo AS reviewReason;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ============================================================ xd
-- 4. Expediente de un paciente para el administrador (SPEC-018, UI-A09; D-35, D-42) xd
-- ============================================================ xd

-- Ocho conjuntos de resultados (con @conjunto = 1 a 8 sale solo uno, para las pruebas), siempre en este orden: (1) encabezado, (2) datos de salud con su fuente, (3) citas, (4) recetas emitidas,
-- (5) lineas de las recetas emitidas, (6) servicios, (7) pagos y reembolsos, (8) ventas. D-42: de una consulta en curso solo sale la cita con el texto
-- fijo "Consulta en curso — visible solo para el médico asignado"; de una incompleta solo sus datos de caso, sin motivo ni contenido; de una receta que no esta
-- emitida no sale ninguna columna ni partida. P-12 abierta: la lectura no deja bitacora. Un paciente que no existe es 51242 xd
CREATE OR ALTER PROCEDURE dbo.usp_expediente_paciente
    @identificador_administrador varchar(20),
    @id_paciente int,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @ref datetime2(3) = SYSUTCDATETIME(), @cuenta_paciente int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    IF @id_paciente IS NULL OR @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    IF @conjunto IS NOT NULL AND @conjunto NOT BETWEEN 1 AND 8 THROW 51181, N'El conjunto del expediente va de 1 a 8.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente) THROW 51242, N'El paciente no existe.', 1;
    SELECT @cuenta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;

    -- (1) encabezado xd
    IF @conjunto IS NULL OR @conjunto = 1
    SELECT p.id_paciente AS patientId,
           CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS fullName,
           p.fecha_nacimiento AS birthDate, dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) AS age,
           p.genero AS gender, p.correo_contacto AS email, p.telefono AS phone, em.tipo_sangre AS bloodType,
           CAST(CASE WHEN p.id_cuenta_usuario IS NOT NULL THEN 1 ELSE 0 END AS bit) AS hasAccount,
           CAST(p.activo AS bit) AS active
    FROM dbo.paciente AS p
    LEFT JOIN dbo.expediente_medico AS em ON em.id_paciente = p.id_paciente
    WHERE p.id_paciente = @id_paciente;

    -- (2) alergias, padecimientos y mediciones, cada uno con su fuente y fecha (D-61): lo mas reciente primero xd
    IF @conjunto IS NULL OR @conjunto = 2
    SELECT h.kind, h.description, h.source, h.recordedAt, h.active
    FROM (SELECT CAST('allergy' AS varchar(12)) AS kind, a.descripcion AS description,
                 CASE WHEN a.origen = 'clinician' THEN N'Registrado por el médico en consulta'
                      WHEN a.id_cuenta_reporta = @cuenta_paciente THEN N'Reportado por el paciente' ELSE N'Reportado por el tutor' END AS source,
                 a.fecha_registro AS recordedAt, CAST(a.activo AS bit) AS active
          FROM dbo.alergia_paciente AS a JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = a.id_expediente_medico
          WHERE em.id_paciente = @id_paciente
          UNION ALL
          SELECT 'condition', c.descripcion, N'Registrado por el médico en consulta', c.fecha_registro, CAST(c.activo AS bit)
          FROM dbo.padecimiento_paciente AS c JOIN dbo.expediente_medico AS em ON em.id_expediente_medico = c.id_expediente_medico
          WHERE em.id_paciente = @id_paciente
          UNION ALL
          SELECT 'measurement', CONCAT(CASE WHEN r.estatura_cm IS NULL THEN N'' ELSE CONCAT(N'Estatura ', CONVERT(nvarchar(10), r.estatura_cm), N' cm') END,
                                       CASE WHEN r.estatura_cm IS NOT NULL AND r.peso_kg IS NOT NULL THEN N', ' ELSE N'' END,
                                       CASE WHEN r.peso_kg IS NULL THEN N'' ELSE CONCAT(N'Peso ', CONVERT(nvarchar(10), r.peso_kg), N' kg') END),
                 CASE WHEN r.id_cuenta_reporta = @cuenta_paciente THEN N'Reportado por el paciente' ELSE N'Reportado por el tutor' END,
                 r.fecha_reporte, CAST(1 AS bit)
          FROM dbo.registro_salud_autorreportado AS r WHERE r.id_paciente = @id_paciente) AS h
    ORDER BY h.recordedAt DESC, h.kind;

    -- (3) citas con su estado efectivo (D-91) y el estado de la consulta sin contenido clinico xd
    IF @conjunto IS NULL OR @conjunto = 3
    SELECT c.id_cita AS appointmentId, c.folio, c.fecha_inicio AS startAt, dbo.fn_nombre_doctor(c.id_doctor) AS doctor, e.nombre AS specialty,
           ec.nombre AS [status], CAST(ef.id_estado AS int) AS statusCode, c.precio AS price, x.consultationState,
           CASE WHEN x.consultationState = 'in_progress' THEN N'Consulta en curso — visible solo para el médico asignado' END AS consultationNote,
           CASE WHEN x.consultationState = 'issued' THEN rc.folio END AS prescriptionFolio,
           CASE WHEN x.consultationState = 'incomplete' THEN cs.tipo_declara END AS caseDeclaredBy,
           CASE WHEN x.consultationState = 'incomplete' THEN cs.atencion_brindada END AS careProvided,
           CASE WHEN x.consultationState = 'incomplete' THEN cs.eleccion_paciente END AS patientChoice,
           CASE WHEN x.consultationState = 'incomplete' THEN cs.estado_caso END AS caseState
    FROM dbo.cita AS c
    JOIN dbo.especialidad AS e ON e.id_especialidad = c.id_especialidad
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    OUTER APPLY (SELECT TOP (1) r.estado, r.folio FROM dbo.receta AS r WHERE r.id_cita = c.id_cita ORDER BY r.id_receta DESC) AS rc
    OUTER APPLY (SELECT TOP (1) k.tipo_declara, k.atencion_brindada, k.eleccion_paciente, k.estado_caso FROM dbo.caso_seguimiento_consulta AS k
                 WHERE k.id_cita = c.id_cita ORDER BY k.id_caso_seguimiento_consulta DESC) AS cs
    CROSS APPLY (SELECT CAST(CASE WHEN rc.estado = 'in_progress' THEN 'in_progress'
                                  WHEN rc.estado = 'issued' THEN 'issued'
                                  WHEN rc.estado = 'incomplete' OR cs.tipo_declara IS NOT NULL THEN 'incomplete' END AS varchar(12)) AS consultationState) AS x
    WHERE c.id_paciente = @id_paciente
    ORDER BY c.fecha_inicio DESC, c.id_cita DESC;

    -- (4) recetas emitidas: nunca una en curso ni una incompleta xd
    IF @conjunto IS NULL OR @conjunto = 4
    SELECT r.id_receta AS prescriptionId, r.folio, c.folio AS appointmentFolio, r.fecha_emision AS issuedAt, r.nombre_doctor_congelado AS doctor,
           r.peso_kg AS weightKg, r.estatura_cm AS heightCm, r.hallazgos AS findings, r.diagnostico AS diagnosis, r.tratamiento AS treatment,
           r.duracion_tratamiento AS treatmentDuration, r.observaciones AS notes
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    WHERE c.id_paciente = @id_paciente AND r.estado = 'issued'
    ORDER BY r.fecha_emision DESC, r.id_receta DESC;

    -- (5) lineas de esas recetas: medicamentos y servicios indicados xd
    IF @conjunto IS NULL OR @conjunto = 5
    SELECT l.prescriptionFolio, l.kind, l.lineNumber, l.itemText, l.instructions
    FROM (SELECT r.folio AS prescriptionFolio, CAST('medication' AS varchar(12)) AS kind, pr.numero_linea AS lineNumber, pr.texto_medicamento AS itemText,
                 pr.instrucciones AS instructions, r.id_receta AS rid
          FROM dbo.partida_receta AS pr JOIN dbo.receta AS r ON r.id_receta = pr.id_receta JOIN dbo.cita AS c ON c.id_cita = r.id_cita
          WHERE c.id_paciente = @id_paciente AND r.estado = 'issued'
          UNION ALL
          SELECT r.folio, 'service', ps.numero_linea, ps.texto_servicio, ps.indicacion, r.id_receta
          FROM dbo.partida_servicio_receta AS ps JOIN dbo.receta AS r ON r.id_receta = ps.id_receta JOIN dbo.cita AS c ON c.id_cita = r.id_cita
          WHERE c.id_paciente = @id_paciente AND r.estado = 'issued') AS l
    ORDER BY l.rid DESC, l.kind, l.lineNumber;

    -- (6) servicios comprados, con el resumen del resultado si ya hay uno xd
    IF @conjunto IS NULL OR @conjunto = 6
    SELECT rs.folio AS reservationFolio, ss.id_solicitud_servicio AS serviceRequestId, ss.nombre_servicio_congelado AS serviceName,
           ss.nombre_laboratorio_congelado AS laboratory, ss.precio_unitario AS unitPrice, ss.cantidad AS quantity, ss.fecha_inicio_programado AS scheduledAt,
           ss.estado_cumplimiento AS fulfillment, res.resumen_resultado AS resultSummary
    FROM dbo.reserva_servicio AS rs
    JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = rs.id_reserva_servicio
    OUTER APPLY (SELECT TOP (1) r.resumen_resultado FROM dbo.resultado_servicio AS r WHERE r.id_solicitud_servicio = ss.id_solicitud_servicio
                 ORDER BY r.id_resultado_servicio DESC) AS res
    WHERE rs.id_paciente = @id_paciente
    ORDER BY ss.fecha_inicio_programado DESC, ss.id_solicitud_servicio DESC;

    -- (7) pagos en linea de consultas y de servicios, y reembolsos de consultas xd
    IF @conjunto IS NULL OR @conjunto = 7
    SELECT m.kind, m.reference, m.amount, m.occurredAt, m.[status]
    FROM (SELECT CAST('consultation_payment' AS varchar(24)) AS kind, c.folio AS reference, p.monto AS amount, p.fecha_pago_proveedor AS occurredAt,
                 CAST('paid' AS varchar(12)) AS [status]
          FROM dbo.pago_en_linea AS p JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = p.id_linea_captura JOIN dbo.cita AS c ON c.id_cita = lc.id_cita
          WHERE c.id_paciente = @id_paciente
          UNION ALL
          SELECT 'service_payment', rs.folio, p.monto, p.fecha_pago_proveedor, 'paid'
          FROM dbo.pago_en_linea AS p JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = p.id_reserva_servicio
          WHERE rs.id_paciente = @id_paciente
          UNION ALL
          SELECT 'refund', c.folio, sr.monto, ISNULL(sr.fecha_ejecucion, sr.fecha_solicitud), sr.estado
          FROM dbo.solicitud_reembolso AS sr JOIN dbo.cita AS c ON c.id_cita = sr.id_cita
          WHERE c.id_paciente = @id_paciente) AS m
    ORDER BY m.occurredAt DESC, m.kind;

    -- (8) ventas finalizadas; una anulada aprobada se marca y su total no se resta (D-118) xd
    IF @conjunto IS NULL OR @conjunto = 8
    SELECT v.folio_recibo AS folio, v.fecha_finalizacion AS soldAt, cj.identificador_institucional AS cashierId, v.monto_total AS total,
           dbo.fn_venta_anulada(v.id_venta) AS voided
    FROM dbo.venta AS v JOIN dbo.cuenta_usuario AS cj ON cj.id_cuenta_usuario = v.id_cuenta_cajero
    WHERE v.id_paciente = @id_paciente AND v.estado = 'finalized'
    ORDER BY v.fecha_finalizacion DESC, v.id_venta DESC;
END;
GO

-- ============================================================ xd
-- 5. Permisos (D-51): la aplicacion solo ejecuta procedimientos; ni las tablas ni la vista de la cola se leen directo xd
-- ============================================================ xd

GRANT EXECUTE ON OBJECT::dbo.usp_solicitar_anulacion_venta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_anulaciones_caja TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_decidir_anulacion_venta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_cola_revision TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_revisar_incidencia_venta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_expediente_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_bitacora_catalogo TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.solicitud_anulacion_venta TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.bitacora_cambio_catalogo TO rol_portal_paciente;
GO
