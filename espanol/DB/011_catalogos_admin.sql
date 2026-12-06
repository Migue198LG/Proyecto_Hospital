/*
  011_catalogos_admin.sql xd
  Catalogos del administrador (SPEC-017, modulo M8): especialidades, servicios y servicio personalizado, medicamentos con sus entradas y ajustes
  de existencia, consultorios, y lecturas de cada catalogo, de la ocupacion de consultorios y de los horarios xd
  Se puede volver a correr: su unico cambio de esquema es la columna fecha_retiro de especialidad_servicio (idempotente, mas abajo) y todo lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos (solo 51040 a 51048; 51049 queda reservado sin usar): 51040 la cuenta de administrador de la demostracion no esta
  disponible (D-87; error del servidor), 51041 datos faltantes o invalidos, 51042 el registro no existe, 51043 nombre o codigo repetido o codigo que no
  puede cambiar, 51044 la especialidad no se puede desactivar, 51045 regla de servicios (personalizado, ambito o ligas),
  51046 regla de medicamentos (fraccion o antibiotico), 51047 el consultorio lo usa un bloque de horario vigente, 51048 la existencia quedaria
  negativa o falta el motivo del ajuste; la agenda ocupada reusa 51010 xd
  Reglas: RN-18 (al menos diez especialidades activas), RN-19, D-62 (altas y bajas de especialidades), RN-37/RN-38/D-83/D-96 (un servicio de especialidad se liga
  a una o varias especialidades, y su laboratorio es el de la especialidad que se elige al reservarlo; uno general a ninguna), D-39 (servicio personalizado con precio fijo de 100.00 y nunca en linea; quien lo cambia despues es P-02,
  aqui no se cambia), RN-60/RN-61 (fraccion, receta derivada y antibiotico solo en IV), D-24/PRN-03 (la existencia solo cambia por movimientos de
  movimiento_inventario; todo ajuste lleva motivo), D-73 (un consultorio con bloques vigentes no se desactiva), D-62 y D-86 (alcance de las operaciones; las que el lienzo no muestra y la existencia siguen abiertas en P-02 y en SPEC-017),
  D-51 (la aplicacion solo ejecuta procedimientos y lee vistas), D-87 (el actor de la demostracion es ADM-00001, indicado por identificador institucional) xd
  Contrato con el servidor: los procedimientos publicos se llaman FUERA de una transaccion abierta; un rechazo deshace por completo la
  transaccion de quien llama (SET XACT_ABORT ON y ROLLBACK en el CATCH), salvo usp_aplicar_movimiento_inventario, que respeta la ajena xd
  Lecturas decididas aqui y registradas en SPEC-017: una especialidad no se desactiva con servicios activos, tecnicos activos o servicios
  pagados por realizarse en su laboratorio (D-78, D-84); un servicio de especialidad no se liga a una especialidad inactiva; las ligas
  especialidad_servicio nunca se borran: las vigentes (fecha_retiro nula) siguen el estado del servicio y las que dejo un cambio de ambito o de lista de especialidades se marcan con fecha_retiro y activo = 0; no quedan menos de tres servicios
  activos distintos del personalizado (RN-18); un texto de solo espacios, tabuladores o saltos de linea esta en blanco xd
  Fuera de esta migracion: ausencias de doctores (ADM-10), la bitacora de cambios del catalogo (ADM-28, propuesta del lienzo) y "Quitar bloque" (ADM-11) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Unico cambio de esquema: fecha_retiro marca las ligas que dejo un cambio de ambito o de lista de especialidades. Una liga vigente la tiene nula (activa o inactiva
-- segun el servicio), asi que las especialidades de un servicio inactivo se leen de sus ligas vigentes y no se infieren del estado de la liga. Idempotente xd
IF COL_LENGTH('dbo.especialidad_servicio', 'fecha_retiro') IS NULL
    ALTER TABLE dbo.especialidad_servicio ADD fecha_retiro datetime2(3) NULL;
GO
-- Una base armada con la version anterior de este archivo: una liga inactiva de un servicio que tiene otra activa es una liga retirada xd
IF COL_LENGTH('dbo.especialidad_servicio', 'fecha_retiro') IS NOT NULL
    EXEC (N'UPDATE es SET fecha_retiro = SYSUTCDATETIME() FROM dbo.especialidad_servicio AS es
            WHERE es.activo = 0 AND es.fecha_retiro IS NULL
              AND EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS o WHERE o.id_servicio = es.id_servicio AND o.activo = 1 AND o.id_especialidad_servicio <> es.id_especialidad_servicio);');
GO

-- ============================================================ xd
-- Ayudantes internos (no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Cuenta del administrador activo con ese identificador institucional; nulo si no existe, esta inactiva o es de otro rol xd
CREATE OR ALTER FUNCTION dbo.fn_cuenta_administrador (@identificador varchar(20))
RETURNS int
AS
BEGIN
    DECLARE @cuenta int;
    SELECT @cuenta = cu.id_cuenta_usuario
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE cu.identificador_institucional = @identificador AND cu.activo = 1 AND r.codigo = 'administrator';
    RETURN @cuenta;
END;
GO

-- Recorta espacios, tabuladores y saltos de linea de los dos extremos (LTRIM y RTRIM solo quitan espacios); un texto en blanco queda vacio xd
CREATE OR ALTER FUNCTION dbo.fn_texto_limpio (@texto nvarchar(4000))
RETURNS nvarchar(4000)
AS
BEGIN
    IF @texto IS NULL RETURN NULL;
    DECLARE @patron nvarchar(20) = N'%[^ ' + NCHAR(9) + NCHAR(10) + NCHAR(13) + N']%';
    DECLARE @i int = PATINDEX(@patron, @texto);
    IF @i = 0 RETURN N'';
    DECLARE @j int = PATINDEX(@patron, REVERSE(@texto));
    -- El centinela se concatena sobre nvarchar(max): con 4000 caracteres, nvarchar(4000) + N'x' se truncaria y perderia el centinela xd
    RETURN SUBSTRING(@texto, @i, LEN(CAST(@texto AS nvarchar(max)) + N'x') - 1 - @j - @i + 2);
END;
GO

-- Vuelve a comprobar el rol en cada llamada: sin identificador es dato faltante; si no es un administrador activo se rechaza antes de leer o escribir xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_administrador
    @identificador varchar(20),
    @cuenta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador IS NULL THROW 51041, N'Falta el identificador del administrador.', 1;
    SET @cuenta = dbo.fn_cuenta_administrador(@identificador);
    IF @cuenta IS NULL THROW 51040, N'La cuenta no está autorizada para cambiar los catálogos.', 1;
END;
GO

-- ============================================================ xd
-- Especialidades (D-62) xd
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
                     AND ((ss.estado_cumplimiento = 'to_perform' AND DATEADD(minute, 15, ss.fecha_inicio_programado) >= @ref)
                              OR (ss.estado_cumplimiento = 'arrival_registered' AND ss.fecha_fin_programado > @ref)))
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
                         AND ((ss.estado_cumplimiento = 'to_perform' AND DATEADD(minute, 15, ss.fecha_inicio_programado) >= @ref)
                              OR (ss.estado_cumplimiento = 'arrival_registered' AND ss.fecha_fin_programado > @ref)))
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
                           WHERE ((ss.estado_cumplimiento = 'to_perform' AND DATEADD(minute, 15, ss.fecha_inicio_programado) >= @ref)
                                  OR (ss.estado_cumplimiento = 'arrival_registered' AND ss.fecha_fin_programado > @ref))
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

CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_especialidad
    @identificador_administrador varchar(20),
    @id_especialidad smallint,
    @activo bit
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_estado_especialidad_con_referencia
        @identificador_administrador = @identificador_administrador, @id_especialidad = @id_especialidad, @activo = @activo, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Servicios y servicio personalizado (RF-23, RN-37, RN-38, D-39, D-83) xd
-- ============================================================ xd

-- Lee y valida la lista de especialidades de un servicio (D-96): un arreglo JSON de enteros, por ejemplo [3,7]. Sin lista (nula o en blanco) devuelve
-- nulo y cero; con lista, rechaza con 51041 lo que no es un arreglo JSON, lo que no son enteros de 1 a 32767, mas de 50 elementos y repetidos,
-- y devuelve la lista normalizada (ordenada, sin espacios) y cuantas son. No comprueba que existan ni que esten activas: eso lo hace quien llama.
-- Interno: no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_leer_ids_especialidad
    @lista nvarchar(4000),
    @normalizada nvarchar(4000) OUTPUT,
    @cuantas int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @lista = dbo.fn_texto_limpio(@lista);
    SET @normalizada = NULL;
    SET @cuantas = 0;
    IF @lista IS NULL OR @lista = N'' RETURN;
    IF ISJSON(@lista) <> 1 OR LEFT(@lista, 1) <> N'['
        THROW 51041, N'La lista de especialidades debe ser un arreglo JSON de números enteros, por ejemplo [3,7].', 1;
    -- Primero la forma (solo cifras, a lo sumo cinco) y despues el valor, para que la conversion no falle en un numero enorme xd
    IF EXISTS (SELECT 1 FROM OPENJSON(@lista) AS j WHERE j.[type] <> 2 OR j.[value] LIKE N'%[^0-9]%' OR LEN(j.[value]) > 5)
        THROW 51041, N'La lista de especialidades solo admite números enteros.', 1;
    IF EXISTS (SELECT 1 FROM OPENJSON(@lista) AS j WHERE CAST(j.[value] AS int) NOT BETWEEN 1 AND 32767)
        THROW 51041, N'La lista de especialidades trae un identificador que no es válido.', 1;
    SELECT @cuantas = COUNT(*) FROM OPENJSON(@lista);
    IF @cuantas > 50 THROW 51041, N'La lista de especialidades admite hasta 50 elementos.', 1;
    IF @cuantas <> (SELECT COUNT(DISTINCT CAST(j.[value] AS int)) FROM OPENJSON(@lista) AS j)
        THROW 51041, N'La lista de especialidades trae identificadores repetidos.', 1;
    SELECT @normalizada = N'[' + ISNULL(STRING_AGG(CAST(CAST(j.[value] AS int) AS nvarchar(5)), N',') WITHIN GROUP (ORDER BY CAST(j.[value] AS int)), N'') + N']'
    FROM OPENJSON(@lista) AS j;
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
        INSERT INTO dbo.servicio (nombre, precio, ambito, descripcion, reservable_en_linea, requiere_receta, es_personalizado, activo)
        VALUES (@nombre, @precio, @ambito, @descripcion, @reservable_en_linea, @requiere_receta, 0, 1);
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
    @requiere_receta bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @n_ant nvarchar(80), @p_ant decimal(12,2), @a_ant varchar(10), @d_ant nvarchar(300), @r_ant bit, @act_ant bit, @pers bit, @rr_ant bit;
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
               @r_ant = s.reservable_en_linea, @act_ant = s.activo, @pers = s.es_personalizado, @rr_ant = s.requiere_receta
        FROM dbo.servicio AS s WITH (UPDLOCK, HOLDLOCK) WHERE s.id_servicio = @id_servicio;
        IF @id_encontrado IS NULL THROW 51042, N'El servicio no existe.', 1;

        -- Servicio personalizado: solo la descripcion cambia xd
        IF @pers = 1 AND (@nombre IS NOT NULL OR @precio IS NOT NULL OR @ambito IS NOT NULL OR @ids_especialidad IS NOT NULL
                          OR @reservable_en_linea IS NOT NULL OR @activo IS NOT NULL OR @requiere_receta IS NOT NULL)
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
        IF @mueve = 1 AND EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss WHERE ss.id_servicio = @id_servicio AND ss.estado_cumplimiento IN ('to_perform', 'arrival_registered'))
            THROW 51045, N'El servicio tiene reservas pagadas por realizarse; no se cambia su ámbito hasta que se realicen.', 1;
        -- Quitar una especialidad: ninguna reserva por realizarse congelada en su laboratorio (ciclo del servicio, D-83; RN-39: por realizarse protege
        -- hasta inicio + 15 minutos inclusive; con la llegada registrada, hasta el fin de su hora; las mismas ventanas que la desactivacion de la especialidad) xd
        IF @mueve = 0 AND @a_ant = 'specialty' AND @cambia_lista = 1
        BEGIN
            SET @ref = SYSUTCDATETIME();
            IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                       WHERE ss.id_servicio = @id_servicio
                         AND ((ss.estado_cumplimiento = 'to_perform' AND DATEADD(minute, 15, ss.fecha_inicio_programado) >= @ref)
                              OR (ss.estado_cumplimiento = 'arrival_registered' AND ss.fecha_fin_programado > @ref))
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

-- ============================================================ xd
-- Farmacia (RN-60, RN-61) xd
-- ============================================================ xd

-- Alta de un medicamento con existencia cero; la receta se deduce de la fraccion (I a IV la piden, V y VI no) y la marca de
-- antibiotico solo se acepta en la fraccion IV xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_medicamento
    @identificador_administrador varchar(20),
    @nombre nvarchar(400),
    @presentacion nvarchar(400),
    @unidad_venta nvarchar(400),
    @precio_unitario decimal(12,2),
    @clase_dispensacion varchar(10),
    @es_antibiotico bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id int, @receta bit;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @presentacion = dbo.fn_texto_limpio(@presentacion);
        SET @unidad_venta = dbo.fn_texto_limpio(@unidad_venta);
        SET @es_antibiotico = ISNULL(@es_antibiotico, 0);
        IF ISNULL(@nombre, N'') = N'' OR ISNULL(@presentacion, N'') = N'' OR ISNULL(@unidad_venta, N'') = N'' OR @precio_unitario IS NULL OR @clase_dispensacion IS NULL
            THROW 51041, N'Faltan datos obligatorios del medicamento.', 1;
        IF @precio_unitario <= 0 THROW 51041, N'El precio del medicamento debe ser mayor que cero.', 1;
        IF LEN(@nombre) > 120 OR LEN(@presentacion) > 80 OR LEN(@unidad_venta) > 30 THROW 51041, N'El nombre admite hasta 120 caracteres, la presentación 80 y la unidad de venta 30.', 1;
        IF @clase_dispensacion NOT IN ('I', 'II', 'III', 'IV', 'V', 'VI') THROW 51046, N'La fracción del medicamento no es válida.', 1;
        IF @es_antibiotico = 1 AND @clase_dispensacion <> 'IV' THROW 51046, N'La marca de antibiótico solo se acepta en la fracción IV.', 1;
        IF EXISTS (SELECT 1 FROM dbo.medicamento AS m WHERE m.nombre = @nombre AND m.presentacion = @presentacion)
            THROW 51043, N'Ya existe un medicamento con ese nombre y esa presentación.', 1;
        SET @receta = CASE WHEN @clase_dispensacion IN ('I', 'II', 'III', 'IV') THEN 1 ELSE 0 END;

        INSERT INTO dbo.medicamento (nombre, presentacion, unidad_venta, precio_unitario, existencia, clase_dispensacion, requiere_receta, es_antibiotico, activo)
        VALUES (@nombre, @presentacion, @unidad_venta, @precio_unitario, 0, @clase_dispensacion, @receta, @es_antibiotico, 1);
        SET @id = SCOPE_IDENTITY();
        SELECT @id AS medicationId, @nombre AS name, @clase_dispensacion AS fraction, @receta AS prescriptionRequired, @es_antibiotico AS antibiotic, CAST(0 AS int) AS stock;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51043, N'Ya existe un medicamento con ese nombre y esa presentación.', 1;
        THROW;
    END CATCH;
END;
GO

-- Unico lugar que cambia la existencia por entradas y ajustes: inserta el movimiento y actualiza la existencia en cache en la misma
-- transaccion, con el renglon del medicamento bloqueado (UPDLOCK, HOLDLOCK) para que dos ajustes simultaneos no dejen existencia negativa.
-- Neutral respecto al actor (la cuenta debe existir y estar activa); no se concede a la aplicacion: la aplicacion usa los envoltorios
-- usp_registrar_entrada_inventario y usp_registrar_ajuste_inventario, que exigen un administrador activo. 'entry' suma una cantidad positiva; 'adjustment' suma o resta
-- (cantidad distinta de cero) y exige un motivo xd
CREATE OR ALTER PROCEDURE dbo.usp_aplicar_movimiento_inventario
    @id_medicamento int,
    @tipo_movimiento varchar(12),
    @cantidad int,
    @motivo nvarchar(4000) = NULL,
    @id_cuenta_actor int
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @existencia int;
    BEGIN TRY
        SET @motivo = NULLIF(dbo.fn_texto_limpio(@motivo), N'');
        IF @id_medicamento IS NULL OR @cantidad IS NULL OR @id_cuenta_actor IS NULL OR @tipo_movimiento IS NULL
            THROW 51041, N'Faltan datos obligatorios del movimiento de inventario.', 1;
        IF LEN(@motivo) > 300 THROW 51041, N'El motivo admite hasta 300 caracteres.', 1;
        IF @tipo_movimiento NOT IN ('entry', 'adjustment') THROW 51041, N'El tipo de movimiento no es válido.', 1;
        IF @cantidad = 0 OR (@tipo_movimiento = 'entry' AND @cantidad < 0) THROW 51041, N'La cantidad del movimiento no es válida.', 1;
        IF @tipo_movimiento = 'adjustment' AND @motivo IS NULL THROW 51048, N'El ajuste de inventario exige un motivo.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1)
            THROW 51040, N'La cuenta no está autorizada para mover el inventario.', 1;

        IF @propia = 1 BEGIN TRANSACTION;
        SELECT @existencia = m.existencia FROM dbo.medicamento AS m WITH (UPDLOCK, HOLDLOCK) WHERE m.id_medicamento = @id_medicamento;
        IF @existencia IS NULL THROW 51042, N'El medicamento no existe.', 1;
        -- La suma se hace en bigint: una cantidad enorme se rechaza con un numero del modulo y no con el error 8115 del motor xd
        IF CAST(@existencia AS bigint) + @cantidad > 2147483647 THROW 51041, N'La cantidad hace que la existencia pase del máximo permitido.', 1;
        IF CAST(@existencia AS bigint) + @cantidad < 0 THROW 51048, N'La existencia no puede quedar negativa.', 1;

        INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, motivo, tipo_creador, id_cuenta_creacion)
        VALUES (@id_medicamento, @tipo_movimiento, @cantidad, @motivo, 'account', @id_cuenta_actor);
        UPDATE dbo.medicamento SET existencia = existencia + @cantidad WHERE id_medicamento = @id_medicamento;
        IF @propia = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Edita precio, unidad de venta, fraccion y marca de antibiotico; un valor nulo deja el campo como esta. La receta se vuelve a derivar de la
-- fraccion resultante y la marca de antibiotico se valida contra esa fraccion (si la fraccion deja de ser IV, hay que enviar la marca en 0).
-- El precio nuevo aplica a ventas nuevas; la existencia no se toca aqui xd
CREATE OR ALTER PROCEDURE dbo.usp_editar_medicamento
    @identificador_administrador varchar(20),
    @id_medicamento int,
    @precio_unitario decimal(12,2) = NULL,
    @unidad_venta nvarchar(400) = NULL,
    @clase_dispensacion varchar(10) = NULL,
    @es_antibiotico bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id int, @precio_ant decimal(12,2), @unidad_ant nvarchar(30), @clase_ant varchar(3), @anti_ant bit, @clase varchar(3), @anti bit, @receta bit;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @id_medicamento IS NULL THROW 51041, N'Falta el medicamento.', 1;
        SET @unidad_venta = dbo.fn_texto_limpio(@unidad_venta);
        IF @unidad_venta = N'' THROW 51041, N'La unidad de venta no puede quedar vacía.', 1;
        IF LEN(@unidad_venta) > 30 THROW 51041, N'La unidad de venta admite hasta 30 caracteres.', 1;
        IF @precio_unitario IS NOT NULL AND @precio_unitario <= 0 THROW 51041, N'El precio del medicamento debe ser mayor que cero.', 1;
        IF @clase_dispensacion IS NOT NULL AND @clase_dispensacion NOT IN ('I', 'II', 'III', 'IV', 'V', 'VI') THROW 51046, N'La fracción del medicamento no es válida.', 1;

        BEGIN TRANSACTION;
        SELECT @id = m.id_medicamento, @precio_ant = m.precio_unitario, @unidad_ant = m.unidad_venta, @clase_ant = m.clase_dispensacion, @anti_ant = m.es_antibiotico
        FROM dbo.medicamento AS m WITH (UPDLOCK, HOLDLOCK) WHERE m.id_medicamento = @id_medicamento;
        IF @id IS NULL THROW 51042, N'El medicamento no existe.', 1;
        SET @clase = ISNULL(@clase_dispensacion, @clase_ant);
        SET @anti = ISNULL(@es_antibiotico, @anti_ant);
        IF @anti = 1 AND @clase <> 'IV' THROW 51046, N'La marca de antibiótico solo se acepta en la fracción IV.', 1;
        SET @receta = CASE WHEN @clase IN ('I', 'II', 'III', 'IV') THEN 1 ELSE 0 END;
        UPDATE dbo.medicamento
        SET precio_unitario = ISNULL(@precio_unitario, @precio_ant), unidad_venta = ISNULL(@unidad_venta, @unidad_ant),
            clase_dispensacion = @clase, requiere_receta = @receta, es_antibiotico = @anti
        WHERE id_medicamento = @id_medicamento;
        COMMIT TRANSACTION;
        SELECT m.id_medicamento AS medicationId, m.nombre AS name, m.precio_unitario AS unitPrice, m.unidad_venta AS saleUnit, m.clase_dispensacion AS fraction,
               m.requiere_receta AS prescriptionRequired, m.es_antibiotico AS antibiotic, m.existencia AS stock, m.activo AS active
        FROM dbo.medicamento AS m WHERE m.id_medicamento = @id_medicamento;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Desactiva o reactiva un medicamento (nunca se borra); no toca la existencia ni los movimientos xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_medicamento
    @identificador_administrador varchar(20),
    @id_medicamento int,
    @activo bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id int;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @id_medicamento IS NULL OR @activo IS NULL THROW 51041, N'Faltan datos obligatorios del cambio de estado.', 1;
        BEGIN TRANSACTION;
        SELECT @id = m.id_medicamento FROM dbo.medicamento AS m WITH (UPDLOCK, HOLDLOCK) WHERE m.id_medicamento = @id_medicamento;
        IF @id IS NULL THROW 51042, N'El medicamento no existe.', 1;
        UPDATE dbo.medicamento SET activo = @activo WHERE id_medicamento = @id_medicamento AND activo <> @activo;
        COMMIT TRANSACTION;
        SELECT m.id_medicamento AS medicationId, m.nombre AS name, m.activo AS active FROM dbo.medicamento AS m WHERE m.id_medicamento = @id_medicamento;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Entrada de inventario: suma una cantidad positiva. Envoltorio con el administrador de la demostracion (D-87) sobre el procedimiento interno xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_entrada_inventario
    @identificador_administrador varchar(20),
    @id_medicamento int,
    @cantidad int,
    @motivo nvarchar(4000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = @id_medicamento, @tipo_movimiento = 'entry', @cantidad = @cantidad, @motivo = @motivo, @id_cuenta_actor = @cuenta;
    SELECT m.id_medicamento AS medicationId, m.existencia AS stock FROM dbo.medicamento AS m WHERE m.id_medicamento = @id_medicamento;
END;
GO

-- Ajuste de inventario: cantidad distinta de cero (positiva o negativa) y motivo obligatorio; nunca deja la existencia negativa xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_ajuste_inventario
    @identificador_administrador varchar(20),
    @id_medicamento int,
    @cantidad int,
    @motivo nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = @id_medicamento, @tipo_movimiento = 'adjustment', @cantidad = @cantidad, @motivo = @motivo, @id_cuenta_actor = @cuenta;
    SELECT m.id_medicamento AS medicationId, m.existencia AS stock FROM dbo.medicamento AS m WHERE m.id_medicamento = @id_medicamento;
END;
GO

-- ============================================================ xd
-- Consultorios (D-73) xd
-- ============================================================ xd

-- Alta de un consultorio activo; el codigo es unico xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_consultorio
    @identificador_administrador varchar(20),
    @codigo varchar(50),
    @nombre nvarchar(200),
    @piso smallint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id smallint;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        SET @codigo = dbo.fn_texto_limpio(@codigo);
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        IF ISNULL(@codigo, '') = '' OR ISNULL(@nombre, N'') = N'' THROW 51041, N'Faltan datos obligatorios del consultorio.', 1;
        IF LEN(@codigo) > 10 OR LEN(@nombre) > 60 THROW 51041, N'El código admite hasta 10 caracteres y el nombre hasta 60.', 1;
        IF EXISTS (SELECT 1 FROM dbo.consultorio AS c WHERE c.codigo = @codigo) THROW 51043, N'Ya existe un consultorio con ese código.', 1;
        INSERT INTO dbo.consultorio (codigo, nombre, piso, activo) VALUES (@codigo, @nombre, @piso, 1);
        SET @id = SCOPE_IDENTITY();
        SELECT @id AS roomId, @codigo AS code, @nombre AS name, @piso AS floor, CAST(1 AS bit) AS active;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51043, N'Ya existe un consultorio con ese código.', 1;
        THROW;
    END CATCH;
END;
GO

-- Edita codigo, nombre y piso; un valor nulo deja el campo como esta xd
CREATE OR ALTER PROCEDURE dbo.usp_editar_consultorio
    @identificador_administrador varchar(20),
    @id_consultorio smallint,
    @codigo varchar(50) = NULL,
    @nombre nvarchar(200) = NULL,
    @piso smallint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @id smallint;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @id_consultorio IS NULL THROW 51041, N'Falta el consultorio.', 1;
        SET @codigo = dbo.fn_texto_limpio(@codigo);
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        IF @codigo = '' OR @nombre = N'' THROW 51041, N'El código y el nombre no pueden quedar vacíos.', 1;
        IF LEN(@codigo) > 10 OR LEN(@nombre) > 60 THROW 51041, N'El código admite hasta 10 caracteres y el nombre hasta 60.', 1;
        BEGIN TRANSACTION;
        SELECT @id = c.id_consultorio FROM dbo.consultorio AS c WITH (UPDLOCK, HOLDLOCK) WHERE c.id_consultorio = @id_consultorio;
        IF @id IS NULL THROW 51042, N'El consultorio no existe.', 1;
        IF @codigo IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.consultorio AS c WHERE c.codigo = @codigo AND c.id_consultorio <> @id_consultorio)
            THROW 51043, N'Ya existe un consultorio con ese código.', 1;
        UPDATE dbo.consultorio SET codigo = ISNULL(@codigo, codigo), nombre = ISNULL(@nombre, nombre), piso = ISNULL(@piso, piso)
        WHERE id_consultorio = @id_consultorio;
        COMMIT TRANSACTION;
        SELECT c.id_consultorio AS roomId, c.codigo AS code, c.nombre AS name, c.piso AS floor, c.activo AS active FROM dbo.consultorio AS c WHERE c.id_consultorio = @id_consultorio;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51043, N'Ya existe un consultorio con ese código.', 1;
        THROW;
    END CATCH;
END;
GO

-- Desactiva o reactiva con referencia de tiempo explicita. Un consultorio usado por un bloque de horario vigente (sin fecha de fin o con fin
-- desde hoy, en hora local) no se desactiva (D-73). Toma el candado agenda_citas para no cruzarse con un bloque que se crea al mismo tiempo.
-- Interno: no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_consultorio_con_referencia
    @identificador_administrador varchar(20),
    @id_consultorio smallint,
    @activo bit,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @rc int, @hoy date, @actual bit;
    BEGIN TRY
        EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
        IF @id_consultorio IS NULL OR @activo IS NULL THROW 51041, N'Faltan datos obligatorios del cambio de estado.', 1;
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @hoy = CAST(dbo.fn_hora_local(ISNULL(@fecha_referencia, SYSUTCDATETIME())) AS date);
        SELECT @actual = c.activo FROM dbo.consultorio AS c WITH (UPDLOCK, HOLDLOCK) WHERE c.id_consultorio = @id_consultorio;
        IF @actual IS NULL THROW 51042, N'El consultorio no existe.', 1;
        IF @actual <> @activo
        BEGIN
            IF @activo = 0 AND EXISTS (SELECT 1 FROM dbo.bloque_horario AS b WHERE b.id_consultorio = @id_consultorio AND (b.fecha_vigencia_fin IS NULL OR b.fecha_vigencia_fin >= @hoy))
                THROW 51047, N'El consultorio lo usa un bloque de horario vigente y no se puede desactivar.', 1;
            UPDATE dbo.consultorio SET activo = @activo WHERE id_consultorio = @id_consultorio;
        END;
        COMMIT TRANSACTION;
        SELECT c.id_consultorio AS roomId, c.codigo AS code, c.activo AS active FROM dbo.consultorio AS c WHERE c.id_consultorio = @id_consultorio;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_consultorio
    @identificador_administrador varchar(20),
    @id_consultorio smallint,
    @activo bit
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_estado_consultorio_con_referencia
        @identificador_administrador = @identificador_administrador, @id_consultorio = @id_consultorio, @activo = @activo, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Vistas de lectura del administrador (alias de la API en ingles) xd
-- ============================================================ xd

CREATE OR ALTER VIEW dbo.vw_admin_especialidades
AS
SELECT e.id_especialidad AS specialtyId,
       e.nombre AS name,
       e.codigo_institucional AS code,
       e.precio_consulta AS price,
       e.activo AS active,
       (SELECT COUNT(*) FROM dbo.doctor AS d WHERE d.id_especialidad = e.id_especialidad AND d.activo = 1) AS activeDoctors
FROM dbo.especialidad AS e;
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
       l.especialidades_activas AS specialtyActive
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

CREATE OR ALTER VIEW dbo.vw_admin_medicamentos
AS
SELECT m.id_medicamento AS medicationId,
       m.nombre AS name,
       m.presentacion AS presentation,
       m.unidad_venta AS saleUnit,
       m.precio_unitario AS unitPrice,
       m.existencia AS stock,
       m.clase_dispensacion AS fraction,
       m.requiere_receta AS prescriptionRequired,
       m.es_antibiotico AS antibiotic,
       m.activo AS active
FROM dbo.medicamento AS m;
GO

-- Historial de movimientos de solo lectura xd
CREATE OR ALTER VIEW dbo.vw_admin_movimientos_inventario
AS
SELECT mv.id_movimiento_inventario AS movementId,
       mv.id_medicamento AS medicationId,
       m.nombre AS medication,
       mv.tipo_movimiento AS type,
       mv.cantidad AS quantity,
       mv.motivo AS reason,
       mv.tipo_creador AS creatorType,
       cu.identificador_institucional AS actor,
       mv.fecha_creacion AS createdAt
FROM dbo.movimiento_inventario AS mv
JOIN dbo.medicamento AS m ON m.id_medicamento = mv.id_medicamento
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = mv.id_cuenta_creacion;
GO

-- Consultorios con el numero de bloques de horario vigentes que los usan xd
CREATE OR ALTER VIEW dbo.vw_admin_consultorios
AS
SELECT c.id_consultorio AS roomId, c.codigo AS code, c.nombre AS name, c.piso AS floor, c.activo AS active,
       (SELECT COUNT(*) FROM dbo.bloque_horario AS b WHERE b.id_consultorio = c.id_consultorio
          AND (b.fecha_vigencia_fin IS NULL OR b.fecha_vigencia_fin >= CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date))) AS activeBlocks
FROM dbo.consultorio AS c;
GO

-- Ocupacion de cada consultorio por turno y dia: una fila por bloque, con el doctor y su vigencia; no crea ni cambia asignaciones xd
CREATE OR ALTER VIEW dbo.vw_admin_consultorios_ocupacion
AS
SELECT b.id_consultorio AS roomId,
       c.codigo AS roomCode,
       t.codigo AS shift,
       b.dia_semana AS weekday,
       b.id_bloque_horario AS blockId,
       b.id_doctor AS doctorId,
       dbo.fn_nombre_doctor(b.id_doctor) AS doctor,
       b.fecha_vigencia_inicio AS validFrom,
       b.fecha_vigencia_fin AS validTo
FROM dbo.bloque_horario AS b
JOIN dbo.consultorio AS c ON c.id_consultorio = b.id_consultorio
JOIN dbo.turno AS t ON t.id_turno = b.id_turno;
GO

-- Bloques de cada doctor con su consultorio y vigencia (UI-A03, lectura) xd
CREATE OR ALTER VIEW dbo.vw_admin_horarios_doctor
AS
SELECT b.id_doctor AS doctorId,
       dbo.fn_nombre_doctor(b.id_doctor) AS doctor,
       b.id_bloque_horario AS blockId,
       b.dia_semana AS weekday,
       t.codigo AS shift,
       b.hora_inicio AS startTime,
       b.hora_fin AS endTime,
       c.codigo AS roomCode,
       b.fecha_vigencia_inicio AS validFrom,
       b.fecha_vigencia_fin AS validTo
FROM dbo.bloque_horario AS b
JOIN dbo.turno AS t ON t.id_turno = b.id_turno
JOIN dbo.consultorio AS c ON c.id_consultorio = b.id_consultorio;
GO

-- Permisos de la aplicacion para este modulo; van aqui y no en 006_permisos.sql porque 006 corre antes de 011 en el script unico.
-- No se conceden: los ayudantes, los procedimientos con referencia de tiempo ni usp_aplicar_movimiento_inventario xd
GRANT EXECUTE ON OBJECT::dbo.usp_crear_especialidad TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_editar_especialidad TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_estado_especialidad TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_crear_servicio TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_editar_servicio TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_crear_medicamento TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_editar_medicamento TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_estado_medicamento TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_entrada_inventario TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_ajuste_inventario TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_crear_consultorio TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_editar_consultorio TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_estado_consultorio TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_admin_especialidades TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_admin_servicios TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_admin_medicamentos TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_admin_movimientos_inventario TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_admin_consultorios TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_admin_consultorios_ocupacion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_admin_horarios_doctor TO rol_portal_paciente;
GO
