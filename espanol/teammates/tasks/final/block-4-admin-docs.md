# Bloque 4: front de administración y documentación final

> **Obligatorio antes de escribir código: lee [front-quality.md](../front-quality.md).** El HTML es solo un cascarón y toda la interfaz se construye en módulos TypeScript tipados. Un PR que rompa esa guía no se acepta.

## 1. Resumen

- Qué haces: (a) las 11 pantallas del lienzo "Administración" en la versión Final; (b) concilias los documentos con lo construido (sección 3 de [plans/2026-11-30-artifact-alignment.md](../../../plans/2026-11-30-artifact-alignment.md), 82 puntos, en los archivos en español); (c) actualizas los diagramas de casos de uso y de secuencia a todo el sistema.
- Tu rama: `final-4-admin-docs` (la crea el dueño desde `main`; todavía no existe en `origin` hasta que él la cree).
- Contexto: sistema web del Hospital Callejas, curso de Bases de Datos. La segunda entrega (2026-12-01) dejó la base de datos completa en español (`espanol/DB`, 49 tablas), el servidor y la API de agendar más vistas de solo lectura del personal, y un front de demostración donde solo "Agendar consulta" es Final. Todas las demás pantallas son Provisionales: una etiqueta de etapa junto al nombre del hospital lo dice (`FINAL_PAGES` en [layout.ts](../../../../app/web/src/ui/layout.ts), archivo del dueño).
- La entrega FINAL (fecha por anunciar) es el sistema completo de `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`.
- De qué dependes:
  - El dueño construye toda la base de datos, el servidor, la API y la seguridad, módulo por módulo, según [plans/2026-12-01-post-entrega-plan.md](../../../plans/2026-12-01-post-entrega-plan.md): M0 base compartida, M1 identidad, M2 personas, expedientes y horarios, M3 pago y ciclo de la cita, M4 llegada e inasistencias, M5 consulta, receta y seguimiento, M6 servicios, M7 caja, M8 administración, M9 seguridad.
  - Para cada módulo el dueño publica primero el contrato de la API (tipos en `app/shared/contract.ts` y rutas) CON datos falsos (`USE_MOCKS=true`), así el front nunca espera. Después llegan los procedimientos reales.
  - Tu módulo de API principal es M8 (administración: catálogos, cola de revisión, bitácoras y expedientes). Las cuentas de recepción de "Usuarios y empleados" son de M1. Tus pantallas también leen datos de M2 a M7.
  - Los diagramas y la conciliación de documentos se hacen sobre lo que los otros tres bloques construyen; puedes empezar con lo que ya existe y terminar cuando se junten sus PR.
- Quién depende de ti: nadie en código. Tu documentación y tus diagramas son lo que se entrega por escrito el día final. El dueño (con su agente) escribe las fuentes en inglés y corre `trace_check` al integrar; tú trabajas solo los archivos en español.
- Al final, todo el equipo hace pruebas del sistema completo y un ensayo; cada quien presenta su parte.

## 2. Qué entregas

Cada pantalla termina con su etiqueta de etapa en **Final**: pídelo en la descripción de tu PR con el formato "Peticiones al dueño" de la sección 4 del [README](README.md) (la etiqueta se cambia en `layout.ts`, que es del dueño).

### 2.1 Pantallas (lienzo "Administración")

Para todas las pantallas:

- [ ] Cascarón HTML sin estilos ni scripts en línea, interfaz en TypeScript con `el()`, sin `innerHTML`, sin `any`, sin `fetch` fuera de `api.ts` (según [front-quality.md](../front-quality.md)).
- [ ] Menú del lienzo: Inicio, Sección de revisión, Expedientes del hospital, Usuarios, Catálogos, Farmacia, Servicios, Incidencias de servicios, Bitácoras. El menú viene de `layout.ts` (del dueño): no lo construyes, pides sus enlaces en tu PR.
- [ ] Encabezado con el nombre y el identificador del administrador (ADM-00001 en el lienzo) y "Cerrar sesión": también viene de `layout.ts`; lo pides en tu PR. "Cerrar sesión" usa la función que el dueño agregue a `api.ts` (M1).
- [ ] Estados de carga, vacío y error con "Intentar de nuevo".
- [ ] Estado "Disponible solo desde la red del hospital": un solo componente en `app/web/src/admin/components/` que usan todas tus páginas. Cuando el servidor responde `OUTSIDE_HOSPITAL_NETWORK`, muestra ese título, los dos párrafos del lienzo y "Intentar de nuevo" (ADM-16). No se pierde lo ya guardado.
- [ ] Se usa a 320 px de ancho y con teclado.

