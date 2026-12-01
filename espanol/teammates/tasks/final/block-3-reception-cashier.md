# Bloque 3 (entrega final): Front de recepción y caja

> **Obligatorio: antes de escribir código, lee [front-quality.md](../front-quality.md).** El HTML es solo un cascarón y toda la interfaz se construye en módulos TypeScript tipados. Un PR que rompa esa guía no se fusiona.

## 1. Resumen

- Qué haces: todas las pantallas de los lienzos Recepción (15 páginas) y Caja (5 páginas), conectadas al API del dueño.
- Tu rama: `final-3-recepcion-caja`. La crea el dueño desde `main`; no la crees tú.
- Contexto: sistema web del Hospital Callejas, curso de Bases de Datos. En la segunda entrega solo "Agendar consulta" quedó en Final; las demás pantallas son Provisional. En la entrega final (fecha por anunciar) todo el sistema debe estar completo, como pide `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`.
- Reparto: el dueño construye toda la base de datos, el servidor, el API y la seguridad, módulo por módulo. Tú construyes el front de recepción y caja. Hay 4 bloques de front:
  - Bloque 1: Front del paciente (`final-1-paciente`).
  - Bloque 2: Front del médico y acceso (`final-2-medico-acceso`).
  - Bloque 3: este (`final-3-recepcion-caja`).
  - Bloque 4: Front de administración y documentación final (`final-4-admin-docs`).
- De qué dependes:
  - Del dueño: por cada módulo publica primero el contrato del API (tipos en `app/shared/contract.ts` y rutas) con datos falsos (`USE_MOCKS=true`), para que no esperes; después publica los procedimientos reales y lo anuncia.
  - Orden de los módulos que te tocan: M2 (personas, expedientes y horarios, incluida la cita que recepción agenda a nombre del paciente y el registro de clientes sin cuenta), M3 (cancelaciones), M4 (llegadas e inasistencias), M5 (consultas incompletas y citas sin costo de reposición o seguimiento, para las páginas R08), M6 (servicios del mismo día) y M7 (caja: ventas, tickets, verificación de receta, solicitudes de anulación).
  - De la base visual ya hecha: `app/web/src/ui/**` y `app/web/src/style.css` (del dueño).
- Quién depende de ti: el bloque 4 lee tus pantallas para actualizar los diagramas de casos de uso y secuencia, y el ensayo final usa tus pantallas.
- La compra y el cobro de servicios dentro del hospital están **en pausa** hasta que el dueño responda las preguntas C-01, C-02 y C-27 de la sección 4 de [la alineación de lienzos](../../../plans/2026-11-30-artifact-alignment.md). Eso abarca la página "Servicios y cancelaciones · 1 · Compra de servicios" (UI-R07), la lista "Compras de servicios por cobrar" de "1 · Inicio de caja" (UI-K01) y la parte de servicios de "2 · Venta" (UI-K03). Construye esas partes solo con datos falsos y déjalas en Provisional hasta que el dueño avise.
- Al final, todo el equipo hace pruebas del sistema completo y un ensayo, y cada persona presenta su parte.

## 2. Qué entregas

Cada pantalla termina con su etiqueta de etapa en Final. La etiqueta (al lado del nombre del hospital) sale de `FINAL_PAGES` en `app/web/src/ui/layout.ts`, que es del dueño: cuando una pantalla cumpla su lista, escribe en la descripción del PR "Pedir al dueño: agregar /<página>.html a FINAL_PAGES". Los nombres de página HTML de abajo son sugeridos; toda página nueva empieza con `recepcion-` o `caja-` para que nunca choque con las de otro bloque (el bloque 1 ya usa `servicios.html`). Las páginas nuevas también las agrega el dueño a `app/vite.config.ts` y sus enlaces de navegación a `layout.ts` (pídelo en el PR). El parámetro `?folio=` o `?id=` del nombre de página también es sugerido: usa el que defina el contrato del módulo.

Criterios comunes a todas las pantallas (cada una los cumple además de los suyos):

- [ ] El `.html` es un cascarón (`<div id="app"></div>` y un `<script type="module">`), sin script en línea, `style=` ni `on*`.
- [ ] La interfaz está en `main.ts`, `state.ts`, `view.ts` y `components/` de la carpeta de la página (`app/web/src/recepcion/<página>/` o `app/web/src/caja/<página>/`, sección 5); sin `innerHTML`, sin `any`, sin `fetch` fuera de `api.ts`.
- [ ] Estados de carga, vacío, error (con "Intentar de nuevo") y éxito; los textos de error son los `message` en español del API.
- [ ] Se ve bien desde 320 px; todo campo tiene etiqueta; los grupos de opciones usan `fieldset` y `legend`; los mensajes de estado van en un solo elemento `aria-live`; el foco es visible y todo se maneja con teclado.
- [ ] Horas en 12 horas (`9:00 a. m.`), dinero como `$850.00 MXN`, fechas completas, todo con `ui/format.ts`; texto de la interfaz en español.
- [ ] Solo funciona desde la red del hospital; si el servidor lo rechaza, la pantalla muestra el mensaje del API (el lienzo muestra "Disponible solo desde la red del hospital" con "Intentar de nuevo").
- [ ] `npm run typecheck` y `npm run build` pasan; capturas (escritorio y 320 px) en el PR.

