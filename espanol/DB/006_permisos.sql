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
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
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