Por pantalla (título de la página del lienzo, id de interfaz y archivo; toda página nueva empieza con `admin-` para no chocar con otro bloque, regla de nombres del [README](README.md)):

- [ ] **"Inicio y revisión · 1 · Inicio"** (UI-A01, Inicio del administrador), `admin.html` (existe): "Pendientes de revisión" con los elementos y el botón "Ir a la sección de revisión"; estado vacío "No hay solicitudes por revisar"; "Resumen administrativo (propuesta)" con ocho tarjetas de cifras de solo lectura que enlazan a su pantalla (ADM-33); la nota de que la sección de revisión solo tiene dos tipos de solicitud. El conteo coincide con los elementos listados (ADM-30).
- [ ] **"Inicio y revisión · 2 · Sección de revisión"** (UI-A08), `admin-revision.html`: filtro por tipo (Todos, Anulaciones de venta, Incidencias y revisiones de servicios), conteo, lista de solicitudes de anulación con "Revisar", lista de incidencias y revisiones con "Ver en Incidencias de servicios", cuadro de decisión con "Motivo (obligatorio)" y "Registrar revisión", estado vacío. La decisión se guarda con tu nombre y la hora.
- [ ] **"Inicio y revisión · 3 · Anulación de venta"** (UI-A08, Solicitud de anulación de venta), `admin-anulacion.html?folio=` (el parámetro lo define el contrato): datos de la venta (folio, fecha, cliente, conceptos, total), datos de la solicitud (solicitante, motivo, evidencia, estado), botones "Aprobar anulación" y "Rechazar solicitud" con motivo obligatorio, y la decisión registrada. La venta nunca se modifica.
- [ ] **"Inicio y revisión · 4 · Expedientes del hospital"** (UI-A09), `admin-expedientes.html`: búsqueda por nombre, folio o correo; filtro por tipo de registro (Pacientes, Clientes sin cuenta, Citas, Recetas, Servicios y resultados, Pagos, Ventas); solo lectura, sin botones que modifiquen datos. Muestra consultas cerradas, recetas y resultados (UI-A09); una consulta en curso aparece solo como "Consulta en curso — visible solo para el médico asignado", sin contenido, y tampoco se muestra lo autoguardado de una consulta incompleta (D-30, D-42). Los datos de salud muestran su fuente ("Reportado por el paciente" o "Registrado en consulta", ADM-34); estado "No se encontró ningún registro".
- [ ] **"Inicio y revisión · 5 · Bitácoras"** (UI-A06), `admin-bitacoras.html`: tres bitácoras (Estatus de citas, Historial de citas médico–paciente, Actividad y cuentas) con periodo, filtros por estatus, tipo de movimiento y actor, búsqueda, conteo, orden del más reciente al más antiguo, estado "No hay registros con estos filtros" con "Quitar filtros". Solo lectura; nunca muestra contenido clínico (ADM-27).
- [ ] **"Usuarios y catálogos · 1 · Usuarios y empleados"** (UI-A02), `admin-usuarios.html`: búsqueda por nombre o identificador, filtros de rol y estado, tabla de cuentas del personal con identificador institucional e historial ("Ver historial"). Solo aquí se crean ("Crear cuenta de recepción"), se desactivan y se reactivan cuentas de recepción (D-47); las de médico y caja se ven en solo lectura; la cuenta propia dice "Usted" y no tiene acciones (D-71). Error "No se pudo desactivar la cuenta" con "Actualizar la lista". Técnicos no aparecen (ADM-32). API: M1.
- [ ] **"Usuarios y catálogos · 2 · Catálogos"** (UI-A03), `admin-catalogos.html`: turnos (referencia fija), especialidades y costos, consultorios, horarios de trabajo. D-62 permite crear, editar y activar o desactivar especialidades, pero el lienzo solo muestra "Cambiar costo (propuesta)" (ADM-09): construye las acciones que el dueño publique en el contrato. "Quitar bloque" con rechazo cuando hay una cita futura es una regla propuesta del lienzo (ADM-11): se construye solo si el dueño la publica, con el mensaje del lienzo.
- [ ] **"Usuarios y catálogos · 3 · Farmacia"** (UI-A04), `admin-farmacia.html`: búsqueda, filtros de receta y existencias, tabla (medicamento, unidad de venta, fracción del artículo 226, antibiótico, precio, existencias), "Movimientos" de existencias (ventas, entradas, ajustes con motivo; no se modifican ni se borran), estado "Sin resultados".
- [ ] **"Usuarios y catálogos · 4 · Servicios"** (UI-A05), `admin-servicios.html`: búsqueda, filtro de alcance (Todos, Generales, una por especialidad) y de "En línea / Solo en el hospital", catálogo de 31 servicios con precio, "Agregar servicio" y "Editar", nota del "Servicio personalizado" a $100.00 MXN.
- [ ] **"Usuarios y catálogos · 5 · Editar servicio"** (UI-A07), `admin-editar-servicio.html?id=`: formulario con nombre y precio obligatorios (dos decimales), descripción, alcance, especialidades vinculadas (al menos una), banderas de reserva y pago, "Guardar" y "Volver al catálogo". Si viene de una revisión, la muestra (por ejemplo REV-2026-000005). Los errores se ven junto al campo y lo escrito no se pierde.
- [ ] **"Usuarios y catálogos · 6 · Incidencias de servicios"** (UI-A07), `admin-incidencias.html`: "Servicios realizados sin pagar" con filtros (revisión y periodo), estado y acción; "Descripciones repetidas de Servicio personalizado" con "Crear servicio con esta descripción" y "Revisar"; las decisiones se toman en la Sección de revisión.

