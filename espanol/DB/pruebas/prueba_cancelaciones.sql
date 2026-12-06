/*
  prueba_cancelaciones.sql xd
  Prueba autocontenida de la cancelacion de citas y los reembolsos (009_cancelaciones.sql) con fechas de referencia fijas xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_cancelaciones.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema
  (con -d, que es obligatorio, se elige la base). Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta.
  La bitacora de estados es de solo insercion (RN-17): la prueba no desactiva disparadores ni borra filas de bitacora ni de lo que ella referencia xd
  Las pruebas de los barridos y del procesador de reembolsos corren dentro de una transaccion que se deshace, para no tocar
  los reembolsos de la semilla; las carreras de dos sesiones estan en prueba_concurrencia_cancelacion.sh xd
  Casos de SPEC-013: CA-01 a CA-07, CA-11, CA-12 y CA-15 (permisos de la aplicacion); CA-10 va en el script de concurrencia xd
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

-- Tablas temporales de la corrida: resultados, ultimo resultado de la cancelacion, vista previa y citas creadas xd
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

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRK-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 9000;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

-- Instantes fijos: el primer inicio es miercoles 2027-03-03 10:00 hora local (16:00 UTC); el caso n empieza 30 minutos por n despues xd
DECLARE @s0 datetime2(3) = '2027-03-03T16:00:00';
-- Base de los casos con el reloj real (los puntos de entrada de la aplicacion): dentro de 120 dias, 10:00 hora local, siempre mas de 48 horas despues xd
DECLARE @sr datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 120, SYSUTCDATETIME()) AS date) AS datetime2(3)));
-- Base de los casos con citas ya vencidas para el reloj real xd
DECLARE @sv datetime2(3) = '2026-06-01T16:00:00';

DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @e_mge);

-- Recepcionistas (una activa y otra inactiva) y un doctor con su consultorio xd
DECLARE @id_rec_rol tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist');
DECLARE @ident_ok varchar(20), @ident_off varchar(20), @n1 int = 90000 + ABS(CHECKSUM(NEWID())) % 5000, @n2 int;
WHILE EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE identificador_institucional IN ('REC-' + CAST(@n1 AS varchar(5)), 'REC-' + CAST(@n1 + 5000 AS varchar(5))))
    SET @n1 = 90000 + ABS(CHECKSUM(NEWID())) % 5000;
SET @n2 = @n1 + 5000;
SET @ident_ok = 'REC-' + CAST(@n1 AS varchar(5));
SET @ident_off = 'REC-' + CAST(@n2 AS varchar(5));
DECLARE @rec int, @rec_off int;
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES (@id_rec_rol, @ident_ok, 'x');
SET @rec = SCOPE_IDENTITY();
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena, activo) VALUES (@id_rec_rol, @ident_off, 'x', 0);
SET @rec_off = SCOPE_IDENTITY();
DECLARE @doc int, @room smallint;
EXEC #mk_doc @run, @e_mge, @doc OUTPUT, @room OUTPUT;

-- Variables de trabajo de cada caso xd
DECLARE @p int, @c int, @f varchar(20), @i datetime2(3), @a int, @r datetime2(3), @ok bit, @det nvarchar(300);
DECLARE @pa int, @ca int, @fa varchar(20), @ia datetime2(3), @aa int;      -- caso A (72 h, 100 %), se reusa en varias pruebas xd
DECLARE @pb int, @cb int, @fb varchar(20), @ib datetime2(3), @ab int;      -- caso B (48 h exactas, 100 %), lo usa el procesador xd
DECLARE @pc int, @cc int, @fc varchar(20), @ic datetime2(3), @ac int;      -- caso C (48 h menos 1 ms, 50 %) xd
DECLARE @ph int, @ch int, @fh varchar(20), @ih datetime2(3), @ah int;      -- caso H (850.25 al 50 %) xd
DECLARE @p14 int, @c14 int, @f14 varchar(20), @i14 datetime2(3), @a14 int;
DECLARE @pd int, @cd int, @fd varchar(20), @id_ datetime2(3), @ad int;     -- caso D (24 h exactas, 50 %) xd
DECLARE @pagoa int, @mon decimal(12,2), @n int, @msg nvarchar(500);

-- ===== Funciones: monto del reembolso con empates lejos de cero (D-24) y bandas xd
SET @c = CASE WHEN dbo.fn_monto_reembolso(850.25, 50.00) = 425.13
               AND dbo.fn_monto_reembolso(0.01, 50.00) = 0.01
               AND dbo.fn_monto_reembolso(0.05, 50.00) = 0.03
               AND dbo.fn_monto_reembolso(0.03, 50.00) = 0.02
               AND dbo.fn_monto_reembolso(100.00, 33.33) = 33.33
               AND dbo.fn_monto_reembolso(450.00, 100.00) = 450.00
               AND dbo.fn_monto_reembolso(450.00, 0.00) = 0.00
               AND dbo.fn_monto_reembolso(0.00, 50.00) = 0.00
               AND dbo.fn_monto_reembolso(NULL, 50.00) IS NULL THEN 1 ELSE 0 END;
EXEC #verificar N'fn_monto_reembolso: 850.25 al 50 % da 425.13 y los empates de medio centavo suben (0.005 a 0.01, 0.025 a 0.03, 0.015 a 0.02)', @c, N'el redondeo no coincide';

-- ===== CA-01: cita pagada 72 horas antes del inicio: 100 %, un reembolso en proceso y la bitacora con el monto xd
EXEC #nuevo @run, 1, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pa OUTPUT, @ca OUTPUT, @fa OUTPUT, @ia OUTPUT, @aa OUTPUT;
SET @r = DATEADD(hour, -72, @ia);
EXEC #cancelar N'CA-01: cancelar 72 h antes tiene exito', @fa, @pa, NULL, @r, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE folio = @fa AND status = N'Cancelada por el paciente' AND refundPercent = 100.00 AND refundAmount = @precio AND refundState = 'processing') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: el resultado trae folio, estado 4, 100 %, el monto y el reembolso en processing', @c, N'el resultado no cumple el formato';
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @ca AND id_estado_cita = 4 AND fecha_cancelacion = @r AND id_cuenta_cancelacion = @aa
                           AND motivo_cancelacion = N'Cancelada en línea por el paciente' AND derecho_reembolso = @precio) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: la cita queda en estado 4 con fecha, cuenta, motivo (PAC-40) y derecho al reembolso', @c, N'la cita no quedo como se esperaba';
SET @c = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @ca) = 1
               AND EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @ca AND estado = 'processing' AND monto = @precio AND origen = 'patient_cancellation'
                           AND fecha_solicitud = @r AND tipo_creador = 'account' AND id_cuenta_creacion = @aa AND id_caso_seguimiento_consulta IS NULL
                           AND fecha_ejecucion IS NULL AND id_reembolso_proveedor IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01 y PAC-15: un solo reembolso, en processing, de patient_cancellation, con la hora de la referencia y la cuenta creadora', @c, N'el reembolso no coincide';
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @ca AND id_estado_cita_anterior = 2 AND id_estado_cita_nuevo = 4
                           AND monto_reembolsado = @precio AND tipo_actor = 'patient' AND id_cuenta_actor = @aa AND fecha_registro = @r AND precio = @precio) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: la bitacora registra 2 a 4, el actor, el monto reembolsado y el precio congelado', @c, N'la bitacora no coincide';
SET @c = CASE WHEN EXISTS (SELECT 1 FROM dbo.linea_captura WHERE id_cita = @ca AND estado = 'paid') THEN 1 ELSE 0 END;
EXEC #verificar N'La linea pagada de una cita cancelada no cambia de estado', @c, N'la linea cambio';
SELECT @pagoa = pg.id_pago_en_linea FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @ca;

-- ===== CA-02: limites exactos de las bandas xd
EXEC #nuevo @run, 2, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pb OUTPUT, @cb OUTPUT, @fb OUTPUT, @ib OUTPUT, @ab OUTPUT;
EXEC #cancelar N'CA-02: en el inicio se rechaza con 51018 antes de probar las 48 h', @fb, @pb, NULL, @ib, 51018;
SET @r = DATEADD(hour, -48, @ib);
EXEC #cancelar N'CA-02: exactamente 48 h antes se acepta', @fb, @pb, NULL, @r, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundPercent = 100.00 AND refundAmount = @precio AND refundState = 'processing') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: exactamente 48 h antes da 100 %', @c, N'no dio 100 %';

EXEC #nuevo @run, 3, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pc OUTPUT, @cc OUTPUT, @fc OUTPUT, @ic OUTPUT, @ac OUTPUT;
SET @r = DATEADD(millisecond, 1, DATEADD(hour, -48, @ic));
EXEC #cancelar N'CA-02: 47 h 59 min 59.999 s antes se acepta', @fc, @pc, NULL, @r, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundPercent = 50.00 AND refundAmount = dbo.fn_monto_reembolso(@precio, 50.00) AND refundState = 'processing') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: 48 h menos 1 ms da 50 %', @c, N'no dio 50 %';

EXEC #nuevo @run, 4, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pd OUTPUT, @cd OUTPUT, @fd OUTPUT, @id_ OUTPUT, @ad OUTPUT;
SET @r = DATEADD(hour, -24, @id_);
EXEC #cancelar N'CA-02: exactamente 24 h antes se acepta', @fd, @pd, NULL, @r, 0;
SET @c = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundPercent = 50.00 AND refundAmount = dbo.fn_monto_reembolso(@precio, 50.00) AND refundState = 'processing') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: exactamente 24 h antes da 50 %', @c, N'no dio 50 %';

EXEC #nuevo @run, 5, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(millisecond, 1, DATEADD(hour, -24, @i));
EXEC #cancelar N'CA-02: 24 h menos 1 ms antes se acepta con 0 %', @f, @p, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundPercent = 0.00 AND refundAmount = 0.00 AND refundState IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: 24 h menos 1 ms da 0 % y ningun estado de reembolso', @ok, N'no dio 0 %';

EXEC #nuevo @run, 6, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(second, -1, @i);
EXEC #cancelar N'CA-02: 1 s antes del inicio se acepta', @f, @p, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundPercent = 0.00 AND refundAmount = 0.00 AND refundState IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: 1 s antes del inicio da 0 %', @ok, N'no dio 0 %';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 4 AND derecho_reembolso = 0.00)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_nuevo = 4 AND monto_reembolsado = 0.00 AND id_estado_cita_anterior = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: con 0 % no hay reembolso, el derecho es 0.00 explicito y la bitacora registra 0.00', @ok, N'quedaron filas de reembolso o falta el cero';

-- ===== CA-03: en el inicio o despues se rechaza con 51018 y no cambia nada; recepcion tampoco puede (REC-32) xd
EXEC #nuevo @run, 7, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
EXEC #cancelar N'CA-03: exactamente en el inicio se rechaza con 51018', @f, @p, NULL, @i, 51018;
SET @r = DATEADD(second, 1, @i);
EXEC #cancelar N'CA-03: un segundo despues del inicio se rechaza con 51018', @f, @p, NULL, @r, 51018;
EXEC #cancelar N'CA-03: recepcion a nombre del paciente tambien se rechaza con 51018', @f, NULL, @rec, @i, 51018;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 2 AND fecha_cancelacion IS NULL AND derecho_reembolso IS NULL)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c) AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-03: el rechazo no cambia la cita, la bitacora ni los reembolsos', @ok, N'algo cambio';

-- ===== CA-04: monto impar al 50 %: 850.25 da 425.13 (el pago es distinto del precio de la cita) xd
EXEC #nuevo @run, 8, 2, @doc, @e_mge, @room, @s0, NULL, 850.25, 0, NULL, 1, @ph OUTPUT, @ch OUTPUT, @fh OUTPUT, @ih OUTPUT, @ah OUTPUT;
SET @r = DATEADD(hour, -30, @ih);
EXEC #cancelar N'CA-04: pago de 850.25 cancelado 30 h antes', @fh, @ph, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundPercent = 50.00 AND refundAmount = 425.13 AND refundState = 'processing')
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @ch AND derecho_reembolso = 425.13)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @ch AND monto = 425.13)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @ch AND id_estado_cita_nuevo = 4 AND monto_reembolsado = 425.13) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04: 850.25 al 50 % da 425.13 (empate lejos de cero) y sale del pago, no del precio', @ok, N'el monto no es 425.13';
EXEC #nuevo @run, 9, 2, @doc, @e_mge, @room, @s0, NULL, 0.01, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(hour, -30, @i);
EXEC #cancelar N'CA-04: pago de 0.01 cancelado 30 h antes', @f, @p, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundAmount = 0.01 AND refundState = 'processing') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04: 0.01 al 50 % da 0.01 (0.005 sube)', @ok, N'no dio 0.01';
EXEC #nuevo @run, 10, 2, @doc, @e_mge, @room, @s0, NULL, 0.05, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(hour, -30, @i);
EXEC #cancelar N'CA-04: pago de 0.05 cancelado 30 h antes', @f, @p, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundAmount = 0.03 AND refundState = 'processing') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04: 0.05 al 50 % da 0.03 (0.025 sube, no al par)', @ok, N'no dio 0.03';

-- ===== CA-05: estado 1: la linea queda cancelada, derecho 0 y ningun reembolso xd
EXEC #nuevo @run, 11, 1, @doc, @e_mge, @room, @s0, NULL, NULL, 0, 80, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(hour, -78, @i);
EXEC #cancelar N'CA-05: cita pendiente de pago se cancela', @f, @p, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundPercent = 0.00 AND refundAmount = 0.00 AND refundState IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: el resultado no trae porcentaje, monto ni estado de reembolso', @ok, N'el resultado trae reembolso';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 4 AND derecho_reembolso = 0.00 AND fecha_cancelacion = @r)
                AND EXISTS (SELECT 1 FROM dbo.linea_captura WHERE id_cita = @c AND estado = 'canceled')
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 4 AND monto_reembolsado = 0.00) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: estado 4, linea canceled, derecho 0.00, bitacora 1 a 4 con 0.00 y sin reembolso', @ok, N'el estado 1 no quedo bien';

-- ===== CA-06: cita gratuita (precio 0, estado 2, sin pago): cancelar pierde el beneficio, sin reembolso (D-80) xd
EXEC #nuevo @run, 12, 2, @doc, @e_mge, @room, @s0, 0.00, NULL, 1, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'CA-06: cita gratuita se cancela 72 h antes', @f, @p, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #ult WHERE refundPercent = 0.00 AND refundAmount = 0.00 AND refundState IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 4 AND derecho_reembolso = 0.00)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND monto_reembolsado = 0.00 AND id_estado_cita_anterior = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: la cita gratuita queda en estado 4, derecho 0.00, sin reembolso y con 0.00 en la bitacora', @ok, N'la cita gratuita no quedo bien';

-- ===== CA-07: estados 3 a 8 no se cancelan (51017) xd
DECLARE @st tinyint = 3, @cs int;
WHILE @st <= 8
BEGIN
    SET @n = @st + 20;
    EXEC #nuevo @run, @n, @st, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
    SET @det = CONCAT(N'CA-07: la cita en estado ', @st, N' se rechaza con 51017');
SET @r = DATEADD(hour, -72, @i);
    EXEC #cancelar @det, @f, @p, NULL, @r, 51017;
    SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = @st AND fecha_cancelacion IS NULL)
                    AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c) THEN 1 ELSE 0 END;
    SET @det = CONCAT(N'CA-07: el rechazo del estado ', @st, N' no cambia nada');
    EXEC #verificar @det, @ok, N'la cita cambio';
    SET @st = @st + 1;
END;

-- ===== 51019 y 51009: cita ajena, inexistente, datos faltantes y cuentas no autorizadas xd
EXEC #nuevo @run, 13, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'CA-08: un paciente ajeno recibe 51019', @f, @pa, NULL, @r, 51019;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'51019: folio inexistente', 'CIT-2027-999999', @p, NULL, @r, 51019;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'51009: folio nulo', NULL, @p, NULL, @r, 51009;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'51009: sin paciente ni cuenta', @f, NULL, NULL, @r, 51009;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'51021: la cuenta de otro paciente no puede cancelar', @f, @p, @aa, @r, 51021;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'51009: una cuenta de paciente sin indicar el paciente', @f, NULL, @a, @r, 51009;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'51021: recepcionista inactiva', @f, @p, @rec_off, @r, 51021;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'51019: recepcion con otro paciente indicado', @f, @pa, @rec, @r, 51019;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 2) AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-08: los rechazos no cambian la cita ni la bitacora', @ok, N'la cita cambio';
-- Cuenta propia inactiva y adulto sin cuenta: no hay cuenta autorizada xd
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE id_cuenta_usuario = @a;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'51021: el paciente con su cuenta inactiva no cancela', @f, @p, NULL, @r, 51021;
UPDATE dbo.cuenta_usuario SET activo = 1 WHERE id_cuenta_usuario = @a;
EXEC #nuevo @run, 14, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 0, @p14 OUTPUT, @c14 OUTPUT, @f14 OUTPUT, @i14 OUTPUT, @a14 OUTPUT;
SET @r = DATEADD(hour, -72, @i14);
EXEC #cancelar N'51021: un adulto sin cuenta no tiene quien cancele', @f14, @p14, NULL, @r, 51021;
-- Tras los rechazos, el titular si puede xd
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'La cita del caso 13 se cancela despues de los rechazos', @f, @p, NULL, @r, 0;

-- ===== Tutor de un menor: cancela la cuenta del tutor activo; con la cuenta inactiva no xd
DECLARE @pm int, @cm int, @fm varchar(20), @im datetime2(3), @am int, @tut int, @cta_tut int;
EXEC #nuevo @run, 15, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 0, @pm OUTPUT, @cm OUTPUT, @fm OUTPUT, @im OUTPUT, @am OUTPUT;
UPDATE dbo.paciente SET fecha_nacimiento = '2015-06-10' WHERE id_paciente = @pm;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'cxt_' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta_tut = SCOPE_IDENTITY();
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento)
VALUES (@cta_tut, N'Prueba', N'TutorCan' + CAST(@run AS varchar(4)), '1980-01-01');
SET @tut = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula) VALUES (@pm, @tut, N'Madre', @rec);
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE id_cuenta_usuario = @cta_tut;
SET @r = DATEADD(hour, -72, @im);
EXEC #cancelar N'Tutor con la cuenta inactiva: 51021', @fm, @pm, NULL, @r, 51021;
UPDATE dbo.cuenta_usuario SET activo = 1 WHERE id_cuenta_usuario = @cta_tut;
SET @r = DATEADD(hour, -72, @im);
EXEC #cancelar N'Tutor de un menor cancela la cita del menor', @fm, @pm, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cm AND id_estado_cita = 4 AND id_cuenta_cancelacion = @cta_tut)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @cm AND tipo_actor = 'patient' AND id_cuenta_actor = @cta_tut)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @cm AND id_cuenta_creacion = @cta_tut AND monto = @precio) THEN 1 ELSE 0 END;
EXEC #verificar N'Tutor: la cancelacion y el reembolso quedan a nombre de la cuenta del tutor, con actor patient', @ok, N'la cuenta no es la del tutor';
-- Un adulto no puede cancelar por medio de un tutor vinculado a otro paciente: el tutor activo se busca por el paciente de la cita xd
EXEC #nuevo @run, 16, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'Un adulto sin cuenta no cancela con la cuenta de un tutor ajeno', @f, @p, @cta_tut, @r, 51021;

-- ===== Recepcion: cancela a nombre del paciente, sin indicar al paciente xd
EXEC #nuevo @run, 17, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'Recepcion cancela a nombre del paciente 72 h antes', @f, NULL, @rec, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 4 AND id_cuenta_cancelacion = @rec AND motivo_cancelacion = N'Cancelada por recepción a nombre del paciente')
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND tipo_actor = 'receptionist' AND id_cuenta_actor = @rec AND monto_reembolsado = @precio)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c AND estado = 'processing' AND tipo_creador = 'account' AND id_cuenta_creacion = @rec AND monto = @precio) THEN 1 ELSE 0 END;
EXEC #verificar N'Recepcion: estado 4, actor receptionist, motivo propio y reembolso a nombre de la recepcionista', @ok, N'los datos de recepcion no coinciden';

-- ===== REC-33: recepcion no cancela un seguimiento ni una reposicion gratuitos; el paciente si, y pierde el beneficio (D-80) xd
DECLARE @pno int, @cno int, @fno varchar(20), @ino datetime2(3), @ano int;      -- original por inasistencia (estado 7) xd
DECLARE @prn int, @crn int, @frn varchar(20), @irn datetime2(3), @arn int;      -- reposicion gratuita xd
DECLARE @pin int, @cin int, @fin varchar(20), @iin datetime2(3), @ain int;      -- original con consulta incompleta (estado 8) xd
DECLARE @pfu int, @cfu int, @ffu varchar(20), @ifu datetime2(3), @afu int;      -- seguimiento gratuito xd
DECLARE @caso int;
EXEC #nuevo @run, 60, 7, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pno OUTPUT, @cno OUTPUT, @fno OUTPUT, @ino OUTPUT, @ano OUTPUT;
EXEC #nuevo @run, 61, 2, @doc, @e_mge, @room, @s0, 0.00, NULL, 1, NULL, 1, @prn OUTPUT, @crn OUTPUT, @frn OUTPUT, @irn OUTPUT, @arn OUTPUT;
INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo) VALUES (@crn, @cno, 'no_show');
EXEC #nuevo @run, 62, 8, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pin OUTPUT, @cin OUTPUT, @fin OUTPUT, @iin OUTPUT, @ain OUTPUT;
INSERT INTO dbo.caso_seguimiento_consulta (id_cita, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, eleccion_paciente, fecha_eleccion_paciente, id_cuenta_eleccion_paciente, estado_caso)
VALUES (@cin, 'receptionist', @rec, '2027-03-01T00:00:00', N'Caso de prueba de cancelaciones', 'none', 'follow_up', '2027-03-01T00:00:00', @rec, 'closed');
SET @caso = SCOPE_IDENTITY();
EXEC #nuevo @run, 63, 2, @doc, @e_mge, @room, @s0, 0.00, NULL, 1, NULL, 1, @pfu OUTPUT, @cfu OUTPUT, @ffu OUTPUT, @ifu OUTPUT, @afu OUTPUT;
INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo, id_caso_seguimiento_consulta) VALUES (@cfu, @cin, 'incomplete_consultation', @caso);
SET @r = DATEADD(hour, -72, @irn);
EXEC #cancelar N'REC-33: recepcion no cancela la reposicion gratuita por inasistencia (51017)', @frn, NULL, @rec, @r, 51017;
SET @r = DATEADD(hour, -72, @ifu);
EXEC #cancelar N'REC-33: recepcion no cancela el seguimiento gratuito de una consulta incompleta (51017)', @ffu, NULL, @rec, @r, 51017;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita IN (@crn, @cfu) AND id_estado_cita = 2 AND fecha_cancelacion IS NULL HAVING COUNT(*) = 2)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita IN (@crn, @cfu)) THEN 1 ELSE 0 END;
EXEC #verificar N'REC-33: el rechazo de recepcion deja intactas las dos citas gratuitas y sin bitacora', @ok, N'una cita gratuita cambio';
SET @r = DATEADD(hour, -72, @irn);
EXEC #cancelar N'REC-33: el paciente si cancela su reposicion gratuita (D-80)', @frn, @prn, NULL, @r, 0;
SET @r = DATEADD(hour, -72, @ifu);
EXEC #cancelar N'REC-33: el paciente si cancela su seguimiento gratuito (D-80)', @ffu, @pfu, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita IN (@crn, @cfu) AND id_estado_cita = 4 AND derecho_reembolso = 0.00 HAVING COUNT(*) = 2)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita IN (@crn, @cfu)) THEN 1 ELSE 0 END;
EXEC #verificar N'D-80: cancelar una cita gratuita la deja en estado 4 sin reembolso', @ok, N'quedo un reembolso o un estado distinto';

-- ===== Vista previa de una cita sin pago (estado 1 y gratuita): no promete reembolso y coincide con la cancelacion xd
DECLARE @pu int, @cu int, @fu varchar(20), @iu datetime2(3), @au int, @pg2 int, @cg2 int, @fg2 varchar(20), @ig2 datetime2(3), @ag2 int;
EXEC #nuevo @run, 64, 1, @doc, @e_mge, @room, @s0, NULL, NULL, 0, 80, 1, @pu OUTPUT, @cu OUTPUT, @fu OUTPUT, @iu OUTPUT, @au OUTPUT;
SET @r = DATEADD(hour, -78, @iu);
EXEC #previa N'Vista previa de una retencion sin pagar', @fu, @pu, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 1 AND refundable = 0 AND paidAmount = 0.00 AND currentPercent = 0.00 AND estimatedRefund = 0.00)
                AND NOT EXISTS (SELECT 1 FROM #pre2) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa de un estado 1: no es reembolsable, el porcentaje actual es 0 y no lista bandas', @ok, N'la vista previa promete un reembolso';
EXEC #cancelar N'Cancelar la retencion sin pagar con la referencia de la vista previa', @fu, @pu, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 AS v CROSS JOIN #ult AS u WHERE v.currentPercent = u.refundPercent AND v.estimatedRefund = u.refundAmount) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa y cancelacion de un estado 1 coinciden (0 % y 0.00)', @ok, N'no coinciden';
EXEC #nuevo @run, 65, 2, @doc, @e_mge, @room, @s0, 0.00, NULL, 1, NULL, 1, @pg2 OUTPUT, @cg2 OUTPUT, @fg2 OUTPUT, @ig2 OUTPUT, @ag2 OUTPUT;
SET @r = DATEADD(hour, -72, @ig2);
EXEC #previa N'Vista previa de una cita gratuita', @fg2, @pg2, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 1 AND refundable = 0 AND paidAmount = 0.00 AND currentPercent = 0.00 AND estimatedRefund = 0.00)
                AND NOT EXISTS (SELECT 1 FROM #pre2) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa de una cita gratuita (D-80): no es reembolsable, 0 % y sin bandas', @ok, N'la vista previa promete un reembolso';
EXEC #cancelar N'Cancelar la cita gratuita con la referencia de la vista previa', @fg2, @pg2, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 AS v CROSS JOIN #ult AS u WHERE v.currentPercent = u.refundPercent AND v.estimatedRefund = u.refundAmount) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa y cancelacion de una cita gratuita coinciden (0 % y 0.00)', @ok, N'no coinciden';

-- ===== Vista previa sin cuenta autorizada: no ofrece una cancelacion que fallaria con 51021 xd
DECLARE @pq int, @cq int, @fq varchar(20), @iq datetime2(3), @aq int;
EXEC #nuevo @run, 66, 2, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pq OUTPUT, @cq OUTPUT, @fq OUTPUT, @iq OUTPUT, @aq OUTPUT;
SET @r = DATEADD(hour, -72, @iq);
UPDATE dbo.cuenta_usuario SET activo = 0 WHERE id_cuenta_usuario = @aq;
EXEC #previa N'Vista previa con la cuenta del paciente inactiva', @fq, @pq, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 0 AND reason = N'No hay una cuenta activa que pueda cancelar esta cita.') AND NOT EXISTS (SELECT 1 FROM #pre2) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: con la cuenta inactiva no es cancelable, da su motivo y no lista bandas', @ok, N'la vista previa ofrece cancelar';
EXEC #cancelar N'La cancelacion con la cuenta inactiva da 51021, como lo anuncio la vista previa', @fq, @pq, NULL, @r, 51021;
UPDATE dbo.cuenta_usuario SET activo = 1 WHERE id_cuenta_usuario = @aq;
EXEC #previa N'Vista previa con la cuenta del paciente reactivada', @fq, @pq, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 1 AND refundable = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: con la cuenta activa otra vez es cancelable y reembolsable', @ok, N'no volvio a ser cancelable';
-- Un adulto sin cuenta: tampoco hay quien cancele xd
SET @r = DATEADD(hour, -72, @i14);
EXEC #previa N'Vista previa de un adulto sin cuenta', @f14, @p14, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 0 AND reason = N'No hay una cuenta activa que pueda cancelar esta cita.') THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: un adulto sin cuenta no es cancelable', @ok, N'la vista previa ofrece cancelar';

-- ===== Porcentaje de la vista del paciente: el aplicado, no el deducido del monto redondeado xd
DECLARE @pz int, @cz int, @fz varchar(20), @iz datetime2(3), @az int;
EXEC #nuevo @run, 68, 2, @doc, @e_mge, @room, @s0, NULL, 99.99, 0, NULL, 1, @pz OUTPUT, @cz OUTPUT, @fz OUTPUT, @iz OUTPUT, @az OUTPUT;
SET @r = DATEADD(hour, -30, @iz);
EXEC #cancelar N'Cancelar un pago de 99.99 treinta horas antes', @fz, @pz, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_reembolsos_paciente WHERE id_paciente = @pz AND paidAmount = 99.99 AND amount = 50.00 AND [percent] = 50.00) THEN 1 ELSE 0 END;
EXEC #verificar N'vw_reembolsos_paciente: 99.99 al 50 % da 50.00 y muestra 50.00 %, no 50.01 %', @ok, N'el porcentaje no es el aplicado';

-- ===== Dentro de una transaccion ajena el procedimiento no confirma ni deshace: el error deja la transaccion sin poder confirmarse y quien llama la deshace xd
DECLARE @en int, @pk int, @ck int, @fk varchar(20), @ik datetime2(3), @ak int, @tcn int, @xst int;
EXEC #nuevo @run, 52, 1, @doc, @e_mge, @room, @s0, NULL, NULL, 0, 100, 1, @pk OUTPUT, @ck OUTPUT, @fk OUTPUT, @ik OUTPUT, @ak OUTPUT;
SET @r = DATEADD(hour, -72, @ik);
SET @en = 0; SET @tcn = -1;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_cancelar_cita_con_referencia @folio = @fk, @id_paciente = @pk, @id_cuenta_actor = NULL, @fecha_referencia = @r;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    SET @en = ERROR_NUMBER();
    SET @tcn = @@TRANCOUNT;
    SET @xst = XACT_STATE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;
SET @ok = CASE WHEN @en = 51017 AND @tcn >= 1 AND @xst = -1 AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @ck AND id_estado_cita = 1) THEN 1 ELSE 0 END;
SET @det = CONCAT(N'error ', @en, N' transacciones al capturar ', @tcn);
EXEC #verificar N'Retencion vencida dentro de una transaccion ajena: 51017, la transaccion de quien llama sigue abierta y el procedimiento no confirma el vencimiento', @ok, @det;


-- ===== Vista previa: valores, bandas y que no escribe nada xd
EXEC #nuevo @run, 18, 2, @doc, @e_mge, @room, @s0, NULL, 850.25, 0, NULL, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
DECLARE @bit0 int = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita), @ref0 int = (SELECT COUNT(*) FROM dbo.solicitud_reembolso);
SET @r = DATEADD(hour, -72, @i);
EXEC #previa N'Vista previa 72 h antes', @f, @p, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE folio = @f AND status = N'Pagada pendiente por atender' AND cancelable = 1 AND reason IS NULL AND startAt = @i
                            AND paidAmount = 850.25 AND currentPercent = 100.00 AND estimatedRefund = 850.25) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: resumen con estado, cancelable, inicio, pagado, 100 % y estimado de 850.25', @ok, N'el resumen no coincide';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM #pre2) = 3
                AND EXISTS (SELECT 1 FROM #pre2 WHERE pct = 100.00 AND fromAt IS NULL AND toAt = DATEADD(hour, -48, @i) AND isCurrent = 1)
                AND EXISTS (SELECT 1 FROM #pre2 WHERE pct = 50.00 AND fromAt = DATEADD(hour, -48, @i) AND toAt = DATEADD(hour, -24, @i) AND isCurrent = 0)
                AND EXISTS (SELECT 1 FROM #pre2 WHERE pct = 0.00 AND fromAt = DATEADD(hour, -24, @i) AND toAt = @i AND isCurrent = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: tres bandas con sus cortes UTC y la actual marcada', @ok, N'las bandas no coinciden';
SET @r = DATEADD(hour, -30, @i);
EXEC #previa N'Vista previa 30 h antes', @f, @p, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE currentPercent = 50.00 AND estimatedRefund = 425.13)
                AND EXISTS (SELECT 1 FROM #pre2 WHERE pct = 50.00 AND isCurrent = 1) AND (SELECT SUM(CAST(isCurrent AS int)) FROM #pre2) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa 30 h antes: 50 % y estimado de 425.13, una sola banda actual', @ok, N'no dio 50 %';
SET @r = DATEADD(hour, -48, @i);
EXEC #previa N'Vista previa exactamente 48 h antes', @f, @p, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE currentPercent = 100.00) AND EXISTS (SELECT 1 FROM #pre2 WHERE pct = 100.00 AND isCurrent = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: exactamente 48 h antes es la banda de 100 %', @ok, N'no dio 100 %';
SET @r = DATEADD(hour, -24, @i);
EXEC #previa N'Vista previa exactamente 24 h antes', @f, @p, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE currentPercent = 50.00) AND EXISTS (SELECT 1 FROM #pre2 WHERE pct = 50.00 AND isCurrent = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: exactamente 24 h antes es la banda de 50 %', @ok, N'no dio 50 %';
SET @r = DATEADD(second, -1, @i);
EXEC #previa N'Vista previa 1 s antes del inicio', @f, @p, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE currentPercent = 0.00 AND estimatedRefund = 0.00 AND cancelable = 1)
                AND EXISTS (SELECT 1 FROM #pre2 WHERE pct = 0.00 AND isCurrent = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: 1 s antes del inicio es la banda de 0 % y aun se puede cancelar', @ok, N'no dio 0 %';
EXEC #previa N'Vista previa en el inicio', @f, @p, @i, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 0 AND reason = N'La cita ya comenzó' AND currentPercent IS NULL AND estimatedRefund IS NULL AND paidAmount = 850.25)
                AND NOT EXISTS (SELECT 1 FROM #pre2) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: en el inicio no se puede cancelar, da su motivo y no lista bandas', @ok, N'no se rechazo bien';
EXEC #previa N'Vista previa de una cita ajena da 51019', @f, @pa, @r, 51019;
EXEC #previa N'Vista previa de un folio inexistente da 51019', 'CIT-2027-999999', @p, @r, 51019;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) = @bit0 AND (SELECT COUNT(*) FROM dbo.solicitud_reembolso) = @ref0
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 2 AND fecha_cancelacion IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: no escribe nada', @ok, N'la vista previa modifico datos';
-- La vista previa coincide con lo que despues hace la cancelacion xd
SET @r = DATEADD(hour, -30, @i);
EXEC #previa N'Vista previa justo antes de cancelar 30 h antes', @f, @p, @r, 0;
SET @r = DATEADD(hour, -30, @i);
EXEC #cancelar N'Cancelar con la misma referencia de la vista previa', @f, @p, NULL, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 AS v CROSS JOIN #ult AS u WHERE v.currentPercent = u.refundPercent AND v.estimatedRefund = u.refundAmount AND u.refundAmount = 425.13) THEN 1 ELSE 0 END;
EXEC #verificar N'La vista previa y la cancelacion dan el mismo porcentaje y el mismo monto', @ok, N'la vista previa no coincide con la cancelacion';
SET @r = DATEADD(hour, -29, @i);
EXEC #previa N'Vista previa de una cita ya cancelada', @f, @p, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 0 AND status = N'Cancelada por el paciente' AND reason = N'La cita ya fue cancelada.') THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: una cita cancelada da su motivo', @ok, N'el motivo no coincide';
-- Estados 3 a 8: un motivo para cada uno xd
SET @ok = 1;
SET @st = 3;
WHILE @st <= 8
BEGIN
    SELECT @f = ci.folio, @p = ci.id_paciente, @i = ci.fecha_inicio FROM dbo.cita AS ci JOIN dbo.paciente AS pa ON pa.id_paciente = ci.id_paciente
    WHERE ci.id_cita IN (SELECT id_cita FROM #citas) AND ci.id_estado_cita = @st AND pa.apellido_paterno = N'PacienteCan' + CAST(@st + 20 AS nvarchar(3)) + N'x' + CAST(@run AS nvarchar(4));
SET @r = DATEADD(hour, -72, @i);
    EXEC #previa N'Vista previa de estados 3 a 8', @f, @p, @r, 0;
    IF NOT EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 0 AND reason IS NOT NULL AND currentPercent IS NULL AND reason <> N'La cita ya comenzó') OR EXISTS (SELECT 1 FROM #pre2)
        SET @ok = 0;
    SET @st = @st + 1;
END;
EXEC #verificar N'Vista previa: los estados 3 a 8 no son cancelables, traen su motivo y ninguna banda', @ok, N'algun estado no dio su motivo';
-- Una cita en estado 1 con el plazo vencido se ve como cancelada por falta de pago, sin escribir xd
EXEC #nuevo @run, 19, 1, @doc, @e_mge, @room, @s0, NULL, NULL, 0, 100, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @a OUTPUT;
SET @r = DATEADD(hour, -72, @i);
EXEC #previa N'Vista previa de una retencion vencida', @f, @p, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #pre1 WHERE cancelable = 0 AND status = N'Cancelada por falta de pago' AND reason = N'La cita venció por falta de pago.')
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Vista previa: la retencion vencida sale cancelada por falta de pago y la cita sigue en 1 en la base', @ok, N'el estado efectivo no coincide';
-- Cancelar esa retencion vencida: se vence en el acto, se confirma y se rechaza con 51017 xd
SET @r = DATEADD(hour, -72, @i);
EXEC #cancelar N'Cancelar una retencion vencida se rechaza con 51017', @f, @p, NULL, @r, 51017;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 3)
                AND EXISTS (SELECT 1 FROM dbo.linea_captura WHERE id_cita = @c AND estado = 'expired')
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 3)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'La retencion vencida queda en estado 3, con su linea expirada y su bitacora 1 a 3, tras el 51017', @ok, N'el vencimiento no se confirmo';

-- ===== CA-12: el ayudante de reembolsos rechaza un segundo reembolso del mismo pago xd
DECLARE @e int, @xs int;
SET @e = 0;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
    EXEC dbo.usp_crear_reembolso @id_cita = @ca, @id_pago_en_linea = @pagoa, @porcentaje = 100.00, @origen = 'doctor_cancellation', @id_caso = NULL,
                                 @tipo_creador = 'system', @id_cuenta_creador = NULL, @ref = @ia;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;
SET @ok = CASE WHEN @e = 51020 AND (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_pago_en_linea = @pagoa) = 1 THEN 1 ELSE 0 END;
SET @det = CONCAT(N'esperado 51020 obtenido ', @e);
EXEC #verificar N'CA-12: el ayudante rechaza con 51020 un segundo reembolso del mismo pago y queda uno solo', @ok, @det;
-- Fuera de una transaccion con el candado de la agenda, el ayudante es un error de uso (50002) xd
SET @e = 0;
BEGIN TRY
    EXEC dbo.usp_crear_reembolso @id_cita = @ca, @id_pago_en_linea = @pagoa, @porcentaje = 100.00, @origen = 'doctor_cancellation', @id_caso = NULL,
                                 @tipo_creador = 'system', @id_cuenta_creador = NULL, @ref = @ia;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
END CATCH;
SET @det = CONCAT(N'esperado 50002 obtenido ', @e);
SET @ok = CASE WHEN @e = 50002 THEN 1 ELSE 0 END;
EXEC #verificar N'El ayudante sin transaccion da 50002', @ok, @det;
SET @e = 0;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_crear_reembolso @id_cita = @ca, @id_pago_en_linea = @pagoa, @porcentaje = 100.00, @origen = 'doctor_cancellation', @id_caso = NULL,
                                 @tipo_creador = 'system', @id_cuenta_creador = NULL, @ref = @ia;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;
SET @det = CONCAT(N'esperado 50002 obtenido ', @e);
SET @ok = CASE WHEN @e = 50002 THEN 1 ELSE 0 END;
EXEC #verificar N'El ayudante con transaccion pero sin el candado de la agenda da 50002', @ok, @det;
-- Un pago que no es de la cita se rechaza con 51009 xd
SET @e = 0;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
    EXEC dbo.usp_crear_reembolso @id_cita = @cm, @id_pago_en_linea = @pagoa, @porcentaje = 100.00, @origen = 'doctor_cancellation', @id_caso = NULL,
                                 @tipo_creador = 'system', @id_cuenta_creador = NULL, @ref = @ia;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;
SET @det = CONCAT(N'esperado 51009 obtenido ', @e);
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'El ayudante rechaza con 51009 un pago que no es de la cita', @ok, @det;
-- El indice unico es la ultima defensa: un segundo reembolso insertado a mano da 2601 xd
SET @e = 0;
BEGIN TRY
    INSERT INTO dbo.solicitud_reembolso (id_cita, id_pago_en_linea, monto, origen, estado, tipo_creador)
    VALUES (@ca, @pagoa, 1.00, 'unapplied_payment', 'processing', 'system');
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
END CATCH;
SET @det = CONCAT(N'esperado 2601 obtenido ', @e);
SET @ok = CASE WHEN @e = 2601 THEN 1 ELSE 0 END;
EXEC #verificar N'Lectura provisional (pregunta abierta (4) de SPEC-013): el indice unico uq_solicitud_reembolso_pago impide un segundo reembolso del pago', @ok, @det;

-- ===== Esquema: el valor inicial de un reembolso es processing (PAC-15) xd
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM sys.default_constraints AS dc JOIN sys.columns AS co ON co.object_id = dc.parent_object_id AND co.column_id = dc.parent_column_id
                            WHERE dc.parent_object_id = OBJECT_ID(N'dbo.solicitud_reembolso') AND co.name = N'estado' AND dc.name = N'df_solicitud_reembolso_estado'
                              AND dc.definition = N'(''processing'')') THEN 1 ELSE 0 END;
EXEC #verificar N'PAC-15: el valor inicial de solicitud_reembolso.estado es processing', @ok, N'el valor inicial no es processing';

-- ===== Procesador de reembolsos y barridos (CA-11): todo dentro de una transaccion que se deshace xd
-- Fila 'failed' y fila 'pending' propias, con pagos propios, para comprobar que el procesador no las toca xd
DECLARE @pf int, @cf int, @ff varchar(20), @if datetime2(3), @af int, @pp int, @cp int, @fp varchar(20), @ip datetime2(3), @ap int;
EXEC #nuevo @run, 30, 6, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pf OUTPUT, @cf OUTPUT, @ff OUTPUT, @if OUTPUT, @af OUTPUT;
EXEC #nuevo @run, 31, 6, @doc, @e_mge, @room, @s0, NULL, NULL, 0, NULL, 1, @pp OUTPUT, @cp OUTPUT, @fp OUTPUT, @ip OUTPUT, @ap OUTPUT;
INSERT INTO dbo.solicitud_reembolso (id_cita, id_pago_en_linea, monto, origen, estado, fecha_solicitud, motivo_falla, tipo_creador)
SELECT @cf, pg.id_pago_en_linea, 10.00, 'unapplied_payment', 'failed', '2026-01-02T00:00:00', N'Falla de prueba', 'system'
FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @cf;
INSERT INTO dbo.solicitud_reembolso (id_cita, id_pago_en_linea, monto, origen, estado, fecha_solicitud, tipo_creador)
SELECT @cp, pg.id_pago_en_linea, 10.00, 'unapplied_payment', 'pending', '2026-01-02T00:00:00', 'system'
FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @cp;

DECLARE @rid int = (SELECT id_solicitud_reembolso FROM dbo.solicitud_reembolso WHERE id_cita = @cb);
DECLARE @rid_c int = (SELECT id_solicitud_reembolso FROM dbo.solicitud_reembolso WHERE id_cita = @cc);
DECLARE @solic datetime2(3) = (SELECT fecha_solicitud FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @rid);
DECLARE @solic_c datetime2(3) = (SELECT fecha_solicitud FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @rid_c);
DECLARE @t1 varchar(12), @t2 varchar(12), @t3 varchar(12), @tc varchar(12), @tf varchar(12), @tp varchar(12), @n1_ int, @n2_ int, @n3_ int;
DECLARE @ej datetime2(3), @prov varchar(60), @evid nvarchar(200), @ej2 datetime2(3);
DECLARE @v_estado varchar(10), @v_ejec datetime2(3), @v_pct decimal(5,2), @v_n int, @v_pen varchar(10), @v_fail int;
-- Los reembolsos de los casos A, B y C nacieron en la hora de su propia cancelacion; el de B es el que se sigue xd
BEGIN TRY
    BEGIN TRANSACTION;
    -- Un segundo antes del retraso: no se procesa xd
SET @r = DATEADD(second, -1, DATEADD(minute, 5, @solic));
    EXEC dbo.usp_procesar_reembolsos @fecha_referencia = @r, @retraso_minutos = 5, @completados = @n1_ OUTPUT;
    SELECT @t1 = estado FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @rid;
    -- Justo en el retraso: se procesa xd
SET @r = DATEADD(minute, 5, @solic);
    EXEC dbo.usp_procesar_reembolsos @fecha_referencia = @r, @retraso_minutos = 5, @completados = @n2_ OUTPUT;
    SELECT @t2 = estado, @ej = fecha_ejecucion, @prov = id_reembolso_proveedor, @evid = referencia_evidencia FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @rid;
    SELECT @tc = estado FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @rid_c;
    SELECT @tf = estado FROM dbo.solicitud_reembolso WHERE id_cita = @cf;
    SELECT @tp = estado FROM dbo.solicitud_reembolso WHERE id_cita = @cp;
    -- Repetirlo con la misma referencia no cambia nada xd
SET @r = DATEADD(minute, 5, @solic);
    EXEC dbo.usp_procesar_reembolsos @fecha_referencia = @r, @retraso_minutos = 5, @completados = @n3_ OUTPUT;
    SELECT @t3 = estado, @ej2 = fecha_ejecucion FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @rid;
    -- Vista del paciente con el reembolso completado, el pendiente (se ve en proceso) y el fallido (no se ve) xd
    SELECT @v_estado = [state], @v_ejec = executedAt, @v_pct = [percent] FROM dbo.vw_reembolsos_paciente WHERE refundId = @rid;
    SELECT @v_pen = [state] FROM dbo.vw_reembolsos_paciente WHERE id_paciente = @pp;
    SELECT @v_fail = COUNT(*) FROM dbo.vw_reembolsos_paciente WHERE id_paciente = @pf;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SET @msg = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    EXEC #verificar N'CA-11: el procesador corrio sin error', 0, @msg;
END CATCH;
SET @ok = CASE WHEN @t1 = 'processing' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-11: un segundo antes del retraso el reembolso sigue en processing', @ok, N'se proceso antes de tiempo';
SET @ok = CASE WHEN @t2 = 'completed' AND @ej = DATEADD(minute, 5, @solic) AND @prov = 'SIM-RFD-' + CAST(@rid AS varchar(12)) AND @evid = N'Reembolso simulado (D-38)' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-11: justo en el retraso pasa a completed con fecha, id del proveedor y evidencia simulados', @ok, N'los campos no coinciden';
SET @ok = CASE WHEN @tc = 'processing' AND @solic_c > @solic THEN 1 ELSE 0 END;
EXEC #verificar N'CA-11: un reembolso mas reciente que el retraso sigue en processing', @ok, N'se proceso otro reembolso';
SET @ok = CASE WHEN @tf = 'failed' AND @tp = 'completed' THEN 1 ELSE 0 END;
EXEC #verificar N'CA-11: el procesador completa un pending de la semilla (el paciente ya lo ve en proceso) y no toca un failed', @ok, N'cambio un failed o un pending no se completo';
SET @ok = CASE WHEN @n1_ >= 0 AND @n2_ >= 1 AND @n3_ = 0 AND @t3 = 'completed' AND @ej2 = @ej THEN 1 ELSE 0 END;
SET @det = CONCAT(N'completados ', @n1_, N', ', @n2_, N', ', @n3_);
EXEC #verificar N'CA-11: correrlo de nuevo no completa ninguno mas ni cambia la fecha de ejecucion', @ok, @det;
SET @ok = CASE WHEN @v_estado = 'completed' AND @v_ejec = @ej AND @v_pct = 100.00 AND @v_pen = 'completed' AND @v_fail = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'PAC-15: la vista del paciente muestra completed con su fecha, el pending ya completado y no muestra un failed', @ok, N'la vista no coincide';
-- El rollback dejo todo como estaba, incluidas las filas de la semilla xd
SET @ok = CASE WHEN (SELECT estado FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @rid) = 'processing'
                AND (SELECT fecha_ejecucion FROM dbo.solicitud_reembolso WHERE id_solicitud_reembolso = @rid) IS NULL
                AND (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE estado = 'processing' AND fecha_ejecucion IS NOT NULL) = 0 THEN 1 ELSE 0 END;
EXEC #verificar N'El procesador de la prueba se deshizo: ningun reembolso quedo completado por ella', @ok, N'quedaron reembolsos completados';

-- Validaciones del retraso (51009) fuera de cualquier transaccion xd
SET @e = 0;
BEGIN TRY EXEC dbo.usp_procesar_reembolsos @fecha_referencia = @solic, @retraso_minutos = -1; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'esperado 51009 obtenido ', @e);
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'El procesador rechaza un retraso negativo con 51009', @ok, @det;
SET @e = 0;
BEGIN TRY EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 0; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'esperado 51009 obtenido ', @e);
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'Los barridos rechazan un retraso de 0 con 51009', @ok, @det;
SET @e = 0;
BEGIN TRY EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 1441; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'esperado 51009 obtenido ', @e);
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'Los barridos rechazan un retraso de 1441 con 51009', @ok, @det;
SET @e = 0;
BEGIN TRY EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = NULL; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'esperado 51009 obtenido ', @e);
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'Los barridos rechazan un retraso nulo con 51009', @ok, @det;
-- Bajo INSERT ... EXEC el contador ya vale 1 sin transaccion de usuario: el error real (51009) debe llegar, no 3915 por un ROLLBACK interno xd
SET @e = 0;
BEGIN TRY DELETE FROM #bar; INSERT INTO #bar (expiredCount, noShowCount, completedRefunds) EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 0; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @det = CONCAT(N'esperado 51009 obtenido ', @e);
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'Los barridos bajo INSERT ... EXEC devuelven el error real (51009), no 3915', @ok, @det;

-- Barrido completo con el reloj real, en una transaccion que se deshace: vence una retencion de 2026 y completa un reembolso viejo xd
DECLARE @pv int, @cv int, @fv varchar(20), @iv datetime2(3), @av int, @pw int, @cw int, @fw varchar(20), @iw datetime2(3), @aw int;
EXEC #nuevo @run, 50, 1, @doc, @e_mge, @room, @sv, NULL, NULL, 0, 100, 1, @pv OUTPUT, @cv OUTPUT, @fv OUTPUT, @iv OUTPUT, @av OUTPUT;
EXEC #nuevo @run, 51, 6, @doc, @e_mge, @room, @sv, NULL, NULL, 0, NULL, 1, @pw OUTPUT, @cw OUTPUT, @fw OUTPUT, @iw OUTPUT, @aw OUTPUT;
INSERT INTO dbo.solicitud_reembolso (id_cita, id_pago_en_linea, monto, origen, estado, fecha_solicitud, tipo_creador)
SELECT @cw, pg.id_pago_en_linea, 10.00, 'unapplied_payment', 'processing', '2026-05-30T00:00:00', 'system'
FROM dbo.pago_en_linea AS pg JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura WHERE lc.id_cita = @cw;
DECLARE @b_estado tinyint, @b_ref varchar(12), @b_ejec datetime2(3), @b_exp int, @b_comp int, @b_linea varchar(12), @b_nuevos int;
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM #bar;
    INSERT INTO #bar (expiredCount, noShowCount, completedRefunds) EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 5;
    SELECT @b_exp = expiredCount, @b_comp = completedRefunds FROM #bar;
    SELECT @b_estado = id_estado_cita FROM dbo.cita WHERE id_cita = @cv;
    SELECT @b_linea = estado FROM dbo.linea_captura WHERE id_cita = @cv;
    SELECT @b_ref = estado, @b_ejec = fecha_ejecucion FROM dbo.solicitud_reembolso WHERE id_cita = @cw;
    SELECT @b_nuevos = COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @cv AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 3 AND tipo_actor = 'system';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    SET @msg = ERROR_MESSAGE();
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    EXEC #verificar N'D-89: el barrido corrio sin error', 0, @msg;
END CATCH;
SET @ok = CASE WHEN @b_estado = 3 AND @b_linea = 'expired' AND @b_nuevos = 1 AND @b_exp >= 1 THEN 1 ELSE 0 END;
SET @det = CONCAT(N'estado ', @b_estado, N' linea ', @b_linea, N' vencidas ', @b_exp);
EXEC #verificar N'D-89: el barrido vence la retencion con el plazo pasado, expira su linea y deja su bitacora del sistema', @ok, @det;
SET @ok = CASE WHEN @b_ref = 'completed' AND @b_ejec IS NOT NULL AND @b_comp >= 1 THEN 1 ELSE 0 END;
EXEC #verificar N'D-89: el barrido completa el reembolso en proceso mas viejo que el retraso', @ok, N'el reembolso no se completo';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cv AND id_estado_cita = 1)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @cw AND estado = 'processing') THEN 1 ELSE 0 END;
EXEC #verificar N'El barrido de la prueba se deshizo y dejo la retencion y el reembolso como estaban', @ok, N'el barrido no se deshizo';

-- ===== Puntos de entrada con el reloj real (inicio dentro de 120 dias: siempre 100 %); estas filas quedan en la bitacora xd
DECLARE @pr1 int, @cr1 int, @fr1 varchar(20), @ir1 datetime2(3), @ar1 int, @pr2 int, @cr2 int, @fr2 varchar(20), @ir2 datetime2(3), @ar2 int;
EXEC #nuevo @run, 40, 2, @doc, @e_mge, @room, @sr, NULL, NULL, 0, NULL, 1, @pr1 OUTPUT, @cr1 OUTPUT, @fr1 OUTPUT, @ir1 OUTPUT, @ar1 OUTPUT;
EXEC #nuevo @run, 41, 2, @doc, @e_mge, @room, @sr, NULL, NULL, 0, NULL, 1, @pr2 OUTPUT, @cr2 OUTPUT, @fr2 OUTPUT, @ir2 OUTPUT, @ar2 OUTPUT;
DELETE FROM #ult;
SET @e = 0;
BEGIN TRY
    INSERT INTO #ult (folio, status, refundPercent, refundAmount, refundState) EXEC dbo.usp_cancelar_cita @id_cuenta_actor = @ar1, @folio = @fr1, @id_paciente = @pr1;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
END CATCH;
SET @ok = CASE WHEN @e = 0 AND EXISTS (SELECT 1 FROM #ult WHERE folio = @fr1 AND refundPercent = 100.00 AND refundAmount = @precio AND refundState = 'processing')
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cr1 AND id_estado_cita = 4 AND id_cuenta_cancelacion = @ar1 AND fecha_cancelacion <= SYSUTCDATETIME()) THEN 1 ELSE 0 END;
SET @det = CONCAT(N'error ', @e);
EXEC #verificar N'Punto de entrada usp_cancelar_cita: cancela con el reloj real y la cuenta del paciente', @ok, @det;
SET @e = 0;
BEGIN TRY EXEC dbo.usp_cancelar_cita @id_cuenta_actor = @ar1, @folio = @fr1, @id_paciente = NULL; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'Punto de entrada usp_cancelar_cita: un paciente nulo da 51009', @ok, N'no dio 51009';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_cancelar_cita @id_cuenta_actor = NULL, @folio = @fr1, @id_paciente = @pr1; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'Punto de entrada usp_cancelar_cita: una cuenta nula da 51009 (corte de identidad, 015)', @ok, N'no dio 51009';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_cancelar_cita @id_cuenta_actor = @ar1, @folio = @fr2, @id_paciente = @pr1; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 51019 THEN 1 ELSE 0 END;
EXEC #verificar N'Punto de entrada usp_cancelar_cita: la cita de otro paciente da 51019', @ok, N'no dio 51019';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_cancelar_cita @id_cuenta_actor = @ar1, @folio = @fr1, @id_paciente = @pr1; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 51017 THEN 1 ELSE 0 END;
EXEC #verificar N'Punto de entrada usp_cancelar_cita: cancelarla otra vez da 51017', @ok, N'no dio 51017';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_cancelar_cita_recepcion @folio = @fr2, @identificador_recepcion = @ident_off; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 51016 THEN 1 ELSE 0 END;
EXEC #verificar N'Punto de entrada de recepcion: una recepcionista inactiva da 51016', @ok, N'no dio 51016';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_cancelar_cita_recepcion @folio = @fr2, @identificador_recepcion = 'REC-99999'; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 51016 THEN 1 ELSE 0 END;
EXEC #verificar N'Punto de entrada de recepcion: un identificador desconocido da 51016', @ok, N'no dio 51016';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_cancelar_cita_recepcion @folio = @fr2, @identificador_recepcion = 'ADM-00001'; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 51016 THEN 1 ELSE 0 END;
EXEC #verificar N'Punto de entrada de recepcion: el identificador de otro rol da 51016', @ok, N'no dio 51016';
SET @e = 0;
BEGIN TRY EXEC dbo.usp_cancelar_cita_recepcion @folio = @fr2, @identificador_recepcion = NULL; END TRY BEGIN CATCH SET @e = ERROR_NUMBER(); END CATCH;
SET @ok = CASE WHEN @e = 51009 THEN 1 ELSE 0 END;
EXEC #verificar N'Punto de entrada de recepcion: un identificador nulo da 51009', @ok, N'no dio 51009';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cr2 AND id_estado_cita = 2) THEN 1 ELSE 0 END;
EXEC #verificar N'Los rechazos de recepcion no cambiaron la cita', @ok, N'la cita cambio';
DELETE FROM #ult;
SET @e = 0;
BEGIN TRY
    INSERT INTO #ult (folio, status, refundPercent, refundAmount, refundState) EXEC dbo.usp_cancelar_cita_recepcion @folio = @fr2, @identificador_recepcion = @ident_ok;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
END CATCH;
SET @ok = CASE WHEN @e = 0 AND EXISTS (SELECT 1 FROM #ult WHERE folio = @fr2 AND refundPercent = 100.00 AND refundState = 'processing')
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cr2 AND id_estado_cita = 4 AND id_cuenta_cancelacion = @rec)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @cr2 AND tipo_actor = 'receptionist' AND id_cuenta_actor = @rec) THEN 1 ELSE 0 END;
SET @det = CONCAT(N'error ', @e);
EXEC #verificar N'Punto de entrada de recepcion: la recepcionista activa cancela a nombre del paciente con el reloj real', @ok, @det;

-- ===== Vistas xd
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_cancelaciones_recientes WHERE folio = @fr1 AND canceledBy = 'patient' AND refundAmount = @precio AND status = N'Cancelada por el paciente'
                            AND startAt = @ir1 AND canceledAt <= SYSUTCDATETIME())
                AND EXISTS (SELECT 1 FROM dbo.vw_cancelaciones_recientes WHERE folio = @fr2 AND canceledBy = 'receptionist' AND refundAmount = @precio)
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_cancelaciones_recientes WHERE folio = @fa) THEN 1 ELSE 0 END;
EXEC #verificar N'vw_cancelaciones_recientes: lista las cancelaciones de los ultimos 30 dias con quien cancelo y no las de fecha futura', @ok, N'la vista no coincide';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_reembolsos_paciente WHERE id_paciente = @pa AND refundId = (SELECT id_solicitud_reembolso FROM dbo.solicitud_reembolso WHERE id_cita = @ca)
                            AND folio = @fa AND specialty = (SELECT nombre FROM dbo.especialidad WHERE id_especialidad = @e_mge) AND doctor = dbo.fn_nombre_doctor(@doc)
                            AND paidAmount = @precio AND [percent] = 100.00 AND amount = @precio AND origin = 'patient_cancellation' AND [state] = 'processing'
                            AND requestedAt = DATEADD(hour, -72, @ia) AND executedAt IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.vw_reembolsos_paciente WHERE id_paciente = @ph AND paidAmount = 850.25 AND amount = 425.13 AND [percent] = 50.00)
                AND (SELECT COUNT(*) FROM dbo.vw_reembolsos_paciente WHERE id_paciente = @pa) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'vw_reembolsos_paciente: alias de la API, porcentaje, origen y estado processing; el paciente solo ve los suyos', @ok, N'la vista no coincide';

-- ===== CA-15: la aplicacion ejecuta los puntos de entrada y lee las vistas, pero nada interno ni nada directo xd
IF EXISTS (SELECT 1
           FROM sys.database_role_members AS rm
           JOIN sys.database_principals AS ro ON ro.principal_id = rm.role_principal_id AND ro.name = N'rol_portal_paciente'
           JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id AND m.type = 'S')
BEGIN
    DECLARE @sql nvarchar(max);
    SET @sql = N'EXEC dbo.usp_vista_previa_cancelacion @id_cuenta_actor = ' + CAST(@ar1 AS nvarchar(12)) + N', @folio = ''CIT-2027-999999'', @id_paciente = ' + CAST(@pr1 AS nvarchar(12)) + N';';
    EXEC #como_app N'CA-15: la aplicacion ejecuta usp_vista_previa_cancelacion (da 51019, no 229)', @sql, 51019;
    SET @sql = N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ' + CAST(@ar1 AS nvarchar(12)) + N', @folio = ''CIT-2027-999999'', @id_paciente = ' + CAST(@pr1 AS nvarchar(12)) + N';';
    EXEC #como_app N'CA-15: la aplicacion ejecuta usp_cancelar_cita (da 51019, no 229)', @sql, 51019;
    SET @sql = N'EXEC dbo.usp_cancelar_cita_recepcion @folio = ''CIT-2027-999999'', @identificador_recepcion = NULL;';
    EXEC #como_app N'CA-15: la aplicacion ejecuta usp_cancelar_cita_recepcion (da 51009, no 229)', @sql, 51009;
    SET @sql = N'EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 0;';
    EXEC #como_app N'CA-15: la aplicacion ejecuta usp_ejecutar_barridos (da 51009, no 229)', @sql, 51009;
    SET @sql = N'DECLARE @x int; SELECT @x = COUNT(*) FROM dbo.vw_cancelaciones_recientes;';
    EXEC #como_app N'CA-15: la aplicacion lee vw_cancelaciones_recientes (del personal)', @sql, 0;
    SET @sql = N'DECLARE @x int; SELECT @x = COUNT(*) FROM dbo.vw_reembolsos_paciente;';
    EXEC #como_app N'Corte (015): la aplicacion ya no lee vw_reembolsos_paciente directo (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = ' + CAST(@ar1 AS nvarchar(12)) + N', @id_paciente = ' + CAST(@pr1 AS nvarchar(12)) + N';';
    EXEC #como_app N'Corte (015): la aplicacion lee los reembolsos del paciente por usp_listar_reembolsos_paciente', @sql, 0;
    SET @sql = N'EXEC dbo.usp_cancelar_cita @id_cuenta_actor = ' + CAST(@ar2 AS nvarchar(12)) + N', @folio = ''CIT-2027-999999'', @id_paciente = ' + CAST(@pr1 AS nvarchar(12)) + N';';
    EXEC #como_app N'Corte (015): la aplicacion cancelando por la cuenta de otro paciente da 51021', @sql, 51021;
    SET @sql = N'EXEC dbo.usp_cancelar_cita_con_referencia @folio = ''CIT-2027-999999'', @id_paciente = 1;';
    EXEC #como_app N'CA-15: la aplicacion no ejecuta usp_cancelar_cita_con_referencia (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = ''CIT-2027-999999'', @id_paciente = 1, @fecha_referencia = NULL, @conjunto = NULL;';
    EXEC #como_app N'CA-15: la aplicacion no ejecuta usp_vista_previa_cancelacion_con_referencia (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_crear_reembolso @id_cita = 1, @id_pago_en_linea = 1, @porcentaje = 100, @origen = ''patient_cancellation'', @id_caso = NULL, @tipo_creador = ''system'', @id_cuenta_creador = NULL, @ref = ''2027-01-01'';';
    EXEC #como_app N'CA-15: la aplicacion no ejecuta usp_crear_reembolso (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_procesar_reembolsos @fecha_referencia = ''2027-01-01'', @retraso_minutos = 5;';
    EXEC #como_app N'CA-15: la aplicacion no ejecuta usp_procesar_reembolsos (229)', @sql, 229;
    SET @sql = N'SELECT COUNT(*) FROM dbo.solicitud_reembolso;';
    EXEC #como_app N'CA-15: la aplicacion no lee solicitud_reembolso directo (229)', @sql, 229;
    SET @sql = N'UPDATE dbo.cita SET id_estado_cita = 4 WHERE id_cita = 0;';
    EXEC #como_app N'CA-15: la aplicacion no escribe cita directo (229)', @sql, 229;
    SET @sql = N'UPDATE dbo.bitacora_estado_cita SET motivo = N''x'' WHERE id_cita = 0;';
    EXEC #como_app N'CA-15 y RN-17: la aplicacion no actualiza la bitacora de estados (229)', @sql, 229;
    SET @sql = N'DELETE FROM dbo.bitacora_estado_cita WHERE id_cita = 0;';
    EXEC #como_app N'CA-15 y RN-17: la aplicacion no borra de la bitacora de estados (229)', @sql, 229;
    SET @sql = N'SELECT COUNT(*) FROM dbo.fn_bandas_cancelacion(''2027-01-01'', 1, ''2026-12-01'');';
    EXEC #como_app N'CA-15: la aplicacion no usa fn_bandas_cancelacion directo (229)', @sql, 229;
END
ELSE
    -- Sin usuario de la aplicacion las comprobaciones de permisos no corren: eso es una falla, no un caso omitido xd
    EXEC #verificar N'CA-15: hay un usuario de la aplicacion en rol_portal_paciente para comprobar los permisos', 0, N'sin usuario de la aplicacion en rol_portal_paciente; las comprobaciones de permisos no corrieron';

-- ===== Barrido exitoso bajo INSERT ... EXEC sin transaccion exterior: el procedimiento abre su propia transaccion (sin ella el candado da 3918).
-- Va al final porque confirma cambios en la copia de prueba (vence retenciones y completa reembolsos viejos) xd
DECLARE @px int, @cx int, @fx varchar(20), @ix datetime2(3), @ax int, @x_exp int, @x_tc int = -1;
EXEC #nuevo @run, 69, 1, @doc, @e_mge, @room, @sv, NULL, NULL, 0, 100, 1, @px OUTPUT, @cx OUTPUT, @fx OUTPUT, @ix OUTPUT, @ax OUTPUT;
SET @e = 0;
BEGIN TRY
    DELETE FROM #bar;
    INSERT INTO #bar (expiredCount, noShowCount, completedRefunds) EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 5;
    SET @x_tc = @@TRANCOUNT;
    SELECT @x_exp = expiredCount FROM #bar;
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @x_tc = @@TRANCOUNT;
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
END CATCH;
SET @det = CONCAT(N'error ', @e, N' contador ', @x_tc, N' vencidas ', @x_exp, N' estado ', (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cx));
SET @ok = CASE WHEN @e = 0 AND @x_tc = 0 AND @x_exp >= 1 AND (SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @cx) = 3 THEN 1 ELSE 0 END;
EXEC #verificar N'D-89: el barrido termina bien bajo INSERT ... EXEC sin transaccion exterior (ni 3918 ni 3915), vence la retencion y deja el contador en 0', @ok, @det;

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
