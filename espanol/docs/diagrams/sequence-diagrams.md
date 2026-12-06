# Diagramas de secuencia

Estado: v2.0, 2026-12-03. Se rehicieron a partir de las fichas de [`use-cases.md`](use-cases.md) (v2.0) y se verificaron contra el código de la segunda entrega (`app/server`, `app/web/src/api.ts`, `espanol/DB/005_procedimientos.sql`). Cada secuencia indica si está implementada o si es diseño propuesto. Las fuentes draw.io editables están en `espanol/diagramas/secuencia-es/secuencia-completo-es.xml`, una página por secuencia. Estas tablas prevalecen sobre el XML. La versión en inglés queda pendiente.

## 1. Cobertura

| CU | Caso de uso | Resultado de la ficha | Secuencia | Estado |
| --- | --- | --- | --- | --- |
| CU-01 | Crear cuenta de paciente | El visitante obtiene una cuenta de paciente adulto con la que puede iniciar sesión. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-02 | Iniciar sesión | El usuario obtiene una sesión activa con los permisos de su rol. | SD-11 | Diseño propuesto (pendiente de implementar) |
| CU-03 | Cerrar sesión | La sesión del usuario termina y ya no puede usarse. | SD-11 | Diseño propuesto (pendiente de implementar) |
| CU-06 | Actualizar mis datos | El paciente deja actualizados su teléfono, género, correo de acceso o contraseña. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-07 | Agregar o vincular un menor | El tutor queda vinculado a un menor y puede agendar y consultar por él. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-08 | Desvincular a un menor | El tutor deja de administrar al menor. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-09 | Agendar cita | El paciente obtiene una cita con folio para sí o para un menor vinculado, con el horario reservado y la línea de captura para pagarla. | SD-01 | Implementado (2da entrega) |
| CU-10 | Pagar la cita en línea | La cita queda pagada y confirmada. | SD-02 | Diseño propuesto (pendiente de implementar) |
| CU-11 | Consultar mis citas | El paciente sabe el estado, fecha, médico y lugar de sus citas y de las de sus menores. | SD-13 | Implementado (2da entrega) |
| CU-12 | Descargar la receta | El paciente obtiene el PDF de su receta emitida. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-13 | Cancelar una cita | La cita queda cancelada y, si corresponde, se genera el reembolso según la anticipación. | SD-07 | Diseño propuesto (pendiente de implementar) |
| CU-14 | Consultar mis reembolsos | El paciente sabe el monto y el estado de cada reembolso. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-15 | Elegir seguimiento o reembolso de una consulta incompleta | El paciente deja registrada su elección: una cita de seguimiento sin costo o el reembolso del 100%. | SD-09 | Diseño propuesto (pendiente de implementar) |
| CU-16 | Agendar cita sin costo | El paciente obtiene la cita de seguimiento sin costo de una consulta incompleta, ya confirmada. | SD-09 | Diseño propuesto (pendiente de implementar) |
| CU-17 | Comprar servicios en línea | El paciente obtiene servicios pagados con fecha y hora en el laboratorio correspondiente. | SD-10 | Diseño propuesto (pendiente de implementar) |
| CU-18 | Consultar mis servicios y resultados | El paciente conoce el estado de sus servicios y descarga los resultados generados. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-19 | Consultar la agenda | El médico sabe qué consultas tiene pendientes hoy y en la semana, cuáles tienen llegada y cuáles debe cerrar. | SD-13 | Implementado (2da entrega) |
| CU-20 | Atender la consulta y emitir la receta | La consulta queda cerrada con una receta definitiva emitida y la cita atendida. | SD-03 | Diseño propuesto (pendiente de implementar) |
| CU-22 | Declarar la consulta incompleta | La consulta que no pudo completarse queda incompleta y el paciente recibe un caso para elegir seguimiento o reembolso. | SD-03 | Diseño propuesto (pendiente de implementar) |
| CU-23 | Consultar el expediente del paciente | El médico conoce los antecedentes, alergias, padecimientos, recetas y resultados del paciente. | SD-03, SD-13 | Diseño propuesto (pendiente de implementar) |
| CU-25 | Consultar recetas emitidas | El médico revisa las recetas que emitió. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-26 | Solicitar la cancelación de una cita | Queda registrada una solicitud de cancelación que recepción resolverá antes del inicio. | SD-08 | Diseño propuesto (pendiente de implementar) |
| CU-27 | Actualizar mi perfil | El médico deja actualizados su correo y teléfono de contacto o su contraseña. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-29 | Registrar un paciente | La persona queda registrada como paciente (adulto o menor con su tutor). | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-30 | Consultar el expediente administrativo | La recepcionista obtiene los datos administrativos de un paciente, sin contenido clínico. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-31 | Agendar cita a nombre del paciente | El paciente presente obtiene una cita agendada por recepción, pendiente de pago en línea. | SD-01 | Implementado (2da entrega) (misma operación con cuenta de recepción; sin pantalla de recepción aún) |
| CU-32 | Desactivar o reactivar a un paciente | El paciente queda inactivo (sin poder agendar) o vuelve a estar activo. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-33 | Registrar personal | Queda registrado un médico, recepcionista, cajero o técnico con su identificador institucional. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-34 | Corregir la ficha y la jornada del médico | Los datos sensibles y la jornada del médico quedan corregidos hacia adelante. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-35 | Desactivar o reactivar personal | El médico, cajero o técnico queda inactivo o vuelve a estar activo. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-36 | Resolver una solicitud de cancelación del médico | La solicitud queda aprobada (cita cancelada con reembolso del 100%) o rechazada, antes del inicio. | SD-08 | Diseño propuesto (pendiente de implementar) |
| CU-37 | Cancelar una cita a nombre del paciente | La cita del paciente presente queda cancelada con el reembolso que marque la política. | SD-07 | Diseño propuesto (pendiente de implementar) |
| CU-38 | Registrar la llegada | La llegada del paciente o cliente queda registrada para que la consulta o el servicio pueda realizarse. | SD-04 | Diseño propuesto (pendiente de implementar) |
| CU-41 | Consultar el detalle de una cita o servicio | La recepcionista conoce los datos administrativos y el historial de estados de una cita o servicio. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-42 | Registrar la compra de servicios | Queda registrada una compra de servicios con fecha y hora, lista para que caja la cobre. | SD-06 | Diseño propuesto (pendiente de implementar) |
| CU-44 | Declarar incompleta una consulta en curso | Una consulta en curso que el médico no puede declarar queda incompleta con motivo administrativo. | SD-03 | Diseño propuesto (pendiente de implementar) |
| CU-45 | Agendar cita sin costo a nombre del paciente | El paciente presente obtiene su cita de seguimiento sin costo agendada por recepción. | SD-09 | Diseño propuesto (pendiente de implementar) |
| CU-48 | Vender medicamentos | El comprador recibe los medicamentos, la venta queda cobrada y las existencias descontadas. | SD-05 | Diseño propuesto (pendiente de implementar) |
| CU-50 | Cobrar la compra de servicios | La compra de servicios registrada por recepción queda pagada y el servicio habilitado para realizarse. | SD-06 | Diseño propuesto (pendiente de implementar) |
| CU-53 | Consultar y reimprimir tickets | El cajero obtiene la copia de un ticket emitido. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-54 | Consultar existencias | El cajero sabe cuántas piezas hay de cada medicamento. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-56 | Administrar cuentas de recepción | Una cuenta de recepcionista queda creada, desactivada o reactivada. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-57 | Administrar especialidades, precios y consultorios | El catálogo de especialidades y consultorios queda actualizado para las reservas nuevas. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-58 | Administrar medicamentos y existencias | El catálogo de medicamentos y sus existencias quedan actualizados. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-59 | Administrar el catálogo de servicios | El catálogo de servicios queda actualizado. | SD-14 | Diseño propuesto (pendiente de implementar) |
| CU-60 | Consultar bitácoras | El administrador conoce quién hizo qué y cuándo. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |
| CU-61 | Consultar expedientes del hospital | El administrador consulta los datos del hospital, salvo consultas en curso o incompletas. | SD-13 | Parcial: implementado en la base, diseño propuesto en la API |