### 2.1 Recepción (lienzo Recepción)

Recepción no cobra ni ejecuta reembolsos y no ve recetas, expedientes clínicos ni resultados de servicios. Ninguna pantalla debe mostrarlos. Si los documentos y el lienzo no coinciden, gana el lienzo (D-86).

- [ ] **"Inicio y llegadas · 1 · Inicio"** (UI-R01), `recepcion.html` (ya existe): "Llegadas por registrar" con su ventana ("Registro de llegada disponible de 9:45 a. m. a 10:15 a. m." para una cita a las 10:00 a. m.); "Citas con «No acudió» de hoy", que marca el sistema (solo lectura, con "Crear reposición sin costo"); "Consultas incompletas con seguimiento" con "Crear cita de seguimiento sin costo"; "Solicitudes de cancelación" pendientes de médicos; "Agenda de hoy" por turno; el botón "Registrar compra de servicios" (lleva a la página R07, en pausa). La versión provisional ya lee `GET /api/staff/reception-follow-up` (`api.receptionFollowUp()`): reutiliza lo que coincida con el lienzo. API: M4, M3 y M5.
- [ ] **"Inicio y llegadas · 2 · Detalle de cita o servicio"** (UI-R06), `recepcion-detalle.html?folio=`: datos administrativos de la cita o del servicio, su estado e historial de estados, el registro de llegada y el nombre del técnico asignado, el enlace a la cita original de una cita sin costo; sin contenido clínico. API: M4.
- [ ] **"Inicio y llegadas · 3 · Registro de llegada"** (UI-R06), `recepcion-llegadas.html`: lista de consultas y servicios (Hoy, Próximos, Anteriores, Todos) con búsqueda por folio o nombre y filtros por tipo y estado; cada fila abre "Registrar llegada" (consulta) o "Registrar llegada y asignar técnico" (servicio), o "Ver detalle". Una fila antes de su ventana muestra "Aún no se puede registrar". API: M4 (SPEC-005).
- [ ] **"Inicio y llegadas · 4 · Registrar llegada y técnico"** (UI-R06), `recepcion-llegada.html?folio=`: el formulario de llegada de una consulta o un servicio: qué identificación oficial se presentó (del paciente o del tutor presente con un menor; confirmar o corregir los datos del tutor cuando los capturó la compra) y, en un servicio, el técnico de su laboratorio. Estados bloqueados: "Aún no se puede registrar la llegada" antes de la ventana, "Tolerancia de 15 minutos vencida" después, sin identificación oficial ("No se registró la llegada"), técnico inactivo rechazado por el servidor. Una llegada registrada es definitiva: no se corrige ni se anula. API: M4.
- [ ] **"Pacientes y personal · 1 · Pacientes"** (UI-R03), `recepcion-pacientes.html`: búsqueda por nombre, correo o teléfono; filtros por estado y tipo de registro (con cuenta en línea, sin cuenta, menores vinculados); "Registrar paciente" y "Ver expediente". API: M2 (SPEC-011).
- [ ] **"Pacientes y personal · 2 · Registrar paciente"** (UI-R03), `recepcion-paciente-registro.html`: registrar a un adulto o a un menor sin cuenta en línea (el contacto sirve para comunicarse con la persona, no crea cuenta); nombre en tres campos; un menor necesita su CURP y un solo tutor que ya sea paciente registrado, con el parentesco. Los errores se quedan en el formulario ("Corrija estos datos e intente de nuevo"). API: M2.
- [ ] **"Pacientes y personal · 3 · Expediente administrativo"** (UI-R03), `recepcion-paciente.html?id=`: datos administrativos; "Corregir datos" (nombre, fecha de nacimiento, CURP) con motivo obligatorio; tutores y menores vinculados (un menor que cumplió 18 muestra "Ya cumplió 18 años: debe crear su propia cuenta"); citas; registros de llegada con la identificación verificada; "Desactivar paciente" y "Reactivar paciente" con motivo y confirmación; "Agendar cita" (un paciente inactivo no puede agendar). Sin recetas, expediente médico ni resultados. API: M2.
- [ ] **"Pacientes y personal · 3 · Agendar cita"** (UI-R03), `recepcion-paciente-agendar.html?id=`: agendar una consulta a nombre del paciente en tres pasos ("Datos de la cita", "Revisión", "Cita agendada"); los horarios tomados dicen "Ocupado"; el resultado muestra "Pendiente de pago", la línea de captura de 20 dígitos, "Pagar antes de" (8 horas), quién la agendó ("a nombre del paciente") e "Imprimir comprobante con línea de captura". Recepción no cobra. Es la misma reserva que hace el paciente en `agendar.html`, que ya está en Final (páginas del lienzo Paciente "Agendar · 1 · Persona, médico y horario" y "Agendar · 2 · Revisión", con el comprobante de "Agendar · 3 · Comprobante y pago"): úsala como referencia de calidad y de comportamiento, pero no importes de `app/web/src/agendar/` ni lo edites (es del bloque 1); si necesitas una pieza compartida, pide al dueño que la pase a `ui/`. Horarios: muestra los que devuelve el API y nunca fijes una cuadrícula en el código; las consultas duran dos horas, y esta página del lienzo muestra bloques fijos de dos horas mientras las demás páginas de reserva usan la cuadrícula de 30 minutos (alineación C-03, pendiente de confirmación del dueño). API: M2.
- [ ] **"Pacientes y personal · 4 · Personal"** (UI-R04), `recepcion-personal.html`: cuentas de médicos, recepcionistas, cajeros y administradores con su identificador institucional, y la tabla de técnicos (por nombre, sin identificador); búsqueda y filtros por tipo, estado y especialidad o laboratorio; "Registrar" (Médico, Recepción, Caja, Técnico); desactivar y reactivar cuentas de médico y cajero y registros de técnico con motivo. Las cuentas de recepcionista y de administrador no tienen esa acción aquí (D-35, D-47). API: M2.
- [ ] **"Pacientes y personal · 5 · Registrar personal"** (UI-R04), `recepcion-personal-registro.html`: registrar médico, recepcionista, cajero o técnico; el identificador institucional se genera al guardar y se muestra solo lectura; "Atiende a menores" para un médico (una vez marcado no se quita); un técnico no tiene cuenta y pertenece a un solo laboratorio. API: M2.
- [ ] **"Pacientes y personal · 6 · Ficha del personal"** (UI-R04), `recepcion-personal-ficha.html?id=`: datos de la persona; "Corregir datos" con motivo obligatorio; "Cambiar horario" por turno completo para cada día (Matutino, Vespertino o Sin turno, con su consultorio); "Cambiar laboratorio" para un técnico; desactivar o reactivar como en "Personal". API: M2.
- [ ] **"Servicios y cancelaciones · 1 · Compra de servicios"** (UI-R07), `recepcion-servicios.html`: registrar la compra de un servicio para una persona que está en el hospital, paciente registrado o "Cliente sin cuenta" (un menor con su tutor presente); el resultado dice "Compra registrada: por cobrar en caja". EN PAUSA hasta que el dueño responda C-01, C-02 y C-27: solo con datos falsos y etapa Provisional. API: M6 (SPEC-007) y M2 para el registro del cliente sin cuenta.
- [ ] **"Servicios y cancelaciones · 2 · Inasistencias y citas de reposición"** (UI-R08), `recepcion-inasistencias.html`: tres secciones. "Consultas en curso", con "Declarar consulta incompleta" cuando el médico no puede hacerlo (motivo administrativo, sin datos clínicos). "Citas con «No acudió» de hoy": las marca el sistema 15 minutos después del inicio si no hay llegada registrada, sin reembolso; recepción no lo registra, así que esta lista no tiene botón de "No acudió", solo "Crear cita de reposición sin costo". "Consultas incompletas" cuyo paciente eligió seguimiento, con "Agendar a nombre del paciente". Este marcado automático sigue la lectura del lienzo PAC-01, MED-01, REC-13 de la alineación, que el dueño registra en M4 frente a D-43. API: M4 y M5 (SPEC-005, SPEC-006).
- [ ] **"Servicios y cancelaciones · 3 · Cita sin costo"** (UI-R08), `recepcion-cita-sin-costo.html?folio=`: crear a nombre del paciente la cita sin costo de reposición o de seguimiento, ligada a la cita original (una por cita original, de la misma especialidad, con el médico original elegido y cambiable, de 48 horas a 3 meses de anticipación, consultas de dos horas en la cuadrícula de 30 minutos). Muestra "Sin costo. Sin línea de captura ni fecha límite de pago" y empieza como "Pagada pendiente por atender". API: M5.
- [ ] **"Servicios y cancelaciones · 4 · Cancelaciones"** (UI-R05), `recepcion-cancelaciones.html`: solo consultas. Solicitudes de cancelación de médicos (aprobar, o rechazar con motivo obligatorio, antes del inicio de la cita, cada una con confirmación); "Cancelar a nombre del paciente" por folio o paciente, antes del inicio, con una confirmación que dice el porcentaje de reembolso (después del inicio lo dice y no cambia nada; una cita de seguimiento sin costo pierde su gratuidad y no tiene reembolso); la lista de solo lectura "Cancelaciones recientes de pacientes" con el tramo de reembolso (100%, 50% o 0%), que se procesa en línea. Recepción no reembolsa ni cancela servicios. API: M3 (SPEC-013, SPEC-014).