### 2.2 Documentación y diagramas

- [ ] Cada uno de los 82 puntos de la sección 3 del plan de alineación está marcado (lista en el paso 5): "Hecho", con el cambio escrito en el archivo en español que le toca, o "Para el dueño", con el motivo en tu PR.
- [ ] El diagrama de casos de uso (`casos-de-uso-es.xml`) cubre todo el sistema: el Visitante y los 5 roles, más la Pasarela de pagos y el Sistema (tareas programadas), con una página por actor principal y una tabla de texto de actores y casos de uso en el README de esa carpeta.
- [ ] Los diagramas de secuencia cubren los flujos principales del sistema completo (lista en el paso 6), cada uno con sus flujos de error; un flujo no construido se lista en tu PR en lugar de dibujarse.
- [ ] Todo XML abre en <https://app.diagrams.net> sin error.

## 3. Mapa de recursos

Lienzo "Administración" (cualquiera con el enlace puede abrirlo): <https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL>

Otros lienzos, solo para entender la relación con tu parte: Acceso al sistema <https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs>, Paciente <https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW>, Médico <https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK>, Recepción <https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1>, Caja <https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu>.

Páginas del lienzo "Administración" (los títulos exactos):

```text
Inicio y revisión · 1 · Inicio                          UI-A01   admin.html
Inicio y revisión · 2 · Sección de revisión             UI-A08   admin-revision.html
Inicio y revisión · 3 · Anulación de venta              UI-A08   admin-anulacion.html
Inicio y revisión · 4 · Expedientes del hospital        UI-A09   admin-expedientes.html
Inicio y revisión · 5 · Bitácoras                       UI-A06   admin-bitacoras.html
Usuarios y catálogos · 1 · Usuarios y empleados         UI-A02   admin-usuarios.html
Usuarios y catálogos · 2 · Catálogos                    UI-A03   admin-catalogos.html
Usuarios y catálogos · 3 · Farmacia                     UI-A04   admin-farmacia.html
Usuarios y catálogos · 4 · Servicios                    UI-A05   admin-servicios.html
Usuarios y catálogos · 5 · Editar servicio              UI-A07   admin-editar-servicio.html
Usuarios y catálogos · 6 · Incidencias de servicios     UI-A07   admin-incidencias.html
```

Árbol de archivos (rutas desde la raíz del repositorio):

