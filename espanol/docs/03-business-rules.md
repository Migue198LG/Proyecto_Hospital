# Reglas de negocio

Estado: borrador v0.3, 2026-10-16; RN-15 y las filas de cuentas actualizadas conforme a D-28, y RN-45/RN-46 agregadas conforme a D-30/D-31 el 2026-10-18 y conciliadas el mismo día (estado de conflicto de revisión, guardados pendientes, reintento del doctor, filas de consulta y receta en la matriz). Referencias S1/EQUIPO y decisiones D-* en `00-context.md`; D-24 registra las correcciones de revisión adoptadas el 2026-10-16. Los pendientes P-* deben conservarse hasta que el equipo los resuelva. Las cláusulas marcadas "(D-24)" son decisiones. Las secciones y cláusulas marcadas "(propuesto)" contienen propuestas tomadas de `../plans/2026-10-16-project-plan.md`; no son reglas aprobadas por el equipo y cada una indica el pendiente del que depende.

## Reglas extraídas y decisiones confirmadas

| ID | Regla | Origen / precisión pendiente |
| --- | --- | --- |
| RN-01 | Las citas se solicitan con al menos 48 horas y como máximo tres meses de anticipación; no se permiten fechas pasadas | S1 p. 1; límites exactos y meses en P-05 |
| RN-02 | Un doctor no puede tener citas que ocupen el mismo horario | S1 p. 1; duración y traslapes en P-03 |
| RN-03 | Un paciente no puede solicitar otra cita pendiente con el mismo doctor | S1 p. 1; definición de pendiente en P-04 |
| RN-04 | Toda cita debe quedar dentro de la jornada laboral del doctor | S1 pp. 1/3; descansos y duración en P-03 |
| RN-05 | Una cita no se reagenda: se cancela y se solicita una nueva | S1 p. 1 |
| RN-06 | Al agendar se concede un plazo de 8 horas para confirmar el pago; al incumplir se cancela por falta de pago y se liberan la fecha y el horario | S1 p. 1; vencimiento exacto y evidencia de pago en P-01/P-05 |
| RN-07 | La cancelación del paciente aplica la política de devolución según anticipación | S1 p. 2; interpretación de intervalos debajo |
| RN-08 | El doctor solicita cancelación y necesita aprobación previa de recepción; una cancelación por doctor devuelve el 100% | S1 pp. 1/3/5; operación monetaria en P-07 |
| RN-09 | Los estados de cita son los siete especificados debajo | S1 p. 1; transiciones y responsables en P-06 |
| RN-10 | El paciente puede registrarse, consultar sus datos y citas, y cancelar sus citas | S1 p. 2 |
| RN-11 | El doctor no se registra a sí mismo; recepción realiza su alta | S1 p. 3; cualquier permiso adicional de administrador se resuelve en P-02 |
| RN-12 | El doctor no edita su número de empleado, cédula profesional, CURP, nombre ni especialidad | S1 p. 3 |
| RN-13 | Un doctor ejerce una especialidad a la vez y tiene jornada de trabajo | S1 p. 3 |
| RN-14 | Recepción no puede visualizar recetas ni historial médico | S1 p. 5 |
| RN-15 | Recepción puede dar de alta y consultar recepcionistas, doctores y pacientes; administrador también puede dar de alta recepcionistas. Recepción también puede dar de alta, consultar y desactivar cuentas de cajero, capacidad que el administrador conserva junto con la reactivación; un cajero referido por ventas, registros de bitácora u otro historial se desactiva, nunca se elimina; recepción nunca crea, desactiva ni reactiva cuentas de administrador y nunca promueve ninguna cuenta a administrador; el identificador institucional del cajero sigue RN-42/RN-43; el alta y la desactivación se auditan (RN-44); nada de esto da a recepción acceso a pagos o reembolsos de consultas (RN-22), ventas del cajero ni información clínica (RN-14) | S1 p. 5 (recepcionistas, doctores, pacientes); cuentas de cajero por decisión del equipo autorizada por el usuario D-28, no en S1; asignación restante en P-02 |
| RN-16 | Se pueden vender medicamentos y servicios a personas sin registro de paciente | S1 p. 5; requisitos de receta en P-08 |
| RN-17 | Las bitácoras permiten consulta e inserción; actualizar y borrar está restringido para todos los usuarios | S1 p. 5; se propone inserción a través de operaciones del sistema |
| RN-18 | Debe haber al menos diez especialidades, cuatro doctores por especialidad y tres servicios extras distintos de consulta y medicamentos | S1 pp. 2/4 |
| RN-19 | El costo de consulta depende de la especialidad | S1 p. 2 |
| RN-20 | Hay cinco roles y todas sus interfaces son web | D-01/D-02 |
| RN-21 | Las operaciones de recepción, administrador y cajero, y las funciones de consultorio del doctor (datos del paciente/clínicos, historial médico, diagnósticos, tratamientos y recetas), requieren acceso por VPN a la red privada del hospital, además de autenticación y permisos por rol de la aplicación | D-03/D-09; implementación, política de VPN remota, otras funciones del doctor y pérdida de conexión en P-10 |
| RN-22 | El cajero cobra únicamente medicamentos y servicios adicionales. Las consultas se pagan por anticipado en línea mediante línea de captura; sus pagos, cancelaciones y reembolsos se gestionan en línea sin intervención del cajero. Recepción no cobra | D-04; proveedor y conciliación P-01/P-05/P-07; aprobación del doctor sigue en RN-08 |
| RN-29 | Durante una consulta, el doctor asignado verifica la identidad del paciente, registra hallazgos, mediciones, diagnóstico, tratamiento, observaciones, resultado y receta, y puede solicitar servicios que se realizarán después o registrar servicios ya realizados, del catálogo general y del catálogo de su especialidad; la orden de servicios es un registro clínico separado de la receta; el doctor puede realizar y registrar un servicio cuando está autorizado y nunca cobra dinero | D-25; D-26; catálogo en la sección de abajo |
| RN-30 | El sistema prepara una orden de pago pendiente por consulta, pagadera durante la misma visita al hospital, con folio, nombre e identificador del paciente, servicios, medicamentos recetados opcionales, cantidades, precios unitarios congelados, total, estado de pago y marca de tiempo de emisión; el cajero la cobra y emite el ticket de venta; el costo de la consulta y cualquier servicio prepagado en línea nunca forman parte de ella | D-25; D-26; RN-22; límite de la misma visita P-19 |
| RN-31 | El cajero ve de una orden de pago pendiente solo los datos que la venta necesita: folio, nombre e identificador del paciente, artículos (nombre, presentación y unidad vendible del medicamento; nombre del servicio), cantidades, precios, total y estado; el diagnóstico, el tratamiento, los hallazgos, las indicaciones de dosis o tratamiento y el historial médico nunca se muestran ni se transmiten al cajero | D-25; D-26; mismo principio que RN-14 y PRN-06 |
| RN-32 | Un servicio que se realizó es de pago obligatorio: nunca se retira, cancela ni pierde por vencimiento en silencio; un servicio realizado que queda sin pagar cuando el paciente se retira se conserva como saldo pendiente y se registra como incidencia de pago de servicio para revisión del administrador con servicio, paciente, precio, quien lo realizó, marcas de tiempo, motivo y estado de pago | D-26 |
| RN-33 | Los precios se congelan al generar la línea de captura o la orden de caja; los cambios posteriores de precio del catálogo afectan solo a órdenes nuevas; un servicio prepagado en línea se marca visiblemente como prepagado y el cajero nunca lo vuelve a cobrar | D-26 |
| RN-34 | Cada medicamento recetado se copia automáticamente a la orden de pago pendiente como línea opcional; el paciente compra todos, algunos o ninguno; retirar una línea de la venta nunca cambia la receta; un medicamento recetado elegible puede comprarse después mediante una venta de farmacia independiente | D-26; resuelve P-18; requisitos de receta para ventas de farmacia P-08 |
| RN-35 | Al agendar una consulta el paciente puede agregar servicios reservables en línea; la línea de captura cubre el costo de la consulta, los servicios y el total combinado bajo el plazo de ocho horas (RN-06). Los servicios también pueden reservarse solos en línea mediante línea de captura; ese recorrido nunca se representa como consulta médica y su política no se copia de la consulta (P-22). Ningún servicio se realiza a través del sitio web | D-26; RN-06 |
| RN-36 | Cualquier servicio adicional puede venderse a un paciente registrado o a un cliente ocasional con nombre sin consulta; cuando el servicio administra o suministra un medicamento que requiere receta, se verifica una receta válida antes de la realización; el permiso para comprar un servicio es distinto del permiso clínico para realizarlo, y el cajero no registra hallazgos clínicos ni ve información médica | D-26; RN-16; alcance de la receta P-08 |
| RN-37 | `Servicio personalizado` es una opción general del catálogo para un servicio simple sin entrada propia: un precio fijo configurado centralmente (monto abierto en P-23) que ningún doctor, cajero ni quien realiza puede cambiar por uso, congelado en la referencia u orden; se exigen una descripción en lenguaje llano y el motivo por el que el catálogo no lo tenía; se registran actor solicitante, quien realiza y las marcas de tiempo de solicitud, pago y realización; aparece en la bitácora y el historial de realización; las descripciones repetidas las revisa el administrador para promoverlas. No se usa para medicamentos, consultas, estudios diagnósticos complejos, procedimientos invasivos ni para eludir una receta, una especialidad o una regla de autorización, y nunca se ofrece en línea | D-26; P-23 |
| RN-38 | El administrador mantiene el catálogo de servicios: nombres y descripciones, activación, precios, disponibilidad en línea, relaciones con especialidades, si requiere programación y si el pago precede a la realización; un servicio general ofrecido a una especialidad es un solo registro mediante alcance y relaciones; los doctores leen y usan el catálogo, pero no pueden modificarlo | D-26; resuelve P-20; permisos administrativos compartidos P-02 |
| RN-39 | Cada solicitud de servicio conserva un historial inmutable de solo inserción de sus estados de solicitud, pago y realización (solicitado, pendiente de pago, pagado, listo, en curso, realizado, cancelado, fallido, impagado tras la realización), separados para que un solo estado nunca represente los tres; el doctor puede corregir una solicitud mientras la consulta está abierta; después de la realización, las correcciones conservan el original y agregan actor, motivo y marca de tiempo; ningún rol de la aplicación actualiza ni borra entradas del historial; los campos de trazabilidad no establecen por sí mismos cumplimiento legal | D-26; RN-17 |
| RN-40 | Los pacientes inician sesión con su correo electrónico registrado; doctores, administradores, recepcionistas y cajeros inician sesión con un identificador institucional generado por el sistema; el correo del personal es información de contacto, nunca identificador de inicio de sesión; el identificador es un nombre de usuario, no una contraseña, token, secreto, llave ni autorización: el acceso sigue requiriendo la credencial correcta, una cuenta activa, la VPN aplicable (RN-21) y la autorización por rol en el servidor, y un identificador válido por sí solo no otorga nada | D-27 |
| RN-41 | Los identificadores institucionales siguen los formatos por rol de la sección de abajo (DOC con un código de especialidad de tres letras, ADM, REC y CAJ, cada uno con una secuencia de cinco dígitos con ceros a la izquierda) en ASCII mayúsculas con guiones como separadores; el segmento de especialidad es el código de la especialidad principal del doctor al emitirlo, tomado del catálogo de especialidades; la entrada de inicio de sesión puede normalizarse a mayúsculas antes de comparar y el identificador siempre se muestra en su forma canónica | D-27 |
| RN-42 | Los identificadores los genera el sistema al crear la cuenta de personal: una secuencia numérica por rol, una secuencia compartida por todos los doctores sin importar la especialidad, nunca reiniciada; el identificador completo es único entre todas las cuentas de personal; la asignación evita números duplicados en altas concurrentes; las cuentas desactivadas o eliminadas nunca liberan sus números; los usuarios no pueden elegir ni editar su identificador | D-27 |
| RN-43 | Un identificador emitido es inmutable y nunca se reasigna a otra persona; la desactivación lo mantiene reservado y la reactivación restaura la misma cuenta con el mismo identificador; un cambio de especialidad del doctor conserva el identificador y actualiza solo la especialidad actual (RN-13), sin reescribir historial; el código de especialidad dentro del identificador es información de emisión, nunca la especialidad actual autoritativa | D-27 |
| RN-44 | El identificador con formato es solo un nombre de inicio de sesión: las llaves primarias y foráneas, los registros de bitácora, los eventos de autenticación, los cambios de estado de la cuenta y las operaciones clínicas y administrativas usan la llave interna inmutable de la cuenta; la creación de cuentas de personal, la emisión del identificador, la desactivación, la reactivación, los cambios de rol, los cambios de especialidad del doctor, los inicios de sesión fallidos y los intentos rechazados de modificar un identificador se registran en una bitácora de eventos de cuenta de solo inserción que ningún rol puede actualizar ni borrar | D-27; RN-17 |
| RN-45 | Después de verificar la identidad, la consulta en progreso del doctor asignado autoguarda en el servidor sus campos clínicos, entradas para la receta y servicios seleccionados. Se guarda después de 3 segundos sin cambios, al menos cada 30 segundos mientras existan cambios sin guardar, al cambiar de sección o manualmente. Cada guardado exige la revisión vigente de la consulta, VPN, la ventana de escritura clínica y al doctor asignado; una revisión obsoleta se rechaza en vez de sobrescribir contenido más reciente. El autoguardado no crea una receta, completa la cita, crea órdenes definitivas, escribe un evento definitivo del historial clínico ni expone contenido clínico a otro rol. El cierre es explícito y atómico: exige que las últimas modificaciones estén guardadas, valida los datos obligatorios, crea y congela la receta y las órdenes relacionadas, cambia la cita a Atendida y escribe el historial. La interfaz muestra los estados guardando, guardado, error y conflicto de revisión; un guardado fallido o pendiente bloquea el cierre y permanece visiblemente sin guardar | D-30; D-09/D-24/D-25/D-26 |
| RN-46 | Cuando el paciente tiene un correo registrado, cerrar la consulta pone en cola como máximo una copia PDF de la receta definitiva usando la dirección destinataria congelada al cierre. El cuerpo del correo no contiene diagnóstico, tratamiento, indicaciones de medicamentos ni otro texto clínico. El envío ocurre después de confirmar la transacción de cierre y registra pendiente, enviada o fallida; una falla nunca revierte ni reabre la consulta, nunca crea una receta duplicada, queda visible para el doctor, que puede reintentarla, mientras la receta imprimible sigue disponible. Si no existe dirección, el cierre termina correctamente, no se crea fila de entrega y la pantalla informa que solo está disponible la copia imprimible | D-31; proveedor, reintentos, credenciales y conservación P-25 |