### 2.2 Caja (lienzo Caja)

La caja cobra solo medicamentos (y, cuando el dueño lo apruebe, los servicios que recepción registra). Nunca cobra consultas. Al verificar una receta del hospital, la caja ve solo su folio y los nombres de los medicamentos: nunca diagnóstico, hallazgos ni indicaciones. Donde el lienzo dice "está por definir (P-07)", "(P-08)" o "(P-26)", son preguntas abiertas: no inventes la regla; anótala en "Pedir al dueño" del PR.

- [ ] **"1 · Inicio de caja"** (UI-K01), `caja.html` (ya existe): "Nueva venta"; "Buscar receta por folio" (solo folio y nombres de medicamentos) e "Iniciar venta con esta receta"; "Mis solicitudes de anulación". La lista "Compras de servicios por cobrar" está EN PAUSA (C-01, C-02, C-27): datos falsos y Provisional. La página provisional de hoy muestra una venta de ejemplo fija (`SAMPLE_LINES` en `app/web/src/caja/state.ts`), no datos del API: reemplázala. API: M7.
- [ ] **"2 · Venta"** (UI-K03), `caja-venta.html`: venta a un paciente registrado o a un cliente sin cuenta con su nombre, sin carrito de orden de pago; receta del hospital opcional por folio (comprar es opcional); cantidades en cajas; el paso de verificación de receta cuando un medicamento la exige (con la verificación adicional simulada para antibióticos); "Cobrar y emitir ticket"; descuenta existencias. La parte de servicios (servicios de hoy por cobrar, menú de servicios, servicio personalizado) está EN PAUSA (C-01, C-02, C-27): datos falsos y Provisional. API: M7 (SPEC-015).
- [ ] **"3 · Tickets"** (UI-K04), `caja-tickets.html`: búsqueda por folio o cliente, filtros por fecha y estado (Cobrada, Anulación solicitada, aprobada, rechazada); "Ver ticket" para obtenerlo de nuevo; "Solicitar anulación" desde una venta finalizada. Una venta nunca se edita ni se borra. API: M7.
- [ ] **"4 · Existencias"** (UI-K06), `caja-existencias.html`: medicamentos del catálogo en su unidad de venta, con la fracción del art. 226 de la LGS, las marcas de receta obligatoria y de antibiótico, precio y existencias ("Sin existencias" en 0); filtros por receta y fracción; sin contenido clínico. API: M7.
- [ ] **"5 · Solicitudes de anulación"** (UI-K07), `caja-anulaciones.html`: pedir la anulación de una venta finalizada por su folio con motivo obligatorio y evidencia opcional; lista de solicitudes propias con folio de solicitud y de venta, fecha, monto, motivo y evidencia, estado (pendiente, aprobada, rechazada) y quién decidió y cuándo. API: M7 (SPEC-016).

