# SPEC-016 — Solicitud de anulación de venta y cola de revisión

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-12-01. Cubre la solicitud del cajero para anular una venta finalizada y la sección de revisión del administrador para la entrega final (D-86; `plans/2026-12-01-post-entrega-plan.md`). Nada de esto está implementado, bocetado ni probado todavía. El efecto en dinero y existencias de una anulación aprobada está pendiente (P-07) y esta especificación no lo decide.

## Necesidad y alcance

Una venta finalizada nunca se edita (RN-62; D-38). Cuando el cajero se equivocó, el único camino es una solicitud de anulación con motivo y evidencia opcional, que el administrador aprueba o rechaza con un motivo. La sección de revisión del administrador (UI-A08) es la única cola de lo que espera una decisión suya (D-47): las solicitudes de anulación de venta y las revisiones que subsisten de D-24/D-26, es decir, las incidencias de venta y las descripciones repetidas de `Servicio personalizado`. Resultado observable: el cajero recibe un folio `ANU-AAAA-NNNNNN` y ve el estado de la solicitud en su propia lista; el administrador decide cada elemento una sola vez, con un motivo escrito; nada en `venta`, `linea_venta`, existencias ni registros de dinero cambia por la decisión.

Dentro del alcance: la solicitud de anulación (UI-K04, UI-K07), la decisión del administrador (UI-A08), la ampliación de la vista de la cola `vw_revision_administrador` con folios, las revisiones de servicio personalizado repetido (ADM-18) y la revisión de incidencias (ADM-19), y los conteos de pendientes del inicio del administrador (UI-A01). Fuera del alcance: construir la venta (SPEC-015), el efecto de una aprobación en dinero y existencias (P-07), las incidencias de pago de servicios (retiradas por D-83), el reembolso de consulta incompleta (sin revisión desde D-79), crear un servicio del catálogo a partir de una revisión (SPEC-017) y las pantallas de bitácoras (SPEC-018).

## Referencias

