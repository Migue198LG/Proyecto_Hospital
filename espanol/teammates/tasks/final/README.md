# Entrega final: guía común del equipo

Lee este archivo completo una vez. Después abre solo el archivo de tu bloque (sección 2). Para Git paso a paso desde cero, usa la [guía para principiantes](../README.md).

Proyecto: sistema web del Hospital Callejas, curso de Bases de Datos. La entrega final es el sistema completo de `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`. La fecha se anunciará más adelante.

## 1. Qué cambia respecto a la segunda entrega

La segunda entrega (2026-12-01) ya existe y funciona:

- La base de datos completa en español (`espanol/DB`, 49 tablas).
- El servidor y la API para agendar una consulta y para las vistas de solo lectura del personal.
- Un front de demostración donde solo **Agendar consulta** está en etapa **Final**. Todas las demás pantallas están en etapa **Provisional**.

Cada página muestra una etiqueta de etapa junto al nombre del hospital (`Provisional` o `Final`). Esa etiqueta se controla con `FINAL_PAGES` en `app/web/src/ui/layout.ts`, un archivo del dueño del proyecto.

Para la entrega final:

1. Cada pantalla Provisional se rehace para que sea Final, igual que el canvas de Claude Design de su rol (D-86). El canvas es la fuente de verdad de lo que muestra cada pantalla. Si parece contradecir una decisión confirmada (D-*), no elijas tú: avísale al dueño. El texto morado con subrayado discontinuo de un canvas marca una nota pendiente del proyecto (P-…) y no se construye.
2. El dueño del proyecto construye TODA la base de datos, el servidor, la API y la seguridad, módulo por módulo, según [plans/2026-12-01-post-entrega-plan.md](../../../plans/2026-12-01-post-entrega-plan.md).
3. El equipo (4 personas) construye el front final y la documentación final en 4 bloques.
4. Cuando termina una pantalla, su etiqueta pasa a Final con una petición al dueño (sección 4).

### Los seis canvases (cualquiera con el enlace los puede abrir)

| Canvas | Enlace |
| --- | --- |
| Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs |
| Paciente | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW |
| Médico | https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK |
| Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 |
| Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu |
| Administración | https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL |

Cada página de un canvas tiene un nombre en la lista de páginas del canvas (por ejemplo `Citas · 1 · Citas`) y un título de tablero (por ejemplo `UI-P05 · Citas y detalle`). Tu archivo de bloque los cita exactos. Abre cada página y compárala con tu pantalla antes de dar algo por terminado.

## 2. Los cuatro bloques y la parte del dueño

| Bloque | Rama | Alcance | Canvases | Archivo |
| --- | --- | --- | --- | --- |
| 1. Front del paciente | `final-1-paciente` | Todas las páginas del canvas Paciente | Paciente | [block-1-patient.md](block-1-patient.md) |
| 2. Front del médico y acceso | `final-2-medico-acceso` | Agenda, consulta con autoguardado, receta, expediente, solicitudes de cancelación, mi perfil; iniciar sesión, crear cuenta, solo red del hospital, inicio público | Médico y Acceso al sistema | [block-2-doctor-access.md](block-2-doctor-access.md) |
| 3. Front de recepción y caja | `final-3-recepcion-caja` | Todas las páginas de Recepción y de Caja | Recepción y Caja | [block-3-reception-cashier.md](block-3-reception-cashier.md) |
| 4. Front de administración y documentación final | `final-4-admin-docs` | Todas las páginas de Administración; conciliar los documentos con lo construido; actualizar los diagramas de casos de uso y de secuencia | Administración | [block-4-admin-docs.md](block-4-admin-docs.md) |
| Dueño del proyecto | ramas propias | Toda la base de datos, servidor, API y seguridad, módulo por módulo | no aplica | no aplica |

El dueño crea las cuatro ramas desde `main`. No las crees tú.

