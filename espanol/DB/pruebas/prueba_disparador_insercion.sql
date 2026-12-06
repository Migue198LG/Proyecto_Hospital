/*
  prueba_disparador_insercion.sql xd
  Prueba del disparador AFTER INSERT trg_bitacora_estado_cita_valida_insercion (022). Corre como sa sobre una copia de prueba; cada caso va en una
  transaccion que se deshace, asi que no deja filas. Las suites existentes prueban que los procedimientos siguen escribiendo la bitacora sin error xd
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
SET XACT_ABORT OFF;
DECLARE @res TABLE (caso nvarchar(200), ok bit, detalle nvarchar(400));
DECLARE @id int, @folio varchar(20), @esp smallint, @ini datetime2(3), @pol smallint, @err int, @n0 int, @n5 int, @x5 int;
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
    -- La fila si entro: se cuenta dentro de la transaccion, antes del ROLLBACK xd
    INSERT @res SELECT N'Una fila que describe su cita se acepta (la fila entra dentro de la transaccion)',
           CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) = @n0 + 1 THEN 1 ELSE 0 END, NULL;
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
    -- El disparador AFTER corre con las dos filas ya insertadas y su THROW condena la transaccion: las filas siguen visibles dentro de ella, pero
    -- ya no se puede confirmar (XACT_STATE = -1) y solo queda deshacerla; el caso 6 comprueba que despues del ROLLBACK no queda ninguna xd
    SET @n5 = (SELECT COUNT(*) FROM dbo.bitacora_estado_cita);
    SET @x5 = XACT_STATE();
END CATCH;
IF XACT_STATE() <> 0 ROLLBACK;
INSERT @res VALUES (N'Dos filas con una mala: 51090 y la transaccion queda condenada (no se puede confirmar ninguna de las dos)',
       CASE WHEN @err = 51090 AND @x5 = -1 AND @n5 = @n0 + 2 THEN 1 ELSE 0 END, CONCAT(N'obtenido ', @err, N', estado ', @x5, N', filas ', @n5));

-- 7. Las filas cargadas antes de que existiera el disparador (007 corre antes que 022) tambien describen su cita xd
INSERT @res SELECT N'Todas las filas existentes de la bitacora describen su cita (folio, especialidad e inicio)',
       CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita
                             WHERE b.folio_cita COLLATE Latin1_General_BIN2 <> c.folio COLLATE Latin1_General_BIN2
                                OR b.id_especialidad <> c.id_especialidad OR b.fecha_inicio_cita <> c.fecha_inicio) THEN 1 ELSE 0 END, NULL;

-- 6. Nada quedo escrito xd
INSERT @res SELECT N'La prueba no dejo filas en la bitacora', CASE WHEN (SELECT COUNT(*) FROM dbo.bitacora_estado_cita) = @n0 THEN 1 ELSE 0 END, NULL;

SELECT CASE WHEN ok = 1 THEN N'OK    ' ELSE N'FALLA ' END + caso + ISNULL(N' (' + detalle + N')', N'') AS resultado FROM @res;
DECLARE @total int = (SELECT COUNT(*) FROM @res), @fallas int = (SELECT COUNT(*) FROM @res WHERE ok = 0);
PRINT CONCAT(N'TOTAL ', @total - @fallas, N' casos OK, ', @fallas, N' FALLA');
IF @fallas > 0 THROW 50000, N'prueba_disparador_insercion: hay fallas', 1;
