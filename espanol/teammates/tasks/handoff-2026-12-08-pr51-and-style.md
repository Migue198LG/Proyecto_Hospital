# Entrega de trabajo 2026-12-08: rehacer el PR 51, un solo front y el plan de estilo

Para Diego, de parte del dueño del proyecto. Léelo completo una vez antes de tocar la rama. Explica qué pasó con el PR 51, qué cambiar en él y cómo se va a terminar el aspecto del front sin romper [front-quality.md](front-quality.md).

## 1. Dónde estamos

- Tus 12 correcciones a los hallazgos de Isaac (commit `87bb274`) ya están en `main`. Se fusionaron como PR 53, con 4 correcciones extra de la revisión del dueño: las páginas del médico mantienen en pantalla la falla fuera de la red (D-30, RN-45), el botón del PDF del comprobante se oculta en las citas gratuitas, el aviso del PDF conserva el foco y pertenece a una sola cita, y la lista de recepcionistas se actualiza después de crear una.
- Tu rama `front-hallazgos-isaac` (PR 51) tiene dos commits más nuevos que no se pueden fusionar así:
  - `f541833`: la migración `039_datos_rubrica_minimos.sql`, el `hospital_completo.sql` regenerado y un `.claude/launch.json` que solo funciona en Windows.
  - `d0eeeb7`: la migración `040_expediente_perfil_medico.sql`, el archivo de rutas `app/server/routes/doctorFile.ts`, los errores 51280 y 51281, las pruebas SQL y el front del médico para el expediente del paciente ("Ficha") y "Mi perfil".
- `main` ya tiene su propio `039_red_sesiones.sql` y `040_contrasena_temporal.sql`, así que tus dos números de migración están ocupados. El error 51280 ya es `OUTSIDE_HOSPITAL_NETWORK`: con tu rama fusionada, cada petición del personal fuera de la red respondería 409 "El expediente se abre…" en lugar de 403.
- Lo bueno se conserva: el expediente y el perfil respetan D-121, D-142 y D-87, son solo en sitio y de solo lectura, y los permisos son solo `EXECUTE`. El bloque 4 del servidor, del dueño, implementa tus dos rutas con tus rutas y tipos exactos, así que tu front sigue funcionando.

## 2. Reglas para evitar estos choques

1. **El dueño construye toda la base de datos, el servidor, la API y la seguridad** ([final/README.md](final/README.md), sección 2). Un PR del equipo nunca agrega una migración, un procedimiento, una prueba SQL, una ruta ni un código de error. Si una pantalla necesita datos o una ruta, pídeselo al dueño; el dueño publica primero el contrato, con datos simulados.
2. **Los números están reservados.** Las migraciones 041 a 043 son de los bloques 4 a 6 del servidor. Los números de error van por bloque en `espanol/DB/glosario.md`: 51280–51289 (039), 51290–51299 (040), 51300–51319 (bloque 4), 51340–51349 (bloque 5), 51360–51369 (bloque 6), 51370–51379 (bloque 7, clientes sin cuenta y datos de demostración). Nunca tomes un número que no te asignaron.
3. **Actualiza antes de trabajar.** Corre `git fetch origin` y `git merge origin/main` en tu rama antes de cada sesión de trabajo. No hagas rebase ni push forzado: el repositorio nunca reescribe la historia.
4. **Las reglas de calidad se quedan.** `python3 scripts/front_quality_check.py` debe reportar 0 errores, y `npm run typecheck`, `npm test` y `npm run build` en `app/` deben pasar. Un PR que falle cualquiera de ellos no se fusiona.
5. **Una sola versión de cada parte.** El front vive solo en los módulos de `app/web/src/` y en los cascarones de `app/web/`. Nunca recuperes nada de la rama `front-final` (sus archivos CSS, datos simulados, modo oscuro ni páginas raíz): úsala solo para mirar. Edita el módulo que ya existe de una página; nunca agregues un segundo módulo para la misma página.
6. **El lienzo y las reglas de calidad mandan sobre `front-final`.** Donde `front-final` se ve distinto de su lienzo, o rompe una regla, ganan el lienzo y la regla (sección 4).
7. **Archivos compartidos.** `.claude/` se comparte con todos por Git y el dueño trabaja en macOS: no subas un `launch.json` que solo funcione en Windows. Tus ajustes personales van en `.claude/settings.local.json`, que Git ignora.
8. **Tu marca de comentarios y commits.** `xd` es la marca del dueño. Agrega tu propia fila a la tabla de la sección "comment-xd" de `SKILLS.md` (tu `user.name` de Git y tu marca), o deja la marca vacía. No uses `xd`.

