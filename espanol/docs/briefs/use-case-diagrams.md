# Brief: Diagramas de casos de uso

Estado: v1.0, 2026-12-01. Productor: Claude Code dibujó el XML de draw.io directamente (excepción del propietario del 2026-11-22; Claude Design es opcional para estos diagramas). Resultado: producido.

## Propósito

Elemento «Diagrama de casos de uso» de la rúbrica de la segunda evaluación (10%): qué hace cada actor en el sistema, por rol. Lo ven la profesora y el equipo en la presentación.

## Contenido

Exactamente lo de [`../diagrams/use-cases.md`](../diagrams/use-cases.md): los actores, los casos de uso CU-01 a CU-65 con su pantalla del canvas y las relaciones «include», «extend» y de generalización. Un solo diagrama con todo el sistema. Se deja fuera lo que las decisiones retiraron: anulaciones e incidencias de venta, sección de revisión del administrador, servicio personalizado y ausencias de médicos (D-119; D-123; D-132).

## Estilo y notación

UML 2, la notación por omisión de la tarea 1, porque no se encontró la notación del libro de la profesora en el repositorio. Actores como monigotes, casos de uso como óvalos dentro del límite del sistema, «include» y «extend» como flechas punteadas con su estereotipo y la condición del «extend» entre corchetes, generalización con punta triangular hueca. Etiquetas en español; cada elemento lleva su identificador o número.

## Formato

XML de draw.io sin comprimir, un solo archivo de una página:

- `espanol/diagramas/casos-de-uso-es/casos-de-uso-completo-es.xml`

El repositorio nunca exporta ni guarda imágenes de estos diagramas.

## Restricciones

Solo decisiones confirmadas (D-01–D-09, D-24–D-133); lo que todavía no tiene ruta o procedimiento se marca «(pendiente de definir)». Recepción nunca cobra ni ve contenido clínico; caja no cobra consultas; el administrador no valida nada; las funciones del personal solo desde la red del hospital.

## Instrucciones para Claude Design

No se usaron. Si el propietario decide encargarlos, se adjunta `../diagrams/use-cases.md` con este prompt:

```text
Dibuja en español los diagramas de casos de uso en notación UML 2 exactamente con las tablas adjuntas: mismos nombres, identificadores y relaciones. No agregues, quites, renombres ni reinterpretes elementos.
```

## Lista de aceptación

- [x] Cada elemento dibujado está en las tablas con el mismo nombre, y al revés.
- [x] Los archivos son XML sin comprimir y abren en app.diagrams.net.
- [x] No hay elementos retirados por D-83, D-119, D-123 o D-132.

## Resultado

2026-12-01: Claude Code generó los XML de draw.io desde las tablas (no se usó Claude Design) y los revisó en el visor de draw.io sin guardar imágenes. Archivos en `espanol/diagramas/casos-de-uso-es/`. Sustituyen los de la tarea 1, que se armaron solo con las pantallas de inicio. Pendiente: revisión del equipo y confirmar con la profesora la notación de su libro.

2026-12-03: a raíz de la revisión de Isaac, el modelo se reconstruyó desde las fichas (`../diagrams/use-cases.md`, v2.0). Claude Code generó con draw.io, desde esas fichas y sin Claude Design, una vista general, seis vistas por área y la vista «Ciclo de la cita», como páginas del archivo `espanol/diagramas/casos-de-uso-es/casos-de-uso-completo-es.xml`. Exportó los PNG para el reporte de la segunda entrega, fuera del repositorio. Se usó draw.io y no PlantUML porque la regla de activos visuales de `CLAUDE.md` solo permite draw.io para estos diagramas. Cambios: CU-04 pasó a ser la restricción R-RED, el actor Reloj del sistema a las reglas RT-01 a RT-04, las pantallas de inicio se eliminaron, los pasos internos pasaron a los flujos y solo quedó un «extend» (CU-10 → CU-09). Pendiente: la versión en inglés de `docs/diagrams/use-cases.md`.