## 2. Secuencias

| ID | Título | CU | Estado | Escenario | Resultado |
| --- | --- | --- | --- | --- | --- |
| SD-01 | Agendar cita | CU-09 (y CU-31 con la recepcionista) | Implementado (2da entrega) | El paciente elige persona, especialidad, médico y horario, confirma y obtiene la cita en estado 1 «Agendada pendiente de pago». | Éxito: cita en estado 1 con folio, línea de captura y plazo de 8 h; el horario queda reservado. Rechazo: no se crea nada. Sin respuesta: el resultado se desconoce y se consulta «Mis citas» antes de reintentar. |
| SD-02 | Pagar la cita en línea | CU-10 | Diseño propuesto (pendiente de implementar) | El paciente paga una cita en estado 1 dentro de su plazo, desde el comprobante o desde «Mis citas». | Éxito: pago registrado y cita en estado 2. Si el plazo venció, la cita ya fue cancelada por falta de pago y no se cobra. |
| SD-03 | Atender la consulta y cerrarla | CU-20, CU-22 (CU-44 si declara recepción; CU-23 en el paso 7) | Diseño propuesto (pendiente de implementar) | El médico inicia la consulta de una cita con llegada, la autoguarda y la cierra emitiendo la receta, o la declara incompleta. | Cierre: receta emitida y cita en estado 6. Incompleta: receta incompleta, cita en estado 8 y caso abierto. Un guardado pendiente o fallido bloquea el cierre. |
| SD-04 | Registrar la llegada | CU-38 | Diseño propuesto (pendiente de implementar) | La recepcionista registra la llegada a una consulta o a un servicio, con identificación oficial y dentro de la ventana de ±15 minutos. | Éxito: llegada definitiva (y técnico asignado si es servicio). Cualquier rechazo termina el intento antes de guardar. |
| SD-05 | Vender medicamentos | CU-48 | Diseño propuesto (pendiente de implementar) | El cajero vende medicamentos a un paciente o a un comprador que solo da su nombre, con receta del hospital o externa cuando el medicamento la requiere. | Éxito: venta final, existencias descontadas y ticket. Si falta receta o existencias, ese medicamento no entra a la venta y no se cobra nada que no se revisó. |
| SD-06 | Registrar y cobrar la compra de servicios | CU-42, CU-50 | Diseño propuesto (pendiente de implementar) | Recepción registra la compra de servicios de un paciente o cliente sin cuenta; caja la cobra. | Éxito: compra pagada, servicios «Por realizar» y ticket. Sin cobro, el servicio nunca se realiza. |
| SD-07 | Cancelar una cita | CU-13 (y CU-37 en recepción) | Diseño propuesto (pendiente de implementar) | El paciente cancela una cita pendiente o pagada antes de su inicio. | Cita en estado 4 con el horario libre; si estaba pagada, reembolso del 100%, 50% o 0% según la anticipación. |
| SD-08 | Cancelación solicitada por el médico | CU-26, CU-36 | Diseño propuesto (pendiente de implementar) | El médico solicita cancelar una cita con motivo; la recepcionista la aprueba o rechaza antes del inicio. | Aprobada: cita en estado 5 y reembolso del 100%. Rechazada: la cita sigue igual. Nunca queda pendiente al inicio. |
| SD-09 | Elegir seguimiento o reembolso | CU-15, CU-16 (CU-45 en recepción) | Diseño propuesto (pendiente de implementar) | Con la cita en estado 8, el paciente elige el reembolso del 100% o agenda el seguimiento sin costo dentro de 48 horas. | Elección definitiva: reembolso creado o cita de seguimiento en estado 2 sin cobro; el caso se cierra. |
| SD-10 | Comprar servicios en línea | CU-17 | Diseño propuesto (pendiente de implementar) | El paciente elige servicios, fecha y hora y paga en el mismo paso. | Éxito: reserva pagada con servicios «Por realizar». Si el pago falla no se crea nada. |
| SD-11 | Iniciar sesión | CU-02 (CU-03 al cerrar) | Diseño propuesto (pendiente de implementar) | Cualquier usuario inicia sesión; para el personal se exige además la red del hospital. | Éxito: sesión activa con su rol. Rechazo: sin sesión y con el intento registrado. |
| SD-12 | Reglas temporales | RT-01 a RT-04 | Parcial: implementado en la base, diseño propuesto en la API | El propio sistema aplica los vencimientos al cumplirse la condición. | Cada regla cambia el estado y escribe la bitácora con actor «system». RT-01 ya existe (usp_vencer_citas); las demás son diseño propuesto. |
| SD-13 | Consultas de solo lectura | CU-11, CU-12, CU-14, CU-18, CU-19, CU-23, CU-25, CU-30, CU-41, CU-53, CU-54, CU-60, CU-61 | Parcial: implementado en la base, diseño propuesto en la API | Patrón común: el actor abre una lista o un detalle y el sistema lo lee de una vista según su rol. | No cambia ningún dato. Implementados: CU-11 (GET /api/patients/{id}/appointments) y CU-19 (GET /api/staff/doctor-agenda); los demás son diseño propuesto. |
| SD-14 | Altas y cambios de registros | CU-01, CU-06, CU-07, CU-08, CU-27, CU-29, CU-32, CU-33, CU-34, CU-35, CU-56, CU-57, CU-58, CU-59 | Diseño propuesto (pendiente de implementar) | Patrón común: el actor captura o cambia un registro y el sistema valida sus candados antes de guardar. | Éxito: el registro queda guardado y auditado. Si un candado se incumple, termina sin cambios. |

