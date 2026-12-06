/*
  prueba_inasistencia.sql xd
  Prueba autocontenida de la inasistencia automatica de consultas (D-91; 009_cancelaciones.sql) con fechas de referencia fijas xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_inasistencia.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema
  (con -d, que es obligatorio, se elige la base). Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta.
  La bitacora de estados es de solo insercion (RN-17): la prueba no desactiva disparadores ni borra filas de bitacora ni de lo que ella referencia.
  Los casos con referencia fija llaman a usp_marcar_inasistencias acotado al paciente de cada caso; el barrido con el reloj real va al final
  porque confirma cambios en la copia (marca las citas pasadas de la semilla); la carrera barrido contra llegada esta en prueba_concurrencia_inasistencia.sh xd
*/
-- Guardia: nunca en la base de presentacion ni en las del sistema; sin -d la conexion cae en master y se rechaza xd
IF DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb')
BEGIN
    -- NOEXEC detiene el resto del script tambien en SSMS o en sqlcmd sin -b xd
    DECLARE @base nvarchar(128) = DB_NAME();
    RAISERROR(N'Esta prueba no corre en la base %s; use -d con una copia de prueba.', 16, 1, @base) WITH NOWAIT;
    SET NOEXEC ON;
END;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE TABLE #res (caso nvarchar(200) NOT NULL, ok bit NOT NULL);
CREATE TABLE #ult (folio varchar(20) NULL, status nvarchar(100) NULL, refundPercent decimal(5,2) NULL, refundAmount decimal(12,2) NULL, refundState varchar(12) NULL);
CREATE TABLE #pre1 (folio varchar(20) NULL, status nvarchar(100) NULL, cancelable bit NULL, reason nvarchar(120) NULL, startAt datetime2(3) NULL,
                    paidAmount decimal(12,2) NULL, refundable bit NULL, currentPercent decimal(5,2) NULL, estimatedRefund decimal(12,2) NULL);
CREATE TABLE #pre2 (pct decimal(5,2) NULL, fromAt datetime2(3) NULL, toAt datetime2(3) NULL, isCurrent bit NULL);
CREATE TABLE #bar (expiredCount int NULL, noShowCount int NULL, completedRefunds int NULL);
CREATE TABLE #citas (id_cita int NOT NULL);
GO

-- Registra el resultado de una comprobacion xd
CREATE PROCEDURE #verificar @caso nvarchar(200), @cond bit, @detalle nvarchar(300) = N''
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO #res (caso, ok) VALUES (@caso, ISNULL(@cond, 0));
    IF ISNULL(@cond, 0) = 1 PRINT N'OK  ' + @caso;
    ELSE PRINT N'FALLA ' + @caso + N': ' + @detalle;
END;
GO

-- Cancela con referencia fija y compara el numero de error con el esperado (0 = exito); el resultado queda en #ult xd
CREATE PROCEDURE #cancelar
    @caso nvarchar(200), @folio varchar(20), @pac int, @cuenta int, @ref datetime2(3), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #ult;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #ult (folio, status, refundPercent, refundAmount, refundState)
            EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cuenta, @fecha_referencia = @ref;
        ELSE
            EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @pac, @id_cuenta_actor = @cuenta, @fecha_referencia = @ref;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Vista previa con referencia fija: deja el resumen en #pre1 y las bandas en #pre2; compara el error esperado (0 = exito) xd
CREATE PROCEDURE #previa
    @caso nvarchar(200), @folio varchar(20), @pac int, @ref datetime2(3), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #pre1;
    DELETE FROM #pre2;
    BEGIN TRY
        INSERT INTO #pre1 EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @pac, @fecha_referencia = @ref, @conjunto = 1;
        INSERT INTO #pre2 EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @pac, @fecha_referencia = @ref, @conjunto = 2;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Ejecuta una sentencia como el usuario de la aplicacion y compara el error esperado (0 = exito).
-- El usuario se busca como miembro de rol_portal_paciente, porque en una copia de prueba no se llama app_hospital xd
CREATE PROCEDURE #como_app @caso nvarchar(200), @sql nvarchar(max), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DECLARE @u sysname = (SELECT TOP (1) m.name
                          FROM sys.database_role_members AS rm
                          JOIN sys.database_principals AS ro ON ro.principal_id = rm.role_principal_id AND ro.name = N'rol_portal_paciente'
                          JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id AND m.type = 'S'
                          ORDER BY m.name);
    BEGIN TRY
        EXECUTE AS USER = @u;
        EXEC sys.sp_executesql @sql;
        REVERT;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
        IF USER_NAME() = @u REVERT;
    END CATCH;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Doctor de prueba con su propio consultorio xd
CREATE PROCEDURE #mk_doc @run int, @esp smallint, @id int OUTPUT, @room smallint OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('K' + CAST(@run AS varchar(4)) + '01', N'Consultorio de prueba de cancelaciones', 1);
    SET @room = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES ('PRK-' + CAST(@run AS varchar(4)) + '-01', N'Prueba', N'DoctorCancelacion' + CAST(@run AS varchar(4)),
            'PRUK' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores)
    VALUES (@id, 'PRK' + CAST(@run AS varchar(4)) + '01', @esp, @esp, 1);
END;
GO

