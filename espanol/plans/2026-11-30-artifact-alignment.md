# Alineación con los artifacts para la segunda evaluación (2026-11-30)

Estado: en curso, 2026-11-30. Según D-86, los seis canvases consolidados por rol ("Acceso al sistema", "Paciente", "Médico", "Recepción", "Caja" y "Administración", enlazados en [el mapa de vistas](../docs/04-view-design.md)) son la fuente de lo que construye la segunda evaluación. Este plan lista cada diferencia entre esos canvases y los documentos, lo que construyen la base de datos y la aplicación (la versión del canvas) y qué documentos deben conciliarse después si da tiempo. Mientras tanto, esta lista prevalece sobre las entradas afectadas para la segunda evaluación. El inventario completo por canvas se está agregando; los puntos de abajo ya los confirmó la auditoría del 2026-11-30.

## Diferencias ya confirmadas

| ID | Canvas y pantalla | Canvas | Documentos | Lo que se construye | Documentos por conciliar |
| --- | --- | --- | --- | --- | --- |
| AL-01 | Paciente, Médico, Recepción (P05, D02, R08) | El sistema marca la consulta como "No acudió" automáticamente al pasar la tolerancia | D-43: recepción registra la inasistencia de la consulta; nunca se infiere | El comportamiento del canvas, si se construye: inasistencia automática de consultas | D-43, RN-63, UI-R08 |
| AL-02 | Médico (D02), Recepción (R05), Administración (A09) | Administración valida el reembolso de la consulta incompleta | D-79: la elección del paciente crea el reembolso del 100% sin revisión | No es parte del flujo de la cita; se registra para conciliar | D-79, RN-59 |
| AL-03 | Caja (K03), Administración (A07, A08, A01) | Servicios realizados y cobrados después, "Cargo obligatorio", incidencias de servicios sin pagar | D-83: los servicios se pagan antes de realizarse | No es parte del flujo de la cita; se registra para conciliar | D-83, RN-32, RN-50, `07-data-model.md` |
| AL-04 | Médico (D05, D02) | Cita números de decisión propios, a partir de los siguientes números libres del repositorio, para sus propias reglas | En el repositorio, D-85 es el stack y D-86 es esta regla de alineación | Las reglas del canvas se listan aquí como locales del canvas; sus números no son decisiones del repositorio | Renumerar cuando se edite de nuevo el canvas |
| AL-05 | Acceso al sistema (C02) | Un solo campo "Nombre completo"; sin campo de género | Tres columnas de nombre; género con cuatro valores (D-63, D-68) | Se registra; el flujo de la cita usa los registros de pacientes existentes | D-63, D-68, UI-C02 |
| AL-06 | Paciente (P04) | Plazo de pago de 8 horas, folio `CIT-AAAA-NNNNNN`, línea de captura de 20 dígitos | SPEC-001 deja ambos formatos sin definir | Los formatos del canvas | SPEC-001, `07-data-model.md` §7 |
