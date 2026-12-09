# Lista de estilo: Recepción

Commit base: `3606282` (rama `estilo/capa-compartida`, que es `main` más la capa de estilo compartida del dueño; la punta de la rama, `432a7f5`, solo ajusta clases compartidas, y esta lista se revisó contra ella: las acciones usan `w-fit`, así que ninguna fila necesita un arreglo de alineación). El canvas de Claude Design es el aspecto que se quiere lograr, pero [front-quality.md](../front-quality.md) prevalece donde el canvas rompe una regla, como explica la guía [handoff-2026-12-08-pr51-and-style.md](../handoff-2026-12-08-pr51-and-style.md) (sección 4): donde el canvas muestra una tarjeta, una caja con borde, un panel ámbar o menta, un botón relleno, una sombra o un ícono, esta lista da la variante que cumple. No edite `app/web/src/style.css` ni nada de `app/web/src/ui/`: solo importe lo que ya está. Cada punto cambia solo clases y la agrupación de elementos existentes: ningún texto, dato, id, rol ARIA ni comportamiento. Haga primero los puntos Alta; los Media y Baja son opcionales si falta tiempo.

Todas las rutas son relativas a `app/web/src/`. Las constantes vienen de `ui/look-form.ts` (`LINK_ROW`, `LINK_ACTION`, `ACTION_QUIET`, `ACTION_PRIMARY_SM`, `FIELD_ERROR`, `HINT`), `ui/look-list.ts` (`SECTION`, `SECTION_HELP`, `ACTS`, `INLINE_PANEL`, `INLINE_TITLE`, `ROWS`, `ROW`, `ROW_NAME`, `ROW_META`, `ROW_END`, `FILTERS`, `FILTER_FIELD`, `DL_SUMMARY`, `DT_SUMMARY`, `DD_SUMMARY`, `CRUMB_LINK`, `statusChip`, `Tone`) y `ui/notice.ts` (`NOTICE`); impórtelas como `../ui/look-list.js`, o `../../ui/look-list.js` desde `components/`. Los títulos de sección aún no tienen una constante compartida: escriba `text-2xl font-semibold` en el archivo. El marco (encabezado, menú lateral, cierre de sesión, enlace para saltar) y el título de la página (`heading(..., 'staff')`) ya los hacen `ui/staff-frame.ts` y `ui/controls.ts`.

Cómo se espacia la página: el `<main>` compartido (`PAGE_MAIN`) ya pone 24 px entre los bloques de una página, así que un bloque que es hijo directo de `<main>` nunca necesita su propio `mt-` o `mb-`. Quite los que se nombran abajo. Después de cada página, revísela a 1280 px y a 320 px (sin desplazamiento horizontal, cada objetivo de al menos 44 px de alto, la columna final de una fila baja debajo del nombre por debajo de 521 px) y ejecute `python3 scripts/front_quality_check.py`.

Orden recomendado: primero Llegadas de hoy (crea el archivo de apoyo compartido y es la ruta de la demostración), luego Cancelaciones, Registro del día, Compra de servicios, Consultas en curso, Citas sin costo, Personal, Registrar personal, Registrar paciente, Horarios de médicos y Ticket del paciente.

## Llegadas de hoy (app/web/recepcion-llegadas.html, canvas Main.dc.html y R06-Llegada-Tecnico.dc.html)

Archivos: `recepcion-llegadas/view.ts`, `components/rows.ts`, `components/checkin-form.ts`, `components/move-form.ts` y el nuevo `ui/list-row.ts`.

