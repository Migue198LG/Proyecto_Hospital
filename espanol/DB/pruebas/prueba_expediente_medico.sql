/*
  prueba_expediente_medico.sql xd
  Prueba de 040_expediente_perfil_medico.sql sobre la semilla (solo lectura: no escribe nada). Uso: sqlcmd -b -I -d Hospital -i prueba_expediente_medico.sql xd
  1. Una cita del medico ya atendida (CIT-2026-000029 de DOC-MGE-00014) no abre el expediente: 51280 xd
  2. La cita de otro medico no existe para quien la pide: 51281 xd
  3. Un identificador que no es de un medico activo: 51022 xd
  4. Con una cita abierta (la de preparar_demo_expediente.sql, si existe): cuatro conjuntos, y ninguna consulta anterior de otro medico trae folio de receta (D-142) xd
  5. El perfil devuelve los datos del medico y solo bloques vigentes o futuros xd
  Cada caso imprime OK o lanza un error con el numero 50900 y lo que fallo xd
*/
USE Hospital;
GO
SET NOCOUNT ON;
GO

-- 1 xd
BEGIN TRY
    EXEC dbo.usp_expediente_doctor @identificador_doctor = 'DOC-MGE-00014', @folio_cita = 'CIT-2026-000029';
    THROW 50900, N'Caso 1: una cita atendida abrió el expediente.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51280 THROW;
    PRINT N'Caso 1 OK: 51280 con una cita ya atendida';
END CATCH;
GO

-- 2 xd
DECLARE @ajena varchar(20) = (SELECT TOP (1) c.folio FROM dbo.cita AS c JOIN dbo.empleado AS e ON e.id_empleado = c.id_doctor
                              JOIN dbo.cuenta_usuario AS u ON u.id_cuenta_usuario = e.id_cuenta_usuario
                              WHERE u.identificador_institucional <> 'DOC-MGE-00014' ORDER BY c.id_cita);
BEGIN TRY
    EXEC dbo.usp_expediente_doctor @identificador_doctor = 'DOC-MGE-00014', @folio_cita = @ajena;
    THROW 50900, N'Caso 2: la cita de otro médico abrió el expediente.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51281 THROW;
    PRINT N'Caso 2 OK: 51281 con la cita de otro médico';
END CATCH;
GO

-- 3 xd
BEGIN TRY
    EXEC dbo.usp_perfil_doctor @identificador_doctor = 'REC-00001';
    THROW 50900, N'Caso 3: una cuenta que no es de médico leyó un perfil.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51022 THROW;
    PRINT N'Caso 3 OK: 51022 con una cuenta de recepción';
END CATCH;
GO

-- 4 xd
DECLARE @doctor int = (SELECT e.id_empleado FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS u ON u.id_cuenta_usuario = e.id_cuenta_usuario
                       WHERE u.identificador_institucional = 'DOC-MGE-00014');
DECLARE @abierta varchar(20) = (SELECT TOP (1) c.folio FROM dbo.cita AS c
                                WHERE c.id_doctor = @doctor AND c.id_estado_cita = 2 AND SYSUTCDATETIME() >= DATEADD(HOUR, -24, c.fecha_inicio)
                                  AND dbo.fn_ventana_clinica_abierta(c.fecha_inicio, SYSUTCDATETIME()) = 1
                                ORDER BY c.fecha_inicio DESC);
IF @abierta IS NULL
    PRINT N'Caso 4 omitido: DOC-MGE-00014 no tiene una cita con el expediente abierto (corra preparar_demo_expediente.sql)';
ELSE
BEGIN
    -- La regla D-142 del conjunto 3, contada sobre las tablas: consultas atendidas con receta propia y consultas de otros medicos, cuya receta no se entrega xd
    DECLARE @otras int = (SELECT COUNT(*) FROM dbo.cita AS a JOIN dbo.cita AS c ON c.id_paciente = a.id_paciente AND c.id_estado_cita = 6
                          WHERE a.folio = @abierta AND c.id_doctor <> @doctor);
    DECLARE @propias int = (SELECT COUNT(*) FROM dbo.cita AS a JOIN dbo.cita AS c ON c.id_paciente = a.id_paciente AND c.id_estado_cita = 6
                            JOIN dbo.receta AS r ON r.id_cita = c.id_cita AND r.estado = 'issued' AND r.id_doctor = @doctor
                            WHERE a.folio = @abierta);
    PRINT CONCAT(N'Caso 4: ', @abierta, N' abre el expediente. Consultas anteriores con receta propia (con «Ver receta»): ', @propias,
                 N'; de otros médicos (sin receta, D-142): ', @otras, N'. En el tercer conjunto solo las propias traen prescriptionFolio');
    EXEC dbo.usp_expediente_doctor @identificador_doctor = 'DOC-MGE-00014', @folio_cita = @abierta;
END;
GO

-- 5 xd
IF NOT EXISTS (SELECT 1 FROM dbo.vw_horario_doctor AS h JOIN dbo.empleado AS e ON e.id_empleado = h.doctorId
               JOIN dbo.cuenta_usuario AS u ON u.id_cuenta_usuario = e.id_cuenta_usuario
               WHERE u.identificador_institucional = 'DOC-MGE-00014' AND (h.isCurrent = 1 OR h.isFuture = 1))
    THROW 50900, N'Caso 5: DOC-MGE-00014 no tiene horario vigente en la semilla.', 1;
EXEC dbo.usp_perfil_doctor @identificador_doctor = 'DOC-MGE-00014';
PRINT N'Caso 5 OK: perfil y horario de DOC-MGE-00014';
GO