-- Paciente y cita de prueba. @n distingue el caso: da el nombre, el inicio (@base mas 30 minutos por unidad) y la cuenta del paciente.
-- Estado 1: linea emitida sin pago; @ant_h es cuantas horas antes del inicio se creo (por omision 1; 100 la deja vencida).
-- Estado 2 o 6: linea pagada con un pago de @monto (por omision el precio); @sinpago lo omite. Los demas estados no llevan linea xd
CREATE PROCEDURE #nuevo
    @run int, @n int, @estado tinyint, @doc int, @esp smallint, @room smallint, @base datetime2(3),
    @precio decimal(12,2), @monto decimal(12,2), @sinpago bit, @ant_h int, @con_cuenta bit,
    @pac int OUTPUT, @cita int OUTPUT, @folio varchar(20) OUTPUT, @inicio datetime2(3) OUTPUT, @cta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn varchar(3) = CAST(@n AS varchar(3));
    DECLARE @precio_f decimal(12,2) = ISNULL(@precio, (SELECT e.precio_consulta FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp));
    DECLARE @creacion datetime2(3), @lc int, @ev bigint, @monto_f decimal(12,2) = ISNULL(@monto, @precio_f);
    SET @cta = NULL;
    IF @con_cuenta = 1
    BEGIN
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
        VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'cxp' + @nn + '_' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
        SET @cta = SCOPE_IDENTITY();
        INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
        VALUES (@cta, N'Prueba', N'PacienteCan' + @nn + N'x' + CAST(@run AS varchar(4)), '1990-01-01',
                'PRUK' + CAST(@run AS char(4)) + RIGHT('0' + @nn, 2) + 'HABCDEA0');
    END
    ELSE
        INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento)
        VALUES (N'Prueba', N'PacienteCan' + @nn + N'x' + CAST(@run AS varchar(4)), '1990-01-01');
    SET @pac = SCOPE_IDENTITY();

    SET @inicio = DATEADD(minute, 30 * @n, @base);
    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    SET @creacion = CASE WHEN @estado = 1 THEN DATEADD(hour, -ISNULL(@ant_h, 1), @inicio) ELSE DATEADD(day, -3, @inicio) END;
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@folio, @pac, @doc, @esp, @room, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
            (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
            @estado, @inicio, DATEADD(minute, 120, @inicio), @precio_f, DATEADD(hour, 8, @creacion),
            (SELECT TOP (1) id_cuenta_usuario FROM dbo.cuenta_usuario ORDER BY id_cuenta_usuario), @creacion);
    SET @cita = SCOPE_IDENTITY();
    INSERT INTO #citas (id_cita) VALUES (@cita);

    IF @estado = 1 AND @precio_f > 0
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
        VALUES (@cita, '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19), @precio_f, @creacion, DATEADD(hour, 8, @creacion), 'issued');
    IF @estado IN (2, 6) AND @sinpago = 0 AND @monto_f > 0
    BEGIN
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
        VALUES (@cita, '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19), @monto_f, @creacion, DATEADD(hour, 8, @creacion), 'paid');
        SET @lc = SCOPE_IDENTITY();
        INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
        VALUES (@lc, 'prk-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @creacion, @creacion);
        SET @ev = SCOPE_IDENTITY();
        INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
        VALUES (@lc, @ev, 'PRK-' + CAST(NEWID() AS varchar(36)), @monto_f, @creacion, @creacion);
    END;
END;
GO

-- Huella SHA-256 del contenido completo (todas las columnas) de las filas de las citas de #neg y de lo que cuelga de ellas xd
CREATE PROCEDURE #huella @h varchar(64) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @x nvarchar(max) = CONCAT(
        (SELECT * FROM dbo.cita WHERE id_cita IN (SELECT id_cita FROM #neg) ORDER BY id_cita FOR XML PATH('cita'), BINARY BASE64),
        (SELECT * FROM dbo.bitacora_estado_cita WHERE id_cita IN (SELECT id_cita FROM #neg) ORDER BY id_bitacora_estado_cita FOR XML PATH('bitacora'), BINARY BASE64),
        (SELECT * FROM dbo.solicitud_reembolso WHERE id_cita IN (SELECT id_cita FROM #neg) ORDER BY id_solicitud_reembolso FOR XML PATH('reembolso'), BINARY BASE64),
        (SELECT * FROM dbo.linea_captura WHERE id_cita IN (SELECT id_cita FROM #neg) ORDER BY id_linea_captura FOR XML PATH('linea'), BINARY BASE64),
        (SELECT pg.* FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita IN (SELECT id_cita FROM #neg) ORDER BY pg.id_pago_en_linea FOR XML PATH('pago'), BINARY BASE64),
        (SELECT * FROM dbo.llegada WHERE id_cita IN (SELECT id_cita FROM #neg) ORDER BY id_llegada FOR XML PATH('llegada'), BINARY BASE64),
        (SELECT * FROM dbo.receta WHERE id_cita IN (SELECT id_cita FROM #neg) ORDER BY id_receta FOR XML PATH('receta'), BINARY BASE64),
        (SELECT * FROM dbo.bitacora_historial_consulta WHERE id_cita IN (SELECT id_cita FROM #neg) ORDER BY id_bitacora_historial_consulta FOR XML PATH('historial'), BINARY BASE64));
    SET @h = CONVERT(varchar(64), HASHBYTES('SHA2_256', ISNULL(@x, N'')), 2);
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRK-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

-- Inicios fijos: el caso n empieza 30 minutos por n despues del primero (miercoles 2027-03-03 10:00 hora local); @sv son citas ya pasadas para el reloj real xd
DECLARE @s0 datetime2(3) = '2027-03-03T16:00:00';
DECLARE @sv datetime2(3) = '2026-06-01T16:00:00';
DECLARE @sr datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 120, SYSUTCDATETIME()) AS date) AS datetime2(3)));
DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @e_mge);

-- Una recepcionista activa y un doctor con su consultorio xd
DECLARE @id_rec_rol tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist');
DECLARE @n1 int = 90000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-' + CAST(@n1 AS varchar(5)))
    SET @n1 = 90000 + ABS(CHECKSUM(NEWID())) % 9000;
DECLARE @rec int;
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES (@id_rec_rol, 'REC-' + CAST(@n1 AS varchar(5)), 'x');
SET @rec = SCOPE_IDENTITY();
DECLARE @doc int, @room smallint;
EXEC #mk_doc @run, @e_mge, @doc OUTPUT, @room OUTPUT;

DECLARE @p int, @c int, @f varchar(20), @i datetime2(3), @a int, @r datetime2(3), @ok bit, @det nvarchar(300), @e int, @m int;
DECLARE @nombre7 nvarchar(50) = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 7);
DECLARE @nombre2 nvarchar(50) = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 2);

-- ===== D-91: con 15 minutos y 1 ms despues del inicio, sin llegada ni receta, pasa a estado 7 xd
EXEC #nuevo @run, 1, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(millisecond, 1, DATEADD(minute, 15, @i));
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @r, @id_paciente = @p, @marcadas = @m OUTPUT;
SET @ok = CASE WHEN @m = 1 AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 7 AND fecha_cancelacion IS NULL AND derecho_reembolso IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: a inicio + 15 min + 1 ms la cita pagada sin llegada pasa a estado 7 y cuenta 1', @ok, N'no paso a estado 7';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c) = 1
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 2 AND id_estado_cita_nuevo = 7
                            AND tipo_actor = 'system' AND id_cuenta_actor IS NULL AND monto_reembolsado = 0 AND fecha_registro = @r AND folio_cita = @f
                            AND fecha_inicio_cita = @i AND motivo LIKE N'Inasistencia automática%') THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: la bitacora registra 2 a 7, actor del sistema, monto 0, la referencia y el motivo', @ok, N'falta o difiere la fila de bitacora';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c)
                AND EXISTS (SELECT 1 FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura WHERE lc.id_cita = @c AND lc.estado = 'paid' AND pg.monto = @precio) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: no se crea reembolso y el pago y la linea de captura no cambian (D-43)', @ok, N'hay reembolso o cambio de pago';
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @r, @id_paciente = @p, @marcadas = @m OUTPUT;
SET @ok = CASE WHEN @m = 0 AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c) = 1 AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: un segundo barrido no cambia nada (cuenta 0, una sola fila de bitacora)', @ok, N'el segundo barrido cambio algo';
-- Historial de consultas (RF-15): una fila no_show del sistema con el mismo instante y los datos de la cita, sin duplicarse con el segundo barrido xd
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE id_cita = @c) = 1
                AND EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta AS h JOIN dbo.cita AS ci ON ci.id_cita = h.id_cita
                            WHERE h.id_cita = @c AND h.tipo_actor = 'system' AND h.id_cuenta_actor IS NULL AND h.ip_cliente IS NULL AND h.desenlace_consulta = 'no_show'
                              AND h.fecha_registro = @r AND h.folio_cita = ci.folio AND h.id_paciente = ci.id_paciente AND h.id_doctor = ci.id_doctor
                              AND h.id_especialidad = ci.id_especialidad AND h.id_consultorio = ci.id_consultorio AND h.folio_receta IS NULL
                              AND h.fecha_cita = CAST(dbo.fn_hora_local(ci.fecha_inicio) AS date) AND h.hora_cita = CAST(dbo.fn_hora_local(ci.fecha_inicio) AS time(0))) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: el historial de consultas tiene una sola fila no_show del sistema con la referencia y los datos de la cita (RF-15)', @ok, N'falta o difiere la fila del historial';
-- Atomicidad: bajo una transaccion exterior que se deshace, el estado y las dos bitacoras se deshacen juntos xd
DECLARE @pat int, @cat int, @fat varchar(20), @iat datetime2(3), @aat int, @rat datetime2(3);
EXEC #nuevo @run, 25, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pat OUTPUT, @cat OUTPUT, @fat OUTPUT, @iat OUTPUT, @aat OUTPUT;
SET @rat = DATEADD(millisecond, 1, DATEADD(minute, 15, @iat));
DECLARE @dentro nvarchar(60);
BEGIN TRANSACTION;
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @rat, @id_paciente = @pat, @marcadas = @m OUTPUT;
SET @dentro = CONCAT((SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cat), N'/', (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @cat), N'/', (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE id_cita = @cat));
ROLLBACK TRANSACTION;
SET @det = CONCAT(N'dentro ', @dentro, N' marcadas ', @m);
SET @ok = CASE WHEN @dentro = N'7/1/1' AND @m = 1 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cat) = 2
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @cat) AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_historial_consulta WHERE id_cita = @cat) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: estado, bitacora de estados e historial se escriben y se deshacen juntos en una transaccion exterior', @ok, @det;
-- Una cita ya marcada como no acudio da la misma respuesta que antes del barrido: fuera de la ventana, 51014 xd
SET @e = 0;
BEGIN TRY EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @c, @tipo_documento = 'ine', @id_cuenta_recepcion = @rec, @fecha_referencia = @r; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'esperado 51014 obtenido ', @e);
SET @ok = CASE WHEN @e = 51014 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: una cita ya marcada como no acudio rechaza la llegada con 51014, igual que antes del barrido', @ok, @det;

-- Casos negativos: se toma una huella de las citas, la bitacora, los reembolsos y los pagos antes y despues xd
CREATE TABLE #neg (id_cita int NOT NULL);
DECLARE @pn1 int, @cn1 int, @fn1 varchar(20), @in1 datetime2(3), @an1 int;  -- exactamente inicio + 15 min
DECLARE @pn2 int, @cn2 int, @fn2 varchar(20), @in2 datetime2(3), @an2 int;  -- con llegada
DECLARE @pn3 int, @cn3 int, @fn3 varchar(20), @in3 datetime2(3), @an3 int;  -- con receta
EXEC #nuevo @run, 2, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pn1 OUTPUT, @cn1 OUTPUT, @fn1 OUTPUT, @in1 OUTPUT, @an1 OUTPUT;
EXEC #nuevo @run, 3, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pn2 OUTPUT, @cn2 OUTPUT, @fn2 OUTPUT, @in2 OUTPUT, @an2 OUTPUT;
EXEC #nuevo @run, 4, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pn3 OUTPUT, @cn3 OUTPUT, @fn3 OUTPUT, @in3 OUTPUT, @an3 OUTPUT;
INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad) VALUES (@cn2, @rec, DATEADD(minute, 10, @in2), 'ine');
INSERT INTO dbo.expediente_medico (id_paciente) VALUES (@pn3);
INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico) VALUES (@cn3, @doc, SCOPE_IDENTITY());
INSERT INTO #neg (id_cita) VALUES (@cn1), (@cn2), (@cn3);
-- Estados 1, 3, 4, 5, 6 y 8: ninguno debe cambiar, aunque haya pasado mucho tiempo xd
DECLARE @k int = 5, @est tinyint, @pk int, @ck int, @fk varchar(20), @ik datetime2(3), @ak int;
DECLARE @estados TABLE (est tinyint NOT NULL);
INSERT INTO @estados VALUES (1), (3), (4), (5), (6), (8);
DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT est FROM @estados ORDER BY est;
OPEN cur;
FETCH NEXT FROM cur INTO @est;
WHILE @@FETCH_STATUS = 0
BEGIN
    EXEC #nuevo @run, @k, @est, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pk OUTPUT, @ck OUTPUT, @fk OUTPUT, @ik OUTPUT, @ak OUTPUT;
    INSERT INTO #neg (id_cita) VALUES (@ck);
    SET @k += 1;
    FETCH NEXT FROM cur INTO @est;
END;
CLOSE cur;
DEALLOCATE cur;

DECLARE @h1 varchar(64), @h2 varchar(64), @h3 varchar(64), @h4 varchar(64);
EXEC #huella @h1 OUTPUT;
-- Autoprueba de la huella: un cambio de contenido en una fila existente y una fila nueva la cambian, y deshacerlos la restaura xd
BEGIN TRANSACTION;
UPDATE dbo.llegada SET notas = N'huella' WHERE id_cita = @cn2;
EXEC #huella @h3 OUTPUT;
INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio, c.fecha_inicio, 2, 7, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 0, 'system', NULL, N'huella' FROM dbo.cita AS c WHERE c.id_cita = @cn1;
EXEC #huella @h4 OUTPUT;
ROLLBACK TRANSACTION;
EXEC #huella @h2 OUTPUT;
SET @det = CONCAT(@h1, N' ', @h3, N' ', @h4, N' ', @h2);
SET @ok = CASE WHEN @h3 <> @h1 AND @h4 <> @h3 AND @h2 = @h1 THEN 1 ELSE 0 END;
EXEC #verificar N'Autoprueba de la huella SHA-256: detecta un cambio de contenido y una fila nueva, y vuelve a coincidir al deshacerlos', @ok, @det;
-- Referencias: exactamente inicio + 15 min para el caso 2 y un dia despues del inicio para todos los demas xd
DECLARE @pp int, @ip datetime2(3), @tot int = 0;
SET @r = DATEADD(minute, 15, @in1);
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @r, @id_paciente = @pn1, @marcadas = @m OUTPUT;
SET @tot += @m;
SET @ok = CASE WHEN @m = 0 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cn1) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: exactamente a inicio + 15 min no se marca la inasistencia (la llegada aun se admite, D-43)', @ok, N'se marco en el limite';
DECLARE cur2 CURSOR LOCAL FAST_FORWARD FOR SELECT c.id_paciente, c.fecha_inicio FROM dbo.cita AS c WHERE c.id_cita IN (SELECT id_cita FROM #neg) AND c.id_cita <> @cn1;
OPEN cur2;
FETCH NEXT FROM cur2 INTO @pp, @ip;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @r = DATEADD(day, 1, @ip);
    EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @r, @id_paciente = @pp, @marcadas = @m OUTPUT;
    SET @tot += @m;
    FETCH NEXT FROM cur2 INTO @pp, @ip;
END;
CLOSE cur2;
DEALLOCATE cur2;
EXEC #huella @h2 OUTPUT;
SET @det = CONCAT(N'antes ', @h1, N' despues ', @h2, N' marcadas ', @tot);
SET @ok = CASE WHEN @h1 = @h2 AND @tot = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: sin cambios con llegada, con receta y en los estados 1, 3, 4, 5, 6 y 8 (huella SHA-256 del contenido de citas, bitacora, reembolsos, lineas, pagos, llegadas y recetas igual, cuenta 0)', @ok, @det;

-- ===== Llegada en el limite: a inicio + 15 min se admite y, con la llegada, el barrido ya no marca; a +1 ms se rechaza con 51014 antes del barrido xd
EXEC #nuevo @run, 20, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @e = 0;
SET @r = DATEADD(minute, 15, @i);
BEGIN TRY EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @c, @tipo_documento = 'ine', @id_cuenta_recepcion = @rec, @fecha_referencia = @r; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'error ', @e);
SET @ok = CASE WHEN @e = 0 AND EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: la llegada exactamente a inicio + 15 min se admite', @ok, @det;
SET @r = DATEADD(millisecond, 1, DATEADD(minute, 15, @i));
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @r, @id_paciente = @p, @marcadas = @m OUTPUT;
SET @ok = CASE WHEN @m = 0 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @c) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: con la llegada registrada en el limite el barrido de +1 ms no la marca', @ok, N'se marco con llegada';
EXEC #nuevo @run, 21, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @e = 0;
SET @r = DATEADD(millisecond, 1, DATEADD(minute, 15, @i));
BEGIN TRY EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @c, @tipo_documento = 'ine', @id_cuenta_recepcion = @rec, @fecha_referencia = @r; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'esperado 51014 obtenido ', @e);
SET @ok = CASE WHEN @e = 51014 AND NOT EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: la llegada a inicio + 15 min + 1 ms se rechaza con 51014 aun antes del barrido', @ok, @det;

