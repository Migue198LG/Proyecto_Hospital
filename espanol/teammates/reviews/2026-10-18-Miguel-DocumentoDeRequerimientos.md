# Revisión: documento de requerimientos por Miguel

| Campo | Valor |
| --- | --- |
| Entrega | `teammates/submissions/2026-10-18-Miguel-DocumentoDeRequerimientos/` (nombrada, no enlazada: no está en el repositorio) |
| Archivos revisados | `Documento_Requerimientos.docx` (sin marca de versión interna; archivo fechado el 2026-10-18) y `request.md` (2026-10-18) |
| Autor | Miguel |
| Recibida | 2026-10-18 |
| Revisado por | Claude Code, en nombre de quien administra el repositorio |
| Fecha de revisión | 2026-10-18 |
| Compartir | solo local; `request.md` indica que no hay autorización, así que el original queda fuera de Git |
| Veredicto | requiere cambios |

## Resumen

El documento define el sistema (sección 1), enumera requerimientos funcionales en once grupos (sección 2), plantea ocho requerimientos no funcionales (sección 3) y especifica los procesos principales (sección 4), en español, para la primera entrega (S2: planteamiento del problema 5%, requerimientos funcionales 8%, requerimientos no funcionales 7%, reglas de negocio 5%). Reproduce la fuente académica con mucha fidelidad: los límites de agendamiento, los siete estatus, la tabla de reembolsos, los campos protegidos del doctor, los campos de la receta y de las bitácoras, los mínimos de catálogo y las bitácoras de solo inserción coinciden con S1 y con RN-01–RN-19 del proyecto. Sus problemas principales son que es anterior a varias decisiones confirmadas del equipo o las omite: acceso por correo e identificador institucional (D-27), los cinco roles fijos (D-01), el prepago de consultas en línea y las ventas solo en caja (D-04), la VPN (D-03/D-09), el flujo de consulta y servicios (D-25/D-26), la consulta con autoguardado y cierre explícito (D-30) y el correo de la receta (D-31), y la gestión de cuentas de cajero por recepción (D-28). Los requerimientos no tienen identificadores ni criterios de aceptación, así que tal como están no pueden trazarse ni verificarse. Siguiente paso: el autor alinea el texto con las decisiones confirmadas indicadas abajo; las fortalezas y aportaciones listadas aquí pueden considerarse para los documentos canónicos en la fase separada de incorporación que autorizó el propietario.

## Alcance y referencias usadas

- Entregables a los que apunta: planteamiento del problema, requerimientos funcionales y no funcionales y reglas de negocio de la primera entrega (S2), según `request.md`.
- Comparado con: `docs/00-context.md` (D-01–D-09 y D-24–D-31 confirmadas; P-01–P-12 y P-18–P-25 pendientes), `docs/01-problem-statement.md`, `docs/02-requirements.md` (RF-01–RF-16, RF-19–RF-23, RNF-01–RNF-11), `docs/03-business-rules.md` (RN-01–RN-22 y RN-29–RN-46, PRN-01–PRN-18, transiciones, matriz de permisos), `docs/04-view-design.md` (UI-D02, UI-D04), `docs/06-source-requirements.md` (S1, S2), `docs/07-data-model.md`, `docs/diagrams/context-dfd.md`, `docs/09-roadmap.md` (IQ-*), y SPEC-002 y SPEC-004.
- Notación: los números de sección del documento (por ejemplo "§2.4, viñeta 3") ubican los hallazgos, porque el texto convertido no tiene números de página.
- No revisado: formato, tablas y diseño del DOCX (leído mediante una conversión a texto plano); el documento no contiene diagramas, pantallas ni modelo de datos.

## Fortalezas