```text
LEES (no se editan)
  teammates/tasks/front-quality.md                    guía de calidad obligatoria
  teammates/tasks/final/README.md                     reglas comunes, nombres de páginas y peticiones al dueño
  teammates/tasks/setup-demo.md, app/README.md        instalación y arranque
  app/shared/contract.ts                              tipos de la API (del dueño)
  app/web/src/api.ts                                  cliente tipado (del dueño)
  app/web/src/ui/dom.ts, format.ts, layout.ts         ayudantes, encabezado y menú (del dueño)
  app/web/src/style.css                               tema Tailwind (del dueño)
  espanol/docs/04-view-design.md                      UI-A01 a UI-A09
  espanol/docs/briefs/admin-review-records.md         brief de revisión y expedientes
  espanol/docs/briefs/admin-users-catalogs.md         brief de usuarios y catálogos
  espanol/specs/016-sale-void-request-and-review-queue.md   SPEC-016
  espanol/specs/017-administrator-catalogs.md               SPEC-017
  espanol/specs/018-administrator-audit-logs-and-records.md SPEC-018
  espanol/specs/011-reception-records-staff-and-schedules.md SPEC-011 (cuentas de recepción)
  espanol/plans/2026-12-01-post-entrega-plan.md       orden de módulos M0 a M9

EDITAS
  app/web/admin.html                                  cascarón de Administración (Inicio)
  app/web/src/admin/**                                main.ts, state.ts, view.ts, errors.ts, components/
  espanol/docs/00-context.md, 02-requirements.md, 03-business-rules.md,
  espanol/docs/04-view-design.md                      solo lo que pide cada punto (paso 5)
  espanol/docs/07-data-model.md                       solo notas en texto; nunca las tablas del diccionario
                                                      ni el bloque generado er-relationships
  espanol/specs/*.md y espanol/docs/briefs/*.md       solo lo que pide cada punto
  espanol/plans/2026-11-30-artifact-alignment.md      solo para marcar un punto
  espanol/diagramas/casos-de-uso-es/casos-de-uso-es.xml y README.md
  espanol/diagramas/secuencia-es/*.xml

CREAS
  app/web/src/admin/<pantalla>/        una subcarpeta por página (por ejemplo usuarios/, catalogos/)
  app/web/admin-revision.html, admin-anulacion.html, admin-expedientes.html, admin-bitacoras.html,
    admin-usuarios.html, admin-catalogos.html, admin-farmacia.html, admin-servicios.html,
    admin-editar-servicio.html, admin-incidencias.html       cada una un cascarón
  espanol/diagramas/secuencia-es/secuencia-<flujo>-es.xml   diagramas nuevos
```

Identificadores que vas a citar: UI-A01 a UI-A09, SPEC-011 y SPEC-016 a SPEC-018, los módulos M1 y M8 del plan, y los puntos ACC/PAC/MED/REC/CAJ/ADM de la sección 3 del plan de alineación.

Módulo de API de tus pantallas: **M8 administración** (catálogos, cola de revisión, bitácoras y expedientes, decisiones de anulación; SPEC-016, SPEC-017, SPEC-018); las cuentas de recepción son de **M1**. Ya existe `GET /api/staff/admin-review` (`api.adminReview()`, tipo `AdminReviewItem` en `contract.ts`). Las demás rutas y tipos los publica el dueño con datos falsos antes de hacerlas reales: no las inventes, espéralas en `contract.ts` o pídelas.

## 4. Archivos que puedes tocar y los que NO

Puedes tocar:

- `app/web/admin.html`, las páginas nuevas `app/web/admin-*.html` y todo `app/web/src/admin/**`.
- Los archivos en español de `espanol/docs/`, `espanol/specs/`, `espanol/docs/briefs/`, el plan de alineación (solo para marcar puntos) y `espanol/diagramas/` indicados arriba.

NO toques:

- `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts`, `app/web/src/ui/**`, `app/web/src/style.css`, `app/web/src/shared/session.ts`, `app/vite.config.ts`, `app/package.json`, `app/package-lock.json` y `espanol/DB/**` (son del dueño).
- Las fuentes en inglés (`docs/`, `specs/`, `plans/`, `teammates/`): las escribe el dueño con su agente. Tampoco los lienzos de Claude Design, que solo corrige el dueño.
- Las páginas y carpetas de otros bloques: `index.html`, `agendar.html`, `comprobante.html`, `mis-citas.html`, las páginas nuevas del paciente y sus carpetas (bloque 1); `medico.html`, las páginas nuevas del médico, las de acceso y sus carpetas (bloque 2); `recepcion*.html`, `caja*.html`, `app/web/src/recepcion/**` y `caja/**` (bloque 3).
- `.env`, `node_modules/`, `dist/` (nunca se suben).
- Nunca generes imágenes de diagramas: los diagramas son solo XML de draw.io.

Si necesitas una página nueva en el menú, un campo nuevo de la API o una ruta nueva: pídelo en la descripción de tu PR con el formato "Peticiones al dueño" del README. Cada página nueva se pide en el primer PR que la trae: el dueño la agrega a `vite.config.ts` y su enlace a `layout.ts`; sin eso no entra en `npm run build` ni en `npm start`. No agregues dependencias de npm.

## 5. Paso a paso

El orden sigue los módulos de la API del dueño. Trabaja con datos falsos hasta que el dueño avise que un módulo ya está en vivo. M8 está en una de las últimas fases del plan del dueño: empieza por lo que no espera (el aviso de red, "Usuarios y empleados" con M1, los puntos de la sección 3.5 y las tablas del README de casos de uso) y pide pronto al dueño el contrato de M8 con datos falsos.

