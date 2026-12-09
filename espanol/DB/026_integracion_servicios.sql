/*
  026_integracion_servicios.sql xd
  Integracion de los servicios (carril servicios-a, 2026-12-06): conecta en dbo.usp_ejecutar_barridos (definicion vigente de 023) el barrido de realizacion
  de 019 (dbo.usp_realizar_servicios_con_referencia: No acudio, Realizado con su resultado simulado y, dentro de el, el paso de incidencias P4 de D-105),
  conservando todos sus pasos (vencimiento de citas, inasistencia automatica D-91, ventana clinica de 24 h D-57 y reembolsos simulados), su firma y su
  unico conjunto de resultados de tres columnas (expiredCount, noShowCount, completedRefunds). Los conteos de servicios no se agregan a ese conjunto
  (las pruebas existentes hacen INSERT ... EXEC con esas tres columnas); se prueban llamando al procedimiento interno con sus parametros OUTPUT xd
  El paso de servicios va despues de la ventana clinica y antes de los reembolsos: no crea reembolsos (los servicios no se reembolsan, D-78) xd
  No se redefine nada mas de 020 a 025: fn_ticket_paciente (025) ya cuenta como pagado exactamente lo que deriva fn_pago_solicitud (pago en linea de la
  reserva o linea de una venta finalizada), asi que la regla de pagado no cambia; fn_registro_llegadas (017) conserva solo la rama de consultas (la lista
  de servicios de recepcion es vw_servicios_recepcion de 019, para no cambiar las filas que lee lists.ts) xd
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
    DECLARE @rc int, @ref datetime2(3), @vencidas int, @marcadas int, @incompletas int, @completados int, @realizados int, @no_acudio int, @incidencias int;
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
        -- Servicios (019): No acudio y Realizado con su resultado simulado (D-83, D-48), y las incidencias del sistema (D-105) xd
        EXEC dbo.usp_realizar_servicios_con_referencia @fecha_referencia = @ref, @realizados = @realizados OUTPUT, @no_acudio = @no_acudio OUTPUT,
             @incidencias = @incidencias OUTPUT;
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
PRINT N'026_integracion_servicios: aplicada';
GO
