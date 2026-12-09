# Guía de Diego, 2026-12-08: limpiar el PR 51 y luego dar a cada pantalla el aspecto de su lienzo

Para Diego y para el Claude que Diego usa. Reemplaza la versión anterior de este archivo. Síguela en orden, un paso a la vez. No te saltes pasos ni inventes otros. Si un paso no funciona como está escrito, detente y dile al dueño qué viste.

## 0. Qué haces, en corto

1. **Tarea A:** limpiar tu rama `front-hallazgos-isaac` (PR 51). Primero corriges los hallazgos del front (ya). Después, cuando el dueño te avise que el bloque 4 está en `main`, quitas todo lo de base de datos y servidor, conservas tu front y lo conectas a las rutas del dueño.
2. **Tarea B, cuando el dueño te avise que la capa compartida de estilo está en `main`:** das a cada pantalla el aspecto de su lienzo de Claude Design: Acceso, Paciente, Médico, Recepción, Caja y Administración. Trabajas pantalla por pantalla con una lista de verificación que el dueño publica en `teammates/tasks/style/`.

El dueño hace la base de datos, el servidor, la API, `app/web/src/style.css` y `app/web/src/ui/**`. Tú haces el resto del front.

## 1. Reglas que nunca rompes

1. **Nunca tocas la base de datos ni el servidor.** Ningún archivo de `espanol/DB/`, `app/server/` ni `app/shared/`. Si una pantalla necesita un dato o una ruta que no existe, te detienes y le preguntas al dueño.
2. **Nunca tocas los archivos de estilo compartidos.** Son `app/web/src/style.css` y todo lo de `app/web/src/ui/`. Si necesitas un token nuevo o una clase compartida nueva, se lo pides al dueño.
3. **Las reglas de calidad se quedan.** Lee [front-quality.md](front-quality.md) una vez, completo. Solo clases de Tailwind y los tokens de `style.css`. Nada de archivos CSS, `<style>`, `style=""`, colores hexadecimales en TypeScript ni `dark:`. Nunca pegues HTML ni CSS de un lienzo. Solo `el()`, nunca `innerHTML`. Archivos de menos de 150 líneas y sin aserciones `!`.
4. **Al dar estilo no cambias textos, datos, ids, roles ARIA ni comportamiento.** Dar estilo cambia clases y la agrupación de elementos que ya existen, nada más. La única excepción son los seis arreglos de B4. Si el lienzo muestra un texto o un comportamiento que la pantalla no tiene, lo anotas y le preguntas al dueño; no lo agregas.
5. **Donde el lienzo rompe una regla, gana la regla.** Eso significa:
   - nada de tarjetas ni secciones en caja; se usa una columna sobre blanco con una línea arriba;
   - ámbar solo como texto de urgencia, nunca como caja;
   - nada de verde;
   - menta solo para acciones, selección y el lugar actual;
   - nada de sombras ni títulos en mayúsculas;
   - nada de círculos numerados; se permite un punto pequeño de estado;
   - áreas de toque de al menos 44 px (`min-h-11`);
   - horas en formato de 12 horas con `ui/format.ts`.
6. **Todavía no aprobado, así que no se construye:** íconos, el menú compacto, "Leer menos", ocultar la etiqueta de especialidad, reordenar el panel de revisión en el celular y formas decorativas.
7. **Git:**
   - Corre `git fetch origin` antes de cada sesión de trabajo. Trae `main` a tu rama con `git merge origin/main`, nunca con rebase.
   - Nunca `git push --force`.
   - Agrega archivos por nombre (`git add <ruta>`), nunca `git add -A` ni `git add .`. Así `.claude/launch.json` y otros archivos locales no entran en los commits.
8. **Tu marca.** No termines comentarios ni commits con `xd`; esa es la marca del dueño. Si quieres una marca propia, agrega tu fila a la tabla de la sección "comment-xd" de `SKILLS.md` en un PR pequeño aparte.
9. **Una sola versión de cada parte.** Edita el módulo que ya existe para cada página. Nunca crees un segundo módulo ni un segundo archivo HTML para la misma página. Nunca traigas nada de la rama `front-final`; solo puedes mirarla.

