/*
  036_retirar_pago_posterior_servicio_personalizado.sql xd
  Retiros de servicios de D-119 y D-123: todo servicio se paga antes de realizarse (D-83; supera D-94 en los puntos 1, 2 y 4 y D-105 a D-111), sin
  bandera de pago posterior, sin incidencias de servicio realizado sin pagar ni su revision, sin servicio personalizado, sin regla de noche para
  recepcion ni para la caja (D-83, D-128) y sin horario asignado al llegar (D-110): toda solicitud nace con su horario completo. Se conserva la
  conducta de la compra Pendiente de cobro: cobrable hasta inicio + 15, despues Cobro vencido, y recepcion la reprograma xd
  Redefine (ultima version de cada uno): fn_caja_lineas_por_cobrar, fn_caja_compras_por_cobrar, fn_estado_compra_servicio y las tres vistas de caja
  (021), fn_servicios_recepcion, vw_admin_servicios, vw_servicios_en_linea, usp_comprar_servicios_en_linea_con_referencia, usp_crear_servicio,
  usp_editar_servicio, usp_registrar_llegada_servicio_con_referencia, usp_realizar_servicios_con_referencia y usp_resultado_servicio_paciente_con_referencia
  (019), usp_resultado_compra_servicios, usp_registrar_compra_servicios_con_referencia y usp_reprogramar_solicitud_pendiente_con_referencia (021),
  usp_ejecutar_barridos (026) y trg_servicio_bitacora_catalogo (030). Antes comprueba que ningun otro modulo lea lo retirado y luego quita objetos,
  restricciones, columnas y la tabla incidencia_servicio_sin_pagar en el orden de dependencias. Las comprobaciones previas van antes de las
  redefiniciones: si una falla, la base queda intacta. Se puede volver a correr xd
  Errores: 51270 la migracion se detiene porque un modulo que no redefine ni retira aun lee lo que se retira (035 sin aplicar); 51271 otra tabla
  apunta a incidencia_servicio_sin_pagar; 51272 queda un servicio personalizado; 51273 una llave primaria o restriccion unica usa una columna que
  se retira; 51275 hay solicitudes sin horario completo; 51274 la comprobacion final encontro algo retirado vivo o falta el CHECK de horario
  completo; 51276 a 51279 quedan sin usar. Quedan retirados 51120 (de noche), 51127 y 51128 (incidencias),
  51171 (horario al llegar) y 51045 solo en su caso del servicio personalizado; no se reutilizan xd
  Depende de 001, 019, 021, 026, 030 y 035 (que ya no lee las incidencias ni la regla de noche en el cobro de caja) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Comprobaciones previas a cualquier cambio (P1 y P2 con el patron de 012): van antes de las redefiniciones para que una base existente xd
-- que no cumple quede intacta, sin cuerpos nuevos a medias xd
-- ============================================================ xd

-- Comprobacion comun de P1 y P2, como procedimiento temporal de esta sesion. Devuelve el primer motivo para detenerse o NULL: xd
-- 51270 un modulo que esta migracion no redefine ni retira aun lee lo que se retira (exige 035 aplicada antes); 51271 otra tabla apunta a xd
-- incidencia_servicio_sin_pagar; 51272 queda un servicio personalizado; 51273 una llave primaria o restriccion unica usa una columna que se xd
-- retira; 51275 hay solicitudes sin horario completo, que el CHECK nuevo rechazaria. Los nombres con guion bajo se escapan con [_] para que xd
-- un comentario con palabras sueltas no sea un falso positivo xd
IF OBJECT_ID(N'tempdb..#guarda_036') IS NOT NULL DROP PROCEDURE #guarda_036;
GO
CREATE PROCEDURE #guarda_036 @numero int OUTPUT, @mensaje nvarchar(2048) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @numero = NULL, @mensaje = NULL;
    CREATE TABLE #excluidos_036 (nombre sysname PRIMARY KEY);
    INSERT INTO #excluidos_036 (nombre) VALUES (N'usp_revisar_incidencia_servicio'), (N'usp_revisar_incidencia_servicio_con_referencia'), (N'vw_admin_incidencias_servicio'), (N'usp_registrar_incidencias_sin_pago_con_referencia'),
        (N'fn_momento_incidencia_sin_pago'), (N'fn_horario_al_llegar'), (N'fn_turno_de_instante'), (N'trg_incidencia_servicio_sin_pagar_transiciones'),
        (N'fn_caja_lineas_por_cobrar'), (N'fn_caja_compras_por_cobrar'), (N'fn_estado_compra_servicio'), (N'fn_servicios_recepcion'),
        (N'vw_caja_lineas_por_cobrar'), (N'vw_caja_compras_por_cobrar'), (N'vw_estado_compra_servicio'), (N'vw_admin_servicios'),
        (N'vw_servicios_en_linea'), (N'usp_comprar_servicios_en_linea_con_referencia'), (N'usp_crear_servicio'), (N'usp_editar_servicio'),
        (N'usp_registrar_compra_servicios_con_referencia'), (N'usp_resultado_compra_servicios'), (N'usp_reprogramar_solicitud_pendiente_con_referencia'), (N'usp_registrar_llegada_servicio_con_referencia'),
        (N'usp_realizar_servicios_con_referencia'), (N'usp_resultado_servicio_paciente_con_referencia'), (N'usp_ejecutar_barridos'), (N'trg_servicio_bitacora_catalogo');
    DECLARE @pendiente nvarchar(max) = (
        SELECT STRING_AGG(OBJECT_SCHEMA_NAME(m.object_id) + N'.' + OBJECT_NAME(m.object_id), N', ')
        FROM sys.sql_modules AS m
        WHERE OBJECT_NAME(m.object_id) NOT IN (SELECT nombre FROM #excluidos_036)
          AND (m.definition LIKE N'%incidencia[_]servicio[_]sin[_]pagar%' OR m.definition LIKE N'%es[_]personalizado%'
            OR m.definition LIKE N'%se[_]paga[_]antes%' OR m.definition LIKE N'%descripcion[_]personalizada%'
            OR m.definition LIKE N'%motivo[_]personalizado%' OR m.definition LIKE N'%caja[_]vende[_]servicios%'
            OR m.definition LIKE N'%fn[_]turno[_]de[_]instante%' OR m.definition LIKE N'%fn[_]horario[_]al[_]llegar%'
            OR m.definition LIKE N'%fn[_]momento[_]incidencia[_]sin[_]pago%' OR m.definition LIKE N'%usp[_]registrar[_]incidencias[_]sin[_]pago%'
            OR m.definition LIKE N'%usp[_]revisar[_]incidencia[_]servicio%'));
    IF @pendiente IS NOT NULL
    BEGIN
        SELECT @numero = 51270, @mensaje = LEFT(CONCAT(N'La migracion 036 se detiene sin cambiar nada: estos modulos aun leen lo que se retira ',
                                                      N'(aplique 035 antes): ', @pendiente), 2048);
        RETURN;
    END;
    IF EXISTS (SELECT 1 FROM sys.foreign_keys AS fk
               WHERE fk.referenced_object_id = OBJECT_ID(N'dbo.incidencia_servicio_sin_pagar') AND fk.parent_object_id <> OBJECT_ID(N'dbo.incidencia_servicio_sin_pagar'))
    BEGIN
        SELECT @numero = 51271, @mensaje = N'La migracion 036 se detiene sin cambiar nada: otra tabla apunta a incidencia_servicio_sin_pagar; quite esa llave antes.';
        RETURN;
    END;
    IF COL_LENGTH(N'dbo.servicio', N'es_personalizado') IS NOT NULL
    BEGIN
        -- La columna solo se nombra en SQL dinamico: el procedimiento compila aunque ya no exista xd
        DECLARE @personalizados int;
        EXEC sys.sp_executesql N'SELECT @n = COUNT(*) FROM dbo.servicio WHERE es_personalizado = 1;', N'@n int OUTPUT', @n = @personalizados OUTPUT;
        IF @personalizados > 0
        BEGIN
            SELECT @numero = 51272, @mensaje = N'La migracion 036 se detiene sin cambiar nada: hay un servicio personalizado; quitelo de la semilla, o de la base con sus solicitudes, antes.';
            RETURN;
        END;
    END;
    IF EXISTS (SELECT 1 FROM sys.indexes AS i
               JOIN sys.index_columns AS ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
               JOIN (VALUES (N'dbo.servicio', N'es_personalizado'), (N'dbo.servicio', N'se_paga_antes'),
                            (N'dbo.solicitud_servicio', N'descripcion_personalizada'), (N'dbo.solicitud_servicio', N'motivo_personalizado'),
                            (N'dbo.turno', N'caja_vende_servicios')) AS r (tabla, columna)
                 ON i.object_id = OBJECT_ID(r.tabla) AND ic.column_id = COLUMNPROPERTY(OBJECT_ID(r.tabla), r.columna, 'ColumnId')
               WHERE i.is_primary_key = 1 OR i.is_unique_constraint = 1)
    BEGIN
        SELECT @numero = 51273, @mensaje = N'La migracion 036 se detiene sin cambiar nada: una llave primaria o restriccion unica usa una columna que se retira.';
        RETURN;
    END;
    IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio
               WHERE fecha_inicio_programado IS NULL OR fecha_fin_programado IS NULL OR id_turno_programado IS NULL)
    BEGIN
        SELECT @numero = 51275, @mensaje = N'La migracion 036 se detiene sin cambiar nada: hay solicitudes de servicio sin horario completo; asigneles horario o reprogramelas antes.';
        RETURN;
    END;
END;
GO

-- P1: si algo falla, THROW con su numero; termina solo este lote xd
DECLARE @numero int, @mensaje nvarchar(2048);
EXEC #guarda_036 @numero = @numero OUTPUT, @mensaje = @mensaje OUTPUT;
IF @numero IS NOT NULL THROW @numero, @mensaje, 1;
GO

-- P2: repite la comprobacion y, si falla, apaga la ejecucion: los lotes siguientes solo se compilan y nada cambia. Nunca se enciende xd
-- SET NOEXEC OFF aqui: desharia la guarda de 001 dentro de hospital_completo.sql. Tras una detencion la sesion sigue con NOEXEC encendido xd
-- hasta que quien prueba lo apague o corra 000 xd
DECLARE @numero2 int, @mensaje2 nvarchar(2048);
EXEC #guarda_036 @numero = @numero2 OUTPUT, @mensaje = @mensaje2 OUTPUT;
IF @numero2 IS NOT NULL
BEGIN
    PRINT N'036 se detiene antes de cualquier cambio: corrija lo que reporto el lote anterior. xd';
    SET NOEXEC ON;
END;
GO
DROP PROCEDURE IF EXISTS #guarda_036;
GO

-- ============================================================ xd
-- Redefiniciones: ningun cuerpo nuevo nombra lo que se retira, asi que compilan igual en la segunda corrida xd
-- ============================================================ xd

-- UI-K01/K03 y CAJ-03: por linea, lo que la caja puede cobrar de las compras que registro recepcion: solo Pendiente de cobro aun cobrable xd
-- (ref <= inicio + 15). Todo servicio se paga antes de realizarse, en cualquier turno (D-83, D-119, D-128). Ningun resultado ni dato clinico xd
CREATE OR ALTER FUNCTION dbo.fn_caja_lineas_por_cobrar (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT r.folio, ss.id_solicitud_servicio AS requestId, r.id_paciente AS patientId, r.id_cliente_sin_cuenta AS customerId,
           dbo.fn_nombre_persona_compra(r.id_paciente, r.id_cliente_sin_cuenta) AS customer,
           ss.id_servicio AS serviceId, ss.nombre_servicio_congelado AS service, ss.nombre_laboratorio_congelado AS laboratory,
           ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt,
           CAST(ss.cantidad * ss.precio_unitario AS decimal(12,2)) AS price,
           ss.estado_cumplimiento AS state,
           CAST(N'Pendiente de cobro' AS nvarchar(30)) AS stateLabel,
           DATEADD(minute, 15, ss.fecha_inicio_programado) AS collectibleUntil
    FROM dbo.solicitud_servicio AS ss
    JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS p
    WHERE r.canal_reserva = 'cashier' AND p.pagada = 0
      AND ss.estado_cumplimiento = 'pending_collection' AND @ref <= DATEADD(minute, 15, ss.fecha_inicio_programado)
);

GO

-- CAJ-03 «Compras de servicios por cobrar»: una fila por compra con lo que la caja puede cobrar hoy xd
CREATE OR ALTER FUNCTION dbo.fn_caja_compras_por_cobrar (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT l.folio, r.fecha_creacion AS registeredAt, l.patientId, l.customerId, l.customer,
           CAST(CASE WHEN l.patientId IS NOT NULL THEN 'patient' ELSE 'walk_in' END AS varchar(10)) AS customerKind,
           CAST(SUM(l.price) AS decimal(12,2)) AS amount, COUNT(*) AS pendingCount
    FROM dbo.fn_caja_lineas_por_cobrar(@ref) AS l
    JOIN dbo.reserva_servicio AS r ON r.folio = l.folio
    GROUP BY l.folio, r.fecha_creacion, l.patientId, l.customerId, l.customer
);

GO

-- REC-23: estado derivado de cada compra en el hospital (no hay estado guardado): Cobro vencido, Pendiente de cobro, Cobrada (con la hora del xd
-- ultimo cobro) o No acudio. Todo servicio se paga antes de realizarse (D-83, D-119) xd
CREATE OR ALTER FUNCTION dbo.fn_estado_compra_servicio (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT a.folio, a.registeredAt, a.patientId, a.customerId, dbo.fn_nombre_persona_compra(a.patientId, a.customerId) AS customer,
           CAST(CASE WHEN a.patientId IS NOT NULL THEN 'patient' ELSE 'walk_in' END AS varchar(10)) AS customerKind,
           a.bookedByRole, a.requestCount, a.total,
           CAST(CASE WHEN a.vencidas > 0 THEN N'Cobro vencido'
                     WHEN a.pendientes > 0 THEN N'Pendiente de cobro'
                     WHEN a.pagadas > 0 THEN N'Cobrada'
                     ELSE N'No acudió' END AS nvarchar(30)) AS status,
           CASE WHEN a.vencidas + a.pendientes = 0 AND a.pagadas > 0 THEN a.ultimoPago END AS paidAt
    FROM (
        SELECT r.folio, r.fecha_creacion AS registeredAt, r.id_paciente AS patientId, r.id_cliente_sin_cuenta AS customerId, ro.codigo AS bookedByRole,
               COUNT(*) AS requestCount, CAST(SUM(ss.cantidad * ss.precio_unitario) AS decimal(12,2)) AS total,
               SUM(CASE WHEN p.pagada = 1 THEN 1 ELSE 0 END) AS pagadas,
               SUM(CASE WHEN p.pagada = 0 AND ss.estado_cumplimiento = 'pending_collection' AND @ref > DATEADD(minute, 15, ss.fecha_inicio_programado) THEN 1 ELSE 0 END) AS vencidas,
               SUM(CASE WHEN p.pagada = 0 AND ss.estado_cumplimiento = 'pending_collection' AND @ref <= DATEADD(minute, 15, ss.fecha_inicio_programado) THEN 1 ELSE 0 END) AS pendientes,
               MAX(p.fecha_pago) AS ultimoPago
        FROM dbo.reserva_servicio AS r
        JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = r.id_cuenta_reserva
        JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
        JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = r.id_reserva_servicio
        CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS p
        WHERE r.canal_reserva = 'cashier'
        GROUP BY r.folio, r.fecha_creacion, r.id_paciente, r.id_cliente_sin_cuenta, ro.codigo
    ) AS a
);

GO

-- Servicios para recepcion con el estado efectivo (D-89) y el pago derivado; sin resultado ni dato clinico (RN-14). localDate es el dia local del xd
-- inicio. Interna xd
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
                           WHEN 'performed' THEN N'Realizado'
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

CREATE OR ALTER VIEW dbo.vw_caja_lineas_por_cobrar
AS
SELECT l.* FROM dbo.fn_caja_lineas_por_cobrar(SYSUTCDATETIME()) AS l;

GO

CREATE OR ALTER VIEW dbo.vw_caja_compras_por_cobrar
AS
SELECT c.* FROM dbo.fn_caja_compras_por_cobrar(SYSUTCDATETIME()) AS c;

GO

CREATE OR ALTER VIEW dbo.vw_estado_compra_servicio
AS
SELECT e.* FROM dbo.fn_estado_compra_servicio(SYSUTCDATETIME()) AS e;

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
       s.activo AS active,
       l.activas AS linkActive,
       l.especialidades_activas AS specialtyActive
FROM dbo.servicio AS s
-- Una sola fila por servicio, con sus ligas vigentes (sin fecha_retiro; D-96): los identificadores como arreglo JSON, los nombres separados por xd
-- coma, si todas las ligas estan activas y si todas las especialidades ligadas lo estan; las ligas retiradas no se muestran. Un servicio general xd
-- no tiene ligas (arreglo vacio, nombres y banderas nulos) xd
OUTER APPLY (SELECT N'[' + STRING_AGG(CAST(es.id_especialidad AS nvarchar(5)), N',') WITHIN GROUP (ORDER BY es.id_especialidad) + N']' AS ids,
                    STRING_AGG(e.nombre, N', ') WITHIN GROUP (ORDER BY es.id_especialidad) AS nombres,
                    CAST(MIN(CAST(es.activo AS int)) AS bit) AS activas,
                    CAST(MIN(CAST(e.activo AS int)) AS bit) AS especialidades_activas
             FROM dbo.especialidad_servicio AS es
             JOIN dbo.especialidad AS e ON e.id_especialidad = es.id_especialidad
             WHERE es.id_servicio = s.id_servicio AND es.fecha_retiro IS NULL) AS l;

GO

-- Catalogo en linea (concedido): una fila por servicio y laboratorio ofrecido. Un servicio general tiene una fila (Laboratorio de Servicios generales); xd
-- uno de especialidad, una por cada especialidad ligada y activa (D-96: el laboratorio es el de la especialidad elegida). No expone requiere_receta xd
-- (PAC-31); todo servicio se paga antes de realizarse (D-83, D-119) xd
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
WHERE s.activo = 1 AND s.reservable_en_linea = 1 AND s.ambito = 'general'
UNION ALL
SELECT s.id_servicio, s.nombre, s.descripcion, s.precio, s.ambito, e.id_especialidad, e.nombre, CAST(N'Laboratorio de ' + e.nombre AS nvarchar(100))
FROM dbo.servicio AS s
JOIN dbo.especialidad_servicio AS es ON es.id_servicio = s.id_servicio AND es.activo = 1 AND es.fecha_retiro IS NULL
JOIN dbo.especialidad AS e ON e.id_especialidad = es.id_especialidad AND e.activo = 1
WHERE s.activo = 1 AND s.reservable_en_linea = 1 AND s.ambito = 'specialty';

GO

-- Compra en linea interna, con referencia de tiempo y resultado forzable para las pruebas (no se concede). La paga el paciente o el tutor de un menor en el xd
-- mismo paso (D-83, D-38): si el pago se rechaza no se crea nada salvo el evento (D-50) y no se usa THROW para no deshacerlo. Una misma clave devuelve el xd
-- resultado guardado; con otro contenido es 51162 (SKILLS.md "Durable operation identifiers"). @lineas es un arreglo JSON de 1 a 10 objetos xd
-- {"idServicio":5,"idEspecialidad":3,"inicio":"2027-03-10T16:30:00Z"} (idEspecialidad nulo u omitido para un servicio general). La compra no lee requiere_receta xd
-- (lectura del lienzo PAC-31: sin aviso de receta en linea; RN-36 se verifica antes de realizar el servicio, PROVISIONAL (RN-36) en la llegada). Candados: la clave xd
-- (servicio_pago_<clave>), luego agenda_citas (revision 2026-12-06: el mismo protocolo que las guardas del catalogo de 011/019 y que 021, D-104, xd
-- para que una desactivacion de especialidad o de liga no se cruce con la lectura del catalogo) y luego el paciente (servicio_paciente_<id>). xd
-- @total_esperado es el total que vio la pantalla: tras congelar los precios, si difiere es 51028 y no se escribe nada; entra en la huella de la clave. xd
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
                         laboratorio = CASE WHEN s.activo = 1 AND s.reservable_en_linea = 1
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

-- Alta de un servicio. Ambito general: ninguna liga; ambito especialidad: una o varias (@ids_especialidad, arreglo JSON de enteros, D-96), todas xd
-- existentes y activas. El laboratorio de un servicio de especialidad es el de la especialidad que se elige al reservarlo (D-96): esa reserva xd
-- es del modulo M6 y no esta construida. Todo se valida antes de escribir y se escribe en una transaccion, para no dejar ligas a medias. xd
-- La marca requiere_receta (RN-36) se indica al crear. xd
-- Devuelve specialtyIds, la lista normalizada de las especialidades ligadas xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_servicio
    @identificador_administrador varchar(20),
    @nombre nvarchar(200),
    @descripcion nvarchar(4000) = NULL,
    @precio decimal(12,2),
    @ambito varchar(10),
    @ids_especialidad nvarchar(4000) = NULL,
    @reservable_en_linea bit = 0,
    @requiere_receta bit = 0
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
        IF @nombre IS NULL OR @nombre = N'' OR @precio IS NULL OR @ambito IS NULL THROW 51041, N'Faltan datos obligatorios del servicio.', 1;
        IF @precio <= 0 THROW 51041, N'El precio del servicio debe ser mayor que cero.', 1;
        IF LEN(@nombre) > 80 OR LEN(@descripcion) > 300 THROW 51041, N'El nombre admite hasta 80 caracteres y la descripción hasta 300.', 1;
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
        INSERT INTO dbo.servicio (nombre, precio, ambito, descripcion, reservable_en_linea, requiere_receta, activo)
        VALUES (@nombre, @precio, @ambito, @descripcion, @reservable_en_linea, @requiere_receta, 1);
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

-- Edita un servicio; un valor nulo deja el campo como esta. @ids_especialidad (arreglo JSON de enteros, D-96) es la lista completa de las xd
-- especialidades del servicio: nula la deja como esta; una lista nueva retira las ligas que ya no estan y crea o reactiva las que se agregan. xd
-- Pasar a ambito general retira todas las ligas; pasar a ambito especialidad pide la lista (al menos una, todas activas). Las ligas no se xd
-- borran: la retirada queda con activo = 0 y fecha_retiro, y las vigentes siguen el estado del servicio (activo o inactivo), asi que un servicio xd
-- inactivo no se ofrece en el laboratorio de sus especialidades. Cambiar el ambito se rechaza con servicios pagados por realizarse (quedarian en xd
-- el laboratorio anterior); quitar una especialidad se rechaza con servicios por realizarse congelados en el laboratorio de ESA especialidad xd
-- (mismas ventanas que la desactivacion de la especialidad; agregar una es libre); y cambiar el ambito o la lista con el servicio inactivo se xd
-- rechaza (reactivalo en la misma llamada o antes). Una especialidad inactiva no recibe ligas al agregarla; al reactivar un servicio (D-104) xd
-- basta una liga a una especialidad activa y las ligas a especialidades inactivas quedan retiradas. Desactivar se rechaza si quedarian menos de tres servicios activos xd
-- (RN-18). Los cambios aplican a ventas y reservas nuevas. xd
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
    @requiere_receta bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @n_ant nvarchar(80), @p_ant decimal(12,2), @a_ant varchar(10), @d_ant nvarchar(300), @r_ant bit, @act_ant bit, @rr_ant bit;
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
        -- D-104, protocolo unico de candados: agenda_citas es siempre el primero (lo toman el agendado, las cancelaciones y la desactivacion de una xd
        -- especialidad), antes de cualquier fila o candado de catalogo. Un cambio que toca ligas, ambito o estado lo toma aqui, antes de leer las ligas xd
        -- y hasta confirmar, para que no corra a la vez que la desactivacion de una especialidad que decide con ese mismo conjunto de ligas xd
        -- Solo una llamada que toca ligas, ambito o estado escribe ligas (abajo): una edicion de nombre, precio u otro dato no las reescribe con xd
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
               @r_ant = s.reservable_en_linea, @act_ant = s.activo, @rr_ant = s.requiere_receta
        FROM dbo.servicio AS s WITH (UPDLOCK, HOLDLOCK) WHERE s.id_servicio = @id_servicio;
        IF @id_encontrado IS NULL THROW 51042, N'El servicio no existe.', 1;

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
        -- Quitar una especialidad: ninguna reserva por realizarse congelada en su laboratorio (ciclo del servicio, D-83; RN-39: por realizarse protege xd
        -- hasta inicio + 15 minutos inclusive; con la llegada registrada, hasta el fin de su hora; las mismas ventanas que la desactivacion de la especialidad) xd
        IF @mueve = 0 AND @a_ant = 'specialty' AND @cambia_lista = 1
        BEGIN
            SET @ref = SYSUTCDATETIME();
            IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                       WHERE ss.id_servicio = @id_servicio
                         AND dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1
                         AND (ss.nombre_laboratorio_congelado IN (SELECT N'Laboratorio de ' + e.nombre FROM dbo.especialidad AS e
                                                                   WHERE e.id_especialidad IN (SELECT id_especialidad FROM @ant EXCEPT SELECT id_especialidad FROM @nuevas))
                              -- Igual que la desactivacion: un nombre congelado que ya no es el laboratorio de ninguna especialidad (se renombro) protege xd
                              -- a toda especialidad con liga vigente, asi que ninguna se quita xd
                              OR (EXISTS (SELECT id_especialidad FROM @ant EXCEPT SELECT id_especialidad FROM @nuevas)
                                  AND ss.nombre_laboratorio_congelado <> N'Laboratorio de Servicios generales'
                                  AND NOT EXISTS (SELECT 1 FROM dbo.especialidad AS ev WHERE N'Laboratorio de ' + ev.nombre = ss.nombre_laboratorio_congelado))))
                THROW 51045, N'El servicio tiene reservas pagadas por realizarse en el laboratorio de una especialidad que se quita; no se quita hasta que se realicen.', 1;
        END;
        -- D-104: reactivar un servicio de especialidad pide al menos una liga vigente a una especialidad activa, no todas, con la lista omitida xd
        -- o indicada igual; las ligas vigentes a especialidades inactivas quedan fuera de la lista y se retiran abajo. Solo una especialidad xd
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
        -- RN-18: al menos tres servicios activos ademas de las consultas y los medicamentos xd
        IF @activo = 0 AND @act_ant = 1
        BEGIN
            SELECT @activos = COUNT(*) FROM dbo.servicio AS s WHERE s.activo = 1;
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
        IF @act_nuevo <> @act_ant
        BEGIN
            UPDATE dbo.servicio SET activo = @act_nuevo WHERE id_servicio = @id_servicio;
        END;
        IF @a_nuevo <> @a_ant
        BEGIN
            UPDATE dbo.servicio SET ambito = @a_nuevo WHERE id_servicio = @id_servicio;
        END;
        -- Ligas (nunca se borran): general ninguna vigente; especialidad, una vigente por cada especialidad de la lista, con el estado del servicio; xd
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

-- Interno: recibe la cuenta ya resuelta y la referencia de tiempo. Lineas: [{"idServicio":5,"inicio":"2026-12-10T10:30:00-06:00","idEspecialidad":3}], xd
-- de 1 a 10, idEspecialidad solo (y siempre) para un servicio de especialidad (D-96). Cada solicitud nace pending_collection: se paga en caja antes de xd
-- realizarse, en cualquier turno (D-83, D-119, D-128). El precio y el laboratorio se congelan al registrar. Recepcion no cobra (RN-22) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_compra_servicios_con_referencia
    @id_cuenta_recepcion int,
    @clave_registro varchar(8000),
    @id_paciente int = NULL,
    @id_cliente_sin_cuenta int = NULL,
    @lineas nvarchar(max),
    @total_esperado decimal(12,2),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LOCK_TIMEOUT 5000;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n int, @rc int, @ref datetime2(3), @recurso nvarchar(255), @id_reserva int, @num_error int, @numero int, @folio varchar(20), @total decimal(38,2);
    DECLARE @activo int, @mismo bit, @ord int;
    DECLARE @crudo TABLE (ordinal int NOT NULL, llave nvarchar(100) COLLATE Latin1_General_BIN2 NOT NULL, tipo int NOT NULL, largo int NOT NULL, valor nvarchar(40) NULL);
    DECLARE @lin TABLE (ordinal int NOT NULL PRIMARY KEY, id_servicio int NOT NULL, id_especialidad int NULL, inicio datetime2(3) NULL,
                        nombre nvarchar(80) NULL, precio decimal(12,2) NULL, activo bit NULL,
                        laboratorio nvarchar(100) NULL, id_turno tinyint NULL, id_solicitud int NULL);
    BEGIN TRY
        -- ---- Paso 1: forma, toda antes de escribir (51009); la rejilla del inicio es 51131 ---- xd
        IF @id_cuenta_recepcion IS NULL OR @clave_registro IS NULL THROW 51009, N'Faltan datos obligatorios del registro.', 1;
        IF LEN(@clave_registro) > 40 OR @clave_registro = '' OR @clave_registro COLLATE Latin1_General_BIN2 LIKE '%[^-A-Za-z0-9_]%'
            THROW 51009, N'La clave de registro debe tener de 1 a 40 letras, dígitos, guion o guion bajo.', 1;
        IF (CASE WHEN @id_paciente IS NOT NULL THEN 1 ELSE 0 END) + (CASE WHEN @id_cliente_sin_cuenta IS NOT NULL THEN 1 ELSE 0 END) <> 1
            THROW 51009, N'La compra necesita exactamente una persona: paciente o cliente sin cuenta.', 1;
        IF @total_esperado IS NULL OR @total_esperado <= 0 THROW 51009, N'Falta el total que mostró la pantalla.', 1;
        IF @lineas IS NULL OR ISJSON(@lineas) = 0 THROW 51009, N'Las líneas de la compra no son un arreglo JSON válido.', 1;
        IF SUBSTRING(@lineas, PATINDEX(N'%[^ ' + NCHAR(9) + NCHAR(10) + NCHAR(13) + N']%', @lineas), 1) <> N'['
            THROW 51009, N'Las líneas de la compra deben ser un arreglo.', 1;
        SELECT @n = COUNT(*) FROM OPENJSON(@lineas);
        IF @n = 0 OR @n > 10 THROW 51009, N'La compra lleva de 1 a 10 servicios.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@lineas) WHERE [type] <> 5) THROW 51009, N'Cada línea de la compra debe ser un objeto.', 1;
        INSERT INTO @crudo (ordinal, llave, tipo, largo, valor)
        SELECT CAST(e.[key] AS int), LEFT(k.[key], 100), k.[type], ISNULL(LEN(k.[value]), 0), LEFT(k.[value], 40)
        FROM OPENJSON(@lineas) AS e CROSS APPLY OPENJSON(e.[value]) AS k;
        -- Llaves exactas: idServicio e inicio, e idEspecialidad opcional, cada una una vez xd
        IF EXISTS (SELECT 1 FROM @crudo WHERE llave NOT IN (N'idServicio', N'inicio', N'idEspecialidad'))
           OR EXISTS (SELECT 1 FROM @crudo GROUP BY ordinal, llave HAVING COUNT(*) > 1)
           OR (SELECT COUNT(DISTINCT ordinal) FROM @crudo WHERE llave = N'idServicio') <> @n
           OR (SELECT COUNT(DISTINCT ordinal) FROM @crudo WHERE llave = N'inicio') <> @n
            THROW 51009, N'Cada línea lleva idServicio, inicio y, para un servicio de especialidad, idEspecialidad.', 1;
        IF EXISTS (SELECT 1 FROM @crudo WHERE llave IN (N'idServicio', N'idEspecialidad')
                   AND (tipo <> 2 OR largo = 0 OR largo > 5 OR valor COLLATE Latin1_General_BIN2 LIKE N'%[^0-9]%' OR TRY_CONVERT(int, valor) NOT BETWEEN 1 AND 32767))
            THROW 51009, N'El servicio y la especialidad deben ser enteros positivos.', 1;
        -- El inicio es texto ISO 8601 con desfase explicito (Z o +hh:mm/-hh:mm) xd
        IF EXISTS (SELECT 1 FROM @crudo WHERE llave = N'inicio'
                   AND (tipo <> 1 OR largo < 20 OR largo > 35
                        OR valor COLLATE Latin1_General_BIN2 NOT LIKE N'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]%'
                        OR NOT (valor COLLATE Latin1_General_BIN2 LIKE N'%Z' OR RIGHT(valor, 6) COLLATE Latin1_General_BIN2 LIKE N'[+-][0-9][0-9]:[0-9][0-9]')
                        OR TRY_CONVERT(datetimeoffset(3), valor) IS NULL))
            THROW 51009, N'El inicio debe ser una fecha y hora ISO 8601 con su desfase.', 1;
        INSERT INTO @lin (ordinal, id_servicio, id_especialidad, inicio)
        SELECT s.ordinal, TRY_CONVERT(int, s.valor), TRY_CONVERT(int, e.valor),
               CAST(SWITCHOFFSET(TRY_CONVERT(datetimeoffset(3), i.valor), '+00:00') AS datetime2(3))
        FROM @crudo AS s
        JOIN @crudo AS i ON i.ordinal = s.ordinal AND i.llave = N'inicio'
        LEFT JOIN @crudo AS e ON e.ordinal = s.ordinal AND e.llave = N'idEspecialidad'
        WHERE s.llave = N'idServicio';
        IF EXISTS (SELECT 1 FROM @lin GROUP BY id_servicio, inicio HAVING COUNT(*) > 1) THROW 51009, N'Un servicio no se repite en el mismo horario.', 1;
        IF EXISTS (SELECT 1 FROM @lin WHERE DATEPART(minute, inicio) NOT IN (0, 30) OR DATEPART(second, inicio) <> 0 OR DATEPART(millisecond, inicio) <> 0)
            THROW 51131, N'El inicio debe caer en la rejilla de 30 minutos.', 1;

        -- ---- Paso 2: la cuenta debe ser una recepcionista activa ---- xd
        IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist')
            THROW 51009, N'La cuenta no es de una recepcionista activa.', 1;

        -- ---- Pasos 3 y 4: transaccion, candado de la clave e idempotencia ---- xd
        IF @propia = 1 BEGIN TRANSACTION;
        SET @recurso = N'compra_servicio_clave_' + @clave_registro;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'El registro está ocupado; intente de nuevo.', 1;
        SELECT @id_reserva = r.id_reserva_servicio FROM dbo.reserva_servicio AS r WHERE r.clave_registro = @clave_registro;
        IF @id_reserva IS NOT NULL
        BEGIN
            -- Misma persona y el mismo conjunto (servicio, inicio): se devuelve la compra guardada; una compra ya reprogramada solo se repite con su horario nuevo xd
            SELECT @mismo = CASE WHEN ISNULL(r.id_paciente, -1) = ISNULL(@id_paciente, -1) AND ISNULL(r.id_cliente_sin_cuenta, -1) = ISNULL(@id_cliente_sin_cuenta, -1)
                                 THEN 1 ELSE 0 END
            FROM dbo.reserva_servicio AS r WHERE r.id_reserva_servicio = @id_reserva;
            -- Revision 2026-12-06: tambien el laboratorio, que identifica la especialidad elegida (D-96, D-104), en los dos sentidos xd
            IF @mismo = 1 AND (EXISTS (SELECT ss.id_servicio, ss.fecha_inicio_programado, ss.nombre_laboratorio_congelado FROM dbo.solicitud_servicio AS ss WHERE ss.id_reserva_servicio = @id_reserva
                                       EXCEPT SELECT l.id_servicio, l.inicio, dbo.fn_laboratorio_servicio(CAST(l.id_servicio AS smallint), CAST(l.id_especialidad AS smallint)) FROM @lin AS l)
                               OR EXISTS (SELECT l.id_servicio, l.inicio, dbo.fn_laboratorio_servicio(CAST(l.id_servicio AS smallint), CAST(l.id_especialidad AS smallint)) FROM @lin AS l
                                          EXCEPT SELECT ss.id_servicio, ss.fecha_inicio_programado, ss.nombre_laboratorio_congelado FROM dbo.solicitud_servicio AS ss WHERE ss.id_reserva_servicio = @id_reserva))
                SET @mismo = 0;
            IF @mismo = 0 THROW 51126, N'La clave de registro ya se usó con otra compra.', 1;
            IF @propia = 1 COMMIT TRANSACTION;
            EXEC dbo.usp_resultado_compra_servicios @id_reserva_servicio = @id_reserva, @ya_registrada = 1;
            RETURN;
        END;

        -- ---- Paso 5: candado de la agenda y reloj ---- xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada; intente de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- ---- Paso 6: persona ---- xd
        IF @id_paciente IS NOT NULL
        BEGIN
            SET @activo = NULL;
            SELECT @activo = CAST(p.activo AS int) FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
            IF @activo IS NULL THROW 51038, N'El paciente no existe.', 1;
            IF @activo = 0 THROW 51007, N'El paciente no está activo.', 1;
        END
        ELSE IF NOT EXISTS (SELECT 1 FROM dbo.cliente_sin_cuenta AS c WHERE c.id_cliente_sin_cuenta = @id_cliente_sin_cuenta)
            THROW 51038, N'El cliente sin cuenta no existe.', 1;

        -- ---- Paso 7: cada linea ---- xd
        UPDATE l SET nombre = s.nombre, precio = s.precio, activo = s.activo,
                     laboratorio = dbo.fn_laboratorio_servicio(CAST(l.id_servicio AS smallint), CAST(l.id_especialidad AS smallint)),
                     id_turno = dbo.fn_turno_servicio(l.inicio)
        FROM @lin AS l JOIN dbo.servicio AS s ON s.id_servicio = l.id_servicio;
        IF EXISTS (SELECT 1 FROM @lin WHERE activo IS NULL OR activo = 0)
            THROW 51130, N'El servicio no existe o está inactivo.', 1;
        -- D-96: un servicio de especialidad necesita una especialidad activa ligada; uno general no lleva especialidad xd
        IF EXISTS (SELECT 1 FROM @lin WHERE laboratorio IS NULL)
            THROW 51130, N'La especialidad no corresponde al servicio o está inactiva.', 1;
        IF EXISTS (SELECT 1 FROM @lin WHERE inicio < dbo.fn_primer_inicio_servicio(@ref) OR inicio >= dbo.fn_limite_tres_meses(@ref))
            THROW 51131, N'El inicio debe ser desde el siguiente espacio de 30 minutos y hasta tres meses adelante.', 1;
        -- P-24 sigue abierta: provisionalmente la hora completa cabe en un solo turno xd
        IF EXISTS (SELECT 1 FROM @lin WHERE id_turno IS NULL)
            THROW 51131, N'El servicio debe caber completo en un solo turno.', 1;

        -- ---- Paso 8: total congelado al registrar ---- xd
        SELECT @total = SUM(CAST(precio AS decimal(38,2))) FROM @lin;
        IF @total <> @total_esperado THROW 51028, N'El total cambió respecto del que mostró la pantalla; no se registró nada.', 1;

        -- ---- Escrituras ---- xd
        SET @numero = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
        IF @numero > 999999 THROW 50021, N'La secuencia de folios de servicio pasó de 999999.', 1;
        SET @folio = 'SRV-' + CAST(YEAR(dbo.fn_hora_local(@ref)) AS char(4)) + '-' + RIGHT('000000' + CAST(@numero AS varchar(10)), 6);
        INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cliente_sin_cuenta, id_cuenta_reserva, fecha_creacion, clave_registro)
        VALUES (@folio, 'cashier', @id_paciente, @id_cliente_sin_cuenta, @id_cuenta_recepcion, @ref, @clave_registro);
        SET @id_reserva = SCOPE_IDENTITY();

        SELECT @ord = MIN(ordinal) FROM @lin;
        WHILE @ord IS NOT NULL
        BEGIN
            INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado,
                                                fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento, fecha_creacion)
            SELECT l.id_servicio, l.nombre, @id_reserva, 1, l.precio, l.inicio, DATEADD(minute, 60, l.inicio), l.id_turno, l.laboratorio,
                   'pending_collection', @ref
            FROM @lin AS l WHERE l.ordinal = @ord;
            UPDATE @lin SET id_solicitud = SCOPE_IDENTITY() WHERE ordinal = @ord;
            SELECT @ord = MIN(ordinal) FROM @lin WHERE ordinal > @ord;
        END;

        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
        SELECT l.id_solicitud, 'request', NULL, 'pending_collection',
               CONCAT(N'Compra registrada en recepción, folio ', @folio, N'; pendiente de cobro'),
               'receptionist', @id_cuenta_recepcion, NULL, @ref
        FROM @lin AS l;

        IF @propia = 1 COMMIT TRANSACTION;
        EXEC dbo.usp_resultado_compra_servicios @id_reserva_servicio = @id_reserva, @ya_registrada = 0;
    END TRY
    BEGIN CATCH
        SET @num_error = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @num_error IN (1222, 1205, 2601, 2627) THROW 51010, N'El registro está ocupado; intente de nuevo.', 1;
        THROW;
    END CATCH;
END;

GO

-- Resultado comun del registro (P1): conjunto 1 la compra, conjunto 2 sus solicitudes. Lo llaman el alta y la repeticion idempotente xd
CREATE OR ALTER PROCEDURE dbo.usp_resultado_compra_servicios
    @id_reserva_servicio int,
    @ya_registrada bit
AS
BEGIN
    SET NOCOUNT ON;
    SELECT r.folio, r.fecha_creacion AS registeredAt,
           dbo.fn_nombre_persona_compra(r.id_paciente, r.id_cliente_sin_cuenta) AS customer,
           CAST(CASE WHEN r.id_paciente IS NOT NULL THEN 'patient' ELSE 'walk_in' END AS varchar(10)) AS customerKind,
           CAST((SELECT SUM(ss.cantidad * ss.precio_unitario) FROM dbo.solicitud_servicio AS ss WHERE ss.id_reserva_servicio = r.id_reserva_servicio) AS decimal(12,2)) AS total,
           @ya_registrada AS alreadyRegistered
    FROM dbo.reserva_servicio AS r
    WHERE r.id_reserva_servicio = @id_reserva_servicio;
    SELECT ss.id_solicitud_servicio AS requestId, ss.id_servicio AS serviceId, ss.nombre_servicio_congelado AS service,
           ss.nombre_laboratorio_congelado AS laboratory, ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt,
           ss.estado_cumplimiento AS state, CAST(ss.precio_unitario AS decimal(12,2)) AS price,
           CASE WHEN ss.estado_cumplimiento = 'pending_collection' THEN DATEADD(minute, 15, ss.fecha_inicio_programado) END AS collectibleUntil
    FROM dbo.solicitud_servicio AS ss
    WHERE ss.id_reserva_servicio = @id_reserva_servicio
    ORDER BY ss.fecha_inicio_programado, ss.id_solicitud_servicio;
END;

GO

-- Mismo renglon, mismo folio SRV y el precio congelado al registrar (D-109). PROVISIONAL (lectura de D-109): solo cuando el cobro ya vencio, es decir xd
-- la referencia paso el inicio + 15 min; antes se rechaza con 51129. Nada vence ni se cancela (D-78): Cobro vencido es una etiqueta derivada xd
CREATE OR ALTER PROCEDURE dbo.usp_reprogramar_solicitud_pendiente_con_referencia
    @id_cuenta_recepcion int,
    @id_solicitud_servicio int,
    @nuevo_inicio datetimeoffset(3),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LOCK_TIMEOUT 5000;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int, @ref datetime2(3), @recurso nvarchar(255), @num_error int, @inicio datetime2(3), @estado varchar(18), @viejo datetime2(3), @turno tinyint;
    DECLARE @id_servicio int, @lab nvarchar(100);
    BEGIN TRY
        IF @id_cuenta_recepcion IS NULL OR @id_solicitud_servicio IS NULL OR @nuevo_inicio IS NULL THROW 51009, N'Faltan datos obligatorios de la reprogramación.', 1;
        SET @inicio = CAST(SWITCHOFFSET(@nuevo_inicio, '+00:00') AS datetime2(3));
        IF DATEPART(minute, @inicio) NOT IN (0, 30) OR DATEPART(second, @inicio) <> 0 OR DATEPART(millisecond, @inicio) <> 0
            THROW 51131, N'El inicio debe caer en la rejilla de 30 minutos.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist')
            THROW 51009, N'La cuenta no es de una recepcionista activa.', 1;

        IF @propia = 1 BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada; intente de nuevo.', 1;
        SET @recurso = N'solicitud_servicio_' + CAST(@id_solicitud_servicio AS nvarchar(20));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La solicitud está ocupada; intente de nuevo.', 1;
        SELECT @estado = ss.estado_cumplimiento, @viejo = ss.fecha_inicio_programado, @id_servicio = ss.id_servicio, @lab = ss.nombre_laboratorio_congelado
        FROM dbo.solicitud_servicio AS ss WITH (UPDLOCK, HOLDLOCK) WHERE ss.id_solicitud_servicio = @id_solicitud_servicio;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        IF @estado IS NULL THROW 51125, N'La solicitud de servicio no existe.', 1;
        IF @estado <> 'pending_collection' THROW 51129, N'Solo se reprograma una compra Pendiente de cobro.', 1;
        IF @ref <= DATEADD(minute, 15, @viejo) THROW 51129, N'La compra todavía se puede cobrar en su horario; se reprograma cuando el cobro vence.', 1;
        -- El nuevo inicio puede caer en cualquier turno (D-83, D-128). El laboratorio congelado debe seguir saliendo del catalogo con alguna liga xd
        -- vigente (D-96, D-104); si no, 51130 xd
        IF NOT EXISTS (SELECT 1 WHERE dbo.fn_laboratorio_servicio(CAST(@id_servicio AS smallint), NULL) = @lab)
           AND NOT EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS es
                           WHERE es.id_servicio = @id_servicio AND dbo.fn_laboratorio_servicio(CAST(@id_servicio AS smallint), es.id_especialidad) = @lab)
            THROW 51130, N'El laboratorio de la compra ya no ofrece este servicio; no se reprograma.', 1;
        IF @inicio < dbo.fn_primer_inicio_servicio(@ref) OR @inicio >= dbo.fn_limite_tres_meses(@ref)
            THROW 51131, N'El inicio debe ser desde el siguiente espacio de 30 minutos y hasta tres meses adelante.', 1;
        SET @turno = dbo.fn_turno_servicio(@inicio);
        IF @turno IS NULL THROW 51131, N'El servicio debe caber completo en un solo turno.', 1;

        UPDATE dbo.solicitud_servicio
        SET fecha_inicio_programado = @inicio, fecha_fin_programado = DATEADD(minute, 60, @inicio), id_turno_programado = @turno
        WHERE id_solicitud_servicio = @id_solicitud_servicio AND estado_cumplimiento = 'pending_collection';
        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
        VALUES (@id_solicitud_servicio, 'correction', CONVERT(nvarchar(30), @viejo, 126), CONVERT(nvarchar(30), @inicio, 126),
                N'Nuevo horario de una compra Pendiente de cobro; mismo folio y precio congelado', 'receptionist', @id_cuenta_recepcion,
                N'Cobro vencido; nuevo horario (D-94 punto 5, D-109)', @ref);

        IF @propia = 1 COMMIT TRANSACTION;
        SELECT ss.id_solicitud_servicio AS requestId, r.folio, ss.nombre_servicio_congelado AS service, ss.nombre_laboratorio_congelado AS laboratory,
               ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt, ss.estado_cumplimiento AS state,
               CAST(ss.precio_unitario AS decimal(12,2)) AS price, DATEADD(minute, 15, ss.fecha_inicio_programado) AS collectibleUntil
        FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE ss.id_solicitud_servicio = @id_solicitud_servicio;
    END TRY
    BEGIN CATCH
        SET @num_error = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @num_error IN (1222, 1205) THROW 51010, N'La agenda está ocupada; intente de nuevo.', 1;
        THROW;
    END CATCH;
END;

GO

-- ============================================================ xd
-- 5c. Llegada a un servicio con tecnico, registrada por recepcion (D-83, D-84; RN-51) xd
-- ============================================================ xd
-- Interno con referencia de tiempo (no se concede). Candados: agenda_citas (serializa con el barrido y con el cobro) y luego la solicitud; el reloj xd
-- despues. Reglas, gana la primera que falle: datos y documento (51009); solicitud y recepcionista (51009); pendiente de cobro (51167: primero se cobra en xd
-- caja); llegada ya registrada (51168); No acudio, escrito o efectivo, responde como fuera de ventana (51170), igual que la consulta (008); otro estado xd
-- distinto de por realizar (51169); la ventana de 15 minutos antes a 15 despues del inicio (51170); el menor llega con su tutor (51015, D-70); el xd
-- tecnico es activo, de ese laboratorio (D-84) y no atiende otro servicio que se traslape (51172) xd
-- PROVISIONAL (RN-36): la llegada no verifica la receta de un servicio con requiere_receta = 1 (por ejemplo Inyeccion); como se registra esa xd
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
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3), @recepcion int, @estado varchar(18), @inicio datetime2(3), @fin datetime2(3);
    DECLARE @lab nvarchar(100), @id_pac int, @id_cli int, @nacimiento date, @tutor_cli int, @es_menor bit, @folio varchar(20);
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
        IF (@estado = 'no_show') OR (@estado = 'to_perform' AND @ref > DATEADD(minute, 15, @inicio))
            THROW 51170, N'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.', 1;
        IF @estado <> 'to_perform' THROW 51169, N'El servicio no está en estado para registrar la llegada.', 1;
        IF @ref < DATEADD(minute, -15, @inicio)
            THROW 51170, N'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.', 1;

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
        SET estado_cumplimiento = 'arrival_registered', id_tecnico_realiza = @id_tecnico, fecha_asignacion_tecnico = @ref, id_cuenta_asigna_tecnico = @recepcion
        WHERE id_solicitud_servicio = @id_solicitud_servicio;
        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
        VALUES (@id_solicitud_servicio, 'fulfillment', 'to_perform', 'arrival_registered',
                N'Llegada registrada con el técnico ' + CAST(@id_tecnico AS nvarchar(12)),
                'receptionist', @recepcion, NULL, @ref);

        SELECT ss.id_solicitud_servicio AS requestId, @folio AS folio,
               COALESCE(p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''), c.nombre + N' ' + c.apellido_paterno + ISNULL(N' ' + c.apellido_materno, N'')) AS customer,
               ss.nombre_servicio_congelado AS [service], ss.nombre_laboratorio_congelado AS laboratory,
               em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician,
               ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt, @ref AS arrivedAt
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

-- ============================================================ xd
-- 5b. Barrido de realizacion y resultado simulado (D-83, D-48, D-89, D-100; RN-39, RN-53) xd
-- ============================================================ xd
-- Interno (no se concede). Toma agenda_citas (reentrante; respeta la transaccion de quien llama y solo deshace la suya) y lee el reloj despues del candado. xd
-- No acudio: por realizar, pasado inicio + 15 minutos (estricto) y sin llegada; nunca toca pending_collection (la compra sin cobrar queda con la xd
-- etiqueta "Cobro vencido"). Realizado: con la llegada registrada, al terminar su hora. fecha_desenlace es el instante de la regla (el fin de la xd
-- hora; el primer milisegundo despues de inicio + 15), como dice el diccionario de outcome_at, para que un barrido tardio o una lectura (D-89) no xd
-- muevan el dia del desenlace. Al quedar Realizado se genera el resultado simulado version 1 en la misma operacion (D-48): resumen, referencia del xd
-- informe PDF simulado y datos de una grafica simulada; su contenido por servicio sigue abierto (PROVISIONAL (P-30)). Un cliente sin cuenta lo recibe xd
-- impreso en el laboratorio y no tiene portal (D-100); recepcion y caja nunca lo leen (RN-14) xd
CREATE OR ALTER PROCEDURE dbo.usp_realizar_servicios_con_referencia
    @fecha_referencia datetime2(3) = NULL,
    @id_paciente int = NULL,
    @id_solicitud_servicio int = NULL,
    @realizados int = NULL OUTPUT,
    @no_acudio int = NULL OUTPUT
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

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;

GO

-- Resultado de un servicio, solo para la persona de la reserva (o el tutor de su vinculo activo; RN-14, RN-53): la version mas alta. Recepcion y caja no xd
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
    DECLARE @r1 int, @r2 int;
    EXEC dbo.usp_realizar_servicios_con_referencia @fecha_referencia = @fecha_referencia, @id_solicitud_servicio = @id_solicitud_servicio,
         @realizados = @r1 OUTPUT, @no_acudio = @r2 OUTPUT;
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

CREATE OR ALTER PROCEDURE dbo.usp_ejecutar_barridos
    @retraso_reembolso_minutos int = 5
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @ref datetime2(3), @vencidas int, @marcadas int, @incompletas int, @completados int, @realizados int, @no_acudio int;
    -- Siempre abre su propia transaccion (el candado la exige, tambien bajo INSERT ... EXEC); solo deshace si es suya, porque un ROLLBACK dentro xd
    -- de INSERT ... EXEC daria 3915 y ocultaria el error real xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @retraso_reembolso_minutos IS NULL OR @retraso_reembolso_minutos < 1 OR @retraso_reembolso_minutos > 1440
            THROW 51009, N'El retraso de los reembolsos debe estar entre 1 y 1440 minutos.', 1;
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = SYSUTCDATETIME();

        SELECT @vencidas = COUNT(*) FROM dbo.cita AS c WHERE c.id_estado_cita = 1 AND c.fecha_limite_pago < @ref;
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref;
        EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref, @marcadas = @marcadas OUTPUT;
        EXEC dbo.usp_barrer_ventana_clinica @fecha_referencia = @ref, @marcadas = @incompletas OUTPUT;
        -- Servicios (019): No acudio y Realizado con su resultado simulado (D-83, D-48) xd
        EXEC dbo.usp_realizar_servicios_con_referencia @fecha_referencia = @ref, @realizados = @realizados OUTPUT, @no_acudio = @no_acudio OUTPUT;
        EXEC dbo.usp_procesar_reembolsos @fecha_referencia = @ref, @retraso_minutos = @retraso_reembolso_minutos, @completados = @completados OUTPUT;

        SELECT @vencidas AS expiredCount, @marcadas AS noShowCount, @completados AS completedRefunds;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;

GO

-- Alta o cambio de un servicio: una fila por campo (en el alta, todos con su valor nuevo; en el cambio, solo los que difieren). Las existencias de xd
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
        ('active', CONVERT(nvarchar(400), d.activo), CONVERT(nvarchar(400), i.activo))
    ) AS c (campo, anterior, nuevo)
    WHERE d.id_servicio IS NULL
       OR ISNULL(c.anterior, N'') COLLATE Latin1_General_BIN2 <> ISNULL(c.nuevo, N'') COLLATE Latin1_General_BIN2
       OR (c.anterior IS NULL AND c.nuevo IS NOT NULL) OR (c.anterior IS NOT NULL AND c.nuevo IS NULL);
END;

GO


-- ============================================================ xd
-- Retiro de objetos, en el orden de dependencias; cada uno se puede repetir xd
-- ============================================================ xd

-- Revision del administrador, incidencias del sistema y horario al llegar: sus GRANT y DENY se van con cada objeto xd
DROP PROCEDURE IF EXISTS dbo.usp_revisar_incidencia_servicio;
DROP PROCEDURE IF EXISTS dbo.usp_revisar_incidencia_servicio_con_referencia;
DROP VIEW IF EXISTS dbo.vw_admin_incidencias_servicio;
DROP PROCEDURE IF EXISTS dbo.usp_registrar_incidencias_sin_pago_con_referencia;
DROP FUNCTION IF EXISTS dbo.fn_momento_incidencia_sin_pago;
DROP FUNCTION IF EXISTS dbo.fn_horario_al_llegar;
DROP FUNCTION IF EXISTS dbo.fn_turno_de_instante;
DROP TRIGGER IF EXISTS dbo.trg_incidencia_servicio_sin_pagar_transiciones;
GO
-- La tabla se lleva sus llaves, restricciones, indice filtrado y el DENY de 019; ninguna otra tabla apunta a ella (la guarda lo comprobo) xd
DROP TABLE IF EXISTS dbo.incidencia_servicio_sin_pagar;
GO

-- Auxiliar de esta sesion: quita columnas con lo que las nombra (CHECK, DEFAULT, indices y estadisticas del usuario). Todo ALTER va en SQL dinamico xd
-- para que el lote compile aunque la columna ya no exista; un indice que no sea un indice comun (llave primaria o restriccion unica) detiene todo xd
IF OBJECT_ID(N'tempdb..#retirar_columnas') IS NOT NULL DROP PROCEDURE #retirar_columnas;
GO
CREATE PROCEDURE #retirar_columnas @tabla sysname, @columnas nvarchar(400)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id int = OBJECT_ID(@tabla), @col sysname, @sql nvarchar(max);
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT LTRIM(RTRIM(s.[value])) FROM STRING_SPLIT(@columnas, N',') AS s;
    OPEN c;
    FETCH NEXT FROM c INTO @col;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF COL_LENGTH(@tabla, @col) IS NOT NULL
        BEGIN
            DECLARE @patron nvarchar(300) = N'%[[]' + REPLACE(@col, N'_', N'[_]') + N']%';
            SET @sql = N'';
            -- CHECK que nombran la columna (de columna o de tabla) xd
            SELECT @sql += N'ALTER TABLE ' + @tabla + N' DROP CONSTRAINT ' + QUOTENAME(cc.name) + N';' + CHAR(10)
            FROM sys.check_constraints AS cc WHERE cc.parent_object_id = @id AND cc.definition LIKE @patron;
            -- DEFAULT de la columna xd
            SELECT @sql += N'ALTER TABLE ' + @tabla + N' DROP CONSTRAINT ' + QUOTENAME(dc.name) + N';' + CHAR(10)
            FROM sys.default_constraints AS dc WHERE dc.parent_object_id = @id AND dc.parent_column_id = COLUMNPROPERTY(@id, @col, 'ColumnId');
            -- Indices que usan la columna como llave, incluida o en su filtro; solo los indices comunes se quitan aqui xd
            IF EXISTS (SELECT 1 FROM sys.indexes AS i
                       WHERE i.object_id = @id AND (i.is_primary_key = 1 OR i.is_unique_constraint = 1)
                         AND (i.filter_definition LIKE @patron OR EXISTS (SELECT 1 FROM sys.index_columns AS ic
                                                                       WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id
                                                                         AND ic.column_id = COLUMNPROPERTY(@id, @col, 'ColumnId'))))
                THROW 51273, N'La migracion 036 se detiene: una llave primaria o restriccion unica usa una columna que se retira.', 1;
            SELECT @sql += N'DROP INDEX ' + QUOTENAME(i.name) + N' ON ' + @tabla + N';' + CHAR(10)
            FROM sys.indexes AS i
            WHERE i.object_id = @id AND i.is_primary_key = 0 AND i.is_unique_constraint = 0 AND i.type > 0
              AND (i.filter_definition LIKE @patron OR EXISTS (SELECT 1 FROM sys.index_columns AS ic
                                                              WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id
                                                                AND ic.column_id = COLUMNPROPERTY(@id, @col, 'ColumnId')));
            -- Estadisticas creadas por el usuario sobre la columna xd
            SELECT @sql += N'DROP STATISTICS ' + @tabla + N'.' + QUOTENAME(st.name) + N';' + CHAR(10)
            FROM sys.stats AS st
            WHERE st.object_id = @id AND st.user_created = 1
              AND EXISTS (SELECT 1 FROM sys.stats_columns AS sc WHERE sc.object_id = st.object_id AND sc.stats_id = st.stats_id
                                                                 AND sc.column_id = COLUMNPROPERTY(@id, @col, 'ColumnId'));
            SET @sql += N'ALTER TABLE ' + @tabla + N' DROP COLUMN ' + QUOTENAME(@col) + N';';
            EXEC sys.sp_executesql @sql;
        END;
        FETCH NEXT FROM c INTO @col;
    END;
    CLOSE c;
    DEALLOCATE c;
END;
GO

-- servicio: la bandera de pago posterior y la marca del personalizado, con sus dos CHECK, su indice filtrado y sus DEFAULT xd
EXEC #retirar_columnas @tabla = N'dbo.servicio', @columnas = N'es_personalizado, se_paga_antes';
GO
-- solicitud_servicio: la descripcion y el motivo del personalizado xd
EXEC #retirar_columnas @tabla = N'dbo.solicitud_servicio', @columnas = N'descripcion_personalizada, motivo_personalizado';
GO
-- turno: la marca de que la caja vende servicios de noche, con su CHECK y su DEFAULT xd
EXEC #retirar_columnas @tabla = N'dbo.turno', @columnas = N'caja_vende_servicios';
GO
DROP PROCEDURE IF EXISTS #retirar_columnas;
GO

-- Horario completo (D-110 retirado, D-83): toda solicitud tiene inicio, fin y turno. Un CHECK reemplaza al que admitia las tres columnas nulas; xd
-- no se hace ALTER COLUMN ... NOT NULL porque los CHECK de la rejilla y del fin y los indices sobre el inicio lo impiden xd
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_sin_horario_por_realizar' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT ck_solicitud_servicio_sin_horario_por_realizar;
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_horario_completo' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio')
             AND definition LIKE N'%IS NULL%')
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT ck_solicitud_servicio_horario_completo;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_horario_completo' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_horario_completo
        CHECK (fecha_inicio_programado IS NOT NULL AND fecha_fin_programado IS NOT NULL AND id_turno_programado IS NOT NULL);
GO

-- ============================================================ xd
-- Comprobacion final: nada retirado sigue vivo xd
-- ============================================================ xd
DECLARE @vivo nvarchar(max) = CONCAT(
    CASE WHEN OBJECT_ID(N'dbo.incidencia_servicio_sin_pagar') IS NOT NULL THEN N' tabla incidencia_servicio_sin_pagar' ELSE N'' END,
    CASE WHEN COL_LENGTH(N'dbo.servicio', N'es_personalizado') IS NOT NULL OR COL_LENGTH(N'dbo.servicio', N'se_paga_antes') IS NOT NULL THEN N' columnas de servicio' ELSE N'' END,
    CASE WHEN COL_LENGTH(N'dbo.solicitud_servicio', N'descripcion_personalizada') IS NOT NULL OR COL_LENGTH(N'dbo.solicitud_servicio', N'motivo_personalizado') IS NOT NULL THEN N' columnas de solicitud_servicio' ELSE N'' END,
    CASE WHEN COL_LENGTH(N'dbo.turno', N'caja_vende_servicios') IS NOT NULL THEN N' columna de turno' ELSE N'' END,
    CASE WHEN NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_horario_completo'
                            AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio') AND definition NOT LIKE N'%IS NULL)%'
                            AND is_not_trusted = 0 AND is_disabled = 0)
              OR EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_sin_horario_por_realizar')
         THEN N' CHECK de horario completo' ELSE N'' END,
    CASE WHEN OBJECT_ID(N'dbo.fn_turno_de_instante') IS NOT NULL OR OBJECT_ID(N'dbo.fn_horario_al_llegar') IS NOT NULL OR OBJECT_ID(N'dbo.fn_momento_incidencia_sin_pago') IS NOT NULL
              OR OBJECT_ID(N'dbo.usp_registrar_incidencias_sin_pago_con_referencia') IS NOT NULL OR OBJECT_ID(N'dbo.usp_revisar_incidencia_servicio') IS NOT NULL
              OR OBJECT_ID(N'dbo.usp_revisar_incidencia_servicio_con_referencia') IS NOT NULL OR OBJECT_ID(N'dbo.vw_admin_incidencias_servicio') IS NOT NULL THEN N' objetos' ELSE N'' END,
    (SELECT STRING_AGG(OBJECT_NAME(m.object_id), N', ') FROM sys.sql_modules AS m
     WHERE m.definition LIKE N'%incidencia[_]servicio[_]sin[_]pagar%' OR m.definition LIKE N'%es[_]personalizado%' OR m.definition LIKE N'%se[_]paga[_]antes%'
        OR m.definition LIKE N'%descripcion[_]personalizada%' OR m.definition LIKE N'%motivo[_]personalizado%' OR m.definition LIKE N'%caja[_]vende[_]servicios%'
        OR m.definition LIKE N'%fn[_]turno[_]de[_]instante%'));
IF LEN(@vivo) > 0
BEGIN
    DECLARE @msg2 nvarchar(2048) = LEFT(CONCAT(N'La migracion 036 termino con algo retirado todavia vivo:', @vivo), 2048);
    THROW 51274, @msg2, 1;
END;
GO
PRINT N'036_retirar_pago_posterior_servicio_personalizado: aplicada';
GO
