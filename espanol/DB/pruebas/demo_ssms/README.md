# Guiones de demostración para SSMS (PROVISIONAL)

Cada guion muestra un estado ANTES, un `EXEC` con `@fecha_referencia` y un estado DESPUÉS. Trabajan sobre los escenarios que crea `../preparar_escenarios_demo.sql`. No forman parte del script único `hospital_completo.sql`.

## Orden de ejecución

1. **Detén el servidor de la aplicación.** Su temporizador ejecuta `usp_ejecutar_barridos` cada 60 s y barrería C, C2, E y E2 antes de que corran los guiones.
2. **Preparar** (justo antes de la demostración, con la base `Hospital` ya construida, 001 a 022):
   `../preparar_escenarios_demo.sql`. Se puede volver a correr: cada corrida usa pacientes nuevos («Demo A», «Demo B», etc., apellido «Escenario») y deja en reposo lo de la corrida anterior sin borrar nada de la bitácora. La última tabla indica folio, paciente, médico, estado y para qué sirve cada escenario. C y C2 quedan con el plazo de pago ya vencido y E y E2 con más de 16 minutos desde el inicio, así que los guiones muestran el cambio en cuanto se prepara.
3. **Guiones 01 a 06** (cualquier orden; cada uno usa su propio escenario). Si un escenario ya se consumió o lo barrió el servidor, el guion imprime un AVISO y termina antes de su primer `EXEC`; en ese caso vuelve a preparar:

| Guion | Muestra | Escenarios |
| --- | --- | --- |
| `01_sp_vencer_citas.sql` | `usp_vencer_citas`: plazo de pago de 8 horas | C |
| `02_sp_marcar_inasistencias.sql` | `usp_marcar_inasistencias`: No acudió (D-91) | E |
| `03_cancelaciones.sql` | los 5 casos de cancelación: menos de 24 h (0 %), menos de 48 h (50 %), más de 48 h (100 %), falta de pago a las 8 h y cancelación del médico aprobada por recepción (100 %) | B, A, I, C2, F |
| `04_estatus.sql` | de 1 a 2 (pago) y de 2 a 7 (No acudió) | D, E2 |
| `05_trigger_update.sql` | un `UPDATE` rechazado por el trigger de la bitácora (error 51100), dentro de una transacción que se deshace | H |
| `06_trigger_insert.sql` | un `INSERT` con el folio de otra cita, rechazado por el disparador AFTER INSERT de D-115 (error 51090), y un `INSERT` correcto que pasa; los dos se deshacen | H |

4. **Arranca el servidor** y, después, usa G (cita de hoy pagada con la llegada registrada): ningún guion la toca; el médico elabora la receta desde la aplicación.

## Notas

- Elige la base `Hospital` en SSMS (los guiones empiezan con `USE Hospital;`) y ejecuta cada archivo completo.
- Los guiones 01 a 04 consumen su escenario: para repetirlos, vuelve a correr la preparación. El 05 y el 06 se pueden repetir sin preparar de nuevo.
- Los guiones 01 a 04 usan una referencia fija (plazo + 1 min, inicio + 16 min) que nunca queda en el futuro; con la preparación actual ya está cumplida.
- Las horas «a unas 30 h» o «hace 10 minutos» se cuentan desde que se corrió la preparación; el guion 03 usa la hora real en los casos 1 a 3, así que córrelo dentro de las 2 horas siguientes (si no, vuelve a preparar).
- Para dejar las citas «en la posición pedida» la preparación agenda con una `@fecha_referencia` en el pasado; el detalle de cada truco está en los comentarios del archivo. Si la agenda de los médicos no cubre la hora pedida (por ejemplo, de noche o en domingo), inserta la cita directo y lo dice en la columna `via`.
- `espanol/` no tiene espejo en inglés (`scripts/mirror-exclusions.txt`).
