# Revisión: front final por Diego

| Campo | Valor |
| --- | --- |
| Entrega | Front final de Diego, commit de rama `f29a374`, fusionado en main en el PR 39 (commit `914dbe9`) como `app/web/final/` y `app/web/src/final/` (nombrada, no enlazada) |
| Archivos revisados | 32 páginas HTML en `app/web/final/`, las páginas y auxiliares TypeScript en `app/web/src/final/`, cinco archivos CSS propios y el cambio a `app/package.json` del commit `e9999da` |
| Autor | Diego |
| Recibida | 2026-12-06 (fusionada mediante el PR 39) |
| Revisado por | Claude Code, en nombre de quien administra el repositorio |
| Fecha de revisión | 2026-12-07 |
| Compartir | compartida en el commit `914dbe9` |
| Veredicto | requiere cambios |

## Resumen

El front final cubre las pantallas de paciente, médico y acceso de los briefs, y el comportamiento visible es en gran parte correcto: los flujos de agendado, cancelación, reembolso, menores y consulta funcionan con mocks locales, la paleta clara y las horas de 12 horas siguen el diseño aprobado y el contraste cumple WCAG 2.1 AA. No sigue las 14 reglas de calidad del front de `teammates/tasks/front-quality.md`: falla las reglas 1, 2, 3, 5, 7, 8, 10, 11, 12 y 14 y es parcial en las reglas 4, 6, 9 y 13. La regla 11 se juzga por comparación directa con el lienzo aprobado. El verificador mecánico `scripts/front_quality_check.py` encuentra 285 errores en este árbol (regla 1: 32, regla 3: 68, regla 5: 121, regla 7: 39, regla 8: 11, regla 10: 13, regla 12: 1). Varias pantallas también se apartan de `docs/04-view-design.md` y de los briefs (agenda y perfil del médico, estados incompletos, dinero calculado en el navegador). Siguiente paso: reconstruir el front para que cumpla, como se describe en «Qué se está haciendo».

## Alcance y referencias usadas

- Comparado con: `teammates/tasks/front-quality.md` (las 14 reglas, secciones 2, 3 y 5), `app/web/final/README.md`, los briefs `block-1-patient.md` y `block-2-doctor-access.md` (ambos dicen que un PR que rompa la guía no se fusiona), `docs/04-view-design.md` (UI-P01–UI-P10, UI-D01–UI-D08, UI-C01–UI-C03), D-114, D-121, D-122, D-136, D-142, D-143 y las reglas de diseño aprobadas de Clínica blanca.
- Método: tres lentes independientes (las 14 reglas, los briefs, diseño y accesibilidad), con cada hallazgo verificado contra el código; el verificador mecánico se corrió sobre el árbol de Diego; `npx tsc -p tsconfig.json --noEmit` termina con 0 errores (estricto). El `npm run typecheck` completo falla solo en `tsconfig.server.json` porque falta `pdfkit` en `node_modules`, y eso no es código de Diego.
- No revisado: `npm run build` (escribe `dist/`), las pruebas a 320 px y con teclado, las capturas por estado, la sección «Uso de IA» de la descripción del PR y el código sin uso.
- En esta etapa se esperan mocks, así que usarlos no es por sí solo una falla (véase la regla 6).

## Hallazgos

### Reglas de calidad