Los seis identificadores entre RN-22 y RN-29 no se definen aquí: el plan del proyecto del 2026-10-16 los reservó para una promoción de PRN-01–PRN-06 que no ha ocurrido, y no se reutilizan.

## Política de cancelación del paciente

Interpretación propuesta del texto de S1, p. 2, para convertirlo en intervalos sin huecos:

| Anticipación respecto al inicio de cita | Porcentaje de devolución |
| --- | --- |
| Al menos 48 horas | 100% |
| Al menos 24 y menos de 48 horas | 50% |
| Menos de 24 horas, antes de la cita | 0% |

Confirmar esta interpretación y qué pasa después del inicio de la cita (P-06). Los reembolsos de consultas se gestionan en línea sin intervención del cajero (D-04); base de cálculo, mecanismo de ejecución y plazos siguen en P-07. Cancelar y verificar una devolución efectivamente ejecutada son operaciones distintas.

### Límites exactos

Sea `t` el tiempo transcurrido entre el instante en que se confirma la cancelación (reloj de la base de datos) y el inicio congelado de la cita. Las bandas siguientes cierran los huecos del texto fuente y siguen siendo una propuesta pendiente de P-06; la revisión del compañero del 2026-10-17 llegó a las mismas bandas de forma independiente; la regla de redondeo y la excepción del doctor son decisiones (D-24).

