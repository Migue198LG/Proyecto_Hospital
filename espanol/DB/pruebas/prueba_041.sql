/*
  prueba_041.sql xd
  Prueba de 041_reembolso_caso_pago_publico_alergias.sql sobre la semilla. No deja cambios: cada caso que escribe corre en su propia transaccion y termina con un
  error esperado (cuyo CATCH deshace todo, tambien la transaccion de la prueba) o con ROLLBACK. Ojo: un error dentro de estos procedimientos deshace cualquier
  transaccion abierta, por eso no se envuelve toda la prueba en una sola xd
  Uso: sqlcmd -b -I -d Hospital -i prueba_041.sql xd
  1. Otra cuenta no elige por Lucia: 51021. 2. Lucia elige reembolso en su caso pendiente (si existe): el caso se cierra y nace un reembolso del 100 %; repetir da 51282 xd
  3. Folio y referencia que no coinciden: 51284. 4. Consulta y pago publico de una cita pendiente de un paciente sin cuenta (si existe): queda Pagada; repetir con la
     misma llave reproduce el resultado; una cita de un paciente con cuenta da 51284 xd
  5. Alergia sin consulta en curso: 51143. 6. Con la consulta en curso de la cita de preparar_demo_expediente.sql (si existe): se registra y repetirla da 51285 xd
*/
USE Hospital;
GO
SET NOCOUNT ON;
SET XACT_ABORT OFF;
DECLARE @lucia int = (SELECT p.id_paciente FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS c ON c.id_cuenta_usuario = p.id_cuenta_usuario WHERE c.correo_acceso = N'lucia.hernandez@correo.demo');
DECLARE @cta int = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @lucia);
DECLARE @otra int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
DECLARE @caso varchar(20) = (SELECT TOP (1) c.folio FROM dbo.cita AS c JOIN dbo.caso_seguimiento_consulta AS k ON k.id_cita = c.id_cita
                             WHERE c.id_paciente = @lucia AND k.estado_caso = 'awaiting_choice' ORDER BY c.id_cita);
DECLARE @r TABLE (folio varchar(20), refundAmount decimal(12,2), refundState varchar(12), chosenAt datetime2(3));

-- 1 xd
BEGIN TRY
    EXEC dbo.usp_elegir_reembolso_caso @id_cuenta_actor = @otra, @folio = @caso, @id_paciente = @lucia;
    THROW 50900, N'Caso 1: otra cuenta eligió por Lucía.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51021 THROW;
    PRINT N'Caso 1 OK: 51021 con una cuenta ajena';
END CATCH;

-- 2 xd
IF @caso IS NULL PRINT N'Caso 2 omitido: Lucía no tiene un caso que espere su elección';
ELSE
BEGIN
    BEGIN TRANSACTION;
    INSERT INTO @r EXEC dbo.usp_elegir_reembolso_caso @id_cuenta_actor = @cta, @folio = @caso, @id_paciente = @lucia;
    IF NOT EXISTS (SELECT 1 FROM dbo.caso_seguimiento_consulta AS k JOIN dbo.cita AS c ON c.id_cita = k.id_cita
                   WHERE c.folio = @caso AND k.estado_caso = 'closed' AND k.eleccion_paciente = 'refund')
        THROW 50900, N'Caso 2: el caso no quedó cerrado con reembolso.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.solicitud_reembolso AS s JOIN dbo.cita AS c ON c.id_cita = s.id_cita JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita
                   WHERE c.folio = @caso AND s.origen = 'incomplete_consultation' AND s.monto = l.monto)
        THROW 50900, N'Caso 2: no nació el reembolso del 100 %.', 1;
    BEGIN TRY
        EXEC dbo.usp_elegir_reembolso_caso @id_cuenta_actor = @cta, @folio = @caso, @id_paciente = @lucia;
        THROW 50900, N'Caso 2: se eligió dos veces.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51282 THROW;
    END CATCH;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    DECLARE @monto decimal(12,2) = (SELECT refundAmount FROM @r);
    PRINT CONCAT(N'Caso 2 OK: ', @caso, N' cerrado con reembolso de ', @monto, N'; repetir da 51282');
END;

-- 3 xd
BEGIN TRY
    EXEC dbo.usp_consultar_linea_captura_publica @folio = 'CIT-2026-000001', @referencia = '00000000000000000000';
    THROW 50900, N'Caso 3: una referencia ajena abrió la página pública.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51284 THROW;
    PRINT N'Caso 3 OK: 51284 con folio y referencia que no coinciden';
END CATCH;

-- 4 xd
DECLARE @pf varchar(20), @pr char(20), @llave uniqueidentifier = NEWID();
SELECT TOP (1) @pf = c.folio, @pr = l.codigo_referencia FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita
WHERE p.id_cuenta_usuario IS NULL AND c.id_estado_cita = 1 AND l.estado = 'issued' AND c.fecha_limite_pago > SYSUTCDATETIME() ORDER BY c.id_cita;
DECLARE @p TABLE (folio varchar(20), outcome varchar(12), appointmentStatus nvarchar(100), paymentState varchar(12), amount decimal(12,2), currency char(3),
                  paidAt datetime2(3), transactionId varchar(60), refundAmount decimal(12,2), replayed bit);