## 3. Mapa de recursos

Leyenda: LEES = solo lo lees; EDITAS = el archivo ya existe y lo cambias; CREAS = lo creas tú.

```text
Proyecto_Hospital/
├── README.md                                          LEES   (reglas de Git)
├── plans/2026-12-01-post-entrega-plan.md              LEES   (módulos M0 a M9 y su orden)
├── plans/2026-11-30-artifact-alignment.md             LEES   (diferencias entre documentos y lienzos; sección 4: C-01, C-02, C-03, C-27)
├── docs/04-view-design.md                             LEES   (UI-R01 a UI-R08, UI-K01 a UI-K07)
├── docs/03-business-rules.md                          LEES   (RN-07/08, RN-31, RN-51/52, RN-60 a RN-63)
├── specs/005-check-in-and-consultation-no-show.md     LEES   (SPEC-005)
├── specs/006-incomplete-consultation-follow-up.md     LEES   (SPEC-006)
├── specs/007-same-day-service-booking-and-results.md  LEES   (SPEC-007)
├── specs/011-reception-records-staff-and-schedules.md LEES   (SPEC-011)
├── specs/013-patient-cancellation-and-refund-tracking.md  LEES (SPEC-013)
├── specs/014-doctor-cancellation-request.md           LEES   (SPEC-014)
├── specs/015-medication-sale-and-prescription-verification.md  LEES (SPEC-015)
├── specs/016-sale-void-request-and-review-queue.md    LEES   (SPEC-016)
├── teammates/tasks/front-quality.md                   LEES   (obligatorio)
├── teammates/tasks/setup-demo.md                      LEES   (preparar la computadora)
├── teammates/tasks/final/README.md                    LEES   (guía común del equipo)
├── app/
│   ├── README.md                                      LEES
│   ├── shared/contract.ts                             LEES   (tipos del API; NO se edita)
│   └── web/
│       ├── recepcion.html                             EDITAS (cascarón)
│       ├── caja.html                                  EDITAS (cascarón)
│       ├── recepcion-*.html, caja-*.html              CREAS  (sección 2; cascarones)
│       ├── agendar.html                               LEES   (bloque 1; referencia para la cita que agenda recepción)
│       └── src/
│           ├── api.ts                                 LEES   (cliente tipado; NO se edita)
│           ├── ui/dom.ts, ui/format.ts, ui/layout.ts  LEES   (los usas; NO se editan)
│           ├── style.css                              LEES   (tokens del tema)
│           ├── agendar/                               LEES   (bloque 1; no importes de ahí ni lo edites)
│           ├── recepcion/                             EDITAS y CREAS (Inicio: main.ts, state.ts, view.ts, errors.ts, components/; más una subcarpeta por página nueva)
│           └── caja/                                  EDITAS y CREAS (Inicio de caja, más una subcarpeta por página nueva)
└── espanol/teammates/tasks/final/block-3-reception-cashier.md   LEES (este documento)
```

