# SPEC-001 — Agendar cita y generar comprobante

Estado: **ejemplo de especificación en borrador**. Responsable: equipo, por asignar. Fecha: 2026-10-12, revisada el 2026-10-21 (turnos y cuadrícula según D-32, reservas de tutores según D-34, pago simulado según D-38, redacción de red del hospital según D-41) y el 2026-10-22 (aviso de los 18 años en la reserva de consulta y registro propio de adultos según D-45, ventana de registro de llegada de la consulta según D-43, y remisión a SPEC-005 y SPEC-006 para las citas de reposición y de seguimiento sin costo según D-42/D-43) y el 2026-11-26 (ninguna reserva del tutor para una persona que cumplió 18 años según D-67, y atención pediátrica según D-69) y el 2026-11-29 (el modo de seguimiento de UI-P03 para citas sin costo según D-80, y el estado 8 según D-81) y el 2026-11-30 (registro de adultos por recepción según D-124, jornadas sin descansos según D-127, y la reserva por recepción desde el expediente del paciente, sin una vista de agenda separada, según D-130; el No acudió que pone el sistema cuando cierra la ventana del registro de llegada, según D-131, en el recordatorio de la confirmación y en CA-14; sin ausencias de los doctores, según D-132, así que la disponibilidad de un doctor es su jornada menos las citas reservadas). No es una instrucción para implementar aún.

## Necesidad y alcance

Un paciente debe poder encontrar un espacio válido con un doctor y solicitar una cita, para sí mismo o, como tutor con cuenta, para un menor vinculado (D-34). El resultado observable es una cita **Agendada pendiente de pago**, con folio, comprobante y línea de pago. Recepción también puede agendar en nombre de un paciente, respetando las mismas reglas de disponibilidad.

Esta spec cubre creación y comprobante. El prepago de consultas en línea mediante línea de captura y la gestión en línea de cancelaciones/reembolsos están confirmados por D-04; en la versión académica el pago se simula con una línea de captura ficticia y un botón de pago simulado (D-38); el cajero maneja únicamente pagos de medicamentos y servicios adicionales. La verificación del pago, el vencimiento automático y los detalles de cancelación se especificarán por separado; sus estados y datos deben considerarse al modelar citas. El registro de llegada presencial que precede a la consulta (D-33) ocurre después de este recorrido, desde 15 minutos antes hasta 15 minutos después del inicio programado (D-43), y solo se anuncia en el comprobante. Un adulto nuevo que quiere una consulta se registra en el sitio web y reserva desde esa cuenta (D-45). Las citas de reposición sin costo tras una inasistencia y las citas de seguimiento sin costo de una consulta incompleta son nuevas citas de consulta sin cargo, vinculadas a la original (D-42; D-43; RF-31; RN-64); las crea recepción y se especifican en SPEC-005 y SPEC-006, no en este recorrido.

## Referencias

- Fuente: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 1-3.
- Requerimientos: RF-01, RF-02, RF-04, RF-05, RF-06, RF-27; RNF-02, RNF-04 y RNF-05; RF-31 solo como límite con SPEC-005/SPEC-006.
- Reglas: RN-01, RN-02, RN-03, RN-04, RN-05, RN-06, RN-13, RN-18, RN-19, RN-47, RN-51, RN-55, RN-56, RN-63.
- Pantallas: UI-C02 para el registro propio de adultos, UI-P03 y UI-P04; UI-P12 para los menores vinculados de un tutor; UI-R03 ("Agendar cita") para la reserva de recepción en nombre de un paciente y UI-R09 para el detalle de la cita, porque recepción no tiene una vista de agenda separada (UI-R02 está retirada, D-130); las citas de reposición y de seguimiento sin costo usan el modo de seguimiento de UI-P03 o UI-R08 (SPEC-005; SPEC-006).
- Decisiones: D-01, D-02, D-03 para acceso interno con su mecanismo presencial D-41, D-04 para pagos de consultas en línea y alcance del cajero, D-32 para turnos y cuadrícula de programación, D-34 y D-45 para tutores, el aviso de los 18 años y el registro propio de adultos, D-38 para el pago simulado, D-43 para la ventana de registro de llegada anunciada en el comprobante, D-42/D-43 para el límite con las citas sin costo, D-67 para las reservas del tutor y su fin a los 18 años, D-69 para las especialidades y los doctores que puede reservar un menor o un adulto, D-73 para el consultorio que indica el bloque de horario, D-74 para el fin de la ventana de tres meses, D-124 para el registro de adultos por recepción, D-127 para las jornadas sin descansos, D-130 para la reserva de recepción desde el expediente del paciente y D-132 para la disponibilidad de un doctor sin ausencias ni indisponibilidad.
- Pendientes que afectan implementación: P-01, P-04 y P-05 (P-11 resuelta por D-73, P-34 por D-80 salvo la cancelación por el doctor de una cita sin costo, P-03 por D-127, y la parte de registro por recepción de P-02 por D-124).
- Propuestas a revisar: PRN-01, PRN-02 y PRN-05.

