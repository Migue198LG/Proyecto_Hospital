/*
  043_administracion_bitacoras_busqueda.sql xd
  Bloque 6 (administracion): bitacora de eventos de cuenta (UI-A06, D-120), busqueda de personas del administrador, vinculos de tutor y registro de cliente sin
  cuenta (UI-A09, D-129) xd
  Objetos nuevos (cuatro procedimientos de lectura, concedidos a rol_portal_paciente, la identidad de la aplicacion, D-51): usp_listar_bitacora_eventos_cuenta,
  usp_buscar_personas_admin, usp_vinculos_tutor_admin y usp_registro_cliente_sin_cuenta_admin. Todos resuelven al administrador por su identificador institucional
  (D-87) con usp_resolver_administrador (030): 51041 si falta, 51040 si no esta autorizado xd
  No cambia el esquema ni redefine ningun objeto existente (ni usp_expediente_paciente de 035 ni usp_listar_bitacora_catalogo de 030). Se puede volver a correr
  (CREATE OR ALTER, GRANT idempotente). Solo lecturas: sin transaccion explicita xd
  Errores de este bloque (reservado 51360-51369): 51360 el cliente sin cuenta no existe; 51369 la comprobacion final de esta migracion encontro un objeto faltante
  o sin permiso. 51361 a 51368 sin usar; 51370 a 51379 quedan reservados para el bloque 7 (clientes sin cuenta y datos de demostracion), que no esta construido.
  Se reusan 51180 (periodo no valido), 51181 (filtro de lectura no valido) y 51242 (el paciente no existe) xd
  Decisiones de lectura PROVISIONALES, sin decision del dueno: (1) la bitacora de eventos no expone acceso_intentado (es el texto tecleado al fallar el inicio de
  sesion y puede ser una contrasena escrita en el campo equivocado); (2) la busqueda es de 2 a 100 caracteres y topa en 20 por conjunto; nunca busca por el numero
  interno; (3) un registro de cliente sin cuenta nunca se une a un paciente por nombre ni por ningun otro dato (D-129) xd
  Depende de 001, 003, 011, 013, 019, 020, 030, 035 y 036 xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Bitacora de eventos de cuenta (solo lectura; el administrador la lee, D-120) xd
-- ============================================================ xd

-- Periodo local con los dos extremos incluidos, tipo de evento exacto, cuenta sujeto exacta (identificador institucional o correo de acceso), pagina y total;
-- lo mas reciente primero. No devuelve acceso_intentado xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_bitacora_eventos_cuenta
    @identificador_administrador varchar(20),
    @desde date = NULL,
    @hasta date = NULL,
    @tipo_evento varchar(40) = NULL,
    @cuenta nvarchar(4000) = NULL,
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @adm int, @desde_utc datetime2(3), @hasta_utc datetime2(3), @correo nvarchar(254), @ident nvarchar(254);
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @adm OUTPUT;
    EXEC dbo.usp_validar_filtros_lectura @desde = @desde, @hasta = @hasta, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    SET @tipo_evento = NULLIF(dbo.fn_texto_limpio(@tipo_evento), N'');
    IF @tipo_evento IS NOT NULL AND (LEN(@tipo_evento) > 32 OR @tipo_evento COLLATE Latin1_General_BIN2 LIKE N'%[^a-z_]%')
        THROW 51181, N'El tipo de evento no es válido.', 1;
    SET @cuenta = NULLIF(dbo.fn_texto_limpio(@cuenta), N'');
    IF @cuenta IS NOT NULL AND LEN(@cuenta) > 254 THROW 51181, N'La cuenta no es válida.', 1;
    -- El parametro es mas ancho que el correo (254) para que un texto largo se rechace aqui y no se recorte en silencio xd
    SET @correo = dbo.fn_normalizar_correo(@cuenta);
    SET @ident = UPPER(@cuenta);
    SELECT @total = COUNT(*)
    FROM dbo.bitacora_evento_cuenta AS b
    LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = b.id_cuenta_usuario
    WHERE (@desde_utc IS NULL OR b.fecha_registro >= @desde_utc) AND (@hasta_utc IS NULL OR b.fecha_registro < @hasta_utc)
      AND (@tipo_evento IS NULL OR b.tipo_evento = @tipo_evento)
      AND (@cuenta IS NULL OR cu.identificador_institucional = @ident OR cu.correo_acceso = @correo);
    SELECT b.id_bitacora_evento_cuenta AS logId, b.fecha_registro AS loggedAt, b.tipo_evento AS eventType,
           COALESCE(cu.identificador_institucional, cu.correo_acceso) AS subjectAccount, rs.codigo AS subjectRole,
           COALESCE(CONCAT(e1.nombre, N' ', e1.apellido_paterno, CASE WHEN e1.apellido_materno IS NULL THEN N'' ELSE N' ' + e1.apellido_materno END),
                    CONCAT(e2.nombre, N' ', e2.apellido_paterno, CASE WHEN e2.apellido_materno IS NULL THEN N'' ELSE N' ' + e2.apellido_materno END),
                    CONCAT(p1.nombre, N' ', p1.apellido_paterno, CASE WHEN p1.apellido_materno IS NULL THEN N'' ELSE N' ' + p1.apellido_materno END),
                    CONCAT(p2.nombre, N' ', p2.apellido_paterno, CASE WHEN p2.apellido_materno IS NULL THEN N'' ELSE N' ' + p2.apellido_materno END)) AS subjectName,
           b.valor_anterior AS previousValue, b.valor_nuevo AS newValue, b.tipo_actor AS actorType,
           COALESCE(ca.identificador_institucional, ca.correo_acceso) AS actor, b.ip_cliente AS ip, b.motivo AS reason
    FROM dbo.bitacora_evento_cuenta AS b
    LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = b.id_cuenta_usuario
    LEFT JOIN dbo.rol AS rs ON rs.id_rol = cu.id_rol
    LEFT JOIN dbo.cuenta_usuario AS ca ON ca.id_cuenta_usuario = b.id_cuenta_actor
    LEFT JOIN dbo.empleado AS e1 ON e1.id_empleado = b.id_empleado
    LEFT JOIN dbo.empleado AS e2 ON b.id_empleado IS NULL AND e2.id_cuenta_usuario = b.id_cuenta_usuario
    LEFT JOIN dbo.paciente AS p1 ON p1.id_paciente = b.id_paciente
    LEFT JOIN dbo.paciente AS p2 ON b.id_paciente IS NULL AND p2.id_cuenta_usuario = b.id_cuenta_usuario
    WHERE (@desde_utc IS NULL OR b.fecha_registro >= @desde_utc) AND (@hasta_utc IS NULL OR b.fecha_registro < @hasta_utc)
      AND (@tipo_evento IS NULL OR b.tipo_evento = @tipo_evento)
      AND (@cuenta IS NULL OR cu.identificador_institucional = @ident OR cu.correo_acceso = @correo)
    ORDER BY b.fecha_registro DESC, b.id_bitacora_evento_cuenta DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- ============================================================ xd
-- Busqueda de personas del administrador (UI-A09) xd
-- ============================================================ xd

-- Por nombre sin acentos ni mayusculas, prefijo de CURP, correo (de acceso o de contacto) o digitos del telefono; nunca por el numero interno. Siempre dos
-- conjuntos: pacientes (activos e inactivos) y clientes sin cuenta, de a lo mas 20 filas cada uno. @conjunto (1 o 2) pide solo uno, como en el expediente (035); sin el, los dos xd
CREATE OR ALTER PROCEDURE dbo.usp_buscar_personas_admin
    @identificador_administrador varchar(20),
    @texto nvarchar(4000),
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @adm int, @t nvarchar(4000), @patron nvarchar(4000), @patron_curp nvarchar(4000), @d nvarchar(4000), @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @adm OUTPUT;
    SET @t = NULLIF(dbo.fn_texto_limpio(@texto), N'');
    IF @t IS NULL OR LEN(@t) < 2 OR LEN(@t) > 100 THROW 51181, N'El texto de búsqueda va de 2 a 100 caracteres.', 1;
    IF @conjunto IS NOT NULL AND @conjunto NOT BETWEEN 1 AND 2 THROW 51181, N'El conjunto de la búsqueda va de 1 a 2.', 1;
    -- LIKE con ESCAPE: %, _ y [ se buscan literalmente xd
    SET @patron = N'%' + REPLACE(REPLACE(REPLACE(REPLACE(@t, N'\', N'\\'), N'%', N'\%'), N'_', N'\_'), N'[', N'\[') + N'%';
    SET @patron_curp = REPLACE(REPLACE(REPLACE(REPLACE(UPPER(@t), N'\', N'\\'), N'%', N'\%'), N'_', N'\_'), N'[', N'\[') + N'%';
    -- Digitos del telefono: sin espacios, mas, guiones ni parentesis; solo si queda con 2 o mas y todos son digitos xd
    SET @d = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@t, N' ', N''), N'+', N''), N'-', N''), N'(', N''), N')', N'');
    IF LEN(@d) < 2 OR @d COLLATE Latin1_General_BIN2 LIKE N'%[^0-9]%' SET @d = NULL;

    IF @conjunto IS NULL OR @conjunto = 1
    SELECT TOP (20) p.id_paciente AS patientId,
           CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS fullName,
           p.fecha_nacimiento AS birthDate, dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) AS age, p.curp AS curp,
           COALESCE(cu.correo_acceso, p.correo_contacto) AS email, p.telefono AS phone,
           CAST(CASE WHEN p.id_cuenta_usuario IS NOT NULL THEN 1 ELSE 0 END AS bit) AS hasAccount, CAST(p.activo AS bit) AS active,
           CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor
    FROM dbo.paciente AS p
    LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario
    WHERE CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) LIKE @patron ESCAPE N'\' COLLATE Latin1_General_CI_AI
       OR p.curp LIKE @patron_curp ESCAPE N'\' COLLATE Latin1_General_BIN2
       OR cu.correo_acceso LIKE @patron ESCAPE N'\' COLLATE Latin1_General_CI_AI
       OR p.correo_contacto LIKE @patron ESCAPE N'\' COLLATE Latin1_General_CI_AI
       OR (@d IS NOT NULL AND REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(p.telefono, N' ', N''), N'+', N''), N'-', N''), N'(', N''), N')', N'') LIKE N'%' + @d + N'%')
    ORDER BY fullName, p.id_paciente;

    IF @conjunto IS NULL OR @conjunto = 2
    SELECT TOP (20) c.id_cliente_sin_cuenta AS customerId,
           CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END) AS fullName,
           c.fecha_nacimiento AS birthDate, dbo.fn_edad_paciente(c.fecha_nacimiento, @hoy) AS age, c.telefono AS phone, c.correo_contacto AS email,
           CASE WHEN t.id_tutor IS NULL THEN NULL
                ELSE CONCAT(t.nombre, N' ', t.apellido_paterno, CASE WHEN t.apellido_materno IS NULL THEN N'' ELSE N' ' + t.apellido_materno END) END AS guardianName,
           c.fecha_creacion AS registeredAt
    FROM dbo.cliente_sin_cuenta AS c
    LEFT JOIN dbo.tutor AS t ON t.id_tutor = c.id_tutor
    WHERE CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END) LIKE @patron ESCAPE N'\' COLLATE Latin1_General_CI_AI
       OR c.correo_contacto LIKE @patron ESCAPE N'\' COLLATE Latin1_General_CI_AI
       OR (@d IS NOT NULL AND REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(c.telefono, N' ', N''), N'+', N''), N'-', N''), N'(', N''), N')', N'') LIKE N'%' + @d + N'%')
    ORDER BY fullName, c.id_cliente_sin_cuenta;
END;
GO

-- ============================================================ xd
-- Vinculos de tutor de un paciente (UI-A09) xd
-- ============================================================ xd

-- Un conjunto: los tutores del paciente (direction = guardian) y los menores a cargo de su cuenta (direction = minor); activos primero, luego el mas reciente xd
CREATE OR ALTER PROCEDURE dbo.usp_vinculos_tutor_admin
    @identificador_administrador varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @adm int, @cuenta_paciente int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @adm OUTPUT;
    IF @id_paciente IS NULL OR @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente) THROW 51242, N'El paciente no existe.', 1;
    SELECT @cuenta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
    SELECT v.linkId, v.direction, v.minorPatientId, v.minorName, v.guardianName, v.guardianPatientId, v.relationship, v.active, v.linkedAt, v.endedAt, v.endReason
    FROM (SELECT pt.id_paciente_tutor AS linkId, CAST('guardian' AS varchar(8)) AS direction, pt.id_paciente AS minorPatientId,
                 CONCAT(m.nombre, N' ', m.apellido_paterno, CASE WHEN m.apellido_materno IS NULL THEN N'' ELSE N' ' + m.apellido_materno END) AS minorName,
                 CONCAT(t.nombre, N' ', t.apellido_paterno, CASE WHEN t.apellido_materno IS NULL THEN N'' ELSE N' ' + t.apellido_materno END) AS guardianName,
                 gp.id_paciente AS guardianPatientId, pt.parentesco AS relationship, CAST(pt.activo AS bit) AS active,
                 pt.fecha_vinculacion AS linkedAt, pt.fecha_desvinculacion AS endedAt, pt.motivo_fin AS endReason
          FROM dbo.paciente_tutor AS pt
          JOIN dbo.paciente AS m ON m.id_paciente = pt.id_paciente
          JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
          LEFT JOIN dbo.paciente AS gp ON gp.id_cuenta_usuario = t.id_cuenta_usuario
          WHERE pt.id_paciente = @id_paciente
          UNION ALL
          SELECT pt.id_paciente_tutor, 'minor', pt.id_paciente,
                 CONCAT(m.nombre, N' ', m.apellido_paterno, CASE WHEN m.apellido_materno IS NULL THEN N'' ELSE N' ' + m.apellido_materno END),
                 CONCAT(t.nombre, N' ', t.apellido_paterno, CASE WHEN t.apellido_materno IS NULL THEN N'' ELSE N' ' + t.apellido_materno END),
                 gp.id_paciente, pt.parentesco, CAST(pt.activo AS bit), pt.fecha_vinculacion, pt.fecha_desvinculacion, pt.motivo_fin
          FROM dbo.paciente_tutor AS pt
          JOIN dbo.paciente AS m ON m.id_paciente = pt.id_paciente
          JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
          LEFT JOIN dbo.paciente AS gp ON gp.id_cuenta_usuario = t.id_cuenta_usuario
          WHERE @cuenta_paciente IS NOT NULL AND t.id_cuenta_usuario = @cuenta_paciente) AS v
    ORDER BY v.active DESC, v.linkedAt DESC, v.linkId DESC;
END;
GO

-- ============================================================ xd
-- Registro de un cliente sin cuenta (UI-A09, D-129) xd
-- ============================================================ xd

-- Tres conjuntos, siempre: encabezado, servicios comprados (con pago derivado y resumen del resultado) y ventas finalizadas. Solo de ese cliente: nunca se une a
-- un paciente por nombre ni por otro dato (D-129). @conjunto (1 a 3) pide solo uno, como en el expediente (035). Si no existe, 51360 xd
CREATE OR ALTER PROCEDURE dbo.usp_registro_cliente_sin_cuenta_admin
    @identificador_administrador varchar(20),
    @id_cliente_sin_cuenta int,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @adm int, @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @adm OUTPUT;
    IF @id_cliente_sin_cuenta IS NULL OR @id_cliente_sin_cuenta < 1 THROW 51181, N'El identificador del cliente sin cuenta no es válido.', 1;
    IF @conjunto IS NOT NULL AND @conjunto NOT BETWEEN 1 AND 3 THROW 51181, N'El conjunto del registro va de 1 a 3.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.cliente_sin_cuenta AS c WHERE c.id_cliente_sin_cuenta = @id_cliente_sin_cuenta)
        THROW 51360, N'El cliente sin cuenta no existe.', 1;

    -- (1) encabezado xd
    IF @conjunto IS NULL OR @conjunto = 1
    SELECT c.id_cliente_sin_cuenta AS customerId,
           CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END) AS fullName,
           c.genero AS gender, c.fecha_nacimiento AS birthDate, dbo.fn_edad_paciente(c.fecha_nacimiento, @hoy) AS age, c.telefono AS phone, c.correo_contacto AS email,
           CASE WHEN t.id_tutor IS NULL THEN NULL
                ELSE CONCAT(t.nombre, N' ', t.apellido_paterno, CASE WHEN t.apellido_materno IS NULL THEN N'' ELSE N' ' + t.apellido_materno END) END AS guardianName,
           c.parentesco_tutor AS guardianRelationship, t.telefono AS guardianPhone, t.correo_contacto AS guardianEmail,
           cr.identificador_institucional AS registeredBy, c.fecha_creacion AS registeredAt
    FROM dbo.cliente_sin_cuenta AS c
    LEFT JOIN dbo.tutor AS t ON t.id_tutor = c.id_tutor
    LEFT JOIN dbo.cuenta_usuario AS cr ON cr.id_cuenta_usuario = c.id_cuenta_registro
    WHERE c.id_cliente_sin_cuenta = @id_cliente_sin_cuenta;

    -- (2) servicios comprados: pago derivado de fn_pago_solicitud (035) y el ultimo resultado (el administrador lee resultados, D-35) xd
    IF @conjunto IS NULL OR @conjunto = 2
    SELECT rs.folio AS reservationFolio, ss.id_solicitud_servicio AS serviceRequestId, ss.nombre_servicio_congelado AS serviceName,
           ss.nombre_laboratorio_congelado AS laboratory, ss.precio_unitario AS unitPrice, ss.cantidad AS quantity, ss.fecha_inicio_programado AS scheduledAt,
           ss.estado_cumplimiento AS fulfillment, pg.pagada AS paid, res.resumen_resultado AS resultSummary
    FROM dbo.reserva_servicio AS rs
    JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = rs.id_reserva_servicio
    OUTER APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pg
    OUTER APPLY (SELECT TOP (1) r.resumen_resultado FROM dbo.resultado_servicio AS r WHERE r.id_solicitud_servicio = ss.id_solicitud_servicio
                 ORDER BY r.id_resultado_servicio DESC) AS res
    WHERE rs.id_cliente_sin_cuenta = @id_cliente_sin_cuenta
    ORDER BY ss.fecha_inicio_programado DESC, ss.id_solicitud_servicio DESC;

    -- (3) ventas finalizadas xd
    IF @conjunto IS NULL OR @conjunto = 3
    SELECT v.folio_recibo AS folio, v.fecha_finalizacion AS soldAt, cj.identificador_institucional AS cashierId, v.monto_total AS total
    FROM dbo.venta AS v JOIN dbo.cuenta_usuario AS cj ON cj.id_cuenta_usuario = v.id_cuenta_cajero
    WHERE v.id_cliente_sin_cuenta = @id_cliente_sin_cuenta AND v.estado = 'finalized'
    ORDER BY v.fecha_finalizacion DESC, v.id_venta DESC;
END;
GO

-- ============================================================ xd
-- Permisos: solo EXECUTE, ningun permiso de tabla nuevo (D-51) xd
-- ============================================================ xd

GRANT EXECUTE ON OBJECT::dbo.usp_listar_bitacora_eventos_cuenta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_buscar_personas_admin TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_vinculos_tutor_admin TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registro_cliente_sin_cuenta_admin TO rol_portal_paciente;
GO

-- ============================================================ xd
-- Comprobacion final: los cuatro procedimientos existen y el rol de la aplicacion puede ejecutarlos; si no, THROW 51369 xd
-- ============================================================ xd

DECLARE @faltan nvarchar(max) = N'';
SELECT @faltan += N' ' + x.nombre
FROM (VALUES (N'usp_listar_bitacora_eventos_cuenta'), (N'usp_buscar_personas_admin'), (N'usp_vinculos_tutor_admin'), (N'usp_registro_cliente_sin_cuenta_admin')) AS x (nombre)
WHERE OBJECT_ID(N'dbo.' + x.nombre, N'P') IS NULL
   OR NOT EXISTS (SELECT 1 FROM sys.database_permissions AS dp
                  JOIN sys.database_principals AS r ON r.principal_id = dp.grantee_principal_id AND r.name = N'rol_portal_paciente'
                  WHERE dp.class = 1 AND dp.major_id = OBJECT_ID(N'dbo.' + x.nombre) AND dp.permission_name = N'EXECUTE' AND dp.state IN ('G', 'W'));
IF @faltan <> N'' THROW 51369, N'La migracion 043 termino pero falta un objeto o su permiso; revise la comprobacion final.', 1;
GO
