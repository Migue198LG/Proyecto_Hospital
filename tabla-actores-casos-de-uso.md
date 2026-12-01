# Actores y casos de uso — Sistema de gestión hospitalaria

Fuentes: diagrama de contexto y DFD niveles 0, 1 y 2, ER lógico (DR) y DER (Chen). Cada módulo corresponde a un proceso del DFD nivel 0. Los diagramas están en `casos-de-uso.drawio` (una página por módulo).

## 1. Actores

| Actor | Tipo | Descripción | Módulos en que participa |
|---|---|---|---|
| **Paciente** | Humano | Persona con cuenta. Actúa por sí mismo o por un menor vinculado (tutor, D-34). | 1.0, 3.0, 4.0, 5.0, 6.0, 8.0, 9.0 |
| **Doctor** | Humano | Empleado con cuenta; atiende consultas, emite recetas y solicita servicios. | 1.0, 4.0, 5.0, 8.0 |
| **Recepcionista** | Humano | Empleado con cuenta; registra personas, reserva a nombre de otros, registra llegadas y desenlaces. | 1.0, 2.0, 3.0, 4.0, 7.0, 9.0 |
| **Cajero** | Humano | Empleado con cuenta; cobra órdenes de pago y vende medicamentos y servicios. | 1.0, 6.0 |
| **Administrador** | Humano | Gestiona cuentas de recepcionista, catálogos, inventario, auditoría y decide anulaciones y reembolsos. | 1.0, 2.0, 4.0, 6.0, 7.0 |
| **Técnico** | Humano (sin cuenta) | Personal que realiza servicios; no tiene cuenta, lo registra recepción (D-33). | 8.0 |
| **Cliente sin cuenta** | Humano (sin cuenta) | Persona que compra en caja o recibe un servicio sin registrarse (D-45). | 6.0 |
| **Servicio de pago en línea** | Sistema externo | Pasarela simulada (D-38): recibe líneas de captura y reembolsos, envía notificaciones de pago. | 3.0, 4.0 |
| **Servicio de correo** | Sistema externo | Entrega la receta en PDF; reintenta a 0 min, +5 min y +1 h (D-40). Proveedor pendiente (P-25). | 5.0 |
| **Temporizador** | Sistema interno | Tarea programada del sistema que vence citas y reservas sin pago. | 3.0 |

## 2. Casos de uso

### 1.0 Gestionar acceso y cuentas

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-01 | **Iniciar sesión** | Paciente, Doctor, Recepcionista, Cajero, Administrador | — | Autenticación por correo o identificador institucional; el acceso depende del rol. | ER lógico panel 2: `role`, `user_account` |
| CU-02 | **Registrar paciente, doctor, técnico, cajero o recepcionista** | Recepcionista | — | Alta de personas y de sus cuentas; el identificador institucional lleva el prefijo del rol. | D-28, D-35; `employee`, `patient` |
| CU-03 | **Registrar tutor y vincular menor** _(«extend» de CU-02)_ | Recepcionista | — | Registra al tutor y lo vincula con un paciente menor; avisa al llegar a la mayoría de edad. | D-34, D-45; `guardian`, `patient_guardian` |
| CU-04 | **Registrar cliente sin cuenta** | Recepcionista | — | Datos mínimos de quien se atiende en persona, con tutor acompañante si es menor, sin crear cuenta. | D-45; `walk_in_customer` |
| CU-05 | **Dar de baja o reactivar cuentas** | Recepcionista, Administrador | — | Recepción gestiona pacientes, doctores, cajeros y técnicos; el administrador gestiona recepcionistas. | D-35, D-47 |
| CU-06 | **Actualizar mis datos de salud** | Paciente | — | Alergias, estatura y peso reportados por el propio paciente, separados de las entradas clínicas. | D-46; `self_reported_health_entry` |

### 2.0 Mantener catálogos y horarios

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-07 | **Administrar catálogos e indicadores de servicio** | Administrador | — | Especialidades, consultorios, servicios, medicamentos, turnos y banderas de cada servicio. | `specialty`, `service`, `medication`, `hospital_shift` |
| CU-08 | **Registrar entradas de inventario** | Administrador | — | Aumenta las existencias de medicamentos mediante movimientos de inventario. | `stock_movement` |
| CU-09 | **Definir bloques de horario y ausencias del doctor** | Recepcionista | — | Horario semanal por consultorio y ausencias; no deben traslaparse con citas existentes. | `schedule_block`, `doctor_unavailability` |
| CU-10 | **Habilitar técnicos para servicios** | Recepcionista | — | Define qué servicios puede realizar cada técnico. | P-21; `technician_qualification` |

