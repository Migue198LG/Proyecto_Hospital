# Modelo de datos y diccionario de datos

Estado: borrador v0.2, 2026-10-17. Fuente canónica del diccionario de datos (el libro de Excel se genera a partir de la sección "Diccionario de datos" con `../scripts/data_dictionary_xlsx.py`), del modelo lógico entidad-relación y de las notas de normalización. Las entidades provienen de S1 (`06-source-requirements.md`); las formas marcadas "(propuesto)" provienen de `../plans/2026-10-16-project-plan.md` a través de PRN-07–PRN-14 y no están aprobadas; las cláusulas marcadas "(D-24)" siguen las correcciones de revisión registradas en `00-context.md`; las tablas y cláusulas marcadas "(D-25)" siguen el flujo de consulta decidido el 2026-10-17 (orden de servicios y orden de pago pendiente). Nada de lo descrito aquí está implementado; el esquema SQL se derivará de este documento en un hito posterior.

## 1. Estado y convenciones

- Nombres: `snake_case` en inglés; nombres de tabla en singular; llave sustituta `<table>_id`; `created_at` para el instante de inserción; columnas de actor `actor_account_id` (nulable) con `actor_kind`, cuyos valores incluyen `system` para procesos e integraciones (propuesto).
- Tipos: los instantes son `datetime2(3)` en UTC con `SYSUTCDATETIME()` como reloj; las fechas de calendario son `date`; las horas locales recurrentes son `time(0)`; el dinero es `decimal(12,2)` en MXN; el texto libre es `nvarchar`; los códigos son `varchar` (propuesto).
- Catálogos fijos: los siete estados de cita conservan la numeración de la fuente (RN-09); los cinco roles siguen D-01.
- Dinero: los derechos de devolución se redondean a dos decimales con empates alejándose de cero; cada medicamento tiene una unidad vendible explícita compartida por existencias y ventas (D-24).
- Hora del pago: la hora de pago verificada por el proveedor y las horas de recepción y verificación del sistema son columnas separadas; la verificación del plazo es inclusiva (D-24).
- Congelación: una cita guarda la especialidad, el consultorio, el precio, la política, el inicio y el fin que aplicaban al agendarla (PRN-05); una receta emitida guarda los datos del doctor y del paciente tal como se imprimieron (PRN-14).
- Formato del diccionario: un encabezado `### table_name` por tabla, un párrafo con su propósito y después una tabla con exactamente las columnas Columna, Tipo, Nulo, Predeterminado, Clave, Restricciones y Descripción. `Nulo` es `sí` o `no`; `Clave` es `PK`, `FK → tabla.columna` o vacío. El exportador rechaza cualquier desviación.

## 2. Inventario de entidades

Leyenda de la base: S1 = entidad exigida por la fuente; S1\* = entidad de la fuente cuya forma sigue una propuesta; P = tabla que existe solo por una propuesta. El conteo es de 38 tablas; es un punto de partida, no un compromiso.

| Grupo | Tabla | Propósito | Base |
| --- | --- | --- | --- |
| Acceso | `role` | Cinco roles fijos | D-01; exención de conteo de filas (IQ-06) |
| Acceso | `user_account` | Identidad de inicio de sesión con un rol; opcional para pacientes | Módulo de login de S1; un rol por cuenta propuesto (P-02) |
| Personas | `employee` | Número de empleado, fecha de ingreso, nombre estructurado, CURP, contacto, bandera de activo | S1 |
| Personas | `doctor` | Extensión uno a uno de employee: cédula profesional, especialidad actual | S1; RN-12/RN-13 |
| Personas | `patient` | Nombre estructurado, fecha de nacimiento, sexo, CURP, datos de contacto, cuenta opcional, adulto responsable para menores | S1\*; PRN-12 (P-09) |
| Catálogo | `specialty` | Nombre, precio de consulta vigente, bandera de activo | S1; RN-18/RN-19 |
| Catálogo | `consultation_room` | Código y nombre del consultorio | S1 |
| Catálogo | `service` | Servicios adicionales con precio y alcance (general o de especialidad) | S1; RN-18; alcance D-25 |
| Catálogo | `specialty_service` | Enlace candidato entre una especialidad y los servicios que sus doctores pueden indicar en una consulta | P; D-25; PRN-15 (P-20) |
| Catálogo | `medication` | Nombre, presentación, unidad vendible explícita, precio unitario, saldo de existencias en caché | S1\*; unidad vendible D-24; saldo de existencias propuesto (P-08) |
| Agenda | `schedule_block` | Bloque semanal de jornada: doctor, día, inicio y fin locales, consultorio, fechas de vigencia | Jornada de S1\*; PRN-07 (P-03) |
| Agenda | `doctor_unavailability` | Intervalos con fechas en que un doctor no está disponible | P; PRN-07 |
| Agenda | `appointment_status` | Siete estados fijos | S1; RN-09; exención (IQ-06) |
| Agenda | `cancellation_policy` | Umbrales y porcentajes de devolución versionados y congelados en las citas | PRN-05; exención (IQ-06) |
| Agenda | `appointment` | Folio, paciente, doctor, especialidad/consultorio/precio/política congelados, inicio y fin en UTC, estado, plazo de pago, datos de cancelación | S1\*; RN-01–RN-09; PRN-07/PRN-13 |
| Agenda | `cancellation_request` | Solicitud de cancelación del doctor con la decisión de recepción | S1\*; RN-08 |
| Pagos | `payment_reference` | Línea de captura por cita: referencia, monto, instantes de emisión y vencimiento, estado | Pago de S1\*; D-04; PRN-09 (P-01) |
| Pagos | `payment_provider_event` | Notificaciones crudas del proveedor con clave de deduplicación, hora de pago del proveedor, horas de recepción y verificación del sistema, resultado de conciliación y quién o qué la resolvió, cuándo y con qué resultado financiero | P; D-24; PRN-04/PRN-09 (P-01/P-05) |
| Pagos | `consultation_payment` | Pago verificado: monto, identificador de transacción del proveedor, instante de pago autoritativo | S1\*; PRN-04 |
| Pagos | `refund_request` | Monto del derecho, clave de operación, estado de procesamiento, evidencia | P; RN-07/RN-08 (P-07) |
| Pagos | `guardian_access_grant` | Acceso con límite de tiempo para un adulto responsable verificado a la línea de captura y al estado de pago/reembolso de una cita, con vencimiento y reemisión tras verificar el contacto | D-24, solo si se adopta PRN-12 (P-09) |
| Clínico | `medical_record` | Uno por paciente: tipo de sangre y marcador de estado de alergias | S1\* |
| Clínico | `patient_allergy` | Alergias multivaluadas como versiones vinculadas con autor, instante, estado inactivo, motivo y la versión que corrigen | S1\*; D-24; PRN-14 |
| Clínico | `patient_condition` | Padecimientos previos multivaluados, mismo patrón versionado | S1\*; D-24; PRN-14 |
| Clínico | `consultation` | Por cita: inicio y cierre, peso, estatura, diagnóstico, tratamiento, observaciones | S1\*; RF-11/RF-16 (IQ-04) |
| Clínico | `consultation_addendum` | Correcciones razonadas y vinculadas después del cierre | D-24; PRN-14 (P-12) |
| Clínico | `prescription` | Folio, instante de emisión, nombre y cédula del doctor congelados, nombre y edad del paciente, texto; enlace a la receta sustituida | S1\*; RF-12; PRN-14 |
| Clínico | `prescription_item` | Medicamentos multivaluados: texto congelado, referencia opcional al catálogo, indicaciones | S1\* |
| Clínico | `service_order` | Servicios indicados por el doctor durante una consulta; borrador hasta el cierre, después emitida | D-25; RN-29; ciclo de vida PRN-16 (P-19) |
| Clínico | `service_order_item` | Una fila por servicio indicado con cantidad e indicación clínica | D-25 |
| Ventas | `payment_order` | Orden de pago pendiente emitida al cierre de la consulta para caja: folio, paciente, estado, total congelado, vigencia; sin contenido clínico | D-25; RN-30/RN-31; PRN-16 (P-18/P-19) |
| Ventas | `payment_order_item` | Exactamente un servicio o un medicamento por línea con cantidad, precio congelado, bandera de opcional y la línea clínica de origen | D-25; P-18 |
| Ventas | `sale` | Cajero, paciente registrado o cliente ocasional con nombre, orden de pago pendiente opcional que cobra, estado borrador o finalizada, instante, folio del ticket | S1; RN-16/RN-22; estado borrador D-24; enlace a la orden D-25 |
| Ventas | `sale_line` | Exactamente un medicamento o un servicio, cantidad, precio unitario congelado | S1 |
| Ventas | `stock_movement` | Entradas, descuentos y ajustes inmutables en la unidad vendible, que concilian el saldo en caché | P; D-24; PRN-03 (P-08) |
| Ventas | `sale_incident` | Error registrado sobre una venta finalizada con motivo, cajero y resultado de la revisión del administrador; sin cambio de dinero ni existencias | D-24; flujo de reversión P-07 |
| Bitácoras | `appointment_status_log` | Campos de la fuente más estado anterior y nuevo, actor, motivo | S1; RN-17 |
| Bitácoras | `consultation_history_log` | Campos de la fuente, incluida la IP opcional y la referencia opaca de la receta | S1; RN-17; RN-14 |

## 3. Modelo lógico entidad-relación

<!-- er-panels:start -->
Generado por `../scripts/er_panels.py` a partir del diccionario de abajo; editar el diccionario, no los diagramas. Notación pata de gallo: `||` exactamente uno, `|o` cero o uno, `o{` cero o más, `|{` uno o más. Cada relación lleva como etiqueta la columna de llave foránea y se dibuja una sola vez, en el panel donde la tabla hija muestra sus atributos; las tablas repetidas sin atributos son contexto. Los tipos de atributo omiten longitud y precisión, que da el diccionario. Los atributos compuestos y multivaluados aparecen como columnas y tablas hijas; ver la correspondencia en la sección 4.

### Panorama: entidades y relaciones

