# Hoja de ruta y cobertura de la rúbrica

Estado: borrador v0.1, 2026-10-16. Este documento relaciona cada entregable académico (S2 y S3 en `06-source-requirements.md`) con su artefacto, dependencias y evidencia; registra las preguntas para la profesora; enumera lo diferido después de cada hito; y guarda la evidencia de entrega. Los hitos siguen `../plans/2026-10-16-project-plan.md` (M1 es la primera entrega, 2026-10-20); el [plan de ejecución de M1](../plans/2026-10-16-m1-execution.md) versionado rige el trabajo diario, y D-24 en `00-context.md` registra las correcciones de revisión adoptadas el 2026-10-16. Los estatus describen documentos y exportaciones, nunca comportamiento implementado.

## Cobertura de la rúbrica

### Primera evaluación (S2, 2026-10-20)

| Entregable | Peso | Artefacto(s) | Depende de | Evidencia | Estatus |
| --- | --- | --- | --- | --- | --- |
| Planteamiento del problema | 5% | `01-problem-statement.md`; el espejo en español se usa para la entrega | — | `trace_check.py` con 0 errores; revisión del equipo | Borrador v0.2 |
| Reglas de negocio | 5% | `03-business-rules.md`: RN-01–RN-22, PRN-01–PRN-14, límites exactos, transiciones y guardas, matriz de permisos | P-02/P-04/P-05/P-06/P-12 siguen abiertos; las cláusulas D-24 y las propuestas están etiquetadas | `trace_check.py`; revisión de la matriz por el equipo | Borrador v0.3 |
| Requerimientos funcionales | 8% | `02-requirements.md`: RF-01–RF-16 | — | `trace_check.py` | Borrador v0.3 |
| Requerimientos no funcionales | 7% | `02-requirements.md`: RNF-01–RNF-10 | Metas medibles de RNF-07/RNF-10 diferidas | `trace_check.py` | Redacción del borrador v0.1 |
| Tres diagramas de contexto (niveles 0, 1 y 2) | 30% | `diagrams/context-dfd.md` (fuentes Graphviz DOT, símbolos Yourdon-DeMarco) exportado a `exports/<lang>/diagrams/dfd-level-0.png`, `dfd-level-1.png`, `dfd-level-2-scheduling.png` | Numeración de niveles IQ-01 | Renderizados el 2026-10-17 en ambos idiomas e inspeccionados (círculos, rectángulos, almacenes de dos líneas, flujos etiquetados, sin recortes); la tabla de balanceo y la correspondencia almacén-tabla cubren las 38 tablas; flujos de orden de servicios y orden de pago pendiente agregados según D-25 y renderizados de nuevo el 2026-10-17 | Borrador v0.2, renderizado |
| Diagrama entidad-relación | 30% | `07-data-model.md`: cuatro paneles de pata de gallo más un panorama generados a partir del diccionario por `scripts/er_panels.py`, y la correspondencia de atributos compuestos/multivaluados, exportado a `exports/<lang>/diagrams/er-logical-*.png` | Diccionario de datos | Renderizados el 2026-10-17 e inspeccionados; `er_panels.py --check` confirma 86 relaciones dibujadas una sola vez en los cuatro paneles (28 + 22 + 14 + 22) tras agregar las tablas de D-25; defecto cosmético conocido: dos etiquetas de relación se enciman junto a `consultation_history_log` en el panel 3 (el diccionario nombra ambas) | Borrador v0.2, renderizado |
| Diccionario de datos en Excel | 15% | Sección de diccionario de `07-data-model.md` (38 tablas, 341 columnas) generada en `exports/<lang>/data-dictionary.xlsx` por `scripts/data_dictionary_xlsx.py` | IQ-05 | `--check` pasa en ambos idiomas (coinciden 38 tablas y 341 columnas); abrir el libro en una aplicación de hoja de cálculo sigue pendiente | Borrador v0.1, generado |

### Segunda evaluación (S3, fecha abierta: IQ-07)