### 3.0 Agendar citas y servicios, verificar prepago

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-11 | **Consultar horarios disponibles** | Paciente, Recepcionista | — | Muestra espacios de 2 h dentro de los turnos matutino y vespertino (rejilla de 30 min). | D-32; DFD 3.1 |
| CU-12 | **Agendar cita** | Paciente, Recepcionista | Servicio de pago en línea | Reserva el horario, congela datos y precio, fija el plazo de pago de 8 h y emite la línea de captura. | RN-01, RN-02, RN-03; DFD 3.2, 3.3 |
| CU-13 | **Validar reglas de reserva** _(«include» de CU-12)_ | — (interno) | — | Ventana de 48 h a 3 meses, turno y disponibilidad del doctor, restricciones del paciente y bloqueo del horario. | RN-01, RN-02, RN-03, RN-04, RN-47; DFD 3.2.1–3.2.4 |
| CU-14 | **Emitir comprobante y línea de captura** _(«include» de CU-12; «include» de CU-16)_ | — (interno) | — | Genera el comprobante de cita y la línea de captura (cuota más servicios). | D-38; DFD 3.3 |
| CU-15 | **Verificar pago en línea** | — (interno) | Servicio de pago en línea | Recibe la notificación del proveedor, deduplica y pasa la cita a pagada si llega en o antes del plazo. | D-24; DFD 3.4 |
| CU-16 | **Reservar solo servicios** | Paciente, Recepcionista | — | Reserva de servicios sin consulta, de 24 h a 3 meses de anticipación; recepción puede reservar el mismo día en turnos diurnos. | D-32, D-37, D-44; DFD 3.7 |
| CU-17 | **Reservar cita de seguimiento o reposición sin costo** | Recepcionista | — | Cita vinculada a la original por consulta incompleta (D-42) o inasistencia (D-43); sin línea de captura. | D-42, D-43, P-34; DFD 3.8 |
| CU-18 | **Apartar pago tardío, duplicado o sin coincidencia** _(«extend» de CU-15)_ | — (interno) | — | Aparta el evento para conciliación y, si ya se cobró, genera un reembolso en línea. | DFD 3.6 |
| CU-19 | **Vencer citas y reservas sin pago** | — (interno) | Temporizador | Al pasar el plazo, la cita queda vencida, se libera el horario y se cancelan sus servicios. | D-24, D-37; DFD 3.5 |

### 4.0 Gestionar cancelaciones, desenlaces y reembolsos

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-20 | **Cancelar cita o servicio** | Paciente, Recepcionista | — | Cancela y, según las horas de anticipación, define el reembolso (100 %, 50 % o 0 %). No existe reagendar. | D-36, D-37; `cancellation_policy` |
| CU-21 | **Calcular reembolso según la política** _(«include» de CU-20)_ | — (interno) | — | Aplica la política congelada al reservar. | `cancellation_policy` |
| CU-22 | **Procesar reembolso en línea** _(«extend» de CU-20)_ | — (interno) | Servicio de pago en línea | Envía la solicitud al proveedor y registra el resultado. | D-38; `refund_request` |
| CU-23 | **Solicitar cancelación de una cita** | Doctor | — | El doctor pide cancelar con motivo; la decisión es de recepción. | `cancellation_request` |
| CU-24 | **Aprobar o rechazar solicitud de cancelación** | Recepcionista | — | Resuelve la solicitud del doctor. | DFD 4.0 |
| CU-25 | **Registrar inasistencia a consulta** | Recepcionista | — | Tras la tolerancia de 15 min sin registro de llegada; habilita cita de reposición sin costo. | D-43 |
| CU-26 | **Registrar caso de consulta incompleta** | Recepcionista | — | Abre el caso de seguimiento cuando la consulta no pudo completarse. | D-42, P-28; `consultation_follow_up_case` |
| CU-27 | **Elegir seguimiento o reembolso** | Paciente | — | El paciente o su tutor elige cita de seguimiento o reembolso. | D-36, D-42 |
| CU-28 | **Decidir reembolso por consulta incompleta** | Administrador | — | Aprueba o rechaza con motivo, sin ver contenido clínico. | D-36, D-42 |