## 2. Antes de empezar (una vez)

En Windows usa **Git Bash** para todos los comandos de abajo, así funcionan exactamente como están escritos.

```bash
cd <tu copia de Proyecto_Hospital>
git fetch origin
git status
```

`git status` debe decir `nothing to commit`. Si muestra cambios, haz commit de ellos en tu rama o apártalos antes de seguir.

Luego abre Claude Code en el repositorio y pega el prompt de la sección 6.

## 3. Tarea A: limpiar el PR 51

La Tarea A tiene dos pasos. A1 empieza ya. A2 empieza cuando el dueño te avise que el bloque 4 (PR 54) está en `main`, porque tu front necesita el contrato compartido del bloque 4 para compilar.

### A1. Corregir los hallazgos del front de la revisión (ya, en tu rama como está)

```bash
git switch front-hallazgos-isaac
git pull --ff-only origin front-hallazgos-isaac
```

Todavía no fusiones `main`. Corrige estos puntos en `app/web/src/`:

| Archivo en `app/web/src/` | Qué cambiar |
| --- | --- |
| `final/medico/consulta/load.ts` | `.catch(() => null)` convierte cualquier falla en "El expediente se abre 24 horas antes…". Usa `null` solo para los errores `RECORD_NOT_OPEN` y `RECORD_APPOINTMENT_NOT_FOUND`. Para cualquier otro error, muestra su mensaje en español (regla 13). |
| `final/medico/perfil/main.ts` | `.catch(() => null)` tira el mensaje de la API. Muestra el mensaje del `ErrorCode`, no un genérico "Recargue la página". |
| `final/medico/perfil/components/schedule.ts` | Quita la aserción `blocks[0]!` (regla 5). Muestra las horas con `ui/format.ts` en formato de 12 horas ("7:00 a. m."), no "07:00". Toma las fechas de vigencia de cada bloque, no solo del primero. Quita la clave `evening`: los turnos son `morning`, `afternoon` y `night`. |
| `final/medico/perfil/components/summary.ts` | No muestres "Atiende a menores" en Pediatría (UI-D05, D-69). |
| `final/medico/ficha/health.ts` | El valor actual es el más reciente de cada atributo (D-61), no la fila más reciente: una fila puede traer solo el peso o solo la estatura. |
| Etiquetas de medidas | Usa "Registrado por el médico en consulta" (D-61), nunca "Medido por el médico en consulta". |

Corre las verificaciones de la sección 5, haz commit con un mensaje en español y haz push normal (`git push origin front-hallazgos-isaac`).

### A2. Traer `main`, quitar el servidor y la base, y conectar tu front (cuando el dueño avise que el bloque 4 está en `main`)

```bash
git fetch origin
git switch front-hallazgos-isaac
git merge origin/main
```

La fusión va a reportar conflictos. Es lo esperado. Corre estos dos comandos **aunque haya conflictos**. Dejan las carpetas de base de datos, servidor, contrato compartido, documentos y `.claude` exactamente iguales a `main`, y borran los archivos que tu rama agregó ahí:

```bash
git checkout origin/main -- espanol/DB app/server app/shared docs espanol/docs .claude
git diff --name-only --diff-filter=A origin/main -- espanol/DB app/server app/shared docs espanol/docs .claude | xargs -r git rm -f
```

Comprueba que nada en esas carpetas difiere de `main`. Este comando no debe imprimir nada:

```bash
git diff --stat origin/main -- espanol/DB app/server app/shared docs espanol/docs .claude
```

