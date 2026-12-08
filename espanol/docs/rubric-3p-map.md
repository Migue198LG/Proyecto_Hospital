# Mapa de la rúbrica del tercer parcial: dónde se muestra cada punto

Estado: borrador, 2026-12-07. Asocia cada una de las 11 filas de la rúbrica del tercer parcial (`contexto/Rúbrica_Eval_Proyecto_3P.pdf`; los pesos suman 100) con la ruta, el objeto SQL y la demostración que la muestra, tal como los construyen la migración `espanol/DB/038_rubrica_3p.sql` y el servidor del bloque de rúbrica. Complementa `../plans/2026-12-06-final-delivery-rubric.md`, que guarda lo que pide la rúbrica y las decisiones que la cubren, y no decide nada: aquí cada D-*, RN-* y UI-* se cita, nunca se define. El nombre del archivo rompe a propósito el patrón `docs/NN-<slug>.md` (véase `10-repository-structure.md`).

**Nota sobre el front.** El front corre sobre la API (PR 41): las páginas del paciente, recepción, caja, administración y médico leen el servidor real. Las dos pantallas del médico de la rúbrica, la lista de recetas con todo el historial y la bitácora de pacientes, usan `GET /api/staff/doctor/prescriptions` (página «Recetas») y `GET /api/staff/doctor/patient-log` (página «Bitácora de citas», por nombre completo o número de paciente) desde el PR 45; los mismos puntos también se muestran por la API (`app/server/requests.http`) y en SSMS (`espanol/DB/pruebas/demo_ssms/`). Desde el 2026-12-08 el expediente que ve el médico (UI-D03) y «Mi perfil» (D-121) también leen la base, con `usp_expediente_doctor` y `usp_perfil_doctor` de la migración `040_expediente_perfil_medico.sql` (`GET /api/staff/doctor/patient-file/:folio` y `GET /api/staff/doctor/profile`, solo en sitio); `espanol/DB/pruebas/preparar_demo_expediente.sql` da a la paciente de la semilla Lucía Hernández una cita pagada con DOC-MGE-00014 en este momento, con su llegada registrada, para mostrarlo. La migración `041_reembolso_caso_pago_publico_alergias.sql` agrega tres más: el paciente elige en línea el reembolso de un caso de consulta incompleta (D-79), un paciente sin cuenta paga la cita que le agendó recepción en la página pública «Pagar con línea de captura» (D-139) y el médico registra alergias durante la consulta en curso (MED-04). Recepción todavía no tiene una pantalla para agendar la cita de un paciente sin cuenta.

Las rutas del personal funcionan solo desde la red del hospital; las rutas del médico que se listan aquí también son solo en sitio (D-122), salvo que hoy `POST` y `GET /api/staff/doctor/cancellation-requests`, `GET /api/staff/doctor-agenda`, `PATCH /api/staff/me/contact` y `PATCH /api/staff/me/password` siguen accesibles fuera de sitio por `DOCTOR_OFF_SITE` de `app/server/network.ts` (las rutas de consulta, receta y bitácora ya son solo en sitio): una diferencia con D-122 que el bloque 2, aún pendiente, cierra en `app/server/network.ts`. Los datos de la demostración salen de `espanol/DB/pruebas/preparar_escenarios_demo.sql` (su tabla final da `acceso_paciente` y `acceso_medico` de cada escenario), de `preparar_demo_recetas.sql` y de la semilla, que la migración `039_datos_rubrica_minimos.sql` (solo datos, 2026-12-08) completa para que cada tabla que lee la rúbrica tenga al menos 10 filas (verificaciones de receta de las ventas, bitácora de cambios del catálogo y sesiones pasadas); toda cuenta de demostración inicia sesión con la contraseña pública de demostración de `app/README.md`.

## Mapa