| # | Regla | Estado | Evidencia |
| --- | --- | --- | --- |
| 1 | Cada `.html` es solo un cascarón | falla | 0 de 32 páginas tienen `<div id="app"></div>`; `final/index.html` tiene 168 líneas y `crear-cuenta.html` 171; `solo-red.html:11-35` contiene una tarjeta completa; `medico/agenda.html:7-14` enlaza tres hojas de estilo y contiene `<header>` y `<main>` |
| 2 | Toda la interfaz en módulos TypeScript (`main.ts`, `state.ts`, `view.ts`, `components/`) | falla | Un archivo plano por página (`src/final/medico/agenda.ts`); no hay `main.ts`, `state.ts`, `view.ts` ni `components/`; nada importa `src/ui/dom.ts`, `format.ts` ni `layout.ts`; `paciente/portal.ts:36` arma la barra con `innerHTML` |
| 3 | DOM seguro, sin `innerHTML` | falla | 68 coincidencias en 29 archivos, por ejemplo `medico/recetas.ts:10-14`, `paciente/citas.ts:111,161,170`, `medico/consulta.ts:52`; `esc()` (`paciente/portal.ts:20-22`) reduce el riesgo de XSS pero la regla prohíbe la API; `medico/marco.ts:148` pone `a.consult.rx` en un `href` sin `esc()` |
| 4 | Eventos con `addEventListener`, un estado, volver a dibujar | parcial | 86 llamadas a `addEventListener`; un `link.onclick` en `acceso/crear-cuenta.ts:109`; estado repartido en `let` de módulo (`paciente/menores.ts:11-16`, `medico/agenda.ts:9`); las páginas se redibujan reescribiendo `innerHTML` |
| 5 | TypeScript estricto: sin `!`, sin casts de escape, tipos de `contract.ts` | falla | Unos 129 `!` no nulos (`acceso/crear-cuenta.ts:37-52`, `paciente/mock.ts:42-44`, `paciente/portal.ts:21`, `medico/agenda.ts:6`); casts como `medico/agenda.ts:39` y `medico/consulta.ts:152`; ningún archivo importa `app/shared/contract.ts`; no hay `any` (un comentario en `paciente/mock.ts:341`) |
| 6 | Datos solo por `api.ts` | parcial | No hay `fetch(` en `src/final`, pero nada importa `api.ts` y hay 34 importaciones de `./mock`; las firmas de los mocks difieren de las rutas que `api.ts` ya exporta, así que conectar exige reescribir cada página |
| 7 | Utilidades de Tailwind y tokens del tema; sin CSS propio | falla | Cinco CSS propios, 864 líneas: `clinica.css` 193, `paciente/paginas.css` 249, `paciente/portal.css` 232, `medico/medico.css` 102, `acceso/inicio.css` 88; 62 valores hex en el CSS (tokens en `clinica.css:22-30`); unos 20 `style=` en plantillas (`medico/agenda.ts:28`, `medico/perfil.ts:18`); ningún hex en TypeScript |
| 8 | Formato solo con `ui/format.ts`, en hora del hospital | falla | Formateadores propios con getters locales de `Date` (`paciente/fechas.ts:23-34`, `medico/marco.ts:91-98`, `paciente/cancelar.ts:30`, `paciente/reembolsos.ts:17,46`); `toLocaleDateString('es-MX')` sin `timeZone` (`paciente/mis-datos.ts:13`, `menor.ts:17`); ningún `America/Mexico_City`; la salida de 12 horas es correcta |
| 9 | Accesibilidad | parcial | Cumple: `:focus-visible` (`clinica.css:52`), 73 etiquetas, 13 fieldsets, 32 `aria-describedby`, 19 `aria-invalid`. Falla: regiones vivas dentro de plantillas `innerHTML` que se recrean en cada dibujo (`paciente/agendar.ts:144`, `menores.ts:33,47`, `mis-datos.ts:62-89`); no hay una región viva única |
| 10 | Tamaño (~150 líneas), comentario de dueño, sin consola ni código muerto | falla | Nueve `.ts` con más de 150 líneas (`paciente/mock.ts` 411, `medico/mock.ts` 327, `agendar.ts` 216, `consulta.ts` 205, `mis-datos.ts` 203, `crear-cuenta.ts` 196, `citas.ts` 171, `menor.ts` 169, `marco.ts` 161); también tres CSS y dos HTML; primera línea «Owner:» en 0 archivos; no hay `console.*` |
| 11 | Nunca pegar HTML ni CSS del lienzo | falla | El `<style>` del lienzo Acceso al sistema (`C03-Solo-Red`) coincide con `clinica.css` token por token y regla por regla (por ejemplo `.skip` en `clinica.css:59-60`, `.bar .wrap` en `:64`); el mensaje del commit `e9999da` dice «tomadas de los lienzos aprobados» |
| 12 | Sin dependencias npm nuevas | falla | El commit `e9999da` agrega `@fontsource/rubik` a `app/package.json` (archivo del dueño), además de cambios en el lockfile y en `vite.config.ts`; se importa en `clinica.css:3-5`; el motivo (fuentes sin conexión, `clinica.css:2`) es razonable pero necesitaba petición del dueño |
| 13 | Todos los estados (carga, vacío, error por `ErrorCode`, éxito) | parcial | Las páginas del paciente tienen carga, vacío y error (`paciente/citas.ts:111,161,170`, `menores.ts:146-148`); las listas del médico dibujan de forma síncrona desde el mock sin ellos (`medico/agenda.ts:12`, `recetas.ts:10`, `bitacora.ts:12`); `ErrorCode` aparece 0 veces; falta el estado «sesión vencida» del bloque 1 |
| 14 | Sección 5 marcada antes de un PR | falla | Fallan las comprobaciones de la sección 5 sobre `innerHTML` (68), cascarón HTML (687 líneas, 32 de 32 páginas) y la dependencia nueva; el texto del PR no se puede comprobar desde los archivos; la fusión la hizo el dueño, así que no es solo un descuido de Diego |
| s2 | Sección 2, estructura de carpetas | falla | Las páginas son `web/final/<rol>/<página>.html` con un `.ts` cada una; no hay carpetas por página; `src/final/ui.ts` paralelo y auxiliares por rol (`paciente/portal.ts`, `medico/marco.ts`); `vite.config.ts:18-21` lista las entradas `final/...` |
| s3 | Sección 3, cascarón HTML exacto | falla | 0 de 32 páginas coinciden: enlaces de hojas de estilo, enlace de salto, `<header>`/`<main>` y ruta de script `/src/final/<rol>/<página>.ts` (`medico/agenda.html:7-15`) |
| s5 | Sección 5, definición de terminado | falla | El typecheck pasa; los greps de `any`, `fetch`, hex en TypeScript y `console` pasan; fallan `innerHTML`, cascarón HTML y dependencia nueva; build, 320 px, teclado y pruebas por estado no son verificables aquí |