- Fuente: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf` (funciones del cajero y del administrador); los documentos propietarios siguientes.
- Requisitos: RF-14, RF-29, RF-30; RNF-03.
- Reglas: RN-17, RN-21, RN-37, RN-61, RN-62. No se usan propuestas (PRN-*).
- Decisiones: D-24, D-26, D-38, D-39, D-41, D-47, D-51, D-79, D-83, D-85, D-86; preguntas abiertas: P-02, P-07, P-08, P-10.
- Elementos de alineación (`plans/2026-11-30-artifact-alignment.md`, que prevalece sobre los documentos en la segunda evaluación por D-86): CAJ-11, CAJ-12, CAJ-13, CAJ-14, CAJ-16, ADM-17, ADM-18, ADM-19, ADM-20; confirmación del propietario C-30.
- Pantallas: UI-K04, UI-K07, UI-A01, UI-A07, UI-A08 en los lienzos «Caja» y «Administración».
- Datos: `solicitud_anulacion_venta`, `incidencia_venta`, `venta`, `solicitud_servicio` en `espanol/DB/001_tablas.sql` (véase `docs/07-data-model.md`).

## Actores, permisos y datos

- **Cajero (en el sitio, solo red del hospital; RN-21; D-41; RNF-03):** solicita la anulación de una venta finalizada con un motivo obligatorio y un archivo de evidencia opcional; lista solo sus propias solicitudes. No puede decidir, ni editar la venta ni sus movimientos de existencias, y no ve datos clínicos (RN-31). Si un cajero puede solicitar la anulación de una venta hecha por otro cajero está pendiente (UI-K04 lista los tickets propios del cajero).
- **Administrador (en el sitio, solo red del hospital):** lista y decide los elementos de la sección de revisión; toda decisión lleva motivo, tanto al aprobar como al rechazar (ADM-20; RF-29). No puede decidir una solicitud que él mismo creó (restricción existente `ck_solicitud_anulacion_venta_decide_distinto_solicita`).
- **Recepción:** no interviene en anulaciones ni en la revisión (RN-62; RF-29).
- **Entradas de la solicitud:** folio de la venta (`VTA-AAAA-NNNNNN`), motivo (no vacío, máximo 300 caracteres, como `solicitud_anulacion_venta.motivo`), referencia de evidencia opcional (nombre de archivo o clave de almacenamiento, `nvarchar(300)`, CAJ-13; RF-29 dice «motivo y evidencia» mientras que UI-K07 y CAJ-13 hacen opcional el archivo, por confirmar).
- **Salidas:** folio `ANU-AAAA-NNNNNN` (CAJ-12), registros de solicitud y decisión (solicitante, decisor, motivos, referencia de evidencia, estado, marcas de tiempo), filas de lista con la etiqueta derivada de la venta «Anulación solicitada», «aprobada» o «rechazada».
- **Datos no expuestos:** el contenido de la evidencia a cualquiera que no sea el solicitante y el administrador; ningún dato clínico en la cola.

## Comportamiento

1. **Solicitud.** Precondiciones: la venta está finalizada, el motivo no está vacío y no existe una solicitud pendiente para ella (`uq_solicitud_anulacion_venta_pendiente`). El procedimiento asigna el folio ANU, guarda la solicitud como `pending` y registra solicitante y hora. Nunca toca `venta`, `linea_venta`, existencias ni `movimiento_inventario`. Propuesta, no decidida: una venta cuya anulación fue aprobada no admite otra solicitud; tras un rechazo se permite una nueva.
2. **Evidencia.** El archivo se guarda fuera de la base de datos y solo se conserva su nombre o clave (lectura mínima de CAJ-13); los límites de tamaño y tipo están pendientes. Si vive dentro de la base de datos es decisión del propietario.
3. **Decisión.** El administrador abre el elemento (UI-A08), elige aprobar o rechazar y escribe un motivo. El procedimiento cambia el estado solo desde `pending`, registra una sola vez decisor, hora y motivo, y el elemento sale de la cola de pendientes. Una decisión escrita no se modifica después. La aprobación solo registra el estado: no se restituyen existencias ni se devuelve dinero hasta que se decida P-07, y la pantalla conserva el texto «efecto por definir (P-07)».
4. **Cola de revisión.** `vw_revision_administrador` se amplía a una sola lista, con los pendientes primero, con tipo, folio, fecha, descripción, ocurrencias y estado: solicitudes de anulación de venta (folio ANU); incidencias de venta abiertas (`incidencia_venta`; el lienzo no muestra ninguna pantalla que las reporte, por lo que existen solo en datos de prueba, C-30); descripciones repetidas de `Servicio personalizado` como revisiones con folio `REV-AAAA-NNNNNN`, descripción normalizada, conteo y periodo (ADM-18; RN-37; D-39). El umbral que vuelve revisable una repetición está pendiente: la vista actual usa dos o más, el ejemplo del lienzo muestra tres en una semana. Las incidencias de pago de servicios no están en la cola (D-83). Los reembolsos de consulta incompleta nunca aparecen (D-79).
5. **Revisión de incidencias.** Revisar una incidencia de venta o una revisión de descripción repetida exige un motivo obligatorio, marca «Revisada» y registra revisor y hora (ADM-19). Cerrar la revisión es independiente de crear un servicio del catálogo a partir de ella (SPEC-017).
6. **Conteos.** Los conteos de pendientes del inicio del administrador (UI-A01) y de UI-A08 salen de esta misma vista, por lo que no pueden discrepar.
7. **Errores.** Motivo ausente, venta desconocida o no finalizada, solicitud pendiente duplicada, solicitud ya decidida, decisor igual al solicitante y violaciones de rol o de red se rechazan con los códigos de error estables del registro compartido (aún sin asignar; ningún módulo debe inventar su propio rango).

## Criterios de aceptación

- CA-01: Dada una venta finalizada sin solicitud pendiente, cuando el cajero envía un motivo no vacío, entonces se crea una solicitud `pending` con un folio `ANU-AAAA-NNNNNN` único, y la venta, sus líneas, existencias y movimientos quedan exactamente iguales.
- CA-02: Dada una solicitud sin motivo, o solo con espacios, entonces se rechaza y no se guarda nada.
- CA-03: Dada una venta que ya tiene una solicitud pendiente, cuando el cajero solicita de nuevo, entonces se rechaza (conflicto de tipo 409) y sigue existiendo una sola solicitud pendiente.
- CA-04: Dada una solicitud con archivo de evidencia, entonces la lista muestra el nombre del archivo; si no tiene, muestra «Sin evidencia».
- CA-05: Dada una solicitud pendiente, cuando el administrador aprueba o rechaza con motivo, entonces se registran estado, decisor, hora y motivo, y no cambian ni existencias ni dinero (P-07 no implementado).
- CA-06: Dada una decisión sin motivo, entonces se rechaza tanto para aprobar como para rechazar.
- CA-07: Dada una solicitud ya aprobada o rechazada, cuando cualquier administrador decide otra vez, entonces se rechaza y se conserva la primera decisión.
- CA-08: Dados dos administradores que deciden a la vez la misma solicitud pendiente, entonces se guarda exactamente una decisión y el otro recibe el error de ya decidida.
- CA-09: Dado que en una prueba la cuenta del solicitante tuviera el rol de administrador, cuando decide su propia solicitud, entonces se rechaza.
- CA-10: Dada una identidad de cajero, recepcionista, médico o paciente, cuando llama a un endpoint de decisión o de la cola, entonces se rechaza; dado un cajero, cuando lista las solicitudes de anulación, entonces aparecen solo las suyas.
- CA-11: Dada una sesión válida de administrador o cajero desde una dirección fuera de la red configurada del hospital (incluido un `X-Forwarded-For` falsificado), entonces todos los endpoints de esta especificación se rechazan (RN-21; RNF-03; D-41).
- CA-12: Dados pendientes de los tres tipos, cuando el administrador abre UI-A08, entonces aparecen primero los pendientes con sus folios, el filtro por tipo funciona y el conteo del inicio coincide con el de la lista.
- CA-13: Dada una descripción repetida hasta el umbral confirmado, entonces aparece una revisión con folio `REV`, el conteo y el periodo; por debajo, ninguna; tras revisarla, «Revisada» con motivo, revisor y hora.
- CA-14: Dada una incidencia de venta revisada sin motivo, entonces se rechaza; con motivo, sale del conteo de pendientes.
- CA-15: Dada la identidad de base de datos de la aplicación, entonces tiene solo `EXECUTE` sobre los procedimientos de solicitud y decisión y `SELECT` sobre las vistas de cola y de listas, sin `INSERT`, `UPDATE` ni `DELETE` sobre las tablas (D-51).

## Plan técnico y tareas

Pila: Node.js, TypeScript, Express y `mssql`; HTML, Tailwind CSS y TypeScript en el navegador (D-85). Existente: `espanol/DB/001`–`007` (tablas `solicitud_anulacion_venta`, `incidencia_venta`, vista `vw_revision_administrador` en `004_vistas.sql`, rol `rol_portal_paciente` en `006_permisos.sql`) y `app/server` (guarda `network.ts`, `errors.ts`, `db.ts`). Todo lo que sigue está planeado, nada existe.

- **Esquema (migración nueva posterior a 007):** `solicitud_anulacion_venta.folio varchar(20)` único con restricción `ANU-AAAA-NNNNNN`, a partir de una secuencia nueva (CAJ-12); columna del motivo de la decisión obligatoria cuando `estado <> 'pending'` (hoy `nota_decision` admite nulos); en `incidencia_venta`, motivo de revisión obligatorio al revisar y eliminación del valor `closed` (ADM-19); tabla nueva de revisiones de descripciones repetidas con folio `REV`, descripción normalizada, conteo, periodo, estado, revisor, hora y motivo (ADM-18). La función de folios y las secuencias pertenecen a la base compartida, no a este módulo. Los datos de prueba de `007` que restituyen existencias al aprobar deben alinearse con P-07 (pendiente); no existe tabla de bitácora de ventas, y si `solicitud_anulacion_venta` misma es la huella de auditoría (RN-17) está pendiente.
- **Procedimientos (nombres en español):** `usp_solicitar_anulacion_venta`, `usp_decidir_anulacion_venta` (lo posee administración), `usp_revisar_incidencia_venta`, `usp_cerrar_revision_servicio_personalizado`, más la rutina que abre una revisión de descripción repetida. Si el propietario responde la Q-1 del plan con la opción (b), se usa un actor de demostración configurado y el procedimiento vuelve a verificar el rol; de lo contrario, el actor sale de la sesión de SPEC-009.
- **Vistas:** `vw_admin_cola_revision` (amplía `vw_revision_administrador`), `vw_solicitudes_anulacion_caja` (solicitudes propias), `vw_admin_solicitud_anulacion` (detalle).
- **Endpoints:** `POST /api/cashier/void-requests`, `GET /api/cashier/void-requests`, `GET /api/admin/review`, `POST /api/admin/review/voids/:id/decision`, `POST /api/admin/review/sale-incidents/:id/review`; los prefijos de ruta quedan pendientes hasta elegir un esquema único. Todos pasan por `requireHospitalNetwork`.
- **Permisos:** un rol para el cajero y otro para el administrador, o el único rol existente, es decisión del propietario; en cualquier caso sin acceso a tablas (D-51).
- **Tareas:** (1) migración y datos de prueba; (2) procedimiento de solicitud y vistas del cajero; (3) procedimientos de decisión y de revisión; (4) vista de la cola y conteos; (5) endpoints y tipos del contrato; (6) los criterios anteriores como comprobaciones repetibles.

## Verificación y resultado

No ejecutada. Aquí se registrarán los casos corridos contra un SQL Server real, separando los datos simulados. Preguntas abiertas para el propietario: P-07 (efecto de una anulación aprobada), P-08 (evidencia y manejo de la receta en ventas), P-02 (entradas y ajustes de existencias), P-10 (sesiones); si la evidencia es obligatoria u opcional; si se puede anular la venta de otro cajero; el umbral de repetición; C-30 (incidencias de venta solo con datos de prueba); el almacenamiento y los límites de la evidencia; la tabla de auditoría de ventas; el registro de códigos de error.