| # | Ubicación | Fortaleza | Fundamento | Por qué conviene conservarla |
| --- | --- | --- | --- | --- |
| S1 | §2.4 y §4.2 | Validaciones de agendamiento completas y fieles: de 48 horas a tres meses, fechas pasadas, jornada laboral, traslapes del doctor, una cita pendiente por doctor, sin reagendar, doctor de la especialidad, precio vigente; una validación fallida no crea una cita parcial ni reserva el horario | Fuente: S1 pp. 1–2; Confirmado: RN-01–RN-06, RF-05 | La frase "sin cita incompleta ni horario reservado" expresa el comportamiento ante fallas con más claridad que RF-05 |
| S2 | §2.6, tabla de reembolsos | Intervalos de reembolso del paciente escritos como rangos cerrados: 48 horas o más 100%, 24 horas o más y menos de 48 horas 50%, menos de 24 horas 0%; las citas no pagadas no reembolsan; la cancelación del doctor reembolsa el 100% del importe pagado | Fuente: S1 p. 2; Confirmado: RN-07, RN-08; las bandas exactas bajo RN-07 son una propuesta pendiente de P-06 | Misma lectura que las bandas propuestas; redacción clara en español para el informe |
| S3 | §2.5 | Los siete estatus con sus nombres de la fuente, transiciones controladas, sin reactivar un estatus final y cada cambio registrado | Fuente: S1 p. 1; Confirmado: RN-09, RF-16, RN-17 | Coincide con el catálogo de estatus y la regla de bitácoras |
| S4 | §2.9, §2.10, §4.5, §3 "Integridad" | Venta y descuento de existencias en una sola transacción, sin existencias negativas, precios unitarios congelados en cada línea, totales calculados por el sistema | Confirmado: D-24 (dinero y ventas), RN-33; Propuesta: RNF-05 | Buena redacción de aceptación para la integridad de ventas |
| S5 | §2.11, §4.6 | Ambas bitácoras con los campos de la fuente, incluida la máquina o IP opcional, solo lectura e inserción | Fuente: S1 pp. 4–5; Confirmado: RN-17, RF-15 | Fiel a la fuente |
| S6 | §2.1 viñeta 3, §3 "Seguridad" | Permisos verificados en el servidor, incluso con acceso directo por URL; contraseñas guardadas con un hash seguro | Propuesta: RNF-04, RNF-06 | Coincide con las propuestas del proyecto |
| S7 | §2.2 viñeta 3, §4.7 | Una especialidad por doctor; los doctores no cambian número de empleado, cédula, CURP, nombre ni especialidad; mínimos de diez especialidades, cuatro doctores por especialidad y tres servicios adicionales | Fuente: S1 pp. 2–4; Confirmado: RN-12, RN-13, RN-18 | Fiel a la fuente |
| S8 | §3 "Consistencia" y "Mantenibilidad" | Presentación uniforme de fechas, horas, importes, folios y estatus en todos los módulos; organización modular del código | No está en RNF-01–RNF-11 | Candidatas a agregarse (ver "Aportaciones recomendadas") |
| S9 | §1 | Definición concisa del sistema en un párrafo: módulos, perfiles, validación de reglas y SQL Server | Fuente: S1 p. 1; Confirmado: D-02, RNF-01 | Redacción en español útil para la introducción del informe |

## Hallazgos

