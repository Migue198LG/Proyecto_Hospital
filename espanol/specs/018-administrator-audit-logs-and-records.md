# SPEC-018 — Bitácoras y expedientes del administrador

Estado: borrador. Responsable: por asignar.

## Necesidad y alcance

El administrador necesita leer, en sitio, las bitácoras y los expedientes del hospital, y ver en la pantalla de inicio cuántos asuntos están pendientes. Esta especificación cubre cuatro superficies de solo lectura del lienzo Administración (D-86): el resumen de inicio (UI-A01, elemento de alineación ADM-33), las tres pestañas de bitácoras (UI-A06: estatus de citas, historial de consultas médico-paciente, actividad y cuentas; ADM-25, ADM-27) y la búsqueda de expedientes del hospital (UI-A09; ADM-34). También fija lo que estas lecturas nunca deben devolver: una consulta en curso y el contenido de una consulta incompleta (D-42; RN-58).

Fuera de alcance: cualquier acción de escritura. La sección de revisión y las decisiones de anulación de venta pertenecen a SPEC-016, los catálogos a SPEC-017, las cuentas de recepción a SPEC-004, y el acceso y las sesiones a SPEC-009. La pantalla de inicio solo cuenta esos elementos. La escritura de filas de bitácora (solo inserción) queda dentro de las operaciones que causan los eventos (RN-17; RNF-08); esta especificación no agrega ningún escritor de bitácora.

## Referencias

- Requisitos: RF-15 (registrar y consultar bitácoras), RF-30 (acceso de lectura del administrador); RNF-03 (red del hospital), RNF-04 (autorización en el servidor), RNF-08 (trazabilidad), RNF-11 (fallos genéricos).
- Reglas: RN-17 (las bitácoras solo se leen e insertan), RN-21 (red del hospital, en sitio), RN-58 (alcance de lectura del administrador), RN-59 (consulta incompleta). No se acepta ninguna propuesta PRN-* para esta función.
- Decisiones: D-30 (autoguardado, consulta en curso), D-35 (el administrador lee todos los datos del hospital), D-41 (una VPN no prueba presencia), D-42 (nada de una consulta en curso ni del contenido de una incompleta), D-51 (SQL primero, solo `EXECUTE`/`SELECT`), D-61 (etiquetas de origen de los datos de salud), D-79 (el reembolso de consulta incompleta no tiene paso del administrador), D-85 (pila tecnológica), D-86 (los lienzos son la fuente).
- Preguntas abiertas (no se deciden aquí): P-12 (quién más puede ver cada bitácora; si se registran las lecturas del propio administrador), P-10 (detalles de sesión, por lo que la identidad del actor es un parámetro hasta que exista SPEC-009).
- Pantallas: UI-A01, UI-A06, UI-A09. Elementos de alineación (`plans/2026-11-30-artifact-alignment.md`): ADM-25, ADM-27, ADM-33, ADM-34, ADM-29, ADM-30, ADM-31, ADM-32. El lienzo «Administración» (A06-Bitacoras, A09-Expedientes, Main) es candidato a revisión según D-86; los errores que lista el plan de alineación (ADM-29, ADM-30, ADM-31) no se copian.

## Actores, permisos y datos