Entrega de trabajo vigente (2026-12-08): [handoff-2026-12-08-pr51-and-style.md](../handoff-2026-12-08-pr51-and-style.md) explica cómo se rehace el PR 51, qué números y archivos están reservados para el dueño y en qué orden el front recibe el aspecto de los lienzos.

### 2.1 Detalle del bloque 1: el paciente según el canvas y según lo que ya quedó de agendar

Agendar consulta ya quedó como Final en la segunda entrega (`agendar.html`, pasos 1 y 2). Tómalo como referencia de calidad y de estilo. Lo que sigue del flujo de agendar es el comprobante: `comprobante.html` sigue Provisional.

El canvas Paciente tiene 17 pantallas en cuatro secciones (Inicio, Agendar, Citas, Servicios) más la página de referencia `Sistema de diseño`. Cada página del canvas tiene dos nombres: su nombre en la lista de páginas del canvas (por ejemplo `Citas · 1 · Citas`) y el título de su tablero (por ejemplo `UI-P05 · Citas y detalle`). Esta tabla da los dos y es el mapa completo. Un archivo marcado "nueva" es el nombre sugerido para una página que todavía no existe; un archivo que ya existe se edita.

| Página en la lista del canvas | Título del tablero | Archivo HTML | Estado hoy | Módulo de API |
| --- | --- | --- | --- | --- |
| `Inicio · 1 · Inicio` | `UI-P01 · Inicio del paciente` | `index.html` | Provisional | M1, M2, M3, M5 |
| `Inicio · 2 · Mis datos` | `UI-P02 · Mis datos` | `mis-datos.html` (nueva) | por crear | M2 (correo y contraseña: M1) |
| `Inicio · 3 · Mis menores` | `UI-P12 · Mis menores` | `menores.html` (nueva) | por crear | M2 |
| `Inicio · 4 · Información del menor` | `UI-P12 · Información del menor` | `menor.html` (nueva) | por crear | M2 |
| `Agendar · 1 · Persona, médico y horario` | `UI-P03 · Persona, médico y horario` | `agendar.html` | Final (ya quedó) | solo verificar contra el canvas; sesión (M1) y modo de seguimiento (M5) |
| `Agendar · 2 · Revisión` | `UI-P03 · Revisión` | `agendar.html` | Final (ya quedó) | solo verificar contra el canvas |
| `Agendar · 3 · Comprobante y pago` | `UI-P04 · Comprobante y pago en línea (simulado)` | `comprobante.html` | Provisional | M3 |
| `Citas · 1 · Citas` | `UI-P05 · Citas y detalle` | `mis-citas.html` | Provisional | M3 |
| `Citas · 2 · Receta` | `UI-P05 · Receta emitida` | `receta.html` (nueva) | por crear | M5 |
| `Citas · 3 · Confirmar cancelación` | `UI-P06 · Confirmar cancelación` | `cancelar.html` (nueva) | por crear | M3 |
| `Citas · 4 · Seguimiento de reembolsos` | `UI-P08 · Seguimiento de reembolsos` | `reembolsos.html` (nueva) | por crear | M3 |
| `Citas · 5 · Consulta incompleta` | `UI-P13 · Consulta incompleta` | `consulta-incompleta.html` (nueva) | por crear | M5 |
| `Servicios · 1 · Persona y servicios` | `UI-P10 · Persona y servicios` | `servicios.html` (nueva; una página con tres pasos y el comprobante) | por crear | M6 |
| `Servicios · 2 · Fecha y horario` | `UI-P10 · Fecha y horario` | `servicios.html` | por crear | M6 |
| `Servicios · 3 · Revisión y pago` | `UI-P10 · Revisión y pago` | `servicios.html` | por crear | M6 |
| `Servicios · 4 · Comprobante` | `UI-P10 · Comprobante de compra` | `servicios.html` | por crear | M6 |
| `Servicios · 5 · Servicios` | `UI-P11 · Servicios` | `mis-servicios.html` (nueva) | por crear | M6 |
| `Sistema de diseño` | `Sistema de diseño «Clínica blanca» v0.1` | no es una página | referencia visual | no aplica |