| # | Ubicación | Hallazgo | Fundamento | Severidad | Cambio sugerido |
| --- | --- | --- | --- | --- | --- |
| 1 | §2.1 viñeta 1 | Acceso "mediante nombre de usuario y contraseña" | Confirmado: D-27, RF-01, RN-40, RN-41; SPEC-004 | bloqueante | Los pacientes inician sesión con su correo registrado; doctores, administradores, recepcionistas y cajeros con el identificador institucional generado por el sistema (`DOC-XXX-00000`, `ADM-00000`, `REC-00000`, `CAJ-00000`); el identificador por sí solo no concede nada |
| 2 | §2.1 viñeta 2; §4.1 | "Deberá manejar los perfiles Paciente, Doctor y Recepcionista, y podrá incluir Cobro y Administrador": cajero y administrador quedan como opcionales | Confirmado: D-01, RN-20 | bloqueante | Cinco roles fijos: paciente, doctor, recepcionista, cajero y administrador; llamar al perfil "Cajero" y no "Cobro" |
| 3 | §2.10 viñeta 2 | "Las recepcionistas y los usuarios autorizados de Cobro podrán vender medicamentos, servicios o ambos" | Confirmado: D-04, RN-22, RF-14 | bloqueante | Solo el cajero vende y cobra medicamentos y servicios adicionales; recepción nunca cobra |
| 4 | §2.8 viñetas 1–2; §4.4 | La receta es un paso posterior opcional ("podrá emitir una receta", "recetas relacionadas con las citas atendidas") después de que el doctor registra el resultado | Confirmado: D-30, RN-45, RF-11, RF-12 | bloqueante | Durante la atención el doctor trabaja en una consulta en progreso que se autoguarda después de verificar la identidad; un cierre explícito y atómico valida la última revisión guardada, crea la receta definitiva y los resultados de servicio y pago, y marca la cita como Atendida; no se presenta una receta en borrador |
| 5 | §2.8 | No hay entrega de la receta definitiva | Confirmado: D-31, RN-46, UI-D04; Pendiente: P-25 | debe corregirse | Agregar: cuando el paciente tiene correo registrado, el cierre pone en cola una copia PDF que se envía después de confirmar la transacción; el cuerpo no tiene texto clínico; se registra pendiente, enviada o fallida; una falla nunca reabre la consulta; el doctor puede reintentar y siempre imprimir; sin correo solo se ofrece la copia imprimible |
| 6 | §3 | No hay requerimiento de VPN para recepción, caja, administración y las funciones de consultorio del doctor; §1 solo dice "navegadores web modernos" | Confirmado: D-03, D-09, RN-21, RNF-03 | debe corregirse | Agregar la VPN como requerimiento no funcional que complementa la autenticación y la autorización en el servidor |
| 7 | §2.5 viñeta 2; §4.2 | El pago registra un "método de pago" y un "pago válido" cambia el estatus, sin decir dónde se paga la consulta | Confirmado: D-04, D-24 (cláusula de pago), RF-07, RN-22; Propuesta: PRN-09 | debe corregirse | Las consultas se prepagan en línea con línea de captura; solo la evidencia verificada del proveedor marca la cita como pagada; pagos, cancelaciones y reembolsos son en línea, fuera de caja |
| 8 | §2.6 viñeta 2 | Cancelaciones del doctor "autorizadas y ejecutadas por una recepcionista" puede leerse como que recepción ejecuta el reembolso | Confirmado: RN-08, D-04, RF-10; Pendiente: P-07 | debe corregirse | Recepción aprueba en línea la solicitud del doctor; el reembolso se ejecuta mediante el mecanismo en línea, nunca por recepción |
| 9 | §2.6, §4.3 | Faltan las cancelaciones de recepción a nombre del paciente o del doctor | Fuente: S1 p. 3; Confirmado: RF-09, D-24 (doctor que no puede atender) | debe corregirse | Agregar que recepción cancela a nombre del paciente o del doctor, y la cancelación excepcional después del inicio cuando no comenzó la atención |
| 10 | §2.1 viñeta 5; §4.1 | El registro incluye solo recepcionistas, doctores, pacientes y al administrador registrando recepcionistas | Confirmado: D-28, RN-15, RF-03 | debe corregirse | Agregar: recepción registra, consulta y desactiva cuentas de cajero; el administrador conserva esa capacidad y además las reactiva; recepción nunca gestiona cuentas de administrador |
| 11 | §2.7 viñeta 3 | "El doctor podrá cerrar una cita con resultado Atendida o No acudió" | Confirmado: D-24 (sin resultado automático), D-30, RF-16; Propuesta: PRN-10; Pendiente: P-06 | debe corregirse | Atendida resulta solo del cierre explícito de la consulta por el doctor; el proyecto asigna el no acudió a recepción al terminar el horario o después (todavía propuesta, P-06); indicar que ningún resultado se infiere automáticamente |
| 12 | §2.10 | Falta el flujo de consulta con servicios: orden de servicio, una orden de pago pendiente en el hospital por consulta, medicamentos recetados como líneas opcionales, servicios realizados como cargos obligatorios, servicios prepagados que nunca se cobran de nuevo, el catálogo aprobado y `Servicio personalizado`, clientes ocasionales con nombre | Confirmado: D-25, D-26, RF-19–RF-23, RN-29–RN-39 | debe corregirse | Agregar el flujo confirmado o referenciarlo; "personas externas" pasan a ser clientes ocasionales con nombre (RN-36) |
| 13 | §2.4 viñeta 1; §4.2 viñeta 5 | El paciente elige un consultorio disponible | Fuente: flujo de agendamiento de S1 (sin selección de consultorio; el consultorio aparece en el comprobante); Pendiente: P-11; Propuesta: PRN-07 | debe corregirse | Quitar la selección de consultorio por el paciente; indicar que el consultorio proviene de la jornada del doctor como propuesta pendiente de P-11 |
| 14 | §2.4 viñeta 5 | "Pendientes" definidas como estatus 1 y 2 | Propuesta: PRN-08; Pendiente: P-04 | debe corregirse | Conservar la lectura pero etiquetarla como propuesta del equipo pendiente de P-04 |
| 15 | §2.7 viñeta 2; §2.2 viñeta 5 | Los doctores consultan "historiales médicos autorizados" sin límite de tiempo | Confirmado: D-24 (ventana de acceso clínico), D-09 | debe corregirse | Indicar la ventana clínica: desde 24 horas antes de una cita pagada hasta lo primero entre el cierre, la cancelación o el no acudió, o 24 horas después del inicio, y solo mediante la VPN |
| 16 | §2.9 | No hay unidad de venta explícita por medicamento ni venta en borrador frente a finalizada | Confirmado: D-24 (dinero y ventas), RF-13; Pendiente: P-08 | debe corregirse | Agregar una unidad de venta por medicamento compartida por existencias y ventas; las ventas en borrador se corrigen antes del cobro; las finalizadas nunca se editan y los errores se registran como incidencias |
| 17 | Todo el documento | Los requerimientos no tienen identificadores, referencias a la fuente o a decisiones, ni criterios de aceptación | `05-spec-driven-development.md`; pregunta 2 de la solicitud | debe corregirse | Relacionar cada requerimiento con RF-*/RNF-*/RN-* o marcarlo como nuevo; agregar un criterio verificable por requerimiento |
| 18 | §2.2 viñeta 1 | Campos personales obligatorios fijados (CURP, sexo, teléfono y correo para pacientes; número de empleado y perfil para empleados) | Pendiente: P-09; modelo: `patient.curp` admite nulos, lista de valores de `patient.sex` pendiente de P-09 | debe corregirse | Presentar los campos como propuesta del equipo pendiente de P-09; en el modelo actual la CURP es opcional para pacientes |
| 19 | §3 "Rendimiento" | "tiempos razonables" no es verificable | Pendiente: RNF-10 (metas medibles diferidas) | sugerencia | Referir a RNF-10 y dejar abiertas las metas en lugar de usar un término vago |
| 20 | §3 "Diseño adaptable" | Todas las interfaces se adaptan a computadoras, tabletas y teléfonos | Propuesta: RNF-02 (paciente en móvil, operaciones internas en computadora) | sugerencia | Alinear con RNF-02 o plantear el objetivo más amplio como propuesta |
| 21 | §2.8 viñeta 2 | "Edad calculada a partir de su fecha de nacimiento" | Modelo: `prescription.patient_age_years` congelada al emitir | sugerencia | Calculada al emitir y congelada; nunca se recalcula |
| 22 | §2.8 viñeta 4 | "una receta por cita cuando así lo establezca el modelo" | Modelo: índice único filtrado en `prescription.consultation_id`; Propuesta: PRN-14 | sugerencia | Una receta original por consulta; una corrección es una receta vinculada que nunca modifica la original (propuesta) |
| 23 | §2.7 viñeta 1 | Peso y estatura guardados en el historial médico | Fuente: S1 p. 3; Pendiente: IQ-04 (por defecto: se registran por consulta) | sugerencia | Mencionar el supuesto del proyecto pendiente de IQ-04 |
| 24 | §2.11 viñeta 4 | "Los movimientos se generarán automáticamente" | Confirmado: RN-17; la inserción mediante operaciones del sistema es propuesta | sugerencia | Etiquetar la inserción automática como propuesta; mencionar la bitácora de eventos de cuenta para los cambios de D-27/D-28 |