1. **Alta.** Filas de todas las pantallas de abajo. Las filas del lienzo (`.rows`) muestran el nombre a la izquierda (18 px, peso 500), las líneas grises de detalle debajo (16 px) y a la derecha el estado y las acciones de texto; por debajo de 521 px la parte derecha baja bajo el nombre. El dueño ya agregó el ayudante compartido `ui/list-row.ts` con `listRow(name, lines, end, extra?)` y `linkButton(text, onClick)`. No crees una copia local. Impórtalos de `../ui/list-row.js` (o la ruta relativa correcta) y pon a cada `<ul>` de filas la clase `ROWS` de `ui/look-list.ts`. Donde esta lista diga `ui/list-row.ts`, usa `ui/list-row.ts`.
2. **Alta.** `components/rows.ts:8-14`, `row()`. Hoy la fila es un `li` con `border-b border-line-soft py-3` y una caja `flex flex-wrap justify-between`; el nombre es `font-medium` y las líneas `text-sm`. Reemplace el cuerpo por `listRow(name, lines, [statusChip(badge, tone), ...(action ? [action] : [])], extra)` y agregue un parámetro `tone: Tone` (importe `statusChip` y `type Tone` de `ui/look-list.ts`). El estado es una etiqueta con su propia figura (hoy un `span` de texto plano en `:10`). Tonos: en `consultationRow` (`:19`) `a.arrivedAt ? 'done' : !a.paid ? 'warn' : 'normal'`; en `serviceRow` (`:35`) `collectionExpired(s) ? 'bad' : s.arrivedAt ? 'done' : 'normal'`. Conserve todos los textos tal cual.
3. **Alta.** `components/rows.ts:21` y `:34`, las acciones «Registrar llegada» y «Reprogramar» de cada fila. Hoy son `button(…, false)`, un botón discreto de 48 px. El canvas muestra un enlace menta subrayado (`.lnk`). Use `linkButton(texto, manejador)` del punto 1 en los tres; conserve los textos y los manejadores.
4. **Alta.** `view.ts:26-32`, `section()`, los bloques «Consultas» y «Servicios». El canvas muestra cada bloque con una línea de 2 px arriba, 28 px arriba y 32 px abajo, un título de 22 px y la ayuda pegada debajo. Hoy la `section` es `mb-8`, el `h2` `text-xl font-semibold` y la ayuda `mb-2 text-sm text-ink-soft`. Cambie la `section` a `SECTION` (sin `mb-8`), el `h2` a `text-2xl font-semibold`, la ayuda a `SECTION_HELP` y el `<ul>` de `:30` a `ROWS`. La línea vacía (`message('empty', …)`) se queda.
5. **Alta.** `components/checkin-form.ts:55` y `components/move-form.ts:26`, el formulario que se abre bajo una fila. Hoy es `mt-3 flex flex-col gap-4 border-l-4 border-mint bg-mint-bg p-4`: un panel menta con barra lateral, y el menta es solo para acciones. Cambie ambos a `INLINE_PANEL` (una línea arriba, sin relleno, sin barra). Los títulos de `checkin-form.ts:37` y `move-form.ts:19` (`font-semibold`) pasan a `INLINE_TITLE`. El canvas muestra el registro de llegada como una página propia con el resumen a la derecha; deje el formulario donde está (vea «Preguntar al dueño»).
6. **Media.** `components/checkin-form.ts:54` y `components/move-form.ts:25`, la fila con la acción principal y «Cancelar». El canvas pone 28 px entre acciones de texto. Hoy es `flex flex-wrap gap-3`. Cambie ambas a `ACTS`.
7. **Media.** `components/checkin-form.ts:18-32`, `guardianBox()`, la casilla del tutor. Hoy es una casilla hecha a mano (`size-5`, `min-h-11`) y una línea de error de `text-sm text-error`. El canvas la muestra como una fila de opción con casilla de 22 px. Reemplace el cuerpo por el `checkbox()` compartido de `ui/controls.ts`: `checkbox({ id: 'guardian', label: <el mismo texto>, checked: p.form.guardianPresent, error: p.form.errors.guardian, onChange: (c) => { p.form.guardianPresent = c; p.onChange(); } })`. Conserva el id `guardian`, el id `guardian-error` y el cableado de `aria-describedby` y `aria-invalid`.
8. **Baja.** Clases de texto pequeñas en los dos formularios. `components/checkin-form.ts:48`, «No hay técnicos activos…» es un `text-error` suelto: use `FIELD_ERROR` (`ui/look-form.ts`). `components/checkin-form.ts:51` y `components/move-form.ts:20`: `text-sm text-ink-soft` y `text-sm` pasan a `HINT`.

Revise a 1280 px y a 320 px: el final de la fila (etiqueta y enlace) queda a la derecha a 1280 y debajo del nombre a 320; abra el formulario de llegada de un servicio, que lista a los técnicos como filas, y el formulario «Reprogramar», cuya lista de horas se desplaza dentro de `max-h-80`.

## Cancelaciones (app/web/recepcion-cancelaciones.html, canvas R05-Cancelaciones.dc.html)

Archivos: `recepcion-cancelaciones/view.ts`, `components/request-row.ts`, `components/recent.ts`.

