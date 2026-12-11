/*
  11_sps_y_triggers_elegidos.sql
  Los 2 procedimientos y los 2 triggers que eligió el equipo para la rúbrica 3P, con un ejemplo de cada uno. No deja cambios: lo que escribe se deshace
  con ROLLBACK, y lo que rechazan los triggers no se guarda. Se puede correr las veces que se quiera; no necesita preparar nada ni detener el servidor.
    SP 1  usp_listar_especialidades         (005_procedimientos.sql)  lectura: especialidades activas; con paciente, solo las que puede usar por su edad (D-69)
    SP 2  usp_registrar_entrada_inventario  (011_catalogos_admin.sql) escritura: el administrador suma existencia y queda el movimiento de inventario
    TRG 1 trg_partida_receta_inmutable      (018_consultas.sql)      AFTER INSERT, UPDATE, DELETE sobre partida_receta: una receta emitida no cambia (51150)
    TRG 2 trg_venta_finalizada_inmutable    (012_ventas_caja.sql)    AFTER UPDATE, DELETE sobre venta: una venta cobrada no se cambia ni se borra (51039)
  Cumplen "dos triggers (INSERT y UPDATE)": el ejemplo del TRG 1 es un INSERT y el del TRG 2 un UPDATE.
*/
USE Hospital;
GO
SET NOCOUNT ON;

-- ============================================================
-- SP 1. usp_listar_especialidades (005_procedimientos.sql)
-- Sin paciente: todas las especialidades activas. Con paciente: un adulto no ve Pediatría; un menor ve Pediatría y solo las especialidades
-- con algún médico activo que atiende menores (D-69).
-- ============================================================
EXEC dbo.usp_listar_especialidades;                      -- todas (10)
EXEC dbo.usp_listar_especialidades @id_paciente = 1;     -- Ana Paula Ibáñez, adulta: sin Pediatría
EXEC dbo.usp_listar_especialidades @id_paciente = 2;     -- Bruno, menor: con Pediatría y solo las que atienden menores
GO

-- ============================================================
-- SP 2. usp_registrar_entrada_inventario (011_catalogos_admin.sql)
-- Valida que quien la pide sea un administrador activo, que la cantidad sea positiva y que el medicamento exista; en una transacción inserta el
-- movimiento en movimiento_inventario y suma la existencia en medicamento (por dentro llama a usp_aplicar_movimiento_inventario, del mismo archivo).
-- ============================================================
DECLARE @id_medicamento int = (SELECT id_medicamento FROM dbo.medicamento WHERE nombre = N'Paracetamol');
SELECT N'ANTES' AS momento, nombre, existencia FROM dbo.medicamento WHERE id_medicamento = @id_medicamento;

BEGIN TRANSACTION;
    EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = 'ADM-00001', @id_medicamento = @id_medicamento,
         @cantidad = 20, @motivo = N'Llegó un pedido';                           -- devuelve la existencia nueva (+20)
    SELECT TOP (1) N'MOVIMIENTO' AS momento, tipo_movimiento, cantidad, motivo
    FROM dbo.movimiento_inventario WHERE id_medicamento = @id_medicamento ORDER BY id_movimiento_inventario DESC;
ROLLBACK TRANSACTION;                                                            -- se deshace para poder repetir la demostración

-- Una cantidad negativa se rechaza (51041): una entrada solo suma
BEGIN TRY
    EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = 'ADM-00001', @id_medicamento = @id_medicamento, @cantidad = -5;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS error, ERROR_MESSAGE() AS mensaje;
END CATCH;

SELECT N'DESPUÉS' AS momento, nombre, existencia FROM dbo.medicamento WHERE id_medicamento = @id_medicamento;   -- igual que ANTES
GO

-- ============================================================
-- TRG 1. trg_partida_receta_inmutable (018_consultas.sql), ejemplo con INSERT
-- Las líneas (medicamentos) de una receta solo se escriben mientras la consulta está en curso. Agregar un medicamento a una receta ya emitida
-- se rechaza con 51150 y no se guarda (D-120: una receta emitida es final). Un UPDATE o un DELETE de sus líneas da el mismo error.
-- ============================================================
DECLARE @folio_receta varchar(20) = 'RCT-2026-000017';   -- receta emitida de Ana Paula Ibáñez (semilla de 007)
SELECT N'ANTES' AS momento, pr.numero_linea, pr.texto_medicamento
FROM dbo.partida_receta pr JOIN dbo.receta r ON r.id_receta = pr.id_receta WHERE r.folio = @folio_receta;

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.partida_receta (id_receta, numero_linea, texto_medicamento, instrucciones)
    SELECT r.id_receta, 3, N'ibuprofeno', N'1 cada 8 horas' FROM dbo.receta r WHERE r.folio = @folio_receta;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT ERROR_NUMBER() AS error, ERROR_MESSAGE() AS mensaje;                  -- 51150
END CATCH;

SELECT N'DESPUÉS' AS momento, pr.numero_linea, pr.texto_medicamento
FROM dbo.partida_receta pr JOIN dbo.receta r ON r.id_receta = pr.id_receta WHERE r.folio = @folio_receta;   -- las mismas líneas
GO

-- ============================================================
-- TRG 2. trg_venta_finalizada_inmutable (012_ventas_caja.sql), ejemplo con UPDATE
-- Una venta cobrada (estado finalized) no se modifica ni se borra: cambiarle el total se rechaza con 51039 y no se guarda.
-- Sobre el DELETE: una venta cobrada siempre tiene líneas, así que antes de llegar a este trigger la frena la llave foránea de linea_venta
-- (error 547), y las líneas tienen su propio trigger, trg_linea_venta_solo_insercion, que tampoco deja borrarlas. Por eso se demuestra con UPDATE.
-- ============================================================
DECLARE @folio_venta varchar(20) = 'VTA-2026-000008';
SELECT N'ANTES' AS momento, folio_recibo, estado, monto_total FROM dbo.venta WHERE folio_recibo = @folio_venta;

BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.venta SET monto_total = 1.00 WHERE folio_recibo = @folio_venta;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT ERROR_NUMBER() AS error, ERROR_MESSAGE() AS mensaje;                  -- 51039
END CATCH;

SELECT N'DESPUÉS' AS momento, folio_recibo, estado, monto_total FROM dbo.venta WHERE folio_recibo = @folio_venta;   -- el mismo total
GO