## 3. PR 51: qué cambiar, paso a paso

Trabaja en tu rama `front-hallazgos-isaac`.

1. Corre `git fetch origin` y `git merge origin/main`. Resuelve los conflictos del lado de `main`:
   - `docs/rubric-3p-map.md` y `espanol/docs/rubric-3p-map.md`: `main` tiene razón. El bloque 2 ya cerró el hueco del médico fuera de sitio (D-134).
   - `espanol/DB/glosario.md`: conserva la tabla de rangos de `main` y su fila 51280 `OUTSIDE_HOSPITAL_NETWORK`. Quita tus filas 51280 y 51281.
   - `espanol/DB/hospital_completo.sql`: toma el archivo de `main`.
2. Quita estos archivos de la rama. El dueño ya tiene una copia de cada uno.
   - `espanol/DB/039_datos_rubrica_minimos.sql`
   - `espanol/DB/040_expediente_perfil_medico.sql`
   - `espanol/DB/pruebas/preparar_demo_expediente.sql`
   - `espanol/DB/pruebas/prueba_expediente_medico.sql`
   - `app/server/routes/doctorFile.ts`, su registro en el servidor y `app/server/test/doctorFile.test.ts`
   - Las entradas `RECORD_NOT_OPEN` y `RECORD_APPOINTMENT_NOT_FOUND` de `app/server/errors.ts`
   - `.claude/launch.json`
3. Conserva el front:
   - Las páginas del médico en `app/web/src/final/medico/` (`ficha/`, `perfil/`, `consulta/load.ts`)
   - Los tipos `DoctorPatientFile` y `DoctorProfile` en `app/shared/contract.ts`
   - Las funciones del cliente que llaman a `GET /api/staff/doctor/patient-file/:folio` y `GET /api/staff/doctor/profile`

   El bloque 4 agrega esos mismos tipos y rutas. Sus campos extra son opcionales, y los errores conservan los nombres `RECORD_NOT_OPEN` y `RECORD_APPOINTMENT_NOT_FOUND`, con números en 51300–51319. Cuando el bloque 4 esté en `main`, vuelve a fusionar `origin/main` y toma el lado de `main` en `contract.ts`.
4. Los datos del punto de la rúbrica "al menos diez registros por tabla" son del dueño. Van en el bloque de datos de demostración, creados con los procedimientos reales: sin verificaciones "externas" en ventas que no tenían receta y sin filas de bitácora con fecha atrasada, porque las bitácoras son de solo inserción (RN-17). Gracias por encontrar las tres tablas con menos de diez filas; esa lista se usa tal cual.
5. Corrige los hallazgos del front de la revisión:

   | Archivo | Cambio |
   | --- | --- |
   | `final/medico/consulta/load.ts` | `patientFileOrNull(...).catch(() => null)` convierte cualquier falla en "El expediente se abre 24 horas antes…". Usa `null` solo para `RECORD_NOT_OPEN` y `RECORD_APPOINTMENT_NOT_FOUND`. Para cualquier otro error, muestra su mensaje en español (regla 13). |
   | `final/medico/perfil/main.ts` | `.catch(() => null)` tira el mensaje de la API. Muestra el mensaje del `ErrorCode`, no un genérico "Recargue la página". |
   | `final/medico/perfil/components/schedule.ts` | Quita la aserción no nula `blocks[0]!` (regla 5; el verificador la reporta). Muestra las horas con `ui/format.ts` en formato de 12 horas ("7:00 a. m."), no "07:00". Toma las fechas de vigencia por bloque, no solo del primero. Quita la clave `evening`: los turnos son `morning`, `afternoon` y `night`. |
   | `final/medico/perfil/components/summary.ts` | No muestres "Atiende a menores" en Pediatría (UI-D05, D-69). |
   | `final/medico/ficha/health.ts` | El valor actual es el más reciente de cada atributo (D-61), no la fila más reciente: una fila puede traer solo el peso o solo la estatura. |
   | `final/medico/ficha/history.ts` | El resultado de un servicio todavía no tiene "Descargar PDF" porque no hay ruta. Deja una nota visible de que está pendiente, para que el hueco no quede oculto. |
   | Etiquetas de mediciones | Usa "Registrado por el médico en consulta" (D-61), no "Medido por el médico en consulta". |