1. **Alta.** `components/request-row.ts:36`, el estado de una solicitud («Pendiente», «Aprobada», «Rechazada»). Hoy es un `span` plano de `text-sm`. El canvas muestra una etiqueta con figura. Reemplace el `span` por `statusChip(STATE[x.state], TONE[x.state])` y agregue `const TONE: Record<ReceptionCancellationRequestItem['state'], Tone> = { pending: 'warn', approved: 'done', rejected: 'bad' }` junto a `STATE` (`:16`). Mismos textos.
2. **Alta.** `components/request-row.ts:37-42`, la fila y sus acciones. Hoy es un `li` con `border-b border-line-soft py-3`, cajas `flex justify-between` y «Aprobar» y «Rechazar» como `button(…, false)`. El canvas muestra el nombre y tres líneas de detalle a la izquierda, la etiqueta y dos enlaces de texto menta a la derecha. Construya la fila con `listRow(x.patient, lines, end, d ? decisionForm(d, a) : undefined)` de `ui/list-row.ts`, donde `end` es la etiqueta más, cuando `x.canDecide && !d`, `linkButton('Aprobar', …)` y `linkButton('Rechazar', …)`. El botón «Confirmar…» dentro del formulario de decisión se queda como `button(…)` (principal).
3. **Alta.** `components/request-row.ts:21` y `:25`, el formulario de decisión. Hoy `mt-3 flex flex-col gap-3 border-l-4 border-mint bg-mint-bg p-4`. Cámbielo a `INLINE_PANEL` y la fila de acciones de `:25` (`flex flex-wrap gap-3`) a `ACTS`.
4. **Alta.** `components/recent.ts:31-38`, el bloque «Cancelaciones recientes». Hoy la `section` es `mt-10` y el `h2` `text-xl font-semibold`. Cambie la `section` a `SECTION` (sin `mt-10`) y el `h2` a `text-2xl font-semibold`.
5. **Media.** `view.ts:20` y `:30`, la lista de solicitudes. El canvas la muestra como un bloque con una línea de 2 px arriba. Dé al `<ul>` de `:20` la clase `ROWS` y, en `:30`, envuelva el resultado de `list(a)` en `el('section', { class: SECTION }, [list(a)])`. No agregue título (vea «Preguntar al dueño»).
6. **Media.** `components/recent.ts:14-27`, los dos grupos y sus filas. El canvas muestra una línea de 1 px bajo cada fila, nombre de 18 px y detalles en gris. Filas (`:15-19`): `listRow(\`${x.patient}, cita ${x.folio}\`, [las dos cadenas de detalle], [])`. Grupo (`:23`): `mt-4` pasa a `flex flex-col gap-2`, su `h3` (`:24`) a `text-lg font-semibold` y el `<ul>` (`:25`) a `ROWS`.

Revise a 1280 px y a 320 px: la solicitud pendiente con su formulario de decisión abierto; los enlaces «Aprobar» y «Rechazar» siguen de 44 px de alto y bajan debajo de la etiqueta a 320.

## Registro del día (app/web/recepcion-registro.html, canvas R06-Registro-Llegada.dc.html)

Archivos: `recepcion-registro/view.ts`, `components/registry-row.ts`.

1. **Alta.** `components/registry-row.ts:28-31`, la fila. Hoy es un `li` con cajas `flex justify-between`, el nombre `font-medium`, los detalles `text-sm` y el estado a la derecha como líneas `p` planas (`:22`). El canvas muestra el nombre y los detalles a la izquierda, una etiqueta de estado y el texto de la ventana a la derecha, y el enlace debajo. Constrúyala con `listRow(x.patient, lines, side, undefined)` de `ui/list-row.ts`, donde `side` es: `statusChip(status, x.arrivedAt ? 'done' : 'normal')` (`status` es la cadena que ya se arma en `:21`), luego el texto de la ventana como `el('p', { class: ROW_META, text: WINDOW[x.windowState] })` (hoy es `text-ink-soft`), luego el enlace de `:25`.
2. **Alta.** `components/registry-row.ts:25`, el enlace «Registrar llegada». Hoy `inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4`. Use `LINK_ROW` de `ui/look-form.ts`. Conserve `href` y `aria-label`.
3. **Alta.** `view.ts:18-22`, el resultado del día. Hoy es un `div` con un `h2` de `text-xl font-semibold`, el recuento en `mb-2 text-sm text-ink-soft` y un `ul` plano. El canvas muestra la lista dentro de un bloque con una línea de 2 px arriba y un título de 22 px. Cambie el `div` de `:18` a `el('section', { class: SECTION }, …)`, el `h2` a `text-2xl font-semibold`, el recuento de `:20` a `text-base text-ink-soft` (sin `mb-2`) y el `ul` de `:21` a `ROWS`.
4. **Media.** `view.ts:26-29`, la fila con el campo del día y «Ver el día». El canvas muestra los filtros en una línea, alineados abajo, que se acomodan en pantallas angostas. Hoy `mb-6 flex flex-wrap items-end gap-3` y un envoltorio `w-56`. Cambie la fila a `FILTERS` (sin `mb-6`) y el envoltorio a `FILTER_FIELD`. «Ver el día» se queda como `button(…, false)`.

Revise a 1280 px y a 320 px: un día con un menor (línea extra), una cita sin costo (la línea «Sin costo») y una ventana abierta (el enlace).

## Compra de servicios (app/web/recepcion-servicios.html, canvas R07-Servicio-Mismo-Dia.dc.html)