## Actores, datos y permisos

- **Paciente autenticado:** agenda para sí mismo o, como tutor con cuenta, para un menor vinculado (RN-55). Desde el cumpleaños 18 de esa persona, el tutor no reserva nada para ella (D-67); el aviso persistente de los 18 años aparece en esta reserva de consulta además de en las reservas de servicios (D-45; RN-56). Un adulto nuevo sin cuenta se registra en el sitio web (UI-C02) y reserva desde esa cuenta (D-45).
- **Recepcionista autenticada en la red del hospital, en sus instalaciones (D-03; D-41):** puede crear una cita para un paciente registrado desde el expediente del paciente (UI-R03; D-130) y abre su detalle en UI-R09. Su acceso a la agenda no concede acceso al historial médico ni a recetas. Recepción puede registrar a un adulto que quiere una consulta, por ejemplo uno sin acceso a Internet, quien también puede registrarse por su cuenta en el sitio web (D-124). Las citas de reposición y de seguimiento sin costo se crean en UI-R08 según SPEC-005 y SPEC-006.
- **Doctor:** aparece como opción de búsqueda si pertenece a la especialidad elegida y su jornada permite el horario. No crea esta cita desde su perfil en este flujo.
- **Entradas visibles:** persona (el paciente o un menor vinculado), especialidad y costo, doctor, fecha, horario y paciente. El paciente proviene de la sesión, de los menores vinculados del tutor o de la selección autorizada de recepción.
- **Salidas:** folio, estado inicial, fecha, hora de inicio y de término, paciente, doctor, especialidad, consultorio, línea de pago, leyenda de ocho horas, política de cancelación y un recordatorio de registrar la llegada en persona en recepción desde 15 minutos antes hasta 15 minutos después del inicio, tras lo cual el sistema pone la cita en No acudió sin reembolso (D-43; D-131; RN-51; RN-63).

Los campos del comprobante proceden de la fuente. El formato del folio y la línea de pago requieren definición antes de programar. El consultorio es el que indica el bloque de horario del doctor, y un consultorio nunca se asigna a dos doctores en horarios que se traslapen (D-73). La duración de la consulta está decidida: dos horas, cuatro bloques consecutivos de 30 minutos, dentro del turno matutino (07:00–14:00) o vespertino (14:00–21:00) (D-32; RN-47).

## Recorrido principal esperado

1. La persona entra a Agendar cita, elige para quién es la cita (para sí misma o para un menor vinculado), elige especialidad y ve su costo.
2. Elige un doctor de esa especialidad. Las especialidades y los doctores que se ofrecen siguen la edad de la persona en la fecha de la cita: un menor ve Pediatría con cualquiera de sus doctores y otras especialidades solo con doctores que atienden a menores, y un adulto ve todas las especialidades excepto Pediatría, con cualquier doctor (D-69).
3. Ve fechas y horarios de dos horas disponibles dentro del intervalo permitido: cada horario empieza en la cuadrícula de 30 minutos, cabe completo en el turno matutino o vespertino (último inicio a las 12:00 o a las 19:00) y está dentro de la jornada del doctor sin traslaparse con otra cita de ese doctor; no se modelan las ausencias de los doctores, así que nada más retira un horario (D-132).
4. Revisa los datos de la cita.
5. Al confirmar, el servidor revalida las reglas y crea una sola cita pendiente de pago.
6. El sistema presenta el comprobante y la línea de pago. Se informa que el pago debe confirmarse dentro de ocho horas y que el paciente registra su llegada en recepción dentro de la ventana desde 15 minutos antes hasta 15 minutos después del inicio.

La revalidación al confirmar y la atomicidad de la reserva son propuestas de implementación para evitar ocupación simultánea; documentarlas explícitamente al preparar el plan técnico.

## Casos alternativos y errores