-- Tras el barrido la misma cita da la misma respuesta (51014) y queda en estado 7 xd
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @r, @id_paciente = @p, @marcadas = @m OUTPUT;
SET @e = 0;
BEGIN TRY EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @c, @tipo_documento = 'ine', @id_cuenta_recepcion = @rec, @fecha_referencia = @r; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'marcadas ', @m, N' error ', @e);
SET @ok = CASE WHEN @m = 1 AND @e = 51014 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @c) = 7 AND NOT EXISTS (SELECT 1 FROM dbo.llegada WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: despues del barrido la llegada fuera de ventana da la misma respuesta, 51014, y no deja llegada', @ok, @det;

-- ===== Citas gratuitas (D-43, D-80, RN-64): D-91 dice "pagada", pero RN-64 prevee que una reposicion gratuita termine en No acudio. Se mantiene el comportamiento
-- actual (se marca igual) hasta que el propietario decida; la pregunta esta abierta en SPEC-005 xd
DECLARE @pg int, @cg int, @fg varchar(20), @ig datetime2(3), @ag int;
EXEC #nuevo @run, 23, 2, @doc, @e_mge, @room, @s0, 0.00, 0.00, 1, NULL, 1, @pg OUTPUT, @cg OUTPUT, @fg OUTPUT, @ig OUTPUT, @ag OUTPUT;
INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo) VALUES (@cg, @c, 'no_show');
SET @r = DATEADD(millisecond, 1, DATEADD(minute, 15, @ig));
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @r, @id_paciente = @pg, @marcadas = @m OUTPUT;
SET @ok = CASE WHEN @m = 1 AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cg AND id_estado_cita = 7 AND precio = 0)
                AND NOT EXISTS (SELECT 1 FROM dbo.linea_captura WHERE id_cita = @cg) AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @cg)
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @cg AND id_estado_cita_nuevo = 7) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: una reposicion gratuita sin llegada tambien pasa a estado 7 (comportamiento vigente, pregunta abierta en SPEC-005), sin reembolso', @ok, N'no se comporto como se fijo';