Reglas del paciente que el canvas deja claras y que debes respetar:

- La barra de navegación del paciente es: Inicio, Agendar consulta, Citas, Servicios, Mis menores (solo si el paciente tiene menores vinculados), Mis datos, y a la derecha "Cerrar sesión (Lucía Hernández)" con el nombre de la persona. Hoy `layout.ts` muestra solo Inicio, Agendar consulta y Mis citas: pídele al dueño el cambio (sección 4).
- Agendar consulta tiene dos pasos y luego el comprobante: "Paso 1 de 2" (Persona, médico y horario), "Paso 2 de 2" (Revisión), y luego el comprobante con folio, línea de captura (20 dígitos, mostrada en grupos de cuatro, con botón para copiar) y plazo de pago de 8 horas desde que se agendó.
- El comprobante tiene cinco estados que debes poder mostrar: por pagar (con hora límite), pago no completado (sin cargo, la cita sigue agendada pendiente de pago), pagada, vencida (cancelada por falta de pago, con "Agendar una nueva cita") y cita de seguimiento sin costo (sin línea de captura, nace pagada).
- Un menor que ya cumplió 18 años muestra el aviso "Ya cumplió 18 años: debe crear su propia cuenta" con "Leer más / Leer menos", y ya no se puede agendar por esa persona.
- Una cita de seguimiento sin costo no tiene línea de captura ni reembolso al cancelar.
- Desde la hora de inicio de la cita ya no se puede cancelar en línea ("No se puede cancelar: la cita empezó…").
- La receta solo la ve su paciente o el tutor del menor; si no, aparece "Receta no disponible".
- En Servicios se compran varios servicios de una sola vez, en tres pasos (persona y servicios, fecha y horario, revisión y pago) más el comprobante, con un solo folio `SRV-`. Los servicios se pagan en el mismo paso en que se agendan y nunca se cancelan ni se reembolsan (D-78, D-83).
- Todo pago y todo reembolso son simulados (D-38). La pantalla dice "Pago de demostración académica: no se realiza ningún cargo real."
- Datos de ejemplo: todos ficticios.

## 3. Cómo recibe el equipo cada módulo de la API

El dueño construye la base de datos y la API en módulos, en este orden:

| Módulo | Qué hace |
| --- | --- |
| M0 | Cimientos compartidos (folios, errores, bloqueos, roles) |
| M1 | Identidad: inicio de sesión y sesiones (D-87: actores de demostración hasta que exista el inicio de sesión; D-88: Argon2id) |
| M2 | Personas, expedientes y horarios |
| M3 | Pago y ciclo de vida de la cita (cancelaciones y reembolsos, D-75) |
| M4 | Llegada y no asistencia |
| M5 | Consulta, receta y seguimiento |
| M6 | Servicios |
| M7 | Caja |
| M8 | Administración |
| M9 | Seguridad |

Especificaciones: SPEC-009 a SPEC-021 en [specs/](../../../specs/).

Para cada módulo, el dueño hace dos entregas:

1. **Primero el contrato con datos de mentira.** Publica los tipos en `app/shared/contract.ts` y las rutas, respondiendo datos de ejemplo con `USE_MOCKS=true`. Con eso tu front avanza sin esperar.
2. **Después el módulo real**, con procedimientos almacenados en SQL Server.

Cómo trabajas tú:

1. Trabaja siempre con `USE_MOCKS=true` en tu archivo `app/.env` hasta que el dueño anuncie que el módulo está en vivo.
2. Cuando el dueño avise, haz `git fetch origin` y `git merge origin/main`, y vuelve a probar tu pantalla.
3. Para usar la base real, cambia `USE_MOCKS=false` en `app/.env` y sigue [app/README.md](../../../../app/README.md). Para volver a los datos de mentira, vuelve a poner `USE_MOCKS=true`. Nunca subas `app/.env`.
4. Si falta un campo o una ruta, no edites el servidor: pídelo (sección 4).