| Condición | Derecho a devolución | Notas |
| --- | --- | --- |
| `t ≥ 48 h` | 100% del pago verificado | |
| `24 h ≤ t < 48 h` | 50% del pago verificado | |
| `0 < t < 24 h` | 0% | La cancelación se permite; no procede devolución |
| `t ≤ 0` (en el inicio o después) | No permitida para el paciente | La cancelación del paciente requiere tiempo antes del inicio; la cita se resuelve como atendida o no acudió, o mediante la cancelación excepcional por doctor descrita abajo (D-24); la atención interrumpida y los resultados mal registrados siguen en P-06 |

- Una cancelación solicitada por el doctor da derecho al 100% del pago verificado, siempre que la aprobación de recepción se confirme antes del inicio (RN-08). Cuando recepción cancela directamente en nombre del paciente, aplican las bandas del paciente.
- Cancelación excepcional por doctor (D-24): cuando no se brindó atención y no inició ninguna consulta, recepción puede cancelar una cita aún pagada después de su inicio con el estado 5, registrando motivo, evidencia, actor y hora; la devolución es del 100% en línea. Esto nunca reetiqueta la ausencia del doctor como no acudió del paciente ni reescribe un resultado terminal. Validar esta interpretación de un hueco de la fuente con la profesora (IQ-08).
- Cancelar una cita que sigue pendiente de pago (estado 1) produce un derecho de cero; el cero se registra en la bitácora en lugar de omitirse.
- El derecho se calcula sobre el pago efectivamente verificado, redondeado a dos decimales con empates alejándose de cero (D-24); es un registro financiero distinto de la ejecución del reembolso, cuyo mecanismo, plazos, evidencia y responsable de excepciones siguen en P-07. No acudir no produce devolución.

### Vencimiento del pago

- El plazo de pago es el `created_at` del agendamiento en la base de datos más ocho horas (RN-06; D-24).
- Un pago verificado se acepta hasta el plazo exacto inclusive (`now <= deadline`); la cita vence únicamente cuando `now > deadline` sin pago verificado: el estado 1 pasa a 3 (cancelada por falta de pago) y se libera el espacio (D-24). Un proceso periódico del sistema realiza la transición, y la misma regla se aplica al agendar o al leer la disponibilidad, de modo que un proceso detenido nunca bloquee un espacio indefinidamente (propuesto).
- La hora de pago verificada por el proveedor se guarda por separado de la hora de recepción y verificación en el sistema. Una notificación verificada después del plazo pasa a conciliación en línea aunque el proveedor reporte un pago oportuno; primero se resuelve el vencimiento, y una cita vencida o cancelada nunca se reactiva ni se reasigna. Un pago verificado que no pueda aplicarse se devuelve mediante el flujo de reembolso en línea (D-24; ejecución P-07).
- Si falta la evidencia del proveedor o su hora, o no es confiable, el evento se conserva para conciliación y no se inventa ninguna hora de pago (D-24). La selección del proveedor, su autenticación y la verificación de marcas de tiempo específicas del proveedor siguen en P-01/P-05; la interpretación de meses calendario de RN-01 sigue en P-05. Ningún documento puede describir estas verificaciones como implementadas.

## Estados de cita de la fuente

1. Agendada pendiente de pago.
2. Pagada pendiente por atender.
3. Cancelada Falta de pago.
4. Cancelada Paciente.
5. Cancelada Doctor.
6. Atendida.
7. No acudió.

No añadir estados clínicos o financieros a esta lista sin una decisión explícita. La solicitud de cancelación del doctor puede modelarse como un trámite asociado, con pendiente/aprobada/rechazada; es una propuesta, no un octavo estado de cita aprobado.

## Transiciones de estado y guardas (propuesto)

Toda transición vuelve a verificar el estado actual dentro de la misma transacción, toma un único instante autoritativo de la base de datos después de bloquear la cita e inserta la entrada de bitácora en esa transacción (RN-17). Los números se refieren a los estados anteriores. Las guardas marcadas (D-24) son decisiones; los demás actores y guardas son propuestas pendientes de P-05/P-06; el conjunto permitido sigue los estados de la fuente (RN-09).