| Entregable | Peso | Artefacto planeado | Depende de | Estatus |
| --- | --- | --- | --- | --- |
| Diagrama de casos de uso | 10% | Documento nuevo por rol, después de las specs de funcionalidad | Specs; M2 | Planeado |
| Diagramas de secuencia | 10% | Uno por flujo especificado | Specs; M2 | Planeado |
| Modelo relacional normalizado | 10% | Notas de normalización de `07-data-model.md` y el esquema SQL | M1b; M3 | Planeado |
| Script de estructura de la base de datos (`.sql`) | 10% | Script de construcción generado a partir de migraciones ordenadas | Stack y servidor de base de datos (P-10); M3 | Planeado |
| Demostración de conexión a la base de datos | 10% | Aplicación conectada a SQL Server | Stack y servidor de base de datos; M3/M4 | Planeado |
| Al menos diez registros por tabla donde aplique | 5% | Datos de prueba ficticios y deterministas; exenciones listadas (IQ-06) | Esquema; M3 | Planeado |
| Cuatro vistas | 7.5% | Nombradas en `07-data-model.md` (propuesto); SQL en M3 | Esquema | Planeado |
| Cuatro funciones | 7.5% | Nombradas en `07-data-model.md` (propuesto); SQL en M3 | Esquema | Planeado |
| Inserción de una cita desde la aplicación con validaciones | 30% | [SPEC-001](../specs/001-schedule-appointment.md) implementada en M4 | Stack; P-01/P-03/P-05 | Planeado |

### Registro de evidencia

| Fecha | Elemento | Resultado |
| --- | --- | --- |
| 2026-10-17 | Renderizadores | Graphviz `dot` instalado; `@mermaid-js/mermaid-cli@11.17.0` se ejecuta mediante `npx` (versión impresa 11.17.0) |
| 2026-10-17 | Exportaciones de diagramas | `exports/en` y `exports/es` contienen cada uno 3 DFD y 4 renderizados ER con hashes en `MANIFEST.txt`; cada PNG abierto e inspeccionado |
| 2026-10-17 | Libro del diccionario | `data_dictionary_xlsx.py --check` limpio en ambos idiomas; los casos de prueba malformados y alterados se rechazan con número de línea |
| 2026-10-17 | Verificación estructural | `trace_check.py`: 0 errores; las advertencias restantes son los tres espejos ignorados de archivos de agentes en español |
| 2026-10-17 | Estructura del repositorio | Se agregaron `briefs/` (plantilla más briefs del conjunto DFD, del modelo ER y del mapa de navegación por rol) y `10-repository-structure.md`; se eliminaron los espejos locales desactualizados en español de los archivos de agentes; `trace_check.py`: 0 errores, 0 advertencias |
| 2026-10-17 | Flujo de consulta (D-25) | Se agregaron RF-19, RN-29–RN-31, PRN-15/PRN-16, P-18–P-20, UI-P09 y [SPEC-002](../specs/002-consultation-service-order.md); cinco tablas agregadas al diccionario (38 tablas, 341 columnas, 86 llaves foráneas); ER regenerado en cuatro paneles y flujos del DFD agregados, cada PNG modificado inspeccionado; brief de diseño `briefs/consultation-workflow.md` escrito, diseño pendiente |

## Preguntas para la profesora

Los valores por defecto son supuestos para seguir trabajando; no son decisiones. Registrar la fecha de la consulta y la respuesta en la última columna y después actualizar los documentos afectados.