-- ===== El ayudante bajo INSERT ... EXEC: siempre abre su propia transaccion (sin ella el candado da 3918) y deja el contador en 0 xd
CREATE TABLE #vacio (x int NULL);
DECLARE @pi int, @ci int, @fi varchar(20), @ii datetime2(3), @ai int, @tc int = -1;
EXEC #nuevo @run, 24, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pi OUTPUT, @ci OUTPUT, @fi OUTPUT, @ii OUTPUT, @ai OUTPUT;
SET @r = DATEADD(millisecond, 1, DATEADD(minute, 15, @ii));
SET @e = 0;
BEGIN TRY
    INSERT INTO #vacio (x) EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @r, @id_paciente = @pi;
    SET @tc = @@TRANCOUNT;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @tc = @@TRANCOUNT;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;
SET @det = CONCAT(N'error ', @e, N' contador ', @tc);
SET @ok = CASE WHEN @e = 0 AND @tc = 0 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @ci) = 7 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: usp_marcar_inasistencias bajo INSERT ... EXEC no da 3918, marca la cita y deja el contador en 0', @ok, @det;

-- ===== vw_llegadas_recepcion: una inasistencia de hoy se ve igual antes y despues de que el barrido la escriba (filtro por estado efectivo) xd
DECLARE @pv2 int, @cv2 int, @fv2 varchar(20), @iv2 datetime2(3), @av2 int, @ini2 datetime2(3), @antes nvarchar(100), @despues nvarchar(100);
SET @ini2 = DATEADD(minute, (DATEDIFF(minute, '2000-01-01', DATEADD(minute, -16, SYSUTCDATETIME())) / 30) * 30, CAST('2000-01-01' AS datetime2(3)));
IF CAST(dbo.fn_hora_local(@ini2) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)
BEGIN
    EXEC #nuevo @run, 0, 2, @doc, @e_mge, @room, @ini2, NULL, NULL, 0, NULL, 1, @pv2 OUTPUT, @cv2 OUTPUT, @fv2 OUTPUT, @iv2 OUTPUT, @av2 OUTPUT;
    SELECT @antes = status FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cv2;
    EXEC dbo.usp_marcar_inasistencias @fecha_referencia = NULL, @id_paciente = @pv2, @marcadas = @m OUTPUT;
    SELECT @despues = status FROM dbo.vw_llegadas_recepcion WHERE appointmentId = @cv2;
    SET @det = CONCAT(N'antes ', @antes, N' despues ', @despues, N' marcadas ', @m);
    SET @ok = CASE WHEN @antes = @nombre7 AND @despues = @nombre7 AND @m = 1 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cv2) = 7 THEN 1 ELSE 0 END;
    EXEC #verificar N'D-91: vw_llegadas_recepcion muestra la inasistencia de hoy como No acudio antes y despues del barrido', @ok, @det;
