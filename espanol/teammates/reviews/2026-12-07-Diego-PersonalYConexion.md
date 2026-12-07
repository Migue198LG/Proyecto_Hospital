# Revisión: frentes de personal y conexión con la API por Diego

| Campo | Valor |
| --- | --- |
| Entrega | Rama `avance-tercera-entrega` de Diego, commit `5677210`: frentes de recepción, caja y administración, y las páginas de acceso y paciente conectadas a la API (nombrada, no enlazada) |
| Archivos revisados | `recepcion-*`, `caja-*`, `admin-*`, `ticket/` y `ui/` en `app/web/src/`, las páginas de acceso y paciente en `app/web/src/final/` y el HTML correspondiente |
| Autor | Diego |
| Recibida | 2026-12-07 |
| Revisado por | Claude Code, en nombre de quien administra el repositorio |
| Fecha de revisión | 2026-12-07 |
| Compartir | compartida en la rama `avance-tercera-entrega` |
| Veredicto | requiere cambios |

## Resumen

La rama de Diego ya inicia sesión contra la API real y lleva a cada rol a su inicio, las pantallas del personal cubren casi todos los briefs de recepción, caja y administración, y el portal del paciente lee datos reales. El verificador mecánico (`scripts/front_quality_check.py`) da 0 errores en los archivos de recepción, caja, administración, ticket y `ui/`, pero las páginas de acceso y paciente aún no se reconstruyen por las 14 reglas y siguen con 257 errores. Los problemas principales son funcionales: el ticket del paciente no puede funcionar con los permisos de la base (D-147, D-51), varias pantallas de recibos, ventas y reembolsos calculan o muestran datos que debe poseer el servidor, D-150 se cumple solo en parte, y los datos en vivo aún contradicen D-119, D-123 y D-83. La mayoría de los puntos bloqueantes son del backend, que ya tiene la sesión del servidor. El equipo de Diego debe corregir los hallazgos de front y reconstruir acceso y paciente por las reglas.

## Alcance y referencias usadas

- Comparado con `teammates/tasks/front-quality.md` (las 14 reglas), `docs/04-view-design.md` (UI-R01–UI-R09, UI-A02–UI-A09, UI-P*), D-30, D-42, D-51, D-76, D-79, D-80, D-83, D-102, D-119, D-123, D-130, D-132, D-139, D-140, D-142, D-145, D-147, D-150 y las reglas de diseño Clínica blanca.
- Método: tres lentes (caja y administración, recepción, acceso y portal del paciente), cada hallazgo verificado contra el código y, cuando se pudo, contra la API. Solo lecturas; no se creó ninguna venta, cuenta ni cita salvo los registros ficticios que la lente de recepción dejó en `Hospital_front` (técnico 65, médico 66 inactivo, paciente 31 con la compra SRV-2026-000023).
- El servidor del puerto 3000 es el de main, no el de la rama de Diego, por lo que la ruta del ticket no se pudo probar.
- No se revisó: el portal del médico (reconstruido en la rama `frente-medico`), el código del servidor y el SQL más allá de lo que cita la evidencia.
- Responsable de cada hallazgo: front es el equipo de Diego; backend es la sesión de servidor y base de datos, ya asignada; decision-gap es quien administra el proyecto.

## Lo que está bien

### Caja y administración

- El inicio de sesión es real (`final/acceso/servidor.ts:31`), lleva a caja y a administración a su página (`:16-17`) y manda la contraseña temporal a la pantalla de cambio (`:35-38`).
- `api.logout` acepta 204 (`api.ts:128`); los radios conservan el foco al redibujar (`ui/controls.ts:88-98`).
- La consulta de receta en caja solo devuelve y muestra el folio y los nombres de los medicamentos (RN-31, D-119(3)).
- La separación de roles se cumple en vivo: caja recibe 403 en las rutas de administración y viceversa.
- D-42: las consultas incompletas no traen contenido. No hay pantallas de anulación ni de incidencias; administración solo maneja cuentas de recepción, con motivo al desactivar y reactivar. La venta es idempotente.

### Recepción