### 5.0 Atender consultas y emitir recetas

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-29 | **Consultar mi agenda y el expediente** | Doctor | — | Ve su agenda y los datos clínicos dentro de la ventana de acceso de la cita. | D-43; `medical_record` |
| CU-30 | **Atender consulta con autoguardado** | Doctor | — | Registra hallazgos, diagnóstico y tratamiento; guarda en automático y cierra la consulta. | `consultation` |
| CU-31 | **Registrar adenda o corrección clínica** | Doctor | — | Corrige después del cierre sin alterar el registro original. | `consultation_addendum` |
| CU-32 | **Emitir receta** | Doctor | — | Genera la receta definitiva con datos congelados a partir de las entradas de la consulta. | D-27, D-30; `prescription` |
| CU-33 | **Enviar receta por correo** _(«include» de CU-32)_ | — (interno) | Servicio de correo | Envía el PDF con clave de idempotencia y reintentos automáticos. | D-40, P-25; `prescription_email_delivery` |
| CU-34 | **Solicitar servicios desde la consulta** | Doctor | — | Genera la orden de servicio con indicación clínica. | `service_order`, `service_request` |
| CU-35 | **Consultar estado de envío de la receta** | Paciente | — | Muestra si la receta fue enviada o está en reintento. | D-40 |

### 6.0 Vender medicamentos y servicios (caja)

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-36 | **Consultar órdenes de pago pendientes** | Cajero | — | Muestra solo datos de venta; ningún contenido clínico llega al cajero. | RN-31, D-25 |
| CU-37 | **Registrar venta y cobrar** | Cajero | Paciente, Cliente sin cuenta | Cobra la orden de pago o los artículos solicitados y finaliza la venta con su recibo. | D-32, D-44, RN-33; `sale`, `sale_line` |
| CU-38 | **Verificar receta del medicamento** _(«include» de CU-37)_ | — (interno) | — | Según la clase de dispensación (fracciones I–IV, antibióticos) el cajero verifica la receta. | D-38, D-49 |
| CU-39 | **Descontar existencias** _(«include» de CU-37)_ | — (interno) | — | Genera el movimiento de inventario por cada línea vendida. | `stock_movement` |
| CU-40 | **Reportar incidencia de venta** | Cajero | — | Registra el problema para revisión del administrador. | `sale_incident` |
| CU-41 | **Solicitar anulación de venta** | Cajero | — | Pide anular una venta con motivo y evidencia. | D-38; `sale_void_request` |
| CU-42 | **Revisar incidencias y decidir anulación** | Administrador | — | Dictamina las incidencias y aprueba o rechaza las anulaciones. | D-24, D-38 |

### 7.0 Registrar y consultar bitácoras y registros

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-43 | **Consultar bitácoras de auditoría** | Administrador | — | Cambios de estado de citas, historial de consultas y eventos de cuenta. | `appointment_status_log`, `account_event_log` |
| CU-44 | **Consultar registros del hospital** | Administrador | — | Solo lectura, salvo las consultas en progreso. | D-35 |
| CU-45 | **Consultar entradas de bitácora (solo metadatos)** | Recepcionista | — | Recepción ve únicamente metadatos, sin contenido clínico. | D-47 |
| CU-46 | **Revisar cola de incidencias de servicios** | Administrador | — | Incidencias de servicios no pagados y revisiones de servicio personalizado. | `service_payment_incident` |

### 8.0 Realizar servicios y registrar resultados

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-47 | **Ver servicios asignados** | Técnico | — | Lista de servicios por realizar. | D-33 |
| CU-48 | **Realizar servicio y registrar resultado** | Técnico, Doctor | — | Registra inicio, fin, resultado y evidencia; el historial es de solo inserción. | P-21; `service_request_log` |
| CU-49 | **Generar resultado simulado (PDF y gráfica)** _(«include» de CU-48)_ | — (interno) | — | Se genera al inicio programado con registro de llegada o al término de la reserva del mismo día. | D-48, P-30; `service_result` |
| CU-50 | **Consultar estado y resultados del servicio** | Paciente | — | El paciente ve el estado y sus resultados. | D-26, D-33 |

### 9.0 Registrar llegada y asignar técnicos

| ID | Caso de uso | Actor principal | Actor secundario | Descripción | Reglas / referencias |
|---|---|---|---|---|---|
| CU-51 | **Registrar llegada del paciente** | Recepcionista | Paciente | Consulta: de 15 min antes a 15 min después del inicio; el tutor debe estar presente si es menor. | D-43, P-33; `check_in` |
| CU-52 | **Registrar tutor acompañante** _(«extend» de CU-51)_ | — (interno) | — | Se anota al tutor presente cuando el paciente es menor. | `check_in.guardian_id` |
| CU-53 | **Asignar técnico a un servicio** | Recepcionista | — | Elige entre los técnicos habilitados y disponibles; guarda quién y cuándo asignó. | D-33 |

## 3. Resumen

- 10 actores (7 humanos, 3 sistemas).
- 53 casos de uso en 9 módulos.
- Referencias: `D-xx` decisiones de diseño, `P-xx` pendientes abiertos, `RN-xx`/`PRN-xx` reglas de negocio (propuestas las PRN).
