-- ARCHIVO GENERADO: no lo edite a mano. xd
-- Regenérelo con: python3 scripts/db_build_script.py xd
-- Archivos de origen, en orden: xd
--   001_tablas.sql xd
--   002_catalogos.sql xd
--   003_funciones.sql xd
--   004_vistas.sql xd
--   005_procedimientos.sql xd
--   006_permisos.sql xd
--   007_datos_prueba.sql xd
--   008_llegadas.sql xd
--   009_cancelaciones.sql xd
--   010_solicitudes_cancelacion.sql xd
--   011_catalogos_admin.sql xd
--   012_ventas_caja.sql xd
--   013_identidad_sesiones.sql xd
--   014_pagos_en_linea.sql xd
--   015_corte_identidad.sql xd
--   016_registro_personas.sql xd
--   017_listas_llegadas.sql xd
--   018_consultas.sql xd
--   019_servicios.sql xd
--   020_administracion_lecturas.sql xd
--   021_d94_servicios_hospital.sql xd
--   022_disparador_insercion_bitacora.sql xd
--   023_integracion_barridos.sql xd
--   024_orden_candados_identidad.sql xd
--   025_revision_final.sql xd
--   026_integracion_servicios.sql xd
--   027_personal_horarios.sql xd
--   028_perfil_alta_paciente.sql xd
--   029_reposicion_gratuita.sql xd
--   030_administracion_revision.sql xd
--   031_integracion_servicios_hospital.sql xd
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
    documento_identidad_otro nvarchar(60) NULL, -- Ajuste de lienzo REC-14 xd
    id_tutor int NULL,
    notas nvarchar(300) NULL,
    CONSTRAINT pk_llegada PRIMARY KEY (id_llegada),
    CONSTRAINT fk_llegada_id_cita FOREIGN KEY (id_cita) REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_llegada_id_solicitud_servicio FOREIGN KEY (id_solicitud_servicio) REFERENCES dbo.solicitud_servicio (id_solicitud_servicio),
    CONSTRAINT fk_llegada_id_cuenta_registra FOREIGN KEY (id_cuenta_registra) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
    CONSTRAINT fk_llegada_id_tutor FOREIGN KEY (id_tutor) REFERENCES dbo.tutor (id_tutor),
    CONSTRAINT ck_llegada_un_solo_destino CHECK ((id_cita IS NULL AND id_solicitud_servicio IS NOT NULL) OR (id_cita IS NOT NULL AND id_solicitud_servicio IS NULL)),
    CONSTRAINT ck_llegada_documento_valido CHECK (tipo_documento_identidad IN ('ine', 'passport', 'other')),
    CONSTRAINT ck_llegada_documento_otro CHECK ((tipo_documento_identidad = 'other' AND documento_identidad_otro IS NOT NULL AND LEN(LTRIM(RTRIM(documento_identidad_otro))) > 0) OR (tipo_documento_identidad <> 'other' AND documento_identidad_otro IS NULL)) -- Ajuste de lienzo REC-14 xd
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
    (N'Ortopedia',       'ORT', 875.00, 1), -- PROVISIONAL (lectura de la hoja del proyecto: 10 especialidades con costos distintos); era 800.00, igual que Oftalmologia, xd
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
        -- Primer punto de la rejilla de 30 minutos igual o posterior al mayor entre desde y referencia + 48 h, para que el tope cubra toda la ventana reservable (2000-01-01 esta en la rejilla) xd
        SELECT (DATEDIFF_BIG(millisecond, '20000101',
                    CASE WHEN @desde_utc > DATEADD(hour, 48, @referencia_utc) THEN @desde_utc ELSE DATEADD(hour, 48, @referencia_utc) END)
                + 1799999) / 1800000 AS ranura0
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

-- Ajuste de lienzo ACC-01 (D-86): horarios libres de todos los doctores activos de una especialidad activa xd
-- No devuelve datos del paciente ni filtra por edad; el agendamiento aplica D-69 xd
CREATE OR ALTER FUNCTION dbo.fn_horarios_especialidad (@id_especialidad smallint, @desde_utc datetime2(3), @hasta_utc datetime2(3), @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT h.fecha_inicio AS fecha_inicio,
           h.fecha_fin AS fecha_fin,
           doc.id_doctor AS id_doctor,
           dbo.fn_nombre_doctor(doc.id_doctor) AS doctor
    FROM dbo.especialidad AS esp
    JOIN dbo.doctor AS doc ON doc.id_especialidad = esp.id_especialidad AND doc.activo = 1
    JOIN dbo.empleado AS emp ON emp.id_empleado = doc.id_doctor AND emp.activo = 1
    CROSS APPLY dbo.fn_horarios_doctor(doc.id_doctor, @desde_utc, @hasta_utc, @referencia_utc) AS h
    WHERE esp.id_especialidad = @id_especialidad AND esp.activo = 1
);
GO

-- Ajuste de lienzo PAC-09: fecha local del primer inicio libre del doctor desde 48 horas despues de la referencia hasta el limite de tres meses; NULL si no hay xd
CREATE OR ALTER FUNCTION dbo.fn_proxima_fecha_doctor (@id_doctor int, @referencia_utc datetime2(3))
RETURNS date
AS
BEGIN
    DECLARE @fecha date;
    SELECT TOP (1) @fecha = CAST(dbo.fn_hora_local(h.fecha_inicio) AS date)
    FROM dbo.fn_horarios_doctor(@id_doctor, DATEADD(hour, 48, @referencia_utc), dbo.fn_limite_tres_meses(@referencia_utc), @referencia_utc) AS h
    ORDER BY h.fecha_inicio;
    RETURN @fecha;
END;
GO

-- Ajuste de lienzo PAC-09: por cada dia local del rango con al menos un inicio libre, cuantos inicios libres hay xd
CREATE OR ALTER FUNCTION dbo.fn_horarios_por_dia (@id_doctor int, @desde date, @hasta date, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT CAST(dbo.fn_hora_local(h.fecha_inicio) AS date) AS fecha_local,
           COUNT(*) AS horarios_libres
    FROM dbo.fn_horarios_doctor(
             @id_doctor,
             dbo.fn_utc_desde_local(CAST(@desde AS datetime2(3))),
             dbo.fn_utc_desde_local(CAST(DATEADD(day, 1, @hasta) AS datetime2(3))),
             @referencia_utc) AS h
    GROUP BY CAST(dbo.fn_hora_local(h.fecha_inicio) AS date)
);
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

-- Esta vista la redefine 009_cancelaciones.sql con el estado efectivo de D-91 (igual vw_agenda_doctor y vw_seguimiento_recepcion) xd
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
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
-- Misma regla que usp_agendar_cita_con_referencia sin cuenta explícita: solo aparece quien tiene una cuenta para agendar, así ningún paciente del selector da 51009 xd
WHERE EXISTS (SELECT 1 FROM dbo.cuenta_usuario AS cu
              WHERE cu.id_cuenta_usuario = p.id_cuenta_usuario AND (cu.activo = 1 OR p.activo = 0))
   OR (m.es_menor = 1
       AND EXISTS (SELECT 1
                   FROM dbo.paciente_tutor AS pt
                   JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
                   JOIN dbo.cuenta_usuario AS ct ON ct.id_cuenta_usuario = t.id_cuenta_usuario
                   WHERE pt.id_paciente = p.id_paciente AND pt.activo = 1 AND (ct.activo = 1 OR p.activo = 0)));
-- Los pacientes inactivos siguen apareciendo a propósito, para mostrar el error 51007 en la demostración xd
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

-- Ajuste de lienzo ADM-25: bitacora de estados de cita con politica, banda aplicada y actor en espanol xd
CREATE OR ALTER VIEW dbo.vw_bitacora_estado_cita
AS
SELECT b.id_bitacora_estado_cita AS id_bitacora_estado_cita,
       b.folio_cita AS folio_cita,
       b.fecha_registro AS fecha_registro,
       CAST(dbo.fn_hora_local(b.fecha_registro) AS datetime2(0)) AS fecha_local,
       ISNULL(ea.nombre, N'Sin estatus (cita nueva)') AS estado_anterior,
       en.nombre AS estado_nuevo,
       pc.nombre AS politica,
       CASE b.id_estado_cita_nuevo
            WHEN 4 THEN CASE WHEN pr.porcentaje IS NULL THEN CAST(NULL AS nvarchar(40))
                             ELSE CASE WHEN pr.porcentaje = FLOOR(pr.porcentaje)
                                       THEN CAST(CAST(pr.porcentaje AS int) AS nvarchar(10))
                                       ELSE CAST(pr.porcentaje AS nvarchar(10)) END + N' %' END
            WHEN 5 THEN N'100 % (cancelación del doctor)'
            WHEN 7 THEN N'Sin reembolso (no acudió)'
            WHEN 3 THEN N'Sin pago'
       END AS banda_aplicada,
       b.monto_reembolsado AS monto_reembolsado,
       CASE b.tipo_actor
            WHEN 'system' THEN CASE WHEN b.id_estado_cita_nuevo = 2 THEN N'Verificación del pago en línea' ELSE N'Proceso automático' END
            WHEN 'patient' THEN N'Paciente'
            WHEN 'doctor' THEN N'Médico'
            WHEN 'receptionist' THEN N'Recepción'
       END AS actor,
       b.motivo AS motivo
FROM dbo.bitacora_estado_cita AS b
JOIN dbo.estado_cita AS en ON en.id_estado_cita = b.id_estado_cita_nuevo
LEFT JOIN dbo.estado_cita AS ea ON ea.id_estado_cita = b.id_estado_cita_anterior
JOIN dbo.politica_cancelacion AS pc ON pc.id_politica_cancelacion = b.id_politica_cancelacion
CROSS APPLY (SELECT dbo.fn_porcentaje_reembolso(b.fecha_registro, b.fecha_inicio_cita, b.id_politica_cancelacion) AS porcentaje) AS pr;
GO

-- ===== Origen: 005_procedimientos.sql ===== xd
/*
  005_procedimientos.sql xd
  Procedimientos de la base Hospital: vencimiento de citas, agenda de citas y listados de la agenda xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER xd
  D-91: la reserva llama a usp_marcar_inasistencias (de 009); una base ya construida vuelve a correr 005, 008 y 009 en ese orden xd
  Los errores de negocio se lanzan con THROW 51001 a 51010 (misma tabla que app/server/errors.ts) xd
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
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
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

-- Marcador de posicion de usp_marcar_inasistencias (D-91) con la misma firma que el real: en el script unico, 007 (semilla) reserva antes de que corra 009,
-- y el aplicativo no ve metadatos de ese procedimiento interno, asi que la reserva lo llama siempre y no con OBJECT_ID. 009 lo reemplaza con el procedimiento
-- real. Solo se crea si falta, para que volver a correr 005 no degrade el real; una base ya construida vuelve a correr 005, 008 y 009 juntos, en ese orden xd
IF OBJECT_ID(N'dbo.usp_marcar_inasistencias', N'P') IS NULL
    EXEC (N'CREATE PROCEDURE dbo.usp_marcar_inasistencias @fecha_referencia datetime2(3) = NULL, @id_paciente int = NULL, @marcadas int = NULL OUTPUT AS BEGIN SET NOCOUNT ON; SET @marcadas = 0; END');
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
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- Parametros obligatorios; se revisan antes de armar los nombres de los candados xd
        IF @id_paciente IS NULL OR @id_doctor IS NULL OR @id_especialidad IS NULL OR @fecha_inicio_utc IS NULL
            THROW 51009, N'Faltan datos obligatorios para agendar la cita.', 1;

        SET @recurso = N'cita_doctor_' + CAST(@id_doctor AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'cita_paciente_' + CAST(@id_paciente AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SET @fecha_local_ref = CAST(dbo.fn_hora_local(@ref) AS date);
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_doctor = @id_doctor, @id_paciente = @id_paciente;
        -- Y la inasistencia automatica de las citas del paciente (D-91, definida en 009): una cita ya sin llegada pasados 15 minutos no bloquea la nueva reserva con 51005 xd
        EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref, @id_paciente = @id_paciente;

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
            -- Igual para el menor inactivo sin cuenta propia: queda la del tutor del vinculo activo en cualquier estado xd
            IF @cuenta IS NULL AND @pac_activo = 0 AND @es_menor_ref = 1 AND @cta_tutor IS NOT NULL
                SET @cuenta = @cta_tutor;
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
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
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
      AND EXISTS (SELECT 1 FROM dbo.especialidad AS esp WHERE esp.id_especialidad = d.id_especialidad AND esp.activo = 1) -- especialidad inactiva no lista doctores xd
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
    DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
    -- Si el dia local completo no puede contener un inicio reservable (48 horas a 3 meses), devuelve el mismo conjunto de columnas vacio; evita el desbordamiento de fechas lejanas xd
    IF @fecha IS NULL
       OR @fecha < CAST(dbo.fn_hora_local(DATEADD(hour, 48, @ahora)) AS date)
       OR @fecha >= CAST(dbo.fn_hora_local(dbo.fn_limite_tres_meses(@ahora)) AS date)
    BEGIN
        SELECT CAST(NULL AS datetime2(3)) AS startAt, CAST(NULL AS datetime2(3)) AS endAt WHERE 1 = 0;
        RETURN;
    END;
    SELECT h.fecha_inicio AS startAt, h.fecha_fin AS endAt
    FROM dbo.fn_horarios_doctor(
            @id_doctor,
            dbo.fn_utc_desde_local(CAST(@fecha AS datetime2(3))),
            dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(@fecha AS datetime2(3)))),
            SYSUTCDATETIME()) AS h
    ORDER BY h.fecha_inicio;
END;
GO

-- ===== Origen: 006_permisos.sql ===== xd
/*
  006_permisos.sql xd
  Identidad de la aplicacion: login app_hospital, usuario y rol rol_portal_paciente con EXECUTE/SELECT solamente (D-51) xd
  El archivo no contiene contrasenas: el login nuevo recibe una aleatoria y la guia explica como fijar la real xd
  Se puede volver a correr: todo tiene guardas o es idempotente xd
*/
USE master;
GO

-- Crea el login con una contrasena aleatoria solo si no existe; si existe no se toca xd
IF SUSER_ID(N'app_hospital') IS NULL
BEGIN
    DECLARE @clave nvarchar(100) = N'Aa1!' + REPLACE(CAST(NEWID() AS nvarchar(36)), N'-', N'') + REPLACE(CAST(NEWID() AS nvarchar(36)), N'-', N'');
    DECLARE @sql nvarchar(max) = N'CREATE LOGIN app_hospital WITH PASSWORD = N''' + @clave + N''', CHECK_POLICY = OFF, DEFAULT_DATABASE = Hospital;';
    EXEC (@sql);
    PRINT N'Login app_hospital creado con contrasena aleatoria: fije la real con ALTER LOGIN app_hospital WITH PASSWORD = N''...''; xd';
END
ELSE
    PRINT N'El login app_hospital ya existe y no se modifica xd';
GO

USE Hospital;
GO

-- Usuario de la base ligado al login xd
IF USER_ID(N'app_hospital') IS NULL
    CREATE USER app_hospital FOR LOGIN app_hospital;
GO

-- Rol del portal del paciente xd
IF DATABASE_PRINCIPAL_ID(N'rol_portal_paciente') IS NULL
    CREATE ROLE rol_portal_paciente;
GO

-- Membresia solo si falta xd
IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members AS m
    WHERE m.role_principal_id = DATABASE_PRINCIPAL_ID(N'rol_portal_paciente')
      AND m.member_principal_id = DATABASE_PRINCIPAL_ID(N'app_hospital'))
    ALTER ROLE rol_portal_paciente ADD MEMBER app_hospital;
GO

-- Solo estos procedimientos y vistas; ningun permiso sobre tablas xd
GRANT EXECUTE ON OBJECT::dbo.usp_agendar_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_especialidades TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_doctores TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_horarios_doctor TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_pacientes_demo TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_citas_paciente TO rol_portal_paciente;
-- Rutas del personal (app/server/routes/staff.ts), protegidas por la verificacion de red del hospital xd
GRANT SELECT ON OBJECT::dbo.vw_agenda_doctor TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_seguimiento_recepcion TO rol_portal_paciente;
-- Vista de la cola de revisión del administrador, leída por la ruta de personal de revisión (solo desde la red del hospital) xd
GRANT SELECT ON OBJECT::dbo.vw_revision_administrador TO rol_portal_paciente;
-- Los permisos de las llegadas (usp_registrar_llegada y vw_llegadas_recepcion) van al final de 008_llegadas.sql, porque 008 corre despues xd
GO

-- Cinturon y tirantes: nadie cambia ni borra bitacoras ni el registro de salud autorreportado xd
DENY UPDATE, DELETE ON OBJECT::dbo.bitacora_evento_cuenta TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.bitacora_solicitud_servicio TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.bitacora_estado_cita TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.bitacora_historial_consulta TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.registro_salud_autorreportado TO rol_portal_paciente;
GO

/*
  Verificacion (solo comentario) xd
  Conectado como app_hospital (contrasena en ~/.hospital-dev/app.env), ejecutar: xd
    SELECT IS_MEMBER('db_owner') AS es_db_owner, IS_SRVROLEMEMBER('sysadmin') AS es_sysadmin; -- debe dar 0 y 0 xd
    SELECT TOP 1 * FROM dbo.vw_agenda_doctor;  -- debe funcionar xd
    SELECT TOP 1 * FROM dbo.cita;              -- debe fallar con el error 229 (sin permiso sobre la tabla) xd
*/
GO

-- ===== Origen: 007_datos_prueba.sql ===== xd
-- 007_datos_prueba.sql: datos de prueba ficticios de la segunda evaluación (al menos 10 filas por tabla; catálogos fijos exentos, IQ-06). xd
-- Las fechas se anclan a la fecha de ejecución; las citas futuras se crean con usp_agendar_cita_con_referencia. xd
-- Se ejecuta una sola vez sobre una base recién creada con 001–006; los nombres de personas son ficticios y vienen de los lienzos (D-86). xd
-- Módulos: A personas, personal, catálogos y horarios; B citas, pagos y clínica; C servicios, ventas e inventario. xd
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ===== Módulo A ===== xd
-- ============================================================ xd
-- 007 (fragmento A): datos de prueba de personas, personal, catalogos y agenda xd
-- Datos ficticios y deterministas anclados a la fecha de ejecucion (hoy en hora local). xd
-- Correr una sola vez sobre una base con 001 a 006 y sin filas de prueba; si ya existe EMP-00001 se aborta. xd
-- Convenciones: todas las cuentas comparten el hash Argon2id de la contrasena de demostracion publicada en el README (app/README.md, seccion de cuentas); el token de acceso_tutor conserva su marcador; numero_empleado EMP-00001 a EMP-00048 (ADM, REC, CAJ y 41 doctores). xd
-- Existencias finales de medicamento (el modulo C escribe movimientos que suman exactamente esto): ver el INSERT de medicamento. xd
-- El CURP de pacientes se arma con su prefijo de 4 letras + fecha de nacimiento relativa a hoy, por eso se busca por LEFT(curp,4) o por correo. xd
-- ============================================================ xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para los indices filtrados xd
GO

-- Aborta si el fragmento ya se cargo antes xd
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'EMP-00001')
    RAISERROR(N'Los datos de prueba del fragmento A ya existen.', 16, 1);
GO

-- Reinicia las secuencias de acceso solo si todavia no hay cuentas de ese rol xd
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_rol = 2) ALTER SEQUENCE dbo.seq_acceso_doctor RESTART WITH 1;
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_rol = 3) ALTER SEQUENCE dbo.seq_acceso_recepcionista RESTART WITH 1;
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_rol = 4) ALTER SEQUENCE dbo.seq_acceso_cajero RESTART WITH 1;
IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_rol = 5) ALTER SEQUENCE dbo.seq_acceso_administrador RESTART WITH 1;
GO

-- Personal: tabla de trabajo con los 48 empleados con cuenta (1 ADM, 3 REC, 3 CAJ, 41 doctores) xd
CREATE TABLE #a_personal
(
    orden int NOT NULL, num_empleado varchar(20) NOT NULL, id_rol tinyint NOT NULL,
    nombre nvarchar(60) NOT NULL, apellido_paterno nvarchar(60) NOT NULL, apellido_materno nvarchar(60) NULL,
    curp char(18) NOT NULL, correo nvarchar(254) NOT NULL, telefono varchar(20) NOT NULL,
    codigo_esp char(3) NULL, activo bit NOT NULL, atiende_menores bit NOT NULL, orden_doctor int NULL,
    consecutivo int NULL, identificador varchar(20) NULL
);
INSERT INTO #a_personal (orden, num_empleado, id_rol, nombre, apellido_paterno, apellido_materno, curp, correo, telefono, codigo_esp, activo, atiende_menores, orden_doctor) VALUES
    (1, 'EMP-00001', 5, N'Gabriela', N'Soriano', N'Lemus', 'SOLG730608MDFRNMA1', N'gabriela.soriano@hospital.demo', '5541007311', NULL, 1, 0, NULL),
    (2, 'EMP-00002', 3, N'Carmen', N'Aguilar', N'Ponce', 'AUPC761115MDFGLRA2', N'carmen.aguilar@hospital.demo', '5541014622', NULL, 1, 0, NULL),
    (3, 'EMP-00003', 3, N'Jorge', N'Medina', N'Rivas', 'MERJ790422HDFDNVA3', N'jorge.medina@hospital.demo', '5541021933', NULL, 1, 0, NULL),
    (4, 'EMP-00004', 3, N'Leticia', N'Frías', N'Montoya', 'FIML820901MDFRSNA4', N'leticia.frias@hospital.demo', '5541029244', NULL, 0, 0, NULL),
    (5, 'EMP-00005', 4, N'Raúl', N'Domínguez', N'Prado', 'DOPR850208HDFMNGA5', N'raul.dominguez@hospital.demo', '5541036555', NULL, 1, 0, NULL),
    (6, 'EMP-00006', 4, N'Mónica', N'Serrano', N'Díaz', 'SEDM880715MDFRRNA6', N'monica.serrano@hospital.demo', '5541043866', NULL, 1, 0, NULL),
    (7, 'EMP-00007', 4, N'Esteban', N'Quiroz', N'Bravo', 'QUBE911222HDFRZRA7', N'esteban.quiroz@hospital.demo', '5541051177', NULL, 0, 0, NULL),
    (8, 'EMP-00008', 2, N'Marisol', N'Treviño', N'Cárdenas', 'TECM940501MDFRVXA8', N'marisol.trevixo@hospital.demo', '5541058488', 'CAR', 1, 0, 1),
    (9, 'EMP-00009', 2, N'Joaquín', N'Ibarra', N'Luna', 'IALJ721008HDFBRRA9', N'joaquin.ibarra@hospital.demo', '5541065799', 'CAR', 1, 0, 2),
    (10, 'EMP-00010', 2, N'Elena', N'Prieto', N'Garza', 'PIGE750315MDFRTRA0', N'elena.prieto@hospital.demo', '5541073110', 'CAR', 1, 1, 3),
    (11, 'EMP-00011', 2, N'Rodolfo', N'Arce', N'Villanueva', 'AEVR780822HDFRCLA1', N'rodolfo.arce@hospital.demo', '5541080421', 'CAR', 1, 0, 4),
    (12, 'EMP-00012', 2, N'Fernanda', N'Aranda', N'Coronado', 'AACF810101MDFRNDA2', N'fernanda.aranda@hospital.demo', '5541087732', 'DER', 1, 0, 5),
    (13, 'EMP-00013', 2, N'Mauricio', N'Lozano', N'Trejo', 'LOTM840608HDFZNRA3', N'mauricio.lozano@hospital.demo', '5541095043', 'DER', 1, 0, 6),
    (14, 'EMP-00014', 2, N'Ximena', N'Barrera', N'Olmos', 'BAOX871115MDFRRRA4', N'ximena.barrera@hospital.demo', '5541102354', 'DER', 1, 1, 7),
    (15, 'EMP-00015', 2, N'Octavio', N'Rangel', N'Sosa', 'RASO900422HDFNGLA5', N'octavio.rangel@hospital.demo', '5541109665', 'DER', 1, 0, 8),
    (16, 'EMP-00016', 2, N'Patricia', N'Robles', N'Méndez', 'ROMP930901MDFBLSA6', N'patricia.robles@hospital.demo', '5541116976', 'GIN', 1, 0, 9),
    (17, 'EMP-00017', 2, N'Adriana', N'Luján', N'Castro', 'LUCA710208MDFJNSA7', N'adriana.lujan@hospital.demo', '5541124287', 'GIN', 1, 0, 10),
    (18, 'EMP-00018', 2, N'Fabián', N'Villalobos', N'Duarte', 'VIDF740715HDFLLLA8', N'fabian.villalobos@hospital.demo', '5541131598', 'GIN', 1, 0, 11),
    (19, 'EMP-00019', 2, N'Rebeca', N'Montaño', N'Ruiz', 'MORR771222MDFNTXA9', N'rebeca.montaxo@hospital.demo', '5541138909', 'GIN', 1, 0, 12),
    (20, 'EMP-00020', 2, N'Gilberto', N'Cuevas', N'Barrios', 'CUBG800501HDFVSRA0', N'gilberto.cuevas@hospital.demo', '5541146220', 'DER', 0, 0, 13),
    (21, 'EMP-00021', 2, N'Andrés', N'Salas', N'Quiroga', 'SAQA831008HDFLSRA1', N'andres.salas@hospital.demo', '5541153531', 'MGE', 1, 0, 14),
    (22, 'EMP-00022', 2, N'Inés', N'Ochoa', N'Villar', 'OOVI860315MDFCHLA2', N'ines.ochoa@hospital.demo', '5541160842', 'MGE', 1, 0, 15),
    (23, 'EMP-00023', 2, N'Leonel', N'Carrillo', N'Bustos', 'CABL890822HDFRRLA3', N'leonel.carrillo@hospital.demo', '5541168153', 'MGE', 1, 0, 16),
    (24, 'EMP-00024', 2, N'Jimena', N'Arellano', N'Nava', 'AENJ920101MDFRLLA4', N'jimena.arellano@hospital.demo', '5541175464', 'MGE', 1, 0, 17),
    (25, 'EMP-00025', 2, N'Héctor', N'Camacho', N'Ríos', 'CARH700608HDFMCHA5', N'hector.camacho@hospital.demo', '5541182775', 'NEF', 1, 0, 18),
    (26, 'EMP-00026', 2, N'Paulina', N'Esquivel', N'Roa', 'EURP731115MDFSQVA6', N'paulina.esquivel@hospital.demo', '5541190086', 'NEF', 1, 0, 19),
    (27, 'EMP-00027', 2, N'Saúl', N'Guerrero', N'Mata', 'GUMS760422HDFRRRA7', N'saul.guerrero@hospital.demo', '5541197397', 'NEF', 1, 0, 20),
    (28, 'EMP-00028', 2, N'Noemí', N'Cordero', N'Lugo', 'COLN790901MDFRDRA8', N'noemi.cordero@hospital.demo', '5541204708', 'NEF', 1, 0, 21),
    (29, 'EMP-00029', 2, N'Daniela', N'Zamora', N'Pineda', 'ZAPD820208MDFMRNA9', N'daniela.zamora@hospital.demo', '5541212019', 'NUT', 1, 0, 22),
    (30, 'EMP-00030', 2, N'Ulises', N'Tapia', N'Meléndez', 'TAMU850715HDFPLNA0', N'ulises.tapia@hospital.demo', '5541219330', 'NUT', 1, 1, 23),
    (31, 'EMP-00031', 2, N'Mariana', N'Sepúlveda', N'Ortiz', 'SEOM881222MDFPLVA1', N'mariana.sepulveda@hospital.demo', '5541226641', 'NUT', 1, 0, 24),
    (32, 'EMP-00032', 2, N'Abel', N'Fonseca', N'Rivas', 'FORA910501HDFNSCA2', N'abel.fonseca@hospital.demo', '5541233952', 'NUT', 1, 0, 25),
    (33, 'EMP-00033', 2, N'Sofía', N'Quintero', N'Lara', 'QULS941008MDFNTRA3', N'sofia.quintero@hospital.demo', '5541241263', 'OFT', 1, 1, 26),
    (34, 'EMP-00034', 2, N'Germán', N'Alcántara', N'Peña', 'AAPG720315HDFLCNA4', N'german.alcantara@hospital.demo', '5541248574', 'OFT', 1, 0, 27),
    (35, 'EMP-00035', 2, N'Lorena', N'Vázquez', N'Tello', 'VATL750822MDFZQZA5', N'lorena.vazquez@hospital.demo', '5541255885', 'OFT', 1, 0, 28),
    (36, 'EMP-00036', 2, N'Rubén', N'Zavala', N'Ávila', 'ZAAR780101HDFVLVA6', N'ruben.zavala@hospital.demo', '5541263196', 'OFT', 1, 0, 29),
    (37, 'EMP-00037', 2, N'Emilio', N'Navarro', N'Fuentes', 'NAFE810608HDFVRRA7', N'emilio.navarro@hospital.demo', '5541270507', 'ONC', 1, 0, 30),
    (38, 'EMP-00038', 2, N'Carolina', N'Bermúdez', N'Sáenz', 'BESC841115MDFRMDA8', N'carolina.bermudez@hospital.demo', '5541277818', 'ONC', 1, 0, 31),
    (39, 'EMP-00039', 2, N'Ignacio', N'Palacios', N'Rentería', 'PARI870422HDFLCSA9', N'ignacio.palacios@hospital.demo', '5541285129', 'ONC', 1, 0, 32),
    (40, 'EMP-00040', 2, N'Miriam', N'Escalante', N'Vera', 'EAVM900901MDFSCLA0', N'miriam.escalante@hospital.demo', '5541292440', 'ONC', 1, 0, 33),
    (41, 'EMP-00041', 2, N'Tomás', N'Vega', N'Arriaga', 'VEAT930208HDFGRRA1', N'tomas.vega@hospital.demo', '5541299751', 'ORT', 1, 0, 34),
    (42, 'EMP-00042', 2, N'Brenda', N'Galindo', N'Sierra', 'GASB710715MDFLNDA2', N'brenda.galindo@hospital.demo', '5541307062', 'ORT', 1, 1, 35),
    (43, 'EMP-00043', 2, N'Marcos', N'Espinosa', N'Lira', 'EILM741222HDFSPNA3', N'marcos.espinosa@hospital.demo', '5541314373', 'ORT', 1, 0, 36),
    (44, 'EMP-00044', 2, N'Yolanda', N'Merino', N'Cano', 'MECY770501MDFRNNA4', N'yolanda.merino@hospital.demo', '5541321684', 'ORT', 1, 0, 37),
    (45, 'EMP-00045', 2, N'Ramiro', N'Luna', N'Estrada', 'LUER801008HDFNSTA5', N'ramiro.luna@hospital.demo', '5541328995', 'PED', 1, 0, 38),
    (46, 'EMP-00046', 2, N'Alejandra', N'Pacheco', N'Varela', 'PAVA830315MDFCHCA6', N'alejandra.pacheco@hospital.demo', '5541336306', 'PED', 1, 0, 39),
    (47, 'EMP-00047', 2, N'Julio', N'Santana', N'Mejía', 'SAMJ860822HDFNTNA7', N'julio.santana@hospital.demo', '5541343617', 'PED', 1, 0, 40),
    (48, 'EMP-00048', 2, N'Verónica', N'Rosales', N'Guzmán', 'ROGV890101MDFSLSA8', N'veronica.rosales@hospital.demo', '5541350928', 'PED', 1, 0, 41);
GO

-- Consecutivos de acceso por rol, en el orden de la lista (el doctor inactivo de Dermatologia recibe el 13) xd
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_doctor OVER (ORDER BY orden) AS n INTO #a_sec_doc FROM #a_personal WHERE id_rol = 2;
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_recepcionista OVER (ORDER BY orden) AS n INTO #a_sec_rec FROM #a_personal WHERE id_rol = 3;
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_cajero OVER (ORDER BY orden) AS n INTO #a_sec_caj FROM #a_personal WHERE id_rol = 4;
SELECT orden, NEXT VALUE FOR dbo.seq_acceso_administrador OVER (ORDER BY orden) AS n INTO #a_sec_adm FROM #a_personal WHERE id_rol = 5;
UPDATE p SET consecutivo = s.n FROM #a_personal p JOIN #a_sec_doc s ON s.orden = p.orden;
UPDATE p SET consecutivo = s.n FROM #a_personal p JOIN #a_sec_rec s ON s.orden = p.orden;
UPDATE p SET consecutivo = s.n FROM #a_personal p JOIN #a_sec_caj s ON s.orden = p.orden;
UPDATE p SET consecutivo = s.n FROM #a_personal p JOIN #a_sec_adm s ON s.orden = p.orden;
UPDATE p SET identificador =
    (CASE p.id_rol WHEN 2 THEN 'DOC-' + p.codigo_esp WHEN 3 THEN 'REC' WHEN 4 THEN 'CAJ' ELSE 'ADM' END)
    + '-' + RIGHT('00000' + CAST(p.consecutivo AS varchar(5)), 5)
FROM #a_personal p;
DROP TABLE #a_sec_doc, #a_sec_rec, #a_sec_caj, #a_sec_adm;
GO

-- Cuentas del personal; las inactivas se desactivaron hace dos meses xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, fecha_desactivacion)
SELECT id_rol, NULL, identificador, '$argon2id$v=19$m=19456,t=2,p=1$fhQu09UXN3kVRrV/lrd/bA$MQkI5gIBGYCpw3ARpI/HlvST3SxzF7WbGMOfcvaDuQU', activo, DATEADD(month, -8, @ahora),
       CASE WHEN activo = 0 THEN DATEADD(month, -2, @ahora) END
FROM #a_personal ORDER BY orden;
GO

-- Empleados: el administrador no tiene quien lo registre; recepcionistas los registra el administrador; el resto, REC-00001 xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @hoy date = CAST(dbo.fn_hora_local(@ahora) AS date);
DECLARE @cta_adm int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001');
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, activo, fecha_creacion)
SELECT c.id_cuenta_usuario, p.num_empleado, p.nombre, p.apellido_paterno, p.apellido_materno, p.curp,
       DATEADD(day, -(300 + p.orden * 5), @hoy), p.correo, p.telefono,
       CASE p.id_rol WHEN 5 THEN NULL WHEN 3 THEN @cta_adm ELSE @cta_rec1 END, p.activo, DATEADD(month, -8, @ahora)
FROM #a_personal p JOIN dbo.cuenta_usuario c ON c.identificador_institucional = p.identificador
ORDER BY p.orden;
GO

-- Doctores: cedula de 8 digitos, especialidad y especialidad del identificador iguales xd
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo, fecha_creacion)
SELECT e.id_empleado, CAST(10000000 + p.orden_doctor * 7919 AS varchar(20)), s.id_especialidad, s.id_especialidad, p.atiende_menores, p.activo, DATEADD(month, -8, SYSUTCDATETIME())
FROM #a_personal p
JOIN dbo.empleado e ON e.numero_empleado = p.num_empleado
JOIN dbo.especialidad s ON s.codigo_institucional = p.codigo_esp
WHERE p.id_rol = 2 ORDER BY p.orden_doctor;
GO

-- Consultorios: 22 activos y uno inactivo (399) sin bloques xd
INSERT INTO dbo.consultorio (codigo, nombre, piso, activo) VALUES
    ('101', N'Consultorio 101', 1, 1),
    ('102', N'Consultorio 102', 1, 1),
    ('103', N'Consultorio 103', 1, 1),
    ('104', N'Consultorio 104', 1, 1),
    ('105', N'Consultorio 105', 1, 1),
    ('108', N'Consultorio 108', 1, 1),
    ('110', N'Consultorio 110', 1, 1),
    ('112', N'Consultorio 112', 1, 1),
    ('201', N'Consultorio 201', 2, 1),
    ('202', N'Consultorio 202', 2, 1),
    ('204', N'Consultorio 204', 2, 1),
    ('206', N'Consultorio 206', 2, 1),
    ('208', N'Consultorio 208', 2, 1),
    ('212', N'Consultorio 212', 2, 1),
    ('301', N'Consultorio 301', 3, 1),
    ('302', N'Consultorio 302', 3, 1),
    ('303', N'Consultorio 303', 3, 1),
    ('304', N'Consultorio 304', 3, 1),
    ('305', N'Consultorio 305', 3, 1),
    ('308', N'Consultorio 308', 3, 1),
    ('310', N'Consultorio 310', 3, 1),
    ('311', N'Consultorio 311', 3, 1),
    ('399', N'Consultorio 399', 3, 0);
GO

-- Bloques semanales: un turno completo por doctor, dia y turno; vigentes desde hace seis meses y sin fin xd
-- Un consultorio por doctor y turno; ningun consultorio se repite en el mismo dia y turno (D-73) xd
CREATE TABLE #a_bloque (num_empleado varchar(20) NOT NULL, id_turno tinyint NOT NULL, codigo_consultorio varchar(10) NOT NULL, dia_ini tinyint NOT NULL, dia_fin tinyint NOT NULL);
INSERT INTO #a_bloque VALUES
    ('EMP-00008', 1, '204', 1, 5),
    ('EMP-00010', 1, '206', 2, 4),
    ('EMP-00010', 2, '206', 2, 4),
    ('EMP-00017', 1, '212', 1, 5),
    ('EMP-00025', 1, '208', 1, 5),
    ('EMP-00041', 1, '112', 1, 4),
    ('EMP-00045', 1, '101', 1, 5),
    ('EMP-00045', 2, '101', 1, 5),
    ('EMP-00009', 2, '102', 1, 6),
    ('EMP-00011', 2, '103', 1, 5),
    ('EMP-00012', 1, '102', 1, 5),
    ('EMP-00013', 2, '104', 1, 5),
    ('EMP-00014', 1, '103', 2, 6),
    ('EMP-00015', 2, '105', 1, 4),
    ('EMP-00016', 2, '108', 1, 5),
    ('EMP-00018', 1, '104', 1, 6),
    ('EMP-00019', 2, '110', 2, 6),
    ('EMP-00021', 1, '105', 1, 6),
    ('EMP-00022', 2, '201', 2, 6),
    ('EMP-00023', 2, '202', 1, 5),
    ('EMP-00024', 1, '108', 1, 5),
    ('EMP-00026', 2, '301', 1, 5),
    ('EMP-00027', 1, '110', 1, 5),
    ('EMP-00028', 2, '302', 1, 4),
    ('EMP-00029', 2, '303', 1, 5),
    ('EMP-00030', 1, '201', 1, 5),
    ('EMP-00031', 1, '202', 2, 6),
    ('EMP-00032', 2, '304', 1, 4),
    ('EMP-00033', 1, '301', 2, 6),
    ('EMP-00034', 2, '305', 1, 5),
    ('EMP-00035', 1, '302', 1, 5),
    ('EMP-00036', 2, '308', 1, 4),
    ('EMP-00037', 1, '310', 1, 4),
    ('EMP-00037', 2, '310', 1, 4),
    ('EMP-00038', 1, '303', 1, 5),
    ('EMP-00039', 2, '311', 1, 5),
    ('EMP-00040', 1, '304', 5, 6),
    ('EMP-00042', 2, '112', 1, 5),
    ('EMP-00043', 1, '305', 1, 5),
    ('EMP-00044', 2, '204', 2, 6),
    ('EMP-00046', 1, '308', 1, 5),
    ('EMP-00047', 2, '208', 1, 5),
    ('EMP-00048', 1, '311', 2, 6);
GO

INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, fecha_vigencia_fin, id_cuenta_creacion, fecha_creacion)
SELECT e.id_empleado, b.id_turno, d.n, t.hora_inicio, t.hora_fin, k.id_consultorio,
       DATEADD(month, -6, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)), NULL,
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'),
       DATEADD(month, -6, SYSUTCDATETIME())
FROM #a_bloque b
JOIN dbo.empleado e ON e.numero_empleado = b.num_empleado
JOIN dbo.turno t ON t.id_turno = b.id_turno
JOIN dbo.consultorio k ON k.codigo = b.codigo_consultorio
JOIN (VALUES (1),(2),(3),(4),(5),(6),(7)) d(n) ON d.n BETWEEN b.dia_ini AND b.dia_fin;
DROP TABLE #a_bloque;
GO

-- Indisponibilidades: dias completos, pasados y futuros; los doctores de la demo (Treviño, Ibarra, Luna) quedan libres 3 semanas xd
INSERT INTO dbo.indisponibilidad_doctor (id_doctor, fecha_inicio, fecha_fin, motivo, id_cuenta_creacion, fecha_creacion)
SELECT e.id_empleado, DATEADD(day, v.d1, h.hoy), DATEADD(day, v.d2, h.hoy), v.motivo, c.id_cuenta_usuario, DATEADD(day, -45, SYSUTCDATETIME())
FROM (VALUES
    ('EMP-00012', -40, -38, N'Congreso de dermatología'),
    ('EMP-00013', -20, -20, N'Cita médica personal'),
    ('EMP-00016', -12, -10, N'Capacitación institucional'),
    ('EMP-00017', -5, -5, N'Permiso administrativo'),
    ('EMP-00025', -30, -26, N'Vacaciones'),
    ('EMP-00029', 24, 26, N'Congreso de nutrición'),
    ('EMP-00034', 28, 35, N'Vacaciones'),
    ('EMP-00038', 22, 22, N'Capacitación institucional'),
    ('EMP-00041', -3, -2, N'Incapacidad médica'),
    ('EMP-00046', 30, 31, N'Permiso por duelo')
) v(num, d1, d2, motivo)
CROSS JOIN (SELECT CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date) AS hoy) h
JOIN dbo.empleado e ON e.numero_empleado = v.num
JOIN dbo.cuenta_usuario c ON c.identificador_institucional = 'REC-00001';
GO

-- Servicios: 4 generales, 26 de especialidad y el servicio personalizado (31); Crioterapia queda inactivo xd
INSERT INTO dbo.servicio (nombre, precio, ambito, descripcion, reservable_en_linea, requiere_receta, es_personalizado, activo) VALUES
    (N'Análisis de sangre (Biometría hemática)', 180.00, 'general', N'Conteo de células de la sangre.', 1, 0, 0, 1),
    (N'Química sanguínea', 320.00, 'general', N'Glucosa, urea, creatinina y colesterol.', 1, 0, 0, 1),
    (N'Examen general de orina', 150.00, 'general', N'Análisis físico, químico y microscópico de la orina.', 1, 0, 0, 1),
    (N'Radiografía de tórax', 420.00, 'general', N'Imagen de tórax en dos proyecciones.', 1, 0, 0, 1),
    (N'Electrocardiograma', 450.00, 'specialty', N'Registro de la actividad eléctrica del corazón.', 1, 0, 0, 1),
    (N'Ecocardiograma', 1800.00, 'specialty', N'Ultrasonido del corazón.', 1, 0, 0, 1),
    (N'Prueba de esfuerzo', 1500.00, 'specialty', N'Electrocardiograma durante ejercicio controlado.', 1, 0, 0, 1),
    (N'Biopsia de piel', 1200.00, 'specialty', N'Toma de muestra de piel para estudio.', 1, 0, 0, 1),
    (N'Crioterapia', 600.00, 'specialty', N'Tratamiento de lesiones con nitrógeno líquido.', 1, 0, 0, 0),
    (N'Dermatoscopia', 500.00, 'specialty', N'Revisión de lesiones con dermatoscopio.', 1, 0, 0, 1),
    (N'Papanicolaou', 380.00, 'specialty', N'Citología cervical.', 1, 0, 0, 1),
    (N'Ultrasonido pélvico', 900.00, 'specialty', N'Ultrasonido de útero y ovarios.', 1, 0, 0, 1),
    (N'Colposcopia', 1100.00, 'specialty', N'Exploración del cuello uterino.', 1, 0, 0, 1),
    (N'Depuración de creatinina', 480.00, 'specialty', N'Medición de la función renal en orina de 24 horas.', 1, 0, 0, 1),
    (N'Ultrasonido renal', 850.00, 'specialty', N'Ultrasonido de riñones y vías urinarias.', 1, 0, 0, 1),
    (N'Electrolitos séricos', 360.00, 'specialty', N'Sodio, potasio, cloro y calcio.', 1, 0, 0, 1),
    (N'Bioimpedancia', 350.00, 'specialty', N'Composición corporal por bioimpedancia.', 1, 0, 0, 1),
    (N'Plan de alimentación', 700.00, 'specialty', N'Plan personalizado de alimentación.', 1, 0, 0, 1),
    (N'Antropometría completa', 300.00, 'specialty', N'Medidas corporales y pliegues cutáneos.', 1, 0, 0, 1),
    (N'Examen de agudeza visual', 250.00, 'specialty', N'Medición de la agudeza visual.', 1, 0, 0, 1),
    (N'Tonometría', 400.00, 'specialty', N'Medición de la presión intraocular.', 1, 0, 0, 1),
    (N'Fondo de ojo', 650.00, 'specialty', N'Revisión de la retina con dilatación.', 1, 0, 0, 1),
    (N'Marcadores tumorales', 2500.00, 'specialty', N'Panel de marcadores tumorales en sangre.', 1, 0, 0, 1),
    (N'Mastografía', 1300.00, 'specialty', N'Estudio de imagen de mama.', 1, 0, 0, 1),
    (N'Radiografía de rodilla', 480.00, 'specialty', N'Imagen de la rodilla en dos proyecciones.', 1, 0, 0, 1),
    (N'Densitometría ósea', 1400.00, 'specialty', N'Medición de la densidad de los huesos.', 1, 0, 0, 1),
    (N'Rehabilitación física', 550.00, 'specialty', N'Sesión de rehabilitación con terapeuta.', 1, 0, 0, 1),
    (N'Tamiz neonatal', 950.00, 'specialty', N'Detección de enfermedades metabólicas del recién nacido.', 1, 0, 0, 1),
    (N'Vacunación infantil', 400.00, 'specialty', N'Aplicación del esquema de vacunación.', 1, 0, 0, 1),
    (N'Inyección', 150.00, 'specialty', N'Aplicación de medicamento inyectable indicado por receta.', 1, 1, 0, 1),
    (N'Servicio personalizado', 100.00, 'general', N'Servicio fuera del catálogo que describe el paciente o recepción.', 0, 0, 1, 1);
GO

-- Especialidad de cada servicio de especialidad (26 filas; la de Crioterapia queda inactiva por ser un servicio inactivo) xd
INSERT INTO dbo.especialidad_servicio (id_especialidad, id_servicio, activo, fecha_creacion)
SELECT e.id_especialidad, s.id_servicio, v.activo, DATEADD(month, -6, SYSUTCDATETIME())
FROM (VALUES
    ('CAR', N'Electrocardiograma', 1),
    ('CAR', N'Ecocardiograma', 1),
    ('CAR', N'Prueba de esfuerzo', 1),
    ('DER', N'Biopsia de piel', 1),
    ('DER', N'Crioterapia', 0),
    ('DER', N'Dermatoscopia', 1),
    ('GIN', N'Papanicolaou', 1),
    ('GIN', N'Ultrasonido pélvico', 1),
    ('GIN', N'Colposcopia', 1),
    ('NEF', N'Depuración de creatinina', 1),
    ('NEF', N'Ultrasonido renal', 1),
    ('NEF', N'Electrolitos séricos', 1),
    ('NUT', N'Bioimpedancia', 1),
    ('NUT', N'Plan de alimentación', 1),
    ('NUT', N'Antropometría completa', 1),
    ('OFT', N'Examen de agudeza visual', 1),
    ('OFT', N'Tonometría', 1),
    ('OFT', N'Fondo de ojo', 1),
    ('ONC', N'Marcadores tumorales', 1),
    ('ONC', N'Mastografía', 1),
    ('ORT', N'Radiografía de rodilla', 1),
    ('ORT', N'Densitometría ósea', 1),
    ('ORT', N'Rehabilitación física', 1),
    ('PED', N'Tamiz neonatal', 1),
    ('PED', N'Vacunación infantil', 1),
    ('PED', N'Inyección', 1)
) v(codigo, nombre, activo)
JOIN dbo.especialidad e ON e.codigo_institucional = v.codigo
JOIN dbo.servicio s ON s.nombre = v.nombre;
GO

-- Medicamentos con la existencia FINAL; el modulo C inserta entradas y ventas cuya suma por medicamento es exactamente esta existencia xd
INSERT INTO dbo.medicamento (nombre, presentacion, unidad_venta, precio_unitario, existencia, clase_dispensacion, requiere_receta, es_antibiotico, activo) VALUES
    (N'Losartán', N'Tabletas 50 mg, caja con 30', N'Caja', 185.00, 42, 'III', 1, 0, 1),
    (N'Metformina', N'Tabletas 850 mg, caja con 30', N'Caja', 70.00, 60, 'III', 1, 0, 1),
    (N'Amoxicilina', N'Cápsulas 500 mg, caja con 12', N'Caja', 120.00, 81, 'IV', 1, 1, 1),
    (N'Cefalexina', N'Cápsulas 500 mg, caja con 12', N'Caja', 210.00, 0, 'IV', 1, 1, 1),
    (N'Omeprazol', N'Cápsulas 20 mg, caja con 14', N'Caja', 95.00, 75, 'III', 1, 0, 1),
    (N'Ibuprofeno', N'Tabletas 400 mg, caja con 20', N'Caja', 60.00, 120, 'V', 0, 0, 1),
    (N'Paracetamol', N'Tabletas 500 mg, caja con 20', N'Caja', 45.00, 150, 'VI', 0, 0, 1),
    (N'Ácido acetilsalicílico', N'Tabletas 100 mg, caja con 30', N'Caja', 40.00, 90, 'VI', 0, 0, 1),
    (N'Loratadina', N'Tabletas 10 mg, caja con 10', N'Caja', 80.00, 55, 'V', 0, 0, 1),
    (N'Salbutamol', N'Inhalador 100 mcg, 200 dosis', N'Pieza', 165.00, 18, 'III', 1, 0, 1);
GO

-- Pacientes: tabla de trabajo; las edades son relativas a hoy (Lucia 34, Mateo 8, Valeria 18 anos y 2 meses) xd
CREATE TABLE #a_pac
(
    clave varchar(12) NOT NULL, nombre nvarchar(60) NOT NULL, apellido_paterno nvarchar(60) NOT NULL, apellido_materno nvarchar(60) NULL,
    meses_edad int NOT NULL, dias_extra int NOT NULL, sexo char(1) NOT NULL, curp_pre char(4) NOT NULL, curp_post char(7) NOT NULL,
    correo nvarchar(254) NULL, telefono varchar(20) NOT NULL, activo bit NOT NULL, registro varchar(12) NOT NULL,
    id_paciente int NULL, id_cuenta int NULL
);
INSERT INTO #a_pac (clave, nombre, apellido_paterno, apellido_materno, meses_edad, dias_extra, sexo, curp_pre, curp_post, correo, telefono, activo, registro) VALUES
    ('lucia', N'Lucía', N'Hernández', N'Ortega', 411, 5, 'M', 'HEOL', 'DFRNNA0', N'lucia.hernandez@correo.demo', '5542462200', 1, 'self'),
    ('mateo', N'Mateo', N'Hernández', N'Ortega', 100, 9, 'H', 'HEOM', 'DFRNNA1', NULL, '5542469511', 1, 'lucia'),
    ('valeria', N'Valeria', N'Hernández', N'Ortega', 218, 3, 'M', 'HEOV', 'DFRNNA2', NULL, '5542476822', 1, 'lucia'),
    ('javier', N'Javier', N'Ramírez', N'Soto', 547, 12, 'H', 'RASJ', 'DFMRZA3', N'javier.ramirez@correo.demo', '5542484133', 1, 'self'),
    ('teresa', N'Teresa', N'Galindo', N'Ruiz', 745, 20, 'M', 'GART', 'DFLNDA4', NULL, '5542491444', 1, 'rec'),
    ('rodrigo', N'Rodrigo', N'Paredes', N'Luna', 477, 2, 'H', 'PALR', 'DFRDSA5', N'rodrigo.paredes@correo.demo', '5542498755', 0, 'self'),
    ('sofia', N'Sofía', N'Mendoza', N'Cruz', 353, 17, 'M', 'MECS', 'DFNDZA6', N'sofia.mendoza@correo.demo', '5542506066', 1, 'self'),
    ('emilio', N'Emilio', N'Castañeda', N'Vidal', 626, 8, 'H', 'CAVE', 'DFSTXA7', N'emilio.castaneda@correo.demo', '5542513377', 1, 'self'),
    ('camila', N'Camila', N'Ríos', N'Barrera', 503, 25, 'M', 'RIBC', 'DFSRRA8', N'camila.rios@correo.demo', '5542520688', 1, 'self'),
    ('diego', N'Diego', N'Salazar', N'Núñez', 462, 14, 'H', 'SAND', 'DFLZRA9', N'diego.salazar@correo.demo', '5542527999', 1, 'self'),
    ('anapaula', N'Ana Paula', N'Ibáñez', N'Roldán', 332, 6, 'M', 'IARA', 'DFBXZA0', N'anapaula.ibanez@correo.demo', '5542535310', 1, 'self'),
    ('hugo', N'Hugo', N'Barajas', N'Téllez', 807, 19, 'H', 'BATH', 'DFRJSA1', N'hugo.barajas@correo.demo', '5542542621', 1, 'self'),
    ('fernanda', N'Fernanda', N'Castañeda', N'Ruiz', 232, 11, 'M', 'CARF', 'DFSTXA2', N'fernanda.castaneda@correo.demo', '5542549932', 1, 'self'),
    ('isabela', N'Isabela', N'Montes', N'Pérez', 150, 22, 'M', 'MOPI', 'DFNTSA3', NULL, '5542557243', 1, 'rec'),
    ('santiago', N'Santiago', N'Ríos', N'Barrera', 63, 10, 'H', 'RIBS', 'DFSRRA4', NULL, '5542564554', 1, 'camila'),
    ('leonardo', N'Leonardo', N'Ramírez', N'Aguirre', 181, 4, 'H', 'RAAL', 'DFMRZA5', NULL, '5542571865', 1, 'javier'),
    ('paula', N'Paula', N'Salazar', N'Gil', 118, 28, 'M', 'SAGP', 'DFLZRA6', NULL, '5542579176', 1, 'diego'),
    ('bruno', N'Bruno', N'Ibáñez', N'Rojas', 86, 16, 'H', 'IARB', 'DFBXZA7', NULL, '5542586487', 1, 'anapaula'),
    ('dulce', N'Dulce', N'Barajas', N'Mora', 128, 7, 'M', 'BAMD', 'DFRJSA8', NULL, '5542593798', 1, 'hugo');
GO

-- Cuentas de paciente (las de personas sin cuenta no existen); Rodrigo queda inactivo xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion, fecha_desactivacion)
SELECT 1, correo, NULL, '$argon2id$v=19$m=19456,t=2,p=1$fhQu09UXN3kVRrV/lrd/bA$MQkI5gIBGYCpw3ARpI/HlvST3SxzF7WbGMOfcvaDuQU', activo, DATEADD(month, -7, SYSUTCDATETIME()),
       CASE WHEN activo = 0 THEN DATEADD(month, -1, SYSUTCDATETIME()) END
FROM #a_pac WHERE correo IS NOT NULL ORDER BY clave;
UPDATE p SET id_cuenta = c.id_cuenta_usuario FROM #a_pac p JOIN dbo.cuenta_usuario c ON c.correo_acceso = p.correo;
GO

-- Pacientes: genero y CURP segun el sexo y la fecha de nacimiento; los menores y las personas registradas por recepcion no tienen cuenta xd
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, correo_contacto, telefono, id_cuenta_registro, fecha_vinculacion_cuenta, activo, fecha_creacion)
SELECT p.id_cuenta, p.nombre, p.apellido_paterno, p.apellido_materno,
       DATEADD(day, -p.dias_extra, DATEADD(month, -p.meses_edad, @hoy)),
       CASE p.sexo WHEN 'M' THEN 'female' ELSE 'male' END,
       p.curp_pre + CONVERT(char(6), DATEADD(day, -p.dias_extra, DATEADD(month, -p.meses_edad, @hoy)), 12) + p.sexo + p.curp_post,
       p.correo, p.telefono,
       CASE WHEN p.registro = 'self' THEN NULL WHEN p.registro = 'rec' THEN @cta_rec1 ELSE (SELECT t.id_cuenta FROM #a_pac t WHERE t.clave = p.registro) END,
       CASE WHEN p.id_cuenta IS NOT NULL THEN DATEADD(month, -7, SYSUTCDATETIME()) END,
       p.activo, DATEADD(month, -7, SYSUTCDATETIME())
FROM #a_pac p ORDER BY p.clave;
UPDATE p SET id_paciente = x.id_paciente FROM #a_pac p JOIN dbo.paciente x ON LEFT(x.curp, 4) = p.curp_pre;
GO

-- Tutores (10): con cuenta los de Lucia, Camila, Javier, Diego, Ana Paula, Hugo, Emilio y Sofia; sin cuenta Teresa y Marcos Pineda Sol xd
CREATE TABLE #a_tut (clave varchar(12) NOT NULL, id_tutor int NULL);
INSERT INTO #a_tut (clave) VALUES ('lucia'), ('teresa'), ('camila'), ('javier'), ('diego'), ('anapaula'), ('hugo'), ('emilio'), ('sofia'), ('marcos');
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
SELECT p.id_cuenta, p.nombre, p.apellido_paterno, p.apellido_materno, x.fecha_nacimiento, x.genero, p.correo, CASE WHEN p.correo IS NULL THEN p.telefono END,
       CASE WHEN p.id_cuenta IS NULL THEN @cta_rec1 END, DATEADD(month, -7, SYSUTCDATETIME())
FROM #a_tut t JOIN #a_pac p ON p.clave = t.clave JOIN dbo.paciente x ON x.id_paciente = p.id_paciente ORDER BY t.clave;
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
VALUES (NULL, N'Marcos', N'Pineda', N'Sol', DATEADD(year, -36, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)), 'male', NULL, '5551234567', @cta_rec1, DATEADD(month, -5, SYSUTCDATETIME()));
-- Identificador de tutor por clave: con cuenta por cuenta, sin cuenta por nombre xd
UPDATE t SET id_tutor = u.id_tutor FROM #a_tut t JOIN #a_pac p ON p.clave = t.clave JOIN dbo.tutor u ON u.id_cuenta_usuario = p.id_cuenta WHERE p.id_cuenta IS NOT NULL;
UPDATE t SET id_tutor = u.id_tutor FROM #a_tut t JOIN #a_pac p ON p.clave = t.clave JOIN dbo.tutor u ON u.id_cuenta_usuario IS NULL AND u.nombre = p.nombre AND u.apellido_paterno = p.apellido_paterno WHERE p.id_cuenta IS NULL;
UPDATE t SET id_tutor = (SELECT id_tutor FROM dbo.tutor WHERE apellido_paterno = N'Pineda' AND nombre = N'Marcos') FROM #a_tut t WHERE t.clave = 'marcos';
GO

-- Vinculos menor-tutor: 8 activos y 3 terminados (desvinculado, y Fernanda al vincular su cuenta adulta) xd
-- Valeria cumplio 18 anos y su vinculo sigue activo: el agendado debe rechazarlo xd
DECLARE @cta_rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, activo, fecha_vinculacion, id_cuenta_vincula, fecha_desvinculacion, id_cuenta_desvincula, motivo_fin)
SELECT m.id_paciente, t.id_tutor, v.parentesco, v.activo, DATEADD(day, -v.dias_vinc, SYSUTCDATETIME()),
       COALESCE(tp.id_cuenta, @cta_rec1),
       CASE WHEN v.activo = 0 THEN DATEADD(day, -v.dias_fin, SYSUTCDATETIME()) END,
       CASE WHEN v.activo = 0 THEN COALESCE(tp.id_cuenta, @cta_rec1) END,
       v.motivo
FROM (VALUES
    ('mateo',    'lucia',    N'Madre',  1, 200, NULL, NULL),
    ('valeria',  'lucia',    N'Madre',  1, 200, NULL, NULL),
    ('isabela',  'teresa',   N'Abuela', 1, 150, NULL, NULL),
    ('santiago', 'camila',   N'Madre',  1, 180, NULL, NULL),
    ('leonardo', 'javier',   N'Padre',  1, 160, NULL, NULL),
    ('paula',    'diego',    N'Padre',  1, 140, NULL, NULL),
    ('bruno',    'anapaula', N'Madre',  1, 120, NULL, NULL),
    ('dulce',    'hugo',     N'Abuelo', 1, 100, NULL, NULL),
    ('isabela',  'hugo',     N'Abuelo', 0, 190, 160, 'unlinked'),
    ('santiago', 'sofia',    N'Tía',    0, 175, 150, 'unlinked'),
    ('fernanda', 'emilio',   N'Padre',  0, 210,  90, 'adult_account_linked')
) v(menor, tutor, parentesco, activo, dias_vinc, dias_fin, motivo)
JOIN #a_pac m ON m.clave = v.menor JOIN #a_tut t ON t.clave = v.tutor JOIN #a_pac tp ON tp.clave = v.tutor;
GO

-- Registros de salud autorreportados: uno por paciente con quien reporta (el menor lo reporta su tutor) y cuatro actualizaciones xd
INSERT INTO dbo.registro_salud_autorreportado (id_paciente, estatura_cm, peso_kg, contexto_registro, id_cuenta_reporta, fecha_reporte)
SELECT p.id_paciente, v.estatura, v.peso, v.contexto,
       COALESCE(p.id_cuenta, (SELECT r.id_cuenta FROM #a_pac r WHERE r.clave = p.registro), (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001')),
       DATEADD(day, -v.dias, SYSUTCDATETIME())
FROM (VALUES
    ('lucia', 163.0, 64.50, 'registration', 210), ('mateo', 128.0, 26.00, 'registration', 200), ('valeria', 165.0, 58.00, 'registration', 200),
    ('javier', 176.5, 82.30, 'registration', 190), ('rodrigo', 172.0, 90.10, 'registration', 180), ('sofia', 160.0, 55.00, 'registration', 175),
    ('emilio', 170.0, 78.40, 'registration', 170), ('camila', 158.5, 61.20, 'registration', 165), ('diego', 180.0, 85.00, 'registration', 160),
    ('anapaula', 166.0, 59.90, 'registration', 150), ('hugo', 168.0, 72.60, 'registration', 140), ('fernanda', 162.0, 57.30, 'registration', 130),
    ('santiago', 108.0, 18.50, 'registration', 120), ('paula', 135.0, 31.00, 'registration', 110),
    ('lucia', 163.0, 63.80, 'profile_update', 60), ('javier', 176.5, 80.90, 'profile_update', 45), ('mateo', 130.0, 27.50, 'profile_update', 30), ('hugo', 168.0, 71.80, 'profile_update', 20)
) v(clave, estatura, peso, contexto, dias)
JOIN #a_pac p ON p.clave = v.clave;
GO

-- Expedientes: uno por paciente; los que tienen alergias registradas llevan estado 'recorded' (el modulo B inserta sus alergias) xd
INSERT INTO dbo.expediente_medico (id_paciente, tipo_sangre, estado_alergias, fecha_creacion)
SELECT p.id_paciente, v.sangre, v.alergias, DATEADD(month, -7, SYSUTCDATETIME())
FROM (VALUES
    ('lucia','O+','recorded'), ('mateo','O+','recorded'), ('valeria','A+','none_known'), ('javier','B+','recorded'), ('teresa','A-','recorded'),
    ('rodrigo','O-','none_known'), ('sofia','AB+','recorded'), ('emilio','A+','recorded'), ('camila','O+','recorded'), ('diego','B-','recorded'),
    ('anapaula','O+','recorded'), ('hugo','A+','recorded'), ('fernanda','O+','unknown'), ('isabela','B+','none_known'), ('santiago','O+','unknown'),
    ('leonardo','A+','none_known'), ('paula','O-','unknown'), ('bruno','AB-','unknown'), ('dulce','O+','none_known')
) v(clave, sangre, alergias)
JOIN #a_pac p ON p.clave = v.clave;
GO

-- Clientes sin cuenta (10): nueve adultos con un solo medio de contacto y un menor con tutor Marcos Pineda Sol xd
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, apellido_materno, genero, fecha_nacimiento, telefono, correo_contacto, id_tutor, parentesco_tutor, id_cuenta_registro, fecha_creacion)
SELECT v.nombre, v.pat, v.mat, v.genero, DATEADD(year, -v.anios, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)), v.tel, v.correo,
       CASE WHEN v.tutor = 1 THEN (SELECT id_tutor FROM dbo.tutor WHERE apellido_paterno = N'Pineda' AND nombre = N'Marcos') END,
       CASE WHEN v.tutor = 1 THEN N'Padre' END,
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = CASE WHEN v.cuenta_rec = 2 THEN 'REC-00002' ELSE 'REC-00001' END),
       DATEADD(day, -v.dias, SYSUTCDATETIME())
FROM (VALUES
    (N'Aurelio', N'Becerra', N'Lara', 'male', 47, '5552001001', NULL, 0, 1, 120),
    (N'Beatriz', N'Cabrera', N'Soto', 'female', 33, NULL, N'beatriz.cabrera@correo.demo', 0, 2, 110),
    (N'Cristian', N'Dávila', N'Mora', 'male', 28, '5552001003', NULL, 0, 1, 100),
    (N'Dalia', N'Estrada', N'Pons', 'female', 55, NULL, N'dalia.estrada@correo.demo', 0, 2, 90),
    (N'Ernesto', N'Fierro', N'Gil', 'male', 61, '5552001005', NULL, 0, 1, 80),
    (N'Flor', N'Granados', N'Ibarra', 'female', 24, NULL, N'flor.granados@correo.demo', 0, 1, 70),
    (N'Gonzalo', N'Heredia', N'Cano', 'male', 72, '5552001007', NULL, 0, 2, 60),
    (N'Helena', N'Iturbe', N'Salas', 'female', 39, NULL, N'helena.iturbe@correo.demo', 0, 1, 50),
    (N'Iván', N'Jaramillo', N'Ortiz', 'male', 19, '5552001009', NULL, 0, 2, 40),
    (N'Joel', N'Pineda', N'Vera', 'male', 6, NULL, NULL, 1, 1, 30)
) v(nombre, pat, mat, genero, anios, tel, correo, tutor, cuenta_rec, dias);
GO
-- Bitacora de cuentas: alta e identificador de cada cuenta del personal (96 filas); el administrador lo da de alta el sistema xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, e.id_empleado, v.tipo, NULL,
       CASE v.tipo WHEN 'account_created' THEN r.codigo ELSE c.identificador_institucional END,
       CASE p.id_rol WHEN 5 THEN 'system' WHEN 3 THEN 'administrator' ELSE 'receptionist' END,
       CASE p.id_rol WHEN 5 THEN NULL WHEN 3 THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001')
            ELSE (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001') END,
       '10.0.0.' + CAST(10 + p.orden % 40 AS varchar(3)), NULL, c.fecha_creacion
FROM #a_personal p
JOIN dbo.cuenta_usuario c ON c.identificador_institucional = p.identificador
JOIN dbo.empleado e ON e.id_cuenta_usuario = c.id_cuenta_usuario
JOIN dbo.rol r ON r.id_rol = p.id_rol
CROSS JOIN (VALUES ('account_created'), ('identifier_issued')) v(tipo);
GO

-- Bitacora: doctores que atienden menores, desactivaciones con motivo, registro y vinculacion de pacientes xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, e.id_empleado, NULL, 'attends_minors_set', '0', '1', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, DATEADD(month, -8, SYSUTCDATETIME())
FROM dbo.doctor d JOIN dbo.empleado e ON e.id_empleado = d.id_doctor JOIN dbo.cuenta_usuario c ON c.id_cuenta_usuario = e.id_cuenta_usuario
WHERE d.atiende_menores = 1;

INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, e.id_empleado, NULL, 'deactivated', 'activa', 'inactiva',
       CASE WHEN c.identificador_institucional LIKE 'REC-%' THEN 'administrator' ELSE 'receptionist' END,
       CASE WHEN c.identificador_institucional LIKE 'REC-%' THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001')
            ELSE (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001') END,
       '10.0.0.15', N'Baja del personal de prueba', c.fecha_desactivacion
FROM dbo.cuenta_usuario c JOIN dbo.empleado e ON e.id_cuenta_usuario = c.id_cuenta_usuario
WHERE c.activo = 0 AND c.id_rol IN (2, 3, 4);

INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, p.id_paciente, 'deactivated', 'activa', 'inactiva', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.15',
       N'El paciente pidió cerrar su cuenta', c.fecha_desactivacion
FROM dbo.paciente p JOIN dbo.cuenta_usuario c ON c.id_cuenta_usuario = p.id_cuenta_usuario WHERE p.activo = 0;

-- Alta presencial de Teresa Galindo Ruiz y vinculacion de la cuenta adulta de Fernanda Castaneda Ruiz xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT NULL, p.id_paciente, 'record_registered', N'paciente sin cuenta', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, p.fecha_creacion
FROM #a_pac a JOIN dbo.paciente p ON p.id_paciente = a.id_paciente WHERE a.clave IN ('teresa', 'isabela');
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT p.id_cuenta_usuario, p.id_paciente, 'adult_account_linked', N'cuenta adulta vinculada', 'patient', p.id_cuenta_usuario, '189.203.10.20', NULL, DATEADD(day, -90, SYSUTCDATETIME())
FROM #a_pac a JOIN dbo.paciente p ON p.id_paciente = a.id_paciente WHERE a.clave = 'fernanda';
GO

DROP TABLE #a_personal, #a_pac, #a_tut;
GO

-- ===== Módulo B ===== xd
-- ============================================================ xd
-- 007 (fragmento B): datos de prueba de citas, pagos, consultas y cuentas de seguimiento xd
-- Datos ficticios y deterministas anclados a la fecha de ejecucion (hoy en hora local). xd
-- Requiere 001 a 006 y el fragmento A ya cargado; correr una sola vez, si ya hay citas de los pacientes de prueba se aborta. xd
-- Las citas futuras se crean solo con usp_agendar_cita_con_referencia y horarios de fn_horarios_doctor; las pasadas se insertan con datos congelados. xd
-- Pacientes y doctores se buscan por prefijo de CURP (4 letras) e identificador institucional, nunca por llaves numericas. xd
-- Los pacientes de la demostracion quedan libres: Lucia sin citas activas con Trevino, Ibarra ni Luna, y Mateo sin citas con Luna. xd
-- Las tablas #b_* son de trabajo y se borran al final. xd
-- ============================================================ xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para los indices filtrados xd
GO

-- Aborta si el fragmento ya se cargo antes xd
IF EXISTS (SELECT 1 FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
           WHERE p.nombre NOT LIKE N'Prueba%'
             AND LEFT(p.curp, 4) IN ('HEOL','RASJ','PALR','MECS','CAVE','RIBC','SAND','IARA','BATH','CARF','HEOM','GART','MOPI','RIBS','RAAL','SAGP','IARB','BAMD'))
    RAISERROR(N'Los datos de prueba del fragmento B ya existen.', 16, 1);
GO

-- Busquedas de trabajo: cuentas de recepcion, pacientes y doctores xd
CREATE TABLE #b_n (n int NOT NULL PRIMARY KEY);
INSERT INTO #b_n (n)
SELECT TOP (400) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b;

CREATE TABLE #b_cta (clave varchar(20) NOT NULL PRIMARY KEY, id_cuenta int NOT NULL);
INSERT INTO #b_cta (clave, id_cuenta)
SELECT identificador_institucional, id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional IN ('ADM-00001', 'REC-00001', 'REC-00002');

CREATE TABLE #b_pac
(
    prefijo char(4) NOT NULL PRIMARY KEY, id_paciente int NOT NULL, id_expediente int NOT NULL, nacimiento date NOT NULL,
    nombre_completo nvarchar(180) NOT NULL, id_cuenta_propia int NULL, id_tutor int NULL, id_cuenta_tutor int NULL,
    id_cuenta_agenda int NOT NULL, es_recepcion bit NOT NULL, es_menor bit NOT NULL
);
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
DECLARE @rec1 int = (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001');
INSERT INTO #b_pac (prefijo, id_paciente, id_expediente, nacimiento, nombre_completo, id_cuenta_propia, id_tutor, id_cuenta_tutor, id_cuenta_agenda, es_recepcion, es_menor)
SELECT LEFT(p.curp, 4), p.id_paciente, e.id_expediente_medico, p.fecha_nacimiento,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''),
       p.id_cuenta_usuario, t.id_tutor, t.id_cuenta_usuario,
       CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN COALESCE(t.id_cuenta_usuario, @rec1)
            ELSE COALESCE(p.id_cuenta_usuario, @rec1) END,
       CASE WHEN COALESCE(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN t.id_cuenta_usuario ELSE p.id_cuenta_usuario END, 0) = 0 THEN 1 ELSE 0 END,
       CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, @hoy) < 18 THEN 1 ELSE 0 END
FROM dbo.paciente AS p
JOIN dbo.expediente_medico AS e ON e.id_paciente = p.id_paciente
LEFT JOIN dbo.paciente_tutor AS pt ON pt.id_paciente = p.id_paciente AND pt.activo = 1
LEFT JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
WHERE p.nombre NOT LIKE N'Prueba%'
  AND LEFT(p.curp, 4) IN ('HEOL','RASJ','PALR','MECS','CAVE','RIBC','SAND','IARA','BATH','CARF','HEOM','GART','MOPI','RIBS','RAAL','SAGP','IARB','BAMD');
IF (SELECT COUNT(*) FROM #b_pac) <> 18 RAISERROR(N'No se encontraron los 18 pacientes de prueba del fragmento A.', 16, 1);

CREATE TABLE #b_doc
(
    ident varchar(20) NOT NULL PRIMARY KEY, id_doctor int NOT NULL, id_especialidad smallint NOT NULL, codigo char(3) NOT NULL,
    id_cuenta int NOT NULL, cedula varchar(20) NOT NULL, nombre nvarchar(200) NOT NULL
);
INSERT INTO #b_doc (ident, id_doctor, id_especialidad, codigo, id_cuenta, cedula, nombre)
SELECT cu.identificador_institucional, d.id_doctor, d.id_especialidad, s.codigo_institucional, cu.id_cuenta_usuario, d.cedula_profesional, dbo.fn_nombre_doctor(d.id_doctor)
FROM dbo.doctor AS d
JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad
WHERE cu.identificador_institucional LIKE 'DOC-%';
GO

-- Plan de las citas pasadas: estado final, paciente, doctor, dias minimos hacia atras y hora local de inicio xd
-- h: horas antes del inicio de la cancelacion; pg: 0 sin pago, 1 pagada, 2 pago tardio; caso: aw en espera, fu seguimiento, rf reembolso xd
CREATE TABLE #b_plan
(
    k int NOT NULL PRIMARY KEY, estado tinyint NOT NULL, pac char(4) NOT NULL, doc varchar(20) NOT NULL, dmin smallint NOT NULL, hhmm char(5) NOT NULL,
    h smallint NULL, pg tinyint NOT NULL, caso char(2) NULL, tipo varchar(12) NULL, parcial bit NOT NULL, repl bit NOT NULL, rej bit NOT NULL
);
INSERT INTO #b_plan (k, estado, pac, doc, dmin, hhmm, h, pg, caso, tipo, parcial, repl, rej) VALUES
    -- Atendidas (6) xd
    (1, 6, 'HEOL', 'DOC-MGE-00014', 20, '09:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (2, 6, 'HEOL', 'DOC-GIN-00010', 45, '08:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (3, 6, 'RASJ', 'DOC-CAR-00004', 12, '15:00', NULL, 1, NULL, NULL, 0, 0, 1),
    (4, 6, 'RASJ', 'DOC-MGE-00017', 40, '10:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (5, 6, 'CAVE', 'DOC-NEF-00018', 9, '08:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (6, 6, 'CAVE', 'DOC-MGE-00014', 33, '11:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (7, 6, 'BATH', 'DOC-ONC-00030', 15, '10:00', NULL, 1, NULL, NULL, 0, 0, 1),
    (8, 6, 'BATH', 'DOC-CAR-00003', 28, '16:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (9, 6, 'RIBC', 'DOC-DER-00005', 11, '09:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (10, 6, 'MECS', 'DOC-GIN-00009', 7, '14:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (11, 6, 'SAND', 'DOC-ORT-00036', 18, '07:30', NULL, 1, NULL, NULL, 0, 0, 1),
    (12, 6, 'GART', 'DOC-ORT-00037', 25, '17:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (13, 6, 'HEOM', 'DOC-PED-00039', 14, '09:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (15, 6, 'MOPI', 'DOC-PED-00040', 21, '15:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (16, 6, 'RIBS', 'DOC-PED-00041', 16, '08:00', NULL, 1, NULL, NULL, 0, 0, 1),
    (17, 6, 'RAAL', 'DOC-ORT-00035', 30, '14:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (18, 6, 'SAGP', 'DOC-PED-00039', 35, '11:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (19, 6, 'IARB', 'DOC-PED-00040', 10, '16:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (20, 6, 'BAMD', 'DOC-NUT-00023', 24, '09:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (21, 6, 'IARA', 'DOC-NUT-00022', 13, '14:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (22, 6, 'CARF', 'DOC-OFT-00028', 19, '10:00', NULL, 1, NULL, NULL, 0, 0, 0),
    (23, 6, 'PALR', 'DOC-MGE-00016', 60, '15:00', NULL, 1, NULL, NULL, 0, 0, 0),
    -- No acudio (7); las seis primeras tienen cita de reemplazo xd
    (24, 7, 'RIBC', 'DOC-CAR-00004', 6, '16:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (25, 7, 'SAND', 'DOC-NEF-00019', 8, '14:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (26, 7, 'CARF', 'DOC-GIN-00011', 5, '09:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (27, 7, 'MECS', 'DOC-NUT-00025', 4, '15:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (28, 7, 'RIBS', 'DOC-NUT-00023', 9, '10:00', NULL, 1, NULL, NULL, 0, 1, 0),
    (29, 7, 'MOPI', 'DOC-OFT-00026', 3, '08:30', NULL, 1, NULL, NULL, 0, 1, 0),
    (30, 7, 'BATH', 'DOC-OFT-00027', 22, '17:30', NULL, 1, NULL, NULL, 0, 0, 0),
    (31, 7, 'PALR', 'DOC-ONC-00031', 70, '09:00', NULL, 1, NULL, NULL, 0, 0, 0),
    -- Atencion incompleta (8) xd
    (32, 8, 'HEOL', 'DOC-MGE-00014', 2, '09:00', NULL, 1, 'aw', 'doctor', 1, 0, 0),
    (33, 8, 'RASJ', 'DOC-MGE-00017', 3, '10:30', NULL, 1, 'aw', 'receptionist', 0, 0, 0),
    (34, 8, 'CAVE', 'DOC-CAR-00003', 20, '10:00', NULL, 1, 'fu', 'doctor', 1, 1, 0),
    (35, 8, 'BATH', 'DOC-NEF-00020', 26, '09:00', NULL, 1, 'fu', 'receptionist', 0, 1, 0),
    (36, 8, 'RIBC', 'DOC-MGE-00015', 17, '16:00', NULL, 1, 'fu', 'doctor', 1, 1, 0),
    (37, 8, 'GART', 'DOC-GIN-00012', 31, '15:30', NULL, 1, 'fu', 'receptionist', 0, 1, 0),
    (38, 8, 'HEOM', 'DOC-PED-00041', 23, '09:30', NULL, 1, 'fu', 'doctor', 1, 1, 0),
    (39, 8, 'BAMD', 'DOC-PED-00039', 29, '08:30', NULL, 1, 'rf', 'doctor', 1, 0, 0),
    (40, 8, 'IARA', 'DOC-ORT-00034', 34, '08:00', NULL, 1, 'rf', 'system', 1, 0, 0),
    (41, 8, 'RAAL', 'DOC-ORT-00035', 38, '16:00', NULL, 1, 'rf', 'doctor', 1, 0, 0),
    (42, 8, 'MECS', 'DOC-ONC-00032', 44, '15:00', NULL, 1, 'rf', 'system', 1, 0, 0),
    -- Canceladas por el doctor (5), aprobadas por recepcion xd
    (43, 5, 'SAND', 'DOC-DER-00006', 5, '14:30', 44, 1, NULL, NULL, 0, 0, 0),
    (44, 5, 'RASJ', 'DOC-OFT-00029', 12, '16:00', 44, 1, NULL, NULL, 0, 0, 0),
    (45, 5, 'CARF', 'DOC-ORT-00037', 27, '18:00', 44, 1, NULL, NULL, 0, 0, 0),
    (46, 5, 'RIBS', 'DOC-PED-00040', 7, '14:00', 44, 1, NULL, NULL, 0, 0, 0),
    (47, 5, 'SAGP', 'DOC-PED-00041', 19, '11:30', 44, 1, NULL, NULL, 0, 0, 0),
    (48, 5, 'HEOL', 'DOC-DER-00008', 36, '17:00', -1, 1, NULL, NULL, 0, 0, 0),
    -- Canceladas por el paciente (4): cuatro ya pagadas y tres sin pago xd
    (49, 4, 'MECS', 'DOC-GIN-00009', 15, '16:00', 60, 1, NULL, NULL, 0, 0, 0),
    (50, 4, 'RIBC', 'DOC-DER-00005', 32, '10:00', 30, 1, NULL, NULL, 0, 0, 0),
    (51, 4, 'IARB', 'DOC-PED-00039', 26, '09:00', 60, 1, NULL, NULL, 0, 0, 0),
    (52, 4, 'BATH', 'DOC-NUT-00025', 8, '16:00', 10, 1, NULL, NULL, 0, 0, 0),
    (53, 4, 'SAND', 'DOC-MGE-00016', 14, '14:30', NULL, 0, NULL, NULL, 0, 0, 0),
    (54, 4, 'CAVE', 'DOC-ONC-00031', 22, '08:00', NULL, 0, NULL, NULL, 0, 0, 0),
    (55, 4, 'MOPI', 'DOC-PED-00041', 37, '10:00', NULL, 0, NULL, NULL, 0, 0, 0),
    -- Canceladas por falta de pago (3); la primera recibio un pago tardio xd
    (56, 3, 'RASJ', 'DOC-NEF-00018', 16, '11:00', NULL, 2, NULL, NULL, 0, 0, 0),
    (57, 3, 'CARF', 'DOC-OFT-00027', 10, '18:00', NULL, 0, NULL, NULL, 0, 0, 0),
    (58, 3, 'GART', 'DOC-MGE-00017', 41, '12:00', NULL, 0, NULL, NULL, 0, 0, 0),
    (59, 3, 'RAAL', 'DOC-ORT-00035', 11, '14:30', NULL, 0, NULL, NULL, 0, 0, 0),
    (60, 3, 'BAMD', 'DOC-PED-00040', 5, '17:00', NULL, 0, NULL, NULL, 0, 0, 0),
    (61, 3, 'PALR', 'DOC-ORT-00036', 55, '10:30', NULL, 0, NULL, NULL, 0, 0, 0);
GO

-- Resuelve fecha, consultorio y turno de cada cita pasada con fn_bloque_para_inicio (el primer dia valido desde dmin hacia atras) xd
CREATE TABLE #b_c
(
    k int NOT NULL PRIMARY KEY, estado tinyint NOT NULL, id_paciente int NOT NULL, id_expediente int NOT NULL,
    id_doctor int NOT NULL, id_cuenta_doctor int NOT NULL, id_especialidad smallint NOT NULL,
    id_consultorio smallint NOT NULL, id_turno tinyint NOT NULL, inicio datetime2(3) NOT NULL, creacion datetime2(3) NULL,
    limite datetime2(3) NULL, precio decimal(12,2) NOT NULL, id_cuenta_agenda int NOT NULL, es_recepcion bit NOT NULL,
    id_politica smallint NOT NULL, pg tinyint NOT NULL, folio varchar(20) NULL, id_cita int NULL, id_linea int NULL, codigo char(20) NULL,
    pago_en datetime2(3) NULL, cancel_en datetime2(3) NULL, cancel_cuenta int NULL, cancel_motivo nvarchar(300) NULL,
    evidencia nvarchar(300) NULL, derecho decimal(12,2) NULL, llegada_en datetime2(3) NULL, consulta_ini datetime2(3) NULL,
    emision datetime2(3) NULL, apertura datetime2(3) NULL, eleccion datetime2(3) NULL, id_receta int NULL, id_caso int NULL
);
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
DECLARE @pol smallint = (SELECT TOP (1) pc.id_politica_cancelacion FROM dbo.politica_cancelacion AS pc
                         WHERE pc.fecha_vigencia_inicio <= @hoy AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= @hoy)
                         ORDER BY pc.fecha_vigencia_inicio DESC);
INSERT INTO #b_c (k, estado, id_paciente, id_expediente, id_doctor, id_cuenta_doctor, id_especialidad, id_consultorio, id_turno, inicio, precio, id_cuenta_agenda, es_recepcion, id_politica, pg)
SELECT p.k, p.estado, pa.id_paciente, pa.id_expediente, d.id_doctor, d.id_cuenta, d.id_especialidad, x.id_consultorio, x.id_turno, x.inicio,
       s.precio_consulta, pa.id_cuenta_agenda, pa.es_recepcion, @pol, p.pg
FROM #b_plan AS p
JOIN #b_pac AS pa ON pa.prefijo = p.pac
JOIN #b_doc AS d ON d.ident = p.doc
JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad
CROSS APPLY (
    SELECT TOP (1) c.inicio, b.id_consultorio, b.id_turno
    FROM (SELECT v.n, dbo.fn_utc_desde_local(DATEADD(minute, DATEDIFF(minute, '00:00:00', CAST(p.hhmm AS time(0))), CAST(DATEADD(day, -v.n, @hoy) AS datetime2(3)))) AS inicio
          FROM #b_n AS v WHERE v.n >= p.dmin AND v.n < p.dmin + 70) AS c
    CROSS APPLY dbo.fn_bloque_para_inicio(d.id_doctor, c.inicio) AS b
    ORDER BY c.n
) AS x;
IF (SELECT COUNT(*) FROM #b_c) <> (SELECT COUNT(*) FROM #b_plan) RAISERROR(N'Alguna cita pasada no encontro un dia valido en la agenda del doctor.', 16, 1);

-- Fechas derivadas: creacion 5 dias antes, pago a los 25 a 45 minutos, llegada de 5 a 14 minutos antes xd
UPDATE c SET
    creacion = DATEADD(hour, -(120 + (c.k % 4) * 6), c.inicio),
    llegada_en = DATEADD(minute, -(5 + c.k % 10), c.inicio),
    consulta_ini = DATEADD(minute, 5 + c.k % 10, c.inicio)
FROM #b_c AS c;
UPDATE c SET
    limite = DATEADD(hour, 8, c.creacion),
    pago_en = CASE c.pg WHEN 1 THEN DATEADD(minute, 25 + c.k % 20, c.creacion) WHEN 2 THEN DATEADD(minute, 540 + c.k, c.creacion) END,
    emision = DATEADD(minute, 40 + (c.k % 5) * 5, c.consulta_ini)
FROM #b_c AS c;
-- Apertura del caso de atencion incompleta y eleccion del paciente (seguimiento dentro de 48 horas) xd
UPDATE c SET
    apertura = CASE p.tipo WHEN 'doctor' THEN DATEADD(minute, 125, c.inicio) WHEN 'receptionist' THEN DATEADD(minute, 150, c.inicio) WHEN 'system' THEN DATEADD(hour, 24, c.inicio) END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado = 8;
UPDATE c SET
    eleccion = CASE p.caso WHEN 'fu' THEN DATEADD(hour, 8 + c.k % 30, c.apertura) WHEN 'rf' THEN DATEADD(hour, 3 + c.k % 60, c.apertura) END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado = 8;
-- Cancelaciones: el paciente (o su tutor) cancela las de estado 4; recepcion aprueba las del doctor (estado 5) xd
UPDATE c SET
    cancel_en = CASE WHEN c.estado = 4 AND p.pg = 1 THEN DATEADD(hour, -p.h, c.inicio)
                     WHEN c.estado = 4 THEN DATEADD(minute, 120 + c.k, c.creacion)
                     WHEN c.estado = 5 THEN DATEADD(hour, -p.h, c.inicio) END,
    cancel_cuenta = CASE WHEN c.estado = 4 THEN c.id_cuenta_agenda
                         WHEN c.estado = 5 THEN (SELECT id_cuenta FROM #b_cta WHERE clave = CASE WHEN c.k % 2 = 0 THEN 'REC-00001' ELSE 'REC-00002' END) END,
    cancel_motivo = CASE WHEN c.estado = 4 THEN N'El paciente no podrá asistir en la fecha de la cita.'
                         WHEN c.estado = 5 THEN N'Cancelación solicitada por el doctor y aprobada por recepción.' END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado IN (4, 5);
UPDATE c SET
    evidencia = CASE WHEN c.estado = 5 AND c.cancel_en >= c.inicio THEN N'Constancia de incapacidad médica del doctor (documento ficticio).' END,
    derecho = CASE WHEN c.estado = 4 AND c.pg = 1 THEN CAST(ROUND(c.precio * dbo.fn_porcentaje_reembolso(c.cancel_en, c.inicio, c.id_politica) / 100.0, 2) AS decimal(12,2))
                   WHEN c.estado = 5 THEN c.precio END
FROM #b_c AS c WHERE c.estado IN (4, 5);

-- Folios y lineas de captura con las mismas secuencias que usa el procedimiento de agenda xd
CREATE TABLE #b_f (k int NOT NULL PRIMARY KEY, n int NOT NULL, nl bigint NOT NULL);
INSERT INTO #b_f (k, n, nl)
SELECT c.k, NEXT VALUE FOR dbo.seq_folio_cita OVER (ORDER BY c.creacion, c.k), NEXT VALUE FOR dbo.seq_linea_captura OVER (ORDER BY c.creacion, c.k)
FROM #b_c AS c;
UPDATE c SET
    folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(c.creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(f.n AS varchar(6)), 6),
    codigo = '048261203301' + RIGHT('00000000' + CAST(f.nl AS varchar(20)), 8)
FROM #b_c AS c JOIN #b_f AS f ON f.k = c.k;
GO

-- Alta de las citas pasadas y de sus lineas de captura xd
INSERT INTO dbo.cita
    (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
     fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_cancelacion, id_cuenta_cancelacion,
     motivo_cancelacion, evidencia_cancelacion, derecho_reembolso, fecha_creacion)
SELECT c.folio, c.id_paciente, c.id_doctor, c.id_especialidad, c.id_consultorio, c.id_turno, c.id_politica, c.estado,
       c.inicio, DATEADD(minute, 120, c.inicio), c.precio, c.limite, c.id_cuenta_agenda, c.cancel_en, c.cancel_cuenta,
       c.cancel_motivo, c.evidencia, c.derecho, c.creacion
FROM #b_c AS c ORDER BY c.creacion, c.k;
UPDATE c SET id_cita = x.id_cita FROM #b_c AS c JOIN dbo.cita AS x ON x.folio = c.folio;

INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado, referencia_proveedor)
SELECT c.id_cita, c.codigo, c.precio, 'MXN', c.creacion, c.limite,
       CASE WHEN c.pg = 1 THEN 'paid' WHEN c.estado = 4 THEN 'canceled' ELSE 'expired' END,
       CASE WHEN c.pg = 1 THEN 'SIM-' + RIGHT(c.codigo, 8) END
FROM #b_c AS c ORDER BY c.creacion, c.k;
UPDATE c SET id_linea = l.id_linea_captura FROM #b_c AS c JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita;
GO

-- Citas futuras: solo con usp_agendar_cita_con_referencia y horarios libres de fn_horarios_doctor xd
-- ref_h: horas antes de ahora para la referencia; salto: cuantos horarios libres se saltan; pagar: 1 si el simulador de pago ya la liquido xd
CREATE TABLE #b_fut
(
    k int NOT NULL PRIMARY KEY, pac char(4) NOT NULL, doc varchar(20) NOT NULL, ref_h smallint NOT NULL, salto smallint NOT NULL,
    pagar bit NOT NULL, solicita_cancelar bit NOT NULL, folio varchar(20) NULL, id_cita int NULL, ref datetime2(3) NULL
);
INSERT INTO #b_fut (k, pac, doc, ref_h, salto, pagar, solicita_cancelar) VALUES
    (1, 'RASJ', 'DOC-CAR-00004', -1, 0, 0, 0),
    (2, 'MECS', 'DOC-GIN-00009', -3, 1, 1, 1),
    (3, 'CAVE', 'DOC-NEF-00018', -1, 2, 0, 0),
    (4, 'RIBC', 'DOC-DER-00005', -4, 0, 1, 0),
    (5, 'SAND', 'DOC-MGE-00014', -3, 1, 1, 1),
    (6, 'IARA', 'DOC-NUT-00022', -5, 2, 1, 1),
    (7, 'BATH', 'DOC-ONC-00030', -3, 3, 1, 0),
    (8, 'CARF', 'DOC-OFT-00028', -4, 0, 1, 0),
    (9, 'GART', 'DOC-ORT-00036', -3, 1, 1, 0),
    (10, 'MOPI', 'DOC-PED-00039', -3, 0, 1, 0),
    (11, 'HEOM', 'DOC-PED-00040', -4, 1, 1, 0),
    (12, 'RIBS', 'DOC-PED-00041', -3, 2, 1, 0),
    (13, 'RAAL', 'DOC-ORT-00035', -1, 0, 0, 0),
    (14, 'SAGP', 'DOC-PED-00039', -5, 4, 1, 0),
    (15, 'HEOL', 'DOC-MGE-00015', -3, 0, 1, 0);

CREATE TABLE #b_res (folio varchar(20), status nvarchar(100), paymentReference char(20), paymentDeadline datetime2(3), price decimal(12,2));
DECLARE @k int, @ref datetime2(3), @idp int, @idd int, @ide smallint, @cta int, @salto int, @ini datetime2(3);
WHILE EXISTS (SELECT 1 FROM #b_fut WHERE folio IS NULL)
BEGIN
    SELECT TOP (1) @k = f.k, @ref = DATEADD(hour, f.ref_h, SYSUTCDATETIME()), @idp = pa.id_paciente, @idd = d.id_doctor,
           @ide = d.id_especialidad, @cta = CASE WHEN pa.es_recepcion = 1 THEN pa.id_cuenta_agenda END, @salto = f.salto
    FROM #b_fut AS f JOIN #b_pac AS pa ON pa.prefijo = f.pac JOIN #b_doc AS d ON d.ident = f.doc
    WHERE f.folio IS NULL ORDER BY f.k;
    SET @ini = NULL;
    SELECT @ini = h.fecha_inicio
    FROM dbo.fn_horarios_doctor(@idd, DATEADD(day, 3, @ref), DATEADD(day, 40, @ref), @ref) AS h
    WHERE NOT EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = @idp AND c.id_estado_cita IN (1, 2)
                      AND c.fecha_inicio < h.fecha_fin AND c.fecha_fin > h.fecha_inicio)
    ORDER BY h.fecha_inicio OFFSET @salto ROWS FETCH NEXT 1 ROWS ONLY;
    IF @ini IS NULL THROW 50000, N'No hay un horario libre para una cita futura de prueba.', 1;
    DELETE FROM #b_res;
    INSERT INTO #b_res EXEC dbo.usp_agendar_cita_con_referencia
        @id_paciente = @idp, @id_doctor = @idd, @id_especialidad = @ide, @fecha_inicio_utc = @ini, @fecha_referencia = @ref, @id_cuenta_agenda = @cta;
    UPDATE #b_fut SET folio = (SELECT TOP (1) folio FROM #b_res), ref = @ref WHERE k = @k;
END;
UPDATE f SET id_cita = c.id_cita FROM #b_fut AS f JOIN dbo.cita AS c ON c.folio = f.folio;
GO

-- Pagos del simulador: evento, pago verificado, linea pagada y cita en estado 2 xd
CREATE TABLE #b_pg (id_cita int NOT NULL, id_linea int NOT NULL, folio varchar(20) NOT NULL, codigo char(20) NOT NULL, monto decimal(12,2) NOT NULL, pago_en datetime2(3) NOT NULL, tardio bit NOT NULL, futura bit NOT NULL);
INSERT INTO #b_pg (id_cita, id_linea, folio, codigo, monto, pago_en, tardio, futura)
SELECT c.id_cita, c.id_linea, c.folio, c.codigo, c.precio, c.pago_en, CASE WHEN c.pg = 2 THEN 1 ELSE 0 END, 0
FROM #b_c AS c WHERE c.pg > 0;
INSERT INTO #b_pg (id_cita, id_linea, folio, codigo, monto, pago_en, tardio, futura)
SELECT f.id_cita, l.id_linea_captura, f.folio, l.codigo_referencia, l.monto, DATEADD(minute, 20 + f.k, f.ref), 0, 1
FROM #b_fut AS f JOIN dbo.linea_captura AS l ON l.id_cita = f.id_cita WHERE f.pagar = 1;

INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
SELECT g.id_linea, 'SIM-EVT-' + g.folio, 'SIMTXN-' + RIGHT(g.codigo, 12), g.codigo, g.monto, 'MXN', g.pago_en,
       DATEADD(second, 20, g.pago_en), DATEADD(second, 45, g.pago_en),
       N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(g.codigo) + N'","monto":' + CAST(g.monto AS nvarchar(20)) + N',"estatus":"aprobado"}',
       CASE WHEN g.tardio = 1 THEN 'late' ELSE 'matched' END, 'system', DATEADD(second, 45, g.pago_en),
       CASE WHEN g.tardio = 1 THEN 'refund_requested' ELSE 'applied' END
FROM #b_pg AS g ORDER BY g.pago_en, g.id_cita;

INSERT INTO dbo.pago_en_linea
    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
SELECT g.id_linea, e.id_evento_proveedor_pago, e.id_transaccion_proveedor, g.monto, 'MXN', g.pago_en, e.fecha_verificacion, e.fecha_verificacion
FROM #b_pg AS g JOIN dbo.evento_proveedor_pago AS e ON e.clave_deduplicacion = 'SIM-EVT-' + g.folio
ORDER BY g.pago_en, g.id_cita;

-- Las citas futuras pagadas pasan a estado 2 y su linea a pagada; las pasadas ya se insertaron con su estado final xd
UPDATE l SET estado = 'paid', referencia_proveedor = 'SIM-' + RIGHT(l.codigo_referencia, 8)
FROM dbo.linea_captura AS l JOIN #b_pg AS g ON g.id_linea = l.id_linea_captura WHERE g.futura = 1;
UPDATE c SET id_estado_cita = 2 FROM dbo.cita AS c JOIN #b_pg AS g ON g.id_cita = c.id_cita WHERE g.futura = 1;

-- Eventos especiales: pago rechazado (PAC-14), notificacion duplicada y pago sin linea conocida xd
INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
SELECT l.id_linea_captura, 'SIM-EVT-DECL-' + f.folio, NULL, l.codigo_referencia, l.monto, 'MXN', NULL,
       DATEADD(minute, 30, f.ref), NULL,
       N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(l.codigo_referencia) + N'","estatus":"rechazado","motivo":"fondos insuficientes"}',
       'declined', 'system', NULL, DATEADD(minute, 31, f.ref), 'discarded'
FROM #b_fut AS f JOIN dbo.linea_captura AS l ON l.id_cita = f.id_cita WHERE f.k = 1;
INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
SELECT e.id_linea_captura, 'SIM-EVT-DUP-' + f.folio, e.id_transaccion_proveedor, e.codigo_referencia, e.monto, 'MXN', e.fecha_pago_proveedor,
       DATEADD(minute, 3, e.fecha_recepcion), DATEADD(minute, 3, e.fecha_verificacion), e.carga_cruda,
       'duplicate', 'system', NULL, DATEADD(minute, 3, e.fecha_verificacion), 'discarded'
FROM #b_fut AS f JOIN dbo.evento_proveedor_pago AS e ON e.clave_deduplicacion = 'SIM-EVT-' + f.folio WHERE f.k = 2;
INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
VALUES (NULL, 'SIM-EVT-SINREF-0001', 'SIMTXN-SINREF0001', '04826120330199999999', 450.00, 'MXN', DATEADD(day, -3, SYSUTCDATETIME()),
        DATEADD(day, -3, SYSUTCDATETIME()), NULL,
        N'{"simulador":"pago-en-linea","referencia":"04826120330199999999","monto":450.00,"estatus":"aprobado"}',
        'unmatched', 'account', (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001'), DATEADD(day, -2, SYSUTCDATETIME()), 'discarded');
GO

-- Bitacora de estado de las citas pasadas: creacion, pago y estado final xd
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio, c.creacion, NULL, 1, c.inicio, c.id_especialidad, c.precio, c.id_politica, 0,
       CASE WHEN c.es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END, c.id_cuenta_agenda,
       CASE WHEN c.es_recepcion = 1 THEN N'Agendada por recepción; plazo de pago de 8 horas.' ELSE N'Agendada en línea; plazo de pago de 8 horas.' END
FROM #b_c AS c;

-- Pago verificado (1 a 2) de todas las citas pagadas, pasadas y futuras; el pago tardio no cambia el estado xd
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT x.id_cita, x.folio, DATEADD(second, 45, g.pago_en), 1, 2, x.fecha_inicio, x.id_especialidad, x.precio, x.id_politica_cancelacion, 0,
       'system', NULL, N'Verificación del pago en línea'
FROM #b_pg AS g JOIN dbo.cita AS x ON x.id_cita = g.id_cita WHERE g.tardio = 0;

-- Estado final de cada cita pasada xd
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio,
       CASE c.estado WHEN 3 THEN c.limite WHEN 4 THEN c.cancel_en WHEN 5 THEN c.cancel_en WHEN 6 THEN c.emision
                     WHEN 7 THEN DATEADD(minute, 130, c.inicio) WHEN 8 THEN c.apertura END,
       CASE WHEN c.estado IN (3, 4) AND c.pg <> 1 THEN 1 ELSE 2 END, c.estado, c.inicio, c.id_especialidad, c.precio, c.id_politica,
       CASE WHEN c.estado IN (4, 5) THEN ISNULL(c.derecho, 0) ELSE 0 END,
       CASE WHEN c.estado IN (3, 7) THEN 'system'
            WHEN c.estado = 4 THEN CASE WHEN c.es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END
            WHEN c.estado = 5 THEN 'receptionist'
            WHEN c.estado = 6 THEN 'doctor'
            WHEN c.estado = 8 THEN CASE p.tipo WHEN 'doctor' THEN 'doctor' WHEN 'receptionist' THEN 'receptionist' ELSE 'system' END END,
       CASE WHEN c.estado IN (3, 7) THEN NULL
            WHEN c.estado IN (4, 5) THEN c.cancel_cuenta
            WHEN c.estado = 6 THEN c.id_cuenta_doctor
            WHEN c.estado = 8 THEN CASE p.tipo WHEN 'doctor' THEN c.id_cuenta_doctor WHEN 'receptionist' THEN (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001') END END,
       CASE c.estado WHEN 3 THEN N'Vencimiento del plazo de pago de 8 horas.'
                     WHEN 4 THEN N'Cancelación solicitada por el paciente.'
                     WHEN 5 THEN N'Cancelación del doctor aprobada por recepción.'
                     WHEN 6 THEN N'Consulta cerrada con receta emitida.'
                     WHEN 7 THEN N'El paciente no acudió dentro de la ventana de la cita.'
                     WHEN 8 THEN N'Consulta declarada incompleta.' END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k;
GO

-- Catalogo de textos clinicos por especialidad para las recetas de prueba xd
CREATE TABLE #b_clin
(
    codigo char(3) NOT NULL PRIMARY KEY, hallazgos nvarchar(400), diagnostico nvarchar(300), tratamiento nvarchar(400), observaciones nvarchar(300),
    desenlace nvarchar(300), med1 nvarchar(200), ins1 nvarchar(300), med2 nvarchar(200), ins2 nvarchar(300), serv nvarchar(200), indic nvarchar(300)
);
INSERT INTO #b_clin VALUES
    ('CAR', N'Ritmo cardiaco regular y presión arterial elevada en reposo.', N'Hipertensión arterial sistémica leve', N'Antihipertensivo y reducción de sodio en la dieta.', N'Registrar la presión arterial en casa dos veces al día.', N'Alta con tratamiento y control en tres meses', N'Losartán 50 mg tabletas', N'Una tableta cada 24 horas por la mañana.', N'Ácido acetilsalicílico 100 mg tabletas', N'Una tableta cada 24 horas después del desayuno.', N'Electrocardiograma', N'Realizar antes de la próxima cita.'),
    ('DER', N'Placas eritematosas con descamación leve en codos y cuello.', N'Dermatitis atópica', N'Emoliente diario y corticoide tópico de baja potencia por siete días.', N'Evitar jabones perfumados y baños calientes.', N'Alta con tratamiento tópico', N'Hidrocortisona crema 1%', N'Aplicar una capa fina dos veces al día por siete días.', N'Loratadina 10 mg tabletas', N'Una tableta cada 24 horas si hay comezón.', N'Biopsia de piel', N'Solo si no mejora en cuatro semanas.'),
    ('GIN', N'Exploración sin hallazgos agudos; flujo vaginal escaso.', N'Vaginosis bacteriana', N'Antimicrobiano oral por siete días y seguimiento.', N'Abstinencia durante el tratamiento.', N'Alta con tratamiento y control opcional', N'Metronidazol 500 mg tabletas', N'Una tableta cada 12 horas por siete días.', N'Probiótico vaginal', N'Un óvulo cada noche por cinco días.', N'Papanicolaou', N'Realizar en el siguiente control anual.'),
    ('MGE', N'Faringe eritematosa, temperatura de 37.8 grados.', N'Faringitis aguda', N'Analgésico y antiinflamatorio, líquidos abundantes y reposo.', N'Regresar si hay fiebre mayor de 39 grados.', N'Alta con tratamiento sintomático', N'Paracetamol 500 mg tabletas', N'Una tableta cada 8 horas por tres días.', N'Ibuprofeno 400 mg tabletas', N'Una tableta cada 8 horas con alimentos.', N'Química sanguínea', N'Realizar en ayuno de ocho horas.'),
    ('NEF', N'Edema leve en tobillos y presión arterial en el límite alto.', N'Enfermedad renal crónica estadio 2', N'Control de presión y dieta baja en sodio y proteínas.', N'Evitar antiinflamatorios no esteroideos.', N'Control en seis semanas con laboratorios', N'Losartán 50 mg tabletas', N'Una tableta cada 24 horas.', N'Bicarbonato de sodio 650 mg', N'Una tableta cada 12 horas con agua.', N'Examen general de orina', N'Muestra de la primera orina de la mañana.'),
    ('NUT', N'Índice de masa corporal de 29 con circunferencia abdominal aumentada.', N'Sobrepeso', N'Plan de alimentación de 1800 kilocalorías y actividad física moderada.', N'Registrar los alimentos durante siete días.', N'Alta con plan de alimentación', N'Vitamina D3 1000 UI cápsulas', N'Una cápsula cada 24 horas con el desayuno.', N'Fibra soluble en polvo', N'Una cucharada en agua antes de la comida.', N'Bioimpedancia', N'Traer ropa ligera a la próxima cita.'),
    ('OFT', N'Agudeza visual 20/40 en ojo derecho, fondo de ojo normal.', N'Miopía leve', N'Corrección óptica y descansos visuales frecuentes.', N'Limitar el tiempo continuo de pantalla.', N'Alta con receta de lentes', N'Lágrimas artificiales 0.4%', N'Una gota en cada ojo cada 8 horas por diez días.', N'Solución salina oftálmica', N'Una gota por la noche si hay resequedad.', N'Examen de agudeza visual', N'Repetir en seis meses.'),
    ('ONC', N'Estudios previos sin evidencia de actividad tumoral.', N'Seguimiento oncológico en vigilancia', N'Vigilancia clínica y estudios de control semestrales.', N'Mantener actividad física y revisión de signos de alarma.', N'Control en seis meses', N'Omeprazol 20 mg cápsulas', N'Una cápsula cada 24 horas en ayunas.', N'Ácido fólico 5 mg tabletas', N'Una tableta cada 24 horas.', N'Marcadores tumorales', N'Realizar dos semanas antes del control.'),
    ('ORT', N'Dolor a la palpación lumbar sin déficit neurológico.', N'Lumbalgia mecánica', N'Analgésico, medidas posturales y ejercicios de estiramiento.', N'Evitar cargar objetos pesados por dos semanas.', N'Alta con tratamiento y rehabilitación', N'Naproxeno 500 mg tabletas', N'Una tableta cada 12 horas con alimentos por cinco días.', N'Complejo B inyectable', N'Una ampolleta cada 48 horas, tres dosis.', N'Radiografía de rodilla', N'Solo si el dolor persiste después de dos semanas.'),
    ('PED', N'Temperatura de 38 grados, garganta enrojecida, buen estado general.', N'Infección viral de vías respiratorias altas', N'Hidratación, reposo y control de la fiebre.', N'Vigilar datos de dificultad para respirar.', N'Alta con tratamiento sintomático', N'Paracetamol suspensión 160 mg/5 ml', N'La dosis indicada por peso cada 8 horas si hay fiebre.', N'Solución salina nasal', N'Dos gotas en cada fosa nasal cada 8 horas.', N'Vacunación infantil', N'Revisar el esquema en la próxima visita.');
GO

-- Recetas: emitidas (estado 6) e incompletas con atencion parcial (estado 8) xd
CREATE TABLE #b_rf (k int NOT NULL PRIMARY KEY, n int NOT NULL);
INSERT INTO #b_rf (k, n)
SELECT c.k, NEXT VALUE FOR dbo.seq_folio_receta OVER (ORDER BY c.emision, c.k) FROM #b_c AS c WHERE c.estado = 6;

INSERT INTO dbo.receta
    (id_cita, id_doctor, id_expediente_medico, estado, folio, fecha_inicio, fecha_ultimo_guardado, fecha_emision, peso_kg, estatura_cm,
     hallazgos, diagnostico, tratamiento, observaciones, desenlace, nombre_doctor_congelado, cedula_doctor_congelada, nombre_paciente_congelado, edad_paciente_anios)
SELECT c.id_cita, c.id_doctor, c.id_expediente, 'issued',
       'REC-' + CAST(YEAR(dbo.fn_hora_local(c.emision)) AS char(4)) + '-' + RIGHT('000000' + CAST(f.n AS varchar(6)), 6),
       c.consulta_ini, c.emision, c.emision,
       CAST(CASE WHEN dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date)) < 18
                 THEN 10 + dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date)) * 2.8 ELSE 55 + (c.k * 7) % 35 END AS decimal(5,2)),
       CAST(CASE WHEN dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date)) < 18
                 THEN 80 + dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date)) * 6 ELSE 150 + (c.k * 11) % 30 END AS decimal(5,1)),
       t.hallazgos, t.diagnostico, t.tratamiento, t.observaciones, t.desenlace,
       d.nombre, d.cedula, pa.nombre_completo, dbo.fn_edad_paciente(pa.nacimiento, CAST(dbo.fn_hora_local(c.inicio) AS date))
FROM #b_c AS c
JOIN #b_rf AS f ON f.k = c.k
JOIN #b_pac AS pa ON pa.id_paciente = c.id_paciente
JOIN #b_doc AS d ON d.id_doctor = c.id_doctor
JOIN #b_clin AS t ON t.codigo = d.codigo
WHERE c.estado = 6 ORDER BY c.emision, c.k;

-- Consulta que quedo incompleta con atencion parcial: sin folio ni datos congelados xd
INSERT INTO dbo.receta
    (id_cita, id_doctor, id_expediente_medico, estado, folio, fecha_inicio, fecha_ultimo_guardado, fecha_emision, hallazgos)
SELECT c.id_cita, c.id_doctor, c.id_expediente, 'incomplete', NULL, c.consulta_ini, DATEADD(minute, 20, c.consulta_ini), NULL, t.hallazgos
FROM #b_c AS c
JOIN #b_plan AS p ON p.k = c.k AND p.parcial = 1
JOIN #b_doc AS d ON d.id_doctor = c.id_doctor
JOIN #b_clin AS t ON t.codigo = d.codigo
WHERE c.estado = 8;
UPDATE c SET id_receta = r.id_receta FROM #b_c AS c JOIN dbo.receta AS r ON r.id_cita = c.id_cita;

-- Lineas de medicamentos y de servicios indicados, escritas como texto xd
INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones)
SELECT c.id_receta, 1, t.med1, t.ins1 FROM #b_c AS c JOIN #b_doc AS d ON d.id_doctor = c.id_doctor JOIN #b_clin AS t ON t.codigo = d.codigo WHERE c.estado = 6;
INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones)
SELECT c.id_receta, 2, t.med2, t.ins2 FROM #b_c AS c JOIN #b_doc AS d ON d.id_doctor = c.id_doctor JOIN #b_clin AS t ON t.codigo = d.codigo WHERE c.estado = 6 AND c.k % 2 = 0;
INSERT INTO dbo.partida_servicio_receta (id_receta, numero_linea, texto_servicio, indicacion)
SELECT c.id_receta, 1, t.serv, t.indic FROM #b_c AS c JOIN #b_doc AS d ON d.id_doctor = c.id_doctor JOIN #b_clin AS t ON t.codigo = d.codigo WHERE c.estado = 6 AND c.k % 2 = 1;

-- Adendas con motivo sobre recetas emitidas xd
INSERT INTO dbo.adenda_receta (id_receta, id_doctor, texto_adenda, motivo, fecha_creacion)
SELECT c.id_receta, c.id_doctor, N'Se aclara que la indicación del medicamento se mantiene hasta la siguiente revisión.',
       N'Aclaración de la duración del tratamiento', DATEADD(hour, 2 + c.k % 5, c.emision)
FROM #b_c AS c WHERE c.estado = 6 AND (c.k % 2 = 0 OR c.k = 1);

-- Llegadas verificadas por recepcion (la INE del paciente adulto o, de un menor, la de su tutor presente) xd
INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, documento_identidad_otro, id_tutor, notas)
SELECT c.id_cita, (SELECT id_cuenta FROM #b_cta WHERE clave = CASE WHEN c.k % 2 = 0 THEN 'REC-00001' ELSE 'REC-00002' END),
       c.llegada_en, 'ine', NULL, CASE WHEN pa.es_menor = 1 THEN pa.id_tutor END,
       CASE WHEN c.k % 5 = 0 THEN N'Llegó acompañado de un familiar.' END
FROM #b_c AS c JOIN #b_pac AS pa ON pa.id_paciente = c.id_paciente
WHERE c.estado IN (6, 8) ORDER BY c.llegada_en, c.k;
GO

-- Historial de consultas (solo insercion): desenlace de cada cita atendida, ausente, incompleta, cancelada por el doctor o con solicitud rechazada xd
INSERT INTO dbo.bitacora_historial_consulta
    (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
     desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
SELECT CASE c.estado WHEN 6 THEN 'doctor' WHEN 7 THEN 'system' WHEN 5 THEN 'receptionist'
                     WHEN 8 THEN CASE p.tipo WHEN 'doctor' THEN 'doctor' WHEN 'receptionist' THEN 'receptionist' ELSE 'system' END END,
       CASE c.estado WHEN 6 THEN c.id_cuenta_doctor WHEN 7 THEN NULL WHEN 5 THEN c.cancel_cuenta
                     WHEN 8 THEN CASE p.tipo WHEN 'doctor' THEN c.id_cuenta_doctor WHEN 'receptionist' THEN (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001') END END,
       CASE WHEN c.estado = 7 OR (c.estado = 8 AND p.tipo = 'system') THEN NULL ELSE '10.20.1.' + CAST(10 + c.k AS varchar(3)) END,
       c.id_cita, c.folio, CAST(dbo.fn_hora_local(c.inicio) AS date), CAST(dbo.fn_hora_local(c.inicio) AS time(0)), c.id_paciente,
       r.folio, c.id_doctor,
       CASE c.estado WHEN 6 THEN 'completed' WHEN 7 THEN 'no_show' WHEN 5 THEN 'canceled_by_doctor' WHEN 8 THEN 'incomplete' END,
       c.id_especialidad, c.id_consultorio,
       CASE c.estado WHEN 6 THEN c.emision WHEN 7 THEN DATEADD(minute, 130, c.inicio) WHEN 5 THEN c.cancel_en WHEN 8 THEN c.apertura END
FROM #b_c AS c
JOIN #b_plan AS p ON p.k = c.k
LEFT JOIN dbo.receta AS r ON r.id_cita = c.id_cita AND r.estado = 'issued'
WHERE c.estado IN (5, 6, 7, 8);
-- Solicitudes de cancelacion del doctor rechazadas por recepcion sobre citas que si se atendieron xd
INSERT INTO dbo.bitacora_historial_consulta
    (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
     desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
SELECT 'receptionist', (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00002'), '10.20.1.5',
       c.id_cita, c.folio, CAST(dbo.fn_hora_local(c.inicio) AS date), CAST(dbo.fn_hora_local(c.inicio) AS time(0)), c.id_paciente,
       NULL, c.id_doctor, 'request_rejected', c.id_especialidad, c.id_consultorio, DATEADD(hour, -50, c.inicio)
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE p.rej = 1;
GO

-- Casos de atencion incompleta con la eleccion del paciente xd
INSERT INTO dbo.caso_seguimiento_consulta
    (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada, eleccion_paciente,
     fecha_eleccion_paciente, id_cuenta_eleccion_paciente, estado_caso)
SELECT c.id_cita, c.id_receta, p.tipo,
       CASE p.tipo WHEN 'doctor' THEN c.id_cuenta_doctor WHEN 'receptionist' THEN (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00001') END,
       c.apertura,
       CASE p.tipo WHEN 'doctor' THEN N'El doctor tuvo que interrumpir la consulta por una urgencia en el hospital.'
                   WHEN 'receptionist' THEN N'Recepción declaró la consulta incompleta porque el doctor no pudo atender al paciente.'
                   ELSE N'La consulta no se cerró dentro de la ventana clínica de 24 horas.' END,
       CASE WHEN p.parcial = 1 THEN 'partial' ELSE 'none' END,
       CASE p.caso WHEN 'fu' THEN 'follow_up' WHEN 'rf' THEN 'refund' END,
       c.eleccion, CASE WHEN p.caso IN ('fu', 'rf') THEN c.id_cuenta_agenda END,
       CASE WHEN p.caso = 'aw' THEN 'awaiting_choice' ELSE 'closed' END
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado = 8 ORDER BY c.apertura, c.k;
UPDATE c SET id_caso = s.id_caso_seguimiento_consulta FROM #b_c AS c JOIN dbo.caso_seguimiento_consulta AS s ON s.id_cita = c.id_cita;
GO

-- Citas gratuitas de reemplazo (precio 0, estado 2, sin linea de captura ni plazo): horario futuro libre del mismo doctor xd
DECLARE @k int, @idp int, @idd int, @ide smallint, @cta int, @ini datetime2(3), @ref datetime2(3), @creacion datetime2(3), @salto int;
DECLARE @cons smallint, @turno tinyint, @pol smallint, @n int, @folio varchar(20), @id int, @orig int, @caso int, @motivo varchar(24), @actor varchar(12), @es_rec bit;
SET @ref = SYSUTCDATETIME();
CREATE TABLE #b_rp (k int NOT NULL PRIMARY KEY, hecho bit NOT NULL);
INSERT INTO #b_rp (k, hecho) SELECT p.k, 0 FROM #b_plan AS p WHERE p.repl = 1;
WHILE EXISTS (SELECT 1 FROM #b_rp WHERE hecho = 0)
BEGIN
    SELECT TOP (1) @k = r.k FROM #b_rp AS r WHERE r.hecho = 0 ORDER BY r.k;
    SELECT @idp = c.id_paciente, @idd = c.id_doctor, @ide = c.id_especialidad, @cta = c.id_cuenta_agenda, @es_rec = c.es_recepcion,
           @orig = c.id_cita, @caso = c.id_caso, @pol = c.id_politica,
           @creacion = CASE WHEN c.estado = 7 THEN DATEADD(hour, 6 + c.k % 30, c.inicio) ELSE c.eleccion END,
           @motivo = CASE WHEN c.estado = 7 THEN 'no_show' ELSE 'incomplete_consultation' END,
           @salto = c.k % 4
    FROM #b_c AS c WHERE c.k = @k;
    SET @ini = NULL; SET @cons = NULL;
    SELECT @ini = h.fecha_inicio, @cons = h.id_consultorio
    FROM dbo.fn_horarios_doctor(@idd, DATEADD(day, 3, @ref), DATEADD(day, 45, @ref), @ref) AS h
    WHERE NOT EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = @idp AND c.id_estado_cita IN (1, 2)
                      AND c.fecha_inicio < h.fecha_fin AND c.fecha_fin > h.fecha_inicio)
    ORDER BY h.fecha_inicio OFFSET @salto ROWS FETCH NEXT 1 ROWS ONLY;
    IF @ini IS NULL THROW 50000, N'No hay un horario libre para una cita de reemplazo de prueba.', 1;
    SELECT @turno = b.id_turno FROM dbo.fn_bloque_para_inicio(@idd, @ini) AS b;
    SET @n = NEXT VALUE FOR dbo.seq_folio_cita;
    SET @folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(@creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6);
    INSERT INTO dbo.cita
        (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
         fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@folio, @idp, @idd, @ide, @cons, @turno, @pol, 2, @ini, DATEADD(minute, 120, @ini), 0, NULL, @cta, @creacion);
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.reemplazo_cita (id_reemplazo_cita, id_cita_reemplazada, motivo_reemplazo, id_caso_seguimiento_consulta)
    VALUES (@id, @orig, @motivo, CASE WHEN @motivo = 'incomplete_consultation' THEN @caso END);
    INSERT INTO dbo.bitacora_estado_cita
        (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
         id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
    VALUES (@id, @folio, @creacion, NULL, 2, @ini, @ide, 0, @pol, 0,
            CASE WHEN @es_rec = 1 THEN 'receptionist' ELSE 'patient' END, @cta,
            CASE WHEN @motivo = 'no_show' THEN N'Reemplazo gratuito por inasistencia; sin cobro.' ELSE N'Seguimiento gratuito por consulta incompleta; sin cobro.' END);
    UPDATE #b_rp SET hecho = 1 WHERE k = @k;
END;
GO

-- Solicitudes de cancelacion del doctor: aprobadas (estado 5), rechazadas (atendidas) y pendientes (citas futuras pagadas) xd
INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado, id_cuenta_decide, fecha_decision, nota_decision)
SELECT c.id_cita, c.id_doctor,
       CASE WHEN c.k % 2 = 0 THEN N'Incapacidad médica del doctor.' ELSE N'Asistencia obligatoria a un congreso médico.' END,
       DATEADD(hour, -3, c.cancel_en), 'approved', c.cancel_cuenta, c.cancel_en, N'Se avisa al paciente y se genera el reembolso completo.'
FROM #b_c AS c WHERE c.estado = 5;
INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado, id_cuenta_decide, fecha_decision, nota_decision)
SELECT c.id_cita, c.id_doctor, N'Cita de capacitación interna en el mismo horario.', DATEADD(hour, -60, c.inicio), 'rejected',
       (SELECT id_cuenta FROM #b_cta WHERE clave = 'REC-00002'), DATEADD(hour, -50, c.inicio), N'No hay otro doctor disponible; la cita se mantiene.'
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE p.rej = 1;
INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado)
SELECT f.id_cita, c.id_doctor, N'Asunto familiar urgente del doctor.', DATEADD(minute, -30, SYSUTCDATETIME()), 'pending'
FROM #b_fut AS f JOIN dbo.cita AS c ON c.id_cita = f.id_cita WHERE f.solicita_cancelar = 1;
GO

-- Solicitudes de reembolso en linea: cancelacion del paciente, del doctor, atencion incompleta y pago sin aplicar xd
CREATE TABLE #b_rm
(
    cod int NOT NULL PRIMARY KEY, id_cita int NOT NULL, id_caso int NULL, folio varchar(20) NOT NULL, monto decimal(12,2) NOT NULL,
    origen varchar(28) NOT NULL, solicitada datetime2(3) NOT NULL, tipo_creador varchar(10) NOT NULL, id_cuenta int NULL
);
INSERT INTO #b_rm (cod, id_cita, id_caso, folio, monto, origen, solicitada, tipo_creador, id_cuenta)
SELECT c.k, c.id_cita, NULL, c.folio, c.derecho, 'patient_cancellation', c.cancel_en, 'account', c.id_cuenta_agenda
FROM #b_c AS c WHERE c.estado = 4 AND c.pg = 1 AND c.derecho > 0
UNION ALL
SELECT c.k, c.id_cita, NULL, c.folio, c.precio, 'doctor_cancellation', DATEADD(minute, 10, c.cancel_en), 'system', NULL
FROM #b_c AS c WHERE c.estado = 5
UNION ALL
SELECT c.k, c.id_cita, c.id_caso, c.folio, c.precio, 'incomplete_consultation', c.eleccion, 'account', c.id_cuenta_agenda
FROM #b_c AS c JOIN #b_plan AS p ON p.k = c.k WHERE c.estado = 8 AND p.caso = 'rf'
UNION ALL
SELECT c.k, c.id_cita, NULL, c.folio, c.precio, 'unapplied_payment', DATEADD(hour, 1, c.pago_en), 'system', NULL
FROM #b_c AS c WHERE c.pg = 2;

INSERT INTO dbo.solicitud_reembolso
    (id_cita, id_caso_seguimiento_consulta, id_pago_en_linea, clave_operacion, monto, origen, estado, fecha_solicitud, fecha_ejecucion,
     id_reembolso_proveedor, referencia_evidencia, motivo_falla, tipo_creador, id_cuenta_creacion)
SELECT m.id_cita, m.id_caso, pg.id_pago_en_linea,
       CAST(CAST(HASHBYTES('MD5', N'reembolso-' + m.folio) AS binary(16)) AS uniqueidentifier),
       m.monto, m.origen,
       CASE WHEN m.cod = 44 THEN 'failed' WHEN m.cod = 46 THEN 'processing' WHEN m.cod = 56 THEN 'pending' ELSE 'completed' END,
       m.solicitada,
       CASE WHEN m.cod IN (44, 46, 56) THEN NULL ELSE DATEADD(hour, 20 + m.cod % 20, m.solicitada) END,
       CASE WHEN m.cod IN (44, 46, 56) THEN NULL ELSE 'SIMRFD-' + RIGHT(m.folio, 11) END,
       CASE WHEN m.cod IN (44, 46, 56) THEN NULL ELSE N'Comprobante de reembolso simulado ' + m.folio END,
       CASE WHEN m.cod = 44 THEN N'La tarjeta original fue cancelada; el simulador pide reintentar.' END,
       m.tipo_creador, m.id_cuenta
FROM #b_rm AS m
JOIN dbo.linea_captura AS l ON l.id_cita = m.id_cita
JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = l.id_linea_captura
ORDER BY m.solicitada, m.cod;
GO

-- Acceso temporal de tutores al estado de pago de las citas de menores (propuesta) xd
INSERT INTO dbo.acceso_tutor
    (id_cita, id_paciente, id_tutor, contacto_tutor, fecha_verificacion_contacto, hash_token, fecha_emision, fecha_vencimiento, fecha_revocacion, id_cuenta_emision)
SELECT c.id_cita, c.id_paciente, pa.id_tutor, COALESCE(t.correo_contacto, t.telefono, N'tutor.demo@correo.demo'),
       DATEADD(minute, -5, DATEADD(minute, 30, c.fecha_creacion)), 'demo-hash-no-valido-' + c.folio,
       DATEADD(minute, 30, c.fecha_creacion), DATEADD(hour, 24, DATEADD(minute, 30, c.fecha_creacion)),
       CASE WHEN c.id_estado_cita IN (4, 5) THEN c.fecha_cancelacion END, c.id_cuenta_agenda
FROM dbo.cita AS c
JOIN #b_pac AS pa ON pa.id_paciente = c.id_paciente AND pa.es_menor = 1 AND pa.id_tutor IS NOT NULL
JOIN dbo.tutor AS t ON t.id_tutor = pa.id_tutor
WHERE c.id_estado_cita IN (1, 2, 3, 4, 5) AND c.precio > 0
ORDER BY c.fecha_creacion, c.id_cita;
GO

-- Alergias del expediente (version 1 y correcciones) de los diez pacientes con estado recorded xd
CREATE TABLE #b_al (pac char(4) NOT NULL, linea smallint NOT NULL, descripcion nvarchar(200) NOT NULL, origen varchar(14) NOT NULL, doc varchar(20) NULL, dias int NOT NULL, activo bit NOT NULL, motivo nvarchar(300) NULL);
INSERT INTO #b_al (pac, linea, descripcion, origen, doc, dias, activo, motivo) VALUES
    ('HEOL', 1, N'Penicilina', 'clinician', 'DOC-MGE-00014', 200, 1, NULL),
    ('HEOL', 2, N'Nueces de árbol', 'clinician', 'DOC-MGE-00014', 60, 1, NULL),
    ('HEOM', 1, N'Polen de gramíneas', 'clinician', 'DOC-PED-00039', 90, 1, NULL),
    ('RASJ', 1, N'Sulfonamidas', 'clinician', 'DOC-MGE-00017', 300, 0, N'Reacción descartada con prueba cutánea.'),
    ('RASJ', 2, N'Sulfonamidas (reacción cutánea leve confirmada)', 'clinician', 'DOC-MGE-00017', 40, 1, NULL),
    ('GART', 1, N'Ibuprofeno', 'clinician', 'DOC-MGE-00017', 120, 1, NULL),
    ('MECS', 1, N'Látex', 'self_reported', NULL, 150, 1, NULL),
    ('CAVE', 1, N'Mariscos', 'clinician', 'DOC-NEF-00018', 80, 1, NULL),
    ('RIBC', 1, N'Ácido acetilsalicílico', 'clinician', 'DOC-DER-00005', 70, 1, NULL),
    ('SAND', 1, N'Cacahuate', 'clinician', 'DOC-MGE-00016', 110, 1, NULL),
    ('IARA', 1, N'Polvo doméstico', 'self_reported', NULL, 95, 1, NULL),
    ('BATH', 1, N'Yodo', 'clinician', 'DOC-ONC-00030', 130, 1, NULL),
    ('BATH', 2, N'Penicilina', 'self_reported', NULL, 20, 1, NULL);
INSERT INTO dbo.alergia_paciente
    (id_expediente_medico, numero_linea, descripcion, origen, id_doctor_registra, id_cuenta_reporta, fecha_registro, activo, fecha_inactivacion, motivo_inactivacion)
SELECT pa.id_expediente, a.linea, a.descripcion, a.origen, d.id_doctor, CASE WHEN a.origen = 'self_reported' THEN pa.id_cuenta_propia END,
       DATEADD(day, -a.dias, SYSUTCDATETIME()), a.activo, CASE WHEN a.activo = 0 THEN DATEADD(day, -a.dias + 260, SYSUTCDATETIME()) END, a.motivo
FROM #b_al AS a JOIN #b_pac AS pa ON pa.prefijo = a.pac LEFT JOIN #b_doc AS d ON d.ident = a.doc
ORDER BY a.dias DESC, a.pac, a.linea;
-- La version 2 de Javier reemplaza a la version 1 (mismo expediente y mismo origen) xd
UPDATE n SET id_alergia_paciente_reemplazada = v.id_alergia_paciente
FROM dbo.alergia_paciente AS n
JOIN #b_pac AS pa ON pa.id_expediente = n.id_expediente_medico AND pa.prefijo = 'RASJ' AND n.numero_linea = 2
JOIN dbo.alergia_paciente AS v ON v.id_expediente_medico = n.id_expediente_medico AND v.numero_linea = 1;

-- Padecimientos previos registrados por doctores xd
CREATE TABLE #b_pd (pac char(4) NOT NULL, linea smallint NOT NULL, descripcion nvarchar(200) NOT NULL, doc varchar(20) NOT NULL, dias int NOT NULL, activo bit NOT NULL, motivo nvarchar(300) NULL);
INSERT INTO #b_pd (pac, linea, descripcion, doc, dias, activo, motivo) VALUES
    ('RASJ', 1, N'Hipertensión arterial', 'DOC-MGE-00017', 280, 1, NULL),
    ('CAVE', 1, N'Diabetes mellitus tipo 2', 'DOC-NEF-00018', 250, 1, NULL),
    ('CAVE', 2, N'Enfermedad renal crónica estadio 2', 'DOC-NEF-00018', 60, 1, NULL),
    ('BATH', 1, N'Hiperlipidemia', 'DOC-ONC-00030', 210, 1, NULL),
    ('RIBC', 1, N'Migraña', 'DOC-DER-00005', 140, 1, NULL),
    ('HEOL', 1, N'Asma leve', 'DOC-MGE-00014', 220, 1, NULL),
    ('HEOL', 2, N'Bronquitis recurrente', 'DOC-MGE-00014', 400, 0, N'Resuelta sin recurrencias en dos años.'),
    ('GART', 1, N'Artrosis de rodilla', 'DOC-ORT-00037', 160, 1, NULL),
    ('SAND', 1, N'Gastritis crónica', 'DOC-MGE-00016', 100, 1, NULL),
    ('HEOM', 1, N'Asma infantil', 'DOC-PED-00039', 75, 1, NULL),
    ('MECS', 1, N'Hipotiroidismo', 'DOC-GIN-00009', 190, 1, NULL),
    ('IARA', 1, N'Rinitis alérgica', 'DOC-NUT-00022', 85, 1, NULL),
    ('PALR', 1, N'Lumbalgia crónica', 'DOC-MGE-00016', 170, 1, NULL);
INSERT INTO dbo.padecimiento_paciente
    (id_expediente_medico, numero_linea, descripcion, id_doctor_registra, fecha_registro, activo, fecha_inactivacion, motivo_inactivacion)
SELECT pa.id_expediente, x.linea, x.descripcion, d.id_doctor, DATEADD(day, -x.dias, SYSUTCDATETIME()), x.activo,
       CASE WHEN x.activo = 0 THEN DATEADD(day, -x.dias + 330, SYSUTCDATETIME()) END, x.motivo
FROM #b_pd AS x JOIN #b_pac AS pa ON pa.prefijo = x.pac JOIN #b_doc AS d ON d.ident = x.doc
ORDER BY x.dias DESC, x.pac, x.linea;
GO

-- Limpieza de las tablas de trabajo xd
DROP TABLE #b_pd, #b_al, #b_rm, #b_rp, #b_rf, #b_clin, #b_pg, #b_res, #b_fut, #b_f, #b_c, #b_plan, #b_doc, #b_pac, #b_cta, #b_n;
GO

-- ===== Módulo C ===== xd
-- ============================================================ xd
-- 007 (fragmento C): datos de prueba de tecnicos, servicios, ventas, inventario y bitacora de cuentas xd
-- Datos ficticios y deterministas anclados a la fecha de ejecucion (hoy en hora local). xd
-- Requiere 001 a 006 y el fragmento A (pacientes, personal, servicios y medicamentos); si ya existe EMP-00049 se aborta. xd
-- Tecnicos EMP-00049 a EMP-00060 (empleados sin cuenta): CAR 49-50, PED 51-53, ORT 54-55, generales 56-58, NUT 59-60 (60 inactivo). xd
-- Reservas R01 a R19: 12 en linea con pago verificado y 7 en caja con venta; ventas 1-7 (servicios), 8-15 (medicamentos), 16-17 (borradores). xd
-- Las existencias de medicamento no se tocan: las entradas se calculan para que la suma de movimientos sea exactamente medicamento.existencia. xd
-- Las anulaciones aprobadas devuelven al inventario sus piezas con un ajuste positivo; la venta no tiene estado anulada en el esquema. xd
-- ============================================================ xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para los indices filtrados xd
GO

-- Aborta si el fragmento ya se cargo antes xd
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado = 'EMP-00049')
    RAISERROR(N'Los datos de prueba del fragmento C ya existen.', 16, 1);
GO

-- Tecnicos: tabla de trabajo con los 12 empleados sin cuenta y su laboratorio (NULL = Servicios generales) xd
CREATE TABLE #c_tec
(
    num varchar(20) NOT NULL, nombre nvarchar(60) NOT NULL, ap nvarchar(60) NOT NULL, am nvarchar(60) NULL,
    curp char(18) NOT NULL, correo nvarchar(254) NOT NULL, tel varchar(20) NOT NULL, codigo_esp char(3) NULL,
    activo bit NOT NULL, nota nvarchar(300) NULL, dias_contrato int NOT NULL
);
INSERT INTO #c_tec (num, nombre, ap, am, curp, correo, tel, codigo_esp, activo, nota, dias_contrato) VALUES
    ('EMP-00049', N'Daniel', N'Fierro', N'Lozano', 'FILD900314HDFRZNA1', N'daniel.fierro@hospital.demo', '5543010101', 'CAR', 1, N'Técnico en electrocardiografía y ecocardiografía.', 900),
    ('EMP-00050', N'Brisa', N'Cantú', N'Ayala', 'CAAB921105MDFNYRA2', N'brisa.cantu@hospital.demo', '5543010202', 'CAR', 1, N'Técnica en pruebas de esfuerzo.', 820),
    ('EMP-00051', N'Pablo', N'Orozco', N'Nieto', 'OONP880722HDFRZBA3', N'pablo.orozco@hospital.demo', '5543010303', 'PED', 1, N'Técnico en vacunación infantil.', 760),
    ('EMP-00052', N'Karla', N'Meza', N'Bernal', 'MEBK950218MDFZRRA4', N'karla.meza@hospital.demo', '5543010404', 'PED', 1, N'Técnica en tamiz neonatal.', 700),
    ('EMP-00053', N'Luis Ángel', N'Soto', N'Pardo', 'SOPL870930HDFTRSA5', N'luis.soto@hospital.demo', '5543010505', 'PED', 1, N'Cambió de Servicios generales al laboratorio de Pediatría.', 640),
    ('EMP-00054', N'Natalia', N'Quezada', N'Rubio', 'QURN910612MDFZBTA6', N'natalia.quezada@hospital.demo', '5543010606', 'ORT', 1, N'Técnica en densitometría y rehabilitación.', 580),
    ('EMP-00055', N'Gael', N'Paniagua', N'Soria', 'PASG930827HDFNRLA7', N'gael.paniagua@hospital.demo', '5543010707', 'ORT', 1, N'Técnico en radiografía de extremidades.', 520),
    ('EMP-00056', N'Itzel', N'Barragán', N'Toro', 'BATI940103MDFRRTA8', N'itzel.barragan@hospital.demo', '5543010808', NULL, 1, N'Técnica de laboratorio clínico general.', 480),
    ('EMP-00057', N'Mario', N'Cisneros', N'Pat', 'CIPM860519HDFSTRA9', N'mario.cisneros@hospital.demo', '5543010909', NULL, 1, N'Técnico en radiología general.', 440),
    ('EMP-00058', N'Rosa Elena', N'Valdés', N'Cuna', 'VACR890411MDFLNSA0', N'rosa.valdes@hospital.demo', '5543011010', NULL, 1, N'Técnica de toma de muestras.', 400),
    ('EMP-00059', N'Alan', N'Curiel', N'Mora', 'CUMA960225HDFRRLA1', N'alan.curiel@hospital.demo', '5543011111', 'NUT', 1, N'Técnico en antropometría y bioimpedancia.', 360),
    ('EMP-00060', N'Beatriz', N'Ocampo', N'Vite', 'OOVB830808MDFCTRA2', N'beatriz.ocampo@hospital.demo', '5543011212', 'NUT', 0, N'Técnica de nutrición, dada de baja.', 330);
GO

-- Empleados tecnicos (sin cuenta), registrados por REC-00001; el ultimo esta inactivo xd
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, activo, fecha_creacion)
SELECT NULL, t.num, t.nombre, t.ap, t.am, t.curp,
       DATEADD(day, -t.dias_contrato, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)), t.correo, t.tel,
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'),
       t.activo, DATEADD(day, -120, SYSUTCDATETIME())
FROM #c_tec t ORDER BY t.num;
GO

-- Tecnicos: su laboratorio es su especialidad; NULL atiende en Servicios generales xd
INSERT INTO dbo.tecnico (id_tecnico, id_especialidad, nota_calificacion, fecha_creacion)
SELECT e.id_empleado, s.id_especialidad, t.nota, DATEADD(day, -120, SYSUTCDATETIME())
FROM #c_tec t
JOIN dbo.empleado e ON e.numero_empleado = t.num
LEFT JOIN dbo.especialidad s ON s.codigo_institucional = t.codigo_esp
ORDER BY t.num;
GO

-- Pacientes que intervienen: se buscan por prefijo de CURP y nombre (el CURP completo depende de la fecha) xd
CREATE TABLE #c_pac (clave varchar(12) NOT NULL, curp_pre char(4) NOT NULL, nombre nvarchar(60) NOT NULL, id_paciente int NULL, id_cuenta int NULL);
INSERT INTO #c_pac (clave, curp_pre, nombre) VALUES
    ('lucia', 'HEOL', N'Lucía'), ('mateo', 'HEOM', N'Mateo'), ('javier', 'RASJ', N'Javier'), ('sofia', 'MECS', N'Sofía'),
    ('emilio', 'CAVE', N'Emilio'), ('camila', 'RIBC', N'Camila'), ('diego', 'SAND', N'Diego'), ('anapaula', 'IARA', N'Ana Paula'),
    ('hugo', 'BATH', N'Hugo'), ('fernanda', 'CARF', N'Fernanda'), ('teresa', 'GART', N'Teresa');
UPDATE c SET id_paciente = p.id_paciente, id_cuenta = p.id_cuenta_usuario
FROM #c_pac c JOIN dbo.paciente p ON LEFT(p.curp, 4) = c.curp_pre AND p.nombre = c.nombre;
GO

-- Solicitudes de servicio: una fila por servicio solicitado; dia es el desfase en dias del hoy local y minutos la hora local xd
-- La fila 11 (minutos NULL) empieza 90 minutos antes del momento de ejecucion, redondeado a la media hora xd
CREATE TABLE #c_sol
(
    k int NOT NULL PRIMARY KEY, rk varchar(6) NOT NULL, canal varchar(10) NOT NULL, pac varchar(12) NULL,
    cli_nom nvarchar(60) NULL, cli_ap nvarchar(60) NULL, cuenta_ref varchar(12) NOT NULL, serv nvarchar(80) NOT NULL,
    descr nvarchar(300) NULL, dia int NOT NULL, minutos int NULL, estado varchar(18) NOT NULL, tec varchar(20) NULL,
    id_paciente int NULL, id_cliente int NULL, id_cta_reserva int NULL, id_servicio smallint NULL, precio decimal(12,2) NULL,
    nombre nvarchar(80) NULL, lab nvarchar(80) NULL, start_local datetime2(3) NULL, start_utc datetime2(3) NULL,
    id_turno tinyint NULL, creacion_utc datetime2(3) NULL, llegada_utc datetime2(3) NULL, desenlace_utc datetime2(3) NULL,
    id_cta_recep int NULL, id_tecnico int NULL, id_reserva int NULL, id_solicitud int NULL
);
INSERT INTO #c_sol (k, rk, canal, pac, cli_nom, cli_ap, cuenta_ref, serv, descr, dia, minutos, estado, tec) VALUES
    (1,  'R01', 'online',  'lucia',    NULL, NULL, 'self',      N'Química sanguínea', NULL, -20, 540, 'performed', 'EMP-00056'),
    (2,  'R02', 'online',  'lucia',    NULL, NULL, 'self',      N'Electrocardiograma', NULL, 5, 630, 'to_perform', NULL),
    (3,  'R03', 'online',  'javier',   NULL, NULL, 'self',      N'Radiografía de tórax', NULL, -35, 660, 'performed', 'EMP-00057'),
    (4,  'R03', 'online',  'javier',   NULL, NULL, 'self',      N'Examen general de orina', NULL, -35, 720, 'performed', 'EMP-00057'),
    (5,  'R04', 'online',  'mateo',    NULL, NULL, 'lucia',     N'Vacunación infantil', NULL, -12, 960, 'performed', 'EMP-00051'),
    (6,  'R05', 'online',  'sofia',    NULL, NULL, 'self',      N'Examen de agudeza visual', NULL, 9, 900, 'to_perform', NULL),
    (7,  'R06', 'online',  'emilio',   NULL, NULL, 'self',      N'Densitometría ósea', NULL, -8, 600, 'performed', 'EMP-00054'),
    (8,  'R07', 'online',  'camila',   NULL, NULL, 'self',      N'Bioimpedancia', NULL, -15, 510, 'no_show', NULL),
    (9,  'R08', 'online',  'diego',    NULL, NULL, 'self',      N'Análisis de sangre (Biometría hemática)', NULL, -50, 480, 'performed', 'EMP-00058'),
    (10, 'R09', 'online',  'anapaula', NULL, NULL, 'self',      N'Plan de alimentación', NULL, 3, 810, 'to_perform', NULL),
    (11, 'R10', 'online',  'hugo',     NULL, NULL, 'self',      N'Prueba de esfuerzo', NULL, 0, NULL, 'arrival_registered', 'EMP-00049'),
    (12, 'R11', 'online',  'sofia',    NULL, NULL, 'self',      N'Examen general de orina', NULL, -28, 870, 'performed', 'EMP-00056'),
    (13, 'R12', 'online',  'fernanda', NULL, NULL, 'self',      N'Electrocardiograma', NULL, -3, 1020, 'performed', 'EMP-00050'),
    (14, 'R13', 'cashier', 'teresa',   NULL, NULL, 'CAJ-00001', N'Servicio personalizado', N'Toma de presión arterial y glucosa capilar', -14, 570, 'performed', 'EMP-00057'),
    (15, 'R14', 'cashier', NULL, N'Aurelio', N'Becerra', 'CAJ-00002', N'Servicio personalizado', N'Toma de presión arterial y glucosa capilar', -9, 600, 'performed', 'EMP-00058'),
    (16, 'R15', 'cashier', 'hugo',      NULL, NULL, 'CAJ-00001', N'Servicio personalizado', N'toma de presión arterial y glucosa capilar', 1, 660, 'to_perform', NULL),
    (17, 'R16', 'cashier', NULL, N'Beatriz', N'Cabrera', 'CAJ-00002', N'Rehabilitación física', NULL, -6, 960, 'performed', 'EMP-00055'),
    (18, 'R17', 'cashier', NULL, N'Cristian', N'Dávila', 'CAJ-00001', N'Electrocardiograma', NULL, -4, 750, 'performed', 'EMP-00049'),
    (19, 'R18', 'cashier', 'javier',    NULL, NULL, 'CAJ-00002', N'Ecocardiograma', NULL, -18, 930, 'performed', 'EMP-00050'),
    (20, 'R19', 'cashier', NULL, N'Dalia', N'Estrada', 'CAJ-00001', N'Química sanguínea', NULL, -2, 510, 'performed', 'EMP-00056');
GO

-- Resolucion de claves: cliente, cuenta que reserva, servicio, laboratorio, tecnico y recepcionista que registra la llegada xd
UPDATE s SET id_paciente = p.id_paciente FROM #c_sol s JOIN #c_pac p ON p.clave = s.pac;
UPDATE s SET id_cliente = c.id_cliente_sin_cuenta FROM #c_sol s JOIN dbo.cliente_sin_cuenta c ON c.nombre = s.cli_nom AND c.apellido_paterno = s.cli_ap;
UPDATE s SET id_cta_reserva = CASE
        WHEN s.cuenta_ref LIKE 'CAJ-%' THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = s.cuenta_ref)
        WHEN s.cuenta_ref = 'self' THEN p.id_cuenta
        ELSE (SELECT q.id_cuenta FROM #c_pac q WHERE q.clave = s.cuenta_ref) END
FROM #c_sol s LEFT JOIN #c_pac p ON p.clave = s.pac;
UPDATE s SET id_servicio = v.id_servicio, precio = v.precio, nombre = v.nombre,
             lab = CASE WHEN v.ambito = 'general' THEN N'Laboratorio de Servicios generales'
                        ELSE N'Laboratorio de ' + (SELECT TOP (1) e.nombre FROM dbo.especialidad_servicio es JOIN dbo.especialidad e ON e.id_especialidad = es.id_especialidad
                                                   WHERE es.id_servicio = v.id_servicio AND es.activo = 1) END
FROM #c_sol s JOIN dbo.servicio v ON v.nombre = s.serv;
UPDATE s SET id_tecnico = e.id_empleado FROM #c_sol s JOIN dbo.empleado e ON e.numero_empleado = s.tec;
UPDATE s SET id_cta_recep = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = CASE WHEN s.k % 2 = 0 THEN 'REC-00002' ELSE 'REC-00001' END)
FROM #c_sol s;
GO

-- Tiempos: inicio local en la rejilla de 30 minutos, UTC, turno, creacion de la reserva, llegada y desenlace xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @ahora_l datetime2(3) = dbo.fn_hora_local(@ahora);
DECLARE @base datetime2(3) = CAST(CAST(@ahora_l AS date) AS datetime2(3));
UPDATE #c_sol SET start_local = CASE WHEN minutos IS NULL
        THEN DATEADD(minute, CAST(FLOOR(DATEDIFF(minute, @base, DATEADD(minute, -90, @ahora_l)) / 30.0) AS int) * 30, @base)
        ELSE DATEADD(minute, minutos, DATEADD(day, dia, @base)) END;
UPDATE #c_sol SET start_utc = dbo.fn_utc_desde_local(start_local),
                  id_turno = CASE WHEN DATEPART(hour, start_local) BETWEEN 7 AND 13 THEN 1 WHEN DATEPART(hour, start_local) BETWEEN 14 AND 20 THEN 2 ELSE 3 END;
UPDATE #c_sol SET creacion_utc = CASE WHEN start_utc > @ahora THEN DATEADD(hour, -(k + 1), @ahora)
                                      WHEN canal = 'online' THEN DATEADD(day, -2, start_utc) ELSE DATEADD(hour, -2, start_utc) END;
-- Todas las solicitudes de una reserva comparten la fecha de creacion xd
UPDATE s SET creacion_utc = m.minimo FROM #c_sol s JOIN (SELECT rk, MIN(creacion_utc) AS minimo FROM #c_sol GROUP BY rk) m ON m.rk = s.rk;
UPDATE #c_sol SET llegada_utc = CASE WHEN estado IN ('arrival_registered', 'performed') THEN DATEADD(minute, (k % 7) - 3, start_utc) END,
                  desenlace_utc = CASE estado WHEN 'performed' THEN DATEADD(minute, 70 + (k % 20), start_utc)
                                              WHEN 'no_show' THEN DATEADD(minute, 30, start_utc) END;
GO

-- Reservas: una por clave R, con folio SRV-<anio>-<6 digitos> de la secuencia, en orden de clave xd
CREATE TABLE #c_res
(
    rk varchar(6) NOT NULL PRIMARY KEY, canal varchar(10) NOT NULL, id_paciente int NULL, id_cliente int NULL, id_cuenta int NOT NULL,
    creacion datetime2(3) NOT NULL, monto decimal(12,2) NULL, folio varchar(20) NULL, id_reserva int NULL, id_evento bigint NULL
);
INSERT INTO #c_res (rk, canal, id_paciente, id_cliente, id_cuenta, creacion, monto)
SELECT rk, MAX(canal), MAX(id_paciente), MAX(id_cliente), MAX(id_cta_reserva), MIN(creacion_utc), SUM(CAST(precio AS decimal(12,2)))
FROM #c_sol GROUP BY rk;
SELECT rk, NEXT VALUE FOR dbo.seq_folio_reserva_servicio OVER (ORDER BY rk) AS n INTO #c_seqres FROM #c_res;
UPDATE r SET folio = 'SRV-' + CAST(YEAR(dbo.fn_hora_local(r.creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(q.n AS varchar(6)), 6)
FROM #c_res r JOIN #c_seqres q ON q.rk = r.rk;
DROP TABLE #c_seqres;
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_paciente, id_cliente_sin_cuenta, id_cuenta_reserva, fecha_creacion)
SELECT folio, canal, id_paciente, id_cliente, id_cuenta, creacion FROM #c_res ORDER BY rk;
UPDATE r SET id_reserva = x.id_reserva_servicio FROM #c_res r JOIN dbo.reserva_servicio x ON x.folio = r.folio;
UPDATE s SET id_reserva = r.id_reserva FROM #c_sol s JOIN #c_res r ON r.rk = s.rk;
GO

-- Solicitudes de servicio: precio y nombre congelados, una hora en la rejilla, tecnico solo si hubo llegada xd
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, descripcion_personalizada, motivo_personalizado,
                                    fecha_inicio_programado, fecha_fin_programado, id_turno_programado, nombre_laboratorio_congelado, estado_cumplimiento,
                                    id_tecnico_realiza, fecha_asignacion_tecnico, id_cuenta_asigna_tecnico, fecha_desenlace, fecha_creacion)
SELECT s.id_servicio, s.nombre, s.id_reserva, 1, s.precio, s.descr,
       CASE WHEN s.descr IS NOT NULL THEN N'Control de rutina pedido por el cliente' END,
       s.start_utc, DATEADD(minute, 60, s.start_utc), s.id_turno, s.lab, s.estado,
       s.id_tecnico, CASE WHEN s.id_tecnico IS NOT NULL THEN s.llegada_utc END, CASE WHEN s.id_tecnico IS NOT NULL THEN s.id_cta_recep END,
       s.desenlace_utc, s.creacion_utc
FROM #c_sol s ORDER BY s.k;
UPDATE s SET id_solicitud = x.id_solicitud_servicio FROM #c_sol s JOIN dbo.solicitud_servicio x ON x.id_reserva_servicio = s.id_reserva AND x.id_servicio = s.id_servicio;
GO

-- Pagos en linea de las reservas en linea: evento del proveedor verificado y su pago; el pago llega 3 minutos despues de reservar xd
INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor, fecha_recepcion, fecha_verificacion,
                                       carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
SELECT NULL, 'DEMO-' + r.folio, 'TXN-' + r.folio, NULL, r.monto, 'MXN', DATEADD(minute, 3, r.creacion), DATEADD(minute, 4, r.creacion), DATEADD(minute, 5, r.creacion),
       N'{"referencia":"' + r.folio + N'","estado":"approved","monto":' + CAST(r.monto AS nvarchar(20)) + N',"moneda":"MXN"}',
       'matched', 'system', NULL, DATEADD(minute, 5, r.creacion), 'applied'
FROM #c_res r WHERE r.canal = 'online' ORDER BY r.rk;
UPDATE r SET id_evento = e.id_evento_proveedor_pago FROM #c_res r JOIN dbo.evento_proveedor_pago e ON e.clave_deduplicacion = 'DEMO-' + r.folio;
INSERT INTO dbo.pago_en_linea (id_linea_captura, id_reserva_servicio, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
SELECT NULL, r.id_reserva, r.id_evento, 'TXN-' + r.folio, r.monto, 'MXN', DATEADD(minute, 3, r.creacion), DATEADD(minute, 5, r.creacion), DATEADD(minute, 5, r.creacion)
FROM #c_res r WHERE r.canal = 'online' ORDER BY r.rk;
GO

-- Llegadas de servicio: dentro de 15 minutos del inicio; el menor llega con su tutor y el documento rota entre INE, pasaporte y otro xd
INSERT INTO dbo.llegada (id_cita, id_solicitud_servicio, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, documento_identidad_otro, id_tutor, notas)
SELECT NULL, s.id_solicitud, s.id_cta_recep, s.llegada_utc, CASE s.k % 3 WHEN 0 THEN 'ine' WHEN 1 THEN 'passport' ELSE 'other' END,
       CASE WHEN s.k % 3 = 2 THEN N'Licencia de conducir' END,
       CASE WHEN s.pac = 'mateo' THEN (SELECT t.id_tutor FROM dbo.tutor t JOIN #c_pac p ON p.clave = 'lucia' AND t.id_cuenta_usuario = p.id_cuenta) END,
       CASE WHEN s.pac = 'mateo' THEN N'Acude con su madre' END
FROM #c_sol s WHERE s.estado IN ('arrival_registered', 'performed') ORDER BY s.k;
GO

-- Resultados simulados de los servicios realizados; las solicitudes 1 y 9 llevan ademas una version 2 corregida por recepcion xd
INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, codigo_plantilla, resumen_resultado, referencia_documento_informe, datos_grafica, es_simulado, tipo_genera, id_cuenta_genera, fecha_generacion)
SELECT s.id_solicitud, 1, 'PLANTILLA-SIMPLE', N'Resultado de ' + s.nombre + N' dentro de los valores de referencia (simulado).',
       N'informes/' + r.folio + N'-v1.pdf', NULL, 1, 'system', NULL, DATEADD(minute, 10, s.desenlace_utc)
FROM #c_sol s JOIN #c_res r ON r.rk = s.rk WHERE s.estado = 'performed' ORDER BY s.k;
INSERT INTO dbo.resultado_servicio (id_solicitud_servicio, numero_version, codigo_plantilla, resumen_resultado, referencia_documento_informe, datos_grafica, es_simulado, tipo_genera, id_cuenta_genera, fecha_generacion)
SELECT s.id_solicitud, 2, 'PLANTILLA-SIMPLE', N'Resultado de ' + s.nombre + N' corregido: se aclaró el resumen capturado (simulado).',
       N'informes/' + r.folio + N'-v2.pdf', NULL, 1, 'account', s.id_cta_recep, DATEADD(day, 1, s.desenlace_utc)
FROM #c_sol s JOIN #c_res r ON r.rk = s.rk WHERE s.k IN (1, 9) ORDER BY s.k;
GO

-- Bitacora de solicitudes: alta, llegada, realizacion, inasistencia y correccion xd
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'request', NULL, 'to_perform', N'Reserva ' + r.folio + N' de ' + s.nombre,
       CASE s.canal WHEN 'online' THEN 'patient' ELSE 'cashier' END, s.id_cta_reserva, NULL, s.creacion_utc
FROM #c_sol s JOIN #c_res r ON r.rk = s.rk;
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'fulfillment', 'to_perform', 'arrival_registered', N'Llegada registrada; técnico ' + s.tec, 'receptionist', s.id_cta_recep, NULL, s.llegada_utc
FROM #c_sol s WHERE s.estado IN ('arrival_registered', 'performed');
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'fulfillment', 'arrival_registered', 'performed', N'Servicio realizado', 'receptionist', s.id_cta_recep, NULL, s.desenlace_utc
FROM #c_sol s WHERE s.estado = 'performed';
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'fulfillment', 'to_perform', 'no_show', N'El paciente no acudió dentro de los 15 minutos', 'system', NULL, NULL, s.desenlace_utc
FROM #c_sol s WHERE s.estado = 'no_show';
INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
SELECT s.id_solicitud, 'correction', N'versión 1', N'versión 2', N'Se emitió la versión 2 del resultado', 'receptionist', s.id_cta_recep, N'Corrección del resumen capturado', DATEADD(day, 1, s.desenlace_utc)
FROM #c_sol s WHERE s.k IN (1, 9);
GO


-- Ventas: 1 a 7 son las compras en caja de servicios (una por reserva en caja), 8 a 15 de medicamentos y 16 y 17 borradores xd
-- La venta 15 la hizo CAJ-00003 antes de su baja; el resto, CAJ-00001 o CAJ-00002 xd
CREATE TABLE #c_v
(
    vk int NOT NULL PRIMARY KEY, tipo varchar(5) NOT NULL, cajero varchar(20) NOT NULL, pac varchar(12) NULL, cli_nom nvarchar(60) NULL, cli_ap nvarchar(60) NULL,
    nombre_cliente nvarchar(150) NULL, dias int NULL, rk varchar(6) NULL, estado varchar(10) NOT NULL,
    id_cuenta int NULL, id_paciente int NULL, id_cliente int NULL, creacion datetime2(3) NULL, finalizacion datetime2(3) NULL, folio varchar(20) NULL, id_venta int NULL
);
INSERT INTO #c_v (vk, tipo, cajero, pac, cli_nom, cli_ap, nombre_cliente, dias, rk, estado) VALUES
    (1,  'svc',   'CAJ-00001', 'teresa', NULL, NULL, NULL, NULL, 'R13', 'finalized'),
    (2,  'svc',   'CAJ-00002', NULL, N'Aurelio', N'Becerra', NULL, NULL, 'R14', 'finalized'),
    (3,  'svc',   'CAJ-00001', 'hugo', NULL, NULL, NULL, NULL, 'R15', 'finalized'),
    (4,  'svc',   'CAJ-00002', NULL, N'Beatriz', N'Cabrera', NULL, NULL, 'R16', 'finalized'),
    (5,  'svc',   'CAJ-00001', NULL, N'Cristian', N'Dávila', NULL, NULL, 'R17', 'finalized'),
    (6,  'svc',   'CAJ-00002', 'javier', NULL, NULL, NULL, NULL, 'R18', 'finalized'),
    (7,  'svc',   'CAJ-00001', NULL, N'Dalia', N'Estrada', NULL, NULL, 'R19', 'finalized'),
    (8,  'med',   'CAJ-00001', 'lucia', NULL, NULL, NULL, 40, NULL, 'finalized'),
    (9,  'med',   'CAJ-00001', 'javier', NULL, NULL, NULL, 33, NULL, 'finalized'),
    (10, 'med',   'CAJ-00002', NULL, N'Aurelio', N'Becerra', NULL, 26, NULL, 'finalized'),
    (11, 'med',   'CAJ-00002', NULL, NULL, NULL, N'Cliente de mostrador', 21, NULL, 'finalized'),
    (12, 'med',   'CAJ-00001', 'camila', NULL, NULL, NULL, 17, NULL, 'finalized'),
    (13, 'med',   'CAJ-00002', 'hugo', NULL, NULL, NULL, 10, NULL, 'finalized'),
    (14, 'med',   'CAJ-00001', 'sofia', NULL, NULL, NULL, 5, NULL, 'finalized'),
    (15, 'med',   'CAJ-00003', 'lucia', NULL, NULL, NULL, 95, NULL, 'finalized'),
    (16, 'draft', 'CAJ-00001', NULL, NULL, NULL, N'Cliente en espera', 0, NULL, 'draft'),
    (17, 'draft', 'CAJ-00002', 'javier', NULL, NULL, NULL, 0, NULL, 'draft');
UPDATE v SET id_cuenta = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = v.cajero) FROM #c_v v;
UPDATE v SET id_paciente = p.id_paciente FROM #c_v v JOIN #c_pac p ON p.clave = v.pac;
UPDATE v SET id_cliente = c.id_cliente_sin_cuenta FROM #c_v v JOIN dbo.cliente_sin_cuenta c ON c.nombre = v.cli_nom AND c.apellido_paterno = v.cli_ap;
GO

-- Fechas de las ventas: las de servicio siguen la creacion de su reserva; las de medicamento, los dias atras; los borradores, hace 30 min y 3 h xd
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
UPDATE v SET creacion = r.creacion, finalizacion = DATEADD(minute, 6, r.creacion) FROM #c_v v JOIN #c_res r ON r.rk = v.rk WHERE v.tipo = 'svc';
UPDATE #c_v SET finalizacion = DATEADD(minute, -(vk * 7), DATEADD(day, -dias, @ahora)), creacion = DATEADD(minute, -(vk * 7) - 8, DATEADD(day, -dias, @ahora)) WHERE tipo = 'med';
UPDATE #c_v SET creacion = DATEADD(minute, -30, @ahora) WHERE vk = 16;
UPDATE #c_v SET creacion = DATEADD(hour, -3, @ahora) WHERE vk = 17;
SELECT vk, NEXT VALUE FOR dbo.seq_folio_recibo_venta OVER (ORDER BY finalizacion, vk) AS n INTO #c_seqv FROM #c_v WHERE estado = 'finalized';
UPDATE v SET folio = 'VTA-' + CAST(YEAR(dbo.fn_hora_local(v.finalizacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(q.n AS varchar(6)), 6)
FROM #c_v v JOIN #c_seqv q ON q.vk = v.vk;
DROP TABLE #c_seqv;
INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, id_paciente, id_cliente_sin_cuenta, nombre_cliente, estado, monto_total, fecha_finalizacion, fecha_creacion)
SELECT folio, id_cuenta, id_paciente, id_cliente, nombre_cliente, estado, CASE WHEN estado = 'finalized' THEN 0 END, finalizacion, creacion
FROM #c_v ORDER BY vk;
UPDATE v SET id_venta = x.id_venta FROM #c_v v JOIN dbo.venta x ON x.id_cuenta_cajero = v.id_cuenta AND x.fecha_creacion = v.creacion;
GO

-- Lineas de venta de servicios: una por solicitud pagada en caja, con el precio congelado xd
INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
SELECT v.id_venta, ROW_NUMBER() OVER (PARTITION BY v.vk ORDER BY s.k), NULL, s.id_servicio, s.id_solicitud, 1, s.precio
FROM #c_v v JOIN #c_sol s ON s.rk = v.rk WHERE v.tipo = 'svc' ORDER BY v.vk, s.k;
GO

-- Lineas de venta de medicamentos; los que exigen receta llevan una receta externa verificada por el cajero xd
-- accion: NULL sin receta; stamped = sellada y devuelta, returned = devuelta, retained = retenida (antibiotico) xd
CREATE TABLE #c_ml (vk int NOT NULL, n smallint NOT NULL, med nvarchar(100) NOT NULL, cant int NOT NULL, accion varchar(10) NULL);
INSERT INTO #c_ml (vk, n, med, cant, accion) VALUES
    (8, 1, N'Losartán', 1, 'stamped'),
    (9, 1, N'Metformina', 2, 'stamped'), (9, 2, N'Paracetamol', 1, NULL),
    (10, 1, N'Amoxicilina', 1, 'retained'),
    (11, 1, N'Ibuprofeno', 3, NULL), (11, 2, N'Paracetamol', 2, NULL),
    (12, 1, N'Omeprazol', 1, 'returned'), (12, 2, N'Ácido acetilsalicílico', 2, NULL),
    (13, 1, N'Loratadina', 2, NULL), (13, 2, N'Ibuprofeno', 1, NULL),
    (14, 1, N'Salbutamol', 2, 'stamped'),
    (15, 1, N'Paracetamol', 1, NULL), (15, 2, N'Loratadina', 1, NULL),
    (16, 1, N'Ibuprofeno', 1, NULL);
INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario, origen_receta, id_receta,
                             nombre_prescriptor, cedula_prescriptor, fecha_prescripcion, accion_documento, id_cuenta_verifica_receta, fecha_verificacion_receta)
SELECT v.id_venta, l.n, m.id_medicamento, NULL, NULL, l.cant, m.precio_unitario,
       CASE WHEN l.accion IS NOT NULL THEN 'external' END, NULL,
       CASE WHEN l.accion IS NOT NULL THEN CHOOSE(v.vk % 3 + 1, N'Dr. Álvaro Mendiola Reyes', N'Dra. Silvia Corona Beltrán', N'Dr. Gerardo Palma Ocaña') END,
       CASE WHEN l.accion IS NOT NULL THEN CAST(7000000 + v.vk * 1111 AS varchar(20)) END,
       CASE WHEN l.accion IS NOT NULL THEN DATEADD(day, -2, CAST(dbo.fn_hora_local(v.finalizacion) AS date)) END,
       l.accion,
       CASE WHEN l.accion IS NOT NULL THEN v.id_cuenta END,
       CASE WHEN l.accion IS NOT NULL THEN DATEADD(minute, -2, v.finalizacion) END
FROM #c_ml l JOIN #c_v v ON v.vk = l.vk JOIN dbo.medicamento m ON m.nombre = l.med
ORDER BY l.vk, l.n;
-- Total de cada venta finalizada: la suma de sus lineas xd
UPDATE x SET monto_total = dbo.fn_total_venta(x.id_venta) FROM dbo.venta x JOIN #c_v v ON v.id_venta = x.id_venta WHERE v.estado = 'finalized';
GO

-- Anulaciones de venta: 3 aprobadas (medicamentos), 4 pendientes y 5 rechazadas (los servicios no se anulan, D-78); las decide ADM-00001 xd
CREATE TABLE #c_an (n int NOT NULL PRIMARY KEY, vk int NOT NULL, estado varchar(10) NOT NULL, motivo nvarchar(300) NOT NULL, evidencia nvarchar(300) NULL, nota nvarchar(500) NULL);
INSERT INTO #c_an (n, vk, estado, motivo, evidencia, nota) VALUES
    (1, 8,  'approved', N'El paciente devolvió la caja sin abrir por un error de dosis', N'Ticket y caja sellada', N'Devolución aprobada; las piezas regresan al inventario.'),
    (2, 9,  'approved', N'Duplicidad de cobro detectada al cerrar la caja', N'Corte de caja del día', N'Cobro duplicado confirmado; las piezas regresan al inventario.'),
    (3, 14, 'approved', N'El médico cambió el tratamiento antes de salir de la farmacia', N'Receta corregida', N'Cambio de tratamiento confirmado; las piezas regresan al inventario.'),
    (4, 3,  'pending',  N'El cliente pidió corregir el servicio comprado', NULL, NULL),
    (5, 10, 'pending',  N'Receta retenida con una fecha ilegible', N'Foto de la receta', NULL),
    (6, 11, 'pending',  N'Cantidad capturada de más en el mostrador', NULL, NULL),
    (7, 13, 'pending',  N'Cobro con el precio de otra presentación', N'Ticket impreso', NULL),
    (8, 1,  'rejected', N'El cliente no desea el servicio personalizado', NULL, N'Los servicios pagados no se cancelan ni se reembolsan (D-78).'),
    (9, 2,  'rejected', N'El cliente quiere cambiar la fecha del servicio', NULL, N'Los servicios pagados no se cancelan ni se reembolsan (D-78).'),
    (10, 4, 'rejected', N'El paciente se arrepintió de la rehabilitación', NULL, N'Los servicios pagados no se cancelan ni se reembolsan (D-78).'),
    (11, 12, 'rejected', N'El cliente alega que el medicamento era otro', N'Sin evidencia', N'La receta verificada coincide con lo vendido.'),
    (12, 15, 'rejected', N'Reclamo fuera del plazo de revisión', NULL, N'Pasaron más de 90 días desde la venta.');
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
INSERT INTO dbo.solicitud_anulacion_venta (id_venta, id_cuenta_solicita, fecha_solicitud, motivo, referencia_evidencia, estado, id_cuenta_decide, fecha_decision, nota_decision)
SELECT v.id_venta, v.id_cuenta, s.fecha, a.motivo, a.evidencia, a.estado,
       CASE WHEN a.estado <> 'pending' THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001') END,
       CASE WHEN a.estado <> 'pending' THEN DATEADD(hour, 2, s.fecha) END,
       a.nota
FROM #c_an a JOIN #c_v v ON v.vk = a.vk
CROSS APPLY (SELECT CASE WHEN DATEADD(day, 1, v.finalizacion) > @ahora THEN DATEADD(minute, 20, v.finalizacion) ELSE DATEADD(day, 1, v.finalizacion) END AS fecha) s
ORDER BY a.n;
GO

-- Incidencias de venta: 5 abiertas, 4 revisadas y 3 cerradas; las revisa ADM-00001 xd
CREATE TABLE #c_inc (n int NOT NULL PRIMARY KEY, vk int NOT NULL, estado varchar(12) NOT NULL, descr nvarchar(500) NOT NULL, resultado nvarchar(500) NULL);
INSERT INTO #c_inc (n, vk, estado, descr, resultado) VALUES
    (1,  9,  'open',     N'Faltó una pieza al contar los medicamentos entregados', NULL),
    (2,  11, 'open',     N'El ticket salió con un precio distinto al del anaquel', NULL),
    (3,  13, 'open',     N'El cliente pidió factura y el sistema no la emitió', NULL),
    (4,  5,  'open',     N'El servicio se cobró sin registrar el teléfono del cliente', NULL),
    (5,  7,  'open',     N'La caja marcó una diferencia de cinco pesos al cierre', NULL),
    (6,  8,  'reviewed', N'La receta externa no tenía sello de la farmacia', N'Se capacitó al cajero en el sellado de recetas.'),
    (7,  12, 'reviewed', N'La existencia no coincidía con el conteo físico', N'Se hizo un ajuste de inventario y se documentó.'),
    (8,  4,  'reviewed', N'El cliente reclamó el horario del servicio', N'Recepción confirmó el horario con el cliente.'),
    (9,  15, 'reviewed', N'Comprobante extraviado por el paciente', N'Se reimprimió el comprobante.'),
    (10, 1,  'closed',   N'El servicio personalizado se capturó con otra descripción', N'Se corrigió la descripción antes de la realización.'),
    (11, 2,  'closed',   N'El cliente sin cuenta no recibió su recibo', N'Se entregó el recibo en el siguiente visita.'),
    (12, 14, 'closed',   N'El inhalador se entregó sin instructivo', N'Se entregó el instructivo y se cerró el caso.');
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
INSERT INTO dbo.incidencia_venta (id_venta, id_cuenta_reporta, fecha_reporte, descripcion, estado_revision, id_cuenta_revisa, fecha_revision, resultado_revision)
SELECT v.id_venta, v.id_cuenta, DATEADD(minute, 30, v.finalizacion), i.descr, i.estado,
       CASE WHEN i.estado <> 'open' THEN (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001') END,
       CASE WHEN i.estado <> 'open' THEN DATEADD(hour, 20, v.finalizacion) END,
       i.resultado
FROM #c_inc i JOIN #c_v v ON v.vk = i.vk ORDER BY i.n;
GO

-- Movimientos de inventario: ventas (descuentos de las lineas), ajustes y entradas; la suma por medicamento es medicamento.existencia xd
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT lv.id_medicamento, 'sale', -lv.cantidad, lv.id_linea_venta, NULL, 'account', v.id_cuenta, v.finalizacion
FROM dbo.linea_venta lv JOIN #c_v v ON v.id_venta = lv.id_venta
WHERE v.tipo = 'med' AND v.estado = 'finalized' AND lv.id_medicamento IS NOT NULL
ORDER BY lv.id_linea_venta;
-- Reingreso de las piezas de las anulaciones aprobadas (ajuste positivo) xd
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT lv.id_medicamento, 'adjustment', lv.cantidad, NULL, N'Reingreso por anulación aprobada de la venta ' + v.folio, 'account',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001'),
       (SELECT s.fecha_decision FROM dbo.solicitud_anulacion_venta s WHERE s.id_venta = v.id_venta AND s.estado = 'approved')
FROM dbo.linea_venta lv JOIN #c_v v ON v.id_venta = lv.id_venta JOIN #c_an a ON a.vk = v.vk AND a.estado = 'approved'
WHERE lv.id_medicamento IS NOT NULL ORDER BY lv.id_linea_venta;
-- Mermas y ajustes por conteo fisico xd
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT m.id_medicamento, 'adjustment', v.cant, NULL, v.motivo, 'account',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001'), DATEADD(day, -v.dias, SYSUTCDATETIME())
FROM (VALUES (N'Cefalexina', -15, N'Merma por caducidad de un lote', 60), (N'Ibuprofeno', -4, N'Ajuste por conteo físico del inventario', 45)) v(nombre, cant, motivo, dias)
JOIN dbo.medicamento m ON m.nombre = v.nombre;
-- Entradas: dos recepciones por medicamento (hace 150 y 120 dias) que cuadran la suma con la existencia xd
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT x.id_medicamento, 'entry', x.primera, NULL, N'Recepción del primer lote', 'account',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001'), DATEADD(day, -150, SYSUTCDATETIME())
FROM (SELECT m.id_medicamento, (m.existencia - ISNULL(s.suma, 0)) / 2 AS primera FROM dbo.medicamento m
      LEFT JOIN (SELECT id_medicamento, SUM(cantidad) AS suma FROM dbo.movimiento_inventario GROUP BY id_medicamento) s ON s.id_medicamento = m.id_medicamento
      WHERE m.nombre IN (N'Losartán', N'Metformina', N'Amoxicilina', N'Cefalexina', N'Omeprazol', N'Ibuprofeno', N'Paracetamol', N'Ácido acetilsalicílico', N'Loratadina', N'Salbutamol')) x
WHERE x.primera > 0;
INSERT INTO dbo.movimiento_inventario (id_medicamento, tipo_movimiento, cantidad, id_linea_venta, motivo, tipo_creador, id_cuenta_creacion, fecha_creacion)
SELECT m.id_medicamento, 'entry', m.existencia - s.suma, NULL, N'Recepción del segundo lote', 'account',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001'), DATEADD(day, -120, SYSUTCDATETIME())
FROM dbo.medicamento m JOIN (SELECT id_medicamento, SUM(cantidad) AS suma FROM dbo.movimiento_inventario GROUP BY id_medicamento) s ON s.id_medicamento = m.id_medicamento
WHERE m.nombre IN (N'Losartán', N'Metformina', N'Amoxicilina', N'Cefalexina', N'Omeprazol', N'Ibuprofeno', N'Paracetamol', N'Ácido acetilsalicílico', N'Loratadina', N'Salbutamol')
  AND m.existencia - s.suma > 0;
GO

-- Bitacora de cuentas: altas de tecnicos, cambio de laboratorio, baja, cambios de horario e inicios de sesion xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT NULL, e.id_empleado, NULL, 'record_registered', NULL, NULL, N'técnico ' + t.num, 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, e.fecha_creacion
FROM #c_tec t JOIN dbo.empleado e ON e.numero_empleado = t.num;
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT NULL, e.id_empleado, NULL, 'technician_laboratory_changed', NULL, N'Laboratorio de Servicios generales', N'Laboratorio de Pediatría', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, DATEADD(day, -100, SYSUTCDATETIME())
FROM dbo.empleado e WHERE e.numero_empleado = 'EMP-00053';
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT NULL, e.id_empleado, NULL, 'record_deactivated', NULL, N'activo', N'inactivo', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.15', N'Terminó su contrato de servicio', DATEADD(day, -45, SYSUTCDATETIME())
FROM dbo.empleado e WHERE e.numero_empleado = 'EMP-00060';
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT e.id_cuenta_usuario, e.id_empleado, NULL, 'schedule_changed', NULL, NULL, N'Bloque semanal vigente desde hace seis meses', 'receptionist',
       (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), '10.0.0.12', NULL, DATEADD(day, -30 - e.id_empleado % 7, SYSUTCDATETIME())
FROM dbo.empleado e WHERE e.numero_empleado IN ('EMP-00008', 'EMP-00025', 'EMP-00041');
-- Inicios de sesion correctos de pacientes y personal, y dos intentos fallidos xd
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
SELECT c.id_cuenta_usuario, NULL, NULL, 'login_succeeded', NULL, NULL, NULL, v.actor, c.id_cuenta_usuario, v.ip, NULL, DATEADD(day, -v.dias, SYSUTCDATETIME())
FROM (VALUES ('lucia.hernandez@correo.demo', NULL, 'patient', '189.203.10.20', 1), ('javier.ramirez@correo.demo', NULL, 'patient', '189.203.10.21', 2),
             ('sofia.mendoza@correo.demo', NULL, 'patient', '189.203.10.22', 3), (NULL, 'CAJ-00001', 'cashier', '10.0.0.30', 1),
             (NULL, 'REC-00002', 'receptionist', '10.0.0.31', 2), (NULL, 'ADM-00001', 'administrator', '10.0.0.32', 4)) v(correo, ident, actor, ip, dias)
JOIN dbo.cuenta_usuario c ON c.correo_acceso = v.correo OR c.identificador_institucional = v.ident;
INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, id_paciente, tipo_evento, acceso_intentado, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, motivo, fecha_registro)
VALUES (NULL, NULL, NULL, 'login_failed', N'desconocido@correo.demo', NULL, NULL, 'system', NULL, '189.203.10.99', NULL, DATEADD(day, -2, SYSUTCDATETIME())),
       (NULL, NULL, NULL, 'login_failed', N'CAJ-99999', NULL, NULL, 'system', NULL, '10.0.0.33', NULL, DATEADD(day, -1, SYSUTCDATETIME()));
GO

DROP TABLE #c_tec, #c_pac, #c_sol, #c_res, #c_v, #c_ml, #c_an, #c_inc;
GO

-- ===== Módulo D: seguimiento de recepción ===== xd
-- ============================================================ xd
-- 007 (fragmento D): cuatro citas pasadas pagadas en estado 2 para vw_seguimiento_recepcion xd
-- Dos sin llegada tras 15 minutos y dos con llegada y sin receta emitida, ancladas a la fecha de ejecucion (hoy en hora local). xd
-- Requiere 001 a 006 y los fragmentos A y B; las citas se insertan con datos congelados, igual que las pasadas del fragmento B. xd
-- ============================================================ xd
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- necesario para los indices filtrados xd
GO

-- Aborta si el fragmento ya se cargo antes xd
IF EXISTS (SELECT 1 FROM dbo.cita WHERE id_estado_cita = 2 AND fecha_inicio < SYSUTCDATETIME()
           AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = cita.id_cita))
    RAISERROR(N'Los datos de prueba del fragmento D ya existen.', 16, 1);
GO

-- Plan: tipo 'a' sin llegada; tipo 'b' con llegada y sin receta; dias hacia atras minimos y hora local de inicio xd
CREATE TABLE #d_plan (k int NOT NULL PRIMARY KEY, tipo char(1) NOT NULL, pac char(4) NOT NULL, doc varchar(20) NOT NULL, dmin smallint NOT NULL, hhmm char(5) NOT NULL);
INSERT INTO #d_plan (k, tipo, pac, doc, dmin, hhmm) VALUES
    (1, 'a', 'SAND', 'DOC-OFT-00026', 1, '08:00'),
    (2, 'a', 'BATH', 'DOC-NUT-00022', 1, '15:00'),
    (3, 'b', 'CARF', 'DOC-DER-00006', 2, '15:00'),
    (4, 'b', 'RIBC', 'DOC-ORT-00034', 2, '09:00');

CREATE TABLE #d_c
(
    k int NOT NULL PRIMARY KEY, tipo char(1) NOT NULL, id_paciente int NOT NULL, id_doctor int NOT NULL, id_especialidad smallint NOT NULL,
    id_consultorio smallint NOT NULL, id_turno tinyint NOT NULL, inicio datetime2(3) NOT NULL, creacion datetime2(3) NOT NULL,
    limite datetime2(3) NOT NULL, precio decimal(12,2) NOT NULL, id_cuenta_agenda int NOT NULL, es_recepcion bit NOT NULL, id_politica smallint NOT NULL,
    pago_en datetime2(3) NOT NULL, llegada_en datetime2(3) NOT NULL, folio varchar(20) NULL, codigo char(20) NULL, id_cita int NULL, id_linea int NULL
);
DECLARE @hoy date = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date);
DECLARE @rec1 int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
DECLARE @pol smallint = (SELECT TOP (1) pc.id_politica_cancelacion FROM dbo.politica_cancelacion AS pc
                         WHERE pc.fecha_vigencia_inicio <= @hoy AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= @hoy)
                         ORDER BY pc.fecha_vigencia_inicio DESC);
INSERT INTO #d_c (k, tipo, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, inicio, creacion, limite, precio, id_cuenta_agenda, es_recepcion, id_politica, pago_en, llegada_en)
SELECT p.k, p.tipo, pa.id_paciente, d.id_doctor, d.id_especialidad, x.id_consultorio, x.id_turno, x.inicio,
       DATEADD(hour, -(120 + p.k * 6), x.inicio), DATEADD(hour, 8, DATEADD(hour, -(120 + p.k * 6), x.inicio)),
       s.precio_consulta, COALESCE(pa.id_cuenta_usuario, @rec1), CASE WHEN pa.id_cuenta_usuario IS NULL THEN 1 ELSE 0 END, @pol,
       DATEADD(minute, 25 + p.k * 3, DATEADD(hour, -(120 + p.k * 6), x.inicio)), DATEADD(minute, -(5 + p.k), x.inicio)
FROM #d_plan AS p
JOIN dbo.paciente AS pa ON pa.nombre NOT LIKE N'Prueba%' AND LEFT(pa.curp, 4) = p.pac
JOIN (SELECT d2.id_doctor, d2.id_especialidad, cu.identificador_institucional AS ident FROM dbo.doctor AS d2
      JOIN dbo.empleado AS e ON e.id_empleado = d2.id_doctor
      JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario) AS d ON d.ident = p.doc
JOIN dbo.especialidad AS s ON s.id_especialidad = d.id_especialidad
CROSS APPLY (
    SELECT TOP (1) c.inicio, b.id_consultorio, b.id_turno
    FROM (SELECT v.n, dbo.fn_utc_desde_local(DATEADD(minute, DATEDIFF(minute, '00:00:00', CAST(p.hhmm AS time(0))), CAST(DATEADD(day, -v.n, @hoy) AS datetime2(3)))) AS inicio
          FROM (SELECT TOP (70) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n FROM sys.all_objects) AS v
          WHERE v.n >= p.dmin) AS c
    CROSS APPLY dbo.fn_bloque_para_inicio(d.id_doctor, c.inicio) AS b
    ORDER BY c.n
) AS x;
IF (SELECT COUNT(*) FROM #d_c) <> 4 RAISERROR(N'No se resolvieron las cuatro citas del fragmento D.', 16, 1);

CREATE TABLE #d_f (k int NOT NULL PRIMARY KEY, n int NOT NULL, nl bigint NOT NULL);
INSERT INTO #d_f (k, n, nl)
SELECT c.k, NEXT VALUE FOR dbo.seq_folio_cita OVER (ORDER BY c.creacion, c.k), NEXT VALUE FOR dbo.seq_linea_captura OVER (ORDER BY c.creacion, c.k) FROM #d_c AS c;
UPDATE c SET
    folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(c.creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(f.n AS varchar(6)), 6),
    codigo = '048261203301' + RIGHT('00000000' + CAST(f.nl AS varchar(20)), 8)
FROM #d_c AS c JOIN #d_f AS f ON f.k = c.k;
GO

-- Citas en estado 2 con su linea de captura pagada xd
INSERT INTO dbo.cita
    (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
     fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
SELECT c.folio, c.id_paciente, c.id_doctor, c.id_especialidad, c.id_consultorio, c.id_turno, c.id_politica, 2,
       c.inicio, DATEADD(minute, 120, c.inicio), c.precio, c.limite, c.id_cuenta_agenda, c.creacion
FROM #d_c AS c ORDER BY c.creacion, c.k;
UPDATE c SET id_cita = x.id_cita FROM #d_c AS c JOIN dbo.cita AS x ON x.folio = c.folio;
INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado, referencia_proveedor)
SELECT c.id_cita, c.codigo, c.precio, 'MXN', c.creacion, c.limite, 'paid', 'SIM-' + RIGHT(c.codigo, 8) FROM #d_c AS c ORDER BY c.creacion, c.k;
UPDATE c SET id_linea = l.id_linea_captura FROM #d_c AS c JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita;

-- Pago verificado antes del plazo xd
INSERT INTO dbo.evento_proveedor_pago
    (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
     fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
SELECT c.id_linea, 'SIM-EVT-' + c.folio, 'SIMTXN-' + RIGHT(c.codigo, 12), c.codigo, c.precio, 'MXN', c.pago_en,
       DATEADD(second, 20, c.pago_en), DATEADD(second, 45, c.pago_en),
       N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(c.codigo) + N'","monto":' + CAST(c.precio AS nvarchar(20)) + N',"estatus":"aprobado"}',
       'matched', 'system', DATEADD(second, 45, c.pago_en), 'applied'
FROM #d_c AS c ORDER BY c.pago_en, c.k;
INSERT INTO dbo.pago_en_linea
    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
SELECT c.id_linea, e.id_evento_proveedor_pago, e.id_transaccion_proveedor, c.precio, 'MXN', c.pago_en, e.fecha_verificacion, e.fecha_verificacion
FROM #d_c AS c JOIN dbo.evento_proveedor_pago AS e ON e.clave_deduplicacion = 'SIM-EVT-' + c.folio ORDER BY c.pago_en, c.k;

-- Bitacora de estado: creacion (NULL a 1) y pago verificado (1 a 2) xd
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio, c.creacion, NULL, 1, c.inicio, c.id_especialidad, c.precio, c.id_politica, 0,
       CASE WHEN c.es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END, c.id_cuenta_agenda,
       CASE WHEN c.es_recepcion = 1 THEN N'Agendada por recepción; plazo de pago de 8 horas.' ELSE N'Agendada en línea; plazo de pago de 8 horas.' END
FROM #d_c AS c;
INSERT INTO dbo.bitacora_estado_cita
    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio,
     id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
SELECT c.id_cita, c.folio, DATEADD(second, 45, c.pago_en), 1, 2, c.inicio, c.id_especialidad, c.precio, c.id_politica, 0,
       'system', NULL, N'Verificación del pago en línea'
FROM #d_c AS c;

-- Llegada registrada por recepcion solo en las citas de tipo b (pacientes adultos con INE) xd
INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, id_tutor, notas)
SELECT c.id_cita, (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001'), c.llegada_en, 'ine', NULL, NULL
FROM #d_c AS c WHERE c.tipo = 'b' ORDER BY c.llegada_en, c.k;
GO

DROP TABLE #d_f, #d_c, #d_plan;
GO

-- ===== Origen: 008_llegadas.sql ===== xd
/*
  008_llegadas.sql xd
  Llegadas a consulta (modulo M4): registro de la llegada por recepcion y vista de las citas del dia xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER y los permisos son idempotentes xd
  Errores de negocio nuevos: 51011 cita no pagada, 51012 llegada ya registrada, 51013 estado no valido,
  51014 fuera de la ventana de llegada (D-43), 51015 menor sin su tutor presente (D-70),
  51016 la cuenta de recepcion configurada para la demostracion no esta disponible (D-87; error del servidor, no del cliente);
  51009 y 51010 se reusan xd
  El procedimiento interno recibe la referencia de tiempo para poder probarlo con fechas fijas xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Mejora de esquema (ajuste de lienzo REC-14): una base armada con 001 a 007 anteriores no tiene la columna del documento "otro"; es idempotente y no hace nada en una base nueva xd
IF COL_LENGTH('dbo.llegada', 'documento_identidad_otro') IS NULL
    ALTER TABLE dbo.llegada ADD documento_identidad_otro nvarchar(60) NULL;
GO

-- Las llegadas registradas antes de REC-14 con documento "otro" quedan con una descripcion generica para cumplir la restriccion xd
IF COL_LENGTH('dbo.llegada', 'documento_identidad_otro') IS NOT NULL
    EXEC (N'UPDATE dbo.llegada SET documento_identidad_otro = N''No especificado'' WHERE tipo_documento_identidad = ''other'' AND documento_identidad_otro IS NULL;');
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'ck_llegada_documento_otro' AND parent_object_id = OBJECT_ID('dbo.llegada'))
    ALTER TABLE dbo.llegada WITH CHECK ADD CONSTRAINT ck_llegada_documento_otro CHECK ((tipo_documento_identidad = 'other' AND documento_identidad_otro IS NOT NULL AND LEN(LTRIM(RTRIM(documento_identidad_otro))) > 0) OR (tipo_documento_identidad <> 'other' AND documento_identidad_otro IS NULL));
GO

-- Registro interno de la llegada con referencia de tiempo explicita; no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_llegada_con_referencia
    @id_cita int,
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
    DECLARE @rc int, @recurso nvarchar(255);
    DECLARE @ref datetime2(3);
    DECLARE @id_paciente int, @estado tinyint, @inicio datetime2(3), @nacimiento date;
    DECLARE @edad_inicio int, @recepcion int, @limite_pago datetime2(3), @vencida bit = 0;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego el de la cita xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- Parametros obligatorios; se revisan antes de armar el nombre del candado xd
        IF @id_cita IS NULL OR @tipo_documento IS NULL OR @id_cuenta_recepcion IS NULL
            THROW 51009, N'Faltan datos obligatorios para registrar la llegada.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Validaciones de forma y existencia (51009) xd
        IF @tipo_documento NOT IN ('ine', 'passport', 'other')
            THROW 51009, N'El tipo de documento de identidad no es válido.', 1;
        -- El nombre de la identificación es obligatorio con el tipo otro y no se admite con los demas (REC-14) xd
        SET @documento_otro = NULLIF(LTRIM(RTRIM(@documento_otro)), N'');
        IF (@tipo_documento = 'other' AND @documento_otro IS NULL) OR (@tipo_documento <> 'other' AND @documento_otro IS NOT NULL)
            THROW 51009, N'El nombre de la identificación se exige solo cuando el tipo de documento es otro.', 1;

        SELECT @id_paciente = c.id_paciente, @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @limite_pago = c.fecha_limite_pago
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        IF @id_paciente IS NULL THROW 51009, N'La cita no existe.', 1;

        SELECT @recepcion = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
        IF @recepcion IS NULL THROW 51009, N'La cuenta no es de una recepcionista activa.', 1;

        SELECT @nacimiento = p.fecha_nacimiento FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        SET @edad_inicio = dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@inicio) AS date));
        IF @edad_inicio >= 18 AND @id_tutor IS NOT NULL
            THROW 51009, N'Un paciente adulto no lleva tutor en la llegada.', 1;

        -- Una cita en estado 1 con el plazo vencido ya es de estado 3 (D-24, D-89): se aplica el mismo vencimiento que
        -- usp_vencer_citas dentro de la transaccion, se confirma y luego se rechaza con 51013, para que estado y error coincidan xd
        IF @estado = 1 AND @limite_pago < @ref
        BEGIN
            EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_paciente = @id_paciente;
            COMMIT TRANSACTION;
            THROW 51013, N'La cita no está en estado para registrar la llegada.', 1;
        END;

        -- Reglas de negocio, en orden: gana la primera que falle xd
        IF @estado = 1 THROW 51011, N'La cita no está pagada.', 1;
        IF EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita)
            THROW 51012, N'La llegada de esta cita ya fue registrada.', 1;
        -- Una inasistencia automatica (D-91) da la misma respuesta antes y despues de que el barrido la escriba: fuera de la ventana (51014) xd
        IF @estado = 7 AND @ref > DATEADD(minute, 15, @inicio) THROW 51014, N'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.', 1;
        IF @estado <> 2 THROW 51013, N'La cita no está en estado para registrar la llegada.', 1;
        -- Ventana de llegada (D-43): de 15 minutos antes a 15 minutos despues del inicio, ambos extremos incluidos xd
        IF @ref < DATEADD(minute, -15, @inicio) OR @ref > DATEADD(minute, 15, @inicio)
            THROW 51014, N'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.', 1;
        -- Un menor solo llega con el tutor de su vinculo activo presente (D-70) xd
        IF @edad_inicio < 18
           AND (@id_tutor IS NULL
                OR NOT EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt
                               WHERE pt.id_paciente = @id_paciente AND pt.id_tutor = @id_tutor AND pt.activo = 1))
            THROW 51015, N'Un menor solo registra su llegada con su tutor presente.', 1;

        -- La cita sigue en estado 2: la llegada no cambia su estado xd
        INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad, documento_identidad_otro, id_tutor, notas)
        VALUES (@id_cita, @recepcion, @ref, @tipo_documento, @documento_otro, @id_tutor, @notas);

        SELECT c.folio AS folio,
               p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
               dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
               co.codigo AS room,
               @ref AS arrivedAt
        FROM dbo.cita AS c
        JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
        JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
        WHERE c.id_cita = @id_cita;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @numero int = ERROR_NUMBER();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera por la misma llegada xd
        IF @numero IN (2601, 2627) THROW 51012, N'La llegada de esta cita ya fue registrada.', 1;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada de la aplicacion: resuelve a la recepcionista activa por su identificador institucional xd
-- Actor provisional de la demostracion hasta que exista el inicio de sesion (plan 2026-12-01, pregunta Q-1) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_llegada
    @id_cita int,
    @tipo_documento varchar(10),
    @documento_otro nvarchar(60) = NULL,
    @id_tutor int = NULL,
    @notas nvarchar(300) = NULL,
    @identificador_recepcion varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    -- Nulo es dato faltante (51009); un identificador bien formado pero desconocido, inactivo o de otro rol es una
    -- configuracion erronea del actor de la demostracion (D-87), no un dato del cliente: 51016, que el servidor registra como error interno xd
    IF @identificador_recepcion IS NULL THROW 51009, N'Falta el identificador de la recepcionista.', 1;
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    EXEC dbo.usp_registrar_llegada_con_referencia
        @id_cita = @id_cita, @tipo_documento = @tipo_documento, @documento_otro = @documento_otro, @id_tutor = @id_tutor, @notas = @notas,
        @id_cuenta_recepcion = @cuenta, @fecha_referencia = NULL;
END;
GO

-- Esta vista la redefine 009_cancelaciones.sql con el estado efectivo de D-91; 008 no se vuelve a correr sin 009 xd
-- Citas de hoy (dia local) pagadas o pendientes, mas las que ya tienen llegada hoy; los alias son los de la API xd
-- Estado efectivo: igual que vw_citas_paciente, una cita en estado 1 con el plazo vencido se muestra como estado 3 xd
CREATE OR ALTER VIEW dbo.vw_llegadas_recepcion
AS
SELECT c.id_cita AS appointmentId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(m.es_menor AS bit) AS isMinor,
       CASE WHEN m.es_menor = 1 THEN g.id_tutor END AS guardianId,
       CASE WHEN m.es_menor = 1 THEN g.nombre_tutor END AS guardianName,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS room,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       ec.nombre AS status,
       CAST(CASE WHEN c.precio = 0
                 OR EXISTS (SELECT 1 FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
                            WHERE lc.id_cita = c.id_cita)
                 THEN 1 ELSE 0 END AS bit) AS paid, -- pagada: hay pago en linea de su linea de captura, o es gratuita (sin linea); no depende del estado xd
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN c.id_estado_cita = 2 AND SYSUTCDATETIME() BETWEEN DATEADD(minute, -15, c.fecha_inicio) AND DATEADD(minute, 15, c.fecha_inicio)
                 THEN 1 ELSE 0 END AS bit) AS windowOpen
FROM dbo.cita AS c
CROSS APPLY (SELECT CASE WHEN c.id_estado_cita = 1 AND c.fecha_limite_pago < CAST(SYSUTCDATETIME() AS datetime2(3)) THEN CAST(3 AS tinyint) ELSE c.id_estado_cita END AS id_estado) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT t.id_tutor AS id_tutor,
                    t.nombre + N' ' + t.apellido_paterno + ISNULL(N' ' + t.apellido_materno, N'') AS nombre_tutor
             FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
             WHERE pt.id_paciente = c.id_paciente AND pt.activo = 1) AS g
WHERE (c.id_estado_cita IN (1, 2)
       AND CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date))
   OR (l.id_llegada IS NOT NULL
       AND CAST(dbo.fn_hora_local(l.fecha_llegada) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date));
GO

-- Permisos de la aplicacion para este modulo; van aqui y no en 006_permisos.sql porque 006 corre antes de 008
-- en el script unico y el GRANT fallaria sobre objetos que todavia no existen. El procedimiento interno no se concede xd
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_llegada TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_llegadas_recepcion TO rol_portal_paciente;
-- REC-15: una llegada registrada es definitiva; ningun rol de la aplicacion la modifica ni la borra xd
DENY UPDATE, DELETE ON OBJECT::dbo.llegada TO rol_portal_paciente;
GO

-- ===== Origen: 009_cancelaciones.sql ===== xd
/*
  009_cancelaciones.sql xd
  Cancelacion de citas por el paciente o por recepcion, bandas de reembolso, reembolsos y su seguimiento (SPEC-013, modulo b1) xd
  Se puede volver a correr: el ajuste de esquema es idempotente y todo lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos: 51017 la cita no se puede cancelar en su estado actual, 51018 la cita ya comenzo,
  51019 la cita no existe para este paciente, 51020 ya existe un reembolso para este pago,
  51021 no hay una cuenta autorizada para cancelar la cita de este paciente; 51009, 51010 y 51016 se reusan. 50002 es un error de uso interno del ayudante de reembolsos (no es de negocio) xd
  Reglas: D-04 (el reembolso de consultas es en linea), D-24 (redondeo con empates lejos de cero), D-38 (reembolso simulado),
  D-75/RN-07 (48 h o mas 100 %, 24 h o mas y menos de 48 h 50 %, menos de 24 h 0 %), D-78 (los servicios no se reembolsan),
  D-80 (una cita gratuita no da reembolso), D-82 (una cadena reembolsa el pago original una sola vez; la unicidad por pago es provisional, pregunta (4) de SPEC-013), D-87 (actores de la demostracion),
  D-89 (barridos desde un temporizador del servidor), PAC-15 (el reembolso nace en proceso), PAC-40 (al paciente no se le pide motivo) xd
  D-91 (inasistencia automatica): una cita pagada (estado 2) pasa al estado 7 cuando ya pasaron 15 minutos del inicio sin llegada y sin consulta iniciada (receta);
  el estado efectivo lo calculan fn_estado_efectivo_cita (lecturas) y usp_marcar_inasistencias (escrituras y barridos); no hay reembolso (D-43) xd
  Los procedimientos internos reciben la referencia de tiempo para poder probarlos con fechas fijas; no se conceden a la aplicacion xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Ajuste de esquema (idempotente) xd
-- ============================================================ xd

-- PAC-15: el valor inicial de un reembolso es "en proceso"; se busca el valor por defecto de la columna, no por su nombre xd
DECLARE @df sysname, @definicion nvarchar(max);
SELECT @df = dc.name, @definicion = dc.definition
FROM sys.default_constraints AS dc
JOIN sys.columns AS c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.solicitud_reembolso') AND c.name = N'estado';
IF @df IS NULL OR @definicion <> N'(''processing'')'
BEGIN
    IF @df IS NOT NULL
    BEGIN
        SET @definicion = N'ALTER TABLE dbo.solicitud_reembolso DROP CONSTRAINT ' + QUOTENAME(@df);
        EXEC (@definicion);
    END;
    EXEC (N'ALTER TABLE dbo.solicitud_reembolso ADD CONSTRAINT df_solicitud_reembolso_estado DEFAULT ''processing'' FOR estado');
END;
GO

-- Un pago verificado se reembolsa una sola vez: lectura provisional de la pregunta abierta (4) de SPEC-013 (D-82 solo cubre una cadena);
-- tambien impide una nueva fila tras un reembolso fallido. Si hay datos que lo impiden, se detiene sin borrar nada xd
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_solicitud_reembolso_pago' AND object_id = OBJECT_ID(N'dbo.solicitud_reembolso'))
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.solicitud_reembolso GROUP BY id_pago_en_linea HAVING COUNT(*) > 1)
        THROW 50003, N'Hay pagos con mas de un reembolso; revise los datos antes de crear uq_solicitud_reembolso_pago.', 1;
    CREATE UNIQUE NONCLUSTERED INDEX uq_solicitud_reembolso_pago ON dbo.solicitud_reembolso (id_pago_en_linea) WHERE id_pago_en_linea IS NOT NULL;
END;
GO

-- ============================================================ xd
-- Funciones xd
-- ============================================================ xd

-- Estado efectivo de una cita (D-24, D-89, D-91): el estado 1 con el plazo de pago vencido es 3, y el estado 2 con mas de 15 minutos
-- pasados del inicio, sin llegada y sin receta (consulta iniciada), es 7, aunque el barrido aun no lo haya escrito. El limite es estricto:
-- con la referencia exactamente en inicio + 15 minutos todavia se puede registrar la llegada (D-43) xd
CREATE OR ALTER FUNCTION dbo.fn_estado_efectivo_cita (@id_cita int, @id_estado tinyint, @limite_pago datetime2(3), @inicio datetime2(3), @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT CASE
           WHEN @id_estado = 1 AND @limite_pago < @referencia_utc THEN CAST(3 AS tinyint)
           WHEN @id_estado = 2 AND @referencia_utc > DATEADD(minute, 15, @inicio)
                AND NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita)
                AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = @id_cita)
               THEN CAST(7 AS tinyint)
           ELSE @id_estado
       END AS id_estado;
GO

-- Inasistencia automatica (D-91): pasa a estado 7 las citas en estado 2 con mas de 15 minutos desde el inicio, sin llegada y sin receta.
-- Solo cambia el estado y deja la bitacora de estados y el historial de consultas del sistema: no crea reembolsos ni toca pagos (D-43). @id_paciente nulo las revisa todas.
-- Interno; siempre abre su propia transaccion con el candado agenda_citas (como usp_ejecutar_barridos) xd
CREATE OR ALTER PROCEDURE dbo.usp_marcar_inasistencias
    @fecha_referencia datetime2(3) = NULL,
    @id_paciente int = NULL,
    @marcadas int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    -- Siempre abre su propia transaccion (el candado la exige, tambien bajo INSERT ... EXEC); solo deshace si es suya xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int, @ref datetime2(3);
    DECLARE @marcadas_t TABLE (
        id_cita int NOT NULL,
        folio varchar(20) NOT NULL,
        fecha_inicio datetime2(3) NOT NULL,
        id_especialidad smallint NOT NULL,
        precio decimal(12,2) NOT NULL,
        id_politica_cancelacion smallint NOT NULL,
        id_paciente int NOT NULL,
        id_doctor int NOT NULL,
        id_consultorio smallint NOT NULL
    );
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        UPDATE c
        SET c.id_estado_cita = 7
        OUTPUT inserted.id_cita, inserted.folio, inserted.fecha_inicio, inserted.id_especialidad, inserted.precio, inserted.id_politica_cancelacion,
               inserted.id_paciente, inserted.id_doctor, inserted.id_consultorio
        INTO @marcadas_t (id_cita, folio, fecha_inicio, id_especialidad, precio, id_politica_cancelacion, id_paciente, id_doctor, id_consultorio)
        FROM dbo.cita AS c
        WHERE c.id_estado_cita = 2
          AND DATEADD(minute, 15, c.fecha_inicio) < @ref
          AND NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
          AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita)
          AND (@id_paciente IS NULL OR c.id_paciente = @id_paciente);
        SET @marcadas = @@ROWCOUNT;

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        SELECT m.id_cita, m.folio, @ref, 2, 7, m.fecha_inicio,
               m.id_especialidad, m.precio, m.id_politica_cancelacion, 0, 'system', NULL,
               N'Inasistencia automática: pasaron 15 minutos del inicio sin llegada registrada (D-91).'
        FROM @marcadas_t AS m;

        -- Historial de consultas (RF-15; solo insercion): el desenlace no_show, con el actor sistema y el mismo instante, en la misma transaccion xd
        INSERT INTO dbo.bitacora_historial_consulta
            (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
             desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
        SELECT 'system', NULL, NULL, m.id_cita, m.folio, CAST(dbo.fn_hora_local(m.fecha_inicio) AS date), CAST(dbo.fn_hora_local(m.fecha_inicio) AS time(0)),
               m.id_paciente, NULL, m.id_doctor, 'no_show', m.id_especialidad, m.id_consultorio, @ref
        FROM @marcadas_t AS m;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Bandas de cancelacion de una cita: una fila por banda, con su porcentaje y sus instantes de corte en UTC xd
-- Sin reloj: la referencia es un parametro. La banda 1 aplica hasta hasta_utc inclusive (desde_utc nulo); la banda 2 despues
-- de desde_utc y hasta hasta_utc inclusive; la banda 3 despues de desde_utc y antes de hasta_utc (el inicio de la cita) xd
-- es_actual usa las mismas comparaciones en milisegundos que fn_porcentaje_reembolso; con la referencia en el inicio o despues no hay banda actual xd
CREATE OR ALTER FUNCTION dbo.fn_bandas_cancelacion (@fecha_inicio datetime2(3), @id_politica smallint, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT b.orden AS orden,
       b.porcentaje AS porcentaje,
       b.desde_utc AS desde_utc,
       b.hasta_utc AS hasta_utc,
       CAST(CASE WHEN @referencia_utc IS NULL OR m.ms <= 0 THEN 0
                 WHEN b.orden = 1 AND m.ms >= CAST(p.horas_min_reembolso_total AS bigint) * 3600000 THEN 1
                 WHEN b.orden = 2 AND m.ms < CAST(p.horas_min_reembolso_total AS bigint) * 3600000
                                  AND m.ms >= CAST(p.horas_min_reembolso_parcial AS bigint) * 3600000 THEN 1
                 WHEN b.orden = 3 AND m.ms < CAST(p.horas_min_reembolso_parcial AS bigint) * 3600000 THEN 1
                 ELSE 0 END AS bit) AS es_actual
FROM dbo.politica_cancelacion AS p
CROSS APPLY (SELECT DATEDIFF_BIG(millisecond, @referencia_utc, @fecha_inicio) AS ms) AS m
CROSS APPLY (VALUES
    (CAST(1 AS tinyint), p.porcentaje_reembolso_total, CAST(NULL AS datetime2(3)), DATEADD(hour, -CAST(p.horas_min_reembolso_total AS int), @fecha_inicio)),
    (CAST(2 AS tinyint), p.porcentaje_reembolso_parcial, DATEADD(hour, -CAST(p.horas_min_reembolso_total AS int), @fecha_inicio), DATEADD(hour, -CAST(p.horas_min_reembolso_parcial AS int), @fecha_inicio)),
    (CAST(3 AS tinyint), p.porcentaje_reembolso_tardio, DATEADD(hour, -CAST(p.horas_min_reembolso_parcial AS int), @fecha_inicio), @fecha_inicio)
) AS b(orden, porcentaje, desde_utc, hasta_utc)
WHERE p.id_politica_cancelacion = @id_politica;
GO

-- Monto del reembolso: pago por porcentaje, a dos decimales con empates lejos de cero (D-24) xd
-- ROUND sobre un decimal exacto redondea la mitad hacia afuera (425.125 da 425.13), no al par; no usa numeros de punto flotante xd
CREATE OR ALTER FUNCTION dbo.fn_monto_reembolso (@monto decimal(12,2), @porcentaje decimal(5,2))
RETURNS decimal(12,2)
WITH SCHEMABINDING
AS
BEGIN
    RETURN CAST(ROUND(@monto * @porcentaje / 100.0, 2) AS decimal(12,2));
END;
GO

-- ============================================================ xd
-- Ayudante interno de reembolsos (no se concede a la aplicacion) xd
-- ============================================================ xd

-- Unico lugar que inserta un reembolso; lo llaman la cancelacion del paciente, la del doctor, la consulta incompleta y el pago tardio xd
-- Debe llamarse dentro de una transaccion que ya tenga el candado agenda_citas; si no, es un error de programacion (50002) xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_reembolso
    @id_cita int,
    @id_pago_en_linea int,
    @porcentaje decimal(5,2),
    @origen varchar(28),
    @id_caso int,
    @tipo_creador varchar(10),
    @id_cuenta_creador int,
    @ref datetime2(3),
    @id_reembolso int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @monto_pago decimal(12,2);
    IF @@TRANCOUNT = 0 OR ISNULL(APPLOCK_MODE(N'public', N'agenda_citas', N'Transaction'), N'NoLock') <> N'Exclusive'
        THROW 50002, N'El reembolso debe crearse dentro de una transaccion que ya tenga el candado agenda_citas.', 1;
    IF @id_cita IS NULL OR @id_pago_en_linea IS NULL OR @porcentaje IS NULL OR @origen IS NULL OR @tipo_creador IS NULL OR @ref IS NULL
        THROW 51009, N'Faltan datos obligatorios para crear el reembolso.', 1;
    IF @porcentaje <= 0 OR @porcentaje > 100
        THROW 51009, N'El porcentaje del reembolso debe ser mayor que 0 y no pasar de 100.', 1;

    -- El pago debe ser el de la linea de captura de esa cita (los pagos de servicios no se reembolsan, D-78) xd
    SELECT @monto_pago = pg.monto
    FROM dbo.pago_en_linea AS pg
    JOIN dbo.linea_captura AS lc ON lc.id_linea_captura = pg.id_linea_captura
    WHERE pg.id_pago_en_linea = @id_pago_en_linea AND lc.id_cita = @id_cita;
    IF @monto_pago IS NULL THROW 51009, N'El pago no corresponde a la cita.', 1;

    IF EXISTS (SELECT 1 FROM dbo.solicitud_reembolso AS r WHERE r.id_pago_en_linea = @id_pago_en_linea)
        THROW 51020, N'Ya existe un reembolso para este pago.', 1;

    BEGIN TRY
        INSERT INTO dbo.solicitud_reembolso
            (id_cita, id_caso_seguimiento_consulta, id_pago_en_linea, monto, origen, estado, fecha_solicitud, tipo_creador, id_cuenta_creacion)
        VALUES
            (@id_cita, @id_caso, @id_pago_en_linea, dbo.fn_monto_reembolso(@monto_pago, @porcentaje), @origen, 'processing', @ref, @tipo_creador, @id_cuenta_creador);
        SET @id_reembolso = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        -- Una llave duplicada solo puede venir de una carrera por el mismo pago xd
        IF ERROR_NUMBER() IN (2601, 2627) THROW 51020, N'Ya existe un reembolso para este pago.', 1;
        THROW;
    END CATCH;
END;
GO

-- Cuenta que puede cancelar por el paciente sin ser recepcion: la propia si esta activa o, si es menor, la del tutor activo xd
-- La usan la vista previa y la cancelacion para que las dos coincidan; no devuelve filas si no hay una cuenta autorizada xd
CREATE OR ALTER FUNCTION dbo.fn_cuenta_cancelacion_paciente (@id_paciente int, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT TOP (1) q.id_cuenta_usuario AS id_cuenta_usuario
FROM (
    SELECT cu.id_cuenta_usuario AS id_cuenta_usuario, 1 AS orden
    FROM dbo.paciente AS p
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario AND cu.activo = 1
    WHERE p.id_paciente = @id_paciente
    UNION ALL
    SELECT cu.id_cuenta_usuario, 2
    FROM dbo.paciente AS p
    JOIN dbo.paciente_tutor AS pt ON pt.id_paciente = p.id_paciente AND pt.activo = 1
    JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
    JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = t.id_cuenta_usuario AND cu.activo = 1
    WHERE p.id_paciente = @id_paciente
      AND dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@referencia_utc) AS date)) < 18
) AS q
ORDER BY q.orden;
GO

-- ============================================================ xd
-- Vista previa de la cancelacion (sin escrituras) xd
-- ============================================================ xd

-- @conjunto: nulo devuelve los dos conjuntos de resultados; 1 solo el resumen y 2 solo las bandas (lo usan las pruebas) xd
-- Interno, con referencia de tiempo explicita; no se concede a la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @fecha_referencia datetime2(3) = NULL,
    @conjunto tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    DECLARE @id_cita int, @id_pac_cita int, @estado_bd tinyint, @estado tinyint, @inicio datetime2(3), @politica smallint, @limite datetime2(3);
    DECLARE @pagado decimal(12,2) = 0, @cancelable bit, @motivo nvarchar(120), @porcentaje decimal(5,2);
    DECLARE @hay_pago bit = 0, @cuenta int;

    IF @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan datos obligatorios para la vista previa de la cancelación.', 1;
    SELECT @id_cita = c.id_cita, @id_pac_cita = c.id_paciente, @estado_bd = c.id_estado_cita, @inicio = c.fecha_inicio,
           @politica = c.id_politica_cancelacion, @limite = c.fecha_limite_pago
    FROM dbo.cita AS c WHERE c.folio = @folio;
    -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
    IF @id_cita IS NULL OR @id_pac_cita <> @id_paciente THROW 51019, N'La cita no existe para este paciente.', 1;

    -- Estado efectivo: una cita en estado 1 con el plazo vencido ya es de estado 3 (D-24, D-89), aunque el barrido aun no la haya vencido xd
    -- y, con D-91, una cita en estado 2 pasada de inicio + 15 minutos sin llegada ni receta ya es de estado 7 xd
    SELECT @estado = ef.id_estado FROM dbo.fn_estado_efectivo_cita(@id_cita, @estado_bd, @limite, @inicio, @ref) AS ef;
    SET @cancelable = CASE WHEN @estado IN (1, 2) AND @ref < @inicio THEN 1 ELSE 0 END;
    SET @motivo = CASE
        WHEN @cancelable = 1 THEN NULL
        WHEN @estado = 3 THEN N'La cita venció por falta de pago.'
        WHEN @estado = 4 THEN N'La cita ya fue cancelada.'
        WHEN @estado = 5 THEN N'La cita fue cancelada por el doctor.'
        WHEN @estado = 6 THEN N'La cita ya fue atendida.'
        WHEN @estado = 7 THEN N'La cita ya pasó y el paciente no acudió.'
        WHEN @estado = 8 THEN N'La atención de la cita quedó incompleta.'
        ELSE N'La cita ya comenzó' END;
    -- Sin una cuenta autorizada (propia o de tutor activo) la cancelacion fallaria, asi que no se ofrece xd
    IF @cancelable = 1
    BEGIN
        SELECT @cuenta = f.id_cuenta_usuario FROM dbo.fn_cuenta_cancelacion_paciente(@id_pac_cita, @ref) AS f;
        IF @cuenta IS NULL
            SELECT @cancelable = 0, @motivo = N'No hay una cuenta activa que pueda cancelar esta cita.';
    END;
    IF @estado = 2
        SELECT @pagado = pg.monto, @hay_pago = 1
        FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
        WHERE lc.id_cita = @id_cita;
    SET @porcentaje = dbo.fn_porcentaje_reembolso(@ref, @inicio, @politica);

    IF @conjunto IS NULL OR @conjunto = 1
        SELECT c.folio AS folio,
               ec.nombre AS status,
               @cancelable AS cancelable,
               @motivo AS reason,
               c.fecha_inicio AS startAt,
               @pagado AS paidAmount,
               @hay_pago AS refundable,
               -- Sin pago verificado (cita sin pagar o gratuita, D-80) no se reembolsa nada, aunque la banda sea de 100 % xd
               CASE WHEN @cancelable = 1 THEN CASE WHEN @hay_pago = 1 THEN @porcentaje ELSE CAST(0 AS decimal(5,2)) END END AS currentPercent,
               CASE WHEN @cancelable = 1 THEN dbo.fn_monto_reembolso(@pagado, CASE WHEN @hay_pago = 1 THEN @porcentaje ELSE CAST(0 AS decimal(5,2)) END) END AS estimatedRefund
        FROM dbo.cita AS c
        JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = @estado
        WHERE c.id_cita = @id_cita;

    -- Solo se listan las bandas cuando la cita se puede cancelar y hay un pago que reembolsar xd
    IF @conjunto IS NULL OR @conjunto = 2
        SELECT b.porcentaje AS [percent], b.desde_utc AS fromAt, b.hasta_utc AS toAt, b.es_actual AS isCurrent
        FROM dbo.fn_bandas_cancelacion(@inicio, @politica, @ref) AS b
        WHERE @cancelable = 1 AND @hay_pago = 1
        ORDER BY b.orden;
END;
GO

-- Punto de entrada de la aplicacion: el paciente sale de la solicitud hasta que exista el inicio de sesion (D-87; SPEC-009) xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = NULL, @conjunto = NULL;
END;
GO

-- ============================================================ xd
-- Cancelacion xd
-- ============================================================ xd

-- Interno, con referencia de tiempo explicita; no se concede a la aplicacion xd
-- @id_paciente nulo solo se admite con una recepcionista activa como actor (recepcion cancela a nombre del paciente);
-- @id_cuenta_actor nulo resuelve la cuenta propia del paciente o, si es menor, la de su tutor activo, como la reserva xd
CREATE OR ALTER PROCEDURE dbo.usp_cancelar_cita_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255);
    DECLARE @ref datetime2(3);
    DECLARE @id_cita int, @id_pac_cita int, @estado_previo tinyint, @estado tinyint, @inicio datetime2(3);
    DECLARE @politica smallint, @precio decimal(12,2), @id_esp smallint, @nacimiento date;
    DECLARE @cta_paciente int, @cta_tutor int, @es_menor bit, @cuenta int, @es_recepcion bit;
    DECLARE @id_pago int, @pagado decimal(12,2), @porcentaje decimal(5,2) = 0.00, @derecho decimal(12,2) = 0.00;
    DECLARE @motivo nvarchar(300), @tipo_actor varchar(12);
    -- Siempre abre su propia transaccion (anidada si quien llama ya tenia una): con INSERT ... EXEC el contador ya vale 1 sin ser una transaccion
    -- de usuario y el candado lo exige (sin ella da 3918). Solo deshace si la transaccion es suya; dentro de una ajena un error la deja sin poder
    -- confirmarse (XACT_ABORT ON) y quien llama la deshace, porque un ROLLBACK aqui dentro de INSERT ... EXEC daria 3915 xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego el de la cita xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- Parametro obligatorio; se revisa antes de armar el nombre del candado xd
        IF @folio IS NULL THROW 51009, N'Falta el folio de la cita.', 1;
        IF @id_paciente IS NULL AND @id_cuenta_actor IS NULL THROW 51009, N'Falta el paciente de la cita.', 1;

        SELECT @id_cita = c.id_cita, @id_pac_cita = c.id_paciente FROM dbo.cita AS c WHERE c.folio = @folio;
        -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
        IF @id_cita IS NULL OR (@id_paciente IS NOT NULL AND @id_pac_cita <> @id_paciente)
            THROW 51019, N'La cita no existe para este paciente.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Cuenta que cancela: recepcion (cualquier paciente), el propio paciente o el tutor activo de un menor xd
        SELECT @nacimiento = p.fecha_nacimiento, @cta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_pac_cita;
        SELECT @cta_tutor = t.id_cuenta_usuario
        FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
        WHERE pt.id_paciente = @id_pac_cita AND pt.activo = 1;
        SET @es_menor = CASE WHEN dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18 THEN 1 ELSE 0 END;
        IF @id_cuenta_actor IS NOT NULL
            SELECT @cuenta = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1
              AND (r.codigo = 'receptionist'
                   OR cu.id_cuenta_usuario = @cta_paciente
                   OR (cu.id_cuenta_usuario = @cta_tutor AND @es_menor = 1));
        ELSE
            SELECT @cuenta = f.id_cuenta_usuario FROM dbo.fn_cuenta_cancelacion_paciente(@id_pac_cita, @ref) AS f;
        IF @cuenta IS NULL THROW 51021, N'No hay una cuenta autorizada para cancelar la cita de este paciente.', 1;
        SELECT @es_recepcion = CASE WHEN r.codigo = 'receptionist' THEN 1 ELSE 0 END
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol WHERE cu.id_cuenta_usuario = @cuenta;
        -- Sin paciente indicado solo cancela una recepcionista xd
        IF @id_paciente IS NULL AND @es_recepcion = 0 THROW 51009, N'Falta el paciente de la cita.', 1;
        -- Un seguimiento o una reposicion gratuitos los cancela el paciente en el portal; recepcion no pierde el beneficio por el (REC-33) xd
        IF @es_recepcion = 1 AND EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS rc WHERE rc.id_reemplazo_cita = @id_cita)
            THROW 51017, N'Recepción no cancela un seguimiento o una reposición gratuitos; los cancela el paciente en el portal.', 1;
        SET @tipo_actor = CASE WHEN @es_recepcion = 1 THEN 'receptionist' ELSE 'patient' END;
        SET @motivo = CASE WHEN @es_recepcion = 1 THEN N'Cancelada por recepción a nombre del paciente' ELSE N'Cancelada en línea por el paciente' END;

        -- El estado se lee con los dos candados puestos; asi una carrera da 51017 al que llega segundo xd
        SELECT @estado_previo = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        -- Se aplica primero el vencimiento del plazo de pago de las citas del paciente (D-24, D-89) xd
        EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_paciente = @id_pac_cita;
        -- y la inasistencia automatica de sus citas pagadas (D-91) xd
        EXEC dbo.usp_marcar_inasistencias @fecha_referencia = @ref, @id_paciente = @id_pac_cita;
        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @politica = c.id_politica_cancelacion, @precio = c.precio, @id_esp = c.id_especialidad
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;

        -- Una cita en estado 1 con el plazo vencido (o en estado 2 sin llegada pasados 15 minutos del inicio, D-91): se actualiza en el acto, se confirma y luego se rechaza, para que estado y error coincidan xd
        -- Dentro de una transaccion ajena no se confirma: el error la deja sin poder confirmarse y quien llama la deshace xd
        IF (@estado_previo = 1 AND @estado = 3) OR (@estado_previo = 2 AND @estado = 7)
        BEGIN
            IF @propia = 1 COMMIT TRANSACTION;
            THROW 51017, N'La cita no se puede cancelar en su estado actual.', 1;
        END;
        IF @estado NOT IN (1, 2) THROW 51017, N'La cita no se puede cancelar en su estado actual.', 1;
        IF @ref >= @inicio THROW 51018, N'La cita ya comenzó; no se puede cancelar.', 1;

        -- Pago en linea verificado de la linea de captura de la cita; el estado 1 y las citas gratuitas no tienen xd
        IF @estado = 2
            SELECT @id_pago = pg.id_pago_en_linea, @pagado = pg.monto
            FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
            WHERE lc.id_cita = @id_cita;
        IF @id_pago IS NOT NULL
        BEGIN
            SET @porcentaje = dbo.fn_porcentaje_reembolso(@ref, @inicio, @politica);
            SET @derecho = dbo.fn_monto_reembolso(@pagado, @porcentaje);
        END;

        -- La cita pasa a estado 4: con eso queda libre el horario del doctor, del consultorio y del paciente (RN-03) xd
        UPDATE dbo.cita
        SET id_estado_cita = 4, fecha_cancelacion = @ref, id_cuenta_cancelacion = @cuenta, motivo_cancelacion = @motivo, derecho_reembolso = @derecho
        WHERE id_cita = @id_cita;
        IF @estado = 1
            UPDATE dbo.linea_captura SET estado = 'canceled' WHERE id_cita = @id_cita AND estado = 'issued';

        -- Bitacora en la misma transaccion; el monto reembolsado se guarda aunque sea cero (RN-07, RN-17) xd
        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        VALUES
            (@id_cita, @folio, @ref, @estado, 4, @inicio, @id_esp, @precio, @politica, @derecho, @tipo_actor, @cuenta, @motivo);

        IF @derecho > 0
            EXEC dbo.usp_crear_reembolso
                @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = @porcentaje, @origen = 'patient_cancellation',
                @id_caso = NULL, @tipo_creador = 'account', @id_cuenta_creador = @cuenta, @ref = @ref;

        SELECT @folio AS folio,
               (SELECT ec.nombre FROM dbo.estado_cita AS ec WHERE ec.id_estado_cita = 4) AS status,
               @porcentaje AS refundPercent,
               @derecho AS refundAmount,
               CASE WHEN @derecho > 0 THEN 'processing' END AS refundState;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada del paciente o del tutor: el paciente sale de la solicitud y la cuenta se resuelve en el procedimiento xd
CREATE OR ALTER PROCEDURE dbo.usp_cancelar_cita
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL THROW 51009, N'Falta el paciente de la cita.', 1;
    EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = NULL, @fecha_referencia = NULL;
END;
GO

-- Punto de entrada de recepcion: resuelve a la recepcionista activa por su identificador institucional xd
-- Actor provisional de la demostracion hasta que exista el inicio de sesion (D-87); cancela a nombre del paciente, sin revisar su dueno xd
CREATE OR ALTER PROCEDURE dbo.usp_cancelar_cita_recepcion
    @folio varchar(20),
    @identificador_recepcion varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    -- Nulo es dato faltante (51009); un identificador bien formado pero desconocido, inactivo o de otro rol es una
    -- configuracion erronea del actor de la demostracion (D-87), no un dato del cliente: 51016, que el servidor registra como error interno xd
    IF @identificador_recepcion IS NULL THROW 51009, N'Falta el identificador de la recepcionista.', 1;
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = NULL, @id_cuenta_actor = @cuenta, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Ejecucion simulada de reembolsos y barridos xd
-- ============================================================ xd

-- Pasa a "completed" los reembolsos en proceso (o pendientes de la semilla, que el paciente ya ve en proceso, PAC-15) con al menos @retraso_minutos de antiguedad (D-38); repetirlo no cambia nada xd
-- Interno; abre su propia transaccion si no hay una, con el candado agenda_citas xd
CREATE OR ALTER PROCEDURE dbo.usp_procesar_reembolsos
    @fecha_referencia datetime2(3) = NULL,
    @retraso_minutos int = 5,
    @completados int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int, @ref datetime2(3);
    BEGIN TRY
        IF @retraso_minutos IS NULL OR @retraso_minutos < 0 OR @retraso_minutos > 1440
            THROW 51009, N'El retraso de los reembolsos debe estar entre 0 y 1440 minutos.', 1;
        IF @propia = 1 BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        UPDATE r
        SET r.estado = 'completed',
            r.fecha_ejecucion = @ref,
            r.id_reembolso_proveedor = 'SIM-RFD-' + CAST(r.id_solicitud_reembolso AS varchar(12)),
            r.referencia_evidencia = N'Reembolso simulado (D-38)'
        FROM dbo.solicitud_reembolso AS r
        WHERE r.estado IN ('pending', 'processing') AND r.fecha_solicitud <= DATEADD(minute, -@retraso_minutos, @ref);
        SET @completados = @@ROWCOUNT;

        IF @propia = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Barrido periodico (D-89): el temporizador del servidor lo llama cada minuto; vence las citas con el plazo de pago pasado,
-- marca la inasistencia automatica de las consultas sin llegada pasados 15 minutos del inicio (D-91) y completa los reembolsos simulados xd
-- Devuelve una fila: expiredCount (citas vencidas), noShowCount (inasistencias marcadas) y completedRefunds (reembolsos completados) xd
CREATE OR ALTER PROCEDURE dbo.usp_ejecutar_barridos
    @retraso_reembolso_minutos int = 5
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @ref datetime2(3), @vencidas int, @marcadas int, @completados int;
    -- Siempre abre su propia transaccion (el candado la exige, tambien bajo INSERT ... EXEC); solo deshace si es suya, porque un ROLLBACK dentro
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

-- ============================================================ xd
-- Vistas xd
-- ============================================================ xd

-- Reembolsos del paciente (UI-P08); los alias son los de la API. PAC-15: el paciente solo ve "processing" y "completed";
-- un reembolso pendiente se muestra en proceso y uno fallido no se muestra. El porcentaje es el aplicado, no se deduce del monto xd
CREATE OR ALTER VIEW dbo.vw_reembolsos_paciente
AS
SELECT c.id_paciente AS id_paciente,
       r.id_solicitud_reembolso AS refundId,
       c.folio AS folio,
       esp.nombre AS specialty,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       pg.monto AS paidAmount,
       -- Porcentaje aplicado: el de la banda para una cancelacion del paciente, 100 para las demas; no se deduce del monto redondeado xd
       CAST(CASE WHEN r.origen = 'patient_cancellation' AND c.fecha_cancelacion IS NOT NULL
                 THEN dbo.fn_porcentaje_reembolso(c.fecha_cancelacion, c.fecha_inicio, c.id_politica_cancelacion)
                 WHEN r.origen IN ('doctor_cancellation', 'incomplete_consultation') THEN 100
                 ELSE ROUND(r.monto * 100.0 / pg.monto, 2) END AS decimal(5,2)) AS [percent],
       r.monto AS amount,
       r.origen AS origin,
       CAST(CASE WHEN r.estado = 'completed' THEN 'completed' ELSE 'processing' END AS varchar(10)) AS state,
       r.fecha_solicitud AS requestedAt,
       CASE WHEN r.estado = 'completed' THEN r.fecha_ejecucion END AS executedAt
FROM dbo.solicitud_reembolso AS r
JOIN dbo.cita AS c ON c.id_cita = r.id_cita
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.pago_en_linea AS pg ON pg.id_pago_en_linea = r.id_pago_en_linea
WHERE r.estado IN ('pending', 'processing', 'completed');
GO

-- Cancelaciones de los ultimos 30 dias para recepcion (UI-R05): citas en estado 4 o 5, sin datos clinicos xd
CREATE OR ALTER VIEW dbo.vw_cancelaciones_recientes
AS
SELECT c.folio AS folio,
       ec.nombre AS status,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       c.fecha_inicio AS startAt,
       c.fecha_cancelacion AS canceledAt,
       -- Quien cancelo: el tipo de actor de la bitacora y, si falta, el rol de la cuenta que figura en la cita xd
       COALESCE(b.tipo_actor, ro.codigo) AS canceledBy,
       ISNULL(c.derecho_reembolso, 0.00) AS refundAmount
FROM dbo.cita AS c
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
OUTER APPLY (SELECT TOP (1) l.tipo_actor
             FROM dbo.bitacora_estado_cita AS l
             WHERE l.id_cita = c.id_cita AND l.id_estado_cita_nuevo = c.id_estado_cita
             ORDER BY l.id_bitacora_estado_cita DESC) AS b
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = c.id_cuenta_cancelacion
LEFT JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
WHERE c.id_estado_cita IN (4, 5)
  AND c.fecha_cancelacion >= DATEADD(day, -30, SYSUTCDATETIME())
  AND c.fecha_cancelacion <= SYSUTCDATETIME();
GO

-- Vistas de lectura con el estado efectivo de D-91 (una cita pagada sin llegada ni receta pasados 15 minutos del inicio se lee como estado 7
-- aunque el barrido aun no la haya escrito). Redefinen las de 004 y 008, que corren antes; los permisos de esas vistas se conservan xd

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
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
OUTER APPLY (SELECT TOP (1) l.codigo_referencia
             FROM dbo.linea_captura AS l
             WHERE l.id_cita = c.id_cita
             ORDER BY l.id_linea_captura DESC) AS lc;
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
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio;
GO

-- Seguimiento de recepcion (D-24, D-43), igual que el de 004 pero sobre el estado efectivo: con D-91 una cita sin llegada ni receta pasados
-- 15 minutos ya es de estado 7 y sale de aqui; solo queda "sin llegada" para una cita con receta pero sin llegada (no deberia ocurrir) xd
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
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
CROSS APPLY (SELECT CASE
                 WHEN NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND DATEADD(minute, 15, c.fecha_inicio) < SYSUTCDATETIME()
                     THEN N'Sin llegada a 15 minutos'
                 WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                      AND c.fecha_fin < SYSUTCDATETIME()
                      AND NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita AND r.estado = 'issued')
                     THEN N'Pagada sin desenlace'
             END AS tipo_seguimiento) AS x
WHERE ef.id_estado = 2
  AND x.tipo_seguimiento IS NOT NULL;
GO

-- Citas de hoy (dia local) pagadas o pendientes, mas las que ya tienen llegada hoy; los alias son los de la API xd
-- Estado efectivo: igual que vw_citas_paciente (plazo vencido: 3; sin llegada pasados 15 minutos, D-91: 7) xd
CREATE OR ALTER VIEW dbo.vw_llegadas_recepcion
AS
SELECT c.id_cita AS appointmentId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(m.es_menor AS bit) AS isMinor,
       CASE WHEN m.es_menor = 1 THEN g.id_tutor END AS guardianId,
       CASE WHEN m.es_menor = 1 THEN g.nombre_tutor END AS guardianName,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS room,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       ec.nombre AS status,
       CAST(CASE WHEN c.precio = 0
                 OR EXISTS (SELECT 1 FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
                            WHERE lc.id_cita = c.id_cita)
                 THEN 1 ELSE 0 END AS bit) AS paid, -- pagada: hay pago en linea de su linea de captura, o es gratuita (sin linea); no depende del estado xd
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN c.id_estado_cita = 2 AND SYSUTCDATETIME() BETWEEN DATEADD(minute, -15, c.fecha_inicio) AND DATEADD(minute, 15, c.fecha_inicio)
                 THEN 1 ELSE 0 END AS bit) AS windowOpen
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT t.id_tutor AS id_tutor,
                    t.nombre + N' ' + t.apellido_paterno + ISNULL(N' ' + t.apellido_materno, N'') AS nombre_tutor
             FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
             WHERE pt.id_paciente = c.id_paciente AND pt.activo = 1) AS g
-- El filtro usa el estado almacenado 1 o 2 o el efectivo 7, para que la inasistencia se vea igual antes y despues de que el barrido la escriba (D-91) xd
WHERE ((c.id_estado_cita IN (1, 2) OR ef.id_estado = 7)
       AND CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date))
   OR (l.id_llegada IS NOT NULL
       AND CAST(dbo.fn_hora_local(l.fecha_llegada) AS date) = CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date));
GO

-- Permisos de la aplicacion para este modulo; van aqui y no en 006_permisos.sql porque 006 corre antes de 009
-- en el script unico y el GRANT fallaria sobre objetos que todavia no existen. Los procedimientos internos
-- (con referencia de tiempo, el ayudante de reembolsos y el procesador) no se conceden xd
GRANT EXECUTE ON OBJECT::dbo.usp_vista_previa_cancelacion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cancelar_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cancelar_cita_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_ejecutar_barridos TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_reembolsos_paciente TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_cancelaciones_recientes TO rol_portal_paciente;
GO

-- ===== Origen: 010_solicitudes_cancelacion.sql ===== xd
/*
  010_solicitudes_cancelacion.sql xd
  Solicitud de cancelacion del doctor y su decision por recepcion (SPEC-014, modulo b2) xd
  Se puede volver a correr: el ajuste de esquema es idempotente y todo lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos: 51022 la cuenta de doctor configurada para la demostracion no esta disponible (D-87; error del servidor),
  51023 solo se puede solicitar la cancelacion de una cita pagada que no ha comenzado (y no de una cita gratuita de seguimiento o de reemplazo, P-34), 51024 ya hay una solicitud pendiente para la cita,
  51025 la solicitud ya no esta pendiente, 51026 la cita ya no esta en un estado que permita la decision (tampoco si ya tiene receta, es decir, si la consulta empezo),
  51027 la cita ya comenzo y la solicitud no puede decidirse; 51009, 51010, 51016 y 51019 se reusan xd
  Reglas: D-36/RN-08 (el doctor nunca cancela directo; recepcion aprueba o rechaza), D-04/D-35 (recepcion no recibe acceso a pagos, reembolsos ni datos clinicos),
  D-41/MED-20 (todas las rutas solo desde la red del hospital; lo aplica el servidor), D-54, D-51, D-87 (actores de la demostracion),
  MED-18 y REC-31 (un rechazo lleva motivo), MED-19 (solo antes del inicio, cita pagada sin receta; una solicitud enviada no se retira),
  PAC-15 (el reembolso nace en proceso), RN-17 (bitacora de estados) xd
  Decisiones conservadoras que quedan como preguntas abiertas del propietario (SPEC-014): una solicitud aun pendiente al inicio no se puede decidir
  (51027) y nada la cierra solo; la cancelacion propia del paciente deja pendiente la solicitud y su decision da 51026 xd
  Lectura aceptada por el dueño el 2026-12-05 para fusionar, no una decision D-*: se rechaza la solicitud sobre una cita gratuita de seguimiento o de
  reemplazo (D-80; una fila de reemplazo_cita con el id de la cita, el mismo criterio que usa 009). La solicitud da 51023 y la aprobacion de una
  solicitud pendiente de antes del cambio tambien da 51023; recepcion solo puede rechazarla. P-34 sigue abierta (SPEC-014) xd
  Los procedimientos internos reciben la referencia de tiempo para poder probarlos con fechas fijas; no se conceden a la aplicacion xd
  Marcador "Cancelacion solicitada" de la agenda del doctor: no se modifica vw_agenda_doctor; la lista vw_solicitudes_cancelacion_doctor lo da
  (una fila en estado pending de la cita) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Ajuste de esquema (idempotente) xd
-- ============================================================ xd

-- MED-18 y REC-31: un rechazo exige motivo. Las filas rechazadas sin motivo (de una version anterior) se completan antes de crear la restriccion.
-- El motivo "en blanco" tambien cuenta si solo tiene tabuladores o saltos de linea (LTRIM y RTRIM de SQL Server 2019 solo quitan espacios).
-- Todo va en una transaccion para que un fallo del ALTER no deje el UPDATE guardado; una restriccion de una version anterior (sin esa normalizacion) se vuelve a crear xd
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_cancelacion_motivo_rechazo' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_cancelacion') AND definition LIKE N'%(9)%')
BEGIN
    DECLARE @completadas int;
    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_cancelacion_motivo_rechazo' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_cancelacion'))
        ALTER TABLE dbo.solicitud_cancelacion DROP CONSTRAINT ck_solicitud_cancelacion_motivo_rechazo;
    UPDATE dbo.solicitud_cancelacion
    SET nota_decision = N'Sin motivo registrado (antes de MED-18)'
    WHERE estado = 'rejected'
      AND (nota_decision IS NULL OR LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(nota_decision, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) = 0);
    SET @completadas = @@ROWCOUNT;
    IF @completadas > 0 PRINT N'Solicitudes rechazadas sin motivo completadas: ' + CAST(@completadas AS nvarchar(10));
    ALTER TABLE dbo.solicitud_cancelacion WITH CHECK
        ADD CONSTRAINT ck_solicitud_cancelacion_motivo_rechazo
        CHECK (estado <> 'rejected' OR (nota_decision IS NOT NULL AND LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(nota_decision, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) > 0));
    COMMIT TRANSACTION;
END;
SET XACT_ABORT OFF;
GO

-- ============================================================ xd
-- Solicitud del doctor xd
-- ============================================================ xd

-- Interno, con referencia de tiempo explicita; no se concede a la aplicacion xd
-- @motivo es nvarchar(4000) para detectar los textos de mas de 300 caracteres en lugar de que el motor los recorte en silencio xd
-- @id_cuenta_doctor debe ser una cuenta de doctor activa con su registro de doctor activo; si no, 51022 (configuracion erronea del actor, D-87) xd
-- Resultado: una fila con requestId, folio, state y requestedAt xd
CREATE OR ALTER PROCEDURE dbo.usp_solicitar_cancelacion_doctor_con_referencia
    @folio varchar(20),
    @id_cuenta_doctor int,
    @motivo nvarchar(4000),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3), @numero int;
    DECLARE @id_doctor int, @id_cita int, @id_doctor_cita int, @estado tinyint, @inicio datetime2(3), @id_solicitud int;
    -- Siempre abre su propia transaccion; el error se deshace solo si quien llama no tenia una transaccion abierta xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio IS NULL OR @id_cuenta_doctor IS NULL THROW 51009, N'Faltan el folio de la cita o la cuenta del doctor.', 1;
        SET @motivo = LTRIM(RTRIM(@motivo));
        -- Un motivo de solo tabuladores o saltos de linea tambien esta en blanco (LTRIM y RTRIM solo quitan espacios) xd
        IF @motivo IS NULL OR LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@motivo, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) = 0
            THROW 51009, N'El motivo de la solicitud es obligatorio.', 1;
        IF LEN(@motivo) > 300 THROW 51009, N'El motivo de la solicitud no puede pasar de 300 caracteres.', 1;

        -- La cuenta debe ser de un doctor activo; un identificador bien formado que no lo es, es una configuracion erronea xd
        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu
        JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
        JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego el de la cita xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        SELECT @id_cita = c.id_cita, @id_doctor_cita = c.id_doctor FROM dbo.cita AS c WHERE c.folio = @folio;
        -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
        IF @id_cita IS NULL OR @id_doctor_cita <> @id_doctor THROW 51019, N'La cita no existe para este doctor.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- MED-19: solo una cita pagada (estado 2), sin receta (la consulta no ha empezado) y antes del inicio (comparacion estricta) xd
        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        IF @estado <> 2 OR @ref >= @inicio OR EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = @id_cita)
            THROW 51023, N'Solo se puede solicitar la cancelación de una cita pagada que no ha comenzado.', 1;
        -- Lectura aceptada 2026-12-05 (P-34 sigue abierta): una cita gratuita de seguimiento o de reemplazo (D-80) no admite la solicitud; mismo criterio que 009 xd
        IF EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS rr WHERE rr.id_reemplazo_cita = @id_cita)
            THROW 51023, N'No se puede solicitar la cancelación de una cita gratuita de seguimiento o de reemplazo.', 1;
        IF EXISTS (SELECT 1 FROM dbo.solicitud_cancelacion AS s WHERE s.id_cita = @id_cita AND s.estado = 'pending')
            THROW 51024, N'Ya hay una solicitud de cancelación pendiente para esta cita.', 1;

        -- La cita sigue en estado 2 en la agenda del doctor; la solicitud no se retira (MED-19) xd
        INSERT INTO dbo.solicitud_cancelacion (id_cita, id_doctor_solicita, motivo, fecha_solicitud, estado)
        VALUES (@id_cita, @id_doctor, @motivo, @ref, 'pending');
        SET @id_solicitud = SCOPE_IDENTITY();

        SELECT @id_solicitud AS requestId, @folio AS folio, CAST('pending' AS varchar(10)) AS [state], @ref AS requestedAt;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada del indice de pendientes solo puede venir de una carrera por la misma cita xd
        IF @numero IN (2601, 2627) THROW 51024, N'Ya hay una solicitud de cancelación pendiente para esta cita.', 1;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada de la aplicacion: resuelve al doctor activo por su identificador institucional xd
-- Actor provisional de la demostracion hasta que exista el inicio de sesion (D-87; DEMO_DOCTOR_LOGIN) xd
CREATE OR ALTER PROCEDURE dbo.usp_solicitar_cancelacion_doctor
    @folio varchar(20),
    @motivo nvarchar(4000),
    @identificador_doctor varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_doctor IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu
        JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
        JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.identificador_institucional = @identificador_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
    -- Nulo es dato faltante (51009); un identificador bien formado pero desconocido, inactivo o de otro rol es una
    -- configuracion erronea del actor de la demostracion (D-87), no un dato del cliente: 51022, que el servidor registra como error interno xd
    IF @identificador_doctor IS NULL THROW 51009, N'Falta el identificador del doctor.', 1;
    IF @cuenta IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
    EXEC dbo.usp_solicitar_cancelacion_doctor_con_referencia @folio = @folio, @id_cuenta_doctor = @cuenta, @motivo = @motivo, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Decision de recepcion xd
-- ============================================================ xd

-- Interno, con referencia de tiempo explicita; no se concede a la aplicacion xd
-- @decision: 'approve' o 'reject'. Rechazar exige un motivo (MED-18, REC-31); aprobar no, pero si llega se guarda. Ambos hasta 300 caracteres xd
-- Aprobar: la cita pasa de 2 a 5, el derecho al reembolso es el pago verificado completo (RN-08, D-36), una fila de bitacora con actor
-- recepcionista (RN-17) y, si hay pago verificado, un reembolso en proceso con origen doctor_cancellation (PAC-15) por usp_crear_reembolso xd
-- Una cita gratuita (D-80) no se cancela por solicitud del doctor (lectura aceptada 2026-12-05, P-34 sigue abierta): aprobarla da 51023 y recepcion solo la rechaza xd
-- Resultado: una fila con requestId, state, folio, appointmentStatus, refundAmount y refundState xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_solicitud_cancelacion_con_referencia
    @id_solicitud int,
    @decision varchar(10),
    @motivo nvarchar(4000) = NULL,
    @id_cuenta_recepcion int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3);
    DECLARE @cuenta int, @id_cita int, @estado_sol varchar(10), @folio varchar(20), @estado tinyint, @inicio datetime2(3);
    DECLARE @politica smallint, @precio decimal(12,2), @id_esp smallint, @id_pago int, @pagado decimal(12,2), @derecho decimal(12,2) = 0.00;
    DECLARE @motivo_cita nvarchar(300) = N'Cancelada por el doctor (solicitud aprobada por recepción)';
    DECLARE @estado_nuevo varchar(10), @nombre_estado nvarchar(100), @estado_reembolso varchar(12);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @id_solicitud IS NULL OR @id_cuenta_recepcion IS NULL THROW 51009, N'Faltan la solicitud o la cuenta de recepción.', 1;
        IF @decision IS NULL OR @decision NOT IN ('approve', 'reject') THROW 51009, N'La decisión debe ser approve o reject.', 1;
        SET @motivo = NULLIF(LTRIM(RTRIM(@motivo)), N'');
        -- Un motivo de solo tabuladores o saltos de linea cuenta como ausente xd
        IF @motivo IS NOT NULL AND LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@motivo, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) = 0 SET @motivo = NULL;
        IF @decision = 'reject' AND @motivo IS NULL THROW 51009, N'Rechazar una solicitud exige un motivo.', 1;
        IF LEN(@motivo) > 300 THROW 51009, N'El motivo no puede pasar de 300 caracteres.', 1;

        -- La cuenta debe ser de una recepcionista activa; si no, es una configuracion erronea del actor (D-87) xd
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.id_cuenta_usuario = @id_cuenta_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
        IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;

        BEGIN TRANSACTION;

        -- Candados: primero el global de la agenda, luego el de la cita xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        SELECT @id_cita = s.id_cita FROM dbo.solicitud_cancelacion AS s WHERE s.id_solicitud_cancelacion = @id_solicitud;
        IF @id_cita IS NULL THROW 51019, N'La solicitud no existe.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Con los dos candados puestos se lee el estado de la solicitud y de la cita; el segundo que llega ve la decision del primero xd
        SELECT @estado_sol = s.estado FROM dbo.solicitud_cancelacion AS s WHERE s.id_solicitud_cancelacion = @id_solicitud;
        IF @estado_sol <> 'pending' THROW 51025, N'La solicitud ya no está pendiente.', 1;
        SELECT @folio = c.folio, @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @politica = c.id_politica_cancelacion,
               @precio = c.precio, @id_esp = c.id_especialidad
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        IF @estado <> 2 THROW 51026, N'La cita ya no está en un estado que permita esta decisión.', 1;
        -- La consulta ya empezo (hay receta, aunque este en curso): no se cancela la cita bajo el doctor; es la misma condicion de MED-19 al solicitar xd
        IF EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = @id_cita) THROW 51026, N'La cita ya no está en un estado que permita esta decisión.', 1;
        IF @ref >= @inicio THROW 51027, N'La cita ya comenzó; la solicitud no puede decidirse.', 1;
        -- Una solicitud pendiente de antes del cambio sobre una cita gratuita (D-80) solo se rechaza; aprobarla perderia el derecho gratuito sin reembolso xd
        IF @decision = 'approve' AND EXISTS (SELECT 1 FROM dbo.reemplazo_cita AS rr WHERE rr.id_reemplazo_cita = @id_cita)
            THROW 51023, N'No se puede aprobar la cancelación de una cita gratuita de seguimiento o de reemplazo; solo se rechaza.', 1;

        IF @decision = 'reject'
        BEGIN
            UPDATE dbo.solicitud_cancelacion
            SET estado = 'rejected', id_cuenta_decide = @cuenta, fecha_decision = @ref, nota_decision = @motivo
            WHERE id_solicitud_cancelacion = @id_solicitud;
            SET @estado_nuevo = 'rejected';
        END
        ELSE
        BEGIN
            -- Pago en linea verificado de la linea de captura de la cita (una cita gratuita ya no llega aqui) xd
            SELECT @id_pago = pg.id_pago_en_linea, @pagado = pg.monto
            FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
            WHERE lc.id_cita = @id_cita;
            IF @id_pago IS NOT NULL SET @derecho = @pagado;

            UPDATE dbo.solicitud_cancelacion
            SET estado = 'approved', id_cuenta_decide = @cuenta, fecha_decision = @ref, nota_decision = @motivo
            WHERE id_solicitud_cancelacion = @id_solicitud;

            -- La cita pasa de 2 a 5: con eso queda libre el horario del doctor, del consultorio y del paciente (RN-03) xd
            UPDATE dbo.cita
            SET id_estado_cita = 5, fecha_cancelacion = @ref, id_cuenta_cancelacion = @cuenta,
                motivo_cancelacion = @motivo_cita, derecho_reembolso = @derecho
            WHERE id_cita = @id_cita;

            -- Bitacora en la misma transaccion; el monto reembolsado se guarda aunque sea cero (RN-17) xd
            INSERT INTO dbo.bitacora_estado_cita
                (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                 id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
            VALUES
                (@id_cita, @folio, @ref, 2, 5, @inicio, @id_esp, @precio, @politica, @derecho, 'receptionist', @cuenta, @motivo_cita);

            -- Unico lugar de creacion de reembolsos: usp_crear_reembolso, al 100 % del pago verificado xd
            IF @id_pago IS NOT NULL AND @derecho > 0
            BEGIN
                EXEC dbo.usp_crear_reembolso
                    @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = 100.00, @origen = 'doctor_cancellation',
                    @id_caso = NULL, @tipo_creador = 'account', @id_cuenta_creador = @cuenta, @ref = @ref;
                SET @estado_reembolso = 'processing';
            END;
            SET @estado_nuevo = 'approved';
        END;

        SELECT @nombre_estado = ec.nombre FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
        SELECT @id_solicitud AS requestId,
               @estado_nuevo AS [state],
               @folio AS folio,
               @nombre_estado AS appointmentStatus,
               @derecho AS refundAmount,
               @estado_reembolso AS refundState;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada de recepcion: resuelve a la recepcionista activa por su identificador institucional xd
-- Actor provisional de la demostracion hasta que exista el inicio de sesion (D-87; config.demoActors.receptionist) xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_solicitud_cancelacion
    @id_solicitud int,
    @decision varchar(10),
    @motivo nvarchar(4000) = NULL,
    @identificador_recepcion varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    -- Nulo es dato faltante (51009); un identificador bien formado pero desconocido, inactivo o de otro rol es una
    -- configuracion erronea del actor de la demostracion (D-87), no un dato del cliente: 51016, que el servidor registra como error interno xd
    IF @identificador_recepcion IS NULL THROW 51009, N'Falta el identificador de la recepcionista.', 1;
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    EXEC dbo.usp_resolver_solicitud_cancelacion_con_referencia
        @id_solicitud = @id_solicitud, @decision = @decision, @motivo = @motivo, @id_cuenta_recepcion = @cuenta, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Vistas xd
-- ============================================================ xd

-- Solicitudes del doctor (UI-D06); id_doctor sirve para filtrar por la sesion y el resto son los alias de la API. Sin datos de pago,
-- de reembolso ni clinicos. Una fila en estado pending es el marcador "Cancelacion solicitada" de la agenda (UI-D01, UI-D02) xd
-- rejectionReason solo trae el motivo de un rechazo; la nota de una aprobacion no se muestra.
-- isOpen: la solicitud sigue pendiente y la cita sigue pagada, sin receta y antes del inicio; el marcador de la agenda se apoya en ella
-- y no en el estado solo, porque una solicitud pendiente de una cita que el paciente cancelo o que ya empezo no debe seguir mostrandose xd
CREATE OR ALTER VIEW dbo.vw_solicitudes_cancelacion_doctor
AS
SELECT s.id_doctor_solicita AS id_doctor,
       s.id_solicitud_cancelacion AS requestId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       c.fecha_inicio AS startAt,
       s.motivo AS reason,
       s.estado AS [state],
       s.fecha_solicitud AS requestedAt,
       s.fecha_decision AS decidedAt,
       -- Quien decidio (MED-18): nombre e identificador REC de la cuenta de recepcion; nulos mientras la solicitud esta pendiente xd
       er.nombre + N' ' + er.apellido_paterno + ISNULL(N' ' + er.apellido_materno, N'') AS decidedBy,
       cr.identificador_institucional AS decidedByIdentifier,
       CASE WHEN s.estado = 'rejected' THEN s.nota_decision END AS rejectionReason,
       CAST(CASE WHEN s.estado = 'pending' AND c.id_estado_cita = 2 AND SYSUTCDATETIME() < c.fecha_inicio
                    AND NOT EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = c.id_cita) THEN 1 ELSE 0 END AS bit) AS isOpen,
       cu.identificador_institucional AS identificador_doctor -- el servidor filtra por el actor configurado, pues la cuenta de la aplicacion no lee tablas xd
FROM dbo.solicitud_cancelacion AS s
JOIN dbo.cita AS c ON c.id_cita = s.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.empleado AS ed ON ed.id_empleado = s.id_doctor_solicita
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = ed.id_cuenta_usuario
LEFT JOIN dbo.empleado AS er ON er.id_cuenta_usuario = s.id_cuenta_decide
LEFT JOIN dbo.cuenta_usuario AS cr ON cr.id_cuenta_usuario = s.id_cuenta_decide;
GO

-- Solicitudes para recepcion (UI-R05): pendientes y decididas, sin datos clinicos, de pago ni de reembolso.
-- canDecide: pendiente, cita aun pagada (estado 2), sin receta y reloj antes del inicio. En una cita gratuita (D-80) solo se puede rechazar: aprobarla da 51023 (lectura de P-34) xd
CREATE OR ALTER VIEW dbo.vw_solicitudes_cancelacion_recepcion
AS
SELECT s.id_solicitud_cancelacion AS requestId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       c.fecha_inicio AS startAt,
       s.motivo AS reason,
       s.estado AS [state],
       s.fecha_solicitud AS requestedAt,
       s.fecha_decision AS decidedAt,
       er.nombre + N' ' + er.apellido_paterno + ISNULL(N' ' + er.apellido_materno, N'') AS decidedBy,
       CASE WHEN s.estado = 'rejected' THEN s.nota_decision END AS rejectionReason,
       CAST(CASE WHEN s.estado = 'pending' AND c.id_estado_cita = 2 AND SYSUTCDATETIME() < c.fecha_inicio
                    AND NOT EXISTS (SELECT 1 FROM dbo.receta AS rc WHERE rc.id_cita = c.id_cita) THEN 1 ELSE 0 END AS bit) AS canDecide
FROM dbo.solicitud_cancelacion AS s
JOIN dbo.cita AS c ON c.id_cita = s.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
LEFT JOIN dbo.empleado AS er ON er.id_cuenta_usuario = s.id_cuenta_decide;
GO

-- Permisos de la aplicacion para este modulo; van aqui y no en 006_permisos.sql porque 006 corre antes de 010
-- en el script unico y el GRANT fallaria sobre objetos que todavia no existen. Los procedimientos internos
-- (con referencia de tiempo) no se conceden xd
GRANT EXECUTE ON OBJECT::dbo.usp_solicitar_cancelacion_doctor TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_resolver_solicitud_cancelacion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_solicitudes_cancelacion_doctor TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_solicitudes_cancelacion_recepcion TO rol_portal_paciente;
GO

-- ===== Origen: 011_catalogos_admin.sql ===== xd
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

-- ===== Origen: 012_ventas_caja.sql ===== xd
/*
  012_ventas_caja.sql xd
  Venta de medicamentos en caja y verificacion de receta (SPEC-015, modulo M7): la verificacion pasa de las lineas de venta a una fila por venta,
  folio de recibo con formato, token de cobro idempotente, disparadores de solo insercion, vistas del cajero y cobro atomico de la venta xd
  Se puede volver a correr: cada cambio de esquema tiene su guarda y lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos: 51028 el total a los precios actuales difiere del total que mostro la pantalla, 51030 existencias insuficientes,
  51031 verificacion de receta faltante, sin confirmar, incompleta o mal formada, 51032 la receta del hospital no existe o no esta emitida,
  51033 el medicamento no existe o esta inactivo, 51034 el token de cobro ya se uso en otra venta, 51035 venta no encontrada (la responde la ruta del
  recibo; ningun procedimiento de esta migracion la lanza), 51037 la cuenta del cajero de la demostracion no esta disponible (D-87),
  51038 el comprador no existe, 51039 registro inmutable (actualizar o borrar un movimiento, una linea, una verificacion o una venta finalizada).
  51029 queda sin usar y 51036 reservado para la solicitud de anulacion (SPEC-016); 51007, 51009 y 51010 se reusan con su significado registrado xd
  Errores internos que no llegan a la aplicacion: 50004 el folio de un recibo existente no cumple el formato, 50005 las lineas verificadas de una venta
  se contradicen, 50006 la secuencia de folios paso de 999999 xd
  Reglas: RN-16, RN-17, RN-21, RN-22, RN-31, RN-33 (precio congelado), RN-34, RN-55, RN-60 y RN-61 (receta por fraccion; ventas e inventario solo
  de insercion), RN-66, D-04, D-24 (dinero con dos decimales; la existencia solo cambia por movimientos), D-38 (cobro simulado y atomico), D-39,
  D-41, D-45, D-49 (verificacion academica, no una afirmacion legal), D-51 (la aplicacion solo ejecuta procedimientos y lee vistas),
  D-56, D-70, D-83, D-86 y D-87 (el cajero de la demostracion es CAJ-00001, indicado por identificador institucional) xd
  Orden de candados de todo el modulo: L1 candado de aplicacion del token, busqueda del token, L2 los renglones de medicamento en orden de id con
  UPDLOCK y HOLDLOCK, reloj, validaciones y escrituras. Despues de L2 ninguna sentencia recorre venta, linea_venta ni medicamento xd
  Fuera de esta migracion: cobro de compras de servicios (fase 9, SPEC-007), solicitud de anulacion (SPEC-016), resumen del dia (CAJ-17) y reportes de
  incidencias (CAJ-16) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Comprobaciones previas (antes de cualquier cambio de esquema) xd
-- ============================================================ xd

-- P1: dos comprobaciones; THROW termina solo este lote. Los datos de los dos casos son los que detienen la migracion xd
DECLARE @conteo int = 0;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints AS cc WHERE cc.name = N'ck_venta_folio_formato' AND cc.parent_object_id = OBJECT_ID(N'dbo.venta'))
   AND EXISTS (SELECT 1 FROM dbo.venta AS v WHERE v.folio_recibo IS NOT NULL
               AND v.folio_recibo COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]')
    THROW 50004, N'Hay recibos cuyo folio no cumple VTA-AAAA-NNNNNN; corrija los datos antes de crear ck_venta_folio_formato.', 1;
IF COL_LENGTH(N'dbo.linea_venta', N'origen_receta') IS NOT NULL
BEGIN
    -- Las columnas viejas solo se nombran en SQL dinamico: el lote compila aunque ya no existan xd
    EXEC sys.sp_executesql
        N'SELECT @c = (SELECT COUNT(*) FROM (SELECT lv.id_venta FROM dbo.linea_venta AS lv WHERE lv.origen_receta IS NOT NULL GROUP BY lv.id_venta
                       HAVING COUNT(DISTINCT CONCAT(lv.origen_receta, N'':'', ISNULL(lv.id_receta, 0))) > 1) AS a)
                    + (SELECT COUNT(DISTINCT lv.id_venta) FROM dbo.linea_venta AS lv JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
                       WHERE m.es_antibiotico = 1 AND lv.accion_documento IS NULL
                         AND EXISTS (SELECT 1 FROM dbo.linea_venta AS v2 WHERE v2.id_venta = lv.id_venta AND v2.origen_receta IS NOT NULL));',
        N'@c int OUTPUT', @c = @conteo OUTPUT;
    IF @conteo > 0
        THROW 50005, N'Hay ventas cuyas lineas verificadas se contradicen (dos origenes o recetas, o un antibiotico sin accion sobre el documento); corrija los datos antes de migrar.', 1;
END;
GO

-- P2: repite las dos comprobaciones y, si alguna falla, apaga la ejecucion: los lotes siguientes solo se compilan y ningun cambio de esquema ocurre.
-- Nunca se enciende SET NOEXEC OFF aqui: desharia la guarda de 001 dentro de hospital_completo.sql. Tras una detencion la sesion sigue con NOEXEC
-- encendido hasta que quien prueba lo apague o corra 000 xd
DECLARE @conteo2 int = 0, @detener bit = 0;
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints AS cc WHERE cc.name = N'ck_venta_folio_formato' AND cc.parent_object_id = OBJECT_ID(N'dbo.venta'))
   AND EXISTS (SELECT 1 FROM dbo.venta AS v WHERE v.folio_recibo IS NOT NULL
               AND v.folio_recibo COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]')
    SET @detener = 1;
IF COL_LENGTH(N'dbo.linea_venta', N'origen_receta') IS NOT NULL
BEGIN
    EXEC sys.sp_executesql
        N'SELECT @c = (SELECT COUNT(*) FROM (SELECT lv.id_venta FROM dbo.linea_venta AS lv WHERE lv.origen_receta IS NOT NULL GROUP BY lv.id_venta
                       HAVING COUNT(DISTINCT CONCAT(lv.origen_receta, N'':'', ISNULL(lv.id_receta, 0))) > 1) AS a)
                    + (SELECT COUNT(DISTINCT lv.id_venta) FROM dbo.linea_venta AS lv JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
                       WHERE m.es_antibiotico = 1 AND lv.accion_documento IS NULL
                         AND EXISTS (SELECT 1 FROM dbo.linea_venta AS v2 WHERE v2.id_venta = lv.id_venta AND v2.origen_receta IS NOT NULL));',
        N'@c int OUTPUT', @c = @conteo2 OUTPUT;
    IF @conteo2 > 0 SET @detener = 1;
END;
IF @detener = 1
BEGIN
    PRINT N'012 se detiene antes de cualquier cambio de esquema: corrija los datos que reporto el lote anterior. xd';
    SET NOEXEC ON;
END;
GO

-- ============================================================ xd
-- 1a. Verificacion de receta por venta xd
-- ============================================================ xd

-- Una fila por venta que lleva verificacion de receta (RN-60, D-49); no guarda prescriptor, cedula ni fecha de la receta xd
-- Regla fuera del CHECK, existencia: la fila existe cuando alguna linea pide receta (fracciones I a IV) y puede existir sin ello; la regla entre
-- tablas la aplica usp_cobrar_venta_con_referencia xd
-- Regla fuera del CHECK, campos de antibiotico: los tres presentes exactamente cuando alguna linea de la venta es un antibiotico (fraccion IV); el CHECK
-- solo exige que los tres vayan juntos y la regla entre tablas la aplica el procedimiento de cobro xd
IF OBJECT_ID(N'dbo.verificacion_receta_venta', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.verificacion_receta_venta
    (
        id_venta int NOT NULL,
        origen_receta varchar(10) NOT NULL,
        id_receta int NULL,
        id_cuenta_verifica int NOT NULL,
        fecha_verificacion datetime2(3) NOT NULL CONSTRAINT df_verificacion_receta_venta_fecha_verificacion DEFAULT SYSUTCDATETIME(),
        registro_antibiotico_anotado bit NULL,
        vigencia_y_saldo_confirmados bit NULL,
        accion_documento varchar(16) NULL,
        CONSTRAINT pk_verificacion_receta_venta PRIMARY KEY (id_venta),
        CONSTRAINT fk_verificacion_receta_venta_id_venta FOREIGN KEY (id_venta) REFERENCES dbo.venta (id_venta),
        CONSTRAINT fk_verificacion_receta_venta_id_receta FOREIGN KEY (id_receta) REFERENCES dbo.receta (id_receta),
        CONSTRAINT fk_verificacion_receta_venta_id_cuenta_verifica FOREIGN KEY (id_cuenta_verifica) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
        CONSTRAINT ck_verificacion_receta_venta_origen_valido CHECK (origen_receta IN ('hospital', 'external')),
        CONSTRAINT ck_verificacion_receta_venta_receta_si_hospital CHECK ((origen_receta = 'hospital' AND id_receta IS NOT NULL) OR (origen_receta <> 'hospital' AND id_receta IS NULL)),
        CONSTRAINT ck_verificacion_receta_venta_registro_marcado CHECK (registro_antibiotico_anotado IS NULL OR registro_antibiotico_anotado = 1),
        CONSTRAINT ck_verificacion_receta_venta_vigencia_marcada CHECK (vigencia_y_saldo_confirmados IS NULL OR vigencia_y_saldo_confirmados = 1),
        CONSTRAINT ck_verificacion_receta_venta_accion_valida CHECK (accion_documento IS NULL OR accion_documento IN ('stamped_returned', 'retained')),
        CONSTRAINT ck_verificacion_receta_venta_antibiotico_completo CHECK (
            (registro_antibiotico_anotado IS NULL AND vigencia_y_saldo_confirmados IS NULL AND accion_documento IS NULL)
            OR (registro_antibiotico_anotado IS NOT NULL AND vigencia_y_saldo_confirmados IS NOT NULL AND accion_documento IS NOT NULL))
    );
END;
GO

-- ============================================================ xd
-- 1b. Migracion de la verificacion guardada en las lineas xd
-- ============================================================ xd

-- Un solo lote y una sola transaccion, solo si las columnas viejas existen; toda sentencia que nombra una columna vieja corre por SQL dinamico para que
-- el lote compile cuando ya no existan. Con los datos de 007 quedan cinco filas (las ventas de Losartan, Metformina con Paracetamol, Amoxicilina,
-- Omeprazol con Acido acetilsalicilico y Salbutamol), todas externas, y solo la de Amoxicilina conserva retained y las dos marcas xd
SET XACT_ABORT ON;
IF COL_LENGTH(N'dbo.linea_venta', N'origen_receta') IS NOT NULL
BEGIN
    BEGIN TRANSACTION;
    DECLARE @conf int = 0, @sql nvarchar(max) = N'';
    -- Segunda guarda del conflicto: la comprobacion previa ya detuvo la migracion antes de cualquier cambio si los datos eran contradictorios xd
    EXEC sys.sp_executesql
        N'SELECT @c = (SELECT COUNT(*) FROM (SELECT lv.id_venta FROM dbo.linea_venta AS lv WHERE lv.origen_receta IS NOT NULL GROUP BY lv.id_venta
                       HAVING COUNT(DISTINCT CONCAT(lv.origen_receta, N'':'', ISNULL(lv.id_receta, 0))) > 1) AS a)
                    + (SELECT COUNT(DISTINCT lv.id_venta) FROM dbo.linea_venta AS lv JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
                       WHERE m.es_antibiotico = 1 AND lv.accion_documento IS NULL
                         AND EXISTS (SELECT 1 FROM dbo.linea_venta AS v2 WHERE v2.id_venta = lv.id_venta AND v2.origen_receta IS NOT NULL));',
        N'@c int OUTPUT', @c = @conf OUTPUT;
    IF @conf > 0
        THROW 50005, N'Hay ventas cuyas lineas verificadas se contradicen; no se migra.', 1;

    -- Una fila por venta con al menos una linea verificada, sin repetir las que ya la tienen xd
    EXEC (N'
    INSERT INTO dbo.verificacion_receta_venta
        (id_venta, origen_receta, id_receta, id_cuenta_verifica, fecha_verificacion, registro_antibiotico_anotado, vigencia_y_saldo_confirmados, accion_documento)
    SELECT g.id_venta, g.origen_receta, g.id_receta,
           (SELECT TOP (1) l.id_cuenta_verifica_receta FROM dbo.linea_venta AS l WHERE l.id_venta = g.id_venta AND l.origen_receta IS NOT NULL ORDER BY l.numero_linea),
           g.fecha_verificacion,
           CASE WHEN a.id_venta IS NOT NULL THEN CAST(1 AS bit) END,
           CASE WHEN a.id_venta IS NOT NULL THEN CAST(1 AS bit) END,
           CASE WHEN a.id_venta IS NOT NULL THEN CASE a.accion_documento WHEN ''retained'' THEN ''retained'' ELSE ''stamped_returned'' END END
    FROM (SELECT lv.id_venta, MIN(lv.origen_receta) AS origen_receta, MAX(lv.id_receta) AS id_receta, MIN(lv.fecha_verificacion_receta) AS fecha_verificacion
          FROM dbo.linea_venta AS lv WHERE lv.origen_receta IS NOT NULL GROUP BY lv.id_venta) AS g
    OUTER APPLY (SELECT TOP (1) l.id_venta, l.accion_documento
                 FROM dbo.linea_venta AS l JOIN dbo.medicamento AS m ON m.id_medicamento = l.id_medicamento
                 WHERE l.id_venta = g.id_venta AND m.es_antibiotico = 1 ORDER BY l.numero_linea) AS a
    WHERE NOT EXISTS (SELECT 1 FROM dbo.verificacion_receta_venta AS x WHERE x.id_venta = g.id_venta);');

    -- Se quitan las restricciones de linea_venta que nombran una columna que se va: CHECK por el texto de su definicion y llaves foraneas por sus columnas xd
    DECLARE @viejas TABLE (c sysname NOT NULL PRIMARY KEY);
    INSERT INTO @viejas (c) VALUES (N'origen_receta'), (N'id_receta'), (N'nombre_prescriptor'), (N'cedula_prescriptor'), (N'fecha_prescripcion'),
                                   (N'accion_documento'), (N'id_cuenta_verifica_receta'), (N'fecha_verificacion_receta');
    SELECT @sql += N'ALTER TABLE dbo.linea_venta DROP CONSTRAINT ' + QUOTENAME(cc.name) + N';'
    FROM sys.check_constraints AS cc
    WHERE cc.parent_object_id = OBJECT_ID(N'dbo.linea_venta')
      AND EXISTS (SELECT 1 FROM @viejas AS v WHERE CHARINDEX(N'[' + v.c + N']', cc.definition) > 0);
    SELECT @sql += N'ALTER TABLE dbo.linea_venta DROP CONSTRAINT ' + QUOTENAME(fk.name) + N';'
    FROM sys.foreign_keys AS fk
    WHERE fk.parent_object_id = OBJECT_ID(N'dbo.linea_venta')
      AND EXISTS (SELECT 1 FROM sys.foreign_key_columns AS fkc
                  JOIN sys.columns AS col ON col.object_id = fkc.parent_object_id AND col.column_id = fkc.parent_column_id
                  JOIN @viejas AS v ON v.c = col.name
                  WHERE fkc.constraint_object_id = fk.object_id);
    IF @sql <> N'' EXEC (@sql);

    -- fn_total_venta esta ligada a linea_venta con SCHEMABINDING pero solo usa cantidad y precio_unitario, asi que quitar estas columnas se permite xd
    EXEC (N'ALTER TABLE dbo.linea_venta DROP COLUMN origen_receta, id_receta, nombre_prescriptor, cedula_prescriptor, fecha_prescripcion,
                                                    accion_documento, id_cuenta_verifica_receta, fecha_verificacion_receta;');
    COMMIT TRANSACTION;
END;
GO

-- ============================================================ xd
-- 1c. Token de cobro de la venta xd
-- ============================================================ xd

-- Regla fuera del CHECK, token_cobro: lo manda el navegador por intento de cobro y hace idempotente el cobro; las ventas de la semilla lo dejan nulo xd
-- Intercalacion binaria: la unicidad y la busqueda distinguen mayusculas igual que el candado de aplicacion (sp_getapplock), revision de Codex de la PR 8 xd
IF COL_LENGTH(N'dbo.venta', N'token_cobro') IS NULL
    ALTER TABLE dbo.venta ADD token_cobro varchar(40) COLLATE Latin1_General_BIN2 NULL;
GO
-- Una corrida anterior pudo crear la columna con la intercalacion de la base: se convierte sin perder datos (el indice se vuelve a crear abajo) xd
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.venta') AND name = N'token_cobro' AND collation_name <> N'Latin1_General_BIN2')
BEGIN
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_venta_token_cobro' AND object_id = OBJECT_ID(N'dbo.venta'))
        DROP INDEX uq_venta_token_cobro ON dbo.venta;
    ALTER TABLE dbo.venta ALTER COLUMN token_cobro varchar(40) COLLATE Latin1_General_BIN2 NULL;
END;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_venta_token_cobro' AND object_id = OBJECT_ID(N'dbo.venta'))
    -- Por SQL dinamico: tras una detencion previa la columna no existe y el lote solo se compila xd
    EXEC (N'CREATE UNIQUE NONCLUSTERED INDEX uq_venta_token_cobro ON dbo.venta (token_cobro) WHERE token_cobro IS NOT NULL;');
GO

-- ============================================================ xd
-- 1d. Formato del folio del recibo (CAJ-11) xd
-- ============================================================ xd

-- Segunda guarda: la comprobacion previa ya detuvo la migracion con datos fuera de formato; aqui no se cambia ni se borra ninguna fila xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints AS cc WHERE cc.name = N'ck_venta_folio_formato' AND cc.parent_object_id = OBJECT_ID(N'dbo.venta'))
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.venta AS v WHERE v.folio_recibo IS NOT NULL
               AND v.folio_recibo COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]')
        THROW 50004, N'Hay recibos cuyo folio no cumple VTA-AAAA-NNNNNN; corrija los datos antes de crear ck_venta_folio_formato.', 1;
    ALTER TABLE dbo.venta WITH CHECK ADD CONSTRAINT ck_venta_folio_formato
        CHECK (folio_recibo IS NULL OR folio_recibo COLLATE Latin1_General_BIN2 LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]');
END;
GO

-- ============================================================ xd
-- 1e. Disparadores de solo insercion (RN-17, RN-61, D-38) xd
-- ============================================================ xd

-- Rechazan toda actualizacion o borrado para cualquier identidad, incluido el dueno de la base; no se apagan ni se esquivan xd
CREATE OR ALTER TRIGGER dbo.trg_movimiento_inventario_solo_insercion ON dbo.movimiento_inventario INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51039, N'Los movimientos de inventario no se actualizan ni se borran.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_linea_venta_solo_insercion ON dbo.linea_venta INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51039, N'Las lineas de venta no se actualizan ni se borran.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_verificacion_receta_venta_solo_insercion ON dbo.verificacion_receta_venta INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    THROW 51039, N'La verificacion de receta de una venta no se actualiza ni se borra.', 1;
END;
GO

-- Una venta finalizada no cambia ni se borra; los borradores de la semilla siguen siendo editables xd
CREATE OR ALTER TRIGGER dbo.trg_venta_finalizada_inmutable ON dbo.venta AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted WHERE estado = 'finalized')
        THROW 51039, N'Una venta finalizada no se actualiza ni se borra.', 1;
END;
GO

-- ============================================================ xd
-- 1f. Ayudantes internos (no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Cuenta del cajero activo con ese identificador institucional; nulo si no existe, esta inactiva o es de otro rol xd
CREATE OR ALTER FUNCTION dbo.fn_cuenta_cajero (@identificador varchar(20))
RETURNS int
AS
BEGIN
    DECLARE @cuenta int;
    SELECT @cuenta = cu.id_cuenta_usuario
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    WHERE cu.identificador_institucional = @identificador AND cu.activo = 1 AND r.codigo = 'cashier';
    RETURN @cuenta;
END;
GO

-- Sin identificador es dato faltante; si no es un cajero activo se rechaza antes de leer o escribir (D-87) xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_cajero
    @identificador varchar(20),
    @cuenta int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador IS NULL THROW 51009, N'Falta el identificador del cajero.', 1;
    SET @cuenta = dbo.fn_cuenta_cajero(@identificador);
    IF @cuenta IS NULL THROW 51037, N'La cuenta del cajero de la demostración no está disponible.', 1;
END;
GO

-- ============================================================ xd
-- 1g. Vistas del cajero xd
-- ============================================================ xd

-- UI-K06: medicamentos activos con su existencia, solo lectura xd
CREATE OR ALTER VIEW dbo.vw_existencias_caja
AS
SELECT m.id_medicamento AS medicationId, m.nombre AS name, m.presentacion AS presentation, m.unidad_venta AS saleUnit,
       m.clase_dispensacion AS fraction, m.requiere_receta AS prescriptionRequired, m.es_antibiotico AS antibiotic,
       m.precio_unitario AS unitPrice, m.existencia AS stock
FROM dbo.medicamento AS m
WHERE m.activo = 1;
GO

-- CAJ-09: busqueda de paciente, solo identificador, nombre completo y correo de acceso; ningun dato clinico xd
CREATE OR ALTER VIEW dbo.vw_busqueda_paciente_caja
AS
SELECT p.id_paciente AS patientId,
       CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS fullName,
       cu.correo_acceso AS email
FROM dbo.paciente AS p
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario
WHERE p.activo = 1;
GO

-- UI-K03, UI-K04: recibos de ventas finalizadas (incluye las ventas de servicios de la semilla); el estado sale de la ultima solicitud de anulacion xd
CREATE OR ALTER VIEW dbo.vw_recibos_caja
AS
SELECT v.id_venta AS saleId, v.folio_recibo AS folio, v.fecha_finalizacion AS soldAt, cj.identificador_institucional AS cashierId,
       CASE WHEN v.id_paciente IS NOT NULL
            THEN CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END)
            WHEN v.id_cliente_sin_cuenta IS NOT NULL
            THEN CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END)
            ELSE v.nombre_cliente END AS buyer,
       CAST(CASE WHEN v.id_paciente IS NOT NULL THEN 'patient' WHEN v.id_cliente_sin_cuenta IS NOT NULL THEN 'walk_in' ELSE 'name' END AS varchar(10)) AS buyerKind,
       vr.origen_receta AS prescriptionSource, r.folio AS prescriptionFolio, vr.accion_documento AS documentAction,
       (SELECT COUNT(*) FROM dbo.linea_venta AS lv WHERE lv.id_venta = v.id_venta) AS lineCount,
       v.monto_total AS total,
       CASE ult.estado WHEN 'pending' THEN N'Anulación solicitada' WHEN 'approved' THEN N'Anulación aprobada' WHEN 'rejected' THEN N'Anulación rechazada' ELSE N'Cobrada' END AS status
FROM dbo.venta AS v
JOIN dbo.cuenta_usuario AS cj ON cj.id_cuenta_usuario = v.id_cuenta_cajero
LEFT JOIN dbo.paciente AS p ON p.id_paciente = v.id_paciente
LEFT JOIN dbo.cliente_sin_cuenta AS c ON c.id_cliente_sin_cuenta = v.id_cliente_sin_cuenta
LEFT JOIN dbo.verificacion_receta_venta AS vr ON vr.id_venta = v.id_venta
LEFT JOIN dbo.receta AS r ON r.id_receta = vr.id_receta
OUTER APPLY (SELECT TOP (1) s.estado FROM dbo.solicitud_anulacion_venta AS s WHERE s.id_venta = v.id_venta
             ORDER BY s.fecha_solicitud DESC, s.id_solicitud_anulacion_venta DESC) AS ult
WHERE v.estado = 'finalized';
GO

-- UI-K04: lineas de los recibos con el precio congelado de cada linea xd
CREATE OR ALTER VIEW dbo.vw_lineas_recibo_caja
AS
SELECT v.id_venta AS saleId, v.folio_recibo AS folio, lv.numero_linea AS lineNumber,
       CAST(CASE WHEN lv.id_medicamento IS NOT NULL THEN 'medication' ELSE 'service' END AS varchar(10)) AS itemKind,
       ISNULL(lv.id_medicamento, lv.id_servicio) AS itemId,
       ISNULL(m.nombre, s.nombre) AS itemName,
       m.presentacion AS presentation,
       m.unidad_venta AS saleUnit,
       lv.cantidad AS quantity, lv.precio_unitario AS unitPrice,
       CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)) AS lineTotal
FROM dbo.linea_venta AS lv
JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
LEFT JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
LEFT JOIN dbo.servicio AS s ON s.id_servicio = lv.id_servicio;
GO

-- CA-14: la existencia en cache debe ser la suma de los movimientos; la diferencia es cero en todo medicamento. No se concede a la aplicacion xd
CREATE OR ALTER VIEW dbo.vw_conciliacion_inventario
AS
SELECT m.id_medicamento AS medicationId, m.nombre AS name, m.existencia AS stock,
       ISNULL(mv.suma, 0) AS movementSum, m.existencia - ISNULL(mv.suma, 0) AS difference
FROM dbo.medicamento AS m
LEFT JOIN (SELECT id_medicamento, SUM(CAST(cantidad AS bigint)) AS suma FROM dbo.movimiento_inventario GROUP BY id_medicamento) AS mv
       ON mv.id_medicamento = m.id_medicamento;
GO

-- ============================================================ xd
-- 1h. Procedimientos xd
-- ============================================================ xd

-- UI-K01: busca una receta emitida por folio y devuelve solo folio, numero de linea y nombre del medicamento (RN-31); un folio inexistente no da filas xd
CREATE OR ALTER PROCEDURE dbo.usp_buscar_receta_caja
    @identificador_cajero varchar(20),
    @folio varchar(8000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_cajero @identificador = @identificador_cajero, @cuenta = @cuenta OUTPUT;
    SET @folio = dbo.fn_texto_limpio(@folio);
    IF @folio IS NULL OR @folio = '' THROW 51009, N'Falta el folio de la receta.', 1;
    IF LEN(@folio) > 20 THROW 51009, N'El folio de la receta admite hasta 20 caracteres.', 1;
    SELECT r.folio AS folio, pr.numero_linea AS lineNumber, pr.texto_medicamento AS medicationName
    FROM dbo.receta AS r
    LEFT JOIN dbo.partida_receta AS pr ON pr.id_receta = r.id_receta
    WHERE r.folio = @folio AND r.estado = 'issued'
    ORDER BY pr.numero_linea;
END;
GO

-- Cobro atomico e idempotente de una venta de medicamentos. Interno: recibe la cuenta ya resuelta y la referencia de tiempo para poder probarlo; no se
-- concede a la aplicacion. El orden de candados y la regla "ninguna lectura de venta, linea_venta ni medicamento despues de L2" estan en el encabezado xd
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
    -- Lineas crudas del JSON, pares ya convertidos y lineas del cobro por medicamento (el ordinal conserva el orden del arreglo) xd
    DECLARE @crudo TABLE (ordinal int NOT NULL, llave nvarchar(100) COLLATE Latin1_General_BIN2 NOT NULL, tipo int NOT NULL, largo int NOT NULL, valor nvarchar(20) NULL);
    DECLARE @pares TABLE (ordinal int NOT NULL PRIMARY KEY, id_medicamento int NOT NULL, cantidad int NOT NULL);
    DECLARE @lin TABLE (id_medicamento int NOT NULL PRIMARY KEY, ordinal int NOT NULL, cantidad int NOT NULL, nombre nvarchar(120) NULL,
                        precio_unitario decimal(12,2) NULL, existencia int NULL, requiere_receta bit NULL, es_antibiotico bit NULL);
    DECLARE @nuevas TABLE (id_linea_venta int NOT NULL, id_medicamento int NOT NULL, cantidad int NOT NULL);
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
        -- Cada objeto lleva exactamente las llaves idMedicamento y cantidad, una vez cada una; cualquier otra llave (un servicio, una consulta) se rechaza xd
        IF (SELECT COUNT(*) FROM (SELECT ordinal FROM @crudo GROUP BY ordinal
                                  HAVING COUNT(*) = 2 AND SUM(CASE WHEN llave = N'idMedicamento' THEN 1 ELSE 0 END) = 1
                                     AND SUM(CASE WHEN llave = N'cantidad' THEN 1 ELSE 0 END) = 1) AS ok) <> @n
            THROW 51009, N'Cada línea lleva solo idMedicamento y cantidad.', 1;
        IF EXISTS (SELECT 1 FROM @crudo WHERE tipo <> 2 OR largo = 0 OR largo > 10 OR valor COLLATE Latin1_General_BIN2 LIKE N'%[^0-9]%' OR TRY_CONVERT(int, valor) IS NULL)
            THROW 51009, N'El medicamento y la cantidad deben ser números enteros.', 1;
        INSERT INTO @pares (ordinal, id_medicamento, cantidad)
        SELECT a.ordinal, TRY_CONVERT(int, a.valor), TRY_CONVERT(int, b.valor)
        FROM @crudo AS a JOIN @crudo AS b ON b.ordinal = a.ordinal AND b.llave = N'cantidad'
        WHERE a.llave = N'idMedicamento';
        IF EXISTS (SELECT 1 FROM @pares WHERE id_medicamento < 1 OR cantidad < 1) THROW 51009, N'El medicamento y la cantidad deben ser enteros positivos.', 1;
        IF EXISTS (SELECT 1 FROM @pares GROUP BY id_medicamento HAVING COUNT(*) > 1) THROW 51009, N'Un medicamento no puede repetirse en la venta.', 1;
        INSERT INTO @lin (id_medicamento, ordinal, cantidad) SELECT id_medicamento, ordinal, cantidad FROM @pares;

        SET @receta_confirmada = ISNULL(@receta_confirmada, 0);
        SET @folio_receta = NULLIF(dbo.fn_texto_limpio(@folio_receta), N'');
        IF LEN(@folio_receta) > 20 THROW 51009, N'El folio de la receta admite hasta 20 caracteres.', 1;
        IF @origen_receta IS NOT NULL AND @origen_receta COLLATE Latin1_General_BIN2 NOT IN ('hospital', 'external') THROW 51031, N'El origen de la receta no es válido.', 1;
        IF @origen_receta = 'hospital' AND @folio_receta IS NULL THROW 51031, N'Falta el folio de la receta del hospital.', 1;
        IF @origen_receta = 'external' AND @folio_receta IS NOT NULL THROW 51031, N'Una receta externa no lleva folio del hospital.', 1;
        -- Parametros anchos y comparacion binaria: un valor mas largo o con otras mayusculas no se trunca ni se acepta (revision de Codex de la PR 8) xd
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

        -- ---- Paso 5: el token ya cobrado devuelve el recibo original o se rechaza si la venta es otra ---- xd
        SELECT @id_venta = v.id_venta FROM dbo.venta AS v WHERE v.token_cobro = @token_cobro AND v.token_cobro IS NOT NULL;
        IF @id_venta IS NOT NULL
        BEGIN
            SELECT @mismo = CASE WHEN v.id_cuenta_cajero = @id_cuenta_cajero
                                  AND ISNULL(v.id_paciente, -1) = ISNULL(@id_paciente, -1)
                                  AND ISNULL(v.id_cliente_sin_cuenta, -1) = ISNULL(@id_cliente_sin_cuenta, -1)
                                  AND ISNULL(v.nombre_cliente COLLATE Latin1_General_BIN2, N'') = ISNULL(@nombre_cliente COLLATE Latin1_General_BIN2, N'')
                                 THEN 1 ELSE 0 END
            FROM dbo.venta AS v WHERE v.id_venta = @id_venta;
            IF @mismo = 1 AND (EXISTS (SELECT lv.id_medicamento, lv.cantidad FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta
                                       EXCEPT SELECT l.id_medicamento, l.cantidad FROM @lin AS l)
                               OR EXISTS (SELECT l.id_medicamento, l.cantidad FROM @lin AS l
                                          EXCEPT SELECT lv.id_medicamento, lv.cantidad FROM dbo.linea_venta AS lv WHERE lv.id_venta = @id_venta))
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

        -- ---- Paso 11: existencias, total y total mostrado, todo antes de escribir ---- xd
        IF EXISTS (SELECT 1 FROM @lin WHERE cantidad > existencia) THROW 51030, N'Existencias insuficientes para una de las líneas.', 1;
        SELECT @total = SUM(CAST(cantidad AS decimal(38,2)) * precio_unitario) FROM @lin;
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

        INSERT INTO dbo.linea_venta (id_venta, numero_linea, id_medicamento, id_servicio, id_solicitud_servicio, cantidad, precio_unitario)
        OUTPUT inserted.id_linea_venta, inserted.id_medicamento, inserted.cantidad INTO @nuevas (id_linea_venta, id_medicamento, cantidad)
        SELECT @id_venta, ROW_NUMBER() OVER (ORDER BY l.ordinal), l.id_medicamento, NULL, NULL, l.cantidad, l.precio_unitario FROM @lin AS l;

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

-- Cobro de una venta de medicamentos (UI-K01, UI-K03): resuelve el cajero por su identificador institucional (D-87) y llama al procedimiento interno xd
CREATE OR ALTER PROCEDURE dbo.usp_cobrar_venta
    @identificador_cajero varchar(20),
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
    @accion_documento varchar(8000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_cajero @identificador = @identificador_cajero, @cuenta = @cuenta OUTPUT;
    EXEC dbo.usp_cobrar_venta_con_referencia
        @id_cuenta_cajero = @cuenta, @token_cobro = @token_cobro, @id_paciente = @id_paciente, @id_cliente_sin_cuenta = @id_cliente_sin_cuenta,
        @nombre_cliente = @nombre_cliente, @lineas = @lineas, @total_esperado = @total_esperado, @origen_receta = @origen_receta,
        @folio_receta = @folio_receta, @receta_confirmada = @receta_confirmada, @registro_antibiotico_anotado = @registro_antibiotico_anotado,
        @vigencia_y_saldo_confirmados = @vigencia_y_saldo_confirmados, @accion_documento = @accion_documento, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- 1i. Permisos (D-51): la aplicacion ejecuta los envoltorios y lee solo las vistas del cajero xd
-- ============================================================ xd

GRANT EXECUTE ON OBJECT::dbo.usp_buscar_receta_caja TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cobrar_venta TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_existencias_caja TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_busqueda_paciente_caja TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_recibos_caja TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_lineas_recibo_caja TO rol_portal_paciente;
-- Cinturon y tirantes: las ventas, sus lineas, sus verificaciones y los movimientos no se cambian ni se borran xd
DENY UPDATE, DELETE ON OBJECT::dbo.venta TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.linea_venta TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.movimiento_inventario TO rol_portal_paciente;
DENY UPDATE, DELETE ON OBJECT::dbo.verificacion_receta_venta TO rol_portal_paciente;
GO

-- ===== Origen: 013_identidad_sesiones.sql ===== xd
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

-- ===== Origen: 014_pagos_en_linea.sql ===== xd
/*
  014_pagos_en_linea.sql xd
  Pago simulado en linea por linea de captura, vencimiento del plazo de pago y pago tardio (SPEC-012, modulo M3) xd
  Se puede volver a correr: el ajuste de esquema es idempotente y todo lo demas se crea con CREATE OR ALTER xd
  Numero del archivo: PROVISIONAL. El diseno de M3 lo propone como 015 porque M2 propone 014_personal_horarios.sql; como M2 no esta construido, aqui
  toma 014 (db_build_script.py rechaza huecos). El integrador lo renumera si M2 se fusiona primero; no depende de ningun objeto de M2 xd
  Depende de 005 (usp_vencer_citas), 009 (usp_crear_reembolso) y 013 (fn_cuenta_puede_ver_paciente); no toca ningun objeto de esos archivos xd
  Errores de negocio nuevos (bloque PROVISIONAL 51110 a 51119; el bloque definitivo lo asigna M0 o el integrador, 51113 a 51119 reservados para M3):
  51110 la misma clave de idempotencia se uso con otro contenido, 51111 la cita no tiene pago pendiente (cita gratuita, sin linea de captura),
  51112 el comprobante solo existe para una cita pagada; se reusan 51009, 51010, 51019 (cita ajena o inexistente), 51079 (el tutor de un paciente de 18
  anos o mas no paga, regla PROVISIONAL, pregunta PD-4 del diseno) y 51082 (la cuenta no puede ver al paciente, de 013). Numero interno nuevo, PROVISIONAL:
  50012, la migracion se detiene antes de agregar las restricciones porque hay eventos que las violan xd
  Reglas: D-04 y D-38 (el pago de consultas es en linea y simulado), D-24 (un pago verificado tras el plazo no reactiva la cita: se concilia y se devuelve
  por el flujo de reembolso en linea; el plazo es inclusivo), D-50 (cada uso del boton deja un evento; una misma clave devuelve el resultado guardado),
  D-51 (la aplicacion solo ejecuta procedimientos), D-67 (el tutor ve lo mismo que el paciente hasta que el mayor de edad tenga cuenta), D-89 (el
  vencimiento tambien se aplica al leer o pagar), RN-06 y RN-17 xd
  PENDIENTE DEL DUENO (no se decide aqui): PD-1 (confirmar el pago tardio de D-24 frente al lienzo P04), PD-2 (disparador del rechazo de demostracion,
  PAC-14: el envoltorio solo envia aprobado), PD-4 (el tutor de un paciente de 18 anos o mas no paga), PD-5 (paciente sin cuenta, P-02 y P-31), PD-6
  (alcance del comprobante, REC-11), PD-7 (paquete PDF, resto de Q-4; el PDF y su ruta no se construyen), PD-9 (un rol de base por perfil, Q-6) xd
  Contrato con el servidor: los procedimientos publicos se llaman FUERA de una transaccion abierta xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Ajuste de esquema (idempotente): restricciones propuestas sobre los eventos del proveedor xd
-- ============================================================ xd

-- Un rechazo no se verifica: solo lo aplicado o devuelto lleva fecha de verificacion. Si hay datos que lo impiden, se detiene sin borrar nada xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_evento_proveedor_pago_rechazo_sin_verificacion' AND parent_object_id = OBJECT_ID(N'dbo.evento_proveedor_pago'))
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE resultado_coincidencia = 'declined' AND fecha_verificacion IS NOT NULL)
        THROW 50012, N'Hay eventos rechazados con fecha de verificacion; revise los datos antes de crear ck_evento_proveedor_pago_rechazo_sin_verificacion.', 1;
    ALTER TABLE dbo.evento_proveedor_pago WITH CHECK ADD CONSTRAINT ck_evento_proveedor_pago_rechazo_sin_verificacion
        CHECK (resultado_coincidencia <> 'declined' OR fecha_verificacion IS NULL);
END;
GO

-- Un evento aplicado (matched) o tardio (late) siempre se verifico xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_evento_proveedor_pago_aplicado_verificado' AND parent_object_id = OBJECT_ID(N'dbo.evento_proveedor_pago'))
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.evento_proveedor_pago WHERE resultado_coincidencia IN ('matched', 'late') AND fecha_verificacion IS NULL)
        THROW 50012, N'Hay eventos aplicados o tardios sin fecha de verificacion; revise los datos antes de crear ck_evento_proveedor_pago_aplicado_verificado.', 1;
    ALTER TABLE dbo.evento_proveedor_pago WITH CHECK ADD CONSTRAINT ck_evento_proveedor_pago_aplicado_verificado
        CHECK (resultado_coincidencia NOT IN ('matched', 'late') OR fecha_verificacion IS NOT NULL);
END;
GO

-- ============================================================ xd
-- Funcion y vista del estado de pago xd
-- ============================================================ xd

-- El estado efectivo es el de 009 (fn_estado_efectivo_cita, D-24, D-89 y D-91: plazo vencido 3, inasistencia 7); 014 ya no define el suyo xd

-- Estado de la cita y de su pago con el estado efectivo (sin escribir). "Pagada" sale de la linea (estado paid), nunca de que exista un pago: un pago tardio
-- deja un pago sobre una linea vencida o cancelada (D-24). No se concede: la lee usp_detalle_pago_cita, que revisa la cuenta (D-51) xd
CREATE OR ALTER VIEW dbo.vw_estado_pago_cita
AS
SELECT c.id_paciente AS id_paciente,
       c.folio AS folio,
       ec.nombre AS appointmentStatus,
       CAST(CASE WHEN l.id_linea_captura IS NULL THEN 'none'
                 WHEN l.estado = 'issued' AND ef.id_estado = 3 THEN 'expired'
                 ELSE l.estado END AS varchar(12)) AS paymentState,
       CASE WHEN ef.id_estado = 1 THEN l.codigo_referencia END AS paymentReference,
       CASE WHEN ef.id_estado = 1 THEN c.fecha_limite_pago END AS paymentDeadline,
       ISNULL(l.monto, c.precio) AS amount,
       ISNULL(l.moneda, 'MXN') AS currency,
       pg.fecha_verificacion AS paidAt,
       CAST(CASE WHEN l.estado = 'paid' THEN 1 ELSE 0 END AS bit) AS receiptAvailable,
       CAST(CASE WHEN l.id_linea_captura IS NULL THEN 1 ELSE 0 END AS bit) AS isFree
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
LEFT JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT p.fecha_verificacion
             FROM dbo.pago_en_linea AS p
             WHERE p.id_linea_captura = l.id_linea_captura AND l.estado = 'paid') AS pg;
GO

-- ============================================================ xd
-- Pago simulado xd
-- ============================================================ xd

-- Pago interno con referencia de tiempo y resultados forzables para las pruebas; no se concede a la aplicacion xd
-- Orden de candados: agenda_citas y luego cita_<id>, como las demas escrituras de cita; el reloj se lee despues de los candados xd
-- Todo resultado de negocio sale como una fila (outcome: matched, declined, duplicate, late, unmatched, untrusted); solo los datos no validos, la
-- autorizacion, la cita y la clave reutilizada son errores, y salen antes de cualquier escritura. unmatched y untrusted solo se alcanzan con
-- los parametros reportados, que el envoltorio nunca envia xd
-- Devuelve exactamente un conjunto de resultados y no usa INSERT ... EXEC por dentro (error 3915) xd
CREATE OR ALTER PROCEDURE dbo.usp_pagar_cita_simulado_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int,
    @clave_idempotencia uniqueidentifier,
    @resultado_simulado varchar(10) = 'approved',
    @fecha_referencia datetime2(3) = NULL,
    @codigo_reportado char(20) = NULL,
    @monto_reportado decimal(12,2) = NULL,
    @moneda_reportada char(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @recurso nvarchar(255), @ref datetime2(3);
    DECLARE @id_cita int, @estado tinyint, @inicio datetime2(3), @limite datetime2(3), @politica smallint, @precio decimal(12,2), @id_esp smallint;
    DECLARE @nacimiento date, @cta_paciente int, @es_menor bit;
    DECLARE @id_linea int, @codigo char(20), @monto decimal(12,2), @moneda char(3), @estado_linea varchar(12);
    DECLARE @clave varchar(100), @txn varchar(60), @carga nvarchar(max), @guid varchar(36);
    DECLARE @id_evento bigint, @ev_resultado varchar(12), @ev_codigo char(20), @ev_monto decimal(12,2), @ev_moneda char(3);
    DECLARE @cod_ev char(20), @monto_ev decimal(12,2), @moneda_ev char(3), @codigo_ajeno bit, @otra_linea int;
    DECLARE @id_pago int, @id_reembolso int, @replayed bit = 0;
    DECLARE @r_estado nvarchar(100), @r_pago varchar(12), @r_pagado datetime2(3), @carga_ev nvarchar(max);
    -- Siempre abre su propia transaccion (anidada si quien llama ya tenia una) y solo deshace si es suya, igual que usp_cancelar_cita_con_referencia xd
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        BEGIN TRANSACTION;

        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        IF @folio IS NULL OR @id_paciente IS NULL OR @id_cuenta_actor IS NULL OR @clave_idempotencia IS NULL
           OR @resultado_simulado IS NULL OR @resultado_simulado NOT IN ('approved', 'declined')
            THROW 51009, N'Faltan datos obligatorios o no son válidos para pagar la cita.', 1;
        -- La cuenta se revisa contra el paciente antes de buscar el folio, para no revelar los folios de un paciente ajeno xd
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
            THROW 51082, N'No tiene acceso a este paciente.', 1;
        -- Una cita ajena o inexistente da el mismo error xd
        SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio AND c.id_paciente = @id_paciente;
        IF @id_cita IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;

        SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;

        -- La referencia se toma despues de los candados, para que la espera no la deje vieja xd
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Regla de edad del pagador (PROVISIONAL, PD-4): fuera de la cuenta propia, solo el tutor de un menor paga xd
        SELECT @nacimiento = p.fecha_nacimiento, @cta_paciente = p.id_cuenta_usuario FROM dbo.paciente AS p WHERE p.id_paciente = @id_paciente;
        SET @es_menor = CASE WHEN dbo.fn_edad_paciente(@nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18 THEN 1 ELSE 0 END;
        IF @es_menor = 0 AND @id_cuenta_actor <> ISNULL(@cta_paciente, 0)
            THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;

        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @limite = c.fecha_limite_pago, @politica = c.id_politica_cancelacion,
               @precio = c.precio, @id_esp = c.id_especialidad
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @id_linea = l.id_linea_captura, @codigo = l.codigo_referencia, @monto = l.monto, @moneda = l.moneda
        FROM dbo.linea_captura AS l WHERE l.id_cita = @id_cita;
        -- Una cita gratuita (seguimiento o reposicion, D-80) no tiene linea de captura xd
        IF @id_linea IS NULL THROW 51111, N'Esta cita no tiene pago pendiente.', 1;

        -- Llave del evento: lleva el codigo de la linea de ESTA cita, asi una llave que manda el cliente nunca devuelve el resultado de otra cita xd
        SET @guid = LOWER(CONVERT(char(36), @clave_idempotencia));
        SET @clave = 'SIM-EVT-' + RTRIM(@codigo) + '-' + @guid;
        SET @cod_ev = ISNULL(@codigo_reportado, @codigo);
        SET @monto_ev = ISNULL(@monto_reportado, @monto);
        SET @moneda_ev = ISNULL(@moneda_reportada, @moneda);

        SELECT @id_evento = e.id_evento_proveedor_pago, @ev_resultado = e.resultado_coincidencia, @ev_codigo = e.codigo_referencia,
               @ev_monto = e.monto, @ev_moneda = e.moneda, @carga_ev = e.carga_cruda
        FROM dbo.evento_proveedor_pago AS e WHERE e.clave_deduplicacion = @clave;

        IF @id_evento IS NOT NULL
        BEGIN
            -- Reproduccion: la misma llave con el mismo contenido devuelve el resultado guardado sin escribir; con otro contenido es un error (RF-07) xd
            IF (CASE WHEN @resultado_simulado = 'declined' THEN 1 ELSE 0 END) <> (CASE WHEN @ev_resultado = 'declined' THEN 1 ELSE 0 END)
               OR @cod_ev <> ISNULL(@ev_codigo, '') OR @monto_ev <> ISNULL(@ev_monto, -1) OR @moneda_ev <> ISNULL(@ev_moneda, '')
                THROW 51110, N'Esta solicitud de pago ya se usó con otros datos.', 1;
            SET @replayed = 1;
            -- El resultado de un intento es estable (SPEC-012/CA-04): se lee de la instantanea guardada con el evento, nunca del estado actual de la cita xd
            SET @r_estado = JSON_VALUE(@carga_ev, '$.respuesta.estadoCita');
            SET @r_pago = JSON_VALUE(@carga_ev, '$.respuesta.estadoPago');
            SET @r_pagado = TRY_CONVERT(datetime2(3), JSON_VALUE(@carga_ev, '$.respuesta.pagadoEn'), 126);
        END
        ELSE
        BEGIN
            -- Vencimiento perezoso (D-89): la cita del paciente con el plazo vencido pasa a 3 antes de decidir xd
            EXEC dbo.usp_vencer_citas @fecha_referencia = @ref, @id_paciente = @id_paciente;
            SELECT @estado = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
            SELECT @estado_linea = l.estado FROM dbo.linea_captura AS l WHERE l.id_linea_captura = @id_linea;

            SET @codigo_ajeno = CASE WHEN @codigo_reportado IS NOT NULL AND @codigo_reportado <> @codigo THEN 1 ELSE 0 END;
            IF @codigo_ajeno = 1
                SELECT @otra_linea = l.id_linea_captura FROM dbo.linea_captura AS l WHERE l.codigo_referencia = @codigo_reportado;

            -- Clasificacion: gana la primera que aplica xd
            SET @ev_resultado = CASE
                WHEN @resultado_simulado = 'declined' THEN 'declined'
                WHEN @codigo_ajeno = 1 AND @otra_linea IS NULL THEN 'unmatched'
                WHEN @codigo_ajeno = 1 THEN 'untrusted'
                WHEN @monto_ev <> @monto OR @moneda_ev <> @moneda THEN 'untrusted'
                WHEN EXISTS (SELECT 1 FROM dbo.pago_en_linea AS p WHERE p.id_linea_captura = @id_linea) THEN 'duplicate'
                WHEN @estado_linea = 'issued' AND @estado = 1 AND @ref <= @limite THEN 'matched'
                ELSE 'late' END;

            -- Instantanea de la respuesta de ESTE intento (estado de la cita y del pago, y hora del pago, tal como quedan al terminar); el evento es de solo
            -- insercion, por eso se calcula antes de insertarlo. Una transicion posterior de la cita (por ejemplo su cancelacion) no la cambia xd
            SELECT @r_estado = CASE WHEN @ev_resultado = 'matched' THEN (SELECT nombre FROM dbo.estado_cita WHERE id_estado_cita = 2) ELSE ec.nombre END,
                   @r_pago = CAST(CASE WHEN @ev_resultado = 'matched' THEN 'paid' WHEN l.estado = 'issued' AND ef.id_estado = 3 THEN 'expired' ELSE l.estado END AS varchar(12)),
                   @r_pagado = CASE WHEN @ev_resultado = 'matched' THEN @ref ELSE pg.fecha_verificacion END
            FROM dbo.cita AS c
            CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
            JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
            JOIN dbo.linea_captura AS l ON l.id_linea_captura = @id_linea
            OUTER APPLY (SELECT p.fecha_verificacion FROM dbo.pago_en_linea AS p WHERE p.id_linea_captura = l.id_linea_captura AND l.estado = 'paid') AS pg
            WHERE c.id_cita = @id_cita;

            -- Transaccion simulada: unica por linea y llave, exactamente 60 caracteres xd
            SET @txn = 'SIMTXN-' + RTRIM(@codigo) + '-' + REPLACE(@guid, '-', '');
            -- Carga cruda del simulador, armada aqui y nunca devuelta al paciente xd
            SET @carga = N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(@cod_ev) + N'","monto":' + CAST(@monto_ev AS nvarchar(20))
                       + N',"estatus":"' + CASE WHEN @ev_resultado = 'declined' THEN N'rechazado' ELSE N'aprobado' END
                       + N'","respuesta":{"estadoCita":"' + STRING_ESCAPE(@r_estado, 'json') + N'","estadoPago":"' + @r_pago + N'","pagadoEn":'
                       + ISNULL(N'"' + CONVERT(nvarchar(30), @r_pagado, 126) + N'"', N'null') + N'}}';

            -- fecha_recepcion se escribe siempre: su valor por defecto es el reloj real y rompe la restriccion de verificacion posterior con fechas fijas xd
            INSERT INTO dbo.evento_proveedor_pago
                (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
                 fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, fecha_resolucion, resultado_resolucion)
            VALUES
                (CASE WHEN @codigo_ajeno = 1 THEN NULL ELSE @id_linea END, @clave,
                 CASE WHEN @ev_resultado IN ('matched', 'late') THEN @txn END, @cod_ev, @monto_ev, @moneda_ev,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'unmatched') THEN @ref END,
                 @ref,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate') THEN @ref END,
                 @carga, @ev_resultado,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'declined') THEN 'system' END,
                 CASE WHEN @ev_resultado IN ('matched', 'late', 'duplicate', 'declined') THEN @ref END,
                 CASE @ev_resultado WHEN 'matched' THEN 'applied' WHEN 'late' THEN 'refund_requested' WHEN 'duplicate' THEN 'discarded' WHEN 'declined' THEN 'discarded' END);
            SET @id_evento = SCOPE_IDENTITY();

            IF @ev_resultado = 'matched'
            BEGIN
                INSERT INTO dbo.pago_en_linea
                    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (@id_linea, @id_evento, @txn, @monto, @moneda, @ref, @ref, @ref);
                UPDATE dbo.linea_captura SET estado = 'paid', referencia_proveedor = 'SIM-' + RIGHT(@codigo, 8) WHERE id_linea_captura = @id_linea;
                UPDATE dbo.cita SET id_estado_cita = 2 WHERE id_cita = @id_cita;
                -- La bitacora lleva el actor del sistema: la etiqueta "Verificacion del pago en linea" sale de la vista (RN-17) xd
                INSERT INTO dbo.bitacora_estado_cita
                    (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                     id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
                VALUES (@id_cita, @folio, @ref, 1, 2, @inicio, @id_esp, @precio, @politica, 0, 'system', NULL, N'Verificación del pago en línea');
            END
            ELSE IF @ev_resultado = 'late'
            BEGIN
                -- D-24: el pago verificado despues del plazo no reactiva la cita; se registra sobre la linea vencida o cancelada y se devuelve el 100 %
                -- por el flujo de reembolso en linea. Sin cambio de estado de la cita ni de la linea (la transicion 3 a 2 esta prohibida, RN-06) xd
                INSERT INTO dbo.pago_en_linea
                    (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
                VALUES (@id_linea, @id_evento, @txn, @monto, @moneda, @ref, @ref, @ref);
                SET @id_pago = SCOPE_IDENTITY();
                EXEC dbo.usp_crear_reembolso
                    @id_cita = @id_cita, @id_pago_en_linea = @id_pago, @porcentaje = 100.00, @origen = 'unapplied_payment',
                    @id_caso = NULL, @tipo_creador = 'system', @id_cuenta_creador = NULL, @ref = @ref, @id_reembolso = @id_reembolso OUTPUT;
            END;
        END;

        -- Resultado: sale de la instantanea del intento (la de ahora o la guardada), no del estado actual de la cita; el reembolso es solo el que este
        -- intento creo (un pago tardio), nunca el de una cancelacion posterior xd
        SELECT c.folio AS folio,
               @ev_resultado AS outcome,
               @r_estado AS appointmentStatus,
               CAST(@r_pago AS varchar(12)) AS paymentState,
               l.monto AS amount,
               @r_pagado AS paidAt,
               pe.id_transaccion_proveedor AS transactionId,
               rf.monto AS refundAmount,
               CAST(CASE WHEN rf.monto IS NOT NULL THEN 'processing' END AS varchar(12)) AS refundState,
               @replayed AS replayed
        FROM dbo.cita AS c
        JOIN dbo.linea_captura AS l ON l.id_linea_captura = @id_linea
        OUTER APPLY (SELECT p.id_transaccion_proveedor FROM dbo.pago_en_linea AS p WHERE p.id_evento_proveedor_pago = @id_evento) AS pe
        OUTER APPLY (SELECT r.monto FROM dbo.solicitud_reembolso AS r JOIN dbo.pago_en_linea AS p ON p.id_pago_en_linea = r.id_pago_en_linea
                     WHERE p.id_evento_proveedor_pago = @id_evento AND @ev_resultado = 'late' AND r.origen = 'unapplied_payment') AS rf
        WHERE c.id_cita = @id_cita;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        -- No se traducen 2601 ni 2627: con todo serializado bajo agenda_citas una llave repetida aqui es un error de programacion xd
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Punto de entrada del paciente o del tutor: la cuenta es la de la sesion (obligatoria, nunca se deduce del paciente) y el resultado siempre es
-- aprobado. Es el unico objeto que cambia cuando el dueno decida como se dispara un rechazo de demostracion (PAC-14, PD-2) xd
CREATE OR ALTER PROCEDURE dbo.usp_pagar_cita_simulado
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int,
    @clave_idempotencia uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL OR @id_cuenta_actor IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    EXEC dbo.usp_pagar_cita_simulado_con_referencia
        @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor,
        @clave_idempotencia = @clave_idempotencia, @resultado_simulado = 'approved', @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Lecturas del paciente xd
-- ============================================================ xd

-- Estado de pago de una cita del paciente o de un menor con vinculo activo; lee la vista (que no se concede) despues de revisar la cuenta (51082).
-- Sin transaccion ni candados: calcula el estado efectivo sin escribir, como las demas lecturas de citas xd
CREATE OR ALTER PROCEDURE dbo.usp_detalle_pago_cita
    @id_cuenta_actor int,
    @id_paciente int,
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @folio IS NULL THROW 51009, N'Faltan la cuenta, el paciente o el folio.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.vw_estado_pago_cita AS v WHERE v.id_paciente = @id_paciente AND v.folio = @folio)
        THROW 51019, N'La cita no existe para este paciente.', 1;
    SELECT v.folio, v.appointmentStatus, v.paymentState, v.paymentReference, v.paymentDeadline, v.amount, v.currency, v.paidAt, v.receiptAvailable, v.isFree
    FROM dbo.vw_estado_pago_cita AS v
    WHERE v.id_paciente = @id_paciente AND v.folio = @folio;
END;
GO

-- Datos del comprobante de una cita pagada, sin el PDF (la biblioteca PDF y su ruta esperan al dueno, PD-7) y sin datos clinicos ni la carga cruda.
-- La cuenta se revisa con la misma funcion que el detalle, sin limite de edad: el tutor ve y descarga lo mismo (D-67, D-52). Solo una linea paid
-- tiene comprobante (51112); si una cita pagada y luego cancelada lo muestra es parte de PD-6 xd
CREATE OR ALTER PROCEDURE dbo.usp_datos_comprobante_cita
    @id_cuenta_actor int,
    @id_paciente int,
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_cita int, @estado_linea varchar(12);
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @folio IS NULL THROW 51009, N'Faltan la cuenta, el paciente o el folio.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    SELECT @id_cita = c.id_cita FROM dbo.cita AS c WHERE c.folio = @folio AND c.id_paciente = @id_paciente;
    IF @id_cita IS NULL THROW 51019, N'La cita no existe para este paciente.', 1;
    SELECT @estado_linea = l.estado FROM dbo.linea_captura AS l WHERE l.id_cita = @id_cita;
    IF ISNULL(@estado_linea, '') <> 'paid' THROW 51112, N'El comprobante está disponible cuando la cita está pagada.', 1;
    SELECT c.folio AS folio,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
           esp.nombre AS specialty,
           dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
           c.fecha_inicio AS startAt,
           c.fecha_fin AS endAt,
           N'Consultorio ' + co.codigo AS room,
           ec.nombre AS appointmentStatus,
           l.monto AS amount,
           l.moneda AS currency,
           pg.fecha_verificacion AS paidAt,
           pg.id_transaccion_proveedor AS transactionId,
           l.codigo_referencia AS paymentReference,
           pc.nombre AS policyName,
           pc.horas_min_reembolso_total AS fullRefundHours,
           pc.horas_min_reembolso_parcial AS partialRefundHours,
           pc.porcentaje_reembolso_total AS fullRefundPercent,
           pc.porcentaje_reembolso_parcial AS partialRefundPercent,
           pc.porcentaje_reembolso_tardio AS lateRefundPercent
    FROM dbo.cita AS c
    JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
    -- Estado efectivo en toda lectura (D-91): pasado inicio + 15 minutos sin llegada ni receta ya es 7, aunque el barrido no lo haya guardado xd
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, CAST(SYSUTCDATETIME() AS datetime2(3))) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.politica_cancelacion AS pc ON pc.id_politica_cancelacion = c.id_politica_cancelacion
    JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita
    JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = l.id_linea_captura
    WHERE c.id_cita = @id_cita;
END;
GO

-- ============================================================ xd
-- Permisos de la aplicacion para este modulo (al final, porque 006 corre antes). Nunca se conceden la vista, la funcion, el procedimiento con
-- referencia de tiempo, usp_crear_reembolso ni usp_vencer_citas, ni ningun permiso sobre tablas (D-51) xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_pagar_cita_simulado TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_detalle_pago_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_datos_comprobante_cita TO rol_portal_paciente;
GO

-- ===== Origen: 015_corte_identidad.sql ===== xd
/*
  015_corte_identidad.sql xd
  Corte de identidad de M1 (paso 7 del diseno, SPEC-009; D-87 termina). Los envoltorios del paciente que agendan, cancelan y dan la vista previa de la
  cancelacion exigen la cuenta de la sesion (@id_cuenta_actor): ya no aceptan un paciente que manda quien llama. Cada uno revisa, con
  dbo.fn_cuenta_puede_ver_paciente (013), que la cuenta este activa, sea de rol patient y sea la del paciente o la de su tutor con vinculo activo, antes
  de llamar al interno; el interno vuelve a validar la regla de reserva y de cancelacion (el tutor solo por un menor). Recepcion no usa estos envoltorios:
  su camino sigue en usp_cancelar_cita_recepcion y en los procedimientos del personal, detras de la red (D-41). xd
  Quita a la aplicacion el SELECT de las tres vistas del paciente (vw_pacientes_demo, vw_citas_paciente, vw_reembolsos_paciente): las lecturas pasan por
  usp_listar_citas_paciente y usp_listar_reembolsos_paciente (013), que leen las vistas por encadenamiento de propiedad. xd
  No cambia los internos (_con_referencia), asi que las pruebas y los scripts de concurrencia que los llaman siguen igual. Reusa los errores existentes
  (51009, 51019, 51021); no abre errores nuevos. Se puede volver a correr: todo es CREATE OR ALTER, GRANT y REVOKE idempotentes. Depende de 005, 009 y 013. xd
*/

-- Agenda una cita para el paciente de la sesion o, si es menor, para su hijo con vinculo activo. La cuenta es obligatoria; si no puede ver al paciente
-- da 51009, el mismo "no hay cuenta autorizada" del interno, para no revelar si el paciente existe xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita
    @id_cuenta_actor int,
    @id_paciente int,
    @id_doctor int,
    @id_especialidad smallint,
    @fecha_inicio datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL THROW 51009, N'Falta la cuenta que agenda la cita.', 1;
    IF @fecha_inicio IS NULL THROW 51009, N'Falta la fecha de inicio de la cita.', 1;
    IF @id_paciente IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51009, N'No hay una cuenta autorizada para agendar la cita de este paciente.', 1;
    DECLARE @inicio_utc datetime2(3) = CONVERT(datetime2(3), SWITCHOFFSET(@fecha_inicio, '+00:00'));
    EXEC dbo.usp_agendar_cita_con_referencia
        @id_paciente = @id_paciente, @id_doctor = @id_doctor, @id_especialidad = @id_especialidad,
        @fecha_inicio_utc = @inicio_utc, @fecha_referencia = NULL, @id_cuenta_agenda = @id_cuenta_actor;
END;
GO

-- Vista previa de la cancelacion de la cita de un paciente de la sesion. Una cuenta sin acceso al paciente da 51019, el mismo error de una cita ajena
-- o inexistente, para no revelar su existencia xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion
    @id_cuenta_actor int,
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan datos obligatorios para la vista previa de la cancelación.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51019, N'La cita no existe para este paciente.', 1;
    EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = NULL, @conjunto = NULL;
END;
GO

-- Cancelacion por el paciente de la sesion o por el tutor de un menor. La cuenta es obligatoria y se pasa al interno, que revisa de nuevo la regla de
-- cancelacion; una cuenta sin acceso al paciente da 51021 (CANCEL_ACCOUNT_UNAUTHORIZED) y una cita ajena sigue dando 51019 xd
CREATE OR ALTER PROCEDURE dbo.usp_cancelar_cita
    @id_cuenta_actor int,
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL THROW 51009, N'Falta el paciente de la cita.', 1;
    IF @id_cuenta_actor IS NULL THROW 51009, N'Falta la cuenta que cancela la cita.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51021, N'No hay una cuenta autorizada para cancelar la cita de este paciente.', 1;
    EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Permisos (al final, porque 006 y 009 corren antes). Los GRANT de los tres envoltorios ya existen y sobreviven a CREATE OR ALTER; se repiten para que
-- esta migracion sea completa por si sola. El REVOKE quita la lectura directa de las tres vistas del paciente: ahora solo se leen por procedimiento xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_agendar_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_vista_previa_cancelacion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cancelar_cita TO rol_portal_paciente;
REVOKE SELECT ON OBJECT::dbo.vw_pacientes_demo FROM rol_portal_paciente;
REVOKE SELECT ON OBJECT::dbo.vw_citas_paciente FROM rol_portal_paciente;
REVOKE SELECT ON OBJECT::dbo.vw_reembolsos_paciente FROM rol_portal_paciente;
GO

-- ===== Origen: 016_registro_personas.sql ===== xd
/*
  016_registro_personas.sql xd
  Registro de personas (SPEC-010 y SPEC-011, modulos M1/M2): autoalta del paciente, alta de pacientes por recepcion, alta de personal con su cuenta
  (doctor, recepcionista, cajero; tecnico sin cuenta), listas de recepcion y baja de medico con revision de citas (REC-35) xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER y no hay cambios de esquema xd
  Errores nuevos (bloque 51060 a 51074 de M0): 51060 ya existe una cuenta de paciente ligada a esa CURP, 51061 la CURP es de un menor que tuvo vinculo de
  tutor (ACC-07: "Active su cuenta"), 51062 el registro es de adultos, 51063 la CURP ya esta registrada por recepcion sin cuenta (lectura PROVISIONAL de P-31:
  se rechaza y se envia a recepcion, nunca se crea una segunda fila), 51064 CURP, numero de empleado o cedula repetidos, 51065 el paciente ya esta registrado
  (recepcion), 51066 la baja del medico se rechaza porque tiene citas asignadas (REC-35; los folios van en el mensaje), 51067 laboratorio no valido para un
  tecnico (REC-38), 51068 la secuencia del identificador institucional se agoto; 51009, 51008, 51010, 51075, 51078 y 51079 se reusan xd
  Lecturas PROVISIONALES (el dueno autorizo construir sobre ellas, plan del 2026-12-05 seccion 6): Q-10 la CURP admite H, M o X como letra de sexo (el CHECK
  vigente); C-04 el nombre va en tres campos (nombre, apellido paterno, apellido materno); P-31 el paciente inicia sesion con su correo y una CURP de un
  adulto registrado por recepcion sin cuenta no se liga sola; Q-11 y P-02 la contrasena inicial de una cuenta de personal la genera el servidor, se
  devuelve una sola vez a quien crea la cuenta y la base solo recibe su hash Argon2id; P-10 contrasena de 8 a 256 caracteres (validada en la aplicacion) xd
  Reglas: D-27 (el identificador lo genera el sistema y es inmutable), D-33 y D-84 (el tecnico no tiene cuenta y pertenece a un laboratorio), D-35 y D-47
  (recepcion registra pacientes, medicos, recepcionistas, tecnicos y cajeros; el administrador crea cuentas de recepcionista; nadie crea un
  administrador), D-51 (la aplicacion solo ejecuta procedimientos y lee vistas), D-60 (CURP primero, luego el correo), D-71 (ningun cambio de rol), D-88
  (Argon2id se calcula en la aplicacion; aqui solo se guarda el hash) xd
  D-116 (dueno): la baja de un medico se rechaza (51066) mientras tenga citas en estado efectivo 1 o 2 (D-91); no se borra nada; la regla exacta es
  PROVISIONAL hasta que el dueno la confirme. Por orden del dueno el alta y la baja de medico son el alcance firme de este modulo; el alta del resto del personal, de
  pacientes por recepcion y la autoalta quedan construidas y probadas pero propuestas para recorte xd
  Fuera de esta migracion: horarios (P-03), perfil y salud del paciente, ausencias, menores y tutores, "Active su cuenta" xd
  Contrato con el servidor: los procedimientos publicos se llaman FUERA de una transaccion abierta xd
  Cambio a un objeto existente: usp_cambiar_estado_cuenta_personal_con_referencia (013) se redefine; conserva firma, resultado, permiso y guardas, y la
  baja de un medico deja de ser 51079 fijo para revisar sus citas (51066) y, sin citas, desactivar la cuenta, el empleado y el medico xd
  Interno que no llega a la aplicacion: usp_crear_cuenta_personal (no se concede) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Funciones xd
-- ============================================================ xd

-- Citas que impiden dar de baja a un medico (D-116, REC-35; PROVISIONAL hasta que el dueno confirme la regla exacta): las que tienen estado 1 o 2 segun el
-- estado efectivo de D-91 (fn_estado_efectivo_cita), de modo que una cita ya vencida (3) o ya "No acudio" (7) no bloquea aunque el barrido aun no la escriba xd
CREATE OR ALTER FUNCTION dbo.fn_bloqueos_baja_doctor (@id_doctor int, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT c.id_cita AS idCita, c.folio AS folio
    FROM dbo.cita AS c
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @referencia_utc) AS ef
    WHERE c.id_doctor = @id_doctor AND ef.id_estado IN (1, 2)
);
GO

-- ============================================================ xd
-- Cuentas de personal (interno) xd
-- ============================================================ xd

-- Crea la cuenta de un empleado ya insertado: genera el identificador institucional (D-27) con la secuencia de su rol, guarda el hash y escribe
-- account_created e identifier_issued. Interno, se llama dentro de la transaccion del alta (no se concede); el hash lo calculo la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_crear_cuenta_personal
    @id_cuenta_actor int,
    @tipo_actor varchar(14),
    @id_empleado int,
    @codigo_rol varchar(20),
    @id_especialidad smallint = NULL,
    @hash_contrasena varchar(255),
    @ip_cliente varchar(45) = NULL,
    @ref datetime2(3),
    @id_cuenta int OUTPUT,
    @identificador varchar(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @id_rol tinyint, @prefijo char(3), @numero int, @codigo_esp char(3);
    IF @@TRANCOUNT = 0 THROW 51083, N'usp_crear_cuenta_personal se llama dentro de una transacción.', 1;
    IF @codigo_rol NOT IN ('doctor', 'receptionist', 'cashier') THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
    IF @hash_contrasena IS NULL OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%' THROW 51009, N'La contraseña inicial no es válida.', 1;
    SELECT @id_rol = id_rol, @prefijo = prefijo_acceso FROM dbo.rol WHERE codigo = @codigo_rol;
    BEGIN TRY
        IF @codigo_rol = 'doctor'
        BEGIN
            SELECT @codigo_esp = codigo_institucional FROM dbo.especialidad WHERE id_especialidad = @id_especialidad;
            SET @numero = NEXT VALUE FOR dbo.seq_acceso_doctor;
            SET @identificador = N'DOC-' + @codigo_esp + N'-' + RIGHT(N'00000' + CAST(@numero AS nvarchar(10)), 5);
        END
        ELSE IF @codigo_rol = 'receptionist'
        BEGIN
            SET @numero = NEXT VALUE FOR dbo.seq_acceso_recepcionista;
            SET @identificador = @prefijo + N'-' + RIGHT(N'00000' + CAST(@numero AS nvarchar(10)), 5);
        END
        ELSE
        BEGIN
            SET @numero = NEXT VALUE FOR dbo.seq_acceso_cajero;
            SET @identificador = @prefijo + N'-' + RIGHT(N'00000' + CAST(@numero AS nvarchar(10)), 5);
        END;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 11728 THROW 51068, N'Se agotó la secuencia de identificadores de este rol.', 1;
        THROW;
    END CATCH;
    INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion)
    VALUES (@id_rol, NULL, @identificador, @hash_contrasena, 1, @ref);
    SET @id_cuenta = SCOPE_IDENTITY();
    UPDATE dbo.empleado SET id_cuenta_usuario = @id_cuenta WHERE id_empleado = @id_empleado;
    INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
    VALUES (@id_cuenta, @id_empleado, 'account_created', @codigo_rol, @tipo_actor, @id_cuenta_actor, @ip_cliente, @ref),
           (@id_cuenta, @id_empleado, 'identifier_issued', @identificador, @tipo_actor, @id_cuenta_actor, @ip_cliente, @ref);
END;
GO

-- ============================================================ xd
-- Autoalta del paciente (UI-C02, SPEC-010 conducta 1 y 2) xd
-- ============================================================ xd

-- El paciente adulto se da de alta a si mismo. La CURP va primero (D-60), luego el correo; candados registro_curp_<CURP> y correo_<SHA-256> (orden publicado
-- por 013). No inicia sesion. Un CURP de un menor que tuvo vinculo de tutor es 51061 (ACC-07) o 51062 si sigue siendo menor; la CURP de un adulto registrado
-- por recepcion sin cuenta es 51063 (P-31 provisional) y no escribe nada. Salud y alergias del formulario quedan fuera de esta migracion xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_paciente_con_cuenta_con_referencia
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @curp varchar(100),
    @correo nvarchar(4000),
    @hash_contrasena varchar(8000),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @hoy date, @rc int, @recurso nvarchar(255), @id_paciente int, @id_cuenta int, @numero int, @mensaje nvarchar(2048);
    DECLARE @existente int, @cuenta_existente int, @nac_existente date, @con_vinculo bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @correo = LOWER(LTRIM(RTRIM(@correo)));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @genero = NULLIF(LTRIM(RTRIM(@genero)), '');
        SET @hoy = CAST(dbo.fn_hora_local(ISNULL(@fecha_referencia, SYSUTCDATETIME())) AS date);
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60 OR @fecha_nacimiento IS NULL OR @fecha_nacimiento > @hoy OR @fecha_nacimiento < '1900-01-01'
           OR @curp IS NULL OR LEN(@curp) <> 18 OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR @correo IS NULL OR LEN(@correo) = 0 OR LEN(@correo) > 254 OR @correo COLLATE Latin1_General_BIN2 LIKE N'%[' + NCHAR(1) + N'-' + NCHAR(32) + NCHAR(127) + NCHAR(160) + NCHAR(8203) + NCHAR(65279) + N']%'
           OR LEN(@correo) - LEN(REPLACE(@correo, N'@', N'')) <> 1 OR @correo NOT LIKE N'_%@_%._%'
           OR @hash_contrasena IS NULL OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR (@genero IS NOT NULL AND @genero NOT IN ('female', 'male', 'other', 'undisclosed'))
            THROW 51009, N'Los datos del registro no son válidos.', 1;
        IF dbo.fn_edad_paciente(@fecha_nacimiento, @hoy) < 18 THROW 51062, N'El registro es para adultos; un menor lo agrega su tutor.', 1;
        BEGIN TRANSACTION;
        SET @recurso = N'registro_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @recurso = N'correo_' + CONVERT(nvarchar(64), HASHBYTES('SHA2_256', @correo), 2);
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        -- D-60: la CURP primero xd
        SELECT @existente = p.id_paciente, @cuenta_existente = p.id_cuenta_usuario, @nac_existente = p.fecha_nacimiento,
               @con_vinculo = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = p.id_paciente) THEN 1 ELSE 0 END
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.curp = @curp;
        IF @existente IS NOT NULL
        BEGIN
            IF @cuenta_existente IS NOT NULL THROW 51060, N'Ya existe una cuenta de paciente ligada a esta CURP.', 1;
            IF @con_vinculo = 1
            BEGIN
                IF dbo.fn_edad_paciente(@nac_existente, @hoy) >= 18 THROW 51061, N'Esta CURP pertenece a un menor que ya es adulto; active su cuenta.', 1;
                THROW 51062, N'El registro es para adultos; un menor lo agrega su tutor.', 1;
            END;
            THROW 51063, N'Esta CURP ya está registrada en recepción sin cuenta; acuda a recepción.', 1;
        END;
        IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @correo) THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion)
        SELECT r.id_rol, @correo, NULL, @hash_contrasena, 1, @ref FROM dbo.rol AS r WHERE r.codigo = 'patient';
        SET @id_cuenta = SCOPE_IDENTITY();
        INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, telefono, id_cuenta_registro, fecha_creacion)
        VALUES (@id_cuenta, @nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @genero, @curp, @telefono, @id_cuenta, @ref);
        SET @id_paciente = SCOPE_IDENTITY();
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_paciente, 'account_created', 'patient', @id_cuenta, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_cuenta AS accountId, @id_paciente AS patientId;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_paciente_curp%' THROW 51060, N'Ya existe una cuenta de paciente ligada a esta CURP.', 1;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_cuenta_usuario_correo_acceso%' THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_paciente_con_cuenta
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @curp varchar(100),
    @correo nvarchar(4000),
    @hash_contrasena varchar(8000),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_paciente_con_cuenta_con_referencia @nombre = @nombre, @apellido_paterno = @apellido_paterno, @apellido_materno = @apellido_materno,
        @fecha_nacimiento = @fecha_nacimiento, @curp = @curp, @correo = @correo, @hash_contrasena = @hash_contrasena, @telefono = @telefono,
        @genero = @genero, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Alta de pacientes por recepcion (REC-03; SPEC-011 conducta 1) xd
-- ============================================================ xd

-- Recepcion registra un paciente adulto, con cuenta (correo de acceso y hash de la contrasena inicial) o sin ella. La CURP va primero (D-60): con cuenta
-- 51060, de un menor que tuvo vinculo 51061 (ACC-07), de un paciente de recepcion sin cuenta 51065; el correo repetido es 51078. Los menores (tutor, REC-17)
-- quedan fuera: 51062. El actor sale de la sesion y debe ser una recepcionista activa xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_paciente_recepcion_con_referencia
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @curp varchar(100),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @correo_contacto nvarchar(4000) = NULL,
    @correo_acceso nvarchar(4000) = NULL,
    @hash_contrasena varchar(8000) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @hoy date, @rc int, @recurso nvarchar(255), @id_paciente int, @id_cuenta int, @id_actor int, @rol varchar(20), @id_sesion bigint;
    DECLARE @existente int, @cuenta_existente int, @nac_existente date, @con_vinculo bit, @numero int, @mensaje nvarchar(2048), @con_cuenta bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @correo_acceso = LOWER(NULLIF(LTRIM(RTRIM(@correo_acceso)), N''));
        SET @correo_contacto = LOWER(NULLIF(LTRIM(RTRIM(@correo_contacto)), N''));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @genero = NULLIF(LTRIM(RTRIM(@genero)), '');
        SET @con_cuenta = CASE WHEN @correo_acceso IS NOT NULL OR @hash_contrasena IS NOT NULL THEN 1 ELSE 0 END;
        SET @hoy = CAST(dbo.fn_hora_local(@ref) AS date);
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60 OR @fecha_nacimiento IS NULL OR @fecha_nacimiento > @hoy OR @fecha_nacimiento < '1900-01-01'
           OR @curp IS NULL OR LEN(@curp) <> 18 OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR (@genero IS NOT NULL AND @genero NOT IN ('female', 'male', 'other', 'undisclosed'))
           OR (@correo_contacto IS NOT NULL AND (LEN(@correo_contacto) > 254 OR LEN(@correo_contacto) - LEN(REPLACE(@correo_contacto, N'@', N'')) <> 1 OR @correo_contacto NOT LIKE N'_%@_%._%' OR @correo_contacto COLLATE Latin1_General_BIN2 LIKE N'% %'))
           OR (@con_cuenta = 1 AND (@correo_acceso IS NULL OR LEN(@correo_acceso) > 254 OR @correo_acceso COLLATE Latin1_General_BIN2 LIKE N'%[' + NCHAR(1) + N'-' + NCHAR(32) + NCHAR(127) + NCHAR(160) + NCHAR(8203) + NCHAR(65279) + N']%'
                OR LEN(@correo_acceso) - LEN(REPLACE(@correo_acceso, N'@', N'')) <> 1 OR @correo_acceso NOT LIKE N'_%@_%._%'
                OR @hash_contrasena IS NULL OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'))
            THROW 51009, N'Los datos del paciente no son válidos.', 1;
        IF dbo.fn_edad_paciente(@fecha_nacimiento, @hoy) < 18 THROW 51062, N'Recepción registra aquí solo adultos; un menor se agrega con su tutor.', 1;
        BEGIN TRANSACTION;
        SET @recurso = N'registro_curp_' + @curp;
        EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        IF @con_cuenta = 1
        BEGIN
            SET @recurso = N'correo_' + CONVERT(nvarchar(64), HASHBYTES('SHA2_256', @correo_acceso), 2);
            EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        END;
        -- La sesion de la recepcionista sigue vigente bajo los candados xd
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        SELECT @existente = p.id_paciente, @cuenta_existente = p.id_cuenta_usuario, @nac_existente = p.fecha_nacimiento,
               @con_vinculo = CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente_tutor AS pt WHERE pt.id_paciente = p.id_paciente) THEN 1 ELSE 0 END
        FROM dbo.paciente AS p WITH (UPDLOCK, HOLDLOCK) WHERE p.curp = @curp;
        IF @existente IS NOT NULL
        BEGIN
            IF @cuenta_existente IS NOT NULL THROW 51060, N'Ya existe una cuenta de paciente ligada a esta CURP.', 1;
            IF @con_vinculo = 1 AND dbo.fn_edad_paciente(@nac_existente, @hoy) >= 18 THROW 51061, N'Esta CURP pertenece a un menor que ya es adulto; debe activar su cuenta.', 1;
            THROW 51065, N'Este paciente ya está registrado.', 1;
        END;
        IF @con_cuenta = 1
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = @correo_acceso) THROW 51078, N'Ya existe una cuenta con este correo.', 1;
            INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, identificador_institucional, hash_contrasena, activo, fecha_creacion)
            SELECT r.id_rol, @correo_acceso, NULL, @hash_contrasena, 1, @ref FROM dbo.rol AS r WHERE r.codigo = 'patient';
            SET @id_cuenta = SCOPE_IDENTITY();
        END;
        INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, genero, curp, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
        VALUES (@id_cuenta, @nombre, @apellido_paterno, @apellido_materno, @fecha_nacimiento, @genero, @curp, @correo_contacto, @telefono, @id_actor, @ref);
        SET @id_paciente = SCOPE_IDENTITY();
        IF @id_cuenta IS NOT NULL
            INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
            VALUES (@id_cuenta, @id_paciente, 'account_created', 'receptionist', @id_actor, @ip_cliente, @ref);
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_paciente, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_paciente, 'record_registered', 'receptionist', @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_paciente AS patientId, @id_cuenta AS accountId, @con_cuenta AS hasAccount,
               @nombre + N' ' + @apellido_paterno + ISNULL(N' ' + @apellido_materno, N'') AS fullName;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_paciente_curp%' THROW 51065, N'Este paciente ya está registrado.', 1;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_cuenta_usuario_correo_acceso%' THROW 51078, N'Ya existe una cuenta con este correo.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_paciente_recepcion
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @fecha_nacimiento date,
    @curp varchar(100),
    @telefono varchar(100) = NULL,
    @genero varchar(100) = NULL,
    @correo_contacto nvarchar(4000) = NULL,
    @correo_acceso nvarchar(4000) = NULL,
    @hash_contrasena varchar(8000) = NULL,
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_paciente_recepcion_con_referencia @hash_token = @hash_token, @nombre = @nombre, @apellido_paterno = @apellido_paterno,
        @apellido_materno = @apellido_materno, @fecha_nacimiento = @fecha_nacimiento, @curp = @curp, @telefono = @telefono, @genero = @genero,
        @correo_contacto = @correo_contacto, @correo_acceso = @correo_acceso, @hash_contrasena = @hash_contrasena, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Alta de personal con cuenta (SPEC-011 conducta 5; D-35, D-47) xd
-- ============================================================ xd

-- Registra un empleado con su cuenta y devuelve su identificador institucional. Recepcion registra doctores, recepcionistas y cajeros; el administrador
-- solo recepcionistas (D-47); nadie crea un administrador (51079). Un doctor lleva especialidad activa y cedula (51008 si la especialidad esta inactiva o no
-- existe). El hash de la contrasena inicial lo calculo la aplicacion y la contrasena solo se devuelve a quien crea la cuenta xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_empleado_con_referencia
    @hash_token binary(32),
    @codigo_rol varchar(20),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @curp varchar(100),
    @numero_empleado varchar(100),
    @fecha_contratacion date,
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(100) = NULL,
    @id_especialidad smallint = NULL,
    @cedula_profesional varchar(100) = NULL,
    @atiende_menores bit = 0,
    @hash_contrasena varchar(8000),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @rc int, @id_actor int, @rol varchar(20), @id_sesion bigint, @id_empleado int, @id_cuenta int, @identificador varchar(20);
    DECLARE @numero int, @mensaje nvarchar(2048), @activa bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @codigo_rol IS NULL OR @codigo_rol NOT IN ('doctor', 'receptionist', 'cashier')
           OR NOT ((@rol = 'receptionist') OR (@rol = 'administrator' AND @codigo_rol = 'receptionist'))
            THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @numero_empleado = LTRIM(RTRIM(@numero_empleado));
        SET @correo_contacto = LOWER(NULLIF(LTRIM(RTRIM(@correo_contacto)), N''));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @cedula_profesional = NULLIF(LTRIM(RTRIM(@cedula_profesional)), '');
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60 OR @curp IS NULL OR LEN(@curp) <> 18
           OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR @numero_empleado IS NULL OR LEN(@numero_empleado) = 0 OR LEN(@numero_empleado) > 20
           OR @fecha_contratacion IS NULL OR @fecha_contratacion > CAST(SYSUTCDATETIME() AS date) OR @fecha_contratacion < '1950-01-01'
           OR (@correo_contacto IS NOT NULL AND (LEN(@correo_contacto) > 254 OR LEN(@correo_contacto) - LEN(REPLACE(@correo_contacto, N'@', N'')) <> 1 OR @correo_contacto NOT LIKE N'_%@_%._%' OR @correo_contacto COLLATE Latin1_General_BIN2 LIKE N'% %'))
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR @hash_contrasena IS NULL OR LEN(@hash_contrasena) > 255 OR @hash_contrasena COLLATE Latin1_General_BIN2 NOT LIKE '$argon2id$%'
           OR (@codigo_rol = 'doctor' AND (@id_especialidad IS NULL OR @cedula_profesional IS NULL OR LEN(@cedula_profesional) > 20 OR @atiende_menores IS NULL))
           OR (@codigo_rol <> 'doctor' AND (@id_especialidad IS NOT NULL OR @cedula_profesional IS NOT NULL OR ISNULL(@atiende_menores, 0) <> 0))
            THROW 51009, N'Los datos del empleado no son válidos.', 1;
        BEGIN TRANSACTION;
        -- Mismo candado con el que la baja de una especialidad revisa sus doctores activos (011) xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        IF @codigo_rol = 'doctor'
        BEGIN
            SELECT @activa = e.activo FROM dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_especialidad = @id_especialidad;
            IF @activa IS NULL OR @activa = 0 THROW 51008, N'La especialidad no existe o está inactiva.', 1;
            IF EXISTS (SELECT 1 FROM dbo.doctor WHERE cedula_profesional = @cedula_profesional) THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        END;
        IF EXISTS (SELECT 1 FROM dbo.empleado WHERE curp = @curp OR numero_empleado = @numero_empleado) THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
        VALUES (NULL, @numero_empleado, @nombre, @apellido_paterno, @apellido_materno, @curp, @fecha_contratacion, @correo_contacto, @telefono, @id_actor, @ref);
        SET @id_empleado = SCOPE_IDENTITY();
        IF @codigo_rol = 'doctor'
            INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador, atiende_menores, activo, fecha_creacion)
            VALUES (@id_empleado, @cedula_profesional, @id_especialidad, @id_especialidad, @atiende_menores, 1, @ref);
        EXEC dbo.usp_crear_cuenta_personal @id_cuenta_actor = @id_actor, @tipo_actor = @rol, @id_empleado = @id_empleado, @codigo_rol = @codigo_rol,
            @id_especialidad = @id_especialidad, @hash_contrasena = @hash_contrasena, @ip_cliente = @ip_cliente, @ref = @ref,
            @id_cuenta = @id_cuenta OUTPUT, @identificador = @identificador OUTPUT;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_cuenta, @id_empleado, 'record_registered', @rol, @id_actor, @ip_cliente, @ref);
        IF @codigo_rol = 'doctor' AND @atiende_menores = 1
            INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, id_empleado, tipo_evento, valor_anterior, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
            VALUES (@id_cuenta, @id_empleado, 'attends_minors_set', N'0', N'1', @rol, @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_empleado AS employeeId, @id_cuenta AS accountId, @codigo_rol AS [role], @identificador AS identifier,
               @nombre + N' ' + @apellido_paterno + ISNULL(N' ' + @apellido_materno, N'') AS fullName;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND (@mensaje LIKE N'%uq_empleado%' OR @mensaje LIKE N'%uq_doctor%') THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_empleado
    @hash_token binary(32),
    @codigo_rol varchar(20),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @curp varchar(100),
    @numero_empleado varchar(100),
    @fecha_contratacion date,
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(100) = NULL,
    @id_especialidad smallint = NULL,
    @cedula_profesional varchar(100) = NULL,
    @atiende_menores bit = 0,
    @hash_contrasena varchar(8000),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_empleado_con_referencia @hash_token = @hash_token, @codigo_rol = @codigo_rol, @nombre = @nombre, @apellido_paterno = @apellido_paterno,
        @apellido_materno = @apellido_materno, @curp = @curp, @numero_empleado = @numero_empleado, @fecha_contratacion = @fecha_contratacion,
        @correo_contacto = @correo_contacto, @telefono = @telefono, @id_especialidad = @id_especialidad, @cedula_profesional = @cedula_profesional,
        @atiende_menores = @atiende_menores, @hash_contrasena = @hash_contrasena, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- Tecnico: registro de empleado sin cuenta ni identificador, con su laboratorio (D-33, D-84). 'specialty' lleva una especialidad activa distinta de
-- Medicina general (MGE); 'general' es el Laboratorio de Servicios generales (REC-38). Cualquier otra combinacion es 51067 xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_tecnico_con_referencia
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @curp varchar(100),
    @numero_empleado varchar(100),
    @fecha_contratacion date,
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(100) = NULL,
    @tipo_laboratorio varchar(10),
    @id_especialidad smallint = NULL,
    @nota_calificacion nvarchar(4000) = NULL,
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @rc int, @id_actor int, @rol varchar(20), @id_sesion bigint, @id_empleado int, @numero int, @mensaje nvarchar(2048);
    DECLARE @activa bit, @codigo_esp char(3), @nombre_lab nvarchar(100);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_resolver_sesion @hash_token = @hash_token, @fecha_referencia = @ref, @id_cuenta = @id_actor OUTPUT, @rol = @rol OUTPUT, @id_sesion = @id_sesion OUTPUT;
        IF @rol <> 'receptionist' THROW 51079, N'Su cuenta no puede hacer este cambio.', 1;
        SET @nombre = dbo.fn_texto_limpio(@nombre);
        SET @apellido_paterno = dbo.fn_texto_limpio(@apellido_paterno);
        SET @apellido_materno = NULLIF(dbo.fn_texto_limpio(@apellido_materno), N'');
        SET @curp = UPPER(LTRIM(RTRIM(@curp)));
        SET @numero_empleado = LTRIM(RTRIM(@numero_empleado));
        SET @correo_contacto = LOWER(NULLIF(LTRIM(RTRIM(@correo_contacto)), N''));
        SET @telefono = NULLIF(LTRIM(RTRIM(@telefono)), '');
        SET @nota_calificacion = NULLIF(dbo.fn_texto_limpio(@nota_calificacion), N'');
        IF @nombre IS NULL OR @nombre = N'' OR LEN(@nombre) > 60 OR @apellido_paterno IS NULL OR @apellido_paterno = N'' OR LEN(@apellido_paterno) > 60
           OR LEN(ISNULL(@apellido_materno, N'')) > 60 OR @curp IS NULL OR LEN(@curp) <> 18
           OR @curp COLLATE Latin1_General_BIN2 NOT LIKE '[A-Z][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9][0-9][HMX][A-Z][A-Z][A-Z][A-Z][A-Z][A-Z0-9][0-9]'
           OR @numero_empleado IS NULL OR LEN(@numero_empleado) = 0 OR LEN(@numero_empleado) > 20
           OR @fecha_contratacion IS NULL OR @fecha_contratacion > CAST(SYSUTCDATETIME() AS date) OR @fecha_contratacion < '1950-01-01'
           OR (@correo_contacto IS NOT NULL AND (LEN(@correo_contacto) > 254 OR LEN(@correo_contacto) - LEN(REPLACE(@correo_contacto, N'@', N'')) <> 1 OR @correo_contacto NOT LIKE N'_%@_%._%' OR @correo_contacto COLLATE Latin1_General_BIN2 LIKE N'% %'))
           OR (@telefono IS NOT NULL AND (LEN(@telefono) > 20 OR @telefono COLLATE Latin1_General_BIN2 LIKE '%[^0-9 +-]%'))
           OR LEN(ISNULL(@nota_calificacion, N'')) > 300
            THROW 51009, N'Los datos del técnico no son válidos.', 1;
        IF @tipo_laboratorio IS NULL OR NOT ((@tipo_laboratorio = 'specialty' AND @id_especialidad IS NOT NULL) OR (@tipo_laboratorio = 'general' AND @id_especialidad IS NULL))
            THROW 51067, N'El laboratorio del técnico no es válido.', 1;
        BEGIN TRANSACTION;
        -- Mismo candado con el que la baja de una especialidad cuenta sus tecnicos activos (011) xd
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        IF NOT EXISTS (SELECT 1 FROM dbo.sesion_usuario AS s JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = s.id_cuenta_usuario
                       WHERE s.id_sesion_usuario = @id_sesion AND s.fecha_revocacion IS NULL AND cu.activo = 1)
            THROW 51075, N'Su sesión venció. Inicie sesión de nuevo.', 1;
        IF @tipo_laboratorio = 'specialty'
        BEGIN
            SELECT @activa = e.activo, @codigo_esp = e.codigo_institucional, @nombre_lab = N'Laboratorio de ' + e.nombre
            FROM dbo.especialidad AS e WITH (UPDLOCK, HOLDLOCK) WHERE e.id_especialidad = @id_especialidad;
            IF @activa IS NULL OR @activa = 0 OR @codigo_esp = 'MGE' THROW 51067, N'El laboratorio del técnico no es válido.', 1;
        END
        ELSE SET @nombre_lab = N'Laboratorio de Servicios generales';
        IF EXISTS (SELECT 1 FROM dbo.empleado WHERE curp = @curp OR numero_empleado = @numero_empleado) THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, apellido_materno, curp, fecha_contratacion, correo_contacto, telefono, id_cuenta_registro, fecha_creacion)
        VALUES (NULL, @numero_empleado, @nombre, @apellido_paterno, @apellido_materno, @curp, @fecha_contratacion, @correo_contacto, @telefono, @id_actor, @ref);
        SET @id_empleado = SCOPE_IDENTITY();
        INSERT INTO dbo.tecnico (id_tecnico, id_especialidad, nota_calificacion, fecha_creacion)
        VALUES (@id_empleado, CASE WHEN @tipo_laboratorio = 'specialty' THEN @id_especialidad END, @nota_calificacion, @ref);
        INSERT INTO dbo.bitacora_evento_cuenta (id_empleado, tipo_evento, valor_nuevo, tipo_actor, id_cuenta_actor, ip_cliente, fecha_registro)
        VALUES (@id_empleado, 'record_registered', @nombre_lab, 'receptionist', @id_actor, @ip_cliente, @ref);
        COMMIT TRANSACTION;
        SELECT @id_empleado AS employeeId, @nombre + N' ' + @apellido_paterno + ISNULL(N' ' + @apellido_materno, N'') AS fullName, @numero_empleado AS employeeNumber,
               CASE WHEN @tipo_laboratorio = 'specialty' THEN @id_especialidad END AS laboratoryId, @nombre_lab AS laboratory, CAST(1 AS bit) AS active;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        SET @mensaje = ERROR_MESSAGE();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        IF @numero IN (2601, 2627) AND @mensaje LIKE N'%uq_empleado%' THROW 51064, N'Ya existe un empleado con esa CURP, número de empleado o cédula.', 1;
        THROW;
    END CATCH;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_registrar_tecnico
    @hash_token binary(32),
    @nombre nvarchar(4000),
    @apellido_paterno nvarchar(4000),
    @apellido_materno nvarchar(4000) = NULL,
    @curp varchar(100),
    @numero_empleado varchar(100),
    @fecha_contratacion date,
    @correo_contacto nvarchar(4000) = NULL,
    @telefono varchar(100) = NULL,
    @tipo_laboratorio varchar(10),
    @id_especialidad smallint = NULL,
    @nota_calificacion nvarchar(4000) = NULL,
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_registrar_tecnico_con_referencia @hash_token = @hash_token, @nombre = @nombre, @apellido_paterno = @apellido_paterno,
        @apellido_materno = @apellido_materno, @curp = @curp, @numero_empleado = @numero_empleado, @fecha_contratacion = @fecha_contratacion,
        @correo_contacto = @correo_contacto, @telefono = @telefono, @tipo_laboratorio = @tipo_laboratorio, @id_especialidad = @id_especialidad,
        @nota_calificacion = @nota_calificacion, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Baja de medico con revision de citas (REC-35); redefine el procedimiento de 013 xd
-- ============================================================ xd

-- Recepcion desactiva o reactiva cuentas de doctor y cajero a partir de su empleado (D-35; la baja del doctor, D-116). Se conservan la firma, el resultado y las guardas de 013 (sesion,
-- rol receptionist, sin cuenta 51081, destino distinto de doctor o cajero 51079). Nuevo: la DESACTIVACION de un doctor toma agenda_citas y cita_doctor_<id>
-- (el mismo orden que el agendado) y se rechaza con 51066 si fn_bloqueos_baja_doctor devuelve citas (hasta 20 folios en el mensaje); sin citas desactiva la
-- cuenta, el empleado y el doctor y revoca sus sesiones. Nada se borra. La reactivacion y el cajero no toman candados de agenda xd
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
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME()), @id_actor int, @rol varchar(20), @id_cuenta int, @rol_objetivo varchar(20);
    DECLARE @activo bit, @cambiado datetime2(3), @revocadas int, @id_emp_salida int, @rc int, @recurso nvarchar(255), @folios nvarchar(500), @mensaje nvarchar(600);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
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
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @rol_objetivo = 'doctor' AND @activar = 0
        BEGIN
            EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
            SET @recurso = N'cita_doctor_' + CAST(@id_empleado AS nvarchar(12));
            EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
            -- La referencia se lee despues de los candados (sql-conventions) xd
            SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
            -- Solo si ya esta activo: una baja repetida sigue dando 51080 desde el interno xd
            IF EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = @id_cuenta AND activo = 1)
               AND EXISTS (SELECT 1 FROM dbo.fn_bloqueos_baja_doctor(@id_empleado, @ref))
            BEGIN
                SELECT @folios = STRING_AGG(CAST(b.folio AS nvarchar(30)), N',') WITHIN GROUP (ORDER BY b.folio) FROM (SELECT TOP (20) folio FROM dbo.fn_bloqueos_baja_doctor(@id_empleado, @ref) ORDER BY folio) AS b;
                SET @mensaje = N'El médico tiene citas asignadas y no se puede dar de baja: ' + ISNULL(@folios, N'');
                THROW 51066, @mensaje, 1;
            END;
        END
        ELSE SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_cambiar_estado_cuenta_interno @id_cuenta_objetivo = @id_cuenta, @activar = @activar, @motivo = @motivo, @id_cuenta_actor = @id_actor,
            @ip_cliente = @ip_cliente, @sincronizar_empleado = 1, @fecha_referencia = @ref,
            @r_activo = @activo OUTPUT, @r_cambiado = @cambiado OUTPUT, @r_revocadas = @revocadas OUTPUT, @r_id_empleado = @id_emp_salida OUTPUT;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
    SELECT @id_cuenta AS accountId, @id_empleado AS employeeId, @activo AS isActive, @cambiado AS changedAt, @revocadas AS revokedSessions;
END;
GO

-- ============================================================ xd
-- Listas de recepcion (SELECT; sin datos clinicos, de ventas ni de pagos, RN-14) xd
-- ============================================================ xd

-- Pacientes registrados: contacto y estado; el correo de acceso solo se lee (ACC-09); ni hash ni datos clinicos xd
CREATE OR ALTER VIEW dbo.vw_pacientes_recepcion
AS
SELECT p.id_paciente AS patientId,
       p.nombre AS firstName, p.apellido_paterno AS lastNamePaternal, p.apellido_materno AS lastNameMaternal,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS fullName,
       CONVERT(char(10), p.fecha_nacimiento, 23) AS birthDate, p.genero AS gender, p.curp AS curp, p.telefono AS phone, p.correo_contacto AS contactEmail,
       CAST(CASE WHEN p.id_cuenta_usuario IS NULL THEN 0 ELSE 1 END AS bit) AS hasAccount,
       CAST(CASE WHEN p.activo = 1 AND ISNULL(cu.activo, 1) = 1 THEN 1 ELSE 0 END AS bit) AS isActive,
       p.fecha_creacion AS createdAt
FROM dbo.paciente AS p
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario;
GO

-- Personal que recepcion administra: doctores, recepcionistas, cajeros y tecnicos (no administradores, D-35). identifier es nulo en los tecnicos xd
CREATE OR ALTER VIEW dbo.vw_personal_recepcion
AS
SELECT e.id_empleado AS employeeId,
       CASE WHEN t.id_tecnico IS NOT NULL THEN 'technician' ELSE r.codigo END AS kind,
       e.nombre AS firstName, e.apellido_paterno AS lastNamePaternal, e.apellido_materno AS lastNameMaternal,
       e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS fullName,
       e.numero_empleado AS employeeNumber, e.curp AS curp, CONVERT(char(10), e.fecha_contratacion, 23) AS hireDate,
       e.correo_contacto AS contactEmail, e.telefono AS phone, cu.identificador_institucional AS identifier,
       CAST(CASE WHEN e.activo = 1 AND ISNULL(cu.activo, 1) = 1 THEN 1 ELSE 0 END AS bit) AS active,
       d.id_especialidad AS specialtyId, sp.nombre AS specialty, d.cedula_profesional AS professionalLicense, d.atiende_menores AS attendsMinors,
       t.id_especialidad AS laboratoryId,
       CASE WHEN t.id_tecnico IS NULL THEN NULL WHEN t.id_especialidad IS NULL THEN N'Laboratorio de Servicios generales' ELSE N'Laboratorio de ' + st.nombre END AS laboratory,
       e.fecha_creacion AS createdAt
FROM dbo.empleado AS e
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario
LEFT JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
LEFT JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
LEFT JOIN dbo.especialidad AS sp ON sp.id_especialidad = d.id_especialidad
LEFT JOIN dbo.tecnico AS t ON t.id_tecnico = e.id_empleado
LEFT JOIN dbo.especialidad AS st ON st.id_especialidad = t.id_especialidad
WHERE t.id_tecnico IS NOT NULL OR r.codigo IN ('doctor', 'receptionist', 'cashier');
GO

-- ============================================================ xd
-- Permisos (D-51): solo EXECUTE sobre los envoltorios y SELECT sobre las vistas xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_paciente_con_cuenta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_paciente_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_empleado TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_registrar_tecnico TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_pacientes_recepcion TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_personal_recepcion TO rol_portal_paciente;
-- usp_cambiar_estado_cuenta_personal ya esta concedido en 013; redefinir su _con_referencia no cambia permisos xd
GO
PRINT N'016_registro_personas: aplicada';
GO

-- ===== Origen: 017_listas_llegadas.sql ===== xd
/*
  017_listas_llegadas.sql xd
  Listas del dia de M4-C (SPEC-005, SPEC-011): el registro de llegadas de recepcion (REC-41, REC-12) y las consultas del dia del medico (MED-22, D-57) xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER y los permisos se repiten sin efecto xd
  Depende de 003 (fn_hora_local, fn_edad_paciente, fn_nombre_doctor), 008 (llegada) y 009 (fn_estado_efectivo_cita); no cambia ningun objeto existente xd
  Errores: el bloque 51050 a 51059 es de este archivo, pero esta migracion no necesita ninguno; las rutas validan la fecha con 51009 (VALIDATION_ERROR) xd
  Las funciones reciben la referencia de tiempo para probarlas con fechas fijas y no se conceden a la aplicacion; las vistas las llaman con el reloj y se conceden xd
  Sin columnas clinicas en ninguna de las dos listas (RN-14, SPEC-005/CA-13): la lista de recepcion no lee receta, resultados ni diagnostico; la del medico
  solo lee el estado de la receta para decir "Por cerrar", nunca su contenido xd
  Los servicios (solicitud_servicio) se agregan como una segunda rama UNION ALL de fn_registro_llegadas cuando exista M6; las columnas de servicio
  (service, technician) y la columna kind ya existen aqui, vacias o con 'consultation', para que la API no cambie xd
  Lecturas provisionales: ninguna nueva; el estado efectivo usa fn_estado_efectivo_cita, que ya deriva la inasistencia (D-91) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Registro de llegadas de recepcion (REC-41, REC-12): consultas de todos los periodos; la ruta filtra por localDate xd
-- ============================================================ xd
-- statusCode es el id del estado efectivo como texto (varchar(18)) para poder unir despues las claves de texto de los servicios xd
-- windowState: arrived (hay llegada); before, open o closed solo para el estado efectivo 2 (pagada) segun la ventana de 15 minutos (D-43); not_applicable en los demas xd
-- channel (REC-12): online si la agenda la hizo una cuenta de paciente, reception si la hizo recepcion, nulo en otro caso xd
CREATE OR ALTER FUNCTION dbo.fn_registro_llegadas (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT CAST('consultation' AS varchar(12)) AS kind,
       c.id_cita AS itemId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(m.es_menor AS bit) AS isMinor,
       CASE WHEN m.es_menor = 1 THEN g.id_tutor END AS guardianId,
       CASE WHEN m.es_menor = 1 THEN g.nombre_tutor END AS guardianName,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       CAST(NULL AS nvarchar(120)) AS [service],
       co.codigo AS place,
       CAST(NULL AS nvarchar(180)) AS technician,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS localDate,
       t.nombre AS shift,
       CAST(ef.id_estado AS varchar(18)) AS statusCode,
       ec.nombre AS [status],
       CAST(CASE WHEN c.precio = 0
                 OR EXISTS (SELECT 1 FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
                            WHERE lc.id_cita = c.id_cita)
                 THEN 1 ELSE 0 END AS bit) AS paid,
       CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree,
       CAST(CASE r.codigo WHEN 'patient' THEN 'online' WHEN 'receptionist' THEN 'reception' END AS varchar(10)) AS channel,
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN l.id_llegada IS NOT NULL THEN 'arrived'
                 WHEN ef.id_estado <> 2 THEN 'not_applicable'
                 WHEN @ref < DATEADD(minute, -15, c.fecha_inicio) THEN 'before'
                 WHEN @ref <= DATEADD(minute, 15, c.fecha_inicio) THEN 'open'
                 ELSE 'closed' END AS varchar(14)) AS windowState
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
JOIN dbo.turno AS t ON t.id_turno = c.id_turno
JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = c.id_cuenta_agenda
JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
CROSS APPLY (SELECT CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS es_menor) AS m
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
OUTER APPLY (SELECT TOP (1) tu.id_tutor AS id_tutor,
                    tu.nombre + N' ' + tu.apellido_paterno + ISNULL(N' ' + tu.apellido_materno, N'') AS nombre_tutor
             FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS tu ON tu.id_tutor = pt.id_tutor
             WHERE pt.id_paciente = c.id_paciente AND pt.activo = 1
             ORDER BY pt.id_paciente_tutor) AS g;
GO

CREATE OR ALTER VIEW dbo.vw_registro_llegadas
AS
SELECT kind, itemId, folio, patient, isMinor, guardianId, guardianName, doctor, [service], place, technician, startAt, endAt, localDate, shift,
       statusCode, [status], paid, isFree, channel, arrivedAt, windowState
FROM dbo.fn_registro_llegadas(CAST(SYSUTCDATETIME() AS datetime2(3)));
GO

-- ============================================================ xd
-- Consultas del dia del medico (MED-22, UI-D01, UI-D02, D-57): se filtra por identificador_doctor, como vw_solicitudes_cancelacion_doctor xd
-- consultationState: not_started (sin receta), in_progress, to_close ("Por cerrar": terminada la hora y dentro de las 24 horas), window_expired
-- (pasadas las 24 horas, lo resolvera el barrido del estado 8, bloqueado), closed (receta emitida), incomplete; not_applicable para una cita
-- cancelada, vencida o sin acudir que no tiene receta. No expone el contenido de la receta ni si se puede iniciar (MED-21 es de M5) xd
-- ============================================================ xd
CREATE OR ALTER FUNCTION dbo.fn_consultas_doctor (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.id_cita AS appointmentId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS localDate,
       co.codigo AS room,
       CAST(ef.id_estado AS varchar(18)) AS statusCode,
       ec.nombre AS [status],
       CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree,
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN rc.estado IS NULL AND ef.id_estado IN (3, 4, 5, 7) THEN 'not_applicable'
                 WHEN ef.id_estado = 8 AND rc.estado IS NULL THEN 'incomplete' -- atencion incompleta ya cerrada sin fila de receta (007) xd
                 WHEN rc.estado IS NULL THEN 'not_started'
                 WHEN rc.estado = 'issued' THEN 'closed'
                 WHEN rc.estado = 'incomplete' THEN 'incomplete'
                 WHEN @ref < c.fecha_fin THEN 'in_progress'
                 WHEN @ref < DATEADD(hour, 24, c.fecha_inicio) THEN 'to_close'
                 ELSE 'window_expired' END AS varchar(14)) AS consultationState,
       cd.identificador_institucional AS identificador_doctor
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
JOIN dbo.empleado AS ed ON ed.id_empleado = c.id_doctor
JOIN dbo.cuenta_usuario AS cd ON cd.id_cuenta_usuario = ed.id_cuenta_usuario
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
LEFT JOIN dbo.receta AS rc ON rc.id_cita = c.id_cita;
GO

CREATE OR ALTER VIEW dbo.vw_consultas_doctor
AS
SELECT appointmentId, folio, patient, isMinor, startAt, endAt, localDate, room, statusCode, [status], isFree, arrivedAt, consultationState, identificador_doctor
FROM dbo.fn_consultas_doctor(CAST(SYSUTCDATETIME() AS datetime2(3)));
GO

-- ============================================================ xd
-- Lecturas de la rubrica final (solo SQL Server; ninguna se concede a la aplicacion porque no hay ruta que las use con la sesion) xd
-- ============================================================ xd
-- "Mostrar solo las citas del Medico": recibe el nombre completo (nombre y apellidos, sin distinguir mayusculas ni acentos) y devuelve las citas atendidas
-- (estado 6, "Completada" de la rubrica) y las pendientes por atender (estado efectivo 2, pagadas). Si dos medicos tienen el mismo nombre completo,
-- devuelve las citas de ambos con su identificador institucional (decision documentada: no lanza error). Sin columnas clinicas xd
CREATE OR ALTER PROCEDURE dbo.usp_citas_por_nombre_medico
    @nombre_completo nvarchar(200)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nombre nvarchar(200) = LTRIM(RTRIM(@nombre_completo));
    IF @nombre IS NULL OR @nombre = N'' THROW 51009, N'Escriba el nombre completo del médico.', 1;
    DECLARE @ref datetime2(3) = CAST(SYSUTCDATETIME() AS datetime2(3));
    SELECT c.folio AS folio,
           dbo.fn_hora_local(c.fecha_inicio) AS fecha_hora_local,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS paciente,
           esp.nombre AS especialidad,
           co.codigo AS consultorio,
           CASE WHEN ef.id_estado = 6 THEN N'Completada' ELSE ec.nombre END AS estado,
           cd.identificador_institucional AS identificador_doctor,
           e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') AS medico
    FROM dbo.empleado AS e
    JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    JOIN dbo.cuenta_usuario AS cd ON cd.id_cuenta_usuario = e.id_cuenta_usuario
    JOIN dbo.cita AS c ON c.id_doctor = d.id_doctor
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
    WHERE ef.id_estado IN (2, 6)
      AND (e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'')) = @nombre COLLATE Latin1_General_CI_AI
    ORDER BY c.fecha_inicio, c.folio;
END;
GO

-- "Visualizar su historial de citas por parte del paciente": recibe id_paciente o el nombre completo (uno solo de los dos); devuelve todas sus citas con
-- el nombre del estado. Con un nombre repetido devuelve las de todos los pacientes con ese nombre, con su id_paciente. Sin columnas clinicas.
-- Para la sesion del paciente existe usp_listar_citas_paciente (013), que no se duplica xd
CREATE OR ALTER PROCEDURE dbo.usp_historial_citas_paciente
    @id_paciente int = NULL,
    @nombre_completo nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nombre nvarchar(200) = NULLIF(LTRIM(RTRIM(@nombre_completo)), N'');
    IF (@id_paciente IS NULL AND @nombre IS NULL) OR (@id_paciente IS NOT NULL AND @nombre IS NOT NULL)
        THROW 51009, N'Indique el identificador del paciente o su nombre completo, solo uno de los dos.', 1;
    DECLARE @ref datetime2(3) = CAST(SYSUTCDATETIME() AS datetime2(3));
    SELECT p.id_paciente AS id_paciente,
           c.folio AS folio,
           ec.nombre AS estado,
           dbo.fn_hora_local(c.fecha_inicio) AS fecha_hora_local,
           dbo.fn_nombre_doctor(c.id_doctor) AS medico,
           esp.nombre AS especialidad
    FROM dbo.paciente AS p
    JOIN dbo.cita AS c ON c.id_paciente = p.id_paciente
    CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
    JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    WHERE (@id_paciente IS NOT NULL AND p.id_paciente = @id_paciente)
       OR (@nombre IS NOT NULL AND (p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'')) = @nombre COLLATE Latin1_General_CI_AI)
    ORDER BY c.fecha_inicio, c.folio;
END;
GO

-- ============================================================ xd
-- Permisos de la aplicacion (al final, porque 006 corre antes). Solo las vistas; las funciones con referencia de tiempo no se conceden xd
-- ============================================================ xd
GRANT SELECT ON OBJECT::dbo.vw_registro_llegadas TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_consultas_doctor TO rol_portal_paciente;
GO

-- ===== Origen: 018_consultas.sql ===== xd
/*
  018_consultas.sql xd
  Consulta en curso, autoguardado con revision, cierre atomico con receta final, atencion incompleta y lecturas de la receta (modulo M5, carril L4;
  D-30, D-42, D-52, D-54, D-57, D-76, D-77, D-81, D-92, RN-45, RN-67). Se puede volver a correr: CREATE OR ALTER y cambios de esquema idempotentes xd
  Errores de este modulo (bloque 51140 a 51159 del glosario): 51140 falta la llegada, 51141 la cita no esta en estado 2, 51142 revision vieja,
  51143 no hay consulta en curso, 51144 ventana clinica cerrada, 51145 faltan campos para cerrar, 51146 declaracion de incompleta no procede,
  51147 receta no encontrada para este lector, 51150 receta o partida inmutable (disparadores), 51151 la consulta no empieza antes de la hora programada;
  51152 y 51153 son internos (mal uso del marcador interno, nombre congelado de mas de 180 caracteres) y llegan a la aplicacion como error interno.
  Se reusan 51009, 51010, 51016 y 51022 (actor de demostracion o sesion), 51019 (la cita no existe para este doctor) y 51082 (acceso al paciente) xd
  Lecturas provisionales (cada una vive en una sola funcion o predicado para que la respuesta del duenio cambie una linea):
  - MED-21 (iniciar antes de la hora): no antes del inicio programado aunque la llegada sea anticipada; fn_inicio_consulta_permitido xd
  - P-05 (limite exacto de 24 h): la ventana clinica termina a las 24 h exactas del inicio programado y el limite no se incluye; fn_ventana_clinica_abierta xd
  - Q-8 (llegada sin consulta iniciada): al vencer la ventana pasa a atencion incompleta (estado 8) sin atencion brindada; usp_aplicar_ventana_clinica xd
  - MED-07 / REC-30 (recepcion declara): solo una consulta iniciada, el dia local en que empezo la consulta (D-92) y con la ventana abierta; fn_recepcion_puede_declarar xd
  - D-92 (resolvio C-35): quien declara elige Sin atencion o Atencion parcial, tambien con una receta en curso; el caso guarda id_receta siempre que haya receta y 018
    reemplaza la CK que ataba la atencion parcial a la receta; una declaracion del sistema al terminar la ventana registra atencion parcial xd
  - C-34: el doctor lee y escribe la estatura en metros; la columna guarda centimetros xd
  - MED-04 (alergias), MED-05 (padecimientos) y MED-09 (contenido del PDF): fuera del cierre; el cierre no escribe alergias ni padecimientos xd
  - D-112: la receta lleva la duracion del tratamiento a nivel de receta (dbo.receta.duracion_tratamiento): la escribe el doctor en la consulta con el autoguardado,
    es obligatoria al emitir como diagnostico y tratamiento, se congela al cierre y sale en las lecturas de la receta emitida y en usp_recetas_emitidas_medico xd
  - Rubrica 3P: usp_recetas_emitidas_medico es solo un objeto SQL (sin GRANT ni ruta); el administrador no lee recetas emitidas por ahi, PROVISIONAL xd
  Ventana clinica: 24 h desde la hora de inicio programada. El barrido interno usp_barrer_ventana_clinica lo conecta el integrador a usp_ejecutar_barridos xd
  Orden de candados de todo escritor: agenda_citas y luego cita_<id>; la referencia de tiempo se toma despues de los candados xd
  Las recetas emitidas no se pueden cambiar ni borrar (D-30, D-76): los disparadores lo exigen aun para dbo xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Esquema xd
-- ============================================================ xd

-- Duracion del tratamiento (D-112): texto corto escrito por el doctor, obligatorio al emitir como diagnostico y tratamiento xd
IF COL_LENGTH(N'dbo.receta', N'duracion_tratamiento') IS NULL
    ALTER TABLE dbo.receta ADD duracion_tratamiento nvarchar(100) NULL;
GO

-- Las recetas emitidas antes de D-112 no tienen duracion: se completan con un texto neutral (dato de prueba de 007, no una indicacion real) antes de crear la restriccion xd
-- Solo corre si hay filas por completar;
-- en una segunda corrida ya no hay ninguna y el disparador de inmutabilidad (mas abajo) no se alcanza xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_receta_duracion_si_emitida' AND parent_object_id = OBJECT_ID(N'dbo.receta'))
BEGIN
    EXEC (N'UPDATE dbo.receta SET duracion_tratamiento = N''Según indicación médica'' WHERE estado = ''issued'' AND duracion_tratamiento IS NULL;');
    EXEC (N'ALTER TABLE dbo.receta WITH CHECK ADD CONSTRAINT ck_receta_duracion_si_emitida CHECK (NOT (estado = ''issued'') OR duracion_tratamiento IS NOT NULL);');
END;
GO

-- D-92: la atencion brindada ya no se ata a la receta (sin atencion o atencion parcial, con o sin receta en curso). Se reemplaza la CK de 001 por una que solo
-- valida los valores; idempotente y sin deshabilitar nada xd
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_caso_seguimiento_consulta_atencion_parcial_con_receta' AND parent_object_id = OBJECT_ID(N'dbo.caso_seguimiento_consulta'))
    ALTER TABLE dbo.caso_seguimiento_consulta DROP CONSTRAINT ck_caso_seguimiento_consulta_atencion_parcial_con_receta;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_caso_seguimiento_consulta_atencion_sin_ligar_receta' AND parent_object_id = OBJECT_ID(N'dbo.caso_seguimiento_consulta'))
    ALTER TABLE dbo.caso_seguimiento_consulta WITH CHECK ADD CONSTRAINT ck_caso_seguimiento_consulta_atencion_sin_ligar_receta CHECK (atencion_brindada IN ('none', 'partial'));
GO

-- ============================================================ xd
-- Funciones (cada regla abierta vive en una sola) xd
-- ============================================================ xd

-- Texto vacio o solo blancos (espacio, tabulador, salto de linea) xd
CREATE OR ALTER FUNCTION dbo.fn_texto_en_blanco (@texto nvarchar(max))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN @texto IS NULL OR LEN(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(@texto, NCHAR(9), N' '), NCHAR(13), N' '), NCHAR(10), N' ')))) = 0 THEN 1 ELSE 0 END;
END;
GO

-- Folio de la receta: RCT-AAAA-NNNNNN (PAC-06, MED-14); el anio es el local de la emision xd
CREATE OR ALTER FUNCTION dbo.fn_folio_receta (@anio int, @numero int)
RETURNS varchar(20)
AS
BEGIN
    RETURN 'RCT-' + CAST(@anio AS char(4)) + '-' + RIGHT('000000' + CAST(@numero AS varchar(10)), 6);
END;
GO

-- Fin de la ventana clinica: 24 horas desde el inicio programado (D-57) xd
CREATE OR ALTER FUNCTION dbo.fn_fin_ventana_clinica (@inicio datetime2(3))
RETURNS datetime2(3)
AS
BEGIN
    RETURN DATEADD(hour, 24, @inicio);
END;
GO

-- PROVISIONAL (P-05): la ventana esta abierta antes del instante exacto de las 24 h; el limite no se incluye xd
CREATE OR ALTER FUNCTION dbo.fn_ventana_clinica_abierta (@inicio datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN @ref < dbo.fn_fin_ventana_clinica(@inicio) THEN 1 ELSE 0 END;
END;
GO

-- PROVISIONAL (MED-21): la consulta no empieza ni se cierra antes del inicio programado (RF-16, D-24) xd
CREATE OR ALTER FUNCTION dbo.fn_inicio_consulta_permitido (@inicio datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN @ref >= @inicio THEN 1 ELSE 0 END;
END;
GO

-- D-92 (MED-07 / REC-30): recepcion declara una consulta que empezo hoy (el dia local de receta.fecha_inicio) y con la ventana de 24 h abierta xd
CREATE OR ALTER FUNCTION dbo.fn_recepcion_puede_declarar (@inicio datetime2(3), @inicio_consulta datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN CAST(dbo.fn_hora_local(@inicio_consulta) AS date) = CAST(dbo.fn_hora_local(@ref) AS date) AND dbo.fn_ventana_clinica_abierta(@inicio, @ref) = 1
                THEN 1 ELSE 0 END;
END;
GO

-- ============================================================ xd
-- Inmutabilidad (D-30, D-76: nada reabre una receta cerrada) xd
-- ============================================================ xd

-- Una receta emitida o incompleta no se actualiza y ninguna receta se borra; solo se actualiza una en curso xd
CREATE OR ALTER TRIGGER dbo.trg_receta_inmutable ON dbo.receta AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted AS d WHERE d.estado IN ('issued', 'incomplete'))
       OR (NOT EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted))
        THROW 51150, N'Una receta emitida o incompleta no se cambia ni se borra, y ninguna receta se borra.', 1;
END;
GO

-- Las lineas de una receta solo se escriben mientras la receta esta en curso xd
CREATE OR ALTER TRIGGER dbo.trg_partida_receta_inmutable ON dbo.partida_receta AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM (SELECT id_receta FROM inserted UNION SELECT id_receta FROM deleted) AS x
               JOIN dbo.receta AS r ON r.id_receta = x.id_receta WHERE r.estado <> 'in_progress')
        THROW 51150, N'Las lineas de una receta emitida o incompleta no se cambian.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_partida_servicio_receta_inmutable ON dbo.partida_servicio_receta AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM (SELECT id_receta FROM inserted UNION SELECT id_receta FROM deleted) AS x
               JOIN dbo.receta AS r ON r.id_receta = x.id_receta WHERE r.estado <> 'in_progress')
        THROW 51150, N'Las lineas de servicios de una receta emitida o incompleta no se cambian.', 1;
END;
GO

-- ============================================================ xd
-- Ayudantes internos (no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Resuelve la cuenta y el doctor activos por su identificador institucional; nulo es dato faltante (51009) y uno desconocido, inactivo o de otro rol,
-- una configuracion erronea del actor (51022, que la aplicacion trata como sesion no valida) xd
CREATE OR ALTER PROCEDURE dbo.usp_resolver_doctor_consulta
    @identificador varchar(20),
    @id_cuenta int OUTPUT,
    @id_doctor int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @identificador IS NULL THROW 51009, N'Falta el identificador del doctor.', 1;
    SELECT @id_cuenta = cu.id_cuenta_usuario, @id_doctor = d.id_doctor
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
    JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    WHERE cu.identificador_institucional = @identificador AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
    IF @id_cuenta IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
END;
GO

-- Marca una consulta incompleta (estado 8, D-81): receta en curso a incompleta, bitacora de estado, caso abierto e historial con el actor y la IP.
-- Debe llamarse dentro de una transaccion que ya tenga agenda_citas y cita_<id>; si no, es un error de programacion (51152). No crea reembolsos (D-79) xd
CREATE OR ALTER PROCEDURE dbo.usp_marcar_consulta_incompleta
    @id_cita int,
    @tipo_declara varchar(12),
    @id_cuenta int,
    @motivo nvarchar(300),
    @atencion varchar(8),
    @ip_cliente varchar(45),
    @ref datetime2(3),
    @id_caso int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @recurso nvarchar(255) = N'cita_' + CAST(@id_cita AS nvarchar(12)), @id_receta int;
    IF @@TRANCOUNT = 0
       OR ISNULL(APPLOCK_MODE('public', 'agenda_citas', 'Transaction'), 'NoLock') <> 'Exclusive'
       OR ISNULL(APPLOCK_MODE('public', @recurso, 'Transaction'), 'NoLock') <> 'Exclusive'
        THROW 51152, N'La consulta incompleta debe marcarse dentro de una transaccion con los candados de la agenda y de la cita.', 1;

    UPDATE dbo.receta SET estado = 'incomplete' WHERE id_cita = @id_cita AND estado = 'in_progress';
    SELECT @id_receta = r.id_receta FROM dbo.receta AS r WHERE r.id_cita = @id_cita AND r.estado = 'incomplete';

    UPDATE dbo.cita SET id_estado_cita = 8 WHERE id_cita = @id_cita AND id_estado_cita = 2;
    IF @@ROWCOUNT = 0 THROW 51141, N'La cita no está en estado de consulta.', 1;

    INSERT INTO dbo.bitacora_estado_cita
        (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
         id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
    SELECT c.id_cita, c.folio, @ref, 2, 8, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 0, @tipo_declara, @id_cuenta, @motivo
    FROM dbo.cita AS c WHERE c.id_cita = @id_cita;

    INSERT INTO dbo.caso_seguimiento_consulta (id_cita, id_receta, tipo_declara, id_cuenta_apertura, fecha_apertura, motivo, atencion_brindada)
    VALUES (@id_cita, @id_receta, @tipo_declara, @id_cuenta, @ref, @motivo, @atencion);
    SET @id_caso = SCOPE_IDENTITY();

    INSERT INTO dbo.bitacora_historial_consulta
        (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
         desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
    SELECT @tipo_declara, @id_cuenta, @ip_cliente, c.id_cita, c.folio, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date), CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)),
           c.id_paciente, NULL, c.id_doctor, 'incomplete', c.id_especialidad, c.id_consultorio, @ref
    FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
END;
GO

-- Aplica la ventana clinica a una cita (D-57, D-89): si la cita sigue en estado 2, la ventana cerro y hay una receta en curso, o hay llegada y ninguna
-- receta (PROVISIONAL Q-8), la marca incompleta por el sistema. @cerro = 1 avisa al llamador que debe confirmar y rechazar con 51144.
-- Requiere los dos candados, como el marcador xd
CREATE OR ALTER PROCEDURE dbo.usp_aplicar_ventana_clinica
    @id_cita int,
    @ref datetime2(3),
    @cerro bit OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @inicio datetime2(3), @estado tinyint, @hay_receta bit, @estado_receta varchar(12), @hay_llegada bit, @atencion varchar(8), @id_caso int;
    SET @cerro = 0;
    SELECT @inicio = c.fecha_inicio, @estado = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
    IF @estado <> 2 OR dbo.fn_ventana_clinica_abierta(@inicio, @ref) = 1 RETURN;
    SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
    SET @hay_llegada = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita) THEN 1 ELSE 0 END;
    IF @estado_receta = 'in_progress' SET @atencion = 'partial';
    ELSE IF @estado_receta IS NULL AND @hay_llegada = 1 SET @atencion = 'none';
    ELSE RETURN;
    EXEC dbo.usp_marcar_consulta_incompleta @id_cita = @id_cita, @tipo_declara = 'system', @id_cuenta = NULL,
        @motivo = N'La consulta no se cerró dentro de la ventana clínica de 24 horas.', @atencion = @atencion, @ip_cliente = NULL, @ref = @ref, @id_caso = @id_caso OUTPUT;
    SET @cerro = 1;
END;
GO

-- Toma los candados en el orden de M0: primero agenda_citas, luego la cita (se busca por folio con el candado global ya tomado). Con @id_doctor, una cita
-- ajena o inexistente da el mismo 51019 (no revela su existencia); sin el, una cita inexistente es 51009 xd
CREATE OR ALTER PROCEDURE dbo.usp_candados_consulta
    @folio_cita varchar(20),
    @id_doctor int,
    @id_cita int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @rc int, @recurso nvarchar(255), @id_doctor_cita int;
    EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
    IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
    SELECT @id_cita = c.id_cita, @id_doctor_cita = c.id_doctor FROM dbo.cita AS c WHERE c.folio = @folio_cita;
    IF @id_doctor IS NULL AND @id_cita IS NULL THROW 51009, N'La cita no existe.', 1;
    IF @id_doctor IS NOT NULL AND (@id_cita IS NULL OR @id_doctor_cita <> @id_doctor) THROW 51019, N'La cita no existe para este doctor.', 1;
    SET @recurso = N'cita_' + CAST(@id_cita AS nvarchar(12));
    EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
    IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
END;
GO

-- Resultado de la consulta del doctor: tres conjuntos (consulta, medicamentos, servicios). Los alias son los del contrato de la API. La revision es el
-- texto 0x... de la version de fila, que la pantalla solo devuelve tal cual. Un doctor ve aqui lo guardado de una receta en curso, emitida o incompleta xd
CREATE OR ALTER PROCEDURE dbo.usp_resultado_consulta
    @id_cita int,
    @ref datetime2(3),
    @ya_iniciada bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.folio AS folio,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
           p.fecha_nacimiento AS birthDate,
           dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) AS ageYears,
           p.genero AS gender,
           esp.nombre AS specialty,
           co.codigo AS room,
           c.fecha_inicio AS startAt,
           c.fecha_fin AS endAt,
           l.fecha_llegada AS arrivedAt,
           r.estado AS [state],
           CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) AS revision,
           r.fecha_inicio AS startedAt,
           r.fecha_ultimo_guardado AS lastSavedAt,
           dbo.fn_fin_ventana_clinica(c.fecha_inicio) AS windowEndsAt,
           CAST(CASE WHEN r.estado = 'in_progress' AND @ref >= c.fecha_fin THEN 1 ELSE 0 END AS bit) AS toClose,
           r.peso_kg AS weightKg,
           CAST(r.estatura_cm / 100.0 AS decimal(4,2)) AS heightM,
           r.hallazgos AS findings, r.diagnostico AS diagnosis, r.tratamiento AS treatment, r.duracion_tratamiento AS treatmentDuration,
           r.observaciones AS observations, r.desenlace AS outcome,
           r.folio AS prescriptionFolio, r.fecha_emision AS issuedAt,
           @ya_iniciada AS alreadyStarted
    FROM dbo.cita AS c
    JOIN dbo.receta AS r ON r.id_cita = c.id_cita
    JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
    LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
    WHERE c.id_cita = @id_cita;
    SELECT pr.numero_linea AS lineNumber, pr.texto_medicamento AS [text], pr.instrucciones AS instructions
    FROM dbo.partida_receta AS pr JOIN dbo.receta AS r ON r.id_receta = pr.id_receta WHERE r.id_cita = @id_cita ORDER BY pr.numero_linea;
    SELECT ps.numero_linea AS lineNumber, ps.texto_servicio AS [text], ps.indicacion AS indication
    FROM dbo.partida_servicio_receta AS ps JOIN dbo.receta AS r ON r.id_receta = ps.id_receta WHERE r.id_cita = @id_cita ORDER BY ps.numero_linea;
END;
GO


-- ============================================================ xd
-- Iniciar y leer la consulta xd
-- ============================================================ xd

-- Inicia la consulta de una cita del doctor: llegada registrada, estado 2, ventana abierta y no antes del inicio programado (MED-21). Es idempotente:
-- si la receta en curso ya existe, la devuelve con alreadyStarted = 1. Interno, con referencia de tiempo; no se concede xd
-- Resultado: la consulta (usp_resultado_consulta: tres conjuntos) xd
CREATE OR ALTER PROCEDURE dbo.usp_iniciar_consulta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta_doctor int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @id_paciente int, @id_expediente int;
    DECLARE @estado_receta varchar(12), @cerro bit, @numero int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta_doctor IS NULL THROW 51009, N'Faltan el folio de la cita o la cuenta del doctor.', 1;
        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        BEGIN TRANSACTION;
        EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        -- Con la ventana vencida la consulta ya es incompleta: se marca, se confirma y se rechaza (D-57, D-89) xd
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        IF @cerro = 1
        BEGIN
            COMMIT TRANSACTION;
            THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
        END;

        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio, @id_paciente = c.id_paciente FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @estado_receta = 'in_progress'
        BEGIN
            EXEC dbo.usp_resultado_consulta @id_cita = @id_cita, @ref = @ref, @ya_iniciada = 1;
            COMMIT TRANSACTION;
            RETURN;
        END;
        IF @estado_receta IS NOT NULL THROW 51143, N'La consulta ya no está en curso.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita) THROW 51140, N'Recepción aún no registra la llegada del paciente.', 1;
        -- PROVISIONAL (MED-21): no antes del inicio programado xd
        IF dbo.fn_inicio_consulta_permitido(@inicio, @ref) = 0 THROW 51151, N'La consulta no puede empezar antes de la hora programada.', 1;

        -- El expediente del paciente se crea la primera vez que lo atiende un doctor xd
        SELECT @id_expediente = em.id_expediente_medico FROM dbo.expediente_medico AS em WITH (UPDLOCK, HOLDLOCK) WHERE em.id_paciente = @id_paciente;
        IF @id_expediente IS NULL
        BEGIN
            INSERT INTO dbo.expediente_medico (id_paciente) VALUES (@id_paciente);
            SET @id_expediente = SCOPE_IDENTITY();
        END;
        INSERT INTO dbo.receta (id_cita, id_doctor, id_expediente_medico, fecha_inicio, fecha_ultimo_guardado)
        VALUES (@id_cita, @id_doctor, @id_expediente, @ref, @ref);

        EXEC dbo.usp_resultado_consulta @id_cita = @id_cita, @ref = @ref, @ya_iniciada = 0;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        SET @numero = ERROR_NUMBER();
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        -- Una llave duplicada solo puede venir de una carrera por la misma consulta xd
        IF @numero IN (2601, 2627) THROW 51143, N'La consulta ya está iniciada o cerrada.', 1;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_iniciar_consulta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_iniciar_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @fecha_referencia = NULL;
END;
GO

-- Lee la consulta del doctor asignado (en curso, emitida o incompleta). Solo ese doctor: el administrador no lee una consulta en curso ni el contenido de una
-- incompleta (D-42) y recepcion nunca ve recetas; ninguna vista concedida expone el contenido. Si la ventana vencio, primero marca la consulta (D-57) xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_consulta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta_doctor int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @estado_receta varchar(12), @cerro bit, @hay_llegada bit;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta_doctor IS NULL THROW 51009, N'Faltan el folio de la cita o la cuenta del doctor.', 1;
        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        SELECT @id_cita = c.id_cita, @estado = c.id_estado_cita, @inicio = c.fecha_inicio FROM dbo.cita AS c WHERE c.folio = @folio_cita AND c.id_doctor = @id_doctor;
        IF @id_cita IS NULL THROW 51019, N'La cita no existe para este doctor.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        SET @hay_llegada = CASE WHEN EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = @id_cita) THEN 1 ELSE 0 END;

        -- Lectura sin candados salvo que haya que marcar la consulta por la ventana vencida xd
        IF @estado = 2 AND dbo.fn_ventana_clinica_abierta(@inicio, @ref) = 0 AND (@estado_receta = 'in_progress' OR (@estado_receta IS NULL AND @hay_llegada = 1))
        BEGIN
            BEGIN TRANSACTION;
            EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
            SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
            EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
            COMMIT TRANSACTION;
            IF @cerro = 1 THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
            SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        END;
        IF @estado_receta IS NULL THROW 51143, N'No hay una consulta iniciada para esta cita.', 1;
        EXEC dbo.usp_resultado_consulta @id_cita = @id_cita, @ref = @ref, @ya_iniciada = NULL;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_obtener_consulta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_obtener_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Autoguardado con revision (D-30, RN-45) xd
-- ============================================================ xd

-- Guarda la consulta en curso en el servidor. @revision es el texto 0x... que devolvio la lectura o el guardado anterior; si otro guardado llego antes,
-- no escribe nada y lanza 51142. Reemplaza las lineas completas. No escribe historial ni cambia la cita (guardar no completa la cita) xd
-- Las lineas llegan como arreglos JSON: [{"text":"...","instructions":"..."}] y [{"text":"...","indication":"..."}], de 0 a 30 elementos xd
-- Resultado: revision (nueva) y savedAt xd
CREATE OR ALTER PROCEDURE dbo.usp_guardar_consulta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta_doctor int,
    @revision varchar(18),
    @peso_kg decimal(5,2) = NULL,
    @estatura_m decimal(4,2) = NULL,
    @hallazgos nvarchar(max) = NULL,
    @diagnostico nvarchar(max) = NULL,
    @tratamiento nvarchar(max) = NULL,
    @duracion nvarchar(100) = NULL,
    @observaciones nvarchar(max) = NULL,
    @desenlace nvarchar(4000) = NULL,
    @medicamentos nvarchar(max),
    @servicios nvarchar(max),
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @id_receta int, @estado_receta varchar(12), @cerro bit, @v binary(8);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        -- Forma de los datos, antes de abrir la transaccion (51009) xd
        IF @folio_cita IS NULL OR @id_cuenta_doctor IS NULL OR @revision IS NULL THROW 51009, N'Faltan el folio de la cita, la cuenta del doctor o la revisión.', 1;
        IF LEN(@revision) <> 18 OR LEFT(@revision, 2) COLLATE Latin1_General_BIN2 <> '0x' OR SUBSTRING(@revision, 3, 16) COLLATE Latin1_General_BIN2 LIKE '%[^0-9A-Fa-f]%'
            THROW 51009, N'La revisión no tiene el formato esperado.', 1;
        IF @peso_kg IS NOT NULL AND @peso_kg <= 0 THROW 51009, N'El peso debe ser mayor que cero.', 1;
        IF @estatura_m IS NOT NULL AND @estatura_m <= 0 THROW 51009, N'La estatura debe ser mayor que cero.', 1;
        IF LEN(@desenlace) > 300 OR LEN(@duracion) > 100 THROW 51009, N'El desenlace admite 300 caracteres y la duración 100.', 1;
        IF @medicamentos IS NULL OR ISJSON(@medicamentos) <> 1 OR LEFT(LTRIM(@medicamentos), 1) <> N'[' OR @servicios IS NULL OR ISJSON(@servicios) <> 1 OR LEFT(LTRIM(@servicios), 1) <> N'['
            THROW 51009, N'Los medicamentos y los servicios deben ser arreglos JSON.', 1;
        IF (SELECT COUNT(*) FROM OPENJSON(@medicamentos)) > 30 OR (SELECT COUNT(*) FROM OPENJSON(@servicios)) > 30
            THROW 51009, N'Se admiten hasta 30 medicamentos y 30 servicios.', 1;
        -- JSON_VALUE da nulo si el texto pasa de 4000 caracteres o no es una cadena: cuenta como en blanco y se rechaza xd
        IF EXISTS (SELECT 1 FROM OPENJSON(@medicamentos) AS j CROSS APPLY (SELECT JSON_VALUE(j.value, '$.text') AS t, JSON_VALUE(j.value, '$.instructions') AS i) AS x
                   WHERE dbo.fn_texto_en_blanco(x.t) = 1 OR dbo.fn_texto_en_blanco(x.i) = 1 OR LEN(LTRIM(RTRIM(x.t))) > 200 OR LEN(LTRIM(RTRIM(x.i))) > 300)
            THROW 51009, N'Cada medicamento lleva nombre (hasta 200 caracteres) e instrucciones (hasta 300).', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@servicios) AS j CROSS APPLY (SELECT JSON_VALUE(j.value, '$.text') AS t, JSON_VALUE(j.value, '$.indication') AS i) AS x
                   WHERE dbo.fn_texto_en_blanco(x.t) = 1 OR dbo.fn_texto_en_blanco(x.i) = 1 OR LEN(LTRIM(RTRIM(x.t))) > 200 OR LEN(LTRIM(RTRIM(x.i))) > 300)
            THROW 51009, N'Cada servicio indicado lleva texto (hasta 200 caracteres) e indicación (hasta 300).', 1;
        SET @v = CONVERT(binary(8), @revision, 1);

        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        BEGIN TRANSACTION;
        EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        IF @cerro = 1
        BEGIN
            COMMIT TRANSACTION;
            THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
        END;
        SELECT @estado = c.id_estado_cita FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @id_receta = r.id_receta, @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @id_receta IS NULL OR @estado_receta <> 'in_progress' THROW 51143, N'No hay una consulta en curso para esta cita.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;

        -- El UPDATE condicional va siempre primero: la version de fila cambia en cada guardado aunque solo cambien las lineas xd
        UPDATE dbo.receta
        SET peso_kg = @peso_kg,
            estatura_cm = CAST(@estatura_m * 100 AS decimal(5,1)),
            hallazgos = NULLIF(LTRIM(RTRIM(@hallazgos)), N''),
            diagnostico = NULLIF(LTRIM(RTRIM(@diagnostico)), N''),
            tratamiento = NULLIF(LTRIM(RTRIM(@tratamiento)), N''),
            duracion_tratamiento = NULLIF(LTRIM(RTRIM(@duracion)), N''),
            observaciones = NULLIF(LTRIM(RTRIM(@observaciones)), N''),
            desenlace = NULLIF(LTRIM(RTRIM(@desenlace)), N''),
            fecha_ultimo_guardado = @ref
        WHERE id_receta = @id_receta AND estado = 'in_progress' AND version_fila = @v;
        IF @@ROWCOUNT = 0 THROW 51142, N'No se guardó: hay una versión más reciente de la consulta.', 1;

        DELETE FROM dbo.partida_receta WHERE id_receta = @id_receta;
        DELETE FROM dbo.partida_servicio_receta WHERE id_receta = @id_receta;
        INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones)
        SELECT @id_receta, CAST(CAST(j.[key] AS int) + 1 AS smallint), LTRIM(RTRIM(JSON_VALUE(j.value, '$.text'))), LTRIM(RTRIM(JSON_VALUE(j.value, '$.instructions')))
        FROM OPENJSON(@medicamentos) AS j;
        INSERT INTO dbo.partida_servicio_receta (id_receta, numero_linea, texto_servicio, indicacion)
        SELECT @id_receta, CAST(CAST(j.[key] AS int) + 1 AS smallint), LTRIM(RTRIM(JSON_VALUE(j.value, '$.text'))), LTRIM(RTRIM(JSON_VALUE(j.value, '$.indication')))
        FROM OPENJSON(@servicios) AS j;

        SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) AS revision, r.fecha_ultimo_guardado AS savedAt FROM dbo.receta AS r WHERE r.id_receta = @id_receta;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_guardar_consulta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20),
    @revision varchar(18),
    @peso_kg decimal(5,2) = NULL,
    @estatura_m decimal(4,2) = NULL,
    @hallazgos nvarchar(max) = NULL,
    @diagnostico nvarchar(max) = NULL,
    @tratamiento nvarchar(max) = NULL,
    @duracion nvarchar(100) = NULL,
    @observaciones nvarchar(max) = NULL,
    @desenlace nvarchar(4000) = NULL,
    @medicamentos nvarchar(max),
    @servicios nvarchar(max)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_guardar_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @revision = @revision, @peso_kg = @peso_kg,
        @estatura_m = @estatura_m, @hallazgos = @hallazgos, @diagnostico = @diagnostico, @tratamiento = @tratamiento, @duracion = @duracion,
        @observaciones = @observaciones, @desenlace = @desenlace, @medicamentos = @medicamentos, @servicios = @servicios, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Cierre atomico: la receta final (D-30, D-76, RN-45) xd
-- ============================================================ xd

-- Cierra la consulta: crea la receta final con folio RCT, congela los datos del doctor y del paciente, pasa la cita de 2 a 6, escribe la bitacora de estado
-- y el historial de consultas con la IP, todo o nada. Nada reabre una receta cerrada (51143 al repetir). Orden de las comprobaciones: ventana (51144),
-- consulta en curso (51143), estado de la cita (51141), revision (51142: una pestania vieja recarga primero), inicio programado (51151, MED-21) y
-- campos obligatorios (51145: diagnostico, tratamiento, duracion (D-112) y desenlace; los medicamentos no son obligatorios) xd
-- Resultado: prescriptionFolio, issuedAt, appointmentFolio y appointmentStatus xd
CREATE OR ALTER PROCEDURE dbo.usp_cerrar_consulta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta_doctor int,
    @revision varchar(18),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @cerro bit, @v binary(8);
    DECLARE @id_receta int, @estado_receta varchar(12), @version binary(8), @dx nvarchar(max), @tx nvarchar(max), @desenlace nvarchar(300), @dur nvarchar(100);
    DECLARE @numero int, @folio varchar(20), @nombre_doctor nvarchar(200), @cedula varchar(20), @nombre_paciente nvarchar(240), @edad int, @faltan nvarchar(200);
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta_doctor IS NULL OR @revision IS NULL THROW 51009, N'Faltan el folio de la cita, la cuenta del doctor o la revisión.', 1;
        IF LEN(@revision) <> 18 OR LEFT(@revision, 2) COLLATE Latin1_General_BIN2 <> '0x' OR SUBSTRING(@revision, 3, 16) COLLATE Latin1_General_BIN2 LIKE '%[^0-9A-Fa-f]%'
            THROW 51009, N'La revisión no tiene el formato esperado.', 1;
        SET @v = CONVERT(binary(8), @revision, 1);
        SELECT @id_doctor = d.id_doctor
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
        WHERE cu.id_cuenta_usuario = @id_cuenta_doctor AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
        IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;

        BEGIN TRANSACTION;
        EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        IF @cerro = 1
        BEGIN
            COMMIT TRANSACTION;
            THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
        END;
        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @id_receta = r.id_receta, @estado_receta = r.estado, @version = r.version_fila, @dx = r.diagnostico, @tx = r.tratamiento, @desenlace = r.desenlace, @dur = r.duracion_tratamiento
        FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @id_receta IS NULL OR @estado_receta <> 'in_progress' THROW 51143, N'No hay una consulta en curso para esta cita.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;
        IF @version <> @v THROW 51142, N'No se cerró: hay una versión más reciente de la consulta.', 1;
        -- PROVISIONAL (MED-21): tampoco se cierra antes del inicio programado (RF-16) xd
        IF dbo.fn_inicio_consulta_permitido(@inicio, @ref) = 0 THROW 51151, N'La consulta no puede cerrarse antes de la hora programada.', 1;
        SET @faltan = CONCAT(CASE WHEN dbo.fn_texto_en_blanco(@dx) = 1 THEN N'diagnóstico, ' END,
                             CASE WHEN dbo.fn_texto_en_blanco(@tx) = 1 THEN N'tratamiento, ' END,
                             CASE WHEN dbo.fn_texto_en_blanco(@dur) = 1 THEN N'duración, ' END,
                             CASE WHEN dbo.fn_texto_en_blanco(@desenlace) = 1 THEN N'desenlace, ' END);
        IF LEN(@faltan) > 0 THROW 51145, N'Para cerrar la consulta faltan diagnóstico, tratamiento, duración o desenlace.', 1;

        -- Datos congelados: nunca se recortan en silencio xd
        SELECT @nombre_doctor = dbo.fn_nombre_doctor(d.id_doctor), @cedula = d.cedula_profesional FROM dbo.doctor AS d WHERE d.id_doctor = @id_doctor;
        SELECT @nombre_paciente = p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N''),
               @edad = dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date))
        FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE c.id_cita = @id_cita;
        IF LEN(@nombre_doctor) > 180 OR LEN(@nombre_paciente) > 180 THROW 51153, N'Un nombre por congelar pasa de 180 caracteres.', 1;

        SET @numero = NEXT VALUE FOR dbo.seq_folio_receta;
        SET @folio = dbo.fn_folio_receta(YEAR(dbo.fn_hora_local(@ref)), @numero);
        UPDATE dbo.receta
        SET estado = 'issued', folio = @folio, fecha_emision = @ref,
            nombre_doctor_congelado = @nombre_doctor, cedula_doctor_congelada = @cedula, nombre_paciente_congelado = @nombre_paciente, edad_paciente_anios = @edad
        WHERE id_receta = @id_receta AND estado = 'in_progress' AND version_fila = @v;
        IF @@ROWCOUNT = 0 THROW 51142, N'No se cerró: hay una versión más reciente de la consulta.', 1;

        UPDATE dbo.cita SET id_estado_cita = 6 WHERE id_cita = @id_cita AND id_estado_cita = 2;
        IF @@ROWCOUNT = 0 THROW 51141, N'La cita no está en estado de consulta.', 1;

        INSERT INTO dbo.bitacora_estado_cita
            (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
             id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
        SELECT c.id_cita, c.folio, @ref, 2, 6, c.fecha_inicio, c.id_especialidad, c.precio, c.id_politica_cancelacion, 0, 'doctor', @id_cuenta_doctor,
               N'Consulta cerrada con receta emitida.'
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        INSERT INTO dbo.bitacora_historial_consulta
            (tipo_actor, id_cuenta_actor, ip_cliente, id_cita, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, id_doctor,
             desenlace_consulta, id_especialidad, id_consultorio, fecha_registro)
        SELECT 'doctor', @id_cuenta_doctor, @ip_cliente, c.id_cita, c.folio, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date), CAST(dbo.fn_hora_local(c.fecha_inicio) AS time(0)),
               c.id_paciente, @folio, c.id_doctor, 'completed', c.id_especialidad, c.id_consultorio, @ref
        FROM dbo.cita AS c WHERE c.id_cita = @id_cita;

        SELECT @folio AS prescriptionFolio, @ref AS issuedAt, c.folio AS appointmentFolio, ec.nombre AS appointmentStatus
        FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_cerrar_consulta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20),
    @revision varchar(18),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_cerrar_consulta_con_referencia @folio_cita = @folio_cita, @id_cuenta_doctor = @cuenta, @revision = @revision, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Atencion incompleta declarada (D-92, D-81) xd
-- ============================================================ xd

-- Declara incompleta una consulta iniciada, por el doctor asignado (@tipo 'doctor') o por recepcion (@tipo 'receptionist', PROVISIONAL MED-07).
-- La cita pasa a estado 8 y se abre el caso; no se crean reembolsos (D-79). Con receta en curso procede sin atencion o con atencion parcial (D-92);
-- sin consulta iniciada no procede (51146; la llegada sin consulta la resuelve el barrido al vencer la ventana, Q-8). Interno; no se concede xd
-- Resultado: caseId, appointmentFolio, appointmentStatus xd
CREATE OR ALTER PROCEDURE dbo.usp_declarar_consulta_incompleta_con_referencia
    @folio_cita varchar(20),
    @id_cuenta int,
    @tipo varchar(12),
    @motivo nvarchar(4000),
    @atencion varchar(8),
    @ip_cliente varchar(45) = NULL,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @ref datetime2(3), @id_doctor int, @id_cita int, @estado tinyint, @inicio datetime2(3), @cerro bit, @estado_receta varchar(12), @id_caso int, @valida int;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @folio_cita IS NULL OR @id_cuenta IS NULL OR @tipo NOT IN ('doctor', 'receptionist') THROW 51009, N'Faltan el folio de la cita o la cuenta.', 1;
        SET @motivo = LTRIM(RTRIM(@motivo));
        IF dbo.fn_texto_en_blanco(@motivo) = 1 THROW 51009, N'El motivo de la declaración es obligatorio.', 1;
        IF LEN(@motivo) > 300 THROW 51009, N'El motivo no puede pasar de 300 caracteres.', 1;
        IF @atencion IS NULL OR @atencion NOT IN ('none', 'partial') THROW 51009, N'La atención brindada debe ser none o partial.', 1;

        IF @tipo = 'doctor'
        BEGIN
            SELECT @id_doctor = d.id_doctor
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
            WHERE cu.id_cuenta_usuario = @id_cuenta AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
            IF @id_doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
        END
        ELSE
        BEGIN
            SELECT @valida = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
            WHERE cu.id_cuenta_usuario = @id_cuenta AND cu.activo = 1 AND r.codigo = 'receptionist';
            IF @valida IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
        END;

        BEGIN TRANSACTION;
        EXEC dbo.usp_candados_consulta @folio_cita = @folio_cita, @id_doctor = @id_doctor, @id_cita = @id_cita OUTPUT;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id_cita, @ref = @ref, @cerro = @cerro OUTPUT;
        IF @cerro = 1
        BEGIN
            COMMIT TRANSACTION;
            THROW 51144, N'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.', 1;
        END;
        SELECT @estado = c.id_estado_cita, @inicio = c.fecha_inicio FROM dbo.cita AS c WHERE c.id_cita = @id_cita;
        SELECT @estado_receta = r.estado FROM dbo.receta AS r WHERE r.id_cita = @id_cita;
        IF @estado_receta IS NOT NULL AND @estado_receta <> 'in_progress' THROW 51143, N'La consulta ya no está en curso.', 1;
        IF @estado <> 2 THROW 51141, N'La cita no está en estado de consulta.', 1;
        IF @estado_receta IS NULL THROW 51146, N'No hay una consulta iniciada que declarar incompleta.', 1;
        IF @tipo = 'receptionist' AND dbo.fn_recepcion_puede_declarar(@inicio, (SELECT r.fecha_inicio FROM dbo.receta AS r WHERE r.id_cita = @id_cita), @ref) = 0
            THROW 51146, N'Recepción declara solo consultas iniciadas el día de la cita y dentro de la ventana clínica.', 1;

        EXEC dbo.usp_marcar_consulta_incompleta @id_cita = @id_cita, @tipo_declara = @tipo, @id_cuenta = @id_cuenta, @motivo = @motivo, @atencion = @atencion,
            @ip_cliente = @ip_cliente, @ref = @ref, @id_caso = @id_caso OUTPUT;

        SELECT @id_caso AS caseId, c.folio AS appointmentFolio, ec.nombre AS appointmentStatus
        FROM dbo.cita AS c JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = c.id_estado_cita WHERE c.id_cita = @id_cita;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_declarar_consulta_incompleta
    @folio_cita varchar(20),
    @identificador_doctor varchar(20),
    @motivo nvarchar(4000),
    @atencion varchar(8),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = @folio_cita, @id_cuenta = @cuenta, @tipo = 'doctor', @motivo = @motivo,
        @atencion = @atencion, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_declarar_consulta_incompleta_recepcion
    @folio_cita varchar(20),
    @identificador_recepcion varchar(20),
    @motivo nvarchar(4000),
    @atencion varchar(8),
    @ip_cliente varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    IF @identificador_recepcion IS NOT NULL
        SELECT @cuenta = cu.id_cuenta_usuario
        FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
        WHERE cu.identificador_institucional = @identificador_recepcion AND cu.activo = 1 AND r.codigo = 'receptionist';
    IF @identificador_recepcion IS NULL THROW 51009, N'Falta el identificador de la recepcionista.', 1;
    IF @cuenta IS NULL THROW 51016, N'La cuenta de recepción configurada no está disponible.', 1;
    EXEC dbo.usp_declarar_consulta_incompleta_con_referencia @folio_cita = @folio_cita, @id_cuenta = @cuenta, @tipo = 'receptionist', @motivo = @motivo,
        @atencion = @atencion, @ip_cliente = @ip_cliente, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Barrido de la ventana clinica (D-57; P-05 y Q-8 provisionales) xd
-- ============================================================ xd

-- Interno; no se concede. Marca incompleta, por el sistema, toda cita en estado 2 cuya ventana de 24 h ya cerro y que tiene una receta en curso (atencion
-- parcial) o una llegada sin consulta iniciada (Q-8, sin atencion). Lo conecta el integrador a usp_ejecutar_barridos: EXEC dbo.usp_barrer_ventana_clinica
-- @fecha_referencia = @ref, @marcadas = @incompletas OUTPUT. Una segunda corrida marca cero. Toma agenda_citas y luego cada cita, como los demas escritores xd
CREATE OR ALTER PROCEDURE dbo.usp_barrer_ventana_clinica
    @fecha_referencia datetime2(3) = NULL,
    @marcadas int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @propia bit = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @rc int, @ref datetime2(3), @id int, @recurso nvarchar(255), @cerro bit;
    DECLARE @pend TABLE (id_cita int NOT NULL PRIMARY KEY);
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
        IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());
        SET @marcadas = 0;
        INSERT INTO @pend (id_cita)
        SELECT c.id_cita FROM dbo.cita AS c
        WHERE c.id_estado_cita = 2 AND dbo.fn_ventana_clinica_abierta(c.fecha_inicio, @ref) = 0
          AND (EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita AND r.estado = 'in_progress')
               OR (NOT EXISTS (SELECT 1 FROM dbo.receta AS r WHERE r.id_cita = c.id_cita) AND EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)));
        SELECT @id = MIN(id_cita) FROM @pend;
        WHILE @id IS NOT NULL
        BEGIN
            SET @recurso = N'cita_' + CAST(@id AS nvarchar(12));
            EXEC @rc = sys.sp_getapplock @Resource = @recurso, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
            IF @rc < 0 THROW 51010, N'La agenda está ocupada, intenta de nuevo.', 1;
            EXEC dbo.usp_aplicar_ventana_clinica @id_cita = @id, @ref = @ref, @cerro = @cerro OUTPUT;
            IF @cerro = 1 SET @marcadas += 1;
            SELECT @id = MIN(id_cita) FROM @pend WHERE id_cita > @id;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ============================================================ xd
-- Lecturas de la receta final xd
-- ============================================================ xd

-- Resultado de una receta emitida: tres conjuntos (receta, medicamentos, servicios indicados como texto, D-77). Interno xd
CREATE OR ALTER PROCEDURE dbo.usp_resultado_receta
    @id_receta int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT r.folio AS prescriptionFolio, r.fecha_emision AS issuedAt, c.folio AS appointmentFolio, esp.nombre AS specialty,
           r.nombre_doctor_congelado AS doctor, r.cedula_doctor_congelada AS doctorLicense,
           r.nombre_paciente_congelado AS patient, r.edad_paciente_anios AS patientAgeYears,
           r.peso_kg AS weightKg, CAST(r.estatura_cm / 100.0 AS decimal(4,2)) AS heightM,
           r.hallazgos AS findings, r.diagnostico AS diagnosis, r.tratamiento AS treatment, r.duracion_tratamiento AS treatmentDuration, r.observaciones AS observations
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    WHERE r.id_receta = @id_receta;
    SELECT pr.numero_linea AS lineNumber, pr.texto_medicamento AS [text], pr.instrucciones AS instructions
    FROM dbo.partida_receta AS pr WHERE pr.id_receta = @id_receta ORDER BY pr.numero_linea;
    SELECT ps.numero_linea AS lineNumber, ps.texto_servicio AS [text], ps.indicacion AS indication
    FROM dbo.partida_servicio_receta AS ps WHERE ps.id_receta = @id_receta ORDER BY ps.numero_linea;
END;
GO

-- Lista de las recetas finales del paciente, o de su menor con tutor activo (RN-67). Sin acceso al paciente: 51082 como las demas lecturas xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_recetas_paciente
    @id_cuenta_actor int,
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan la cuenta o el paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51082, N'No tiene acceso a este paciente.', 1;
    SELECT c.folio AS appointmentFolio, r.folio AS prescriptionFolio, r.fecha_emision AS issuedAt, r.nombre_doctor_congelado AS doctor, esp.nombre AS specialty
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.especialidad AS esp ON esp.id_especialidad = c.id_especialidad
    WHERE c.id_paciente = @id_paciente AND r.estado = 'issued'
    ORDER BY r.fecha_emision DESC, r.id_receta DESC;
END;
GO

-- Una receta final del paciente (o de su menor con tutor activo). Una receta ajena, inexistente, en curso o incompleta da el mismo 51147, sin revelar si
-- existe (RN-67). Acepta el folio de la receta (RCT-...) o el de la cita (CIT-...). No registra la lectura (P-12) xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_receta_paciente
    @id_cuenta_actor int,
    @id_paciente int,
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_receta int;
    IF @id_cuenta_actor IS NULL OR @id_paciente IS NULL OR @folio IS NULL THROW 51009, N'Faltan la cuenta, el paciente o el folio.', 1;
    SELECT @id_receta = r.id_receta
    FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    WHERE (r.folio = @folio OR c.folio = @folio) AND r.estado = 'issued' AND c.id_paciente = @id_paciente
      AND EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente));
    IF @id_receta IS NULL THROW 51147, N'La receta no existe.', 1;
    EXEC dbo.usp_resultado_receta @id_receta = @id_receta;
END;
GO

-- Una receta final propia del doctor (por el folio de la receta o el de la cita), para verla o descargarla como PDF; la ajena o la que no esta emitida
-- da 51147 xd
CREATE OR ALTER PROCEDURE dbo.usp_obtener_receta_doctor
    @identificador_doctor varchar(20),
    @folio varchar(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int, @doctor int, @id_receta int;
    EXEC dbo.usp_resolver_doctor_consulta @identificador = @identificador_doctor, @id_cuenta = @cuenta OUTPUT, @id_doctor = @doctor OUTPUT;
    IF @folio IS NULL THROW 51009, N'Falta el folio.', 1;
    SELECT @id_receta = r.id_receta FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    WHERE (r.folio = @folio OR c.folio = @folio) AND r.estado = 'issued' AND r.id_doctor = @doctor;
    IF @id_receta IS NULL THROW 51147, N'La receta no existe para este doctor.', 1;
    EXEC dbo.usp_resultado_receta @id_receta = @id_receta;
END;
GO

-- Rubrica 3P: todas las recetas EMITIDAS de un medico (issuedAt en hora local, porque se lee en SSMS), por su cedula profesional o por su nombre completo (con o sin titulo). Solo un objeto SQL: sin GRANT
-- ni ruta (la lee quien tiene acceso a SQL Server). Una fila por medicamento (un registro por medicamento); una receta sin medicamentos sale con una fila de
-- medicamento nulo. Los datos son los congelados al emitir (doctor, cedula, paciente) mas diagnostico, tratamiento y observaciones. Nunca devuelve una
-- consulta en curso ni una incompleta. PROVISIONAL: si el administrador ve recetas emitidas por esta via queda por decidir (D-42) xd
CREATE OR ALTER PROCEDURE dbo.usp_recetas_emitidas_medico
    @cedula varchar(20) = NULL,
    @nombre_completo nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @nombre_completo = NULLIF(LTRIM(RTRIM(@nombre_completo)), N'');
    SET @cedula = NULLIF(LTRIM(RTRIM(@cedula)), '');
    IF @nombre_completo IS NULL AND @cedula IS NULL THROW 51009, N'Indique la cédula del médico o su nombre completo.', 1;
    SELECT r.folio AS prescriptionFolio, dbo.fn_hora_local(r.fecha_emision) AS issuedAt, c.folio AS appointmentFolio, r.nombre_paciente_congelado AS patient, r.edad_paciente_anios AS patientAgeYears,
           r.nombre_doctor_congelado AS doctor, r.cedula_doctor_congelada AS doctorLicense, r.diagnostico AS diagnosis,
           pr.numero_linea AS lineNumber, pr.texto_medicamento AS medication, pr.instrucciones AS instructions,
           r.tratamiento AS treatment, r.duracion_tratamiento AS treatmentDuration, r.observaciones AS observations
    FROM dbo.receta AS r
    JOIN dbo.cita AS c ON c.id_cita = r.id_cita
    JOIN dbo.empleado AS e ON e.id_empleado = r.id_doctor
    LEFT JOIN dbo.partida_receta AS pr ON pr.id_receta = r.id_receta
    WHERE r.estado = 'issued'
      AND ((@cedula IS NOT NULL AND r.cedula_doctor_congelada = @cedula)
           OR (@nombre_completo IS NOT NULL AND (r.nombre_doctor_congelado = @nombre_completo
                OR e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'') = @nombre_completo)))
    ORDER BY r.fecha_emision DESC, r.id_receta DESC, pr.numero_linea;
END;
GO

-- ============================================================ xd
-- Vista de recepcion (sin contenido clinico) xd
-- ============================================================ xd

-- Consultas en curso para que recepcion pueda declararlas incompletas: folio, paciente, doctor y horas; nunca diagnostico, hallazgos ni lineas xd
CREATE OR ALTER VIEW dbo.vw_consultas_en_curso_recepcion
AS
SELECT c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       co.codigo AS room,
       c.fecha_inicio AS startAt,
       r.fecha_inicio AS startedAt,
       dbo.fn_fin_ventana_clinica(c.fecha_inicio) AS windowEndsAt,
       CAST(CASE WHEN c.id_estado_cita = 2 AND dbo.fn_recepcion_puede_declarar(c.fecha_inicio, r.fecha_inicio, SYSUTCDATETIME()) = 1 THEN 1 ELSE 0 END AS bit) AS canDeclare
FROM dbo.receta AS r
JOIN dbo.cita AS c ON c.id_cita = r.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
WHERE r.estado = 'in_progress';
GO

-- ============================================================ xd
-- Permisos xd
-- ============================================================ xd

-- Solo los procedimientos publicos y la vista; ningun permiso sobre tablas. Los procedimientos internos (_con_referencia, marcador, ventana, barrido,
-- resultados y candados) y usp_recetas_emitidas_medico (SQL Server) no se conceden xd
GRANT EXECUTE ON OBJECT::dbo.usp_iniciar_consulta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_consulta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_guardar_consulta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cerrar_consulta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_declarar_consulta_incompleta TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_declarar_consulta_incompleta_recepcion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_recetas_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_receta_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_obtener_receta_doctor TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_consultas_en_curso_recepcion TO rol_portal_paciente;
-- La aplicacion no lee ni escribe las tablas de la receta; solo los procedimientos (D-30, D-42, RN-67) xd
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.receta TO rol_portal_paciente;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.partida_receta TO rol_portal_paciente;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.partida_servicio_receta TO rol_portal_paciente;
GO

-- ===== Origen: 019_servicios.sql ===== xd
/*
  019_servicios.sql xd
  Servicios, parte compartida y en linea (carril servicios-a, 2026-12-06): el esquema de D-94 (E1 a E8 de la nota de diseno de D-94, seccion 2.3; E9 no se agrega), las
  funciones compartidas, el paso de incidencias del sistema (P4, D-105), las guardas y la bandera del catalogo (011, D-94 punto 2, D-108), la compra en
  linea pagada en el mismo paso y las lecturas del paciente (M6; D-83, D-96), y la llegada con tecnico, el barrido de realizacion y el resultado simulado
  (D-84, D-110, D-48, D-100). La compra en el hospital, el cobro en caja, la reprogramacion y la revision de incidencias son de 021 (D-94, PR-C) xd
  Se puede volver a correr: los cambios de esquema son idempotentes y todo lo demas se crea con CREATE OR ALTER xd
  Errores de negocio nuevos: solo el bloque 51160 a 51179 (glosario.md, "Registro de errores"); internos 50020 (la migracion se detiene: hay datos que
  no cumplen E6) y 50022 (P4 llamado sin una transaccion con agenda_citas), con el significado de la nota de diseno de D-94 (seccion 3.6) xd
  Reglas: D-83, D-84, D-94, D-96, D-100, D-105 a D-111; RN-22, RN-33, RN-35, RN-36, RN-39, RN-48, RN-50, RN-51, RN-65, RN-68; SPEC-003 y SPEC-007 xd
  Lecturas PROVISIONALES (nunca decisiones; cada una lleva su id en el codigo):
    PROVISIONAL (RN-39): una compra que recepcion registra nace pending_collection con la bandera encendida y to_perform con la bandera apagada xd
    PROVISIONAL (D-109): una compra prepagada no cobrada pasado inicio + 15 no llega a No acudio; queda pending_collection con la etiqueta derivada
      "Cobro vencido" xd
    PROVISIONAL (P-07): una venta con la anulacion aprobada sigue contando como pagada (igual que D-118) xd
    PROVISIONAL (P-24): un servicio cabe en un solo turno; 13:30 y 20:30 no se ofrecen xd
    PROVISIONAL (A-1 de la nota de M6): el siguiente espacio es el estrictamente posterior a la referencia xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- 0. Comprobaciones previas (antes de cualquier cambio de esquema), patron de 012 xd
-- ============================================================ xd

-- E6: una reserva del hospital la hace una recepcionista o un cajero.
-- THROW termina solo este lote; el siguiente repite la comprobacion y apaga la ejecucion xd
IF EXISTS (SELECT 1 FROM dbo.reserva_servicio AS r
           JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = r.id_cuenta_reserva
           JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
           WHERE r.canal_reserva = 'cashier' AND ro.codigo NOT IN ('receptionist', 'cashier'))
    THROW 50020, N'Hay reservas del hospital hechas por una cuenta que no es de recepcion ni de caja; corrija los datos antes de migrar.', 1;
GO
DECLARE @detener bit = 0;
IF EXISTS (SELECT 1 FROM dbo.reserva_servicio AS r
           JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = r.id_cuenta_reserva
           JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
           WHERE r.canal_reserva = 'cashier' AND ro.codigo NOT IN ('receptionist', 'cashier'))
    SET @detener = 1;
IF @detener = 1
BEGIN
    -- Igual que 012: nunca SET NOEXEC OFF aqui, para no deshacer la guarda de 001 dentro de hospital_completo.sql xd
    PRINT N'019 se detiene antes de cualquier cambio de esquema: corrija los datos que reporto el lote anterior. xd';
    SET NOEXEC ON;
END;
GO

-- ============================================================ xd
-- 1. Esquema (E1 a E8 de la nota de diseno de D-94, mas el laboratorio de 100 caracteres y dos indices de M6) xd
-- ============================================================ xd

-- E1: servicio.se_paga_antes ("Se paga antes de realizarse", D-94 punto 2); las filas existentes toman 1, la semantica de D-83 xd
-- La sesion recuerda si la columna nace en esta corrida, para aplicar una sola vez los datos de prueba de D-111 (seccion 6) xd
IF COL_LENGTH(N'dbo.servicio', N'se_paga_antes') IS NULL
BEGIN
    ALTER TABLE dbo.servicio ADD se_paga_antes bit NOT NULL CONSTRAINT df_servicio_se_paga_antes DEFAULT 1;
    EXEC sys.sp_set_session_context @key = N'servicios_a_bandera_nueva', @value = 1;
END;
GO
-- D-108: el servicio personalizado siempre se paga en la venta que lo agrega, asi que su bandera queda fija en 1 xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_servicio_personalizado_paga_antes' AND parent_object_id = OBJECT_ID(N'dbo.servicio'))
    EXEC (N'ALTER TABLE dbo.servicio WITH CHECK ADD CONSTRAINT ck_servicio_personalizado_paga_antes CHECK (es_personalizado = 0 OR se_paga_antes = 1);');
GO

-- E2: turno.caja_vende_servicios (D-94 punto 1; D-106): la caja de noche vende solo medicamentos. Una sola marca rige los dos predicados de noche xd
IF COL_LENGTH(N'dbo.turno', N'caja_vende_servicios') IS NULL
    ALTER TABLE dbo.turno ADD caja_vende_servicios bit NOT NULL CONSTRAINT df_turno_caja_vende_servicios DEFAULT 1;
GO
EXEC (N'UPDATE dbo.turno SET caja_vende_servicios = 0 WHERE codigo = ''night'' AND caja_vende_servicios = 1;');
GO
-- El catalogo de turnos es fijo (IQ-06): la noche nunca vende servicios en caja xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_turno_caja_noche' AND parent_object_id = OBJECT_ID(N'dbo.turno'))
    EXEC (N'ALTER TABLE dbo.turno WITH CHECK ADD CONSTRAINT ck_turno_caja_noche CHECK (codigo <> ''night'' OR caja_vende_servicios = 0);');
GO

-- E4: el horario de una solicitud puede ser nulo (CAJ-05, D-110: el servicio que agrega la caja recibe su horario al llegar). Las CHECK y la FK
-- que nombran esas columnas se quitan, la columna se vuelve nula y se crean de nuevo con el mismo nombre y la misma regla xd
IF COLUMNPROPERTY(OBJECT_ID(N'dbo.solicitud_servicio'), N'fecha_inicio_programado', 'AllowsNull') = 0
BEGIN
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_inicio_rejilla;
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_fin_una_hora;
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_desenlace_realizado;
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_desenlace_no_acudio;
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS fk_solicitud_servicio_id_turno_programado;
    ALTER TABLE dbo.solicitud_servicio ALTER COLUMN fecha_inicio_programado datetime2(3) NULL;
    ALTER TABLE dbo.solicitud_servicio ALTER COLUMN fecha_fin_programado datetime2(3) NULL;
    ALTER TABLE dbo.solicitud_servicio ALTER COLUMN id_turno_programado tinyint NULL;
END;
GO
-- Laboratorio de hasta 100 caracteres: "Laboratorio de " mas un nombre de especialidad de 80 no cabia en 80 (S2 de la nota de M6) xd
IF COL_LENGTH(N'dbo.solicitud_servicio', N'nombre_laboratorio_congelado') = 160
    ALTER TABLE dbo.solicitud_servicio ALTER COLUMN nombre_laboratorio_congelado nvarchar(100) NOT NULL;
GO
IF OBJECT_ID(N'dbo.fk_solicitud_servicio_id_turno_programado', N'F') IS NULL
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT fk_solicitud_servicio_id_turno_programado FOREIGN KEY (id_turno_programado) REFERENCES dbo.turno (id_turno);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_inicio_rejilla' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_inicio_rejilla CHECK (DATEPART(minute, fecha_inicio_programado) IN (0, 30) AND DATEPART(second, fecha_inicio_programado) = 0 AND DATEPART(millisecond, fecha_inicio_programado) = 0);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_fin_una_hora' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_fin_una_hora CHECK (fecha_fin_programado = DATEADD(minute, 60, fecha_inicio_programado));
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_desenlace_realizado' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_desenlace_realizado CHECK (estado_cumplimiento <> 'performed' OR fecha_desenlace >= fecha_fin_programado);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_desenlace_no_acudio' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_desenlace_no_acudio CHECK (estado_cumplimiento <> 'no_show' OR fecha_desenlace > DATEADD(minute, 15, fecha_inicio_programado));
-- Las tres columnas del horario van juntas: las tres nulas o las tres presentes xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_horario_completo' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_horario_completo CHECK ((fecha_inicio_programado IS NULL AND fecha_fin_programado IS NULL AND id_turno_programado IS NULL) OR (fecha_inicio_programado IS NOT NULL AND fecha_fin_programado IS NOT NULL AND id_turno_programado IS NOT NULL));
GO

-- E3: estado nuevo pending_collection ("Pendiente de cobro", D-94 punto 3), antes de to_perform. Se recrea la CHECK si aun no lo admite xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_estado_valido' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio')
                 AND definition LIKE N'%pending_collection%')
BEGIN
    ALTER TABLE dbo.solicitud_servicio DROP CONSTRAINT IF EXISTS ck_solicitud_servicio_estado_valido;
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_estado_valido CHECK (estado_cumplimiento IN ('pending_collection', 'to_perform', 'arrival_registered', 'performed', 'no_show'));
END;
GO
-- E4 (segunda parte): sin horario solo se esta por realizar; Realizado, No acudio, la llegada y el pendiente de cobro siempre tienen horario xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_solicitud_servicio_sin_horario_por_realizar' AND parent_object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    ALTER TABLE dbo.solicitud_servicio WITH CHECK ADD CONSTRAINT ck_solicitud_servicio_sin_horario_por_realizar CHECK (fecha_inicio_programado IS NOT NULL OR estado_cumplimiento = 'to_perform');
GO
-- Indices: la lista de caja de lo pendiente de cobro (E3), el barrido por estado e inicio (S3 de M6) y las lecturas del paciente (S4 de M6) xd
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_solicitud_servicio_pendiente_cobro' AND object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    CREATE NONCLUSTERED INDEX ix_solicitud_servicio_pendiente_cobro ON dbo.solicitud_servicio (id_reserva_servicio) INCLUDE (fecha_inicio_programado, precio_unitario) WHERE estado_cumplimiento = 'pending_collection';
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_solicitud_servicio_estado_inicio' AND object_id = OBJECT_ID(N'dbo.solicitud_servicio'))
    CREATE NONCLUSTERED INDEX ix_solicitud_servicio_estado_inicio ON dbo.solicitud_servicio (estado_cumplimiento, fecha_inicio_programado) INCLUDE (fecha_fin_programado, id_reserva_servicio);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'ix_reserva_servicio_id_paciente' AND object_id = OBJECT_ID(N'dbo.reserva_servicio'))
    CREATE NONCLUSTERED INDEX ix_reserva_servicio_id_paciente ON dbo.reserva_servicio (id_paciente) INCLUDE (folio, canal_reserva, fecha_creacion) WHERE id_paciente IS NOT NULL;
GO

-- E5: clave de registro de la compra que hace recepcion (idempotencia, SKILLS.md "Durable operation identifiers"); intercalacion binaria como venta.token_cobro xd
IF COL_LENGTH(N'dbo.reserva_servicio', N'clave_registro') IS NULL
    ALTER TABLE dbo.reserva_servicio ADD clave_registro varchar(40) COLLATE Latin1_General_BIN2 NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'uq_reserva_servicio_clave_registro' AND object_id = OBJECT_ID(N'dbo.reserva_servicio'))
    EXEC (N'CREATE UNIQUE NONCLUSTERED INDEX uq_reserva_servicio_clave_registro ON dbo.reserva_servicio (clave_registro) WHERE clave_registro IS NOT NULL;');
GO
-- E6 no cambia el esquema: con canal cashier ("en el hospital"), id_cuenta_reserva es de una recepcionista o de un cajero (lo aplican los procedimientos;
-- la comprobacion previa de arriba detiene la migracion si los datos no lo cumplen) xd

-- E7: la bitacora de la solicitud registra tambien el pago (cobro, incidencia, pago posterior y revision) xd
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'ck_bitacora_solicitud_servicio_aspecto_valido' AND parent_object_id = OBJECT_ID(N'dbo.bitacora_solicitud_servicio')
                 AND definition LIKE N'%payment%')
BEGIN
    ALTER TABLE dbo.bitacora_solicitud_servicio DROP CONSTRAINT IF EXISTS ck_bitacora_solicitud_servicio_aspecto_valido;
    ALTER TABLE dbo.bitacora_solicitud_servicio WITH CHECK ADD CONSTRAINT ck_bitacora_solicitud_servicio_aspecto_valido CHECK (aspecto IN ('request', 'fulfillment', 'correction', 'payment'));
END;
GO

-- E8: incidencia "Servicio realizado sin pagar" (D-94 punto 2; D-105 a D-107). Una por solicitud, para siempre; la registra solo el sistema (D-105);
-- la cierra el cobro (paid_later) o la revisa el administrador (reviewed), y la revision no perdona la deuda (D-107) xd
IF OBJECT_ID(N'dbo.incidencia_servicio_sin_pagar', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.incidencia_servicio_sin_pagar
    (
        id_incidencia_servicio_sin_pagar int IDENTITY(1,1) NOT NULL,
        id_solicitud_servicio int NOT NULL,
        monto_adeudado decimal(12,2) NOT NULL,
        tipo_registra varchar(10) NOT NULL CONSTRAINT df_incidencia_servicio_sin_pagar_tipo_registra DEFAULT 'system',
        id_cuenta_registra int NULL,
        fecha_registro datetime2(3) NOT NULL CONSTRAINT df_incidencia_servicio_sin_pagar_fecha_registro DEFAULT SYSUTCDATETIME(),
        motivo nvarchar(300) NOT NULL,
        estado varchar(12) NOT NULL CONSTRAINT df_incidencia_servicio_sin_pagar_estado DEFAULT 'pending',
        id_venta_pago int NULL,
        fecha_pago datetime2(3) NULL,
        id_cuenta_revisa int NULL,
        fecha_revision datetime2(3) NULL,
        motivo_revision nvarchar(500) NULL,
        CONSTRAINT pk_incidencia_servicio_sin_pagar PRIMARY KEY (id_incidencia_servicio_sin_pagar),
        CONSTRAINT fk_incidencia_servicio_sin_pagar_id_solicitud_servicio FOREIGN KEY (id_solicitud_servicio) REFERENCES dbo.solicitud_servicio (id_solicitud_servicio),
        CONSTRAINT fk_incidencia_servicio_sin_pagar_id_cuenta_registra FOREIGN KEY (id_cuenta_registra) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
        CONSTRAINT fk_incidencia_servicio_sin_pagar_id_venta_pago FOREIGN KEY (id_venta_pago) REFERENCES dbo.venta (id_venta),
        CONSTRAINT fk_incidencia_servicio_sin_pagar_id_cuenta_revisa FOREIGN KEY (id_cuenta_revisa) REFERENCES dbo.cuenta_usuario (id_cuenta_usuario),
        CONSTRAINT uq_incidencia_servicio_sin_pagar_solicitud UNIQUE (id_solicitud_servicio),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_monto_positivo CHECK (monto_adeudado > 0),
        -- D-105: solo el sistema registra la incidencia; el cajero nunca la registra xd
        CONSTRAINT ck_incidencia_servicio_sin_pagar_tipo_registra_valido CHECK (tipo_registra IN ('system')),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_cuenta_registra CHECK ((tipo_registra = 'system' AND id_cuenta_registra IS NULL) OR (tipo_registra <> 'system' AND id_cuenta_registra IS NOT NULL)),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_motivo_no_vacio CHECK (LEN(LTRIM(RTRIM(motivo))) > 0),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_estado_valido CHECK (estado IN ('pending', 'paid_later', 'reviewed')),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_pago_segun_estado CHECK ((estado = 'paid_later' AND id_venta_pago IS NOT NULL AND fecha_pago IS NOT NULL) OR (estado <> 'paid_later' AND id_venta_pago IS NULL AND fecha_pago IS NULL)),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_fecha_pago CHECK (fecha_pago IS NULL OR fecha_pago >= fecha_registro),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_revision_completa CHECK ((id_cuenta_revisa IS NULL AND fecha_revision IS NULL AND motivo_revision IS NULL) OR (id_cuenta_revisa IS NOT NULL AND fecha_revision IS NOT NULL AND motivo_revision IS NOT NULL AND LEN(LTRIM(RTRIM(motivo_revision))) > 0)),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_revisada CHECK (estado <> 'reviewed' OR id_cuenta_revisa IS NOT NULL),
        CONSTRAINT ck_incidencia_servicio_sin_pagar_fecha_revision CHECK (fecha_revision IS NULL OR fecha_revision >= fecha_registro)
    );
    CREATE NONCLUSTERED INDEX ix_incidencia_servicio_sin_pagar_pendiente ON dbo.incidencia_servicio_sin_pagar (fecha_registro) WHERE estado = 'pending';
END;
GO

-- Transiciones de la incidencia: nunca se borra; su solicitud, monto, quien la registra, fecha y motivo no cambian; solo pending -> paid_later,
-- pending -> reviewed y reviewed -> paid_later (D-107: la revision no perdona la deuda y una venta posterior la pasa a pagada despues). Una fila
-- paid_later ya no cambia, y una reviewed no se revisa otra vez xd
CREATE OR ALTER TRIGGER dbo.trg_incidencia_servicio_sin_pagar_transiciones ON dbo.incidencia_servicio_sin_pagar AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM deleted) RETURN;
    IF NOT EXISTS (SELECT 1 FROM inserted)
        THROW 51039, N'Las incidencias de servicio sin pagar no se borran.', 1;
    IF EXISTS (SELECT 1 FROM deleted AS d LEFT JOIN inserted AS i ON i.id_incidencia_servicio_sin_pagar = d.id_incidencia_servicio_sin_pagar
               WHERE i.id_incidencia_servicio_sin_pagar IS NULL
                  OR EXISTS (SELECT d.id_solicitud_servicio, d.monto_adeudado, d.tipo_registra, d.id_cuenta_registra, d.fecha_registro, d.motivo
                             EXCEPT
                             SELECT i.id_solicitud_servicio, i.monto_adeudado, i.tipo_registra, i.id_cuenta_registra, i.fecha_registro, i.motivo))
        THROW 51039, N'La solicitud, el monto, el registro y el motivo de una incidencia no cambian.', 1;
    IF EXISTS (SELECT 1 FROM deleted AS d JOIN inserted AS i ON i.id_incidencia_servicio_sin_pagar = d.id_incidencia_servicio_sin_pagar
               WHERE NOT ((d.estado = 'pending' AND i.estado IN ('paid_later', 'reviewed'))
                          OR (d.estado = 'reviewed' AND i.estado = 'paid_later'))
                 AND EXISTS (SELECT d.estado, d.id_venta_pago, d.fecha_pago, d.id_cuenta_revisa, d.fecha_revision, d.motivo_revision
                             EXCEPT
                             SELECT i.estado, i.id_venta_pago, i.fecha_pago, i.id_cuenta_revisa, i.fecha_revision, i.motivo_revision))
        THROW 51039, N'La incidencia solo pasa de pendiente a pagada después o a revisada, y de revisada a pagada después.', 1;
    -- Al pasar de revisada a pagada despues, la revision se conserva tal cual xd
    IF EXISTS (SELECT 1 FROM deleted AS d JOIN inserted AS i ON i.id_incidencia_servicio_sin_pagar = d.id_incidencia_servicio_sin_pagar
               WHERE d.estado = 'reviewed'
                 AND EXISTS (SELECT d.id_cuenta_revisa, d.fecha_revision, d.motivo_revision EXCEPT SELECT i.id_cuenta_revisa, i.fecha_revision, i.motivo_revision))
        THROW 51039, N'La revisión de una incidencia no cambia.', 1;
END;
GO

-- E9 (lectura D-86 CAJ-23, ck_linea_venta_servicio_cantidad_uno) NO se agrega: la prueba existente prueba_ventas_caja.sql (CA-17) cuenta exactamente
-- cinco CHECK en linea_venta y una sexta la romperia. Los procedimientos que escriben lineas de servicio usan cantidad 1 (021) xd

-- ============================================================ xd
-- 2. Funciones compartidas (internas: no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Turno que contiene un instante (hora local): inicio inclusivo y fin exclusivo; el nocturno cruza la medianoche. Las 21:00:00.000 son de noche,
-- las 20:59:59.999 y las 07:00:00.000 no. Unico lugar de los predicados de noche (N1 y N2 de la nota de D-94) xd
CREATE OR ALTER FUNCTION dbo.fn_turno_de_instante (@utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT t.id_turno, t.codigo, t.caja_vende_servicios
FROM dbo.turno AS t
CROSS APPLY (SELECT CAST(dbo.fn_hora_local(@utc) AS time(3)) AS h) AS x
WHERE (t.cruza_medianoche = 0 AND x.h >= CAST(t.hora_inicio AS time(3)) AND x.h < CAST(t.hora_fin AS time(3)))
   OR (t.cruza_medianoche = 1 AND (x.h >= CAST(t.hora_inicio AS time(3)) OR x.h < CAST(t.hora_fin AS time(3))));
GO

-- Pago derivado de una solicitud (seccion 2.1 de la nota de D-94; unica fuente del dato): pagada si su reserva tiene un pago en linea o si una linea de
-- una venta finalizada la cobra. PROVISIONAL (P-07): una venta con la anulacion aprobada sigue contando como pagada (igual que D-118). Siempre devuelve
-- una fila; canal_pago es online, cashier o nulo xd
CREATE OR ALTER FUNCTION dbo.fn_pago_solicitud (@id_solicitud_servicio int)
RETURNS TABLE
AS
RETURN
SELECT CAST(CASE WHEN pl.fecha_verificacion IS NOT NULL OR vt.id_venta IS NOT NULL THEN 1 ELSE 0 END AS bit) AS pagada,
       CAST(CASE WHEN pl.fecha_verificacion IS NOT NULL THEN 'online' WHEN vt.id_venta IS NOT NULL THEN 'cashier' END AS varchar(10)) AS canal_pago,
       CASE WHEN pl.fecha_verificacion IS NULL THEN vt.id_venta END AS id_venta,
       COALESCE(pl.fecha_verificacion, vt.fecha_finalizacion) AS fecha_pago
FROM (SELECT 1 AS uno) AS d
OUTER APPLY (SELECT TOP (1) p.fecha_verificacion
             FROM dbo.solicitud_servicio AS ss
             JOIN dbo.pago_en_linea AS p ON p.id_reserva_servicio = ss.id_reserva_servicio
             WHERE ss.id_solicitud_servicio = @id_solicitud_servicio) AS pl
OUTER APPLY (SELECT TOP (1) v.id_venta, v.fecha_finalizacion
             FROM dbo.linea_venta AS lv
             JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
             WHERE lv.id_solicitud_servicio = @id_solicitud_servicio
             ORDER BY v.fecha_finalizacion, v.id_venta) AS vt;
GO

-- Primer inicio de la rejilla de 30 minutos estrictamente posterior a la referencia. PROVISIONAL (A-1 de la nota de M6): con la referencia justo en la
-- rejilla (10:00:00.000) el siguiente es 10:30. El desfase local es de horas enteras (fn_hora_local), asi que la rejilla UTC es la local xd
CREATE OR ALTER FUNCTION dbo.fn_primer_inicio_servicio (@referencia_utc datetime2(3))
RETURNS datetime2(3)
AS
BEGIN
    DECLARE @base datetime2(3) = CAST('20000101' AS datetime2(3));
    RETURN DATEADD(minute, (DATEDIFF(minute, @base, @referencia_utc) / 30 + 1) * 30, @base);
END;
GO

-- Turno de un servicio: el turno que admite servicios y cuyo intervalo local contiene [inicio, inicio + 60), el nocturno cruzando la medianoche; nulo si
-- el intervalo abarca dos turnos. PROVISIONAL (P-24): 13:30 y 20:30 dan nulo; 06:30 da nulo por RN-47 (decidido) xd
CREATE OR ALTER FUNCTION dbo.fn_turno_servicio (@inicio_utc datetime2(3))
RETURNS tinyint
AS
BEGIN
    DECLARE @id tinyint;
    DECLARE @m int = DATEDIFF(minute, CAST('00:00:00' AS time(0)), CAST(dbo.fn_hora_local(@inicio_utc) AS time(0)));
    SELECT TOP (1) @id = t.id_turno
    FROM dbo.turno AS t
    CROSS APPLY (SELECT DATEDIFF(minute, CAST('00:00:00' AS time(0)), t.hora_inicio) AS hi,
                        DATEDIFF(minute, CAST('00:00:00' AS time(0)), t.hora_fin) AS hf) AS b
    CROSS APPLY (SELECT CASE WHEN t.cruza_medianoche = 1 AND @m < b.hf THEN @m + 1440 ELSE @m END AS m2) AS c
    WHERE t.permite_servicios = 1
      AND ((t.cruza_medianoche = 0 AND @m >= b.hi AND @m + 60 <= b.hf)
           OR (t.cruza_medianoche = 1 AND c.m2 >= b.hi AND c.m2 + 60 <= 1440 + b.hf))
    ORDER BY t.id_turno;
    RETURN @id;
END;
GO

-- Horario que asigna la llegada a un servicio que la caja agrego sin horario (D-110): el primer inicio de la rejilla estrictamente posterior a la llegada,
-- del mismo dia local, cuya hora completa cabe en un turno de dia (uno cuya caja vende servicios: manana o tarde). Sin fila si ya no queda ninguno ese
-- dia (la llegada se rechaza y la persona vuelve otro dia). P-24 sigue abierta: un inicio que abarca dos turnos no cabe en ninguno xd
CREATE OR ALTER FUNCTION dbo.fn_horario_al_llegar (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT TOP (1) c.inicio, DATEADD(minute, 60, c.inicio) AS fin, t.id_turno
FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23),
             (24),(25),(26),(27),(28),(29),(30),(31),(32),(33),(34),(35),(36),(37),(38),(39),(40),(41),(42),(43),(44),(45),(46),(47)) AS n (k)
CROSS APPLY (SELECT dbo.fn_utc_desde_local(DATEADD(minute, n.k * 30, CAST(CAST(dbo.fn_hora_local(@ref) AS date) AS datetime2(3)))) AS inicio) AS c
CROSS APPLY (SELECT dbo.fn_turno_servicio(c.inicio) AS id_turno) AS ts
JOIN dbo.turno AS t ON t.id_turno = ts.id_turno
WHERE c.inicio > @ref AND t.caja_vende_servicios = 1 AND t.cruza_medianoche = 0
ORDER BY c.inicio;
GO

-- Laboratorio de un servicio (D-83, D-96): Laboratorio de Servicios generales para uno general (sin especialidad); para uno de especialidad, el de la
-- especialidad elegida, solo con su liga vigente y activa y la especialidad activa; nulo en cualquier otro caso. El nombre congelado identifica la
-- especialidad de la reserva (D-104) xd
CREATE OR ALTER FUNCTION dbo.fn_laboratorio_servicio (@id_servicio smallint, @id_especialidad smallint)
RETURNS nvarchar(100)
AS
BEGIN
    DECLARE @ambito varchar(10), @lab nvarchar(100);
    SELECT @ambito = s.ambito FROM dbo.servicio AS s WHERE s.id_servicio = @id_servicio;
    IF @ambito = 'general'
        RETURN CASE WHEN @id_especialidad IS NULL THEN N'Laboratorio de Servicios generales' END;
    IF @ambito = 'specialty' AND @id_especialidad IS NOT NULL
        SELECT @lab = N'Laboratorio de ' + e.nombre
        FROM dbo.especialidad_servicio AS es
        JOIN dbo.especialidad AS e ON e.id_especialidad = es.id_especialidad
        WHERE es.id_servicio = @id_servicio AND es.id_especialidad = @id_especialidad
          AND es.activo = 1 AND es.fecha_retiro IS NULL AND e.activo = 1;
    RETURN @lab;
END;
GO

-- Si una solicitud ocupa todavia su laboratorio (guardas del catalogo, H3 de la nota de D-94): por realizarse sin horario (la agrego la caja, D-110;
-- no vence); por realizarse o pendiente de cobro hasta inicio + 15 minutos inclusive (PROVISIONAL (D-109): un pendiente de cobro vencido no
-- protege); con la llegada registrada hasta el fin de su hora xd
CREATE OR ALTER FUNCTION dbo.fn_solicitud_ocupa_laboratorio (@estado varchar(18), @inicio datetime2(3), @fin datetime2(3), @ref datetime2(3))
RETURNS bit
AS
BEGIN
    RETURN CAST(CASE WHEN @estado = 'to_perform' AND @inicio IS NULL THEN 1
                     WHEN @estado IN ('to_perform', 'pending_collection') AND DATEADD(minute, 15, @inicio) >= @ref THEN 1
                     WHEN @estado = 'arrival_registered' AND @fin > @ref THEN 1
                     ELSE 0 END AS bit);
END;
GO

-- Instante desde el que un servicio realizado y sin pagar se vuelve incidencia (D-105): el inicio del turno de noche (la caja deja de vender servicios)
-- del dia local en que quedo Realizado, o el propio instante de Realizado si ya era de noche. La hora se lee de turno, nunca se escribe 21:00 xd
CREATE OR ALTER FUNCTION dbo.fn_momento_incidencia_sin_pago (@fecha_desenlace datetime2(3))
RETURNS datetime2(3)
AS
BEGIN
    IF @fecha_desenlace IS NULL RETURN NULL;
    IF EXISTS (SELECT 1 FROM dbo.fn_turno_de_instante(@fecha_desenlace) AS t WHERE t.caja_vende_servicios = 0)
        RETURN @fecha_desenlace;
    DECLARE @hora time(0);
    SELECT TOP (1) @hora = t.hora_inicio FROM dbo.turno AS t WHERE t.caja_vende_servicios = 0 ORDER BY t.id_turno;
    RETURN dbo.fn_utc_desde_local(DATEADD(second, DATEDIFF(second, CAST('00:00:00' AS time(0)), @hora),
                                          CAST(CAST(dbo.fn_hora_local(@fecha_desenlace) AS date) AS datetime2(3))));
END;
GO

-- ============================================================ xd
-- 3. P4: registro de las incidencias "Servicio realizado sin pagar" por el sistema (D-105) xd
-- ============================================================ xd
-- Interno (no se concede). Debe llamarse dentro de una transaccion que ya tenga el candado agenda_citas (50022 si no). Registra una incidencia por cada
-- solicitud Realizada, de una compra del hospital, sin pagar (fn_pago_solicitud), sin incidencia, cuyo momento (fn_momento_incidencia_sin_pago) ya llego.
-- Idempotente: uq_incidencia_servicio_sin_pagar_solicitud y el NOT EXISTS. Antes de ese momento la caja lee "Realizado, por cobrar" (derivado, sin
-- incidencia). Un pago en linea o en una venta impide la incidencia; No acudio nunca la produce (no se realizo y no debe nada, D-105) xd
CREATE OR ALTER PROCEDURE dbo.usp_registrar_incidencias_sin_pago_con_referencia
    @fecha_referencia datetime2(3),
    @id_solicitud_servicio int = NULL,
    @id_paciente int = NULL,
    @registradas int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @@TRANCOUNT = 0 OR ISNULL(APPLOCK_MODE(N'public', N'agenda_citas', N'Transaction'), N'NoLock') <> N'Exclusive'
        THROW 50022, N'Las incidencias de servicio sin pagar se registran dentro de una transaccion que ya tenga el candado agenda_citas.', 1;
    IF @fecha_referencia IS NULL
        THROW 50022, N'Falta la referencia de tiempo de las incidencias de servicio sin pagar.', 1;
    DECLARE @nuevas TABLE (id_incidencia int NOT NULL, id_solicitud_servicio int NOT NULL, monto decimal(12,2) NOT NULL);
    INSERT INTO dbo.incidencia_servicio_sin_pagar (id_solicitud_servicio, monto_adeudado, tipo_registra, id_cuenta_registra, fecha_registro, motivo, estado)
    OUTPUT inserted.id_incidencia_servicio_sin_pagar, inserted.id_solicitud_servicio, inserted.monto_adeudado INTO @nuevas
    SELECT ss.id_solicitud_servicio, CAST(ss.precio_unitario * ss.cantidad AS decimal(12,2)), 'system', NULL, @fecha_referencia,
           N'Servicio realizado sin pagar al cerrar la caja de servicios del día', 'pending'
    FROM dbo.solicitud_servicio AS ss
    JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
    CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pg
    WHERE ss.estado_cumplimiento = 'performed'
      AND r.canal_reserva = 'cashier'
      AND (@id_solicitud_servicio IS NULL OR ss.id_solicitud_servicio = @id_solicitud_servicio)
      AND (@id_paciente IS NULL OR r.id_paciente = @id_paciente)
      AND ss.precio_unitario * ss.cantidad > 0
      AND pg.pagada = 0
      AND @fecha_referencia >= dbo.fn_momento_incidencia_sin_pago(ss.fecha_desenlace)
      AND NOT EXISTS (SELECT 1 FROM dbo.incidencia_servicio_sin_pagar AS i WITH (UPDLOCK, HOLDLOCK) WHERE i.id_solicitud_servicio = ss.id_solicitud_servicio);
    SET @registradas = @@ROWCOUNT;
    INSERT INTO dbo.bitacora_solicitud_servicio (id_solicitud_servicio, aspecto, valor_anterior, valor_nuevo, detalle, tipo_actor, id_cuenta_actor, motivo, fecha_registro)
    SELECT n.id_solicitud_servicio, 'payment', NULL, 'pending',
           N'Incidencia «Servicio realizado sin pagar» registrada por el sistema por ' + CONVERT(nvarchar(20), n.monto) + N' MXN',
           'system', NULL, NULL, @fecha_referencia
    FROM @nuevas AS n;
END;
GO

-- ============================================================ xd
-- 4. Catalogo (011): la bandera "Se paga antes de realizarse" y las guardas con pending_collection y el horario nulo (H3 de la nota de D-94).
-- Se redefinen con CREATE OR ALTER conservando firma (los parametros nuevos van al final con valor por omision), conjuntos de resultados, permisos
-- y guardas; las demas reglas son las de 011 sin cambio xd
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
                     AND dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1)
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
                         AND dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1)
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
                           WHERE dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1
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
    @requiere_receta bit = 0,
    @se_paga_antes bit = 1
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
        -- D-94 punto 2: la bandera "Se paga antes de realizarse"; sin indicarla queda encendida (la semantica de D-83) xd
        SET @se_paga_antes = ISNULL(@se_paga_antes, 1);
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
        INSERT INTO dbo.servicio (nombre, precio, ambito, descripcion, reservable_en_linea, requiere_receta, es_personalizado, activo, se_paga_antes)
        VALUES (@nombre, @precio, @ambito, @descripcion, @reservable_en_linea, @requiere_receta, 0, 1, @se_paga_antes);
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
    @requiere_receta bit = NULL,
    @se_paga_antes bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @cuenta int, @n_ant nvarchar(80), @p_ant decimal(12,2), @a_ant varchar(10), @d_ant nvarchar(300), @r_ant bit, @act_ant bit, @pers bit, @rr_ant bit, @spa_ant bit;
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
               @r_ant = s.reservable_en_linea, @act_ant = s.activo, @pers = s.es_personalizado, @rr_ant = s.requiere_receta,
               @spa_ant = s.se_paga_antes
        FROM dbo.servicio AS s WITH (UPDLOCK, HOLDLOCK) WHERE s.id_servicio = @id_servicio;
        IF @id_encontrado IS NULL THROW 51042, N'El servicio no existe.', 1;

        -- Servicio personalizado: solo la descripcion cambia xd
        IF @pers = 1 AND (@nombre IS NOT NULL OR @precio IS NOT NULL OR @ambito IS NOT NULL OR @ids_especialidad IS NOT NULL
                          OR @reservable_en_linea IS NOT NULL OR @activo IS NOT NULL OR @requiere_receta IS NOT NULL
                          -- D-108: su bandera "Se paga antes de realizarse" queda fija en 1 xd
                          OR @se_paga_antes IS NOT NULL)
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
        IF @mueve = 1 AND EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss WHERE ss.id_servicio = @id_servicio AND (ss.estado_cumplimiento IN ('to_perform', 'arrival_registered')
                                                                                                                OR dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, SYSUTCDATETIME()) = 1))
            THROW 51045, N'El servicio tiene reservas pagadas por realizarse; no se cambia su ámbito hasta que se realicen.', 1;
        -- Quitar una especialidad: ninguna reserva por realizarse congelada en su laboratorio (ciclo del servicio, D-83; RN-39: por realizarse protege
        -- hasta inicio + 15 minutos inclusive; con la llegada registrada, hasta el fin de su hora; las mismas ventanas que la desactivacion de la especialidad) xd
        IF @mueve = 0 AND @a_ant = 'specialty' AND @cambia_lista = 1
        BEGIN
            SET @ref = SYSUTCDATETIME();
            IF EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss
                       WHERE ss.id_servicio = @id_servicio
                         AND dbo.fn_solicitud_ocupa_laboratorio(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado, @ref) = 1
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
        -- D-94 punto 2: el cambio de la bandera aplica solo a compras nuevas; las vivas conservan el estado con que nacieron (sin ID 12 de la nota de D-94) xd
        IF @se_paga_antes IS NOT NULL AND @se_paga_antes <> @spa_ant
        BEGIN
            UPDATE dbo.servicio SET se_paga_antes = @se_paga_antes WHERE id_servicio = @id_servicio;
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
       l.especialidades_activas AS specialtyActive,
       s.se_paga_antes AS payBeforeService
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
-- ============================================================ xd
-- 5. Compra en linea pagada en el mismo paso y lecturas del paciente (M6; D-83, D-96, D-38, D-50, RN-33, RN-35, RN-39, RN-48) xd
-- ============================================================ xd

-- Catalogo en linea (concedido): una fila por servicio y laboratorio ofrecido. Un servicio general tiene una fila (Laboratorio de Servicios generales);
-- uno de especialidad, una por cada especialidad ligada y activa (D-96: el laboratorio es el de la especialidad elegida). No expone requiere_receta
-- (PAC-31) ni la bandera: en linea siempre se paga antes (D-94 punto 2) xd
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
WHERE s.activo = 1 AND s.reservable_en_linea = 1 AND s.es_personalizado = 0 AND s.ambito = 'general'
UNION ALL
SELECT s.id_servicio, s.nombre, s.descripcion, s.precio, s.ambito, e.id_especialidad, e.nombre, CAST(N'Laboratorio de ' + e.nombre AS nvarchar(100))
FROM dbo.servicio AS s
JOIN dbo.especialidad_servicio AS es ON es.id_servicio = s.id_servicio AND es.activo = 1 AND es.fecha_retiro IS NULL
JOIN dbo.especialidad AS e ON e.id_especialidad = es.id_especialidad AND e.activo = 1
WHERE s.activo = 1 AND s.reservable_en_linea = 1 AND s.es_personalizado = 0 AND s.ambito = 'specialty';
GO

-- Horarios ofrecidos de un dia local (rejilla de 30 minutos, una hora): desde el siguiente espacio estrictamente posterior a la referencia (PROVISIONAL A-1)
-- hasta tres meses (D-74, RN-48), en cualquier turno que admita servicios y sin abarcar dos (PROVISIONAL P-24). Sin capacidad (D-83). Interna xd
CREATE OR ALTER FUNCTION dbo.fn_horarios_servicio (@fecha_local date, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.inicio AS startAt, DATEADD(minute, 60, c.inicio) AS endAt, t.id_turno AS shiftId, t.nombre AS shift
FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23),
             (24),(25),(26),(27),(28),(29),(30),(31),(32),(33),(34),(35),(36),(37),(38),(39),(40),(41),(42),(43),(44),(45),(46),(47)) AS n (k)
CROSS APPLY (SELECT dbo.fn_utc_desde_local(DATEADD(minute, n.k * 30, CAST(@fecha_local AS datetime2(3)))) AS inicio) AS c
CROSS APPLY (SELECT dbo.fn_turno_servicio(c.inicio) AS id_turno) AS ts
JOIN dbo.turno AS t ON t.id_turno = ts.id_turno
WHERE c.inicio >= dbo.fn_primer_inicio_servicio(@referencia_utc)
  AND c.inicio < dbo.fn_limite_tres_meses(@referencia_utc);
GO

-- Envoltura concedida con el reloj real; una fecha nula es dato faltante (51009) xd
CREATE OR ALTER PROCEDURE dbo.usp_horarios_servicio
    @fecha date
AS
BEGIN
    SET NOCOUNT ON;
    IF @fecha IS NULL THROW 51009, N'Falta la fecha de los horarios.', 1;
    SELECT h.startAt, h.endAt, h.shiftId, h.shift
    FROM dbo.fn_horarios_servicio(@fecha, CAST(SYSUTCDATETIME() AS datetime2(3))) AS h
    ORDER BY h.startAt;
END;
GO

-- Estado efectivo de una solicitud al leer (D-89), sin escribir: No acudio pasado inicio + 15 sin llegada y Realizado al terminar la hora con llegada (D-83).
-- pending_collection nunca llega a No acudio (PROVISIONAL (D-109)); un por realizar sin horario no cambia. collectionOverdue es la etiqueta derivada
-- "Cobro vencido" de una compra prepagada no cobrada pasado inicio + 15 (D-109). Interna xd
CREATE OR ALTER FUNCTION dbo.fn_estado_efectivo_solicitud (@estado varchar(18), @inicio datetime2(3), @fin datetime2(3), @hay_llegada bit, @ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT CAST(CASE WHEN @estado = 'to_perform' AND @inicio IS NOT NULL AND @ref > DATEADD(minute, 15, @inicio) AND @hay_llegada = 0 THEN 'no_show'
                 WHEN @estado = 'arrival_registered' AND @ref >= @fin THEN 'performed'
                 ELSE @estado END AS varchar(18)) AS estado,
       CAST(CASE WHEN @estado = 'pending_collection' AND @ref > DATEADD(minute, 15, @inicio) THEN 1 ELSE 0 END AS bit) AS cobro_vencido;
GO

-- Solicitudes con su compra, su pago derivado y su estado efectivo; base de las lecturas del paciente. No se concede: la leen los procedimientos que
-- revisan la cuenta (D-51). Sin resultado ni dato clinico: el resultado se lee aparte, solo para la persona de la reserva (RN-14, RN-53) xd
CREATE OR ALTER FUNCTION dbo.fn_servicios_paciente (@id_paciente int, @ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT ss.id_solicitud_servicio AS requestId,
       r.folio AS folio,
       ss.nombre_servicio_congelado AS [service],
       ss.nombre_laboratorio_congelado AS laboratory,
       ss.fecha_inicio_programado AS startAt,
       ss.fecha_fin_programado AS endAt,
       t.nombre AS shift,
       ef.estado AS [state],
       CAST(CASE ef.estado WHEN 'pending_collection' THEN CASE WHEN ef.cobro_vencido = 1 THEN N'Cobro vencido' ELSE N'Pendiente de cobro' END
                           WHEN 'to_perform' THEN N'Por realizar' WHEN 'arrival_registered' THEN N'Llegada registrada'
                           WHEN 'performed' THEN N'Realizado' WHEN 'no_show' THEN N'No acudió' END AS nvarchar(30)) AS stateLabel,
       ef.cobro_vencido AS collectionOverdue,
       em.nombre + N' ' + em.apellido_paterno + ISNULL(N' ' + em.apellido_materno, N'') AS technician,
       l.fecha_llegada AS arrivedAt,
       ss.fecha_desenlace AS outcomeAt,
       pg.pagada AS paid,
       pg.canal_pago AS paymentChannel,
       pg.fecha_pago AS paidAt,
       ss.precio_unitario * ss.cantidad AS price,
       r.canal_reserva AS bookingChannel,
       r.fecha_creacion AS purchasedAt,
       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.resultado_servicio AS rs WHERE rs.id_solicitud_servicio = ss.id_solicitud_servicio) THEN 1 ELSE 0 END AS bit) AS resultAvailable
FROM dbo.reserva_servicio AS r
JOIN dbo.solicitud_servicio AS ss ON ss.id_reserva_servicio = r.id_reserva_servicio
LEFT JOIN dbo.turno AS t ON t.id_turno = ss.id_turno_programado
LEFT JOIN dbo.llegada AS l ON l.id_solicitud_servicio = ss.id_solicitud_servicio
LEFT JOIN dbo.empleado AS em ON em.id_empleado = ss.id_tecnico_realiza
CROSS APPLY dbo.fn_estado_efectivo_solicitud(ss.estado_cumplimiento, ss.fecha_inicio_programado, ss.fecha_fin_programado,
                                             CAST(CASE WHEN l.id_llegada IS NULL THEN 0 ELSE 1 END AS bit), @ref) AS ef
CROSS APPLY dbo.fn_pago_solicitud(ss.id_solicitud_servicio) AS pg
WHERE r.id_paciente = @id_paciente;
GO

-- Compra en linea interna, con referencia de tiempo y resultado forzable para las pruebas (no se concede). La paga el paciente o el tutor de un menor en el
-- mismo paso (D-83, D-38): si el pago se rechaza no se crea nada salvo el evento (D-50) y no se usa THROW para no deshacerlo. Una misma clave devuelve el
-- resultado guardado; con otro contenido es 51162 (SKILLS.md "Durable operation identifiers"). @lineas es un arreglo JSON de 1 a 10 objetos
-- {"idServicio":5,"idEspecialidad":3,"inicio":"2027-03-10T16:30:00Z"} (idEspecialidad nulo u omitido para un servicio general). Candados: la clave
-- (servicio_pago_<clave>) y luego el paciente (servicio_paciente_<id>); nunca agenda_citas, porque solo inserta solicitudes que empiezan en el futuro.
-- Un solo conjunto de resultados, una fila por solicitud con los datos de la compra repetidos (con declined, una fila sin solicitud) xd
CREATE OR ALTER PROCEDURE dbo.usp_comprar_servicios_en_linea_con_referencia
    @id_paciente int,
    @id_cuenta_actor int,
    @lineas nvarchar(max),
    @clave_idempotencia uniqueidentifier,
    @resultado_simulado varchar(10) = 'approved',
    @fecha_referencia datetime2(3) = NULL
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
        SET @hash = CONVERT(varchar(64), HASHBYTES('SHA2_256', CONCAT(@id_paciente, N'|',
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
            -- 5. Candado del paciente y reloj, despues de los candados xd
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
                         laboratorio = CASE WHEN s.activo = 1 AND s.reservable_en_linea = 1 AND s.es_personalizado = 0
                                            THEN dbo.fn_laboratorio_servicio(s.id_servicio, x.id_especialidad) END,
                         id_turno = dbo.fn_turno_servicio(x.inicio)
            FROM @l AS x JOIN dbo.servicio AS s ON s.id_servicio = x.id_servicio;
            IF EXISTS (SELECT 1 FROM @l WHERE laboratorio IS NULL)
                THROW 51160, N'Un servicio de la compra no se reserva en línea o su especialidad no lo ofrece.', 1;
            IF EXISTS (SELECT 1 FROM @l WHERE inicio < dbo.fn_primer_inicio_servicio(@ref) OR inicio >= dbo.fn_limite_tres_meses(@ref) OR id_turno IS NULL)
                THROW 51161, N'El horario elegido ya no está disponible: va desde el siguiente espacio hasta tres meses, en un solo turno.', 1;
            SET @total = (SELECT SUM(precio) FROM @l);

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

-- Punto de entrada concedido: la cuenta es la de la sesion (nunca se deduce del paciente) y el resultado siempre es aprobado; como se dispara un rechazo
-- de demostracion sigue abierto (PAC-14, pregunta n.º 8 del informe de SPEC-012) xd
CREATE OR ALTER PROCEDURE dbo.usp_comprar_servicios_en_linea
    @id_paciente int,
    @id_cuenta_actor int,
    @lineas nvarchar(max),
    @clave_idempotencia uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_comprar_servicios_en_linea_con_referencia
        @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor, @lineas = @lineas, @clave_idempotencia = @clave_idempotencia,
        @resultado_simulado = 'approved', @fecha_referencia = NULL;
END;
GO

-- Lecturas del paciente (concedidas). La cuenta de la sesion debe poder ver al paciente (51082). Interna con referencia para las pruebas xd
CREATE OR ALTER PROCEDURE dbo.usp_servicios_paciente_con_referencia
    @id_paciente int,
    @id_cuenta_actor int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL OR @id_cuenta_actor IS NULL THROW 51009, N'Faltan datos obligatorios para leer los servicios.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    SELECT v.requestId, v.folio, v.[service], v.laboratory, v.startAt, v.endAt, v.shift, v.[state], v.stateLabel, v.collectionOverdue, v.technician,
           v.arrivedAt, v.outcomeAt, v.paid, v.paymentChannel, v.paidAt, v.price, v.bookingChannel, v.purchasedAt, v.resultAvailable
    FROM dbo.fn_servicios_paciente(@id_paciente, @ref) AS v
    ORDER BY CASE WHEN v.startAt IS NULL THEN 0 ELSE 1 END, v.startAt DESC, v.requestId DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_servicios_paciente
    @id_paciente int,
    @id_cuenta_actor int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_servicios_paciente_con_referencia @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor, @fecha_referencia = NULL;
END;
GO

-- Detalle de una compra del paciente (datos del comprobante de UI-P10): una fila por solicitud con los datos de la compra repetidos. Un folio ajeno o
-- inexistente da el mismo error (51165), como 51019 en las citas xd
CREATE OR ALTER PROCEDURE dbo.usp_compra_servicio_paciente_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @folio IS NULL OR @id_paciente IS NULL OR @id_cuenta_actor IS NULL THROW 51009, N'Faltan datos obligatorios para leer la compra.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.reserva_servicio AS r WHERE r.folio = @folio AND r.id_paciente = @id_paciente)
        THROW 51165, N'La compra no existe para este paciente.', 1;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    SELECT r.folio AS folio,
           p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patientName,
           r.fecha_creacion AS purchasedAt,
           r.canal_reserva AS bookingChannel,
           (SELECT SUM(x.precio_unitario * x.cantidad) FROM dbo.solicitud_servicio AS x WHERE x.id_reserva_servicio = r.id_reserva_servicio) AS total,
           pl.id_transaccion_proveedor AS transactionId,
           v.requestId, v.[service], v.laboratory, v.startAt, v.endAt, v.shift, v.[state], v.stateLabel, v.collectionOverdue, v.paid, v.paymentChannel, v.paidAt, v.price
    FROM dbo.reserva_servicio AS r
    JOIN dbo.paciente AS p ON p.id_paciente = r.id_paciente
    LEFT JOIN dbo.pago_en_linea AS pl ON pl.id_reserva_servicio = r.id_reserva_servicio
    JOIN dbo.fn_servicios_paciente(@id_paciente, @ref) AS v ON v.folio = r.folio
    WHERE r.folio = @folio AND r.id_paciente = @id_paciente
    ORDER BY v.requestId;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_compra_servicio_paciente
    @folio varchar(20),
    @id_paciente int,
    @id_cuenta_actor int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_compra_servicio_paciente_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor, @fecha_referencia = NULL;
END;
GO

-- Resultado de un servicio, solo para la persona de la reserva (o el tutor de su vinculo activo; RN-14, RN-53): la version mas alta. Recepcion y caja no
-- tienen ningun procedimiento que lo devuelva. Ajeno o inexistente: 51165; sin resultado todavia (no Realizado): 51166 xd
CREATE OR ALTER PROCEDURE dbo.usp_resultado_servicio_paciente_con_referencia
    @id_paciente int,
    @id_cuenta_actor int,
    @id_solicitud_servicio int,
    @fecha_referencia datetime2(3) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL OR @id_cuenta_actor IS NULL OR @id_solicitud_servicio IS NULL THROW 51009, N'Faltan datos obligatorios para leer el resultado.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51082, N'No tiene acceso a este paciente.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
                   WHERE ss.id_solicitud_servicio = @id_solicitud_servicio AND r.id_paciente = @id_paciente)
        THROW 51165, N'El servicio no existe para este paciente.', 1;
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
CREATE OR ALTER PROCEDURE dbo.usp_resultado_servicio_paciente
    @id_paciente int,
    @id_cuenta_actor int,
    @id_solicitud_servicio int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_resultado_servicio_paciente_con_referencia @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor,
         @id_solicitud_servicio = @id_solicitud_servicio, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- 6. Datos de prueba que dependen de este esquema (007 corre antes de 019 y no puede nombrar las columnas nuevas) xd
-- ============================================================ xd
-- D-111: la bandera queda en 0 solo para Vacunacion infantil, Examen de agudeza visual y Antropometria completa; todo lo demas, el personalizado
-- incluido (D-108), queda en 1. Se aplica una sola vez, en la corrida que crea la columna, para no deshacer despues un cambio del administrador xd
IF CAST(SESSION_CONTEXT(N'servicios_a_bandera_nueva') AS int) = 1
BEGIN
    EXEC (N'UPDATE dbo.servicio SET se_paga_antes = 0
            WHERE es_personalizado = 0 AND nombre IN (N''Vacunación infantil'', N''Examen de agudeza visual'', N''Antropometría completa'');');
    EXEC sys.sp_set_session_context @key = N'servicios_a_bandera_nueva', @value = 0;
END;
GO

-- ============================================================ xd
-- 7. Permisos (D-51): al final, porque 006 corre antes. Las funciones y los _con_referencia no se conceden xd
-- ============================================================ xd
-- La incidencia solo la escriben los procedimientos (encadenamiento de propiedad); la aplicacion nunca la cambia ni la borra xd
DENY UPDATE, DELETE ON OBJECT::dbo.incidencia_servicio_sin_pagar TO rol_portal_paciente;
-- Compra en linea y lecturas del paciente (las rutas del paciente; la cuenta de la sesion se revisa dentro, D-51) xd
GRANT SELECT ON OBJECT::dbo.vw_servicios_en_linea TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_horarios_servicio TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_comprar_servicios_en_linea TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_servicios_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_compra_servicio_paciente TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_resultado_servicio_paciente TO rol_portal_paciente;
GO
PRINT N'019_servicios: aplicada';
GO

-- ===== Origen: 020_administracion_lecturas.sql ===== xd
/*
  020_administracion_lecturas.sql xd
  Lecturas del administrador y del doctor sobre las bitacoras (SPEC-018 minimo, modulo M8; rubrica "historial de las citas de sus pacientes") y la
  busqueda de clientes sin cuenta del cajero (SPEC-015) xd
  Sin cambios de esquema y sin disparadores nuevos: solo vistas, un ayudante y procedimientos de lectura. Se puede volver a correr (CREATE OR ALTER) xd
  Errores de negocio nuevos, bloque 51180 a 51189: 51180 periodo no valido (el fin antes del inicio o una fecha fuera de 2000-01-01 a 2999-12-31),
  51181 filtro, folio, pagina o busqueda no validos; los demas del bloque quedan sin usar. Se reusan 51040 y 51041 (administrador no disponible o
  sin identificador, 011), 51022 y 51009 (doctor no disponible o sin identificador, 010 y 005) con su significado registrado xd
  Reglas: RN-17 (las bitacoras son de solo insercion: la aplicacion no las lee ni las cambia, solo ejecuta estos procedimientos), RN-58 y D-42 (ninguna
  columna clinica en las bitacoras del administrador; la receta solo se nombra si el desenlace es completed y esta emitida), D-35 (el administrador lee
  todo salvo una consulta en curso y el contenido de una incompleta), D-51 (la aplicacion solo ejecuta procedimientos y lee vistas), D-87 (el actor se
  indica por identificador institucional). Lecturas provisionales: PROVISIONAL (pregunta abierta, P-12) la lectura del administrador no se registra en
  ninguna bitacora; PROVISIONAL (rubrica) el doctor ve el diagnostico solo de las citas que atendio o atiende y solo de una receta emitida, nunca el de
  una consulta en curso ni el de una incompleta (D-42), y solo las citas con el propio doctor: un paciente sin citas con el no devuelve filas xd
  Contrato con el servidor: cada procedimiento devuelve un solo conjunto de resultados, el mas reciente primero, y el total de filas del filtro en el
  parametro de salida @total. Un periodo cubre dias locales completos con los dos extremos incluidos (fn_utc_desde_local) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================ xd
-- Cajero: busqueda de clientes sin cuenta (012 solo trae pacientes) xd
-- ============================================================ xd

-- Identificador y nombre completo; ningun dato de contacto xd
CREATE OR ALTER VIEW dbo.vw_busqueda_cliente_caja
AS
SELECT c.id_cliente_sin_cuenta AS customerId,
       CONCAT(c.nombre, N' ', c.apellido_paterno, CASE WHEN c.apellido_materno IS NULL THEN N'' ELSE N' ' + c.apellido_materno END) AS fullName
FROM dbo.cliente_sin_cuenta AS c;
GO

-- ============================================================ xd
-- Vistas de las bitacoras (solo las leen los procedimientos de este archivo; no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Bitacora de estado de cita con el costo, que vw_bitacora_estado_cita no trae; reutiliza sus textos de estado, politica, banda y actor xd
CREATE OR ALTER VIEW dbo.vw_admin_bitacora_estado_cita
AS
SELECT v.id_bitacora_estado_cita AS logId,
       v.fecha_registro AS loggedAt,
       v.fecha_local AS localAt,
       v.folio_cita AS folio,
       v.estado_anterior AS previousStatus,
       v.estado_nuevo AS newStatus,
       b.precio AS cost,
       v.politica AS policy,
       v.banda_aplicada AS band,
       v.monto_reembolsado AS refundedAmount,
       v.actor AS actor,
       v.motivo AS reason
FROM dbo.vw_bitacora_estado_cita AS v
JOIN dbo.bitacora_estado_cita AS b ON b.id_bitacora_estado_cita = v.id_bitacora_estado_cita;
GO

-- Historial de consultas: sin diagnostico, hallazgos, tratamiento ni instrucciones (D-42). El folio de la receta solo sale si el desenlace es completed
-- y la receta esta emitida: una consulta incompleta o en curso no muestra receta aunque la fila de bitacora guarde un folio xd
CREATE OR ALTER VIEW dbo.vw_admin_bitacora_historial_consulta
AS
SELECT b.id_bitacora_historial_consulta AS logId,
       b.fecha_registro AS loggedAt,
       CAST(dbo.fn_hora_local(b.fecha_registro) AS datetime2(0)) AS localAt,
       ISNULL(cu.identificador_institucional, cu.correo_acceso) AS username,
       ISNULL(ro.nombre, N'Sistema') AS role,
       b.ip_cliente AS ip,
       b.folio_cita AS folio,
       dbo.fn_nombre_doctor(b.id_doctor) AS doctor,
       CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS patient,
       r.folio AS prescriptionFolio,
       b.desenlace_consulta AS outcome,
       e.nombre AS specialty,
       co.codigo AS room
FROM dbo.bitacora_historial_consulta AS b
JOIN dbo.paciente AS p ON p.id_paciente = b.id_paciente
JOIN dbo.especialidad AS e ON e.id_especialidad = b.id_especialidad
JOIN dbo.consultorio AS co ON co.id_consultorio = b.id_consultorio
LEFT JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = b.id_cuenta_actor
LEFT JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
LEFT JOIN dbo.receta AS r ON r.folio = b.folio_receta AND r.estado = 'issued' AND b.desenlace_consulta = 'completed';
GO

-- Rubrica: historial de las citas de un paciente para su doctor (una vista en lugar de disparadores). Una fila por movimiento de estado de cita.
-- D-114: el diagnostico solo aparece en las recetas EMITIDAS por el medico que consulta; en las demas se muestra el guion largo. D-42: nunca el de una
-- consulta en curso ni el de una incompleta. La vista no decide quien consulta: expone el medico que emitio la receta (issuerId, nulo si la receta no esta
-- emitida) y el diagnostico de una receta emitida, y el procedimiento los enmascara segun el doctor de la sesion; por eso la vista no se concede.
-- PROVISIONAL (pregunta abierta, rubrica): el doctor ve los movimientos de TODAS las citas de un paciente con el que tiene o tuvo una cita (no solo las
-- suyas), pero el diagnostico solo de sus propias recetas emitidas xd
CREATE OR ALTER VIEW dbo.vw_doctor_bitacora_citas
AS
SELECT b.id_bitacora_estado_cita AS logId,
       b.fecha_registro AS loggedAt,
       c.id_paciente AS patientId,
       b.folio_cita AS folio,
       b.fecha_inicio_cita AS appointmentAt,
       en.nombre AS status,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       e.nombre AS specialty,
       b.precio AS cost,
       CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS patient,
       CASE WHEN r.estado = 'issued' THEN r.id_doctor END AS issuerId,
       CASE WHEN r.estado = 'issued' THEN r.diagnostico END AS issuedDiagnosis
FROM dbo.bitacora_estado_cita AS b
JOIN dbo.cita AS c ON c.id_cita = b.id_cita
JOIN dbo.estado_cita AS en ON en.id_estado_cita = b.id_estado_cita_nuevo
JOIN dbo.especialidad AS e ON e.id_especialidad = b.id_especialidad
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
LEFT JOIN dbo.receta AS r ON r.id_cita = b.id_cita;
GO

-- ============================================================ xd
-- Ayudantes internos (no se conceden a la aplicacion) xd
-- ============================================================ xd

-- Doctor activo (cuenta, empleado y doctor activos) con ese identificador institucional; nulo si no existe, esta inactivo o es de otro rol xd
CREATE OR ALTER FUNCTION dbo.fn_doctor_activo (@identificador varchar(20))
RETURNS int
AS
BEGIN
    DECLARE @doctor int;
    SELECT @doctor = d.id_doctor
    FROM dbo.cuenta_usuario AS cu
    JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
    JOIN dbo.empleado AS e ON e.id_cuenta_usuario = cu.id_cuenta_usuario
    JOIN dbo.doctor AS d ON d.id_doctor = e.id_empleado
    WHERE cu.identificador_institucional = @identificador AND cu.activo = 1 AND r.codigo = 'doctor' AND e.activo = 1 AND d.activo = 1;
    RETURN @doctor;
END;
GO

-- Valida el periodo (51180), la pagina y el tamano (51181) y devuelve los limites UTC del periodo (el fin es exclusivo) xd
CREATE OR ALTER PROCEDURE dbo.usp_validar_filtros_lectura
    @desde date,
    @hasta date,
    @pagina int OUTPUT,
    @tamano int OUTPUT,
    @desde_utc datetime2(3) OUTPUT,
    @hasta_utc datetime2(3) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @desde IS NOT NULL AND (@desde < '2000-01-01' OR @desde > '2999-12-31') THROW 51180, N'El inicio del periodo está fuera del intervalo permitido.', 1;
    IF @hasta IS NOT NULL AND (@hasta < '2000-01-01' OR @hasta > '2999-12-31') THROW 51180, N'El fin del periodo está fuera del intervalo permitido.', 1;
    IF @desde IS NOT NULL AND @hasta IS NOT NULL AND @hasta < @desde THROW 51180, N'El fin del periodo es anterior a su inicio.', 1;
    SET @pagina = ISNULL(@pagina, 1);
    SET @tamano = ISNULL(@tamano, 25);
    IF @pagina < 1 OR @pagina > 1000000 THROW 51181, N'La página no es válida.', 1;
    IF @tamano < 1 OR @tamano > 100 THROW 51181, N'El tamaño de página va de 1 a 100.', 1;
    SET @desde_utc = CASE WHEN @desde IS NULL THEN NULL ELSE dbo.fn_utc_desde_local(CAST(@desde AS datetime2(3))) END;
    SET @hasta_utc = CASE WHEN @hasta IS NULL THEN NULL ELSE dbo.fn_utc_desde_local(DATEADD(day, 1, CAST(@hasta AS datetime2(3)))) END;
END;
GO

-- Folio de cita exacto: nulo sin filtro; en blanco o con otro formato es un filtro no valido (51181) xd
CREATE OR ALTER PROCEDURE dbo.usp_validar_folio_lectura
    @folio varchar(8000) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @folio IS NULL RETURN;
    SET @folio = dbo.fn_texto_limpio(@folio);
    IF @folio = '' OR LEN(@folio) > 20 OR @folio COLLATE Latin1_General_BIN2 NOT LIKE 'CIT-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'
        THROW 51181, N'El folio de la cita no tiene el formato CIT-AAAA-NNNNNN.', 1;
END;
GO

-- ============================================================ xd
-- Procedimientos del administrador (lectura) xd
-- ============================================================ xd

-- Bitacora de estado de cita (ADM-25): periodo local con los dos extremos incluidos, folio exacto, pagina y total; lo mas reciente primero xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_bitacora_estado_cita
    @identificador_administrador varchar(20),
    @desde date = NULL,
    @hasta date = NULL,
    @folio varchar(8000) = NULL,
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
    EXEC dbo.usp_validar_folio_lectura @folio = @folio OUTPUT;
    SELECT @total = COUNT(*) FROM dbo.vw_admin_bitacora_estado_cita AS v
    WHERE (@desde_utc IS NULL OR v.loggedAt >= @desde_utc) AND (@hasta_utc IS NULL OR v.loggedAt < @hasta_utc) AND (@folio IS NULL OR v.folio = @folio);
    SELECT v.logId, v.loggedAt, v.folio, v.previousStatus, v.newStatus, v.cost, v.policy, v.band, v.refundedAmount, v.actor, v.reason
    FROM dbo.vw_admin_bitacora_estado_cita AS v
    WHERE (@desde_utc IS NULL OR v.loggedAt >= @desde_utc) AND (@hasta_utc IS NULL OR v.loggedAt < @hasta_utc) AND (@folio IS NULL OR v.folio = @folio)
    ORDER BY v.loggedAt DESC, v.logId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- Historial de consultas (ADM-27): sin ninguna columna clinica; la receta solo si el desenlace es completed y esta emitida (D-42) xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_historial_consulta
    @identificador_administrador varchar(20),
    @desde date = NULL,
    @hasta date = NULL,
    @folio varchar(8000) = NULL,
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
    EXEC dbo.usp_validar_folio_lectura @folio = @folio OUTPUT;
    SELECT @total = COUNT(*) FROM dbo.vw_admin_bitacora_historial_consulta AS v
    WHERE (@desde_utc IS NULL OR v.loggedAt >= @desde_utc) AND (@hasta_utc IS NULL OR v.loggedAt < @hasta_utc) AND (@folio IS NULL OR v.folio = @folio);
    SELECT v.logId, v.loggedAt, v.username, v.role, v.ip, v.folio, v.doctor, v.patient, v.prescriptionFolio, v.outcome, v.specialty, v.room
    FROM dbo.vw_admin_bitacora_historial_consulta AS v
    WHERE (@desde_utc IS NULL OR v.loggedAt >= @desde_utc) AND (@hasta_utc IS NULL OR v.loggedAt < @hasta_utc) AND (@folio IS NULL OR v.folio = @folio)
    ORDER BY v.loggedAt DESC, v.logId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- ============================================================ xd
-- Doctor: historial de las citas de sus pacientes (rubrica) xd
-- ============================================================ xd

-- Exactamente uno de @id_paciente o @nombre_paciente (nombre completo, sin distinguir mayusculas ni acentos). El doctor sale de su identificador, nunca
-- de un parametro; un paciente sin citas con ese doctor da cero filas, igual que uno que no existe (RNF-11) xd
CREATE OR ALTER PROCEDURE dbo.usp_listar_bitacora_citas_paciente
    @identificador_doctor varchar(20),
    @id_paciente int = NULL,
    @nombre_paciente nvarchar(4000) = NULL,
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @doctor int, @desde_utc datetime2(3), @hasta_utc datetime2(3);
    IF @identificador_doctor IS NULL THROW 51009, N'Falta el identificador del doctor.', 1;
    SET @doctor = dbo.fn_doctor_activo(@identificador_doctor);
    IF @doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
    EXEC dbo.usp_validar_filtros_lectura @desde = NULL, @hasta = NULL, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    SET @nombre_paciente = dbo.fn_texto_limpio(@nombre_paciente);
    IF (@id_paciente IS NULL AND @nombre_paciente IS NULL) OR (@id_paciente IS NOT NULL AND @nombre_paciente IS NOT NULL)
        THROW 51181, N'Indique el paciente por su identificador o por su nombre completo, no por los dos.', 1;
    IF @id_paciente IS NOT NULL AND @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    IF @nombre_paciente IS NOT NULL AND (LEN(@nombre_paciente) < 3 OR LEN(@nombre_paciente) > 200) THROW 51181, N'El nombre del paciente lleva de 3 a 200 caracteres.', 1;
    -- Alcance: solo pacientes con los que el doctor tiene o tuvo una cita. D-114: el diagnostico solo de las recetas emitidas por este doctor; las demas, el guion largo xd
    SELECT @total = COUNT(*) FROM dbo.vw_doctor_bitacora_citas AS v
    WHERE (v.patientId = @id_paciente OR v.patient = @nombre_paciente COLLATE Latin1_General_CI_AI)
      AND EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = v.patientId AND c.id_doctor = @doctor);
    SELECT v.logId, v.loggedAt, v.folio, v.appointmentAt, v.status, v.doctor, v.specialty, v.cost, v.patient,
           CASE WHEN v.issuerId = @doctor THEN v.issuedDiagnosis ELSE CAST(N'—' AS nvarchar(max)) END AS diagnosis
    FROM dbo.vw_doctor_bitacora_citas AS v
    WHERE (v.patientId = @id_paciente OR v.patient = @nombre_paciente COLLATE Latin1_General_CI_AI)
      AND EXISTS (SELECT 1 FROM dbo.cita AS c WHERE c.id_paciente = v.patientId AND c.id_doctor = @doctor)
    ORDER BY v.loggedAt DESC, v.logId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO

-- ============================================================ xd
-- Ticket del paciente (D-113: total ya pagado, solo lectura) xd
-- ============================================================ xd

-- D-113: el ticket del paciente es de solo lectura y trae SOLO lo ya pagado: las compras de servicios pagadas (solicitud_servicio, con el precio
-- congelado; 012 rechaza las lineas de servicio, asi que el precio sale de la solicitud y no de linea_venta) mas las lineas de las ventas de
-- medicamentos finalizadas cuyo comprador es el paciente. Un servicio esta pagado si su reserva tiene pago en linea o si una linea de una venta
-- finalizada lo cobra en caja; una venta en borrador y un servicio sin pago no cuentan. Lo adeudado bajo D-94 queda fuera mientras no exista la fase 9.
-- ticketTotal es la suma de lineTotal de las filas, repetida en cada una; sin filas el total es cero (usar fn_total_ticket_paciente) xd
CREATE OR ALTER FUNCTION dbo.fn_ticket_paciente (@id_paciente int)
RETURNS TABLE
AS
RETURN
(
    WITH lineas AS (
        SELECT CAST('service' AS varchar(10)) AS kind,
               r.folio AS reference,
               ss.nombre_servicio_congelado AS itemName,
               CAST(ss.cantidad AS int) AS quantity,
               ss.precio_unitario AS unitPrice,
               CAST(ss.cantidad * ss.precio_unitario AS decimal(12,2)) AS lineTotal,
               ss.fecha_creacion AS createdAt
        FROM dbo.solicitud_servicio AS ss
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE r.id_paciente = @id_paciente
          AND (EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pl WHERE pl.id_reserva_servicio = ss.id_reserva_servicio)
               OR EXISTS (SELECT 1 FROM dbo.linea_venta AS l2 JOIN dbo.venta AS v2 ON v2.id_venta = l2.id_venta AND v2.estado = 'finalized'
                          WHERE l2.id_solicitud_servicio = ss.id_solicitud_servicio))
        UNION ALL
        SELECT 'medication', v.folio_recibo, m.nombre, lv.cantidad, lv.precio_unitario,
               CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)), v.fecha_finalizacion
        FROM dbo.linea_venta AS lv
        JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
        JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
        WHERE v.id_paciente = @id_paciente AND lv.id_medicamento IS NOT NULL
    )
    SELECT l.kind, l.reference, l.itemName, l.quantity, l.unitPrice, l.lineTotal, l.createdAt,
           CAST(SUM(l.lineTotal) OVER () AS decimal(12,2)) AS ticketTotal
    FROM lineas AS l
);
GO

-- Total ya pagado del paciente: la suma del desglose; cero si no hay compras pagadas xd
CREATE OR ALTER FUNCTION dbo.fn_total_ticket_paciente (@id_paciente int)
RETURNS decimal(12,2)
AS
BEGIN
    RETURN ISNULL((SELECT SUM(t.lineTotal) FROM dbo.fn_ticket_paciente(@id_paciente) AS t), 0);
END;
GO

-- Envoltorio del ticket: lo emite solo el administrador (usp_resolver_administrador: recepcion, caja y doctores reciben 51040) y devuelve el desglose
-- con el total en cada fila. Sin concesion y sin ruta por ahora: no se llama desde la aplicacion xd
CREATE OR ALTER PROCEDURE dbo.usp_ticket_paciente
    @identificador_administrador varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    IF @id_paciente IS NULL OR @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    SELECT t.kind, t.reference, t.itemName, t.quantity, t.unitPrice, t.lineTotal, t.createdAt, t.ticketTotal
    FROM dbo.fn_ticket_paciente(@id_paciente) AS t
    ORDER BY t.createdAt, t.reference;
END;
GO

-- ============================================================ xd
-- Permisos (D-51): solo EXECUTE de los dos procedimientos del administrador y SELECT de la busqueda de clientes del cajero. Ni las bitacoras ni sus
-- vistas se leen directamente, y los ayudantes no se conceden. El historial de citas del doctor, las funciones del ticket y su envoltorio quedan SIN concesion
-- y sin ruta hasta que el dueno decida (prioridad de la rubrica) xd
-- ============================================================ xd

GRANT EXECUTE ON OBJECT::dbo.usp_listar_bitacora_estado_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_listar_historial_consulta TO rol_portal_paciente;
GRANT SELECT ON OBJECT::dbo.vw_busqueda_cliente_caja TO rol_portal_paciente;
GO

-- ===== Origen: 021_d94_servicios_hospital.sql ===== xd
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
            IF @mismo = 1 AND (EXISTS (SELECT ss.id_servicio, ss.fecha_inicio_programado FROM dbo.solicitud_servicio AS ss WHERE ss.id_reserva_servicio = @id_reserva
                                       EXCEPT SELECT l.id_servicio, l.inicio FROM @lin AS l)
                               OR EXISTS (SELECT l.id_servicio, l.inicio FROM @lin AS l
                                          EXCEPT SELECT ss.id_servicio, ss.fecha_inicio_programado FROM dbo.solicitud_servicio AS ss WHERE ss.id_reserva_servicio = @id_reserva))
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
        SELECT @estado = ss.estado_cumplimiento, @viejo = ss.fecha_inicio_programado
        FROM dbo.solicitud_servicio AS ss WITH (UPDLOCK, HOLDLOCK) WHERE ss.id_solicitud_servicio = @id_solicitud_servicio;
        SET @ref = ISNULL(@fecha_referencia, SYSUTCDATETIME());

        IF @estado IS NULL THROW 51125, N'La solicitud de servicio no existe.', 1;
        IF @estado <> 'pending_collection' THROW 51129, N'Solo se reprograma una compra Pendiente de cobro.', 1;
        IF @ref <= DATEADD(minute, 15, @viejo) THROW 51129, N'La compra todavía se puede cobrar en su horario; se reprograma cuando el cobro vence.', 1;
        IF EXISTS (SELECT 1 FROM dbo.fn_turno_de_instante(@ref) AS t WHERE t.caja_vende_servicios = 0)
            THROW 51120, N'De noche la caja vende solo medicamentos: la compra se reprograma de día.', 1;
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
            -- Servicios agregados: mismo conjunto (servicio, descripcion, motivo) y el mismo numero xd
            IF @mismo = 1 AND ((SELECT COUNT(*) FROM @alta) <> (SELECT COUNT(*) FROM dbo.linea_venta AS lv
                                       JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio
                                       JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                                       JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = rs.id_cuenta_reserva JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
                                       WHERE lv.id_venta = @id_venta AND ro.codigo = 'cashier')
                               OR EXISTS (SELECT a.id_servicio, ISNULL(a.descripcion, N''), ISNULL(a.motivo, N'') FROM @alta AS a
                                          EXCEPT SELECT ss.id_servicio, ISNULL(ss.descripcion_personalizada, N''), ISNULL(ss.motivo_personalizado, N'')
                                          FROM dbo.linea_venta AS lv
                                          JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio
                                          JOIN dbo.reserva_servicio AS rs ON rs.id_reserva_servicio = ss.id_reserva_servicio
                                          JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = rs.id_cuenta_reserva JOIN dbo.rol AS ro ON ro.id_rol = cu.id_rol
                                          WHERE lv.id_venta = @id_venta AND ro.codigo = 'cashier'))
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

-- ===== Origen: 022_disparador_insercion_bitacora.sql ===== xd
/*
  022_disparador_insercion_bitacora.sql xd
  Disparador AFTER INSERT sobre la bitacora de estado de las citas (rubrica 3P: "2 Triggers, uno de cada tipo"; el de UPDATE ya existe, por ejemplo
  trg_cuenta_usuario_identificador_acceso de 001 y trg_venta_finalizada_inmutable de 012). Decision D-115 del dueno (2026-12-05): AFTER INSERT sobre
  bitacora_estado_cita que valida cada fila nueva contra su cita, en la base comun, con la suite completa xd
  No cambia ningun procedimiento ni la politica SQL primero (D-51): los procedimientos siguen escribiendo la bitacora; el disparador solo comprueba que
  cada fila nueva describa la cita a la que apunta (folio, especialidad e inicio iguales a los de dbo.cita) y rechaza la insercion completa si no.
  Asi una fila mal formada, escrita por un procedimiento con un error o por un INSERT directo de un usuario con permisos, nunca queda en la bitacora xd
  Error nuevo: 51090 (bloque libre 51090 a 51099, registrado en glosario.md). Se puede volver a correr (CREATE OR ALTER) xd
*/
USE Hospital;
GO

CREATE OR ALTER TRIGGER dbo.trg_bitacora_estado_cita_valida_insercion ON dbo.bitacora_estado_cita
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    -- Una fila nueva es valida si su cita existe y el folio, la especialidad y el inicio coinciden con los de esa cita (comparacion binaria del folio) xd
    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN dbo.cita AS c ON c.id_cita = i.id_cita
               WHERE c.id_cita IS NULL
                  OR i.folio_cita COLLATE Latin1_General_BIN2 <> c.folio COLLATE Latin1_General_BIN2
                  OR i.id_especialidad <> c.id_especialidad
                  OR i.fecha_inicio_cita <> c.fecha_inicio)
        THROW 51090, N'La fila de la bitacora no corresponde a su cita (folio, especialidad o inicio distintos).', 1;
END;
GO

-- ===== Origen: 023_integracion_barridos.sql ===== xd
/*
  023_integracion_barridos.sql xd
  Integracion de los carriles: redefine dbo.usp_ejecutar_barridos (009) para que conserve todos sus pasos (vencimiento de citas, inasistencia automatica
  D-91 y reembolsos simulados), su firma y su unico conjunto de resultados (expiredCount, noShowCount, completedRefunds), y agregue el paso de la
  ventana clinica de 24 h de la migracion 018: EXEC dbo.usp_barrer_ventana_clinica (D-57; P-05 y Q-8 PROVISIONALES). El paso va antes de los reembolsos
  porque marcar una consulta incompleta puede crear una solicitud de reembolso que el mismo barrido ya puede procesar xd
  No agrega errores ni columnas; los permisos de CREATE OR ALTER se conservan. Se puede volver a correr xd
*/
USE Hospital;
GO

CREATE OR ALTER PROCEDURE dbo.usp_ejecutar_barridos
    @retraso_reembolso_minutos int = 5
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @rc int, @ref datetime2(3), @vencidas int, @marcadas int, @incompletas int, @completados int;
    -- Siempre abre su propia transaccion (el candado la exige, tambien bajo INSERT ... EXEC); solo deshace si es suya, porque un ROLLBACK dentro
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

-- ===== Origen: 024_orden_candados_identidad.sql ===== xd
/*
  024_orden_candados_identidad.sql xd
  Orden de candados de la identidad (SPEC-009 CA-13, CA-17; prueba_concurrencia_identidad.sh R4): corrige el interbloqueo 1205 entre la validacion de
  una sesion y la baja de su cuenta. No cambia esquema, firmas, resultados, guardas, errores ni permisos; solo el orden de las escrituras dentro de la
  transaccion. Se puede volver a correr (CREATE OR ALTER; los permisos de 013 se conservan porque ALTER no los toca) xd
  Causa (grafos xml_deadlock_report de system_health del 2026-12-05): el lector (usp_validar_sesion_con_referencia y usp_resolver_sesion) lee
  sesion_usuario JOIN cuenta_usuario en READ COMMITTED y retiene S sobre la llave de la sesion mientras espera S sobre la cuenta; la baja tenia ya X
  sobre la cuenta (UPDATE activo = 0) y despues pedia X sobre esa misma sesion en usp_revocar_sesiones_cuenta. Orden cuenta -> sesion contra
  sesion -> cuenta: ciclo xd
  Arreglo: la escritura toma primero U sobre la cuenta (UPDLOCK, HOLDLOCK, igual que antes; U es compatible con el S del lector), revoca las sesiones
  (X sobre las sesiones) y solo despues actualiza la cuenta (U -> X). Asi el lector que ya tiene S sobre la sesion obtiene su S sobre la cuenta,
  termina y suelta; y el que llega despues espera la sesion sin tener la cuenta. El empleado y el doctor se siguen actualizando despues de la cuenta,
  como en 013, para que usp_leer_actor_sesion (cuenta -> empleado) no forme otro ciclo xd
  Procedimientos redefinidos (cuerpo de 013 con el mismo contenido salvo el orden):
  usp_cambiar_estado_cuenta_interno (la baja revoca antes del UPDATE de la cuenta; observado en R4) y usp_cambiar_contrasena_propia_con_referencia
  (con @revocar_otras = 1 revoca antes del UPDATE del hash; la misma forma, preventivo, no observado) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Interno, sin concesion. Matriz: el administrador solo sobre cuentas de recepcion (D-47); recepcion sobre doctor, cajero y paciente (D-35); una cuenta de
-- administrador nunca es destino (P-02); cualquier otra combinacion es "destino no permitido" (D-71: nunca cambia el rol). Al desactivar revoca todas las
-- sesiones en la misma transaccion. @sincronizar_empleado = 1 pone el mismo valor en empleado.activo y doctor.activo: PROVISIONAL (R10, el dueno no ha
-- decidido cual marca manda; hoy la agenda exige las dos). Devuelve por parametros, no por conjunto de resultados xd
-- Orden de candados (024): U sobre la cuenta, U sobre el empleado, X sobre las sesiones (solo la baja), X sobre la cuenta, X sobre empleado y doctor xd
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
        -- La baja revoca las sesiones ANTES de tomar X sobre la cuenta: el lector va sesion -> cuenta y la baja de 013 iba cuenta -> sesion (1205 en R4) xd
        SET @r_revocadas = 0;
        IF @activar = 0
            EXEC dbo.usp_revocar_sesiones_cuenta @id_cuenta = @id_cuenta_objetivo, @motivo = 'account_deactivated', @fecha_referencia = @ref, @revocadas = @r_revocadas OUTPUT;
        IF @activar = 1
            UPDATE dbo.cuenta_usuario SET activo = 1, fecha_reactivacion = @ref WHERE id_cuenta_usuario = @id_cuenta_objetivo;
        ELSE
            UPDATE dbo.cuenta_usuario SET activo = 0, fecha_desactivacion = @ref WHERE id_cuenta_usuario = @id_cuenta_objetivo;
        IF @sincronizar_empleado = 1 AND @r_id_empleado IS NOT NULL
        BEGIN
            UPDATE dbo.empleado SET activo = @activar WHERE id_empleado = @r_id_empleado;
            UPDATE dbo.doctor SET activo = @activar WHERE id_doctor = @r_id_empleado;
        END;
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

-- Contrasena propia (D-64, MED-10, CA-14, CA-17): la aplicacion verifico la actual y manda el hash que verifico; aqui se compara bajo candado de la cuenta
-- (compare-and-set: 51077 si cambio). El hash nuevo debe ser Argon2id. Por omision revoca las otras sesiones (SPEC-009: el dueno puede declinarlo).
-- No depende del rol; la ruta lo abre a paciente y doctor xd
-- Orden de candados (024): U sobre la cuenta, X sobre las otras sesiones (si se revocan), X sobre la cuenta; el mismo orden que la baja xd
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
        -- Las otras sesiones se revocan ANTES de tomar X sobre la cuenta, como en la baja (024): el lector va sesion -> cuenta xd
        IF @revocar_otras = 1
            EXEC dbo.usp_revocar_sesiones_cuenta @id_cuenta = @id_cuenta, @motivo = 'password_changed', @fecha_referencia = @ref, @excepto_sesion = @id_sesion;
        UPDATE dbo.cuenta_usuario SET hash_contrasena = @hash_nuevo WHERE id_cuenta_usuario = @id_cuenta;
        INSERT INTO dbo.bitacora_evento_cuenta (id_cuenta_usuario, tipo_evento, tipo_actor, id_cuenta_actor, fecha_registro)
        VALUES (@id_cuenta, 'password_changed', @rol, @id_cuenta, @ref);
        SELECT @ref AS changedAt;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @propia = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- ===== Origen: 025_revision_final.sql ===== xd
/*
  025_revision_final.sql xd
  Arreglos de la revision final del proyecto (SPEC-009, SPEC-011 y SPEC-005). No edita las migraciones 001-024: todo es CREATE OR ALTER, GRANT y REVOKE
  idempotentes, asi que se puede correr dos veces. No abre errores nuevos. Depende de 009, 012, 013, 015, 016, 017 y 020. xd
  1) Retira de rol_portal_paciente lo concedido en 016 a funciones que el dueno recorto y que ninguna ruta usa: la autoalta (usp_registrar_paciente_con_cuenta, que
     ademas dejaba enumerar CURP por sus errores distintos), el alta de paciente por recepcion, el alta de tecnico y vw_pacientes_recepcion. Los procedimientos
     siguen existiendo y los llama dbo en las pruebas; vw_personal_recepcion y usp_registrar_empleado se quedan. xd
  2) usp_vista_previa_cancelacion: el interno recibe la cuenta de la sesion y aplica la regla de usp_cancelar_cita_con_referencia (la propia cuenta o, solo por
     un menor, la del tutor activo); el envoltorio de 015 se la pasa. El tutor de un adulto con cuenta propia ve cancelable = 0, no 1 y luego 51021. xd
  4) D-117: usp_listar_bitacora_citas_paciente y vw_doctor_bitacora_citas (020); 5) D-118: fn_ticket_paciente, fn_total_ticket_paciente, usp_ticket_paciente y fn_venta_anulada.
  3) fn_consultas_doctor: una cita sin pagar (estado 1) sale not_applicable, no not_started, porque no hay consulta que iniciar. xd
*/
USE Hospital;
GO

-- ============================================================ xd
-- 1) Concesiones de lo recortado xd
-- ============================================================ xd
REVOKE EXECUTE ON OBJECT::dbo.usp_registrar_paciente_con_cuenta FROM rol_portal_paciente;
REVOKE EXECUTE ON OBJECT::dbo.usp_registrar_paciente_recepcion FROM rol_portal_paciente;
REVOKE EXECUTE ON OBJECT::dbo.usp_registrar_tecnico FROM rol_portal_paciente;
REVOKE SELECT ON OBJECT::dbo.vw_pacientes_recepcion FROM rol_portal_paciente;
GO

-- ============================================================ xd
-- 2) Vista previa de la cancelacion con la cuenta de la sesion xd
-- ============================================================ xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion_con_referencia
    @folio varchar(20),
    @id_paciente int,
    @fecha_referencia datetime2(3) = NULL,
    @conjunto tinyint = NULL,
    @id_cuenta_actor int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ref datetime2(3) = ISNULL(@fecha_referencia, SYSUTCDATETIME());
    DECLARE @id_cita int, @id_pac_cita int, @estado_bd tinyint, @estado tinyint, @inicio datetime2(3), @politica smallint, @limite datetime2(3);
    DECLARE @pagado decimal(12,2) = 0, @cancelable bit, @motivo nvarchar(120), @porcentaje decimal(5,2);
    DECLARE @hay_pago bit = 0, @cuenta int, @cta_paciente int, @cta_tutor int, @es_menor bit;

    IF @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan datos obligatorios para la vista previa de la cancelación.', 1;
    SELECT @id_cita = c.id_cita, @id_pac_cita = c.id_paciente, @estado_bd = c.id_estado_cita, @inicio = c.fecha_inicio,
           @politica = c.id_politica_cancelacion, @limite = c.fecha_limite_pago
    FROM dbo.cita AS c WHERE c.folio = @folio;
    -- Una cita ajena o inexistente da el mismo error, para no revelar su existencia xd
    IF @id_cita IS NULL OR @id_pac_cita <> @id_paciente THROW 51019, N'La cita no existe para este paciente.', 1;

    -- Estado efectivo: una cita en estado 1 con el plazo vencido ya es de estado 3 (D-24, D-89), aunque el barrido aun no la haya vencido xd
    -- y, con D-91, una cita en estado 2 pasada de inicio + 15 minutos sin llegada ni receta ya es de estado 7 xd
    SELECT @estado = ef.id_estado FROM dbo.fn_estado_efectivo_cita(@id_cita, @estado_bd, @limite, @inicio, @ref) AS ef;
    SET @cancelable = CASE WHEN @estado IN (1, 2) AND @ref < @inicio THEN 1 ELSE 0 END;
    SET @motivo = CASE
        WHEN @cancelable = 1 THEN NULL
        WHEN @estado = 3 THEN N'La cita venció por falta de pago.'
        WHEN @estado = 4 THEN N'La cita ya fue cancelada.'
        WHEN @estado = 5 THEN N'La cita fue cancelada por el doctor.'
        WHEN @estado = 6 THEN N'La cita ya fue atendida.'
        WHEN @estado = 7 THEN N'La cita ya pasó y el paciente no acudió.'
        WHEN @estado = 8 THEN N'La atención de la cita quedó incompleta.'
        ELSE N'La cita ya comenzó' END;
    -- Sin una cuenta autorizada (propia o de tutor activo) la cancelacion fallaria, asi que no se ofrece xd
    IF @cancelable = 1
    BEGIN
        IF @id_cuenta_actor IS NULL
            SELECT @cuenta = f.id_cuenta_usuario FROM dbo.fn_cuenta_cancelacion_paciente(@id_pac_cita, @ref) AS f;
        ELSE
        BEGIN
            -- Con la cuenta de la sesion (015) se aplica la misma regla que usp_cancelar_cita_con_referencia: la propia cuenta del paciente o, solo por un
            -- menor, la del tutor activo. El tutor de un adulto con cuenta propia ya no ve cancelable = 1 (revision final) xd
            SELECT @cta_paciente = p.id_cuenta_usuario,
                   @es_menor = CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(@ref) AS date)) < 18 THEN 1 ELSE 0 END
            FROM dbo.paciente AS p WHERE p.id_paciente = @id_pac_cita;
            SELECT @cta_tutor = t.id_cuenta_usuario
            FROM dbo.paciente_tutor AS pt JOIN dbo.tutor AS t ON t.id_tutor = pt.id_tutor
            WHERE pt.id_paciente = @id_pac_cita AND pt.activo = 1;
            SELECT @cuenta = cu.id_cuenta_usuario
            FROM dbo.cuenta_usuario AS cu
            WHERE cu.id_cuenta_usuario = @id_cuenta_actor AND cu.activo = 1
              AND (cu.id_cuenta_usuario = @cta_paciente OR (cu.id_cuenta_usuario = @cta_tutor AND @es_menor = 1));
        END;
        IF @cuenta IS NULL
            SELECT @cancelable = 0, @motivo = N'No hay una cuenta activa que pueda cancelar esta cita.';
    END;
    IF @estado = 2
        SELECT @pagado = pg.monto, @hay_pago = 1
        FROM dbo.linea_captura AS lc JOIN dbo.pago_en_linea AS pg ON pg.id_linea_captura = lc.id_linea_captura
        WHERE lc.id_cita = @id_cita;
    SET @porcentaje = dbo.fn_porcentaje_reembolso(@ref, @inicio, @politica);

    IF @conjunto IS NULL OR @conjunto = 1
        SELECT c.folio AS folio,
               ec.nombre AS status,
               @cancelable AS cancelable,
               @motivo AS reason,
               c.fecha_inicio AS startAt,
               @pagado AS paidAmount,
               @hay_pago AS refundable,
               -- Sin pago verificado (cita sin pagar o gratuita, D-80) no se reembolsa nada, aunque la banda sea de 100 % xd
               CASE WHEN @cancelable = 1 THEN CASE WHEN @hay_pago = 1 THEN @porcentaje ELSE CAST(0 AS decimal(5,2)) END END AS currentPercent,
               CASE WHEN @cancelable = 1 THEN dbo.fn_monto_reembolso(@pagado, CASE WHEN @hay_pago = 1 THEN @porcentaje ELSE CAST(0 AS decimal(5,2)) END) END AS estimatedRefund
        FROM dbo.cita AS c
        JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = @estado
        WHERE c.id_cita = @id_cita;

    -- Solo se listan las bandas cuando la cita se puede cancelar y hay un pago que reembolsar xd
    IF @conjunto IS NULL OR @conjunto = 2
        SELECT b.porcentaje AS [percent], b.desde_utc AS fromAt, b.hasta_utc AS toAt, b.es_actual AS isCurrent
        FROM dbo.fn_bandas_cancelacion(@inicio, @politica, @ref) AS b
        WHERE @cancelable = 1 AND @hay_pago = 1
        ORDER BY b.orden;
END;
GO

-- Envoltorio de 015 con la cuenta de la sesion: ademas de comprobar que la cuenta ve al paciente, se la pasa al interno para que cancelable coincida con
-- lo que usp_cancelar_cita aceptaria xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion
    @id_cuenta_actor int,
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan datos obligatorios para la vista previa de la cancelación.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51019, N'La cita no existe para este paciente.', 1;
    EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = NULL, @conjunto = NULL, @id_cuenta_actor = @id_cuenta_actor;
END;
GO
GRANT EXECUTE ON OBJECT::dbo.usp_vista_previa_cancelacion TO rol_portal_paciente;
GO


-- ============================================================ xd
-- 3) Consultas del medico: una cita sin pagar (estado 1) es not_applicable xd
-- ============================================================ xd
CREATE OR ALTER FUNCTION dbo.fn_consultas_doctor (@ref datetime2(3))
RETURNS TABLE
AS
RETURN
SELECT c.id_cita AS appointmentId,
       c.folio AS folio,
       p.nombre + N' ' + p.apellido_paterno + ISNULL(N' ' + p.apellido_materno, N'') AS patient,
       CAST(CASE WHEN dbo.fn_edad_paciente(p.fecha_nacimiento, CAST(dbo.fn_hora_local(c.fecha_inicio) AS date)) < 18 THEN 1 ELSE 0 END AS bit) AS isMinor,
       c.fecha_inicio AS startAt,
       c.fecha_fin AS endAt,
       CAST(dbo.fn_hora_local(c.fecha_inicio) AS date) AS localDate,
       co.codigo AS room,
       CAST(ef.id_estado AS varchar(18)) AS statusCode,
       ec.nombre AS [status],
       CAST(CASE WHEN c.precio = 0 THEN 1 ELSE 0 END AS bit) AS isFree,
       l.fecha_llegada AS arrivedAt,
       CAST(CASE WHEN rc.estado IS NULL AND ef.id_estado IN (1, 3, 4, 5, 7) THEN 'not_applicable' -- sin pagar tampoco hay consulta que iniciar xd
                 WHEN ef.id_estado = 8 AND rc.estado IS NULL THEN 'incomplete' -- atencion incompleta ya cerrada sin fila de receta (007) xd
                 WHEN rc.estado IS NULL THEN 'not_started'
                 WHEN rc.estado = 'issued' THEN 'closed'
                 WHEN rc.estado = 'incomplete' THEN 'incomplete'
                 WHEN @ref < c.fecha_fin THEN 'in_progress'
                 WHEN @ref < DATEADD(hour, 24, c.fecha_inicio) THEN 'to_close'
                 ELSE 'window_expired' END AS varchar(14)) AS consultationState,
       cd.identificador_institucional AS identificador_doctor
FROM dbo.cita AS c
CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
JOIN dbo.estado_cita AS ec ON ec.id_estado_cita = ef.id_estado
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.consultorio AS co ON co.id_consultorio = c.id_consultorio
JOIN dbo.empleado AS ed ON ed.id_empleado = c.id_doctor
JOIN dbo.cuenta_usuario AS cd ON cd.id_cuenta_usuario = ed.id_cuenta_usuario
LEFT JOIN dbo.llegada AS l ON l.id_cita = c.id_cita
LEFT JOIN dbo.receta AS rc ON rc.id_cita = c.id_cita;
GO

-- ============================================================ xd
-- 4) D-117: el historial de citas del medico exige una cita en estado 2, 5, 6 u 8 con el paciente xd
-- ============================================================ xd
-- D-117 (reemplaza la lectura provisional de 020): el doctor ve los movimientos de TODAS las citas de un paciente con el que tiene al menos una cita en estado
-- 2, 5, 6 u 8; el filtro esta en usp_listar_bitacora_citas_paciente porque la vista no conoce al doctor. El diagnostico solo de sus recetas emitidas (D-114) xd
CREATE OR ALTER VIEW dbo.vw_doctor_bitacora_citas
AS
SELECT b.id_bitacora_estado_cita AS logId,
       b.fecha_registro AS loggedAt,
       c.id_paciente AS patientId,
       b.folio_cita AS folio,
       b.fecha_inicio_cita AS appointmentAt,
       en.nombre AS status,
       dbo.fn_nombre_doctor(c.id_doctor) AS doctor,
       e.nombre AS specialty,
       b.precio AS cost,
       CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS patient,
       CASE WHEN r.estado = 'issued' THEN r.id_doctor END AS issuerId,
       CASE WHEN r.estado = 'issued' THEN r.diagnostico END AS issuedDiagnosis
FROM dbo.bitacora_estado_cita AS b
JOIN dbo.cita AS c ON c.id_cita = b.id_cita
JOIN dbo.estado_cita AS en ON en.id_estado_cita = b.id_estado_cita_nuevo
JOIN dbo.especialidad AS e ON e.id_especialidad = b.id_especialidad
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
LEFT JOIN dbo.receta AS r ON r.id_cita = b.id_cita;
GO
CREATE OR ALTER PROCEDURE dbo.usp_listar_bitacora_citas_paciente
    @identificador_doctor varchar(20),
    @id_paciente int = NULL,
    @nombre_paciente nvarchar(4000) = NULL,
    @pagina int = 1,
    @tamano int = 25,
    @total int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @doctor int, @desde_utc datetime2(3), @hasta_utc datetime2(3), @ref datetime2(3) = SYSUTCDATETIME();
    IF @identificador_doctor IS NULL THROW 51009, N'Falta el identificador del doctor.', 1;
    SET @doctor = dbo.fn_doctor_activo(@identificador_doctor);
    IF @doctor IS NULL THROW 51022, N'La cuenta de médico configurada no está disponible.', 1;
    EXEC dbo.usp_validar_filtros_lectura @desde = NULL, @hasta = NULL, @pagina = @pagina OUTPUT, @tamano = @tamano OUTPUT,
         @desde_utc = @desde_utc OUTPUT, @hasta_utc = @hasta_utc OUTPUT;
    SET @nombre_paciente = dbo.fn_texto_limpio(@nombre_paciente);
    IF (@id_paciente IS NULL AND @nombre_paciente IS NULL) OR (@id_paciente IS NOT NULL AND @nombre_paciente IS NOT NULL)
        THROW 51181, N'Indique el paciente por su identificador o por su nombre completo, no por los dos.', 1;
    IF @id_paciente IS NOT NULL AND @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    IF @nombre_paciente IS NOT NULL AND (LEN(@nombre_paciente) < 3 OR LEN(@nombre_paciente) > 200) THROW 51181, N'El nombre del paciente lleva de 3 a 200 caracteres.', 1;
    -- Alcance (D-117): solo pacientes con los que el doctor tiene al menos una cita en estado efectivo 2, 5, 6 u 8 (D-91: una cita en 2 vencida sin llegada ni receta ya es 7); una cita en estado 1 o 3 no abre el historial. D-114: el diagnostico solo de las recetas emitidas por este doctor; las demas, el guion largo xd
    SELECT @total = COUNT(*) FROM dbo.vw_doctor_bitacora_citas AS v
    WHERE (v.patientId = @id_paciente OR v.patient = @nombre_paciente COLLATE Latin1_General_CI_AI)
      AND EXISTS (SELECT 1 FROM dbo.cita AS c CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
                  WHERE c.id_paciente = v.patientId AND c.id_doctor = @doctor AND ef.id_estado IN (2, 5, 6, 8));
    SELECT v.logId, v.loggedAt, v.folio, v.appointmentAt, v.status, v.doctor, v.specialty, v.cost, v.patient,
           CASE WHEN v.issuerId = @doctor THEN v.issuedDiagnosis ELSE CAST(N'—' AS nvarchar(max)) END AS diagnosis
    FROM dbo.vw_doctor_bitacora_citas AS v
    WHERE (v.patientId = @id_paciente OR v.patient = @nombre_paciente COLLATE Latin1_General_CI_AI)
      AND EXISTS (SELECT 1 FROM dbo.cita AS c CROSS APPLY dbo.fn_estado_efectivo_cita(c.id_cita, c.id_estado_cita, c.fecha_limite_pago, c.fecha_inicio, @ref) AS ef
                  WHERE c.id_paciente = v.patientId AND c.id_doctor = @doctor AND ef.id_estado IN (2, 5, 6, 8))
    ORDER BY v.loggedAt DESC, v.logId DESC
    OFFSET (CAST(@pagina - 1 AS bigint) * @tamano) ROWS FETCH NEXT @tamano ROWS ONLY;
END;
GO
-- ============================================================ xd
-- 5) D-118: el ticket del paciente marca las ventas anuladas y no las resta del total mientras P-07 siga abierta xd
-- ============================================================ xd
-- D-118: una venta esta anulada si su solicitud de anulacion mas reciente esta aprobada (la misma regla de vw_recibos_caja); sin concesion xd
CREATE OR ALTER FUNCTION dbo.fn_venta_anulada (@id_venta int)
RETURNS bit
AS
BEGIN
    RETURN CAST(CASE WHEN EXISTS (SELECT 1 FROM (SELECT TOP (1) s.estado FROM dbo.solicitud_anulacion_venta AS s WHERE s.id_venta = @id_venta
                                                 ORDER BY s.fecha_solicitud DESC, s.id_solicitud_anulacion_venta DESC) AS u WHERE u.estado = 'approved')
                     THEN 1 ELSE 0 END AS bit);
END;
GO

-- D-118: una venta con la anulacion aprobada sigue en el desglose con voided = 1 y NO se resta del total mientras P-07 siga abierta: el total no cambia xd
CREATE OR ALTER FUNCTION dbo.fn_ticket_paciente (@id_paciente int)
RETURNS TABLE
AS
RETURN
(
    WITH lineas AS (
        SELECT CAST('service' AS varchar(10)) AS kind,
               r.folio AS reference,
               ss.nombre_servicio_congelado AS itemName,
               CAST(ss.cantidad AS int) AS quantity,
               ss.precio_unitario AS unitPrice,
               CAST(ss.cantidad * ss.precio_unitario AS decimal(12,2)) AS lineTotal,
               ss.fecha_creacion AS createdAt,
               -- Un servicio pagado en linea no se anula (D-78); el cobrado en caja se marca si la venta que lo cobra tiene la anulacion aprobada (D-118) xd
               CAST(CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pl WHERE pl.id_reserva_servicio = ss.id_reserva_servicio)
                          AND EXISTS (SELECT 1 FROM dbo.linea_venta AS l3 WHERE l3.id_solicitud_servicio = ss.id_solicitud_servicio AND dbo.fn_venta_anulada(l3.id_venta) = 1)
                         THEN 1 ELSE 0 END AS bit) AS voided
        FROM dbo.solicitud_servicio AS ss
        JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio
        WHERE r.id_paciente = @id_paciente
          AND (EXISTS (SELECT 1 FROM dbo.pago_en_linea AS pl WHERE pl.id_reserva_servicio = ss.id_reserva_servicio)
               OR EXISTS (SELECT 1 FROM dbo.linea_venta AS l2 JOIN dbo.venta AS v2 ON v2.id_venta = l2.id_venta AND v2.estado = 'finalized'
                          WHERE l2.id_solicitud_servicio = ss.id_solicitud_servicio))
        UNION ALL
        SELECT 'medication', v.folio_recibo, m.nombre, lv.cantidad, lv.precio_unitario,
               CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)), v.fecha_finalizacion, dbo.fn_venta_anulada(v.id_venta)
        FROM dbo.linea_venta AS lv
        JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
        JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
        WHERE v.id_paciente = @id_paciente AND lv.id_medicamento IS NOT NULL
    )
    SELECT l.kind, l.reference, l.itemName, l.quantity, l.unitPrice, l.lineTotal, l.createdAt,
           CAST(SUM(l.lineTotal) OVER () AS decimal(12,2)) AS ticketTotal,
           l.voided
    FROM lineas AS l
);
GO
CREATE OR ALTER FUNCTION dbo.fn_total_ticket_paciente (@id_paciente int)
RETURNS decimal(12,2)
AS
BEGIN
    RETURN ISNULL((SELECT SUM(t.lineTotal) FROM dbo.fn_ticket_paciente(@id_paciente) AS t), 0);
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_ticket_paciente
    @identificador_administrador varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cuenta int;
    EXEC dbo.usp_resolver_administrador @identificador = @identificador_administrador, @cuenta = @cuenta OUTPUT;
    IF @id_paciente IS NULL OR @id_paciente < 1 THROW 51181, N'El identificador del paciente no es válido.', 1;
    SELECT t.kind, t.reference, t.itemName, t.quantity, t.unitPrice, t.lineTotal, t.createdAt, t.ticketTotal, t.voided
    FROM dbo.fn_ticket_paciente(@id_paciente) AS t
    ORDER BY t.createdAt, t.reference;
END;
GO
PRINT N'025_revision_final: aplicada';
GO

-- ===== Origen: 026_integracion_servicios.sql ===== xd
/*
  026_integracion_servicios.sql xd
  RESERVADA por el integrador el 2026-12-05 (construccion de lo recortado, plan hasta el domingo 2026-12-06). Sin contenido todavia: el carril que la construye reemplaza este archivo completo xd
  Servicios: lo que redefine objetos de 020 a 025 (barridos, ticket, lecturas) para M6 y D-94. Errores de los bloques de 019 y 021 xd
  Si el carril se recorta, este archivo queda vacio para que db_build_script.py no encuentre un hueco en la numeracion xd
*/
PRINT N'026_integracion_servicios: reservada, sin contenido';
GO

-- ===== Origen: 027_personal_horarios.sql ===== xd
/*
  027_personal_horarios.sql xd
  RESERVADA por el integrador el 2026-12-05 (construccion de lo recortado, plan hasta el domingo 2026-12-06). Sin contenido todavia: el carril que la construye reemplaza este archivo completo xd
  Horarios por bloques del medico, descansos (P-03 PROVISIONAL) y ausencias (SPEC-011). Errores 51190 a 51209 xd
  Si el carril se recorta, este archivo queda vacio para que db_build_script.py no encuentre un hueco en la numeracion xd
*/
PRINT N'027_personal_horarios: reservada, sin contenido';
GO

-- ===== Origen: 028_perfil_alta_paciente.sql ===== xd
/*
  028_perfil_alta_paciente.sql xd
  RESERVADA por el integrador el 2026-12-05 (construccion de lo recortado, plan hasta el domingo 2026-12-06). Sin contenido todavia: el carril que la construye reemplaza este archivo completo xd
  Alta propia del paciente sin enumeracion de CURP y perfil de salud del paciente (SPEC-010). Errores 51210 a 51219 xd
  Si el carril se recorta, este archivo queda vacio para que db_build_script.py no encuentre un hueco en la numeracion xd
*/
PRINT N'028_perfil_alta_paciente: reservada, sin contenido';
GO

-- ===== Origen: 029_reposicion_gratuita.sql ===== xd
/*
  029_reposicion_gratuita.sql xd
  RESERVADA por el integrador el 2026-12-05 (construccion de lo recortado, plan hasta el domingo 2026-12-06). Sin contenido todavia: el carril que la construye reemplaza este archivo completo xd
  Seguimiento y reposicion gratuitos dentro de 48 horas (D-80, D-101, D-102; SPEC-006). Errores 51220 a 51229 xd
  Si el carril se recorta, este archivo queda vacio para que db_build_script.py no encuentre un hueco en la numeracion xd
*/
PRINT N'029_reposicion_gratuita: reservada, sin contenido';
GO

-- ===== Origen: 030_administracion_revision.sql ===== xd
/*
  030_administracion_revision.sql xd
  RESERVADA por el integrador el 2026-12-05 (construccion de lo recortado, plan hasta el domingo 2026-12-06). Sin contenido todavia: el carril que la construye reemplaza este archivo completo xd
  Cola de revision y anulaciones (SPEC-016, sin mover dinero mientras P-07 siga abierta), expedientes (SPEC-018) y bitacora de cambios del catalogo (ADM-28). Errores 51230 a 51249 xd
  Si el carril se recorta, este archivo queda vacio para que db_build_script.py no encuentre un hueco en la numeracion xd
*/
PRINT N'030_administracion_revision: reservada, sin contenido';
GO

-- ===== Origen: 031_integracion_servicios_hospital.sql ===== xd
/*
  031_integracion_servicios_hospital.sql xd
  Integracion de la compra de servicios en el hospital (D-94, PR-C) con lo que definen 012 a 030. Va al final para que ninguna migracion posterior la
  pise (030 puede redefinir lecturas de caja). Se puede volver a correr: todo es CREATE OR ALTER y GRANT. No abre errores nuevos (usa el bloque de 021) xd
  1) vw_lineas_recibo_caja (012): la linea de servicio muestra el nombre CONGELADO de la solicitud, no el nombre vivo del catalogo (hallazgo H1 de
     diseno-d94: renombrar un servicio cambiaba un recibo ya emitido). Las once columnas de 012 no cambian (prueba_ventas_caja las fija); el folio SRV,
     el laboratorio y el horario de cada linea de servicio estan en vw_lineas_servicio_recibo_caja (021) xd
  vw_recibos_caja, fn_venta_anulada y fn_ticket_paciente (012, 025) no cambian: el ticket ya lee las solicitudes pagadas por una linea de venta y las
  ventas anuladas siguen la regla de D-118 xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- UI-K04: lineas de los recibos con el precio congelado de cada linea; en las de servicio, el nombre congelado de la solicitud xd
CREATE OR ALTER VIEW dbo.vw_lineas_recibo_caja
AS
SELECT v.id_venta AS saleId, v.folio_recibo AS folio, lv.numero_linea AS lineNumber,
       CAST(CASE WHEN lv.id_medicamento IS NOT NULL THEN 'medication' ELSE 'service' END AS varchar(10)) AS itemKind,
       ISNULL(lv.id_medicamento, lv.id_servicio) AS itemId,
       ISNULL(m.nombre, ISNULL(ss.nombre_servicio_congelado, s.nombre)) AS itemName,
       m.presentacion AS presentation,
       m.unidad_venta AS saleUnit,
       lv.cantidad AS quantity, lv.precio_unitario AS unitPrice,
       CAST(lv.cantidad * lv.precio_unitario AS decimal(12,2)) AS lineTotal
FROM dbo.linea_venta AS lv
JOIN dbo.venta AS v ON v.id_venta = lv.id_venta AND v.estado = 'finalized'
LEFT JOIN dbo.medicamento AS m ON m.id_medicamento = lv.id_medicamento
LEFT JOIN dbo.servicio AS s ON s.id_servicio = lv.id_servicio
LEFT JOIN dbo.solicitud_servicio AS ss ON ss.id_solicitud_servicio = lv.id_solicitud_servicio;
GO
GRANT SELECT ON OBJECT::dbo.vw_lineas_recibo_caja TO rol_portal_paciente;
GO
PRINT N'031_integracion_servicios_hospital: aplicada';
GO