## 3. Códigos de respuesta de Agendar cita (SD-01)

| Código | SQL | HTTP | Causa | Qué pasa después |
| --- | --- | --- | --- | --- |
| VALIDATION_ERROR | API / 51009 | 400 | Datos faltantes o inválidos | Corrige el dato |
| OUTSIDE_DOCTOR_SCHEDULE | 51002 | 422 | Fuera de la jornada del médico | Vuelve a elegir horario |
| TOO_SOON_48H / TOO_FAR_3_MONTHS | 51003 / 51004 | 422 | Menos de 48 h, más de 3 meses o fecha pasada | Vuelve a elegir día |
| PENDING_WITH_SAME_DOCTOR | 51005 | 409 | Ya hay una cita pendiente con ese médico | Termina; muestra el folio |
| AGE_SPECIALTY_MISMATCH | 51006 | 422 | Regla de edad y especialidad | Vuelve a elegir especialidad |
| PATIENT_INACTIVE | 51007 | 403 | Paciente inactivo | Termina |
| DOCTOR_OR_SPECIALTY_INACTIVE | 51008 | 422 | Médico o especialidad no disponible | Vuelve a elegir médico |
| AGENDA_BUSY | 51010 | 503 | Candado ocupado por otra reserva | Reintenta: la operación se rechazó |
| DB_UNAVAILABLE | — | 503 | Base no disponible | Reintenta: la operación se rechazó |

Un rechazo (cualquier código) significa que no se creó nada. Si no llega respuesta, el resultado se desconoce: la reserva no tiene tiempo límite en el navegador y el mensaje pide revisar «Mis citas» antes de reintentar (`app/web/src/api.ts`).

## 4. Mensajes por secuencia