| Punto de la rúbrica | Pts | Pantalla o ruta (rol y red) | Objeto SQL | Cómo se demuestra | Decisiones |
| --- | --- | --- | --- | --- | --- |
| Cancelar cita | 15 | `GET /api/appointments/:folio/cancellation` y `POST /api/appointments/:folio/cancel` (paciente); `POST /api/staff/doctor/cancellation-requests` (médico; hoy también accesible fuera de sitio, véase la nota de arriba); `POST /api/staff/reception/cancellation-requests/:id/decision` (recepción, en sitio); el plazo de 8 h, por el temporizador | `fn_porcentaje_reembolso`, `fn_bandas_cancelacion`, `usp_vista_previa_cancelacion`, `usp_cancelar_cita`, `usp_vencer_citas`, `usp_solicitar_cancelacion_doctor`, `usp_resolver_solicitud_cancelacion` | Escenarios A (50 %), B (0 %), I (100 %), C y C2 (8 h) y F (doctor, 100 %) de `preparar_escenarios_demo.sql`; API con el `acceso_paciente` de su tabla; SSMS `03_cancelaciones.sql` | RN-06, RN-07, RN-08, D-36, D-75, D-132 |
| Actualizar estatus de la cita | 15 | `POST /api/appointments/:folio/payment` (paciente; con «Simular pago rechazado», D-138); No acudió, por el temporizador cada 60 s | `usp_pagar_cita_simulado`, `usp_marcar_inasistencias`, `usp_ejecutar_barridos` | Escenario D (1→2) y E y E2 (2→7); SSMS `04_estatus.sql` y `09_barrido_servidor.sql`; el registro del servidor muestra «Sweep: …» | D-38, D-89, D-131, D-148 |
| Dar de alta y de baja a un doctor | 5 | `POST /api/staff/reception/doctors` y `POST /api/staff/reception/staff/:employeeId/status` (recepción, en sitio) | `fn_bloqueos_baja_doctor`, `usp_cambiar_estado_cuenta_personal`; la cuenta se marca inactiva y nunca se borra | SSMS `07_baja_medico.sql`: DOC-ONC-00030 se rechaza (51066 con folios) y DOC-ONC-00031 se acepta y conserva su historial; API 409 y 200 | D-35, D-116, D-126 |
| Mostrar solo las citas del médico | 5 | Solo SSMS (sin ruta) | `usp_citas_por_nombre_medico` (redefinido en 038) | SSMS `08_lecturas_rubrica.sql` con `N'Dr. Andrés Salas Quiroga'`: citas atendidas y pendientes de atención | D-122 |
| Generar una receta | 10 | `POST /api/staff/doctor/consultations/:folio/start`, `PUT …`, `POST …/close`, `GET /api/staff/doctor/prescriptions/:folio` y `…/pdf` (médico, en sitio) | `usp_iniciar_consulta`, `usp_guardar_consulta`, `usp_cerrar_consulta`, `usp_obtener_receta_doctor`, `usp_resultado_receta`, `fn_inicio_consulta_permitido` | Escenario G (cita de hoy con su llegada; el médico es el `acceso_medico` de la tabla): iniciar, escribir 2 o 3 medicamentos y la duración, cerrar (la cita queda «Atendida») y abrir la vista y el PDF | D-30, D-55, D-57, D-112, D-120 |
| Emitir el total a pagar del paciente (ticket) | 10 | `GET /api/staff/tickets/patients/:id` (recepción y administrador, en sitio) | `usp_emitir_ticket_paciente`, `fn_ticket_paciente`, `fn_total_ticket_paciente`; `usp_ticket_paciente` (administrador, SSMS) | Pacientes 10 (2555.00 en 5 líneas) y 12 (1080.00 en 5 líneas) de la semilla; API y SSMS `08_lecturas_rubrica.sql` | D-113, D-144, D-147 |
| Mostrar todas las recetas emitidas por el médico | 10 | `GET /api/staff/doctor/prescriptions` (el médico de la sesión, todo el historial, en sitio); por nombre o cédula, en SSMS | `usp_listar_recetas_doctor` (app), `usp_recetas_emitidas_medico` (SSMS, sin acentos) | SSMS `08_lecturas_rubrica.sql` por la cédula del médico (se lee de la base) y por `N'andres salas quiroga'`; API con DOC-MGE-00014 después de `preparar_demo_recetas.sql` (4 recetas que se suman a las 2 de la semilla) | D-122, D-142 |
| Mostrar al médico la bitácora de sus pacientes | 10 | `GET /api/staff/doctor/patient-log?patientId=` o `?name=` (médico, en sitio) | `usp_listar_bitacora_citas_paciente`, `vw_doctor_bitacora_citas` | DOC-MGE-00014 con el paciente 12: 14 movimientos de 4 médicos (confirmados sobre 001–038), el diagnóstico solo en las citas del propio médico y «—» en las demás; DOC-CAR-00001 da 0 filas; SSMS `08` | D-114, D-117 |
| 2 procedimientos almacenados | 5 | SQL Server (el servidor también los ejecuta por `usp_ejecutar_barridos`) | `usp_vencer_citas`, `usp_marcar_inasistencias` | SSMS `01_sp_vencer_citas.sql` y `02_sp_marcar_inasistencias.sql`, con el antes y el después | D-51, D-89 |
| 2 triggers (INSERT y UPDATE) | 10 | SQL Server | `trg_bitacora_estado_cita_valida_insercion` (AFTER INSERT), `trg_bitacora_estado_cita_solo_insercion` (INSTEAD OF UPDATE, DELETE); extra: `trg_servicio_bitacora_catalogo` (AFTER INSERT, UPDATE, registra) | SSMS `06_trigger_insert.sql` (51090) y `05_trigger_update.sql` (51100); extra `10_trigger_bitacora_catalogo.sql` | D-115 |
| Historial de citas del paciente | 5 | `GET /api/patients/:id/appointments` (el propio paciente o su tutor); por nombre, en SSMS | `usp_listar_citas_paciente` (app), `usp_historial_citas_paciente` (SSMS) | Paciente 12 (Lucía Hernández Ortega): 5 citas en 4 estados; SSMS `08` por id y por nombre | UI-P05 |

