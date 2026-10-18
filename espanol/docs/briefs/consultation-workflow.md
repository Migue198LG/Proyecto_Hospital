# Brief: pantallas del flujo de consulta

Estado: borrador v0.1, 2026-10-17. Productor: Claude Design. Resultado: pendiente; no se ha producido ningún diseño.

## Propósito

Diseñar las pantallas del flujo de consulta decidido en D-25 y especificado en SPEC-002: la interfaz de consulta del doctor (UI-D02) con verificación de identidad, captura clínica, receta e indicación de servicios; la orden de pago pendiente del paciente (UI-P09); y la venta en caja iniciada desde una orden (UI-K03) con la lista en el inicio del cajero (UI-K01). Lectores: el equipo, para revisar el flujo antes de cualquier implementación. No es entregable de la primera entrega académica.

## Contenido

1. UI-D02 Consulta, tres zonas. Panel de identidad: nombre del paciente, edad, sexo, folio de la cita, especialidad, consultorio, hora programada, tipo de sangre, alergias y padecimientos activos, últimos peso y estatura, y una acción explícita de "identidad verificada" que desbloquea el resto. Captura clínica: hallazgos, peso, estatura, diagnóstico, tratamiento, observaciones y renglones de receta (medicamento, indicaciones). Servicios adicionales: dos listas, servicios generales (inyección, vacunación, curación de heridas, análisis de sangre) y servicios de la especialidad del doctor, cada entrada candidata etiquetada "propuesta" (PRN-15), con cantidad, indicación clínica opcional y un resumen de la orden de servicios y de la orden de pago pendiente que emitirá el cierre, sin línea de costo de consulta.
2. UI-P09 Orden de pago pendiente: folio, artículos, cantidades, precios, total, vigencia, estado; versión impresa entregada en la consulta; solo nombres de artículos, sin texto clínico.
3. UI-K03 Venta desde una orden: búsqueda por folio o nombre del paciente; líneas copiadas de la orden; líneas opcionales de medicamentos que pueden retirarse a petición del paciente, mostradas como alternativa explícita mientras P-18 siga abierto; verificación de existencias; cobro; ticket. UI-K01 muestra la lista de órdenes pendientes. La venta a cliente ocasional sin orden sigue accesible (RN-16).
4. Estados: consulta fuera de la ventana clínica, sin VPN, identidad no confirmada, catálogo de la especialidad sin candidatos, servicio inactivo, resumen de orden sin nada que pagar, orden no encontrada, ya pagada, vencida o cancelada, existencias insuficientes.

## Estilo y notación

Bocetos de baja fidelidad en español, consistentes con `role-navigation-map.md`: sobrios, contenido operativo primero, etiquetas de texto para los estados. Vistas del doctor para computadora y tableta; vistas del cajero para computadora; la orden del paciente para móvil y computadora. Datos ficticios y el nombre provisional.

## Formato

Artefacto de Claude Design, o su exportación HTML/PNG en `design/consultation-workflow/` cuando se incorpore al repositorio; decisiones y preguntas registradas en la sección Resultado y después en los documentos propietarios.

## Restricciones

Confirmado: D-04 (consulta prepagada en línea), D-09 (VPN para funciones de consultorio), D-24 (ventana clínica, adendas), D-25 (este flujo); RN-14, RN-22, RN-29, RN-30, RN-31. Mostrar como propuestas: el catálogo PRN-15, el ciclo de vida PRN-16, las líneas opcionales de medicamentos. Pendientes: P-18, P-19, P-20. Las pantallas del cajero no contienen diagnóstico, tratamiento, hallazgos, indicaciones de la receta ni datos del historial médico; un revisor debe poder comprobarlo a simple vista. Sin reagendamiento y sin pagos de consultas en caja. Nada en el diseño implica implementación.

## Instrucciones para Claude Design

Adjuntar `docs/00-context.md`, `docs/03-business-rules.md` (matriz de permisos y catálogo PRN-15), `docs/04-view-design.md`, `specs/002-consultation-service-order.md` y este brief. Cuando el diseño se crea desde una sesión de Claude Code, Claude lee esos archivos directamente. Prompt:

```text
Diseña bocetos de baja fidelidad en español para el flujo de consulta de un sistema hospitalario académico (SPEC-002, decisión D-25). Lee los documentos adjuntos; distingue decisiones confirmadas de propuestas y pendientes, y conserva los identificadores UI.

Pantallas: (1) UI-D02 Consulta, para computadora y tableta, con un panel de identidad (nombre del paciente, edad, sexo, folio de la cita, especialidad, consultorio, hora, tipo de sangre, alergias y padecimientos activos, últimos peso y estatura) y una acción explícita de "identidad verificada" que desbloquea la captura clínica; después hallazgos, peso, estatura, diagnóstico, tratamiento, observaciones, renglones de receta (medicamento e indicaciones) y una sección para indicar servicios adicionales desde dos listas: servicios generales (inyección, vacunación, curación de heridas, análisis de sangre) y servicios de la especialidad del doctor tomados de la tabla PRN-15, cada candidato etiquetado "propuesta". Muestra el resumen de la orden de servicios y de la orden de pago pendiente que emitirá el cierre; el costo de la consulta nunca aparece porque se prepagó en línea. (2) UI-P09 Orden de pago pendiente, móvil y computadora: folio, artículos, cantidades, precios, total, vigencia, estado y versión impresa; solo nombres de artículos. (3) UI-K03 Venta para el cajero, computadora: parte de una orden pendiente por folio o nombre del paciente o desde cero para un cliente ocasional; líneas copiadas de la orden; líneas opcionales de medicamentos que pueden retirarse a petición del paciente, presentadas como alternativa porque P-18 está abierto; verificación de existencias; cobro; ticket. (4) UI-K01 Inicio cajero con la lista de órdenes pendientes.

Reglas duras: el cajero nunca ve diagnóstico, tratamiento, hallazgos, indicaciones de la receta ni historial médico; el costo de la consulta nunca se cobra en caja; recepción nunca ve contenido clínico; las pantallas del doctor requieren la VPN de la red del hospital y muestran un estado de acceso denegado sin contenido clínico cuando falta; no hay reagendamiento. Usa datos ficticios en español y un nombre provisional del hospital.

Incluye los estados vacíos y de error listados en el brief. Marca visiblemente como "propuesta" cada propuesta (entradas del catálogo, vigencia de 30 días de la orden, líneas opcionales de medicamentos). Entrega los bocetos, una lista breve de decisiones de diseño y una lista aparte de preguntas para el equipo. No elijas el stack de producción ni conectes nada real.
```

## Lista de aceptación

- [ ] UI-D02 muestra la verificación de identidad antes de la captura clínica y mantiene la receta y la orden de servicios como registros separados.
- [ ] Los servicios candidatos están etiquetados visiblemente como propuestas; los servicios generales son los ejemplos de la fuente.
- [ ] El resumen de la orden de pago nunca incluye el costo de la consulta.
- [ ] UI-K03 y UI-K01 muestran solo datos de venta; un revisor puede confirmar que no hay ningún campo clínico.
- [ ] Las líneas opcionales de medicamentos y la pregunta P-18 se representan como alternativa explícita.
- [ ] La venta a cliente ocasional sin orden sigue accesible.
- [ ] Las preguntas nuevas se listan aparte para el equipo.

## Resultado

Pendiente al 2026-10-17: no existe artefacto ni exportación. No se ha usado Claude Design para este brief.
