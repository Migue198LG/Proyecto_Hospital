# SPEC-012 — Pago en línea y vencimiento

Estado: **borrador**. Responsable: por asignar. Fecha: 2026-12-01. Hito M3 de `plans/2026-12-01-post-entrega-plan.md`. Nada de esta especificación está implementado todavía.

## Necesidad y alcance

Una cita de consulta nace en estatus 1 (pendiente de pago) con una línea de captura y un plazo de 8 horas (RN-06; D-24). Hoy nada la hace avanzar: no hay procedimiento de pago, ni ejecutor de vencimientos, ni comprobante. Esta especificación cubre tres cosas.

1. El botón simulado "Pagar en línea" y la verificación en el servidor que pasa el estatus 1 a 2 (D-38; D-50), incluido el resultado rechazado (PAC-14).
2. El vencimiento de una cita sin pagar: estatus 1 a 3 tras el plazo, realizado por un barrido periódico sobre `usp_vencer_citas` y por la misma regla aplicada de forma perezosa en lecturas y escrituras (RN-06; D-24).
3. Los estados de pago de la línea de captura y el comprobante de la cita en PDF en el portal (D-52).

Fuera de alcance: la cancelación del paciente y el seguimiento de reembolsos (SPEC-013), la solicitud de cancelación del médico (SPEC-014), el reembolso por consulta incompleta (SPEC-006) y la compra de servicios, que usa el mismo simulador y bitácora de eventos pero no tiene línea ni plazo (D-83; SPEC-003). Las sesiones y la identidad del actor vienen de SPEC-004/SPEC-009. El agendado es SPEC-001 y ya está construido.

## Referencias

- Requisitos: RF-06, RF-07, RNF-08.
- Reglas: RN-06 y su sección "Payment expiration" (plazo inclusivo, vencimiento estricto, el evento tardío va a conciliación, nunca se reactiva); RN-03 (una cita en estatus 1 o 2 está pendiente, por lo que el vencimiento libera al doctor, al paciente y el horario); RN-17 (las filas de auditoría son solo de inserción); RN-21 (restricción de red hospitalaria de las funciones del personal). PRN-04 es una propuesta y no se usa como base; la deduplicación se apoya en D-50 y RF-07.
- Decisiones: D-04 (los pagos de consulta son en línea; recepción y caja no cobran), D-24, D-38, D-41, D-50, D-51, D-52, D-85, D-86. Preguntas abiertas: P-01/P-05 (proveedor de producción y verificación de marcas de tiempo), P-07 (ejecución de reembolsos), P-10 (sesiones).
- Elementos del plan de alineación: PAC-14 (intento rechazado), PAC-04 (línea de 20 dígitos), ADM-25 (etiquetas de la bitácora de estatus), en `plans/2026-11-30-artifact-alignment.md`.
- Pantallas: UI-P04 (confirmación y pago), UI-P05 (citas y comprobante), UI-A06 (bitácora de estatus). Lienzo: Paciente P04, P05.
- Especificaciones relacionadas: SPEC-001, SPEC-004, SPEC-006, SPEC-013.

## Actores, permisos y datos

- El paciente, o el tutor con cuenta de un menor vinculado (RN-55), paga en línea. Estas rutas son accesibles desde Internet con autenticación (D-41). El actor siempre sale de la sesión, nunca del cuerpo de la petición.
- Recepción muestra la línea pero nunca paga ni cobra (D-04). Caja nunca ve los pagos de consulta (D-04; D-38). Ningún rol del personal confirma un pago de consulta.
- El barrido de vencimientos corre como el sistema; sus filas de auditoría llevan el actor "system" (RN-17).
- Entradas de un pago: el folio, una clave de idempotencia del cliente y el resultado simulado. Leer el resultado desde el cliente es solo un control de demostración (ver preguntas abiertas). Salida: resultado, folio, estatus, hora del pago, monto e id de transacción. El código de la línea es una referencia, nunca una credencial, y la carga cruda del evento nunca se devuelve al paciente.
- El inicio de sesión de la aplicación solo tiene `EXECUTE` y `SELECT` (D-51); como un solo inicio de sesión atiende a todos los roles, cada procedimiento vuelve a comprobar el rol del actor, su estado activo y su relación con la cita.