1. Prepara el entorno con [setup-demo.md](../setup-demo.md) y `app/README.md`. Cuando termines, corre `npm run dev` y abre <http://localhost:5173/admin.html>. Se queda `USE_MOCKS=true`.
2. Lee [front-quality.md](../front-quality.md), abre el lienzo "Administración" y revisa cada página. Mira cómo está hecho `app/web/src/admin/` hoy: solo muestra la tabla de revisión (`components/review-table.ts`) y un bloque "Vista provisional" (`components/provisional.ts`) que tú retiras al final.
3. Pantallas en orden de módulo. Cada página nueva: un cascarón `app/web/admin-<pantalla>.html` (copia `admin.html` y cambia el `title` y el `src`, por ejemplo `/src/admin/usuarios/main.ts`) y su subcarpeta `app/web/src/admin/<pantalla>/` con `main.ts`, `state.ts`, `view.ts`, `errors.ts` y `components/`; primero con datos falsos.
   1. M1 identidad: el componente del aviso "Disponible solo desde la red del hospital" que usan todas tus páginas, y "Usuarios y empleados" (UI-A02: crear, desactivar y reactivar cuentas de recepción, D-47). El encabezado y "Cerrar sesión" vienen de `layout.ts`: pídelos. Hasta que el login esté en vivo, el actor es el de demostración (D-87). Cuando el dueño publique las sesiones, agrega el estado "Su sesión venció" del lienzo, que conserva lo ya guardado (PAC-37, ADM-16).
   2. M8 catálogos: "Catálogos" (UI-A03), "Farmacia" (UI-A04), "Servicios" (UI-A05) y "Editar servicio" (UI-A07).
   3. M8 cola de revisión: "Inicio" (UI-A01), "Sección de revisión" y "Anulación de venta" (UI-A08), e "Incidencias de servicios" (UI-A07). Las solicitudes de anulación nacen en caja (M7, bloque 3).
   4. M8 bitácoras y expedientes: "Expedientes del hospital" (UI-A09) y "Bitácoras" (UI-A06). Sus filas salen de M2 a M7 y se llenan con datos reales conforme el dueño pone en vivo esos módulos. Una consulta en curso nunca se muestra.
   5. M9 seguridad: prueba con el dueño las respuestas de "no autorizado" y "fuera de la red del hospital" en cada pantalla.
4. Cada pantalla se hace así: contrato del dueño, luego tu `state.ts` (estados: cargando, listo, vacío, error), `view.ts` con `el()`, `main.ts` que llama a `api.<función>()`, y por último los textos exactos del lienzo. Si falta una función en `api.ts`, pídela al dueño.
5. Conciliación de documentos, punto por punto (82 puntos). Para cada uno:
   1. Abre [espanol/plans/2026-11-30-artifact-alignment.md](../../../plans/2026-11-30-artifact-alignment.md) y busca el ID en la sección 3 (usa la búsqueda del navegador o `grep -n "ADM-11" espanol/plans/2026-11-30-artifact-alignment.md`). PAC-37 y ADM-16 comparten una fila.
   2. Lee la fila completa: lo que dice el lienzo, lo que dicen hoy los documentos, el impacto en la base de datos y la columna "Documentos por actualizar".
   3. Comprueba qué se construyó de verdad (abre la pantalla en tu equipo o el PR del bloque que la hizo).
   4. Edita el archivo en español de esa columna (`espanol/docs/...`, `espanol/specs/...`, `espanol/docs/briefs/...`) para que diga lo que se construyó: filas UI-*, RF-*, RN-*, criterios de SPEC-* y notas que describen lo construido. No cambies lo que decide una decisión confirmada ni vuelvas propuestas en decisiones.
   5. Estas partes son del dueño: no las aplicas, las anotas en tu PR con el motivo. Crear un D-* nuevo o renumerar (MED-26: su "la siguiente libre es D-87" ya no vale, D-87 a D-90 existen); resolver una pregunta abierta P-* (ACC-21 con P-09, CAJ-25 con P-26, cualquier "si se decide"); cambiar lo que decide un D-*; corregir un lienzo; las tablas del diccionario, el bloque generado `er-relationships` y cualquier cambio de columnas de `07-data-model.md`.
   6. No renumeres ni inventes identificadores (D-*, RF-*, RN-*, UI-*, SPEC-*): solo cita los que ya existen. Los puntos de la sección 3.5 no cambian documentos: márcalos hechos si el lienzo ya se corrigió o si la lectura elegida está en la sección 4 del plan; si no, van para el dueño.
   7. Marca el punto en el plan, al final de la celda "Documentos por actualizar" (este archivo de tarea no se edita: copia la lista de abajo en la descripción de tu PR y márcala ahí): `Hecho <fecha> (<tu usuario>)`, o `Para el dueño <fecha> (<tu usuario>): <motivo>` si queda una parte del paso 5.5. Así nadie repite trabajo.
   8. El dueño y su agente escriben después las fuentes en inglés y corren `python3 scripts/trace_check.py`. Tú no lo corres.