Total: 100.

## Diferencias entre la rúbrica y las decisiones

Para mencionar al profesor; aquí no se cambia ninguna.

1. **Inasistencia.** El sistema marca «No acudió» a inicio + 15 minutos sin llegada (D-131, D-148), antes del «transcurrido el día de la cita» de la rúbrica. No hay llegada tardía.
2. **Ticket.** La rúbrica pide «el total a pagar»; el ticket suma lo **ya pagado** en servicios y ventas finalizadas, sin adeudos (D-113). Lo emiten recepción y el administrador, y recepción ve solo el ticket (D-147).
3. **Receta, «solo si ya es la fecha de la cita».** El sistema es más estricto: exige la llegada registrada (D-55) y no deja empezar la consulta antes de la hora programada (regla provisional de los procedimientos de consulta). En cambio, permite cerrar hasta inicio + 24 h (D-57), aunque caiga al día siguiente.
4. **Límites de las bandas.** A 48 h justas se devuelve el 100 % y a 24 h justas el 50 %. Desde el inicio ya no se puede cancelar (RN-07, D-75).
5. **Falta de disponibilidad del doctor.** No es una ausencia registrada (D-132), sino la solicitud del doctor con motivo, aprobada por recepción antes del inicio, con el 100 % (RN-08, D-36, D-122).
6. **Plazo de pago de 8 h.** Corre desde que se agenda y lo aplica un barrido del servidor cada 60 s (puede llegar hasta 60 s tarde) y cada lectura o escritura de las citas del paciente. No usa SQL Server Agent (D-89). La lista de reembolsos lee el estado efectivo sin barrido, y la hora que guarda el barrido de un reembolso completado puede ser hasta 60 s posterior a la mostrada.
7. **Recetas «pasando su nombre completo o cédula».** En la app el médico ve solo las suyas, por sesión (D-142). La búsqueda por nombre o cédula se muestra en SSMS.
8. **Citas del médico por nombre.** Se muestran en SSMS. La app del médico tiene su agenda y sus consultas por sesión (D-122).
9. **Bitácora.** El diagnóstico sale solo de las recetas que emitió el médico que consulta, y «—» en las demás (D-114). El médico solo ve pacientes con quienes tiene una cita en estado 2, 5, 6 u 8 (D-117). El diagnóstico se repite en cada movimiento de la misma cita.
10. **Baja de médico.** Además de las citas asignadas, la bloquean una consulta por cerrar y una solicitud de cancelación pendiente (D-126). Es una desactivación; nunca se borra.
11. **Trigger UPDATE.** Es INSTEAD OF UPDATE, DELETE y *rechaza* el cambio, para que la bitácora sea de solo inserción. El de INSERT valida la fila (D-115). Como extra, hay un trigger que *registra* en la bitácora del catálogo.
12. **Historial del paciente.** El paciente lo ve en la app por su sesión. La búsqueda por id o nombre completo se muestra en SSMS.

