# Guiones de demostración para SSMS (PROVISIONAL)

Cada guion muestra un estado ANTES, un `EXEC` con `@fecha_referencia` y un estado DESPUÉS. Trabajan sobre los escenarios que crea `../preparar_escenarios_demo.sql`. No forman parte del script único `hospital_completo.sql`.

## Orden de ejecución

0. **Construye la base el mismo día de la demostración.** Las fechas de F (citas futuras) y las citas de `007_datos_prueba.sql` son relativas a la hora de construcción: una base construida días antes deja a DOC-ONC-00030 sin su cita futura (guion 07) y mueve las bandas. Con Docker, `npm run demo:reset`; en la laptop sin Docker, `npm run demo:local-reset` (más abajo).
1. **Detén el servidor de la aplicación.** Su temporizador ejecuta `usp_ejecutar_barridos` cada 60 s y barrería C, C2, C3, E y E2 antes de que corran los guiones. `demo.mjs scenarios` lo detiene y `demo-db.mjs` se niega si responde; `demo.mjs reset` reconstruye toda la pila con la aplicación encendida y solo prepara las recetas (quedan en el pasado, no las consume el barrido), así que corre `npm run demo:scenarios` después, que sí detiene el servidor.
2. **Preparar**, **dentro del horario de los médicos y poco antes** de la demostración (con la base `Hospital` ya construida con el script completo, `hospital_completo.sql`), en este orden:
   1. `../preparar_demo_recetas.sql` (una sola vez; el reinicio de la base lo corre solo). Agrega 4 recetas emitidas de DOC-MGE-00014 a unos −40, −25, −12 y −3 días para el punto (b) de la rúbrica. Si ya existen los pacientes «Demo Recetas», dice «ya preparado» y no crea nada. Va antes que los escenarios porque reserva horas pasadas del médico.
   2. `../preparar_escenarios_demo.sql`. Se puede volver a correr: cada corrida usa pacientes nuevos («Demo A», «Demo B», etc., apellido «Escenario») y deja en reposo lo de la corrida anterior sin borrar nada de la bitácora. La última tabla indica folio, paciente, médico, estado, para qué sirve cada escenario y, nuevo, `acceso_paciente` (el correo con el que inicia sesión el paciente del escenario) y `acceso_medico` (el identificador del médico de la cita). C, C2 y C3 quedan con el plazo de pago vencido o por vencer, y E y E2 con más de 16 minutos desde el inicio, así que los guiones muestran el cambio en cuanto se prepara.
   3. `../preparar_demo_llegadas.sql` (una vez por día; si ya hay citas de hoy lo dice y no hace nada). Crea los pacientes «Demo Llegada …» para la demostración de llegadas.
   - **Horario:** G empieza a ±15 minutos de la preparación; si se corre fuera de horario, G entra directo (columna `via` = «directo») y antes de su hora de inicio `usp_iniciar_consulta` da 51151. Las bandas de A, B e I se miden contra la hora real: prepara menos de 2 horas antes.
   - **Contraseña:** las cuentas «Demo X Escenario», «Demo Llegada …» y «Demo Recetas …» inician sesión con la contraseña pública de demostración (la de las cuentas de demostración de `app/README.md`, sección «Demo accounts»); su hash es el mismo de `007_datos_prueba.sql`. Los médicos y el personal usan los identificadores de la tabla final.
   - **Médicos reservados:** DOC-ONC-00030 (su baja se rechaza, tiene una cita futura pagada) y DOC-ONC-00031 (su baja se acepta) son para el guion 07; ninguna preparación los elige.
3. **Guiones 01 a 06** (cualquier orden; cada uno usa su propio escenario). Si un escenario ya se consumió o lo barrió el servidor, el guion imprime un AVISO y termina antes de su primer `EXEC`; en ese caso vuelve a preparar:

| Guion | Muestra | Escenarios |
| --- | --- | --- |
| `01_sp_vencer_citas.sql` | `usp_vencer_citas`: plazo de pago de 8 horas | C |
| `02_sp_marcar_inasistencias.sql` | `usp_marcar_inasistencias`: No acudió (D-91) | E |
| `03_cancelaciones.sql` | los 5 casos de cancelación: menos de 24 h (0 %), menos de 48 h (50 %), más de 48 h (100 %), falta de pago a las 8 h y cancelación del médico aprobada por recepción (100 %) | B, A, I, C2, F |
| `04_estatus.sql` | de 1 a 2 (pago) y de 2 a 7 (No acudió) | D, E2 |
| `05_trigger_update.sql` | un `UPDATE` rechazado por el trigger de la bitácora (error 51100), dentro de una transacción que se deshace | H |
| `06_trigger_insert.sql` | un `INSERT` con el folio de otra cita, rechazado por el disparador AFTER INSERT de D-115 (error 51090), y un `INSERT` correcto que pasa; los dos se deshacen | H |