| Transición | Actor | Guardas | Registro en bitácora |
| --- | --- | --- | --- |
| 1 → 2 Pagada | Sistema, a partir de una notificación de pago en línea verificada | El estado sigue siendo 1; evidencia verificada en servidor (referencia, monto, moneda, identificador único de transacción); instante de verificación ≤ plazo de pago (D-24); hora de pago del proveedor registrada por separado (D-24); la cita no está vencida | Estado anterior/nuevo, instante, monto, referencia de transacción, actor `system` |
| 1 → 3 Cancelada por falta de pago | Proceso del sistema, o la misma regla aplicada al agendar/leer disponibilidad | Estado 1; instante > plazo de pago (D-24); sin pago verificado | Estado anterior/nuevo, instante, actor `system`; espacio liberado |
| 1 → 4 o 2 → 4 Cancelada por paciente | Paciente sobre su propia cita, o recepcionista en nombre del paciente | Estado 1 o 2; instante < inicio congelado; derecho calculado con las bandas anteriores (cero cuando el estado es 1) | Estado anterior/nuevo, instante, actor, motivo, política aplicada, monto devuelto (derecho) |
| 1 → 5 o 2 → 5 Cancelada por doctor | Recepcionista, al aprobar la solicitud pendiente del doctor o al cancelar directamente en su nombre (S1 p. 5) | Solicitud pendiente (cuando existe); estado 1 o 2 verificado de nuevo al aprobar; instante < inicio congelado; derecho del 100% cuando está pagada | Estado anterior/nuevo, instante, recepcionista que aprueba, referencia de la solicitud del doctor, motivo, monto devuelto |
| 2 → 5 Cancelada por doctor, después del inicio (excepcional) | Recepcionista | Estado 2; instante ≥ inicio congelado; no se brindó atención y no inició ninguna consulta; motivo y evidencia registrados (D-24); interpretación de un hueco de la fuente, IQ-08 | Estado anterior/nuevo, instante, recepcionista, motivo, referencia de evidencia, monto devuelto (100%) |
| 2 → 6 Atendida | Doctor asignado, al cerrar la consulta | Estado 2; instante ≥ inicio congelado; existe un registro de consulta y está cerrado; sin no acudió concurrente | Entrada en bitácora de estado más entrada en historial de consulta con resultado atendida |
| 2 → 7 No acudió | Recepcionista | Estado 2; instante ≥ fin congelado; ninguna consulta iniciada; resolución documentada desde la lista de seguimiento (D-24); sin devolución; la atención interrumpida sigue en P-06 | Entrada en bitácora de estado más entrada en historial de consulta con resultado no acudió |
| Solicitud rechazada | Recepcionista | Solicitud pendiente | Cita sin cambios; solicitud marcada como rechazada con motivo; entrada en historial (trámite de solicitud, no un estado de cita) |
| Sin resolver al fin programado (sin transición) | El sistema la lista; recepción la resuelve | Estado 2, instante ≥ fin congelado, sin consulta cerrada y sin resultado registrado: la cita entra en la lista de seguimiento de recepción; nada se infiere automáticamente (D-24) | Sin entrada de estado hasta que recepción registre la resolución; la lista es derivada, no se guarda como estado |

No permitido: cualquier transición desde los estados 3, 4, 5, 6 o 7; 2 → 1; y 3 → 2 (un pago tardío es un caso de conciliación, no una reactivación, D-24). Atendida y no acudió no deben competir: el inicio o cierre de la consulta y el registro de no acudió bloquean la misma cita. Una cita sin resolver sigue contando como pendiente según RN-03 hasta que recepción registre su resolución (D-24; PRN-08).

## Ciclo de vida de los servicios (D-26)

Una solicitud de servicio lleva tres estados que se registran por separado (RN-39): la solicitud en sí, su pago y su realización. Las etiquetas combinadas de abajo son las que muestra la interfaz; ninguna es un estado de cita (RN-09) y ningún rol actualiza ni borra el historial que registra cada cambio (RN-17).

| Etiqueta | Solicitud | Pago | Realización | Origen típico y siguiente paso |
| --- | --- | --- | --- | --- |
| Solicitado | activa | pendiente de pago | no iniciada | Solicitud del doctor con pago antes del servicio; el paciente lo agrega a una reserva; reserva de solo servicios creada |
| Pendiente de pago | activa | pendiente de pago | no iniciada o realizada | Línea de captura emitida u orden en el hospital pendiente; un servicio realizado aquí ya es obligatorio (RN-32) |
| Pagado | activa | pagado | no iniciada | Referencia verificada o venta de caja finalizada; los servicios prepagados se marcan y nunca se vuelven a cobrar (RN-33) |
| Listo | activa | pagado | lista | Fecha, hora y recurso programados confirmados cuando el servicio los requiere (P-24) |
| En curso | activa | pagado o pendiente de pago | en curso | Quien realiza inició; los servicios realizados dentro de la consulta pueden iniciar antes del pago |
| Realizado | activa | pagado o pendiente de pago | realizada | Quien realiza registró el término; el pago posterior al servicio se cobra en caja durante la visita |
| Cancelado | cancelada | n/a | cancelada | Solo antes de la realización; motivo registrado; las reglas de devolución de servicios prepagados siguen en P-07/P-22 |
| Fallido | activa | pagado o pendiente de pago | fallida | Se intentó y no se completó; motivo registrado; tratamiento financiero P-07 |
| Impagado tras la realización | activa | impagado tras la realización | realizada | El paciente se retiró sin pagar; incidencia de pago de servicio para revisión del administrador (RN-32) |

Correcciones: mientras la consulta está abierta el doctor puede cancelar una solicitud capturada por error o no realizada; después de la realización, una corrección agrega actor, motivo y marca de tiempo y conserva el original. Quién puede marcar un servicio como realizado, además del doctor que lo realizó, está abierto en P-21.

## Identificadores de inicio de sesión del personal (D-27)

Los pacientes inician sesión con su correo electrónico registrado; el personal inicia sesión con el identificador institucional de abajo (RN-40). Estos formatos, patrones de validación y códigos de especialidad son la referencia canónica para el diccionario de datos (`user_account.institutional_login_id`, `specialty.institutional_code`) y para la pantalla de inicio de sesión (UI-C01).

| Rol | Formato | Patrón de validación | Ejemplo |
| --- | --- | --- | --- |
| Doctor | `DOC-[SPECIALTY]-[00000]` | `^DOC-[A-Z]{3}-[0-9]{5}$` | `DOC-CAR-00001` |
| Administrador | `ADM-[00000]` | `^ADM-[0-9]{5}$` | `ADM-00001` |
| Recepcionista | `REC-[00000]` | `^REC-[0-9]{5}$` | `REC-00001` |
| Cajero | `CAJ-[00000]` | `^CAJ-[0-9]{5}$` | `CAJ-00001` |

Códigos de especialidad del catálogo existente (no se crea un segundo catálogo); el segmento registra la especialidad principal al emitir y la especialidad actual permanece en el registro del doctor (RN-43):

| Especialidad | Código | Ejemplo |
| --- | --- | --- |
| Medicina general | `MGE` | `DOC-MGE-00001` |
| Cardiología | `CAR` | `DOC-CAR-00002` |
| Dermatología | `DER` | `DOC-DER-00003` |
| Ginecología | `GIN` | `DOC-GIN-00004` |
| Nefrología | `NEF` | `DOC-NEF-00005` |
| Nutrición | `NUT` | `DOC-NUT-00006` |
| Oftalmología | `OFT` | `DOC-OFT-00007` |
| Oncología | `ONC` | `DOC-ONC-00008` |
| Ortopedia | `ORT` | `DOC-ORT-00009` |
| Pediatría | `PED` | `DOC-PED-00010` |