Archivos: `recepcion-servicios/view.ts`, `components/buyer.ts`, `components/line-picker.ts`, `components/recent.ts`.

1. **Alta.** `components/buyer.ts:15`, `components/line-picker.ts:27` y `components/recent.ts:16`, los tres bloques. El canvas muestra cada bloque con una línea de 2 px arriba, 28 px arriba y 32 px abajo, y 14 px entre sus partes. Hoy son `flex max-w-md flex-col gap-3`, `flex flex-col gap-4` y `mt-10`. Cambie las tres clases de `section` a `SECTION` (quite `max-w-md`, los `gap-*` y `mt-10`). Los títulos (`buyer.ts:15`, `line-picker.ts:28`, `recent.ts:16`) `text-xl font-semibold` pasan a `text-2xl font-semibold`; conserve el «1.» y el «2.» dentro del texto.
2. **Alta.** `view.ts:41`, el envoltorio del formulario. Hoy `flex flex-col gap-8`. Los bloques ya llevan su propio espacio: cámbielo a `flex flex-col`. En `view.ts:30` el total `text-lg font-semibold` pasa a `text-2xl font-semibold` (el total del canvas es de 22 px, peso 600).
3. **Alta.** `components/line-picker.ts:18-22`, los servicios ya agregados. Hoy es un `li` con `flex justify-between border-b border-line-soft py-2` y «Quitar» como `button(…, false)`. Construya cada uno con `listRow(\`${l.service.name}, ${formatMoney(l.service.price)}\`, [la línea de detalle], [linkButton('Quitar', () => a.onRemove(i))])` de `ui/list-row.ts` y dé al `<ul>` de `:18` la clase `ROWS`.
4. **Alta.** `components/recent.ts:10-14`, las compras registradas. Hoy es un `li` con `border-b border-line-soft py-2` y tres líneas `p`. Use `listRow(\`${p.folio}: ${p.customer}\`, [las dos cadenas de detalle], [])` y `ROWS` en el `<ul>`.
5. **Media.** `components/line-picker.ts:17`, el mensaje de la lista de líneas. Cuando hay un error es un párrafo `text-error` suelto: use `FIELD_ERROR` para ese caso (el caso vacío conserva `text-ink-soft`). `:29`, la ayuda `text-sm text-ink-soft` pasa a `SECTION_HELP` (queda justo bajo el título).

Revise a 1280 px y a 320 px: la lista de radios de servicios (`max-h-80`) y la lista de horas se desplazan dentro de su caja sin ocultar el anillo de foco.

## Consultas en curso (app/web/recepcion-seguimiento.html, canvas R08-Inasistencias.dc.html)

Archivos: `recepcion-seguimiento/view.ts`, `components/declare-form.ts`.

1. **Alta.** `view.ts:15-21`, `item()`. La misma fila hecha a mano que en Llegadas. Reemplace el cuerpo por `listRow(name, lines, end, extra)` de `ui/list-row.ts` (`end` es el `Node[]` que ya existe; `extra` el formulario de declarar).
2. **Alta.** `view.ts:26`, «Declarar incompleta» en cada fila. Hoy `button(…, false)`. El canvas muestra un enlace menta subrayado. Use `linkButton('Declarar incompleta', () => a.onStart(x.folio))`.
3. **Alta.** `view.ts:37-40`, `sec()`, los dos bloques. Hoy `mb-8`, `h2 text-xl font-semibold`, ayuda `mb-2 text-sm text-ink-soft`. Cambie la `section` a `SECTION`, el `h2` a `text-2xl font-semibold`, la ayuda a `SECTION_HELP` y el `<ul>` a `ROWS`.
4. **Alta.** `components/declare-form.ts:25`, el formulario que se abre bajo la fila. Hoy `mt-3 flex flex-col gap-4 border-l-4 border-mint bg-mint-bg p-4`. Cámbielo a `INLINE_PANEL` y la fila de acciones de `:24` a `ACTS`.
5. **Media.** `components/declare-form.ts:21` y `:23`. La ayuda `text-sm text-ink-soft` pasa a `HINT`. El error del servidor (`:23`) es un `p` con `text-error` y `role="alert"`: conserve el `role` y cambie la clase a `NOTICE.error` (de `ui/notice.ts`) para que sea la alerta roja y no texto rojo suelto.

Revise a 1280 px y a 320 px: la fila con el formulario abierto y la línea vacía de cada bloque.

## Citas sin costo (app/web/recepcion-sin-costo.html, canvas R08-Cita-Sin-Costo.dc.html)

Archivos: `recepcion-sin-costo/view.ts`, `components/booking-form.ts`.