END
ELSE
    EXEC #verificar N'D-91: vw_llegadas_recepcion (omitido: el inicio de la rejilla cae en el dia local anterior; reintente despues)', 1, N'omitido';

-- ===== Reserva: una cita que ya se lee como No acudio (antes del barrido) no bloquea una reserva nueva con el mismo doctor (51005) xd
DECLARE @pb2 int, @cb2 int, @fb2 varchar(20), @ib2 datetime2(3), @ab2 int, @refb datetime2(3), @slot datetime2(3), @docb int;
SET @docb = (SELECT TOP (1) d.id_doctor FROM dbo.doctor AS d JOIN dbo.empleado AS em ON em.id_empleado = d.id_doctor
             WHERE d.id_especialidad = @e_mge AND d.activo = 1 AND em.activo = 1 AND d.id_doctor <> @doc AND EXISTS (SELECT 1 FROM dbo.fn_horarios_doctor(d.id_doctor, '2026-06-03T00:00:00', '2026-06-13T00:00:00', '2026-06-01T00:00:00'))
             ORDER BY d.id_doctor);
EXEC #nuevo @run, 26, 2, @docb, @e_mge, @room, @sv, NULL, NULL, 0, NULL, 1, @pb2 OUTPUT, @cb2 OUTPUT, @fb2 OUTPUT, @ib2 OUTPUT, @ab2 OUTPUT;
SET @refb = DATEADD(minute, 16, @ib2);
SET @slot = (SELECT TOP (1) fecha_inicio FROM dbo.fn_horarios_doctor(@docb, DATEADD(hour, 48, @refb), DATEADD(day, 10, @refb), @refb) ORDER BY fecha_inicio);
SET @e = 0;
BEGIN TRY EXEC dbo.usp_agendar_cita_con_referencia @pb2, @docb, @e_mge, @slot, @refb, NULL; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'doctor ', @docb, N' horario ', @slot, N' error ', @e);
SET @ok = CASE WHEN @e = 0 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cb2) = 7
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_paciente = @pb2 AND id_doctor = @docb AND id_estado_cita = 1 AND fecha_inicio = @slot)
                AND (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE id_cita = @cb2) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: reservar con el mismo doctor antes del barrido funciona (la cita sin llegada ya es No acudio): nada de 51005', @ok, @det;

