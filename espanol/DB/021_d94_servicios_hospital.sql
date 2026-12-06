/*
  021_d94_servicios_hospital.sql xd
  Compra de servicios en el hospital (D-94 fase 9, PR-C; D-105 a D-111): registro de la compra por recepcion (P1), reprogramacion de una compra no cobrada
  (P2), venta de caja con servicios (P3, CREATE OR ALTER de la venta de 012), revision de la incidencia por el administrador (P5) y las lecturas de
  recepcion, caja y administracion. Depende de 012 (venta) y de 019 (carril servicios-a: servicio.se_paga_antes, turno.caja_vende_servicios, el estado
  pending_collection, el horario nulo, reserva_servicio.clave_registro, el aspecto payment de la bitacora, incidencia_servicio_sin_pagar y las funciones
  fn_pago_solicitud, fn_turno_de_instante, fn_primer_inicio_servicio, fn_turno_servicio y fn_laboratorio_servicio) xd
  Se puede volver a correr: todo es CREATE OR ALTER y GRANT; no cambia el esquema xd
  Errores de negocio (bloque 51120 a 51139): 51120 de noche la caja vende solo medicamentos y recepcion no registra compras (D-94 punto 1, D-106),
  51121 un servicio que se paga antes ya paso su inicio + 15 min sin cobrarse (D-94 punto 5, D-109), 51123 la solicitud ya esta pagada o termino en No
  acudio sin pago (RN-33, D-105), 51124 el comprador no es la persona de la compra o solo da su nombre, 51125 la solicitud no existe, 51126 la clave de
  registro ya se uso con otra compra, 51127 la incidencia no existe, 51128 la incidencia ya no esta pendiente, 51129 solo se reprograma una compra
  Pendiente de cobro con el cobro vencido, 51130 el servicio no se vende (inactivo, personalizado en recepcion, especialidad no ligada o inactiva),
  51131 el inicio no cumple la rejilla, el siguiente espacio, los tres meses o un solo turno, 51132 la venta no incluye los servicios realizados y sin
  pagar del comprador. 51122 queda reservado y sin usar: la llegada de una compra Pendiente de cobro usa 51167 de 019 xd
  Internos: 50021 la secuencia de folios SRV paso de 999999. Se reusan 51007, 51009, 51010, 51016, 51028, 51034, 51037, 51038, 51040 y 51041 xd
  Lecturas PROVISIONALES (no son decisiones; cada una lleva su ID en el codigo): sin ID 4 (a) un cliente sin cuenta puede comprar un servicio de pago
  despues; sin ID 9 (a) recepcion no registra compras de noche; sin ID 14 (a) un servicio de pago despues que termino (o ya debe terminar) en No acudio no
  debe nada; sin ID 16 (a) de dia la venta debe incluir los servicios realizados y sin pagar del comprador cuya incidencia esta pending o reviewed;
  D-109 (lectura) recepcion reprograma solo cuando el cobro ya vencio xd
  Orden de candados: registro = compra_servicio_clave_<clave> -> agenda_citas -> reloj; reprogramacion = agenda_citas -> solicitud_servicio_<id> -> fila;
  venta = venta_token_<token> -> (solo con lineas de servicio) agenda_citas -> solicitud_servicio_<id> ascendente -> filas de incidencia -> medicamentos
  ascendentes -> reloj; revision = fila de la incidencia. Una venta solo de medicamentos no toma agenda_citas xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- 1. Ayudantes internos (no se conceden) xd
-- ============================================================ xd

-- Recepcionista activa por identificador institucional (D-87): sin identificador es 51009; si no es una recepcionista activa, 51016 (patron de 008) xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_recepcion_servicios
    @identificador varchar(20),
    @cuenta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador IS NULL THROW 51009, N'Falta el identificador de la recepcionista.', 1;
    SET @cuenta = NULL;
    SELECT @cuenta = cu.id_cuenta_usuario
    FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE cu.identificador_institucional = @identificador AND cu.activo = 1 AND r.codigo = 'receptionist';
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
END;
GO

-- Nombre completo de la persona de una compra (paciente o cliente sin cuenta); ningun dato clinico xd
CREATE OR ALTER FUNCTION dbo.fn_nombre_persona_compra (@id_paciente int, @id_cliente_sin_cuenta int)
RETURNS nvarchar(200)
AS
BEGIN
    DECLARE @r nvarchar(200);
    IF @id_paciente IS NOT NULL
        SELECT @r = CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END)
        FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
    ELSE
        SELECT @r = CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END)
        FROM dbo.cliente_sin_cuenta AS c WHERE c.id_cliente_sin_cuenta = @id_cliente_sin_cuenta;
    RETURN @r;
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
           CAST(CASE WHEN ss.estado_cumplimiento = 'pending_collection' THEN 1 ELSE 0 END AS bit) AS payBefore,
           CASE WHEN ss.estado_cumplimiento = 'pending_collection' THEN DATEADD(minute, 15, ss.fecha_inicio_programado) END AS collectibleUntil
    FROM dbo.solicitud_servicio AS ss
    WHERE ss.id_reserva_servicio = @id_reserva_servicio
    ORDER BY ss.fecha_inicio_programado, ss.id_solicitud_servicio;
END;
GO

-- ============================================================ xd
-- 2. P1: registro de la compra en el hospital por recepcion (D-94 punto 3; REC-23) xd
-- ============================================================ xd

-- Interno: recibe la cuenta ya resuelta y la referencia de tiempo. Lineas: [{"idServicio":5,"inicio":"2026-12-10T10:30:00-06:00","idEspecialidad":3}],
-- de 1 a 10, idEspecialidad solo (y siempre) para un servicio de especialidad (D-96). Un servicio con la bandera encendida nace pending_collection;
-- con la bandera apagada nace to_perform sin pago (D-94 punto 2). El precio y el laboratorio se congelan al registrar (D-109). Recepcion no cobra (RN-22) xd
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
                        nombre nvarchar(80) NULL, precio decimal(12,2) NULL, activo bit NULL, personalizado bit NULL, paga_antes bit NULL,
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

        -- ---- Paso 6: N1, de noche recepcion no registra compras (D-94 punto 1; PROVISIONAL sin ID 9 lectura (a)) ---- xd
        IF EXISTS (SELECT 1 FROM dbo.fn_turno_de_instante(@ref) AS t WHERE t.caja_vende_servicios = 0)
            THROW 51120, N'De noche la caja vende solo medicamentos: la compra de servicios se registra de día.', 1;

        -- ---- Paso 7: persona. PROVISIONAL (sin ID 4, lectura (a)): un cliente sin cuenta compra igual que un paciente, tambien servicios de pago despues.
        -- Si el dueno elige (b), basta rechazar aqui las lineas con paga_antes = 0 cuando @id_cliente_sin_cuenta no es nulo ---- xd
        IF @id_paciente IS NOT NULL
        BEGIN
            SET @activo = NULL;
            SELECT @activo = CAST(p.activo AS int) FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
            IF @activo IS NULL THROW 51038, N'El paciente no existe.', 1;
            IF @activo = 0 THROW 51007, N'El paciente no está activo.', 1;
        END
        ELSE IF NOT EXISTS (SELECT 1 FROM dbo.cliente_sin_cuenta AS c WHERE c.id_cliente_sin_cuenta = @id_cliente_sin_cuenta)
            THROW 51038, N'El cliente sin cuenta no existe.', 1;

        -- ---- Paso 8: cada linea ---- xd
        UPDATE l SET nombre = s.nombre, precio = s.precio, activo = s.activo, personalizado = s.es_personalizado, paga_antes = s.se_paga_antes,
                     laboratorio = dbo.fn_laboratorio_servicio(CAST(l.id_servicio AS smallint), CAST(l.id_especialidad AS smallint)),
                     id_turno = dbo.fn_turno_servicio(l.inicio)
        FROM @lin AS l JOIN dbo.servicio AS s ON s.id_servicio = l.id_servicio;
        -- D-108: el Servicio personalizado solo lo vende la caja; recepcion no lo ofrece xd
        IF EXISTS (SELECT 1 FROM @lin WHERE activo IS NULL OR activo = 0 OR personalizado = 1)
            THROW 51130, N'El servicio no existe, está inactivo o no se vende en recepción.', 1;
        -- D-96: un servicio de especialidad necesita una especialidad activa ligada; uno general no lleva especialidad xd
        IF EXISTS (SELECT 1 FROM @lin WHERE laboratorio IS NULL)
            THROW 51130, N'La especialidad no corresponde al servicio o está inactiva.', 1;
        IF EXISTS (SELECT 1 FROM @lin WHERE inicio < dbo.fn_primer_inicio_servicio(@ref) OR inicio >= dbo.fn_limite_tres_meses(@ref))
            THROW 51131, N'El inicio debe ser desde el siguiente espacio de 30 minutos y hasta tres meses adelante.', 1;
        -- N2: un inicio que cae en el turno de noche solo se reserva y paga en linea (D-94 punto 1) xd
        IF EXISTS (SELECT 1 FROM @lin AS l CROSS APPLY dbo.fn_turno_de_instante(l.inicio) AS t WHERE t.caja_vende_servicios = 0)
            THROW 51120, N'Un servicio de noche solo se reserva y se paga en línea.', 1;
        -- P-24 sigue abierta: provisionalmente la hora completa cabe en un solo turno xd
        IF EXISTS (SELECT 1 FROM @lin WHERE id_turno IS NULL)
            THROW 51131, N'El servicio debe caber completo en un solo turno.', 1;

        -- ---- Paso 9: total congelado al registrar (D-109) ---- xd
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
                   CASE WHEN l.paga_antes = 1 THEN 'pending_collection' ELSE 'to_perform' END, @ref
            FROM @lin AS l WHERE l.ordinal = @ord;
            UPDATE @lin SET id_solicitud = SCOPE_IDENTITY() WHERE ordinal = @ord;
            SELECT @ord = MIN(ordinal) FROM @lin WHERE ordinal > @ord;
        END;

        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
        SELECT l.id_solicitud, 'request', NULL, CASE WHEN l.paga_antes = 1 THEN 'pending_collection' ELSE 'to_perform' END,
               CONCAT(N'Compra registrada en recepción, folio ', @folio, CASE WHEN l.paga_antes = 1 THEN N'; pendiente de cobro' ELSE N'; se paga después de realizarse' END),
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

-- Envoltura concedida: resuelve a la recepcionista por su identificador institucional (D-87) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_compra_servicios
    @identificador_recepcion varchar(20),
    @clave_registro varchar(8000),
    @id_paciente int = NULL,
    @id_cliente_sin_cuenta int = NULL,
    @lineas nvarchar(max),
    @total_esperado decimal(12,2)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_recepcion_servicios @identificador = @identificador_recepcion, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_registrar_compra_servicios_con_referencia @id_cuenta_recepcion = @cuenta, @clave_registro = @clave_registro, @id_paciente = @id_paciente,
        @id_cliente_sin_cuenta = @id_cliente_sin_cuenta, @lineas = @lineas, @total_esperado = @total_esperado, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- 3. P2: recepcion reprograma una compra no cobrada (D-94 punto 5; D-109) xd
-- ============================================================ xd

-- Mismo renglon, mismo folio SRV y el precio congelado al registrar (D-109). PROVISIONAL (lectura de D-109): solo cuando el cobro ya vencio, es decir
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
        -- Revision 2026-12-06: se quito el rechazo por la hora de la referencia (de noche): ninguna decision lo pide; el inicio nuevo de noche sigue
        -- rechazado (N2). El laboratorio congelado debe seguir saliendo del catalogo con alguna liga vigente (D-96, D-104); si no, 51130 xd
        IF NOT EXISTS (SELECT 1 WHERE dbo.fn_laboratorio_servicio(CAST(@id_servicio AS smallint), NULL) = @lab)
           AND NOT EXISTS (SELECT 1 FROM dbo.especialidad_servicio AS es
                           WHERE es.id_servicio = @id_servicio AND dbo.fn_laboratorio_servicio(CAST(@id_servicio AS smallint), es.id_especialidad) = @lab)
            THROW 51130, N'El laboratorio de la compra ya no ofrece este servicio; no se reprograma.', 1;
        IF @inicio < dbo.fn_primer_inicio_servicio(@ref) OR @inicio >= dbo.fn_limite_tres_meses(@ref)
            THROW 51131, N'El inicio debe ser desde el siguiente espacio de 30 minutos y hasta tres meses adelante.', 1;
        IF EXISTS (SELECT 1 FROM dbo.fn_turno_de_instante(@inicio) AS t WHERE t.caja_vende_servicios = 0)
            THROW 51120, N'Un servicio de noche solo se reserva y se paga en línea.', 1;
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

CREATE OR ALTER PROCEDURE dbo.usp_reprogramar_solicitud_pendiente
    @identificador_recepcion varchar(20),
    @id_solicitud_servicio int,
    @nuevo_inicio datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_recepcion_servicios @identificador = @identificador_recepcion, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_reprogramar_solicitud_pendiente_con_referencia @id_cuenta_recepcion = @cuenta, @id_solicitud_servicio = @id_solicitud_servicio,
        @nuevo_inicio = @nuevo_inicio, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- 4. P3: venta de caja con servicios (CREATE OR ALTER de 012; D-94 puntos 1, 2, 4 y 5; D-105 a D-110) xd
-- ============================================================ xd

-- Firma, resultado y permisos iguales a 012. Clases de linea en @lineas (cada objeto con las llaves exactas de una sola clase):
--   medicamento {idMedicamento, cantidad}: igual que en 012;
--   cobro {idSolicitudServicio}: paga una compra registrada (Pendiente de cobro) o un servicio de pago despues (por realizar, en atencion o realizado);
--   alta {idServicio[, idEspecialidad][, descripcion, motivo]}: el cajero agrega un servicio del catalogo o el personalizado (D-94 punto 4, D-108): se
--   crea en la misma transaccion una reserva del canal cashier con la cuenta del cajero y una solicitud to_perform SIN horario (D-110: el horario lo
--   asigna la llegada), pagada por su linea.
-- Una venta solo de medicamentos sigue el camino de 012 sin tomar agenda_citas; lo unico nuevo para ella es la lectura del cargo obligatorio de dia
-- (PROVISIONAL sin ID 16). El resultado sigue siendo una fila de vw_recibos_caja mas alreadyCollected; las lineas de servicio se leen en
-- vw_lineas_recibo_caja (031) xd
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
    DECLARE @hay_serv bit = 0, @dia bit, @id_reserva_alta int, @folio_srv varchar(20), @ord int;
    DECLARE @crudo TABLE (ordinal int NOT NULL, llave nvarchar(100) COLLATE Latin1_General_BIN2 NOT NULL, tipo int NOT NULL, largo int NOT NULL, valor nvarchar(20) NULL);
    DECLARE @clase TABLE (ordinal int NOT NULL PRIMARY KEY, clase varchar(6) NOT NULL);
    DECLARE @pares TABLE (ordinal int NOT NULL PRIMARY KEY, id_medicamento int NOT NULL, cantidad int NOT NULL);
    DECLARE @lin TABLE (id_medicamento int NOT NULL PRIMARY KEY, ordinal int NOT NULL, cantidad int NOT NULL, nombre nvarchar(120) NULL,
                        precio_unitario decimal(12,2) NULL, existencia int NULL, requiere_receta bit NULL, es_antibiotico bit NULL);
    DECLARE @nuevas TABLE (id_linea_venta int NOT NULL, id_medicamento int NOT NULL, cantidad int NOT NULL);
    -- Cobros de solicitudes existentes y altas del cajero xd
    DECLARE @cob TABLE (id_solicitud int NOT NULL PRIMARY KEY, ordinal int NOT NULL, existe bit NOT NULL DEFAULT 0, estado varchar(18) NULL,
                        inicio datetime2(3) NULL, precio decimal(12,2) NULL, cantidad int NULL, id_servicio int NULL, id_paciente int NULL, id_cliente int NULL,
                        pagada bit NULL, id_incidencia int NULL, estado_incidencia varchar(12) NULL);
    DECLARE @alta TABLE (ordinal int NOT NULL PRIMARY KEY, id_servicio int NOT NULL, id_especialidad int NULL, descripcion nvarchar(4000) NULL, motivo nvarchar(4000) NULL,
                         nombre nvarchar(80) NULL, precio decimal(12,2) NULL, activo bit NULL, personalizado bit NULL, laboratorio nvarchar(100) NULL, id_solicitud int NULL);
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
        -- Cada objeto pertenece a una sola clase con sus llaves exactas, cada llave una vez; cualquier otra combinacion (por ejemplo idServicio con
        -- cantidad, o un medicamento con una llave de servicio) se rechaza como en 012 (SPEC-015 CA-16) xd
        INSERT INTO @clase (ordinal, clase)
        SELECT c.ordinal,
               CASE WHEN COUNT(*) = 2 AND SUM(CASE WHEN c.llave = N'idMedicamento' THEN 1 ELSE 0 END) = 1 AND SUM(CASE WHEN c.llave = N'cantidad' THEN 1 ELSE 0 END) = 1 THEN 'med'
                    WHEN COUNT(*) = 1 AND SUM(CASE WHEN c.llave = N'idSolicitudServicio' THEN 1 ELSE 0 END) = 1 THEN 'cobro'
                    WHEN SUM(CASE WHEN c.llave = N'idServicio' THEN 1 ELSE 0 END) = 1 AND COUNT(*) = COUNT(DISTINCT c.llave)
                         AND SUM(CASE WHEN c.llave IN (N'idServicio', N'idEspecialidad', N'descripcion', N'motivo') THEN 1 ELSE 0 END) = COUNT(*) THEN 'alta'
                    ELSE 'x' END
        FROM @crudo AS c GROUP BY c.ordinal;
        IF (SELECT COUNT(*) FROM @clase WHERE clase <> 'x') <> @n
            THROW 51009, N'Cada línea lleva solo idMedicamento y cantidad, solo idSolicitudServicio, o idServicio con sus datos.', 1;
        IF EXISTS (SELECT 1 FROM @crudo WHERE llave NOT IN (N'descripcion', N'motivo')
                   AND (tipo <> 2 OR largo = 0 OR largo > 10 OR valor COLLATE Latin1_General_BIN2 LIKE N'%[^0-9]%' OR TRY_CONVERT(int, valor) IS NULL))
            THROW 51009, N'El medicamento y la cantidad deben ser números enteros.', 1;
        IF EXISTS (SELECT 1 FROM @crudo WHERE llave IN (N'descripcion', N'motivo') AND tipo <> 1)
            THROW 51009, N'La descripción y el motivo del servicio personalizado son texto.', 1;
        INSERT INTO @pares (ordinal, id_medicamento, cantidad)
        SELECT a.ordinal, TRY_CONVERT(int, a.valor), TRY_CONVERT(int, b.valor)
        FROM @crudo AS a JOIN @crudo AS b ON b.ordinal = a.ordinal AND b.llave = N'cantidad'
        WHERE a.llave = N'idMedicamento';
        IF EXISTS (SELECT 1 FROM @pares WHERE id_medicamento < 1 OR cantidad < 1) THROW 51009, N'El medicamento y la cantidad deben ser enteros positivos.', 1;
        IF EXISTS (SELECT 1 FROM @pares GROUP BY id_medicamento HAVING COUNT(*) > 1) THROW 51009, N'Un medicamento no puede repetirse en la venta.', 1;
        INSERT INTO @lin (id_medicamento, ordinal, cantidad) SELECT id_medicamento, ordinal, cantidad FROM @pares;

        IF EXISTS (SELECT 1 FROM @crudo WHERE llave = N'idSolicitudServicio' GROUP BY TRY_CONVERT(int, valor) HAVING COUNT(*) > 1)
            THROW 51009, N'Una solicitud de servicio no puede repetirse en la venta.', 1;
        INSERT INTO @cob (id_solicitud, ordinal)
        SELECT TRY_CONVERT(int, c.valor), c.ordinal FROM @crudo AS c WHERE c.llave = N'idSolicitudServicio';
        IF EXISTS (SELECT 1 FROM @cob WHERE id_solicitud < 1) THROW 51009, N'La solicitud de servicio debe ser un entero positivo.', 1;
        INSERT INTO @alta (ordinal, id_servicio, id_especialidad, descripcion, motivo)
        SELECT s.ordinal, TRY_CONVERT(int, s.valor), TRY_CONVERT(int, e.valor),
               NULLIF(dbo.fn_texto_limpio(JSON_VALUE(j.[value], N'$.descripcion')), N''), NULLIF(dbo.fn_texto_limpio(JSON_VALUE(j.[value], N'$.motivo')), N'')
        FROM @crudo AS s
        JOIN OPENJSON(@lineas) AS j ON CAST(j.[key] AS int) = s.ordinal
        LEFT JOIN @crudo AS e ON e.ordinal = s.ordinal AND e.llave = N'idEspecialidad'
        WHERE s.llave = N'idServicio';
        IF EXISTS (SELECT 1 FROM @alta WHERE id_servicio NOT BETWEEN 1 AND 32767 OR id_especialidad NOT BETWEEN 1 AND 32767)
            THROW 51009, N'El servicio y la especialidad deben ser enteros positivos.', 1;
        IF EXISTS (SELECT 1 FROM @alta WHERE LEN(descripcion) > 300 OR LEN(motivo) > 300)
            THROW 51009, N'La descripción y el motivo admiten hasta 300 caracteres.', 1;
        -- Una descripcion o un motivo que llegan en blanco cuentan como faltantes xd
        IF EXISTS (SELECT 1 FROM @alta AS a JOIN @crudo AS c ON c.ordinal = a.ordinal AND c.llave = N'descripcion' WHERE a.descripcion IS NULL)
           OR EXISTS (SELECT 1 FROM @alta AS a JOIN @crudo AS c ON c.ordinal = a.ordinal AND c.llave = N'motivo' WHERE a.motivo IS NULL)
            THROW 51009, N'La descripción y el motivo del servicio personalizado no pueden ir en blanco.', 1;
        IF EXISTS (SELECT 1 FROM @alta GROUP BY id_servicio, ISNULL(id_especialidad, 0), ISNULL(descripcion, N''), ISNULL(motivo, N'') HAVING COUNT(*) > 1)
            THROW 51009, N'Un servicio agregado no puede repetirse con los mismos datos.', 1;
        IF EXISTS (SELECT 1 FROM @cob) OR EXISTS (SELECT 1 FROM @alta) SET @hay_serv = 1;
        -- RN-16 y H9: un comprador que solo da su nombre no compra servicios (la reserva exige paciente o cliente sin cuenta) xd
        IF @hay_serv = 1 AND @nombre_cliente IS NOT NULL
            THROW 51124, N'Para cobrar servicios el comprador debe ser un paciente o un cliente sin cuenta registrado.', 1;

        SET @receta_confirmada = ISNULL(@receta_confirmada, 0);
        SET @folio_receta = NULLIF(dbo.fn_texto_limpio(@folio_receta), N'');
        IF LEN(@folio_receta) > 20 THROW 51009, N'El folio de la receta admite hasta 20 caracteres.', 1;
        IF @origen_receta IS NOT NULL AND @origen_receta COLLATE Latin1_General_BIN2 NOT IN ('hospital', 'external') THROW 51031, N'El origen de la receta no es válido.', 1;
        IF @origen_receta = 'hospital' AND @folio_receta IS NULL THROW 51031, N'Falta el folio de la receta del hospital.', 1;
        IF @origen_receta = 'external' AND @folio_receta IS NOT NULL THROW 51031, N'Una receta externa no lleva folio del hospital.', 1;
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

        -- ---- Paso 5: el token ya cobrado devuelve el recibo original o se rechaza si la venta es otra (H2: tambien compara los servicios) ---- xd
        SELECT @id_venta = v.id_venta FROM dbo.venta AS v WHERE v.token_cobro = @token_cobro AND v.token_cobro IS NOT NULL;
        IF @id_venta IS NOT NULL
        BEGIN
            SELECT @mismo = CASE WHEN v.id_cuenta_cajero = @id_cuenta_cajero
                                  AND ISNULL(v.id_paciente, -1) = ISNULL(@id_paciente, -1)
                                  AND ISNULL(v.id_cliente_sin_cuenta, -1) = ISNULL(@id_cliente_sin_cuenta, -1)
                                  AND ISNULL(v.nombre_cliente COLLATE Latin1_General_BIN2, N'') = ISNULL(@nombre_cliente COLLATE Latin1_General_BIN2, N'')
                                 THEN 1 ELSE 0 END
            FROM dbo.venta AS v WHERE v.id_venta = @id_venta;
            IF @mismo = 1 AND (EXISTS (SELECT lv.id_medicamento, lv.cantidad FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta AND lv.id_medicamento IS NOT NULL
                                       EXCEPT SELECT l.id_medicamento, l.cantidad FROM @lin AS l)
                               OR EXISTS (SELECT l.id_medicamento, l.cantidad FROM @lin AS l
                                          EXCEPT SELECT lv.id_medicamento, lv.cantidad FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta AND lv.id_medicamento IS NOT NULL))
                SET @mismo = 0;
            -- Servicios cobrados: las solicitudes de la venta cuya reserva no la hizo un cajero (las altas las reserva el cajero, D-94 punto 4) xd
            IF @mismo = 1 AND (EXISTS (SELECT lv.id_solicitud_servicio FROM dbo.linea_venta AS lv
                                       JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio
                                       JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                                       JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = rs.id_cuenta_reserva JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
                                       WHERE lv.id_venta = @id_venta AND ro.codigo <> 'cashier'
                                       EXCEPT SELECT c.id_solicitud FROM @cob AS c)
                               OR EXISTS (SELECT c.id_solicitud FROM @cob AS c
                                          EXCEPT SELECT lv.id_solicitud_servicio FROM dbo.linea_venta AS lv
                                          JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio
                                          JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                                          JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = rs.id_cuenta_reserva JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
                                          WHERE lv.id_venta = @id_venta AND ro.codigo <> 'cashier'))
                SET @mismo = 0;
            -- Servicios agregados: el mismo numero y el mismo conjunto (servicio, laboratorio resuelto, descripcion, motivo) en los dos sentidos
            -- (revision 2026-12-06: antes un solo sentido y sin la especialidad) xd
            IF @mismo = 1 AND ((SELECT COUNT(*) FROM @alta) <> (SELECT COUNT(*) FROM dbo.linea_venta AS lv
                                       JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio
                                       JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                                       JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = rs.id_cuenta_reserva JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
                                       WHERE lv.id_venta = @id_venta AND ro.codigo = 'cashier')
                               OR EXISTS (SELECT a.id_servicio, ISNULL(dbo.fn_laboratorio_servicio(CAST(a.id_servicio AS smallint), CAST(a.id_especialidad AS smallint)), N''),
                                                 ISNULL(a.descripcion, N''), ISNULL(a.motivo, N'') FROM @alta AS a
                                          EXCEPT SELECT ss.id_servicio, ss.nombre_laboratorio_congelado, ISNULL(ss.descripcion_personalizada, N''), ISNULL(ss.motivo_personalizado, N'')
                                          FROM dbo.linea_venta AS lv
                                          JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio
                                          JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                                          JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = rs.id_cuenta_reserva JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
                                          WHERE lv.id_venta = @id_venta AND ro.codigo = 'cashier')
                               OR EXISTS (SELECT ss.id_servicio, ss.nombre_laboratorio_congelado, ISNULL(ss.descripcion_personalizada, N''), ISNULL(ss.motivo_personalizado, N'')
                                          FROM dbo.linea_venta AS lv
                                          JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio
                                          JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                                          JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = rs.id_cuenta_reserva JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
                                          WHERE lv.id_venta = @id_venta AND ro.codigo = 'cashier'
                                          EXCEPT SELECT a.id_servicio, ISNULL(dbo.fn_laboratorio_servicio(CAST(a.id_servicio AS smallint), CAST(a.id_especialidad AS smallint)), N''),
                                                 ISNULL(a.descripcion, N''), ISNULL(a.motivo, N'') FROM @alta AS a))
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

        -- ---- Paso 5b (solo con lineas de servicio): agenda, cada solicitud en orden ascendente y su incidencia ---- xd
        IF @hay_serv = 1
        BEGIN
            EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada; intente de nuevo.', 1;
            SELECT @id = MIN(id_solicitud) FROM @cob;
            WHILE @id IS NOT NULL
            BEGIN
                SET @recurso = N'solicitud_servicio_' + CAST(@id AS nvarchar(20));
                EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
                IF @rc < 0 THROW 51010, N'La solicitud está ocupada; intente de nuevo.', 1;
                UPDATE c SET existe = 1, estado = ss.estado_cumplimiento, inicio = ss.fecha_inicio_programado, precio = ss.precio_unitario, cantidad = ss.cantidad,
                             id_servicio = ss.id_servicio, id_paciente = rs.id_paciente, id_cliente = rs.id_cliente_sin_cuenta
                FROM @cob AS c
                JOIN dbo.solicitud_servicio AS ss WITH (UPDLOCK, HOLDLOCK) ON ss.id_solicitud_servicio = c.id_solicitud
                JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                WHERE c.id_solicitud = @id;
                UPDATE c SET id_incidencia = i.id_incidencia_servicio_sin_pagar, estado_incidencia = i.estado
                FROM @cob AS c JOIN dbo.incidencia_servicio_sin_pagar AS i WITH (UPDLOCK, HOLDLOCK) ON i.id_solicitud_servicio = c.id_solicitud
                WHERE c.id_solicitud = @id;
                UPDATE c SET pagada = p.pagada FROM @cob AS c CROSS APPLY dbo.fn_pago_solicitud(c.id_solicitud) AS p WHERE c.id_solicitud = @id;
                SELECT @id = MIN(id_solicitud) FROM @cob WHERE id_solicitud > @id;
            END;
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
        SET @dia = CASE WHEN EXISTS (SELECT 1 FROM dbo.fn_turno_de_instante(@ref) AS t WHERE t.caja_vende_servicios = 1) THEN 1 ELSE 0 END;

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

        -- ---- Paso 10b: noche (D-94 punto 1, D-106): la caja no cobra ni agrega servicios, tampoco un servicio realizado y sin pagar ---- xd
        IF @hay_serv = 1 AND @dia = 0
            THROW 51120, N'De noche la caja vende solo medicamentos; los servicios se cobran de día.', 1;

        -- ---- Paso 10c: solicitudes que se cobran ---- xd
        IF EXISTS (SELECT 1 FROM @cob WHERE existe = 0) THROW 51125, N'La solicitud de servicio no existe.', 1;
        IF EXISTS (SELECT 1 FROM @cob WHERE ISNULL(id_paciente, -1) <> ISNULL(@id_paciente, -1) OR ISNULL(id_cliente, -1) <> ISNULL(@id_cliente_sin_cuenta, -1))
            THROW 51124, N'El comprador de la venta no es la persona de la compra del servicio.', 1;
        -- RN-33: un servicio pagado (en linea o en otra venta) nunca se cobra otra vez xd
        IF EXISTS (SELECT 1 FROM @cob WHERE pagada = 1) THROW 51123, N'El servicio ya está pagado.', 1;
        -- D-105 y PROVISIONAL (sin ID 14, lectura (a)): un servicio de pago despues que termino en No acudio, o que ya paso su inicio + 15 sin llegada
        -- (el No acudio efectivo antes del barrido), no se realizo y no debe nada xd
        IF EXISTS (SELECT 1 FROM @cob WHERE estado = 'no_show' OR (estado = 'to_perform' AND inicio IS NOT NULL AND @ref > DATEADD(minute, 15, inicio)))
            THROW 51123, N'El servicio terminó en No acudió y no se cobra.', 1;
        -- D-94 punto 5 y D-109: un servicio que se paga antes no se cobra despues de su inicio + 15 min (inclusivo en s+15); recepcion lo reprograma xd
        IF EXISTS (SELECT 1 FROM @cob WHERE estado = 'pending_collection' AND @ref > DATEADD(minute, 15, inicio))
            THROW 51121, N'El cobro venció: pase a recepción para reservar un horario nuevo.', 1;

        -- ---- Paso 10d: servicios que agrega el cajero (D-94 punto 4; D-108) ---- xd
        UPDATE a SET nombre = s.nombre, precio = s.precio, activo = s.activo, personalizado = s.es_personalizado,
                     laboratorio = dbo.fn_laboratorio_servicio(CAST(a.id_servicio AS smallint), CAST(a.id_especialidad AS smallint))
        FROM @alta AS a JOIN dbo.servicio AS s ON s.id_servicio = a.id_servicio;
        IF EXISTS (SELECT 1 FROM @alta WHERE activo IS NULL OR activo = 0) THROW 51130, N'El servicio no existe o está inactivo.', 1;
        -- RN-37 y D-108: el personalizado lleva descripcion y motivo y ninguna especialidad; los demas no llevan descripcion ni motivo xd
        IF EXISTS (SELECT 1 FROM @alta WHERE personalizado = 1 AND (descripcion IS NULL OR motivo IS NULL OR id_especialidad IS NOT NULL))
            THROW 51009, N'El servicio personalizado necesita descripción y motivo, y no lleva especialidad.', 1;
        IF EXISTS (SELECT 1 FROM @alta WHERE personalizado = 0 AND (descripcion IS NOT NULL OR motivo IS NOT NULL))
            THROW 51009, N'Solo el servicio personalizado lleva descripción y motivo.', 1;
        -- D-96: un servicio de especialidad necesita una especialidad activa ligada; uno general no lleva especialidad xd
        IF EXISTS (SELECT 1 FROM @alta WHERE laboratorio IS NULL) THROW 51130, N'La especialidad no corresponde al servicio o está inactiva.', 1;

        -- ---- Paso 10e: cargo obligatorio de dia. PROVISIONAL (sin ID 16, lectura (a)): si el comprador tiene servicios realizados y sin pagar cuya
        -- incidencia esta pending o reviewed (D-105: la registra el sistema desde las 21:00), la venta de dia debe incluirlos todos; de noche no se exige
        -- porque la caja no cobra servicios (D-106). Para una venta solo de medicamentos es una lectura, sin candados nuevos ---- xd
        IF @dia = 1 AND (@id_paciente IS NOT NULL OR @id_cliente_sin_cuenta IS NOT NULL)
           AND EXISTS (SELECT 1 FROM dbo.incidencia_servicio_sin_pagar AS i
                       JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = i.id_solicitud_servicio
                       JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                       WHERE i.estado IN ('pending', 'reviewed') AND ss.estado_cumplimiento = 'performed'
                         AND ((@id_paciente IS NOT NULL AND rs.id_paciente = @id_paciente) OR (@id_cliente_sin_cuenta IS NOT NULL AND rs.id_cliente_sin_cuenta = @id_cliente_sin_cuenta))
                         AND NOT EXISTS (SELECT 1 FROM @cob AS c WHERE c.id_solicitud = i.id_solicitud_servicio))
            THROW 51132, N'La venta debe incluir los servicios realizados y sin pagar de este comprador.', 1;

        -- ---- Paso 11: existencias, total y total mostrado, todo antes de escribir ---- xd
        IF EXISTS (SELECT 1 FROM @lin WHERE cantidad > existencia) THROW 51030, N'Existencias insuficientes para una de las líneas.', 1;
        SELECT @total = ISNULL((SELECT SUM(CAST(cantidad AS decimal(38,2)) * precio_unitario) FROM @lin), 0)
                      + ISNULL((SELECT SUM(CAST(cantidad AS decimal(38,2)) * precio) FROM @cob), 0)
                      + ISNULL((SELECT SUM(CAST(precio AS decimal(38,2))) FROM @alta), 0);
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

        -- El numero de linea sigue el orden del arreglo; en una venta solo de medicamentos es el mismo de 012 xd
        INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
        OUTPUT inserted.id_linea_venta, inserted.id_medicamento, inserted.cantidad INTO @nuevas (id_linea_venta, id_medicamento, cantidad)
        SELECT @id_venta, ROW_NUMBER() OVER (ORDER BY l.ordinal), l.id_medicamento, NULL, NULL, l.cantidad, l.precio_unitario FROM @lin AS l
        WHERE @hay_serv = 0;
        IF @hay_serv = 1
            INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
            OUTPUT inserted.id_linea_venta, inserted.id_medicamento, inserted.cantidad INTO @nuevas (id_linea_venta, id_medicamento, cantidad)
            SELECT @id_venta, l.ordinal + 1, l.id_medicamento, NULL, NULL, l.cantidad, l.precio_unitario FROM @lin AS l;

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

        IF @hay_serv = 1
        BEGIN
            -- (a) Altas del cajero: una reserva cashier con la cuenta del cajero y folio SRV, y una solicitud to_perform sin horario por linea (D-110) xd
            IF EXISTS (SELECT 1 FROM @alta)
            BEGIN
                SET @numero = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
                IF @numero > 999999 THROW 50021, N'La secuencia de folios de servicio pasó de 999999.', 1;
                SET @folio_srv = 'SRV-' + CAST(YEAR(dbo.fn_hora_local(@ref)) AS char(4)) + '-' + RIGHT('000000' + CAST(@numero AS varchar(10)), 6);
                INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cliente_sin_cuenta, id_cuenta_reserva, fecha_creacion)
                VALUES (@folio_srv, 'cashier', @id_paciente, @id_cliente_sin_cuenta, @id_cuenta_cajero, @ref);
                SET @id_reserva_alta = SCOPE_IDENTITY();
                SELECT @ord = MIN(ordinal) FROM @alta;
                WHILE @ord IS NOT NULL
                BEGIN
                    INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, descripcion_personalizada,
                                                        motivo_personalizado, fecha_inicio_programado, fecha_fin_programado, id_turno_programado,
                                                        nombre_laboratorio_congelado, estado_cumplimiento, fecha_creacion)
                    SELECT a.id_servicio, a.nombre, @id_reserva_alta, 1, a.precio, a.descripcion, a.motivo, NULL, NULL, NULL, a.laboratorio, 'to_perform', @ref
                    FROM @alta AS a WHERE a.ordinal = @ord;
                    UPDATE @alta SET id_solicitud = SCOPE_IDENTITY() WHERE ordinal = @ord;
                    SELECT @ord = MIN(ordinal) FROM @alta WHERE ordinal > @ord;
                END;
                INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
                SELECT a.id_solicitud, 'request', NULL, 'to_perform', CONCAT(N'Servicio agregado en caja, folio ', @folio_srv, N'; horario al llegar (D-110)'),
                       'cashier', @id_cuenta_cajero, NULL, @ref
                FROM @alta AS a;
            END;

            -- (b) Una linea por servicio, cantidad 1 y el precio congelado de la solicitud xd
            INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
            SELECT @id_venta, c.ordinal + 1, NULL, c.id_servicio, c.id_solicitud, c.cantidad, c.precio FROM @cob AS c
            UNION ALL
            SELECT @id_venta, a.ordinal + 1, NULL, a.id_servicio, a.id_solicitud, 1, a.precio FROM @alta AS a;

            -- (c) Pendiente de cobro pasa a Por realizar al cobrarse (D-94 punto 3; D-83: Por realizar lo pone el sistema al pagarse) xd
            UPDATE ss SET estado_cumplimiento = 'to_perform'
            FROM dbo.solicitud_servicio AS ss JOIN @cob AS c ON c.id_solicitud = ss.id_solicitud_servicio
            WHERE ss.estado_cumplimiento = 'pending_collection';

            -- (d) D-107: la venta pasa a Pagada despues la incidencia pending o reviewed; ningun rol la cierra a mano xd
            UPDATE i SET estado = 'paid_later', id_venta_pago = @id_venta, fecha_pago = @ref
            FROM dbo.incidencia_servicio_sin_pagar AS i JOIN @cob AS c ON c.id_incidencia = i.id_incidencia_servicio_sin_pagar
            WHERE i.estado IN ('pending', 'reviewed');

            -- (e) Bitacora de pago por solicitud, actor cajero xd
            INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
            SELECT c.id_solicitud, 'payment', c.estado, CASE WHEN c.estado = 'pending_collection' THEN 'to_perform' ELSE c.estado END,
                   CONCAT(N'Cobrada en caja, recibo ', @folio, CASE WHEN c.id_incidencia IS NOT NULL THEN N'; incidencia pagada después' ELSE N'' END),
                   'cashier', @id_cuenta_cajero, NULL, @ref
            FROM @cob AS c
            UNION ALL
            SELECT a.id_solicitud, 'payment', NULL, 'to_perform', CONCAT(N'Cobrada en caja, recibo ', @folio), 'cashier', @id_cuenta_cajero, NULL, @ref
            FROM @alta AS a;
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

-- ============================================================ xd
-- 5. P5: revision de la incidencia por el administrador (D-107) xd
-- ============================================================ xd

-- Revisada deja constancia (motivo obligatorio, quien y cuando) y saca la incidencia de la cola; nunca perdona la deuda: la solicitud sigue cobrable y
-- la venta la pasa despues a paid_later (reviewed -> paid_later) xd
CREATE OR ALTER PROCEDURE dbo.usp_revisar_incidencia_servicio_con_referencia
    @id_cuenta_administrador int,
    @id_incidencia int,
    @motivo_revision nvarchar(4000),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LOCK_TIMEOUT 5000;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @ref datetime2(3), @estado varchar(12), @registro datetime2(3), @id_solicitud int, @num_error int;
    BEGIN TRY
        SET @motivo_revision = dbo.fn_texto_limpio(@motivo_revision);
        IF @id_cuenta_administrador IS NULL OR @id_incidencia IS NULL THROW 51009, N'Faltan datos obligatorios de la revisión.', 1;
        IF @motivo_revision IS NULL OR @motivo_revision = N'' THROW 51009, N'El motivo de la revisión es obligatorio.', 1;
        IF LEN(@motivo_revision) > 500 THROW 51009, N'El motivo de la revisión admite hasta 500 caracteres.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                       WHERE cu.id_cuenta_usuario = @id_cuenta_administrador AND cu.activo = 1 AND r.codigo = 'administrator')
            THROW 51040, N'La cuenta no es de un administrador activo.', 1;

        IF @propia = 1 BEGIN TRANSACTION;
        SELECT @estado = i.estado, @registro = i.fecha_registro, @id_solicitud = i.id_solicitud_servicio
        FROM dbo.incidencia_servicio_sin_pagar AS i WITH (UPDLOCK, HOLDLOCK) WHERE i.id_incidencia_servicio_sin_pagar = @id_incidencia;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        IF @estado IS NULL THROW 51127, N'La incidencia no existe.', 1;
        IF @estado <> 'pending' THROW 51128, N'La incidencia ya se pagó o ya se revisó.', 1;
        IF @ref < @registro THROW 51009, N'La revisión no puede ser anterior al registro de la incidencia.', 1;

        UPDATE dbo.incidencia_servicio_sin_pagar
        SET estado = 'reviewed', id_cuenta_revisa = @id_cuenta_administrador, fecha_revision = @ref, motivo_revision = @motivo_revision
        WHERE id_incidencia_servicio_sin_pagar = @id_incidencia AND estado = 'pending';
        INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
        VALUES (@id_solicitud, 'payment', 'pending', 'reviewed', N'Incidencia de servicio realizado sin pagar revisada; la deuda sigue cobrable (D-107)',
                'administrator', @id_cuenta_administrador, LEFT(@motivo_revision, 300), @ref);
        IF @propia = 1 COMMIT TRANSACTION;
        SELECT v.* FROM dbo.vw_admin_incidencias_servicio AS v WHERE v.incidentId = @id_incidencia;
    END TRY
    BEGIN CATCH
        SET @num_error = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @num_error IN (1222, 1205) THROW 51010, N'La incidencia está ocupada; intente de nuevo.', 1;
        THROW;
    END CATCH;
END;
GO

-- ============================================================ xd
-- 6. Lecturas (funciones con @ref, que se prueban con instantes fijos, y sus vistas con el reloj) xd
-- ============================================================ xd

-- UI-K01/K03 y CAJ-03: por linea, lo que la caja puede cobrar de las compras en el hospital: compras Pendiente de cobro aun cobrables (ref <= s+15) y
-- servicios de pago despues sin pagar que no terminaron en No acudio (por realizar antes de s+15, en atencion o Realizado, por cobrar, D-105), con su
-- incidencia si existe. mandatory = 1 marca las lineas que la venta de dia debe incluir (PROVISIONAL sin ID 16). Ningun resultado ni dato clinico xd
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
           CAST(CASE WHEN ss.estado_cumplimiento = 'pending_collection' THEN 1 ELSE 0 END AS bit) AS payBefore,
           ss.estado_cumplimiento AS state,
           CAST(CASE ss.estado_cumplimiento WHEN 'pending_collection' THEN N'Pendiente de cobro' WHEN 'performed' THEN N'Realizado, por cobrar'
                     WHEN 'arrival_registered' THEN N'En atención, por cobrar' ELSE N'Por realizar, por cobrar' END AS nvarchar(30)) AS stateLabel,
           CASE WHEN ss.estado_cumplimiento = 'pending_collection' THEN DATEADD(minute, 15, ss.fecha_inicio_programado) END AS collectibleUntil,
           i.id_incidencia_servicio_sin_pagar AS incidentId, i.estado AS incidentState,
           CAST(CASE WHEN ss.estado_cumplimiento = 'performed' AND i.estado IN ('pending', 'reviewed') THEN 1 ELSE 0 END AS bit) AS mandatory
    FROM dbo.solicitud_servicio AS ss
    JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS p
    LEFT JOIN dbo.incidencia_servicio_sin_pagar AS i ON i.id_solicitud_servicio = ss.id_solicitud_servicio
    WHERE r.canal_reserva = 'cashier' AND p.pagada = 0
      AND ((ss.estado_cumplimiento = 'pending_collection' AND @ref <= DATEADD(minute, 15, ss.fecha_inicio_programado))
           OR ss.estado_cumplimiento IN ('arrival_registered', 'performed')
           OR (ss.estado_cumplimiento = 'to_perform' AND ss.fecha_inicio_programado IS NOT NULL AND @ref <= DATEADD(minute, 15, ss.fecha_inicio_programado)))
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
           CAST(SUM(l.price) AS decimal(12,2)) AS amount, COUNT(*) AS pendingCount,
           SUM(CAST(l.mandatory AS int)) AS mandatoryCount
    FROM dbo.fn_caja_lineas_por_cobrar(@ref) AS l
    JOIN dbo.reserva_servicio AS r ON r.folio = l.folio
    GROUP BY l.folio, r.fecha_creacion, l.patientId, l.customerId, l.customer
);
GO

-- REC-23: estado derivado de cada compra en el hospital (no hay estado guardado, D-109): Cobro vencido, Realizado, por cobrar (D-105), Pendiente de
-- cobro, Cobrada (con la hora del ultimo cobro) o No acudio (sin pago y sin deuda, D-105) xd
CREATE OR ALTER FUNCTION dbo.fn_estado_compra_servicio (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT a.folio, a.registeredAt, a.patientId, a.customerId, dbo.fn_nombre_persona_compra(a.patientId, a.customerId) AS customer,
           CAST(CASE WHEN a.patientId IS NOT NULL THEN 'patient' ELSE 'walk_in' END AS varchar(10)) AS customerKind,
           a.bookedByRole, a.requestCount, a.total,
           CAST(CASE WHEN a.vencidas > 0 THEN N'Cobro vencido'
                     WHEN a.realizadas > 0 THEN N'Realizado, por cobrar'
                     WHEN a.pendientes > 0 THEN N'Pendiente de cobro'
                     WHEN a.pagadas > 0 THEN N'Cobrada'
                     ELSE N'No acudió' END AS nvarchar(30)) AS status,
           CASE WHEN a.vencidas + a.realizadas + a.pendientes = 0 AND a.pagadas > 0 THEN a.ultimoPago END AS paidAt
    FROM (
        SELECT r.folio, r.fecha_creacion AS registeredAt, r.id_paciente AS patientId, r.id_cliente_sin_cuenta AS customerId, ro.codigo AS bookedByRole,
               COUNT(*) AS requestCount, CAST(SUM(ss.cantidad * ss.precio_unitario) AS decimal(12,2)) AS total,
               SUM(CASE WHEN p.pagada = 1 THEN 1 ELSE 0 END) AS pagadas,
               SUM(CASE WHEN p.pagada = 0 AND ss.estado_cumplimiento = 'pending_collection' AND @ref > DATEADD(minute, 15, ss.fecha_inicio_programado) THEN 1 ELSE 0 END) AS vencidas,
               SUM(CASE WHEN p.pagada = 0 AND ss.estado_cumplimiento = 'performed' THEN 1 ELSE 0 END) AS realizadas,
               SUM(CASE WHEN p.pagada = 0 AND (ss.estado_cumplimiento = 'arrival_registered' OR (ss.estado_cumplimiento = 'pending_collection' AND @ref <= DATEADD(minute, 15, ss.fecha_inicio_programado))
                                               OR (ss.estado_cumplimiento = 'to_perform' AND ss.fecha_inicio_programado IS NOT NULL AND @ref <= DATEADD(minute, 15, ss.fecha_inicio_programado)))
                        THEN 1 ELSE 0 END) AS pendientes,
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

-- UI-K04: lineas de servicio de cada recibo con el folio SRV, el nombre y el laboratorio congelados, el horario (nulo en un servicio que agrega la caja
-- hasta que la llegada se lo asigna, D-110) y su estado. Es aparte de vw_lineas_recibo_caja, cuyas columnas fija SPEC-015. Ningun resultado ni dato clinico xd
CREATE OR ALTER VIEW dbo.vw_lineas_servicio_recibo_caja
AS
SELECT v.id_venta AS saleId, v.folio_recibo AS folio, lv.numero_linea AS lineNumber, ss.id_solicitud_servicio AS requestId, rs.folio AS serviceFolio,
       ss.nombre_servicio_congelado AS service, ss.nombre_laboratorio_congelado AS laboratory,
       ss.fecha_inicio_programado AS startAt, ss.fecha_fin_programado AS endAt, ss.estado_cumplimiento AS state, lv.precio_unitario AS unitPrice
FROM dbo.linea_venta AS lv
JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio
JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio;
GO

-- ADM-01, ADM-02 (D-107): incidencias «Servicio realizado sin pagar» con quien las registro, la venta que las pago y la revision. Solo administracion xd
CREATE OR ALTER VIEW dbo.vw_admin_incidencias_servicio
AS
SELECT i.id_incidencia_servicio_sin_pagar AS incidentId, r.folio, ss.id_solicitud_servicio AS requestId,
       dbo.fn_nombre_persona_compra(r.id_paciente, r.id_cliente_sin_cuenta) AS customer,
       CAST(CASE WHEN r.id_paciente IS NOT NULL THEN 'patient' ELSE 'walk_in' END AS varchar(10)) AS customerKind,
       ss.nombre_servicio_congelado AS service, ss.nombre_laboratorio_congelado AS laboratory,
       CONCAT(e.nombre, N' ', e.apellido_paterno, CASE WHEN e.apellido_materno IS NULL THEN N'' ELSE N' ' + e.apellido_materno END) AS technician,
       ss.fecha_desenlace AS performedAt, i.monto_adeudado AS amount, i.estado AS state,
       CAST(CASE i.estado WHEN 'pending' THEN N'Pendiente' WHEN 'paid_later' THEN N'Pagada después' ELSE N'Revisada' END AS nvarchar(20)) AS stateLabel,
       i.tipo_registra AS recordedBy, i.fecha_registro AS recordedAt, i.motivo AS reason,
       v.folio_recibo AS paidSaleFolio, i.fecha_pago AS paidAt,
       cr.identificador_institucional AS reviewer, i.fecha_revision AS reviewedAt, i.motivo_revision AS reviewReason
FROM dbo.incidencia_servicio_sin_pagar AS i
JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = i.id_solicitud_servicio
JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
LEFT JOIN dbo.empleado AS e ON e.id_empleado = ss.id_tecnico_realiza
LEFT JOIN dbo.venta AS v ON v.id_venta = i.id_venta_pago
LEFT JOIN dbo.cuenta_usuario AS cr ON cr.id_cuenta_usuario = i.id_cuenta_revisa;
GO

-- Envoltura concedida de P5: resuelve al administrador por su identificador institucional (D-87; 51041 sin identificador, 51040 otro rol) xd
CREATE OR ALTER PROCEDURE dbo.usp_revisar_incidencia_servicio
    @identificador_administrador varchar(20),
    @id_incidencia int,
    @motivo_revision nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_revisar_incidencia_servicio_con_referencia @id_cuenta_administrador = @cuenta, @id_incidencia = @id_incidencia,
        @motivo_revision = @motivo_revision, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- 7. Permisos (D-51): la aplicacion ejecuta las envolturas y lee las vistas; los internos, las funciones y las tablas no se conceden xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_compra_servicios TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_reprogramar_solicitud_pendiente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_revisar_incidencia_servicio TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_caja_lineas_por_cobrar TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_caja_compras_por_cobrar TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_estado_compra_servicio TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_admin_incidencias_servicio TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_lineas_servicio_recibo_caja TO rol_portal_paciente;
-- usp_cobrar_venta sigue concedido desde 012 y no cambia de firma xd
GO
PRINT N'021_d94_servicios_hospital: aplicada';
GO