1. **Alta.** `view.ts:22-27`, `row()`. La misma fila hecha a mano. Reemplace el cuerpo por `listRow(\`${x.folio}: ${REASON_TEXT[x.reason]}\`, lines, x.canBook && !b ? [linkButton('Agendar', () => a.onStart(x.folio))] : [], b ? bookingForm(b, a) : undefined)`. «Agendar» es un enlace de texto menta en el canvas; hoy es `button(…, false)`.
2. **Alta.** `view.ts:43`, el botón «Buscar». Un botón menta relleno hecho a mano (`min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white`). El canvas dibuja un botón con borde; la regla es no usar botones rellenos ni en caja, así que use la acción de texto discreta: clase `ACTION_QUIET` (de `ui/look-form.ts`). Conserve `type="submit"` y el texto.
3. **Alta.** `components/booking-form.ts:34`, el formulario para agendar. Hoy `mt-3 flex flex-col gap-4 rounded-md border border-line p-4`, una caja. Cámbielo a `INLINE_PANEL` y la fila de acciones de `:33` a `ACTS`.
4. **Media.** `view.ts:41-42`, el formulario de búsqueda. Hoy `flex flex-wrap items-end gap-3` y un envoltorio `w-56`. Cambie el formulario a `FILTERS` (conserve `novalidate`) y el envoltorio a `FILTER_FIELD`.
5. **Media.** `view.ts:49` y `:36`, los resultados. Hoy una `section` con `mt-6` y un `ul` plano. Cambie la `section` a `SECTION` (sin `mt-6`) y el `<ul>` de `:36` a `ROWS`.

Revise a 1280 px y a 320 px: una fila con el formulario para agendar abierto (radios de médicos, campo del día, lista de horas).

## Personal (app/web/recepcion-personal.html, canvas R04-Personal.dc.html)

Archivos: `recepcion-personal/view.ts`, `components/staff-row.ts`.

1. **Alta.** `components/staff-row.ts:39-45`, la fila y su estado. Hoy un `span` plano «Activo»/«Inactivo», «Desactivar»/«Reactivar» como `button(…, false)` y la fila hecha a mano. El canvas muestra una etiqueta y un enlace de texto menta. Construya la fila con `listRow(x.fullName, lines, [statusChip(x.active ? 'Activo' : 'Inactivo', x.active ? 'normal' : 'soft'), ...(canToggle(x) && !c ? [linkButton(x.active ? 'Desactivar' : 'Reactivar', a.onStart)] : [])], c ? changeForm(c, a) : undefined)`.
2. **Alta.** `components/staff-row.ts:27` y `:31`, el formulario que pide el motivo. Hoy `mt-3 flex flex-col gap-3 border-l-4 border-mint bg-mint-bg p-4` y `flex flex-wrap gap-3`. Cámbielos a `INLINE_PANEL` y `ACTS`.
3. **Media.** `view.ts:22`, la lista. Dé al `<ul>` la clase `ROWS` y envuelva el resultado de la lista en `:36` con `el('section', { class: SECTION }, [list(a)])`.
4. **Media.** `view.ts:31`, el enlace «Registrar personal». Hoy un `p` con `mb-4` y un enlace `font-medium text-mint underline underline-offset-4` (sin altura de 44 px). Quite `mb-4` del `p` y dé al enlace `LINK_ACTION` (de `ui/look-form.ts`).
5. **Baja.** `view.ts:32`, la elección del tipo de personal. Quite `mb-4` del envoltorio (conserve `max-w-md`). El canvas muestra dos columnas aquí; eso requiere un cambio en `ui/choices.ts` (vea «Preguntar al dueño»).

Revise a 1280 px y a 320 px: una fila de médico (varias líneas de detalle), una fila inactiva y la lista de impedimentos dentro de un formulario abierto.

## Registrar personal (app/web/recepcion-alta.html, canvas R04-Registro-Personal.dc.html)

Archivos: `recepcion-alta/view.ts`, `components/person-fields.ts`, `components/role-fields.ts`.

