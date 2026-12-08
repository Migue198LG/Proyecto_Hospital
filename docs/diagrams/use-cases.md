# Use-case model

Status: v2.0, 2026-12-03. Reconstruction of the hospital management system's use-case model from the specification sheets: the specifications were written and validated first, and the views were generated afterwards. It replaces v1.0 of 2026-12-01. The sheets follow the team's use-case specification format (name, actor, description, precondition, basic flow with Actor and System columns, alternate flows, and postcondition), extended with trigger, rules, and evidence. The editable draw.io sources are in `espanol/diagramas/casos-de-uso-es/casos-de-uso-completo-es.xml` (one page per view); these tables prevail over the XML.

## 1. Diagnosis of the previous model

| Finding | Status | Evidence | Resolution |
| --- | --- | --- | --- |
| Too much detail in a single figure | Confirmed | The previous diagram had 65 use cases, 8 actors, and 12 relationships on one page; the associations of Paciente and Recepcionista crossed other lines. | An overview with the main goals and six views per area, plus one view of the appointment cycle that crosses areas. A use case keeps its ID in every view. |
| Contradiction in CU-04 «Verificar acceso desde la red del hospital» (Check access from the hospital network) | Confirmed | CU-04 was associated with Usuario, which generalizes Paciente. D-41: «Patient-facing functions stay reachable from the Internet»; the restriction belongs to staff (D-03; D-09; D-122). In the code the server checks it (requireHospitalNetwork) only on staff routes. | CU-04 stops being a use case and becomes the restriction R-RED, documented as a precondition and as alternate flow *a in every staff sheet. Usuario keeps only Log in and Log out. |
| Mix of goals, screens, and internal checks | Confirmed | CU-05, CU-28, CU-46, and CU-55 were home screens; CU-39, CU-40, CU-43, CU-47, CU-49, CU-51, and CU-52 were steps without a result of their own; CU-21 and CU-24 split a single goal. | Screens removed; steps moved into the flows of their use case; use cases renamed with a verb and an object according to their result. The queries that deliver useful information are kept (CU-11, CU-14, CU-18, CU-19, CU-41, CU-54, CU-60). |
| «extend» relationships that described navigation | Confirmed | Paying (CU-10), cancelling (CU-13), and viewing the prescription (CU-12) were modeled as «extend» of Consultar mis citas because their button is in the detail view. Each one has its own trigger, precondition, and result. | They are associated directly with the Paciente. Only one extension holds: Pagar la cita en línea extends Agendar cita at the «Comprobante» (receipt) point (step 7) when the patient decides to pay at that moment; Agendar cita reaches its goal without paying. No «include» held: they were steps or variants of the same flow, which are now in the sheets. |
| Actor «Reloj del sistema» (System clock) without a justified boundary | Confirmed | There is no external service: the system itself compares the time with the deadlines. The second-submission code applies the payment expiry inside usp_agendar_cita (usp_vencer_citas), not with a timer; RT-02 to RT-04 are not implemented yet. | The actor is removed; the four rules stay as time events RT-01 to RT-04 with condition and effect, cited in the sheets they affect. |

## 2. Actors

| Actor | Description |
| --- | --- |
| Visitante | Person without a session on the public site. |
| Usuario | Abstract actor: every person with an account (Paciente, Médico, Recepcionista, Cajero, Administrador). It takes part only in Log in and Log out, which make sense for the five roles. |
| Paciente | Patient with an account; also acts as the guardian of their linked minors (D-34; D-67). From any network. |
| Médico | All functions only on site, from the hospital network (D-41; D-122). |
| Recepcionista | Registers people, arrivals, and service purchases; never collects money or sees clinical content (D-35). Hospital network only. |
| Cajero | Sells medications and collects the service purchases that reception registers; never consultations (D-04; D-119). Hospital network only. |
| Administrador | Maintains reception accounts and the catalogs and reads the hospital's data (D-47; D-42). Hospital network only. |

The «Reloj del sistema» is no longer an actor: the system itself controls time, and its effects are the time rules of section 5.

## 3. Access restriction

| ID | Restriction | Applies to | Who checks it and how | Source |
| --- | --- | --- | --- | --- |
| R-RED | Access only from the hospital network | All functions of Médico, Recepcionista, Cajero, and Administrador, including their login. Never those of the Paciente or the Visitante, who answer from the Internet with authentication. | The application server checks it before reading data (requireHospitalNetwork middleware in app/server/network.ts, applied to all staff routes in app/server/routes/staff.ts; HOSPITAL_NETWORK_CIDRS list, closed if empty). A remote VPN does not count as presence. | D-03; D-09; D-41; D-122 |

## 4. Catalog