6. Corrige los seis puntos menores que quedaron de la revisión del PR 53:
   - **Citas:** el enlace para agendar una reposición ignora `canBook`.
   - **Revisión de agendar:** a la reposición por No-show le llama "seguimiento del caso".
   - **Personal (recepción):** el aviso de "desconocido" se queda en pantalla al cambiar el tipo de persona.
   - **Registro:** la consulta previa trata cualquier falla como "no encontrado".
   - **Llegadas:** el texto del aviso de "desconocido" queda viejo después de reprogramar.
   - **Reprogramar:** el error del horario no está ligado a su grupo de radios con `aria-describedby`.
7. Antes de hacer push, corre `front_quality_check.py`; luego `typecheck`, `test` y `build` en `app/`; y luego `python3 scripts/trace_check.py` si tocaste Markdown. Haz push normal, sin forzar.
8. **Orden:** el PR 51 se fusiona después de que el bloque 4 esté en `main`. Mientras tanto, déjalo como borrador. El dueño te avisa cuando entre el bloque 4.

## 4. El estilo: que se vea como los lienzos sin romper las reglas

Por qué hoy se ve distinto: tu `front-final` tenía el aspecto correcto, con archivos CSS. El PR 41 quitó esos archivos CSS porque la regla 7 solo permite Tailwind y los tokens de `style.css`, y las páginas se rehicieron sin el aspecto. El aspecto regresa como clases de Tailwind y tokens, nunca como archivos CSS ni como HTML pegado del lienzo (reglas 7 y 11).

El trabajo va en dos pasos, en este orden:

1. **La capa compartida del dueño (un PR del dueño).** `style.css` y `ui/**` son archivos del dueño.
   - Los tokens de la paleta "Clínica blanca" y la escala tipográfica van en `style.css`.
   - Las recetas de clases van en `ui/look-frame.ts`, `ui/look-form.ts` y `ui/look-list.ts`, y los avisos en `ui/notice.ts`.
   - `ui/controls.ts` se divide para que ningún archivo pase de 150 líneas.
   - `heading()` recibe un parámetro obligatorio `look: 'staff' | 'portal'`.
   - Se alinean los marcos del paciente, del médico y del personal.
   - No edites estos archivos tú.
2. **Tu parte: página por página (cuando la capa compartida y el PR 51 estén fusionados).** El dueño publica en `teammates/tasks/` la lista por pantalla con el archivo, el elemento, lo que muestra el lienzo y las clases exactas que hay que usar. Haz primero los puntos de prioridad alta. Los de prioridad media y baja son opcionales si no alcanza el tiempo. Cada punto cambia solo clases y la agrupación de elementos que ya existen: ni textos, ni datos, ni ids, ni roles ARIA, ni comportamiento.

Donde `front-final` o un tablero del lienzo rompe una regla, usa la variante que cumple:

- Sin tarjetas ni secciones en caja. Usa una columna sobre blanco, con una línea arriba donde haga falta separar.
- Ámbar solo como texto de urgencia, nunca como fondo de una caja.
- Sin verde: no está en la paleta.
- Menta solo para acciones, selección y lugar actual. Estados como "Pagada" no van en menta.
- Sin sombras y sin títulos en mayúsculas.
- Sin círculos numerados. Basta un número simple; se permite un punto pequeño de estado.
- Objetivos de al menos 44 px (`min-h-11`).
- Horas en formato de 12 horas con `ui/format.ts`.
- Puntos de corte copiados de `front-final`: en Tailwind, `max-[N]` significa "menor que N", así que `max-width: 900px` se escribe `max-[901px]`.

Los puntos que cambian un texto o un comportamiento son decisión del dueño y no entran en este pase: los íconos, el menú compacto, "Leer menos", la etiqueta visible del campo de especialidad y el orden del panel de revisión en móvil.

## 5. Un solo front: lo que quita el dueño

Después de este pase, el dueño quita de `main`, en un PR revisado, cada versión vieja o duplicada de una parte, para que cada página y cada pieza compartida exista una sola vez. Si encuentras dos módulos para la misma página, avísale al dueño; no borres archivos de `main` por tu cuenta.