- Inicio de sesión real hacia `/recepcion-llegadas.html`, cambio obligatorio de contraseña al entrar, `api.logout` ante 204 y foco conservado en radios y casillas.
- Ya existen páginas para cancelaciones (UI-R05), compra de servicios (UI-R07), citas sin costo y consultas en curso (UI-R08), horarios (D-121) y el ticket (D-147).
- El servidor ya rechaza la llegada a un servicio fuera de los ±15 minutos (51170) y exige el tutor de un menor (51015).

### Acceso y portal del paciente

- Cada rol llega a su página de inicio; los errores de acceso se traducen a mensajes en español (LOGIN_FAILED, ACCOUNT_INACTIVE, OUTSIDE_HOSPITAL_NETWORK, RATE_LIMITED).
- El cambio obligatorio de contraseña llama al PATCH real y rechaza una contraseña nueva igual a la actual.
- D-142: el portal solo muestra el folio de la receta de una cita atendida, nunca su contenido.

## Ya corregido desde 7b6222c

El inicio de sesión ya no es simulado; el cambio obligatorio al entrar funciona (D-150, en parte); `api.logout` maneja 204; los radios y casillas conservan el foco; las rutas de recepción sin página ya tienen una; el servidor rechaza la llegada a un servicio fuera de la ventana. Los demás hallazgos previos no se volvieron a revisar en todas las lentes.

## Hallazgos por lente

### Caja y administración

Mayores:

1. **El detalle del recibo nunca muestra el folio SRV, el laboratorio ni el horario de un servicio** (front). `caja-recibos/components/receipt-detail.ts:14-22` compara `requestId` con el `itemId` del catálogo; en vivo VTA-2026-000014 tiene `itemId` 2 y `requestId` 20. Cambio: comparar por `lineNumber`, que traen ambas respuestas.
2. **La verificación de antibióticos aún pide «vigencia y saldo» y «se sella / se retiene»** (backend). D-119(3) retiró ambos; `caja-venta/components/verification.ts:22-27` los muestra porque la migración 012 aún los exige. Cambio: una migración los vuelve opcionales e ignorados y luego el front quita los dos controles y sus errores.
3. **Una venta con receta puede ir a un comprador solo por nombre** (backend). `caja-venta/state.ts:97-112` y `buyer.ts:41` permiten «Solo nombre» con un medicamento con receta; la API no devuelve el paciente de la receta (D-119(3)). Cambio: devolver el paciente (id y nombre) en la búsqueda del folio y exigirlo en el procedimiento.
4. **Los datos en vivo contradicen D-119, D-123 y D-83** (backend). 11 de 15 recibos dicen «Anulación ...» bajo «Una venta cobrada es definitiva» (`caja-recibos/view.ts:22,30`); VTA-2026-000015 tiene un «Servicio personalizado»; se venden medicamentos de fracción III; hay un servicio «Realizado, por cobrar». Cambio: migrar los retiros y limpiar la semilla.
5. **«Cobrar» no hace nada visible cuando se exige un comprador registrado y no se eligió ninguno.** `state.ts:99` fija `errors.buyer`, pero `buyer.ts:18-44` nunca lo dibuja. Cambio: mostrarlo junto al campo de búsqueda en todos los estados y anunciarlo.
6. **Caja y administración no pueden cambiar su propia contraseña; el marco ignora `mustChangePassword` al navegar directo** (D-150). `ui/staff-frame.ts:20-34`; `final/acceso/servidor.ts:73-74` necesita la marca `acceso.temporal`. Cambio: redirigir a la pantalla de cambio cuando la bandera esté activa, agregar un enlace «Cambiar contraseña» y permitir que la pantalla funcione con una sesión de personal abierta.
7. **Expedientes y Ticket piden el número interno del paciente** (backend). `admin-expedientes/view.ts:15`, `ticket/view.ts:30`; la única ruta es `GET /admin/records/patients/:id` (`contract.ts:1540`). UI-A09 pide búsqueda, vínculos con tutores y registros de servicios sin cuenta. Cambio: agregar la búsqueda y ampliar el expediente; unir la ruta del ticket con su SQL.
8. **Funciones decididas de administración sin ruta ni pantalla** (backend). `admin-comun/frame.ts:2` lo reconoce; `/admin/specialties` responde 404. D-119(4) da a administración las existencias y la bitácora de eventos de cuentas. Cambio: exponer los procedimientos; agregar las páginas UI-A04 y UI-A07 y una bitácora de eventos. UI-A03 y UI-A05 siguen como propuestas P-02.

Menores:

- **El front de caja calcula dinero** (decision-gap, corregido desde mayor). `caja-venta/state.ts:73-76`, `components/medications.ts:25`; el contrato exige `expectedTotal` y no hay ruta de cotización. Decide quien administra: una ruta de cotización en el servidor o una excepción registrada para la vista previa.
- **Códigos crudos en inglés** (front): `admin-expedientes/components/sections.ts:66,70` imprimen `to_perform`, `paid`; `admin-bitacoras/components/rows.ts:32` imprime el rol sin usuario. Cambio: mapas en español con `say()`.
- **«Imprimir» imprime el encabezado, el menú y todos los recibos** (front): `ui/staff-frame.ts:25-43`, `caja-recibos/view.ts:36`, `ticket/view.ts:24`. Cambio: `print:hidden` en el marco y en las demás filas.
- **Las respuestas perdidas ignoran D-145** (front): `admin-recepcionistas/main.ts:73-76` conserva el formulario para reenviar. Cambio: recargar las cuentas e indicar que el resultado es desconocido; quien administra decide si habrá token de idempotencia.
- **Estados incompletos** (front): `caja-venta/main.ts:76-78` traga el error de las líneas de servicio sin reintento; `main.ts:25` conserva errores viejos; `ticket/run.ts:24` anuncia un número crudo. Cambio: mostrar el mensaje de la API, agregar «Reintentar», limpiar errores al cambiar de modo, usar `formatMoney`.
- **Búsqueda de clientes sin cuenta por nombre o correo, pero D-119(1) dice nombre o teléfono** (backend): `cashier.ts:137,140`; etiqueta en `buyer.ts:32`.
- **Desvíos de Clínica blanca** (front): 42 líneas con « · », recuadros que funcionan como tarjetas y día de la semana con mayúscula a media frase (`buyer.ts:15`, `receipt-detail.ts:17,28,31`, `med-row.ts:13`, `sections.ts:37-39`).
- **Crear una recepcionista no pide motivo** (decision-gap): UI-A02 lo exige para cada cambio; `new-form.ts:8-17` y el tipo de solicitud no lo tienen. Decide quien administra: agregar el motivo o modificar UI-A02.

### Recepción

Bloqueante:

1. **El ticket del paciente (D-147) no puede funcionar con la base de datos** (backend). `app/server/routes/tickets.ts:37-46` lee `dbo.paciente` y `dbo.fn_ticket_paciente` y ejecuta `usp_ticket_paciente`; `app_hospital` no tiene permiso sobre ninguno (comprobado en `Hospital_front`), y la lectura directa rompe D-51. Cambio: una migración con un procedimiento para recepción y administración y su `GRANT EXECUTE`.

Mayores:

2. **La llegada de un menor a un servicio siempre falla** (backend). `StaffServiceTodayItem` no trae `isMinor`, `guardianId` ni `guardianName`; `recepcion-llegadas/view.ts:36-37` y `main.ts:75` nunca envían el tutor. Cambio: agregar los campos y validar al tutor como en las consultas.
3. **Pacientes y clientes sin cuenta solo por número interno** (backend). `recepcion-sin-costo/view.ts:42`, `ticket/view.ts:30`, `recepcion-servicios/components/buyer.ts:12-13`; el número inexistente 9999 responde «no tiene citas sin costo». Cambio: rutas de búsqueda, elegir de los resultados y confirmar nombre y fecha de nacimiento antes de agendar.
4. **Recepción no puede cambiar su propia contraseña** (front, D-150). `ui/staff-frame.ts:20-34`, `recepcion-comun/frame.ts:8-19`; la ruta existe (`accounts.ts:43`). Mismo cambio que el punto 6 de caja.
5. **«Registro del día» nunca muestra servicios y le falta el alcance de D-130** (backend). En vivo: 3 servicios hoy, registro `[]`; `fn_registro_llegadas` solo tiene la rama de consultas. Cambio: agregar la rama de servicios y luego los filtros de UI-R06 y «Ver detalle».
6. **D-140 y la desactivación de técnicos siguen siendo imposibles** (backend). `vw_consultas_en_curso_recepcion` solo lista `in_progress`; las citas con llegada y sin receta salen «Pagada sin desenlace» sin acción (`recepcion-seguimiento/view.ts:30-32`); la ruta de técnicos responde 404. Cambio: permitir la declaración para una cita pagada con llegada y agregar la desactivación de técnicos (D-126).