| ID | Use case | Area | Primary actor | Expected result |
| --- | --- | --- | --- | --- |
| CU-01 | Create a patient account (Crear cuenta de paciente) | System access (Acceso al sistema) | Visitante | The visitor obtains an adult patient account with which they can log in. |
| CU-02 | Log in (Iniciar sesión) | System access (Acceso al sistema) | Usuario | The user obtains an active session with the permissions of their role. |
| CU-03 | Log out (Cerrar sesión) | System access (Acceso al sistema) | Usuario | The user's session ends and can no longer be used. |
| CU-06 | Update my data (Actualizar mis datos) | Patient portal (Portal del paciente) | Paciente | The patient has their telephone, gender, sign-in e-mail, or password updated. |
| CU-07 | Add or link a minor (Agregar o vincular un menor) | Patient portal (Portal del paciente) | Paciente | The guardian is linked to a minor and can book and view on their behalf. |
| CU-08 | Unlink a minor (Desvincular a un menor) | Patient portal (Portal del paciente) | Paciente | The guardian stops managing the minor. |
| CU-09 | Book an appointment (Agendar cita) | Patient portal (Portal del paciente) | Paciente | The patient obtains an appointment with a folio for themselves or a linked minor, with the slot reserved and the payment reference (línea de captura) to pay for it. |
| CU-10 | Pay the appointment online (Pagar la cita en línea) | Patient portal (Portal del paciente) | Paciente | The appointment is paid and confirmed. |
| CU-11 | View my appointments (Consultar mis citas) | Patient portal (Portal del paciente) | Paciente | The patient knows the status, date, doctor, and place of their appointments and those of their minors. |
| CU-12 | Download the prescription (Descargar la receta) | Patient portal (Portal del paciente) | Paciente | The patient obtains the PDF of their issued prescription. |
| CU-13 | Cancel an appointment (Cancelar una cita) | Patient portal (Portal del paciente) | Paciente | The appointment is cancelled and, if applicable, the refund is generated according to the notice given. |
| CU-14 | View my refunds (Consultar mis reembolsos) | Patient portal (Portal del paciente) | Paciente | The patient knows the amount and status of each refund. |
| CU-15 | Choose a follow-up or a refund for an incomplete consultation (Elegir seguimiento o reembolso de una consulta incompleta) | Patient portal (Portal del paciente) | Paciente | The patient records their choice: a free follow-up appointment or the 100% refund. |
| CU-16 | Book a free appointment (Agendar cita sin costo) | Patient portal (Portal del paciente) | Paciente | The patient obtains the free follow-up appointment for an incomplete consultation, already confirmed. |
| CU-17 | Buy services online (Comprar servicios en línea) | Patient portal (Portal del paciente) | Paciente | The patient obtains paid services with a date and time in the corresponding laboratory. |
| CU-18 | View my services and results (Consultar mis servicios y resultados) | Patient portal (Portal del paciente) | Paciente | The patient knows the status of their services and downloads the generated results. |
| CU-19 | View the agenda (Consultar la agenda) | Medical care (Atención médica) | Médico | The doctor knows which consultations are pending today and during the week, which have an arrival, and which must be closed. |
| CU-20 | Attend the consultation and issue the prescription (Atender la consulta y emitir la receta) | Medical care (Atención médica) | Médico | The consultation is closed with a final prescription issued and the appointment attended. |
| CU-22 | Declare the consultation incomplete (Declarar la consulta incompleta) | Medical care (Atención médica) | Médico | The consultation that could not be completed becomes incomplete and the patient receives a case to choose a follow-up or a refund. |
| CU-23 | View the patient's medical record (Consultar el expediente del paciente) | Medical care (Atención médica) | Médico | The doctor knows the patient's history, allergies, conditions, prescriptions, and results. |
| CU-25 | View issued prescriptions (Consultar recetas emitidas) | Medical care (Atención médica) | Médico | The doctor reviews the prescriptions they issued. |
| CU-26 | Request the cancellation of an appointment (Solicitar la cancelación de una cita) | Medical care (Atención médica) | Médico | A cancellation request is recorded that reception will resolve before the start. |
| CU-27 | Update my profile (Actualizar mi perfil) | Medical care (Atención médica) | Médico | The doctor has their contact e-mail and telephone or their password updated. |
| CU-29 | Register a patient (Registrar un paciente) | Reception (Recepción) | Recepcionista | The person is registered as a patient (an adult, or a minor with their guardian). |
| CU-30 | View the administrative record (Consultar el expediente administrativo) | Reception (Recepción) | Recepcionista | The receptionist obtains a patient's administrative data, without clinical content. |
| CU-31 | Book an appointment on the patient's behalf (Agendar cita a nombre del paciente) | Reception (Recepción) | Recepcionista | The patient present obtains an appointment booked by reception, pending online payment. |
| CU-32 | Deactivate or reactivate a patient (Desactivar o reactivar a un paciente) | Reception (Recepción) | Recepcionista | The patient becomes inactive (unable to book) or active again. |
| CU-33 | Register staff (Registrar personal) | Reception (Recepción) | Recepcionista | A doctor, receptionist, cashier, or technician is registered with their institutional identifier. |
| CU-34 | Correct the doctor's record and working schedule (Corregir la ficha y la jornada del médico) | Reception (Recepción) | Recepcionista | The doctor's sensitive data and working schedule are corrected going forward. |
| CU-35 | Deactivate or reactivate staff (Desactivar o reactivar personal) | Reception (Recepción) | Recepcionista | The doctor, cashier, or technician becomes inactive or active again. |
| CU-36 | Resolve a doctor's cancellation request (Resolver una solicitud de cancelación del médico) | Reception (Recepción) | Recepcionista | The request is approved (appointment cancelled with a 100% refund) or rejected, before the start. |
| CU-37 | Cancel an appointment on the patient's behalf (Cancelar una cita a nombre del paciente) | Reception (Recepción) | Recepcionista | The present patient's appointment is cancelled with the refund the policy sets. |
| CU-38 | Register the arrival (Registrar la llegada) | Reception (Recepción) | Recepcionista | The arrival of the patient or customer is registered so that the consultation or service can take place. |
| CU-41 | View the detail of an appointment or service (Consultar el detalle de una cita o servicio) | Reception (Recepción) | Recepcionista | The receptionist knows the administrative data and the status history of an appointment or service. |
| CU-42 | Register the purchase of services (Registrar la compra de servicios) | Reception (Recepción) | Recepcionista | A service purchase is registered with a date and time, ready for the cashier to collect. |
| CU-44 | Declare a consultation in progress incomplete (Declarar incompleta una consulta en curso) | Reception (Recepción) | Recepcionista | A consultation in progress that the doctor cannot declare becomes incomplete with an administrative reason. |
| CU-45 | Book a free appointment on the patient's behalf (Agendar cita sin costo a nombre del paciente) | Reception (Recepción) | Recepcionista | The present patient obtains their free follow-up appointment booked by reception. |
| CU-48 | Sell medications (Vender medicamentos) | Cash desk (Caja) | Cajero | The buyer receives the medications, the sale is collected, and the stock is deducted. |
| CU-50 | Collect a service purchase (Cobrar la compra de servicios) | Cash desk (Caja) | Cajero | The service purchase registered by reception is paid and the service enabled to be performed. |
| CU-53 | View and reprint receipts (Consultar y reimprimir tickets) | Cash desk (Caja) | Cajero | The cashier obtains the copy of an issued receipt. |
| CU-54 | View stock (Consultar existencias) | Cash desk (Caja) | Cajero | The cashier knows how many units there are of each medication. |
| CU-56 | Manage reception accounts (Administrar cuentas de recepción) | Administration (Administración) | Administrador | A receptionist account is created, deactivated, or reactivated. |
| CU-57 | Manage specialties, prices, and rooms (Administrar especialidades, precios y consultorios) | Administration (Administración) | Administrador | The catalog of specialties and rooms is updated for new bookings. |
| CU-58 | Manage medications and stock (Administrar medicamentos y existencias) | Administration (Administración) | Administrador | The medication catalog and its stock are updated. |
| CU-59 | Manage the service catalog (Administrar el catálogo de servicios) | Administration (Administración) | Administrador | The service catalog is updated. |
| CU-60 | View audit logs (Consultar bitácoras) | Administration (Administración) | Administrador | The administrator knows who did what and when. |
| CU-61 | View hospital records (Consultar expedientes del hospital) | Administration (Administración) | Administrador | The administrator views the hospital's data, except consultations in progress or incomplete ones. |

## 5. Time rules

The system itself applies them when the condition is met; there is no external actor. Each one is cited in the sheets it affects.

| ID | Before | Event | Condition | Effect | Evidence |
| --- | --- | --- | --- | --- | --- |
| RT-01 | CU-62 | Payment deadline expiry | 8 hours pass since an appointment in status 1 was booked without payment. | The appointment moves to status 3 «Cancelada por falta de pago» (Cancelled for non-payment), the payment reference (línea de captura) to expired, the slot is released, and it is recorded in the audit log with actor «system». | Document: RN-06 says it expires at 8 hours. Code (second submission): usp_vencer_citas has no clock of its own; it runs when booking (usp_agendar_cita) for the affected doctor, patient, and room, so the effect applies at the next booking that touches them. The views filter by fecha_limite_pago, so an expired slot is no longer shown as occupied. |
| RT-02 | CU-63 | «No acudió» (No-show) at 15 minutes | 15 minutes pass from the start of an appointment in status 2 with no arrival registered and no consultation started (or of a service with no arrival). | The appointment moves to status 7 «No acudió» with no refund; the service becomes «No acudió» with no result. | D-83; D-131. Not yet implemented in the code. |
| RT-03 | CU-64 | End of the 24-hour clinical window | 24 hours pass from the start of a consultation still in progress and not declared. | The prescription becomes incomplete, the appointment moves to status 8, and the incomplete-consultation case is opened with the reason «no se cerró dentro de la ventana» (not closed within the window). | D-57; D-81. Not yet implemented. |
| RT-04 | CU-65 | End of the service hour | The hour of a service with a registered arrival ends. | The service becomes «Realizado» (Performed) and its simulated result (report and chart) is generated. | D-48; D-83. Not yet implemented. |

## 6. Relationships between use cases

| Type | From | To | Extension point | Condition |
| --- | --- | --- | --- | --- |
| «extend» | CU-10 | CU-09 | Comprobante (step 7) | the patient chooses to pay now |

There are no «include» relationships: the shared behaviors were steps of the same flow and are in the sheets. The generalization Usuario ← Paciente, Médico, Recepcionista, Cajero, Administrador inherits only CU-02 and CU-03.

## 7. Sheets

### System access (Acceso al sistema)

#### CU-01 Create a patient account (Crear cuenta de paciente)

| Field | Content |
| --- | --- |
| Goal | The visitor obtains an adult patient account with which they can log in. |
| Actors | Visitante |
| Trigger | The visitor chooses «Crear cuenta» on the public site. |
| Preconditions | The visitor has no session started. |
| Screens | UI-C02 Crear cuenta de paciente |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Crear cuenta». | Shows the form: CURP, name, date of birth, gender, telephone, e-mail, password, and optional health data. |
| 2 | Enters the data and submits. | Validates the format, that the CURP and the e-mail do not belong to another account, and that the person is of legal age. |
| 3 | — | Creates the patient, their record, and the account with the password stored as a hash, and records the account event. |
| 4 | — | Confirms the creation and leads to Log in. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 2a | The CURP or the e-mail already exist | Shows «Ya existe una cuenta con este correo» or the notice that the CURP is registered | Returns to step 2 |
| 2b | The person is a minor | Indicates that a minor is registered by their guardian (CU-07) or by reception (CU-29) | Ends without changes |
| 2c | Incomplete data or data with an invalid format | Marks the fields | Returns to step 2 |

Postconditions: An active adult patient exists with a record and an account with the Paciente role. The account-creation event is recorded.

Rules and evidence: RF-02; D-60 (unique CURP); D-64; RNF-06 (hash); D-124 (reception also registers adults).

#### CU-02 Log in (Iniciar sesión)