-- ===== Escrituras: una cancelacion ve la cita como estado 7 sin esperar al barrido xd
EXEC #nuevo @run, 22, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(minute, 10, @i);
EXEC #cancelar N'D-91: dentro de la ventana de llegada una cita ya comenzada se sigue rechazando con 51018', @f, @p, NULL, @r, 51018;
SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @c) = 2 AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: ese rechazo no la cambia (sigue en estado 2, sin bitacora)', @ok, N'cambio';
SET @r = DATEADD(minute, 16, @i);
EXEC #previa N'D-91: la vista previa de la cancelacion lee estado 7 antes del barrido', @f, @p, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE status = @nombre7 AND cancelable = 0 AND reason = N'La cita ya pasó y el paciente no acudió.') THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: la vista previa dice No acudio y no ofrece cancelar', @ok, N'la vista previa no lee estado 7';
SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @c) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: la vista previa no escribe (sigue en estado 2)', @ok, N'la vista previa escribio';
EXEC #cancelar N'D-91: cancelar una cita sin llegada pasados 15 minutos la ve como estado 7 y se rechaza con 51017', @f, @p, NULL, @r, 51017;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 7 AND fecha_cancelacion IS NULL)
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 2 AND id_estado_cita_nuevo = 7 AND tipo_actor = 'system') = 1
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: tras ese rechazo la inasistencia queda escrita una vez, sin reembolso', @ok, N'no quedo en estado 7 con una bitacora';

