# Brief: diagrama entidad-relación lógico

Estado: borrador v0.2, 2026-10-18. Productor actual: scripts del repositorio (`scripts/er_panels.py` genera los paneles Mermaid de `../07-data-model.md` a partir del diccionario de datos; `scripts/export_diagrams.py` renderiza referencias PNG). Productor del entregable visual final: Claude Design, pendiente. Resultado: referencias PNG renderizadas el 2026-10-18; borradores SVG eliminados el mismo día; no existe ningún artefacto de Claude Design.

## Propósito

Entregable de la primera evaluación "diagrama entidad-relación con PK, FK, cardinalidad, atributos multivaluados y compuestos" (S2, 30%). Lectores: la profesora y el equipo. El renderizado en español va al PDF de entrega junto con la correspondencia de atributos y el libro del diccionario de datos. El diccionario de `../07-data-model.md` es la definición autoritativa de entidades, atributos, llaves y relaciones; los paneles generados demuestran que cada llave foránea se dibuja una vez (línea de cobertura en la sección 3 de ese documento); un rediseño cambia la imagen, nunca los hechos.

## Contenido requerido

Las 43 tablas del diccionario de datos y todas sus relaciones por llave foránea, dibujadas como una vista general (solo entidades y relaciones, sin etiquetas) y cinco paneles con atributos: agendamiento y pagos en línea; personas y registros clínicos; catálogos y bitácoras; solicitudes de servicios y realización (la cadena de D-26); órdenes de pago y ventas (la cadena de D-25). Cada panel muestra atributos tipados marcados PK, FK o UK y cada relación con su columna de llave foránea como etiqueta; cada relación se dibuja exactamente en un panel, donde la tabla hija muestra sus atributos, y las tablas padre repetidas como contexto no muestran atributos. Los atributos compuestos y multivaluados no tienen símbolo en pata de gallo, por lo que la sección 4 del documento del modelo los mapea a columnas y tablas hijas; las notas de normalización siguen en la sección 5.

## Documentos fuente

`../07-data-model.md` (secciones 2 a 5 y el diccionario de datos; los bloques Mermaid entre los marcadores `er-panels` listan cada entidad y relación de cada panel), `scripts/er_panels.py` (asignación de paneles) y `../03-business-rules.md` (ciclo de vida de servicios detrás del panel de realización).

## Notación y relaciones

Cardinalidad y opcionalidad en pata de gallo (`||` exactamente uno, `|o` cero o uno, `o{` cero o más, `|{` uno o más), como en las fuentes Mermaid `erDiagram`. Los nombres de tablas y columnas permanecen en inglés en ambos idiomas; solo se traduce la prosa que los rodea. Las etiquetas de relación son los nombres de columna de llave foránea.

## Idioma y restricciones de disposición

Un renderizado por idioma de los mismos paneles; identificadores idénticos en ambos. Cada panel debe caber en una página carta horizontal con tamaño legible; ninguna etiqueta de relación se encima con otra ni con una caja de tabla; las tablas padre mostradas como contexto quedan cerca de sus hijas; la cadena de ventas se lee de orden de pago a venta, a línea de venta y a movimiento de existencias; la cadena de realización se lee de orden de servicios a solicitud de servicio, a bitácora e incidencia.

## Renderizados actuales y defectos conocidos

`exports/<lang>/diagrams/er-logical-overview.png`, `er-logical-scheduling-payments.png`, `er-logical-people-clinical.png`, `er-logical-catalogs-audit.png`, `er-logical-service-fulfillment.png` y `er-logical-orders-sales.png`, renderizados con la mermaid-cli fijada a escala 2, solo PNG (borradores SVG eliminados el 2026-10-18; el exportador ya no los produce). Siguen siendo referencias temporales hasta que exista un reemplazo revisado de Claude Design y no deben borrarse antes. Defectos conocidos para el rediseño: en el panel de catálogos y bitácoras las etiquetas `actor_account_id` y `specialty_id` se enciman junto a `consultation_history_log` (no se reparó a propósito); en el mismo panel las etiquetas `user_account_id` y `actor_account_id` de `account_event_log` se enciman junto a `user_account`; en el panel de agendamiento y pagos las etiquetas `booked_by_account_id` y `canceled_by_account_id` se enciman junto a `appointment`; en el panel de órdenes y ventas una etiqueta `medication_id` queda parcialmente oculta detrás de `payment_order_item`; la vista general es muy ancha y solo legible con acercamiento; los paneles anchos se vuelven pequeños al imprimir.

## Instrucciones para Claude Design

Adjuntar `docs/07-data-model.md`, este brief y los PNG actuales como referencia. Prompt: redibuja la vista general y los cinco paneles en notación pata de gallo con exactamente las entidades, atributos, marcas de llave, relaciones, cardinalidades y etiquetas de las fuentes Mermaid, en páginas horizontales legibles en tamaño carta, sin etiquetas encimadas; no agregues, quites ni renombres ningún elemento; conserva los identificadores en inglés; entrega una imagen por panel y la vista general, y una lista de cualquier inconsistencia encontrada en las fuentes.

## Lista de aceptación

- [x] Vista general más cinco paneles renderizados en ambos idiomas a partir del diccionario actual; cada PNG abierto e inspeccionado (2026-10-18).
- [x] `er_panels.py --check` pasa: cada llave foránea dibujada una vez; la línea de cobertura de la sección 3 del documento del modelo da los conteos.
- [x] Marcas PK, FK y UK presentes en cada panel; cardinalidad y opcionalidad en cada relación.
- [x] Atributos compuestos y multivaluados mapeados en la sección 4 del documento del modelo.
- [ ] Reemplazo de Claude Design producido, comparado entidad por entidad con las fuentes Mermaid y revisado por el equipo.
- [ ] Legible al 100% dentro del PDF de entrega en español (se comprueba cuando exista el PDF).

## Resultado

2026-10-18: paneles regenerados por `scripts/er_panels.py` tras agregar las tablas de D-26 y renderizados con `@mermaid-js/mermaid-cli@11.17.0` mediante `scripts/export_diagrams.py`; referencias PNG en `exports/en/diagrams/` y `exports/es/diagrams/`; inspeccionadas por el autor, revisión del equipo pendiente. Borradores SVG eliminados. No se usó Claude Design; el rediseño está pendiente.