```mermaid
%% export: er-logical-overview xd
erDiagram
    role ||--o{ user_account : ""
    user_account ||--o| employee : ""
    employee ||--o| doctor : ""
    specialty ||--o{ doctor : ""
    user_account |o--o| patient : ""
    user_account |o--o{ patient : ""
    specialty ||--o| specialty_service : ""
    service ||--o{ specialty_service : ""
    doctor ||--o{ schedule_block : ""
    consultation_room ||--o{ schedule_block : ""
    user_account ||--o{ schedule_block : ""
    doctor ||--o{ doctor_unavailability : ""
    user_account ||--o{ doctor_unavailability : ""
    patient ||--o| appointment : ""
    doctor ||--o| appointment : ""
    specialty ||--o{ appointment : ""
    consultation_room ||--o| appointment : ""
    cancellation_policy ||--o{ appointment : ""
    appointment_status ||--o{ appointment : ""
    user_account ||--o{ appointment : ""
    user_account |o--o{ appointment : ""
    appointment ||--o| cancellation_request : ""
    doctor ||--o{ cancellation_request : ""
    user_account |o--o{ cancellation_request : ""
    appointment ||--o| payment_reference : ""
    payment_reference |o--o{ payment_provider_event : ""
    user_account |o--o{ payment_provider_event : ""
    appointment ||--o| consultation_payment : ""
    payment_reference ||--o{ consultation_payment : ""
    payment_provider_event ||--o| consultation_payment : ""
    appointment ||--o{ refund_request : ""
    consultation_payment ||--o{ refund_request : ""
    user_account |o--o{ refund_request : ""
    appointment ||--o{ guardian_access_grant : ""
    patient ||--o{ guardian_access_grant : ""
    user_account ||--o{ guardian_access_grant : ""
    patient ||--o| medical_record : ""
    medical_record ||--o{ patient_allergy : ""
    doctor ||--o{ patient_allergy : ""
    patient_allergy |o--o| patient_allergy : ""
    medical_record ||--o{ patient_condition : ""
    doctor ||--o{ patient_condition : ""
    patient_condition |o--o| patient_condition : ""
    appointment ||--o| consultation : ""
    doctor ||--o{ consultation : ""
    medical_record ||--o{ consultation : ""
    consultation ||--o{ consultation_addendum : ""
    doctor ||--o{ consultation_addendum : ""
    consultation ||--o{ prescription : ""
    prescription |o--o| prescription : ""
    prescription ||--o| prescription_item : ""
    medication |o--o{ prescription_item : ""
    consultation ||--o| service_order : ""
    service_order ||--o| service_order_item : ""
    service ||--o{ service_order_item : ""
    consultation ||--o| payment_order : ""
    patient ||--o{ payment_order : ""
    payment_order ||--o| payment_order_item : ""
    service |o--o{ payment_order_item : ""
    medication |o--o{ payment_order_item : ""
    service_order_item |o--o{ payment_order_item : ""
    prescription_item |o--o{ payment_order_item : ""
    user_account ||--o{ sale : ""
    patient |o--o{ sale : ""
    payment_order |o--o| sale : ""
    sale ||--o| sale_line : ""
    medication |o--o{ sale_line : ""
    service |o--o{ sale_line : ""
    medication ||--o{ stock_movement : ""
    sale_line |o--o{ stock_movement : ""
    user_account |o--o{ stock_movement : ""
    sale ||--o{ sale_incident : ""
    user_account ||--o{ sale_incident : ""
    user_account |o--o{ sale_incident : ""
    appointment ||--o{ appointment_status_log : ""
    appointment_status |o--o{ appointment_status_log : ""
    appointment_status ||--o{ appointment_status_log : ""
    specialty ||--o{ appointment_status_log : ""
    cancellation_policy ||--o{ appointment_status_log : ""
    user_account |o--o{ appointment_status_log : ""
    user_account |o--o{ consultation_history_log : ""
    appointment ||--o{ consultation_history_log : ""
    patient ||--o{ consultation_history_log : ""
    doctor ||--o{ consultation_history_log : ""
    specialty ||--o{ consultation_history_log : ""
    consultation_room ||--o{ consultation_history_log : ""
```

### Panel 1: agenda y pagos en línea

```mermaid
%% export: er-logical-scheduling-payments xd
erDiagram
    doctor ||--o{ schedule_block : doctor_id
    consultation_room ||--o{ schedule_block : consultation_room_id
    user_account ||--o{ schedule_block : created_by_account_id
    doctor ||--o{ doctor_unavailability : doctor_id
    user_account ||--o{ doctor_unavailability : created_by_account_id
    patient ||--o| appointment : patient_id
    doctor ||--o| appointment : doctor_id
    specialty ||--o{ appointment : specialty_id
    consultation_room ||--o| appointment : consultation_room_id
    cancellation_policy ||--o{ appointment : cancellation_policy_id
    appointment_status ||--o{ appointment : appointment_status_id
    user_account ||--o{ appointment : booked_by_account_id
    user_account |o--o{ appointment : canceled_by_account_id
    appointment ||--o| cancellation_request : appointment_id
    doctor ||--o{ cancellation_request : requested_by_doctor_id
    user_account |o--o{ cancellation_request : decided_by_account_id
    appointment ||--o| payment_reference : appointment_id
    payment_reference |o--o{ payment_provider_event : payment_reference_id
    user_account |o--o{ payment_provider_event : resolved_by_account_id
    appointment ||--o| consultation_payment : appointment_id
    payment_reference ||--o{ consultation_payment : payment_reference_id
    payment_provider_event ||--o| consultation_payment : payment_provider_event_id
    appointment ||--o{ refund_request : appointment_id
    consultation_payment ||--o{ refund_request : consultation_payment_id
    user_account |o--o{ refund_request : created_by_account_id
    appointment ||--o{ guardian_access_grant : appointment_id
    patient ||--o{ guardian_access_grant : patient_id
    user_account ||--o{ guardian_access_grant : issued_by_account_id
    schedule_block {
        int schedule_block_id PK
        int doctor_id FK
        tinyint weekday
        time start_local
        time end_local
        smallint consultation_room_id FK
        date effective_from
        date effective_to
        int created_by_account_id FK
        datetime2 created_at
    }
    doctor_unavailability {
        int doctor_unavailability_id PK
        int doctor_id FK
        datetime2 start_at
        datetime2 end_at
        nvarchar reason
        int created_by_account_id FK
        datetime2 created_at
    }
    appointment_status {
        tinyint appointment_status_id PK
        nvarchar name_es UK
        bit is_terminal
    }
    cancellation_policy {
        smallint cancellation_policy_id PK
        nvarchar name UK
        smallint full_refund_min_hours
        smallint half_refund_min_hours
        decimal full_refund_percent
        decimal half_refund_percent
        decimal late_refund_percent
        date effective_from
        date effective_to
    }
    appointment {
        int appointment_id PK
        varchar folio UK
        int patient_id FK, UK
        int doctor_id FK, UK
        smallint specialty_id FK
        smallint consultation_room_id FK, UK
        smallint cancellation_policy_id FK
        tinyint appointment_status_id FK
        datetime2 start_at
        datetime2 end_at
        decimal price
        datetime2 payment_deadline_at
        int booked_by_account_id FK
        datetime2 canceled_at
        int canceled_by_account_id FK
        nvarchar cancellation_reason
        nvarchar cancellation_evidence
        decimal refund_entitlement
        datetime2 created_at
    }
    cancellation_request {
        int cancellation_request_id PK
        int appointment_id FK, UK
        int requested_by_doctor_id FK
        nvarchar reason
        datetime2 requested_at
        varchar state
        int decided_by_account_id FK
        datetime2 decided_at
        nvarchar decision_note
    }
    payment_reference {
        int payment_reference_id PK
        int appointment_id FK, UK
        varchar reference_code UK
        decimal amount
        char currency
        datetime2 issued_at
        datetime2 expires_at
        varchar state
        varchar provider_reference
    }
    payment_provider_event {
        bigint payment_provider_event_id PK
        int payment_reference_id FK
        varchar dedup_key UK
        varchar provider_transaction_id
        varchar reference_code
        decimal amount
        char currency
        datetime2 provider_paid_at
        datetime2 received_at
        datetime2 verified_at
        nvarchar raw_payload
        varchar match_result
        varchar resolved_by_kind
        int resolved_by_account_id FK
        datetime2 resolved_at
        varchar resolution_outcome
    }
    consultation_payment {
        int consultation_payment_id PK
        int appointment_id FK, UK
        int payment_reference_id FK
        bigint payment_provider_event_id FK, UK
        varchar provider_transaction_id UK
        decimal amount
        char currency
        datetime2 provider_paid_at
        datetime2 verified_at
        datetime2 created_at
    }
    refund_request {
        int refund_request_id PK
        int appointment_id FK
        int consultation_payment_id FK
        uniqueidentifier operation_key UK
        decimal amount
        varchar origin
        varchar state
        datetime2 requested_at
        datetime2 executed_at
        varchar provider_refund_id
        nvarchar evidence_reference
        nvarchar failure_reason
        varchar created_by_kind
        int created_by_account_id FK
    }
    guardian_access_grant {
        int guardian_access_grant_id PK
        int appointment_id FK
        int patient_id FK
        nvarchar guardian_contact
        datetime2 contact_verified_at
        varchar token_hash UK
        datetime2 issued_at
        datetime2 expires_at
        datetime2 revoked_at
        int issued_by_account_id FK
    }
```

### Panel 2: personas y registros clínicos