Ejemplos de secuencia tras algunas emisiones: `DOC-CAR-00027`, `DOC-PED-00142`, `ADM-00003`, `REC-00018`, `CAJ-00007`. Todos los doctores toman de una sola secuencia, así que un cardiólogo y un pediatra nunca comparten número. RN-41 a RN-44 establecen los requisitos de generación, inmutabilidad y bitácora; el mecanismo físico (una secuencia de SQL Server por rol, construcción dentro de la transacción de alta de la cuenta) se describe en `07-data-model.md`.

## Matriz de permisos (propuesto)

Vocabulario: C crear, R consultar, U actualizar, D desactivar, A aprobar, I emitir, P imprimir; "propio" limita la acción a los registros del propio usuario; "—" significa sin permiso. Alcance de red: Pública (accesible desde Internet con autenticación), Privada (red del hospital mediante VPN, RN-21), Sistema (proceso u operación del servidor sin usuario interactivo), Proveedor (punto de integración dedicado del pago en línea). Todo lo que contiene esta matriz se aplica en el servidor después de la autenticación, sin importar la red (RNF-04). Cada fila hereda el estatus de su base: las entradas S1 y D-* son fuente o decisiones, las entradas PRN-* y P-* son propuestas o pendientes.

| Dominio | Operación | Paciente | Doctor | Recepcionista | Cajero | Administrador | Red | Alcance de datos | Base |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Cuentas | Registrarse como paciente | C propio | — | — | — | — | Pública | Datos personales propios; solo adultos, menores mediante recepción | S1 p. 2; RN-10; PRN-12 (P-09) |
| Cuentas | Iniciar sesión | correo electrónico | identificador institucional | identificador institucional | identificador institucional | identificador institucional | Paciente: Pública; personal: Privada (funciones no clínicas del doctor pendientes de P-10) | Correo o identificador más contraseña, cuenta activa, VPN donde se requiera y autorización en el servidor; mensajes de falla genéricos (RNF-11) | D-27; RN-40/RN-41; RNF-03/RNF-04 |
| Cuentas | Dar de alta recepcionista | — | — | C | — | C | Privada | Datos de empleado; el identificador institucional se emite automáticamente y se muestra de solo lectura (RN-42) | S1 p. 5; RN-15; D-27 |
| Cuentas | Dar de alta doctor (datos de empleado y de doctor) | — | — | C | — | C | Privada | Datos de empleado y cédula; el identificador toma el código de la especialidad principal al emitirse (RN-41/RN-42) | RN-11/RN-15; D-27; participación del administrador P-02 |
| Cuentas | Dar de alta cajero | — | — | C | — | C | Privada | Datos de empleado; el identificador `CAJ-` se emite automáticamente y se muestra de solo lectura (RN-42); alta y emisión auditadas (RN-44) | D-28; RN-15; D-27 |
| Cuentas | Consultar cuentas de cajero | — | — | R | — | R | Privada | Datos de empleado, identificador institucional y estado activo o inactivo; sin ventas, tickets ni montos cobrados (D-28 no otorga acceso a ventas) | D-28; RN-15 |
| Cuentas | Desactivar una cuenta de cajero | — | — | D | — | D | Privada | Solo cuentas de cajero; motivo obligatorio; inicio de sesión bloqueado y sesiones revocadas; nunca se elimina si está referida por ventas, registros de bitácora u otro historial; identificador conservado (RN-43); auditada (RN-44) | D-28; RN-15 |
| Cuentas | Dar de alta administrador | — | — | — | — | C | Privada | Datos de empleado; identificador emitido automáticamente (RN-42); recepción nunca crea administradores (D-28) | Propuesto; D-27; D-28; P-02 |
| Cuentas | Asignar o cambiar un rol | — | — | — | — | U | Privada | Un rol por cuenta; el cambio se audita y el identificador emitido no se vuelve a emitir (RN-43/RN-44); recepción nunca cambia un rol y nunca promueve a un cajero, recepcionista, doctor o paciente a administrador (D-28) | Propuesto; el alta por recepción no es escalamiento de rol; D-28; P-02 |
| Cuentas | Desactivar o reactivar cualquier cuenta y revocar sesiones | — | — | — | — | D/U | Privada | Cualquier cuenta, incluida la reactivación de cajeros, que recepción no realiza (D-28); sin borrado físico; el identificador institucional permanece reservado y se restaura al reactivar; ambos eventos auditados (RN-43/RN-44) | Propuesto; D-27; D-28 para cajeros; P-02 |
| Cuentas | Editar un identificador institucional | — | — | — | — | — | — | Prohibido para todos los roles, incluidos administradores; los intentos se rechazan y se registran (RN-43/RN-44) | D-27 |
| Pacientes | Registrar paciente, incluido un menor con adulto responsable | — | — | C | — | — | Privada | Datos personales; campos del adulto responsable para menores | RN-15; PRN-12 (P-09) |
| Pacientes | Consultar datos personales del paciente | R propio | R vinculados | R | R nombre e identificador para una venta | — | Paciente: Pública; demás: Privada | Doctor limitado a pacientes de sus citas dentro de la ventana clínica | RN-10/RN-15; PRN-06/PRN-11 (P-02/P-04) |
| Pacientes | Actualizar datos personales del paciente | U propio | — | U | — | — | Paciente: Pública; recepción: Privada | Campos por acordar; se propone que los campos de identidad sean de solo lectura tras el registro | P-09 |
| Personal | Consultar datos de empleados y doctores | — | R propio | R | — | R | Privada | El doctor lee sus propios campos sensibles sin editarlos (D-24); los campos sensibles de otros empleados son visibles solo para recepción y administración | RN-15; D-24 |
| Personal | Actualizar datos sensibles del doctor (número de empleado, cédula, CURP, nombre, especialidad) | — | — | U | — | U | Privada | Una especialidad activa por doctor; un cambio de especialidad conserva el identificador institucional y se audita (RN-43/RN-44) | RN-12/RN-13; D-27; responsable P-02 |
| Personal | Actualizar datos de contacto propios | — | U propio | U propio | U propio | U propio | Privada; alcance no clínico del doctor pendiente P-10 | Solo campos no sensibles | RN-12 (solo los campos sensibles están restringidos); P-02 |
| Catálogos | Consultar especialidades, costos, consultorios, servicios y medicamentos | R datos para agendar | R | R | R servicios, medicamentos, precios | R | Paciente: Pública; demás: Privada | El paciente ve lo necesario para agendar | S1 pp. 2/4; RF-04/RF-13 |
| Catálogos | Editar especialidades, costos, consultorios, servicios y medicamentos | — | — | — | — | C/U/D | Privada | Filas de catálogo; los cambios no deben invalidar citas futuras (PRN-05) | Propuesto; P-02. La interfaz de ejemplo de recepción de la fuente contiene especialidades, consultorios, servicios y farmacia (S1 pp. 3–4); asignar su edición al administrador se aparta de ese ejemplo y lo decide el equipo |
| Catálogos | Mantener el catálogo de servicios: nombres, descripciones, activación, precios, disponibilidad en línea, relaciones con especialidades, banderas de programación y de pago previo, y el precio fijo de `Servicio personalizado` | — | R especialidad propia y generales | — | R | C/U/D | Privada | Un registro por servicio; alcance general y de especialidad; los doctores nunca lo modifican | D-26; RN-37/RN-38; P-02/P-23 |
| Catálogos | Gestionar jornadas e indisponibilidad de doctores | — | R propio | C/U | — | C/U | Privada | Bloques semanales, consultorio, fechas de vigencia | RN-13; PRN-07 (P-02/P-03) |
| Catálogos | Registrar entradas y ajustes de existencias | — | — | — | — | C | Privada | Movimientos con motivo en la unidad vendible explícita del medicamento (D-24); las ventas descuentan existencias solo mediante una venta | Propuesto; D-24; PRN-03 (P-08). La fuente coloca el inventario de farmacia en la interfaz de recepción (S1 p. 4); el administrador como responsable está pendiente de P-02 |
| Citas | Agendar una cita | C propio | — | C en nombre de | — | — | Paciente: Pública; recepción: Privada | Cualquier paciente para recepción, incluidos menores | S1 pp. 1–2; RN-01/RN-02/RN-03/RN-04; PRN-02/PRN-07/PRN-13 |
| Citas | Consultar citas | R propio | R agenda propia | R todas | — | — | Paciente: Pública; agenda del doctor pendiente P-10; recepción: Privada | El acceso del administrador a la agenda está abierto en P-02 | S1 pp. 2–4; RF-08 |
| Citas | Cancelar una cita bajo la política del paciente | U propio | — | U en nombre de | — | — | Paciente: Pública; recepción: Privada | Antes del inicio congelado | RN-07; PRN-10 (P-06) |
| Citas | Solicitar cancelación como doctor | — | C propio | — | — | — | Privada; pendiente P-10 para funciones no clínicas | Citas propias | RN-08 |
| Citas | Aprobar o rechazar la solicitud de cancelación de un doctor | — | — | A | — | — | Privada | Cualquier solicitud pendiente | RN-08 |
| Citas | Registrar no acudió | — | — | U | — | — | Privada | Citas pagadas después de su fin programado | S1 estado 7; PRN-10 (P-06) |
| Citas | Marcar una cita como atendida al cerrar la consulta | — | U asignado | — | — | — | Privada | Consultas propias | S1 estado 6; PRN-10 |
| Pagos en línea | Emitir la línea de captura con el comprobante | R propio | — | R | — | — | Sistema al agendar; vista del paciente Pública | Referencia, monto, plazo | D-04; RN-06; RF-06 (P-01) |
| Pagos en línea | Verificar un pago de consulta | — | — | — | — | — | Proveedor | Solo evidencia verificada; ningún rol confirma manualmente | D-04; RN-22; PRN-04/PRN-09 (P-01/P-05) |
| Pagos en línea | Consultar estado de pago y reembolso | R propio | — | R | — | — | Paciente: Pública; recepción: Privada | Estado y referencias de evidencia, sin datos de tarjeta | RN-22; RF-10 |
| Pagos en línea | Consultar la línea de captura y el estado de pago/reembolso de la cita de un menor como adulto responsable verificado | Adulto responsable: R, limitado y con vencimiento | — | R | — | — | Pública, acceso con límite de tiempo | Solo una cita; sin datos clínicos; el acceso vence en un máximo de 24 horas y se reemite tras verificar el contacto; la línea de captura no es una credencial | D-24, aplica solo si se adopta PRN-12 (P-09) |
| Pagos en línea | Ejecutar un reembolso de consulta | — | — | — | — | — | Sistema mediante el mecanismo en línea | Derecho calculado por la cancelación; ejecución fuera de todos los roles | D-04; RN-22 (P-07) |
| Pagos en línea | Vencer citas no pagadas | — | — | — | — | — | Sistema | Estado 1 con plazo vencido | RN-06; PRN-09 (P-05) |
| Clínico | Consultar el historial médico | — | R vinculados | — | — | — | Privada | Desde 24 horas antes de una cita pagada hasta lo que ocurra primero: cierre, cancelación/no acudió o 24 horas después del inicio programado (D-24); acceso del paciente abierto | RN-14; D-24; PRN-06/PRN-11 (P-04/P-12) |
| Clínico | Registrar la consulta en progreso (diagnóstico, tratamiento, observaciones, peso, estatura, entradas para la receta), con autoguardado | — | C/U propio | — | — | — | Privada | Consulta propia abierta después de verificar la identidad, desde el inicio programado hasta el mismo límite superior (D-24); guardados con revisión verificada (D-30) | S1 p. 3; RF-11; D-24; D-30; RN-45; PRN-11 |
| Clínico | Solicitar o registrar servicios adicionales durante la consulta (orden de servicios) | — | C/U propio | — | — | — | Privada | Consulta propia abierta; catálogo general y catálogo de la especialidad del doctor; pago antes o después del servicio; `Servicio personalizado` con descripción y motivo; correcciones solo mientras está abierta | D-25; D-26; RN-29/RN-32/RN-37; PRN-16 |
| Clínico | Realizar un servicio y marcarlo como realizado, con inicio, término, ubicación y resultado | — | U propio | — | — | — | Privada | Servicios que el doctor realiza personalmente; otros ejecutores están abiertos en P-21 (referencia genérica de empleado propuesta, PRN-17); las correcciones posteriores a la realización se agregan con actor, motivo y hora | D-26; RN-39; P-21 |
| Clínico | Consultar las solicitudes de servicio y el historial de realización de un paciente | R propio | R vinculados | R folio, estado, programación | — | R | Paciente: Pública; demás: Privada | Recepción y administración no ven la indicación clínica; el paciente ve sus propios servicios y estado de pago | D-26; RN-14/RN-39 |
| Clínico | Agregar una corrección clínica después del cierre | — | C propio | — | — | — | Privada | Adenda razonada y vinculada al registro propio del doctor; texto original conservado; no otorga acceso más amplio al expediente del paciente (D-24) | D-24; PRN-14 (P-12) |
| Clínico | Corregir alergias y padecimientos previos | — | C/U vinculados | — | — | — | Privada | Las versiones vinculadas conservan valores originales, autor, hora y motivo; solo desactivación lógica; recepción no puede leer estas revisiones (D-24) | D-24; PRN-14 (P-12) |
| Clínico | Emitir la receta definitiva al cerrar explícitamente la consulta | — | I propio | — | — | — | Privada | Consultas propias; solo mediante el cierre atómico, nunca por autoguardado; inmutable una vez emitida | S1 p. 3; RF-12; RN-14; D-30; RN-45 |
| Clínico | Reintentar el envío por correo de una receta definitiva | — | U propio | — | — | — | Privada | Entrega fallida propia; se reutiliza el destinatario congelado y no se crea otra receta ni otro registro de entrega | D-31; RN-46 (P-25) |
| Clínico | Consultar o imprimir una receta | — | R/P propio | — | — | — | Privada | Recepción ve solo la referencia opaca en la bitácora de historial; la impresión sigue disponible sea cual sea el estado del envío por correo (D-31); acceso del paciente desde el portal abierto | RN-14; RN-46 (P-04) |
| Ventas | Registrar una venta de medicamentos o servicios, cobrar y emitir el ticket | — | — | — | C/I | — | Privada | Paciente registrado o cliente ocasional con nombre; cantidades en la unidad vendible (D-24) | RN-16/RN-22; D-24; PRN-03 |
| Ventas | Consultar órdenes de pago pendientes en el hospital | R propio | — | R folio y estado | R solo datos de venta | R | Paciente: Pública; demás: Privada | Folio, nombre e identificador del paciente, artículos (nombre, presentación y unidad del medicamento; nombre del servicio), cantidades, precios, total, estado; líneas obligatorias y opcionales distinguidas; sin diagnóstico, hallazgos, indicaciones de dosis ni historial médico (RN-31) | D-25; D-26; RN-30/RN-31; acceso del administrador propuesto P-02 |
| Ventas | Cobrar una orden de pago pendiente y emitir el ticket | — | — | — | C/I | — | Privada | Se cobra toda línea obligatoria (servicio realizado); las líneas opcionales de medicamentos pueden retirarse a petición del paciente sin tocar la receta (RN-34); los servicios prepagados y el costo de la consulta nunca se cobran (RN-22/RN-33) | D-26; RN-30/RN-32/RN-34 |
| Ventas | Cancelar o vencer una orden de pago pendiente | — | — | U con motivo | — | — | Privada; vencimiento por Sistema | Solo órdenes sin líneas de servicios realizados; una orden con un servicio realizado se vuelve una incidencia de impago tras la realización (RN-32); el resto sigue en P-19 | PRN-16 (P-19); RN-32 |
| Ventas | Vender un servicio adicional a un paciente registrado o a un cliente ocasional con nombre, sin consulta | — | — | — | C/I | — | Privada | Cualquier servicio del catálogo; la venta crea la solicitud de servicio para su realización; se verifica una receta válida antes de la realización cuando el servicio administra o suministra un medicamento de receta; el cajero no registra datos clínicos | D-26; RN-16/RN-36; P-08 |
| Ventas | Registrar y revisar una incidencia de pago de servicio (servicio realizado sin pagar) | — | — | — | C | R/A | Privada; registrada por el Sistema al fin de la visita | Servicio, paciente, precio, quien realizó, marcas de tiempo, motivo, estado de pago; liquidación mediante una venta posterior; sin condonación silenciosa | D-26; RN-32 |
| Pagos en línea | Agregar servicios a la reserva de una consulta y pagarlos en la misma línea de captura | C propio | — | C en nombre de | — | — | Paciente: Pública; recepción: Privada | Solo servicios reservables en línea; costo más servicios bajo el plazo de ocho horas; marca de prepagado al verificar | D-26; RN-06/RN-33/RN-35 |
| Pagos en línea | Reservar solo servicios y pagar por línea de captura | C propio | — | C en nombre de | — | — | Paciente: Pública; recepción: Privada | Recorrido separado, nunca una consulta; reglas de plazo, cancelación, devolución y programación abiertas en P-22/P-24 | D-26; RN-35; [SPEC-003](../specs/003-service-only-booking.md) |
| Ventas | Consultar ventas y tickets | — | — | — | R | R | Privada | Acceso del administrador propuesto | S1 p. 4; P-02 |
| Ventas | Corregir una venta en borrador antes del cobro | — | — | — | U borrador propio | — | Privada | Solo borradores; una venta finalizada nunca se edita en silencio (D-24) | D-24 |
| Ventas | Registrar una incidencia sobre una venta finalizada y revisarla | — | — | — | C | R/A | Privada | Incidencia con motivo para revisión del administrador; sin cambio de dinero ni existencias; el flujo de reversión financiera sigue en P-07 y no se simula con un ajuste de existencias (D-24) | D-24; P-07 |
| Bitácoras | Insertar entradas de bitácora | — | — | — | — | — | Sistema | Las entradas las escriben las propias operaciones | RN-17 |
| Bitácoras | Consultar la bitácora de estados de cita | — | — | R | — | R | Privada | Bitácora completa | S1 p. 4; asignación de lectores P-12 |
| Bitácoras | Consultar la bitácora de historial doctor–paciente | — | — | R | — | R | Privada | Recepción ve solo metadatos; la referencia de la receta es opaca | S1 pp. 4–5; RN-14 (P-12) |
| Bitácoras | Actualizar o borrar entradas de bitácora | — | — | — | — | — | — | Prohibido para todos los roles, incluidos administradores | RN-17 |

