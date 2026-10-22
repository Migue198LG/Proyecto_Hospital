# SPEC-001 — Agendar cita y generar comprobante

Estado: **ejemplo de especificación en borrador**. Responsable: equipo, por asignar. Fecha: 2026-10-12, revisada el 2026-10-21 (turnos y cuadrícula según D-32, reservas de tutores según D-34, pago simulado según D-38, redacción de red del hospital según D-41). No es una instrucción para implementar aún.

## Necesidad y alcance

Un paciente debe poder encontrar un espacio válido con un doctor y solicitar una cita, para sí mismo o, como tutor con cuenta, para un menor vinculado (D-34). El resultado observable es una cita **Agendada pendiente de pago**, con folio, comprobante y línea de pago. Recepción también puede agendar en nombre de un paciente, respetando las mismas reglas de disponibilidad.

Esta spec cubre creación y comprobante. El prepago de consultas en línea mediante línea de captura y la gestión en línea de cancelaciones/reembolsos están confirmados por D-04; en la versión académica el pago se simula con una línea de captura ficticia y un botón de pago simulado (D-38); el cajero maneja únicamente pagos de medicamentos y servicios adicionales. La verificación del pago, el vencimiento automático y los detalles de cancelación se especificarán por separado; sus estados y datos deben considerarse al modelar citas. El registro de llegada presencial que precede a la consulta (D-33) ocurre después de este recorrido y solo se anuncia en el comprobante.

## Referencias

- Fuente: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 1-3.
- Requerimientos: RF-01, RF-04, RF-05, RF-06, RF-27; RNF-02, RNF-04 y RNF-05.
- Reglas: RN-01, RN-02, RN-03, RN-04, RN-05, RN-06, RN-13, RN-18, RN-19, RN-47, RN-51, RN-55, RN-56.
- Pantallas: UI-P03 y UI-P04; UI-P12 para los menores vinculados de un tutor; UI-R02 para la operación de recepción.
- Decisiones: D-01, D-02, D-03 para acceso interno con su mecanismo presencial D-41, D-04 para pagos de consultas en línea y alcance del cajero, D-32 para turnos y cuadrícula de programación, D-34 para tutores y D-38 para el pago simulado.
- Pendientes que afectan implementación: P-01, P-03, P-04, P-05, P-11 y P-31.
- Propuestas a revisar: PRN-01, PRN-02 y PRN-05.

## Actores, datos y permisos

- **Paciente autenticado:** agenda para sí mismo o, como tutor con cuenta, para un menor vinculado (RN-55). Si un tutor todavía puede reservar para una persona que cumplió 18 años antes de que esa persona cree su cuenta está pendiente (P-31); RN-56 liga la notificación persistente a las reservas de servicios, por lo que su aparición en esta reserva de consulta queda "por definir (P-31)".
- **Recepcionista autenticada en la red del hospital, en sus instalaciones (D-03; D-41):** puede crear una cita para un paciente registrado. Su acceso a la agenda no concede acceso al historial médico ni a recetas.
- **Doctor:** aparece como opción de búsqueda si pertenece a la especialidad elegida y su jornada permite el horario. No crea esta cita desde su perfil en este flujo.
- **Entradas visibles:** persona (el paciente o un menor vinculado), especialidad y costo, doctor, fecha, horario y paciente. El paciente proviene de la sesión, de los menores vinculados del tutor o de la selección autorizada de recepción.
- **Salidas:** folio, estado inicial, fecha, hora de inicio y de término, paciente, doctor, especialidad, consultorio, línea de pago, leyenda de ocho horas, política de cancelación y un recordatorio de registrar la llegada en persona en recepción antes de la consulta (RN-51).

Los campos del comprobante proceden de la fuente. El formato del folio, la línea de pago y la forma de asignar consultorio requieren definición antes de programar. La duración de la consulta está decidida: dos horas, cuatro bloques consecutivos de 30 minutos, dentro del turno matutino (07:00–14:00) o vespertino (14:00–21:00) (D-32; RN-47).

## Recorrido principal esperado

1. La persona entra a Agendar cita, elige para quién es la cita (para sí misma o para un menor vinculado), elige especialidad y ve su costo.
2. Elige un doctor de esa especialidad.
3. Ve fechas y horarios de dos horas disponibles dentro del intervalo permitido: cada horario empieza en la cuadrícula de 30 minutos, cabe completo en el turno matutino o vespertino (último inicio a las 12:00 o a las 19:00) y está dentro de la jornada del doctor.
4. Revisa los datos de la cita.
5. Al confirmar, el servidor revalida las reglas y crea una sola cita pendiente de pago.
6. El sistema presenta el comprobante y la línea de pago. Se informa que el pago debe confirmarse dentro de ocho horas y que el paciente registra su llegada en recepción antes de la consulta.

La revalidación al confirmar y la atomicidad de la reserva son propuestas de implementación para evitar ocupación simultánea; documentarlas explícitamente al preparar el plan técnico.

## Casos alternativos y errores

- Fecha fuera del intervalo de RN-01 o en el pasado: mostrar una razón comprensible y no crear cita.
- Horario ya ocupado por ese doctor, fuera de su jornada, fuera de la cuadrícula de 30 minutos o que no cabe completo en el turno matutino o vespertino: mostrar disponibilidad actualizada; no crear cita.
- Paciente con cita pendiente con el mismo doctor: explicar el conflicto y no crear otra.
- Horario tomado entre visualización y confirmación: informar el conflicto y permitir volver a elegir; la fuente pide mostrar errores y reiniciar la solicitud, por lo que debe acordarse cómo preservar datos ya capturados.
- Especialidad sin doctores u horario sin disponibilidad: mostrar estado vacío con siguiente acción clara.
- Reserva para un menor que no está vinculado a la cuenta del tutor: rechazarla en servidor.
- Solicitud sin sesión válida o sin permiso: rechazarla en servidor.

