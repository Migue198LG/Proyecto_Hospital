/*
  015_corte_identidad.sql xd
  Corte de identidad de M1 (paso 7 del diseno, SPEC-009; D-87 termina). Los envoltorios del paciente que agendan, cancelan y dan la vista previa de la
  cancelacion exigen la cuenta de la sesion (@id_cuenta_actor): ya no aceptan un paciente que manda quien llama. Cada uno revisa, con
  dbo.fn_cuenta_puede_ver_paciente (013), que la cuenta este activa, sea de rol patient y sea la del paciente o la de su tutor con vinculo activo, antes
  de llamar al interno; el interno vuelve a validar la regla de reserva y de cancelacion (el tutor solo por un menor). Recepcion no usa estos envoltorios:
  su camino sigue en usp_cancelar_cita_recepcion y en los procedimientos del personal, detras de la red (D-41). xd
  Quita a la aplicacion el SELECT de las tres vistas del paciente (vw_pacientes_demo, vw_citas_paciente, vw_reembolsos_paciente): las lecturas pasan por
  usp_listar_citas_paciente y usp_listar_reembolsos_paciente (013), que leen las vistas por encadenamiento de propiedad. xd
  No cambia los internos (_con_referencia), asi que las pruebas y los scripts de concurrencia que los llaman siguen igual. Reusa los errores existentes
  (51009, 51019, 51021); no abre errores nuevos. Se puede volver a correr: todo es CREATE OR ALTER, GRANT y REVOKE idempotentes. Depende de 005, 009 y 013. xd
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Agenda una cita para el paciente de la sesion o, si es menor, para su hijo con vinculo activo. La cuenta es obligatoria; si no puede ver al paciente
-- da 51009, el mismo "no hay cuenta autorizada" del interno, para no revelar si el paciente existe xd
CREATE OR ALTER PROCEDURE dbo.usp_agendar_cita
    @id_cuenta_actor int,
    @id_paciente int,
    @id_doctor int,
    @id_especialidad smallint,
    @fecha_inicio datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL THROW 51009, N'Falta la cuenta que agenda la cita.', 1;
    IF @fecha_inicio IS NULL THROW 51009, N'Falta la fecha de inicio de la cita.', 1;
    IF @id_paciente IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51009, N'No hay una cuenta autorizada para agendar la cita de este paciente.', 1;
    DECLARE @inicio_utc datetime2(3) = CONVERT(datetime2(3), SWITCHOFFSET(@fecha_inicio, '+00:00'));
    EXEC dbo.usp_agendar_cita_con_referencia
        @id_paciente = @id_paciente, @id_doctor = @id_doctor, @id_especialidad = @id_especialidad,
        @fecha_inicio_utc = @inicio_utc, @fecha_referencia = NULL, @id_cuenta_agenda = @id_cuenta_actor;
END;
GO

-- Vista previa de la cancelacion de la cita de un paciente de la sesion. Una cuenta sin acceso al paciente da 51019, el mismo error de una cita ajena
-- o inexistente, para no revelar su existencia xd
CREATE OR ALTER PROCEDURE dbo.usp_vista_previa_cancelacion
    @id_cuenta_actor int,
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_cuenta_actor IS NULL OR @folio IS NULL OR @id_paciente IS NULL THROW 51009, N'Faltan datos obligatorios para la vista previa de la cancelación.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente)) THROW 51019, N'La cita no existe para este paciente.', 1;
    EXEC dbo.usp_vista_previa_cancelacion_con_referencia @folio = @folio, @id_paciente = @id_paciente, @fecha_referencia = NULL, @conjunto = NULL;
END;
GO

-- Cancelacion por el paciente de la sesion o por el tutor de un menor. La cuenta es obligatoria y se pasa al interno, que revisa de nuevo la regla de
-- cancelacion; una cuenta sin acceso al paciente da 51021 (CANCEL_ACCOUNT_UNAUTHORIZED) y una cita ajena sigue dando 51019 xd
CREATE OR ALTER PROCEDURE dbo.usp_cancelar_cita
    @id_cuenta_actor int,
    @folio varchar(20),
    @id_paciente int
AS
BEGIN
    SET NOCOUNT ON;
    IF @id_paciente IS NULL THROW 51009, N'Falta el paciente de la cita.', 1;
    IF @id_cuenta_actor IS NULL THROW 51009, N'Falta la cuenta que cancela la cita.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.fn_cuenta_puede_ver_paciente(@id_cuenta_actor, @id_paciente))
        THROW 51021, N'No hay una cuenta autorizada para cancelar la cita de este paciente.', 1;
    EXEC dbo.usp_cancelar_cita_con_referencia @folio = @folio, @id_paciente = @id_paciente, @id_cuenta_actor = @id_cuenta_actor, @fecha_referencia = NULL;
END;
GO

-- ============================================================ xd
-- Permisos (al final, porque 006 y 009 corren antes). Los GRANT de los tres envoltorios ya existen y sobreviven a CREATE OR ALTER; se repiten para que
-- esta migracion sea completa por si sola. El REVOKE quita la lectura directa de las tres vistas del paciente: ahora solo se leen por procedimiento xd
-- ============================================================ xd
GRANT EXECUTE ON OBJECT::dbo.usp_agendar_cita TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_vista_previa_cancelacion TO rol_portal_paciente;
GRANT EXECUTE ON OBJECT::dbo.usp_cancelar_cita TO rol_portal_paciente;
REVOKE SELECT ON OBJECT::dbo.vw_pacientes_demo FROM rol_portal_paciente;
REVOKE SELECT ON OBJECT::dbo.vw_citas_paciente FROM rol_portal_paciente;
REVOKE SELECT ON OBJECT::dbo.vw_reembolsos_paciente FROM rol_portal_paciente;
GO