## Guion de la demostración

Ensayado el 2026-12-08 sobre una base construida desde `main` (f3136cc, más el PR 46): cada fila del mapa funcionó en la app y en SSMS. Síguelo en este orden sobre una sola base, para que ningún escenario se use dos veces. Toma los correos, los identificadores de los médicos y los folios de la tabla final de `preparar_escenarios_demo.sql` (columnas `folio`, `acceso_paciente` y `acceso_medico`); los que se nombran aquí son los de una primera corrida y cambian en cada corrida. Los números de «Qué decir» son los de «Diferencias entre la rúbrica y las decisiones», arriba.

### Antes de la clase

1. Construye la base el mismo día: `npm run demo:local-reset` en la laptop del presentador o `npm run demo:reset` con Docker (`espanol/DB/pruebas/demo_ssms/README.md`). Prepara los escenarios menos de 2 horas antes de la clase y dentro del horario de los médicos; si no, G entra directo y no puede empezar antes de su hora, y se mueven las bandas de reembolso de A, B e I.
2. Deja detenido el servidor de la aplicación hasta el paso 3 de abajo.
3. Las pantallas del personal solo funcionan desde las direcciones de `HOSPITAL_NETWORK_CIDRS` (`app/README.md`); revisa que la dirección del navegador esté en la lista.

### Frente al profesor

