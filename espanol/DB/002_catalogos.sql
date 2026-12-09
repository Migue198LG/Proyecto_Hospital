-- Catálogos fijos: rol, turno, estado_cita, politica_cancelacion y especialidad. xd
USE Hospital;
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON; -- necesario para índices filtrados cuando se usa sqlcmd sin -I xd
GO

-- Roles (id explícito, sin identity); los códigos quedan en inglés como en el diccionario. xd
INSERT INTO dbo.rol (id_rol, codigo, nombre, prefijo_acceso) VALUES
    (1, 'patient',       N'Paciente',      NULL),
    (2, 'doctor',        N'Médico',        'DOC'),
    (3, 'receptionist',  N'Recepcionista', 'REC'),
    (4, 'cashier',       N'Cajero',        'CAJ'),
    (5, 'administrator', N'Administrador', 'ADM');
GO

-- Turnos del hospital (D-32): el nocturno cruza la medianoche y no admite consultas. xd
INSERT INTO dbo.turno (id_turno, codigo, nombre, hora_inicio, hora_fin, cruza_medianoche, permite_consultas, permite_servicios) VALUES
    (1, 'morning',   N'Matutino',   '07:00', '14:00', 0, 1, 1),
    (2, 'afternoon', N'Vespertino', '14:00', '21:00', 0, 1, 1),
    (3, 'night',     N'Nocturno',   '21:00', '07:00', 1, 0, 1);
GO

-- Estados de la cita (lienzo del paciente, D-86); del 3 al 8 son terminales. xd
INSERT INTO dbo.estado_cita (id_estado_cita, nombre, es_terminal) VALUES
    (1, N'Agendada pendiente de pago',  0),
    (2, N'Pagada pendiente por atender', 0),
    (3, N'Cancelada por falta de pago', 1),
    (4, N'Cancelada por el paciente',   1),
    (5, N'Cancelada por el doctor',     1),
    (6, N'Atendida',                    1),
    (7, N'No acudió',                   1),
    (8, N'Atención incompleta',         1);
GO

-- Política de cancelación vigente de las consultas. xd
INSERT INTO dbo.politica_cancelacion
    (nombre, horas_min_reembolso_total, horas_min_reembolso_parcial,
     porcentaje_reembolso_total, porcentaje_reembolso_parcial, porcentaje_reembolso_tardio,
     fecha_vigencia_inicio, fecha_vigencia_fin)
VALUES (N'Consultas (48 h y 24 h)', 48, 24, 100.00, 50.00, 0.00, '2026-01-01', NULL);
GO

-- Especialidades activas con su precio de consulta en MXN. xd
INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta, activo) VALUES
    (N'Cardiología',     'CAR', 850.00, 1),
    (N'Dermatología',    'DER', 700.00, 1),
    (N'Ginecología',     'GIN', 750.00, 1),
    (N'Medicina general','MGE', 500.00, 1),
    (N'Nefrología',      'NEF', 900.00, 1),
    (N'Nutrición',       'NUT', 550.00, 1),
    (N'Oftalmología',    'OFT', 800.00, 1),
    (N'Oncología',       'ONC', 950.00, 1),
    (N'Ortopedia',       'ORT', 875.00, 1), -- PROVISIONAL (lectura de la hoja del proyecto: 10 especialidades con costos distintos); era 800.00, igual que Oftalmologia, xd
    (N'Pediatría',       'PED', 600.00, 1);
GO