## Consistencia con las decisiones del proyecto

- **Sigue:** D-02 (web), RNF-01 (SQL Server), RN-01–RN-19 de la fuente, RN-17 (bitácoras de solo inserción), precios congelados y ventas transaccionales de D-24.
- **Contradice:** D-27 (acceso), D-01 (roles opcionales), D-04/RN-22 (recepción vende), D-30 (receta como paso posterior opcional).
- **Omite:** D-03/D-09 (VPN), la ventana clínica y los estados de venta de D-24, D-25/D-26 (servicios de consulta y órdenes de pago), D-28 (cuentas de cajero), D-31 (correo de la receta).
- **Propuestas asumidas sin etiqueta:** PRN-08 (estatus pendientes), PRN-07 (consultorio con la jornada, implícito), RNF-04 y RNF-06 (requerimientos de seguridad propuestos), inserción automática en bitácoras.
- **Preguntas pendientes respondidas de forma implícita:** P-09 (campos personales), P-11 (selección de consultorio), P-04 (definición de pendiente), P-06 (quién registra el no acudió), IQ-04 (ubicación de peso y estatura). Son puntos por resolver con el equipo, no defectos.
- No menciona el nombre del hospital, lo que respeta P-09.

## Preguntas y huecos detectados en los documentos del proyecto