1. **Alta.** `view.ts:24`, la caja con la contraseña temporal. Hoy `my-4 border-l-4 border-amber p-4`: el ámbar es solo texto, nunca una caja ni una barra. Cambie la clase a `NOTICE.info` (de `ui/notice.ts`; sin `my-4`, el espacio de la página la separa). Adentro, `:27` `text-sm text-ink-soft` pasa a `text-sm`, para que el texto conserve el azul del aviso; `font-mono text-xl` de `:26` se queda.
2. **Alta.** `view.ts:22`, la línea «Se registró a …». Hoy `text-mint`, pero el menta es solo para acciones. Cambie la clase a `text-base font-medium text-ink`; conserve `role="status"` y `tabindex="-1"`.
3. **Media.** `view.ts:46`, el enlace «Volver a Personal». Hoy un `p` con `mb-2` y un enlace `text-mint underline underline-offset-4`. Quite `mb-2` y dé al enlace `CRUMB_LINK` (de `ui/look-list.ts`: 44 px de alto, menta, subrayado).
4. **Media.** `components/person-fields.ts:19`, la rejilla de campos. El canvas muestra columnas de al menos 240 px con 24 px entre columnas y 18 px entre filas, así que a 320 px queda una columna sin punto de corte. Cambie `grid gap-4 sm:grid-cols-2` a `grid grid-cols-[repeat(auto-fit,minmax(min(240px,100%),1fr))] gap-x-6 gap-y-4.5`. En `view.ts:42` cambie `max-w-3xl` a `max-w-220` (880 px).
5. **Media.** `components/role-fields.ts:13-18`, `minorsBox()`. Una casilla hecha a mano (`size-5`). Reemplace el cuerpo por el `checkbox({ id: 'minors', label: <el mismo texto>, checked: state.attendsMinors, onChange: (c) => { state.attendsMinors = c; onChange(); } })` compartido de `ui/controls.ts`. `:26`, la ayuda `text-sm text-ink-soft` pasa a `HINT`.

Revise a 1280 px y a 320 px: el tipo médico (el formulario más largo) y el resultado con la contraseña temporal.

## Registrar paciente (app/web/recepcion-paciente.html, canvas R03-Registro-Paciente.dc.html)

Archivos: `recepcion-paciente/view.ts`, `components/patient-form.ts`.

1. **Alta.** `view.ts:21`, la caja con la contraseña temporal. Igual que el punto 1 de Registrar personal: clase `NOTICE.info` en lugar de `my-4 border-l-4 border-amber p-4`; `:24` `text-sm text-ink-soft` pasa a `text-sm`; `font-mono text-xl` de `:23` se queda.
2. **Alta.** `view.ts:19`, la línea «Se registró a …». Hoy `text-mint`. Cambie la clase a `text-base font-medium text-ink`; conserve `role="status"` y `tabindex="-1"`.
3. **Media.** `components/patient-form.ts:24`, la rejilla de campos. Cambie `grid gap-4 sm:grid-cols-2` a `grid grid-cols-[repeat(auto-fit,minmax(min(240px,100%),1fr))] gap-x-6 gap-y-4.5`. En `view.ts:38` cambie `max-w-3xl` a `max-w-220`.

Revise a 1280 px y a 320 px: el formulario y el resultado con la contraseña temporal.

## Horarios de médicos (app/web/recepcion-horarios.html, canvas R04-Ficha-Personal.dc.html)

Archivos: `recepcion-horarios/view.ts`, `components/doctor-choice.ts`, `components/current-blocks.ts`, `components/block-editor.ts`.

1. **Alta.** `view.ts:37` y `:24`, el editor del nuevo horario. El canvas lo muestra en una caja con borde y una barra de acento arriba; la regla es no usar cajas, así que es un panel con una línea arriba. Cambie la clase de la `section` `flex max-w-3xl flex-col gap-4` a `${INLINE_PANEL} max-w-205` y su `h2` (`:24`) `text-xl font-semibold` a `INLINE_TITLE`. La fila de acciones de `:36` (`flex flex-wrap gap-3`) pasa a `ACTS`.
2. **Alta.** `view.ts:44` y `:47`, el bloque «Horario actual». Cambie el `div` envoltorio de `:47` (`flex flex-col gap-4`) a `SECTION` y el `h2` de `:44` a `text-2xl font-semibold`. El editor del punto 1 queda dentro de este bloque como su panel.
3. **Alta.** `components/block-editor.ts:10-12`, cada bloque del editor. Hoy `flex flex-col gap-4 rounded-md border border-line p-4`, una caja, y una rejilla con `sm:grid-cols-3`. Cambie el `li` a `@container flex flex-col gap-4 border-t border-line-mid pt-4`, su `h3` (`:11`) a `text-lg font-semibold` y la rejilla (`:12`) a `grid grid-cols-1 gap-4 @min-[641px]:grid-cols-3` (las columnas siguen el ancho del bloque, no el de la ventana).
4. **Alta.** `view.ts:25`, la línea de ayuda. Escribe los turnos como «07:00 a 14:00» y «14:00 a 21:00»: la regla es horas de 12 horas con `ui/format.ts`. Exporte `clock` de `components/current-blocks.ts:11` y arme los dos rangos con ella (`clock('07:00')`, `clock('14:00')`, `clock('21:00')`, que dan «7:00 a. m.», «2:00 p. m.», «9:00 p. m.»), conservando el resto de la frase. Es el único punto que toca un texto literal, y solo su formato de hora.
5. **Media.** `components/doctor-choice.ts:21`, la elección de especialidad y médico. El canvas muestra un bloque con la línea de 2 px y los dos grupos lado a lado desde 561 px. Cambie la `section` a `${SECTION} @container` y ponga sus hijos dentro de un `div` con clase `grid max-w-205 grid-cols-1 gap-x-8 gap-y-6 @min-[561px]:grid-cols-2`. En `view.ts:54` el envoltorio `flex flex-col gap-8` pasa a `flex flex-col`.
6. **Media.** `view.ts:29` y `:36`. El error del servidor de `:29` (un `p` con `text-error` y `role="alert"`) conserva su `role` y toma la clase `NOTICE.error`. La lista de folios de `:35` se queda.
7. **Baja.** `components/current-blocks.ts:20-22`, los bloques vigentes. Cambie el `<ul>` `max-w-3xl` a `max-w-205` y el `li` a `DL_SUMMARY` (`ui/look-list.ts`); el primer `span` conserva `font-medium`, el segundo conserva `text-sm text-ink-soft`.