4. **Guiones de la rúbrica 3P (07 a 10).** Corren con el servidor detenido o encendido (no consumen escenarios); el 09 pide el servidor encendido unos minutos antes:

| Guion | Muestra | Escenarios |
| --- | --- | --- |
| `07_baja_medico.sql` | baja de médico (punto h): la de DOC-ONC-00030 se rechaza con 51066 y el folio; la de DOC-ONC-00031 se acepta (las tres marcas inactivas y el evento `deactivated`), se conserva su historial y sus recetas y se reactiva. Se puede repetir | ninguno (médicos reservados de la semilla) |
| `08_lecturas_rubrica.sql` | solo lectura, requiere la migración 038: (a) bitácora de citas de un paciente vista por un médico, por id y por nombre, con la hora UTC al lado de la hora local; (b) recetas por cédula, por nombre y la lista de la aplicación; (e) citas por nombre con título; (h) historial de citas del paciente 12; (c) ticket de los pacientes 10 y 12 | ninguno (semilla y «Demo Recetas») |
| `09_barrido_servidor.sql` | solo lectura: los cambios a estado 3 o 7 con `tipo_actor = system` de los pacientes «Demo … Escenario», con la hora local, para mostrar lo que escribió el barrido del servidor | C, C3, E, E2 (los consume el servidor) |
| `10_trigger_bitacora_catalogo.sql` | (opcional) un `UPDATE` de precio dentro de una transacción con ROLLBACK, para mostrar el trigger que registra `trg_servicio_bitacora_catalogo` | ninguno |
| `11_sps_y_triggers_elegidos.sql` | los 2 procedimientos y los 2 triggers que eligió el equipo: `usp_listar_especialidades` (adulto contra menor), `usp_registrar_entrada_inventario` (con ROLLBACK, y 51041 con cantidad negativa), `trg_partida_receta_inmutable` (un `INSERT` en una receta emitida, 51150) y `trg_venta_finalizada_inmutable` (un `UPDATE` de una venta cobrada, 51039); no deja cambios | ninguno |

5. **Arranca el servidor** y, después, usa G (cita de hoy pagada con la llegada registrada): ningún guion la toca; el médico elabora la receta desde la aplicación. Con el servidor encendido unos minutos corre el 09: C3 (plazo de 8 h por vencer unos 5 minutos después de preparar) y los demás los barre el servidor. Ojo: la limpieza de `preparar_escenarios_demo.sql` usa los mismos procedimientos y también deja filas `system` (de las corridas anteriores, con la hora de la preparación); las del servidor son las posteriores.

## Contra la base del contenedor Docker

Con la pila de `npm run demo` (servicios `db`, `db-init` y `app` de `docker-compose.yml`; el contenedor de la base se llama `<proyecto>-db-1`, por omisión `hospital-db-1`). Corre todo desde la raíz del repositorio (o con `npm run` desde `app/`), con las mismas `COMPOSE_PROJECT_NAME` y `DB_HOST_PORT` que usaste para arrancar. No necesitas Node ni `npm ci` en el anfitrión para la preparación: `demo.mjs` usa el `sqlcmd` del contenedor, que trae la contraseña de `sa` en su variable `MSSQL_SA_PASSWORD` (no la escribas ni la copies).

```bash
# Con un comando (desde app/):
npm run demo:reset          # reconstruye todo y deja las 4 recetas de DOC-MGE-00014 (sugiere correr los escenarios después)
npm run demo:scenarios      # detiene el servidor, copia las pruebas al contenedor, prepara los escenarios y muestra la tabla
npm run demo:scenarios -- --start-app   # igual, y vuelve a arrancar el servidor al terminar (no lo uses antes de los guiones 01 a 06)

# O a mano, con los mismos pasos:
docker compose stop app            # detener solo el servidor; la base sigue corriendo
DB=$(docker compose ps -q db)
docker cp espanol/DB/pruebas/. "$DB":/tmp/pruebas   # copiar las pruebas; con /. copia el contenido, aunque /tmp/pruebas ya exista
SQLCMD='/opt/mssql-tools18/bin/sqlcmd -C -b -I -d Hospital -U sa -P "$MSSQL_SA_PASSWORD" -i'
docker exec "$DB" bash -c "$SQLCMD /tmp/pruebas/preparar_demo_recetas.sql"      # una sola vez, antes de los escenarios
docker exec "$DB" bash -c "$SQLCMD /tmp/pruebas/preparar_escenarios_demo.sql"
for n in 01_sp_vencer_citas 02_sp_marcar_inasistencias 03_cancelaciones 04_estatus 05_trigger_update 06_trigger_insert 07_baja_medico 08_lecturas_rubrica 09_barrido_servidor 10_trigger_bitacora_catalogo; do
  docker exec "$DB" bash -c "$SQLCMD /tmp/pruebas/demo_ssms/$n.sql"
done
docker compose start app           # volver a arrancar el servidor (el 09 y la receta de G lo necesitan encendido)
```

