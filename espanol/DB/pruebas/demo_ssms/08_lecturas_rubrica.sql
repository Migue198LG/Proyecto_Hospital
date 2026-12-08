/*
  08_lecturas_rubrica.sql xd
  Lecturas de la rubrica 3P, de SOLO LECTURA (no escribe nada; se puede correr las veces que se quiera). Requiere la migracion 038_rubrica_3p.sql xd
  (a) bitacora de las citas de un paciente que ve un medico: usp_listar_bitacora_citas_paciente, por id y por nombre, y el caso sin acceso (D-117);
  (b) recetas emitidas por un medico: usp_recetas_emitidas_medico, por cedula y por nombre sin acentos, y la lista de la aplicacion usp_listar_recetas_doctor;
  (e) citas de un medico por su nombre, con titulo: usp_citas_por_nombre_medico;
  (h) historial de citas de un paciente: usp_historial_citas_paciente, por id y por nombre;
  (c) ticket de un paciente para recepcion y administracion: usp_emitir_ticket_paciente.
  Medicos y pacientes de la semilla: DOC-MGE-00014 (Dr. Andres Salas Quiroga; su cedula se lee de la base), DOC-CAR-00001, pacientes 10 y 12 (Lucia Hernandez Ortega).
  Las recetas de (b) por mas de 30 dias salen de preparar_demo_recetas.sql, que se corre antes que los escenarios xd
  La hora de loggedAt y de appointmentAt de (a) es UTC (el procedimiento las entrega asi y la aplicacion las convierte); la consulta de apoyo la pone al lado en hora local xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

DECLARE @doc varchar(20) = 'DOC-MGE-00014', @otro varchar(20) = 'DOC-CAR-00001', @total int;
DECLARE @cedula varchar(20) = (SELECT d.cedula_profesional FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
                               JOIN dbo.cuenta_usuario AS cu ON cu.id_cuenta_usuario = e.id_cuenta_usuario WHERE cu.identificador_institucional = @doc);
IF @cedula IS NULL THROW 51009, N'No existe el medico DOC-MGE-00014 de la semilla.', 1;

PRINT N'=== (a) Bitacora de las citas del paciente 12 vista por DOC-MGE-00014, por id ===';
EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @doc, @id_paciente = 12, @total = @total OUTPUT;
SELECT @total AS total_filas;
PRINT N'=== (a) lo mismo, por nombre sin acentos ni mayusculas ===';
EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @doc, @nombre_paciente = N'lucia hernandez ortega', @total = @total OUTPUT;
SELECT @total AS total_filas;
PRINT N'=== (a) un medico sin cita atendida con el paciente 12 (DOC-CAR-00001): 0 filas (D-117) ===';
EXEC dbo.usp_listar_bitacora_citas_paciente @identificador_doctor = @otro, @id_paciente = 12, @total = @total OUTPUT;
SELECT @total AS total_filas;
PRINT N'=== (a) apoyo, como sa: las mismas horas de la vista, en UTC (como las entrega el procedimiento) y en hora local ===';
SELECT v.logId, v.folio, v.status, v.loggedAt AS loggedAt_utc, dbo.fn_hora_local(v.loggedAt) AS loggedAt_local, v.appointmentAt AS appointmentAt_utc, dbo.fn_hora_local(v.appointmentAt) AS appointmentAt_local
FROM dbo.vw_doctor_bitacora_citas AS v WHERE v.patientId = 12 ORDER BY v.logId;

PRINT N'=== (b) Recetas emitidas por DOC-MGE-00014, por cedula ===';
EXEC dbo.usp_recetas_emitidas_medico @cedula = @cedula;
PRINT N'=== (b) lo mismo, por nombre sin acentos ni mayusculas ===';
EXEC dbo.usp_recetas_emitidas_medico @nombre_completo = N'andres salas quiroga';
PRINT N'=== (b) la lista de la aplicacion: todas las recetas del medico, mas de 30 dias incluidos, una fila por receta ===';
EXEC dbo.usp_listar_recetas_doctor @identificador_doctor = @doc, @total = @total OUTPUT;
SELECT @total AS total_recetas;

PRINT N'=== (e) Citas del medico por su nombre, con titulo ===';
EXEC dbo.usp_citas_por_nombre_medico @nombre_completo = N'Dr. Andrés Salas Quiroga';

PRINT N'=== (h) Historial de citas del paciente 12, por id ===';
EXEC dbo.usp_historial_citas_paciente @id_paciente = 12;
PRINT N'=== (h) lo mismo, por nombre ===';
EXEC dbo.usp_historial_citas_paciente @nombre_completo = N'lucia hernandez ortega';

PRINT N'=== (c) Ticket del paciente 10 emitido por recepcion (REC-00001): encabezado con el total y sus lineas ===';
EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = 'REC-00001', @id_paciente = 10;
PRINT N'=== (c) Ticket del paciente 12 emitido por administracion (ADM-00001) ===';
EXEC dbo.usp_emitir_ticket_paciente @identificador_personal = 'ADM-00001', @id_paciente = 12;
GO