1. **Estructura de las indicaciones de la receta:** el documento divide las indicaciones en dosis, frecuencia y duración; el modelo canónico conserva un solo texto `instructions` por línea, y S1 enumera solo medicamentos y tratamientos. Estructurar las indicaciones es una pregunta para el equipo, no un defecto.
2. **Consulta sin medicamentos:** según D-30 y RF-12 el cierre siempre crea la receta definitiva. Los documentos no dicen de forma explícita qué contiene la receta cuando no se indica ningún medicamento (solo diagnóstico y tratamiento). Conviene una oración en RF-12.
3. **Consistencia de presentación y mantenibilidad:** ningún RNF cubre formatos uniformes de fechas, importes, folios y estatus, ni la organización del código; ver las aportaciones recomendadas.
4. **Alcance del diseño adaptable:** RNF-02 limita el uso móvil a la interfaz del paciente; la entrega supone todas las interfaces en teléfonos. Puede convenir que el equipo confirme el alcance buscado.

## Aportaciones recomendadas

Para la fase separada de incorporación autorizada en `request.md`. Cada una es una propuesta; ninguna se vuelve decisión por incorporarse.

| # | Aportación | Destino | Fundamento | Motivo |
| --- | --- | --- | --- | --- |
| C1 | Presentación uniforme de fechas, horas, importes, folios y estatus en todos los módulos | Nuevo RNF en `docs/02-requirements.md`, marcado como propuesto | §3 "Consistencia" de la entrega; complementa RNF-07 | Verificable y útil para la demostración; ningún RNF actual lo cubre |
| C2 | Comportamiento ante fallas del agendamiento: una validación fallida no crea una cita parcial ni reserva el horario | Redacción de RF-05 | §2.4 viñeta 8 de la entrega; RN-01–RN-04; RNF-05 | Hace explícito y verificable el caso negativo |
| C3 | Tabla de reembolsos redactada como rangos cerrados en español | Espejo en español de RN-07 (solo redacción) | §2.6 de la entrega; RN-07 | Mismo significado, más claro para el informe en español |
| C4 | Organización modular del código para la mantenibilidad | `docs/02-requirements.md`, RNF propuesto o nota para `docs/08-architecture.md` cuando se decida el stack | §3 "Mantenibilidad" de la entrega; stack pendiente (P-10) | Corresponde a la arquitectura; no debe retrasar M1 |
| C5 | Párrafo de definición del sistema (módulos, perfiles, validación de reglas, SQL Server) | Introducción de `docs/01-problem-statement.md` y del informe en español | §1 de la entrega; D-02; RNF-01 | Redacción concisa en español para el informe |

No se recomienda incorporar sin una decisión del equipo: campos de dosis, frecuencia y duración (pregunta 1), diseño adaptable para todas las interfaces (pregunta 4) y selección de consultorio por el paciente (P-11).

## Siguientes pasos sugeridos