-- ===== Lecturas: con el reloj real, una cita pasada sin llegada ni receta se lee como estado 7 aunque en la tabla siga en 2 xd
DECLARE @pl int, @cl int, @fl varchar(20), @il datetime2(3), @al int;  -- sin llegada
DECLARE @pm int, @cm int, @fm varchar(20), @im datetime2(3), @am int;  -- con llegada
DECLARE @po int, @co int, @fo varchar(20), @io datetime2(3), @ao int;  -- con receta
DECLARE @pq int, @cq int, @fq varchar(20), @iq datetime2(3), @aq int;  -- futura
EXEC #nuevo @run, 40, 2, @doc, @e_mge, @room, @sv, NULL, NULL, 0, NULL, 1, @pl OUTPUT, @cl OUTPUT, @fl OUTPUT, @il OUTPUT, @al OUTPUT;
EXEC #nuevo @run, 41, 2, @doc, @e_mge, @room, @sv, NULL, NULL, 0, NULL, 1, @pm OUTPUT, @cm OUTPUT, @fm OUTPUT, @im OUTPUT, @am OUTPUT;
EXEC #nuevo @run, 42, 2, @doc, @e_mge, @room, @sv, NULL, NULL, 0, NULL, 1, @po OUTPUT, @co OUTPUT, @fo OUTPUT, @io OUTPUT, @ao OUTPUT;
EXEC #nuevo @run, 43, 2, @doc, @e_mge, @room, @sr, NULL, NULL, 0, NULL, 1, @pq OUTPUT, @cq OUTPUT, @fq OUTPUT, @iq OUTPUT, @aq OUTPUT;
INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad) VALUES (@cm, @rec, DATEADD(minute, 5, @im), 'ine');
INSERT INTO dbo.expediente_medico (id_paciente) VALUES (@po);
INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico) VALUES (@co, @doc, SCOPE_IDENTITY());
SET @ok = CASE WHEN (SELECT status FROM dbo.vw_citas_paciente WHERE folio = @fl) = @nombre7
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cl) = 2
                AND (SELECT status FROM dbo.vw_citas_paciente WHERE folio = @fm) = @nombre2
                AND (SELECT status FROM dbo.vw_citas_paciente WHERE folio = @fo) = @nombre2
                AND (SELECT status FROM dbo.vw_citas_paciente WHERE folio = @fq) = @nombre2 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: vw_citas_paciente lee estado 7 sin llegada ni receta y estado 2 con llegada, con receta o futura, antes del barrido', @ok, N'la vista no lee el estado efectivo';
SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.vw_agenda_doctor WHERE id_cita = @cl) = 7
                AND (SELECT id_estado_cita FROM dbo.vw_agenda_doctor WHERE id_cita = @cm) = 2
                AND (SELECT id_estado_cita FROM dbo.vw_agenda_doctor WHERE id_cita = @co) = 2 THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: vw_agenda_doctor lee el mismo estado efectivo', @ok, N'la agenda no lee el estado efectivo';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.vw_seguimiento_recepcion WHERE id_cita = @cl) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: recepcion ya no ve la inasistencia como seguimiento (la marca el sistema)', @ok, N'sigue en el seguimiento';