## Hallazgos funcionales frente a los briefs y `docs/04-view-design.md`

Solo elementos que fallan o son parciales. El resto de las pantallas del paciente, el comprobante, los menores, los reembolsos y las de acceso siguen los briefs.

| # | Ubicación | Hallazgo | Estado | Evidencia |
| --- | --- | --- | --- | --- |
| F1 | UI-D01 Agenda | Las pestañas son «Hoy» y «Próximos 7 días» (ventana móvil `now + 7`), no «Esta semana» y «Semana siguiente» de lunes a domingo; «Hoy» solo excluye «Por cerrar», así que la cita atendida CIT-2026-004731 (estado 6) aparece aunque UI-D01 oculta las atendidas; la acción va a la página de la consulta en lugar de «Ir a consultas» | falla | `medico/agenda.ts:14,17,26`; `medico/mock.ts:88`; `medico/marco.ts:146`; D-122 |
| F2 | UI-D05 Mi perfil | Datos de solo lectura y un formulario de contacto; el formulario de contraseña no tiene confirmación; no hay tabla de horario de trabajo; no hay estados de carga ni error | falla | `medico/perfil.ts:9-25`; D-121, D-136 |
| F3 | UI-P06/UI-P10 y bloque 1 | El navegador calcula dinero: monto del reembolso a partir del porcentaje, la banda y el total de servicios; el front nunca debe calcular dinero | falla | `paciente/cancelar.ts:26,60`; `paciente/textos.ts:53`; `paciente/comprar-servicios.ts:17` |
| F4 | Bloque 2 sección 2.2, inicio público | Cuatro precios de servicios están escritos a mano en el HTML; el brief prohíbe precios en el código | falla | `final/index.html:94-97` |
| F5 | UI-P05 Citas | Falta el estado «Su sesión venció» que lista el bloque 1 | parcial | `paciente/citas.ts:131-134` |
| F6 | UI-P01 Inicio | Solo «paid» se recorta a tres; «Pendientes de pago» no se limita a tres cada una | parcial | `paciente/inicio.ts:24` |
| F7 | UI-D02 Consultas | Solo filtro de texto; faltan los filtros «Estado» y «Desde» | parcial | `medico/consultas.ts` |
| F8 | UI-D02 Consulta | El autoguardado con revisión y el manejo de conflicto funcionan; faltan «Guardar ahora», «Salir con cambios» y `aria-disabled`, y los textos difieren del lienzo | parcial | `medico/consulta.ts:40,44,113,123` |
| F9 | UI-D06 Solicitudes | No hay filtro de estado («Estado», «Todas») | parcial | `medico/solicitudes.ts` |
| F10 | UI-C01 Iniciar sesión | «Ver qué hacer» existe solo para el caso de red, no para cada falla | parcial | `acceso/iniciar-sesion.html:27` |
| F11 | UI-D02/UI-D03, UI-D04 | Panel del paciente, historial, expediente, recetas y receta no se re-verificaron línea por línea; no se halló contradicción; la visibilidad solo de las propias sigue D-142 y D-143 | parcial | páginas de `medico/` |
| F12 | Datos clínicos en el navegador | El mock del médico guarda en `sessionStorage` todo el estado simulado, consultas y borradores incluidos, y una contraseña de demostración; el bloque 2 lo prohíbe sin excepción (datos ficticios, por eso parcial) | parcial | `medico/mock.ts:166-177` |
| F13 | Identificadores de la bitácora | `bitacora.ts:1` y `marco.ts:1` citan UI-D07, que está retirado y no se reutiliza; `docs/04-view-design.md` no asigna ningún UI-* a la pantalla de la bitácora de D-114, así que hace falta un identificador nuevo | parcial | `docs/04-view-design.md:70` |