### SD-01 Agendar cita

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
|  | alt |  | [demostración (2da entrega): no hay inicio de sesión] |
| 1 | llamada | Paciente → Navegador | Abre el inicio y elige un paciente de prueba |
| 2 | llamada | Navegador → Servidor (API Express) | GET /api/demo/patients |
| 3 | llamada | Servidor (API Express) → Base de datos (SQL Server) | SELECT vw_pacientes_demo |
| 4 | retorno | Servidor (API Express) → Navegador | 200 pacientes de prueba |
|  | otra rama |  | [sistema previsto: sesión de paciente iniciada (CU-02); el servidor toma el paciente de la sesión] |
| 5 | llamada | Paciente → Navegador | Abre «Agendar cita» y elige para quién (él o un menor vinculado) |
|  | fin |  |  |
| 6 | llamada | Navegador → Servidor (API Express) | GET /api/specialties?patientId |
| 7 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC usp_listar_especialidades @id_paciente |
| 8 | retorno | Servidor (API Express) → Navegador | 200 especialidades permitidas por la edad |
| 9 | llamada | Paciente → Navegador | Elige especialidad |
| 10 | llamada | Navegador → Servidor (API Express) | GET /api/doctors?specialtyId&patientId |
| 11 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC usp_listar_doctores |
| 12 | retorno | Servidor (API Express) → Navegador | 200 médicos |
| 13 | llamada | Paciente → Navegador | Elige médico y día |
| 14 | llamada | Navegador → Servidor (API Express) | GET /api/doctors/{id}/slots?date |
| 15 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC usp_horarios_doctor |
| 16 | retorno | Servidor (API Express) → Navegador | 200 horarios libres (48 h a 3 meses) |
| 17 | llamada | Paciente → Navegador | Elige horario, revisa y pulsa «Confirmar cita» |
| 18 | llamada | Navegador → Servidor (API Express) | POST /api/appointments {patientId, doctorId, specialtyId, startAt} |
| 19 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC usp_agendar_cita |
| 20 | propio | Base de datos (SQL Server) | Candado de agenda; vence citas impagas afectadas (RT-01); revalida todas las reglas |
|  | alt |  | [reglas cumplidas] |
| 21 | propio | Base de datos (SQL Server) | INSERT cita (estado 1), linea_captura (8 h), bitacora_estado_cita; COMMIT |
| 22 | retorno | Base de datos (SQL Server) → Servidor (API Express) | folio, estado, línea de captura, fecha límite, precio |
| 23 | retorno | Servidor (API Express) → Navegador | 201 cita |
| 24 | llamada | Navegador → Paciente | Comprobante: «Agendada pendiente de pago»; opción de pagar ahora (extend → SD-02) |
|  | otra rama |  | [otro paciente ocupó el horario antes de confirmar (SLOT_TAKEN)] |
| 25 | retorno | Base de datos (SQL Server) → Servidor (API Express) | THROW 51001; ROLLBACK |
| 26 | retorno | Servidor (API Express) → Navegador | 409 SLOT_TAKEN |
| 27 | llamada | Navegador → Paciente | «El horario ya fue ocupado»; recarga horarios y vuelve a elegir; no se creó nada |
|  | otra rama |  | [otra regla incumplida (tabla de códigos)] |
| 28 | retorno | Base de datos (SQL Server) → Servidor (API Express) | THROW 51002–51010; ROLLBACK |
| 29 | retorno | Servidor (API Express) → Navegador | 4xx/503 {code, message} |
| 30 | llamada | Navegador → Paciente | Muestra el mensaje y regresa al paso que indica la tabla; no se creó nada |
|  | otra rama |  | [sin respuesta del servidor (falla de red): resultado desconocido] |
| 31 | llamada | Navegador → Paciente | «No se pudo confirmar la cita. Revisa “Mis citas” antes de intentar de nuevo» |
| 32 | llamada | Paciente → Navegador | Abre «Mis citas» (CU-11) para ver si la cita quedó creada |
|  | fin |  |  |

### SD-02 Pagar la cita en línea

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Paciente → Navegador | Pulsa «Pagar» en una cita pendiente |
| 2 | llamada | Navegador → Servidor (API Express) | POST pagar cita {folio} (ruta pendiente) |
| 3 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC pagar_cita_en_linea (procedimiento pendiente) |
| 4 | propio | Base de datos (SQL Server) | Aplica RT-01 a la cita; ¿estado 1 y plazo vigente? |
|  | alt |  | [pendiente y dentro del plazo] |
| 5 | propio | Base de datos (SQL Server) | INSERT pago_en_linea; línea de captura «pagada»; cita 1 → 2; bitácora; COMMIT |
| 6 | retorno | Servidor (API Express) → Navegador | 200 cita pagada |
| 7 | llamada | Navegador → Paciente | Confirmación: «Pagada pendiente por atender» |
|  | otra rama |  | [plazo vencido o cita ya no pendiente] |
| 8 | retorno | Servidor (API Express) → Navegador | 409 cita cancelada por falta de pago |
| 9 | llamada | Navegador → Paciente | Lo informa; no se registra pago |
|  | otra rama |  | [el pago simulado falla] |
| 10 | retorno | Servidor (API Express) → Navegador | 402 pago rechazado |
| 11 | llamada | Navegador → Paciente | La cita sigue en estado 1; puede reintentar dentro del plazo |
|  | fin |  |  |

