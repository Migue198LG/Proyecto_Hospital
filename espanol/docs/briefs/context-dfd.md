# Brief: diagramas de contexto y de flujo de datos (niveles 0, 1 y 2)

Estado: borrador v0.1, 2026-10-17, escrito después de los diagramas para registrar su especificación. Productor: script del repositorio (`scripts/export_diagrams.py` sobre los bloques DOT de `../diagrams/context-dfd.md`). Resultado: renderizado el 2026-10-17, ver abajo.

## Propósito

Entregable de la primera evaluación "tres diagramas de contexto, niveles 0, 1 y 2" (S2, 30%). Lectores: la profesora y el equipo. El renderizado en español va al PDF de entrega; el renderizado en inglés acompaña a la documentación en inglés.

## Contenido

Nivel 0: un proceso (todo el sistema) y las entidades externas paciente, doctor, recepcionista, cajero, administrador, servicio de pago en línea y cliente sin registro. Nivel 1: procesos 1.0–7.0 y almacenes de datos D1–D11. Nivel 2: descomposición de 3.0 (agendamiento y prepago en línea) en 3.1–3.6. Cada flujo lleva como etiqueta los datos que transporta. El documento fuente contiene la tabla de balanceo entre niveles y la correspondencia de los almacenes con las 38 tablas del diccionario. Según D-25, el proceso de consulta escribe la orden de servicios en el almacén clínico y la orden de pago pendiente en el almacén de ventas y hacia el paciente, lee el catálogo de servicios, y el proceso de ventas lee la orden solo con datos de venta. Los flujos que dependen de D-24 o de preguntas pendientes lo indican en su etiqueta.

## Estilo y notación

Yourdon-DeMarco: círculos para procesos, rectángulos para entidades externas, dos líneas paralelas para almacenes de datos, flechas etiquetadas para flujos. Disposición de izquierda a derecha en los niveles 1 y 2, con las entidades externas a la izquierda y los almacenes a la derecha. Helvetica, texto de nodos de 11 pt, etiquetas de flujo de 9 pt. El texto de las etiquetas sigue el idioma del documento; los números de procesos y almacenes son idénticos en ambos idiomas.

## Formato

Fuentes: bloques `dot` cuya primera línea es `// export: <slug> xd`, con los slugs `dfd-level-0`, `dfd-level-1` y `dfd-level-2-scheduling`. Salidas: `exports/<lang>/diagrams/<slug>.svg` y `.png` a 144 ppp, con hashes SHA-256 en `exports/<lang>/MANIFEST.txt`. Regenerar con `python3 scripts/export_diagrams.py` y `--lang es`; nunca editar las exportaciones a mano.

## Restricciones

El cajero nunca toca los almacenes de referencias de pago ni de reembolsos (D-04, RN-22). El servicio de pago en línea es una entidad externa; un simulador se etiqueta solo si P-01 lo selecciona (IQ-03 en `../09-roadmap.md`). Si el diagrama de contexto cuenta como nivel 0 se confirma con la profesora (IQ-01). En el nivel 2 no aparece ninguna entidad externa ausente en el nivel 1. Nada en los diagramas implica comportamiento implementado.

## Instrucciones para Claude Design

No aplica: los diagramas se generan desde las fuentes DOT para que se mantengan consistentes con el modelo y entre sí. Si alguna vez se pide una versión redibujada o hecha a mano, entregar al diseñador los tres PNG, la tabla de convenciones de `../diagrams/context-dfd.md` y este brief, y exigir los mismos símbolos, numeración, etiquetas y balanceo.

## Lista de aceptación

- [x] Tres niveles renderizados en ambos idiomas; cada PNG abierto e inspeccionado por recortes y legibilidad.
- [x] Los símbolos siguen la notación anterior y cada flujo está etiquetado.
- [x] Cada flujo del nivel 1 que toca 3.0 reaparece en el nivel 2 (tabla de balanceo).
- [x] Cada tabla del diccionario corresponde exactamente a un almacén.
- [ ] Legible al 100% dentro del PDF de entrega en español (se comprueba cuando exista el PDF).

## Resultado

2026-10-17, renderizado de nuevo el mismo día con los flujos de D-25: renderizado con Graphviz `dot` mediante `scripts/export_diagrams.py`; salidas en `exports/en/diagrams/` y `exports/es/diagrams/`; inspeccionado por el autor, revisión del equipo pendiente. No se usó Claude Design.
