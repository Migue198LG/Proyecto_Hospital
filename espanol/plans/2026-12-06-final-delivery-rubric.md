# Lista de verificación de la rúbrica de la entrega final

Estado: borrador, 2026-12-06. Relaciona cada rubro de la rúbrica del tercer parcial (`contexto/Rúbrica_Eval_Proyecto_3P.pdf`) con las decisiones que lo cubren y con lo que el sistema final debe mostrar. Nada de esto está implementado todavía; la base de datos, el back end y el front end finales se construyen después de aprobar los lienzos.

Actualización 2026-12-07: el bloque de rúbrica (la migración `espanol/DB/038_rubrica_3p.sql` y sus rutas del servidor) está construido; dónde se muestra cada fila, la ruta, el objeto SQL y las diferencias que se mencionan al profesor están en [el mapa de la rúbrica](../docs/rubric-3p-map.md). El front corre sobre la API (PR 41); solo dos pantallas del médico (lista de recetas con todo el historial y bitácora de pacientes) todavía no usan las rutas nuevas, así que esos dos puntos se demuestran por la API y SSMS hasta que se conecten.

| Rubro | Peso | Qué pide la rúbrica | Lo cubren | Notas |
| --- | --- | --- | --- | --- |
| Cancelar cita | 15% | Después de agendar, mostrar en pantalla: con menos de 24 h 0% de reembolso, con menos de 48 h 50%, con 48 h o más 100%, la falta de pago a las 8 h pone «Cancelada por falta de pago», la falta de disponibilidad del médico pone su estado con reembolso del 100% | RN-06; RN-07; D-75; RN-08; D-36 | El caso del médico es su solicitud de cancelación aprobada por recepción (D-132) |
| Actualizar el estado de la cita | 15% | De pendiente de pago a pendiente por atender; de pendiente por atender a No acudió, transcurrido el día de la cita | D-38; D-131; D-148 | D-148 mantiene No acudió a inicio + 15 minutos, antes de lo que dice la rúbrica («transcurrido el día»); se le menciona a la profesora |
| Alta y baja de un médico | 5% | Verificar que no tenga citas asignadas antes de darlo de baja; no borrar al usuario ni su historial | D-126; D-116 | |
| Mostrar solo las citas del médico | 5% | Con el nombre completo del médico, mostrar solo las citas atendidas y las pendientes por atender | D-122 | |
| Generar una receta | 10% | Con el folio de la cita, habilitada solo en la fecha de la cita; número de receta, fecha, nombre y edad del paciente, nombre del médico, cédula, diagnóstico, medicamentos (un registro por medicamento), tratamiento, duración, observaciones; al final, cita atendida | D-30; D-55; D-112; D-120 | |
| Emitir el total a pagar del paciente (ticket) | 10% | Lo emite recepción o el administrador; suma de servicios y medicamentos; procedimiento o función | D-113; D-144; D-147 | D-147: lo emiten recepción y el administrador; recepción ve solo el ticket, nunca el módulo de ventas |
| Mostrar todas las recetas emitidas por el médico | 10% | Con el nombre completo o la cédula: número, fecha, paciente, médico, diagnóstico, medicamentos, tratamiento, observaciones | D-142 | |
| Historial de citas de los pacientes para el médico (bitácora) | 10% | Con el id o el nombre del paciente: id de bitácora, fecha del movimiento, folio, fecha de la cita, estado, médico, especialidad, costo, paciente, diagnóstico; se acepta una vista | D-114; D-117 | |
| Dos procedimientos almacenados | 5% | Procesos repetitivos, mostrados en SQL Server | D-51 | |
| Dos disparadores (INSERT y UPDATE) | 10% | Mostrados en SQL Server; pueden ser los de la bitácora | D-115 | |
| Historial de citas del paciente | 5% | Con el id o el nombre completo del paciente, todas sus citas y su estado | UI-P05 | |
