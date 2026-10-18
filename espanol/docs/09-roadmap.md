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
| Tres diagramas de contexto (niveles 0, 1 y 2) | 30% | `diagrams/context-dfd.md` (fuentes Graphviz DOT, símbolos Yourdon-DeMarco) exportado a `exports/<lang>/diagrams/dfd-level-0.png`, `dfd-level-1.png`, `dfd-level-2-scheduling.png` | Numeración de niveles IQ-01 | Renderizados el 2026-10-17 en ambos idiomas e inspeccionados (círculos, rectángulos, almacenes de dos líneas, flujos etiquetados, sin recortes); la tabla de balanceo y la correspondencia almacén-tabla cubren las 43 tablas; proceso 8.0, almacén D12, quien realiza el servicio y proceso 3.7 del nivel 2 agregados según D-26 y renderizados de nuevo el 2026-10-18 como referencias PNG temporales (borradores SVG eliminados; el rediseño final está pendiente en Claude Design, ver `briefs/context-dfd.md`) | Borrador v0.3, PNG temporal renderizado |
| Diagrama entidad-relación | 30% | `07-data-model.md`: cinco paneles de pata de gallo más un panorama generados a partir del diccionario por `scripts/er_panels.py`, y la correspondencia de atributos compuestos/multivaluados, exportado a `exports/<lang>/diagrams/er-logical-*.png` | Diccionario de datos | Renderizados el 2026-10-17 e inspeccionados; `er_panels.py --check` confirma 113 relaciones dibujadas una sola vez en los cinco paneles (34 + 24 + 16 + 19 + 20) tras agregar las tablas de D-26 y D-27; solo referencias PNG temporales, borradores SVG eliminados el 2026-10-18, rediseño pendiente en Claude Design (`briefs/er-logical-model.md`, que lista las etiquetas encimadas conocidas que se dejan para el rediseño) | Borrador v0.3, PNG temporal renderizado |
| Diccionario de datos en Excel | 15% | Sección de diccionario de `07-data-model.md` (43 tablas, 441 columnas) generada en `exports/<lang>/data-dictionary.xlsx` por `scripts/data_dictionary_xlsx.py` | IQ-05 | `--check` pasa en ambos idiomas (coinciden 43 tablas y 441 columnas); abrir el libro en una aplicación de hoja de cálculo sigue pendiente | Borrador v0.1, generado |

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
| 2026-10-18 | Revisión de Callejas, punto 1 | Se agregó `employee.registered_by_account_id` a partir de la revisión del compañero (38 tablas, 342 columnas, 87 llaves foráneas); paneles ER, libros y exportaciones regenerados; `--check` limpio en ambos idiomas |
| 2026-10-18 | Revisión de Callejas, punto 2 | Se agregó `consultation_room.floor` a partir de la revisión del compañero (38 tablas, 343 columnas, 87 llaves foráneas); paneles ER, libros y exportaciones regenerados; `--check` limpio en ambos idiomas |
| 2026-10-18 | Revisión de Callejas, punto 3 | Identificador de inicio de sesión registrado como pendiente en P-09 y etiquetado como propuesta en `user_account.login_email`; sin columna agregada (se probó y revirtió el mismo día una columna de nombre para mostrar); paneles ER, libros y exportaciones regenerados; `--check` limpio en ambos idiomas |
| 2026-10-18 | Revisión de Callejas, punto 4 | Precios de catálogo estrictamente positivos: `CK > 0` en `specialty.consultation_price`, `service.price` y `medication.unit_price`, regla enunciada en §1 (propuesto); libros regenerados; `--check` limpio en ambos idiomas |
| 2026-10-18 | Servicios adicionales de principio a fin (D-26) | D-26 registrada; P-18 y P-20 resueltas, P-19 acotada, P-21–P-24 abiertas; se agregaron RF-20–RF-23, RN-32–RN-39, PRN-17/PRN-18, UI-P10/UI-P11/UI-D07/UI-A07 y [SPEC-003](../specs/003-service-only-booking.md); diccionario en 42 tablas, 425 columnas y 110 llaves foráneas junto con las columnas de la revisión paralela (`consultation_payment` renombrada `online_payment`; `service_order_item` sustituida por `service_request`); ER regenerado en cinco paneles y niveles 0/1/2 del DFD ampliados; los 16 borradores SVG eliminados y el exportador ahora escribe solo PNG; cada PNG modificado inspeccionado; briefs actualizados, rediseño en Claude Design pendiente |
| 2026-10-18 | Identificadores de inicio de sesión del personal (D-27) | D-27 registrada y la parte de inicio de sesión de P-09 resuelta; RF-01/RF-02/RF-03 actualizados, RNF-11 y RN-40–RN-44 agregadas con los formatos de identificador y los códigos de especialidad; UI-C01, UI-C02, UI-D05, UI-R04, UI-A02 actualizadas; [SPEC-004](../specs/004-authentication-and-staff-identifiers.md) creada; el diccionario tiene ahora 43 tablas, 441 columnas y 113 llaves foráneas (`role.login_prefix`, `user_account.institutional_login_id`, `institutional_login_issued_at`, `reactivated_at`, `login_email` nulable, `specialty.institutional_code`, `doctor.identifier_specialty_id`, nueva `account_event_log`, sección 7 sobre secuencias); paneles ER, libros y referencias PNG regenerados, sin recrear SVG; la revisión de Callejas recibió una sección de seguimiento sobre D-27 |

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
| IQ-09 | ¿Puede el proyecto ofrecer reservas de servicios en línea (servicios agregados a la reserva de una consulta y reservas de solo servicios pagadas por línea de captura, D-26) aunque la fuente solo describa la venta de servicios en caja? | RF-20/RF-21; SPEC-003; P-22 | Sí, como extensión documentada; se conserva la venta en caja de la fuente | Pendiente |
| IQ-08 | ¿Puede recepción cancelar excepcionalmente una cita aún pagada después de su inicio como "cancelada por doctor" (estado 5, devolución del 100%) cuando no se brindó atención y no inició ninguna consulta? La fuente no cubre la ausencia del doctor | D-24; RF-09; P-06 | Sí, registrando motivo, evidencia, actor y hora | Pendiente |
| IQ-10 | En la bitácora de historial médico–paciente, ¿«Atendida / No aumentará» significa atendida / inasistencia («No acudió»)? | `06-source-requirements.md`; RF-16; `consultation_history_log` | Sí, se lee como inasistencia | Pendiente |