**3.1 Decisiones y preguntas abiertas (`docs/00-context.md`) - 21 puntos**

- [ ] ACC-06
- [ ] ACC-08
- [ ] ACC-09
- [ ] ACC-21
- [ ] PAC-19
- [ ] PAC-23
- [ ] PAC-25
- [ ] PAC-37
- [ ] ADM-16
- [ ] MED-05
- [ ] MED-20
- [ ] MED-21
- [ ] MED-26
- [ ] REC-11
- [ ] REC-20
- [ ] REC-22
- [ ] REC-34
- [ ] REC-35
- [ ] CAJ-25
- [ ] ADM-17
- [ ] ADM-34

**3.2 Requisitos y reglas de negocio (`docs/02-requirements.md`, `docs/03-business-rules.md`) - 12 puntos**

- [ ] PAC-27
- [ ] PAC-40
- [ ] MED-09
- [ ] MED-19
- [ ] REC-24
- [ ] REC-32
- [ ] REC-36
- [ ] REC-45
- [ ] CAJ-04
- [ ] CAJ-09
- [ ] CAJ-18
- [ ] ADM-11

**3.3 Vistas (`docs/04-view-design.md`) - 32 puntos**

- [ ] ACC-12
- [ ] ACC-19
- [ ] PAC-02
- [ ] PAC-17
- [ ] PAC-18
- [ ] PAC-29
- [ ] PAC-30
- [ ] PAC-31
- [ ] PAC-36
- [ ] PAC-38
- [ ] MED-22
- [ ] MED-23
- [ ] REC-12
- [ ] REC-16
- [ ] REC-33
- [ ] REC-40
- [ ] REC-41
- [ ] REC-42
- [ ] REC-43
- [ ] CAJ-08
- [ ] CAJ-10
- [ ] CAJ-15
- [ ] CAJ-17
- [ ] CAJ-21
- [ ] CAJ-22
- [ ] CAJ-26
- [ ] ADM-06
- [ ] ADM-08
- [ ] ADM-09
- [ ] ADM-27
- [ ] ADM-32
- [ ] ADM-33

**3.4 Especificaciones y briefs (`specs/`, `docs/briefs/`) - 2 puntos**

- [ ] ACC-07
- [ ] ACC-10

**3.5 Solo texto del canvas (sin cambio en documentos) - 15 puntos**

- [ ] ACC-14
- [ ] ACC-22
- [ ] PAC-12
- [ ] PAC-32
- [ ] PAC-33
- [ ] PAC-34
- [ ] PAC-35
- [ ] PAC-39
- [ ] MED-08
- [ ] MED-25
- [ ] ADM-07
- [ ] ADM-29
- [ ] ADM-30
- [ ] ADM-31
- [ ] ADM-35

6. Diagramas de casos de uso y de secuencia, para todo el sistema:
   1. Abre `espanol/diagramas/casos-de-uso-es/README.md` y `casos-de-uso-es.xml`. Hoy tienen 7 páginas, una por la vista general y una por cada pantalla de inicio. Primero actualiza las tablas de texto del README (actores y casos de uso por rol) con las pantallas y funciones de todos los lienzos; el XML se deriva de esas tablas. Quita del README la fila `diagramas/png/` (no existe y los diagramas nunca se exportan a imagen) y agrega cada secuencia nueva a su tabla de contenido.
   2. En `casos-de-uso-es.xml` agrega una página por actor principal con todos sus casos de uso: Visitante y los 5 roles (Paciente, Médico, Recepcionista, Cajero y Administrador), más la Pasarela de pagos y el Sistema (tareas programadas) como actores secundarios. Usa `«include»`, `«extend»` y generalización como en las páginas actuales.
   3. En `espanol/diagramas/secuencia-es/` hay dos secuencias (agendar cita y llegada a recepción). Agrega estas, cada una en su archivo `secuencia-<flujo>-es.xml`, con sus flujos de error: iniciar sesión y sesión vencida, cancelar cita y reembolso, consulta con autosave y cierre de la receta, solicitud de cancelación del médico, venta de medicamentos en caja, anulación de venta y su revisión por el administrador, compra de un servicio y su resultado, alta de una cuenta de recepción por el administrador. Lo que no esté construido de verdad no se dibuja: lístalo en tu PR con el motivo.
   4. Cada archivo es draw.io XML sin comprimir, sin imágenes. No exportes a PNG ni a PDF.
   5. Abre cada XML en <https://app.diagrams.net> (Archivo, Abrir de, Dispositivo) y comprueba que no marca error y que no se encima ningún texto.
