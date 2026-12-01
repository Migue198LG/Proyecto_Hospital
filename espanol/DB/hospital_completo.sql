-- ARCHIVO GENERADO: no lo edite a mano. xd
-- Regenérelo con: python3 scripts/db_build_script.py xd
-- Archivos de origen, en orden: xd
--   001_tablas.sql xd
--   002_catalogos.sql xd
--   003_funciones.sql xd
--   004_vistas.sql xd
--   005_procedimientos.sql xd
-- Uso: abra este archivo en SSMS y ejecútelo completo (F5), o con sqlcmd: xd
--   sqlcmd -S <servidor> -U <usuario> -P <contraseña> -C -I -i hospital_completo.sql xd
-- Crea la base Hospital desde cero; para repetir la carga use antes 000_reiniciar_base.sql. xd
-- Opciones de sesión que exigen los índices filtrados y que guardan los módulos al crearse. xd
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOEXEC OFF;
GO

-- ===== Origen: 001_tablas.sql ===== xd
/*
  001_tablas.sql xd
  Script de estructura de la base de datos Hospital (SQL Server 2019 o posterior) xd
  Crea la base de datos, las secuencias, las 49 tablas con sus restricciones, indices y disparadores xd
  Identificadores en espanol (D-59); los valores codificados de los CHECK se quedan en ingles como en el diccionario xd
  No inserta datos: los catalogos van en 002_catalogos.sql xd
  Si la base ya existe, el script se detiene sin modificar nada; para reconstruirla corra antes 000_reiniciar_base.sql xd
*/
-- La base se crea solo si no existe, para no tocar datos existentes xd
USE master;
GO
IF DB_ID(N'Hospital') IS NOT NULL
BEGIN
    RAISERROR('La base Hospital ya existe; no se modifico. Para reconstruirla corra antes 000_reiniciar_base.sql.', 16, 1);
    SET NOEXEC ON;
END
ELSE
BEGIN
    CREATE DATABASE Hospital;
END
GO
USE Hospital;
GO
-- Opciones necesarias para los indices filtrados xd
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Secuencias de folios, lineas de captura e identificadores de acceso xd
-- ============================================================ xd

-- Folios de cita xd
CREATE SEQUENCE dbo.seq_folio_cita AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 999999 NO CYCLE;
-- Lineas de captura xd
CREATE SEQUENCE dbo.seq_linea_captura AS bigint START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 9999999999999999 NO CYCLE;
-- Folios de receta xd
CREATE SEQUENCE dbo.seq_folio_receta AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 999999 NO CYCLE;
-- Folios de reserva de servicios xd
CREATE SEQUENCE dbo.seq_folio_reserva_servicio AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 999999 NO CYCLE;
-- Folios de recibo de venta xd
CREATE SEQUENCE dbo.seq_folio_recibo_venta AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 999999 NO CYCLE;
-- Identificadores de acceso de doctores (D-27) xd
CREATE SEQUENCE dbo.seq_acceso_doctor AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE;
-- Identificadores de acceso de administradores (D-27) xd
CREATE SEQUENCE dbo.seq_acceso_administrador AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE;
-- Identificadores de acceso de recepcionistas (D-27) xd
CREATE SEQUENCE dbo.seq_acceso_recepcionista AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE;
-- Identificadores de acceso de cajeros (D-27) xd
CREATE SEQUENCE dbo.seq_acceso_cajero AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE;
GO

-- ============================================================ xd
-- Tablas, en orden de dependencia de las llaves foraneas xd
-- ============================================================ xd