- Fecha fuera del intervalo de RN-01 o en el pasado: mostrar una razón comprensible y no crear cita.
- Horario ya ocupado por ese doctor, fuera de su jornada, fuera de la cuadrícula de 30 minutos o que no cabe completo en el turno matutino o vespertino: mostrar disponibilidad actualizada; no crear cita.
- Paciente con cita pendiente con el mismo doctor: explicar el conflicto y no crear otra.
- Horario tomado entre visualización y confirmación: informar el conflicto y permitir volver a elegir; la fuente pide mostrar errores y reiniciar la solicitud, por lo que debe acordarse cómo preservar datos ya capturados.
- Especialidad sin doctores u horario sin disponibilidad: mostrar estado vacío con siguiente acción clara.
- Reserva para un menor que no está vinculado a la cuenta del tutor: rechazarla en servidor.
- Especialidad o doctor no permitidos para la edad del paciente en la fecha de la cita (un adulto con Pediatría, o un menor con un doctor fuera de Pediatría que no atiende a menores): rechazarla en servidor y no crear nada (D-69).
- Persona que cumplió 18 años sin cuenta propia: el aviso persistente de los 18 años aparece en la reserva de consulta (D-45; RN-56); el tutor no puede reservar para esa persona, y el servidor rechaza el intento y no crea nada (D-67).
- Adulto sin cuenta: el recorrido le pide registrarse en el sitio web (UI-C02) o iniciar sesión antes de reservar (D-45).
- Cita de reposición o de seguimiento sin costo: se reserva en el modo de seguimiento de UI-P03 dentro de 48 horas, con la persona y la especialidad fijas, sin cargo, sin línea de captura y creada en el estado 2 (SPEC-005; SPEC-006; D-80); una cita en el estado 8 Atención incompleta no está pendiente y no cuenta para RN-03 (D-81).
- Solicitud sin sesión válida o sin permiso: rechazarla en servidor.

## Criterios de aceptación del borrador

| ID | Dado / cuando / entonces | Reglas |
| --- | --- | --- |
| CA-01 | Dado un paciente autenticado, un doctor y un espacio válidos, cuando confirma la solicitud, entonces se crea una única cita pendiente de pago y se muestra un comprobante con todos los campos exigidos | RN-01/02/03/04/06; RF-05/06 |
| CA-02 | Dada una fecha anterior a 48 horas o posterior a tres meses, y los tres meses terminan el mismo día del mes tres meses después o el último día de ese mes cuando ese día no existe, cuando intenta confirmar, entonces el servidor rechaza la solicitud y no crea una cita | RN-01; D-74; límite de 48 horas P-05 |
| CA-03 | Dado un doctor ocupado o un horario fuera de su jornada, cuando se intenta confirmar, entonces no se crea cita y se informa por qué | RN-02/04/47; sin descansos D-127 |
| CA-04 | Dado un paciente con otra cita pendiente para el mismo doctor, cuando intenta confirmar, entonces se rechaza la nueva cita | RN-03; definición de pendiente P-04 |
| CA-05 | Dadas dos solicitudes simultáneas para el mismo espacio del doctor, cuando ambas intentan confirmar, entonces como máximo una obtiene una cita | RN-02; PRN-02 |
| CA-06 | Dado un usuario ajeno, o una recepcionista fuera de la red del hospital (incluso mediante acceso remoto o una VPN de acceso remoto), cuando solicita crear la cita por otra persona, entonces el servidor rechaza la operación | RF-01; RNF-03/04; D-41 |
| CA-07 | Dada una cita creada, cuando se abre su comprobante, entonces aparecen folio, paciente, fecha, hora de inicio y de término, consultorio, especialidad, doctor, línea de pago, plazo de ocho horas, política de cancelación y el recordatorio de registrar la llegada en recepción | RF-06; RN-06; RN-51 |
| CA-08 | Dada una validación fallida o ausencia de horarios, cuando la persona consulta el resultado, entonces ve un mensaje específico y puede retomar o reiniciar la solicitud según la decisión de interfaz registrada | S1 p. 2; UI-P03 |
| CA-09 | Dado un doctor cuya jornada cubre todo el turno, cuando se confirman inicios a las 07:00, 12:00, 14:00 y 19:00, entonces cada uno se acepta y termina dos horas después; cuando se intenta un inicio a las 12:30, a las 19:30, a cualquier hora de 21:00 a 06:30 o fuera de la cuadrícula, como 09:15, entonces el servidor lo rechaza y no crea nada | RN-47; D-32 |
| CA-10 | Dada una cita de ese doctor de 09:00 a 11:00, cuando se intenta una nueva cita que inicia a las 10:30, entonces se rechaza porque comparte un bloque; cuando se intenta una que inicia a las 11:00, entonces se acepta | RN-02/47 |
| CA-11 | Dado un tutor con cuenta y un menor vinculado, cuando el tutor confirma una cita para ese menor, entonces la cita pertenece al registro de paciente del menor y registra al tutor como quien reservó; dado un menor no vinculado a ese tutor, el servidor rechaza la solicitud; dados un menor en la fecha de la cita y un doctor fuera de Pediatría que no atiende a menores, o un adulto y un doctor de Pediatría, el servidor rechaza la solicitud (D-69) | RN-55; RF-27; D-34; D-69 |
| CA-12 | Dada una persona vinculada que cumplió 18 años y no tiene cuenta propia, cuando el tutor abre la reserva de consulta para esa persona, con o sin servicios agregados, entonces el aviso persistente de los 18 años se muestra en la reserva de consulta, y cuando el tutor intenta confirmar, el servidor rechaza la reserva y no crea nada | RN-56; D-45; D-67 |
| CA-13 | Dado un visitante sin sesión de paciente, cuando inicia una reserva de consulta, entonces se le pide iniciar sesión o registrarse como paciente adulto en el sitio web (UI-C02), y la cita solo puede crearse bajo una cuenta de paciente autenticada o el registro de un menor vinculado | RF-02; RF-05; D-45 |
| CA-14 | Dada una cita creada, cuando se abre su comprobante, entonces el recordatorio de registro de llegada indica la ventana desde 15 minutos antes hasta 15 minutos después del inicio y que el sistema pone en No acudió sin reembolso una cita sin registro de llegada al terminar esa tolerancia | RN-51; RN-63; D-43; D-131 |