## Decisiones de alcance para M1

- RF-19 (D-25) y RF-20 a RF-23 (D-26, 2026-10-18) son los requerimientos funcionales agregados después de RF-16; RN-32 a RN-39 son las reglas derivadas de D-26, y RN-40 a RN-44 más RNF-11 derivan de D-27 (identificadores de inicio de sesión); ningún identificador existente se renumeró. Los dos identificadores del plan entre ambos quedan sin usar porque su contenido se integró en RF-07, RF-04 y RF-11, y los seis identificadores de reglas entre RN-22 y RN-29 quedan reservados para las propuestas del plan no promovidas.
- PRN-01–PRN-06 conservan sus identificadores; ninguno se promovió a RN porque el equipo no los ha aprobado.
- D-24 (2026-10-16) registra las correcciones de revisión adoptadas. Las demás decisiones propuestas en el plan después de D-09, y los pendientes adicionales del plan, siguen siendo propuestas en el plan. `00-context.md` lista D-01–D-09 y D-24 como confirmadas.

## Diferido después de M1

- `08-architecture.md`: depende del stack; después de que el stack sea una decisión registrada.
- Reescritura de [SPEC-001](../specs/001-schedule-appointment.md) y cambios a `../specs/template.md`.
- Estados vacío, de error, de carga, de conflicto y de permisos en `04-view-design.md`.
- El mapa de navegación por rol y las seis vistas iniciales en Claude Design (D-06), a partir de `briefs/role-navigation-map.md`; no es entregable de S2 y todavía no existe ningún diseño.
- Las pantallas del flujo de consulta (UI-D02, UI-D07, UI-P09, UI-P11, UI-K03, UI-A07) a partir de `briefs/consultation-workflow.md`, y los recorridos de servicios en línea (paso de servicios de UI-P03, UI-P10, UI-P11) a partir de `briefs/online-service-booking.md`; SPEC-002 y SPEC-003 son solo documentación y P-19, P-21–P-24 siguen abiertos.
- Rediseño en Claude Design de los tres DFD y los seis renderizados ER a partir de `briefs/context-dfd.md` y `briefs/er-logical-model.md`; los archivos PNG de `exports/` son referencias temporales hasta que exista un reemplazo revisado, y los borradores SVG se eliminaron el 2026-10-18.
- Tablas técnicas (sesiones, registro de migraciones, solicitudes de operación, auditoría de cuentas) y las definiciones SQL de las cuatro vistas y cuatro funciones.
- Redacción medible de RNF-07 y RNF-10.
- Registro de los pendientes adicionales del plan en `00-context.md`.
- Verificación de concordancia entre esquema y diccionario contra los metadatos de SQL Server.

## Registro de entrega

| Hito | Fecha y hora | Canal | Archivos y SHA-256 | Commit | Quien entrega | Revisores | IQ abiertas |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M1 | | | | | | | |
