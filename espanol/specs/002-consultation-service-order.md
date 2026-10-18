# SPEC-002 — Consulta con orden de servicios y orden de pago pendiente

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-10-17. Documenta el flujo instruido por el propietario del proyecto (D-25); nada de esto está implementado ni bocetado todavía.

## Necesidad y alcance

Durante una cita programada y pagada, el doctor asignado debe verificar la identidad del paciente, registrar la visita, emitir la receta e indicar los servicios adicionales que correspondan, de modo que el paciente salga con una receta y una orden de pago pendiente que el cajero pueda cobrar sin ver contenido clínico. Los resultados observables son una consulta cerrada (cita Atendida, RF-16), una receta, una orden de servicios, una orden de pago pendiente y, después, una venta finalizada con su ticket.

En alcance: la interfaz de consulta (UI-D02), los catálogos de servicios que ve el doctor, la creación de la orden de servicios y de la orden de pago pendiente, la vista de la orden para el paciente (UI-P09) y el cobro en caja a partir de la orden (UI-K03). Fuera de alcance: agendamiento y prepago (SPEC-001), reembolsos en línea, la realización de los servicios, la reposición de existencias y las incidencias de venta posteriores al cobro.

## Referencias

- Fuente: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 3–5 (funciones del doctor, campos de la receta, servicios adicionales, farmacia, ticket de venta).
- Requerimientos: RF-11, RF-12, RF-13, RF-14, RF-16, RF-19; RNF-03, RNF-04, RNF-08.
- Reglas: RN-14, RN-16, RN-17, RN-18, RN-21, RN-22, RN-29, RN-30, RN-31; propuestas PRN-03, PRN-11, PRN-14, PRN-15, PRN-16, usadas como propuestas etiquetadas.
- Decisiones: D-04, D-09, D-24, D-25; pendientes: P-06, P-08, P-12, P-18, P-19, P-20.
- Pantallas: UI-D02, UI-D03, UI-D04, UI-P09, UI-K01, UI-K03, UI-K04; brief `docs/briefs/consultation-workflow.md` (diseño pendiente).
- Datos: `consultation`, `prescription`, `prescription_item`, `service`, `specialty_service`, `service_order`, `service_order_item`, `payment_order`, `payment_order_item`, `sale`, `sale_line` en `docs/07-data-model.md`.

## Actores, permisos y datos

- **Doctor asignado, conectado a la VPN de la red del hospital (D-09):** abre la consulta dentro de la ventana de acceso clínico (D-24), registra hallazgos, diagnóstico, tratamiento y observaciones, emite la receta e indica servicios. Solo el doctor de la cita; ningún otro doctor ve el registro.
- **Sistema:** al cierre, emite la orden de servicios y la orden de pago pendiente con precios congelados y folio, y escribe las entradas de bitácora (RN-17).
- **Paciente:** recibe la receta y la orden de pago pendiente, impresas en la consulta y visibles en UI-P09, y paga medicamentos y servicios en caja si decide comprarlos (P-18).
- **Cajero, conectado a la VPN:** localiza la orden por folio o nombre del paciente; ve folio, nombre e identificador del paciente, artículos, cantidades, precios, total y estado; cobra y emite el ticket. Nunca ve diagnóstico, tratamiento, hallazgos, indicaciones de la receta ni el historial médico (RN-31). Nunca cobra el costo de la consulta (RN-22).
- **Recepcionista:** sin contenido clínico (RN-14); puede cancelar una orden pendiente con motivo (PRN-16, P-19).
- **Datos que no se exponen:** texto clínico al cajero o en la orden que ve el paciente; datos de tarjeta o del proveedor de pagos en cualquier punto de este flujo.

## Comportamiento

Precondiciones: cita en estado 2 (pagada), doctor asignado autenticado mediante la VPN, instante actual dentro de la ventana clínica.