**Límite de esta versión:** CA-02 a CA-05 tienen partes sin definición suficiente para declararse aceptadas o programarse. Ejemplo: «pendiente» requiere estados concretos. La duración y la cuadrícula detrás de «ocupado» están decididas por D-32, las jornadas sin descansos por D-127, y «tres meses» por D-74.

## Preguntas para resolver con el equipo

1. Resuelta por D-127 (2026-11-30): la duración está decidida por D-32 (dos horas, cuatro bloques), y una jornada no tiene descansos: sus bloques se llenan con consultas consecutivas de dos horas, cada una dentro del bloque y del turno matutino o vespertino, y la ausencia de un doctor es una indisponibilidad del doctor que registra recepción. *Actualizado por D-132 (2026-11-30):* no se modelan las ausencias de los doctores; la disponibilidad es la jornada menos las citas reservadas, y un doctor que no asistirá solicita la cancelación de cada cita, que recepción aprueba (RN-08).
2. P-04: ¿Qué estados cuentan para la restricción de cita pendiente con el mismo doctor?
3. P-05: ¿Cómo se cuentan el instante de 48 horas y el inicio del plazo de pago? (Los tres meses los resuelve D-74, 2026-11-27: terminan el mismo día del mes tres meses después, o el último día de ese mes cuando ese día no existe.)
4. Resuelta por D-73 (2026-11-27): la cita toma el consultorio que indica el bloque de horario del doctor, y un consultorio nunca se asigna a dos doctores en horarios que se traslapen, lo que se revisa al crear o cambiar un bloque.
5. P-01: La versión académica simula el pago con una referencia ficticia y un botón simulado (D-38). Para un diseño de producción, ¿qué proveedor emite y verifica la línea de captura y qué evidencia se conserva?
6. Resuelta por D-67/D-68 (2026-11-26): un tutor no reserva nada para una persona que cumplió 18 años, y la cuenta de quien fue menor vinculado se hace corresponder con el expediente existente por CURP mediante "Active su cuenta". (El aviso en la reserva de consulta y la vinculación automática mediante el flujo del menor vinculado están decididos por D-45.)
7. PRN-05: ¿Se congela en la cita el costo visto al agendar?
8. Resuelta por D-124 (2026-11-30): recepción puede registrar a un adulto que quiere una consulta, quien también puede registrarse por su cuenta en el sitio web.
9. *Respondida por D-80 y D-81 (2026-11-29):* una cita en el estado 8 Atención incompleta no cuenta para RN-03, y las citas de reposición y de seguimiento sin costo siguen RN-01 y RN-03, se reservan dentro de 48 horas y conservan la especialidad (SPEC-005, SPEC-006).

## Plan técnico y tareas

Pendientes hasta que el equipo confirme las reglas anteriores y seleccione stack. Al planear: esquema SQL Server y restricciones, servicio de disponibilidad sobre la cuadrícula de 30 minutos y los turnos fijos, creación transaccional, autorización (incluidos los vínculos de tutela), generación de comprobante, interfaz y pruebas de criterios CA-01 a CA-14. No crear tablas o endpoints definitivos a partir de un boceto.

## Verificación

Por ahora solo se puede revisar la coherencia del documento y prototipo. No hay implementación ni resultados de pruebas. Tras implementar, registrar evidencia de cada CA-*, incluidos rechazos, límites exactos, concurrencia y permisos.