### SD-03 Atender la consulta y cerrarla

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Médico → Navegador | En la agenda pulsa «Iniciar consulta» |
| 2 | llamada | Navegador → Servidor (API Express) | POST iniciar consulta {cita} |
| 3 | propio | Servidor (API Express) | requireHospitalNetwork: ¿la IP está en HOSPITAL_NETWORK_CIDRS? (R-RED) |
|  | break |  | [fuera de la red del hospital] |
| 4 | retorno | Servidor (API Express) → Navegador | 403 OUTSIDE_HOSPITAL_NETWORK |
| 5 | llamada | Navegador → Médico | «Disponible solo desde la red del hospital»; termina sin leer datos |
|  | fin |  |  |
| 6 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC iniciar_consulta: ¿cita del médico, estado 2 y con llegada? |
| 7 | retorno | Servidor (API Express) → Navegador | 201 receta en curso + expediente (CU-23) y resultados |
|  | loop |  | [mientras el médico escribe] |
| 8 | llamada | Navegador → Servidor (API Express) | PUT autoguardado {revisión, datos} |
| 9 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC guardar_consulta con control de revisión |
|  | alt |  | [revisión vigente] |
| 10 | retorno | Servidor (API Express) → Navegador | 200 «Guardado» |
|  | otra rama |  | [otra pestaña guardó antes] |
| 11 | retorno | Servidor (API Express) → Navegador | 409 conflicto; no sobrescribe |
|  | fin |  |  |
|  | fin |  |  |
|  | alt |  | [el médico cierra la consulta] |
| 12 | llamada | Médico → Navegador | Pulsa «Cerrar consulta» y confirma |
| 13 | propio | Navegador | ¿hay guardados pendientes o fallidos? Si los hay, bloquea y termina aquí |
| 14 | llamada | Navegador → Servidor (API Express) | POST cerrar consulta |
| 15 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC cerrar_consulta (transacción) |
| 16 | propio | Base de datos (SQL Server) | Valida obligatorios; emite receta con folio y datos congelados; cita 2 → 6; bitácora |
| 17 | retorno | Servidor (API Express) → Navegador | 200 receta emitida |
| 18 | llamada | Navegador → Médico | Muestra la receta definitiva |
|  | otra rama |  | [la consulta no puede completarse (CU-22)] |
| 19 | llamada | Médico → Navegador | «Declarar incompleta» con motivo |
| 20 | llamada | Navegador → Servidor (API Express) | POST declarar incompleta {motivo} |
| 21 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC declarar_consulta_incompleta |
| 22 | propio | Base de datos (SQL Server) | Receta → incompleta (sin emitir); cita → 8; abre caso_seguimiento_consulta |
| 23 | retorno | Servidor (API Express) → Navegador | 200 caso abierto |
|  | otra rama |  | [el médico sale sin cerrar] |
| 24 | propio | Base de datos (SQL Server) | La consulta queda en curso en «Por cerrar» hasta 24 h (RT-03) |
|  | fin |  |  |

### SD-04 Registrar la llegada

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Recepcionista → Navegador | Busca la cita o el servicio en «Registro de llegada» |
| 2 | llamada | Navegador → Servidor (API Express) | GET registro de llegada |
| 3 | propio | Servidor (API Express) | requireHospitalNetwork: ¿la IP está en HOSPITAL_NETWORK_CIDRS? (R-RED) |
|  | break |  | [fuera de la red del hospital] |
| 4 | retorno | Servidor (API Express) → Navegador | 403 OUTSIDE_HOSPITAL_NETWORK |
| 5 | llamada | Navegador → Recepcionista | «Disponible solo desde la red del hospital»; termina sin leer datos |
|  | fin |  |  |
| 6 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Consulta citas y servicios del día |
| 7 | retorno | Servidor (API Express) → Navegador | 200 lista con estado y ventana |
| 8 | llamada | Recepcionista → Navegador | Elige la fila y revisa la identificación en persona |
|  | alt |  | [sin identificación oficial, o menor sin tutor con identificación] |
| 9 | llamada | Navegador → Recepcionista | No se registra; puede volver dentro de la ventana. Termina sin guardar |
|  | otra rama |  | [identificación verificada] |
| 10 | llamada | Recepcionista → Navegador | Captura el tipo de documento y confirma |
| 11 | llamada | Navegador → Servidor (API Express) | POST registrar llegada {cita o servicio, tipo de documento} |
| 12 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC registrar_llegada: valida antes de guardar |
|  | alt |  | [cita cancelada (estados 3, 4, 5)] |
| 13 | retorno | Servidor (API Express) → Navegador | 409 «La cita está cancelada»; termina sin guardar |
|  | otra rama |  | [cita impaga (estado 1)] |
| 14 | retorno | Servidor (API Express) → Navegador | 409 «La cita no está pagada»; termina sin guardar |
|  | otra rama |  | [antes de la ventana (más de 15 min antes)] |
| 15 | retorno | Servidor (API Express) → Navegador | 409 «Aún no abre el registro»; puede volver |
|  | otra rama |  | [después de la ventana (más de 15 min tarde)] |
| 16 | retorno | Servidor (API Express) → Navegador | 409 «Fuera de tiempo»; la cita queda en «No acudió» (RT-02) |
| 17 | llamada | Navegador → Recepcionista | Si la cita no era sin costo y no pasaron 48 h desde el «No acudió», ofrece la reposición sin costo (CU-45) |
|  | otra rama |  | [consulta en estado 2 dentro de la ventana] |
| 18 | propio | Base de datos (SQL Server) | INSERT llegada (tipo de documento); definitiva |
| 19 | retorno | Servidor (API Express) → Navegador | 201 llegada registrada |
| 20 | llamada | Navegador → Recepcionista | El médico la ve como «Llegada registrada» |
|  | otra rama |  | [servicio pagado dentro de la ventana] |
| 21 | retorno | Servidor (API Express) → Navegador | técnicos activos del laboratorio del servicio |
| 22 | llamada | Recepcionista → Navegador | Asigna un técnico |
| 23 | propio | Base de datos (SQL Server) | INSERT llegada + técnico asignado; definitiva |
| 24 | retorno | Servidor (API Express) → Navegador | 201 llegada y técnico registrados |
|  | fin |  |  |
|  | fin |  |  |