## Comportamiento

**Pago (estatus 1 a 2).**
1. El procedimiento toma el candado global `agenda_citas`, luego el candado de la cita y solo después lee el reloj, de modo que pago, vencimiento y cancelación se serialicen.
2. Busca la línea por su referencia e inserta exactamente un `evento_proveedor_pago` por cada uso del botón (D-50), con la referencia, el monto, la hora de pago simulada, la hora de recepción, la hora de verificación, la clave de deduplicación y el resultado de coincidencia.
3. Resultados: `matched` (verificado en o antes del plazo, estatus 1, monto y moneda iguales): inserta `pago_en_linea`, pone la línea en `paid`, pone la cita en estatus 2 y escribe la fila de la bitácora de estatus (1 a 2, actor "system", etiqueta "Verificación del pago en línea", ADM-25). `declined`: el evento se guarda sin hora de verificación, no se cobra nada y la cita sigue en estatus 1 (PAC-14). `duplicate`: la misma clave de deduplicación devuelve el resultado guardado; una clave distinta sobre una línea ya pagada se guarda como `duplicate` y no cobra nada. `unmatched`: referencia desconocida, guardada sin línea. `untrusted`: monto o moneda que no coinciden, conservado para conciliación sin inventar hora de pago (D-24). `late`: verificado después del plazo (ver abajo).
4. Los resultados de negocio se devuelven como una fila de resultado y nunca se lanzan como errores, para que el evento siempre se confirme. Solo las fallas de autorización y las técnicas lanzan errores.

**Plazo.** El plazo es el `created_at` del agendado más exactamente 8 horas. Un pago verificado con `verified_at <= plazo` se acepta; la cita vence solo cuando `now > plazo` (D-24). Los pagos se comparan con la hora de verificación, no con la hora que informa el simulador.

**Vencimiento (estatus 1 a 3).** `usp_vencer_citas` pone el estatus 3, pone la línea en `expired`, deja en cero el derecho a reembolso y escribe la fila de la bitácora de estatus (actor "system", etiqueta "Proceso automático"). El barrido corre mediante el programador de M0 (mecanismo abierto, Q-5 del plan) y llama a un envoltorio sin parámetros; la misma regla también corre de forma perezosa al inicio de las operaciones de pagar, cancelar, agendar y listar citas del paciente, de modo que un proceso detenido nunca bloquee un horario (el trabajo periódico y la comprobación perezosa son propuestas en RN-06 y se adoptan aquí para la versión académica solo si el propietario lo confirma; ver preguntas abiertas). Una cita vencida o cancelada nunca se reactiva (3 a 2 está prohibido; RN-09).

**Pago tardío.** Un pago verificado después del plazo se guarda como `late` con resolución `refund_requested`, nunca reactiva la cita y se devuelve por el flujo de reembolso en línea con origen `unapplied_payment` (D-24; RN-06; ejecución P-07). Esta lectura sigue a D-24 y a los datos de prueba existentes; el estado vencida de P04 dice que no se cobró nada, lo cual es una pregunta abierta.

**Estados de pago de la línea:** `issued`, `paid`, `expired`, `canceled` (este último por SPEC-013). Una cita gratuita de seguimiento o reposición no tiene línea ni pago (RN-06; D-80).

**Comprobante.** Una vez pagada, el paciente ve y descarga el comprobante de la cita en PDF desde UI-P05 ("Descargar comprobante"; D-52), generado bajo demanda a partir de los datos guardados de la cita, la política y el pago; el sistema no envía correo (D-76). Un tutor lo descarga para un menor vinculado. Una cita sin pagar o vencida no muestra comprobante, solo su estatus.

