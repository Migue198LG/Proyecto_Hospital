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
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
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