- Actor: solo la cuenta de administrador (rol 5). Ningún otro rol lee estas vistas. Recepción, caja, los doctores y los pacientes reciben un error de permiso. Toda ruta exige la red del hospital (RNF-03; RN-21; D-41) y después el rol de administrador en el servidor (RNF-04); una URL o un id desconocido da la misma respuesta que uno prohibido cuando revelaría su existencia (RNF-11).
- Las bitácoras son de solo lectura. Ninguna ruta bajo `/api/admin/logs` ni `/api/admin/records` acepta verbos de escritura; `UPDATE` y `DELETE` sobre cada tabla `bitacora_*` siguen denegados (RN-17; `006_permisos.sql`). La identidad de la aplicación conserva solo `SELECT` sobre vistas y `EXECUTE` sobre procedimientos (D-51).
- Alcance de los datos: el administrador lee todos los datos del hospital (D-35; RF-30) salvo (a) una consulta en curso y su contenido autoguardado, que se muestran solo como la fila literal «Consulta en curso — visible solo para el médico asignado», y (b) el contenido autoguardado de una consulta incompleta (D-42; RN-59). Las recetas aparecen solo en su estado final emitido. Las vistas de bitácora no llevan columnas clínicas (ADM-27). La decisión de un reembolso muestra solo decisión, motivo, actor, hora y resultado (D-42; UI-A06).
- Los datos de salud de los expedientes muestran su origen y fecha: «Reportado por el paciente», «Reportado por el tutor» o «Registrado por el médico en consulta» (D-61; ADM-34).
- Los técnicos y los registros del personal son legibles (RF-30; ADM-32); la pantalla Usuarios lista solo cuentas del personal y corresponde a SPEC-004.
- Si se registran las lecturas del propio administrador está abierto (P-12): P-12 sigue abierta, así que la construcción no registra ninguna y esto se revisa cuando el propietario responda P-12.

## Comportamiento

1. Resumen de inicio (UI-A01; ADM-33). Una lectura devuelve ocho conteos: elementos por revisar, citas de hoy por estatus (día local del hospital), casos abiertos de consulta incompleta, ventas de hoy, medicamentos sin existencias, tamaños de catálogos, cuentas de recepción activas e inactivas, y entradas de bitácora de hoy. El conteo de revisión sale de la misma vista que la lista de revisión de SPEC-016, de modo que conteo y lista siempre coinciden (ADM-30). Elementos como los reembolsos de consulta incompleta nunca cuentan (D-79). Las métricas están marcadas «por validar» en UI-A01; siguen siendo conteos de solo lectura.
2. Bitácora de estatus de citas (ADM-25). Lista `bitacora_estado_cita` mediante `vw_bitacora_estado_cita`: folio, hora local, estatus anterior y nuevo («Sin estatus (cita nueva)» al crearse), política, banda aplicada, monto reembolsado, actor derivado y motivo. Filtros: periodo y estatus nuevo. Más reciente primero, paginado.
3. Bitácora de historial médico-paciente. Lista `bitacora_historial_consulta`: usuario, rol, folio, paciente, folio de receta, doctor, desenlace, especialidad y consultorio. Nunca muestra diagnóstico, hallazgos ni indicaciones. La columna «Equipo» del lienzo no tiene columna de origen (solo existe `ip_cliente`); es una pregunta abierta más abajo.
4. Registro de actividad y cuentas (ADM-27). Un solo registro que une eventos de cuenta (`bitacora_evento_cuenta`), llegadas, casos de consulta incompleta y resultados de reembolso, eventos de servicios (`bitacora_solicitud_servicio`), ventas y decisiones de anulación, con categoría, folio, actor y detalle. Filtros: periodo, tipo y actor. Los eventos que registran SPEC-009 y SPEC-012 a SPEC-017 aparecen aquí cuando esas especificaciones los escriban.
5. Expedientes (UI-A09). Búsqueda por nombre, folio o correo con filtro de tipo (paciente, cliente sin cuenta, consulta incompleta, consulta en curso). Abrir un expediente muestra citas, recetas emitidas, resultados de servicios, pagos y reembolsos, ventas y datos de salud con etiquetas de origen. Una consulta en curso o el contenido de una incompleta se sustituyen por el literal fijo y no se envía ningún campo de contenido.
6. Fechas y horas: se guardan en UTC y se muestran en hora local del hospital (`fn_hora_local`). Un filtro de periodo cubre días locales completos, con ambos extremos incluidos; un fin anterior al inicio se rechaza.
7. Errores: un filtro o id inválido da un error de validación; fuera de la red del hospital da el error de red; un fallo de base de datos da el error de no disponibilidad. Los mensajes siguen siendo genéricos (RNF-11).
8. Estados vacíos: un periodo sin entradas devuelve una lista vacía, no un error.