### SD-05 Vender medicamentos

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Cajero → Navegador | Inicia una venta |
| 2 | llamada | Navegador → Servidor (API Express) | POST nueva venta |
| 3 | propio | Servidor (API Express) | requireHospitalNetwork: ¿la IP está en HOSPITAL_NETWORK_CIDRS? (R-RED) |
|  | break |  | [fuera de la red del hospital] |
| 4 | retorno | Servidor (API Express) → Navegador | 403 OUTSIDE_HOSPITAL_NETWORK |
| 5 | llamada | Navegador → Cajero | «Disponible solo desde la red del hospital»; termina sin leer datos |
|  | fin |  |  |
|  | opt |  | [trae receta del hospital] |
| 6 | llamada | Cajero → Navegador | Captura el folio |
| 7 | llamada | Navegador → Servidor (API Express) | GET receta por folio |
| 8 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Lee solo folio y nombres de medicamentos (RN-31) |
| 9 | retorno | Servidor (API Express) → Navegador | 200 folio y medicamentos |
|  | fin |  |  |
|  | loop |  | [por cada medicamento] |
| 10 | llamada | Cajero → Navegador | Agrega medicamento y cantidad |
| 11 | llamada | Navegador → Servidor (API Express) | POST línea de venta |
| 12 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Valida existencias y si requiere receta |
|  | alt |  | [requiere receta y no está verificada] |
| 13 | retorno | Servidor (API Express) → Navegador | 422 «Verifica la receta»; la línea no se agrega |
|  | otra rama |  | [existencias insuficientes] |
| 14 | retorno | Servidor (API Express) → Navegador | 409 «Existencias insuficientes»; la línea no se agrega |
|  | otra rama |  | [válida] |
| 15 | retorno | Servidor (API Express) → Navegador | 200 línea agregada y total |
|  | fin |  |  |
|  | fin |  |  |
| 16 | llamada | Cajero → Navegador | Revisa la venta con el comprador y pulsa «Cobrar» |
| 17 | llamada | Navegador → Servidor (API Express) | POST cobrar venta |
| 18 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC cobrar_venta (transacción) |
|  | alt |  | [existencias siguen alcanzando] |
| 19 | propio | Base de datos (SQL Server) | Venta final; movimiento de inventario (salida); total fn_total_venta |
| 20 | retorno | Servidor (API Express) → Navegador | 200 venta cobrada |
| 21 | llamada | Navegador → Cajero | Emite el ticket |
|  | otra rama |  | [otra venta agotó existencias mientras tanto] |
| 22 | retorno | Servidor (API Express) → Navegador | 409; ROLLBACK, no se cobra |
|  | fin |  |  |

### SD-06 Registrar y cobrar la compra de servicios

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Recepcionista → Servidor (API Express) | Identifica al paciente o busca cliente sin cuenta (sugerencias, D-58) |
| 2 | propio | Servidor (API Express) | Control de red (R-RED) en cada solicitud del personal |
|  | alt |  | [cliente sin cuenta nuevo] |
| 3 | llamada | Servidor (API Express) → Base de datos (SQL Server) | INSERT cliente_sin_cuenta |
|  | otra rama |  | [cliente que regresa] |
| 4 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Reutiliza el registro y actualiza contacto |
|  | fin |  |  |
| 5 | llamada | Recepcionista → Servidor (API Express) | Servicios, fecha y hora → registrar compra |
| 6 | llamada | Servidor (API Express) → Base de datos (SQL Server) | INSERT reserva_servicio + solicitudes «por cobrar» |
| 7 | retorno | Servidor (API Express) → Recepcionista | compra registrada; enviada a caja |
| 8 | llamada | Cajero → Servidor (API Express) | Busca al cliente por nombre o teléfono |
| 9 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Compras por cobrar |
|  | alt |  | [tiene compras por cobrar] |
| 10 | llamada | Cajero → Servidor (API Express) | Revisa y cobra |
| 11 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Venta final con líneas de servicio; servicios → «Por realizar» |
| 12 | retorno | Servidor (API Express) → Cajero | 200; emite el ticket (mismo paso que SD-05) |
|  | otra rama |  | [no tiene compras por cobrar] |
| 13 | retorno | Servidor (API Express) → Cajero | «No hay compras por cobrar»; termina |
|  | fin |  |  |

