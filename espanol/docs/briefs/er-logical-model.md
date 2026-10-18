# Brief: diagrama entidad-relación lógico

Estado: borrador v0.1, 2026-10-17, escrito después de los diagramas para registrar su especificación. Productor: scripts del repositorio (`scripts/er_panels.py` genera los paneles Mermaid de `../07-data-model.md` a partir del diccionario de datos; `scripts/export_diagrams.py` los renderiza). Resultado: renderizado el 2026-10-17, ver abajo.

## Propósito

Entregable de la primera evaluación "diagrama entidad-relación con PK, FK, cardinalidad, atributos multivaluados y compuestos" (S2, 30%). Lectores: la profesora y el equipo. El renderizado en español va al PDF de entrega junto con la correspondencia de atributos y el libro del diccionario de datos.

## Contenido

Las 38 tablas del diccionario de datos y sus 86 relaciones por llave foránea, dibujadas como una vista general (solo entidades y relaciones, sin etiquetas) y cuatro paneles con atributos: agendamiento y pagos; personas y clínico; catálogos y bitácoras; órdenes de servicios, órdenes de pago y ventas (la cadena de D-25). Cada panel muestra atributos tipados marcados PK, FK o UK y cada relación con la etiqueta de su columna; cada relación se dibuja exactamente en un panel. Los atributos compuestos y multivaluados no tienen símbolo en pata de gallo, por lo que la sección 4 de `../07-data-model.md` los mapea a columnas y tablas hijas, y las notas de normalización siguen en la sección 5.

## Estilo y notación

Cardinalidad y opcionalidad en pata de gallo (`||--o{`, `||--||`, etcétera) en Mermaid `erDiagram`, tema neutro de `scripts/mermaid-config.json`, sin escalado a ancho máximo. Los nombres de tablas y columnas permanecen en inglés en ambos idiomas; solo se traduce la prosa que los rodea.

## Formato

Fuentes: bloques `mermaid` entre `<!-- er-panels:start -->` y `<!-- er-panels:end -->` en el documento del modelo y su espejo, primera línea `%% export: <slug> xd`, slugs `er-logical-overview`, `er-logical-scheduling-payments`, `er-logical-people-clinical`, `er-logical-catalogs-audit` y `er-logical-orders-sales`. Salidas: `exports/<lang>/diagrams/<slug>.svg` y `.png` a escala 2, hashes en `exports/<lang>/MANIFEST.txt`. Después de cualquier cambio en el diccionario ejecutar `python3 scripts/er_panels.py` y luego `python3 scripts/export_diagrams.py` para ambos idiomas; nunca editar entre los marcadores ni en `exports/`.

## Restricciones

El diagrama sigue al diccionario y no al revés: un cambio empieza en las tablas del diccionario. Las tablas que existen solo por una propuesta están marcadas en el inventario de entidades (columna Base) y el texto que las rodea las etiqueta como propuestas; el diagrama en sí no las distingue. Las tablas clínicas sensibles aparecen con sus columnas porque la rúbrica pide atributos; no hay datos reales involucrados. Nada en el diagrama implica que el esquema exista en SQL Server.

## Instrucciones para Claude Design

No aplica: los paneles se generan para que cada llave foránea se dibuje de forma comprobable una sola vez. Si alguna vez se pide una versión redibujada (por ejemplo, notación de Chen con elipses para atributos compuestos y multivaluados), entregar al diseñador los cinco PNG, las secciones 2 y 4 de `../07-data-model.md` y este brief, y exigir las mismas entidades, llaves y cardinalidades.

## Lista de aceptación

- [x] Vista general más cuatro paneles renderizados en ambos idiomas; cada PNG abierto e inspeccionado.
- [x] `er_panels.py --check` pasa: 86 relaciones dibujadas una vez (28 + 22 + 14 + 22).
- [x] Marcas PK, FK y UK presentes en cada panel; cardinalidad y opcionalidad en cada relación.
- [x] Atributos compuestos y multivaluados mapeados en la sección 4 del documento del modelo.
- [ ] Legible al 100% dentro del PDF de entrega en español (se comprueba cuando exista el PDF).

## Resultado

2026-10-17, renderizados de nuevo el mismo día tras agregar las tablas de D-25: paneles generados por `scripts/er_panels.py` y renderizados con `@mermaid-js/mermaid-cli@11.17.0` mediante `scripts/export_diagrams.py`; salidas en `exports/en/diagrams/` y `exports/es/diagrams/`; inspeccionado por el autor, revisión del equipo pendiente. No se usó Claude Design.
