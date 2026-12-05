/*
  prueba_disparador_insercion.sql xd
  Prueba del disparador AFTER INSERT trg_bitacora_estado_cita_valida_insercion (022). Corre como sa sobre una copia de prueba; cada caso va en una
  transaccion que se deshace, asi que no deja filas. Las suites existentes prueban que los procedimientos siguen escribiendo la bitacora sin error xd
*/
SET NOCOUNT ON;
SET XACT_ABORT OFF;
DECLARE @res TABLE (caso nvarchar(200), ok bit, detalle nvarchar(400));
DECLARE @id int, @folio varchar(20), @esp smallint, @ini datetime2(3), @pol smallint, @err int, @n0 int;
SELECT TOP (1) @id = c.id_cita, @folio = c.folio, @esp = c.id_especialidad, @ini = c.fecha_inicio, @pol = c.id_politica_cancelacion
FROM dbo.cita AS c ORDER BY c.id_cita;
DECLARE @otra_esp smallint = (SELECT TOP (1) id_especialidad FROM dbo.especialidad WHERE id_especialidad <> @esp ORDER BY id_especialidad);
DECLARE @otro_folio varchar(20) = (SELECT TOP (1) folio FROM dbo.cita WHERE id_cita <> @id ORDER BY id_cita);
SET @n0 = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita);

-- 0. El disparador existe y es AFTER INSERT xd
INSERT @res SELECT N'El disparador existe, es AFTER INSERT y esta habilitado',
       CASE WHEN EXISTS (SELECT 1 FROM sys.triggers AS t JOIN sys.trigger_events AS e ON e.object_id = t.object_id
                         WHERE t.name = 'trg_bitacora_estado_cita_valida_insercion' AND t.is_instead_of_trigger = 0 AND t.is_disabled = 0 AND e.type_desc = 'INSERT')
            THEN 1 ELSE 0 END, NULL;

-- 1. Una fila correcta se acepta xd
BEGIN TRAN;
BEGIN TRY
    INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, tipo_actor, motivo)
    VALUES (@id, @folio, NULL, 1, @ini, @esp, 100.00, @pol, 'system', N'prueba del disparador');
    INSERT @res VALUES (N'Una fila que describe su cita se acepta', 1, NULL);
END TRY
BEGIN CATCH
    INSERT @res VALUES (N'Una fila que describe su cita se acepta', 0, ERROR_MESSAGE());
END CATCH;
IF XACT_STATE() <> 0 ROLLBACK;

-- 2. Folio de otra cita: 51090 xd
BEGIN TRAN;
SET @err = 0;
BEGIN TRY
    INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, tipo_actor)
    VALUES (@id, @otro_folio, NULL, 1, @ini, @esp, 100.00, @pol, 'system');
END TRY
BEGIN CATCH
    SET @err = ERROR_NUMBER();
END CATCH;
IF XACT_STATE() <> 0 ROLLBACK;
INSERT @res VALUES (N'El folio de otra cita se rechaza con 51090', CASE WHEN @err = 51090 THEN 1 ELSE 0 END, CONCAT(N'obtenido ', @err));

-- 3. Especialidad distinta: 51090 xd
BEGIN TRAN;
SET @err = 0;
BEGIN TRY
    INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, tipo_actor)
    VALUES (@id, @folio, NULL, 1, @ini, @otra_esp, 100.00, @pol, 'system');
END TRY
BEGIN CATCH
    SET @err = ERROR_NUMBER();
END CATCH;
IF XACT_STATE() <> 0 ROLLBACK;
INSERT @res VALUES (N'Una especialidad distinta se rechaza con 51090', CASE WHEN @err = 51090 THEN 1 ELSE 0 END, CONCAT(N'obtenido ', @err));

-- 4. Inicio distinto: 51090 xd
BEGIN TRAN;
SET @err = 0;
BEGIN TRY
    INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, tipo_actor)
    VALUES (@id, @folio, NULL, 1, DATEADD(day, 1, @ini), @esp, 100.00, @pol, 'system');
END TRY
BEGIN CATCH
    SET @err = ERROR_NUMBER();
END CATCH;
IF XACT_STATE() <> 0 ROLLBACK;
INSERT @res VALUES (N'Un inicio distinto se rechaza con 51090', CASE WHEN @err = 51090 THEN 1 ELSE 0 END, CONCAT(N'obtenido ', @err));

-- 5. Varias filas en una sola sentencia con una mala: se rechaza toda la sentencia xd
BEGIN TRAN;
SET @err = 0;
BEGIN TRY
    INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita, id_especialidad, precio, id_politica_cancelacion, tipo_actor)
    VALUES (@id, @folio, NULL, 1, @ini, @esp, 100.00, @pol, 'system'),
           (@id, @otro_folio, NULL, 1, @ini, @esp, 100.00, @pol, 'system');
END TRY
BEGIN CATCH
    SET @err = ERROR_NUMBER();
END CATCH;
IF XACT_STATE() <> 0 ROLLBACK;
INSERT @res VALUES (N'Dos filas con una mala: 51090 y no queda ninguna', CASE WHEN @err = 51090 AND (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) = @n0 THEN 1 ELSE 0 END, CONCAT(N'obtenido ', @err));

-- 6. Nada quedo escrito xd
INSERT @res SELECT N'La prueba no dejo filas en la bitacora', CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) = @n0 THEN 1 ELSE 0 END, NULL;

SELECT CASE WHEN ok = 1 THEN N'OK    ' ELSE N'FALLA ' END + caso + ISNULL(N' (' + detalle + N')', N'') AS resultado FROM @res;
DECLARE @total int = (SELECT COUNT(*) FROM @res), @fallas int = (SELECT COUNT(*) FROM @res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total - @fallas, N' casos OK, ', @fallas, N' FALLA');
IF @fallas > 0 THROW 50000, N'prueba_disparador_insercion: hay fallas', 1;
