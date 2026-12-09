/*
  022_disparador_insercion_bitacora.sql xd
  Disparador AFTER INSERT sobre la bitacora de estado de las citas (rubrica 3P: "2 Triggers, uno de cada tipo"; el de UPDATE ya existe, por ejemplo
  trg_cuenta_usuario_identificador_acceso de 001 y trg_venta_finalizada_inmutable de 012). Decision D-115 del dueno (2026-12-05): AFTER INSERT sobre
  bitacora_estado_cita que valida cada fila nueva contra su cita, en la base comun, con la suite completa xd
  No cambia ningun procedimiento ni la politica SQL primero (D-51): los procedimientos siguen escribiendo la bitacora; el disparador solo comprueba que
  cada fila nueva describa la cita a la que apunta (folio, especialidad e inicio iguales a los de dbo.cita) y rechaza la insercion completa si no.
  Asi una fila mal formada, escrita por un procedimiento con un error o por un INSERT directo de un usuario con permisos, nunca queda en la bitacora xd
  Error nuevo: 51090 (bloque libre 51090 a 51099, registrado en glosario.md). Se puede volver a correr (CREATE OR ALTER) xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER TRIGGER dbo.trg_bitacora_estado_cita_valida_insercion ON dbo.bitacora_estado_cita
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    -- Una fila nueva es valida si su cita existe y el folio, la especialidad y el inicio coinciden con los de esa cita (comparacion binaria del folio) xd
    IF EXISTS (SELECT 1
               FROM inserted AS i
               LEFT JOIN dbo.cita AS c ON c.id_cita = i.id_cita
               WHERE c.id_cita IS NULL
                  OR i.folio_cita COLLATE Latin1_General_BIN2 <> c.folio COLLATE Latin1_General_BIN2
                  OR i.id_especialidad <> c.id_especialidad
                  OR i.fecha_inicio_cita <> c.fecha_inicio)
        THROW 51090, N'La fila de la bitacora no corresponde a su cita (folio, especialidad o inicio distintos).', 1;
END;
GO