## Criterios de aceptación

- CA-01: Dada una cita en estatus 1 y un intento aprobado verificado antes del plazo, cuando el paciente pulsa "Pagar en línea", entonces existen un evento `matched` y un `pago_en_linea`, la línea está en `paid`, la cita está en estatus 2 y existe una fila de la bitácora de estatus (1 a 2, actor "system").
- CA-02: Dado un intento verificado exactamente en el plazo, entonces se acepta; dado uno verificado 1 ms después, entonces el evento es `late`, la cita no queda pagada y se solicita un reembolso del 100% con origen `unapplied_payment`.
- CA-03: Dado un intento rechazado (PAC-14), entonces existe un evento `declined` sin hora de verificación y con resolución `discarded`, no se crea `pago_en_linea` y la cita sigue en estatus 1 y puede pagarse antes de su plazo.
- CA-04: Dada la misma clave de idempotencia enviada dos veces, entonces la segunda llamada devuelve el resultado guardado y no inserta un segundo pago; dada una clave distinta sobre una línea pagada, entonces se guarda un evento `duplicate` y no se cobra nada.
- CA-05: Dada una referencia desconocida, o un monto o moneda que no coinciden, entonces el evento se guarda como `unmatched` o `untrusted`, la cita no cambia y no se inventa hora de pago.
- CA-06: Dado un paciente que no es el de la cita ni un tutor activo de ese menor, cuando se llama a la ruta de pago, entonces la petición se rechaza con un error de clase 403 y ningún evento cambia la cita; las cuentas de recepción y caja no pueden pagar.
- CA-07: Dada una cita en estatus 1 cuyo plazo ya pasó, cuando corre el barrido o cualquier comprobación perezosa, entonces pasa a estatus 3, su línea queda en `expired`, el horario queda libre para agendarse y existe una fila de la bitácora con la etiqueta "Proceso automático"; ejecutar el barrido dos veces produce el mismo resultado.
- CA-08: Dados un pago y el barrido compitiendo por la misma cita, entonces se serializan por el candado y gana exactamente uno: o estatus 2 con un pago, o estatus 3 con un evento `late`; nunca ambos, y nunca una cita pagada con la línea vencida.
- CA-09: Dada una cita en estatus 2, 3, 4, 5, 6, 7 u 8, cuando se intenta un pago, entonces ningún estatus cambia y se registra un resultado `duplicate` o `late` según corresponda.
- CA-10: Dada una cita pagada, entonces el PDF del comprobante se descarga solo para el paciente y el tutor vinculado, contiene el folio, el paciente, la fecha, el doctor, el monto, la hora del pago y la política, y no contiene datos clínicos; dada una cita sin pagar o vencida, entonces no se ofrece comprobante y la ruta rechaza la petición.
- CA-11: Dado el inicio de sesión de la aplicación, entonces no puede ejecutar los procedimientos `_con_referencia`, insertar directamente en `pago_en_linea` ni en `evento_proveedor_pago`, ni actualizar o borrar filas de auditoría (D-51; RN-17).
- CA-12: Dada una falla al aplicar un pago, entonces la transacción se revierte completa: ningún `pago_en_linea` sin cambio de estatus, y la clave de deduplicación permite reintentar con seguridad.

## Plan técnico y tareas

Pila: Node.js, TypeScript, Express y `mssql` (D-85); la base de datos se construye primero en español en `espanol/DB/` (D-59). Objetos existentes: las tablas `linea_captura`, `evento_proveedor_pago`, `pago_en_linea`, `bitacora_estado_cita` y `solicitud_reembolso` en 001; el catálogo de estatus en 002; `usp_vencer_citas` (`<` estricto sobre el plazo, toma `agenda_citas`) y `usp_agendar_cita` en 005; `fn_porcentaje_reembolso` en 003; datos de prueba con eventos rechazados, duplicados, tardíos y sin coincidencia en 007; `app/server` con `errors.ts`, `network.ts`, `mocks.ts` y las rutas. Todos los nombres de abajo están planeados, no construidos.