### SD-07 Cancelar una cita

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Paciente → Navegador | En el detalle pulsa «Cancelar» |
| 2 | llamada | Navegador → Servidor (API Express) | GET porcentaje de reembolso |
| 3 | llamada | Servidor (API Express) → Base de datos (SQL Server) | fn_porcentaje_reembolso(inicio, ahora) |
| 4 | retorno | Servidor (API Express) → Navegador | 100 / 50 / 0 % |
| 5 | llamada | Paciente → Navegador | Confirma viendo el porcentaje |
| 6 | llamada | Navegador → Servidor (API Express) | POST cancelar cita |
| 7 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC cancelar_cita_paciente |
|  | alt |  | [la cita ya empezó o no está en estado 1 o 2] |
| 8 | retorno | Servidor (API Express) → Navegador | 409; no cambia nada |
|  | otra rama |  | [estado 1 (sin pago)] |
| 9 | propio | Base de datos (SQL Server) | cita → 4; línea de captura anulada; sin reembolso |
| 10 | retorno | Servidor (API Express) → Navegador | 200 cancelada |
|  | otra rama |  | [estado 2 (pagada)] |
| 11 | propio | Base de datos (SQL Server) | cita → 4; solicitud_reembolso con el porcentaje si es mayor que 0 |
| 12 | retorno | Servidor (API Express) → Navegador | 200 cancelada y reembolso creado |
|  | fin |  |  |

### SD-08 Cancelación solicitada por el médico

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Médico → Servidor (API Express) | Solicitar cancelación {cita, motivo} |
| 2 | propio | Servidor (API Express) | Control de red (R-RED) |
| 3 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Valida: cita del médico, no empezada, sin otra solicitud |
| 4 | propio | Base de datos (SQL Server) | INSERT solicitud_cancelacion «Pendiente» |
| 5 | retorno | Servidor (API Express) → Médico | solicitud enviada |
| 6 | llamada | Recepcionista → Servidor (API Express) | Abre la solicitud y decide |
|  | alt |  | [aprueba] |
| 7 | llamada | Servidor (API Express) → Base de datos (SQL Server) | cita → 5; reembolso 100% si estaba pagada; solicitud «Aprobada» |
| 8 | retorno | Servidor (API Express) → Recepcionista | aprobada |
|  | otra rama |  | [rechaza con nota] |
| 9 | llamada | Servidor (API Express) → Base de datos (SQL Server) | solicitud «Rechazada»; la cita no cambia |
| 10 | retorno | Servidor (API Express) → Recepcionista | rechazada |
|  | fin |  |  |
| 11 | retorno | Servidor (API Express) → Médico | el médico ve la decisión |

### SD-09 Elegir seguimiento o reembolso

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Paciente → Navegador | Abre el caso de consulta incompleta |
| 2 | llamada | Navegador → Servidor (API Express) | GET caso |
| 3 | retorno | Servidor (API Express) → Navegador | motivo y opciones; seguimiento solo si no pasaron 48 h |
|  | alt |  | [elige reembolso] |
| 4 | llamada | Navegador → Servidor (API Express) | POST elegir reembolso |
| 5 | llamada | Servidor (API Express) → Base de datos (SQL Server) | solicitud_reembolso 100% del pago original; cierra el caso |
| 6 | retorno | Servidor (API Express) → Navegador | reembolso creado |
|  | otra rama |  | [elige seguimiento y no pasaron 48 h] |
| 7 | llamada | Paciente → Navegador | Elige médico (misma especialidad) y horario |
| 8 | llamada | Navegador → Servidor (API Express) | POST agendar seguimiento |
| 9 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Reglas de agenda; cita en estado 2 sin línea de captura, ligada al caso; cierra el caso |
| 10 | retorno | Servidor (API Express) → Navegador | cita de seguimiento |
|  | otra rama |  | [pasaron 48 h] |
| 11 | retorno | Servidor (API Express) → Navegador | 409 solo queda el reembolso |
|  | fin |  |  |

### SD-10 Comprar servicios en línea

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Paciente → Navegador | Elige persona, servicios, fecha y hora |
| 2 | llamada | Navegador → Servidor (API Express) | GET horarios de servicio (siguiente espacio de 30 min a 3 meses) |
| 3 | llamada | Paciente → Navegador | Revisa y paga |
| 4 | llamada | Navegador → Servidor (API Express) | POST comprar servicios |
|  | alt |  | [pago aprobado] |
| 5 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Transacción: reserva_servicio, solicitudes «Por realizar», pago |
| 6 | retorno | Servidor (API Express) → Navegador | 201 comprobante |
|  | otra rama |  | [pago rechazado] |
| 7 | retorno | Servidor (API Express) → Navegador | 402; no se crea nada |
|  | fin |  |  |