## Criterios de aceptación del borrador

| ID | Dado / cuando / entonces | Reglas |
| --- | --- | --- |
| CA-01 | Dado un paciente autenticado, un doctor y un espacio válidos, cuando confirma la solicitud, entonces se crea una única cita pendiente de pago y se muestra un comprobante con todos los campos exigidos | RN-01/02/03/04/06; RF-05/06 |
| CA-02 | Dada una fecha anterior a 48 horas o posterior a tres meses, cuando intenta confirmar, entonces el servidor rechaza la solicitud y no crea una cita | RN-01; límite exacto P-05 |
| CA-03 | Dado un doctor ocupado o un horario fuera de su jornada, cuando se intenta confirmar, entonces no se crea cita y se informa por qué | RN-02/04/47; descansos P-03 |
| CA-04 | Dado un paciente con otra cita pendiente para el mismo doctor, cuando intenta confirmar, entonces se rechaza la nueva cita | RN-03; definición de pendiente P-04 |
| CA-05 | Dadas dos solicitudes simultáneas para el mismo espacio del doctor, cuando ambas intentan confirmar, entonces como máximo una obtiene una cita | RN-02; PRN-02 |
| CA-06 | Dado un usuario ajeno, o una recepcionista fuera de la red del hospital (incluso mediante acceso remoto o una VPN de acceso remoto), cuando solicita crear la cita por otra persona, entonces el servidor rechaza la operación | RF-01; RNF-03/04; D-41 |
| CA-07 | Dada una cita creada, cuando se abre su comprobante, entonces aparecen folio, paciente, fecha, hora de inicio y de término, consultorio, especialidad, doctor, línea de pago, plazo de ocho horas, política de cancelación y el recordatorio de registrar la llegada en recepción | RF-06; RN-06; RN-51 |
| CA-08 | Dada una validación fallida o ausencia de horarios, cuando la persona consulta el resultado, entonces ve un mensaje específico y puede retomar o reiniciar la solicitud según la decisión de interfaz registrada | S1 p. 2; UI-P03 |
| CA-09 | Dado un doctor cuya jornada cubre todo el turno, cuando se confirman inicios a las 07:00, 12:00, 14:00 y 19:00, entonces cada uno se acepta y termina dos horas después; cuando se intenta un inicio a las 12:30, a las 19:30, a cualquier hora de 21:00 a 06:30 o fuera de la cuadrícula, como 09:15, entonces el servidor lo rechaza y no crea nada | RN-47; D-32 |
| CA-10 | Dada una cita de ese doctor de 09:00 a 11:00, cuando se intenta una nueva cita que inicia a las 10:30, entonces se rechaza porque comparte un bloque; cuando se intenta una que inicia a las 11:00, entonces se acepta | RN-02/47 |
| CA-11 | Dado un tutor con cuenta y un menor vinculado, cuando el tutor confirma una cita para ese menor, entonces la cita pertenece al registro de paciente del menor y registra al tutor como quien reservó; dado un menor no vinculado a ese tutor, el servidor rechaza la solicitud | RN-55; RF-27; D-34 |

**Límite de esta versión:** CA-02 a CA-05 tienen partes sin definición suficiente para declararse aceptadas o programarse. Ejemplo: el texto «tres meses» requiere acordar si son meses calendario, cómo bloquean los descansos sigue pendiente y «pendiente» requiere estados concretos. La duración y la cuadrícula detrás de «ocupado» están decididas por D-32.

## Preguntas para resolver con el equipo

1. P-03: La duración está decidida por D-32 (dos horas, cuatro bloques); ¿cómo se modelan los descansos y cómo se alinean las jornadas con los turnos?
2. P-04: ¿Qué estados cuentan para la restricción de cita pendiente con el mismo doctor?
3. P-05: ¿Cómo se cuentan tres meses, el instante de 48 horas y el inicio del plazo de pago?
4. P-11: ¿Cómo se elige consultorio y se evitan dos citas simultáneas en el mismo consultorio?
5. P-01: La versión académica simula el pago con una referencia ficticia y un botón simulado (D-38). Para un diseño de producción, ¿qué proveedor emite y verifica la línea de captura y qué evidencia se conserva?
6. P-31: ¿Puede un tutor seguir reservando para una persona que cumplió 18 años antes de que cree su cuenta, y cómo se relaciona la nueva cuenta adulta con el registro existente?
7. PRN-05: ¿Se congela en la cita el costo visto al agendar?

## Plan técnico y tareas

Pendientes hasta que el equipo confirme las reglas anteriores y seleccione stack. Al planear: esquema SQL Server y restricciones, servicio de disponibilidad sobre la cuadrícula de 30 minutos y los turnos fijos, creación transaccional, autorización (incluidos los vínculos de tutela), generación de comprobante, interfaz y pruebas de criterios CA-01 a CA-11. No crear tablas o endpoints definitivos a partir de un boceto.

## Verificación

Por ahora solo se puede revisar la coherencia del documento y prototipo. No hay implementación ni resultados de pruebas. Tras implementar, registrar evidencia de cada CA-*, incluidos rechazos, límites exactos, concurrencia y permisos.