Las pantallas que los briefs no piden pero que salen de decisiones posteriores no cuentan en contra: la bitácora (D-114, D-117), el pago con línea de captura (D-139), el cambio de contraseña (D-136, D-149, D-150), el pago rechazado simulado (D-138) y la receta fuera del portal del paciente (D-142).

## Hallazgos de diseño y accesibilidad

| # | Área | Hallazgo | Estado | Evidencia |
| --- | --- | --- | --- | --- |
| A1 | Diseño claro aprobado | Base blanca, acento menta, morado para referencias a documentos y horas de 12 horas siguen Clínica blanca; se agrega una paleta `--ok-*` extra | cumple | `clinica.css:22-28`; `paciente/paginas.css:8-9` |
| A2 | Contraste | Las razones del tema claro (3.45:1 a 7.41:1) y del oscuro (8.84:1 o más) cumplen AA; falta probar la impresión de la receta en modo oscuro (`medico/medico.css:101` solo fuerza el color de `body`) | cumple | razones recalculadas |
| A3 | Tema | El modo oscuro cambia solo con `prefers-color-scheme` y no hay forma de volver al claro; los briefs piden un selector claro/oscuro/sistema; con la laptop del presentador en modo oscuro la demostración se vería oscura | parcial | `clinica.css:34-46`; `paciente/paginas.css:9` |
| A4 | Errores de campo | Los errores del perfil y la bitácora del médico no se enlazan con `aria-describedby` ni `aria-invalid`; los enlaces «Ver» e «Imprimir» no tienen contexto; acceso y paciente lo hacen bien | parcial | `medico/perfil.ts:19-28`; `bitacora.ts:13,28`; `recetas.ts:17`; `solicitudes.ts:17` |
| A5 | Teclado | Solo `medico/marco.ts:122` y `paciente/menores.ts:122` atrapan el Tab; los diálogos de `mis-datos.ts:168-170`, `menor.ts:157-158` y `consulta-incompleta.ts:91` solo manejan Escape y no devuelven el foco; las pestañas de la agenda no tienen `tabpanel`, `aria-controls` ni flechas; «Quitar» redibuja sin reubicar el foco | parcial | `medico/agenda.ts:24-27`; `medico/consulta.ts:152` |
| A6 | Mensajes dinámicos | Error de carga en un `div` sin rol ni foco; `aria-label` sobre un `span` sin rol; los resultados de búsqueda no se anuncian | parcial | `paciente/inicio.ts:26,90`; `medico/recetas.ts:20`; `bitacora.ts:29-32` |
| A7 | Prohibiciones visuales | Aparecen cadenas con punto medio, etiquetas en mayúsculas y `.eyebrow` aunque el brief las prohíbe (el lienzo prevalece según D-86 si las muestra) | parcial | `medico/marco.ts:158`; `medico/medico.css:86`; `paciente/inicio.ts:33,36,46` |
| A8 | Ayudas largas | Las pantallas del médico traen avisos largos sin el «Leer más / Leer menos» aprobado | parcial | `medico/agenda.ts:29-34`; `medico/solicitudes.ts:13` |
| A9 | Calidad del español | Falta el singular (`medico/bitacora.ts:17`), «falta» para una lista (`medico/consulta.ts:165`), «de hoy» fijo para una ventana de 24 horas (`medico/marco.ts:158`), género fijo «tutora» (`paciente/inicio.ts:81`), promesa de reagendar sin costo tras la cancelación del médico (`medico/solicitudes.ts:13`) | parcial | según lo listado |

