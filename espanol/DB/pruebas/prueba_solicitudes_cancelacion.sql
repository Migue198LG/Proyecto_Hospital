/*
  prueba_solicitudes_cancelacion.sql xd
  Prueba autocontenida de la solicitud de cancelacion del doctor y su decision por recepcion (010_solicitudes_cancelacion.sql) con fechas fijas xd
  Crea sus propias filas con el prefijo 'Prueba' y un numero de corrida nuevo, asi que se puede correr varias veces xd
  Uso: sqlcmd -b -I -d <base_de_prueba> -i prueba_solicitudes_cancelacion.sql (termina con error si algun caso falla) xd
  Corre solo en una COPIA de prueba: no lleva USE y rechaza Hospital, Hospital_tarea4, HospRevLleg y las bases del sistema
  (con -d, que es obligatorio, se elige la base). Deja sus filas de prueba en esa copia; nunca en la base que se presenta.
  La bitacora de estados es de solo insercion (RN-17): la prueba no desactiva disparadores ni restricciones ni borra filas xd
  Casos de SPEC-014: CA-01 a CA-10, CA-12 y CA-13 y los permisos de la aplicacion de CA-11; las carreras (CA-04 y CA-09 con dos sesiones)
  estan en prueba_concurrencia_solicitud.sh. El usuario de la aplicacion se busca como miembro de rol_portal_paciente xd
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

-- Tablas temporales de la corrida: resultados, ultimo resultado de cada procedimiento y usuario de la aplicacion xd
CREATE TABLE #res (caso nvarchar(200) NOT NULL, ok bit NOT NULL);
CREATE TABLE #sol (requestId int NULL, folio varchar(20) NULL, [state] varchar(10) NULL, requestedAt datetime2(3) NULL);
CREATE TABLE #dec (requestId int NULL, [state] varchar(10) NULL, folio varchar(20) NULL, appointmentStatus nvarchar(100) NULL,
                   refundAmount decimal(12,2) NULL, refundState varchar(12) NULL);
CREATE TABLE #ult (folio varchar(20) NULL, status nvarchar(100) NULL, refundPercent decimal(5,2) NULL, refundAmount decimal(12,2) NULL, refundState varchar(12) NULL);
CREATE TABLE #cfg (usuario sysname NULL);
CREATE TABLE #err (numero int NOT NULL, mensaje nvarchar(2048) NULL);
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

-- Compara el error obtenido con el esperado (0 = exito) xd
CREATE PROCEDURE #comparar @caso nvarchar(200), @n int, @msg nvarchar(2048), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ok bit = CASE WHEN @n = @esperado THEN 1 ELSE 0 END;
    DECLARE @det nvarchar(300) = CONCAT(N'esperado ', @esperado, N' obtenido ', @n, N' ', LEFT(@msg, 120));
    INSERT INTO #err (numero, mensaje) VALUES (@n, @msg);
    EXEC #verificar @caso, @ok, @det;
END;
GO

-- Solicitud con referencia fija (procedimiento interno); el resultado queda en #sol xd
CREATE PROCEDURE #solicitar
    @caso nvarchar(200), @folio varchar(20), @cta int, @motivo nvarchar(4000), @ref datetime2(3), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #sol;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #sol (requestId, folio, [state], requestedAt)
            EXEC dbo.usp_solicitar_cancelacion_doctor_con_referencia @folio = @folio, @id_cuenta_doctor = @cta, @motivo = @motivo, @fecha_referencia = @ref;
        ELSE
            EXEC dbo.usp_solicitar_cancelacion_doctor_con_referencia @folio = @folio, @id_cuenta_doctor = @cta, @motivo = @motivo, @fecha_referencia = @ref;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Decision con referencia fija (procedimiento interno); el resultado queda en #dec xd
CREATE PROCEDURE #resolver
    @caso nvarchar(200), @id int, @decision varchar(10), @motivo nvarchar(4000), @cta int, @ref datetime2(3), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #dec;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #dec (requestId, [state], folio, appointmentStatus, refundAmount, refundState)
            EXEC dbo.usp_resolver_solicitud_cancelacion_con_referencia @id_solicitud = @id, @decision = @decision, @motivo = @motivo, @id_cuenta_recepcion = @cta, @fecha_referencia = @ref;
        ELSE
            EXEC dbo.usp_resolver_solicitud_cancelacion_con_referencia @id_solicitud = @id, @decision = @decision, @motivo = @motivo, @id_cuenta_recepcion = @cta, @fecha_referencia = @ref;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Puntos de entrada con el reloj real: la solicitud o la decision por identificador institucional xd
CREATE PROCEDURE #solicitar_w @caso nvarchar(200), @folio varchar(20), @motivo nvarchar(4000), @ident varchar(20), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #sol;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #sol (requestId, folio, [state], requestedAt)
            EXEC dbo.usp_solicitar_cancelacion_doctor @folio = @folio, @motivo = @motivo, @identificador_doctor = @ident;
        ELSE
            EXEC dbo.usp_solicitar_cancelacion_doctor @folio = @folio, @motivo = @motivo, @identificador_doctor = @ident;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO
CREATE PROCEDURE #resolver_w @caso nvarchar(200), @id int, @decision varchar(10), @motivo nvarchar(4000), @ident varchar(20), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'';
    DELETE FROM #dec;
    BEGIN TRY
        IF @esperado = 0
            INSERT INTO #dec (requestId, [state], folio, appointmentStatus, refundAmount, refundState)
            EXEC dbo.usp_resolver_solicitud_cancelacion @id_solicitud = @id, @decision = @decision, @motivo = @motivo, @identificador_recepcion = @ident;
        ELSE
            EXEC dbo.usp_resolver_solicitud_cancelacion @id_solicitud = @id, @decision = @decision, @motivo = @motivo, @identificador_recepcion = @ident;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
        SET @msg = ERROR_MESSAGE();
    END CATCH;
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Ejecuta una sentencia como el usuario de la aplicacion (el de #cfg) y compara el error esperado (0 = exito) xd
CREATE PROCEDURE #como_app @caso nvarchar(200), @sql nvarchar(max), @esperado int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @n int = 0, @msg nvarchar(2048) = N'', @u sysname = (SELECT TOP (1) usuario FROM #cfg);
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
    EXEC #comparar @caso, @n, @msg, @esperado;
END;
GO

-- Cuenta de personal de prueba: doctor (con su registro de doctor), recepcionista o cajero, con su registro de empleado.
-- El identificador institucional sale de la corrida y del numero k (de 0 a 9); @act_cta y @act_doc dejan inactiva la cuenta o el doctor xd
CREATE PROCEDURE #mk_pers
    @run int, @k int, @rol varchar(20), @esp smallint, @act_cta bit, @act_doc bit,
    @id int OUTPUT, @cta int OUTPUT, @ident varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @kk varchar(2) = RIGHT('0' + CAST(@k AS varchar(2)), 2);
    SET @ident = CASE @rol WHEN 'doctor' THEN 'DOC-PRS-' WHEN 'receptionist' THEN 'REC-' ELSE 'CAJ-' END
                 + RIGHT('00000' + CAST(@run * 10 + @k AS varchar(6)), 5);
    INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena, activo)
    VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = @rol), @ident, 'x', @act_cta);
    SET @cta = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
    VALUES (@cta, 'PRS-' + CAST(@run AS varchar(4)) + '-' + @kk, N'Prueba', N'Personal' + @kk + N'x' + CAST(@run AS nvarchar(4)),
            'PRUS' + CAST(@run AS char(4)) + @kk + 'HABCDEA0', '2020-01-01');
    SET @id = SCOPE_IDENTITY();
    IF @rol = 'doctor'
        INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo)
        VALUES (@id, 'PRS' + CAST(@run AS varchar(4)) + @kk, @esp, @esp, 1, @act_doc);
END;
GO

-- Paciente y cita de prueba. @n da el nombre y el inicio (@base mas 30 minutos por unidad).
-- Estado 2 con pago: linea pagada con su pago verificado de @monto (por omision el precio de la cita; un monto distinto prueba que el reembolso sale del pago y no del precio). @gratis = 1 crea una cita gratuita de reemplazo
-- por inasistencia (D-80): estado 2, precio 0, sin linea ni pago, con su fila de reemplazo_cita sobre una original en estado 7 xd
CREATE PROCEDURE #nuevo
    @run int, @n int, @estado tinyint, @doc int, @esp smallint, @room smallint, @base datetime2(3), @gratis bit,
    @pac int OUTPUT, @cita int OUTPUT, @folio varchar(20) OUTPUT, @inicio datetime2(3) OUTPUT, @monto decimal(12,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nn varchar(3) = CAST(@n AS varchar(3));
    DECLARE @precio decimal(12,2) = CASE WHEN @gratis = 1 THEN 0.00 ELSE (SELECT e.precio_consulta FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp) END;
    DECLARE @pagado decimal(12,2), @creacion datetime2(3), @lc int, @ev bigint, @orig int, @turno tinyint = (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning');
    DECLARE @pol smallint = (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC);
    DECLARE @agenda int = (SELECT TOP (1) id_cuenta_usuario FROM dbo.cuenta_usuario ORDER BY id_cuenta_usuario);
    SET @pagado = ISNULL(@monto, @precio);
    INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento)
    VALUES (N'Prueba', N'PacienteSol' + @nn + N'x' + CAST(@run AS varchar(4)), '1990-01-01');
    SET @pac = SCOPE_IDENTITY();
    SET @inicio = DATEADD(minute, 30 * @n, @base);
    SET @creacion = DATEADD(day, -5, @inicio);
    IF @gratis = 1
    BEGIN
        -- La cita original de la inasistencia, en estado 7, un dia antes xd
        INSERT INTO dbo.cita
            (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
             fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
        VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @doc, @esp, @room, @turno, @pol, 7,
                DATEADD(day, -1, @inicio), DATEADD(minute, 120, DATEADD(day, -1, @inicio)),
                (SELECT e.precio_consulta FROM dbo.especialidad AS e WHERE e.id_especialidad = @esp), DATEADD(hour, 8, @creacion), @agenda, @creacion);
        SET @orig = SCOPE_IDENTITY();
        INSERT INTO #citas (id_cita) VALUES (@orig);
    END;
    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@folio, @pac, @doc, @esp, @room, @turno, @pol, @estado, @inicio, DATEADD(minute, 120, @inicio), @precio,
            CASE WHEN @gratis = 1 THEN NULL ELSE DATEADD(hour, 8, @creacion) END, @agenda, @creacion);
    SET @cita = SCOPE_IDENTITY();
    INSERT INTO #citas (id_cita) VALUES (@cita);
    IF @gratis = 1
        INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo) VALUES (@cita, @orig, 'no_show');
    IF @estado IN (2, 6) AND @gratis = 0
    BEGIN
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
        VALUES (@cita, '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19), @pagado, @creacion, DATEADD(hour, 8, @creacion), 'paid');
        SET @lc = SCOPE_IDENTITY();
        INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
        VALUES (@lc, 'prs-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @creacion, @creacion);
        SET @ev = SCOPE_IDENTITY();
        INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
        VALUES (@lc, @ev, 'PRS-' + CAST(NEWID() AS varchar(36)), @pagado, @creacion, @creacion);
    END;
END;
GO

DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
WHILE EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRS-' + CAST(@run AS varchar(4)) + '-%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
PRINT N'Corrida de prueba ' + CAST(@run AS nvarchar(10));

-- Instante fijo: el caso n empieza 30 minutos por n despues del miercoles 2027-03-03 10:00 hora local (16:00 UTC) xd
DECLARE @s0 datetime2(3) = '2027-03-03T16:00:00';
-- Base de los casos con el reloj real (los puntos de entrada de la aplicacion): dentro de 120 dias, 10:00 hora local xd
DECLARE @sr datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 120, SYSUTCDATETIME()) AS date) AS datetime2(3)));

DECLARE @e_mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @e_mge);

-- Personal: dos doctores activos, un doctor con la cuenta inactiva, uno con el registro de doctor inactivo, dos recepcionistas (una inactiva) y un cajero xd
DECLARE @doc int, @cta_doc int, @id_doc varchar(20), @doc2 int, @cta_doc2 int, @id_doc2 varchar(20);
DECLARE @doc3 int, @cta_doc3 int, @id_doc3 varchar(20), @doc4 int, @cta_doc4 int, @id_doc4 varchar(20);
DECLARE @pers int, @rec int, @id_rec varchar(20), @rec2 int, @id_rec2 varchar(20), @rec_off int, @id_rec_off varchar(20), @caj int, @id_caj varchar(20);
DECLARE @room smallint, @room2 smallint;
EXEC #mk_pers @run, 1, 'doctor', @e_mge, 1, 1, @doc OUTPUT, @cta_doc OUTPUT, @id_doc OUTPUT;
EXEC #mk_pers @run, 2, 'doctor', @e_mge, 1, 1, @doc2 OUTPUT, @cta_doc2 OUTPUT, @id_doc2 OUTPUT;
EXEC #mk_pers @run, 3, 'doctor', @e_mge, 0, 1, @doc3 OUTPUT, @cta_doc3 OUTPUT, @id_doc3 OUTPUT;
EXEC #mk_pers @run, 4, 'doctor', @e_mge, 1, 0, @doc4 OUTPUT, @cta_doc4 OUTPUT, @id_doc4 OUTPUT;
EXEC #mk_pers @run, 5, 'receptionist', @e_mge, 1, 1, @pers OUTPUT, @rec OUTPUT, @id_rec OUTPUT;
EXEC #mk_pers @run, 6, 'receptionist', @e_mge, 1, 1, @pers OUTPUT, @rec2 OUTPUT, @id_rec2 OUTPUT;
EXEC #mk_pers @run, 7, 'receptionist', @e_mge, 0, 1, @pers OUTPUT, @rec_off OUTPUT, @id_rec_off OUTPUT;
EXEC #mk_pers @run, 8, 'cashier', @e_mge, 1, 1, @pers OUTPUT, @caj OUTPUT, @id_caj OUTPUT;
INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('S' + CAST(@run AS varchar(4)) + '01', N'Consultorio de prueba de solicitudes', 1);
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.consultorio (codigo, nombre, activo) VALUES ('S' + CAST(@run AS varchar(4)) + '02', N'Consultorio de prueba de solicitudes 2', 1);
SET @room2 = SCOPE_IDENTITY();

-- Variables de trabajo xd
DECLARE @p int, @c int, @f varchar(20), @i datetime2(3), @r datetime2(3), @r1 datetime2(3), @ok bit, @sid int, @n int, @x int;
DECLARE @pa int, @ca int, @fa varchar(20), @ia datetime2(3), @sa int;
DECLARE @pb int, @cb int, @fb varchar(20), @ib datetime2(3), @sb int;
DECLARE @sql nvarchar(max), @msg nvarchar(500), @exp int, @pago int;
DECLARE @t1 datetime2(3), @t2 datetime2(3);

-- ===== CA-01: el doctor solicita la cancelacion de su cita pagada antes del inicio xd
EXEC #nuevo @run, 1, 2, @doc, @e_mge, @room, @s0, 0, @pa OUTPUT, @ca OUTPUT, @fa OUTPUT, @ia OUTPUT;
SET @r1 = DATEADD(day, -3, @ia);
EXEC #solicitar N'CA-01: el doctor solicita la cancelacion de su cita pagada', @fa, @cta_doc, N'  Asunto familiar urgente  ', @r1, 0;
SET @sa = (SELECT TOP (1) requestId FROM #sol);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #sol WHERE requestId = @sa AND folio = @fa AND [state] = 'pending' AND requestedAt = @r1) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: el resultado trae requestId, folio, state pending y requestedAt', @ok, N'el resultado no cumple el formato';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sa AND id_cita = @ca AND id_doctor_solicita = @doc
                            AND estado = 'pending' AND motivo = N'Asunto familiar urgente' AND fecha_solicitud = @r1
                            AND id_cuenta_decide IS NULL AND fecha_decision IS NULL AND nota_decision IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: queda una solicitud pendiente con el motivo recortado y sin decision', @ok, N'la solicitud no quedo como se esperaba';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @ca AND id_estado_cita = 2 AND fecha_cancelacion IS NULL AND derecho_reembolso IS NULL)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @ca AND id_estado_cita_nuevo <> 2)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @ca) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-01: la cita sigue en estado 2, sin cambios de bitacora ni reembolso', @ok, N'la cita cambio';

-- Motivo de exactamente 300 caracteres: se acepta xd
SET @msg = REPLICATE(N'a', 300);
EXEC #nuevo @run, 2, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;

EXEC #solicitar N'CA-02: un motivo de exactamente 300 caracteres se acepta', @f, @cta_doc, @msg, @r1, 0;

-- ===== CA-02: motivo ausente, en blanco o de mas de 300 caracteres, y datos faltantes xd
EXEC #nuevo @run, 3, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
EXEC #solicitar N'CA-02: sin motivo da 51009', @f, @cta_doc, NULL, @r1, 51009;
EXEC #solicitar N'CA-02: un motivo en blanco da 51009', @f, @cta_doc, N'    ', @r1, 51009;
SET @msg = NCHAR(9);
EXEC #solicitar N'CA-02: un motivo de solo un tabulador da 51009', @f, @cta_doc, @msg, @r1, 51009;
SET @msg = NCHAR(13) + NCHAR(10) + N' ' + NCHAR(9);
EXEC #solicitar N'CA-02: un motivo de solo saltos de linea y tabuladores da 51009', @f, @cta_doc, @msg, @r1, 51009;
SET @msg = REPLICATE(N'a', 301);
EXEC #solicitar N'CA-02: un motivo de 301 caracteres da 51009', @f, @cta_doc, @msg, @r1, 51009;
EXEC #solicitar N'CA-02: sin folio da 51009', NULL, @cta_doc, N'Motivo', @r1, 51009;
EXEC #solicitar N'CA-02: sin cuenta de doctor da 51009', @f, NULL, N'Motivo', @r1, 51009;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-02: nada se guardo con los datos no validos', @ok, N'quedo una solicitud';
-- Cuenta que no es de un doctor activo: configuracion erronea xd
EXEC #solicitar N'CA-02: una cuenta de recepcion como doctor da 51022', @f, @rec, N'Motivo', @r1, 51022;
EXEC #solicitar N'CA-02: una cuenta de doctor inactiva da 51022', @f, @cta_doc3, N'Motivo', @r1, 51022;
EXEC #solicitar N'CA-02: un doctor con el registro inactivo da 51022', @f, @cta_doc4, N'Motivo', @r1, 51022;
EXEC #solicitar N'CA-02: una cuenta inexistente da 51022', @f, 2147483000, N'Motivo', @r1, 51022;

-- ===== CA-03: estados 1, 3 a 8, con receta y desde el inicio no se puede solicitar xd
DECLARE @st tinyint = 1;
WHILE @st <= 8
BEGIN
    IF @st <> 2
    BEGIN
        SET @n = 10 + @st;
        EXEC #nuevo @run, @n, @st, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
        SET @msg = CONCAT(N'CA-03: una cita en estado ', @st, N' da 51023');
        SET @t1 = DATEADD(day, -3, @i);
        EXEC #solicitar @msg, @f, @cta_doc, N'Motivo', @t1, 51023;
        SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_cita = @c) THEN 1 ELSE 0 END;
        SET @msg = CONCAT(N'CA-03: con estado ', @st, N' no se guarda nada');
        EXEC #verificar @msg, @ok, N'quedo una solicitud';
    END;
    SET @st += 1;
END;
-- Con receta: la consulta ya empezo xd
EXEC #nuevo @run, 20, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
INSERT INTO dbo.expediente_medico (id_paciente) VALUES (@p);
INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico) VALUES (@c, @doc, SCOPE_IDENTITY());
SET @t1 = DATEADD(day, -3, @i);
EXEC #solicitar N'CA-03: una cita con receta da 51023', @f, @cta_doc, N'Motivo', @t1, 51023;
-- Exactamente en el inicio y despues se rechaza; un milisegundo antes se acepta xd
EXEC #nuevo @run, 21, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
EXEC #solicitar N'CA-03 y CA-10: la solicitud exactamente en el inicio da 51023', @f, @cta_doc, N'Motivo', @i, 51023;
SET @t1 = DATEADD(minute, 5, @i);
EXEC #solicitar N'CA-03: la solicitud despues del inicio da 51023', @f, @cta_doc, N'Motivo', @t1, 51023;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-03: en el inicio y despues no se guarda nada', @ok, N'quedo una solicitud';
SET @t1 = DATEADD(millisecond, -1, @i);
EXEC #solicitar N'CA-03 y CA-10: un milisegundo antes del inicio la solicitud se acepta', @f, @cta_doc, N'Motivo', @t1, 0;

-- ===== CA-04: una segunda solicitud pendiente se rechaza xd
SET @t1 = DATEADD(day, -2, @ia);
EXEC #solicitar N'CA-04: una segunda solicitud pendiente da 51024', @fa, @cta_doc, N'Otro motivo', @t1, 51024;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_cancelacion WHERE id_cita = @ca) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-04: sigue habiendo una sola solicitud de la cita', @ok, N'hay mas de una';
SET @ok = 0;
BEGIN TRY
    INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado) VALUES (@ca, @doc, N'Directa', @r1, 'pending');
END TRY
BEGIN CATCH
    SET @ok = CASE WHEN ERROR_NUMBER() IN (2601, 2627) THEN 1 ELSE 0 END;
END CATCH;
EXEC #verificar N'CA-04: el indice unico rechaza una segunda pendiente aunque se inserte directo', @ok, N'el indice no la rechazo';

-- ===== CA-05: la cita de otro doctor o inexistente da el mismo error y no revela nada xd
EXEC #solicitar N'CA-05: la cita de otro doctor da 51019', @fa, @cta_doc2, N'Motivo', @r1, 51019;
EXEC #solicitar N'CA-05: un folio inexistente da 51019', 'CIT-2027-999999', @cta_doc, N'Motivo', @r1, 51019;
SET @ok = CASE WHEN (SELECT COUNT(DISTINCT mensaje) FROM #err WHERE numero = 51019) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: el mensaje de una cita ajena y el de una inexistente son el mismo', @ok, N'los mensajes difieren';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_cancelacion WHERE id_cita = @ca) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-05: la solicitud ajena no guardo nada', @ok, N'se guardo una solicitud';

-- ===== CA-06: recepcion aprueba: estado 5, derecho igual al pago, una fila de bitacora y un reembolso en proceso xd
SET @r = DATEADD(day, -1, @ia);
EXEC #resolver N'CA-06: recepcion aprueba la solicitud pendiente', @sa, 'approve', NULL, @rec, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #dec WHERE requestId = @sa AND [state] = 'approved' AND folio = @fa
                            AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 5)
                            AND refundAmount = @precio AND refundState = 'processing') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: el resultado trae solicitud, estado, folio, estado de la cita, monto y reembolso en processing', @ok, N'el resultado no cumple el formato';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @ca AND id_estado_cita = 5 AND fecha_cancelacion = @r AND id_cuenta_cancelacion = @rec
                            AND motivo_cancelacion = N'Cancelada por el doctor (solicitud aprobada por recepción)' AND derecho_reembolso = @precio) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: la cita queda en estado 5 con fecha, cuenta, motivo y derecho igual al pago', @ok, N'la cita no quedo como se esperaba';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sa AND estado = 'approved' AND id_cuenta_decide = @rec
                            AND fecha_decision = @r AND nota_decision IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06: la solicitud queda aprobada con la recepcionista y la fecha', @ok, N'la solicitud no quedo aprobada';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @ca AND id_estado_cita_nuevo = 5) = 1
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @ca AND id_estado_cita_anterior = 2 AND id_estado_cita_nuevo = 5
                            AND monto_reembolsado = @precio AND tipo_actor = 'receptionist' AND id_cuenta_actor = @rec AND fecha_registro = @r AND precio = @precio) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06 y RN-17: una sola fila de bitacora de 2 a 5 con actor recepcionista y el monto reembolsado', @ok, N'la bitacora no coincide';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @ca) = 1
                AND EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @ca AND origen = 'doctor_cancellation' AND estado = 'processing'
                            AND monto = @precio AND fecha_solicitud = @r AND tipo_creador = 'account' AND id_cuenta_creacion = @rec
                            AND id_caso_seguimiento_consulta IS NULL AND fecha_ejecucion IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06 y PAC-15: un solo reembolso doctor_cancellation en processing por el 100 % del pago', @ok, N'el reembolso no coincide';
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.cita AS k WHERE k.id_doctor = @doc AND k.fecha_inicio = @ia AND k.id_estado_cita IN (1, 2))
                AND NOT EXISTS (SELECT 1 FROM dbo.cita AS k WHERE k.id_paciente = @pa AND k.id_estado_cita IN (1, 2)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-06 y RN-03: el horario del doctor y el paciente quedan libres (ya no cuentan como cita activa)', @ok, N'el horario sigue ocupado';

-- Una decision sobre una solicitud que ya no esta pendiente y una solicitud inexistente xd
EXEC #resolver N'CA-09: decidir de nuevo una solicitud aprobada da 51025', @sa, 'approve', NULL, @rec2, @r, 51025;
EXEC #resolver N'CA-09: rechazar una solicitud ya aprobada da 51025', @sa, 'reject', N'Tarde', @rec2, @r, 51025;
SET @ok = CASE WHEN (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @ca) = 1
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @ca AND id_estado_cita_nuevo = 5) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-09: la segunda decision no crea otro reembolso ni otra fila de bitacora', @ok, N'hay filas de mas';
EXEC #resolver N'CA-09: una solicitud inexistente da 51019', 2147483000, 'approve', NULL, @rec, @r, 51019;
EXEC #resolver N'Decision no valida da 51009', @sa, 'maybe', NULL, @rec, @r, 51009;
EXEC #resolver N'Sin decision da 51009', @sa, NULL, NULL, @rec, @r, 51009;
EXEC #resolver N'Sin solicitud da 51009', NULL, 'approve', NULL, @rec, @r, 51009;
EXEC #resolver N'Sin cuenta de recepcion da 51009', @sa, 'approve', NULL, NULL, @r, 51009;

-- ===== CA-07: rechazar exige motivo; con motivo la cita queda igual y no hay reembolso xd
EXEC #nuevo @run, 30, 2, @doc, @e_mge, @room, @s0, 0, @pb OUTPUT, @cb OUTPUT, @fb OUTPUT, @ib OUTPUT;
SET @r1 = DATEADD(day, -3, @ib);
EXEC #solicitar N'CA-07: solicitud para rechazar', @fb, @cta_doc, N'Capacitacion interna', @r1, 0;
SET @sb = (SELECT TOP (1) requestId FROM #sol);
SET @r = DATEADD(day, -2, @ib);
EXEC #resolver N'CA-07 y MED-18: rechazar sin motivo da 51009', @sb, 'reject', NULL, @rec, @r, 51009;
EXEC #resolver N'CA-07 y REC-31: rechazar con un motivo en blanco da 51009', @sb, 'reject', N'   ', @rec, @r, 51009;
SET @msg = NCHAR(13) + NCHAR(10);
EXEC #resolver N'CA-07 y REC-31: rechazar con un motivo de solo saltos de linea da 51009', @sb, 'reject', @msg, @rec, @r, 51009;
SET @msg = NCHAR(9);
EXEC #resolver N'CA-07 y REC-31: rechazar con un motivo de solo un tabulador da 51009', @sb, 'reject', @msg, @rec, @r, 51009;
SET @msg = REPLICATE(N'b', 301);
EXEC #resolver N'Un motivo de 301 caracteres da 51009', @sb, 'reject', @msg, @rec, @r, 51009;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sb AND estado = 'pending' AND id_cuenta_decide IS NULL) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: tras los rechazos sin motivo la solicitud sigue pendiente', @ok, N'la solicitud cambio';
EXEC #resolver N'CA-07: una cuenta que no es recepcionista da 51016', @sb, 'reject', N'No hay otro doctor', @caj, @r, 51016;
EXEC #resolver N'CA-07: una recepcionista inactiva da 51016', @sb, 'reject', N'No hay otro doctor', @rec_off, @r, 51016;
EXEC #resolver N'CA-07: rechazar con motivo tiene exito', @sb, 'reject', N'  No hay otro doctor disponible  ', @rec, @r, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #dec WHERE requestId = @sb AND [state] = 'rejected' AND folio = @fb AND refundAmount = 0.00 AND refundState IS NULL
                            AND appointmentStatus = (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 2)) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: el resultado trae state rejected, la cita en estado 2 y ningun reembolso', @ok, N'el resultado no cumple el formato';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sb AND estado = 'rejected' AND id_cuenta_decide = @rec
                            AND fecha_decision = @r AND nota_decision = N'No hay otro doctor disponible') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: la solicitud queda rechazada con el motivo recortado, la recepcionista y la fecha', @ok, N'la solicitud no quedo rechazada';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @cb AND id_estado_cita = 2 AND fecha_cancelacion IS NULL AND derecho_reembolso IS NULL)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @cb)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @cb AND id_estado_cita_nuevo <> 2) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-07: la cita sigue en estado 2, sin reembolso y sin filas de bitacora de cambio', @ok, N'la cita cambio';
-- La restriccion de la tabla tambien lo exige, aunque se escriba directo (MED-18) xd
SET @x = 0;
SET @t1 = DATEADD(day, -1, @ib);
EXEC #solicitar N'Tras un rechazo el doctor puede volver a solicitar', @fb, @cta_doc, N'Segundo intento', @t1, 0;
SET @sid = (SELECT TOP (1) requestId FROM #sol);
BEGIN TRY
    UPDATE dbo.solicitud_cancelacion SET estado = 'rejected', id_cuenta_decide = @rec, fecha_decision = DATEADD(hour, -1, @ib), nota_decision = NULL WHERE id_solicitud_cancelacion = @sid;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'MED-18: la restriccion rechaza un rechazo sin nota aunque se escriba directo (547)', @x, N'', 547;
SET @x = 0;
BEGIN TRY
    UPDATE dbo.solicitud_cancelacion SET estado = 'rejected', id_cuenta_decide = @rec, fecha_decision = DATEADD(hour, -1, @ib), nota_decision = N'   ' WHERE id_solicitud_cancelacion = @sid;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'MED-18: la restriccion rechaza un rechazo con la nota en blanco (547)', @x, N'', 547;
SET @x = 0;
BEGIN TRY
    UPDATE dbo.solicitud_cancelacion SET estado = 'rejected', id_cuenta_decide = @rec, fecha_decision = DATEADD(hour, -1, @ib), nota_decision = NCHAR(13) + NCHAR(10) + NCHAR(9) WHERE id_solicitud_cancelacion = @sid;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'MED-18: la restriccion rechaza un rechazo con la nota de solo saltos de linea y tabuladores (547)', @x, N'', 547;

-- ===== Lectura aceptada 2026-12-05 (P-34 sigue abierta): la solicitud sobre una cita gratuita se rechaza con 51023 y no escribe nada xd
EXEC #nuevo @run, 31, 2, @doc, @e_mge, @room, @s0, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
SET @r1 = DATEADD(day, -3, @i);
EXEC #solicitar N'P-34 (lectura aceptada): el doctor no puede solicitar la cancelacion de una cita gratuita, da 51023', @f, @cta_doc, N'Cirugia urgente', @r1, 51023;
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_cita = @c)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 2)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'P-34 (lectura aceptada): el rechazo no deja solicitud, cambio de estado, bitacora ni reembolso', @ok, N'la solicitud sobre la cita gratuita escribio algo';

-- Una solicitud pendiente de antes del cambio (insertada directo) sobre una cita gratuita: aprobarla da 51023 sin escribir nada; recepcion solo la rechaza xd
EXEC #nuevo @run, 60, 2, @doc, @e_mge, @room, @s0, 1, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
SET @r1 = DATEADD(day, -3, @i);
INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado) VALUES (@c, @doc, N'Anterior al cambio', @r1, 'pending');
SET @sid = SCOPE_IDENTITY();
SET @t1 = DATEADD(day, -1, @i);
EXEC #resolver N'P-34 (lectura aceptada): recepcion no puede aprobar una solicitud pendiente sobre una cita gratuita, da 51023', @sid, 'approve', N'Se avisa al paciente', @rec, @t1, 51023;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sid AND estado = 'pending' AND id_cuenta_decide IS NULL AND nota_decision IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 2 AND derecho_reembolso IS NULL AND id_cuenta_cancelacion IS NULL)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c) THEN 1 ELSE 0 END;
EXEC #verificar N'P-34 (lectura aceptada): la aprobacion rechazada deja la solicitud pendiente, la cita en 2, sin bitacora ni reembolso', @ok, N'la aprobacion de la cita gratuita escribio algo';
EXEC #resolver N'P-34 (lectura aceptada): recepcion si puede rechazar esa solicitud pendiente', @sid, 'reject', N'Cita gratuita: no se cancela', @rec, @t1, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #dec WHERE requestId = @sid AND [state] = 'rejected' AND refundAmount = 0.00 AND refundState IS NULL)
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 2)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sid AND estado = 'rejected' AND nota_decision = N'Cita gratuita: no se cancela') THEN 1 ELSE 0 END;
EXEC #verificar N'P-34 (lectura aceptada): el rechazo deja la cita gratuita en estado 2 y la solicitud rechazada con su motivo', @ok, N'el rechazo no quedo como se esperaba';

-- ===== CA-08: el paciente cancelo primero (estado 4): la decision da 51026 y no cambia nada mas xd
EXEC #nuevo @run, 32, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
SET @r1 = DATEADD(day, -4, @i);
EXEC #solicitar N'CA-08: solicitud sobre una cita que el paciente cancelara', @f, @cta_doc, N'Motivo', @r1, 0;
SET @sid = (SELECT TOP (1) requestId FROM #sol);
SET @t1 = DATEADD(day, -3, @i);
INSERT INTO #ult EXEC dbo.usp_cancelar_cita_con_referencia @folio = @f, @id_paciente = @p, @id_cuenta_actor = @rec, @fecha_referencia = @t1;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 4)
                AND (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @c) = 1
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_nuevo = 4) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-08: la cancelacion previa dejo estado 4, un reembolso y una fila de bitacora', @ok, N'la preparacion fallo';
SET @t1 = DATEADD(day, -2, @i);
EXEC #resolver N'CA-08: aprobar tras la cancelacion del paciente da 51026', @sid, 'approve', NULL, @rec, @t1, 51026;
SET @t1 = DATEADD(day, -2, @i);
EXEC #resolver N'CA-08: rechazar tras la cancelacion del paciente tambien da 51026', @sid, 'reject', N'Motivo', @rec, @t1, 51026;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 4)
                AND (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @c) = 1
                AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c) = 1
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_nuevo = 5)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sid AND estado = 'pending') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-08: no hay segundo reembolso ni fila de bitacora de mas y la solicitud sigue pendiente', @ok, N'cambio algo';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_recepcion WHERE requestId = @sid AND [state] = 'pending' AND canDecide = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-08: la vista de recepcion muestra la solicitud con canDecide en 0', @ok, N'canDecide no es 0';

-- ===== CA-10: la decision exactamente en el inicio se rechaza; un milisegundo antes se acepta xd
EXEC #nuevo @run, 33, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
SET @t1 = DATEADD(day, -3, @i);
EXEC #solicitar N'CA-10: solicitud para decidir en el limite', @f, @cta_doc, N'Motivo', @t1, 0;
SET @sid = (SELECT TOP (1) requestId FROM #sol);
EXEC #resolver N'CA-10: aprobar exactamente en el inicio da 51027', @sid, 'approve', NULL, @rec, @i, 51027;
EXEC #resolver N'CA-10: rechazar exactamente en el inicio da 51027', @sid, 'reject', N'Motivo', @rec, @i, 51027;
SET @t1 = DATEADD(minute, 1, @i);
EXEC #resolver N'CA-10: aprobar despues del inicio da 51027', @sid, 'approve', NULL, @rec, @t1, 51027;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 2)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sid AND estado = 'pending') THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10: tras las decisiones tardias todo sigue igual: estado 2, sin reembolso y solicitud pendiente', @ok, N'cambio algo';
SET @t1 = DATEADD(millisecond, -1, @i);
EXEC #resolver N'CA-10: aprobar un milisegundo antes del inicio tiene exito', @sid, 'approve', NULL, @rec, @t1, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 5) AND (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @c) = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'CA-10: un milisegundo antes la cita pasa a estado 5 con su reembolso', @ok, N'no se aprobo';
EXEC #nuevo @run, 34, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
SET @t1 = DATEADD(day, -3, @i);
EXEC #solicitar N'CA-10: solicitud para rechazar en el limite', @f, @cta_doc, N'Motivo', @t1, 0;
SET @sid = (SELECT TOP (1) requestId FROM #sol);
SET @t1 = DATEADD(millisecond, -1, @i);
EXEC #resolver N'CA-10: rechazar un milisegundo antes del inicio tiene exito', @sid, 'reject', N'Se mantiene', @rec, @t1, 0;

-- ===== B2-SQL-01 y B2-SQL-05: la consulta empezo entre la solicitud y la decision (hay receta): la decision da 51026 xd
EXEC #nuevo @run, 36, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
SET @t1 = DATEADD(day, -3, @i);
EXEC #solicitar N'Receta: solicitud sobre una cita sin receta', @f, @cta_doc, N'Motivo', @t1, 0;
SET @sid = (SELECT TOP (1) requestId FROM #sol);
INSERT INTO dbo.expediente_medico (id_paciente) VALUES (@p);
INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico) VALUES (@c, @doc, SCOPE_IDENTITY());
SET @t1 = DATEADD(minute, -5, @i);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_recepcion WHERE requestId = @sid AND [state] = 'pending' AND canDecide = 0)
                AND EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_doctor WHERE requestId = @sid AND [state] = 'pending' AND isOpen = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'Receta: con receta las dos vistas muestran la solicitud con canDecide e isOpen en 0', @ok, N'canDecide o isOpen no son 0';
EXEC #resolver N'Receta: aprobar con la consulta ya empezada da 51026', @sid, 'approve', NULL, @rec, @t1, 51026;
EXEC #resolver N'Receta: rechazar con la consulta ya empezada tambien da 51026', @sid, 'reject', N'Motivo', @rec, @t1, 51026;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 2 AND fecha_cancelacion IS NULL AND derecho_reembolso IS NULL)
                AND NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c)
                AND NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_nuevo <> 2)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion WHERE id_solicitud_cancelacion = @sid AND estado = 'pending') THEN 1 ELSE 0 END;
EXEC #verificar N'Receta: la cita sigue en estado 2, sin reembolso ni bitacora de cambio y la solicitud pendiente', @ok, N'cambio algo';

-- ===== B2-SQL-05: el reembolso sale del pago verificado y no del precio de la cita (RN-08, PAC-15: 100 % del pago) xd
EXEC #nuevo @run, 37, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT, @monto = 123.45;
SET @t1 = DATEADD(day, -3, @i);
EXEC #solicitar N'Monto: solicitud de una cita cuyo pago difiere del precio', @f, @cta_doc, N'Motivo', @t1, 0;
SET @sid = (SELECT TOP (1) requestId FROM #sol);
SET @t1 = DATEADD(day, -1, @i);
EXEC #resolver N'Monto: recepcion aprueba', @sid, 'approve', NULL, @rec, @t1, 0;
SET @ok = CASE WHEN @precio <> 123.45
                AND EXISTS (SELECT 1 FROM #dec WHERE requestId = @sid AND refundAmount = 123.45 AND refundState = 'processing')
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND derecho_reembolso = 123.45)
                AND EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_nuevo = 5 AND monto_reembolsado = 123.45)
                AND EXISTS (SELECT 1 FROM dbo.solicitud_reembolso WHERE id_cita = @c AND monto = 123.45 AND origen = 'doctor_cancellation') THEN 1 ELSE 0 END;
EXEC #verificar N'Monto: derecho, bitacora y reembolso valen el pago verificado (123.45) y no el precio de la cita', @ok, N'el monto no sigue al pago';

-- ===== CA-13: las vistas no traen datos de pago, de reembolso ni clinicos; el doctor solo ve las suyas xd
SET @ok = CASE WHEN NOT EXISTS (SELECT 1 FROM sys.columns AS k WHERE k.object_id IN (OBJECT_ID(N'dbo.vw_solicitudes_cancelacion_doctor'), OBJECT_ID(N'dbo.vw_solicitudes_cancelacion_recepcion'))
                                AND (k.name LIKE N'%refund%' OR k.name LIKE N'%pay%' OR k.name LIKE N'%paid%' OR k.name LIKE N'%amount%' OR k.name LIKE N'%diagn%'
                                     OR k.name LIKE N'%prescri%' OR k.name LIKE N'%receta%' OR k.name LIKE N'%monto%' OR k.name LIKE N'%pago%')) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-13: las dos vistas no tienen columnas de pago, reembolso ni clinicas', @ok, N'hay una columna sensible';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.vw_solicitudes_cancelacion_doctor')) = 14 -- 12 de la API (con isOpen, decidedBy y decidedByIdentifier) mas id_doctor e identificador_doctor, los filtros del servidor xd
                AND EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_doctor WHERE id_doctor = @doc AND requestId = @sa AND folio = @fa AND startAt = @ia
                            AND reason = N'Asunto familiar urgente' AND [state] = 'approved' AND requestedAt = DATEADD(day, -3, @ia) AND decidedAt = DATEADD(day, -1, @ia) AND rejectionReason IS NULL
                            AND decidedBy = N'Prueba Personal05x' + CAST(@run AS nvarchar(4)) AND decidedByIdentifier = @id_rec
                            AND patient = N'Prueba PacienteSol1x' + CAST(@run AS nvarchar(4)))
                AND EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_doctor WHERE requestId = @sb AND [state] = 'rejected' AND rejectionReason = N'No hay otro doctor disponible')
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_doctor WHERE id_doctor = @doc2) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-13: la vista del doctor trae los alias de la API, el motivo del rechazo solo en rechazadas y nada de otro doctor', @ok, N'la vista del doctor no coincide';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_doctor WHERE [state] = 'pending')
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_doctor WHERE [state] = 'pending' AND (decidedBy IS NOT NULL OR decidedByIdentifier IS NOT NULL))
                AND NOT EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_doctor AS v
                                JOIN dbo.solicitud_cancelacion AS s ON s.id_solicitud_cancelacion = v.requestId
                                JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_decide
                                WHERE v.[state] <> 'pending' AND (v.decidedBy IS NULL OR v.decidedByIdentifier IS NULL OR v.decidedByIdentifier <> cu.identificador_institucional))
                AND EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_doctor WHERE requestId = @sb AND decidedByIdentifier LIKE 'REC-[0-9][0-9][0-9][0-9][0-9]') THEN 1 ELSE 0 END;
EXEC #verificar N'MED-18: la vista del doctor muestra el nombre y el identificador REC de quien decidio, y nulos mientras la solicitud esta pendiente', @ok, N'la atribucion de la decision no coincide';
SET @ok = CASE WHEN (SELECT COUNT(*) FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.vw_solicitudes_cancelacion_recepcion')) = 12
                AND EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_recepcion WHERE requestId = @sa AND folio = @fa AND doctor = dbo.fn_nombre_doctor(@doc) AND startAt = @ia
                            AND [state] = 'approved' AND decidedBy = N'Prueba Personal05x' + CAST(@run AS nvarchar(4)) AND rejectionReason IS NULL AND canDecide = 0)
                AND EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_recepcion WHERE requestId = @sb AND [state] = 'rejected' AND rejectionReason = N'No hay otro doctor disponible' AND canDecide = 0) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-13: la vista de recepcion trae los alias de la API, quien decidio y canDecide en 0 tras decidir', @ok, N'la vista de recepcion no coincide';
-- canDecide con una solicitud pendiente de una cita futura xd
EXEC #nuevo @run, 35, 2, @doc, @e_mge, @room, @s0, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
SET @t1 = DATEADD(day, -3, @i);
EXEC #solicitar N'CA-13: solicitud pendiente de una cita futura', @f, @cta_doc, N'Motivo', @t1, 0;
SET @sid = (SELECT TOP (1) requestId FROM #sol);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_recepcion WHERE requestId = @sid AND [state] = 'pending' AND decidedAt IS NULL AND decidedBy IS NULL
                            AND canDecide = CASE WHEN SYSUTCDATETIME() < @i THEN 1 ELSE 0 END) THEN 1 ELSE 0 END;
EXEC #verificar N'CA-13: una solicitud pendiente de una cita futura muestra canDecide igual a reloj menor que el inicio', @ok, N'canDecide no coincide';

-- ===== Puntos de entrada con el reloj real: cita dentro de 120 dias xd
EXEC #nuevo @run, 40, 2, @doc, @e_mge, @room2, @sr, 0, @p OUTPUT, @c OUTPUT, @f OUTPUT, @i OUTPUT;
EXEC #solicitar_w N'Entrada: sin identificador de doctor da 51009', @f, N'Motivo', NULL, 51009;
EXEC #solicitar_w N'Entrada: un identificador de doctor desconocido da 51022', @f, N'Motivo', 'DOC-ZZZ-99999', 51022;
EXEC #solicitar_w N'Entrada: el identificador de una recepcionista como doctor da 51022', @f, N'Motivo', @id_rec, 51022;
EXEC #solicitar_w N'Entrada: un doctor con la cuenta inactiva da 51022', @f, N'Motivo', @id_doc3, 51022;
EXEC #solicitar_w N'Entrada: un doctor con el registro inactivo da 51022', @f, N'Motivo', @id_doc4, 51022;
EXEC #solicitar_w N'Entrada: la cita de otro doctor da 51019', @f, N'Motivo', @id_doc2, 51019;
EXEC #solicitar_w N'Entrada: el doctor solicita con el reloj real', @f, N'Cita personal', @id_doc, 0;
SET @sid = (SELECT TOP (1) requestId FROM #sol);
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #sol WHERE requestId = @sid AND folio = @f AND [state] = 'pending' AND ABS(DATEDIFF_BIG(second, requestedAt, SYSUTCDATETIME())) < 60) THEN 1 ELSE 0 END;
EXEC #verificar N'Entrada: la solicitud lleva la hora real del servidor', @ok, N'requestedAt no coincide';
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM dbo.vw_solicitudes_cancelacion_recepcion WHERE requestId = @sid AND canDecide = 1) THEN 1 ELSE 0 END;
EXEC #verificar N'Entrada: la vista de recepcion marca canDecide en 1 para una cita dentro de 120 dias', @ok, N'canDecide no es 1';
EXEC #resolver_w N'Entrada: sin identificador de recepcion da 51009', @sid, 'approve', NULL, NULL, 51009;
EXEC #resolver_w N'Entrada: una recepcionista desconocida da 51016', @sid, 'approve', NULL, 'REC-99999', 51016;
EXEC #resolver_w N'Entrada: el identificador de un doctor como recepcionista da 51016', @sid, 'approve', NULL, @id_doc, 51016;
EXEC #resolver_w N'Entrada: una recepcionista inactiva da 51016', @sid, 'approve', NULL, @id_rec_off, 51016;
EXEC #resolver_w N'Entrada: rechazar sin motivo da 51009', @sid, 'reject', NULL, @id_rec, 51009;
EXEC #resolver_w N'Entrada: recepcion aprueba con el reloj real', @sid, 'approve', NULL, @id_rec, 0;
SET @ok = CASE WHEN EXISTS (SELECT 1 FROM #dec WHERE requestId = @sid AND [state] = 'approved' AND folio = @f AND refundAmount = @precio AND refundState = 'processing')
                AND EXISTS (SELECT 1 FROM dbo.cita WHERE id_cita = @c AND id_estado_cita = 5 AND id_cuenta_cancelacion = @rec AND ABS(DATEDIFF_BIG(second, fecha_cancelacion, SYSUTCDATETIME())) < 60)
                AND (SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @c AND origen = 'doctor_cancellation') = 1 THEN 1 ELSE 0 END;
EXEC #verificar N'Entrada: la aprobacion con el reloj real cancela la cita y crea un solo reembolso', @ok, N'la aprobacion no quedo como se esperaba';

-- ===== CA-12: la fila de bitacora de la aprobacion no se puede modificar ni borrar (RN-17) xd
SET @x = 0;
BEGIN TRY
    UPDATE dbo.bitacora_estado_cita SET motivo = N'cambio' WHERE id_cita = @ca AND id_estado_cita_nuevo = 5;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-12 y RN-17: la bitacora de la aprobacion no se actualiza (51100)', @x, N'', 51100;
SET @x = 0;
BEGIN TRY
    DELETE FROM dbo.bitacora_estado_cita WHERE id_cita = @ca AND id_estado_cita_nuevo = 5;
END TRY
BEGIN CATCH
    SET @x = ERROR_NUMBER();
END CATCH;
EXEC #comparar N'CA-12 y RN-17: la bitacora de la aprobacion no se borra (51100)', @x, N'', 51100;

-- ===== CA-11: la aplicacion ejecuta los puntos de entrada y lee las vistas, pero nada interno ni nada directo xd
INSERT INTO #cfg (usuario)
SELECT TOP (1) m.name
FROM sys.database_role_members AS rm
JOIN sys.database_principals AS ro ON ro.principal_id = rm.role_principal_id AND ro.name = N'rol_portal_paciente'
JOIN sys.database_principals AS m ON m.principal_id = rm.member_principal_id AND m.type = 'S'
ORDER BY m.name;
IF EXISTS (SELECT 1 FROM #cfg WHERE usuario IS NOT NULL)
BEGIN
    SET @sql = N'EXEC dbo.usp_solicitar_cancelacion_doctor @folio = ''CIT-2027-999999'', @motivo = N''Motivo'', @identificador_doctor = ''DOC-ZZZ-99999'';';
    EXEC #como_app N'CA-11: la aplicacion ejecuta usp_solicitar_cancelacion_doctor (da 51022, no 229)', @sql, 51022;
    SET @sql = N'EXEC dbo.usp_solicitar_cancelacion_doctor @folio = ''CIT-2027-999999'', @motivo = N''Motivo'', @identificador_doctor = ''' + @id_doc + N''';';
    EXEC #como_app N'CA-11: la aplicacion ejecuta usp_solicitar_cancelacion_doctor con un doctor real (da 51019, no 229)', @sql, 51019;
    SET @sql = N'EXEC dbo.usp_resolver_solicitud_cancelacion @id_solicitud = 1, @decision = ''approve'', @motivo = NULL, @identificador_recepcion = NULL;';
    EXEC #como_app N'CA-11: la aplicacion ejecuta usp_resolver_solicitud_cancelacion (da 51009, no 229)', @sql, 51009;
    SET @sql = N'DECLARE @k int; SELECT @k = COUNT(*) FROM dbo.vw_solicitudes_cancelacion_doctor; SELECT @k = COUNT(*) FROM dbo.vw_solicitudes_cancelacion_recepcion;';
    EXEC #como_app N'CA-11: la aplicacion lee las dos vistas', @sql, 0;
    SET @sql = N'EXEC dbo.usp_solicitar_cancelacion_doctor_con_referencia @folio = ''CIT-2027-999999'', @id_cuenta_doctor = 1, @motivo = N''Motivo'', @fecha_referencia = NULL;';
    EXEC #como_app N'CA-11: la aplicacion no ejecuta usp_solicitar_cancelacion_doctor_con_referencia (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_resolver_solicitud_cancelacion_con_referencia @id_solicitud = 1, @decision = ''approve'', @motivo = NULL, @id_cuenta_recepcion = 1, @fecha_referencia = NULL;';
    EXEC #como_app N'CA-11: la aplicacion no ejecuta usp_resolver_solicitud_cancelacion_con_referencia (229)', @sql, 229;
    SET @sql = N'SELECT COUNT(*) FROM dbo.solicitud_cancelacion;';
    EXEC #como_app N'CA-11: la aplicacion no lee solicitud_cancelacion directo (229)', @sql, 229;
    SET @sql = N'INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, estado) VALUES (1, 1, N''x'', ''pending'');';
    EXEC #como_app N'CA-11: la aplicacion no inserta en solicitud_cancelacion (229)', @sql, 229;
    SET @sql = N'UPDATE dbo.solicitud_cancelacion SET estado = ''approved'' WHERE id_solicitud_cancelacion = 0;';
    EXEC #como_app N'CA-11: la aplicacion no actualiza solicitud_cancelacion (229)', @sql, 229;
    SET @sql = N'UPDATE dbo.cita SET id_estado_cita = 5 WHERE id_cita = 0;';
    EXEC #como_app N'CA-11: la aplicacion no escribe cita directo (229)', @sql, 229;
    SET @sql = N'EXEC dbo.usp_crear_reembolso @id_cita = 1, @id_pago_en_linea = 1, @porcentaje = 100, @origen = ''doctor_cancellation'', @id_caso = NULL, @tipo_creador = ''system'', @id_cuenta_creador = NULL, @ref = ''2027-01-01'';';
    EXEC #como_app N'CA-11: la aplicacion no ejecuta usp_crear_reembolso (229)', @sql, 229;
END
ELSE
    -- Sin usuario de la aplicacion las comprobaciones de permisos no corren: eso es una falla, no un caso omitido xd
    EXEC #verificar N'CA-11: hay un usuario de la aplicacion en rol_portal_paciente para comprobar los permisos', 0, N'sin usuario de la aplicacion en rol_portal_paciente; las comprobaciones de permisos no corrieron';

-- ===== Resumen: si algo fallo, termina con error para que sqlcmd -b devuelva un codigo distinto de cero xd
DECLARE @total int = (SELECT COUNT(*) FROM #res), @fallas int = (SELECT COUNT(*) FROM #res WHERE ok = 0);
IF @fallas > 0
BEGIN
    DECLARE @texto nvarchar(200) = CONCAT(@fallas, N' de ', @total, N' casos fallaron.');
    THROW 50000, @texto, 1;
END;
PRINT CONCAT(N'TOTAL ', @total, N' casos OK, 0 FALLA');
GO
