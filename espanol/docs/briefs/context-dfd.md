# Brief: diagramas de contexto y de flujo de datos (niveles 0, 1 y 2)

Estado: borrador v0.2, 2026-10-18. Productor actual: script del repositorio (`scripts/export_diagrams.py` sobre los bloques DOT de `../diagrams/context-dfd.md`), cuya salida PNG es una referencia académica temporal. Productor del entregable visual final: Claude Design, pendiente. Resultado: referencias PNG renderizadas el 2026-10-18; borradores SVG eliminados el mismo día; no existe ningún artefacto de Claude Design.

## Propósito

Entregable de la primera evaluación "tres diagramas de contexto, niveles 0, 1 y 2" (S2, 30%). Lectores: la profesora y el equipo. El renderizado en español va al PDF de entrega; el renderizado en inglés acompaña a la documentación en inglés. Las fuentes DOT de `../diagrams/context-dfd.md` son la definición autoritativa de procesos, almacenes, entidades y flujos; un rediseño cambia la imagen, nunca los hechos.

## Contenido requerido

Nivel 0: un proceso (todo el sistema) y las entidades externas paciente, doctor, recepcionista, cajero, administrador, servicio de pago en línea (proveedor o simulador etiquetado, P-01), cliente ocasional y quien realiza el servicio (un empleado cuyo rol está abierto, P-21; no un sexto rol de la aplicación). Nivel 1: procesos 1.0 a 8.0 (acceso, catálogos y jornadas, agendamiento y servicios con prepago en línea, cancelaciones y reembolsos, consultas y recetas, ventas en caja, bitácoras, realización de servicios) y almacenes D1 a D12. Nivel 2: descomposición de 3.0 en 3.1 a 3.7, incluida 3.7 reserva de solo servicios. Cada flujo lleva como etiqueta los datos que transporta, exactamente como dicen las etiquetas DOT. El documento fuente contiene la tabla de balanceo entre niveles y la correspondencia de los almacenes con las 43 tablas del diccionario; los flujos que dependen de D-24, D-25, D-26 o de preguntas pendientes lo indican en su etiqueta.

## Documentos fuente

`../diagrams/context-dfd.md` (bloques DOT, convenciones, tabla de balanceo, correspondencia almacén-tabla), `../07-data-model.md` (tablas detrás de cada almacén), `../03-business-rules.md` (ciclo de vida de servicios), `../00-context.md` (D-24 a D-26) y `../09-roadmap.md` (IQ-01 sobre la numeración de niveles).

## Notación y relaciones

Yourdon-DeMarco: círculos para procesos, rectángulos para entidades externas, dos líneas paralelas para almacenes de datos, flechas etiquetadas para flujos. Cada flujo del nivel 1 que toca 3.0 reaparece en el nivel 2 (tabla de balanceo); el nivel 2 no introduce ninguna entidad externa ausente en el nivel 1. La numeración es idéntica en ambos idiomas; solo se traduce el texto de las etiquetas.

## Idioma y restricciones de disposición

Una versión por idioma: inglés para la documentación, español para el PDF de entrega. Lectura de izquierda a derecha: entidades externas a la izquierda, procesos en medio, almacenes a la derecha en los niveles 1 y 2; el proceso del nivel 0 centrado con las entidades alrededor. Texto legible al 100% en una página tamaño carta; ninguna etiqueta de flujo cruza otra; el cajero no tiene flujos hacia los almacenes de líneas de captura, eventos del proveedor ni reembolsos (D-04); quien realiza el servicio se conecta solo con 8.0. Mantener visibles los números de procesos y almacenes y las marcas D-24/D-25/D-26 en las etiquetas.

## Renderizados actuales y defectos conocidos

`exports/<lang>/diagrams/dfd-level-0.png`, `dfd-level-1.png` y `dfd-level-2-scheduling.png`, renderizados con Graphviz a 144 ppp, solo PNG (los borradores SVG se eliminaron el 2026-10-18 y el exportador ya no los produce). Siguen siendo referencias temporales hasta que exista un reemplazo revisado de Claude Design y no deben borrarse antes. Defectos conocidos para el rediseño: el nivel 1 es alto y denso, con muchos flujos curvos largos que se cruzan entre almacenes; algunas etiquetas quedan cerca de flujos que no les pertenecen; la disposición del nivel 2 coloca 3.7 lejos de 3.3.

## Instrucciones para Claude Design

Adjuntar `docs/diagrams/context-dfd.md`, este brief y los tres PNG actuales como referencia. Prompt: redibuja los tres diagramas de flujo de datos en notación Yourdon-DeMarco con exactamente los procesos, almacenes, entidades externas, flujos y etiquetas de las fuentes DOT, en el idioma solicitado, dispuestos de izquierda a derecha sin etiquetas cruzadas, legibles en tamaño carta; no agregues, quites ni renombres ningún elemento; marca D-24, D-25, D-26, P-01 y P-21 en las etiquetas como lo hacen las fuentes; entrega una imagen por nivel y una lista de cualquier inconsistencia encontrada en las fuentes.

## Lista de aceptación

- [x] Tres niveles renderizados en ambos idiomas a partir de las fuentes actuales; cada PNG abierto e inspeccionado por recortes y legibilidad (2026-10-18).
- [x] Los símbolos siguen la notación anterior y cada flujo está etiquetado.
- [x] Cada flujo del nivel 1 que toca 3.0 reaparece en el nivel 2 (tabla de balanceo).
- [x] Cada tabla del diccionario corresponde exactamente a un almacén.
- [ ] Reemplazo de Claude Design producido, comparado elemento por elemento con las fuentes DOT y revisado por el equipo.
- [ ] Legible al 100% dentro del PDF de entrega en español (se comprueba cuando exista el PDF).

## Resultado

2026-10-18: referencias PNG renderizadas con Graphviz `dot` mediante `scripts/export_diagrams.py` en `exports/en/diagrams/` y `exports/es/diagrams/`; inspeccionadas por el autor; revisión del equipo pendiente. Borradores SVG eliminados. No se usó Claude Design; el rediseño está pendiente.