| Field | Content |
| --- | --- |
| Goal | The user obtains an active session with the permissions of their role. |
| Actors | Usuario |
| Trigger | The user chooses «Iniciar sesión». |
| Preconditions | The user has an active account. |
| Screens | UI-C01 Iniciar sesión |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Enters their identifier (the patient's e-mail or the staff's institutional username) and password. | Validates the credentials against the stored hash. |
| 2 | — | Identifies the account's role; if it is staff, checks that the request comes from the hospital network (R-RED). |
| 3 | — | Creates the session, records the event, and shows the role's home screen. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | Incorrect credentials | Shows a generic message without saying which datum failed and records the attempt | Returns to step 1 |
| 1b | Deactivated account | Rejects access with a generic message | Ends without a session |
| 2a | Staff account outside the hospital network | Rejects with «Disponible solo desde la red del hospital» | Ends without a session |

Postconditions: An active session exists, associated with the account and its role. The login or the failed attempt is recorded.

Rules and evidence: RF-01; D-27 (identifiers); D-41 (network); D-65. The business use cases do not include this one: having a session is their precondition.

#### CU-03 Log out (Cerrar sesión)

| Field | Content |
| --- | --- |
| Goal | The user's session ends and can no longer be used. |
| Actors | Usuario |
| Trigger | The user chooses «Cerrar sesión» in the header. |
| Preconditions | There is an active session. |
| Screens | Header of all screens |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Cerrar sesión». | Invalidates the session on the server and records the event. |
| 2 | — | Shows the login screen. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | The session had already expired | Shows the login screen | Ends |

Postconditions: The session is invalidated on the server.

Rules and evidence: D-65.

### Patient portal (Portal del paciente)

#### CU-06 Update my data (Actualizar mis datos)

| Field | Content |
| --- | --- |
| Goal | The patient has their telephone, gender, sign-in e-mail, or password updated. |
| Actors | Paciente |
| Trigger | The patient opens «Mis datos». |
| Preconditions | Patient session started. |
| Screens | UI-P02 Mis datos |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens «Mis datos». | Shows their data; name, date of birth, and CURP are read-only. |
| 2 | Edits telephone or gender, or in «Correo y contraseña» enters their current password with the new e-mail or the new password and its confirmation. | Validates the data and the current password. |
| 3 | Confirms. | Saves the change through a stored procedure and records the account event. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 2a | Incorrect current password | Rejects the change | Returns to step 2 |
| 2b | The new e-mail already belongs to another account | Shows «Ya existe una cuenta con este correo» | Returns to step 2 |
| 2c | Wants to correct name, date of birth, or CURP | Indicates that they are corrected at reception | Ends without changes |

Postconditions: The editable data are updated; a new e-mail becomes their sign-in identifier. The event is in the account audit log.

Rules and evidence: D-63; D-64; RNF-06; D-51.

#### CU-07 Add or link a minor (Agregar o vincular un menor)

| Field | Content |
| --- | --- |
| Goal | The guardian is linked to a minor and can book and view on their behalf. |
| Actors | Paciente |
| Trigger | The guardian chooses «Agregar o vincular menor» in «Mis menores». |
| Preconditions | Patient session started. |
| Screens | UI-P12 Mis menores |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Enters the minor's CURP. | Looks the CURP up among the patients. |
| 2 | Enters name, date of birth, gender, relationship, and optional health data. | Validates that the person is under 18. |
| 3 | Confirms. | Creates the minor patient (if they did not exist) and the link with the guardian; shows them in «Mis menores». |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | The CURP is already linked to another guardian | Shows «Este menor ya está vinculado a otro tutor» | Ends without changes |
| 1b | The CURP belongs to a minor this guardian unlinked earlier | Creates the link again without asking for the data again | Continues at step 3 |
| 2a | The person is of legal age | Rejects the registration | Ends without changes |

Postconditions: The minor has exactly one active guardian, who is this patient.

Rules and evidence: D-34; D-60; D-67.

#### CU-08 Unlink a minor (Desvincular a un menor)

| Field | Content |
| --- | --- |
| Goal | The guardian stops managing the minor. |
| Actors | Paciente |
| Trigger | The guardian chooses «Desvincular» in the minor's information. |
| Preconditions | Patient session started. The minor is linked to this guardian. |
| Screens | UI-P12 Información del menor |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Desvincular». | Asks for confirmation, explaining that they will lose access. |
| 2 | Confirms. | Ends the link and records it. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | The guardian cancels | Nothing changes | Ends |

Postconditions: The link is ended; the minor's record is kept. Only this guardian can link them again (CU-07, 1b).

Rules and evidence: D-133 (only the guardian unlinks); D-67.

#### CU-09 Book an appointment (Agendar cita)

| Field | Content |
| --- | --- |
| Goal | The patient obtains an appointment with a folio for themselves or a linked minor, with the slot reserved and the payment reference (línea de captura) to pay for it. |
| Actors | Paciente |
| Trigger | The patient chooses «Agendar cita». |
| Preconditions | Patient session started. |
| Screens | UI-P03 Persona, médico y horario; UI-P03 Revisión; UI-P04 Comprobante |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses who the appointment is for (themselves or a linked minor). | Lists the specialties allowed for that person's age (usp_listar_especialidades). |
| 2 | Chooses the specialty. | Lists the active doctors of the specialty who can attend that person. |
| 3 | Chooses doctor and date. | Shows the doctor's free slots between 48 hours and 3 months ahead (usp_horarios_doctor). |
| 4 | Chooses a slot. | Shows the review: person, doctor, room, date and time, price, and cancellation policy. |
| 5 | Confirms. | Validates all the rules again inside a transaction with a lock and reserves the slot (usp_agendar_cita). |
| 6 | — | Creates the appointment in status 1 «Agendada pendiente de pago» (Booked, pending payment) with folio, frozen price, payment reference (línea de captura), and an 8-hour payment deadline, and records the status in the audit log. |
| 7 | — | Shows the receipt with the folio, the payment reference, and the deadline. Extension point «Comprobante»: if the patient chooses to pay now, CU-10 runs. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | The minor turned 18 | Shows the notice to create their own account | Ends without changes |
| 3a | The doctor has no free slots in the period | Indicates it and suggests another date or another doctor | Returns to step 3 |
| 5a | Another user took the slot before confirming (51001) | Shows «El horario ya está ocupado» and refreshes the slots | Returns to step 3 |
| 5b | There is already a pending appointment with the same doctor (51005) | Shows the folio of that appointment | Ends without changes |
| 5c | The slot is now less than 48 hours away, more than 3 months away, or in the past (51003/51004) | Indicates it | Returns to step 3 |
| 5d | Outside the doctor's working schedule (51002) or age rule (51006) | Indicates it | Returns to step 2 |
| 5e | The patient or the doctor became inactive (51007/51008) | Indicates it | Ends without changes |
| 5f | The agenda is locked by another booking (51010) | Asks to try again | Returns to step 5 |

Postconditions: The appointment exists in status 1 and its slot is no longer offered to anyone else: it counts as booked from the confirmation, even if unpaid. If it is paid within 8 hours it moves to status 2 (CU-10); otherwise RT-01 cancels it for non-payment and releases the slot. In an exception nothing is created.

Rules and evidence: RF-05; RN-01; RN-06; D-69 (age); D-74; D-24 (8 h); code: espanol/DB/005_procedimientos.sql (usp_agendar_cita, errors 51001–51010), app/server/routes/appointments.ts.

#### CU-10 Pay the appointment online (Pagar la cita en línea)

| Field | Content |
| --- | --- |
| Goal | The appointment is paid and confirmed. |
| Actors | Paciente |
| Trigger | The patient chooses «Pagar» on the receipt or in the detail of an appointment pending payment. |
| Preconditions | Patient session started. The appointment is in status 1 and its 8-hour deadline has not expired. |
| Screens | UI-P04 Comprobante y pago; UI-P05 Detalle de cita |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Pagar». | Shows the amount and the payment reference (línea de captura). |
| 2 | Confirms the simulated payment. | Validates that the appointment is still in status 1 and within the deadline. |
| 3 | — | Records the online payment, marks the payment reference as paid, moves the appointment to status 2 «Pagada pendiente por atender» (Paid, pending attention), and records it in the audit log. |
| 4 | — | Shows the confirmation with the folio. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 2a | The deadline expired or the appointment is no longer pending | Indicates that the appointment was cancelled for non-payment | Ends without payment |
| 2b | The simulated payment fails | Indicates it; the appointment stays in status 1 | Returns to step 1 |