- Para el autor:
  1. Corregir los cuatro hallazgos bloqueantes (1–4): acceso por correo o identificador institucional, cinco roles fijos, ventas solo en caja, consulta en progreso con cierre explícito.
  2. Agregar las decisiones confirmadas omitidas (hallazgos 5–12, 15–16).
  3. Etiquetar propuestas y preguntas pendientes (hallazgos 13–14, 18) y dar a cada requerimiento un identificador o referencia y un criterio verificable (hallazgo 17).
  4. Aplicar las sugerencias (hallazgos 19–24) donde correspondan.
- Para el proyecto:
  1. En la fase de incorporación autorizada, considerar C1–C5 en `docs/02-requirements.md`, `docs/03-business-rules.md` (redacción en español de RN-07) y `docs/01-problem-statement.md`, manteniéndolas como propuestas cuando sean nuevas.
  2. Decidir las preguntas 1–4 anteriores; registrar cualquier decisión en `docs/00-context.md` antes de cambiar RF-12, RNF-02 o el modelo de datos.
  3. Obtener el acuerdo escrito del autor antes de que el original entre a Git.

## Resultados de la incorporación

Fase de incorporación del 2026-10-18, autorizada en `request.md`. Se incorporó una aportación solo cuando la fuente o una decisión confirmada la respalda, encaja en los cinco roles y los permisos vigentes, no responde una pregunta pendiente y no convierte una propuesta en decisión. El DOCX original no se modificó.

| Elemento de la revisión | Decisión | Motivo | Fundamento | Archivos/identificadores cambiados |
| --- | --- | --- | --- | --- |
| C1 presentación uniforme (§3 "Consistencia") | Incorporada, acotada | Solo se agregaron las verificaciones respaldadas: nombres de estatus de la fuente, importes con dos decimales, folios idénticos; ninguna regla de formato de fecha ni de zona horaria, porque nada la respalda | Fuente: S1 p. 1 (estatus); Confirmado: RN-09, D-24 (dos decimales), RF-06 (folios) | Verificación de RNF-07 en `docs/02-requirements.md`; RNF-07 sigue propuesto |
| C2 un agendamiento fallido no crea nada (§2.4, §4.2) | Incorporada | Hace explícito y verificable en el requerimiento el caso negativo del agendamiento | Fuente: paso 5 del flujo de agendamiento de S1; Confirmado: RN-01–RN-04; ya lo prueban SPEC-001/CA-02, SPEC-001/CA-03, SPEC-001/CA-08 | RF-05 |
| C3 tabla de reembolsos como rangos cerrados (§2.6) | Ya cubierta | La tabla de límites exactos bajo RN-07 ya expresa las mismas bandas en ambos idiomas; son una propuesta pendiente de P-06 y no se elevan | Confirmado: RN-07; Pendiente: P-06 | Ninguno |
| C4 código modular (§3 "Mantenibilidad") | No incorporada | Sin fundamento en la fuente ni en una decisión; depende del stack, corresponde al futuro documento de arquitectura y no debe retrasar M1 | Pendiente: P-10 | Ninguno |
| C5 párrafo de definición del sistema (§1) | Incorporada | El planteamiento del problema del informe ahora nombra los módulos, que coinciden con las entidades mínimas de la fuente | Fuente: S1 p. 2; Confirmado: D-01, D-02, RNF-01 | `docs/01-problem-statement.md`, párrafo de la propuesta |
| Pregunta 2: consulta sin medicamentos | Incorporada (aclaración aprobada por el propietario del proyecto) | D-30 hace que el cierre siempre cree la receta definitiva; los documentos no decían qué contiene sin medicamentos | Confirmado: D-30, RF-12; Fuente: S1 p. 3 (campos de la receta) | RF-12; paso 5 del comportamiento de SPEC-002; nuevo SPEC-002/CA-20 |
| Pregunta 1: campos de dosis, frecuencia y duración (§2.8) | Requiere una decisión del proyecto | No están en la fuente, que enumera medicamentos y tratamientos; cambiaría `prescription_item` y el modelo de datos | Fuente: S1 p. 3 | Ninguno |
| Pregunta 4: diseño adaptable para todas las interfaces (§3) | Requiere una decisión del proyecto | RNF-02 limita el uso móvil a la interfaz del paciente; ampliarlo es una elección del equipo | Confirmado: D-02; Propuesta: RNF-02 | Ninguno |
| Hallazgo 13: el paciente elige el consultorio (§2.4, §4.2) | No incorporada | El flujo de agendamiento de la fuente no tiene paso de consultorio; incorporarlo respondería una pregunta pendiente | Fuente: S1 p. 2; Propuesta: PRN-07; Pendiente: P-11 | Ninguno |
| Hallazgo 14: pendiente = estatus 1 y 2 (§2.4) | Ya cubierta | La misma lectura ya está registrada como propuesta | Propuesta: PRN-08; Pendiente: P-04 | Ninguno |
| Hallazgo 18: campos personales obligatorios, CURP del paciente (§2.2) | Requiere una decisión del proyecto | Los campos obligatorios están pendientes; el modelo mantiene `patient.curp` opcional | Pendiente: P-09 | Ninguno |
| Hallazgo 23: peso y estatura en el historial (§2.7) | No incorporada | El supuesto del proyecto los registra por consulta, pendiente del profesor | Pendiente: IQ-04 | Ninguno |
| Hallazgo 11: el doctor registra No acudió (§2.7) | No incorporada | Ningún resultado se infiere automáticamente y quién registra el no acudió sigue siendo propuesta | Confirmado: D-24, RF-16; Propuesta: PRN-10; Pendiente: P-06 | Ninguno |
| §2.3: el costo de la consulta se conserva en la cita | Ya cubierta | La cita congela su precio al agendarse | Propuesta: PRN-05; `appointment` en `docs/07-data-model.md` | Ninguno |
| Hallazgos 1–10, 12, 15–17 | Ya cubiertos | Correcciones del lado del autor; los documentos canónicos ya expresan el comportamiento confirmado | Confirmado: D-27/RF-01/RN-40, D-01/RN-20, D-04/RN-22/RF-14, D-30/RN-45, D-31/RN-46, D-03/D-09/RNF-03, RF-07, RF-09, RF-10, D-28/RN-15, D-25/D-26/RF-19, D-24, RF-13 | Ninguno |
| Hallazgos 19–22, 24 | Ya cubiertos | RNF-10 mantiene abiertas las metas de rendimiento; RNF-02 como en la pregunta 4; la edad se congela en `prescription.patient_age_years`; una receta original por consulta mediante el índice único filtrado; RN-17 y la bitácora de eventos de cuenta cubren la inserción en bitácoras | Pendiente: RNF-10; Propuesta: PRN-14; Confirmado: RN-17 | Ninguno |
| Fortalezas S1, S3–S7 | Ya cubiertas | Coinciden con requerimientos y reglas existentes | Confirmado: RN-01–RN-06, RN-09, RN-12, RN-13, RN-17, RN-18; Propuesta: RNF-04–RNF-06 | Ninguno |