| IQ | Pregunta | Afecta | Supuesto por defecto hasta la respuesta | Consulta / respuesta |
| --- | --- | --- | --- | --- |
| IQ-01 | ¿El diagrama de contexto cuenta como nivel 0 y la primera descomposición como nivel 1? | Diagramas de contexto | Contexto = nivel 0 | Pendiente |
| IQ-02 | ¿Puede limitarse el autorregistro en línea a adultos, con recepción registrando a los menores y a un adulto responsable, aunque la fuente indique autorregistro general de pacientes? | PRN-12; RF-02; P-09 | Sí, registrando los datos del adulto responsable | Pendiente |
| IQ-03 | ¿Es aceptable el prepago de consultas en línea mediante línea de captura, posiblemente mostrado con un simulador claramente etiquetado en la demostración, en lugar del cobro de consultas en caja? | D-04; RN-22; RF-07; P-01 | Sí, con el simulador etiquetado como tal | Pendiente |
| IQ-04 | ¿Pueden registrarse peso y estatura por consulta, mostrando el historial los últimos valores, aunque la fuente los enumere en el historial? | RF-11; `07-data-model.md` | Sí | Pendiente |
| IQ-05 | Forma del diccionario: un libro con hoja índice y una hoja por tabla; identificadores en inglés con descripciones en español; qué significa "tamaño" para tipos de tamaño fijo como `int` o `datetime2` | Entregable en Excel | Aceptado como se describe; tamaño vacío para tipos de tamaño fijo | Pendiente |
| IQ-06 | ¿Los catálogos fijos (siete estados de cita, cinco roles, versiones de la política de cancelación) cuentan como exenciones "donde aplique" de los diez registros por tabla? | Datos de prueba de S3 | Exentos, con la exención documentada | Pendiente |
| IQ-07 | Fecha y alcance de la segunda entrega: ¿todos los flujos de S1 o el subconjunto de la rúbrica? | Planeación de M2–M5 | Primero el subconjunto de la rúbrica; alcance completo al cierre del curso | Pendiente |
| IQ-08 | ¿Puede recepción cancelar excepcionalmente una cita aún pagada después de su inicio como "cancelada por doctor" (estado 5, devolución del 100%) cuando no se brindó atención y no inició ninguna consulta? La fuente no cubre la ausencia del doctor | D-24; RF-09; P-06 | Sí, registrando motivo, evidencia, actor y hora | Pendiente |

## Decisiones de alcance para M1

- RF-19 (orden de servicios y orden de pago pendiente, D-25, 2026-10-17) es el único requerimiento funcional agregado después de RF-16. Los dos identificadores del plan entre ambos quedan sin usar porque su contenido se integró en RF-07, RF-04 y RF-11, y los seis identificadores de reglas entre RN-22 y RN-29 quedan reservados para las propuestas del plan no promovidas.
- PRN-01–PRN-06 conservan sus identificadores; ninguno se promovió a RN porque el equipo no los ha aprobado.
- D-24 (2026-10-16) registra las correcciones de revisión adoptadas. Las demás decisiones propuestas en el plan después de D-09, y los pendientes adicionales del plan, siguen siendo propuestas en el plan. `00-context.md` lista D-01–D-09 y D-24 como confirmadas.

## Diferido después de M1

- `08-architecture.md`: depende del stack; después de que el stack sea una decisión registrada.
- Reescritura de [SPEC-001](../specs/001-schedule-appointment.md) y cambios a `../specs/template.md`.
- Estados vacío, de error, de carga, de conflicto y de permisos en `04-view-design.md`.
- El mapa de navegación por rol y las seis vistas iniciales en Claude Design (D-06), a partir de `briefs/role-navigation-map.md`; no es entregable de S2 y todavía no existe ningún diseño.
- Las pantallas del flujo de consulta (UI-D02, UI-P09, UI-K03) a partir de `briefs/consultation-workflow.md`; SPEC-002 es solo documentación y P-18–P-20 siguen abiertos.
- Tablas técnicas (sesiones, registro de migraciones, solicitudes de operación, auditoría de cuentas) y las definiciones SQL de las cuatro vistas y cuatro funciones.
- Redacción medible de RNF-07 y RNF-10.
- Registro de los pendientes adicionales del plan en `00-context.md`.
- Verificación de concordancia entre esquema y diccionario contra los metadatos de SQL Server.

## Registro de entrega

| Hito | Fecha y hora | Canal | Archivos y SHA-256 | Commit | Quien entrega | Revisores | IQ abiertas |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M1 | | | | | | | |