Postconditions: The appointment is in status 2 with its payment recorded. In an exception no payment is recorded.

Rules and evidence: RN-06; D-04 (online only, never at the cash desk); D-38 (simulated). It has its own start and result, which is why it is associated directly with the Paciente (to pay later from Mis citas); it also extends CU-09 at the «Comprobante» point (step 7) when the patient pays at that moment.

#### CU-11 View my appointments (Consultar mis citas)

| Field | Content |
| --- | --- |
| Goal | The patient knows the status, date, doctor, and place of their appointments and those of their minors. |
| Actors | Paciente |
| Trigger | The patient opens «Mis citas». |
| Preconditions | Patient session started. |
| Screens | UI-P05 Citas y detalle |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens «Mis citas» and filters by person or period. | Lists the appointments with folio, date, doctor, room, and status (vw_citas_paciente). |
| 2 | Opens an appointment. | Shows its detail and the actions its status allows. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | Has no appointments | Shows the empty state with «Agendar cita» | Ends |

Postconditions: Nothing changes; the patient obtained the information.

Rules and evidence: UI-P05; view vw_citas_paciente. The detail's actions (pay, cancel, view prescription) are use cases of their own: their button here is navigation, not «extend».

#### CU-12 Download the prescription (Descargar la receta)

| Field | Content |
| --- | --- |
| Goal | The patient obtains the PDF of their issued prescription. |
| Actors | Paciente |
| Trigger | The patient chooses «Ver receta» on an attended appointment. |
| Preconditions | Patient session started. The appointment is in status 6 «Atendida» (Attended) and its prescription was issued. |
| Screens | UI-P05 Receta emitida |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Ver receta». | Checks that the prescription belongs to the patient or to a linked minor and shows the prescription frozen at closure. |
| 2 | Chooses «Descargar PDF». | Generates the PDF from the issued prescription. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | The guardian no longer has access to the minor | Rejects the request | Ends |

Postconditions: The patient has the prescription as a PDF; the prescription does not change.

Rules and evidence: D-52; D-76 (no e-mail); D-120 (final prescription).

#### CU-13 Cancel an appointment (Cancelar una cita)

| Field | Content |
| --- | --- |
| Goal | The appointment is cancelled and, if applicable, the refund is generated according to the notice given. |
| Actors | Paciente |
| Trigger | The patient chooses «Cancelar» in the detail of an appointment. |
| Preconditions | Patient session started. The appointment is in status 1 or 2 and has not started. |
| Screens | UI-P06 Confirmar cancelación |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Cancelar». | Computes the notice t until the start and the percentage: 100% if t ≥ 48 h, 50% if 24 h ≤ t < 48 h, 0% if t < 24 h (fn_porcentaje_reembolso). |
| 2 | Confirms with the percentage in view. | Moves the appointment to status 4 «Cancelada por el paciente» (Cancelled by the patient), releases the slot, and records the audit log. |
| 3 | — | If the appointment was paid and the percentage is greater than 0, creates the online refund request. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | The appointment has already started (t ≤ 0) | Rejects the cancellation | Ends without changes |
| 2a | The patient does not confirm | Nothing changes | Ends |
| 3a | The appointment was in status 1 (unpaid) | Cancels with no refund and voids the payment reference | Ends |

Postconditions: The appointment is in status 4 and its slot is free. If applicable, a refund of the computed percentage exists, which the patient follows in CU-14.

Rules and evidence: RN-07; D-75; D-04 (online refund, never at the cash desk); function fn_porcentaje_reembolso. A use case of its own associated with the patient, not an «extend» of Consultar mis citas.

#### CU-14 View my refunds (Consultar mis reembolsos)

| Field | Content |
| --- | --- |
| Goal | The patient knows the amount and status of each refund. |
| Actors | Paciente |
| Trigger | The patient opens «Reembolsos». |
| Preconditions | Patient session started. |
| Screens | UI-P08 Seguimiento de reembolsos |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens «Reembolsos». | Lists their refunds with appointment, amount, origin, and processing status. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 1a | Has no refunds | Shows the empty state | Ends |

Postconditions: Nothing changes.

Rules and evidence: UI-P08; D-38; D-79.

#### CU-15 Choose a follow-up or a refund for an incomplete consultation (Elegir seguimiento o reembolso de una consulta incompleta)

| Field | Content |
| --- | --- |
| Goal | The patient records their choice: a free follow-up appointment or the 100% refund. |
| Actors | Paciente |
| Trigger | The patient opens the incomplete-consultation case of an appointment in status 8. |
| Preconditions | Patient session started. The appointment is in status 8 «Atención incompleta» (Incomplete care) with its case open. |
| Screens | UI-P13 Consulta incompleta |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens the case. | Shows the recorded reason and the two options; the follow-up option only within 48 hours from when the case was opened. |
| 2 | Chooses «Solicitar reembolso». | Immediately creates the refund of 100% of the original appointment's payment and closes the case. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 2a | Chooses «Agendar seguimiento» | Continues in CU-16 with the person and the specialty fixed | Ends this use case |
| 1a | 48 hours have passed | Disables the follow-up; only the refund remains, with no deadline | Continues at step 2 |

Postconditions: The choice is final: the case is closed with a refund or with a follow-up appointment.

Rules and evidence: D-57; D-79; D-80; D-81; D-82.

#### CU-16 Book a free appointment (Agendar cita sin costo)

| Field | Content |
| --- | --- |
| Goal | The patient obtains the free follow-up appointment for an incomplete consultation, already confirmed. |
| Actors | Paciente |
| Trigger | The patient chooses «Agendar seguimiento» in the case (CU-15). |
| Preconditions | Patient session started. An incomplete-consultation case exists that was opened less than 48 hours ago. |
| Screens | UI-P13 Consulta incompleta; UI-P03 |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Reviews the person and the specialty, both fixed, and the preselected original doctor. | Shows the free slots with the normal agenda rules. |
| 2 | Changes the doctor if they wish (same specialty) and chooses a slot. | Shows the review without a price. |
| 3 | Confirms. | Creates the appointment directly in status 2, with no payment reference, linked to the original appointment and to the case, and closes the case. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 3a | Slot occupied at confirmation | Indicates it | Returns to step 1 |
| 3b | The 48 hours have passed | Rejects; only the refund remains | Ends without changes |

Postconditions: The follow-up appointment exists in status 2 with no charge; the case is closed.

Rules and evidence: D-80; D-82; RN-01. A no-charge variant of CU-09; it has a different precondition and result.

#### CU-17 Buy services online (Comprar servicios en línea)

| Field | Content |
| --- | --- |
| Goal | The patient obtains paid services with a date and time in the corresponding laboratory. |
| Actors | Paciente |
| Trigger | The patient chooses «Comprar servicios». |
| Preconditions | Patient session started. |
| Screens | UI-P10 Persona y servicios; Fecha y horario; Revisión y pago; Comprobante |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses the person and the services. | Shows the active services with their price and laboratory. |
| 2 | Chooses date and time. | Offers slots from the next 30-minute space up to 3 months ahead. |
| 3 | Reviews and pays in the same step (simulated). | Validates, records the payment, and creates the reservation with its services in «Por realizar» (To be performed). |
| 4 | — | Shows the purchase receipt. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 3a | The payment fails | Indicates it | Ends without creating anything |
| 1a | The minor turned 18 | Shows the notice to create their account | Ends without changes |

Postconditions: The paid reservation exists; there is no pending-payment status or expiry. If the payment fails, nothing is created.

Rules and evidence: D-83; RF-21; D-78 (not cancelable).

#### CU-18 View my services and results (Consultar mis servicios y resultados)

| Field | Content |
| --- | --- |
| Goal | The patient knows the status of their services and downloads the generated results. |
| Actors | Paciente |
| Trigger | The patient opens «Servicios». |
| Preconditions | Patient session started. |
| Screens | UI-P11 Servicios |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens «Servicios». | Lists their services with date, laboratory, and status. |
| 2 | Opens a performed service. | Shows the result (report and chart) and allows downloading the PDF. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| 2a | The service has not been performed | Shows only its status | Ends |

Postconditions: Nothing changes.

Rules and evidence: D-48; D-83.

### Medical care (Atención médica)

#### CU-19 View the agenda (Consultar la agenda)