7. Cuando una pantalla cumpla su lista y esté probada, pide en tu PR que el dueño la ponga en Final (`FINAL_PAGES`). En tu último PR de pantallas retira tú el bloque "Vista provisional": borra `app/web/src/admin/components/provisional.ts` y su uso en `app/web/src/admin/view.ts` (están en tu carpeta).

## 6. Cómo probar

Para el front:

```bash
cd app
npm install
npm run typecheck
npm run build
npm run dev          # desarrollo, http://localhost:5173/admin.html
```

Una página nueva abre en `npm run dev` (por ejemplo <http://localhost:5173/admin-usuarios.html>) aunque aún no esté en `vite.config.ts`. Demostración (todo junto): `npm run build` y luego `npm start`, en <http://localhost:3000/admin.html>; ahí solo aparecen las páginas que el dueño ya agregó.

Comprobaciones por pantalla:

1. Con `USE_MOCKS=true` se ve el estado normal.
2. Error: abre las herramientas del navegador (F12), pestaña Red, clic derecho en la petición `/api/...` y "Bloquear URL de la solicitud"; recarga, quita el bloqueo y presiona "Intentar de nuevo".
3. Busca algo que no existe para ver el estado vacío.
4. Red del hospital: en `app/.env` pon `HOSPITAL_NETWORK_CIDRS=10.0.0.0/8` y reinicia `npm run dev`; las rutas del personal responden `OUTSIDE_HOSPITAL_NETWORK` y debe verse el aviso. Al terminar regresa `127.0.0.1/32,::1/128`.
5. Reduce la ventana a 320 px y navega solo con el teclado (Tab, Enter, Escape).
6. En las pantallas de decisión (anulación, revisión), el motivo vacío debe bloquear el envío con un mensaje junto al campo.
7. Cuando el dueño anuncie un módulo en vivo, cambia a `USE_MOCKS=false` y repite.

Antes del PR, todo el "Definition of done" de la sección 5 de [front-quality.md](../front-quality.md). Su revisión de cascarones solo acepta `/src/<carpeta>/main.ts`; para tus páginas usa esta, que acepta `/src/admin/<pantalla>/main.ts` (desde `app/`, ninguno de los dos comandos debe imprimir nada):

```bash
grep -HnviE '^[[:space:]]*(<!doctype html>|<html lang="es">|</html>|</?head>|</?body>|<meta charset="utf-8" ?/?>|<meta name="viewport" content="[^"]*" ?/?>|<title>[^<]*</title>|<div id="app"></div>|<script type="module" src="/src/admin(/[a-z-]+)?/main\.ts"></script>)?[[:space:]]*$' web/admin*.html
grep -L '<div id="app"></div>' web/admin*.html
```

Para la documentación: abre cada archivo que editaste y revisa que los enlaces relativos abren; el dueño corre `trace_check` después. Para los diagramas: ábrelos en diagrams.net.

## 7. Git para tu rama

La rama `final-4-admin-docs` la crea el dueño desde `main`.

```bash
git fetch origin
git checkout final-4-admin-docs
git pull origin final-4-admin-docs
```

Trabaja en commits pequeños, con mensaje en español (agrega cada página nueva por su nombre):

```bash
git status
git add app/web/admin.html app/web/admin-usuarios.html app/web/src/admin
git commit -m "Agregar la pantalla de usuarios del administrador"
git add espanol/docs espanol/specs espanol/plans/2026-11-30-artifact-alignment.md
git commit -m "Conciliar los puntos 3.1 de la alineación con lo construido"
git add espanol/diagramas
git commit -m "Actualizar los casos de uso y las secuencias al sistema completo"
git push origin final-4-admin-docs
```

Para traer lo nuevo de `main` (sin rebase ni force), desde la raíz del repositorio:

```bash
git fetch origin
git merge origin/main
cd app && npm run typecheck && npm run build
```

Abre un PR a `main` en GitHub. Otro compañero lo revisa. Antes de abrirlo, `npm run typecheck` y `npm run build` deben pasar. Nunca subas `.env`, `node_modules` ni `dist`. No uses `git push --force` ni `git rebase`.

En la descripción del PR, con el formato "Peticiones al dueño" del README: páginas nuevas para el menú y para `vite.config.ts`, el encabezado y el menú de administración, campos o rutas que necesitas, las etiquetas que deben pasar a Final, los puntos "Para el dueño" con su motivo y las secuencias que no se dibujaron.

## 8. Si usas IA

Si usas un chatbot gratuito, pégale el prompt de abajo y los archivos que lee (`front-quality.md`, la página del lienzo en texto, `contract.ts`, `api.ts` y el archivo que vas a cambiar). Pega un solo archivo o pantalla a la vez.

```text
Eres mi asistente para construir una pantalla del front del Hospital Callejas (Node + TypeScript + Express; front con HTML, Tailwind CSS v4 y TypeScript, con Vite).
Antes de escribir nada, lee el archivo teammates/tasks/front-quality.md que te pego y el texto de la página del lienzo "Administración" que voy a pegar. Si falta alguno, pídemelo y no inventes.
Reglas:
- El HTML es solo un cascarón; toda la interfaz va en módulos TypeScript con el ayudante el().
- Sin innerHTML, sin any, sin fetch fuera de app/web/src/api.ts, sin estilos ni scripts en línea.
- Usa los tokens del tema de Tailwind; etiquetas y fieldset en los formularios; que funcione a 320 px y con teclado.
- Textos de la interfaz en español, exactos como en el lienzo. Código, identificadores y comentarios en inglés.
- Toca solo estos archivos: app/web/admin.html, las páginas nuevas app/web/admin-*.html y app/web/src/admin/**. No toques el servidor, contract.ts, api.ts, ui/**, style.css, vite.config.ts ni package.json. El encabezado y el menú vienen de ui/layout.ts: no los construyas.
- No agregues dependencias de npm.
- Si necesitas un campo o una ruta de la API que no existe en contract.ts, dímelo en lugar de inventarla.
Al terminar, muéstrame la salida completa de "npm run typecheck" y de "npm run build" (desde la carpeta app). Si fallan, corrígelos antes de entregar.
```

Para la documentación y los diagramas, pega este otro prompt:

```text
Edita únicamente los archivos en español que te pegue (espanol/docs, espanol/specs, espanol/plans, espanol/diagramas).
No renumeres ni inventes identificadores, no crees D-* nuevos, no resuelvas preguntas abiertas P-*, no conviertas propuestas en decisiones y no cambies lo que decide una decisión confirmada; si algo lo pide, dímelo. En 07-data-model.md no toques las tablas del diccionario ni el bloque er-relationships.
Los diagramas son XML de draw.io sin comprimir, sin imágenes, derivados de las tablas de texto del README. Devuélveme el XML completo.
```

Herramientas de Claude Code, si tu plan las tiene:

- Advisor: <https://code.claude.com/docs/en/advisor>, se activa con `/advisor opus`.
- `/code-review` antes de abrir tu PR.
- Claude Ship: <https://claude.com/resources/articles/introducing-claude-ship>, comando `/ship`; solo en planes Team o Enterprise.
- Claude Security: <https://code.claude.com/docs/en/claude-security>, comando `/claude-security scan my branch`; requiere un plan de pago y gasta muchos tokens.

Con un chatbot gratuito, nada de esto está disponible: usa el prompt de arriba y pega los archivos.

## 9. Errores comunes

- Inventar rutas o campos de la API. Espera el contrato del dueño o pídelo.
- Usar `innerHTML`, `any` o `fetch` en una pantalla. El PR se rechaza.
- Poner texto de la interfaz en inglés, o código en español.
- Mostrar una consulta en curso (o lo autoguardado de una consulta incompleta) en Expedientes o Bitácoras, o contenido clínico en Bitácoras. Expedientes sí muestra consultas cerradas, recetas y resultados.
- Dar botones de editar en Expedientes o Bitácoras: son de solo lectura.
- Dejar que el administrador cree cuentas de médico, caja o administrador. Solo crea, desactiva y reactiva cuentas de recepción.
- Marcar un punto de la conciliación como hecho sin haber editado el archivo que le toca, o aplicar tú una parte que es del dueño (paso 5.5).
- Cambiar un archivo en inglés. Esos los escribe el dueño.
- Dibujar un diagrama en imagen. Solo XML de draw.io.
- Mostrar un flujo en un diagrama que no se construyó.
- Tocar `layout.ts`, `vite.config.ts` o `contract.ts`, o construir tu propio encabezado o menú. Pide el cambio en el PR.
- Resolver un conflicto de Git con `--force` o `rebase`. Pide ayuda y usa `git merge origin/main`.
- Subir `.env`, `node_modules` o `dist`.