-- ===== Permisos: la aplicacion no ejecuta el ayudante interno ni consulta la funcion; si lee la vista xd
IF EXISTS (SELECT 1 FROM sys.database_role_members AS rm JOIN sys.database_principals AS ro ON ro.principal_id = rm.role_principal_id AND ro.name = N'rol_portal_paciente' JOIN sys.database_principals AS mm ON mm.principal_id = rm.member_principal_id AND mm.type = 'S')
BEGIN
    DECLARE @sql nvarchar(max) = N'EXEC dbo.usp_marcar_inasistencias @id_paciente = -1;';
    EXEC #como_app N'D-91: la aplicacion no ejecuta usp_marcar_inasistencias (229)', @sql, 229;
    SET @sql = N'SELECT COUNT(*) FROM dbo.fn_estado_efectivo_cita(1, 2, NULL, ''2027-01-01'', ''2027-02-01'');';
    EXEC #como_app N'D-91: la aplicacion no usa fn_estado_efectivo_cita directo (229)', @sql, 229;
    SET @sql = N'SELECT COUNT(*) FROM dbo.vw_citas_paciente;';
    EXEC #como_app N'Corte (015): la aplicacion ya no lee vw_citas_paciente directo (229)', @sql, 229;

    -- Regresion: la reserva publica, ejecutada como el usuario restringido de la aplicacion (sin permiso ni metadatos del ayudante interno), tambien marca la
    -- inasistencia antes de revisar las citas pendientes con el mismo doctor: sin eso daba 51005 hasta que corria el barrido periodico xd
    DECLARE @pr int, @cr int, @fr varchar(20), @ir datetime2(3), @ar int, @docr int, @slotr datetime2(3), @ahora datetime2(3) = SYSUTCDATETIME();
    SET @docr = (SELECT TOP (1) d.id_doctor FROM dbo.doctor AS d JOIN dbo.empleado AS em ON em.id_empleado = d.id_doctor
                 WHERE d.id_especialidad = @e_mge AND d.activo = 1 AND em.activo = 1 AND d.id_doctor <> @doc
                   AND EXISTS (SELECT 1 FROM dbo.fn_horarios_doctor(d.id_doctor, DATEADD(hour, 48, @ahora), DATEADD(day, 10, @ahora), @ahora))
                 ORDER BY d.id_doctor);
    EXEC #nuevo @run, 27, 2, @docr, @e_mge, @room, @sv, NULL, NULL, 0, NULL, 1, @pr OUTPUT, @cr OUTPUT, @fr OUTPUT, @ir OUTPUT, @ar OUTPUT;
    SET @slotr = (SELECT TOP (1) fecha_inicio FROM dbo.fn_horarios_doctor(@docr, DATEADD(hour, 48, @ahora), DATEADD(day, 10, @ahora), @ahora) ORDER BY fecha_inicio);
    SET @sql = CONCAT(N'EXEC dbo.usp_agendar_cita @id_cuenta_actor = ', @ar, N', @id_paciente = ', @pr, N', @id_doctor = ', @docr, N', @id_especialidad = ', @e_mge,
                      N', @fecha_inicio = ''', CONVERT(varchar(30), @slotr, 126), N'+00:00'';');
    EXEC #como_app N'D-91: la reserva publica como usuario de la aplicacion, antes del barrido, no da 51005', @sql, 0;
    SET @det = CONCAT(N'doctor ', @docr, N' horario ', @slotr, N' estado ', (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cr));
    SET @ok = CASE WHEN (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cr) = 7
                    AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_paciente = @pr AND id_doctor = @docr AND id_estado_cita = 1 AND fecha_inicio = @slotr)
                    AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @cr AND id_estado_cita_anterior = 2 AND id_estado_cita_nuevo = 7 AND tipo_actor = 'system') = 1
                    AND (SELECT COUNT(*) FROM dbo.bitacora_historial_consulta WHERE id_cita = @cr AND desenlace_consulta = 'no_show') = 1 THEN 1 ELSE 0 END;
    EXEC #verificar N'D-91: esa reserva dejo la cita vieja en estado 7 con su fila de bitacora de estados y su fila de historial, y la nueva cita en estado 1', @ok, @det;
END
ELSE
    EXEC #verificar N'D-91: hay un usuario de la aplicacion en rol_portal_paciente para comprobar los permisos', 0, N'sin usuario de la aplicacion en rol_portal_paciente';

-- ===== Barrido con el reloj real bajo INSERT ... EXEC sin transaccion exterior: marca la cita pasada sin llegada y deja las demas xd
-- Va al final porque confirma cambios en la copia de prueba (tambien marca las citas pasadas de la semilla) xd
-- Integracion (023): el barrido completo ahora tambien cierra la ventana clinica de 24 h (D-57), asi que las citas pasadas con llegada o con receta en curso
-- pueden pasar a 8 (atencion incompleta); lo que este caso exige es que el barrido de inasistencias no las marque 7, y se cuenta solo el paso a 7 xd
DECLARE @x_tc int = -1, @x_no int, @x_no2 int, @x_antes int = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_estado_cita_nuevo = 7 AND id_cita IN (@cl, @cm, @co, @cq));
SET @e = 0;
BEGIN TRY
    DELETE FROM #bar;
    INSERT INTO #bar (expiredCount, noShowCount, completedRefunds) EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 5;
    SET @x_tc = @@TRANCOUNT;
    SELECT @x_no = noShowCount FROM #bar;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @x_tc = @@TRANCOUNT;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;
SET @det = CONCAT(N'error ', @e, N' contador ', @x_tc, N' inasistencias ', @x_no);
SET @ok = CASE WHEN @e = 0 AND @x_tc = 0 AND @x_no >= 1
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cl) = 7
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cm) IN (2, 8)
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @co) IN (2, 8)
                AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cq) = 2
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_estado_cita_nuevo = 7 AND id_cita IN (@cl, @cm, @co, @cq)) = @x_antes + 1
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita IN (@cl, @cm, @co, @cq)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-91: el barrido (INSERT ... EXEC, contador 0) marca la cita pasada sin llegada y no toca las de llegada, receta o futura; no crea reembolsos', @ok, @det;
DELETE FROM #bar;
INSERT INTO #bar (expiredCount, noShowCount, completedRefunds) EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 5;
SELECT @x_no2 = noShowCount FROM #bar;
SET @ok = CASE WHEN @x_no2 = 0 AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_estado_cita_nuevo = 7 AND id_cita IN (@cl, @cm, @co, @cq)) = @x_antes + 1 THEN 1 ELSE 0 END;
SET @det = CONCAT(N'segunda corrida ', @x_no2);
EXEC #verificar N'D-91: un segundo barrido completo no marca nada mas', @ok, @det;

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