IF @pf IS NULL PRINT N'Caso 4 omitido: no hay una cita pendiente de pago de un paciente sin cuenta';
ELSE
BEGIN
    EXEC dbo.usp_consultar_linea_captura_publica @folio = @pf, @referencia = @pr;
    BEGIN TRANSACTION;
    INSERT INTO @p EXEC dbo.usp_pagar_linea_captura_publica @folio = @pf, @referencia = @pr, @clave_idempotencia = @llave;
    IF (SELECT id_estado_cita FROM dbo.cita WHERE folio = @pf) <> 2 THROW 50900, N'Caso 4: la cita no quedó pagada.', 1;
    INSERT INTO @p EXEC dbo.usp_pagar_linea_captura_publica @folio = @pf, @referencia = @pr, @clave_idempotencia = @llave;
    IF (SELECT COUNT(*) FROM @p WHERE outcome = 'matched') <> 2 OR (SELECT MAX(CAST(replayed AS int)) FROM @p) <> 1
        THROW 50900, N'Caso 4: la misma llave no reprodujo el resultado.', 1;
    ROLLBACK TRANSACTION;
    PRINT CONCAT(N'Caso 4 OK: ', @pf, N' pagada desde la página pública; la misma llave reproduce el resultado');
END;
DECLARE @cf varchar(20), @cr char(20);
SELECT TOP (1) @cf = c.folio, @cr = l.codigo_referencia FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
JOIN dbo.linea_captura AS l ON l.id_cita = c.id_cita WHERE p.id_cuenta_usuario IS NOT NULL ORDER BY c.id_cita;
BEGIN TRY
    EXEC dbo.usp_consultar_linea_captura_publica @folio = @cf, @referencia = @cr;
    THROW 50900, N'Caso 4: la cita de un paciente con cuenta abrió la página pública.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51284 THROW;
    PRINT N'Caso 4 OK: 51284 con la cita de un paciente con cuenta';
END CATCH;

-- 5 xd
BEGIN TRY
    EXEC dbo.usp_registrar_alergia_consulta @identificador_doctor = 'DOC-MGE-00014', @folio_cita = 'CIT-2026-000029', @descripcion = N'Penicilina';
    THROW 50900, N'Caso 5: se registró una alergia sin consulta en curso.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51143 THROW;
    PRINT N'Caso 5 OK: 51143 sin consulta en curso';
END CATCH;

-- 6 xd
DECLARE @doc int = (SELECT e.id_empleado FROM dbo.empleado AS e JOIN dbo.cuenta_usuario AS u ON u.id_cuenta_usuario = e.id_cuenta_usuario WHERE u.identificador_institucional = 'DOC-MGE-00014');
DECLARE @abierta varchar(20) = (SELECT TOP (1) c.folio FROM dbo.cita AS c WHERE c.id_doctor = @doc AND c.id_estado_cita = 2
                                AND EXISTS (SELECT 1 FROM dbo.llegada AS l WHERE l.id_cita = c.id_cita)
                                AND dbo.fn_ventana_clinica_abierta(c.fecha_inicio, SYSUTCDATETIME()) = 1 ORDER BY c.fecha_inicio DESC);
DECLARE @a TABLE (allergyId int, description nvarchar(200), recordedAt datetime2(3));
IF @abierta IS NULL PRINT N'Caso 6 omitido: DOC-MGE-00014 no tiene una cita abierta (corra preparar_demo_expediente.sql)';
ELSE
BEGIN
    BEGIN TRANSACTION;
    IF NOT EXISTS (SELECT 1 FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = @abierta)
    BEGIN
        DECLARE @x TABLE (c1 sql_variant);
        EXEC dbo.usp_iniciar_consulta @folio_cita = @abierta, @identificador_doctor = 'DOC-MGE-00014';
    END;
    INSERT INTO @a EXEC dbo.usp_registrar_alergia_consulta @identificador_doctor = 'DOC-MGE-00014', @folio_cita = @abierta, @descripcion = N'  Látex de prueba  ';
    IF NOT EXISTS (SELECT 1 FROM dbo.alergia_paciente WHERE id_alergia_paciente = (SELECT allergyId FROM @a) AND origen = 'clinician' AND descripcion = N'Látex de prueba')
        THROW 50900, N'Caso 6: la alergia no quedó con origen clinician.', 1;
    BEGIN TRY
        EXEC dbo.usp_registrar_alergia_consulta @identificador_doctor = 'DOC-MGE-00014', @folio_cita = @abierta, @descripcion = N'Látex de prueba';
        THROW 50900, N'Caso 6: la misma alergia se registró dos veces.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51285 THROW;
    END CATCH;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'Caso 6 OK: alergia registrada en ', @abierta, N'; repetirla da 51285');
END;

IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
PRINT N'Todo se deshizo: la base queda como estaba';
GO