## Criterios de aceptación

- CA-01: Dado un administrador en la red del hospital, cuando se solicita el resumen de inicio, entonces se devuelven ocho conteos y el conteo de revisión es igual al número de filas de la vista de revisión.
- CA-02: Dada una solicitud desde fuera de la red del hospital, aun con credenciales de administrador válidas, cuando se llama cualquier ruta de esta especificación, entonces se rechaza antes de leer dato alguno (RNF-03; D-41), incluso con un encabezado de reenvío falsificado.
- CA-03: Dada una identidad de recepción, caja, doctor o paciente, cuando se llama directamente cualquier ruta con una URL conocida, entonces se rechaza por rol y no devuelve datos (RNF-04).
- CA-04: Dado cualquier verbo de escritura (`POST`, `PUT`, `PATCH`, `DELETE`) sobre una ruta de bitácoras o expedientes, entonces se rechaza y nada cambia (RN-17).
- CA-05: Dada la identidad de la aplicación, cuando intenta `UPDATE` o `DELETE` sobre cada tabla `bitacora_*`, entonces SQL Server lo deniega.
- CA-06: Dada una consulta en curso, cuando se buscan o abren expedientes, entonces la fila muestra solo «Consulta en curso — visible solo para el médico asignado» y la respuesta no contiene diagnóstico, hallazgos, mediciones ni renglones de receta (D-30; D-42).
- CA-07: Dada una consulta incompleta con contenido autoguardado, cuando se abre el caso, entonces se muestran su estatus y los datos del caso, pero nunca el contenido autoguardado (D-42; RN-59).
- CA-08: Dada una consulta cerrada, cuando se abre su receta, entonces se muestra la receta final emitida en solo lectura, sin acción de edición.
- CA-09: Dada una cita creada y luego cancelada por el paciente, cuando se lee la bitácora de estatus, entonces la fila de creación dice «Sin estatus (cita nueva)» y la de cancelación muestra política, banda y monto reembolsado (ADM-25).
- CA-10: Dadas entradas de la bitácora de estatus en la última noche y la mañana siguiente en hora local, cuando se filtra por un día local, entonces cada entrada aparece en su día local y no en su día UTC.
- CA-11: Dado un periodo cuyo fin precede al inicio, o un estatus o tipo desconocido, cuando se solicita, entonces la solicitud se rechaza como inválida y no se devuelve nada.
- CA-12: Dado un expediente con un valor autorreportado y uno registrado por el médico de la misma medida, cuando se muestra, entonces cada uno lleva su etiqueta de origen y el más reciente es el vigente (D-61).
- CA-13: Dadas filas de bitácora que se insertan mientras se lee el registro, cuando se ejecutan dos lecturas seguidas, entonces la segunda muestra la fila nueva y ninguna lectura bloquea la inserción.
- CA-14: Dado el registro de actividad, cuando se revisan sus columnas, entonces ninguna lleva diagnóstico, hallazgos, indicaciones de receta ni contenido de resultados.
- CA-15: Dado P-12 aún abierta, cuando un administrador lee un expediente y termina, entonces la construcción no crea ninguna fila de bitácora; este criterio se revisa cuando el propietario responda P-12.

## Plan técnico y tareas

Pila: Node.js, TypeScript, Express y `mssql` (D-85); SQL Server 2022 en Docker para desarrollo, con compatibilidad con 2019 o posterior. Objetos existentes: la base de datos en español `espanol/DB/001`–`007` (tablas `bitacora_evento_cuenta`, `bitacora_solicitud_servicio`, `bitacora_estado_cita`, `bitacora_historial_consulta`; vista `vw_bitacora_estado_cita`, ya construida; vista `vw_revision_administrador`; funciones `fn_hora_local` y `fn_porcentaje_reembolso`) y el servidor en `app/server` (`network.ts`, `errors.ts`, `routes/`). Todo lo siguiente está planeado, no construido. El código de producción bajo `app/` y `espanol/DB/` solo lo toca el trabajo del propietario cuando esta especificación esté acordada.