Revise a 1280 px y a 320 px: tres bloques en el editor (las tres columnas se apilan a 320) y la elección de médico con una lista larga de médicos.

## Ticket del paciente (app/web/recepcion-ticket.html, sin canvas para recepción; vea «Preguntar al dueño»)

Archivos: `ticket/view.ts` (la página de `recepcion-ticket/main.ts`, que no necesita cambios). Este archivo se comparte con la página del ticket de administración: los puntos son los mismos que en [admin.md](admin.md), así que se hacen una sola vez; si una de las dos listas ya se hizo, estos ya están hechos. El patrón del documento es el `.doc` del canvas de caja `K04-Tickets.dc.html` (un encabezado con una línea de tinta de 2 px, filas con una línea de 1 px, el total debajo), sin su caja.

1. **Alta.** `ticket/view.ts:31`, el botón «Emitir ticket». Un botón menta relleno hecho a mano (`min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white`). Use `ACTION_PRIMARY_SM`; conserve `type="submit"` y el texto.
2. **Alta.** `ticket/view.ts:19-21`, el ticket como documento. Hoy la `<section>` es `mt-6 flex max-w-3xl flex-col gap-3 rounded-md border border-line p-4`. Cámbiela a `flex max-w-205 flex-col gap-3.5` (sin borde exterior, sin radio, sin relleno, sin `mt-6`); conserve `id="ticket"`, `tabindex="-1"` y `aria-label="Ticket"`. Envuelva el `h2` (`:20`) y la línea de datos (`:21`) en un `div` con clase `border-b-2 border-ink pb-3`. El `h2` conserva `text-xl font-semibold`; la línea de datos conserva `text-sm text-ink-soft`.
3. **Media.** `ticket/view.ts:29-30`, la fila de búsqueda. Cambie el formulario a `${FILTERS} print:hidden` y el envoltorio `w-56` a `FILTER_FIELD`. Conserve `novalidate`.
4. **Media.** `ticket/view.ts:15-18`, cada línea del ticket. Cambie el `<li>` a `DL_SUMMARY`, el primer `span` (descripción) a `DT_SUMMARY` y el segundo (importe) a `DD_SUMMARY`.
5. **Baja.** `ticket/view.ts:23-24` y la impresión. El total `text-lg font-semibold` pasa a `text-xl font-semibold`. Después de los puntos 2 a 4, abra la vista previa de impresión: solo debe aparecer el ticket (el marco oculta el encabezado, el menú y el enlace para saltar; el formulario de búsqueda e «Imprimir» conservan `print:hidden`). No agregue ningún elemento que se muestre al imprimir fuera de `#ticket`.

## Preguntar al dueño

Esto está en el canvas pero no en las pantallas de hoy, o rompe una decisión o una regla. No forma parte de esta pasada; no lo construya.

