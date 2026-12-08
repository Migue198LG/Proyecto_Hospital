/*
  preparar_demo_expediente.sql xd
  PROVISIONAL: ayuda para mostrar el expediente que ve el medico (UI-D03, 040_expediente_perfil_medico.sql). NO forma parte del script unico hospital_completo.sql xd
  Correrlo SOLO en la base desde la que se presenta, justo antes de mostrarlo, con la base Hospital ya construida (001 a 040) xd
  Uso: sqlcmd -b -I -d Hospital -i preparar_demo_expediente.sql   (o abrirlo en SSMS con la base Hospital seleccionada y ejecutarlo) xd
  Da a Lucia Hernandez Ortega (paciente 12 de la semilla) una cita pagada AHORA con DOC-MGE-00014 y su llegada registrada, para que ese medico la abra en
  «Consultas» o «Expediente». Lucia ya trae lo que el expediente ensena: alergias, padecimientos y mediciones con su fuente y fecha, una consulta atendida
  con DOC-MGE-00014 (CIT-2026-000029, con «Ver receta»), otra con un medico distinto (CIT-2026-000004, sin receta: D-142) y el resultado de una quimica sanguinea xd
  La cita empieza en la rejilla de 30 minutos que ya empezo (hace 0 a 29 minutos) y la llegada se registra dentro de su ventana de -15 a +15 minutos, nunca en
  el futuro. Se inserta directo, como en preparar_demo_llegadas.sql, porque la reserva en linea exige 48 h de anticipacion y el horario del medico puede no
  cubrir esta hora. Se puede volver a correr: si Lucia ya tiene una cita activa con DOC-MGE-00014, avisa y no cambia nada xd
  Despues de 24 horas la ventana clinica cierra y el barrido deja la cita en Atencion incompleta; para otra demostracion se vuelve a correr xd
*/
USE Hospital;
GO
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @pac int = (SELECT p.id_paciente FROM dbo.paciente AS p JOIN dbo.cuenta_usuario AS c ON c.id_cuenta_usuario = p.id_cuenta_usuario
                    WHERE c.correo_acceso = N'lucia.hernandez@correo.demo');
DECLARE @cta int = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @pac);
DECLARE @doc int = (SELECT d.id_doctor FROM dbo.doctor AS d JOIN dbo.empleado AS e ON e.id_empleado = d.id_doctor
                    JOIN dbo.cuenta_usuario AS c ON c.id_cuenta_usuario = e.id_cuenta_usuario WHERE c.identificador_institucional = 'DOC-MGE-00014');
DECLARE @cta_rec int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
IF @pac IS NULL OR @doc IS NULL OR @cta_rec IS NULL THROW 51009, N'Faltan Lucía Hernández, DOC-MGE-00014 o REC-00001 de la semilla.', 1;

IF EXISTS (SELECT 1 FROM dbo.cita WHERE id_paciente = @pac AND id_doctor = @doc AND id_estado_cita IN (1, 2))
BEGIN
    SELECT c.folio, dbo.fn_hora_local(c.fecha_inicio) AS inicio_local, c.id_estado_cita AS estado, N'Ya estaba preparada: no se cambió nada' AS nota
    FROM dbo.cita AS c WHERE c.id_paciente = @pac AND c.id_doctor = @doc AND c.id_estado_cita IN (1, 2);
    RETURN;
END;

-- Inicio: la rejilla de 30 minutos (hora local = UTC - 6, sin fracciones de hora) que ya empezo xd
DECLARE @inicio datetime2(3) = DATEADD(minute, (DATEDIFF(minute, '2000-01-01', @ahora) / 30) * 30, CAST('2000-01-01' AS datetime2(3)));
DECLARE @hora_local int = DATEPART(hour, dbo.fn_hora_local(@inicio));
DECLARE @turno tinyint = (SELECT id_turno FROM dbo.turno WHERE codigo = CASE WHEN @hora_local BETWEEN 7 AND 13 THEN 'morning' WHEN @hora_local BETWEEN 14 AND 20 THEN 'afternoon' ELSE 'night' END);
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.doctor WHERE id_doctor = @doc);
-- Consultorio: el de los bloques del medico si esta libre; si no, cualquier consultorio activo libre esas 2 horas xd
DECLARE @room smallint = (SELECT TOP (1) c.id_consultorio FROM dbo.consultorio AS c
    WHERE c.activo = 1
      AND NOT EXISTS (SELECT 1 FROM dbo.cita AS x WHERE x.id_estado_cita IN (1, 2) AND x.id_consultorio = c.id_consultorio
                      AND x.fecha_inicio < DATEADD(minute, 120, @inicio) AND x.fecha_fin > @inicio)
    ORDER BY CASE WHEN c.id_consultorio IN (SELECT h.roomId FROM dbo.vw_horario_doctor AS h WHERE h.doctorId = @doc) THEN 0 ELSE 1 END, c.id_consultorio);
IF @room IS NULL THROW 51009, N'No hay consultorio libre en las próximas 2 horas; reintenta en la siguiente media hora.', 1;
IF EXISTS (SELECT 1 FROM dbo.cita AS x WHERE x.id_estado_cita IN (1, 2) AND x.fecha_inicio < DATEADD(minute, 120, @inicio) AND x.fecha_fin > @inicio
           AND (x.id_doctor = @doc OR x.id_paciente = @pac))
    THROW 51009, N'DOC-MGE-00014 o Lucía ya tienen una cita activa que se traslapa con esta hora; reintenta en la siguiente media hora.', 1;