```mermaid
%% export: er-logical-people-clinical xd
erDiagram
    role ||--o{ user_account : role_id
    user_account ||--o| employee : user_account_id
    employee ||--o| doctor : doctor_id
    specialty ||--o{ doctor : specialty_id
    user_account |o--o| patient : user_account_id
    user_account |o--o{ patient : registered_by_account_id
    patient ||--o| medical_record : patient_id
    medical_record ||--o{ patient_allergy : medical_record_id
    doctor ||--o{ patient_allergy : recorded_by_doctor_id
    patient_allergy |o--o| patient_allergy : supersedes_patient_allergy_id
    medical_record ||--o{ patient_condition : medical_record_id
    doctor ||--o{ patient_condition : recorded_by_doctor_id
    patient_condition |o--o| patient_condition : supersedes_patient_condition_id
    appointment ||--o| consultation : appointment_id
    doctor ||--o{ consultation : doctor_id
    medical_record ||--o{ consultation : medical_record_id
    consultation ||--o{ consultation_addendum : consultation_id
    doctor ||--o{ consultation_addendum : doctor_id
    consultation ||--o{ prescription : consultation_id
    prescription |o--o| prescription : supersedes_prescription_id
    prescription ||--o| prescription_item : prescription_id
    medication |o--o{ prescription_item : medication_id
    role {
        tinyint role_id PK
        varchar code UK
        nvarchar name_es
    }
    user_account {
        int user_account_id PK
        tinyint role_id FK
        nvarchar login_email UK
        varchar password_hash
        bit is_active
        datetime2 created_at
        datetime2 deactivated_at
    }
    employee {
        int employee_id PK
        int user_account_id FK, UK
        varchar employee_number UK
        nvarchar first_name
        nvarchar last_name_paternal
        nvarchar last_name_maternal
        char curp UK
        date hire_date
        nvarchar contact_email
        varchar phone
        bit is_active
        datetime2 created_at
    }
    doctor {
        int doctor_id PK, FK
        varchar professional_license UK
        smallint specialty_id FK
        bit is_active
        datetime2 created_at
    }
    patient {
        int patient_id PK
        int user_account_id FK, UK
        nvarchar first_name
        nvarchar last_name_paternal
        nvarchar last_name_maternal
        date birth_date
        char sex
        char curp UK
        nvarchar contact_email
        varchar phone
        nvarchar guardian_name
        nvarchar guardian_relationship
        varchar guardian_phone
        int registered_by_account_id FK
        bit is_active
        datetime2 created_at
    }
    medical_record {
        int medical_record_id PK
        int patient_id FK, UK
        varchar blood_type
        varchar allergy_status
        datetime2 created_at
    }
    patient_allergy {
        int patient_allergy_id PK
        int medical_record_id FK
        nvarchar description
        int recorded_by_doctor_id FK
        datetime2 recorded_at
        bit is_active
        datetime2 inactivated_at
        nvarchar inactivation_reason
        int supersedes_patient_allergy_id FK
    }
    patient_condition {
        int patient_condition_id PK
        int medical_record_id FK
        nvarchar description
        int recorded_by_doctor_id FK
        datetime2 recorded_at
        bit is_active
        datetime2 inactivated_at
        nvarchar inactivation_reason
        int supersedes_patient_condition_id FK
    }
    consultation {
        int consultation_id PK
        int appointment_id FK, UK
        int doctor_id FK
        int medical_record_id FK
        datetime2 started_at
        datetime2 closed_at
        decimal weight_kg
        decimal height_cm
        nvarchar findings
        nvarchar diagnosis
        nvarchar treatment
        nvarchar observations
    }
    consultation_addendum {
        int consultation_addendum_id PK
        int consultation_id FK
        int doctor_id FK
        nvarchar addendum_text
        nvarchar reason
        datetime2 created_at
    }
    prescription {
        int prescription_id PK
        varchar folio UK
        int consultation_id FK
        datetime2 issued_at
        nvarchar doctor_name_snapshot
        varchar doctor_license_snapshot
        nvarchar patient_name_snapshot
        tinyint patient_age_years
        nvarchar diagnosis
        nvarchar treatment
        nvarchar observations
        int supersedes_prescription_id FK
        bit is_superseded
    }
    prescription_item {
        int prescription_item_id PK
        int prescription_id FK, UK
        smallint line_number
        int medication_id FK
        nvarchar medication_text
        nvarchar instructions
    }
```

### Panel 3: catálogos y bitácoras

```mermaid
%% export: er-logical-catalogs-audit xd
erDiagram
    specialty ||--o| specialty_service : specialty_id
    service ||--o{ specialty_service : service_id
    appointment ||--o{ appointment_status_log : appointment_id
    appointment_status |o--o{ appointment_status_log : old_status_id
    appointment_status ||--o{ appointment_status_log : new_status_id
    specialty ||--o{ appointment_status_log : specialty_id
    cancellation_policy ||--o{ appointment_status_log : cancellation_policy_id
    user_account |o--o{ appointment_status_log : actor_account_id
    user_account |o--o{ consultation_history_log : actor_account_id
    appointment ||--o{ consultation_history_log : appointment_id
    patient ||--o{ consultation_history_log : patient_id
    doctor ||--o{ consultation_history_log : doctor_id
    specialty ||--o{ consultation_history_log : specialty_id
    consultation_room ||--o{ consultation_history_log : consultation_room_id
    specialty {
        smallint specialty_id PK
        nvarchar name UK
        decimal consultation_price
        bit is_active
    }
    consultation_room {
        smallint consultation_room_id PK
        varchar code UK
        nvarchar name
        bit is_active
    }
    service {
        smallint service_id PK
        nvarchar name UK
        decimal price
        varchar scope
        bit is_active
    }
    specialty_service {
        int specialty_service_id PK
        smallint specialty_id FK, UK
        smallint service_id FK
        bit is_active
        datetime2 created_at
    }
    medication {
        int medication_id PK
        nvarchar name UK
        nvarchar presentation
        nvarchar sellable_unit
        decimal unit_price
        int stock_quantity
        bit is_active
    }
    appointment_status_log {
        bigint appointment_status_log_id PK
        int appointment_id FK
        varchar appointment_folio
        datetime2 logged_at
        tinyint old_status_id FK
        tinyint new_status_id FK
        datetime2 appointment_start_at
        smallint specialty_id FK
        decimal price
        smallint cancellation_policy_id FK
        decimal refunded_amount
        varchar actor_kind
        int actor_account_id FK
        nvarchar reason
    }
    consultation_history_log {
        bigint consultation_history_log_id PK
        varchar actor_kind
        int actor_account_id FK
        varchar client_ip
        int appointment_id FK
        varchar appointment_folio
        date appointment_date
        time appointment_time
        int patient_id FK
        varchar prescription_folio
        int doctor_id FK
        varchar consultation_outcome
        smallint specialty_id FK
        smallint consultation_room_id FK
        datetime2 logged_at
    }
```

### Panel 4: órdenes de servicios, órdenes de pago y ventas

```mermaid
%% export: er-logical-orders-sales xd
erDiagram
    consultation ||--o| service_order : consultation_id
    service_order ||--o| service_order_item : service_order_id
    service ||--o{ service_order_item : service_id
    consultation ||--o| payment_order : consultation_id
    patient ||--o{ payment_order : patient_id
    payment_order ||--o| payment_order_item : payment_order_id
    service |o--o{ payment_order_item : service_id
    medication |o--o{ payment_order_item : medication_id
    service_order_item |o--o{ payment_order_item : service_order_item_id
    prescription_item |o--o{ payment_order_item : prescription_item_id
    user_account ||--o{ sale : cashier_account_id
    patient |o--o{ sale : patient_id
    payment_order |o--o| sale : payment_order_id
    sale ||--o| sale_line : sale_id
    medication |o--o{ sale_line : medication_id
    service |o--o{ sale_line : service_id
    medication ||--o{ stock_movement : medication_id
    sale_line |o--o{ stock_movement : sale_line_id
    user_account |o--o{ stock_movement : created_by_account_id
    sale ||--o{ sale_incident : sale_id
    user_account ||--o{ sale_incident : reported_by_account_id
    user_account |o--o{ sale_incident : reviewed_by_account_id
    service_order {
        int service_order_id PK
        int consultation_id FK, UK
        varchar state
        datetime2 issued_at
        nvarchar clinical_note
        datetime2 created_at
    }
    service_order_item {
        int service_order_item_id PK
        int service_order_id FK, UK
        smallint service_id FK
        smallint quantity
        nvarchar indication
    }
    payment_order {
        int payment_order_id PK
        varchar folio UK
        int consultation_id FK, UK
        int patient_id FK
        nvarchar patient_name_snapshot
        varchar state
        decimal total_amount
        datetime2 issued_at
        datetime2 expires_at
        datetime2 closed_at
        nvarchar close_reason
    }
    payment_order_item {
        int payment_order_item_id PK
        int payment_order_id FK, UK
        smallint line_number
        smallint service_id FK
        int medication_id FK
        int service_order_item_id FK
        int prescription_item_id FK
        nvarchar description_snapshot
        int quantity
        decimal unit_price
        bit is_optional
    }
    sale {
        int sale_id PK
        varchar receipt_folio UK
        int cashier_account_id FK
        int patient_id FK
        nvarchar customer_name
        int payment_order_id FK, UK
        varchar state
        decimal total_amount
        datetime2 finalized_at
        datetime2 created_at
    }
    sale_line {
        int sale_line_id PK
        int sale_id FK, UK
        smallint line_number
        int medication_id FK
        smallint service_id FK
        int quantity
        decimal unit_price
    }
    stock_movement {
        bigint stock_movement_id PK
        int medication_id FK
        varchar movement_type
        int quantity
        int sale_line_id FK
        nvarchar reason
        varchar created_by_kind
        int created_by_account_id FK
        datetime2 created_at
    }
    sale_incident {
        int sale_incident_id PK
        int sale_id FK
        int reported_by_account_id FK
        datetime2 reported_at
        nvarchar description
        varchar review_state
        int reviewed_by_account_id FK
        datetime2 reviewed_at
        nvarchar review_outcome
    }
```

Cobertura: 86 llaves foráneas en el diccionario, 86 relaciones dibujadas en los cuatro paneles (28 en er-logical-scheduling-payments, 22 en er-logical-people-clinical, 14 en er-logical-catalogs-audit, 22 en er-logical-orders-sales).
<!-- er-panels:end -->

## 4. Atributos compuestos y multivaluados

El modelo lógico muestra los atributos compuestos como columnas separadas y los multivaluados como tablas hijas, como exige la notación pata de gallo. Esta tabla mantiene visibles los atributos conceptuales para la rúbrica.

| Atributo conceptual | Entidad | Representación en el modelo lógico | Motivo |
| --- | --- | --- | --- |
| Nombre completo (compuesto: nombres, apellido paterno, apellido materno) | Paciente, empleado | Columnas `first_name`, `last_name_paternal`, `last_name_maternal` | Valores atómicos (1FN); nomenclatura mexicana |
| Adulto responsable (compuesto: nombre, parentesco, teléfono) | Paciente | Columnas `guardian_name`, `guardian_relationship`, `guardian_phone` | PRN-12 (P-09) |
| Alergias (multivaluado) | Historial médico | Tabla hija `patient_allergy` | PRN-14; versiones vinculadas, nunca se borran (D-24) |
| Padecimientos previos (multivaluado) | Historial médico | Tabla hija `patient_condition` | PRN-14; versiones vinculadas (D-24) |
| Medicamentos y tratamientos (multivaluado) | Receta | Tabla hija `prescription_item` | Campos de la receta en S1 |
| Edad del paciente (derivado) | Paciente, receta | No se guarda en `patient`; se calcula a partir de `birth_date` en la fecha pertinente; se congela como `patient_age_years` en la receta al emitirla | Los documentos históricos no deben cambiar con el paso del tiempo |
| Peso y estatura (por episodio de atención) | Consulta | Columnas `weight_kg`, `height_cm` en `consultation`; el historial muestra los últimos valores | Reubicación propuesta (IQ-04) |
| Servicios indicados (multivaluado) | Consulta | Tablas hijas `service_order` y `service_order_item` | D-25; la indicación es un registro clínico, separado de la receta |
| Artículos por pagar (multivaluado) | Orden de pago pendiente | Tabla hija `payment_order_item`, cada línea apunta a la línea de receta o de orden de servicios de la que proviene | D-25; el cajero lee solo esta tabla y su encabezado (RN-31) |

## 5. Notas de normalización