| Field | Content |
| --- | --- |
| Goal | The doctor knows which consultations are pending today and during the week, which have an arrival, and which must be closed. |
| Actors | Médico |
| Trigger | The doctor opens «Agenda». |
| Preconditions | Doctor session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-D01 Agenda; UI-D02 Consultas |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens «Agenda» (day or week). | Lists their pending consultations: yet to arrive, with a registered arrival, in progress, and to be closed, highlighting the next one with an arrival (vw_agenda_doctor). |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | Has no consultations | Shows the empty state | Ends |

Postconditions: Nothing changes.

Rules and evidence: D-122; view vw_agenda_doctor.

#### CU-20 Attend the consultation and issue the prescription (Atender la consulta y emitir la receta)

| Field | Content |
| --- | --- |
| Goal | The consultation is closed with a final prescription issued and the appointment attended. |
| Actors | Médico |
| Trigger | The doctor chooses «Iniciar consulta» on an appointment with a registered arrival. |
| Preconditions | Doctor session started. The request comes from the hospital network (R-RED); the server checks it before reading data. The appointment is in status 2, with a registered arrival, and belongs to the doctor. |
| Screens | UI-D02 Consulta; UI-D04 Receta |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Iniciar consulta». | Creates the in-progress prescription and shows the patient's record and the relevant results. |
| 2 | Enters measurements, findings, diagnosis, treatment, medications, and indicated services. | Autosaves on the server with revision control and shows saving, saved, or error. |
| 3 | Chooses «Cerrar consulta». | Checks that there are no pending or failed saves and validates the required fields. |
| 4 | Confirms. | In a transaction, issues the prescription with folio and frozen data, moves the appointment to status 6 «Atendida», and records the audit log. |
| 5 | — | Shows the issued prescription. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 2a | Another tab saved a newer version | Warns of the revision conflict without overwriting | Returns to step 2 |
| 2b | The doctor leaves without closing | The consultation stays in progress in «Por cerrar» (To be closed) until 24 hours after the start (RT-03) | Ends; resumes at step 2 |
| 3a | There is a pending or failed save, or fields are missing | Blocks the closure and indicates it | Returns to step 2 |
| 2c | The consultation cannot be completed | Continues in CU-22 | Ends this use case |

Postconditions: The prescription is issued and final; the appointment is in status 6. While it is not closed, nothing is issued or shown to the patient.

Rules and evidence: D-30; D-55; RN-45; D-120; D-57. The record is shown in step 1 as part of the flow; viewing it separately is CU-23.

#### CU-22 Declare the consultation incomplete (Declarar la consulta incompleta)

| Field | Content |
| --- | --- |
| Goal | The consultation that could not be completed becomes incomplete and the patient receives a case to choose a follow-up or a refund. |
| Actors | Médico |
| Trigger | The doctor chooses «Declarar incompleta» on a consultation in progress. |
| Preconditions | Doctor session started. The request comes from the hospital network (R-RED); the server checks it before reading data. The consultation is in progress and within the 24-hour window. |
| Screens | UI-D02 Consulta |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Declarar incompleta» and writes the reason. | Asks for confirmation. |
| 2 | Confirms. | Moves the prescription to incomplete without issuing it, the appointment to status 8 «Atención incompleta», and opens the incomplete-consultation case with who declared it and the reason. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | No reason | Requires it | Returns to step 1 |

Postconditions: Appointment in status 8, prescription incomplete, and an open case that the patient resolves in CU-15.

Rules and evidence: D-57; D-81; D-82.

#### CU-23 View the patient's medical record (Consultar el expediente del paciente)

| Field | Content |
| --- | --- |
| Goal | The doctor knows the patient's history, allergies, conditions, prescriptions, and results. |
| Actors | Médico |
| Trigger | The doctor opens the record of a patient on their agenda. |
| Preconditions | Doctor session started. The request comes from the hospital network (R-RED); the server checks it before reading data. The patient has or had an appointment with this doctor. |
| Screens | UI-D03 Expediente |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens the record. | Shows health data, allergies, conditions, issued prescriptions, and service results. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Nothing changes.

Rules and evidence: D-24; D-120; D-33.

#### CU-25 View issued prescriptions (Consultar recetas emitidas)

| Field | Content |
| --- | --- |
| Goal | The doctor reviews the prescriptions they issued. |
| Actors | Médico |
| Trigger | The doctor opens «Recetas». |
| Preconditions | Doctor session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-D04 Recetas; Receta |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens «Recetas» and searches by patient, folio, or date. | Lists their issued prescriptions. |
| 2 | Opens one. | Shows the prescription read-only. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Nothing changes; the prescription is final.

Rules and evidence: D-120; D-122.

#### CU-26 Request the cancellation of an appointment (Solicitar la cancelación de una cita)

| Field | Content |
| --- | --- |
| Goal | A cancellation request is recorded that reception will resolve before the start. |
| Actors | Médico (secondary: Recepcionista) |
| Trigger | The doctor chooses «Solicitar cancelación» on a future appointment. |
| Preconditions | Doctor session started. The request comes from the hospital network (R-RED); the server checks it before reading data. The appointment belongs to the doctor, is in status 1 or 2, and has not started. |
| Screens | UI-D06 Solicitudes de cancelación |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses the appointment and writes the required reason. | Validates that the appointment has not started and has no other request. |
| 2 | Submits. | Records the request in «Pendiente» (Pending) status and shows it to reception (CU-36). |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | No reason | Requires it | Returns to step 1 |
| 1b | A request already exists for the appointment | Indicates it | Ends |

Postconditions: A pending request exists; the appointment does not change until reception decides. The doctor cannot withdraw it.

Rules and evidence: RN-08; D-36; D-122; D-132 (absences).

#### CU-27 Update my profile (Actualizar mi perfil)

| Field | Content |
| --- | --- |
| Goal | The doctor has their contact e-mail and telephone or their password updated. |
| Actors | Médico |
| Trigger | The doctor opens «Mi perfil». |
| Preconditions | Doctor session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-D05 Mi perfil |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens «Mi perfil». | Shows their data; the sensitive ones are read-only. |
| 2 | Edits e-mail or telephone, or changes the password with the current one, the new one, and its confirmation. | Validates and saves through a stored procedure; records the event. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 2a | Incorrect current password | Rejects | Returns to step 2 |

Postconditions: Contact data or password updated; sensitive data unchanged.

Rules and evidence: D-121; D-64; RNF-06.

### Reception (Recepción)

#### CU-29 Register a patient (Registrar un paciente)

| Field | Content |
| --- | --- |
| Goal | The person is registered as a patient (an adult, or a minor with their guardian). |
| Actors | Recepcionista |
| Trigger | The receptionist chooses «Registrar paciente». |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-R03 Registrar paciente |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Enters the CURP. | Checks that it does not exist. |
| 2 | Enters the personal data; for a minor, the guardian's data and the relationship. | Validates the data. |
| 3 | Confirms. | Creates the patient and their record (and the link with the guardian if a minor). |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | The CURP already exists | Shows the existing record | Ends without changes |

Postconditions: The active patient exists with a record.

Rules and evidence: D-35; D-67; D-124; D-60.

#### CU-30 View the administrative record (Consultar el expediente administrativo)

| Field | Content |
| --- | --- |
| Goal | The receptionist obtains a patient's administrative data, without clinical content. |
| Actors | Recepcionista |
| Trigger | The receptionist searches for a patient. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-R03 Pacientes; Expediente administrativo |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Searches by name, CURP, or folio. | Lists matches. |
| 2 | Opens a patient. | Shows personal data, guardian, appointments, and services; never prescriptions or results. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | No matches | Indicates it | Ends |

Postconditions: Nothing changes.

Rules and evidence: D-35; RN-14.

#### CU-31 Book an appointment on the patient's behalf (Agendar cita a nombre del paciente)

| Field | Content |
| --- | --- |
| Goal | The patient present obtains an appointment booked by reception, pending online payment. |
| Actors | Recepcionista |
| Trigger | The receptionist chooses «Agendar cita» in the administrative record. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. The patient is registered and active. |
| Screens | UI-R03 Agendar cita |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses specialty, doctor, date, and slot together with the patient. | Applies the same validations as CU-09 steps 1–5. |
| 2 | Confirms. | Creates the appointment in status 1 with a payment reference (línea de captura) and an 8-hour deadline; the audit log records that reception booked it. |
| 3 | — | Shows the receipt so that the patient pays online (CU-10). |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 2a | Any exception of CU-09 (5a–5f) | Same as in CU-09 | Same as in CU-09 |