| Paso | Punto de la rúbrica | Quién | Qué hacer | Qué se ve | Qué decir |
| --- | --- | --- | --- | --- | --- |
| 1 | 2 procedimientos almacenados | SSMS, servidor detenido | Corre `01_sp_vencer_citas.sql` (C) y `02_sp_marcar_inasistencias.sql` (E) | Antes y después: C pasa a «Cancelada por falta de pago» y E a «No acudió» | 6 y 1 |
| 2 | 2 triggers | SSMS, servidor detenido | Corre `06_trigger_insert.sql` y `05_trigger_update.sql` (H; los dos se deshacen); opcional `10_trigger_bitacora_catalogo.sql` | Los errores 51090 y 51100; la bitácora no cambia | 11 |
| 3 | Actualizar el estatus (temporizador) | Servidor | Arranca el servidor; no corras `03` ni `04`, que consumen A, B, I, C2, F, D y E2 | En menos de un minuto el registro muestra «Sweep: …»; C3 vence unos 5 minutos después de la preparación | 6 |
| 4 | Cancelar una cita | Paciente A | «Citas», «Cancelar cita» | La vista previa del 50 % con las tres bandas, luego «Cancelada por el paciente» y el reembolso en proceso | 4 |
| 5 | Cancelar una cita | Pacientes B e I | Lo mismo | B: 0 %. I: 100 %, y «Ver seguimiento del reembolso» | 4 |
| 6 | Cancelar una cita (médico) | `REC-00001` | «Cancelaciones», la solicitud de F con su motivo, «Aprobar», «Confirmar aprobación» | «Cancelada por el doctor», reembolso del 100 % | 5 |
| 7 | Actualizar el estatus | Paciente D | «Citas», «Pagar en línea», «Pagar en línea» | «Pago verificado»: estado 1 a 2 | — |
| 8 | Actualizar el estatus y 8 horas (temporizador) | SSMS | Corre `09_barrido_servidor.sql` | Los cambios a 3 y 7 que escribió el sistema (C2, C3, E2), con la hora local | 6 y 1 |
| 9 | Dar de alta y de baja a un médico | `REC-00001` | «Personal», «Registrar personal», «Médico»; llena con datos ficticios, «Registrar» | El identificador generado y una contraseña temporal que se muestra una sola vez | — |
| 10 | Dar de alta y de baja a un médico | `REC-00001` | «Personal»: «Desactivar» a DOC-ONC-00030 con un motivo, luego a DOC-ONC-00031 | 00030 se rechaza con «Cita que impide la baja» y su folio; 00031 «Se desactivó la cuenta» | 10 |
| 11 | Generar una receta | El médico de G (`acceso_medico`) | «Agenda», «Ir a consultas», «Iniciar consulta»; escribe peso, estatura, hallazgos, diagnóstico, tratamiento, su duración, 2 o 3 medicamentos con indicaciones y el resultado; espera «Guardado»; «Cerrar consulta y emitir receta», «Cerrar y emitir receta» | El folio RCT-, la cita «Atendida», «Ver receta» e «Imprimir receta» (PDF) | 3; el paciente la recibe impresa y no la ve en el portal (D-142) |
| 12 | Emitir el total del paciente | `REC-00001` | «Ticket del paciente»: 10, luego 12 | $2,555.00 y $1,080.00, en 5 líneas cada uno | 2 |
| 13 | Mostrar todas las recetas que emitió el médico | DOC-MGE-00014 | «Recetas» | 6 recetas, de la más reciente a la más antigua; SSMS `08` (b) por cédula y por nombre | 7 |
| 14 | Mostrar al médico la bitácora de sus pacientes | DOC-MGE-00014 | «Bitácora de citas»: «Nombre completo» `lucia hernandez ortega`, o «Número de paciente» 12 | 14 movimientos de 4 médicos; el diagnóstico solo en las citas del propio médico; SSMS `08` (a) | 9 |
| 15 | Mostrar solo las citas del médico | SSMS | `08_lecturas_rubrica.sql`, parte (e) | Las citas del Dr. Andrés Salas Quiroga | 8 |
| 16 | Historial de citas del paciente | `lucia.hernandez@correo.demo` | «Citas», «Persona»: Lucía Hernández Ortega | 5 citas en 4 estados; SSMS `08` (h) | 12 |
| 17 | Dar de alta y de baja a un médico (base) | SSMS | `07_baja_medico.sql` | 51066 con el folio; 00031 dado de baja con su historial conservado, y luego reactivado | 10 |

### Detalles conocidos

- La pantalla de la consulta muestra «Esta función todavía no está disponible.» en los bloques de padecimientos y alergias, consultas anteriores y resultados de servicios. No son puntos de la rúbrica.
- Si el paso 10 ya dio de baja a DOC-ONC-00031, `07_baja_medico.sql` primero lo reactiva e imprime un aviso; la corrida sigue siendo válida.
- «Llegadas de hoy» lista las citas «Demo Llegada»; la que no tenga la llegada registrada a los 15 minutos de su inicio pasa a «No acudió».

## Lo que aún no se muestra

- La recarga de la base de `scripts/demo-db.mjs` (la laptop del presentador, D-146) se probó con SQL Server 2022 en un contenedor desechable; su corrida en SQL Server 2025 Express con TCP 1433 y modo mixto todavía la tiene que hacer el presentador.