Preparar tu computadora: [setup-demo.md](../setup-demo.md). Todos los comandos `npm` se corren dentro de la carpeta `app/`. Desarrollo: `npm run dev` (puerto 5173). Demostración: `npm run build` y `npm start` (puerto 3000).

## 4. Quién es dueño de qué y cómo pedir cambios

| Archivos | Dueño |
| --- | --- |
| `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts` | dueño del proyecto |
| `app/web/src/ui/**` (`dom.ts`, `format.ts`, `layout.ts`), `app/web/src/style.css`, `app/web/src/shared/session.ts` | dueño del proyecto |
| `app/vite.config.ts`, `app/package.json`, `espanol/DB/**` | dueño del proyecto |
| Fuentes en inglés de `docs/` | dueño del proyecto |
| `app/web/index.html`, `agendar.html`, `comprobante.html`, `mis-citas.html` y páginas nuevas del paciente; carpetas `app/web/src/inicio/**`, `agendar/**`, `comprobante/**`, `mis-citas/**` y una carpeta nueva por cada página nueva del paciente (por ejemplo `app/web/src/mis-datos/**`) | bloque 1 |
| `app/web/medico.html` y páginas nuevas del médico, con `app/web/src/medico/**`; páginas de acceso (`login.html`, `crear-cuenta.html`, `solo-red.html`, `publico.html`) con `app/web/src/acceso/**` o una carpeta por página de acceso | bloque 2 |
| `app/web/recepcion.html`, `caja.html` y páginas nuevas de recepción y caja, con `app/web/src/recepcion/**` y `caja/**` | bloque 3 |
| `app/web/admin.html` y páginas nuevas de administración, con `app/web/src/admin/**`; los documentos en español y los archivos de diagramas que actualice | bloque 4 |

Nombres de página. Todas las páginas viven en la misma carpeta (`app/web/`) y son una entrada de compilación, así que cada nombre de archivo es de un solo bloque. El bloque 1 conserva los nombres del paciente de la sección 2.1 (incluidos `receta.html` y `servicios.html`). Un bloque que necesite uno de esos nombres pone su rol primero: el bloque 2 usa `medico-receta.html` para `UI-D04 · Receta`, el bloque 3 usa `recepcion-servicios.html` para `UI-R07` (Compra de servicios) y el bloque 4 usa `admin-servicios.html` para su catálogo de servicios. Esta regla gana sobre cualquier otro nombre en un archivo de bloque. Antes de crear una página, busca su nombre en `app/web/` y en los cuatro archivos de bloque.

Cómo pedir un cambio en un archivo del dueño. Escribe la petición en la descripción de tu Pull Request, en una lista con este formato:

```text
Peticiones al dueño
- vite.config.ts: agregar la página mis-datos.html (entrada de compilación).
- layout.ts, navegación: agregar el enlace "Mis datos" -> /mis-datos.html.
- layout.ts, FINAL_PAGES: marcar /mis-datos.html como Final.
- API: la pantalla Mis datos necesita el campo "telefono" (ejemplo "55 1234 5678"), que la API no devuelve.
```

Reglas:

1. Páginas nuevas: toda página nueva se agrega a `app/vite.config.ts` y su enlace al menú de `layout.ts`. Lo hace el dueño; tú lo pides.
2. Etiqueta de etapa: cuando una pantalla cumple todos sus criterios y se probó, pides que se agregue a `FINAL_PAGES`. No la marques tú.
3. Campo o ruta nueva de la API: pídelo con un issue o por el chat del equipo. Indica la pantalla, el campo y un ejemplo del valor. Nunca edites archivos del servidor.
4. Si necesitas cambiar un archivo que no es tuyo, para y pregunta. No lo toques "solo un poco".

## 5. Git y Pull Requests, en corto

La guía completa para principiantes está en [../README.md](../README.md). Resumen:

1. Trabaja solo en tu rama (`final-N-...`). Nunca en `main`.
2. Haz commits pequeños, con mensaje en español, que digan qué pantalla tocaste.
3. Antes de abrir el Pull Request: `git fetch origin` y `git merge origin/main`. No uses `rebase` ni `push --force`.
4. Desde la carpeta `app/`, corre `npm run typecheck` y `npm run build`. Los dos deben pasar. Pega la salida en la descripción del PR.
5. Abre un Pull Request hacia `main`. Otro compañero lo revisa antes de unirlo.
6. Nunca subas `.env`, `node_modules` ni `dist`.
7. Reglas de calidad del front obligatorias: [front-quality.md](../front-quality.md) (HTML casi vacío, la interfaz en módulos TypeScript, helper `el()`, nada de `innerHTML`, `any` ni `fetch` fuera de `api.ts`, colores del tema de Tailwind, etiquetas y `fieldset`, funciona a 320 px, se usa con teclado).
8. Pila tecnológica (D-85): Node.js, TypeScript, Express, `mssql`; HTML, Tailwind v4, TypeScript y Vite. No agregues dependencias nuevas.
9. El texto de pantalla va en español. El código, los identificadores y los comentarios van en inglés.

## 6. Uso de IA y herramientas de Claude Code

Si usas un chatbot gratuito: pega el prompt listo de tu archivo de bloque, junto con los archivos que se piden. Revisa lo que genera antes de guardarlo; la IA se equivoca.

Si tienes Claude Code, estas herramientas ayudan (no son obligatorias):

- **Advisor** (https://code.claude.com/docs/en/advisor): escribe `/advisor opus` para pedir una segunda opinión de un modelo más fuerte mientras trabajas.
- **/code-review**: córrelo antes de abrir el Pull Request. Revisa tu diferencia y reporta errores.
- **Claude Ship** (https://claude.com/resources/articles/introducing-claude-ship): `/ship` hace commit, abre el PR y vigila los resultados. Solo en planes Team o Enterprise.
- **Claude Security** (https://code.claude.com/docs/en/claude-security): `/claude-security scan my branch` busca fallos de seguridad en tu rama. Requiere un plan de pago y gasta muchos tokens.

Reglas para cualquier IA:

1. Debe leer `front-quality.md` y las páginas de tu canvas antes de escribir código.
   Nunca pega el HTML ni el CSS del canvas: el canvas es solo una referencia visual (regla 11 de `front-quality.md`).
2. No debe tocar archivos que no sean de tu bloque ni agregar dependencias.
3. Debe darte la salida de `npm run typecheck` y `npm run build`.
4. Tú entiendes y puedes explicar cada archivo que subes. Cada quien presenta su parte.

## 7. Lista de verificación antes de la presentación final

Cada persona:

- [ ] Todas mis pantallas coinciden con las páginas de mi canvas (títulos y contenido).
- [ ] Probé cada pantalla con datos de mentira (`USE_MOCKS=true`) y con la base real (`USE_MOCKS=false`) cuando el módulo ya estaba en vivo.
- [ ] Cubrí los estados vacío, cargando, error y sin permiso de cada pantalla.
- [ ] Funciona a 320 px de ancho y con el teclado.
- [ ] `npm run typecheck` y `npm run build` pasan.
- [ ] Mi Pull Request fue revisado por otro compañero y está unido a `main`.
- [ ] El dueño marcó mis pantallas como Final.
- [ ] No quedan datos reales ni contraseñas en el código.

Todo el equipo:

- [ ] Pruebas del sistema completo, de un rol a otro (paciente agenda y paga, recepción registra la llegada, médico atiende, caja cobra, administración revisa).
- [ ] Ensayo completo en la computadora que se usará para presentar.
- [ ] Cada persona presenta su parte y sabe responder cómo funciona.
- [ ] Bloque 4: los documentos y los diagramas reflejan el sistema completo.