Cajeros y administradores no reciben contenido clínico por el solo hecho de tener esos roles (PRN-06). Recepción nunca cobra ni reembolsa pagos de consultas (RN-22); gestionar cuentas de cajero (D-28) no cambia ninguna fila de ventas, pagos ni datos clínicos de esta matriz. Una conexión VPN no otorga permisos por sí misma (RN-21).

## Propuestas adicionales por validar

| ID | Propuesta | Motivo / pendiente |
| --- | --- | --- |
| PRN-01 | Impedir traslapes de consultorio aunque sean doctores diferentes | Consistencia de agenda; P-11 |
| PRN-02 | Revalidar disponibilidad al confirmar y asegurar reserva atómica | Evitar que dos solicitudes simultáneas ocupen el mismo espacio |
| PRN-03 | Impedir ventas con existencias insuficientes y actualizar inventario con la venta | Consistencia de farmacia; P-08 |
| PRN-04 | Impedir confirmar dos veces un mismo pago o ejecutar dos veces la misma devolución | Consistencia de pagos/reembolsos de consultas en línea y ventas separadas de medicamentos/servicios; P-01/P-07 |
| PRN-05 | Conservar el costo y la política aplicados a una cita aunque cambien los catálogos | Historial consistente; por validar |
| PRN-06 | Administrador y cajero sin contenido clínico por defecto; doctor con acceso a pacientes relacionados con su atención | Matriz de permisos pendiente P-02/P-04/P-12 |
| PRN-07 | Las citas ocupan espacios de 30 minutos en una rejilla `:00`/`:30` común a todo el hospital; los intervalos incluyen el inicio, excluyen el fin y no cruzan la medianoche. Las jornadas son bloques semanales con día, inicio/fin, consultorio y fechas de vigencia; los descansos son bloques separados; la indisponibilidad es un intervalo con fechas | Da a RN-02/RN-04 una duración y una asignación de consultorio verificables; P-03/P-11 |
| PRN-08 | "Pendiente" en RN-03 significa estados 1 y 2, evaluados después de resolver el vencimiento | Definición de pendiente; P-04; misma lectura alcanzada de forma independiente en la revisión del compañero del 2026-10-17 |
| PRN-09 | El plazo de pago es el `created_at` del agendamiento más ocho horas; solo la evidencia verificada en servidor marca una cita como pagada; un pago posterior al vencimiento nunca la reactiva y se registra para conciliación en línea | Límite de RN-06. Adoptada en parte por D-24: plazo inclusivo, vencimiento estricto después, hora de pago del proveedor guardada por separado, notificaciones verificadas tarde a conciliación. La verificación de marcas de tiempo específicas del proveedor sigue en P-05; la ejecución de la conciliación en P-07 |
| PRN-10 | Las transiciones de estado siguen la tabla de guardas anterior: las cancelaciones se confirman antes del inicio congelado, atendida requiere una consulta cerrada después del inicio, no acudió lo registra recepción en el fin programado o después, y una solicitud rechazada deja la cita sin cambios | Actores y guardas de RN-09; P-06. D-24 agrega las partes decididas: sin atendida ni no acudió automáticos, lista de seguimiento de recepción al fin programado y cancelación excepcional por doctor después del inicio |
| PRN-11 | El doctor asignado lee el historial médico desde 24 horas antes de una cita pagada hasta el cierre de la consulta, escribe solo después del inicio de la cita y después lee únicamente su propia consulta y recetas; las citas no pagadas, canceladas o con no acudió no otorgan acceso clínico | Alcance de "pacientes relacionados con su atención" en PRN-06. Adoptada por D-24 con un límite superior de 24 horas después del inicio programado y acceso de solo lectura a los documentos propios del doctor después; el acceso del paciente sigue en P-04 |
| PRN-12 | El autorregistro en línea es para adultos; recepción registra a los menores con nombre, parentesco y teléfono del adulto responsable, y realiza su agendamiento y cancelación | Acota el autorregistro general de la fuente; sigue siendo propuesta (P-09; IQ-02). Si se adopta, D-24 exige acceso financiero limitado y con vencimiento para el adulto responsable verificado |
| PRN-13 | Un paciente no puede tener dos citas activas (estados 1 o 2) con el mismo instante de inicio, aunque sean doctores distintos | Más allá de RN-03; evita asistencias simultáneas imposibles; P-03 |
| PRN-14 | Las alergias y los padecimientos previos son registros hijos con autor, marca de tiempo, estado inactivo y motivo de corrección, nunca se borran; las correcciones de consulta después del cierre son adendas vinculadas; una receta emitida es inmutable y una corrección hace referencia a la receta sustituida | Integridad del historial clínico. Las versiones vinculadas con valores originales y las correcciones razonadas están adoptadas por D-24; la inmutabilidad y sustitución de recetas siguen siendo propuestas (P-12) |
| PRN-15 | Sustituida el 2026-10-18: el catálogo candidato se convirtió en el catálogo académico aprobado adoptado por D-26 (sección de abajo). Se conserva por trazabilidad; ya no se cita como propuesta | D-26 resolvió P-20 |
| PRN-16 | Ciclo de vida de las órdenes, propuesta restante tras D-26: una orden en el hospital pendiente cuyas líneas están todas sin realizar y sin pagar permanece pendiente 30 días, puede cancelarla recepción con motivo y después vence; el límite de la misma visita es el fin del día calendario. Decidido por D-26 y ya no propuestas: los servicios realizados son cargos obligatorios, los precios se congelan al emitir, las líneas de medicamentos son opcionales | Parte restante de P-19 |
| PRN-17 | Quien realiza un servicio se registra como el doctor que lo realizó o, cuando lo realiza otro tipo de empleado, como una referencia genérica a `employee`; esa referencia, si esos empleados necesitan cuenta en la aplicación y quién puede marcar un servicio como realizado quedan etiquetados como propuestos hasta que se decida P-21 | P-21; los cinco roles no se amplían |
| PRN-18 | Los servicios que requieren programación usan fecha y hora en la misma retícula de 30 minutos que las citas y un consultorio opcional; el equipo y las duraciones aún no se modelan | P-24; PRN-07 |