- Vistas (planeadas, solo `SELECT`, sin columnas clínicas): `vw_admin_resumen`, `vw_admin_historial_consulta`, `vw_admin_actividad`, `vw_admin_expediente_paciente` y vistas complementarias por tipo de expediente (cita, receta emitida, resultado de servicio, pago, venta). Los filtros de periodo y estatus se aplican en la ruta con parámetros, nunca con SQL concatenado.
- Procedimientos (planeados): `usp_buscar_expedientes(@texto, @tipo)` para la búsqueda, que devuelve el literal fijo en lugar del contenido de las consultas en curso e incompletas; si el propietario responde la Q-1 del plan con la opción (b), se usa un actor de demostración configurado y el procedimiento vuelve a verificar el rol; de lo contrario, el actor sale de la sesión de SPEC-009.
- Rutas (planeadas, bajo un nuevo enrutador de administrador con `requireHospitalNetwork` y luego `requireRole('administrator')` (el middleware de SPEC-009)): `GET /api/admin/summary`; `GET /api/admin/logs/appointment-status`; `GET /api/admin/logs/consultation-history`; `GET /api/admin/logs/activity`; `GET /api/admin/records`; `GET /api/admin/records/patients/:id`; `GET /api/admin/records/prescriptions/:folio`. Los errores reutilizan el registro compartido de `errors.ts`; los números `THROW` nuevos van en ese registro, no aquí.
- Cambios de esquema: ninguno planeado para las bitácoras mismas. Si el propietario decide la columna «Equipo», se agrega una columna opcional de nombre de equipo o una etiqueta derivada (pregunta abierta). `006_permisos.sql` gana `SELECT` sobre las vistas nuevas para el rol de la aplicación y conserva `DENY UPDATE, DELETE` sobre toda `bitacora_*`.
- Tareas: (1) vistas, (2) procedimiento de búsqueda, (3) permisos, (4) enrutador y rutas, (5) datos de prueba alineados con el lienzo (una sola marca de desactivación para DOC-DER-00013, ADM-31; el reembolso de Silvia como completado, ADM-29), (6) pruebas de CA-01 a CA-15, (7) espejo en español y `trace_check.py`.
- Dependencias: SPEC-004 y SPEC-009 (identidad y rol), SPEC-006 (caso de consulta incompleta), SPEC-016 (vista de revisión), SPEC-017 (bitácora de cambios de catálogo, si el propietario la aprueba) y los módulos que escriben los eventos que aquí se leen.

## Verificación y resultado

No ejecutada. Es una especificación en borrador; nada está construido, probado ni conectado. La verificación registrará, por cada CA, el caso ejecutado contra la base de datos y las rutas reales, separando datos de prueba de flujos reales. Preguntas abiertas:

- P-12: quién más puede leer cada bitácora y si se registran las lecturas del administrador. Los lienzos dicen «por definir».
- La columna «Equipo» de la bitácora de historial no tiene columna de origen; derivarla de `ip_cliente` y rol, o agregar una columna de nombre de equipo. Decisión del propietario.
- Qué pestañas de bitácora muestran incidencias de pago de servicios: ya no existen desde D-83, por lo que el registro las omite salvo que el propietario lo revierta (las lecturas de lienzo C-01 y C-02 del plan de alineación son aprobaciones pendientes del propietario).
- El tamaño de página y la retención de páginas antiguas de bitácora no están especificados.
- El umbral inicial y las métricas exactas de las tarjetas de inicio están marcados «por validar» en UI-A01.