Toda tabla tiene una llave sustituta de una sola columna, salvo la unicidad compuesta de las tablas de líneas, así que las dependencias parciales (2FN) solo pueden aparecer en ellas; las notas siguientes se concentran en la atomicidad (1FN), las dependencias transitivas (3FN) y la diferencia entre un hecho histórico congelado y la duplicación no controlada.

| Entidad | Llave | Dependencias funcionales notables | 1FN | 2FN | 3FN | Instantánea frente a duplicación |
| --- | --- | --- | --- | --- | --- | --- |
| `patient` | `patient_id` | paciente → partes del nombre, fecha de nacimiento, sexo, CURP, contacto, campos del adulto responsable | Nombre compuesto dividido en columnas atómicas; alergias y padecimientos movidos a tablas hijas | Llave de una columna | Los campos del adulto responsable dependen solo del paciente; la edad nunca se guarda | Un adulto responsable por menor en esta versión, así que es un grupo de atributos, no un grupo repetitivo |
| `medical_record`, `patient_allergy`, `patient_condition` | `medical_record_id`; ids de las hijas | historial → tipo de sangre, estado de alergias; versión → descripción, autor, hora, estado, versión sustituida | Los grupos repetitivos se volvieron filas | Llaves de una columna | Una descripción no determina nada más | Las versiones vinculadas son historia clínica deliberada (D-24), no duplicación |
| `employee`, `doctor` | `employee_id`; `doctor_id` = `employee_id` | empleado → datos de la persona; doctor → cédula, especialidad | Atómico | Llaves de una columna | El nombre de la especialidad vive en `specialty`; `doctor` solo guarda el id | La extensión uno a uno evita columnas de cédula nulas para quienes no son doctores |
| `specialty`, `consultation_room`, `service`, `medication` | ids propios | id → nombre, precio vigente, unidad, bandera de activo | Atómico | Llaves de una columna | Los precios dependen solo del id de catálogo | Valores vigentes; `appointment` y `sale_line` congelan el precio en vigor (PRN-05), un hecho con marca de tiempo y no una dependencia transitiva |
| `schedule_block`, `doctor_unavailability` | ids propios | bloque → doctor, día, horas locales, consultorio, fechas de vigencia | Los descansos son bloques separados, no una lista dentro de una fila | Llaves de una columna | Consultorio referenciado por id | Las fechas de vigencia versionan la jornada sin sobrescribir la historia |
| `appointment` | `appointment_id` | cita → paciente, doctor, espacio, estado, plazo, especialidad, consultorio, precio y política congelados, grupo de cancelación | Atómico; los datos de cancelación son un grupo opcional | Llave de una columna | `specialty_id`, `price` y `cancellation_policy_id` son copias de los hechos en vigor al agendar y dependen de la cita, no de la especialidad actual del doctor | Exigido por PRN-05 y por los campos de la bitácora; `end_at` se deriva de `start_at` y se conserva con un CHECK para indexar |
| `payment_reference`, `payment_provider_event`, `consultation_payment` | ids propios; cita única en referencia y pago; `dedup_key` única; `provider_transaction_id` único | evento → carga cruda, tres instantes, resultado de conciliación, resolución | La carga cruda se conserva como un solo atributo de texto | Llaves de una columna | El resultado de conciliación y la resolución dependen del evento | `provider_paid_at`, `received_at` y `verified_at` son hechos distintos (D-24); `consultation_payment` copia monto y horas del evento verificado como la instantánea que produjo el estado 2 |
| `refund_request` | `refund_request_id`; `operation_key` única | solicitud → monto, origen, estado, evidencia | Atómico | Llave de una columna | El monto depende de la solicitud, no de la política vigente | El derecho es una instantánea calculada con la regla de redondeo de D-24 |
| `consultation`, `consultation_addendum` | `consultation_id`; `appointment_id` único | consulta → instantes, mediciones, textos | Atómico; las correcciones son filas de adenda | Llaves de una columna | `doctor_id` y `medical_record_id` quedan determinados por la cita y el paciente; se conservan como redundancia controlada protegida por un CHECK o trigger que exige coincidencia | Peso y estatura por consulta (IQ-04) |
| `prescription`, `prescription_item` | `prescription_id`; `folio` único; (`prescription_id`, `line_number`) | receta → instantáneas, textos; renglón → texto del medicamento, indicaciones | Los renglones son filas | Los atributos del renglón dependen de la llave completa (receta, renglón) | `medication_text` depende del renglón; la referencia al catálogo es opcional | Las instantáneas de doctor y paciente son hechos de la emisión; la inmutabilidad y la sustitución siguen en PRN-14 |
| `sale`, `sale_line`, `stock_movement`, `sale_incident` | `sale_id`; (`sale_id`, `line_number`); ids de movimiento e incidencia | venta → cajero, comprador, estado, total; línea → artículo, cantidad, precio unitario | Columnas excluyentes (paciente o nombre del cliente; medicamento o servicio) con CHECK | Los atributos de la línea dependen de toda la llave de línea | `total_amount` se deriva de las líneas; se guarda solo al finalizar como el valor congelado del ticket | `unit_price` se congela; `medication.stock_quantity` es un saldo derivado controlado que se concilia contra los movimientos |
| `service_order`, `service_order_item` | `service_order_id`; `consultation_id` único; (`service_order_id`, `service_id`) | orden → consulta, estado, instante de emisión; renglón → servicio, cantidad, indicación | Los servicios indicados son filas, no una lista dentro de la consulta | Los atributos del renglón dependen de la llave completa (orden, servicio) | El estado y el instante de emisión dependen solo de la orden | La indicación clínica se queda aquí y nunca se copia a la orden de pago (RN-31) |
| `payment_order`, `payment_order_item` | `payment_order_id`; `folio` único; `consultation_id` único; (`payment_order_id`, `line_number`) | orden → paciente, estado, total, instantes; línea → artículo, cantidad, precio unitario, línea de origen | Columnas excluyentes (servicio o medicamento) con CHECK | Los atributos de la línea dependen de toda la llave de línea | `patient_name_snapshot` y `unit_price` son hechos de emisión que dependen de la orden, no de las filas actuales del paciente o del catálogo | Congelados para el documento del cajero (D-25); la venta vuelve a congelar sus propias líneas al cobrar, así que un cambio posterior del catálogo no altera ninguno |
| `appointment_status_log`, `consultation_history_log` | ids de bitácora | entrada → campos instantánea | Atómico | Llaves de una columna | Desnormalizadas deliberadamente según las listas de campos que exige la fuente | Instantáneas de solo inserción; recalcularlas desde las filas actuales cambiaría la historia |

### Vistas y funciones planeadas (nombres propuestos para la segunda evaluación)

Los nombres provienen del plan del proyecto y no están implementados; las definiciones pertenecen a M3. Vistas: `vw_doctor_schedule` (agenda de un doctor a partir de bloques, indisponibilidad y citas), `vw_patient_appointments` (citas de un paciente con estado y estado de pago), `vw_appointment_payment_status` (estado de pago y reembolso para el flujo en línea, nunca otorgada al cajero) y `vw_reception_follow_up_queue` (citas pagadas con fin vencido y sin resultado registrado, D-24). Funciones: `fn_patient_age(birth_date, as_of_date)`, `fn_refund_percentage(cancel_at, start_at, cancellation_policy_id)`, `fn_doctor_slots(doctor_id, from_at, to_at, reference_at)` y `fn_sale_total(sale_id)`; cada función recibe su instante de referencia explícitamente en lugar de leer el reloj.

## 6. Tablas diferidas

No modeladas en este hito porque dependen del stack o de decisiones posteriores: `user_session` (sesiones del servidor), `schema_migration` (registro de versiones aplicadas), `operation_request` (identificadores durables de operación para reintentos) y una `account_audit_log` opcional. No modeladas en absoluto en esta versión: una tabla de conciliación separada (cubierta por el resultado de conciliación en `payment_provider_event`), anulaciones de venta y lotes o caducidades de medicamentos (P-08) y la realización de un servicio ordenado (quién lo ejecuta y cuándo, P-19).

## Diccionario de datos

### role

Catálogo fijo de los cinco roles (D-01). Las filas se cargan una sola vez; la aplicación nunca crea roles en tiempo de ejecución.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| role_id | tinyint | no | | PK | | Llave sustituta |
| code | varchar(20) | no | | | UQ uq_role_code; CK code in (patient, doctor, receptionist, cashier, administrator) | Código estable del rol usado por las verificaciones de autorización (RN-20) |
| name_es | nvarchar(40) | no | | | | Nombre mostrado en la interfaz en español |

### user_account

Identidad de inicio de sesión de toda persona que ingresa. Cada cuenta tiene exactamente un rol (propuesto, P-02); los pacientes registrados por recepción pueden no tener cuenta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| user_account_id | int | no | identity | PK | | Llave sustituta |
| role_id | tinyint | no | | FK → role.role_id | | Rol de la cuenta; los cambios se auditan (propuesto) |
| login_email | nvarchar(254) | no | | | UQ uq_user_account_login_email | Identificador de inicio de sesión; distinto del correo de contacto del paciente |
| password_hash | varchar(255) | no | | | | Hash de contraseña producido por el algoritmo elegido en el diseño técnico; nunca texto plano (RNF-06) |
| is_active | bit | no | 1 | | | Las cuentas desactivadas no pueden iniciar sesión; las cuentas nunca se borran |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de creación en UTC |
| deactivated_at | datetime2(3) | sí | | | CK deactivated_at is null or deactivated_at >= created_at | Instante de desactivación en UTC |

### employee

Integrante del personal del hospital (doctor, recepcionista, cajero o administrador) con los datos de empleado que enumera la fuente; todo empleado tiene exactamente una cuenta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| employee_id | int | no | identity | PK |  | Llave sustituta |
| user_account_id | int | no |  | FK → user_account.user_account_id | UQ uq_employee_user_account | Cuenta de inicio de sesión del empleado |
| employee_number | varchar(20) | no |  |  | UQ uq_employee_number | Número de empleado impreso en los registros del personal; el doctor no puede cambiarlo (RN-12) |
| first_name | nvarchar(60) | no |  |  |  | Nombres; parte del nombre compuesto |
| last_name_paternal | nvarchar(60) | no |  |  |  | Apellido paterno |
| last_name_maternal | nvarchar(60) | sí |  |  |  | Apellido materno |
| curp | char(18) | no |  |  | UQ uq_employee_curp; CK format pattern | CURP; solo validación de formato |
| hire_date | date | no |  |  | CK hire_date <= cast(SYSUTCDATETIME() as date) | Fecha de ingreso |
| contact_email | nvarchar(254) | sí |  |  |  | Correo de contacto |
| phone | varchar(20) | sí |  |  |  | Teléfono de contacto |
| is_active | bit | no | 1 |  |  | Los empleados inactivos conservan su historial; los registros nunca se borran |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de alta en UTC |