Esto quita:
- tus migraciones `039_datos_rubrica_minimos.sql`, `040_expediente_perfil_medico.sql` y `041_reembolso_caso_pago_publico_alergias.sql`;
- los scripts SQL de prueba y de demostración;
- las rutas `doctorFile.ts`, `doctorAllergies.ts`, `incompleteCase.ts` y tu `publicPayment.ts`, con sus pruebas;
- tus errores 51280 y 51281;
- tus cambios a `hospital_completo.sql`, `glosario.md` y `rubric-3p-map.md`;
- `.claude/launch.json`.

El dueño guarda una copia de todo eso. Tu idea de las tres tablas con menos de diez filas la usa el bloque de datos de demostración del dueño.

Ahora lista los conflictos que quedan. Todos están en `app/web/`:

```bash
git diff --name-only --diff-filter=U
```

Para cada archivo que salga, ábrelo y resuelve el conflicto:
- Las líneas que vienen de `main` (el lado después de `=======`) incluyen los arreglos del dueño del PR 53. Consérvalas.
- Conserva también tus líneas nuevas cuando hacen algo distinto.
- Si no sabes qué lado es el correcto, toma la versión de `main` de ese archivo con `git checkout origin/main -- <archivo>` y anota qué perdiste.

Luego haz commit de la fusión:

```bash
git add <cada archivo que resolviste>
git commit -m "Fusionar main y dejar la base, el servidor y el contrato iguales a main"
```

Ahora conecta el front al bloque 4:

```bash
npm --prefix app run typecheck
```

Cada error que imprima es un lugar donde tu front todavía usa tu contrato viejo. Corrige cada uno con esta tabla. La referencia son los comentarios de `app/shared/contract.ts` en `main`; léelos.

| Tu pantalla | Tu llamada vieja | La ruta en `main` |
| --- | --- | --- |
| Pagar con línea de captura (`acceso-linea/`) | `GET /api/public/capture-line?folio=&reference=` y `POST /api/public/capture-line/payment` | `POST /api/public/appointment-payment/lookup` (`PublicPaymentLookupRequest` → `PublicPaymentStatus`) y `POST /api/public/appointment-payment/pay` (`PublicPaymentPayRequest` → `PublicPaymentResult`) |
| Consulta incompleta, reembolso (`paciente-caso/`) | `POST /api/appointments/:folio/incomplete-case/refund` con `{ patientId }` | `POST /api/appointments/:folio/incomplete-refund` sin cuerpo → `IncompleteRefundResult` |
| Alergias en la consulta (`final/medico/consulta/`) | `POST /api/staff/doctor/consultations/:folio/allergies` | No hay ruta aparte. Las alergias viajan dentro del autoguardado: `allergies?: string[]` en `SaveConsultationRequest` (máximo 20, de 1 a 200 caracteres cada una, sin repetidas ignorando mayúsculas: `ALLERGY_LINE_DUPLICATED`). La consulta las devuelve como `allergies: AllergyLine[]`. Siguen las reglas de autoguardado y revisión (D-30, RN-45). |
| Ficha, historial (`final/medico/ficha/history.ts`) | Recibías todo el historial y tú lo cortabas a 3 | Sin `?date=` el servidor ya devuelve solo las 3 últimas. "Ver otros" debe llamar otra vez a la ruta con `?date=AAAA-MM-DD`. Las filas con `statusCode` 8 son consultas incompletas: muéstralas como tales, no como consultas anteriores normales. |
| Ficha, resultado de servicio | Antes no estaba disponible | Ya existe `GET /api/staff/doctor/patients/:patientId/service-results/:requestId`. Si el lienzo muestra "Ver resultado", úsala. |

Luego corrige estos puntos del front que encontró la revisión de tu commit 23d89d5:

