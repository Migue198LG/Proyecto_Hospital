# Brief: pantallas del flujo de consulta

Estado: borrador v0.2, 2026-10-18 (ampliado para D-26). Productor: Claude Design. Resultado: pendiente; no se ha producido ningún diseño.

## Propósito

Diseñar las pantallas del flujo de consulta decidido en D-25 y D-26 y especificado en SPEC-002: la interfaz de consulta del doctor (UI-D02) con verificación de identidad obligatoria, captura clínica, receta y servicios solicitados o registrados; la pantalla de realización del doctor (UI-D07); la orden de pago en el hospital del paciente (UI-P09) y su vista de servicios (UI-P11); la venta en caja a partir de una orden (UI-K03) con la lista en el inicio del cajero (UI-K01); y el catálogo, incidencias y revisión de servicios personalizados del administrador (UI-A07). Lectores: el equipo, para revisar el flujo antes de cualquier implementación. No es entregable de la primera entrega académica.

## Contenido

1. UI-D02 Consulta, cuatro zonas. Panel de identidad: nombre del paciente, edad, sexo, folio de la cita, especialidad, consultorio, hora, tipo de sangre, alergias y padecimientos activos, últimos peso y estatura, y una acción explícita de "identidad verificada" que desbloquea el resto. Captura clínica: hallazgos, mediciones, diagnóstico, tratamiento, observaciones, resultado de la consulta y renglones de receta (medicamento, indicaciones). Servicios: dos modos, "solicitar" (se realiza después, pago antes del servicio) y "registrar realizado" (realizado en el consultorio, cargo obligatorio), desde la lista general (inyección, vacunación, curación de heridas, análisis de sangre, `Servicio personalizado`) y la lista de la especialidad del doctor según el catálogo de `docs/03-business-rules.md`; cantidad, indicación clínica opcional y, para `Servicio personalizado`, descripción y motivo obligatorios con el precio mostrado como fijo y no editable. Resumen de cierre: la orden de servicios y la orden de pago en el hospital, con líneas obligatorias, líneas opcionales de medicamentos recetados (automáticas), servicios prepagados marcados y sin línea de costo de consulta.
2. UI-D07 Servicios de mis consultas: lista por consulta con estados de solicitud, pago y realización; marcar un servicio que el doctor realizó como en curso o realizado con inicio, término, ubicación y resultado; la corrección tras la realización se muestra como nota agregada con motivo.
3. UI-P09 Orden de pago en el hospital: folio, nombre e identificador del paciente, líneas obligatorias y opcionales, cantidades, precios, total, estado de pago, hora de emisión; versión impresa; solo nombres de artículos. UI-P11 Mis servicios: cada servicio con origen, estado y canal de pago, marca de prepagado, fecha y lugar, estado de realización.
4. UI-K03 Venta desde una orden: búsqueda por folio o nombre del paciente; líneas obligatorias bloqueadas, líneas opcionales de medicamentos retirables; servicios prepagados mostrados como pagados y no cobrables; aviso de verificación de receta cuando un servicio suministra un medicamento de receta; verificación de existencias; cobro; ticket. UI-K01 muestra la lista de órdenes sin pagar y las incidencias registradas al fin de la visita. La venta a cliente ocasional sin orden sigue accesible (RN-16).
5. UI-A07 Mantenimiento del catálogo (nombres, descripciones, activación, precios, disponibilidad en línea, relaciones con especialidades, banderas de programación y de pago previo, precio fijo del servicio personalizado) y revisión de incidencias de pago de servicios y descripciones personalizadas repetidas.
6. Estados: consulta fuera de la ventana clínica, sin VPN, identidad no confirmada, catálogo de la especialidad vacío, servicio inactivo, servicio personalizado sin descripción o motivo, orden no encontrada, ya pagada, vencida o cancelada, retiro de línea obligatoria rechazado, existencias insuficientes, receta requerida, incidencia de impago tras la realización, corrección tras la realización.

## Estilo y notación

Bocetos de baja fidelidad en español, consistentes con `role-navigation-map.md`: sobrios, contenido operativo primero, etiquetas de texto para los estados. Vistas del doctor para computadora y tableta; vistas del cajero y del administrador para computadora; la orden y los servicios del paciente para móvil y computadora. Datos ficticios y el nombre provisional.

## Formato

Artefacto de Claude Design, o su exportación HTML/PNG en `design/consultation-workflow/` cuando se incorpore al repositorio; decisiones y preguntas registradas en la sección Resultado y después en los documentos propietarios.

## Restricciones

Confirmado: D-04 (consulta prepagada en línea), D-09 (VPN para funciones de consultorio), D-24 (ventana clínica, adendas), D-25 y D-26 (este flujo); RN-14, RN-22, RN-29 a RN-39. Mostrar como propuestas: PRN-16 (vigencia de solicitudes sin realizar ni pagar), PRN-17 (empleado genérico como quien realiza), PRN-18 (retícula de programación). Pendientes: P-19, P-21, P-23 (precio del servicio personalizado: mostrar "precio fijo por definir", nunca un monto), P-24. Las pantallas del cajero y del administrador no contienen diagnóstico, tratamiento, hallazgos, indicaciones de dosis ni datos del historial médico; un revisor debe poder comprobarlo a simple vista. El doctor nunca cobra dinero. Sin reagendamiento y sin pagos de consultas en caja. Nada en el diseño implica implementación.