El orden es el de la sección anterior: primero la preparación y después los guiones 01 a 06 (cualquier orden entre sí; el 03 conviene correrlo dentro de las 2 horas siguientes a la preparación), con el servidor detenido; el 07 y el 08 no consumen nada y el 09 pide el servidor encendido unos minutos antes. `-b` detiene el guion ante un error; `-I` es obligatorio (activa `QUOTED_IDENTIFIER`). Para repetir la demostración, vuelve a copiar la carpeta si cambió y repite la preparación y los guiones. Si no usas `docker compose` desde la raíz, sustituye `$DB` por el nombre del contenedor (`docker ps`). En Windows, corre el bloque en WSL o en Git Bash con `MSYS_NO_PATHCONV=1` (para que no reescriba las rutas `/tmp/...` y `/opt/...`), o abre los archivos en SSMS conectado a `127.0.0.1,<DB_HOST_PORT>` con el orden de la sección anterior (detén antes el servidor con `docker compose stop app`).

## En la laptop del presentador, sin Docker (D-146)

El mismo contenido, con el ejecutor en Node `scripts/demo-db.mjs`, contra el SQL Server propio del presentador (2019 o posterior, TCP 1433 y modo mixto). Requisito: `npm ci` en `app/` (la laptop ya lo necesita para el servidor) y `app/.env` con `DB_SERVER`, `DB_PORT`, `DB_NAME=Hospital` y `DB_PASSWORD` (la contraseña del login `app_hospital`).

```bash
# Desde app/, con el servidor detenido (el comando se niega si /api/health responde):
npm run demo:local-reset            # imprime servidor, puerto y origen de cada valor, pide escribir RESET (o --yes sin terminal), borra y reconstruye Hospital, fija la contraseña de app_hospital, prepara recetas, escenarios y llegadas e imprime la tabla
npm run demo:local-reset -- --ssms  # igual, y al final recuerda el orden de los guiones de SSMS
npm run demo:escenarios             # solo prepara otra vez los escenarios (se puede repetir)
```

`reset` elimina `Hospital` en el servidor que resulte de las variables de entorno (que sustituyen a `app/.env`) y del archivo: por eso imprime el destino y espera la confirmación antes de tocar nada. El administrador de SQL Server sale de `DB_ADMIN_USER` y `DB_ADMIN_PASSWORD` (variables de entorno o `app/.env`); si faltan, los pide en la terminal (la contraseña sin eco). Nunca los imprime ni los guarda. Después abre los guiones en SSMS conectado a esa instancia, con la base `Hospital`. Pendiente de probar: SQL Server 2025 Express con TCP 1433 y modo mixto (lo prueba el presentador).

## Notas

- Elige la base `Hospital` en SSMS (los guiones empiezan con `USE Hospital;`) y ejecuta cada archivo completo. Con `sqlcmd` usa siempre `-I`.
- Los guiones 01 a 04 consumen su escenario: para repetirlos, vuelve a correr la preparación. El 05, el 06, el 07 y del 08 al 10 se pueden repetir sin preparar de nuevo (el 07 deja un par de eventos más en la bitácora de cuentas, que es de solo inserción).
- Los guiones 01 a 04 usan una referencia fija (plazo + 1 min, inicio + 16 min) que nunca queda en el futuro; con la preparación actual ya está cumplida.
- Las horas «a unas 30 h» o «hace 10 minutos» se cuentan desde que se corrió la preparación; el guion 03 usa la hora real en los casos 1 a 3, así que córrelo dentro de las 2 horas siguientes (si no, vuelve a preparar).
- Para dejar las citas «en la posición pedida» la preparación agenda con una `@fecha_referencia` en el pasado; el detalle de cada truco está en los comentarios del archivo. Si la agenda de los médicos no cubre la hora pedida (por ejemplo, de noche o en domingo), inserta la cita directo y lo dice en la columna `via`.
- `espanol/` no tiene espejo en inglés (`scripts/mirror-exclusions.txt`).