1. **Procedimientos (nueva migración numerada después de 007).** `usp_pagar_cita_simulado` (envoltorio concedido a la aplicación, lee el reloj) y `usp_pagar_cita_simulado_con_referencia` (interno, recibe el instante de referencia, no concedido); `usp_vencer_citas_ahora` (envoltorio sin parámetros, concedido); consume `usp_crear_reembolso` (a cargo de SPEC-013; auxiliar interno compartido con SPEC-006, único lugar que inserta un reembolso). Orden de candados: `agenda_citas`, luego cita, luego solicitud, luego medicamento; una sola convención de instante de referencia.
2. **Vistas y funciones (la misma migración nueva).** Extraer la regla de estatus efectivo de `vw_citas_paciente` a una función usada por todas las vistas y procedimientos; agregar `vw_estado_pago_cita` (estado de pago por cita, nunca concedida a caja); ampliar `vw_bitacora_estado_cita` con las etiquetas de ADM-25.
3. **Esquema (la misma migración nueva).** Planeado: alinear el estado por defecto de `solicitud_reembolso` con PAC-15 (a cargo de SPEC-013); CHECK opcional "declined implica sin hora de verificación". Sin tabla nueva.
4. **Permisos y datos de prueba (los cambios a 006/007 pasan por su único responsable).** `EXECUTE` sobre los envoltorios nuevos y `SELECT` sobre las vistas nuevas; nunca sobre `_con_referencia` ni `usp_crear_reembolso`. Un solo responsable para 006, 007, `contract.ts`, `mocks.ts` y la regeneración de `hospital_completo.sql`.
5. **Servidor.** `POST /api/appointments/:folio/payment` (encabezado `Idempotency-Key`), `GET /api/appointments/:folio` (detalle y datos del comprobante), `GET /api/appointments/:folio/receipt` (PDF); las rutas del paciente requieren autenticación y no tienen filtro de red, según D-41. El barrido lo programa el programador de M0 (mecanismo abierto, Q-5 del plan), se detiene con el apagado ordenado existente y registra las fallas sin credenciales. Los códigos de error no se fijan aquí: salen del registro único en `errors.ts`, `contract.ts`, `mocks.ts` y `glosario.md` (a continuación de 51010) que debe acordarse antes de construir cualquier módulo; solo se lanzan "no es su cita" y los errores de autorización y técnicos; ya pagada, cita vencida y pago rechazado son valores de resultado, no errores (comportamiento 4).
6. **PDF del comprobante.** Se genera bajo demanda a partir de datos guardados; la biblioteca está abierta (Q-4; D-85 no nombra ninguna), compartida con la receta (RN-67) y el resultado de servicio.
7. **Guion de pruebas.** `espanol/DB/pruebas/prueba_pago_vencimiento.sql` al estilo de `prueba_agendar_cita.sql` (OK/FALLA): pago exactamente en el plazo y 1 ms después, rechazado, duplicado, sin coincidencia, competencia con el barrido (ampliar `prueba_concurrencia.sh`), doble barrido.

Construido en la rama `bd-pagos` (módulo M3, 2026-12-02), pasos 1 a 5 del diseño de M3; el paso 6 (comprobante en PDF) y el disparador del pago rechazado esperan al dueño. `espanol/DB/014_pagos_en_linea.sql` (número PROVISIONAL: el integrador lo renumera si la migración de M2 se fusiona primero): `vw_estado_pago_cita` (lee el estado efectivo con `fn_estado_efectivo_cita` de `009`, que desde D-91 también devuelve No acudió) (no se concede a la aplicación), `usp_pagar_cita_simulado` y su interno `_con_referencia` (quien paga es la cuenta de la sesión y debe poder ver al paciente, `fn_cuenta_puede_ver_paciente` de 013), `usp_detalle_pago_cita`, `usp_datos_comprobante_cita`, dos CHECK sobre `evento_proveedor_pago` (un evento rechazado no se verifica; los aplicados y tardíos sí), los errores 51110 a 51112 y el interno 50012 (bloque PROVISIONAL 51110 a 51119). Un pago verificado después del plazo sigue D-24: el evento queda `late`, el pago se registra y se devuelve al 100 % con `usp_crear_reembolso` (`unapplied_payment`). Servidor: `app/server/routes/payments.ts` detrás de `requirePatient`, contrato, simulados, mapas de errores y `app/server/test/payments.test.ts`. Lecturas provisionales, no decisiones: el tutor no paga por un paciente de 18 años o más (51079, PD-4 del diseño); el botón simulado solo envía aprobado (PAC-14 abierta).