1. **Títulos de sección y preguntas numeradas.** El canvas da a cada bloque un título de 22 px y una línea de ayuda (por ejemplo «Solicitudes de cancelación de médicos», «Datos del empleado», «Datos de la persona») y escribe los formularios como preguntas numeradas («¿Qué identificación oficial presentó?», «¿Para quién es el servicio?») con el número en menta. Las pantallas tienen menos títulos y ninguna pregunta; esos títulos serían texto nuevo, y un número menta rompe la regla del menta (un número plano en tinta sí se permite).
2. **Búsqueda y filtros.** El canvas tiene una caja de búsqueda con un botón «Buscar», los filtros «Periodo», «Tipo» y «Estado», un recuento de resultados y «Quitar búsqueda y filtros» en «Registro de llegada», «Cancelaciones» (buscar una cita para cancelarla a nombre del paciente), «Personal» y «Compra de servicios» (buscar un paciente por nombre, correo o teléfono). Las pantallas buscan por un día o por un número. Campos, textos y rutas nuevos.
3. **Personal como tablas.** El canvas muestra al personal en dos tablas («Cuentas del personal» y «Técnicos») con los encabezados «Nombre», «Identificador institucional», «Tipo», «Estado». La pantalla usa filas sin encabezados; los encabezados serían texto nuevo. Las constantes de tabla (`TABLE_WRAP`, `TABLE`, `TH`, `TD`) existen en `ui/look-list.ts` si el dueño las quiere.
4. **Diseño y detalle del Registro de llegada.** El canvas pone la hora de inicio en una columna a la izquierda, agrega «Ver detalle» en cada fila y una página de detalle (`R06-Detalle.dc.html`), y ofrece los enlaces «Registrar llegada y asignar técnico» e «Ir a Inasistencias y reposiciones». La pantalla muestra la hora dentro de una línea de detalle y no tiene página de detalle.
5. **Registro de llegada como página.** El canvas muestra el registro de llegada como una página propia («Registrar llegada y técnico») con un resumen a la derecha y una pantalla de resultado «Llegada registrada». La pantalla abre un formulario en línea bajo la fila. Los diálogos de confirmación del canvas («Aprobar», «Rechazar», «Desactivar») son paneles en línea en la pantalla a propósito (regla: las confirmaciones en línea usan `INLINE_PANEL`; solo un `<dialog>` real usa el aspecto de diálogo).
6. **Opciones en dos columnas y en mosaicos.** El canvas muestra grupos de opciones en dos columnas desde 561 px («Tipo de personal», médicos y especialidades, laboratorios) y las horas como una rejilla de mosaicos. `radios()` en `ui/choices.ts` no tiene la opción `cols` y el selector de horarios no tiene variante de mosaico (`RADIO_TILE` existe). Cambiarlos es un cambio a la capa compartida.
7. **Fechas y géneros.** El canvas pide la fecha como día, mes y año, y el género como una lista desplegable. Las pantallas usan un campo de fecha y filas de radios. Eso cambia el comportamiento.
8. **Resultados de registro.** El canvas muestra un registro guardado como una lista de datos (`DL_ROW`) con una etiqueta de estado junto al nombre, «Contraseña temporal» como una fila y las acciones «Ver expediente» y «Registrar otro», y una caja de solo lectura «Identificador institucional: Se genera al guardar». Las pantallas imprimen una frase más el aviso de la contraseña. Textos y diseño nuevos.
9. **Estados vacíos.** El canvas da a cada lista vacía un título y una explicación con un enlace («No hay llegadas por registrar», «No hay solicitudes de médicos pendientes»). Las pantallas muestran una línea gris. `EMPTY`, `EMPTY_TITLE` y `EMPTY_LINE` existen, pero los textos son nuevos.
10. **Pantallas del canvas sin página.** No hay página para «Inicio» (`Main.dc.html`: «Llegadas por registrar», «Citas con «No acudió» de hoy», «Consultas incompletas con seguimiento»), «Pacientes», «Expediente administrativo», «Agendar cita», «Ficha del personal» ni «Detalle de cita o servicio». D-130 retiró una vista de agenda aparte; confirme que «Llegadas de hoy» es la página que lleva el aspecto de «Inicio» y de «Registro de llegada».
11. **Ticket sin canvas.** No hay canvas para el ticket en recepción ni en administración. Los puntos siguen el documento de caja y las reglas. ¿Es ese el aspecto buscado?
12. **Huecos de la capa compartida.** No hay constante para el título de sección de 22 px (`text-2xl font-semibold` se escribe en el archivo), `field()` no tiene una variante de 48 px para filtros (conserva el `INPUT` de 52 px) y `button()` de `ui/controls.ts` no puede dibujar el enlace de texto menta de una fila, así que el dueño agregó `linkButton` y `listRow` en `ui/list-row.ts` (hecho).
13. **Tonos de estado.** Las filas del registro traen `statusCode` como cadena y `STATUS_TONE` usa números como clave, así que esta lista solo usa las banderas que los datos ya tienen (llegó es `done`, pagada y en espera es `normal`). ¿Quiere el dueño «No acudió» y los estados cancelados como `bad` y «Atendida» como `done` en «Registro del día»?
14. **Ayudas largas.** Las líneas de ayuda del canvas llegan a tres líneas. La regla para una ayuda larga es «Leer más» con su «Leer menos»; eso es un comportamiento y queda fuera de esta pasada.
15. **Íconos, menú compacto y fechas.** El canvas pone íconos en avisos y estados vacíos, convierte el menú lateral en un botón «Menú» por debajo de 1024 px, muestra una página completa para «Disponible solo desde la red del hospital» y escribe una línea de fecha bajo algunos títulos. Los íconos y el menú compacto quedan fuera; la página de red y las líneas de fecha son del marco compartido o serían texto nuevo.