Lienzos de Claude Design (cualquiera con el enlace puede abrirlos). Los títulos de las páginas son los del menú de páginas del lienzo:

| Lienzo | Enlace | Páginas |
| --- | --- | --- |
| Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 | Las 15 de la sección 2.1 |
| Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu | Las 5 de la sección 2.2 |
| Paciente (la reserva que recepción repite a nombre del paciente) | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW | "Agendar · 1 · Persona, médico y horario", "Agendar · 2 · Revisión", "Agendar · 3 · Comprobante y pago" |
| Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs | solo referencia (el estado "solo red del hospital") |

Documentos con identificadores:

- D-85 (pila) y D-86 (los lienzos mandan): [docs/00-context.md](../../../docs/00-context.md) y [la alineación](../../../plans/2026-11-30-artifact-alignment.md).
- UI-R01 a UI-R08 y UI-K01 a UI-K07: [docs/04-view-design.md](../../../docs/04-view-design.md). Si el documento y el lienzo no coinciden, gana el lienzo (D-86).
- Contrato del API: [app/shared/contract.ts](../../../../app/shared/contract.ts).
- Especificaciones: [SPEC-005](../../../specs/005-check-in-and-consultation-no-show.md), [SPEC-006](../../../specs/006-incomplete-consultation-follow-up.md), [SPEC-007](../../../specs/007-same-day-service-booking-and-results.md), [SPEC-011](../../../specs/011-reception-records-staff-and-schedules.md), [SPEC-013](../../../specs/013-patient-cancellation-and-refund-tracking.md), [SPEC-014](../../../specs/014-doctor-cancellation-request.md), [SPEC-015](../../../specs/015-medication-sale-and-prescription-verification.md), [SPEC-016](../../../specs/016-sale-void-request-and-review-queue.md).
- Plan del servidor: [plan posterior a la entrega](../../../plans/2026-12-01-post-entrega-plan.md).

## 4. Archivos que puedes tocar y los que NO

Puedes tocar (son tuyos):

- `app/web/recepcion.html`, `app/web/caja.html` y las páginas nuevas `recepcion-*.html` y `caja-*.html` de la sección 2.
- `app/web/src/recepcion/**` y `app/web/src/caja/**` (incluidas las subcarpetas nuevas por página).

NO toques (pídelo al dueño en la descripción del PR, en un issue o por el chat del equipo):

- `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts`, `app/web/src/ui/**` (`dom.ts`, `format.ts`, `layout.ts`), `app/web/src/style.css`, `app/web/src/shared/session.ts`, `app/vite.config.ts`, `app/package.json`, `espanol/DB/**` y los documentos fuente en inglés (`docs/`): dueño del proyecto.
- Agregar tus páginas nuevas a `app/vite.config.ts`, sus enlaces de navegación a `layout.ts` y su etiqueta Final a `FINAL_PAGES`: se lo pides al dueño en el PR.
- Páginas y carpetas de otros bloques: `index.html`, `agendar.html`, `comprobante.html`, `mis-citas.html`, las páginas nuevas del paciente y sus carpetas (bloque 1); `medico.html`, las páginas nuevas del médico, las de acceso y sus carpetas (bloque 2); `admin.html`, las páginas nuevas de administración y `app/web/src/admin/**` (bloque 4).
- Si necesitas un campo o una ruta nueva del API, pídelo al dueño (issue o chat). Nunca edites archivos del servidor.