DECLARE @politica smallint, @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @esp);
DECLARE @creacion datetime2(3) = DATEADD(day, -3, @inicio);
DECLARE @pago datetime2(3) = DATEADD(minute, 30, @creacion);
SELECT TOP (1) @politica = pc.id_politica_cancelacion FROM dbo.politica_cancelacion AS pc
WHERE pc.fecha_vigencia_inicio <= CAST(dbo.fn_hora_local(@creacion) AS date) AND (pc.fecha_vigencia_fin IS NULL OR pc.fecha_vigencia_fin >= CAST(dbo.fn_hora_local(@creacion) AS date))
ORDER BY pc.fecha_vigencia_inicio DESC;
IF @politica IS NULL THROW 51009, N'No hay una política de cancelación vigente.', 1;

DECLARE @folio varchar(20), @codigo char(20), @id_cita int, @id_linea int, @id_evento bigint;
BEGIN TRANSACTION;
    SET @folio = 'CIT-' + CAST(YEAR(dbo.fn_hora_local(@creacion)) AS char(4)) + '-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    SET @codigo = '048261203301' + RIGHT('00000000' + CAST(NEXT VALUE FOR dbo.seq_linea_captura AS varchar(20)), 8);
    INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
                          fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@folio, @pac, @doc, @esp, @room, @turno, @politica, 2, @inicio, DATEADD(minute, 120, @inicio), @precio, DATEADD(hour, 8, @creacion), @cta, @creacion);
    SET @id_cita = SCOPE_IDENTITY();
    INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, moneda, fecha_emision, fecha_vencimiento, estado, referencia_proveedor)
    VALUES (@id_cita, @codigo, @precio, 'MXN', @creacion, DATEADD(hour, 8, @creacion), 'paid', 'SIM-' + RIGHT(@codigo, 8));
    SET @id_linea = SCOPE_IDENTITY();
    INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                                          id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
    VALUES (@id_cita, @folio, @creacion, NULL, 1, @inicio, @esp, @precio, @politica, 0, 'patient', @cta, N'Agendada en línea; plazo de pago de 8 horas.');
    INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, id_transaccion_proveedor, codigo_referencia, monto, moneda, fecha_pago_proveedor,
                                           fecha_recepcion, fecha_verificacion, carga_cruda, resultado_coincidencia, tipo_resuelve, id_cuenta_resuelve, fecha_resolucion, resultado_resolucion)
    VALUES (@id_linea, 'DEMO-EXP-' + @folio, 'SIMTXN-' + RIGHT(@codigo, 12), @codigo, @precio, 'MXN', @pago, DATEADD(second, 20, @pago), DATEADD(second, 45, @pago),
            N'{"simulador":"pago-en-linea","referencia":"' + RTRIM(@codigo) + N'","monto":' + CAST(@precio AS nvarchar(20)) + N',"estatus":"aprobado"}',
            'matched', 'system', NULL, DATEADD(second, 45, @pago), 'applied');
    SET @id_evento = SCOPE_IDENTITY();
    INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, moneda, fecha_pago_proveedor, fecha_verificacion, fecha_creacion)
    VALUES (@id_linea, @id_evento, 'SIMTXN-' + RIGHT(@codigo, 12), @precio, 'MXN', @pago, DATEADD(second, 45, @pago), DATEADD(second, 45, @pago));
    INSERT INTO dbo.bitacora_estado_cita (id_cita, folio_cita, fecha_registro, id_estado_cita_anterior, id_estado_cita_nuevo, fecha_inicio_cita,
                                          id_especialidad, precio, id_politica_cancelacion, monto_reembolsado, tipo_actor, id_cuenta_actor, motivo)
    VALUES (@id_cita, @folio, DATEADD(second, 45, @pago), 1, 2, @inicio, @esp, @precio, @politica, 0, 'system', NULL, N'Verificación del pago en línea');
COMMIT TRANSACTION;

-- Llegada por recepcion dentro de su ventana (D-43; D-128), nunca en el futuro: ahora si faltan menos de 15 minutos desde el inicio, si no a los 10 minutos xd
DECLARE @ref_ll datetime2(3) = CASE WHEN @ahora <= DATEADD(minute, 15, @inicio) THEN @ahora ELSE DATEADD(minute, 10, @inicio) END;
DECLARE @ll TABLE (folio varchar(20), patient nvarchar(300), doctor nvarchar(300), room varchar(20), arrivedAt datetime2(3));
INSERT INTO @ll EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @id_cita, @tipo_documento = 'ine', @documento_otro = NULL, @id_tutor = NULL,
                                                           @notas = N'Llegada de la demostración del expediente.', @id_cuenta_recepcion = @cta_rec, @fecha_referencia = @ref_ll;

SELECT @folio AS folio, dbo.fn_hora_local(@inicio) AS inicio_local, dbo.fn_hora_local(@ref_ll) AS llegada_local,
       'DOC-MGE-00014' AS acceso_medico, N'lucia.hernandez@correo.demo' AS acceso_paciente,
       N'Abrir «Consultas» o «Expediente» como DOC-MGE-00014 e iniciar la consulta' AS uso;
GO