Estas propuestas pueden considerarse en los bocetos, con etiquetas de pendiente. No están aprobadas como reglas de negocio del equipo.

### Catálogo académico de servicios (D-26)

Catálogo ficticio inicial adoptado por el propietario del proyecto el 2026-10-17 (resuelve P-20). El administrador lo mantiene (RN-38): nombres y descripciones, activación, precios, disponibilidad en línea, relaciones con especialidades, si requiere programación y si el pago precede a la realización. Un servicio general ofrecido también a una especialidad es un solo registro: `scope` general más, cuando sea útil, una relación con la especialidad; nunca una fila duplicada. Los precios son valores de prueba y el precio de `Servicio personalizado` está abierto (P-23).

Servicios generales, disponibles para toda especialidad y para clientes ocasionales (RN-36): inyección, vacunación, curación de heridas, análisis de sangre y el servicio simple personalizado mostrado como `Servicio personalizado` (RN-37; nunca seleccionable en línea).

| Especialidad | Servicios (tres por especialidad) |
| --- | --- |
| Cardiología | Electrocardiograma; ecocardiograma; monitoreo Holter |
| Dermatología | Dermatoscopia; crioterapia; biopsia de piel |
| Ginecología | Toma de muestra de Papanicolaou; colposcopia; ultrasonido pélvico |
| Medicina general | Inyección; vacunación; curación de heridas (los registros generales, relacionados) |
| Nefrología | Pruebas de función renal; examen general de orina; recolección de orina de veinticuatro horas |
| Nutrición | Valoración antropométrica; análisis de composición corporal; calorimetría indirecta |
| Oftalmología | Valoración de agudeza visual y refracción; tonometría; fotografía de fondo de ojo |
| Oncología | Panel de marcadores tumorales; toma de muestra para biopsia; cuidado especializado de catéter |
| Ortopedia | Radiografía; colocación o retiro de férula; colocación o retiro de yeso |
| Pediatría | Nebulización; toma de muestra pediátrica; vacunación (el registro general, relacionado) |

Momento del pago por defecto: los servicios que pueden completarse en el consultorio (inyección, vacunación, curación de heridas, nebulización, crioterapia, férula o yeso, `Servicio personalizado`) pueden realizarse antes del pago y cobrarse en caja durante la visita; los estudios y procedimientos que necesitan otra sala, equipo o una fecha posterior (radiografía, pruebas de laboratorio, monitoreo Holter, ecocardiograma, colposcopia, biopsias, calorimetría, fotografía de fondo de ojo) se pagan antes del servicio. El administrador fija la bandera por servicio (RN-38); qué servicios requieren programación y con qué recursos es P-24.