Tampoco se permite: instalar librerías nuevas, usar React, Vue, Angular, Bootstrap o jQuery. La pila es HTML simple + Tailwind CSS v4 + TypeScript con Vite (D-85).

Reglas de permisos que la interfaz respeta (D-35, D-47, D-56):

- Recepción registra pacientes, médicos, recepcionistas, técnicos y cajeros; desactiva y reactiva pacientes, médicos, cajeros y técnicos; nunca actúa sobre cuentas de recepcionista o administrador y nunca cambia roles.
- Recepción no cobra, no reembolsa y no ve recetas ni resultados.
- No hay orden de pago en el hospital; comprar los medicamentos recetados es opcional.

## 5. Paso a paso

Parte A: preparar tu computadora (una sola vez)

1. Sigue [setup-demo.md](../setup-demo.md) hasta que `npm run dev` funcione, con `USE_MOCKS=true` en `app/.env`.
2. Lee [front-quality.md](../front-quality.md) completo.
3. Abre los lienzos Recepción y Caja y recorre todas sus páginas.

Parte B: tu rama (una sola vez, cuando el dueño te avise que ya existe)

```bash
git fetch origin
git switch final-3-recepcion-caja
```

Si `git switch` dice que la rama no existe, pregúntale al dueño; no la crees tú.

Parte C: construir con datos falsos (el dueño publica el contrato y los datos falsos de cada módulo antes que los procedimientos reales)

Trabaja en este orden. En cada paso: antes de escribir la pantalla, mira en `app/shared/contract.ts` los tipos del módulo y en `app/web/src/api.ts` el método. Si todavía no existen, trabaja otra pantalla y pregunta al dueño cuándo salen.

1. M2 (personas, expedientes y horarios): pantallas "Pacientes", "Registrar paciente", "Expediente administrativo", "Agendar cita" (de recepción), "Personal", "Registrar personal" y "Ficha del personal".
2. M3 (cancelaciones): pantalla "Cancelaciones".
3. M4 (llegadas e inasistencias): "Inicio", "Detalle de cita o servicio", "Registro de llegada" y "Registrar llegada y técnico".
4. M5 (consultas incompletas y citas sin costo): "Inasistencias y citas de reposición" y "Cita sin costo".
5. M6 (servicios del mismo día): "Compra de servicios" (en pausa: datos falsos y Provisional).
6. M7 (caja): "Inicio de caja", "Venta", "Tickets", "Existencias" y "Solicitudes de anulación".

Para cada pantalla nueva:

1. Crea su subcarpeta dentro de tu carpeta, con `main.ts`, `state.ts`, `view.ts` y `components/`: las de recepción en `app/web/src/recepcion/<página>/` (por ejemplo `app/web/src/recepcion/pacientes/`), las de caja en `app/web/src/caja/<página>/` (por ejemplo `app/web/src/caja/venta/`). Las páginas de Inicio conservan `app/web/src/recepcion/main.ts` y `app/web/src/caja/main.ts`. Desde una subcarpeta, los imports compartidos suben dos niveles (`../../ui/dom.js`, `../../api.js`).
2. Convierte el `.html` en cascarón (copia el de `recepcion.html`, cambia el `title` y el `src` del script, por ejemplo `/src/recepcion/pacientes/main.ts`).
3. Programa el estado (carga, vacío, error, listo) y las vistas con `el()`.
4. Llama al API solo con `api.<método>()`.
5. Valida en pantalla lo que el lienzo muestra (campos obligatorios, motivo obligatorio, ventana de 15 minutos); el servidor vuelve a validar.
6. Prueba con teclado y a 320 px.
7. Cuando la pantalla cumpla su lista de la sección 2, abre el PR y pide al dueño agregarla a `FINAL_PAGES`.

La revisión de cascarones de la sección 5 de front-quality.md solo acepta `/src/<carpeta>/main.ts` con una carpeta, así que imprime la línea del script de tus páginas en subcarpeta. Para tus páginas, ejecuta en su lugar esta variante desde la carpeta `app/` (no debe imprimir nada):

```bash
grep -HnviE '^[[:space:]]*(<!doctype html>|<html lang="es">|</html>|</?head>|</?body>|<meta charset="utf-8" ?/?>|<meta name="viewport" content="[^"]*" ?/?>|<title>[^<]*</title>|<div id="app"></div>|<script type="module" src="/src/(recepcion|caja)(/[a-z-]+)?/main\.ts"></script>)?[[:space:]]*$' web/recepcion*.html web/caja*.html
```

Parte D: pasar a datos reales

1. Cuando el dueño anuncie que un módulo está en vivo, ejecuta `git fetch origin` y `git merge origin/main`, pon `USE_MOCKS=false` en tu `app/.env` y repite las pruebas de ese módulo.
2. Si algo no coincide con el contrato, avisa al dueño; no lo "arregles" en el front.

