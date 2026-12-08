# Problemática y objetivos

Estado: borrador v0.2 para revisar con el equipo, 2026-10-16; lista de módulos agregada el 2026-10-18 a partir de la revisión del documento de requerimientos de un compañero; canales de servicios, resultados de las citas y registros de clientes sin cuenta actualizados el 2026-10-22 conforme a D-42–D-45. Fuente del alcance: S1; estructura de entrega: S2, definidas en `00-context.md`. El hospital y sus problemas operativos son supuestos de un caso académico ficticio, no hallazgos observados.

## Problemática

El proyecto describe un hospital ficticio sin nombre, cuyo nombre e identidad visual siguen por definir en P-09. Su operación requiere coordinar pacientes, disponibilidad de doctores, consultorios, citas, pagos y atención médica. El caso supone que esa información se administra en registros separados, lo que produce conflictos de horario, inconsistencias entre el estado de una cita y su pago, y dificultades para consultar el historial de movimientos.

La gestión también necesita aplicar consistentemente políticas de anticipación, prepago de consultas en línea mediante línea de captura, cancelación en línea y reembolso en línea (D-04). El cajero cobra únicamente medicamentos y servicios adicionales; esas ventas y existencias se separan de los pagos de consultas. Los servicios adicionales pueden solicitarse durante una consulta, agregarse a una reserva, reservarse solos en línea, reservarse el mismo día en recepción para una persona que está en el hospital o venderse a un cliente ocasional cuyos datos básicos se registran sin cuenta, y su realización física debe ser trazable (D-26; D-44; D-45). Los datos clínicos deben consultarse según las responsabilidades de cada usuario.

El proyecto propone un sistema web centralizado para apoyar estas operaciones, con cinco roles y una base Microsoft SQL Server. Sus módulos relacionados cubren las entidades mínimas de la fuente (S1 p. 2): usuarios y cuentas, pacientes, empleados y doctores, especialidades y consultorios, citas y pagos en línea, consultas y recetas, farmacia y existencias, servicios adicionales, ventas de caja y bitácoras. Separa las tareas de recepción y caja, conserva trazabilidad y restringe las operaciones de recepción, administración y caja, y las funciones de consultorio del doctor, a la red del hospital, disponibles solo en sitio y nunca mediante acceso remoto (D-03/D-09/D-41).

**Nota de evidencia:** los riesgos anteriores son supuestos del caso ficticio y describen el problema que el proyecto busca resolver. No se ha estudiado un hospital real ni se ha demostrado que use registros separados o presente esos problemas. Si el equipo adopta una institución de referencia, sustituir esta formulación por evidencia de esa operación.

## Objetivo general

Desarrollar un sistema web que gestione citas y operaciones asociadas de un hospital, aplicando reglas de negocio, permisos por rol y registro de movimientos sobre Microsoft SQL Server.

## Objetivos específicos

- Facilitar el registro de pacientes y la solicitud de citas con disponibilidad válida (RF-02, RF-05, RF-06).
- Mantener sincronizados estados de cita, pagos, cancelaciones, devoluciones y resultados, incluidos el no acudió y las citas de reposición y de seguimiento sin costo (RF-07, RF-09, RF-10, RF-16, RF-28, RF-31).
- Apoyar al doctor en la consulta de antecedentes, el registro de consultas con autoguardado y la emisión de recetas definitivas que el paciente recibe impresas al cerrar la consulta y que el doctor consulta y descarga en PDF solo de las recetas que emitió (RF-11, RF-12; RF-35 retirado; D-30; D-76; D-142).
- Facilitar ventas de medicamentos y servicios con tickets y control de existencias (RF-13, RF-14).
- Separar responsabilidades de paciente, doctor, recepción, caja y administración (RF-01, RF-03, RNF-03, RNF-04).
- Registrar movimientos de citas y consultas en bitácoras que no puedan editarse ni borrarse (RF-15, RNF-08).

Cada objetivo se mide con los criterios de aceptación de los requerimientos que cita en `02-requirements.md`.

## Evidencia de éxito propuesta

Los criterios detallados se encuentran en `02-requirements.md`. La demostración debe permitir agendar una cita válida, rechazar una que incumpla las reglas, confirmar un pago simulado en línea, registrar la llegada del paciente dentro de la ventana de registro de llegada de la consulta (D-43), cancelar aplicando su política, realizar una consulta con autoguardado, crear su receta definitiva y entregarla impresa al paciente, y generar un ticket por una venta.

También se verificará que recepción no pueda cobrar ni consultar contenido clínico, y que las operaciones de recepción, administración y caja, y las funciones de consultorio del doctor, rechacen el acceso desde fuera de la red del hospital, incluso mediante una VPN de acceso remoto. La autenticación y los permisos del rol deben seguir aplicándose dentro de la red del hospital. Son criterios del proyecto, no resultados ya obtenidos.

La primera evaluación (S2) califica esta problemática junto con los requerimientos, las reglas de negocio, los diagramas de contexto, el modelo entidad-relación y el diccionario de datos; la segunda (S3) califica la demostración funcional descrita arriba.