Postconditions: Same as CU-09; reception never collects the appointment's payment.

Rules and evidence: D-124; RN-01; D-04; code: usp_agendar_cita with a reception account.

#### CU-32 Deactivate or reactivate a patient (Desactivar o reactivar a un paciente)

| Field | Content |
| --- | --- |
| Goal | The patient becomes inactive (unable to book) or active again. |
| Actors | Recepcionista |
| Trigger | The receptionist chooses «Desactivar» or «Reactivar» in the record. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-R03 Expediente administrativo |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses the action and confirms. | Checks the locks: no pending appointments (1 or 2), no pending services, and not being an active guardian. |
| 2 | — | Changes the status and records it. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | There are pending items or the patient is an active guardian | Rejects with the reason | Ends without changes |

Postconditions: The patient is inactive or active.

Rules and evidence: D-35; D-125; D-71.

#### CU-33 Register staff (Registrar personal)

| Field | Content |
| --- | --- |
| Goal | A doctor, receptionist, cashier, or technician is registered with their institutional identifier. |
| Actors | Recepcionista |
| Trigger | The receptionist chooses «Registrar personal». |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-R04 Personal; Registrar personal |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses the type and enters the data (for a doctor: professional license, specialty, «Atiende a menores», and working schedule; for a technician: laboratory). | Validates the data. |
| 2 | Confirms. | Creates the record; for roles with an account it generates the immutable institutional username and the initial password. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | Duplicate data (CURP, professional license) | Indicates it | Returns to step 1 |

Postconditions: The staff member is registered; the technician is a staff record, not an account.

Rules and evidence: D-27; D-33; D-35; D-84; D-127.

#### CU-34 Correct the doctor's record and working schedule (Corregir la ficha y la jornada del médico)

| Field | Content |
| --- | --- |
| Goal | The doctor's sensitive data and working schedule are corrected going forward. |
| Actors | Recepcionista |
| Trigger | The receptionist opens a doctor's record. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-R04 Ficha del personal |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Corrects sensitive data, «Atiende a menores» (only from no to yes), or the working schedule and rooms. | Validates that the schedule does not leave out appointments already booked. |
| 2 | Confirms. | Saves the changes and audits them. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | Tries to remove «Atiende a menores» | Rejects and records the attempt | Returns to step 1 |
| 1b | The new schedule clashes with existing appointments | Indicates it | Returns to step 1 |

Postconditions: Record and schedule corrected; existing appointments do not change.

Rules and evidence: D-121; D-69; D-127; D-132.

#### CU-35 Deactivate or reactivate staff (Desactivar o reactivar personal)

| Field | Content |
| --- | --- |
| Goal | The doctor, cashier, or technician becomes inactive or active again. |
| Actors | Recepcionista |
| Trigger | The receptionist chooses the action in the staff record. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-R04 Ficha del personal |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses the action and confirms. | Checks the locks: a doctor with no future appointments, consultations to be closed, or pending requests; a technician with no service in progress. |
| 2 | — | Changes the status and records it. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | There are pending items | Rejects with the reason | Ends without changes |
| 1b | It is a receptionist or administrator account | Does not offer the action | Ends |

Postconditions: The staff member is inactive or active; their identifier is kept.

Rules and evidence: D-35; D-47; D-126; D-27.

#### CU-36 Resolve a doctor's cancellation request (Resolver una solicitud de cancelación del médico)

| Field | Content |
| --- | --- |
| Goal | The request is approved (appointment cancelled with a 100% refund) or rejected, before the start. |
| Actors | Recepcionista (secondary: Médico) |
| Trigger | The receptionist opens a pending request. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. A «Pendiente» request exists for an appointment that has not started. |
| Screens | UI-R05 Cancelaciones |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Reads the reason and chooses «Aprobar». | Moves the appointment to status 5 «Cancelada por el doctor» (Cancelled by the doctor), releases the slot, and creates the 100% refund if it was paid. |
| 2 | — | Marks the request «Aprobada» (Approved) and records it; the doctor sees the decision. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | Chooses «Rechazar» with a note | Marks «Rechazada» (Rejected); the appointment stays as it was | Ends |

Postconditions: No request is left pending at the start of the appointment.

Rules and evidence: RN-08; D-36; D-122.

#### CU-37 Cancel an appointment on the patient's behalf (Cancelar una cita a nombre del paciente)

| Field | Content |
| --- | --- |
| Goal | The present patient's appointment is cancelled with the refund the policy sets. |
| Actors | Recepcionista |
| Trigger | The receptionist chooses «Cancelar» on a patient's appointment. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. The appointment is in status 1 or 2 and has not started. |
| Screens | UI-R05 Cancelaciones |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses «Cancelar» together with the patient. | Applies the same computation and effect as CU-13. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | The appointment has already started | Rejects | Ends |

Postconditions: Same as CU-13; the refund is online, reception never hands over money.

Rules and evidence: RN-07; D-75; D-35.

#### CU-38 Register the arrival (Registrar la llegada)

| Field | Content |
| --- | --- |
| Goal | The arrival of the patient or customer is registered so that the consultation or service can take place. |
| Actors | Recepcionista |
| Trigger | The person presents themselves at reception. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. An appointment in status 2 or a service «Por realizar» exists within its window (15 minutes before to 15 minutes after the start). |
| Screens | UI-R06 Registro de llegada; Registrar llegada y asignar técnico |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Searches for the appointment or service in «Registro de llegada». | Shows those that are within their window. |
| 2 | Verifies the official identification in person and records its type (INE, passport, or other). | Validates the window. |
| 3 | Confirms. | Records the arrival with the document type; it is final. |
| 4 | — | For a consultation, shows it to the doctor as «Llegada registrada» (Arrival registered). |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 2a | No official identification (or a minor without a guardian with identification) | Does not register the arrival | Ends; they may return within the window |
| 2b | Outside the window | Rejects; once it passes, RT-02 applies | Ends |
| 3a | It is a service | Asks to assign an available technician from the service's laboratory and records them as the one who performs it | Continues at step 3 |

Postconditions: The arrival is registered and is neither corrected nor voided. For a service, the assigned technician is recorded.

Rules and evidence: D-33; D-43; D-55; D-84; D-128; D-131; column llegada.tipo_documento_identidad.

#### CU-41 View the detail of an appointment or service (Consultar el detalle de una cita o servicio)

| Field | Content |
| --- | --- |
| Goal | The receptionist knows the administrative data and the status history of an appointment or service. |
| Actors | Recepcionista |
| Trigger | The receptionist opens a row of «Registro de llegada». |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-R06 Detalle de cita o servicio |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Opens the appointment or service. | Shows person, date, doctor or laboratory, status, and status history; never clinical content. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Nothing changes.

Rules and evidence: D-130; D-120; RN-14.

#### CU-42 Register the purchase of services (Registrar la compra de servicios)

| Field | Content |
| --- | --- |
| Goal | A service purchase is registered with a date and time, ready for the cashier to collect. |
| Actors | Recepcionista (secondary: Cajero) |
| Trigger | A patient or a customer without an account asks for a service at reception. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-R07 Compra de servicios |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Identifies the registered patient or the customer without an account. | Searches for matches by name, telephone, and e-mail. |
| 2 | Chooses services, date, and time. | Offers slots from the next 30-minute space. |
| 3 | Confirms. | Registers the purchase as to be collected and sends it to the cash desk (CU-50). |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | It is a new or returning customer without an account | Suggests existing records; the receptionist chooses one (it is reused and updated) or enters a new one | Continues at step 2 |

Postconditions: A purchase to be collected exists; the service is performed only after it is paid.

Rules and evidence: D-45; D-58; D-72; D-83; RF-32.

#### CU-44 Declare a consultation in progress incomplete (Declarar incompleta una consulta en curso)

| Field | Content |
| --- | --- |
| Goal | A consultation in progress that the doctor cannot declare becomes incomplete with an administrative reason. |
| Actors | Recepcionista |
| Trigger | The receptionist chooses «Declarar incompleta» on a consultation in progress. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. The consultation is in progress within the 24-hour window. |
| Screens | UI-R08 Inasistencias y citas de reposición |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Writes the administrative reason and confirms. | Applies the same effect as CU-22, recording reception as the one who declared it. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Same as CU-22.

Rules and evidence: D-57; D-81.

#### CU-45 Book a free appointment on the patient's behalf (Agendar cita sin costo a nombre del paciente)