## 6. Cómo probar

Desarrollo, desde la carpeta `Proyecto_Hospital/app`:

```bash
npm run dev
```

Abre http://localhost:5173/recepcion.html y http://localhost:5173/caja.html (Vite en 5173, Express en 3000). Tus páginas nuevas se abren igual (por ejemplo http://localhost:5173/recepcion-pacientes.html).

Revisiones obligatorias antes de cada PR (ambas sin errores):

```bash
npm run typecheck
npm run build
```

`npm run build` solo compila las páginas que están en `app/vite.config.ts`; hasta que el dueño agregue tus páginas nuevas, pruébalas con `npm run dev`.

Demostración compilada: detén `npm run dev` con `Ctrl+C`, luego:

```bash
npm run build
npm start
```

y abre http://localhost:3000/recepcion.html y http://localhost:3000/caja.html.

Pruebas manuales por pantalla:

1. Camino feliz con datos falsos.
2. Cada validación del lienzo (campo vacío, motivo vacío, fuera de la ventana de 15 minutos): el error aparece junto al campo y el foco va ahí.
3. Estado vacío, estado de error (en el navegador, F12, pestaña Red, bloquea la URL de la petición y recarga) y "Intentar de nuevo".
4. Que no aparezca nunca contenido clínico en recepción ni en caja.
5. Solo teclado (Tab, Enter, Espacio) y ancho de 320 px.

## 7. Git para tu rama

Reglas generales en [README.md](../../../README.md). Ejecuta los comandos desde `Proyecto_Hospital` (la raíz).

Antes de empezar cada día:

```bash
git switch final-3-recepcion-caja
git pull
```

Traer novedades de `main` (nunca `rebase`, nunca `--force`):

```bash
git fetch origin
git merge origin/main
```

Guardar tu trabajo en commits pequeños, con mensaje en español (agrega solo tus archivos; nunca `git add -A`; nunca subas `.env`, `node_modules` ni `dist`):

```bash
git status
git add app/web/recepcion.html app/web/caja.html app/web/src/recepcion app/web/src/caja
git commit -m "Agregar la pantalla de pacientes de recepción"
git push -u origin final-3-recepcion-caja
```

Si creaste páginas `.html` nuevas, agrégalas por nombre en el `git add` (por ejemplo `app/web/recepcion-pacientes.html`). Antes del commit, revisa en `git status` que en "Changes to be committed" solo estén tus archivos.

Pull Request de `final-3-recepcion-caja` hacia `main`:

1. Abre https://github.com/Migue198LG/Proyecto_Hospital y pulsa "Compare & pull request".
2. Describe qué pantallas hiciste y cómo las probaste, pega capturas (escritorio y 320 px), pega la salida de `npm run typecheck` y `npm run build`, y escribe la sección "Pedir al dueño": páginas nuevas para `app/vite.config.ts`, enlaces para `layout.ts` y páginas para `FINAL_PAGES`.
3. Pide que otra persona del equipo lo revise.
4. Fusiona solo cuando `npm run typecheck` y `npm run build` pasan.
5. Si hay conflictos, conserva los dos cambios y repite las revisiones; si algo se rompe, no fuerces nada: avisa al dueño.

## 8. Si usas IA

Reglas:

- Pega el prompt de abajo y los archivos que debe leer.
- No aceptes código que toque archivos fuera de tu lista o que agregue librerías.
- Prueba todo tú mismo en el navegador.
- No dejes que la IA invente reglas de negocio, rutas ni campos: salen del lienzo, de `contract.ts` y de este documento.

Prompt listo para pegar (cambia solo la línea "Pantalla de hoy"):