### doctor

Extensión uno a uno de employee para doctores: cédula profesional y la única especialidad activa (RN-13). Los campos sensibles son de solo lectura para el doctor (RN-12; D-24).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_id | int | no |  | PK, FK → employee.employee_id |  | Mismo valor que la llave del empleado; una fila de doctor por empleado doctor |
| professional_license | varchar(20) | no |  |  | UQ uq_doctor_license | Número de cédula profesional impreso en las recetas |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad actual; exactamente una a la vez (RN-13); los cambios no deben invalidar citas futuras (PRN-05) |
| is_active | bit | no | 1 |  |  | Los doctores inactivos no reciben citas nuevas |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### patient

Persona que recibe atención. Contiene el nombre compuesto, los datos de identidad, los datos de contacto, la cuenta de inicio de sesión opcional y el adulto responsable requerido para menores registrados por recepción (PRN-12).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_id | int | no | identity | PK | | Llave sustituta; también el identificador impreso en los documentos |
| user_account_id | int | sí | | FK → user_account.user_account_id | UQ uq_patient_user_account filtered where not null | Cuenta de inicio de sesión; nulo cuando recepción registró al paciente sin cuenta |
| first_name | nvarchar(60) | no | | | | Nombres; parte del nombre compuesto |
| last_name_paternal | nvarchar(60) | no | | | | Apellido paterno; parte del nombre compuesto |
| last_name_maternal | nvarchar(60) | sí | | | | Apellido materno; parte del nombre compuesto |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Fecha de nacimiento; la edad se deriva en la fecha pertinente y nunca se guarda aquí |
| sex | char(1) | no | | | CK contra la lista de valores por fijar en P-09 | Sexo registrado en el alta |
| curp | char(18) | sí | | | UQ uq_patient_curp filtered where not null; CK format pattern | CURP; solo validación de formato, no verificación de identidad |
| contact_email | nvarchar(254) | sí | | | | Correo de contacto; distinto del correo de inicio de sesión |
| phone | varchar(20) | sí | | | | Teléfono de contacto |
| guardian_name | nvarchar(150) | sí | | | CK las tres columnas de adulto responsable son todas nulas o todas presentes | Nombre completo del adulto responsable para menores (PRN-12) |
| guardian_relationship | nvarchar(40) | sí | | | | Parentesco del adulto responsable con el menor |
| guardian_phone | varchar(20) | sí | | | | Teléfono del adulto responsable |
| registered_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta de recepción que registró al paciente; nulo en el autorregistro |
| is_active | bit | no | 1 | | | Los pacientes inactivos no pueden agendar; los registros nunca se borran |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de alta en UTC |

### specialty

Especialidad médica con su precio de consulta vigente (RN-19); se requieren al menos diez filas (RN-18). El precio vigente al agendar una cita se congela en la cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(80) | no |  |  | UQ uq_specialty_name | Nombre de la especialidad mostrado en español |
| consultation_price | decimal(12,2) | no |  |  | CK consultation_price >= 0 | Precio de consulta vigente en MXN |
| is_active | bit | no | 1 |  |  | Las especialidades inactivas se ocultan al agendar pero conservan su historial |

### consultation_room

Consultorio físico donde se realizan las consultas; se asigna mediante los bloques de jornada del doctor y se congela en cada cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_room_id | smallint | no | identity | PK |  | Llave sustituta |
| code | varchar(10) | no |  |  | UQ uq_consultation_room_code | Código corto del consultorio impreso en los documentos |
| name | nvarchar(60) | no |  |  |  | Nombre descriptivo del consultorio |
| is_active | bit | no | 1 |  |  | Los consultorios inactivos no pueden programarse |

### service

Servicio adicional del hospital vendido por caja, distinto de consultas y medicamentos; se requieren al menos tres (RN-18). Los servicios generales aparecen en el catálogo de toda consulta; los de especialidad aparecen mediante `specialty_service` (D-25; PRN-15).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(80) | no |  |  | UQ uq_service_name | Nombre del servicio mostrado en español |
| price | decimal(12,2) | no |  |  | CK price >= 0 | Precio vigente en MXN; se congela en cada línea de orden de pago y de venta |
| scope | varchar(10) | no | general |  | CK scope in (general, specialty) | general: se ofrece en toda consulta y a clientes ocasionales; specialty: se ofrece mediante las especialidades vinculadas en specialty_service (D-25; PRN-15); la venta a clientes ocasionales de servicios de especialidad es P-19 |
| is_active | bit | no | 1 |  |  | Los servicios inactivos no pueden indicarse ni venderse |

### specialty_service

Enlace candidato entre una especialidad y los servicios de alcance de especialidad que sus doctores pueden indicar durante una consulta (D-25). Las filas son propuestas hasta que el equipo apruebe el catálogo (PRN-15; P-20); los servicios generales no necesitan fila.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_service_id | int | no | identity | PK |  | Llave sustituta |
| specialty_id | smallint | no |  | FK → specialty.specialty_id | UQ uq_specialty_service (specialty_id, service_id) | Especialidad cuyos doctores pueden indicar el servicio |
| service_id | smallint | no |  | FK → service.service_id | Cross-table rule: service.scope = specialty, enforced by the maintenance procedure | Servicio de alcance de especialidad ofrecido |
| is_active | bit | no | 1 |  |  | Los enlaces inactivos ocultan el servicio del catálogo de consulta de esa especialidad |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación del enlace en UTC |

### medication