| Field | Content |
| --- | --- |
| Goal | The present patient obtains their free follow-up appointment booked by reception. |
| Actors | Recepcionista |
| Trigger | The receptionist chooses «Crear cita sin costo» on an open case. |
| Preconditions | Receptionist session started. The request comes from the hospital network (R-RED); the server checks it before reading data. An incomplete-consultation case exists that was opened less than 48 hours ago. |
| Screens | UI-R08 Crear cita sin costo |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses doctor and slot together with the patient. | Applies the flow and effect of CU-16. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Same as CU-16.

Rules and evidence: D-80; D-82.

### Cash desk (Caja)

#### CU-48 Sell medications (Vender medicamentos)

| Field | Content |
| --- | --- |
| Goal | The buyer receives the medications, the sale is collected, and the stock is deducted. |
| Actors | Cajero |
| Trigger | A buyer asks for medications at the cash desk. |
| Preconditions | Cashier session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-K03 Venta |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Starts a sale and identifies the buyer (a registered patient or just a name). | Opens the sale. |
| 2 | Adds medications and quantities. | Validates stock and computes the total (fn_total_venta). |
| 3 | Reviews the sale with the buyer and collects payment. | Records the sale as final, deducts stock, and issues the receipt. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | Brings a hospital prescription | The cashier searches by folio; the system shows only the folio and medication names | Continues at step 2 |
| 2a | Fraction I–IV medication | Requires verifying the prescription (the hospital's, or an external one with prescriber and professional license) before adding it | Continues at step 2 |
| 2b | Insufficient stock | Rejects the quantity | Returns to step 2 |

Postconditions: A final sale with a receipt; there are no voids. Buying is optional and may be partial.

Rules and evidence: RF-14; D-49; D-56; D-119; RN-31.

#### CU-50 Collect a service purchase (Cobrar la compra de servicios)

| Field | Content |
| --- | --- |
| Goal | The service purchase registered by reception is paid and the service enabled to be performed. |
| Actors | Cajero |
| Trigger | The patient or customer arrives at the cash desk with a purchase to be collected. |
| Preconditions | Cashier session started. The request comes from the hospital network (R-RED); the server checks it before reading data. Reception registered the purchase (CU-42). |
| Screens | UI-K01 Inicio de caja; UI-K03 Venta |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Searches for the patient or the customer without an account by name or telephone. | Shows their purchases to be collected. |
| 2 | Chooses the purchase, reviews it, and collects payment. | Records the payment, moves the services to «Por realizar», and issues the receipt. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | Has no purchases to be collected | Indicates it | Ends |

Postconditions: The purchase is paid with a receipt; the cashier never adds services from the catalog.

Rules and evidence: D-83; D-119.

#### CU-53 View and reprint receipts (Consultar y reimprimir tickets)

| Field | Content |
| --- | --- |
| Goal | The cashier obtains the copy of an issued receipt. |
| Actors | Cajero |
| Trigger | The cashier opens «Tickets». |
| Preconditions | Cashier session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-K04 Tickets |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Searches by folio or date. | Lists the receipts. |
| 2 | Chooses «Reimprimir». | Generates the copy marked as a reprint. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: The sale does not change.

Rules and evidence: UI-K04; D-119.

#### CU-54 View stock (Consultar existencias)

| Field | Content |
| --- | --- |
| Goal | The cashier knows how many units there are of each medication. |
| Actors | Cajero |
| Trigger | The cashier opens «Existencias». |
| Preconditions | Cashier session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-K06 Existencias |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Searches for a medication. | Shows stock and whether it requires a prescription. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Nothing changes.

Rules and evidence: D-119. Different from the automatic stock validation in CU-48.

### Administration (Administración)

#### CU-56 Manage reception accounts (Administrar cuentas de recepción)

| Field | Content |
| --- | --- |
| Goal | A receptionist account is created, deactivated, or reactivated. |
| Actors | Administrador |
| Trigger | The administrator opens «Usuarios y empleados». |
| Preconditions | Administrator session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-A02 Usuarios y empleados |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses to create, deactivate, or reactivate a receptionist account. | Shows the form or the confirmation. |
| 2 | Confirms. | Applies the change, generates the institutional username if the account is new, and records it. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: The account is in the chosen status; no change alters roles.

Rules and evidence: D-35; D-47; D-27.

#### CU-57 Manage specialties, prices, and rooms (Administrar especialidades, precios y consultorios)

| Field | Content |
| --- | --- |
| Goal | The catalog of specialties and rooms is updated for new bookings. |
| Actors | Administrador |
| Trigger | The administrator opens «Catálogos». |
| Preconditions | Administrator session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-A03 Catálogos |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Creates or edits a specialty (name, code, price) or a room, or deactivates it. | Validates the catalog rules. |
| 2 | Confirms. | Saves; a new price applies only to new bookings. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |
| 1a | Deactivating with active doctors, future appointments, or leaving fewer than 10 active | Rejects | Ends without changes |

Postconditions: Catalog updated; existing appointments keep their price.

Rules and evidence: D-62; RN-18.

#### CU-58 Manage medications and stock (Administrar medicamentos y existencias)

| Field | Content |
| --- | --- |
| Goal | The medication catalog and its stock are updated. |
| Actors | Administrador |
| Trigger | The administrator opens «Farmacia». |
| Preconditions | Administrator session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-A04 Farmacia |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Creates or edits a medication (fraction, price) or records a stock entry or adjustment. | Validates and saves; records the inventory movement. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Catalog and stock updated with their movement.

Rules and evidence: D-49; D-119.

#### CU-59 Manage the service catalog (Administrar el catálogo de servicios)

| Field | Content |
| --- | --- |
| Goal | The service catalog is updated. |
| Actors | Administrador |
| Trigger | The administrator opens «Servicios». |
| Preconditions | Administrator session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-A05 Servicios; UI-A07 |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Creates, edits, deactivates, or reactivates a service and its laboratory. | Validates and saves. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Catalog updated; there is no custom service.

Rules and evidence: D-83; D-123.

#### CU-60 View audit logs (Consultar bitácoras)

| Field | Content |
| --- | --- |
| Goal | The administrator knows who did what and when. |
| Actors | Administrador |
| Trigger | The administrator opens «Bitácoras». |
| Preconditions | Administrator session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-A06 Bitácoras |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Chooses the log and filters. | Shows the events read-only. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Nothing changes; the logs are neither edited nor deleted.

Rules and evidence: D-35; D-120.

#### CU-61 View hospital records (Consultar expedientes del hospital)

| Field | Content |
| --- | --- |
| Goal | The administrator views the hospital's data, except consultations in progress or incomplete ones. |
| Actors | Administrador |
| Trigger | The administrator opens «Expedientes del hospital». |
| Preconditions | Administrator session started. The request comes from the hospital network (R-RED); the server checks it before reading data. |
| Screens | UI-A09 Expedientes del hospital |

Basic flow

| Step | Actor | System |
| --- | --- | --- |
| 1 | Searches for a patient. | Shows their record, issued prescriptions, and results. |

Alternatives and exceptions

| Ref. | Condition | System response | Continues |
| --- | --- | --- | --- |
| *a | The request comes from outside the hospital network | The server rejects it with «Disponible solo desde la red del hospital» without reading or showing data | Ends without changes |

Postconditions: Nothing changes.

Rules and evidence: D-35; D-42.

## 8. Views

| View | Use cases |
| --- | --- |
| Overview (Vista general) | CU-01, CU-02, CU-09, CU-11, CU-13, CU-17, CU-20, CU-26, CU-29, CU-38, CU-42, CU-48, CU-50, CU-57, CU-60 |
| System access (Acceso al sistema) | CU-01, CU-02, CU-03 |
| Patient portal (Portal del paciente) | CU-06, CU-07, CU-08, CU-09, CU-10, CU-11, CU-12, CU-13, CU-14, CU-15, CU-16, CU-17, CU-18 |
| Medical care (Atención médica) | CU-19, CU-20, CU-22, CU-23, CU-25, CU-26, CU-27 |
| Reception (Recepción) | CU-29, CU-30, CU-31, CU-32, CU-33, CU-34, CU-35, CU-36, CU-37, CU-38, CU-41, CU-42, CU-44, CU-45 |
| Cash desk (Caja) | CU-48, CU-50, CU-53, CU-54 |
| Administration (Administración) | CU-56, CU-57, CU-58, CU-59, CU-60, CU-61 |
| Appointment cycle (Ciclo de la cita; crosses areas) | CU-09, CU-31, CU-10, CU-13, CU-26, CU-36, CU-38, CU-20, CU-22, CU-15 |

## 9. Correspondence with the previous model

| Original CU | Decision | Resulting CU or rule | View or sheet | Reason |
| --- | --- | --- | --- | --- |
| CU-01 | Kept | CU-01 | Access | — |
| CU-02 | Kept | CU-02 | Access | It produces an active session; the other use cases have it as a precondition, without «include». |
| CU-03 | Kept | CU-03 | Access | — |
| CU-04 | Becomes a restriction | R-RED | Sheets of Médico, Reception, Cash desk, and Administration (precondition and alternative *a) | It was a server check, not an actor goal; associated with Usuario it was inherited by the Paciente, to whom D-41 does not apply it. |
| CU-05 | Removed | — | — | It is a screen (home); its content is accesses to CU-09, CU-11, and CU-18. |
| CU-06 | Renamed | CU-06 Update my data | Patient portal | The name expresses the result. |
| CU-07 | Kept | CU-07 | Patient portal | — |
| CU-08 | Kept | CU-08 | Patient portal | — |
| CU-09 | Kept | CU-09 | Patient portal; Appointment cycle view | Checking availability, choosing a slot, and confirming are steps of its flow. |
| CU-10 | Relationship changes | CU-10 associated with the Paciente and «extend» of CU-09 | Patient portal; Appointment cycle | It has its own start and result; it no longer extends CU-11 (navigation), but it does extend CU-09 at step 7. |
| CU-11 | Kept | CU-11 | Patient portal | It delivers useful information (the status of the appointments). |
| CU-12 | Relationship changes | CU-12 Download the prescription | Patient portal | Its own result (PDF); it is no longer an «extend». |
| CU-13 | Relationship changes | CU-13 associated with the Paciente | Patient portal; Appointment cycle | Its own result (appointment cancelled and refund); it is no longer an «extend». |
| CU-14 | Renamed | CU-14 View my refunds | Patient portal | — |
| CU-15 | Kept | CU-15 | Patient portal; Appointment cycle | — |
| CU-16 | Kept | CU-16 | Patient portal | — |
| CU-17 | Kept | CU-17 | Patient portal | — |
| CU-18 | Kept | CU-18 | Patient portal | — |
| CU-19 | Merged | CU-19 (absorbs CU-24) | Medical care | The agenda already shows the consultations to be closed (D-122). |
| CU-20 | Merged | CU-20 Attend the consultation and issue the prescription | Medical care; Appointment cycle | Attending without closing gives the actor no result; autosave is part of the flow. |
| CU-21 | Merged | CU-20 steps 3–5 | CU-20 sheet | Closing is the end of the attention. |
| CU-22 | Kept | CU-22 | Medical care; Appointment cycle | — |
| CU-23 | Kept without «include» | CU-23 | Medical care | Showing the record is step 1 of CU-20; viewing it alone is a different goal. |
| CU-24 | Merged | CU-19 | CU-19 sheet | Same information as the agenda. |
| CU-25 | Kept | CU-25 | Medical care | — |
| CU-26 | Kept | CU-26 | Medical care; Appointment cycle | — |
| CU-27 | Renamed | CU-27 Update my profile | Medical care | — |
| CU-28 | Removed | — | — | It is a screen; its content leads to CU-38, CU-36, and CU-41. |
| CU-29 | Kept | CU-29 | Reception | — |
| CU-30 | Renamed | CU-30 View the administrative record | Reception | Searching is step 1. |
| CU-31 | Kept | CU-31 | Reception; Appointment cycle | — |
| CU-32 | Kept | CU-32 | Reception | — |
| CU-33 | Kept | CU-33 | Reception | — |
| CU-34 | Kept | CU-34 | Reception | — |
| CU-35 | Kept | CU-35 | Reception | — |
| CU-36 | Renamed | CU-36 Resolve a doctor's cancellation request | Reception; Appointment cycle | — |
| CU-37 | Kept | CU-37 | Reception | — |
| CU-38 | Kept | CU-38 (absorbs CU-39 and CU-40) | Reception; Appointment cycle | — |
| CU-39 | Becomes a step | CU-38 step 2 | CU-38 sheet | Recording the document type has no result of its own. |
| CU-40 | Becomes an alternative | CU-38 alternative 3a | CU-38 sheet | It always happens when registering the arrival for a service. |
| CU-41 | Kept | CU-41 | Reception | It delivers the status history. |
| CU-42 | Kept | CU-42 (absorbs CU-43) | Reception; Cash desk | — |
| CU-43 | Becomes an alternative | CU-42 alternative 1a | CU-42 sheet | Identifying the customer is part of registering the purchase. |
| CU-44 | Kept | CU-44 | Reception | — |
| CU-45 | Renamed | CU-45 Book a free appointment on the patient's behalf | Reception | — |
| CU-46 | Removed | — | — | It is a screen. |
| CU-47 | Becomes an alternative | CU-48 alternative 1a | CU-48 sheet | Searching by folio is a step of selling. |
| CU-48 | Kept | CU-48 (absorbs CU-47, CU-49, CU-52) | Cash desk | — |
| CU-49 | Becomes an alternative | CU-48 alternative 2a | CU-48 sheet | Validation during the sale. |
| CU-50 | Kept | CU-50 (absorbs CU-51, CU-52) | Cash desk | — |
| CU-51 | Becomes a step | CU-50 step 1 | CU-50 sheet | — |
| CU-52 | Becomes a step | CU-48 step 3; CU-50 step 2 | CU-48 and CU-50 sheets | Issuing the receipt is the end of collecting. |
| CU-53 | Kept | CU-53 | Cash desk | — |
| CU-54 | Kept | CU-54 | Cash desk | — |
| CU-55 | Removed | — | — | It is a screen. |
| CU-56 | Renamed | CU-56 Manage reception accounts | Administration | — |
| CU-57 | Kept | CU-57 | Administration | — |
| CU-58 | Kept | CU-58 | Administration | — |
| CU-59 | Kept | CU-59 | Administration | — |
| CU-60 | Kept | CU-60 | Administration | — |
| CU-61 | Kept | CU-61 | Administration | — |
| CU-62 | Becomes a time rule | RT-01 | Time rules table; CU-09 and CU-10 | Time triggers it inside the system itself; there is no external service. |
| CU-63 | Becomes a time rule | RT-02 | Time rules table; CU-38 | — |
| CU-64 | Becomes a time rule | RT-03 | Time rules table; CU-20 | — |
| CU-65 | Becomes a time rule | RT-04 | Time rules table; CU-18 | — |
| Reloj del sistema | The actor is removed | RT-01–RT-04 | Time rules table | It is not external to the system. |
| extend CU-13/CU-10/CU-12 → CU-11 | Removed | Direct associations | Patient portal | They only described navigation. |
| include CU-20 → CU-23 | Removed | CU-20 step 1 | CU-20 sheet | — |
| include CU-38 → CU-39; extend CU-40 → CU-38 | Removed | Steps of CU-38 | CU-38 sheet | — |
| extend CU-43 → CU-42 | Removed | CU-42 alternative 1a | CU-42 sheet | — |
| extend CU-47/CU-49 → CU-48; include CU-48/CU-50 → CU-52; extend CU-51 → CU-50 | Removed | Steps and alternatives of CU-48 and CU-50 | CU-48 and CU-50 sheets | — |

## 10. Pending decisions

| Topic | Detail |
| --- | --- |
| Mechanism of the time rules | SQL Server Express does not include SQL Server Agent. It remains to decide whether RT-01 to RT-04 run with a Node.js server timer, with lazy evaluation on every query, or with both. Until then the document governs (RN-06; D-83; D-131; D-57). |
| Staff login outside the network | D-41 restricts staff access to the hospital network; sheet CU-02 applies the restriction from login. Confirm that login too is rejected outside the network. |
| Second-submission code versus later decisions | Resolved on 2026-12-07: the database built by `espanol/DB/` (migrations 035 to 037) no longer has indisponibilidad_doctor, adenda_receta, solicitud_anulacion_venta, incidencia_venta, or the custom service, withdrawn by D-119, D-120, D-123, and D-132. The sheets follow the decisions. |
| Eight appointment statuses | S1 lists seven; status 8 «Atención incompleta» (D-81) is pending validation with the instructor (IQ-15). |
