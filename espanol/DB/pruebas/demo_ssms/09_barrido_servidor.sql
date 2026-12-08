/*
  09_barrido_servidor.sql xd
  Muestra, de SOLO LECTURA, que los cambios de estado de los pacientes "Demo ... Escenario" los escribio el servidor y no un guion: las filas de
  bitacora_estado_cita con tipo_actor = 'system' y estado nuevo 3 (Cancelada por falta de pago) o 7 (No acudio), con la hora local xd
  PROVISIONAL. Uso: con el servidor de la aplicacion ENCENDIDO unos minutos despues de preparar_escenarios_demo.sql, su temporizador (cada 60 s) corre
  usp_ejecutar_barridos y consume C, C3 (cuyo plazo vence unos 5 minutos despues de preparar), E y E2 si ningun guion lo hizo antes. Si el servidor no lo ha hecho,
  el guion lo dice. Ojo: el actor 'system' tambien lo escribe la limpieza que hace preparar_escenarios_demo.sql con los mismos procedimientos (sus filas llevan la hora de la preparacion);
  las del servidor llevan una hora posterior, minutos despues de preparar. No cambia nada: se puede correr las veces que se quiera xd
*/
USE Hospital;
GO
SET NOCOUNT ON;

IF NOT EXISTS (SELECT 1 FROM dbo.bitacora_estado_cita AS b JOIN dbo.cita AS c ON c.id_cita = b.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
               WHERE p.apellido_paterno = N'Escenario' AND b.tipo_actor = 'system' AND b.id_estado_cita_nuevo IN (3, 7))
    PRINT N'AVISO: todavia no hay cambios del sistema (estado 3 o 7) de los escenarios: enciende el servidor, espera a que corra el barrido (60 s; C3 vence 5 minutos despues de preparar) y vuelve a correr este guion. xd';

PRINT N'=== Movimientos de estado escritos por el sistema (tipo_actor = system) a Cancelada por falta de pago (3) o No acudio (7) ===';
SELECT p.nombre + N' ' + p.apellido_paterno + N' ' + p.apellido_materno AS paciente,
       b.folio_cita AS folio,
       ea.nombre AS de_estado, en.nombre AS a_estado,
       b.tipo_actor,
       CONVERT(varchar(19), dbo.fn_hora_local(b.fecha_registro), 120) AS hora_local,
       b.motivo
FROM dbo.bitacora_estado_cita AS b
JOIN dbo.cita AS c ON c.id_cita = b.id_cita
JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente
LEFT JOIN dbo.estado_cita AS ea ON ea.id_estado_cita = b.id_estado_cita_anterior
JOIN dbo.estado_cita AS en ON en.id_estado_cita = b.id_estado_cita_nuevo
WHERE p.nombre LIKE N'Demo %' AND p.apellido_paterno = N'Escenario'
  AND b.tipo_actor = 'system' AND b.id_estado_cita_nuevo IN (3, 7)
ORDER BY b.fecha_registro DESC, b.id_bitacora_estado_cita DESC;
GO
