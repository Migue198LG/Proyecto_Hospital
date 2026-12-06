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