Artículo del catálogo de farmacia con su unidad vendible explícita (D-24) y un saldo de existencias en caché conciliado contra `stock_movement` (propuesto, P-08). Los lotes y las fechas de caducidad quedan fuera del alcance en esta versión.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| medication_id | int | no | identity | PK |  | Llave sustituta |
| name | nvarchar(120) | no |  |  | UQ uq_medication_name_presentation (name, presentation) | Nombre comercial o genérico |
| presentation | nvarchar(80) | no |  |  |  | Presentación, por ejemplo caja de 10 tabletas de 500 mg |
| sellable_unit | nvarchar(30) | no |  |  |  | La única unidad en la que se cuentan existencias y ventas, por ejemplo caja o tableta (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio vigente por unidad vendible en MXN; se congela en cada línea de venta |
| stock_quantity | int | no | 0 |  | CK stock_quantity >= 0 | Saldo en caché en unidades vendibles; todo cambio es también un movimiento de existencias (PRN-03) |
| is_active | bit | no | 1 |  |  | Los medicamentos inactivos no pueden venderse |

### schedule_block

Bloque semanal de jornada de un doctor: día de la semana, inicio y fin locales en la rejilla de 30 minutos, consultorio y fechas de vigencia (PRN-07). Los descansos son simplemente huecos entre bloques; las citas deben caer dentro de un bloque (RN-04).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| schedule_block_id | int | no | identity | PK |  | Llave sustituta |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que trabaja el bloque |
| weekday | tinyint | no |  |  | CK weekday between 1 and 7 | Día de la semana, 1 = lunes … 7 = domingo |
| start_local | time(0) | no |  |  | CK start_local < end_local; CK minutes in (0, 30) | Inicio del bloque en hora local del hospital |
| end_local | time(0) | no |  |  | CK minutes in (0, 30) | Fin del bloque en hora local del hospital, exclusivo; los bloques no cruzan la medianoche |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id |  | Consultorio usado durante el bloque |
| effective_from | date | no |  |  |  | Primera fecha en que aplica el bloque |
| effective_to | date | sí |  |  | CK effective_to is null or effective_to >= effective_from | Última fecha en que aplica el bloque; nulo mientras siga abierto |
| created_by_account_id | int | no |  | FK → user_account.user_account_id |  | Recepcionista o administrador que creó el bloque (P-02) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### doctor_unavailability

Intervalo con fechas durante el cual un doctor no está disponible pese a los bloques semanales (propuesto, PRN-07). Las citas existentes dentro del intervalo deben resolverse primero mediante cancelación.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_unavailability_id | int | no | identity | PK |  | Llave sustituta |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor no disponible |
| start_at | datetime2(3) | no |  |  | CK start_at < end_at | Inicio del intervalo en UTC |
| end_at | datetime2(3) | no |  |  |  | Fin del intervalo en UTC, exclusivo |
| reason | nvarchar(200) | sí |  |  |  | Motivo opcional |
| created_by_account_id | int | no |  | FK → user_account.user_account_id |  | Recepcionista o administrador que lo registró |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### appointment_status

Catálogo fijo de los siete estados de cita con la numeración de la fuente (RN-09).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_status_id | tinyint | no | | PK | CK appointment_status_id between 1 and 7 | Número del estado en la fuente |
| name_es | nvarchar(60) | no | | | UQ uq_appointment_status_name_es | Nombre del estado tal como aparece en la fuente |
| is_terminal | bit | no | | | | 1 para los estados 3 a 7, que no permiten más transiciones |

### cancellation_policy

Política de devolución versionada (RN-07): umbrales en horas antes del inicio congelado y los porcentajes que otorgan. La versión vigente se congela en cada cita (PRN-05); el conteo de filas está exento de los diez registros (IQ-06).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_policy_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(60) | no |  |  | UQ uq_cancellation_policy_name | Nombre de la versión mostrado en el comprobante |
| full_refund_min_hours | smallint | no | 48 |  | CK full_refund_min_hours > half_refund_min_hours | Horas mínimas antes del inicio para el porcentaje completo |
| half_refund_min_hours | smallint | no | 24 |  | CK half_refund_min_hours > 0 | Horas mínimas antes del inicio para el porcentaje parcial |
| full_refund_percent | decimal(5,2) | no | 100.00 |  | CK between 0 and 100 | Porcentaje cuando se cumple el umbral completo |
| half_refund_percent | decimal(5,2) | no | 50.00 |  | CK between 0 and 100 | Porcentaje entre los dos umbrales |
| late_refund_percent | decimal(5,2) | no | 0.00 |  | CK between 0 and 100 | Porcentaje por debajo del umbral parcial, antes del inicio |
| effective_from | date | no |  |  |  | Primera fecha de agendamiento a la que aplica la versión |
| effective_to | date | sí |  |  | CK effective_to is null or effective_to >= effective_from | Última fecha de agendamiento; nulo mientras sea la vigente |

### appointment

Cita con los datos congelados al agendar (PRN-05), su estado (RN-09), el plazo de pago inclusivo (D-24) y el registro de cancelación. Índices únicos filtrados sobre los estados activos 1 y 2 hacen cumplir RN-02, RN-03 con PRN-08, PRN-01 y la propuesta PRN-13.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_appointment_folio | Folio de la cita impreso en el comprobante; único, se permiten huecos |
| patient_id | int | no |  | FK → patient.patient_id | UQ filtered (patient_id, doctor_id) where status in (1, 2); UQ filtered (patient_id, start_at) where status in (1, 2), PRN-13 proposed | Paciente que asiste |
| doctor_id | int | no |  | FK → doctor.doctor_id | UQ filtered (doctor_id, start_at) where status in (1, 2) | Doctor que atiende; una cita activa por espacio (RN-02) |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad congelada al agendar |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id | UQ filtered (consultation_room_id, start_at) where status in (1, 2), PRN-01 | Consultorio congelado al agendar |
| cancellation_policy_id | smallint | no |  | FK → cancellation_policy.cancellation_policy_id |  | Versión de la política congelada al agendar |
| appointment_status_id | tinyint | no | 1 | FK → appointment_status.appointment_status_id |  | Estado actual 1–7; las transiciones siguen la tabla de guardas de `03-business-rules.md` |
| start_at | datetime2(3) | no |  |  | CK minutes in (0, 30) and seconds = 0 | Inicio del espacio en UTC en la rejilla de 30 minutos (PRN-07) |
| end_at | datetime2(3) | no |  |  | CK end_at = dateadd(minute, 30, start_at) | Fin del espacio en UTC, exclusivo |
| price | decimal(12,2) | no |  |  | CK price >= 0 | Precio de consulta congelado al agendar (RN-19) |
| payment_deadline_at | datetime2(3) | no |  |  | CK payment_deadline_at = dateadd(hour, 8, created_at) | Plazo de pago; un pago verificado se acepta mientras now <= deadline (RN-06; D-24) |
| booked_by_account_id | int | no |  | FK → user_account.user_account_id |  | Cuenta que agendó: el paciente o el recepcionista que actuó en su nombre |
| canceled_at | datetime2(3) | sí |  |  | CK null unless status in (3, 4, 5) | Instante de cancelación en UTC |
| canceled_by_account_id | int | sí |  | FK → user_account.user_account_id |  | Cuenta que canceló; nulo en el vencimiento por el sistema (estado 3) |
| cancellation_reason | nvarchar(300) | sí |  |  |  | Motivo registrado al cancelar |
| cancellation_evidence | nvarchar(300) | sí |  |  | CK required when status = 5 and canceled_at >= start_at | Referencia de evidencia de la cancelación excepcional por doctor después del inicio (D-24) |
| refund_entitlement | decimal(12,2) | sí |  |  | CK refund_entitlement >= 0 | Derecho calculado al cancelar a partir del pago verificado, redondeado con empates alejándose de cero (D-24); el cero se guarda, no nulo |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de agendamiento en UTC; origen del plazo de pago |

### cancellation_request

Solicitud del doctor para cancelar una cita, decidida por recepción (RN-08). Es un trámite asociado a la cita, no un octavo estado; a lo sumo una solicitud está pendiente por cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_request_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id | UQ filtered (appointment_id) where state = pending | Cita que el doctor pide cancelar |
| requested_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que solicita; debe ser el doctor asignado |
| reason | nvarchar(300) | no |  |  |  | Motivo dado por el doctor |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de la solicitud en UTC |
| state | varchar(10) | no | pending |  | CK state in (pending, approved, rejected) | Estado de la decisión |
| decided_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when state <> pending | Recepcionista que decidió |
| decided_at | datetime2(3) | sí |  |  | CK decided_at >= requested_at | Instante de la decisión en UTC; la aprobación antes del inicio cancela con estado 5 |
| decision_note | nvarchar(300) | sí |  |  |  | Nota registrada con la decisión; un rechazo deja la cita sin cambios |

### payment_reference

Línea de captura emitida para una cita al agendar (D-04): la referencia que el paciente paga en línea, su monto y su ventana de validez, que es igual al plazo de pago de la cita. Una referencia por cita; el proveedor emisor está abierto en P-01.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id | UQ uq_payment_reference_appointment | Cita que paga la referencia |
| reference_code | varchar(30) | no |  |  | UQ uq_payment_reference_code | Línea de captura impresa en el comprobante; nunca una credencial |
| amount | decimal(12,2) | no |  |  | CK amount > 0 | Monto a pagar, igual al precio congelado de la cita |
| currency | char(3) | no | MXN |  | CK currency = MXN | Moneda; un solo pago completo en MXN (propuesto) |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC |
| expires_at | datetime2(3) | no |  |  | CK expires_at > issued_at | Fin de la validez, igual al plazo de pago de la cita (D-24) |
| state | varchar(12) | no | issued |  | CK state in (issued, paid, expired, canceled) | Estado de la referencia; derivado de la cita pero guardado para la conciliación con el proveedor |
| provider_reference | varchar(60) | sí |  |  |  | Identificador asignado por el proveedor, si el proveedor elegido emite uno (P-01) |

### payment_provider_event

Toda notificación recibida del servicio de pago en línea (o del simulador etiquetado), guardada en crudo antes de cualquier decisión, con clave de deduplicación, la hora de pago del proveedor separada de las horas de recepción y verificación del sistema, el resultado de conciliación y quién o qué la resolvió, cuándo y con qué resultado financiero (D-24; PRN-04/PRN-09).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_provider_event_id | bigint | no | identity | PK |  | Llave sustituta |
| payment_reference_id | int | sí |  | FK → payment_reference.payment_reference_id |  | Referencia con la que se concilió el evento; nulo mientras no tenga correspondencia |
| dedup_key | varchar(100) | no |  |  | UQ uq_payment_provider_event_dedup | Identificador del evento del proveedor o clave de idempotencia; una clave repetida es un duplicado, nunca un segundo pago |
| provider_transaction_id | varchar(60) | sí |  |  |  | Identificador de transacción reportado por el proveedor |
| reference_code | varchar(30) | sí |  |  |  | Línea de captura según la reporta el proveedor |
| amount | decimal(12,2) | sí |  |  | CK amount is null or amount > 0 | Monto reportado por el proveedor |
| currency | char(3) | sí |  |  |  | Moneda reportada por el proveedor |
| provider_paid_at | datetime2(3) | sí |  |  |  | Hora de pago afirmada por el proveedor; nulo cuando falta o no es confiable, nunca se inventa (D-24) |
| received_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante en que el sistema recibió la notificación, en UTC |
| verified_at | datetime2(3) | sí |  |  | CK verified_at is null or verified_at >= received_at | Instante en que la evidencia se verificó en el servidor; se compara con el plazo (D-24) |
| raw_payload | nvarchar(max) | no |  |  |  | Notificación tal como se recibió, para auditoría y conciliación |
| match_result | varchar(12) | no | pending |  | CK match_result in (pending, matched, duplicate, late, unmatched, untrusted) | Resultado de conciliar el evento contra referencias y plazos |
| resolved_by_kind | varchar(10) | sí |  |  | CK resolved_by_kind in (system, account) | Si el sistema o una persona resolvió el evento |
| resolved_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when resolved_by_kind = account | Persona que resolvió un evento apartado (responsable de excepciones, P-07) |
| resolved_at | datetime2(3) | sí |  |  |  | Instante de resolución en UTC |
| resolution_outcome | varchar(20) | sí |  |  | CK resolution_outcome in (applied, refund_requested, discarded, pending_follow_up) | Resultado financiero de la resolución (D-24) |

### consultation_payment

Pago de consulta verificado que marcó la cita como pagada (estado 2). Exactamente uno por cita y uno por transacción del proveedor (PRN-04); el monto y las horas se copian del evento verificado.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_payment_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id | UQ uq_consultation_payment_appointment | Cita pagada |
| payment_reference_id | int | no |  | FK → payment_reference.payment_reference_id |  | Referencia que se pagó |
| payment_provider_event_id | bigint | no |  | FK → payment_provider_event.payment_provider_event_id | UQ uq_consultation_payment_event | Evento verificado que evidenció el pago |
| provider_transaction_id | varchar(60) | no |  |  | UQ uq_consultation_payment_transaction | Identificador de transacción del proveedor; un identificador repetido nunca es un segundo pago (PRN-04) |
| amount | decimal(12,2) | no |  |  | CK amount > 0 | Monto verificado en MXN |
| currency | char(3) | no | MXN |  |  | Moneda |
| provider_paid_at | datetime2(3) | no |  |  |  | Hora de pago del proveedor (D-24) |
| verified_at | datetime2(3) | no |  |  |  | Instante de verificación; debe ser en el plazo o antes para el estado 2 (D-24) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación de la fila en UTC |

### refund_request

Derecho a reembolso en línea creado por una cancelación o por un pago verificado no aplicado, con una clave de operación durable y el estado financiero de procesamiento. La ejecución mediante el mecanismo en línea elegido, los plazos y el responsable de excepciones siguen en P-07; ni caja ni recepción ejecutan reembolsos (RN-22).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| refund_request_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | Cita a la que pertenece el reembolso |
| consultation_payment_id | int | no |  | FK → consultation_payment.consultation_payment_id |  | Pago verificado que se reembolsa |
| operation_key | uniqueidentifier | no | newid() |  | UQ uq_refund_request_operation_key | Identificador durable de operación; un reintento con la misma clave devuelve la misma solicitud (PRN-04) |
| amount | decimal(12,2) | no |  |  | CK amount >= 0 | Derecho en MXN, redondeado a dos decimales con empates alejándose de cero (D-24) |
| origin | varchar(20) | no |  |  | CK origin in (patient_cancellation, doctor_cancellation, unapplied_payment) | Por qué procede el reembolso |
| state | varchar(12) | no | pending |  | CK state in (pending, processing, failed, completed) | Estado financiero de procesamiento; no es un estado de cita |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |
| executed_at | datetime2(3) | sí |  |  | CK present when state = completed | Instante en que el proveedor confirmó la ejecución |
| provider_refund_id | varchar(60) | sí |  |  |  | Identificador de reembolso del proveedor, la evidencia de ejecución |
| evidence_reference | nvarchar(200) | sí |  |  |  | Referencia a la evidencia conservada |
| failure_reason | nvarchar(300) | sí |  |  | CK present when state = failed | Motivo reportado en caso de falla |
| created_by_kind | varchar(10) | no | system |  | CK created_by_kind in (system, account) | Si el sistema o una persona creó la solicitud |
| created_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when created_by_kind = account | Recepcionista que aprobó una cancelación por doctor, cuando aplica |

### guardian_access_grant

Acceso con límite de tiempo para el adulto responsable verificado de un menor a la línea de captura y al estado de pago o reembolso de una cita, sin datos clínicos (D-24). Existe solo si se adopta PRN-12 (P-09); la línea de captura nunca es una credencial.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_access_grant_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | La única cita que cubre el acceso |
| patient_id | int | no |  | FK → patient.patient_id |  | Paciente menor; el adulto responsable proviene de las columnas de adulto responsable del paciente |
| guardian_contact | nvarchar(254) | no |  |  |  | Contacto verificado (correo o teléfono) al que se entregó el acceso |
| contact_verified_at | datetime2(3) | no |  |  |  | Instante en que recepción verificó el contacto |
| token_hash | varchar(255) | no |  |  | UQ uq_guardian_access_grant_token | Hash del token de acceso; el token nunca se guarda en claro |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC |
| expires_at | datetime2(3) | no |  |  | CK expires_at <= dateadd(hour, 24, issued_at) | Vencimiento dentro de 24 horas; la reemisión requiere un nuevo acceso tras verificar el contacto |
| revoked_at | datetime2(3) | sí |  |  |  | Instante de revocación, si se revocó antes del vencimiento |
| issued_by_account_id | int | no |  | FK → user_account.user_account_id |  | Recepcionista que emitió el acceso |

### medical_record

Un historial médico por paciente (S1): tipo de sangre y un marcador explícito de estado de alergias que distingue desconocido de sin alergias conocidas. Las alergias y los padecimientos previos son tablas hijas; el peso y la estatura se registran por consulta (IQ-04).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| medical_record_id | int | no | identity | PK |  | Identificador del historial médico impreso en los documentos clínicos |
| patient_id | int | no |  | FK → patient.patient_id | UQ uq_medical_record_patient | Paciente al que pertenece el historial |
| blood_type | varchar(3) | sí |  |  | CK blood_type in (A+, A-, B+, B-, AB+, AB-, O+, O-) | Tipo de sangre; nulo mientras no se registre |
| allergy_status | varchar(12) | no | unknown |  | CK allergy_status in (unknown, none_known, recorded) | Desconocido, sin alergias conocidas o alergias registradas en `patient_allergy` |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### patient_allergy

Alergias multivaluadas de un historial médico como versiones vinculadas: una corrección crea una fila nueva que referencia a la que sustituye y conserva los valores originales, autor, hora y motivo; las filas se desactivan, nunca se borran (D-24; PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_allergy_id | int | no | identity | PK |  | Llave sustituta |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id |  | Historial al que pertenece la alergia |
| description | nvarchar(200) | no |  |  |  | Alergia tal como se registró |
| recorded_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que registró esta versión |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
| is_active | bit | no | 1 |  |  | 0 cuando fue sustituida o desactivada; el contenido se conserva |
| inactivated_at | datetime2(3) | sí |  |  | CK present when is_active = 0 | Instante de desactivación en UTC |
| inactivation_reason | nvarchar(300) | sí |  |  | CK present when is_active = 0 | Por qué se desactivó o corrigió la versión |
| supersedes_patient_allergy_id | int | sí |  | FK → patient_allergy.patient_allergy_id |  | Versión que esta fila corrige; nulo en la primera versión |

### patient_condition

Padecimientos previos multivaluados de un historial médico, con el mismo patrón de versiones vinculadas que `patient_allergy` (D-24; PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_condition_id | int | no | identity | PK |  | Llave sustituta |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id |  | Historial al que pertenece el padecimiento |
| description | nvarchar(200) | no |  |  |  | Padecimiento previo tal como se registró |
| recorded_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que registró esta versión |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
| is_active | bit | no | 1 |  |  | 0 cuando fue sustituida o desactivada; el contenido se conserva |
| inactivated_at | datetime2(3) | sí |  |  | CK present when is_active = 0 | Instante de desactivación en UTC |
| inactivation_reason | nvarchar(300) | sí |  |  | CK present when is_active = 0 | Por qué se desactivó o corrigió la versión |
| supersedes_patient_condition_id | int | sí |  | FK → patient_condition.patient_condition_id |  | Versión que esta fila corrige; nulo en la primera versión |

### consultation

Encuentro clínico de una cita pagada (RF-11): instantes de inicio y cierre, mediciones, hallazgos, diagnóstico, tratamiento y observaciones; los servicios indicados durante ella están en `service_order` (D-25). Cerrar la consulta pasa la cita al estado 6 (RF-16); la escritura se permite desde el inicio programado hasta que termina la ventana de acceso (D-24).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id | UQ uq_consultation_appointment | Cita pagada que se atiende; una consulta por cita |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que atiende; debe ser el doctor de la cita |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id |  | Historial del paciente atendido |
| started_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de inicio en UTC; no antes del inicio programado (D-24) |
| closed_at | datetime2(3) | sí |  |  | CK closed_at is null or closed_at >= started_at | Instante de cierre; nulo mientras esté abierta |
| weight_kg | decimal(5,2) | sí |  |  | CK weight_kg is null or weight_kg > 0 | Peso medido en esta consulta (IQ-04) |
| height_cm | decimal(5,1) | sí |  |  | CK height_cm is null or height_cm > 0 | Estatura medida en esta consulta (IQ-04) |
| findings | nvarchar(max) | sí |  |  |  | Hallazgos clínicos de la visita (D-25) |
| diagnosis | nvarchar(max) | sí |  |  | CK required when closed_at is not null | Texto del diagnóstico |
| treatment | nvarchar(max) | sí |  |  | CK required when closed_at is not null | Texto del tratamiento |
| observations | nvarchar(max) | sí |  |  |  | Observaciones |

### consultation_addendum

Corrección razonada que el doctor tratante agrega después de cerrar la consulta; el texto original nunca se modifica y la adenda no otorga acceso más amplio al historial (D-24; PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_addendum_id | int | no | identity | PK |  | Llave sustituta |
| consultation_id | int | no |  | FK → consultation.consultation_id |  | Consulta cerrada que se corrige |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Autor; debe ser el doctor de la consulta |
| addendum_text | nvarchar(max) | no |  |  |  | Texto de la corrección |
| reason | nvarchar(300) | no |  |  |  | Motivo de la corrección |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### prescription

Receta emitida durante una consulta con los campos que enumera la fuente (RF-12). Los datos del doctor y del paciente se congelan al emitirla para que ediciones posteriores del perfil no alteren el documento; la inmutabilidad y la sustitución por una receta corregida son propuestas (PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_prescription_folio | Folio de la receta; el único valor que recepción puede ver, como referencia opaca (RN-14) |
| consultation_id | int | no |  | FK → consultation.consultation_id |  | Consulta que la emitió |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC (fecha de la receta) |
| doctor_name_snapshot | nvarchar(180) | no |  |  |  | Nombre del doctor tal como se imprimió |
| doctor_license_snapshot | varchar(20) | no |  |  |  | Cédula profesional tal como se imprimió |
| patient_name_snapshot | nvarchar(180) | no |  |  |  | Nombre del paciente tal como se imprimió |
| patient_age_years | tinyint | no |  |  | CK patient_age_years between 0 and 130 | Edad al emitir, congelada; nunca se recalcula |
| diagnosis | nvarchar(max) | no |  |  |  | Diagnóstico tal como se imprimió |
| treatment | nvarchar(max) | no |  |  |  | Tratamiento tal como se imprimió |
| observations | nvarchar(max) | sí |  |  |  | Observaciones tal como se imprimieron |
| supersedes_prescription_id | int | sí |  | FK → prescription.prescription_id |  | Receta que esta corrige (propuesto, PRN-14) |
| is_superseded | bit | no | 0 |  |  | 1 cuando una receta posterior corrige esta; el contenido permanece intacto |

### prescription_item

Medicamentos multivaluados de una receta: el texto tal como se imprimió, un enlace opcional al catálogo y las indicaciones. Una edición del catálogo nunca cambia una receta emitida.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_item_id | int | no | identity | PK |  | Llave sustituta |
| prescription_id | int | no |  | FK → prescription.prescription_id | UQ uq_prescription_item_line (prescription_id, line_number) | Receta a la que pertenece la línea |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden de la línea en el documento |
| medication_id | int | sí |  | FK → medication.medication_id |  | Referencia opcional al catálogo |
| medication_text | nvarchar(200) | no |  |  |  | Medicamento tal como se imprimió, independiente del catálogo |
| instructions | nvarchar(300) | no |  |  |  | Dosis e indicaciones tal como se imprimieron |

### service_order

Servicios adicionales indicados por el doctor asignado durante una consulta (D-25; RN-29). Una orden por consulta; es una indicación clínica guardada con los registros clínicos y el cajero nunca la lee (RN-31).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_order_id | int | no | identity | PK |  | Llave sustituta |
| consultation_id | int | no |  | FK → consultation.consultation_id | UQ uq_service_order_consultation | Consulta en la que se indicaron los servicios; una orden por consulta |
| state | varchar(10) | no | draft |  | CK state in (draft, issued, canceled) | Borrador mientras la consulta está abierta; emitida al cierre; cancelada solo antes de la emisión (propuesto, PRN-16; P-19) |
| issued_at | datetime2(3) | sí |  |  | CK present when state = issued | Instante de emisión en UTC, igual al cierre de la consulta |
| clinical_note | nvarchar(500) | sí |  |  |  | Nota del doctor sobre los servicios indicados; nunca se muestra al cajero (RN-31) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### service_order_item

Servicios multivaluados de una orden de servicios: una fila por servicio indicado con su cantidad e indicación clínica.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_order_item_id | int | no | identity | PK |  | Llave sustituta |
| service_order_id | int | no |  | FK → service_order.service_order_id | UQ uq_service_order_item (service_order_id, service_id) | Orden a la que pertenece el renglón |
| service_id | smallint | no |  | FK → service.service_id | Cross-table rule: the service is general or linked to the consultation's specialty in specialty_service, enforced by the indication procedure | Servicio indicado del catálogo general o de especialidad (PRN-15) |
| quantity | smallint | no | 1 |  | CK quantity > 0 | Número de veces que se indica el servicio |
| indication | nvarchar(300) | sí |  |  |  | Indicación clínica de este servicio; nunca se copia a la orden de pago (RN-31) |

### payment_order

Orden de pago pendiente preparada por el sistema al cierre de la consulta para caja (D-25; RN-30): los servicios indicados y los medicamentos recetados que el paciente comprará, con los datos que la venta necesita y sin contenido clínico (RN-31). El costo de la consulta nunca se incluye (RN-22). Los valores del ciclo de vida son propuestas (PRN-16; P-18/P-19).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_order_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_payment_order_folio | Referencia de la orden impresa para el paciente y capturada por el cajero |
| consultation_id | int | no |  | FK → consultation.consultation_id | UQ uq_payment_order_consultation | Consulta que produjo la orden; la vista del cajero nunca une la fila de la consulta |
| patient_id | int | no |  | FK → patient.patient_id |  | Paciente que pagará; el cajero ve solo nombre e identificador |
| patient_name_snapshot | nvarchar(180) | no |  |  |  | Nombre del paciente tal como se imprimió en la orden |
| state | varchar(10) | no | pending |  | CK state in (pending, paid, canceled, expired) | pending hasta que se finaliza la venta que la cobra; cancelada por recepción con motivo o vencida tras el periodo de vigencia (propuesto, PRN-16; P-19) |
| total_amount | decimal(12,2) | no |  |  | CK total_amount >= 0 | Suma de las líneas al emitir; referencia congelada para el cajero |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC, al cierre de la consulta |
| expires_at | datetime2(3) | sí |  |  | CK expires_at is null or expires_at > issued_at | Límite de vigencia, 30 días propuestos (PRN-16; P-19) |
| closed_at | datetime2(3) | sí |  |  | CK present when state <> pending | Instante en que la orden dejó el estado pendiente |
| close_reason | nvarchar(300) | sí |  |  | CK present when state = canceled | Motivo registrado por recepción para una cancelación |

### payment_order_item

Líneas de una orden de pago pendiente: exactamente un servicio, proveniente de la orden de servicios, o un medicamento, proveniente de la receta, con cantidad y el precio de catálogo congelado al emitir. Las líneas de medicamentos son opcionales hasta que se decida P-18 (PRN-16).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_order_item_id | int | no | identity | PK |  | Llave sustituta |
| payment_order_id | int | no |  | FK → payment_order.payment_order_id | UQ uq_payment_order_item_line (payment_order_id, line_number) | Orden a la que pertenece la línea |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden en el documento |
| service_id | smallint | sí |  | FK → service.service_id | CK exactly one of service_id, medication_id is present | Servicio por pagar, cuando aplica |
| medication_id | int | sí |  | FK → medication.medication_id |  | Medicamento por comprar, cuando aplica |
| service_order_item_id | int | sí |  | FK → service_order_item.service_order_item_id | CK present when service_id is present | Renglón de la orden de servicios que originó la línea |
| prescription_item_id | int | sí |  | FK → prescription_item.prescription_item_id | CK present when medication_id is present | Renglón de la receta que originó la línea; el cajero ve medicamento y cantidad, nunca las indicaciones |
| description_snapshot | nvarchar(200) | no |  |  |  | Nombre del artículo tal como se imprimió; sin dosis ni indicación clínica (RN-31) |
| quantity | int | no |  |  | CK quantity > 0 | Número de servicios, o cantidad del medicamento en su unidad vendible (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio de catálogo congelado al emitir; un cambio de precio posterior conserva este valor (propuesto, PRN-16; P-19) |
| is_optional | bit | no | 0 |  |  | 1 cuando el cajero puede retirar la línea a petición del paciente; líneas de medicamentos hasta que se decida P-18, líneas de servicios 0 |

### sale

Venta de caja de medicamentos y servicios adicionales a un paciente registrado o a un cliente ocasional con nombre (RN-16; RN-22). Una venta es borrador hasta el cobro; una venta finalizada nunca se edita y los errores se vuelven incidencias (D-24). Una venta puede cobrar una orden de pago pendiente (D-25) o ser independiente para un cliente ocasional.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | identity | PK |  | Llave sustituta |
| receipt_folio | varchar(20) | sí |  |  | UQ uq_sale_receipt_folio filtered where not null; CK present when state = finalized | Folio del ticket de venta, asignado al finalizar |
| cashier_account_id | int | no |  | FK → user_account.user_account_id |  | Cajero que registra la venta |
| patient_id | int | sí |  | FK → patient.patient_id | CK exactly one of patient_id, customer_name is present | Paciente registrado que compra, cuando aplica |
| customer_name | nvarchar(150) | sí |  |  |  | Nombre del cliente ocasional cuando no hay registro de paciente |
| payment_order_id | int | sí |  | FK → payment_order.payment_order_id | UQ uq_sale_payment_order filtered where not null | Orden de pago pendiente que esta venta cobra, cuando parte de una; finalizar la venta marca la orden como pagada; las ventas a clientes ocasionales no tienen ninguna (RN-16; D-25) |
| state | varchar(10) | no | draft |  | CK state in (draft, finalized) | Borrador hasta que se cobra el pago (D-24) |
| total_amount | decimal(12,2) | sí |  |  | CK present when state = finalized; CK total_amount >= 0 | Total congelado al finalizar; es igual a la suma de las líneas |
| finalized_at | datetime2(3) | sí |  |  | CK present when state = finalized | Instante de cobro en UTC |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación del borrador en UTC |

### sale_line

Línea de una venta: exactamente un medicamento o un servicio, la cantidad en la unidad vendible y el precio unitario congelado al momento de la venta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_line_id | int | no | identity | PK |  | Llave sustituta |
| sale_id | int | no |  | FK → sale.sale_id | UQ uq_sale_line_number (sale_id, line_number) | Venta a la que pertenece la línea |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden en el ticket |
| medication_id | int | sí |  | FK → medication.medication_id | CK exactly one of medication_id, service_id is present | Medicamento vendido, cuando aplica |
| service_id | smallint | sí |  | FK → service.service_id |  | Servicio vendido, cuando aplica |
| quantity | int | no |  |  | CK quantity > 0 | Cantidad en la unidad vendible del medicamento, o número de servicios (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio por unidad congelado al momento de la venta |

### stock_movement

Registro inmutable de todo cambio en las existencias de un medicamento, en su unidad vendible: entradas y ajustes del administrador, y descuentos producidos por ventas finalizadas. El saldo en caché de `medication` se concilia contra estas filas (propuesto, PRN-03).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| stock_movement_id | bigint | no | identity | PK |  | Llave sustituta |
| medication_id | int | no |  | FK → medication.medication_id |  | Medicamento movido |
| movement_type | varchar(12) | no |  |  | CK movement_type in (entry, sale, adjustment) | Tipo de movimiento |
| quantity | int | no |  |  | CK quantity <> 0; CK quantity > 0 when movement_type = entry; CK quantity < 0 when movement_type = sale | Cantidad con signo en unidades vendibles |
| sale_line_id | int | sí |  | FK → sale_line.sale_line_id | CK present when movement_type = sale | Línea de venta que consumió existencias |
| reason | nvarchar(300) | sí |  |  | CK present when movement_type = adjustment | Motivo explícito de los ajustes |
| created_by_kind | varchar(10) | no |  |  | CK created_by_kind in (system, account) | Sistema para los descuentos por venta; cuenta para entradas y ajustes |
| created_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when created_by_kind = account | Administrador que registró la entrada o el ajuste |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del movimiento en UTC |

### sale_incident

Error reportado sobre una venta finalizada para revisión del administrador (D-24). Registrar una incidencia no cambia dinero ni existencias; el flujo de reversión financiera sigue abierto en P-07.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_incident_id | int | no | identity | PK |  | Llave sustituta |
| sale_id | int | no |  | FK → sale.sale_id |  | Venta finalizada a la que se refiere la incidencia |
| reported_by_account_id | int | no |  | FK → user_account.user_account_id |  | Cajero que la reportó |
| reported_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del reporte en UTC |
| description | nvarchar(500) | no |  |  |  | Qué salió mal |
| review_state | varchar(12) | no | open |  | CK review_state in (open, reviewed, closed) | Estado de la revisión |
| reviewed_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when review_state <> open | Administrador que la revisó |
| reviewed_at | datetime2(3) | sí |  |  |  | Instante de la revisión en UTC |
| review_outcome | nvarchar(500) | sí |  |  |  | Resultado registrado por el administrador |

### appointment_status_log

Bitácora de estados de cita con los campos que exige la fuente (S1 p. 4) más estado anterior y nuevo, actor y motivo. Solo inserción y consulta; ningún rol puede actualizar ni borrar filas (RN-17).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_status_log_id | bigint | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | Cita cuyo estado cambió |
| appointment_folio | varchar(20) | no |  |  |  | Folio de la cita, instantánea |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Fecha y hora del movimiento en UTC |
| old_status_id | tinyint | sí |  | FK → appointment_status.appointment_status_id |  | Estado anterior; nulo al crear |
| new_status_id | tinyint | no |  | FK → appointment_status.appointment_status_id |  | Estado de cita resultante |
| appointment_start_at | datetime2(3) | no |  |  |  | Fecha y hora de la cita, instantánea |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Identificador de especialidad, instantánea |
| price | decimal(12,2) | no |  |  | CK price >= 0 | Costo de la cita, instantánea |
| cancellation_policy_id | smallint | no |  | FK → cancellation_policy.cancellation_policy_id |  | Política de cancelación aplicada, instantánea |
| refunded_amount | decimal(12,2) | no | 0 |  | CK refunded_amount >= 0 | Derecho a devolución registrado con el cambio; el cero se guarda explícitamente |
| actor_kind | varchar(12) | no |  |  | CK actor_kind in (patient, doctor, receptionist, system) | Quién realizó el cambio; sistema para la verificación de pago y el vencimiento |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta que realizó el cambio |
| reason | nvarchar(300) | sí |  |  |  | Motivo registrado con cancelaciones y resoluciones |

### consultation_history_log

Bitácora de historial de consulta doctor–paciente con los campos que exige la fuente (S1 p. 4), escrita en los resultados de consulta y en las decisiones sobre solicitudes de cancelación. La referencia de la receta es un valor opaco para recepción (RN-14). Solo inserción y consulta (RN-17).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_history_log_id | bigint | no | identity | PK |  | Identificador del historial |
| actor_kind | varchar(12) | no |  |  | CK actor_kind in (patient, doctor, receptionist, system) | Usuario que realiza la acción |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta del actor |
| client_ip | varchar(45) | sí |  |  |  | Máquina o dirección IP, opcional en la fuente |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | Cita involucrada |
| appointment_folio | varchar(20) | no |  |  |  | Folio de la cita, instantánea |
| appointment_date | date | no |  |  |  | Fecha de la cita en hora local del hospital, instantánea |
| appointment_time | time(0) | no |  |  |  | Hora de la cita en hora local del hospital, instantánea |
| patient_id | int | no |  | FK → patient.patient_id |  | Identificador del paciente |
| prescription_folio | varchar(20) | sí |  |  |  | Folio de la receta, opaco para recepción |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Identificador del doctor |
| consultation_outcome | varchar(20) | no |  |  | CK consultation_outcome in (completed, no_show, canceled_by_doctor, request_rejected) | Estado de la consulta; la fuente nombra atendida y no acudió, los otros dos registran el trámite de cancelación |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad, instantánea |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id |  | Consultorio, instantánea |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