Menores:

- **Las respuestas tardías pisan el estado más nuevo** (front): `recepcion-horarios/main.ts:45,57` pueden copiar los bloques del médico A al editor del médico B; igual en `recepcion-servicios/main.ts:43`, `recepcion-sin-costo/main.ts:68` y Llegadas. Cambio: asignar solo si la solicitud sigue vigente.
- **Horarios: fallas que parecen vacíos, rechazos genéricos** (front): `main.ts:42-51`, `doctor-choice.ts:16-19`, `state.ts:57-66` ignoran el mínimo de dos horas y los límites de turno que el texto declara.
- **Formatos** (front): horas de 24 h en `current-blocks.ts:18`, `view.ts:25`, `state.ts:62`; fechas cortas para las vigencias; dinero crudo en `servicios/main.ts:18`; decimales flotantes sumados en el navegador. Cambio: `formatClock`, `formatDate`, `formatMoney`, centavos.
- **Desvíos de Clínica blanca** (front): puntos medios en `staff-frame.ts:27`, `rows.ts:17,26`, `registry-row.ts:16-17`, `line-picker.ts:19-26`; menta en elementos que no son acciones; paneles con recuadro; ayudas largas sin «Leer más».
- **«Registrar llegada» aparece fuera de la ventana** (backend): `rows.ts:29`; `StaffServiceTodayItem` no trae `windowOpen`.
- **El backend y la semilla contradicen D-119, D-123 y D-132** (backend): «Realizado, por cobrar» (`019_servicios.sql:1298`), «Servicio personalizado» y las rutas de ausencias. Cambio: retirarlos en una migración.
- **El ticket impreso incluye el encabezado y el menú del personal** (front): `ticket/view.ts:24,29`, `ui/staff-frame.ts:66`.
- Pendiente de la revisión anterior, sin hallazgo propio: UI-R03, UI-R04, UI-R07 (registro de cliente sin cuenta), UI-R09 (detalle), D-145 en los registros, errores del servidor mostrados como error del campo de motivo, redirección a `solo-red.html` fuera de la red, fecha vacía en Registro, técnicos sin estado de carga.

### Acceso y portal del paciente

Mayores:

1. **La cancelación calcula el reembolso en el navegador** (front). `datos.ts:349-353`, `cancelar.ts:26-30,60`, `textos.ts:50-54`, aunque existe `api.cancellationPreview`. Cambio: cargar la vista previa y mostrar `estimatedRefund`, `currentPercent` y los rangos; borrar `refundPct`.
2. **Las horas y los días usan la zona de la laptop** (front). `datos.ts:71,143,176,273,313`, `fechas.ts:17-34`, `cancelar.ts:30`, `reembolsos.ts:17,46`. El agendado envía una hora local con `-06:00` fijo. Cambio: derivarlos en America/Mexico_City con `ui/format.ts`; agendar con el `startAt` propio del horario.
3. **La reposición sin costo tras un No acudió no se puede agendar** (front, D-80, D-102). `datos.ts:162` solo conserva `incomplete_consultation`; en vivo `/free-appointments` devuelve `no_show` con `canBook`. Cambio: convertir en agendable todo beneficio con `canBook`, con su plazo.
4. **Los servicios sin cobrar aparecen como pagados** (front). `datos.ts:124,177`, `servicios.ts:29`, `servicios-comprobante.ts:27,38`; en vivo SRV-2026-000020 tiene `paid:false`. Cambio: conservar el estado del servidor y mostrar «Pendiente de cobro en caja».
5. **«Descargar comprobante (PDF)» llama a `window.print()`** (front, D-76, D-142). `citas.ts:158`, `agendar-comprobante.ts:133`, `servicios-comprobante.ts:42`; el servidor sirve `receipt.pdf`. Cambio: enlazarlo, solo cuando `receiptAvailable`.
6. **No hay ruta para elegir el reembolso de una consulta incompleta** (backend, D-79). `datos.ts:369-373` siempre devuelve `{ok:false}`. Cambio: procedimiento y ruta POST; mientras tanto, desactivar la opción e indicarlo.
7. **La página pública «Pagar con línea de captura» (D-139) sigue simulada** (backend). `acceso/pagar-linea-captura.ts:4` importa `./mock`; no hay ruta pública de consulta ni de pago (D-04, D-138).
8. **El médico entra a un portal simulado con la identidad de otra doctora** (front). `final/medico/marco.ts:5,15-16,43-45` lee `sessionStorage` y `mock`; al cerrar sesión la sesión del servidor sigue viva. El portal del médico se reconstruyó en la rama `frente-medico`; no lo editen.
9. **D-150 se cumple solo en parte** (front). `ui/staff-frame.ts:53-62` y `datos.ts:186-197` solo revisan el rol; `api.ts:131` ignora `PASSWORD_CHANGE_REQUIRED`; una cuenta marcada ve una página en blanco. Mismo cambio que el punto 6 de caja.
10. **Una consulta cancelada por falta de pago muestra una fecha inválida** (front, corregido desde menor). `citas.ts:78` dibuja `stamp(a.cancelledAt!, true)`, que nunca se llena (`datos.ts:142-147`). Cambio: usar un campo de la API u omitir la fila.
11. **Sin estados de carga ni de error; unas 30 solicitudes por página** (front, corregido desde menor). `datos.ts:224` usa `await load()` de nivel superior; cualquier falla deja la página en blanco. Cambio: estados de carga y error con reintento; cargar por página y pedir los resultados al abrirlos.
12. **Las escrituras en Mis datos y en la página del menor fallan en silencio** (front, corregido desde menor). `mis-datos.ts:130-160,199`, `menor.ts:139-150`; `datos.ts:425-432` culpa a la contraseña de cualquier falla. Cambio: capturar y mostrar el mensaje de la API por `ErrorCode`.
13. **El CSS agrega un tema oscuro** (front, corregido desde menor). `final/clinica.css:34,129`, `paciente/paginas.css:9`. El diseño es solo claro. Cambio: quitar los bloques ahora.
14. **Reglas de calidad sin cumplir** (front): 257 errores del verificador (67 `!`, 43 formatos de fecha fuera de `ui/format.ts`, 40 `innerHTML`, 29 archivos sin la línea de dueño); cada página rompe las reglas 1, 2 y 7; `servidor.ts` pasa de 150 líneas. Cambio: reconstruir por las reglas.
15. **El correo de acceso vive solo en `sessionStorage`; el CURP propio nunca se muestra** (backend, corregido desde menor). `servidor.ts:33,82`, `datos.ts:204-212`. Cambio: exponer ambos en una lectura `/api/me`; dejar de guardar datos personales en `sessionStorage`.

Menores:

- **El consultorio y el autor del caso incompleto se inventan** (front): `datos.ts:139,164`, `citas.ts:75`, `consulta-incompleta.ts:48`. Cambio: conservar el `room` de la cita; omitir lo que la API no devuelve.
- **El registro no revisa el mínimo de 8 caracteres y el README aún llama simulado al cambio** (front): `crear-cuenta.ts:108`; `app/README.md:48` y su espejo.

## Consistencia con las decisiones del proyecto

La rama sigue D-42, D-142 y RN-31 en contenido clínico y permisos de caja, y su separación de roles se aplica en el servidor. Contradice D-147 y D-51 (ticket), D-119 y D-123 (datos y controles de antibióticos), D-130 (registro), D-150 (contraseña propia) y D-76 (PDF). Las reglas de calidad del front no se cumplen en acceso y paciente.

## Preguntas y vacíos encontrados en los documentos del proyecto

- Ruta de cotización o excepción para el total de la vista previa de caja (hallazgos de caja).
- Si registrar una recepcionista necesita motivo (UI-A02) y si los registros llevan token de idempotencia (D-145).
- UI-A03 y UI-A05 siguen como propuestas P-02; la revisión no las convirtió en requisitos.

## Siguientes pasos sugeridos

- Para el equipo de Diego: corregir los hallazgos de front, reconstruir acceso y paciente por las 14 reglas, quitar el tema oscuro y no tocar `web/src/final/medico` ni `api-medico*.ts`.
- Para la sesión del servidor: los hallazgos de backend (permisos del ticket, llegada de menores a servicios, rutas de búsqueda, registro D-130, D-140, controles de antibióticos, limpieza de la semilla, elección de reembolso, rutas públicas de pago, `/api/me`).
- Para quien administra el proyecto: los dos puntos decision-gap.