## Verificación y resultado

Verificado el 2026-12-02 en una copia de prueba construida desde el script único (14 archivos): `prueba_pagos_en_linea.sql` 211 casos (cada bloque de rechazos o de retroceso compara una fotografía con SHA-256 de las filas guardadas de las tablas de citas, líneas de captura, eventos, pagos, reembolsos y bitácora de estados, y una autoprueba demuestra que la comparación falla ante cambios deliberados) y `prueba_concurrencia_pagos.sh` 10 rondas (cada sesión se juzga por su código de salida, su marca de éxito y el número de error exacto; la sesión que retiene el candado debe confirmarlo antes de que arranquen las demás; TC-03 (d) compara además el hash de la fotografía de las tablas del pago), todo con éxito; las pruebas existentes también pasan (`prueba_agendar_cita` 71, `prueba_llegadas` 66, `prueba_cancelaciones` 168, `prueba_solicitudes_cancelacion` 136, `prueba_catalogos_admin` 409, `prueba_ventas_caja` 277, `prueba_identidad` 271, concurrencia de cancelación 3 rondas); el mapa da 51 tablas y 495 columnas; typecheck y build de la aplicación; `npm test` 77 pruebas, 0 fallas (modo simulado). El pago simulado solo demuestra el flujo; no prueba ninguna integración con un proveedor real (D-38).

Preguntas abiertas para el propietario (ninguna se decide aquí):

- Pago simulado tardío: seguir D-24 (cobrar y luego reembolsar por `unapplied_payment`) o rechazar sin cobro, como lee el estado vencida de P04.
- Cómo produce la demostración un pago rechazado (PAC-14): parámetro oculto de demostración, referencia especial o tasa de falla; adoptar una requiere el siguiente D-* libre.
- El barrido periódico y la comprobación perezosa son propuestas en RN-06: confirmarlos; el mecanismo sigue la Q-5 del plan.
- Pago por referencia de un adulto registrado por recepción sin cuenta (REC-03): quién paga en línea, dado que recepción no cobra (D-04).
- Biblioteca del PDF del comprobante (Q-4) y el registro de códigos de error.
- P-01/P-05 y P-07 siguen abiertas para producción.

### Comprobante PDF (construido el 2026-12-04, lectura provisional del resto de Q-4, PD-6 y PD-7)

`GET /api/appointments/:folio/receipt.pdf?patientId=` devuelve el comprobante de una cita pagada como PDF (D-52, D-76, UI-P05) para el paciente, o el tutor de un menor con liga activa, a partir de `usp_datos_comprobante_cita` (014); un folio ajeno es 404 (51019) y una cita sin pagar es 409 `RECEIPT_NOT_AVAILABLE` (51112). El PDF se dibuja con `pdfkit` en el módulo compartido `app/server/pdf.ts` (`renderPdf`, `pdfHeader`, `pdfFieldTable`, `pdfNote`), que otros documentos reutilizan. Muestra datos de pago y la política de cancelación, nunca datos clínicos. Una cita pagada y luego cancelada muestra su comprobante solo mientras su línea de pago esté `paid` (PD-6). Las pruebas de Node revisan el encabezado `%PDF` y el folio en el texto (`app/server/test/lists.test.ts`).