### SD-11 Iniciar sesión

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Usuario → Navegador | Identificador y contraseña |
| 2 | llamada | Navegador → Servidor (API Express) | POST iniciar sesión |
| 3 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC validar_credenciales (hash) |
|  | alt |  | [credenciales incorrectas o cuenta inactiva] |
| 4 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Registra el intento |
| 5 | retorno | Servidor (API Express) → Navegador | 401 mensaje genérico |
|  | otra rama |  | [personal fuera de la red del hospital] |
| 6 | retorno | Servidor (API Express) → Navegador | 403 OUTSIDE_HOSPITAL_NETWORK |
|  | otra rama |  | [válidas] |
| 7 | llamada | Servidor (API Express) → Base de datos (SQL Server) | Registra el inicio de sesión |
| 8 | retorno | Servidor (API Express) → Navegador | 200 sesión y rol |
| 9 | llamada | Navegador → Usuario | Pantalla inicial del rol |
|  | fin |  |  |

### SD-12 Reglas temporales

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
|  | loop |  | [cada minuto (mecanismo pendiente) o al consultar la agenda] |
| 1 | llamada | Proceso programado del servidor → Base de datos (SQL Server) | EXEC usp_vencer_citas (RT-01, implementado) |
| 2 | propio | Base de datos (SQL Server) | Citas en estado 1 con plazo vencido → 3; línea de captura vencida; bitácora |
| 3 | llamada | Proceso programado del servidor → Base de datos (SQL Server) | marcar_no_acudio (RT-02) |
| 4 | propio | Base de datos (SQL Server) | Estado 2 sin llegada a inicio + 15 min → 7; servicios sin llegada → «No acudió» |
| 5 | llamada | Proceso programado del servidor → Base de datos (SQL Server) | cerrar_ventana_clinica (RT-03) |
| 6 | propio | Base de datos (SQL Server) | Consulta en curso a inicio + 24 h → receta incompleta, cita 8, caso abierto |
| 7 | llamada | Proceso programado del servidor → Base de datos (SQL Server) | realizar_servicios (RT-04) |
| 8 | propio | Base de datos (SQL Server) | Servicio con llegada al terminar su hora → «Realizado» y resultado |
|  | fin |  |  |

### SD-13 Consultas de solo lectura

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Actor → Navegador | Abre la lista o el detalle |
| 2 | llamada | Navegador → Servidor (API Express) | GET recurso |
|  | opt |  | [el actor es personal] |
| 3 | propio | Servidor (API Express) | Control de red (R-RED) y rol |
|  | fin |  |  |
| 4 | llamada | Servidor (API Express) → Base de datos (SQL Server) | SELECT de la vista que corresponde al rol |
|  | alt |  | [hay datos] |
| 5 | retorno | Servidor (API Express) → Navegador | 200 datos |
|  | otra rama |  | [sin datos] |
| 6 | retorno | Servidor (API Express) → Navegador | 200 []; estado vacío |
|  | fin |  |  |

### SD-14 Altas y cambios de registros

| N.º | Tipo | De → a | Mensaje o fragmento |
| --- | --- | --- | --- |
| 1 | llamada | Actor → Navegador | Captura o cambia los datos y confirma |
| 2 | llamada | Navegador → Servidor (API Express) | POST o PUT |
|  | opt |  | [el actor es personal] |
| 3 | propio | Servidor (API Express) | Control de red (R-RED) y rol |
|  | fin |  |  |
| 4 | llamada | Servidor (API Express) → Base de datos (SQL Server) | EXEC procedimiento de la operación |
|  | alt |  | [candado incumplido (duplicado, pendientes, tutor activo, mínimo de especialidades…)] |
| 5 | retorno | Servidor (API Express) → Navegador | 409/422 motivo; ROLLBACK |
|  | otra rama |  | [válido] |
| 6 | propio | Base de datos (SQL Server) | Guarda y registra en la bitácora |
| 7 | retorno | Servidor (API Express) → Navegador | 200/201 |
|  | fin |  |  |

## 5. Decisiones pendientes

| Tema | Detalle |
| --- | --- |
| Venta mixta (medicamentos y servicios en un ticket) | La base lo permite (linea_venta tiene medicamento o servicio), pero ninguna decisión dice si caja cobra ambos en la misma venta. Se dibujaron como recorridos separados (SD-05 y SD-06) que comparten la emisión del ticket. |
| Mecanismo de las reglas temporales (SD-12) | SQL Server Express no trae el Agente SQL: falta decidir entre un proceso programado del servidor Node.js, la evaluación al consultar o ambos. |
| Rutas y procedimientos de SD-02 a SD-11 y SD-14 | Los nombres de rutas y procedimientos son operaciones de negocio propuestas; se fijarán al implementar la 3ra entrega. |
| Respuesta ante falla de red fuera de Agendar cita | Solo Agendar cita distingue hoy el resultado desconocido. Falta confirmar que pagar, cancelar y cobrar sigan la misma regla: ante falta de respuesta, consultar el estado antes de reintentar. |
| Ventana de registro de llegada antes del inicio | El mensaje «Aún no abre el registro» supone que antes de inicio − 15 min se rechaza y se puede volver; RN-51 fija la ventana pero no el mensaje. |
