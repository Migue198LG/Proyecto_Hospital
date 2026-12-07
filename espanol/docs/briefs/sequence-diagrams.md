# Brief: Diagramas de secuencia

Estado: v1.0, 2026-12-01. Productor: Claude Code dibujó el XML de draw.io directamente (excepción del propietario del 2026-11-22; Claude Design es opcional para estos diagramas). Resultado: producido.

## Propósito

Elemento «Diagramas de secuencia» de la rúbrica de la segunda evaluación (10%): cómo colaboran el actor, el navegador, la API y SQL Server en los flujos principales. Lo ven la profesora y el equipo en la presentación.

## Contenido

Exactamente lo de [`../diagrams/sequence-diagrams.md`](../diagrams/sequence-diagrams.md): los participantes, los mensajes numerados y los fragmentos de «Agendar cita» (con una rama por código de error), «Registrar la llegada» y «Venta en caja». Se deja fuera lo que las decisiones retiraron: anulaciones e incidencias de venta, sección de revisión del administrador, servicio personalizado y ausencias de médicos (D-119; D-123; D-132).

## Estilo y notación

UML 2, la notación por omisión de la tarea 1, porque no se encontró la notación del libro de la profesora en el repositorio. Líneas de vida con encabezado, mensajes síncronos con flecha llena, retornos punteados, automensajes y fragmentos alt, opt, loop y break con su condición entre corchetes. Etiquetas en español; cada elemento lleva su identificador o número.

## Formato

XML de draw.io sin comprimir, un solo archivo de una página:

- `espanol/diagramas/secuencia-es/secuencia-completo-es.xml`

El repositorio nunca exporta ni guarda imágenes de estos diagramas.

## Restricciones

Solo decisiones confirmadas (D-01–D-09, D-24–D-133); lo que todavía no tiene ruta o procedimiento se marca «(pendiente de definir)». Recepción nunca cobra ni ve contenido clínico; caja no cobra consultas; el administrador no valida nada; las funciones del personal solo desde la red del hospital.

## Instrucciones para Claude Design

No se usaron. Si el propietario decide encargarlos, se adjunta `../diagrams/sequence-diagrams.md` con este prompt:

```text
Dibuja en español los diagramas de secuencia en notación UML 2 exactamente con las tablas adjuntas: mismos nombres, identificadores y relaciones. No agregues, quites, renombres ni reinterpretes elementos.
```

## Lista de aceptación

- [x] Cada elemento dibujado está en las tablas con el mismo nombre, y al revés.
- [x] Los archivos son XML sin comprimir y abren en app.diagrams.net.
- [x] No hay elementos retirados por D-83, D-119, D-123 o D-132.

## Resultado

2026-12-01: Claude Code generó los XML de draw.io desde las tablas (no se usó Claude Design) y los revisó en el visor de draw.io sin guardar imágenes. Archivos en `espanol/diagramas/secuencia-es/`. Sustituyen los de la tarea 1, que se armaron solo con las pantallas de inicio. Pendiente: revisión del equipo y confirmar con la profesora la notación de su libro.

2026-12-03: a raíz de la revisión de Isaac, las secuencias se rehicieron desde las fichas v2.0 y se verificaron contra el código. Hay catorce secuencias (SD-01 a SD-14), cada una marcada como implementada o diseño propuesto, con una tabla de cobertura en `../diagrams/sequence-diagrams.md`. Claude Code las generó en draw.io, sin Claude Design, como páginas de `espanol/diagramas/secuencia-es/secuencia-completo-es.xml`, y exportó los PNG para el reporte fuera del repositorio. Se usó draw.io y no PlantUML por la regla de activos visuales de `CLAUDE.md`. Pendiente: la versión en inglés.