Aportaciones incorporadas en detalle:

- **C1:** el requerimiento "Consistencia" de Miguel. Hace verificable la presentación en la demostración. Fundamento: S1 p. 1, RN-09, D-24, RF-06. Cambio: RNF-07 (sigue propuesto). Dependientes: espejo en español; fila de evidencia del roadmap.
- **C2:** "Si una validación falla, el sistema informará el motivo sin crear una cita incompleta ni reservar el horario", de Miguel. Agrega el caso negativo al propio requerimiento. Fundamento: paso 5 del agendamiento de S1; RN-01–RN-04. Cambio: RF-05. Dependientes: espejo en español; fila de evidencia del roadmap; SPEC-001 ya lo cubre.
- **C5:** la lista de módulos de §1 de Miguel. Da a la introducción del informe una oración de alcance trazada a la fuente. Fundamento: S1 p. 2; D-01; D-02; RNF-01. Cambio: `docs/01-problem-statement.md`. Dependientes: espejo en español; fila de evidencia del roadmap.
- **Pregunta 2:** revelada por la receta opcional de Miguel (§2.8, §4.4). Cierra un hueco de RF-12 sin cambiar D-30. Fundamento: D-30; S1 p. 3. Cambios: RF-12, paso 5 de SPEC-002, SPEC-002/CA-20. Dependientes: espejos en español; fila de evidencia del roadmap.

Ningún cambio tocó `docs/07-data-model.md`, las definiciones de los DFD, los briefs ni los artefactos de Design, así que ningún entregable generado necesitó regenerarse.
