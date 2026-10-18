# Problemática y objetivos

Estado: borrador v0.2 para revisar con el equipo, 2026-10-16. Fuente del alcance: S1; estructura de entrega: S2, definidas en `00-context.md`. El hospital y sus problemas operativos son supuestos de un caso académico ficticio, no hallazgos observados.

## Problemática

El proyecto describe un caso ficticio: el Hospital San Mateo (nombre de trabajo; identidad y nombre siguen abiertos en P-09), un hospital cuya operación requiere coordinar pacientes, disponibilidad de doctores, consultorios, citas, pagos y atención médica. El caso supone que esa información se administra en registros separados, lo que produce conflictos de horario, inconsistencias entre el estado de una cita y su pago, y dificultades para consultar el historial de movimientos.

La gestión también necesita aplicar consistentemente políticas de anticipación, prepago de consultas en línea mediante línea de captura, cancelación en línea y reembolso en línea (D-04). El cajero cobra únicamente medicamentos y servicios adicionales; esas ventas y existencias se separan de los pagos de consultas. Los servicios adicionales pueden solicitarse durante una consulta, agregarse a una reserva, reservarse solos en línea o venderse a un cliente ocasional, y su realización física debe ser trazable (D-26). Los datos clínicos deben consultarse según las responsabilidades de cada usuario.

El proyecto propone un sistema web centralizado para apoyar estas operaciones, con cinco roles y una base Microsoft SQL Server. Separa las tareas de recepción y caja, conserva trazabilidad y restringe las operaciones de recepción, administración y caja, y las funciones de consultorio del doctor, a la red privada del hospital mediante VPN.

**Nota de evidencia:** los riesgos anteriores son supuestos del caso ficticio y describen el problema que el proyecto busca resolver. No se ha estudiado un hospital real ni se ha demostrado que use registros separados o presente esos problemas. Si el equipo adopta una institución de referencia, sustituir esta formulación por evidencia de esa operación.

## Objetivo general

Desarrollar un sistema web que gestione citas y operaciones asociadas de un hospital, aplicando reglas de negocio, permisos por rol y registro de movimientos sobre Microsoft SQL Server.

## Objetivos específicos

- Facilitar el registro de pacientes y la solicitud de citas con disponibilidad válida (RF-02, RF-05, RF-06).
- Mantener sincronizados estados de cita, pagos, cancelaciones, devoluciones y resultados (RF-07, RF-09, RF-10, RF-16).
- Apoyar al doctor en la consulta de antecedentes y emisión de recetas (RF-11, RF-12).
- Facilitar ventas de medicamentos y servicios con tickets y control de existencias (RF-13, RF-14, RF-19).
- Separar responsabilidades de paciente, doctor, recepción, caja y administración (RF-01, RF-03, RNF-03, RNF-04).
- Registrar movimientos de citas y consultas en bitácoras que no puedan editarse ni borrarse (RF-15, RNF-08).

Cada objetivo se mide con los criterios de aceptación de los requerimientos que cita en `02-requirements.md`.

## Evidencia de éxito propuesta

Los criterios detallados se encuentran en `02-requirements.md`. La demostración debe permitir agendar una cita válida, rechazar una que incumpla las reglas, confirmar un pago, cancelar aplicando su política, realizar una atención con receta y generar un ticket por una venta.

También se verificará que recepción no pueda cobrar ni consultar contenido clínico, y que las operaciones de recepción, administración y caja, y las funciones de consultorio del doctor, rechacen el acceso sin la VPN a la red del hospital. La autenticación y los permisos del rol deben seguir aplicándose dentro de la VPN. Son criterios del proyecto, no resultados ya obtenidos.

La primera evaluación (S2) califica esta problemática junto con los requerimientos, las reglas de negocio, los diagramas de contexto, el modelo entidad-relación y el diccionario de datos; la segunda (S3) califica la demostración funcional descrita arriba.