1. El doctor abre la consulta. La interfaz muestra el panel de identidad: nombre del paciente, fecha de nacimiento y edad, sexo, folio de la cita, especialidad, consultorio, hora programada, tipo de sangre, alergias y padecimientos activos, y los últimos peso y estatura (RF-11; UI-D02). El doctor confirma la identidad antes de capturar datos.
2. El doctor registra hallazgos, peso, estatura, diagnóstico, tratamiento y observaciones. Diagnóstico y tratamiento son obligatorios para cerrar (RF-11).
3. El doctor emite la receta: medicamentos, como texto libre con enlace opcional al catálogo, e indicaciones médicas por renglón (RF-12). La receta es inmutable una vez emitida (PRN-14).
4. El doctor indica servicios adicionales desde dos listas: servicios generales y servicios vinculados a la especialidad del doctor (PRN-15; cada entrada candidata etiquetada como propuesta). Cada indicación se convierte en un renglón de la orden de servicios con cantidad y una indicación clínica opcional que permanece en el registro clínico.
5. El doctor cierra la consulta. El sistema pasa la cita a Atendida (RF-16), emite la orden de servicios y emite una orden de pago pendiente: una línea por servicio indicado y una línea por medicamento recetado que exista en el catálogo, con el precio de catálogo congelado, el folio, el nombre del paciente y el total. Las líneas de medicamentos se marcan opcionales hasta que se decida P-18 (PRN-16). El costo de la consulta nunca es una línea (RN-22). Si no hay nada que pagar, no se emite orden de pago.
6. El paciente recibe la receta y la orden de pago impresas; UI-P09 muestra la misma orden con su estado.
7. En caja, la venta parte de la orden: las líneas se copian como líneas de venta; las líneas opcionales de medicamentos pueden retirarse a petición del paciente; las cantidades se verifican contra existencias (PRN-03); el cajero cobra y finaliza la venta, lo que emite el ticket, descuenta existencias y marca la orden como pagada (RF-14; aplican las reglas de borrador y finalización de D-24).
8. Casos alternativos: orden no encontrada o ya pagada (se rechaza con su estado); orden vencida o cancelada (se rechaza; una orden nueva requiere una consulta nueva, P-19); servicio inactivo al cobrar (línea rechazada y reportada a recepción); precio cambiado desde la emisión (se conserva el precio de la orden, PRN-16); cliente ocasional sin orden (venta ordinaria, RN-16); sin VPN (acceso denegado sin contenido clínico, RNF-03).

## Criterios de aceptación

- CA-01: Dada una cita pagada dentro de la ventana clínica y el doctor asignado conectado mediante la VPN, cuando se abre la consulta, entonces el panel de identidad muestra el nombre del paciente y los datos de la cita y del historial médico antes de aceptar cualquier captura clínica.
- CA-02: Dado un doctor que no es el de la cita, o una solicitud sin acceso por VPN, cuando se solicita la consulta, entonces el servidor la rechaza y no devuelve contenido clínico.
- CA-03: Dada una consulta con dos servicios indicados y una receta con un medicamento del catálogo, cuando el doctor la cierra, entonces la cita queda Atendida, existe una orden de servicios con dos renglones y existe una orden de pago pendiente con tres líneas, folio, precios congelados, total y sin costo de consulta.
- CA-04: Dada una orden de pago pendiente, cuando el cajero la abre, entonces la respuesta contiene folio, nombre e identificador del paciente, artículos, cantidades, precios, total y estado, y no contiene diagnóstico, tratamiento, hallazgos, indicaciones de la receta ni campos del historial médico.
- CA-05: Dada una orden de pago pendiente con una línea opcional de medicamento, cuando el cajero retira esa línea a petición del paciente y finaliza la venta, entonces el ticket y el descuento de existencias reflejan las líneas restantes y la orden queda marcada como pagada.
- CA-06: Dada una orden ya pagada, vencida o cancelada, cuando el cajero intenta cobrarla, entonces la venta se rechaza con el estado de la orden y las existencias no cambian.
- CA-07: Dado un cliente ocasional sin orden, cuando el cajero vende un servicio general o un medicamento, entonces la venta se completa como en RF-14 sin exigir una orden.
- CA-08: Dada recepción, cuando solicita una orden de pago pendiente o una orden de servicios, entonces recibe a lo sumo el folio y el estado de la orden, nunca la indicación clínica de las líneas.

## Plan técnico y tareas

Pendiente hasta que el stack sea una decisión registrada. Elementos conocidos: un procedimiento almacenado para el cierre de la consulta que emite ambas órdenes en una sola transacción con la inserción en bitácora; una consulta de órdenes para el cajero mediante una vista que excluye toda columna clínica; y el procedimiento de finalización de venta extendido para marcar la orden como pagada.

## Verificación y resultado

No verificada: no existe boceto, simulación ni implementación. Diseño pendiente en `docs/briefs/consultation-workflow.md`. Pendientes antes de implementar: P-18, P-19, P-20; P-06 para atención interrumpida; P-08 para requisitos de receta en ventas de medicamentos.