## Consistencia con las decisiones del proyecto

El comportamiento respeta D-142 y D-143 (la receta fuera del portal del paciente y las lecturas solo de las propias) y las decisiones posteriores citadas arriba. Se aparta de D-122 (agenda y vistas del médico) y de D-121 (perfil del médico) como detallan F1 y F2. No se cita ningún P-* ni PRN-* como decisión.

## Preguntas y huecos detectados en los documentos del proyecto

- `docs/04-view-design.md` no tiene identificador UI-* para la pantalla de la bitácora del médico (D-114); el dueño decide si lo agrega.
- Conservar `@fontsource/rubik` es decisión del dueño; la dependencia ya está en main por el PR 39.
- El README del front final pide trabajar contra los mocks del servidor (`USE_MOCKS=true`), mientras las reglas de calidad piden datos solo por `api.ts`; son compatibles cuando las páginas usan `api.ts`, pero el README no lo dice.

## Qué se está haciendo

- La sesión del dueño está reconstruyendo el front final para cumplir las 14 reglas en la rama `conectar-front-final`: cascarones HTML con módulos TypeScript, `el()` para el DOM, `api.ts` para los datos, `ui/format.ts` para el formato, tokens de tema de Tailwind y el tema claro.
- El verificador mecánico `scripts/front_quality_check.py` será la puerta de los PR futuros, de modo que un front que rompa las reglas se detecte antes de fusionar.
- Los hallazgos F1–F13 y A1–A9 se atienden en la misma reconstrucción; esta revisión no cambia los documentos del dueño.

## Siguientes pasos sugeridos

- Para el autor: leer `teammates/tasks/front-quality.md` y correr `python3 scripts/front_quality_check.py` antes de cualquier PR; respetar la estructura de carpetas por página; pedir al dueño antes de agregar una dependencia o tocar `app/package.json` o `vite.config.ts`; no calcular dinero en el navegador.
- Para el proyecto: decidir un identificador UI-* para la pantalla de la bitácora; mantener el verificador en el procedimiento de PR; la descripción del PR del front final debe llevar la sección 5 marcada.