## Instrucciones para Claude Design

Adjuntar `docs/00-context.md`, `docs/03-business-rules.md` (ciclo de vida de servicios, matriz de permisos y catálogo), `docs/04-view-design.md`, `specs/002-consultation-service-order.md` y este brief. Cuando el diseño se crea desde una sesión de Claude Code, Claude lee esos archivos directamente. Prompt:

```text
Diseña bocetos de baja fidelidad en español para el flujo de consulta de un sistema hospitalario académico (SPEC-002, decisiones D-25 y D-26). Lee los documentos adjuntos; distingue decisiones confirmadas de propuestas y pendientes, y conserva los identificadores UI.

Pantallas: (1) UI-D02 Consulta, computadora y tableta: panel de identidad (nombre del paciente, edad, sexo, folio de la cita, especialidad, consultorio, hora, tipo de sangre, alergias y padecimientos activos, últimos peso y estatura) con una acción explícita de "identidad verificada" que desbloquea todo lo demás; después hallazgos, mediciones, diagnóstico, tratamiento, observaciones, resultado de la consulta, renglones de receta (medicamento, indicaciones) y una sección de servicios con dos acciones, "Solicitar servicio" (se realiza después, se paga antes del servicio) y "Registrar servicio realizado" (realizado en el consultorio, cargo obligatorio), eligiendo entre los servicios generales (inyección, vacunación, curación de heridas, análisis de sangre, Servicio personalizado) y los servicios de la especialidad del doctor listados en el catálogo; Servicio personalizado exige descripción y motivo y muestra un precio fijo que no se puede editar y está etiquetado "por definir". Muestra el resumen de cierre con la orden de servicios y la orden de pago en el hospital: líneas obligatorias de servicios, líneas opcionales de medicamentos recetados agregadas automáticamente, servicios prepagados marcados y sin costo de consulta. (2) UI-D07 Servicios de mis consultas: estados por servicio y la acción para marcar un servicio que el doctor realizó como en curso o realizado con inicio, término, ubicación y resultado; las correcciones tras la realización aparecen como notas agregadas con motivo. (3) UI-P09 Orden de pago en el hospital y UI-P11 Mis servicios para el paciente, móvil y computadora. (4) UI-K03 Venta y UI-K01 Inicio cajero para el cajero: parte de una orden o desde cero para un cliente ocasional; líneas obligatorias bloqueadas; líneas opcionales de medicamentos retirables; servicios prepagados no cobrables; aviso de verificación de receta cuando un servicio suministra un medicamento de receta; la lista de órdenes sin pagar y las incidencias registradas al fin de la visita. (5) UI-A07 para el administrador: campos de mantenimiento del catálogo y las listas de revisión.

Reglas duras: el cajero y el administrador nunca ven diagnóstico, tratamiento, hallazgos, indicaciones de dosis ni historial médico; el doctor nunca cobra dinero; el costo de la consulta nunca se cobra en caja; un servicio realizado nunca puede retirarse de la orden; recepción nunca ve contenido clínico; las pantallas del doctor requieren la VPN de la red del hospital y muestran un estado de acceso denegado sin contenido clínico cuando falta; no hay reagendamiento. Usa datos ficticios en español y un nombre provisional del hospital.

Incluye los estados vacíos y de error listados en el brief. Marca visiblemente como "propuesta" cada propuesta (vigencia de la orden, el empleado que realiza, la retícula de programación) y cada monto abierto como "por definir". Entrega los bocetos, una lista breve de decisiones de diseño y una lista aparte de preguntas para el equipo. No elijas el stack de producción ni conectes nada real.
```

## Lista de aceptación

- [ ] UI-D02 bloquea la captura clínica hasta verificar la identidad y mantiene la receta y la orden de servicios como registros separados.
- [ ] Los dos modos de servicio son distintos, y un servicio registrado como realizado aparece como línea obligatoria.
- [ ] `Servicio personalizado` exige descripción y motivo y muestra un precio fijo no editable marcado "por definir".
- [ ] El resumen de la orden de pago nunca incluye el costo de la consulta y marca los servicios prepagados.
- [ ] UI-K03, UI-K01 y UI-A07 muestran solo datos de venta y catálogo; un revisor puede confirmar que no hay ningún campo clínico.
- [ ] La venta a cliente ocasional sin orden sigue accesible; la incidencia de impago tras la realización está representada.
- [ ] Las propuestas y los montos abiertos están etiquetados; las preguntas nuevas se listan aparte para el equipo.

## Resultado

Pendiente al 2026-10-18: no existe artefacto ni exportación. No se ha usado Claude Design para este brief.