| Archivo en `app/web/src/` | Qué cambiar |
| --- | --- |
| `final/medico/consulta/components/allergy-field.ts` | Bórralo. El campo no debe llamar a la API (reglas 2 y 4). Las alergias pasan a ser líneas de la consulta en curso, como las líneas de medicamentos: el formulario las guarda y el autoguardado las manda como `allergies`. |
| `paciente-caso/` | Después de un error, vuelve a habilitar el botón (se queda muerto en "Enviando…") y muestra el mensaje en español del error (regla 13). En `view.ts`, quita `.catch(() => undefined)`. |
| `acceso-linea/` | Quita el código de envío que ya nada usa (regla 10). La página solo limita por el folio y la referencia de pago (D-139); no la limites a pacientes sin cuenta salvo que el dueño lo decida. |
| `final/medico/perfil/components/schedule.ts` | Asegúrate de que estén hechos los cuatro puntos de A1; la revisión encontró solo uno. |

Borra las funciones del cliente que ya no uses (`publicLine`, `payPublicLine`, `chooseCaseRefund`, `recordAllergy`), luego corre las verificaciones de la sección 5, haz commit y push:

```bash
git push origin front-hallazgos-isaac
```

Avísale al dueño: "PR 51 listo para revisión", con el SHA del último commit (`git log -1 --format=%H`).

## 4. Tarea B: el aspecto de cada pantalla (cuando el dueño avise que la capa compartida está en `main`)

### B1. Qué te da el dueño

- La capa compartida de estilo en `main`:
  - los tokens de `style.css`;
  - las recetas de clases de `ui/look-frame.ts`, `ui/look-form.ts` y `ui/look-list.ts`;
  - los avisos de `ui/notice.ts`;
  - `button()`, `field()`, `heading()` y los marcos ya con el estilo nuevo.
- Una lista de verificación por área en `teammates/tasks/style/` (llega a `main` junto con la capa compartida): `acceso.md`, `paciente-citas.md`, `paciente-servicios-datos.md`, `medico.md`, `recepcion.md`, `caja.md` y `admin.md`. Cada punto dice la página, el archivo, el elemento, qué muestra el lienzo y el cambio exacto, con la constante que hay que usar. Los puntos van de prioridad alta a baja.
- Los lienzos, que son la fuente de verdad del aspecto:

  | Lienzo | Enlace |
  | --- | --- |
  | Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs |
  | Paciente | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW |
  | Médico | https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK |
  | Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 |
  | Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu |
  | Administración | https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL |

### B2. Orden: una rama y un PR por área

Recepción, Caja y Administración van primero, porque el PR 51 no las toca. Acceso, Paciente y Médico van después de que se fusione el PR 51, porque el PR 51 cambia archivos ahí.

| Orden | Área | Rama | Lista |
| --- | --- | --- | --- |
| 1 | Recepción | `estilo-recepcion` | `teammates/tasks/style/recepcion.md` |
| 2 | Caja | `estilo-caja` | `teammates/tasks/style/caja.md` |
| 3 | Administración | `estilo-admin` | `teammates/tasks/style/admin.md` |
| 4 | Acceso | `estilo-acceso` | `teammates/tasks/style/acceso.md` |
| 5 | Paciente: inicio, agendar, citas, cancelar, reembolsos, caso | `estilo-paciente-citas` | `teammates/tasks/style/paciente-citas.md` |
| 6 | Paciente: servicios, mis datos, menores | `estilo-paciente-servicios` | `teammates/tasks/style/paciente-servicios-datos.md` |
| 7 | Médico | `estilo-medico` | `teammates/tasks/style/medico.md` |

Para empezar un área:

```bash
git fetch origin
git switch -c estilo-recepcion origin/main
```

Abre un PR en borrador en cuanto termines la primera pantalla, para que el dueño pueda verlo pronto:

```bash
git push -u origin estilo-recepcion
```

Luego abre el PR en GitHub como borrador, con base `main`.

### B3. Cómo hacer una pantalla

1. Levanta la app con datos simulados (`USE_MOCKS=true` en `app/.env`, como en `app/.env.example`; [setup-demo.md](setup-demo.md) explica el archivo):

   ```bash
   npm --prefix app run dev
   ```

   Abre la página en el navegador. La dirección y el puerto salen en la terminal.
