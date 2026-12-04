/*
  013_identidad_sesiones.sql xd
  Identidad, inicio de sesion y sesiones (SPEC-009, modulo M1): tabla de sesiones, procedimientos de credencial y de sesion, cambios de
  credenciales propios, estado de cuentas del personal y lecturas del paciente revisadas en SQL xd
  Se puede volver a correr: el ajuste de esquema es idempotente y todo lo demas se crea con CREATE OR ALTER xd
  Numero del archivo: 013; se construyo como 012 y se renumero al apilarlo sobre el modulo de caja, que tomo 012 xd
  Errores de negocio nuevos (bloque PROVISIONAL 51075 a 51083; el bloque definitivo lo asigna M0 o el integrador, diseno de M1 seccion 4.10):
  51075 la sesion no es valida (no existe, esta revocada o vencio), 51076 la cuenta esta inactiva, 51077 la contrasena cambio mientras se procesaba la
  solicitud, 51078 ya existe una cuenta con ese correo, 51079 la accion sobre la cuenta no esta permitida, 51080 la cuenta ya esta en ese estado,
  51081 la cuenta no existe, 51082 el paciente no pertenece a la cuenta, 51083 error de programacion (el disparador de inmutabilidad de la sesion);
  51009 y 51010 se reusan xd
  Argon2id (D-88) se calcula y se verifica en la aplicacion: ningun procedimiento calcula ni compara contrasenas, solo compara el HASH que la aplicacion
  ya verifico (compare-and-set). El token de sesion nunca llega a la base: solo su SHA-256 (binary(32)) xd
  Reglas: D-27 (identificador institucional inmutable), D-35/D-47/D-71 (quien cambia el estado de cuentas; ningun cambio de rol), D-41 (la red la revisa el
  servidor), D-51 (la aplicacion solo ejecuta procedimientos y lee vistas), D-64 (cambio de correo y contrasena del paciente), D-65 (cerrar sesion), D-87
  (los actores de demostracion terminan con el corte), D-88 (Argon2id), MED-10 (contacto del personal), RNF-04, RNF-06, RNF-11 xd
  PENDIENTE DEL DUENO: la tabla sesion_usuario espera su visto bueno frente a una columna de version de sesion en la cuenta (SPEC-009, plan tecnico);
  no se creo ningun D-* xd
  BLOQUEADO (no se construye aqui; ver SPEC-009): Q-2 (minutos de inactividad y vida maxima: los parametros existen y NULL los desactiva; limite de intentos
  desactivado), P-10 (una o varias sesiones por cuenta: se admiten varias; orden del chequeo de red; eventos de cierre o vencimiento), MED-20 (red del
  doctor), Q-6 (division de roles de base), Q-10/C-04/P-31 (registro de pacientes, que ademas esta sin dueno de modulo), Q-11 (creacion de cuentas de personal
  y primera contrasena), P-02 (cuentas de administrador), R10 (cual marca activo manda en empleado y doctor) xd
  Fuera de esta migracion, el CORTE (paso 7 del diseno): los envoltorios usp_agendar_cita, usp_cancelar_cita y usp_vista_previa_cancelacion con actor
  obligatorio y el REVOKE de vw_pacientes_demo, vw_citas_paciente y vw_reembolsos_paciente; hasta entonces las pruebas existentes siguen igual xd
  Contrato con el servidor: los procedimientos publicos se llaman FUERA de una transaccion abierta xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Lote previo (como 012): si hay correos de acceso sin normalizar, la migracion se detiene antes de cualquier cambio de esquema; sin -b los lotes
-- siguientes llegarian igual, por eso SET NOEXEC ON (revision de la PR 9) xd
-- La igualdad rellena con espacios aun en binario: DATALENGTH atrapa los espacios al final (revision de Codex de la PR 9) xd
IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario
           WHERE correo_acceso IS NOT NULL
                 AND (correo_acceso COLLATE Latin1_General_BIN2 <> LOWER(LTRIM(RTRIM(correo_acceso))) COLLATE Latin1_General_BIN2
                      OR DATALENGTH(correo_acceso) <> DATALENGTH(LTRIM(RTRIM(correo_acceso)))))
BEGIN
    RAISERROR(N'Hay correos de acceso con mayusculas o espacios en los extremos; normalicelos antes de aplicar 013_identidad_sesiones.sql (50010).', 16, 1);
    PRINT N'013 se detiene antes de cualquier cambio de esquema. xd';
    SET NOEXEC ON;
END;
GO

-- ============================================================ xd
-- Ajuste de esquema (idempotente) xd
-- ============================================================ xd

-- Una fila por sesion; la base guarda solo el hash SHA-256 del token opaco (D-51) xd
-- Regla fuera del CHECK, id_cuenta_usuario: una cuenta puede tener varias sesiones (P-10 abierta: una o varias) xd
IF OBJECT_ID(N'dbo.sesion_usuario', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.sesion_usuario
    (
        id_sesion_usuario bigint IDENTITY(1,1) NOT NULL,
        id_cuenta_usuario int NOT NULL,
        hash_token binary(32) NOT NULL,
        fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_sesion_usuario_fecha_creacion DEFAULT SYSUTCDATETIME(),
        fecha_ultima_actividad datetime2(3) NOT NULL,
        fecha_vencimiento datetime2(3) NULL,
        fecha_revocacion datetime2(3) NULL,
        motivo_revocacion varchar(24) NULL,
        ip_cliente varchar(45) NULL,
        CONSTRAINT pk_sesion_usuario PRIMARY KEY (id_sesion_usuario),
        CONSTRAINT fk_sesion_usuario_id_cuenta_usuario FOREIGN KEY (id_cuenta_usuario) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
        CONSTRAINT uq_sesion_usuario_hash_token UNIQUE (hash_token),
        CONSTRAINT ck_sesion_usuario_actividad CHECK (fecha_ultima_actividad >= fecha_creacion),
        CONSTRAINT ck_sesion_usuario_vencimiento CHECK (fecha_vencimiento IS NULL OR fecha_vencimiento > fecha_creacion),
        CONSTRAINT ck_sesion_usuario_revocacion CHECK ((fecha_revocacion IS NULL AND motivo_revocacion IS NULL) OR (fecha_revocacion IS NOT NULL AND motivo_revocacion IS NOT NULL AND fecha_revocacion >= fecha_creacion)),
        CONSTRAINT ck_sesion_usuario_motivo_valido CHECK (motivo_revocacion IS NULL OR motivo_revocacion IN ('logout', 'account_deactivated', 'password_changed', 'idle_expired', 'absolute_expired'))
    );
END;
GO
-- Revocar todas las sesiones de una cuenta sin recorrer la tabla xd
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_sesion_usuario_cuenta_vigente' AND object_id = OBJECT_ID(N'dbo.sesion_usuario'))
    CREATE NONCLUSTERED INDEX ix_sesion_usuario_cuenta_vigente ON dbo.sesion_usuario (id_cuenta_usuario) WHERE fecha_revocacion IS NULL;
GO

-- La sesion no cambia de dueno, de token, de inicio ni de IP, y una revocacion no se deshace ni se cambia (AFTER, para que OUTPUT INTO funcione) xd
CREATE OR ALTER TRIGGER dbo.trg_sesion_usuario_inmutable ON dbo.sesion_usuario
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted AS i
               JOIN deleted AS d ON d.id_sesion_usuario = i.id_sesion_usuario
               WHERE i.id_cuenta_usuario <> d.id_cuenta_usuario
                  OR i.hash_token <> d.hash_token
                  OR i.fecha_creacion <> d.fecha_creacion
                  OR ISNULL(i.ip_cliente, '') <> ISNULL(d.ip_cliente, '')
                  OR ISNULL(i.fecha_vencimiento, '19000101') <> ISNULL(d.fecha_vencimiento, '19000101')
                  OR (d.fecha_revocacion IS NOT NULL AND (i.fecha_revocacion IS NULL OR i.fecha_revocacion <> d.fecha_revocacion OR i.motivo_revocacion <> d.motivo_revocacion)))
        THROW 51083, N'La sesión no puede cambiar su dueño, su token ni su revocación.', 1;
END;
GO

-- Correo de acceso siempre en minusculas y sin espacios en los extremos. Tiene que ser binario: con la intercalacion por defecto (que no distingue
-- mayusculas) la comparacion seria siempre verdadera. Si alguna fila no cumple, la migracion se detiene antes de crear la restriccion xd
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario
           WHERE correo_acceso IS NOT NULL
                 AND (correo_acceso COLLATE Latin1_General_BIN2 <> LOWER(LTRIM(RTRIM(correo_acceso))) COLLATE Latin1_General_BIN2
                      OR DATALENGTH(correo_acceso) <> DATALENGTH(LTRIM(RTRIM(correo_acceso)))))
    THROW 50010, N'Hay correos de acceso con mayusculas o espacios en los extremos; normalicelos antes de aplicar 013_identidad_sesiones.sql.', 1;
-- Una corrida anterior pudo crear la restriccion sin DATALENGTH: se vuelve a crear con la forma completa xd
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_cuenta_usuario_correo_normalizado' AND parent_object_id = OBJECT_ID(N'dbo.cuenta_usuario')
           AND definition NOT LIKE N'%datalength%')
    ALTER TABLE dbo.cuenta_usuario DROP CONSTRAINT ck_cuenta_usuario_correo_normalizado;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_cuenta_usuario_correo_normalizado' AND parent_object_id = OBJECT_ID(N'dbo.cuenta_usuario'))
    ALTER TABLE dbo.cuenta_usuario WITH CHECK
        ADD CONSTRAINT ck_cuenta_usuario_correo_normalizado
        CHECK (correo_acceso IS NULL OR (correo_acceso COLLATE Latin1_General_BIN2 = LOWER(LTRIM(RTRIM(correo_acceso))) COLLATE Latin1_General_BIN2
                                         AND DATALENGTH(correo_acceso) = DATALENGTH(LTRIM(RTRIM(correo_acceso)))));
GO

-- Varios ciclos de baja y alta (revision de Codex de la PR 9): fecha_desactivacion y fecha_reactivacion guardan el ultimo evento de cada tipo y la
-- bitacora guarda todos, asi que una segunda baja posterior a una alta no puede exigir alta >= baja. Solo se exige que una alta tenga una baja previa xd
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_cuenta_usuario_reactivacion' AND parent_object_id = OBJECT_ID(N'dbo.cuenta_usuario')
           AND definition LIKE N'%>=%')
BEGIN
    ALTER TABLE dbo.cuenta_usuario DROP CONSTRAINT ck_cuenta_usuario_reactivacion;
    ALTER TABLE dbo.cuenta_usuario WITH CHECK ADD CONSTRAINT ck_cuenta_usuario_reactivacion CHECK (fecha_reactivacion IS NULL OR fecha_desactivacion IS NOT NULL);
END;
GO

-- Ayudante de migracion: amplia un CHECK de lista de valores POR UNION (lee lo vigente, agrega el valor, vuelve a crear con el mismo nombre y
-- verifica que no se perdio ningun valor anterior), para que ninguna migracion borre el valor de otra. Interno; no se concede a la aplicacion.
-- Se pedira a M0 como ayudante comun (diseno de M1, seccion 3.3); mientras tanto vive aqui xd
CREATE OR ALTER PROCEDURE dbo.usp_ampliar_check_evento_cuenta
    @nombre_check sysname,
    @valor varchar(40)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @def nvarchar(max), @tabla nvarchar(300), @columna sysname, @resto nvarchar(max), @i int, @j int, @sql nvarchar(max), @lista nvarchar(max);
    DECLARE @lits TABLE (v nvarchar(100) NOT NULL PRIMARY KEY);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @nombre_check IS NULL OR @valor IS NULL OR @valor LIKE N'%''%' THROW 50011, N'Parametros no validos para ampliar el CHECK.', 1;
        SELECT @def = cc.definition,
               @tabla = QUOTENAME(OBJECT_SCHEMA_NAME(cc.parent_object_id)) + N'.' + QUOTENAME(OBJECT_NAME(cc.parent_object_id))
        FROM sys.check_constraints AS cc WHERE cc.name = @nombre_check;
        IF @def IS NULL THROW 50011, N'La restriccion CHECK no existe.', 1;
        SET @i = CHARINDEX(N'[', @def);
        SET @j = CHARINDEX(N']', @def, @i + 1);
        IF @i = 0 OR @j = 0 THROW 50011, N'No se pudo leer la columna de la restriccion.', 1;
        SET @columna = SUBSTRING(@def, @i + 1, @j - @i - 1);
        -- Solo una lista de valores: quitando los literales, las comparaciones con la columna, OR, parentesis y espacios no debe quedar nada.
        -- Otra forma (por ejemplo NOT (...) OR motivo IS NOT NULL) se rechaza en lugar de reescribirla y perder su regla (revision de la PR 9) xd
        DECLARE @esqueleto nvarchar(max) = @def, @a int, @b int;
        WHILE CHARINDEX(N'''', @esqueleto) > 0
        BEGIN
            SET @a = CHARINDEX(N'''', @esqueleto);
            SET @b = CHARINDEX(N'''', @esqueleto, @a + 1);
            IF @b = 0 THROW 50011, N'Definicion con comillas sin cerrar.', 1;
            SET @esqueleto = STUFF(@esqueleto, @a, @b - @a + 1, N'');
        END;
        SET @esqueleto = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@esqueleto, N'[' + @columna + N']=', N''), N' OR ', N''), N'(', N''), N')', N''), N' ', N'');
        IF LEN(@esqueleto) > 0 THROW 50011, N'La restriccion no es una lista de valores; este ayudante no la amplia.', 1;
        -- Los literales entre comillas simples de la definicion guardada ([col]='a' OR [col]='b') xd
        SET @resto = @def;
        WHILE 1 = 1
        BEGIN
            SET @i = CHARINDEX(N'''', @resto);
            IF @i = 0 BREAK;
            SET @j = CHARINDEX(N'''', @resto, @i + 1);
            IF @j = 0 THROW 50011, N'Definicion con comillas sin cerrar.', 1;
            IF NOT EXISTS (SELECT 1 FROM @lits WHERE v = SUBSTRING(@resto, @i + 1, @j - @i - 1))
                INSERT INTO @lits (v) VALUES (SUBSTRING(@resto, @i + 1, @j - @i - 1));
            SET @resto = SUBSTRING(@resto, @j + 1, LEN(@resto));
        END;
        IF EXISTS (SELECT 1 FROM @lits WHERE v = @valor COLLATE Latin1_General_BIN2) RETURN;
        INSERT INTO @lits (v) VALUES (@valor);
        SELECT @lista = STRING_AGG(CAST(N'''' + v + N'''' AS nvarchar(max)), N', ') WITHIN GROUP (ORDER BY v) FROM @lits;
        BEGIN TRANSACTION;
        SET @sql = N'ALTER TABLE ' + @tabla + N' DROP CONSTRAINT ' + QUOTENAME(@nombre_check) + N'; '
                 + N'ALTER TABLE ' + @tabla + N' WITH CHECK ADD CONSTRAINT ' + QUOTENAME(@nombre_check) + N' CHECK (' + QUOTENAME(@columna) + N' IN (' + @lista + N'));';
        EXEC sys.sp_executesql @sql;
        -- Verificacion: la definicion nueva contiene todos los literales anteriores y el nuevo xd
        SELECT @def = cc.definition FROM sys.check_constraints AS cc WHERE cc.name = @nombre_check;
        IF EXISTS (SELECT 1 FROM @lits WHERE CHARINDEX(N'''' + v + N'''', @def) = 0)
            THROW 50011, N'La definicion nueva perdio un valor anterior.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- contact_changed (MED-10, SPEC-009/CA-16); no se agregan eventos de cierre ni de vencimiento de sesion (Q-2, P-10) xd
EXEC dbo.usp_ampliar_check_evento_cuenta @nombre_check = N'ck_bitacora_evento_cuenta_evento_valido', @valor = 'contact_changed';
GO

-- ============================================================ xd
-- Funciones xd
-- ============================================================ xd

-- Forma del acceso: 'email' si tiene arroba; 'staff' si cumple uno de los patrones de identificador institucional (ACC-10: DOC...@... es un correo); si no, NULL xd
CREATE OR ALTER FUNCTION dbo.fn_tipo_acceso (@acceso nvarchar(254))
RETURNS varchar(5)
AS
BEGIN
    IF @acceso IS NULL RETURN NULL;
    IF CHARINDEX(N'@', @acceso) > 0 RETURN 'email';
    DECLARE @x nvarchar(254) = UPPER(LTRIM(RTRIM(@acceso))) COLLATE Latin1_General_BIN2;
    IF @x LIKE N'DOC-[A-Z][A-Z][A-Z]-[0-9][0-9][0-9][0-9][0-9]' OR @x LIKE N'ADM-[0-9][0-9][0-9][0-9][0-9]'
       OR @x LIKE N'REC-[0-9][0-9][0-9][0-9][0-9]' OR @x LIKE N'CAJ-[0-9][0-9][0-9][0-9][0-9]'
        RETURN 'staff';
    RETURN NULL;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_normalizar_correo (@correo nvarchar(254))
RETURNS nvarchar(254)
AS
BEGIN
    RETURN LOWER(LTRIM(RTRIM(@correo)));
END;
GO

-- Acceso tal como se guarda en la bitacora de intentos: correo en minusculas, identificador en mayusculas xd
CREATE OR ALTER FUNCTION dbo.fn_normalizar_acceso (@acceso nvarchar(254))
RETURNS nvarchar(254)
AS
BEGIN
    RETURN CASE WHEN CHARINDEX(N'@', @acceso) > 0 THEN LOWER(LTRIM(RTRIM(@acceso))) ELSE UPPER(LTRIM(RTRIM(@acceso))) END;
END;
GO

-- Una fila si la cuenta esta activa, es de rol patient y es la cuenta del paciente o la del tutor con vinculo activo (D-67: el tutor sigue viendo
-- despues de los 18 mientras el vinculo exista). Es la funcion de revision de tutor que usan los demas modulos; un cambio de firma pasa por M1 xd
CREATE OR ALTER FUNCTION dbo.fn_cuenta_puede_ver_paciente (@id_cuenta int, @id_paciente int)
RETURNS TABLE
AS
RETURN
(
    SELECT CAST(1 AS bit) AS permitido
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE cu.id_cuenta_usuario = @id_cuenta AND cu.activo = 1 AND r.codigo = 'patient'
      AND (EXISTS (SELECT 1 FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente AND p.id_cuenta_usuario = cu.id_cuenta_usuario)
           OR EXISTS (SELECT 1
                      FROM dbo.paciente_tutor AS pt
                      JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                      WHERE pt.id_paciente = @id_paciente AND pt.activo = 1 AND t.id_cuenta_usuario = cu.id_cuenta_usuario))
);
GO

-- Intentos fallidos consecutivos de un valor de acceso (SPEC-009/CA-18; D-103): los de la ventana que siguen al ultimo inicio de sesion correcto de la cuenta
-- que ese acceso resuelve; un acceso desconocido cuenta todos los de la ventana. @ip_cliente nulo significa cualquier IP (el bloqueo es por acceso, no por IP) xd
CREATE OR ALTER FUNCTION dbo.fn_intentos_fallidos_recientes (@acceso nvarchar(254), @ip_cliente varchar(45), @desde datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT COUNT(*) AS failedCount
    FROM dbo.bitacora_evento_cuenta AS b
    WHERE b.tipo_evento = 'login_failed'
      AND b.acceso_intentado = dbo.fn_normalizar_acceso(@acceso)
      AND (@ip_cliente IS NULL OR b.ip_cliente = @ip_cliente)
      AND b.fecha_registro >= @desde
      AND NOT EXISTS (SELECT 1
                      FROM dbo.bitacora_evento_cuenta AS s
                      WHERE s.tipo_evento = 'login_succeeded'
                        AND s.id_bitacora_evento_cuenta > b.id_bitacora_evento_cuenta
                        AND s.id_cuenta_usuario = (SELECT TOP (1) cu.id_cuenta_usuario
                                                   FROM dbo.cuenta_usuario AS cu
                                                   WHERE cu.correo_acceso = dbo.fn_normalizar_correo(@acceso)
                                                      OR cu.identificador_institucional = UPPER(LTRIM(RTRIM(@acceso)))))
);
GO

-- Bloqueo de un valor de acceso (D-103): la racha son los fallos posteriores al ultimo inicio correcto de la cuenta que el acceso resuelve (sin limite
-- de tiempo; un acceso desconocido cuenta todos sus fallos), de cualquier IP. Cada fallo numero multiplo de @max_intentos (el 5.o, 10.o...) dispara un
-- bloqueo de @minutos_bloqueo desde ese fallo; no hay fallos durante un bloqueo porque la aplicacion rechaza antes de verificar la contrasena, asi que
-- el siguiente ciclo de @max_intentos empieza al vencer. bloqueadoHasta es nulo si el ultimo disparo no existe; compararlo con la hora actual xd
CREATE OR ALTER FUNCTION dbo.fn_bloqueo_acceso (@acceso nvarchar(254), @max_intentos int, @minutos_bloqueo int)
RETURNS TABLE
AS
RETURN
(
    WITH racha AS
    (
        SELECT b.fecha_registro AS fecha, ROW_NUMBER() OVER (ORDER BY b.id_bitacora_evento_cuenta) AS n
        FROM dbo.bitacora_evento_cuenta AS b
        WHERE b.tipo_evento = 'login_failed'
          AND b.acceso_intentado = dbo.fn_normalizar_acceso(@acceso)
          AND NOT EXISTS (SELECT 1
                          FROM dbo.bitacora_evento_cuenta AS s
                          WHERE s.tipo_evento = 'login_succeeded'
                            AND s.id_bitacora_evento_cuenta > b.id_bitacora_evento_cuenta
                            AND s.id_cuenta_usuario = (SELECT TOP (1) cu.id_cuenta_usuario
                                                       FROM dbo.cuenta_usuario AS cu
                                                       WHERE cu.correo_acceso = dbo.fn_normalizar_correo(@acceso)
                                                          OR cu.identificador_institucional = UPPER(LTRIM(RTRIM(@acceso)))))
    ), total AS (SELECT COUNT(*) AS n FROM racha)
    SELECT t.n AS failedCount,
           CASE WHEN t.n >= @max_intentos
                THEN DATEADD(minute, @minutos_bloqueo, (SELECT r.fecha FROM racha AS r WHERE r.n = (t.n / @max_intentos) * @max_intentos))
           END AS bloqueadoHasta
    FROM total AS t
);
GO

-- ============================================================ xd
-- Credencial y sesion xd
-- ============================================================ xd

-- Unica lectura de un hash por acceso (CA-19). Devuelve la cuenta aunque este inactiva: la aplicacion verifica primero el hash y solo despues
-- revela el estado (RNF-11). Sin candados ni eventos. Un acceso mal formado no devuelve filas xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_credencial
    @acceso nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    IF @acceso IS NULL OR LEN(LTRIM(RTRIM(@acceso))) = 0 THROW 51009, N'Falta el acceso.', 1;
    -- Parametro ancho: un acceso mas largo que cualquier correo o identificador no se trunca ni coincide; sigue el camino de cuenta desconocida (CA-02) xd
    IF LEN(LTRIM(RTRIM(@acceso))) > 254
    BEGIN
        SELECT cu.id_cuenta_usuario AS accountId, r.codigo AS role, cu.hash_contrasena AS passwordHash, cu.activo AS isActive
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE 1 = 0;
        RETURN;
    END;
    DECLARE @tipo varchar(5) = dbo.fn_tipo_acceso(@acceso);
    SELECT cu.id_cuenta_usuario AS accountId, r.codigo AS role, cu.hash_contrasena AS passwordHash, cu.activo AS isActive
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE (@tipo = 'email' AND cu.correo_acceso = dbo.fn_normalizar_correo(@acceso))
       OR (@tipo = 'staff' AND cu.identificador_institucional = UPPER(LTRIM(RTRIM(@acceso))));
END;
GO

-- Intento fallido: con la llave de la cuenta si hubo coincidencia, nulo si no; el acceso va siempre normalizado (CA-18 cuenta por valor de acceso) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_intento_fallido
    @id_cuenta int,
    @acceso nvarchar(4000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @acceso IS NULL OR LEN(LTRIM(RTRIM(@acceso))) = 0 THROW 51009, N'Falta el acceso.', 1;
    INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, acceso_intentado, tipo_actor, id_cuenta_actor, ip_cliente)
    -- La bitacora guarda a lo mas 254 caracteres del acceso normalizado; el conteo de intentos recorta igual, asi que coinciden xd
    VALUES (@id_cuenta, 'login_failed', LEFT(CASE WHEN CHARINDEX(N'@', @acceso) > 0 THEN LOWER(LTRIM(RTRIM(@acceso))) ELSE UPPER(LTRIM(RTRIM(@acceso))) END, 254), 'system', NULL, @ip_cliente);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_contar_intentos_fallidos_con_referencia
    @acceso nvarchar(4000),
    @ip_cliente varchar(45) = NULL,
    @ventana_minutos int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @acceso IS NULL OR @ventana_minutos IS NULL OR @ventana_minutos < 1 OR @ventana_minutos > 1440 THROW 51009, N'Acceso o ventana no válidos.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    SET @acceso = LEFT(CASE WHEN CHARINDEX(N'@', @acceso) > 0 THEN LOWER(LTRIM(RTRIM(@acceso))) ELSE UPPER(LTRIM(RTRIM(@acceso))) END, 254);
    SELECT f.failedCount FROM dbo.fn_intentos_fallidos_recientes(@acceso, @ip_cliente, DATEADD(minute, -@ventana_minutos, @ref)) AS f;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_contar_intentos_fallidos
    @acceso nvarchar(4000),
    @ip_cliente varchar(45) = NULL,
    @ventana_minutos int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_contar_intentos_fallidos_con_referencia @acceso = @acceso, @ip_cliente = @ip_cliente, @ventana_minutos = @ventana_minutos, @fecha_referencia = NULL;
END;
GO

-- Milisegundos que le faltan al bloqueo del acceso (0 si no esta bloqueado) y los fallos de la racha (D-103) xd
CREATE OR ALTER PROCEDURE dbo.usp_consultar_bloqueo_acceso_con_referencia
    @acceso nvarchar(4000),
    @max_intentos int,
    @minutos_bloqueo int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @acceso IS NULL OR @max_intentos IS NULL OR @max_intentos < 1 OR @max_intentos > 1000 OR @minutos_bloqueo IS NULL OR @minutos_bloqueo < 1 OR @minutos_bloqueo > 1440
        THROW 51009, N'Acceso o parámetros del bloqueo no válidos.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    SET @acceso = LEFT(CASE WHEN CHARINDEX(N'@', @acceso) > 0 THEN LOWER(LTRIM(RTRIM(@acceso))) ELSE UPPER(LTRIM(RTRIM(@acceso))) END, 254);
    SELECT f.failedCount,
           CASE WHEN f.bloqueadoHasta > @ref THEN DATEDIFF(millisecond, @ref, f.bloqueadoHasta) ELSE 0 END AS lockRemainingMs
    FROM dbo.fn_bloqueo_acceso(@acceso, @max_intentos, @minutos_bloqueo) AS f;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_consultar_bloqueo_acceso
    @acceso nvarchar(4000),
    @max_intentos int,
    @minutos_bloqueo int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_consultar_bloqueo_acceso_con_referencia @acceso = @acceso, @max_intentos = @max_intentos, @minutos_bloqueo = @minutos_bloqueo, @fecha_referencia = NULL;
END;
GO

-- Clave del candado en proceso del inicio de sesion (D-103): CHECKSUM del acceso normalizado con la intercalacion de la base, que tambien iguala
-- variantes de ancho, ligaduras y algunos caracteres ignorables; dos escrituras que la bitacora y la busqueda de cuenta tratan como iguales dan la
-- misma clave (una colision solo serializa dos valores distintos). Se calcula para todo valor, exista o no la cuenta xd
CREATE OR ALTER PROCEDURE dbo.usp_clave_candado_acceso
    @acceso nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    IF @acceso IS NULL OR LEN(LTRIM(RTRIM(@acceso))) = 0 THROW 51009, N'Falta el acceso.', 1;
    DECLARE @normal nvarchar(254) = dbo.fn_normalizar_acceso(LEFT(CASE WHEN CHARINDEX(N'@', @acceso) > 0 THEN LOWER(LTRIM(RTRIM(@acceso))) ELSE UPPER(LTRIM(RTRIM(@acceso))) END, 254));
    SELECT CHECKSUM(@normal) AS lockKey;
END;
GO

-- Actor de una sesion: conjunto 1 con la cuenta y su identidad; conjunto 2 con los pacientes que la cuenta puede ver (el propio y los menores con
-- vinculo activo de tutor). Interno; no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_leer_actor_sesion
    @id_cuenta int,
    @id_sesion bigint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT @id_sesion AS sessionId,
           cu.id_cuenta_usuario AS accountId,
           r.codigo AS role,
           cu.identificador_institucional AS identifier,
           COALESCE(CASE WHEN d.id_doctor IS NOT NULL THEN dbo.fn_nombre_doctor(d.id_doctor) END,
                    e.nombre + N' ' + e.apellido_paterno,
                    p.nombre + N' ' + p.apellido_paterno,
                    t.nombre + N' ' + t.apellido_paterno,
                    r.nombre) AS displayName,
           p.id_paciente AS patientId,
           e.id_empleado AS employeeId,
           d.id_doctor AS doctorId
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    LEFT JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
    LEFT JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    LEFT JOIN dbo.paciente AS p ON p.id_cuenta_usuario = cu.id_cuenta_usuario
    LEFT JOIN dbo.tutor AS t ON t.id_cuenta_usuario = cu.id_cuenta_usuario
    WHERE cu.id_cuenta_usuario = @id_cuenta;

    DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
    SELECT x.patientId, x.name, x.birthDate, x.isOwn, x.isMinor
    FROM (
        SELECT p.id_paciente AS patientId,
               p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS name,
               CONVERT(char(10), p.fecha_nacimiento, 23) AS birthDate,
               CAST(1 AS bit) AS isOwn,
               CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor
        FROM dbo.paciente AS p
        WHERE p.id_cuenta_usuario = @id_cuenta
        UNION ALL
        SELECT p.id_paciente,
               p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''),
               CONVERT(char(10), p.fecha_nacimiento, 23),
               CAST(0 AS bit),
               CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END AS bit)
        FROM dbo.paciente_tutor AS pt
        JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
        JOIN dbo.paciente AS p ON p.id_paciente = pt.id_paciente
        WHERE pt.activo = 1 AND t.id_cuenta_usuario = @id_cuenta
    ) AS x
    ORDER BY x.isOwn DESC, x.patientId;
END;
GO

-- Resuelve una sesion sin tocar nada: la cuenta, su rol y la sesion; 51075 si no existe, esta revocada, vencio por vida maxima o la cuenta esta inactiva.
-- Interno; los procedimientos publicos con token lo usan para obtener el actor xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_sesion
    @hash_token binary(32),
    @fecha_referencia datetime2(3),
    @id_cuenta int OUTPUT,
    @rol varchar(20) OUTPUT,
    @id_sesion bigint = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @hash_token IS NULL OR DATALENGTH(@hash_token) <> 32 THROW 51009, N'Token de sesión no válido.', 1;
    SELECT @id_cuenta = NULL, @rol = NULL, @id_sesion = NULL;
    SELECT @id_sesion = s.id_sesion_usuario, @id_cuenta = cu.id_cuenta_usuario, @rol = r.codigo
    FROM dbo.sesion_usuario AS s
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE s.hash_token = @hash_token AND s.fecha_revocacion IS NULL AND cu.activo = 1
      AND (s.fecha_vencimiento IS NULL OR s.fecha_vencimiento > ISNULL(@fecha_referencia, SYSUTCDATETIME()));
    IF @id_sesion IS NULL THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
END;
GO

-- Revoca todas las sesiones vigentes de una cuenta (salvo, si se indica, una); interno, lo llaman la baja de cuentas y el cambio de contrasena.
-- Devuelve el numero de sesiones revocadas por @revocadas xd
CREATE OR ALTER PROCEDURE dbo.usp_revocar_sesiones_cuenta
    @id_cuenta int,
    @motivo varchar(24),
    @fecha_referencia datetime2(3),
    @excepto_sesion bigint = NULL,
    @revocadas int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta IS NULL OR @motivo IS NULL THROW 51009, N'Faltan la cuenta o el motivo.', 1;
    UPDATE dbo.sesion_usuario
    SET fecha_revocacion = CASE WHEN @fecha_referencia < fecha_creacion THEN fecha_creacion ELSE @fecha_referencia END, motivo_revocacion = @motivo
    WHERE id_cuenta_usuario = @id_cuenta AND fecha_revocacion IS NULL AND (@excepto_sesion IS NULL OR id_sesion_usuario <> @excepto_sesion);
    SET @revocadas = @@ROWCOUNT;
END;
GO

-- Inicio de sesion: la aplicacion ya verifico la contrasena (D-88) y manda el hash verificado; aqui se hace compare-and-set bajo candado de la cuenta.
-- La verificacion de la red del personal la hace la aplicacion antes de llamar. @minutos_vida_maxima NULL = sin limite absoluto (Q-2). @hash_nuevo es el
-- rehash por parametros nuevos de Argon2id. Varias sesiones por cuenta (P-10: "una sola" seria una rama aqui y un caso de prueba) xd
CREATE OR ALTER PROCEDURE dbo.usp_iniciar_sesion_con_referencia
    @id_cuenta int,
    @hash_verificado varchar(8000),
    @hash_token binary(32),
    @ip_cliente varchar(45) = NULL,
    @minutos_vida_maxima int = NULL,
    @hash_nuevo varchar(8000) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @numero int, @ref datetime2(3), @hash_guardado varchar(255), @activo bit, @rol varchar(20), @id_sesion bigint;
    -- Parametros anchos: ningun hash se trunca antes de validarse; el verificado debe ser Argon2id, asi un marcador de semilla nunca abre sesion (D-88) xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @id_cuenta IS NULL OR @hash_verificado IS NULL OR @hash_verificado NOT LIKE '$argon2id$%' OR LEN(@hash_verificado) > 255
           OR @hash_token IS NULL OR DATALENGTH(@hash_token) <> 32
           OR LEN(@hash_nuevo) > 255
           OR (@minutos_vida_maxima IS NOT NULL AND @minutos_vida_maxima < 1)
           OR (@hash_nuevo IS NOT NULL AND @hash_nuevo NOT LIKE '$argon2id$%')
            THROW 51009, N'Datos de inicio de sesión no válidos.', 1;
        BEGIN TRANSACTION;
        -- Primero la fila de la cuenta: inicio, cambio de contrasena, cambio de correo y baja se serializan entre si xd
        SELECT @hash_guardado = cu.hash_contrasena, @activo = cu.activo, @rol = r.codigo
        FROM dbo.cuenta_usuario AS cu WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta;
        IF @rol IS NULL THROW 51009, N'La cuenta no existe.', 1;
        IF @activo = 0 THROW 51076, N'La cuenta está inactiva.', 1;
        IF @hash_guardado IS NULL OR @hash_guardado COLLATE Latin1_General_BIN2 <> @hash_verificado COLLATE Latin1_General_BIN2
            THROW 51077, N'La contraseña cambió mientras se procesaba la solicitud. Intente de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        IF @hash_nuevo IS NOT NULL
            UPDATE dbo.cuenta_usuario SET hash_contrasena = @hash_nuevo WHERE id_cuenta_usuario = @id_cuenta;
        INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
        VALUES (@id_cuenta, @hash_token, @ref, @ref, CASE WHEN @minutos_vida_maxima IS NULL THEN NULL ELSE DATEADD(minute, @minutos_vida_maxima, @ref) END, @ip_cliente);
        SET @id_sesion = SCOPE_IDENTITY();
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, 'login_succeeded', @rol, @id_cuenta, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        EXEC dbo.usp_leer_actor_sesion @id_cuenta = @id_cuenta, @id_sesion = @id_sesion;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) THROW 51009, N'Datos de inicio de sesión no válidos.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_iniciar_sesion
    @id_cuenta int,
    @hash_verificado varchar(8000),
    @hash_token binary(32),
    @ip_cliente varchar(45) = NULL,
    @minutos_vida_maxima int = NULL,
    @hash_nuevo varchar(8000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = @id_cuenta, @hash_verificado = @hash_verificado, @hash_token = @hash_token,
        @ip_cliente = @ip_cliente, @minutos_vida_maxima = @minutos_vida_maxima, @hash_nuevo = @hash_nuevo, @fecha_referencia = NULL;
END;
GO

-- Valida la sesion de una peticion: lectura sin candados; si venció o la cuenta esta inactiva, la revoca (UPDATE de un renglon) y da 51075; si no, refresca
-- la ultima actividad con UPDATE condicionado a que siga vigente, asi una baja que se cuele entre los dos pasos hace que el UPDATE no afecte filas y la
-- sesion se rechace. @minutos_inactividad NULL desactiva el vencimiento por inactividad (Q-2) xd
CREATE OR ALTER PROCEDURE dbo.usp_validar_sesion_con_referencia
    @hash_token binary(32),
    @minutos_inactividad int = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    DECLARE @id_sesion bigint, @id_cuenta int, @revocada datetime2(3), @ultima datetime2(3), @vence datetime2(3), @activa bit, @motivo varchar(24);
    IF @hash_token IS NULL OR DATALENGTH(@hash_token) <> 32 OR (@minutos_inactividad IS NOT NULL AND @minutos_inactividad < 1)
        THROW 51009, N'Token de sesión no válido.', 1;
    SELECT @id_sesion = s.id_sesion_usuario, @id_cuenta = s.id_cuenta_usuario, @revocada = s.fecha_revocacion,
           @ultima = s.fecha_ultima_actividad, @vence = s.fecha_vencimiento, @activa = cu.activo
    FROM dbo.sesion_usuario AS s
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
    WHERE s.hash_token = @hash_token;
    IF @id_sesion IS NULL OR @revocada IS NOT NULL THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
    SET @motivo = CASE WHEN @activa = 0 THEN 'account_deactivated'
                       WHEN @vence IS NOT NULL AND @vence <= @ref THEN 'absolute_expired'
                       WHEN @minutos_inactividad IS NOT NULL AND @ultima < DATEADD(minute, -@minutos_inactividad, @ref) THEN 'idle_expired' END;
    IF @motivo IS NOT NULL
    BEGIN
        UPDATE dbo.sesion_usuario SET fecha_revocacion = CASE WHEN @ref < fecha_creacion THEN fecha_creacion ELSE @ref END, motivo_revocacion = @motivo
        WHERE id_sesion_usuario = @id_sesion AND fecha_revocacion IS NULL;
        THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
    END;
    DECLARE @t TABLE (id bigint NOT NULL);
    UPDATE dbo.sesion_usuario
    SET fecha_ultima_actividad = CASE WHEN @ref > fecha_ultima_actividad THEN @ref ELSE fecha_ultima_actividad END
    OUTPUT inserted.id_sesion_usuario INTO @t (id)
    WHERE id_sesion_usuario = @id_sesion AND fecha_revocacion IS NULL;
    IF NOT EXISTS (SELECT 1 FROM @t) THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
    EXEC dbo.usp_leer_actor_sesion @id_cuenta = @id_cuenta, @id_sesion = @id_sesion;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_validar_sesion
    @hash_token binary(32),
    @minutos_inactividad int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_validar_sesion_con_referencia @hash_token = @hash_token, @minutos_inactividad = @minutos_inactividad, @fecha_referencia = NULL;
END;
GO

-- Cerrar sesion (D-65): revoca solo esa sesion; idempotente (ended = 0 si ya estaba cerrada o no existia); no toca nada mas y no escribe evento (Q-2, P-10) xd
CREATE OR ALTER PROCEDURE dbo.usp_cerrar_sesion_con_referencia
    @hash_token binary(32),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @hash_token IS NULL OR DATALENGTH(@hash_token) <> 32 THROW 51009, N'Token de sesión no válido.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    UPDATE dbo.sesion_usuario
    SET fecha_revocacion = CASE WHEN @ref < fecha_creacion THEN fecha_creacion ELSE @ref END, motivo_revocacion = 'logout'
    WHERE hash_token = @hash_token AND fecha_revocacion IS NULL;
    SELECT CAST(CASE WHEN @@ROWCOUNT > 0 THEN 1 ELSE 0 END AS bit) AS ended;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_cerrar_sesion
    @hash_token binary(32)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cerrar_sesion_con_referencia @hash_token = @hash_token, @fecha_referencia = NULL;
END;
GO

-- Hash actual de la cuenta de una sesion vigente, para que la aplicacion verifique la contrasena actual antes de un cambio (CA-14) xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_credencial_sesion
    @hash_token binary(32)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_cuenta int, @rol varchar(20);
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = NULL, @id_cuenta = @id_cuenta OUTPUT, @rol = @rol OUTPUT;
    SELECT cu.id_cuenta_usuario AS accountId, cu.hash_contrasena AS passwordHash FROM dbo.cuenta_usuario AS cu WHERE cu.id_cuenta_usuario = @id_cuenta;
END;
GO

-- ============================================================ xd
-- Cambios de credenciales propios xd
-- ============================================================ xd

-- Contrasena propia (D-64, MED-10, CA-14, CA-17): la aplicacion verifico la actual y manda el hash que verifico; aqui se compara bajo candado de la cuenta
-- (compare-and-set: 51077 si cambio). El hash nuevo debe ser Argon2id. Por omision revoca las otras sesiones (SPEC-009: el dueno puede declinarlo).
-- No depende del rol; la ruta lo abre a paciente y doctor xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_contrasena_propia_con_referencia
    @hash_token binary(32),
    @hash_actual_verificado varchar(8000),
    @hash_nuevo varchar(8000),
    @revocar_otras bit = 1,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_cuenta int, @rol varchar(20), @id_sesion bigint, @hash_guardado varchar(255);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @hash_actual_verificado IS NULL OR @hash_nuevo IS NULL OR @hash_nuevo NOT LIKE '$argon2id$%' OR LEN(@hash_nuevo) > 255 OR @revocar_otras IS NULL
            THROW 51009, N'Datos de cambio de contraseña no válidos.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_cuenta OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        BEGIN TRANSACTION;
        SELECT @hash_guardado = hash_contrasena FROM dbo.cuenta_usuario WITH (UPDLOCK, HOLDLOCK) WHERE id_cuenta_usuario = @id_cuenta;
        -- La sesion pudo cerrarse entre la resolucion y el candado xd
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_sesion_usuario = @id_sesion AND fecha_revocacion IS NULL)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        IF @hash_guardado IS NULL OR @hash_guardado COLLATE Latin1_General_BIN2 <> @hash_actual_verificado COLLATE Latin1_General_BIN2
            THROW 51077, N'La contraseña cambió mientras se procesaba la solicitud. Intente de nuevo.', 1;
        UPDATE dbo.cuenta_usuario SET hash_contrasena = @hash_nuevo WHERE id_cuenta_usuario = @id_cuenta;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, tipo_actor, id_cuenta_actor, fecha_registro)
        VALUES (@id_cuenta, 'password_changed', @rol, @id_cuenta, @ref);
        IF @revocar_otras = 1
            EXEC dbo.usp_revocar_sesiones_cuenta @id_cuenta = @id_cuenta, @motivo = 'password_changed', @fecha_referencia = @ref, @excepto_sesion = @id_sesion;
        SELECT @ref AS changedAt;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_contrasena_propia
    @hash_token binary(32),
    @hash_actual_verificado varchar(8000),
    @hash_nuevo varchar(8000),
    @revocar_otras bit = 1
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @hash_token, @hash_actual_verificado = @hash_actual_verificado,
        @hash_nuevo = @hash_nuevo, @revocar_otras = @revocar_otras, @fecha_referencia = NULL;
END;
GO

-- Correo de acceso propio (D-64, CA-15): solo rol patient. Candado correo_<SHA-256 hex del correo> y luego la fila de la cuenta (orden de candados del diseno,
-- seccion 4.2: nombre publicado como interfaz para quien cree o ligue una cuenta de paciente). Un correo ya usado da 51078; el mismo correo es exito sin cambio xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_correo_acceso_propio_con_referencia
    @hash_token binary(32),
    @hash_actual_verificado varchar(8000),
    @correo_nuevo nvarchar(4000),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_cuenta int, @rol varchar(20), @id_sesion bigint, @hash_guardado varchar(255), @actual nvarchar(254), @correo nvarchar(4000);
    DECLARE @rc int, @recurso nvarchar(255), @numero int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        -- Se normaliza sobre el parametro ancho (fn_normalizar_correo recibe 254 y truncaria); blancos y caracteres de control se rechazan en binario xd
        SET @correo = LOWER(LTRIM(RTRIM(@correo_nuevo)));
        IF @hash_actual_verificado IS NULL OR @correo IS NULL OR LEN(@correo) = 0 OR LEN(@correo) > 254 OR @correo COLLATE Latin1_General_BIN2 LIKE N'%[' + NCHAR(1) + N'-' + NCHAR(32) + NCHAR(127) + NCHAR(160) + NCHAR(8203) + NCHAR(65279) + N']%'
           OR LEN(@correo) - LEN(REPLACE(@correo, N'@', N'')) <> 1 OR @correo NOT LIKE N'_%@_%._%'
            THROW 51009, N'El correo no es válido.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_cuenta OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'patient' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        BEGIN TRANSACTION;
        SET @recurso = N'correo_' + CONVERT(nvarchar(64), HASHBYTES('SHA2_256', @correo), 2);
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SELECT @hash_guardado = hash_contrasena, @actual = correo_acceso FROM dbo.cuenta_usuario WITH (UPDLOCK, HOLDLOCK) WHERE id_cuenta_usuario = @id_cuenta;
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE id_sesion_usuario = @id_sesion AND fecha_revocacion IS NULL)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        IF @hash_guardado IS NULL OR @hash_guardado COLLATE Latin1_General_BIN2 <> @hash_actual_verificado COLLATE Latin1_General_BIN2
            THROW 51077, N'La contraseña cambió mientras se procesaba la solicitud. Intente de nuevo.', 1;
        IF @actual IS NULL OR @actual COLLATE Latin1_General_BIN2 <> @correo COLLATE Latin1_General_BIN2
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @correo AND id_cuenta_usuario <> @id_cuenta)
                THROW 51078, N'Ya existe una cuenta con este correo.', 1;
            UPDATE dbo.cuenta_usuario SET correo_acceso = @correo WHERE id_cuenta_usuario = @id_cuenta;
            INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, tipo_actor, id_cuenta_actor, fecha_registro)
            VALUES (@id_cuenta, 'login_email_changed', @rol, @id_cuenta, @ref);
        END;
        SELECT @correo AS loginEmail, @ref AS changedAt;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_correo_acceso_propio
    @hash_token binary(32),
    @hash_actual_verificado varchar(8000),
    @correo_nuevo nvarchar(4000)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_correo_acceso_propio_con_referencia @hash_token = @hash_token, @hash_actual_verificado = @hash_actual_verificado,
        @correo_nuevo = @correo_nuevo, @fecha_referencia = NULL;
END;
GO

-- Contacto propio del personal (MED-10, CA-16): solo correo de contacto y telefono del registro de empleado; por construccion no toca identificador,
-- nombre, especialidad ni rol (RN-43, D-71). NULL borra el dato xd
CREATE OR ALTER PROCEDURE dbo.usp_actualizar_contacto_propio_personal_con_referencia
    @hash_token binary(32),
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(8000) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_cuenta int, @rol varchar(20), @id_sesion bigint, @id_empleado int, @correo nvarchar(4000);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @correo = NULLIF(LTRIM(RTRIM(@correo_contacto)), N'');
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        -- Parametros anchos: nada se trunca antes de validarse (revision de la PR 9) xd
        IF @correo IS NOT NULL AND (LEN(@correo) > 254 OR @correo COLLATE Latin1_General_BIN2 LIKE N'%[' + NCHAR(1) + N'-' + NCHAR(32) + NCHAR(127) + NCHAR(160) + NCHAR(8203) + NCHAR(65279) + N']%' OR LEN(@correo) - LEN(REPLACE(@correo, N'@', N'')) <> 1 OR @correo NOT LIKE N'_%@_%._%')
            THROW 51009, N'El correo de contacto no es válido.', 1;
        IF @telefono IS NOT NULL AND (LEN(@telefono) > 20 OR PATINDEX('%[^0-9 +-]%', @telefono) > 0)
            THROW 51009, N'El teléfono no es válido.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_cuenta OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        BEGIN TRANSACTION;
        SELECT @id_empleado = e.id_empleado FROM dbo.empleado AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_cuenta_usuario = @id_cuenta;
        IF @id_empleado IS NULL THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        UPDATE dbo.empleado SET correo_contacto = @correo, telefono = @telefono WHERE id_empleado = @id_empleado;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, tipo_actor, id_cuenta_actor, fecha_registro)
        VALUES (@id_cuenta, @id_empleado, 'contact_changed', @rol, @id_cuenta, @ref);
        SELECT @correo AS contactEmail, @telefono AS phone;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_actualizar_contacto_propio_personal
    @hash_token binary(32),
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(8000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_actualizar_contacto_propio_personal_con_referencia @hash_token = @hash_token, @correo_contacto = @correo_contacto, @telefono = @telefono, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Estado de cuentas (D-35, D-47; un solo escritor, propuesta del diseno de M1) xd
-- ============================================================ xd

-- Interno, sin concesion. Matriz: el administrador solo sobre cuentas de recepcion (D-47); recepcion sobre doctor, cajero y paciente (D-35); una cuenta de
-- administrador nunca es destino (P-02); cualquier otra combinacion es "destino no permitido" (D-71: nunca cambia el rol). Al desactivar revoca todas las
-- sesiones en la misma transaccion. @sincronizar_empleado = 1 pone el mismo valor en empleado.activo y doctor.activo: PROVISIONAL (R10, el dueno no ha
-- decidido cual marca manda; hoy la agenda exige las dos). Devuelve por parametros, no por conjunto de resultados xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_cuenta_interno
    @id_cuenta_objetivo int,
    @activar bit,
    @motivo nvarchar(4000),
    @id_cuenta_actor int,
    @ip_cliente varchar(45) = NULL,
    @sincronizar_empleado bit = 0,
    @fecha_referencia datetime2(3) = NULL,
    @r_activo bit = NULL OUTPUT,
    @r_cambiado datetime2(3) = NULL OUTPUT,
    @r_revocadas int = NULL OUTPUT,
    @r_id_empleado int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @rol_actor varchar(20), @activo_actor bit, @rol_objetivo varchar(20), @activo_objetivo bit, @permitido bit = 0;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @id_cuenta_objetivo IS NULL OR @activar IS NULL OR @id_cuenta_actor IS NULL OR @sincronizar_empleado IS NULL THROW 51009, N'Datos de estado de cuenta no válidos.', 1;
        SET @motivo = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@motivo, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')));
        IF @motivo IS NULL OR LEN(@motivo) = 0 OR LEN(@motivo) > 300 THROW 51009, N'El motivo es obligatorio y no puede pasar de 300 caracteres.', 1;
        BEGIN TRANSACTION;
        SELECT @rol_objetivo = r.codigo, @activo_objetivo = cu.activo
        FROM dbo.cuenta_usuario AS cu WITH (UPDLOCK, HOLDLOCK) JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_objetivo;
        IF @rol_objetivo IS NULL THROW 51081, N'La cuenta no existe.', 1;
        SELECT @rol_actor = r.codigo, @activo_actor = cu.activo
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_actor;
        IF @rol_actor IS NULL OR @activo_actor = 0 THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        IF @rol_actor = 'administrator' AND @rol_objetivo = 'receptionist' SET @permitido = 1;
        IF @rol_actor = 'receptionist' AND @rol_objetivo IN ('doctor', 'cashier', 'patient') SET @permitido = 1;
        IF @permitido = 0 THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        IF @activo_objetivo = @activar THROW 51080, N'La cuenta ya está en ese estado.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SELECT @r_id_empleado = e.id_empleado FROM dbo.empleado AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_cuenta_usuario = @id_cuenta_objetivo;
        IF @activar = 1
            UPDATE dbo.cuenta_usuario SET activo = 1, fecha_reactivacion = @ref WHERE id_cuenta_usuario = @id_cuenta_objetivo;
        ELSE
            UPDATE dbo.cuenta_usuario SET activo = 0, fecha_desactivacion = @ref WHERE id_cuenta_usuario = @id_cuenta_objetivo;
        IF @sincronizar_empleado = 1 AND @r_id_empleado IS NOT NULL
        BEGIN
            UPDATE dbo.empleado SET activo = @activar WHERE id_empleado = @r_id_empleado;
            UPDATE dbo.doctor SET activo = @activar WHERE id_doctor = @r_id_empleado;
        END;
        SET @r_revocadas = 0;
        IF @activar = 0
            EXEC dbo.usp_revocar_sesiones_cuenta @id_cuenta = @id_cuenta_objetivo, @motivo = 'account_deactivated', @fecha_referencia = @ref, @revocadas = @r_revocadas OUTPUT;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
        VALUES (@id_cuenta_objetivo, @r_id_empleado, CASE WHEN @activar = 1 THEN 'reactivated' ELSE 'deactivated' END, @rol_actor, @id_cuenta_actor, @ip_cliente, @motivo, @ref);
        SET @r_activo = @activar;
        SET @r_cambiado = @ref;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- El administrador desactiva o reactiva cuentas de recepcion (D-47, UI-A02). El actor sale de la sesion; la recepcionista no tiene bloqueos de agenda,
-- asi que no sincroniza empleado (R10 abierta) xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia
    @hash_token binary(32),
    @id_cuenta_objetivo int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_actor int, @rol varchar(20);
    DECLARE @activo bit, @cambiado datetime2(3), @revocadas int, @id_empleado int;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'administrator' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    EXEC dbo.usp_cambiar_estado_cuenta_interno @id_cuenta_objetivo = @id_cuenta_objetivo, @activar = @activar, @motivo = @motivo, @id_cuenta_actor = @id_actor,
        @ip_cliente = @ip_cliente, @sincronizar_empleado = 0, @fecha_referencia = @ref,
        @r_activo = @activo OUTPUT, @r_cambiado = @cambiado OUTPUT, @r_revocadas = @revocadas OUTPUT, @r_id_empleado = @id_empleado OUTPUT;
    SELECT @id_cuenta_objetivo AS accountId, @activo AS isActive, @cambiado AS changedAt, @revocadas AS revokedSessions;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_cuenta_recepcionista
    @hash_token binary(32),
    @id_cuenta_objetivo int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @hash_token = @hash_token, @id_cuenta_objetivo = @id_cuenta_objetivo, @activar = @activar,
        @motivo = @motivo, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- Recepcion desactiva o reactiva cuentas de doctor y cajero a partir de su empleado (D-35; SPEC-004 conducta 7). La ruta va por empleado y el interno por
-- cuenta, asi que aqui se traduce. Sin cuenta (un tecnico) o inexistente: 51081; recepcionista o administrador como destino: 51079.
-- BLOQUEADO POR M2: la DESACTIVACION de un doctor exige fn_bloqueos_baja_doctor (REC-35, citas futuras); mientras no exista se rechaza siempre con 51079
-- y no cambia nada. La reactivacion del doctor y todo el camino del cajero no esperan xd
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_cuenta_personal_con_referencia
    @hash_token binary(32),
    @id_empleado int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_actor int, @rol varchar(20), @id_cuenta int, @rol_objetivo varchar(20);
    DECLARE @activo bit, @cambiado datetime2(3), @revocadas int, @id_emp_salida int;
    IF @id_empleado IS NULL OR @activar IS NULL THROW 51009, N'Datos de estado de cuenta no válidos.', 1;
    EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT;
    IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    SELECT @id_cuenta = e.id_cuenta_usuario, @rol_objetivo = r.codigo
    FROM dbo.empleado AS e
    LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
    LEFT JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE e.id_empleado = @id_empleado;
    IF @id_cuenta IS NULL THROW 51081, N'La cuenta no existe.', 1;
    IF @rol_objetivo NOT IN ('doctor', 'cashier') THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    IF @rol_objetivo = 'doctor' AND @activar = 0 THROW 51079, N'La baja de un médico espera la revisión de sus citas futuras (REC-35).', 1;
    EXEC dbo.usp_cambiar_estado_cuenta_interno @id_cuenta_objetivo = @id_cuenta, @activar = @activar, @motivo = @motivo, @id_cuenta_actor = @id_actor,
        @ip_cliente = @ip_cliente, @sincronizar_empleado = 1, @fecha_referencia = @ref,
        @r_activo = @activo OUTPUT, @r_cambiado = @cambiado OUTPUT, @r_revocadas = @revocadas OUTPUT, @r_id_empleado = @id_emp_salida OUTPUT;
    SELECT @id_cuenta AS accountId, @id_empleado AS employeeId, @activo AS isActive, @cambiado AS changedAt, @revocadas AS revokedSessions;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_cambiar_estado_cuenta_personal
    @hash_token binary(32),
    @id_empleado int,
    @activar bit,
    @motivo nvarchar(4000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_cambiar_estado_cuenta_personal_con_referencia @hash_token = @hash_token, @id_empleado = @id_empleado, @activar = @activar,
        @motivo = @motivo, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- Cuentas de recepcion para el administrador (UI-A02); sin hash ni correo de acceso xd
CREATE OR ALTER VIEW dbo.vw_cuentas_recepcion_admin
AS
SELECT cu.id_cuenta_usuario AS accountId,
       cu.identificador_institucional AS identifier,
       e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS name,
       cu.activo AS isActive,
       cu.fecha_creacion AS createdAt,
       cu.fecha_desactivacion AS deactivatedAt,
       cu.fecha_reactivacion AS reactivatedAt
FROM dbo.cuenta_usuario AS cu
JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
WHERE r.codigo = 'receptionist';
GO

-- ============================================================ xd
-- Lecturas del paciente revisadas en SQL (CA-08, CA-09) xd
-- ============================================================ xd

-- Citas del paciente o de un menor con vinculo activo: la cuenta debe poder verlo (51082). Las columnas son las de vw_citas_paciente sin id_paciente xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_citas_paciente
    @id_cuenta_actor int,
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    SELECT v.folio, v.specialty, v.doctor, v.startAt, v.endAt, v.room, v.status, v.paymentReference, v.paymentDeadline, v.price
    FROM dbo.vw_citas_paciente AS v
    WHERE v.id_paciente = @id_paciente
    ORDER BY v.startAt DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_listar_reembolsos_paciente
    @id_cuenta_actor int,
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    SELECT v.refundId, v.folio, v.specialty, v.doctor, v.paidAmount, v.[percent], v.amount, v.origin, v.state, v.requestedAt, v.executedAt
    FROM dbo.vw_reembolsos_paciente AS v
    WHERE v.id_paciente = @id_paciente
    ORDER BY v.requestedAt DESC, v.refundId DESC;
END;
GO

-- ============================================================ xd
-- Permisos de la aplicacion para este modulo (al final, porque 006 corre antes); no se conceden los procedimientos con referencia de tiempo, los
-- internos (usp_leer_actor_sesion, usp_resolver_sesion, usp_revocar_sesiones_cuenta, usp_cambiar_estado_cuenta_interno, usp_ampliar_check_evento_cuenta)
-- ni las funciones. El REVOKE de las vistas del paciente es del corte (paso 7), no de esta migracion xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_credencial TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_intento_fallido TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_contar_intentos_fallidos TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_consultar_bloqueo_acceso TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_clave_candado_acceso TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_iniciar_sesion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_validar_sesion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cerrar_sesion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_credencial_sesion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_contrasena_propia TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_correo_acceso_propio TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_actualizar_contacto_propio_personal TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_estado_cuenta_recepcionista TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cambiar_estado_cuenta_personal TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_citas_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_reembolsos_paciente TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_cuentas_recepcion_admin TO rol_portal_paciente;
-- Cinturon y tirantes: la aplicacion nunca toca estas tablas (el encadenamiento de propiedad deja pasar a los procedimientos) xd
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.cuenta_usuario TO rol_portal_paciente;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.sesion_usuario TO rol_portal_paciente;
GO