```text
Eres mi asistente para el bloque 3 de la entrega final del proyecto Proyecto_Hospital (sistema web del Hospital Callejas): front de recepción y caja. Trabajo en la rama final-3-recepcion-caja.

Lee primero, completos: teammates/tasks/front-quality.md (obligatorio: sigue sus reglas y su prompt), espanol/teammates/tasks/final/block-3-reception-cashier.md, app/shared/contract.ts, app/web/src/api.ts, app/web/src/ui/dom.ts, app/web/src/ui/format.ts, app/web/src/ui/layout.ts, app/web/src/style.css, app/web/recepcion.html, app/web/caja.html y las carpetas app/web/src/recepcion y app/web/src/caja. Si te doy el HTML o el texto de la página del lienzo, úsalo solo como referencia visual y reconstruye con componentes TypeScript; no lo copies.

Pila: HTML simple + Tailwind CSS v4 + TypeScript con Vite. El texto de la interfaz va en español; el código, los identificadores y los comentarios van en inglés.

Pantalla de hoy: <título exacto de la página del lienzo, por ejemplo "Pacientes y personal · 1 · Pacientes" (UI-R03)>, página <archivo, por ejemplo app/web/recepcion-pacientes.html>, carpeta <por ejemplo app/web/src/recepcion/pacientes/>.

Reglas: el .html es un cascarón; toda la interfaz en módulos TypeScript con el() (nunca innerHTML); sin any; sin fetch fuera de api.ts; main.ts, state.ts, view.ts y components/ en la subcarpeta de la página dentro de app/web/src/recepcion/ o app/web/src/caja/; estados de carga, vacío, error y éxito; etiqueta en cada campo, fieldset y legend en los grupos de opciones, un solo elemento aria-live para los mensajes de estado, foco visible, teclado y 320 px; horas, dinero y fechas con ui/format.ts. Recepción nunca muestra contenido clínico, cobros ni reembolsos; la caja nunca muestra diagnóstico ni indicaciones de una receta, solo su folio y los nombres de los medicamentos. Antes de responder, revisa tu código contra las reglas de front-quality.md.

Solo puedes modificar: app/web/recepcion.html, app/web/caja.html, las páginas nuevas app/web/recepcion-*.html y app/web/caja-*.html y todo dentro de app/web/src/recepcion/ y app/web/src/caja/.

Prohibido: modificar cualquier otro archivo (en especial app/shared/contract.ts, app/server/**, app/web/src/api.ts, app/web/src/ui/**, app/web/src/style.css, app/web/src/agendar/**, app/vite.config.ts, app/package.json), importar de las carpetas de otros bloques, agregar librerías o dependencias de npm, usar React, Vue, Angular, Bootstrap o jQuery, inventar reglas de negocio, endpoints o campos que no estén en contract.ts, y hacer commit o push. Si falta algo en el API, dímelo para pedírselo al dueño.

Cuando termines, ejecuta desde la carpeta app: npm run typecheck y npm run build, y muéstrame la salida completa. Si algo falla, arréglalo antes de decir que terminaste. Dime la lista exacta de archivos que cambiaste.
```

Herramientas de Claude Code (solo si usas Claude Code con un plan de pago; pueden no estar en tu plan):

- Advisor (https://code.claude.com/docs/en/advisor): `/advisor opus` hace que Claude consulte a un modelo más fuerte antes de elegir un enfoque, cuando se atora y antes de decir que terminó. Es experimental y cuenta para los límites de tu plan.
- `/code-review` revisa tus cambios antes del PR. Claude Ship (https://claude.com/resources/articles/introducing-claude-ship): `/ship` sube los cambios, abre el PR, lo revisa y atiende los comentarios; es para Team y Enterprise y puede no estar en tu plan; si no, abre el PR a mano como en la sección 7.
- Claude Security (https://code.claude.com/docs/en/claude-security): instala con `/plugin install claude-security@claude-plugins-official` y antes del PR ejecuta `/claude-security scan my branch`. Requiere plan de pago, gasta muchos tokens y nunca aplica parches automáticamente.
- Con un chatbot gratuito: pega el prompt de arriba y, en el mismo mensaje, los archivos que dice que lea (copia su contenido).

## 9. Errores comunes

- Editar `api.ts`, `contract.ts` o `layout.ts` porque "falta algo": no lo hagas; pídelo al dueño.
- Mostrar a recepción o a caja contenido clínico (diagnóstico, receta completa, resultados). Caja solo ve folio y nombres de medicamentos.
- Agregar un botón de cobro, reembolso o "orden de pago" en recepción.
- Construir "Compra de servicios", las "Compras de servicios por cobrar" de caja o la parte de servicios de "Venta" como definitivas: están en pausa (C-01, C-02, C-27); van con datos falsos y Provisional.
- Agregar un botón "Registrar No acudió": el lienzo dice que lo marca el sistema y que recepción no lo registra.
- Nombrar una página nueva sin el prefijo `recepcion-` o `caja-`, o crear su carpeta fuera de `app/web/src/recepcion/` o `app/web/src/caja/`.
- Importar o copiar archivos de `app/web/src/agendar/` para la cita que agenda recepción: reconstrúyela en tu carpeta.
- Mostrar horas en 24 horas o dinero como `850`: siempre `2:00 p. m.` y `$850.00 MXN`.
- Mostrar al usuario texto técnico de error (`SLOT_TAKEN`, trazas): muestra el `message` en español del API.
- Poner `USE_MOCKS=false` antes de que el dueño anuncie el módulo.
- Olvidar pedir en el PR que el dueño agregue la página a `app/vite.config.ts`, `layout.ts` y `FINAL_PAGES`.
- Subir `.env`, `node_modules` o `dist` por usar `git add -A`.
- Probar solo el camino feliz: revisa también los errores, el estado vacío, el teclado y 320 px.