2. Abre al lado la página del lienzo de esa pantalla. La lista dice cuál es.
3. Aplica los puntos de la lista de esa pantalla, primero los de prioridad alta. Usa las constantes de `ui/look-*.ts` en lugar de escribir otra vez la misma cadena larga de clases.
4. Vuelve a comparar con el lienzo a 1280 px y a 320 px de ancho. Luego usa solo el teclado: recorre la pantalla con Tab y comprueba que el foco siempre se ve.
5. Corre las verificaciones de la sección 5.
6. Haz commit solo de los archivos de esa pantalla:

   ```bash
   git add <archivos>
   git commit -m "Dar a <pantalla> el aspecto del lienzo"
   git push
   ```

7. Pasa a la siguiente pantalla. Cuando termines el área completa, marca el PR como "Ready for review" y avísale al dueño.

Si un punto de la lista ya no coincide con el código (cambió el archivo o el elemento), haz lo que el punto pretende y dilo en la descripción del PR.

### B4. Seis arreglos pequeños que van con el estilo

La revisión del PR 53 dejó seis arreglos pequeños en pantallas de Recepción y Paciente. Hazlos en la rama de estilo de esa área, como primer commit de la rama, para que nunca choquen con el PR 51. Son los únicos cambios de comportamiento permitidos en la Tarea B:

| Rama | Pantalla | Qué cambiar |
| --- | --- | --- |
| `estilo-recepcion` | Personal | Limpia el aviso de "desconocido" cuando cambia el tipo de persona. |
| `estilo-recepcion` | Registro | La búsqueda previa debe tratar como "no encontrado" solo el error de no encontrado; cualquier otra falla muestra su mensaje. |
| `estilo-recepcion` | Llegadas | Actualiza el texto del aviso de "desconocido" después de reprogramar. |
| `estilo-recepcion` | Reprogramar | Liga el error del horario a su grupo de opciones con `aria-describedby`. |
| `estilo-paciente-citas` | Citas | El enlace para agendar el reemplazo debe respetar `canBook`. |
| `estilo-paciente-citas` | Revisión de agendar | El reemplazo de una inasistencia no es "seguimiento del caso"; usa la redacción de reemplazo que la pantalla ya usa en otro lugar. |

## 5. Verificaciones antes de cada push

```bash
python scripts/front_quality_check.py
npm --prefix app run typecheck
npm --prefix app test
npm --prefix app run build
```

Si en Windows no existe `python`, usa `py`. El primer comando debe reportar 0 errores y los otros tres deben terminar sin errores. Si cambiaste un archivo Markdown, corre también `python scripts/trace_check.py`; debe reportar 0 errores.

## 6. Prompt para pegar en tu Claude

> Trabajo en el repositorio Proyecto_Hospital. Lee completo `teammates/tasks/handoff-2026-12-08-pr51-and-style.md` (o su versión en español en `espanol/teammates/tasks/handoff-2026-12-08-pr51-and-style.md`) y `teammates/tasks/front-quality.md`, y sigue la guía paso a paso, en orden, sin saltarte ni inventar pasos. Reglas que no rompes nunca:
> - No tocas `espanol/DB/`, `app/server/`, `app/shared/`, `app/web/src/style.css` ni `app/web/src/ui/`.
> - No cambias textos, datos, ids, roles ARIA ni comportamiento al dar estilo.
> - Nada de archivos CSS, `style=""`, colores hexadecimales en TypeScript, `dark:`, `innerHTML`, aserciones `!` ni archivos de más de 150 líneas.
> - Si el lienzo rompe una regla de calidad, gana la regla.
> - No usas la marca `xd`.
> - Nunca haces push forzado ni rebase, y agregas archivos por nombre.
>
> Antes de cada push corres las cuatro verificaciones de la sección 5. Si un paso no funciona como está escrito, o necesitas un dato, una ruta o una clase compartida que no existe, te detienes y me dices qué le tengo que preguntar al dueño. Empieza por la Tarea A, paso A1. El paso A2 y la Tarea B esperan a que el dueño me avise.