-- Catalogo fijo de los cinco roles xd
CREATE TABLE dbo.rol
(
    id_rol tinyint NOT NULL,
    codigo varchar(20) NOT NULL,
    nombre nvarchar(40) NOT NULL,
    prefijo_acceso char(3) NULL,
    CONSTRAINT pk_rol PRIMARY KEY (id_rol),
    CONSTRAINT ck_rol_codigo_valido CHECK (codigo IN ('patient', 'doctor', 'receptionist', 'cashier', 'administrator')),
    CONSTRAINT ck_rol_prefijo_acceso_valido CHECK (prefijo_acceso IS NULL OR prefijo_acceso IN ('DOC', 'ADM', 'REC', 'CAJ')),
    CONSTRAINT uq_rol_codigo UNIQUE (codigo)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_rol_prefijo_acceso ON dbo.rol (prefijo_acceso) WHERE prefijo_acceso IS NOT NULL;
GO

-- Cuentas de acceso; un rol por cuenta; el identificador institucional es inmutable xd
-- Regla fuera del CHECK, identificador_institucional: prefijo igual a rol.prefijo_acceso y codigo de doctor presente en especialidad.codigo_institucional (lo valida usp_crear_cuenta_personal); el UPDATE lo rechaza y registra trg_cuenta_usuario_identificador_acceso xd
CREATE TABLE dbo.cuenta_usuario
(
    id_cuenta_usuario int IDENTITY(1,1) NOT NULL,
    id_rol tinyint NOT NULL,
    correo_acceso nvarchar(254) NULL,
    identificador_institucional varchar(20) NULL,
    hash_contrasena varchar(255) NOT NULL,
    activo bit NOT NULL CONSTRAINT df_cuenta_usuario_activo DEFAULT 1,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_cuenta_usuario_fecha_creacion DEFAULT SYSUTCDATETIME(),
    fecha_desactivacion datetime2(3) NULL,
    fecha_reactivacion datetime2(3) NULL,
    CONSTRAINT pk_cuenta_usuario PRIMARY KEY (id_cuenta_usuario),
    CONSTRAINT fk_cuenta_usuario_id_rol FOREIGN KEY (id_rol) REFERENCES dbo.rol (id_rol),
    CONSTRAINT ck_cuenta_usuario_un_solo_acceso CHECK ((correo_acceso IS NULL AND identificador_institucional IS NOT NULL) OR (correo_acceso IS NOT NULL AND identificador_institucional IS NULL)),
    CONSTRAINT ck_cuenta_usuario_identificador_formato CHECK (identificador_institucional IS NULL OR identificador_institucional COLLATE Latin1_General_BIN2 LIKE 'DOC-[A-Z][A-Z][A-Z]-[0-9][0-9][0-9][0-9][0-9]' OR identificador_institucional COLLATE Latin1_General_BIN2 LIKE 'ADM-[0-9][0-9][0-9][0-9][0-9]' OR identificador_institucional COLLATE Latin1_General_BIN2 LIKE 'REC-[0-9][0-9][0-9][0-9][0-9]' OR identificador_institucional COLLATE Latin1_General_BIN2 LIKE 'CAJ-[0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT ck_cuenta_usuario_desactivacion CHECK (fecha_desactivacion IS NULL OR fecha_desactivacion >= fecha_creacion),
    CONSTRAINT ck_cuenta_usuario_reactivacion CHECK (fecha_reactivacion IS NULL OR (fecha_desactivacion IS NOT NULL AND fecha_reactivacion >= fecha_desactivacion))
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_cuenta_usuario_correo_acceso ON dbo.cuenta_usuario (correo_acceso) WHERE correo_acceso IS NOT NULL;
CREATE UNIQUE NONCLUSTERED INDEX uq_cuenta_usuario_identificador_institucional ON dbo.cuenta_usuario (identificador_institucional) WHERE identificador_institucional IS NOT NULL;
GO

-- Personal del hospital; los tecnicos no tienen cuenta xd
-- Regla fuera del CHECK, id_cuenta_usuario: nula exactamente cuando existe una fila de tecnico (lo aplican usp_registrar_tecnico y usp_crear_cuenta_personal) xd
CREATE TABLE dbo.empleado
(
    id_empleado int IDENTITY(1,1) NOT NULL,
    id_cuenta_usuario int NULL,
    numero_empleado varchar(20) NOT NULL,
    nombre nvarchar(60) NOT NULL,
    apellido_paterno nvarchar(60) NOT NULL,
    apellido_materno nvarchar(60) NULL,
    curp char(18) NOT NULL,
    fecha_contratacion date NOT NULL,
    correo_contacto nvarchar(254) NULL,
    telefono varchar(20) NULL,
    id_cuenta_registro int NULL,
    activo bit NOT NULL CONSTRAINT df_empleado_activo DEFAULT 1,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_empleado_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_empleado PRIMARY KEY (id_empleado),
    CONSTRAINT fk_empleado_id_cuenta_usuario FOREIGN KEY (id_cuenta_usuario) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_empleado_id_cuenta_registro FOREIGN KEY (id_cuenta_registro) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_empleado_curp_formato CHECK (curp COLLATE Latin1_General_BIN2 LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'),
    CONSTRAINT ck_empleado_fecha_contratacion CHECK (fecha_contratacion <= CAST(SYSUTCDATETIME() AS date)),
    CONSTRAINT ck_empleado_registro_no_propio CHECK (id_cuenta_registro IS NULL OR id_cuenta_registro <> id_cuenta_usuario),
    CONSTRAINT uq_empleado_numero UNIQUE (numero_empleado),
    CONSTRAINT uq_empleado_curp UNIQUE (curp)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_empleado_cuenta_usuario ON dbo.empleado (id_cuenta_usuario) WHERE id_cuenta_usuario IS NOT NULL;
GO

-- Pacientes adultos y menores; las personas sin cuenta no tienen usuario xd
CREATE TABLE dbo.paciente
(
    id_paciente int IDENTITY(1,1) NOT NULL,
    id_cuenta_usuario int NULL,
    nombre nvarchar(60) NOT NULL,
    apellido_paterno nvarchar(60) NOT NULL,
    apellido_materno nvarchar(60) NULL,
    fecha_nacimiento date NOT NULL,
    genero varchar(20) NULL,
    curp char(18) NULL,
    correo_contacto nvarchar(254) NULL,
    telefono varchar(20) NULL,
    id_cuenta_registro int NULL,
    fecha_vinculacion_cuenta datetime2(3) NULL,
    activo bit NOT NULL CONSTRAINT df_paciente_activo DEFAULT 1,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_paciente_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_paciente PRIMARY KEY (id_paciente),
    CONSTRAINT fk_paciente_id_cuenta_usuario FOREIGN KEY (id_cuenta_usuario) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_paciente_id_cuenta_registro FOREIGN KEY (id_cuenta_registro) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_paciente_fecha_nacimiento CHECK (fecha_nacimiento <= CAST(SYSUTCDATETIME() AS date)),
    CONSTRAINT ck_paciente_genero_valido CHECK (genero IS NULL OR genero IN ('female', 'male', 'other', 'undisclosed')),
    CONSTRAINT ck_paciente_curp_formato CHECK (curp IS NULL OR curp COLLATE Latin1_General_BIN2 LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'),
    CONSTRAINT ck_paciente_curp_con_cuenta CHECK (id_cuenta_usuario IS NULL OR curp IS NOT NULL),
    CONSTRAINT ck_paciente_vinculacion_con_cuenta CHECK (fecha_vinculacion_cuenta IS NULL OR id_cuenta_usuario IS NOT NULL)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_paciente_cuenta_usuario ON dbo.paciente (id_cuenta_usuario) WHERE id_cuenta_usuario IS NOT NULL;
CREATE UNIQUE NONCLUSTERED INDEX uq_paciente_curp ON dbo.paciente (curp) WHERE curp IS NOT NULL;
GO

-- Bitacora de estatura y peso que reporta el paciente (solo insercion) xd
CREATE TABLE dbo.registro_salud_autorreportado
(
    id_registro_salud_autorreportado bigint IDENTITY(1,1) NOT NULL,
    id_paciente int NOT NULL,
    estatura_cm decimal(5,1) NULL,
    peso_kg decimal(5,2) NULL,
    contexto_registro varchar(16) NOT NULL,
    id_cuenta_reporta int NOT NULL,
    fecha_reporte datetime2(3) NOT NULL CONSTRAINT df_registro_salud_autorreportado_fecha_reporte DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_registro_salud_autorreportado PRIMARY KEY (id_registro_salud_autorreportado),
    CONSTRAINT fk_registro_salud_autorreportado_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_registro_salud_autorreportado_id_cuenta_reporta FOREIGN KEY (id_cuenta_reporta) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_registro_salud_autorreportado_estatura_positiva CHECK (estatura_cm IS NULL OR estatura_cm > 0),
    CONSTRAINT ck_registro_salud_autorreportado_peso_positivo CHECK (peso_kg IS NULL OR peso_kg > 0),
    CONSTRAINT ck_registro_salud_autorreportado_al_menos_un_valor CHECK (estatura_cm IS NOT NULL OR peso_kg IS NOT NULL),
    CONSTRAINT ck_registro_salud_autorreportado_contexto_valido CHECK (contexto_registro IN ('registration', 'profile_update'))
);
GO

-- Tutores de menores, con o sin cuenta xd
-- Regla fuera del CHECK, genero: presente para un tutor registrado en el servicio presencial de un menor (lo valida el procedimiento del registro sin cuenta) xd
-- Regla fuera del CHECK, correo_contacto y telefono: exactamente uno presente para ese tutor (lo valida el mismo procedimiento) xd
CREATE TABLE dbo.tutor
(
    id_tutor int IDENTITY(1,1) NOT NULL,
    id_cuenta_usuario int NULL,
    nombre nvarchar(60) NOT NULL,
    apellido_paterno nvarchar(60) NOT NULL,
    apellido_materno nvarchar(60) NULL,
    fecha_nacimiento date NOT NULL,
    genero varchar(20) NULL,
    correo_contacto nvarchar(254) NULL,
    telefono varchar(20) NULL,
    id_cuenta_registro int NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_tutor_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_tutor PRIMARY KEY (id_tutor),
    CONSTRAINT fk_tutor_id_cuenta_usuario FOREIGN KEY (id_cuenta_usuario) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_tutor_id_cuenta_registro FOREIGN KEY (id_cuenta_registro) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_tutor_fecha_nacimiento CHECK (fecha_nacimiento <= CAST(SYSUTCDATETIME() AS date)),
    CONSTRAINT ck_tutor_genero_valido CHECK (genero IS NULL OR genero IN ('female', 'male', 'other', 'undisclosed'))
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_tutor_cuenta_usuario ON dbo.tutor (id_cuenta_usuario) WHERE id_cuenta_usuario IS NOT NULL;
GO

-- Vinculo entre un menor y su tutor; un solo vinculo activo por menor xd
CREATE TABLE dbo.paciente_tutor
(
    id_paciente_tutor int IDENTITY(1,1) NOT NULL,
    id_paciente int NOT NULL,
    id_tutor int NOT NULL,
    parentesco nvarchar(40) NOT NULL,
    activo bit NOT NULL CONSTRAINT df_paciente_tutor_activo DEFAULT 1,
    fecha_vinculacion datetime2(3) NOT NULL CONSTRAINT df_paciente_tutor_fecha_vinculacion DEFAULT SYSUTCDATETIME(),
    id_cuenta_vincula int NOT NULL,
    fecha_desvinculacion datetime2(3) NULL,
    id_cuenta_desvincula int NULL,
    motivo_fin varchar(24) NULL,
    CONSTRAINT pk_paciente_tutor PRIMARY KEY (id_paciente_tutor),
    CONSTRAINT fk_paciente_tutor_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_paciente_tutor_id_tutor FOREIGN KEY (id_tutor) REFERENCES dbo.tutor (id_tutor),
    CONSTRAINT fk_paciente_tutor_id_cuenta_vincula FOREIGN KEY (id_cuenta_vincula) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_paciente_tutor_id_cuenta_desvincula FOREIGN KEY (id_cuenta_desvincula) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_paciente_tutor_desvinculacion_presente CHECK (activo = 1 OR fecha_desvinculacion IS NOT NULL),
    CONSTRAINT ck_paciente_tutor_desvinculacion_posterior CHECK (fecha_desvinculacion IS NULL OR fecha_desvinculacion >= fecha_vinculacion),
    CONSTRAINT ck_paciente_tutor_motivo_fin_valido CHECK (motivo_fin IS NULL OR motivo_fin IN ('unlinked', 'adult_account_linked')),
    CONSTRAINT ck_paciente_tutor_motivo_fin_presente CHECK (activo = 1 OR motivo_fin IS NOT NULL)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_paciente_tutor_activo ON dbo.paciente_tutor (id_paciente) WHERE activo = 1;
GO

-- Cliente presencial sin cuenta que registra recepcion xd
-- Regla fuera del CHECK, id_tutor: presente si el cliente es menor en la fecha del servicio (lo validan los procedimientos del registro y del servicio) xd
-- Regla fuera del CHECK, id_cuenta_registro: debe ser una cuenta de recepcionista (lo valida el procedimiento del registro) xd
CREATE TABLE dbo.cliente_sin_cuenta
(
    id_cliente_sin_cuenta int IDENTITY(1,1) NOT NULL,
    nombre nvarchar(60) NOT NULL,
    apellido_paterno nvarchar(60) NOT NULL,
    apellido_materno nvarchar(60) NULL,
    genero varchar(20) NOT NULL,
    fecha_nacimiento date NOT NULL,
    telefono varchar(20) NULL,
    correo_contacto nvarchar(254) NULL,
    id_tutor int NULL,
    parentesco_tutor nvarchar(40) NULL,
    id_cuenta_registro int NOT NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_cliente_sin_cuenta_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_cliente_sin_cuenta PRIMARY KEY (id_cliente_sin_cuenta),
    CONSTRAINT fk_cliente_sin_cuenta_id_tutor FOREIGN KEY (id_tutor) REFERENCES dbo.tutor (id_tutor),
    CONSTRAINT fk_cliente_sin_cuenta_id_cuenta_registro FOREIGN KEY (id_cuenta_registro) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_cliente_sin_cuenta_genero_valido CHECK (genero IN ('female', 'male', 'other', 'undisclosed')),
    CONSTRAINT ck_cliente_sin_cuenta_fecha_nacimiento CHECK (fecha_nacimiento <= CAST(SYSUTCDATETIME() AS date)),
    CONSTRAINT ck_cliente_sin_cuenta_contacto CHECK ((id_tutor IS NULL AND ((telefono IS NULL AND correo_contacto IS NOT NULL) OR (telefono IS NOT NULL AND correo_contacto IS NULL))) OR (id_tutor IS NOT NULL AND NOT (telefono IS NOT NULL AND correo_contacto IS NOT NULL))),
    CONSTRAINT ck_cliente_sin_cuenta_tutor_y_parentesco CHECK ((id_tutor IS NULL AND parentesco_tutor IS NULL) OR (id_tutor IS NOT NULL AND parentesco_tutor IS NOT NULL))
);
GO

-- Especialidades medicas con su precio de consulta xd
CREATE TABLE dbo.especialidad
(
    id_especialidad smallint IDENTITY(1,1) NOT NULL,
    nombre nvarchar(80) NOT NULL,
    codigo_institucional char(3) NOT NULL,
    precio_consulta decimal(12,2) NOT NULL,
    activo bit NOT NULL CONSTRAINT df_especialidad_activo DEFAULT 1,
    CONSTRAINT pk_especialidad PRIMARY KEY (id_especialidad),
    CONSTRAINT ck_especialidad_codigo_formato CHECK (codigo_institucional COLLATE Latin1_General_BIN2 LIKE '[A-Z][A-Z][A-Z]'),
    CONSTRAINT ck_especialidad_precio_positivo CHECK (precio_consulta > 0),
    CONSTRAINT uq_especialidad_nombre UNIQUE (nombre),
    CONSTRAINT uq_especialidad_codigo_institucional UNIQUE (codigo_institucional)
);
GO

-- Consultorios fisicos xd
CREATE TABLE dbo.consultorio
(
    id_consultorio smallint IDENTITY(1,1) NOT NULL,
    codigo varchar(10) NOT NULL,
    nombre nvarchar(60) NOT NULL,
    piso smallint NULL,
    activo bit NOT NULL CONSTRAINT df_consultorio_activo DEFAULT 1,
    CONSTRAINT pk_consultorio PRIMARY KEY (id_consultorio),
    CONSTRAINT uq_consultorio_codigo UNIQUE (codigo)
);
GO

-- Catalogo de servicios adicionales xd
CREATE TABLE dbo.servicio
(
    id_servicio smallint IDENTITY(1,1) NOT NULL,
    nombre nvarchar(80) NOT NULL,
    precio decimal(12,2) NOT NULL,
    ambito varchar(10) NOT NULL CONSTRAINT df_servicio_ambito DEFAULT 'general',
    descripcion nvarchar(300) NULL,
    reservable_en_linea bit NOT NULL CONSTRAINT df_servicio_reservable_en_linea DEFAULT 0,
    requiere_receta bit NOT NULL CONSTRAINT df_servicio_requiere_receta DEFAULT 0,
    es_personalizado bit NOT NULL CONSTRAINT df_servicio_es_personalizado DEFAULT 0,
    activo bit NOT NULL CONSTRAINT df_servicio_activo DEFAULT 1,
    CONSTRAINT pk_servicio PRIMARY KEY (id_servicio),
    CONSTRAINT ck_servicio_precio_positivo CHECK (precio > 0),
    CONSTRAINT ck_servicio_ambito_valido CHECK (ambito IN ('general', 'specialty')),
    CONSTRAINT ck_servicio_personalizado_no_en_linea CHECK (es_personalizado = 0 OR reservable_en_linea = 0),
    CONSTRAINT uq_servicio_nombre UNIQUE (nombre)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_servicio_personalizado ON dbo.servicio (es_personalizado) WHERE es_personalizado = 1;
GO

-- Servicios de ambito especialidad que ofrece cada especialidad xd
-- Regla fuera del CHECK, id_servicio: regla entre tablas, servicio.ambito = specialty y cada servicio de especialidad se liga a una sola especialidad (lo aplica el procedimiento de mantenimiento) xd
CREATE TABLE dbo.especialidad_servicio
(
    id_especialidad_servicio int IDENTITY(1,1) NOT NULL,
    id_especialidad smallint NOT NULL,
    id_servicio smallint NOT NULL,
    activo bit NOT NULL CONSTRAINT df_especialidad_servicio_activo DEFAULT 1,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_especialidad_servicio_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_especialidad_servicio PRIMARY KEY (id_especialidad_servicio),
    CONSTRAINT fk_especialidad_servicio_id_especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.especialidad (id_especialidad),
    CONSTRAINT fk_especialidad_servicio_id_servicio FOREIGN KEY (id_servicio) REFERENCES dbo.servicio (id_servicio),
    CONSTRAINT uq_especialidad_servicio UNIQUE (id_especialidad, id_servicio)
);
GO

-- Catalogo de la farmacia con existencia en cache xd
CREATE TABLE dbo.medicamento
(
    id_medicamento int IDENTITY(1,1) NOT NULL,
    nombre nvarchar(120) NOT NULL,
    presentacion nvarchar(80) NOT NULL,
    unidad_venta nvarchar(30) NOT NULL,
    precio_unitario decimal(12,2) NOT NULL,
    existencia int NOT NULL CONSTRAINT df_medicamento_existencia DEFAULT 0,
    clase_dispensacion varchar(3) NOT NULL,
    requiere_receta bit NOT NULL,
    es_antibiotico bit NOT NULL CONSTRAINT df_medicamento_es_antibiotico DEFAULT 0,
    activo bit NOT NULL CONSTRAINT df_medicamento_activo DEFAULT 1,
    CONSTRAINT pk_medicamento PRIMARY KEY (id_medicamento),
    CONSTRAINT ck_medicamento_precio_positivo CHECK (precio_unitario > 0),
    CONSTRAINT ck_medicamento_existencia_no_negativa CHECK (existencia >= 0),
    CONSTRAINT ck_medicamento_clase_valida CHECK (clase_dispensacion IN ('I', 'II', 'III', 'IV', 'V', 'VI')),
    CONSTRAINT ck_medicamento_receta_segun_clase CHECK ((requiere_receta = 1 AND clase_dispensacion IN ('I', 'II', 'III', 'IV')) OR (requiere_receta = 0 AND clase_dispensacion IN ('V', 'VI'))),
    CONSTRAINT ck_medicamento_antibiotico_clase_iv CHECK (es_antibiotico = 0 OR clase_dispensacion = 'IV'),
    CONSTRAINT uq_medicamento_nombre_presentacion UNIQUE (nombre, presentacion)
);
GO

-- Catalogo fijo de los tres turnos del hospital xd
CREATE TABLE dbo.turno
(
    id_turno tinyint NOT NULL,
    codigo varchar(10) NOT NULL,
    nombre nvarchar(30) NOT NULL,
    hora_inicio time(0) NOT NULL,
    hora_fin time(0) NOT NULL,
    cruza_medianoche bit NOT NULL,
    permite_consultas bit NOT NULL,
    permite_servicios bit NOT NULL CONSTRAINT df_turno_permite_servicios DEFAULT 1,
    CONSTRAINT pk_turno PRIMARY KEY (id_turno),
    CONSTRAINT ck_turno_id_valido CHECK (id_turno BETWEEN 1 AND 3),
    CONSTRAINT ck_turno_codigo_valido CHECK (codigo IN ('morning', 'afternoon', 'night')),
    CONSTRAINT ck_turno_hora_inicio_rejilla CHECK (DATEPART(minute, hora_inicio) IN (0, 30)),
    CONSTRAINT ck_turno_hora_fin_rejilla CHECK (DATEPART(minute, hora_fin) IN (0, 30)),
    CONSTRAINT ck_turno_cruza_medianoche CHECK ((cruza_medianoche = 1 AND hora_fin <= hora_inicio) OR (cruza_medianoche = 0 AND hora_fin > hora_inicio)),
    CONSTRAINT uq_turno_codigo UNIQUE (codigo)
);
GO

-- Catalogo fijo de los ocho estados de cita xd
CREATE TABLE dbo.estado_cita
(
    id_estado_cita tinyint NOT NULL,
    nombre nvarchar(60) NOT NULL,
    es_terminal bit NOT NULL,
    CONSTRAINT pk_estado_cita PRIMARY KEY (id_estado_cita),
    CONSTRAINT ck_estado_cita_id_valido CHECK (id_estado_cita BETWEEN 1 AND 8),
    CONSTRAINT uq_estado_cita_nombre UNIQUE (nombre)
);
GO

-- Politica de reembolso versionada xd
CREATE TABLE dbo.politica_cancelacion
(
    id_politica_cancelacion smallint IDENTITY(1,1) NOT NULL,
    nombre nvarchar(60) NOT NULL,
    horas_min_reembolso_total smallint NOT NULL,
    horas_min_reembolso_parcial smallint NOT NULL,
    porcentaje_reembolso_total decimal(5,2) NOT NULL CONSTRAINT df_politica_cancelacion_porcentaje_reembolso_total DEFAULT 100.00,
    porcentaje_reembolso_parcial decimal(5,2) NOT NULL CONSTRAINT df_politica_cancelacion_porcentaje_reembolso_parcial DEFAULT 50.00,
    porcentaje_reembolso_tardio decimal(5,2) NOT NULL CONSTRAINT df_politica_cancelacion_porcentaje_reembolso_tardio DEFAULT 0.00,
    fecha_vigencia_inicio date NOT NULL,
    fecha_vigencia_fin date NULL,
    CONSTRAINT pk_politica_cancelacion PRIMARY KEY (id_politica_cancelacion),
    CONSTRAINT ck_politica_cancelacion_horas_orden CHECK (horas_min_reembolso_total > horas_min_reembolso_parcial),
    CONSTRAINT ck_politica_cancelacion_horas_parcial_positivas CHECK (horas_min_reembolso_parcial > 0),
    CONSTRAINT ck_politica_cancelacion_porcentaje_total CHECK (porcentaje_reembolso_total BETWEEN 0 AND 100),
    CONSTRAINT ck_politica_cancelacion_porcentaje_parcial CHECK (porcentaje_reembolso_parcial BETWEEN 0 AND 100),
    CONSTRAINT ck_politica_cancelacion_porcentaje_tardio CHECK (porcentaje_reembolso_tardio BETWEEN 0 AND 100),
    CONSTRAINT ck_politica_cancelacion_vigencia_orden CHECK (fecha_vigencia_fin IS NULL OR fecha_vigencia_fin >= fecha_vigencia_inicio),
    CONSTRAINT uq_politica_cancelacion_nombre UNIQUE (nombre)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_politica_cancelacion_vigente ON dbo.politica_cancelacion (fecha_vigencia_fin) WHERE fecha_vigencia_fin IS NULL;
GO

-- Reserva de servicios adicionales, siempre creada ya pagada xd
-- Regla fuera del CHECK, canal_reserva: online exactamente cuando existe un pago_en_linea de la reserva; cashier exactamente cuando cada solicitud la paga una linea de una venta finalizada (lo aplican los procedimientos en la misma transaccion) xd
-- Regla fuera del CHECK, id_cuenta_reserva: cuenta de recepcionista exactamente cuando el canal es cashier (lo valida el procedimiento) xd
CREATE TABLE dbo.reserva_servicio
(
    id_reserva_servicio int IDENTITY(1,1) NOT NULL,
    folio varchar(20) NOT NULL,
    canal_reserva varchar(10) NOT NULL CONSTRAINT df_reserva_servicio_canal_reserva DEFAULT 'online',
    id_paciente int NULL,
    id_cliente_sin_cuenta int NULL,
    id_cuenta_reserva int NOT NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_reserva_servicio_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_reserva_servicio PRIMARY KEY (id_reserva_servicio),
    CONSTRAINT fk_reserva_servicio_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_reserva_servicio_id_cliente_sin_cuenta FOREIGN KEY (id_cliente_sin_cuenta) REFERENCES dbo.cliente_sin_cuenta (id_cliente_sin_cuenta),
    CONSTRAINT fk_reserva_servicio_id_cuenta_reserva FOREIGN KEY (id_cuenta_reserva) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_reserva_servicio_canal_valido CHECK (canal_reserva IN ('online', 'cashier')),
    CONSTRAINT ck_reserva_servicio_un_solo_cliente CHECK ((id_paciente IS NULL AND id_cliente_sin_cuenta IS NOT NULL) OR (id_paciente IS NOT NULL AND id_cliente_sin_cuenta IS NULL)),
    CONSTRAINT ck_reserva_servicio_cliente_sin_cuenta_no_en_linea CHECK (canal_reserva <> 'online' OR id_cliente_sin_cuenta IS NULL),
    CONSTRAINT uq_reserva_servicio_folio UNIQUE (folio)
);
GO

-- Expediente medico de cada paciente xd
CREATE TABLE dbo.expediente_medico
(
    id_expediente_medico int IDENTITY(1,1) NOT NULL,
    id_paciente int NOT NULL,
    tipo_sangre varchar(3) NULL,
    estado_alergias varchar(12) NOT NULL CONSTRAINT df_expediente_medico_estado_alergias DEFAULT 'unknown',
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_expediente_medico_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_expediente_medico PRIMARY KEY (id_expediente_medico),
    CONSTRAINT fk_expediente_medico_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT ck_expediente_medico_tipo_sangre_valido CHECK (tipo_sangre IS NULL OR tipo_sangre IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')),
    CONSTRAINT ck_expediente_medico_estado_alergias_valido CHECK (estado_alergias IN ('unknown', 'none_known', 'recorded')),
    CONSTRAINT uq_expediente_medico_paciente UNIQUE (id_paciente)
);
GO

-- Venta del cajero de medicamentos y de compras de servicios xd
-- Regla fuera del CHECK, id_cliente_sin_cuenta: debe ser el del servicio de cada solicitud que la venta paga (lo valida el procedimiento de venta) xd
CREATE TABLE dbo.venta
(
    id_venta int IDENTITY(1,1) NOT NULL,
    folio_recibo varchar(20) NULL,
    id_cuenta_cajero int NOT NULL,
    id_paciente int NULL,
    id_cliente_sin_cuenta int NULL,
    nombre_cliente nvarchar(150) NULL,
    estado varchar(10) NOT NULL CONSTRAINT df_venta_estado DEFAULT 'draft',
    monto_total decimal(12,2) NULL,
    fecha_finalizacion datetime2(3) NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_venta_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_venta PRIMARY KEY (id_venta),
    CONSTRAINT fk_venta_id_cuenta_cajero FOREIGN KEY (id_cuenta_cajero) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_venta_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_venta_id_cliente_sin_cuenta FOREIGN KEY (id_cliente_sin_cuenta) REFERENCES dbo.cliente_sin_cuenta (id_cliente_sin_cuenta),
    CONSTRAINT ck_venta_folio_si_finalizada CHECK (NOT (estado = 'finalized') OR folio_recibo IS NOT NULL),
    CONSTRAINT ck_venta_un_solo_comprador CHECK (CASE WHEN id_paciente IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN id_cliente_sin_cuenta IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN nombre_cliente IS NOT NULL THEN 1 ELSE 0 END = 1),
    CONSTRAINT ck_venta_estado_valido CHECK (estado IN ('draft', 'finalized')),
    CONSTRAINT ck_venta_total_si_finalizada CHECK (NOT (estado = 'finalized') OR monto_total IS NOT NULL),
    CONSTRAINT ck_venta_total_no_negativo CHECK (monto_total IS NULL OR monto_total >= 0),
    CONSTRAINT ck_venta_fecha_si_finalizada CHECK (NOT (estado = 'finalized') OR fecha_finalizacion IS NOT NULL)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_venta_folio_recibo ON dbo.venta (folio_recibo) WHERE folio_recibo IS NOT NULL;
GO

-- Incidencias reportadas sobre ventas finalizadas xd
CREATE TABLE dbo.incidencia_venta
(
    id_incidencia_venta int IDENTITY(1,1) NOT NULL,
    id_venta int NOT NULL,
    id_cuenta_reporta int NOT NULL,
    fecha_reporte datetime2(3) NOT NULL CONSTRAINT df_incidencia_venta_fecha_reporte DEFAULT SYSUTCDATETIME(),
    descripcion nvarchar(500) NOT NULL,
    estado_revision varchar(12) NOT NULL CONSTRAINT df_incidencia_venta_estado_revision DEFAULT 'open',
    id_cuenta_revisa int NULL,
    fecha_revision datetime2(3) NULL,
    resultado_revision nvarchar(500) NULL,
    CONSTRAINT pk_incidencia_venta PRIMARY KEY (id_incidencia_venta),
    CONSTRAINT fk_incidencia_venta_id_venta FOREIGN KEY (id_venta) REFERENCES dbo.venta (id_venta),
    CONSTRAINT fk_incidencia_venta_id_cuenta_reporta FOREIGN KEY (id_cuenta_reporta) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_incidencia_venta_id_cuenta_revisa FOREIGN KEY (id_cuenta_revisa) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_incidencia_venta_revision_valida CHECK (estado_revision IN ('open', 'reviewed', 'closed')),
    CONSTRAINT ck_incidencia_venta_revisor_presente CHECK (NOT (estado_revision <> 'open') OR id_cuenta_revisa IS NOT NULL)
);
GO

-- Solicitud del cajero para anular una venta y decision del administrador xd
CREATE TABLE dbo.solicitud_anulacion_venta
(
    id_solicitud_anulacion_venta int IDENTITY(1,1) NOT NULL,
    id_venta int NOT NULL,
    id_cuenta_solicita int NOT NULL,
    fecha_solicitud datetime2(3) NOT NULL CONSTRAINT df_solicitud_anulacion_venta_fecha_solicitud DEFAULT SYSUTCDATETIME(),
    motivo nvarchar(300) NOT NULL,
    referencia_evidencia nvarchar(300) NULL,
    estado varchar(10) NOT NULL CONSTRAINT df_solicitud_anulacion_venta_estado DEFAULT 'pending',
    id_cuenta_decide int NULL,
    fecha_decision datetime2(3) NULL,
    nota_decision nvarchar(500) NULL,
    CONSTRAINT pk_solicitud_anulacion_venta PRIMARY KEY (id_solicitud_anulacion_venta),
    CONSTRAINT fk_solicitud_anulacion_venta_id_venta FOREIGN KEY (id_venta) REFERENCES dbo.venta (id_venta),
    CONSTRAINT fk_solicitud_anulacion_venta_id_cuenta_solicita FOREIGN KEY (id_cuenta_solicita) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_solicitud_anulacion_venta_id_cuenta_decide FOREIGN KEY (id_cuenta_decide) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_solicitud_anulacion_venta_estado_valido CHECK (estado IN ('pending', 'approved', 'rejected')),
    CONSTRAINT ck_solicitud_anulacion_venta_decide_presente CHECK (NOT (estado <> 'pending') OR id_cuenta_decide IS NOT NULL),
    CONSTRAINT ck_solicitud_anulacion_venta_decide_distinto_solicita CHECK (id_cuenta_decide IS NULL OR id_cuenta_decide <> id_cuenta_solicita),
    CONSTRAINT ck_solicitud_anulacion_venta_fecha_decision_presente CHECK (NOT (estado <> 'pending') OR fecha_decision IS NOT NULL),
    CONSTRAINT ck_solicitud_anulacion_venta_decision_posterior CHECK (fecha_decision IS NULL OR fecha_decision >= fecha_solicitud)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_solicitud_anulacion_venta_pendiente ON dbo.solicitud_anulacion_venta (id_venta) WHERE estado = 'pending';
GO

-- Bitacora de solo insercion de eventos de cuentas y registros xd
-- Ajuste de lienzo PAC-08: tipo_evento admite schedule_changed xd
CREATE TABLE dbo.bitacora_evento_cuenta
(
    id_bitacora_evento_cuenta bigint IDENTITY(1,1) NOT NULL,
    id_cuenta_usuario int NULL,
    id_empleado int NULL,
    id_paciente int NULL,
    tipo_evento varchar(32) NOT NULL,
    acceso_intentado nvarchar(254) NULL,
    valor_anterior nvarchar(100) NULL,
    valor_nuevo nvarchar(100) NULL,
    tipo_actor varchar(14) NOT NULL,
    id_cuenta_actor int NULL,
    ip_cliente varchar(45) NULL,
    motivo nvarchar(300) NULL,
    fecha_registro datetime2(3) NOT NULL CONSTRAINT df_bitacora_evento_cuenta_fecha_registro DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_bitacora_evento_cuenta PRIMARY KEY (id_bitacora_evento_cuenta),
    CONSTRAINT fk_bitacora_evento_cuenta_id_cuenta_usuario FOREIGN KEY (id_cuenta_usuario) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_bitacora_evento_cuenta_id_empleado FOREIGN KEY (id_empleado) REFERENCES dbo.empleado (id_empleado),
    CONSTRAINT fk_bitacora_evento_cuenta_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_bitacora_evento_cuenta_id_cuenta_actor FOREIGN KEY (id_cuenta_actor) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_bitacora_evento_cuenta_cuenta_presente CHECK (id_cuenta_usuario IS NOT NULL OR tipo_evento = 'login_failed' OR id_empleado IS NOT NULL OR id_paciente IS NOT NULL),
    CONSTRAINT ck_bitacora_evento_cuenta_empleado_presente CHECK (NOT (tipo_evento = 'technician_laboratory_changed' OR (tipo_evento IN ('record_registered', 'record_deactivated', 'record_reactivated') AND id_paciente IS NULL)) OR id_empleado IS NOT NULL),
    CONSTRAINT ck_bitacora_evento_cuenta_paciente_presente CHECK (NOT (tipo_evento = 'adult_account_linked') OR id_paciente IS NOT NULL),
    CONSTRAINT ck_bitacora_evento_cuenta_evento_valido CHECK (tipo_evento IN ('account_created', 'identifier_issued', 'deactivated', 'reactivated', 'role_changed', 'specialty_changed', 'identifier_change_rejected', 'login_succeeded', 'login_failed', 'record_registered', 'record_deactivated', 'record_reactivated', 'adult_account_linked', 'login_email_changed', 'password_changed', 'attends_minors_set', 'attends_minors_reset_rejected', 'technician_laboratory_changed', 'schedule_changed')),
    CONSTRAINT ck_bitacora_evento_cuenta_acceso_intentado_presente CHECK (NOT (tipo_evento = 'login_failed' AND id_cuenta_usuario IS NULL) OR acceso_intentado IS NOT NULL),
    CONSTRAINT ck_bitacora_evento_cuenta_actor_valido CHECK (tipo_actor IN ('patient', 'doctor', 'receptionist', 'cashier', 'administrator', 'system')),
    CONSTRAINT ck_bitacora_evento_cuenta_cuenta_actor_presente CHECK (NOT (tipo_actor <> 'system') OR id_cuenta_actor IS NOT NULL),
    CONSTRAINT ck_bitacora_evento_cuenta_motivo_presente CHECK (NOT (tipo_evento IN ('deactivated', 'reactivated', 'record_deactivated', 'record_reactivated', 'identifier_change_rejected')) OR motivo IS NOT NULL)
);
GO

-- Extension uno a uno de empleado para doctores xd
CREATE TABLE dbo.doctor
(
    id_doctor int NOT NULL,
    cedula_profesional varchar(20) NOT NULL,
    id_especialidad smallint NOT NULL,
    id_especialidad_identificador smallint NOT NULL,
    atiende_menores bit NOT NULL CONSTRAINT df_doctor_atiende_menores DEFAULT 0,
    activo bit NOT NULL CONSTRAINT df_doctor_activo DEFAULT 1,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_doctor_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_doctor PRIMARY KEY (id_doctor),
    CONSTRAINT fk_doctor_id_doctor FOREIGN KEY (id_doctor) REFERENCES dbo.empleado (id_empleado),
    CONSTRAINT fk_doctor_id_especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.especialidad (id_especialidad),
    CONSTRAINT fk_doctor_id_especialidad_identificador FOREIGN KEY (id_especialidad_identificador) REFERENCES dbo.especialidad (id_especialidad),
    CONSTRAINT uq_doctor_cedula UNIQUE (cedula_profesional)
);
GO

-- Extension uno a uno de empleado para tecnicos (sin cuenta) xd
-- Regla fuera del CHECK, id_tecnico: regla entre tablas, empleado.id_cuenta_usuario es nulo xd
-- Regla fuera del CHECK, id_especialidad: la fija usp_registrar_tecnico y solo recepcion la cambia con el procedimiento de cambio de laboratorio, que escribe bitacora_evento_cuenta xd
CREATE TABLE dbo.tecnico
(
    id_tecnico int NOT NULL,
    id_especialidad smallint NULL,
    nota_calificacion nvarchar(300) NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_tecnico_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_tecnico PRIMARY KEY (id_tecnico),
    CONSTRAINT fk_tecnico_id_tecnico FOREIGN KEY (id_tecnico) REFERENCES dbo.empleado (id_empleado),
    CONSTRAINT fk_tecnico_id_especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.especialidad (id_especialidad)
);
GO

-- Bloque semanal de trabajo de un doctor xd
-- Ajuste de lienzo PAC-08: id_turno, cada bloque es un turno completo; que hora_inicio y hora_fin igualen los limites del turno es regla del procedimiento de bloques xd
-- Regla fuera del CHECK, id_consultorio: ningun bloque de otro doctor con el mismo consultorio y dia puede traslaparse en horas y vigencia (lo valida el procedimiento del bloque, D-73) xd
CREATE TABLE dbo.bloque_horario
(
    id_bloque_horario int IDENTITY(1,1) NOT NULL,
    id_doctor int NOT NULL,
    id_turno tinyint NOT NULL,
    dia_semana tinyint NOT NULL,
    hora_inicio time(0) NOT NULL,
    hora_fin time(0) NOT NULL,
    id_consultorio smallint NOT NULL,
    fecha_vigencia_inicio date NOT NULL,
    fecha_vigencia_fin date NULL,
    id_cuenta_creacion int NOT NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_bloque_horario_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_bloque_horario PRIMARY KEY (id_bloque_horario),
    CONSTRAINT fk_bloque_horario_id_doctor FOREIGN KEY (id_doctor) REFERENCES dbo.doctor (id_doctor),
    CONSTRAINT fk_bloque_horario_id_turno FOREIGN KEY (id_turno) REFERENCES dbo.turno (id_turno),
    CONSTRAINT fk_bloque_horario_id_consultorio FOREIGN KEY (id_consultorio) REFERENCES dbo.consultorio (id_consultorio),
    CONSTRAINT fk_bloque_horario_id_cuenta_creacion FOREIGN KEY (id_cuenta_creacion) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_bloque_horario_dia_semana_valido CHECK (dia_semana BETWEEN 1 AND 7),
    CONSTRAINT ck_bloque_horario_hora_orden CHECK (hora_inicio < hora_fin),
    CONSTRAINT ck_bloque_horario_hora_inicio_rejilla CHECK (DATEPART(minute, hora_inicio) IN (0, 30)),
    CONSTRAINT ck_bloque_horario_hora_fin_rejilla CHECK (DATEPART(minute, hora_fin) IN (0, 30)),
    CONSTRAINT ck_bloque_horario_vigencia_orden CHECK (fecha_vigencia_fin IS NULL OR fecha_vigencia_fin >= fecha_vigencia_inicio)
);
GO
CREATE NONCLUSTERED INDEX ix_bloque_horario_id_doctor_dia_semana ON dbo.bloque_horario (id_doctor, dia_semana);
GO

-- Intervalos en que un doctor no esta disponible xd
-- Ajuste de lienzo ADM-10: fecha_inicio y fecha_fin son dias locales inclusivos de tipo date xd
CREATE TABLE dbo.indisponibilidad_doctor
(
    id_indisponibilidad_doctor int IDENTITY(1,1) NOT NULL,
    id_doctor int NOT NULL,
    fecha_inicio date NOT NULL,
    fecha_fin date NOT NULL,
    motivo nvarchar(200) NULL,
    id_cuenta_creacion int NOT NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_indisponibilidad_doctor_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_indisponibilidad_doctor PRIMARY KEY (id_indisponibilidad_doctor),
    CONSTRAINT fk_indisponibilidad_doctor_id_doctor FOREIGN KEY (id_doctor) REFERENCES dbo.doctor (id_doctor),
    CONSTRAINT fk_indisponibilidad_doctor_id_cuenta_creacion FOREIGN KEY (id_cuenta_creacion) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_indisponibilidad_doctor_fechas CHECK (fecha_fin >= fecha_inicio)
);
GO
CREATE NONCLUSTERED INDEX ix_indisponibilidad_doctor_id_doctor_fecha_inicio ON dbo.indisponibilidad_doctor (id_doctor, fecha_inicio);
GO

-- Citas de consulta con los datos congelados al agendar xd
-- Ajuste de lienzo PAC-03: formato del folio de cita xd
-- Regla fuera del CHECK, id_turno: el turno permite consultas y contiene todo el intervalo en hora local (lo valida el procedimiento de agenda) xd
-- Regla fuera del CHECK, fecha_inicio: de 07:00 a 12:00 o de 14:00 a 19:00 en hora local (lo valida el procedimiento de agenda) xd
-- Regla fuera del CHECK, precio: es 0 exactamente cuando existe una fila de reemplazo_cita (lo aplica el procedimiento de agenda) xd
-- Regla fuera del CHECK, fecha_limite_pago: presente salvo que exista una fila de reemplazo_cita (lo aplica el procedimiento de agenda) xd
CREATE TABLE dbo.cita
(
    id_cita int IDENTITY(1,1) NOT NULL,
    folio varchar(20) NOT NULL,
    id_paciente int NOT NULL,
    id_doctor int NOT NULL,
    id_especialidad smallint NOT NULL,
    id_consultorio smallint NOT NULL,
    id_turno tinyint NOT NULL,
    id_politica_cancelacion smallint NOT NULL,
    id_estado_cita tinyint NOT NULL CONSTRAINT df_cita_id_estado_cita DEFAULT 1,
    fecha_inicio datetime2(3) NOT NULL,
    fecha_fin datetime2(3) NOT NULL,
    precio decimal(12,2) NOT NULL,
    fecha_limite_pago datetime2(3) NULL,
    id_cuenta_agenda int NOT NULL,
    fecha_cancelacion datetime2(3) NULL,
    id_cuenta_cancelacion int NULL,
    motivo_cancelacion nvarchar(300) NULL,
    evidencia_cancelacion nvarchar(300) NULL,
    derecho_reembolso decimal(12,2) NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_cita_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_cita PRIMARY KEY (id_cita),
    CONSTRAINT fk_cita_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_cita_id_doctor FOREIGN KEY (id_doctor) REFERENCES dbo.doctor (id_doctor),
    CONSTRAINT fk_cita_id_especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.especialidad (id_especialidad),
    CONSTRAINT fk_cita_id_consultorio FOREIGN KEY (id_consultorio) REFERENCES dbo.consultorio (id_consultorio),
    CONSTRAINT fk_cita_id_turno FOREIGN KEY (id_turno) REFERENCES dbo.turno (id_turno),
    CONSTRAINT fk_cita_id_politica_cancelacion FOREIGN KEY (id_politica_cancelacion) REFERENCES dbo.politica_cancelacion (id_politica_cancelacion),
    CONSTRAINT fk_cita_id_estado_cita FOREIGN KEY (id_estado_cita) REFERENCES dbo.estado_cita (id_estado_cita),
    CONSTRAINT fk_cita_id_cuenta_agenda FOREIGN KEY (id_cuenta_agenda) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_cita_id_cuenta_cancelacion FOREIGN KEY (id_cuenta_cancelacion) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_cita_folio_formato CHECK (folio COLLATE Latin1_General_BIN2 LIKE 'CIT-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT ck_cita_inicio_rejilla CHECK (DATEPART(minute, fecha_inicio) IN (0, 30) AND DATEPART(second, fecha_inicio) = 0 AND DATEPART(millisecond, fecha_inicio) = 0),
    CONSTRAINT ck_cita_fin_dos_horas CHECK (fecha_fin = DATEADD(minute, 120, fecha_inicio)),
    CONSTRAINT ck_cita_precio_no_negativo CHECK (precio >= 0),
    CONSTRAINT ck_cita_fecha_limite_pago CHECK (fecha_limite_pago IS NULL OR fecha_limite_pago = DATEADD(hour, 8, fecha_creacion)),
    CONSTRAINT ck_cita_cancelacion_segun_estado CHECK (fecha_cancelacion IS NULL OR id_estado_cita IN (3, 4, 5)),
    CONSTRAINT ck_cita_evidencia_cancelacion CHECK (NOT (id_estado_cita = 5 AND fecha_cancelacion >= fecha_inicio) OR evidencia_cancelacion IS NOT NULL),
    CONSTRAINT ck_cita_derecho_reembolso CHECK (derecho_reembolso IS NULL OR derecho_reembolso >= 0),
    CONSTRAINT uq_cita_folio UNIQUE (folio)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_cita_paciente_doctor_activa ON dbo.cita (id_paciente, id_doctor) WHERE id_estado_cita IN (1, 2);
CREATE UNIQUE NONCLUSTERED INDEX uq_cita_paciente_inicio_activa ON dbo.cita (id_paciente, fecha_inicio) WHERE id_estado_cita IN (1, 2);
CREATE UNIQUE NONCLUSTERED INDEX uq_cita_doctor_inicio_activa ON dbo.cita (id_doctor, fecha_inicio) WHERE id_estado_cita IN (1, 2);
CREATE UNIQUE NONCLUSTERED INDEX uq_cita_consultorio_inicio_activa ON dbo.cita (id_consultorio, fecha_inicio) WHERE id_estado_cita IN (1, 2);
CREATE NONCLUSTERED INDEX ix_cita_id_doctor_fecha_inicio ON dbo.cita (id_doctor, fecha_inicio);
CREATE NONCLUSTERED INDEX ix_cita_id_paciente_fecha_inicio ON dbo.cita (id_paciente, fecha_inicio);
CREATE NONCLUSTERED INDEX ix_cita_id_consultorio_fecha_inicio ON dbo.cita (id_consultorio, fecha_inicio);
GO

-- Solicitud del doctor para cancelar una cita, decidida por recepcion xd
CREATE TABLE dbo.solicitud_cancelacion
(
    id_solicitud_cancelacion int IDENTITY(1,1) NOT NULL,
    id_cita int NOT NULL,
    id_doctor_solicita int NOT NULL,
    motivo nvarchar(300) NOT NULL,
    fecha_solicitud datetime2(3) NOT NULL CONSTRAINT df_solicitud_cancelacion_fecha_solicitud DEFAULT SYSUTCDATETIME(),
    estado varchar(10) NOT NULL CONSTRAINT df_solicitud_cancelacion_estado DEFAULT 'pending',
    id_cuenta_decide int NULL,
    fecha_decision datetime2(3) NULL,
    nota_decision nvarchar(300) NULL,
    CONSTRAINT pk_solicitud_cancelacion PRIMARY KEY (id_solicitud_cancelacion),
    CONSTRAINT fk_solicitud_cancelacion_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_solicitud_cancelacion_id_doctor_solicita FOREIGN KEY (id_doctor_solicita) REFERENCES dbo.doctor (id_doctor),
    CONSTRAINT fk_solicitud_cancelacion_id_cuenta_decide FOREIGN KEY (id_cuenta_decide) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_solicitud_cancelacion_estado_valido CHECK (estado IN ('pending', 'approved', 'rejected')),
    CONSTRAINT ck_solicitud_cancelacion_decision_presente CHECK (estado = 'pending' OR id_cuenta_decide IS NOT NULL),
    CONSTRAINT ck_solicitud_cancelacion_decision_posterior CHECK (fecha_decision IS NULL OR fecha_decision >= fecha_solicitud)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_solicitud_cancelacion_pendiente ON dbo.solicitud_cancelacion (id_cita) WHERE estado = 'pending';
GO

-- Linea de captura que se emite al agendar una consulta xd
-- Ajuste de lienzo PAC-04: codigo_referencia de 20 digitos xd
-- Regla fuera del CHECK, id_cita: regla entre tablas, nunca una cita gratuita de reemplazo o seguimiento xd
CREATE TABLE dbo.linea_captura
(
    id_linea_captura int IDENTITY(1,1) NOT NULL,
    id_cita int NOT NULL,
    codigo_referencia char(20) NOT NULL,
    monto decimal(12,2) NOT NULL,
    moneda char(3) NOT NULL CONSTRAINT df_linea_captura_moneda DEFAULT 'MXN',
    fecha_emision datetime2(3) NOT NULL CONSTRAINT df_linea_captura_fecha_emision DEFAULT SYSUTCDATETIME(),
    fecha_vencimiento datetime2(3) NOT NULL,
    estado varchar(12) NOT NULL CONSTRAINT df_linea_captura_estado DEFAULT 'issued',
    referencia_proveedor varchar(60) NULL,
    CONSTRAINT pk_linea_captura PRIMARY KEY (id_linea_captura),
    CONSTRAINT fk_linea_captura_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT ck_linea_captura_codigo_formato CHECK (codigo_referencia NOT LIKE '%[^0-9]%'),
    CONSTRAINT ck_linea_captura_monto_positivo CHECK (monto > 0),
    CONSTRAINT ck_linea_captura_moneda_mxn CHECK (moneda = 'MXN'),
    CONSTRAINT ck_linea_captura_vencimiento_posterior CHECK (fecha_vencimiento > fecha_emision),
    CONSTRAINT ck_linea_captura_estado_valido CHECK (estado IN ('issued', 'paid', 'expired', 'canceled')),
    CONSTRAINT uq_linea_captura_cita UNIQUE (id_cita),
    CONSTRAINT uq_linea_captura_codigo UNIQUE (codigo_referencia)
);
GO

-- Notificaciones crudas del simulador de pago xd
-- Ajuste de lienzo PAC-04: codigo_referencia char(20); PAC-14: resultado_coincidencia admite declined xd
CREATE TABLE dbo.evento_proveedor_pago
(
    id_evento_proveedor_pago bigint IDENTITY(1,1) NOT NULL,
    id_linea_captura int NULL,
    clave_deduplicacion varchar(100) NOT NULL,
    id_transaccion_proveedor varchar(60) NULL,
    codigo_referencia char(20) NULL,
    monto decimal(12,2) NULL,
    moneda char(3) NULL,
    fecha_pago_proveedor datetime2(3) NULL,
    fecha_recepcion datetime2(3) NOT NULL CONSTRAINT df_evento_proveedor_pago_fecha_recepcion DEFAULT SYSUTCDATETIME(),
    fecha_verificacion datetime2(3) NULL,
    carga_cruda nvarchar(max) NOT NULL,
    resultado_coincidencia varchar(12) NOT NULL CONSTRAINT df_evento_proveedor_pago_resultado_coincidencia DEFAULT 'pending',
    tipo_resuelve varchar(10) NULL,
    id_cuenta_resuelve int NULL,
    fecha_resolucion datetime2(3) NULL,
    resultado_resolucion varchar(20) NULL,
    CONSTRAINT pk_evento_proveedor_pago PRIMARY KEY (id_evento_proveedor_pago),
    CONSTRAINT fk_evento_proveedor_pago_id_linea_captura FOREIGN KEY (id_linea_captura) REFERENCES dbo.linea_captura (id_linea_captura),
    CONSTRAINT fk_evento_proveedor_pago_id_cuenta_resuelve FOREIGN KEY (id_cuenta_resuelve) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_evento_proveedor_pago_monto_positivo CHECK (monto IS NULL OR monto > 0),
    CONSTRAINT ck_evento_proveedor_pago_verificacion_posterior CHECK (fecha_verificacion IS NULL OR fecha_verificacion >= fecha_recepcion),
    CONSTRAINT ck_evento_proveedor_pago_coincidencia_valida CHECK (resultado_coincidencia IN ('pending', 'declined', 'matched', 'duplicate', 'late', 'unmatched', 'untrusted')),
    CONSTRAINT ck_evento_proveedor_pago_resuelve_valido CHECK (tipo_resuelve IS NULL OR tipo_resuelve IN ('system', 'account')),
    CONSTRAINT ck_evento_proveedor_pago_cuenta_resuelve_presente CHECK (NOT (tipo_resuelve = 'account') OR id_cuenta_resuelve IS NOT NULL),
    CONSTRAINT ck_evento_proveedor_pago_resultado_valido CHECK (resultado_resolucion IS NULL OR resultado_resolucion IN ('applied', 'refund_requested', 'discarded', 'pending_follow_up')),
    CONSTRAINT uq_evento_proveedor_pago_deduplicacion UNIQUE (clave_deduplicacion)
);
GO

-- Pago en linea verificado de una cita o de una reserva de servicios xd
-- Regla fuera del CHECK, id_reserva_servicio: regla entre tablas, el canal de la reserva es online y el pago se inserta en la misma transaccion que la reserva xd
CREATE TABLE dbo.pago_en_linea
(
    id_pago_en_linea int IDENTITY(1,1) NOT NULL,
    id_linea_captura int NULL,
    id_reserva_servicio int NULL,
    id_evento_proveedor_pago bigint NOT NULL,
    id_transaccion_proveedor varchar(60) NOT NULL,
    monto decimal(12,2) NOT NULL,
    moneda char(3) NOT NULL CONSTRAINT df_pago_en_linea_moneda DEFAULT 'MXN',
    fecha_pago_proveedor datetime2(3) NOT NULL,
    fecha_verificacion datetime2(3) NOT NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_pago_en_linea_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_pago_en_linea PRIMARY KEY (id_pago_en_linea),
    CONSTRAINT fk_pago_en_linea_id_linea_captura FOREIGN KEY (id_linea_captura) REFERENCES dbo.linea_captura (id_linea_captura),
    CONSTRAINT fk_pago_en_linea_id_reserva_servicio FOREIGN KEY (id_reserva_servicio) REFERENCES dbo.reserva_servicio (id_reserva_servicio),
    CONSTRAINT fk_pago_en_linea_id_evento_proveedor_pago FOREIGN KEY (id_evento_proveedor_pago) REFERENCES dbo.evento_proveedor_pago (id_evento_proveedor_pago),
    CONSTRAINT ck_pago_en_linea_monto_positivo CHECK (monto > 0),
    CONSTRAINT ck_pago_en_linea_un_solo_origen CHECK ((id_linea_captura IS NULL AND id_reserva_servicio IS NOT NULL) OR (id_linea_captura IS NOT NULL AND id_reserva_servicio IS NULL)),
    CONSTRAINT uq_pago_en_linea_evento UNIQUE (id_evento_proveedor_pago),
    CONSTRAINT uq_pago_en_linea_transaccion UNIQUE (id_transaccion_proveedor)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_pago_en_linea_referencia ON dbo.pago_en_linea (id_linea_captura) WHERE id_linea_captura IS NOT NULL;
CREATE UNIQUE NONCLUSTERED INDEX uq_pago_en_linea_reserva ON dbo.pago_en_linea (id_reserva_servicio) WHERE id_reserva_servicio IS NOT NULL;
GO

-- Acceso temporal de un tutor al estado de pago de una cita (propuesta) xd
-- Regla fuera del CHECK, id_tutor: regla entre tablas, existe un vinculo activo en paciente_tutor para id_paciente xd
CREATE TABLE dbo.acceso_tutor
(
    id_acceso_tutor int IDENTITY(1,1) NOT NULL,
    id_cita int NOT NULL,
    id_paciente int NOT NULL,
    id_tutor int NOT NULL,
    contacto_tutor nvarchar(254) NOT NULL,
    fecha_verificacion_contacto datetime2(3) NOT NULL,
    hash_token varchar(255) NOT NULL,
    fecha_emision datetime2(3) NOT NULL CONSTRAINT df_acceso_tutor_fecha_emision DEFAULT SYSUTCDATETIME(),
    fecha_vencimiento datetime2(3) NOT NULL,
    fecha_revocacion datetime2(3) NULL,
    id_cuenta_emision int NOT NULL,
    CONSTRAINT pk_acceso_tutor PRIMARY KEY (id_acceso_tutor),
    CONSTRAINT fk_acceso_tutor_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_acceso_tutor_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_acceso_tutor_id_tutor FOREIGN KEY (id_tutor) REFERENCES dbo.tutor (id_tutor),
    CONSTRAINT fk_acceso_tutor_id_cuenta_emision FOREIGN KEY (id_cuenta_emision) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_acceso_tutor_vigencia_24_horas CHECK (fecha_vencimiento <= DATEADD(hour, 24, fecha_emision)),
    CONSTRAINT uq_acceso_tutor_token UNIQUE (hash_token)
);
GO

-- Versiones de las alergias de un expediente xd
-- Regla fuera del CHECK, id_alergia_paciente_reemplazada: regla entre filas, la version reemplazada es del mismo expediente y del mismo origen (lo aplican los procedimientos de registro) xd
CREATE TABLE dbo.alergia_paciente
(
    id_alergia_paciente int IDENTITY(1,1) NOT NULL,
    id_expediente_medico int NOT NULL,
    numero_linea smallint NOT NULL,
    descripcion nvarchar(200) NOT NULL,
    origen varchar(14) NOT NULL CONSTRAINT df_alergia_paciente_origen DEFAULT 'clinician',
    id_doctor_registra int NULL,
    id_cuenta_reporta int NULL,
    fecha_registro datetime2(3) NOT NULL CONSTRAINT df_alergia_paciente_fecha_registro DEFAULT SYSUTCDATETIME(),
    activo bit NOT NULL CONSTRAINT df_alergia_paciente_activo DEFAULT 1,
    fecha_inactivacion datetime2(3) NULL,
    motivo_inactivacion nvarchar(300) NULL,
    id_alergia_paciente_reemplazada int NULL,
    CONSTRAINT pk_alergia_paciente PRIMARY KEY (id_alergia_paciente),
    CONSTRAINT fk_alergia_paciente_id_expediente_medico FOREIGN KEY (id_expediente_medico) REFERENCES dbo.expediente_medico (id_expediente_medico),
    CONSTRAINT fk_alergia_paciente_id_doctor_registra FOREIGN KEY (id_doctor_registra) REFERENCES dbo.doctor (id_doctor),
    CONSTRAINT fk_alergia_paciente_id_cuenta_reporta FOREIGN KEY (id_cuenta_reporta) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_alergia_paciente_id_alergia_paciente_reemplazada FOREIGN KEY (id_alergia_paciente_reemplazada) REFERENCES dbo.alergia_paciente (id_alergia_paciente),
    CONSTRAINT ck_alergia_paciente_numero_linea_positivo CHECK (numero_linea > 0),
    CONSTRAINT ck_alergia_paciente_origen_valido CHECK (origen IN ('clinician', 'self_reported')),
    CONSTRAINT ck_alergia_paciente_doctor_presente CHECK (NOT (origen = 'clinician') OR id_doctor_registra IS NOT NULL),
    CONSTRAINT ck_alergia_paciente_cuenta_reporta_presente CHECK (NOT (origen = 'self_reported') OR id_cuenta_reporta IS NOT NULL),
    CONSTRAINT ck_alergia_paciente_fecha_inactivacion_presente CHECK (NOT (activo = 0) OR fecha_inactivacion IS NOT NULL),
    CONSTRAINT ck_alergia_paciente_motivo_inactivacion_presente CHECK (NOT (activo = 0) OR motivo_inactivacion IS NOT NULL),
    CONSTRAINT uq_alergia_paciente_linea UNIQUE (id_expediente_medico, numero_linea)
);
GO

-- Versiones de los padecimientos previos de un expediente xd
CREATE TABLE dbo.padecimiento_paciente
(
    id_padecimiento_paciente int IDENTITY(1,1) NOT NULL,
    id_expediente_medico int NOT NULL,
    numero_linea smallint NOT NULL,
    descripcion nvarchar(200) NOT NULL,
    id_doctor_registra int NOT NULL,
    fecha_registro datetime2(3) NOT NULL CONSTRAINT df_padecimiento_paciente_fecha_registro DEFAULT SYSUTCDATETIME(),
    activo bit NOT NULL CONSTRAINT df_padecimiento_paciente_activo DEFAULT 1,
    fecha_inactivacion datetime2(3) NULL,
    motivo_inactivacion nvarchar(300) NULL,
    id_padecimiento_paciente_reemplazado int NULL,
    CONSTRAINT pk_padecimiento_paciente PRIMARY KEY (id_padecimiento_paciente),
    CONSTRAINT fk_padecimiento_paciente_id_expediente_medico FOREIGN KEY (id_expediente_medico) REFERENCES dbo.expediente_medico (id_expediente_medico),
    CONSTRAINT fk_padecimiento_paciente_id_doctor_registra FOREIGN KEY (id_doctor_registra) REFERENCES dbo.doctor (id_doctor),
    CONSTRAINT fk_padecimiento_paciente_id_padecimiento_paciente_reemplazado FOREIGN KEY (id_padecimiento_paciente_reemplazado) REFERENCES dbo.padecimiento_paciente (id_padecimiento_paciente),
    CONSTRAINT ck_padecimiento_paciente_numero_linea_positivo CHECK (numero_linea > 0),
    CONSTRAINT ck_padecimiento_paciente_fecha_inactivacion_presente CHECK (NOT (activo = 0) OR fecha_inactivacion IS NOT NULL),
    CONSTRAINT ck_padecimiento_paciente_motivo_inactivacion_presente CHECK (NOT (activo = 0) OR motivo_inactivacion IS NOT NULL),
    CONSTRAINT uq_padecimiento_paciente_linea UNIQUE (id_expediente_medico, numero_linea)
);
GO

-- Consulta en curso y receta emitida de una cita xd
-- Regla fuera del CHECK, id_cita: regla entre tablas, cita pagada con llegada registrada (lo valida el procedimiento de inicio de consulta) xd
CREATE TABLE dbo.receta
(
    id_receta int IDENTITY(1,1) NOT NULL,
    id_cita int NOT NULL,
    id_doctor int NOT NULL,
    id_expediente_medico int NOT NULL,
    estado varchar(12) NOT NULL CONSTRAINT df_receta_estado DEFAULT 'in_progress',
    folio varchar(20) NULL,
    fecha_inicio datetime2(3) NOT NULL CONSTRAINT df_receta_fecha_inicio DEFAULT SYSUTCDATETIME(),
    fecha_ultimo_guardado datetime2(3) NOT NULL CONSTRAINT df_receta_fecha_ultimo_guardado DEFAULT SYSUTCDATETIME(),
    version_fila rowversion NOT NULL,
    fecha_emision datetime2(3) NULL,
    peso_kg decimal(5,2) NULL,
    estatura_cm decimal(5,1) NULL,
    hallazgos nvarchar(max) NULL,
    diagnostico nvarchar(max) NULL,
    tratamiento nvarchar(max) NULL,
    observaciones nvarchar(max) NULL,
    desenlace nvarchar(300) NULL,
    nombre_doctor_congelado nvarchar(180) NULL,
    cedula_doctor_congelada varchar(20) NULL,
    nombre_paciente_congelado nvarchar(180) NULL,
    edad_paciente_anios tinyint NULL,
    CONSTRAINT pk_receta PRIMARY KEY (id_receta),
    CONSTRAINT fk_receta_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_receta_id_doctor FOREIGN KEY (id_doctor) REFERENCES dbo.doctor (id_doctor),
    CONSTRAINT fk_receta_id_expediente_medico FOREIGN KEY (id_expediente_medico) REFERENCES dbo.expediente_medico (id_expediente_medico),
    CONSTRAINT ck_receta_estado_valido CHECK (estado IN ('in_progress', 'issued', 'incomplete')),
    CONSTRAINT ck_receta_folio_si_emitida CHECK (((estado = 'issued') AND folio IS NOT NULL) OR (NOT (estado = 'issued') AND folio IS NULL)),
    CONSTRAINT ck_receta_guardado_posterior CHECK (fecha_ultimo_guardado >= fecha_inicio),
    CONSTRAINT ck_receta_emision_si_emitida CHECK (((estado = 'issued') AND fecha_emision IS NOT NULL) OR (NOT (estado = 'issued') AND fecha_emision IS NULL)),
    CONSTRAINT ck_receta_emision_posterior CHECK (fecha_emision IS NULL OR fecha_emision >= fecha_inicio),
    CONSTRAINT ck_receta_peso_positivo CHECK (peso_kg IS NULL OR peso_kg > 0),
    CONSTRAINT ck_receta_estatura_positiva CHECK (estatura_cm IS NULL OR estatura_cm > 0),
    CONSTRAINT ck_receta_diagnostico_si_emitida CHECK (NOT (estado = 'issued') OR diagnostico IS NOT NULL),
    CONSTRAINT ck_receta_tratamiento_si_emitida CHECK (NOT (estado = 'issued') OR tratamiento IS NOT NULL),
    CONSTRAINT ck_receta_desenlace_si_emitida CHECK (NOT (estado = 'issued') OR desenlace IS NOT NULL),
    CONSTRAINT ck_receta_nombre_doctor_si_emitida CHECK (((estado = 'issued') AND nombre_doctor_congelado IS NOT NULL) OR (NOT (estado = 'issued') AND nombre_doctor_congelado IS NULL)),
    CONSTRAINT ck_receta_cedula_doctor_si_emitida CHECK (((estado = 'issued') AND cedula_doctor_congelada IS NOT NULL) OR (NOT (estado = 'issued') AND cedula_doctor_congelada IS NULL)),
    CONSTRAINT ck_receta_nombre_paciente_si_emitida CHECK (((estado = 'issued') AND nombre_paciente_congelado IS NOT NULL) OR (NOT (estado = 'issued') AND nombre_paciente_congelado IS NULL)),
    CONSTRAINT ck_receta_edad_si_emitida CHECK (((estado = 'issued') AND edad_paciente_anios IS NOT NULL) OR (NOT (estado = 'issued') AND edad_paciente_anios IS NULL)),
    CONSTRAINT ck_receta_edad_rango CHECK (edad_paciente_anios IS NULL OR edad_paciente_anios BETWEEN 0 AND 130),
    CONSTRAINT uq_receta_cita UNIQUE (id_cita)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_receta_folio ON dbo.receta (folio) WHERE folio IS NOT NULL;
GO

-- Correcciones con motivo que el doctor agrega a una receta emitida xd
CREATE TABLE dbo.adenda_receta
(
    id_adenda_receta int IDENTITY(1,1) NOT NULL,
    id_receta int NOT NULL,
    id_doctor int NOT NULL,
    texto_adenda nvarchar(max) NOT NULL,
    motivo nvarchar(300) NOT NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_adenda_receta_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_adenda_receta PRIMARY KEY (id_adenda_receta),
    CONSTRAINT fk_adenda_receta_id_receta FOREIGN KEY (id_receta) REFERENCES dbo.receta (id_receta),
    CONSTRAINT fk_adenda_receta_id_doctor FOREIGN KEY (id_doctor) REFERENCES dbo.doctor (id_doctor)
);
GO

-- Lineas de medicamentos de la receta, escritas como texto xd
CREATE TABLE dbo.partida_receta
(
    id_partida_receta int IDENTITY(1,1) NOT NULL,
    id_receta int NOT NULL,
    numero_linea smallint NOT NULL,
    texto_medicamento nvarchar(200) NOT NULL,
    instrucciones nvarchar(300) NOT NULL,
    CONSTRAINT pk_partida_receta PRIMARY KEY (id_partida_receta),
    CONSTRAINT fk_partida_receta_id_receta FOREIGN KEY (id_receta) REFERENCES dbo.receta (id_receta),
    CONSTRAINT ck_partida_receta_numero_linea_positivo CHECK (numero_linea > 0),
    CONSTRAINT uq_partida_receta_linea UNIQUE (id_receta, numero_linea)
);
GO

-- Lineas de servicios indicados en la receta, escritas como texto xd
CREATE TABLE dbo.partida_servicio_receta
(
    id_partida_servicio_receta int IDENTITY(1,1) NOT NULL,
    id_receta int NOT NULL,
    numero_linea smallint NOT NULL,
    texto_servicio nvarchar(200) NOT NULL,
    indicacion nvarchar(300) NOT NULL,
    CONSTRAINT pk_partida_servicio_receta PRIMARY KEY (id_partida_servicio_receta),
    CONSTRAINT fk_partida_servicio_receta_id_receta FOREIGN KEY (id_receta) REFERENCES dbo.receta (id_receta),
    CONSTRAINT ck_partida_servicio_receta_numero_linea_positivo CHECK (numero_linea > 0),
    CONSTRAINT uq_partida_servicio_receta_linea UNIQUE (id_receta, numero_linea)
);
GO

-- Cada servicio de una reserva, ya pagado xd
-- Regla fuera del CHECK, descripcion_personalizada y motivo_personalizado: presentes cuando el servicio tiene es_personalizado = 1 (lo aplica el procedimiento de la solicitud) xd
-- Regla fuera del CHECK, fecha_inicio_programado: desde el siguiente espacio de 30 minutos tras la creacion de la reserva y hasta tres meses adelante (lo valida el procedimiento de reserva) xd
-- Regla fuera del CHECK, id_turno_programado: el intervalo cae dentro de este turno, que de noche puede cruzar la medianoche (lo valida el procedimiento de agenda) xd
-- Regla fuera del CHECK, id_tecnico_realiza: tecnico activo del laboratorio del servicio y sin otro servicio traslapado (lo valida el procedimiento de llegada) xd
CREATE TABLE dbo.solicitud_servicio
(
    id_solicitud_servicio int IDENTITY(1,1) NOT NULL,
    id_servicio smallint NOT NULL,
    nombre_servicio_congelado nvarchar(80) NOT NULL,
    id_reserva_servicio int NOT NULL,
    cantidad smallint NOT NULL CONSTRAINT df_solicitud_servicio_cantidad DEFAULT 1,
    precio_unitario decimal(12,2) NOT NULL,
    descripcion_personalizada nvarchar(300) NULL,
    motivo_personalizado nvarchar(300) NULL,
    fecha_inicio_programado datetime2(3) NOT NULL,
    fecha_fin_programado datetime2(3) NOT NULL,
    id_turno_programado tinyint NOT NULL,
    nombre_laboratorio_congelado nvarchar(80) NOT NULL,
    estado_cumplimiento varchar(18) NOT NULL CONSTRAINT df_solicitud_servicio_estado_cumplimiento DEFAULT 'to_perform',
    id_tecnico_realiza int NULL,
    fecha_asignacion_tecnico datetime2(3) NULL,
    id_cuenta_asigna_tecnico int NULL,
    fecha_desenlace datetime2(3) NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_solicitud_servicio_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_solicitud_servicio PRIMARY KEY (id_solicitud_servicio),
    CONSTRAINT fk_solicitud_servicio_id_servicio FOREIGN KEY (id_servicio) REFERENCES dbo.servicio (id_servicio),
    CONSTRAINT fk_solicitud_servicio_id_reserva_servicio FOREIGN KEY (id_reserva_servicio) REFERENCES dbo.reserva_servicio (id_reserva_servicio),
    CONSTRAINT fk_solicitud_servicio_id_turno_programado FOREIGN KEY (id_turno_programado) REFERENCES dbo.turno (id_turno),
    CONSTRAINT fk_solicitud_servicio_id_tecnico_realiza FOREIGN KEY (id_tecnico_realiza) REFERENCES dbo.tecnico (id_tecnico),
    CONSTRAINT fk_solicitud_servicio_id_cuenta_asigna_tecnico FOREIGN KEY (id_cuenta_asigna_tecnico) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_solicitud_servicio_cantidad_positiva CHECK (cantidad > 0),
    CONSTRAINT ck_solicitud_servicio_precio_no_negativo CHECK (precio_unitario >= 0),
    CONSTRAINT ck_solicitud_servicio_inicio_rejilla CHECK (DATEPART(minute, fecha_inicio_programado) IN (0, 30) AND DATEPART(second, fecha_inicio_programado) = 0 AND DATEPART(millisecond, fecha_inicio_programado) = 0),
    CONSTRAINT ck_solicitud_servicio_fin_una_hora CHECK (fecha_fin_programado = DATEADD(minute, 60, fecha_inicio_programado)),
    CONSTRAINT ck_solicitud_servicio_estado_valido CHECK (estado_cumplimiento IN ('to_perform', 'arrival_registered', 'performed', 'no_show')),
    CONSTRAINT ck_solicitud_servicio_tecnico_segun_estado CHECK (((estado_cumplimiento IN ('arrival_registered', 'performed')) AND id_tecnico_realiza IS NOT NULL) OR (NOT (estado_cumplimiento IN ('arrival_registered', 'performed')) AND id_tecnico_realiza IS NULL)),
    CONSTRAINT ck_solicitud_servicio_fecha_tecnico_segun_tecnico CHECK (((id_tecnico_realiza IS NOT NULL) AND fecha_asignacion_tecnico IS NOT NULL) OR (NOT (id_tecnico_realiza IS NOT NULL) AND fecha_asignacion_tecnico IS NULL)),
    CONSTRAINT ck_solicitud_servicio_cuenta_tecnico_segun_tecnico CHECK (((id_tecnico_realiza IS NOT NULL) AND id_cuenta_asigna_tecnico IS NOT NULL) OR (NOT (id_tecnico_realiza IS NOT NULL) AND id_cuenta_asigna_tecnico IS NULL)),
    CONSTRAINT ck_solicitud_servicio_desenlace_segun_estado CHECK (((estado_cumplimiento IN ('performed', 'no_show')) AND fecha_desenlace IS NOT NULL) OR (NOT (estado_cumplimiento IN ('performed', 'no_show')) AND fecha_desenlace IS NULL)),
    CONSTRAINT ck_solicitud_servicio_desenlace_realizado CHECK (estado_cumplimiento <> 'performed' OR fecha_desenlace >= fecha_fin_programado),
    CONSTRAINT ck_solicitud_servicio_desenlace_no_acudio CHECK (estado_cumplimiento <> 'no_show' OR fecha_desenlace > DATEADD(minute, 15, fecha_inicio_programado))
);
GO
CREATE NONCLUSTERED INDEX ix_solicitud_servicio_id_reserva_servicio ON dbo.solicitud_servicio (id_reserva_servicio);
GO

-- Registro de llegada de un paciente o cliente sin cuenta (solo insercion) xd
-- Regla fuera del CHECK, id_cita y id_solicitud_servicio: la llegada cae de 15 minutos antes a 15 minutos despues del inicio (lo valida el procedimiento de llegada) xd
-- Regla fuera del CHECK, id_tutor: presente cuando el paciente o cliente es menor en fecha_llegada (lo valida el procedimiento de llegada) xd
CREATE TABLE dbo.llegada
(
    id_llegada int IDENTITY(1,1) NOT NULL,
    id_cita int NULL,
    id_solicitud_servicio int NULL,
    id_cuenta_registra int NOT NULL,
    fecha_llegada datetime2(3) NOT NULL CONSTRAINT df_llegada_fecha_llegada DEFAULT SYSUTCDATETIME(),
    tipo_documento_identidad varchar(10) NOT NULL,
    id_tutor int NULL,
    notas nvarchar(300) NULL,
    CONSTRAINT pk_llegada PRIMARY KEY (id_llegada),
    CONSTRAINT fk_llegada_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_llegada_id_solicitud_servicio FOREIGN KEY (id_solicitud_servicio) REFERENCES dbo.solicitud_servicio (id_solicitud_servicio),
    CONSTRAINT fk_llegada_id_cuenta_registra FOREIGN KEY (id_cuenta_registra) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_llegada_id_tutor FOREIGN KEY (id_tutor) REFERENCES dbo.tutor (id_tutor),
    CONSTRAINT ck_llegada_un_solo_destino CHECK ((id_cita IS NULL AND id_solicitud_servicio IS NOT NULL) OR (id_cita IS NOT NULL AND id_solicitud_servicio IS NULL)),
    CONSTRAINT ck_llegada_documento_valido CHECK (tipo_documento_identidad IN ('ine', 'passport', 'other'))
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_llegada_cita ON dbo.llegada (id_cita) WHERE id_cita IS NOT NULL;
CREATE UNIQUE NONCLUSTERED INDEX uq_llegada_solicitud_servicio ON dbo.llegada (id_solicitud_servicio) WHERE id_solicitud_servicio IS NOT NULL;
GO

-- Resultado simulado de un servicio realizado xd
-- Regla fuera del CHECK, fecha_generacion: regla entre tablas, existe una llegada de la solicitud y la fecha es posterior o igual a fecha_fin_programado (lo aplica el procedimiento de generacion) xd
CREATE TABLE dbo.resultado_servicio
(
    id_resultado_servicio int IDENTITY(1,1) NOT NULL,
    id_solicitud_servicio int NOT NULL,
    numero_version smallint NOT NULL CONSTRAINT df_resultado_servicio_numero_version DEFAULT 1,
    codigo_plantilla varchar(40) NULL,
    resumen_resultado nvarchar(500) NULL,
    referencia_documento_informe nvarchar(260) NULL,
    datos_grafica nvarchar(max) NULL,
    es_simulado bit NOT NULL CONSTRAINT df_resultado_servicio_es_simulado DEFAULT 1,
    tipo_genera varchar(10) NOT NULL CONSTRAINT df_resultado_servicio_tipo_genera DEFAULT 'system',
    id_cuenta_genera int NULL,
    fecha_generacion datetime2(3) NOT NULL CONSTRAINT df_resultado_servicio_fecha_generacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_resultado_servicio PRIMARY KEY (id_resultado_servicio),
    CONSTRAINT fk_resultado_servicio_id_solicitud_servicio FOREIGN KEY (id_solicitud_servicio) REFERENCES dbo.solicitud_servicio (id_solicitud_servicio),
    CONSTRAINT fk_resultado_servicio_id_cuenta_genera FOREIGN KEY (id_cuenta_genera) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_resultado_servicio_version_positiva CHECK (numero_version > 0),
    CONSTRAINT ck_resultado_servicio_simulado CHECK (es_simulado = 1),
    CONSTRAINT ck_resultado_servicio_genera_valido CHECK (tipo_genera IN ('system', 'account')),
    CONSTRAINT ck_resultado_servicio_cuenta_genera_presente CHECK (NOT (tipo_genera = 'account') OR id_cuenta_genera IS NOT NULL),
    CONSTRAINT uq_resultado_servicio_version UNIQUE (id_solicitud_servicio, numero_version)
);
GO

-- Historial de solo insercion de cada solicitud de servicio xd
CREATE TABLE dbo.bitacora_solicitud_servicio
(
    id_bitacora_solicitud_servicio bigint IDENTITY(1,1) NOT NULL,
    id_solicitud_servicio int NOT NULL,
    aspecto varchar(12) NOT NULL,
    valor_anterior nvarchar(100) NULL,
    valor_nuevo nvarchar(100) NULL,
    detalle nvarchar(500) NULL,
    tipo_actor varchar(14) NOT NULL,
    id_cuenta_actor int NULL,
    motivo nvarchar(300) NULL,
    fecha_registro datetime2(3) NOT NULL CONSTRAINT df_bitacora_solicitud_servicio_fecha_registro DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_bitacora_solicitud_servicio PRIMARY KEY (id_bitacora_solicitud_servicio),
    CONSTRAINT fk_bitacora_solicitud_servicio_id_solicitud_servicio FOREIGN KEY (id_solicitud_servicio) REFERENCES dbo.solicitud_servicio (id_solicitud_servicio),
    CONSTRAINT fk_bitacora_solicitud_servicio_id_cuenta_actor FOREIGN KEY (id_cuenta_actor) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_bitacora_solicitud_servicio_aspecto_valido CHECK (aspecto IN ('request', 'fulfillment', 'correction')),
    CONSTRAINT ck_bitacora_solicitud_servicio_actor_valido CHECK (tipo_actor IN ('patient', 'receptionist', 'cashier', 'administrator', 'system')),
    CONSTRAINT ck_bitacora_solicitud_servicio_cuenta_actor_presente CHECK (NOT (tipo_actor <> 'system') OR id_cuenta_actor IS NOT NULL),
    CONSTRAINT ck_bitacora_solicitud_servicio_motivo_en_correccion CHECK (NOT (aspecto = 'correction') OR motivo IS NOT NULL)
);
GO

-- Linea de venta de un medicamento o de un servicio xd
-- Regla fuera del CHECK, origen_receta: presente cuando el medicamento requiere receta (fracciones I a IV, D-49), regla entre tablas que aplica el procedimiento de venta xd
CREATE TABLE dbo.linea_venta
(
    id_linea_venta int IDENTITY(1,1) NOT NULL,
    id_venta int NOT NULL,
    numero_linea smallint NOT NULL,
    id_medicamento int NULL,
    id_servicio smallint NULL,
    id_solicitud_servicio int NULL,
    cantidad int NOT NULL,
    precio_unitario decimal(12,2) NOT NULL,
    origen_receta varchar(10) NULL,
    id_receta int NULL,
    nombre_prescriptor nvarchar(180) NULL,
    cedula_prescriptor varchar(20) NULL,
    fecha_prescripcion date NULL,
    accion_documento varchar(10) NULL,
    id_cuenta_verifica_receta int NULL,
    fecha_verificacion_receta datetime2(3) NULL,
    CONSTRAINT pk_linea_venta PRIMARY KEY (id_linea_venta),
    CONSTRAINT fk_linea_venta_id_venta FOREIGN KEY (id_venta) REFERENCES dbo.venta (id_venta),
    CONSTRAINT fk_linea_venta_id_medicamento FOREIGN KEY (id_medicamento) REFERENCES dbo.medicamento (id_medicamento),
    CONSTRAINT fk_linea_venta_id_servicio FOREIGN KEY (id_servicio) REFERENCES dbo.servicio (id_servicio),
    CONSTRAINT fk_linea_venta_id_solicitud_servicio FOREIGN KEY (id_solicitud_servicio) REFERENCES dbo.solicitud_servicio (id_solicitud_servicio),
    CONSTRAINT fk_linea_venta_id_receta FOREIGN KEY (id_receta) REFERENCES dbo.receta (id_receta),
    CONSTRAINT fk_linea_venta_id_cuenta_verifica_receta FOREIGN KEY (id_cuenta_verifica_receta) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_linea_venta_numero_linea_positivo CHECK (numero_linea > 0),
    CONSTRAINT ck_linea_venta_un_solo_articulo CHECK ((id_medicamento IS NULL AND id_servicio IS NOT NULL) OR (id_medicamento IS NOT NULL AND id_servicio IS NULL)),
    CONSTRAINT ck_linea_venta_solicitud_si_servicio CHECK (NOT (id_servicio IS NOT NULL) OR id_solicitud_servicio IS NOT NULL),
    CONSTRAINT ck_linea_venta_cantidad_positiva CHECK (cantidad > 0),
    CONSTRAINT ck_linea_venta_precio_no_negativo CHECK (precio_unitario >= 0),
    CONSTRAINT ck_linea_venta_origen_receta_valido CHECK (origen_receta IS NULL OR origen_receta IN ('hospital', 'external')),
    CONSTRAINT ck_linea_venta_receta_solo_medicamento CHECK (id_medicamento IS NOT NULL OR origen_receta IS NULL),
    CONSTRAINT ck_linea_venta_receta_si_hospital CHECK ((ISNULL(origen_receta, '') = 'hospital' AND id_receta IS NOT NULL) OR (ISNULL(origen_receta, '') <> 'hospital' AND id_receta IS NULL)),
    CONSTRAINT ck_linea_venta_prescriptor_si_externa CHECK ((ISNULL(origen_receta, '') = 'external' AND nombre_prescriptor IS NOT NULL) OR (ISNULL(origen_receta, '') <> 'external' AND nombre_prescriptor IS NULL)),
    CONSTRAINT ck_linea_venta_cedula_si_externa CHECK ((ISNULL(origen_receta, '') = 'external' AND cedula_prescriptor IS NOT NULL) OR (ISNULL(origen_receta, '') <> 'external' AND cedula_prescriptor IS NULL)),
    CONSTRAINT ck_linea_venta_fecha_receta_si_externa CHECK ((ISNULL(origen_receta, '') = 'external' AND fecha_prescripcion IS NOT NULL) OR (ISNULL(origen_receta, '') <> 'external' AND fecha_prescripcion IS NULL)),
    CONSTRAINT ck_linea_venta_accion_valida CHECK (accion_documento IS NULL OR accion_documento IN ('returned', 'stamped', 'retained')),
    CONSTRAINT ck_linea_venta_accion_si_receta CHECK (((origen_receta IS NOT NULL) AND accion_documento IS NOT NULL) OR (NOT (origen_receta IS NOT NULL) AND accion_documento IS NULL)),
    CONSTRAINT ck_linea_venta_verifica_si_receta CHECK (((origen_receta IS NOT NULL) AND id_cuenta_verifica_receta IS NOT NULL) OR (NOT (origen_receta IS NOT NULL) AND id_cuenta_verifica_receta IS NULL)),
    CONSTRAINT ck_linea_venta_fecha_verifica_si_receta CHECK (((origen_receta IS NOT NULL) AND fecha_verificacion_receta IS NOT NULL) OR (NOT (origen_receta IS NOT NULL) AND fecha_verificacion_receta IS NULL)),
    CONSTRAINT uq_linea_venta_numero UNIQUE (id_venta, numero_linea)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_linea_venta_solicitud_servicio ON dbo.linea_venta (id_solicitud_servicio) WHERE id_solicitud_servicio IS NOT NULL;
GO

-- Movimientos inmutables de existencia de los medicamentos xd
CREATE TABLE dbo.movimiento_inventario
(
    id_movimiento_inventario bigint IDENTITY(1,1) NOT NULL,
    id_medicamento int NOT NULL,
    tipo_movimiento varchar(12) NOT NULL,
    cantidad int NOT NULL,
    id_linea_venta int NULL,
    motivo nvarchar(300) NULL,
    tipo_creador varchar(10) NOT NULL,
    id_cuenta_creacion int NULL,
    fecha_creacion datetime2(3) NOT NULL CONSTRAINT df_movimiento_inventario_fecha_creacion DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_movimiento_inventario PRIMARY KEY (id_movimiento_inventario),
    CONSTRAINT fk_movimiento_inventario_id_medicamento FOREIGN KEY (id_medicamento) REFERENCES dbo.medicamento (id_medicamento),
    CONSTRAINT fk_movimiento_inventario_id_linea_venta FOREIGN KEY (id_linea_venta) REFERENCES dbo.linea_venta (id_linea_venta),
    CONSTRAINT fk_movimiento_inventario_id_cuenta_creacion FOREIGN KEY (id_cuenta_creacion) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_movimiento_inventario_tipo_valido CHECK (tipo_movimiento IN ('entry', 'sale', 'adjustment')),
    CONSTRAINT ck_movimiento_inventario_cantidad_distinta_de_cero CHECK (cantidad <> 0),
    CONSTRAINT ck_movimiento_inventario_entrada_positiva CHECK (tipo_movimiento <> 'entry' OR cantidad > 0),
    CONSTRAINT ck_movimiento_inventario_venta_negativa CHECK (tipo_movimiento <> 'sale' OR cantidad < 0),
    CONSTRAINT ck_movimiento_inventario_linea_si_venta CHECK (NOT (tipo_movimiento = 'sale') OR id_linea_venta IS NOT NULL),
    CONSTRAINT ck_movimiento_inventario_motivo_si_ajuste CHECK (NOT (tipo_movimiento = 'adjustment') OR motivo IS NOT NULL),
    CONSTRAINT ck_movimiento_inventario_creador_valido CHECK (tipo_creador IN ('system', 'account')),
    CONSTRAINT ck_movimiento_inventario_cuenta_creacion_presente CHECK (NOT (tipo_creador = 'account') OR id_cuenta_creacion IS NOT NULL)
);
GO

-- Bitacora de solo insercion de los cambios de estado de cita xd
-- Ajuste de lienzo PAC-03: formato del folio de cita xd
CREATE TABLE dbo.bitacora_estado_cita
(
    id_bitacora_estado_cita bigint IDENTITY(1,1) NOT NULL,
    id_cita int NOT NULL,
    folio_cita varchar(20) NOT NULL,
    fecha_registro datetime2(3) NOT NULL CONSTRAINT df_bitacora_estado_cita_fecha_registro DEFAULT SYSUTCDATETIME(),
    id_estado_cita_anterior tinyint NULL,
    id_estado_cita_nuevo tinyint NOT NULL,
    fecha_inicio_cita datetime2(3) NOT NULL,
    id_especialidad smallint NOT NULL,
    precio decimal(12,2) NOT NULL,
    id_politica_cancelacion smallint NOT NULL,
    monto_reembolsado decimal(12,2) NOT NULL CONSTRAINT df_bitacora_estado_cita_monto_reembolsado DEFAULT 0,
    tipo_actor varchar(12) NOT NULL,
    id_cuenta_actor int NULL,
    motivo nvarchar(300) NULL,
    CONSTRAINT pk_bitacora_estado_cita PRIMARY KEY (id_bitacora_estado_cita),
    CONSTRAINT fk_bitacora_estado_cita_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_bitacora_estado_cita_id_estado_cita_anterior FOREIGN KEY (id_estado_cita_anterior) REFERENCES dbo.estado_cita (id_estado_cita),
    CONSTRAINT fk_bitacora_estado_cita_id_estado_cita_nuevo FOREIGN KEY (id_estado_cita_nuevo) REFERENCES dbo.estado_cita (id_estado_cita),
    CONSTRAINT fk_bitacora_estado_cita_id_especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.especialidad (id_especialidad),
    CONSTRAINT fk_bitacora_estado_cita_id_politica_cancelacion FOREIGN KEY (id_politica_cancelacion) REFERENCES dbo.politica_cancelacion (id_politica_cancelacion),
    CONSTRAINT fk_bitacora_estado_cita_id_cuenta_actor FOREIGN KEY (id_cuenta_actor) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_bitacora_estado_cita_folio_formato CHECK (folio_cita COLLATE Latin1_General_BIN2 LIKE 'CIT-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT ck_bitacora_estado_cita_precio_no_negativo CHECK (precio >= 0),
    CONSTRAINT ck_bitacora_estado_cita_reembolso_no_negativo CHECK (monto_reembolsado >= 0),
    CONSTRAINT ck_bitacora_estado_cita_actor_valido CHECK (tipo_actor IN ('patient', 'doctor', 'receptionist', 'system')),
    CONSTRAINT ck_bitacora_estado_cita_cuenta_actor_presente CHECK (NOT (tipo_actor <> 'system') OR id_cuenta_actor IS NOT NULL)
);
GO
CREATE NONCLUSTERED INDEX ix_bitacora_estado_cita_id_cita ON dbo.bitacora_estado_cita (id_cita);
GO

-- Bitacora de solo insercion del historial de consultas xd
CREATE TABLE dbo.bitacora_historial_consulta
(
    id_bitacora_historial_consulta bigint IDENTITY(1,1) NOT NULL,
    tipo_actor varchar(12) NOT NULL,
    id_cuenta_actor int NULL,
    ip_cliente varchar(45) NULL,
    id_cita int NOT NULL,
    folio_cita varchar(20) NOT NULL,
    fecha_cita date NOT NULL,
    hora_cita time(0) NOT NULL,
    id_paciente int NOT NULL,
    folio_receta varchar(20) NULL,
    id_doctor int NOT NULL,
    desenlace_consulta varchar(20) NOT NULL,
    id_especialidad smallint NOT NULL,
    id_consultorio smallint NOT NULL,
    fecha_registro datetime2(3) NOT NULL CONSTRAINT df_bitacora_historial_consulta_fecha_registro DEFAULT SYSUTCDATETIME(),
    CONSTRAINT pk_bitacora_historial_consulta PRIMARY KEY (id_bitacora_historial_consulta),
    CONSTRAINT fk_bitacora_historial_consulta_id_cuenta_actor FOREIGN KEY (id_cuenta_actor) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_bitacora_historial_consulta_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_bitacora_historial_consulta_id_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_bitacora_historial_consulta_id_doctor FOREIGN KEY (id_doctor) REFERENCES dbo.doctor (id_doctor),
    CONSTRAINT fk_bitacora_historial_consulta_id_especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.especialidad (id_especialidad),
    CONSTRAINT fk_bitacora_historial_consulta_id_consultorio FOREIGN KEY (id_consultorio) REFERENCES dbo.consultorio (id_consultorio),
    CONSTRAINT ck_bitacora_historial_consulta_actor_valido CHECK (tipo_actor IN ('patient', 'doctor', 'receptionist', 'system')),
    CONSTRAINT ck_bitacora_historial_consulta_cuenta_actor_presente CHECK (NOT (tipo_actor <> 'system') OR id_cuenta_actor IS NOT NULL),
    CONSTRAINT ck_bitacora_historial_consulta_desenlace_valido CHECK (desenlace_consulta IN ('completed', 'incomplete', 'no_show', 'canceled_by_doctor', 'request_rejected'))
);
GO

-- Caso de consulta incompleta con la eleccion del paciente xd
-- Regla fuera del CHECK, id_cita: regla entre tablas, la cita esta en estado 8 (lo aplica el procedimiento que declara la consulta incompleta) xd
CREATE TABLE dbo.caso_seguimiento_consulta
(
    id_caso_seguimiento_consulta int IDENTITY(1,1) NOT NULL,
    id_cita int NOT NULL,
    id_receta int NULL,
    tipo_declara varchar(12) NOT NULL,
    id_cuenta_apertura int NULL,
    fecha_apertura datetime2(3) NOT NULL CONSTRAINT df_caso_seguimiento_consulta_fecha_apertura DEFAULT SYSUTCDATETIME(),
    motivo nvarchar(300) NOT NULL,
    atencion_brindada varchar(8) NOT NULL,
    eleccion_paciente varchar(10) NULL,
    fecha_eleccion_paciente datetime2(3) NULL,
    id_cuenta_eleccion_paciente int NULL,
    estado_caso varchar(18) NOT NULL CONSTRAINT df_caso_seguimiento_consulta_estado_caso DEFAULT 'awaiting_choice',
    CONSTRAINT pk_caso_seguimiento_consulta PRIMARY KEY (id_caso_seguimiento_consulta),
    CONSTRAINT fk_caso_seguimiento_consulta_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_caso_seguimiento_consulta_id_receta FOREIGN KEY (id_receta) REFERENCES dbo.receta (id_receta),
    CONSTRAINT fk_caso_seguimiento_consulta_id_cuenta_apertura FOREIGN KEY (id_cuenta_apertura) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_caso_seguimiento_consulta_id_cuenta_eleccion_paciente FOREIGN KEY (id_cuenta_eleccion_paciente) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_caso_seguimiento_consulta_atencion_parcial_con_receta CHECK ((atencion_brindada = 'partial' AND id_receta IS NOT NULL) OR (atencion_brindada <> 'partial' AND id_receta IS NULL)),
    CONSTRAINT ck_caso_seguimiento_consulta_declara_valido CHECK (tipo_declara IN ('doctor', 'receptionist', 'system')),
    CONSTRAINT ck_caso_seguimiento_consulta_apertura_cuenta CHECK (((tipo_declara <> 'system') AND id_cuenta_apertura IS NOT NULL) OR (NOT (tipo_declara <> 'system') AND id_cuenta_apertura IS NULL)),
    CONSTRAINT ck_caso_seguimiento_consulta_atencion_valida CHECK (atencion_brindada IN ('none', 'partial')),
    CONSTRAINT ck_caso_seguimiento_consulta_eleccion_valida CHECK (eleccion_paciente IS NULL OR eleccion_paciente IN ('follow_up', 'refund')),
    CONSTRAINT ck_caso_seguimiento_consulta_fecha_eleccion_presente CHECK (NOT (eleccion_paciente IS NOT NULL) OR fecha_eleccion_paciente IS NOT NULL),
    CONSTRAINT ck_caso_seguimiento_consulta_fecha_eleccion_posterior CHECK (fecha_eleccion_paciente IS NULL OR fecha_eleccion_paciente >= fecha_apertura),
    CONSTRAINT ck_caso_seguimiento_consulta_seguimiento_en_48_horas CHECK (eleccion_paciente <> 'follow_up' OR fecha_eleccion_paciente <= DATEADD(hour, 48, fecha_apertura)),
    CONSTRAINT ck_caso_seguimiento_consulta_cuenta_eleccion_presente CHECK (NOT (eleccion_paciente IS NOT NULL) OR id_cuenta_eleccion_paciente IS NOT NULL),
    CONSTRAINT ck_caso_seguimiento_consulta_estado_caso_valido CHECK (estado_caso IN ('awaiting_choice', 'closed')),
    CONSTRAINT ck_caso_seguimiento_consulta_estado_caso_eleccion CHECK ((estado_caso = 'closed' AND eleccion_paciente IS NOT NULL) OR (estado_caso <> 'closed' AND eleccion_paciente IS NULL)),
    CONSTRAINT uq_caso_seguimiento_consulta_cita UNIQUE (id_cita)
);
GO

-- Cita gratuita que reemplaza a otra por inasistencia o consulta incompleta xd
-- Regla fuera del CHECK, motivo_reemplazo: no_show exige la original en estado 7 y incomplete_consultation la original en estado 8 con su caso en espera, ambos dentro de 48 horas y con la misma especialidad (lo valida el procedimiento de agenda) xd
-- Regla fuera del CHECK, id_caso_seguimiento_consulta: regla entre tablas, el id_cita del caso es id_cita_reemplazada y el agendado registra la eleccion follow_up en la misma transaccion xd
CREATE TABLE dbo.reemplazo_cita
(
    id_reemplazo_cita int NOT NULL,
    id_cita_reemplazada int NOT NULL,
    motivo_reemplazo varchar(24) NOT NULL,
    id_caso_seguimiento_consulta int NULL,
    CONSTRAINT pk_reemplazo_cita PRIMARY KEY (id_reemplazo_cita),
    CONSTRAINT fk_reemplazo_cita_id_reemplazo_cita FOREIGN KEY (id_reemplazo_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_reemplazo_cita_id_cita_reemplazada FOREIGN KEY (id_cita_reemplazada) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_reemplazo_cita_id_caso_seguimiento_consulta FOREIGN KEY (id_caso_seguimiento_consulta) REFERENCES dbo.caso_seguimiento_consulta (id_caso_seguimiento_consulta),
    CONSTRAINT ck_reemplazo_cita_no_se_reemplaza_a_si_misma CHECK (id_cita_reemplazada <> id_reemplazo_cita),
    CONSTRAINT ck_reemplazo_cita_motivo_valido CHECK (motivo_reemplazo IN ('no_show', 'incomplete_consultation')),
    CONSTRAINT ck_reemplazo_cita_caso_segun_motivo CHECK (((motivo_reemplazo = 'incomplete_consultation') AND id_caso_seguimiento_consulta IS NOT NULL) OR (NOT (motivo_reemplazo = 'incomplete_consultation') AND id_caso_seguimiento_consulta IS NULL)),
    CONSTRAINT uq_reemplazo_cita_original UNIQUE (id_cita_reemplazada)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_reemplazo_cita_caso ON dbo.reemplazo_cita (id_caso_seguimiento_consulta) WHERE id_caso_seguimiento_consulta IS NOT NULL;
GO

-- Solicitud de reembolso en linea con su estado de procesamiento xd
-- Regla fuera del CHECK, id_pago_en_linea: regla entre tablas, el pago de la referencia de la cita, nunca de una reserva de servicios xd
CREATE TABLE dbo.solicitud_reembolso
(
    id_solicitud_reembolso int IDENTITY(1,1) NOT NULL,
    id_cita int NOT NULL,
    id_caso_seguimiento_consulta int NULL,
    id_pago_en_linea int NOT NULL,
    clave_operacion uniqueidentifier NOT NULL CONSTRAINT df_solicitud_reembolso_clave_operacion DEFAULT NEWID(),
    monto decimal(12,2) NOT NULL,
    origen varchar(28) NOT NULL,
    estado varchar(12) NOT NULL CONSTRAINT df_solicitud_reembolso_estado DEFAULT 'pending',
    fecha_solicitud datetime2(3) NOT NULL CONSTRAINT df_solicitud_reembolso_fecha_solicitud DEFAULT SYSUTCDATETIME(),
    fecha_ejecucion datetime2(3) NULL,
    id_reembolso_proveedor varchar(60) NULL,
    referencia_evidencia nvarchar(200) NULL,
    motivo_falla nvarchar(300) NULL,
    tipo_creador varchar(10) NOT NULL CONSTRAINT df_solicitud_reembolso_tipo_creador DEFAULT 'system',
    id_cuenta_creacion int NULL,
    CONSTRAINT pk_solicitud_reembolso PRIMARY KEY (id_solicitud_reembolso),
    CONSTRAINT fk_solicitud_reembolso_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_solicitud_reembolso_id_caso_seguimiento_consulta FOREIGN KEY (id_caso_seguimiento_consulta) REFERENCES dbo.caso_seguimiento_consulta (id_caso_seguimiento_consulta),
    CONSTRAINT fk_solicitud_reembolso_id_pago_en_linea FOREIGN KEY (id_pago_en_linea) REFERENCES dbo.pago_en_linea (id_pago_en_linea),
    CONSTRAINT fk_solicitud_reembolso_id_cuenta_creacion FOREIGN KEY (id_cuenta_creacion) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT ck_solicitud_reembolso_caso_segun_origen CHECK (((origen = 'incomplete_consultation') AND id_caso_seguimiento_consulta IS NOT NULL) OR (NOT (origen = 'incomplete_consultation') AND id_caso_seguimiento_consulta IS NULL)),
    CONSTRAINT ck_solicitud_reembolso_monto_no_negativo CHECK (monto >= 0),
    CONSTRAINT ck_solicitud_reembolso_origen_valido CHECK (origen IN ('patient_cancellation', 'doctor_cancellation', 'unapplied_payment', 'incomplete_consultation')),
    CONSTRAINT ck_solicitud_reembolso_estado_valido CHECK (estado IN ('pending', 'processing', 'failed', 'completed')),
    CONSTRAINT ck_solicitud_reembolso_ejecucion_presente CHECK (NOT (estado = 'completed') OR fecha_ejecucion IS NOT NULL),
    CONSTRAINT ck_solicitud_reembolso_motivo_falla_presente CHECK (NOT (estado = 'failed') OR motivo_falla IS NOT NULL),
    CONSTRAINT ck_solicitud_reembolso_creador_valido CHECK (tipo_creador IN ('system', 'account')),
    CONSTRAINT ck_solicitud_reembolso_cuenta_creacion_presente CHECK (NOT (tipo_creador = 'account') OR id_cuenta_creacion IS NOT NULL),
    CONSTRAINT uq_solicitud_reembolso_clave_operacion UNIQUE (clave_operacion)
);
GO
CREATE UNIQUE NONCLUSTERED INDEX uq_solicitud_reembolso_caso_seguimiento ON dbo.solicitud_reembolso (id_caso_seguimiento_consulta) WHERE id_caso_seguimiento_consulta IS NOT NULL;
GO

-- ============================================================ xd
-- Disparadores xd
-- ============================================================ xd
-- Bitacoras de solo insercion (RN-17): rechazan UPDATE y DELETE; estos controles no atan a un sysadmin xd
CREATE TRIGGER dbo.trg_bitacora_estado_cita_solo_insercion ON dbo.bitacora_estado_cita
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51100, N'bitacora_estado_cita es de solo insercion: no se permite modificar ni borrar filas.', 1;
END;
GO
CREATE TRIGGER dbo.trg_bitacora_historial_consulta_solo_insercion ON dbo.bitacora_historial_consulta
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51100, N'bitacora_historial_consulta es de solo insercion: no se permite modificar ni borrar filas.', 1;
END;
GO
CREATE TRIGGER dbo.trg_bitacora_evento_cuenta_solo_insercion ON dbo.bitacora_evento_cuenta
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51100, N'bitacora_evento_cuenta es de solo insercion: no se permite modificar ni borrar filas.', 1;
END;
GO
CREATE TRIGGER dbo.trg_bitacora_solicitud_servicio_solo_insercion ON dbo.bitacora_solicitud_servicio
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51100, N'bitacora_solicitud_servicio es de solo insercion: no se permite modificar ni borrar filas.', 1;
END;
GO
CREATE TRIGGER dbo.trg_registro_salud_autorreportado_solo_insercion ON dbo.registro_salud_autorreportado
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51100, N'registro_salud_autorreportado es de solo insercion: no se permite modificar ni borrar filas.', 1;
END;
GO

-- El identificador institucional es inmutable: el UPDATE aplica el resto de las columnas, no cambia el identificador y registra el intento sin lanzar error xd
CREATE TRIGGER dbo.trg_cuenta_usuario_identificador_acceso ON dbo.cuenta_usuario
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Aplica todas las columnas salvo identificador_institucional (y la llave, que es identity) xd
    UPDATE u
    SET u.id_rol = i.id_rol,
        u.correo_acceso = i.correo_acceso,
        u.hash_contrasena = i.hash_contrasena,
        u.activo = i.activo,
        u.fecha_creacion = i.fecha_creacion,
        u.fecha_desactivacion = i.fecha_desactivacion,
        u.fecha_reactivacion = i.fecha_reactivacion
    FROM dbo.cuenta_usuario AS u
    JOIN inserted AS i ON i.id_cuenta_usuario = u.id_cuenta_usuario;
    -- Registra cada intento de cambiar el identificador (NULL contra valor cuenta como cambio) xd
    INSERT INTO dbo.bitacora_evento_cuenta
        (id_cuenta_usuario, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, motivo)
    SELECT u.id_cuenta_usuario, 'identifier_change_rejected', u.identificador_institucional,
           LEFT(i.identificador_institucional, 100), 'system', NULL,
           N'Intento de modificar el identificador institucional rechazado'
    FROM dbo.cuenta_usuario AS u
    JOIN inserted AS i ON i.id_cuenta_usuario = u.id_cuenta_usuario
    WHERE ISNULL(i.identificador_institucional, N'') <> ISNULL(u.identificador_institucional, N'')
       OR (i.identificador_institucional IS NULL AND u.identificador_institucional IS NOT NULL)
       OR (i.identificador_institucional IS NOT NULL AND u.identificador_institucional IS NULL);
END;
GO

-- ===== Origen: 002_catalogos.sql ===== xd
-- Catálogos fijos: rol, turno, estado_cita, politica_cancelacion y especialidad. xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para índices filtrados cuando se usa sqlcmd sin -I xd
GO

-- Roles (id explícito, sin identity); los códigos quedan en inglés como en el diccionario. xd
INSERT INTO dbo.rol (id_rol, codigo, nombre, prefijo_acceso) VALUES
    (1, 'patient',       N'Paciente',      NULL),
    (2, 'doctor',        N'Médico',        'DOC'),
    (3, 'receptionist',  N'Recepcionista', 'REC'),
    (4, 'cashier',       N'Cajero',        'CAJ'),
    (5, 'administrator', N'Administrador', 'ADM');
GO

-- Turnos del hospital (D-32): el nocturno cruza la medianoche y no admite consultas. xd
INSERT INTO dbo.turno (id_turno, codigo, nombre, hora_inicio, hora_fin, cruza_medianoche, permite_consultas, permite_servicios) VALUES
    (1, 'morning',   N'Matutino',   '07:00', '14:00', 0, 1, 1),
    (2, 'afternoon', N'Vespertino', '14:00', '21:00', 0, 1, 1),
    (3, 'night',     N'Nocturno',   '21:00', '07:00', 1, 0, 1);
GO

-- Estados de la cita (lienzo del paciente, D-86); del 3 al 8 son terminales. xd
INSERT INTO dbo.estado_cita (id_estado_cita, nombre, es_terminal) VALUES
    (1, N'Agendada pendiente de pago',  0),
    (2, N'Pagada pendiente por atender', 0),
    (3, N'Cancelada por falta de pago', 1),
    (4, N'Cancelada por el paciente',   1),
    (5, N'Cancelada por el doctor',     1),
    (6, N'Atendida',                    1),
    (7, N'No acudió',                   1),
    (8, N'Atención incompleta',         1);
GO

-- Política de cancelación vigente de las consultas. xd
INSERT INTO dbo.politica_cancelacion
    (nombre, horas_min_reembolso_total, horas_min_reembolso_parcial,
     porcentaje_reembolso_total, porcentaje_reembolso_parcial, porcentaje_reembolso_tardio,
     fecha_vigencia_inicio, fecha_vigencia_fin)
VALUES (N'Consultas (48 h y 24 h)', 48, 24, 100.00, 50.00, 0.00, '2026-01-01', NULL);
GO

-- Especialidades activas con su precio de consulta en MXN. xd
INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta, activo) VALUES
    (N'Cardiología',     'CAR', 850.00, 1),
    (N'Dermatología',    'DER', 700.00, 1),
    (N'Ginecología',     'GIN', 750.00, 1),
    (N'Medicina general','MGE', 500.00, 1),
    (N'Nefrología',      'NEF', 900.00, 1),
    (N'Nutrición',       'NUT', 550.00, 1),
    (N'Oftalmología',    'OFT', 800.00, 1),
    (N'Oncología',       'ONC', 950.00, 1),
    (N'Ortopedia',       'ORT', 800.00, 1),
    (N'Pediatría',       'PED', 600.00, 1);
GO

-- ===== Origen: 003_funciones.sql ===== xd
/*
  003_funciones.sql xd
  Funciones de la base Hospital: reglas de tiempo, nombres, edad, reembolso, horarios del doctor y total de venta xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER xd
  Ninguna funcion lee el reloj; las vistas y los procedimientos pasan la referencia xd
  Hora local del hospital = UTC menos 6 horas fijas, igual que app/server/time.ts xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Se borran primero las funciones con SCHEMABINDING que dependen de las auxiliares, para poder volver a correr el archivo (error 3729) xd
DROP FUNCTION IF EXISTS dbo.fn_bloque_para_inicio, dbo.fn_limite_tres_meses, dbo.fn_nombre_doctor;
GO

-- Hora local a partir de un instante UTC; unico lugar donde se resta el desfase xd
CREATE OR ALTER FUNCTION dbo.fn_hora_local (@utc datetime2(3))
RETURNS datetime2(3)
WITH SCHEMABINDING
AS
BEGIN
    RETURN DATEADD(hour, -6, @utc);
END;
GO

-- Instante UTC a partir de una hora local; unico lugar donde se suma el desfase xd
CREATE OR ALTER FUNCTION dbo.fn_utc_desde_local (@local datetime2(3))
RETURNS datetime2(3)
WITH SCHEMABINDING
AS
BEGIN
    RETURN DATEADD(hour, 6, @local);
END;
GO

-- Dia de la semana ISO (1 = lunes), independiente de DATEFIRST xd
CREATE OR ALTER FUNCTION dbo.fn_dia_semana_iso (@fecha date)
RETURNS tinyint
WITH SCHEMABINDING
AS
BEGIN
    -- 1900-01-01 fue lunes xd
    RETURN CAST(DATEDIFF(day, CONVERT(date, '19000101', 112), @fecha) % 7 + 1 AS tinyint);
END;
GO

-- Limite de tres meses (D-74): instante UTC de la medianoche local del dia siguiente al ultimo dia agendable xd
-- Un inicio es demasiado lejano cuando inicio_utc >= esta funcion xd
CREATE OR ALTER FUNCTION dbo.fn_limite_tres_meses (@referencia_utc datetime2(3))
RETURNS datetime2(3)
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @ultimo_dia date = DATEADD(month, 3, CAST(dbo.fn_hora_local(@referencia_utc) AS date));
    RETURN dbo.fn_utc_desde_local(CAST(DATEADD(day, 1, @ultimo_dia) AS datetime2(3)));
END;
GO

-- Titulo del personal segun el sexo de la CURP (posicion 11); el empleado no tiene columna de genero xd
CREATE OR ALTER FUNCTION dbo.fn_titulo_personal (@curp char(18))
RETURNS varchar(6)
WITH SCHEMABINDING
AS
BEGIN
    RETURN CASE SUBSTRING(@curp, 11, 1) WHEN 'H' THEN 'Dr.' WHEN 'M' THEN 'Dra.' ELSE 'Dr(a).' END;
END;
GO

-- Nombre completo del doctor con su titulo xd
CREATE OR ALTER FUNCTION dbo.fn_nombre_doctor (@id_doctor int)
RETURNS nvarchar(200)
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @nombre nvarchar(200);
    SELECT @nombre = dbo.fn_titulo_personal(e.curp) + N' ' + e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'')
    FROM dbo.empleado AS e
    WHERE e.id_empleado = @id_doctor;
    RETURN @nombre;
END;
GO

-- Anios cumplidos a la fecha de referencia; quien nacio un 29 de febrero cumple el 1 de marzo en anios no bisiestos xd
CREATE OR ALTER FUNCTION dbo.fn_edad_paciente (@fecha_nacimiento date, @fecha_referencia date)
RETURNS int
WITH SCHEMABINDING
AS
BEGIN
    RETURN DATEDIFF(year, @fecha_nacimiento, @fecha_referencia)
        - CASE WHEN MONTH(@fecha_referencia) * 100 + DAY(@fecha_referencia) < MONTH(@fecha_nacimiento) * 100 + DAY(@fecha_nacimiento) THEN 1 ELSE 0 END;
END;
GO

-- Porcentaje de reembolso segun las horas que faltan para la cita y la politica indicada xd
CREATE OR ALTER FUNCTION dbo.fn_porcentaje_reembolso (@fecha_cancelacion datetime2(3), @fecha_inicio datetime2(3), @id_politica_cancelacion smallint)
RETURNS decimal(5,2)
WITH SCHEMABINDING
AS
BEGIN
    -- Se compara en milisegundos, sin redondear las horas xd
    DECLARE @ms bigint = DATEDIFF_BIG(millisecond, @fecha_cancelacion, @fecha_inicio);
    DECLARE @porcentaje decimal(5,2);
    SELECT @porcentaje = CASE
            -- Una fecha faltante da NULL, igual que una politica faltante xd
            WHEN @fecha_cancelacion IS NULL OR @fecha_inicio IS NULL THEN CAST(NULL AS decimal(5,2))
            WHEN @fecha_cancelacion >= @fecha_inicio THEN CAST(0.00 AS decimal(5,2))
            WHEN @ms >= CAST(p.horas_min_reembolso_total AS bigint) * 3600000 THEN p.porcentaje_reembolso_total
            WHEN @ms >= CAST(p.horas_min_reembolso_parcial AS bigint) * 3600000 THEN p.porcentaje_reembolso_parcial
            ELSE p.porcentaje_reembolso_tardio
        END
    FROM dbo.politica_cancelacion AS p
    WHERE p.id_politica_cancelacion = @id_politica_cancelacion;
    RETURN @porcentaje;
END;
GO

-- Bloque, consultorio y turno que permiten una cita de 120 minutos con ese inicio; compartida por la agenda y los horarios xd
-- No revisa la rejilla ni los estados activos del doctor y la especialidad; eso lo hace quien la usa xd
CREATE OR ALTER FUNCTION dbo.fn_bloque_para_inicio (@id_doctor int, @inicio_utc datetime2(3))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
(
    SELECT TOP (1) b.id_bloque_horario, b.id_consultorio, t.id_turno
    FROM (SELECT CAST(dbo.fn_hora_local(@inicio_utc) AS date) AS fecha_local,
                 CAST(dbo.fn_hora_local(@inicio_utc) AS time(0)) AS hora_local,
                 dbo.fn_hora_local(@inicio_utc) AS inicio_local,
                 DATEADD(minute, 120, dbo.fn_hora_local(@inicio_utc)) AS fin_local) AS x
    JOIN dbo.bloque_horario AS b
        ON b.id_doctor = @id_doctor
       AND b.dia_semana = dbo.fn_dia_semana_iso(x.fecha_local)
       AND b.fecha_vigencia_inicio <= x.fecha_local
       AND x.fecha_local <= ISNULL(b.fecha_vigencia_fin, '99991231')
       AND x.inicio_local >= DATEADD(second, DATEDIFF(second, '00:00:00', b.hora_inicio), CAST(x.fecha_local AS datetime2(3)))
       AND x.fin_local <= DATEADD(second, DATEDIFF(second, '00:00:00', b.hora_fin), CAST(x.fecha_local AS datetime2(3)))
    JOIN dbo.consultorio AS c
        ON c.id_consultorio = b.id_consultorio AND c.activo = 1
    JOIN dbo.turno AS t
        ON t.permite_consultas = 1 AND t.cruza_medianoche = 0
       AND x.inicio_local >= DATEADD(second, DATEDIFF(second, '00:00:00', t.hora_inicio), CAST(x.fecha_local AS datetime2(3)))
       AND x.fin_local <= DATEADD(second, DATEDIFF(second, '00:00:00', t.hora_fin), CAST(x.fecha_local AS datetime2(3)))
    WHERE NOT EXISTS (SELECT 1 FROM dbo.indisponibilidad_doctor AS i
                      WHERE i.id_doctor = @id_doctor AND i.fecha_inicio <= x.fecha_local AND x.fecha_local <= i.fecha_fin)
    ORDER BY b.id_bloque_horario, t.id_turno
);
GO

-- Horarios libres de un doctor en la rejilla local de 30 minutos entre dos instantes UTC xd
CREATE OR ALTER FUNCTION dbo.fn_horarios_doctor (@id_doctor int, @desde_utc datetime2(3), @hasta_utc datetime2(3), @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    WITH d AS (SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS v(n)),
    numeros AS (
        SELECT d1.n + 10 * d2.n + 100 * d3.n + 1000 * d4.n AS i
        FROM d AS d1 CROSS JOIN d AS d2 CROSS JOIN d AS d3 CROSS JOIN d AS d4
    ),
    base AS (
        -- Primer punto de la rejilla de 30 minutos igual o posterior a desde (2000-01-01 esta en la rejilla) xd
        SELECT (DATEDIFF_BIG(millisecond, '20000101', @desde_utc) + 1799999) / 1800000 AS ranura0
    ),
    candidatos AS (
        SELECT CAST(DATEADD(minute, CAST((b.ranura0 + n.i) * 30 AS int), CAST('20000101' AS datetime2(3))) AS datetime2(3)) AS inicio
        FROM base AS b CROSS JOIN numeros AS n
        WHERE n.i < 4800
    )
    SELECT s.inicio AS fecha_inicio,
           DATEADD(minute, 120, s.inicio) AS fecha_fin,
           bl.id_consultorio,
           bl.id_bloque_horario
    FROM candidatos AS s
    JOIN dbo.doctor AS doc ON doc.id_doctor = @id_doctor AND doc.activo = 1
    JOIN dbo.empleado AS emp ON emp.id_empleado = doc.id_doctor AND emp.activo = 1
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = doc.id_especialidad AND esp.activo = 1
    CROSS APPLY dbo.fn_bloque_para_inicio(@id_doctor, s.inicio) AS bl
    WHERE s.inicio >= @desde_utc
      AND s.inicio < @hasta_utc
      AND s.inicio >= DATEADD(hour, 48, @referencia_utc)
      AND s.inicio < dbo.fn_limite_tres_meses(@referencia_utc)
      AND NOT EXISTS (
          SELECT 1 FROM dbo.cita AS c
          WHERE (c.id_doctor = @id_doctor OR c.id_consultorio = bl.id_consultorio)
            AND (c.id_estado_cita = 2 OR (c.id_estado_cita = 1 AND c.fecha_limite_pago >= @referencia_utc))
            AND c.fecha_inicio < DATEADD(minute, 120, s.inicio)
            AND c.fecha_fin > s.inicio)
);
GO

-- Total de una venta: suma de cantidad por precio unitario de sus lineas xd
CREATE OR ALTER FUNCTION dbo.fn_total_venta (@id_venta int)
RETURNS decimal(12,2)
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @total decimal(12,2);
    SELECT @total = ISNULL(SUM(CAST(lv.cantidad AS decimal(12,2)) * lv.precio_unitario), 0)
    FROM dbo.linea_venta AS lv
    WHERE lv.id_venta = @id_venta;
    RETURN ISNULL(@total, 0);
END;
GO

-- ===== Origen: 004_vistas.sql ===== xd
/*
  004_vistas.sql xd
  Vistas de la base Hospital: citas del paciente, pacientes de la demostracion, agenda del doctor, seguimiento de recepcion y revision del administrador xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER xd
  Estado efectivo: una cita en estado 1 con el plazo de pago vencido se muestra como estado 3 sin linea de captura ni plazo xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Citas del paciente; los alias son los de PatientAppointment en app/shared/contract.ts xd
CREATE OR ALTER VIEW dbo.vw_citas_paciente
AS
SELECT c.id_paciente AS id_paciente,
       c.folio AS folio,
       esp.nombre AS specialty,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       N'Consultorio ' + co.codigo AS room,
       ec.nombre AS status,
       CASE WHEN ef.id_estado = 1 THEN lc.codigo_referencia END AS paymentReference,
       CASE WHEN ef.id_estado = 1 THEN c.fecha_limite_pago END AS paymentDeadline,
       c.precio AS price
FROM dbo.cita AS c
CROSS APPLY (SELECT CASE WHEN c.id_estado_cita = 1 AND c.fecha_limite_pago < CAST(SYSUTCDATETIME() AS datetime2(3)) THEN CAST(3 AS tinyint) ELSE c.id_estado_cita END AS id_estado) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
OUTER APPLY (SELECT TOP (1) l.codigo_referencia
             FROM dbo.linea_captura AS l
             WHERE l.id_cita = c.id_cita
             ORDER BY l.id_linea_captura DESC) AS lc;
GO

-- Pacientes que pueden agendar desde la app: con cuenta propia o menores de 18 con tutor activo que tiene cuenta xd
CREATE OR ALTER VIEW dbo.vw_pacientes_demo
AS
SELECT p.id_paciente AS id,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS name,
       CONVERT(char(10), p.fecha_nacimiento, 23) AS birthDate
FROM dbo.paciente AS p
WHERE p.id_cuenta_usuario IS NOT NULL
   OR (dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)) < 18
       AND EXISTS (SELECT 1
                   FROM dbo.paciente_tutor AS pt
                   JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                   WHERE pt.id_paciente = p.id_paciente AND pt.activo = 1 AND t.id_cuenta_usuario IS NOT NULL));
GO

-- Agenda del doctor con la hora local del hospital y el estado efectivo xd
CREATE OR ALTER VIEW dbo.vw_agenda_doctor
AS
SELECT c.id_doctor AS id_doctor,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       esp.nombre AS especialidad,
       c.id_cita AS id_cita,
       c.folio AS folio,
       c.id_paciente AS id_paciente,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS fecha_local,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)) AS hora_inicio_local,
       CAST(dbo.fn_hora_local(c.fecha_fin) AS time(0)) AS hora_fin_local,
       co.codigo AS consultorio,
       ef.id_estado AS id_estado_cita,
       ec.nombre AS estado,
       c.precio AS precio
FROM dbo.cita AS c
CROSS APPLY (SELECT CASE WHEN c.id_estado_cita = 1 AND c.fecha_limite_pago < CAST(SYSUTCDATETIME() AS datetime2(3)) THEN CAST(3 AS tinyint) ELSE c.id_estado_cita END AS id_estado) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio;
GO

-- Seguimiento de recepcion (D-24, D-43): citas pagadas sin llegada a los 15 minutos y citas pagadas con llegada sin receta emitida xd
CREATE OR ALTER VIEW dbo.vw_seguimiento_recepcion
AS
SELECT x.tipo_seguimiento AS tipo_seguimiento,
       c.id_cita AS id_cita,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS consultorio,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS fecha_local,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)) AS hora_inicio_local,
       DATEDIFF(minute, c.fecha_inicio, SYSUTCDATETIME()) AS minutos_transcurridos
FROM dbo.cita AS c
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
CROSS APPLY (SELECT CASE
                 WHEN NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND DATEADD(minute, 15, c.fecha_inicio) < SYSUTCDATETIME()
                     THEN N'Sin llegada a 15 minutos'
                 WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND c.fecha_fin < SYSUTCDATETIME()
                      AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita AND r.estado = 'issued')
                     THEN N'Pagada sin desenlace'
             END AS tipo_seguimiento) AS x
WHERE c.id_estado_cita = 2
  AND x.tipo_seguimiento IS NOT NULL;
GO

-- Revision del administrador (D-47): anulaciones pendientes, incidencias abiertas y servicios personalizados repetidos xd
CREATE OR ALTER VIEW dbo.vw_revision_administrador
AS
SELECT N'Anulación de venta' AS tipo_revision,
       s.id_solicitud_anulacion_venta AS id_referencia,
       s.fecha_solicitud AS fecha,
       CAST(s.motivo AS nvarchar(500)) AS descripcion,
       1 AS ocurrencias,
       CAST(s.estado AS nvarchar(20)) AS estado
FROM dbo.solicitud_anulacion_venta AS s
WHERE s.estado = 'pending'
UNION ALL
SELECT N'Incidencia de venta',
       i.id_incidencia_venta,
       i.fecha_reporte,
       i.descripcion,
       1,
       CAST(i.estado_revision AS nvarchar(20))
FROM dbo.incidencia_venta AS i
WHERE i.estado_revision = 'open'
UNION ALL
SELECT N'Servicio personalizado repetido',
       MIN(ss.id_solicitud_servicio),
       MAX(ss.fecha_creacion),
       CAST(LOWER(LTRIM(RTRIM(ss.descripcion_personalizada))) AS nvarchar(500)),
       COUNT(*),
       CAST(N'repetido' AS nvarchar(20))
FROM dbo.solicitud_servicio AS ss
JOIN dbo.servicio AS sv ON sv.id_servicio = ss.id_servicio
WHERE sv.es_personalizado = 1
  AND ss.descripcion_personalizada IS NOT NULL
  AND LTRIM(RTRIM(ss.descripcion_personalizada)) <> N''  -- ignora descripciones vacías o en blanco xd
GROUP BY LOWER(LTRIM(RTRIM(ss.descripcion_personalizada)))
HAVING COUNT(*) >= 2;
GO

-- ===== Origen: 005_procedimientos.sql ===== xd
/*
  005_procedimientos.sql xd
  Procedimientos de la base Hospital: vencimiento de citas, agenda de citas y listados de la agenda xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER xd
  Los errores de negocio se lanzan con THROW 51001 a 51009 (misma tabla que app/server/errors.ts) xd
  El procedimiento interno recibe la referencia de tiempo para poder probarlo con fechas fijas xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Vence las citas pendientes de pago cuyo plazo ya paso: cita, linea de captura y bitacora cubren el mismo conjunto xd
-- Ademas de doctor y paciente acepta un consultorio opcional (al final) para liberar horarios retenidos por otro doctor xd
CREATE OR ALTER PROCEDURE dbo.usp_vencer_citas
    @fecha_referencia datetime2(3) = NULL,
    @id_doctor int = NULL,
    @id_paciente int = NULL,
    @id_consultorio smallint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int;
    DECLARE @ref datetime2(3);
    DECLARE @vencidas TABLE (
        id_cita int NOT NULL,
        folio varchar(20) NOT NULL,
        fecha_inicio datetime2(3) NOT NULL,
        id_especialidad smallint NOT NULL,
        precio decimal(12,2) NOT NULL,
        id_politica_cancelacion smallint NOT NULL
    );
    BEGIN TRY
        IF @propia = 1 BEGIN TRANSACTION;
        -- Candado global de la agenda; si ya se tiene dentro de la reserva, se vuelve a pedir sin problema xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
        IF @rc < 0 THROW 51001, N'No se pudo reservar el horario.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        UPDATE c
        SET c.id_estado_cita = 3,
            c.fecha_cancelacion = @ref,
            c.derecho_reembolso = 0.00
        OUTPUT inserted.id_cita, inserted.folio, inserted.fecha_inicio, inserted.id_especialidad, inserted.precio, inserted.id_politica_cancelacion
        INTO @vencidas (id_cita, folio, fecha_inicio, id_especialidad, precio, id_politica_cancelacion)
        FROM dbo.cita AS c
        WHERE c.id_estado_cita = 1
          AND c.fecha_limite_pago < @ref
          AND (   (@id_doctor IS NULL AND @id_paciente IS NULL AND @id_consultorio IS NULL)
               OR c.id_doctor = @id_doctor
               OR c.id_paciente = @id_paciente
               OR c.id_consultorio = @id_consultorio);

        UPDATE lc
        SET lc.estado = 'expired'
        FROM dbo.linea_captura AS lc
        JOIN @vencidas AS v ON v.id_cita = lc.id_cita;

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        SELECT v.id_cita, v.folio, @ref, 1, 3, v.fecha_inicio,
               v.id_especialidad, v.precio, v.id_politica_cancelacion, 0, 'system', NULL,
               N'Vencimiento del plazo de pago de 8 horas.'
        FROM @vencidas AS v;

        IF @propia = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Reserva interna con referencia de tiempo explicita; no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita_con_referencia
    @id_paciente int,
    @id_doctor int,
    @id_especialidad smallint,
    @fecha_inicio_utc datetime2(3),
    @fecha_referencia datetime2(3) = NULL,
    @id_cuenta_agenda int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @msg nvarchar(500);
    DECLARE @ref datetime2(3), @fecha_local_ref date;
    DECLARE @nacimiento date, @pac_activo bit, @cta_paciente int, @cta_tutor int;
    DECLARE @doc_especialidad smallint, @doc_activo bit, @emp_activo bit, @atiende_menores bit;
    DECLARE @esp_codigo char(3), @esp_activa bit, @precio decimal(12,2);
    DECLARE @es_menor_ref bit, @cuenta int, @es_recepcion bit;
    DECLARE @fecha_local_inicio date, @edad_inicio int;
    DECLARE @id_consultorio smallint, @id_turno tinyint;
    DECLARE @id_politica smallint, @folio_previo varchar(20);
    DECLARE @n int, @folio varchar(20), @id_cita int, @codigo char(20), @fin datetime2(3), @limite datetime2(3);
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego doctor y paciente xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
        IF @rc < 0 THROW 51001, N'No se pudo reservar el horario.', 1;

        -- Parametros obligatorios; se revisan antes de armar los nombres de los candados xd
        IF @id_paciente IS NULL OR @id_doctor IS NULL OR @id_especialidad IS NULL OR @fecha_inicio_utc IS NULL
            THROW 51009, N'Faltan datos obligatorios para agendar la cita.', 1;

        SET @recurso = N'cita_doctor_' + CAST(@id_doctor AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
        IF @rc < 0 THROW 51001, N'No se pudo reservar el horario.', 1;
        SET @recurso = N'cita_paciente_' + CAST(@id_paciente AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
        IF @rc < 0 THROW 51001, N'No se pudo reservar el horario.', 1;

        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SET @fecha_local_ref = CAST(dbo.fn_hora_local(@ref) AS date);
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_doctor = @id_doctor, @id_paciente = @id_paciente;

        -- Validaciones de forma y existencia (51009) xd
        IF DATEPART(minute, @fecha_inicio_utc) NOT IN (0, 30) OR DATEPART(second, @fecha_inicio_utc) <> 0 OR DATEPART(millisecond, @fecha_inicio_utc) <> 0
            THROW 51009, N'La hora de inicio debe estar en la rejilla de 30 minutos.', 1;

        SELECT @nacimiento = p.fecha_nacimiento, @pac_activo = p.activo, @cta_paciente = p.id_cuenta_usuario
        FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF @nacimiento IS NULL THROW 51009, N'El paciente no existe.', 1;

        SELECT @doc_especialidad = d.id_especialidad, @doc_activo = d.activo, @emp_activo = e.activo, @atiende_menores = d.atiende_menores
        FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
        WHERE d.id_doctor = @id_doctor;
        IF @doc_especialidad IS NULL THROW 51009, N'El doctor no existe.', 1;

        SELECT @esp_codigo = s.codigo_institucional, @esp_activa = s.activo, @precio = s.precio_consulta
        FROM dbo.especialidad AS s WHERE s.id_especialidad = @id_especialidad;
        IF @esp_codigo IS NULL THROW 51009, N'La especialidad no existe.', 1;
        IF @doc_especialidad <> @id_especialidad THROW 51009, N'El doctor no pertenece a la especialidad indicada.', 1;

        -- Cuenta que agenda: recepcion (cualquier paciente), el propio paciente o el tutor activo de un menor xd
        SELECT @cta_tutor = t.id_cuenta_usuario
        FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
        WHERE pt.id_paciente = @id_paciente AND pt.activo = 1;
        SET @es_menor_ref = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @fecha_local_ref) < 18 THEN 1 ELSE 0 END;

        IF @id_cuenta_agenda IS NOT NULL
        BEGIN
            SELECT @cuenta = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            WHERE cu.id_cuenta_usuario = @id_cuenta_agenda AND cu.activo = 1
              AND (r.codigo = 'receptionist'
                   OR cu.id_cuenta_usuario = @cta_paciente
                   OR (cu.id_cuenta_usuario = @cta_tutor AND @es_menor_ref = 1));
        END
        ELSE
        BEGIN
            SELECT @cuenta = cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu
            WHERE cu.id_cuenta_usuario = @cta_paciente AND cu.activo = 1;
            IF @cuenta IS NULL AND @es_menor_ref = 1
                SELECT @cuenta = cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu
                WHERE cu.id_cuenta_usuario = @cta_tutor AND cu.activo = 1;
            -- Un paciente inactivo conserva su cuenta propia en cualquier estado, para que falle con 51007 y no con 51009 xd
            IF @cuenta IS NULL AND @pac_activo = 0 AND @cta_paciente IS NOT NULL
                SET @cuenta = @cta_paciente;
        END;
        IF @cuenta IS NULL THROW 51009, N'No hay una cuenta autorizada para agendar la cita de este paciente.', 1;
        SELECT @es_recepcion = CASE WHEN r.codigo = 'receptionist' THEN 1 ELSE 0 END
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.id_cuenta_usuario = @cuenta;

        -- Reglas de negocio, en orden: gana la primera que falle xd
        IF @pac_activo = 0 THROW 51007, N'El paciente no esta activo.', 1;
        IF @doc_activo = 0 OR @emp_activo = 0 OR @esp_activa = 0 THROW 51008, N'El medico o la especialidad no esta disponible.', 1;

        SET @fecha_local_inicio = CAST(dbo.fn_hora_local(@fecha_inicio_utc) AS date);
        SET @edad_inicio = dbo.fn_edad_paciente(@nacimiento, @fecha_local_inicio);
        IF @edad_inicio < 18
        BEGIN
            IF @esp_codigo <> 'PED' AND @atiende_menores = 0
                THROW 51006, N'El medico no atiende menores de edad.', 1;
        END
        ELSE IF @esp_codigo = 'PED'
            THROW 51006, N'Pediatria solo atiende a menores de edad.', 1;

        SELECT @id_consultorio = b.id_consultorio, @id_turno = b.id_turno
        FROM dbo.fn_bloque_para_inicio(@id_doctor, @fecha_inicio_utc) AS b;
        IF @id_consultorio IS NULL THROW 51002, N'El horario esta fuera de la agenda del medico.', 1;

        IF @fecha_inicio_utc < DATEADD(hour, 48, @ref)
            THROW 51003, N'La cita debe agendarse con al menos 48 horas de anticipacion.', 1;
        IF @fecha_inicio_utc >= dbo.fn_limite_tres_meses(@ref)
            THROW 51004, N'La cita no puede agendarse con mas de 3 meses de anticipacion.', 1;

        -- Candado del consultorio y liberacion de retenciones vencidas que lo ocupan xd
        SET @recurso = N'cita_consultorio_' + CAST(@id_consultorio AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
        IF @rc < 0 THROW 51001, N'No se pudo reservar el horario.', 1;
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_consultorio = @id_consultorio;

        SET @folio_previo = NULL;
        SELECT TOP (1) @folio_previo = c.folio FROM dbo.cita AS c
        WHERE c.id_paciente = @id_paciente AND c.id_doctor = @id_doctor
          AND (c.id_estado_cita = 2 OR (c.id_estado_cita = 1 AND c.fecha_limite_pago >= @ref))
        ORDER BY c.fecha_inicio;
        IF @folio_previo IS NOT NULL
        BEGIN
            SET @msg = CONCAT(N'Ya existe una cita pendiente con este medico (folio ', @folio_previo, N').');
            THROW 51005, @msg, 1;
        END;

        SET @fin = DATEADD(minute, 120, @fecha_inicio_utc);
        SET @folio_previo = NULL;
        SELECT TOP (1) @folio_previo = c.folio FROM dbo.cita AS c
        WHERE (c.id_doctor = @id_doctor OR c.id_consultorio = @id_consultorio OR c.id_paciente = @id_paciente)
          AND (c.id_estado_cita = 2 OR (c.id_estado_cita = 1 AND c.fecha_limite_pago >= @ref))
          AND c.fecha_inicio < @fin AND c.fecha_fin > @fecha_inicio_utc
        ORDER BY c.fecha_inicio;
        IF @folio_previo IS NOT NULL
        BEGIN
            SET @msg = CONCAT(N'El horario ya esta ocupado (folio ', @folio_previo, N').');
            THROW 51001, @msg, 1;
        END;

        -- Altas: cita, linea de captura y bitacora xd
        SELECT TOP (1) @id_politica = pc.id_politica_cancelacion
        FROM dbo.politica_cancelacion AS pc
        WHERE pc.fecha_vigencia_inicio <= @fecha_local_ref AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= @fecha_local_ref)
        ORDER BY pc.fecha_vigencia_inicio DESC;
        IF @id_politica IS NULL THROW 51009, N'No hay una politica de cancelacion vigente.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_folio_cita;
        SET @folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(@ref)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
        SET @limite = DATEADD(hour, 8, @ref);

        INSERT INTO dbo.cita
            (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
             fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
        VALUES
            (@folio, @id_paciente, @id_doctor, @id_especialidad, @id_consultorio, @id_turno, @id_politica, 1,
             @fecha_inicio_utc, @fin, @precio, @limite, @cuenta, @ref);
        SET @id_cita = SCOPE_IDENTITY();

        SET @codigo = '048261203301' + RIGHT('00000000' + CAST(NEXT VALUE FOR dbo.seq_linea_captura AS varchar(20)), 8);
        INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado)
        VALUES (@id_cita, @codigo, @precio, 'MXN', @ref, @limite, 'issued');

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        VALUES
            (@id_cita, @folio, @ref, NULL, 1, @fecha_inicio_utc,
             @id_especialidad, @precio, @id_politica, 0,
             CASE WHEN @es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END, @cuenta,
             CASE WHEN @es_recepcion = 1 THEN N'Agendada por recepción; plazo de pago de 8 horas.' ELSE N'Agendada en línea; plazo de pago de 8 horas.' END);

        SELECT @folio AS folio,
               (SELECT ec.nombre FROM dbo.estado_cita AS ec WHERE ec.id_estado_cita = 1) AS status,
               @codigo AS paymentReference,
               @limite AS paymentDeadline,
               @precio AS price;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @numero int = ERROR_NUMBER();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera por el mismo horario xd
        IF @numero IN (2601, 2627) THROW 51001, N'El horario ya esta ocupado.', 1;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada de la aplicacion: convierte el instante a UTC y reserva con la hora real xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita
    @id_paciente int,
    @id_doctor int,
    @id_especialidad smallint,
    @fecha_inicio datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    IF @fecha_inicio IS NULL THROW 51009, N'Falta la fecha de inicio de la cita.', 1;
    DECLARE @inicio_utc datetime2(3) = CONVERT(datetime2(3), SWITCHOFFSET(@fecha_inicio, '+00:00'));
    EXEC dbo.usp_agendar_cita_con_referencia
        @id_paciente = @id_paciente, @id_doctor = @id_doctor, @id_especialidad = @id_especialidad,
        @fecha_inicio_utc = @inicio_utc, @fecha_referencia = NULL, @id_cuenta_agenda = NULL;
END;
GO

-- Especialidades activas; con paciente, solo las que puede usar dentro de la ventana de reserva (D-69) xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_especialidades
    @id_paciente int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME();
    DECLARE @nacimiento date, @menor_inicio bit = 0, @adulto_fin bit = 0;
    DECLARE @inicio_ventana date = CAST(dbo.fn_hora_local(DATEADD(hour, 48, @ref)) AS date);
    DECLARE @fin_ventana date = DATEADD(day, -1, CAST(dbo.fn_hora_local(dbo.fn_limite_tres_meses(@ref)) AS date));
    IF @id_paciente IS NOT NULL
    BEGIN
        SELECT @nacimiento = p.fecha_nacimiento FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF @nacimiento IS NULL THROW 51009, N'El paciente no existe.', 1;
        SET @menor_inicio = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @inicio_ventana) < 18 THEN 1 ELSE 0 END;
        SET @adulto_fin = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @fin_ventana) >= 18 THEN 1 ELSE 0 END;
    END;

    SELECT e.id_especialidad AS id, e.codigo_institucional AS code, e.nombre AS name, e.precio_consulta AS price
    FROM dbo.especialidad AS e
    WHERE e.activo = 1
      AND (@id_paciente IS NULL
           OR (e.codigo_institucional = 'PED' AND @menor_inicio = 1)
           OR (e.codigo_institucional <> 'PED'
               AND (@adulto_fin = 1
                    OR (@menor_inicio = 1 AND EXISTS (
                            SELECT 1 FROM dbo.doctor AS d JOIN dbo.empleado AS em ON em.id_empleado = d.id_doctor
                            WHERE d.id_especialidad = e.id_especialidad AND d.activo = 1 AND em.activo = 1 AND d.atiende_menores = 1)))))
    ORDER BY e.nombre;
END;
GO

-- Doctores activos de una especialidad con su turno y sus dias; con paciente se filtra por edad en la ventana xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_doctores
    @id_especialidad smallint,
    @id_paciente int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = SYSUTCDATETIME();
    DECLARE @hoy date = CAST(dbo.fn_hora_local(@ref) AS date);
    DECLARE @nacimiento date, @menor_inicio bit = 0, @adulto_fin bit = 0;
    DECLARE @inicio_ventana date = CAST(dbo.fn_hora_local(DATEADD(hour, 48, @ref)) AS date);
    DECLARE @fin_ventana date = DATEADD(day, -1, CAST(dbo.fn_hora_local(dbo.fn_limite_tres_meses(@ref)) AS date));
    DECLARE @es_ped bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.especialidad AS s WHERE s.id_especialidad = @id_especialidad AND s.codigo_institucional = 'PED') THEN 1 ELSE 0 END;
    IF @id_paciente IS NOT NULL
    BEGIN
        SELECT @nacimiento = p.fecha_nacimiento FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        IF @nacimiento IS NULL THROW 51009, N'El paciente no existe.', 1;
        SET @menor_inicio = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @inicio_ventana) < 18 THEN 1 ELSE 0 END;
        SET @adulto_fin = CASE WHEN dbo.fn_edad_paciente(@nacimiento, @fin_ventana) >= 18 THEN 1 ELSE 0 END;
    END;

    SELECT d.id_doctor AS id,
           dbo.fn_nombre_doctor(d.id_doctor) AS name,
           CASE WHEN x.matutino = 1 AND x.vespertino = 1 THEN N'Matutino y vespertino'
                WHEN x.matutino = 1 THEN N'Matutino'
                WHEN x.vespertino = 1 THEN N'Vespertino'
                ELSE N'' END AS shift,
           ISNULL(x.dias, N'') AS days
    FROM dbo.doctor AS d
    JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor AND e.activo = 1
    OUTER APPLY (
        SELECT MAX(nd.m) AS matutino, MAX(nd.v) AS vespertino,
               STRING_AGG(nd.nombre_dia, N',') WITHIN GROUP (ORDER BY nd.dia) AS dias
        FROM (
            SELECT b.dia_semana AS dia,
                   CHOOSE(b.dia_semana, N'Lunes', N'Martes', N'Miércoles', N'Jueves', N'Viernes', N'Sábado', N'Domingo') AS nombre_dia,
                   MAX(CASE WHEN t.codigo = 'morning' THEN 1 ELSE 0 END) AS m,
                   MAX(CASE WHEN t.codigo = 'afternoon' THEN 1 ELSE 0 END) AS v
            FROM dbo.bloque_horario AS b
            JOIN dbo.turno AS t ON t.id_turno = b.id_turno
            WHERE b.id_doctor = d.id_doctor AND (b.fecha_vigencia_fin IS NULL OR b.fecha_vigencia_fin >= @hoy)
            GROUP BY b.dia_semana
        ) AS nd
    ) AS x
    WHERE d.id_especialidad = @id_especialidad
      AND d.activo = 1
      AND (@id_paciente IS NULL
           OR (@es_ped = 1 AND @menor_inicio = 1)
           OR (@es_ped = 0 AND (@adulto_fin = 1 OR d.atiende_menores = 1)))
    ORDER BY name;
END;
GO

-- Horarios libres de un doctor en un dia local, como instantes UTC xd
CREATE OR ALTER PROCEDURE dbo.usp_horarios_doctor
    @id_doctor int,
    @fecha date
AS
BEGIN
    SET NOCOUNT ON;
    SELECT h.fecha_inicio AS startAt, h.fecha_fin AS endAt
    FROM dbo.fn_horarios_doctor(
            @id_doctor,
            dbo.fn_utc_desde_local(CAST(@fecha AS datetime2(3))),
            dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(@fecha AS datetime2(3)))),
            SYSUTCDATETIME()) AS h
    ORDER BY h.fecha_inicio;
END;
GO
