# Sequence diagrams

Status: v2.0, 2026-12-03. They were redone from the cards in [`use-cases.md`](use-cases.md) (v2.0) and checked against the second-submission code (`app/server`, `app/web/src/api.ts`, `espanol/DB/005_procedimientos.sql`). Each sequence states whether it is implemented or a proposed design. The editable draw.io sources are in `espanol/diagramas/secuencia-es/secuencia-completo-es.xml`, one page per sequence. These tables prevail over the XML.

## 1. Coverage

| UC | Use case | Card result | Sequence | Status |
| --- | --- | --- | --- | --- |
| CU-01 | Create a patient account | The visitor gets an adult patient account with which they can sign in. | SD-14 | Proposed design (pending implementation) |
| CU-02 | Sign in | The user gets an active session with the permissions of their role. | SD-11 | Proposed design (pending implementation) |
| CU-03 | Sign out | The user's session ends and can no longer be used. | SD-11 | Proposed design (pending implementation) |
| CU-06 | Update my data | The patient has their phone, gender, sign-in e-mail or password updated. | SD-14 | Proposed design (pending implementation) |
| CU-07 | Add or link a minor | The guardian is linked to a minor and can book and consult on the minor's behalf. | SD-14 | Proposed design (pending implementation) |
| CU-08 | Unlink a minor | The guardian stops managing the minor. | SD-14 | Proposed design (pending implementation) |
| CU-09 | Book an appointment | The patient gets an appointment with a folio for themselves or for a linked minor, with the time slot reserved and the payment reference (línea de captura) to pay for it. | SD-01 | Implemented (2nd submission) |
| CU-10 | Pay the appointment online | The appointment is paid and confirmed. | SD-02 | Proposed design (pending implementation) |
| CU-11 | View my appointments | The patient knows the status, date, doctor and place of their appointments and those of their minors. | SD-13 | Implemented (2nd submission) |
| CU-12 | Download the prescription | The patient gets the PDF of their issued prescription. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-13 | Cancel an appointment | The appointment is cancelled and, where applicable, the refund is created according to the notice given. | SD-07 | Proposed design (pending implementation) |
| CU-14 | View my refunds | The patient knows the amount and status of each refund. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-15 | Choose follow-up or refund for an incomplete consultation | The patient records their choice: a free follow-up appointment or the 100% refund. | SD-09 | Proposed design (pending implementation) |
| CU-16 | Book a free appointment | The patient gets the free follow-up appointment for an incomplete consultation, already confirmed. | SD-09 | Proposed design (pending implementation) |
| CU-17 | Buy services online | The patient gets paid services with a date and time in the corresponding laboratory. | SD-10 | Proposed design (pending implementation) |
| CU-18 | View my services and results | The patient knows the status of their services and downloads the results generated. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-19 | View the agenda | The doctor knows which consultations are pending today and during the week, which have an arrival and which must be closed. | SD-13 | Implemented (2nd submission) |
| CU-20 | Attend the consultation and issue the prescription | The consultation is closed with a final prescription issued and the appointment attended. | SD-03 | Proposed design (pending implementation) |
| CU-22 | Declare the consultation incomplete | The consultation that could not be completed becomes incomplete and the patient receives a case to choose follow-up or refund. | SD-03 | Proposed design (pending implementation) |
| CU-23 | View the patient's medical record | The doctor knows the patient's history, allergies, conditions, prescriptions and results. | SD-03, SD-13 | Proposed design (pending implementation) |
| CU-25 | View issued prescriptions | The doctor reviews the prescriptions they issued. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-26 | Request the cancellation of an appointment | A cancellation request is recorded for reception to resolve before the start. | SD-08 | Proposed design (pending implementation) |
| CU-27 | Update my profile | The doctor has their contact e-mail and phone or their password updated. | SD-14 | Proposed design (pending implementation) |
| CU-29 | Register a patient | The person is registered as a patient (adult, or minor with their guardian). | SD-14 | Proposed design (pending implementation) |
| CU-30 | View the administrative record | The receptionist gets the administrative data of a patient, without clinical content. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-31 | Book an appointment on the patient's behalf | The patient who is present gets an appointment booked by reception, pending online payment. | SD-01 | Implemented (2nd submission) (same operation with a reception account; no reception screen yet) |
| CU-32 | Deactivate or reactivate a patient | The patient becomes inactive (unable to book) or active again. | SD-14 | Proposed design (pending implementation) |
| CU-33 | Register staff | A doctor, receptionist, cashier or technician is registered with their institutional identifier. | SD-14 | Proposed design (pending implementation) |
| CU-34 | Correct the doctor's record and schedule | The doctor's sensitive data and schedule are corrected going forward. | SD-14 | Proposed design (pending implementation) |
| CU-35 | Deactivate or reactivate staff | The doctor, cashier or technician becomes inactive or active again. | SD-14 | Proposed design (pending implementation) |
| CU-36 | Resolve a doctor's cancellation request | The request is approved (appointment cancelled with a 100% refund) or rejected, before the start. | SD-08 | Proposed design (pending implementation) |
| CU-37 | Cancel an appointment on the patient's behalf | The appointment of the patient who is present is cancelled with the refund the policy sets. | SD-07 | Proposed design (pending implementation) |
| CU-38 | Register the arrival | The arrival of the patient or customer is registered so that the consultation or service can take place. | SD-04 | Proposed design (pending implementation) |
| CU-41 | View the detail of an appointment or service | The receptionist knows the administrative data and the status history of an appointment or service. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-42 | Register the purchase of services | A purchase of services is recorded with a date and time, ready for the cash desk to collect. | SD-06 | Proposed design (pending implementation) |
| CU-44 | Declare an in-progress consultation incomplete | An in-progress consultation that the doctor cannot declare becomes incomplete with an administrative reason. | SD-03 | Proposed design (pending implementation) |
| CU-45 | Book a free appointment on the patient's behalf | The patient who is present gets their free follow-up appointment booked by reception. | SD-09 | Proposed design (pending implementation) |
| CU-48 | Sell medications | The buyer receives the medications, the sale is collected and the stock is deducted. | SD-05 | Proposed design (pending implementation) |
| CU-50 | Collect the purchase of services | The purchase of services registered by reception is paid and the service enabled to be performed. | SD-06 | Proposed design (pending implementation) |
| CU-53 | View and reprint tickets | The cashier gets the copy of an issued ticket. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-54 | View stock | The cashier knows how many pieces there are of each medication. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-56 | Manage reception accounts | A receptionist account is created, deactivated or reactivated. | SD-14 | Proposed design (pending implementation) |
| CU-57 | Manage specialties, prices and offices | The catalog of specialties and offices is updated for new bookings. | SD-14 | Proposed design (pending implementation) |
| CU-58 | Manage medications and stock | The medication catalog and its stock are updated. | SD-14 | Proposed design (pending implementation) |
| CU-59 | Manage the service catalog | The service catalog is updated. | SD-14 | Proposed design (pending implementation) |
| CU-60 | View audit logs | The administrator knows who did what and when. | SD-13 | Partial: implemented in the database, proposed design in the API |
| CU-61 | View the hospital's records | The administrator views the hospital's data, except consultations in progress or incomplete ones. | SD-13 | Partial: implemented in the database, proposed design in the API |

## 2. Sequences

| ID | Title | UC | Status | Scenario | Result |
| --- | --- | --- | --- | --- | --- |
| SD-01 | Book an appointment | CU-09 (and CU-31 with the receptionist) | Implemented (2nd submission) | The patient chooses the person, specialty, doctor and time slot, confirms, and gets the appointment in status 1 «Agendada pendiente de pago». | Success: appointment in status 1 with folio, payment reference (línea de captura) and an 8 h deadline; the slot is reserved. Rejection: nothing is created. No response: the outcome is unknown and «Mis citas» is checked before retrying. |
| SD-02 | Pay the appointment online | CU-10 | Proposed design (pending implementation) | The patient pays an appointment in status 1 within its deadline, from the receipt or from «Mis citas». | Success: payment recorded and appointment in status 2. If the deadline has passed, the appointment was already cancelled for non-payment and nothing is charged. |
| SD-03 | Attend the consultation and close it | CU-20, CU-22 (CU-44 if reception declares; CU-23 in step 7) | Proposed design (pending implementation) | The doctor starts the consultation of an appointment with an arrival, autosaves it and closes it by issuing the prescription, or declares it incomplete. | Closure: prescription issued and appointment in status 6. Incomplete: incomplete prescription, appointment in status 8 and case opened. A pending or failed save blocks closure. |
| SD-04 | Register the arrival | CU-38 | Proposed design (pending implementation) | The receptionist registers the arrival at a consultation or a service, with official identification and within the ±15-minute window. | Success: final arrival (and technician assigned if it is a service). Any rejection ends the attempt before saving. |
| SD-05 | Sell medications | CU-48 | Proposed design (pending implementation) | The cashier sells medications to a patient or to a buyer who gives only their name, with a hospital or external prescription when the medication requires one. | Success: final sale, stock deducted and ticket. If the prescription or stock is missing, that medication does not enter the sale and nothing is charged that was not checked. |
| SD-06 | Register and collect the purchase of services | CU-42, CU-50 | Proposed design (pending implementation) | Reception registers the purchase of services for a patient or a customer without an account; the cash desk collects it. | Success: purchase paid, services «Por realizar» and ticket. Without collection, the service is never performed. |
| SD-07 | Cancel an appointment | CU-13 (and CU-37 at reception) | Proposed design (pending implementation) | The patient cancels a pending or paid appointment before its start. | Appointment in status 4 with the slot freed; if it was paid, a 100%, 50% or 0% refund according to the notice given. |
| SD-08 | Cancellation requested by the doctor | CU-26, CU-36 | Proposed design (pending implementation) | The doctor requests to cancel an appointment with a reason; the receptionist approves or rejects it before the start. | Approved: appointment in status 5 and 100% refund. Rejected: the appointment stays as it was. It is never left pending at the start. |
| SD-09 | Choose follow-up or refund | CU-15, CU-16 (CU-45 at reception) | Proposed design (pending implementation) | With the appointment in status 8, the patient chooses the 100% refund or books the free follow-up within 48 hours. | Final choice: refund created or follow-up appointment in status 2 without charge; the case is closed. |
| SD-10 | Buy services online | CU-17 | Proposed design (pending implementation) | The patient chooses services, date and time and pays in the same step. | Success: paid booking with services «Por realizar». If the payment fails nothing is created. |
| SD-11 | Sign in | CU-02 (CU-03 on sign-out) | Proposed design (pending implementation) | Any user signs in; for staff, being on the hospital network is also required. | Success: active session with their role. Rejection: no session and the attempt recorded. |
| SD-12 | Time-based rules | RT-01 to RT-04 | Partial: implemented in the database, proposed design in the API | The system itself applies the expirations when the condition is met. | Each rule changes the status and writes the audit log with actor «system». RT-01 already exists (usp_vencer_citas); the others are proposed design. |
| SD-13 | Read-only queries | CU-11, CU-12, CU-14, CU-18, CU-19, CU-23, CU-25, CU-30, CU-41, CU-53, CU-54, CU-60, CU-61 | Partial: implemented in the database, proposed design in the API | Common pattern: the actor opens a list or a detail and the system reads it from a view according to their role. | No data changes. Implemented: CU-11 (GET /api/patients/{id}/appointments) and CU-19 (GET /api/staff/doctor-agenda); the others are proposed design. |
| SD-14 | Record creation and changes | CU-01, CU-06, CU-07, CU-08, CU-27, CU-29, CU-32, CU-33, CU-34, CU-35, CU-56, CU-57, CU-58, CU-59 | Proposed design (pending implementation) | Common pattern: the actor enters or changes a record and the system validates its locks before saving. | Success: the record is saved and audited. If a lock is violated, it ends without changes. |

## 3. Response codes of Book an appointment (SD-01)

| Code | SQL | HTTP | Cause | What happens next |
| --- | --- | --- | --- | --- |
| VALIDATION_ERROR | API / 51009 | 400 | Missing or invalid data | Correct the data |
| OUTSIDE_DOCTOR_SCHEDULE | 51002 | 422 | Outside the doctor's schedule | Choose a time slot again |
| TOO_SOON_48H / TOO_FAR_3_MONTHS | 51003 / 51004 | 422 | Less than 48 h, more than 3 months, or a past date | Choose a day again |
| PENDING_WITH_SAME_DOCTOR | 51005 | 409 | There is already a pending appointment with that doctor | Ends; shows the folio |
| AGE_SPECIALTY_MISMATCH | 51006 | 422 | Age and specialty rule | Choose a specialty again |
| PATIENT_INACTIVE | 51007 | 403 | Inactive patient | Ends |
| DOCTOR_OR_SPECIALTY_INACTIVE | 51008 | 422 | Doctor or specialty unavailable | Choose a doctor again |
| AGENDA_BUSY | 51010 | 503 | Lock held by another booking | Retry: the operation was rejected |
| DB_UNAVAILABLE | — | 503 | Database unavailable | Retry: the operation was rejected |

A rejection (any code) means nothing was created. If no response arrives, the outcome is unknown: the booking has no time limit in the browser and the message asks the user to check «Mis citas» before retrying (`app/web/src/api.ts`).

## 4. Messages per sequence

### SD-01 Book an appointment

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
|  | alt |  | [demonstration (2nd submission): there is no sign-in] |
| 1 | call | Patient → Browser | Opens the home page and chooses a test patient |
| 2 | call | Browser → Server (Express API) | GET /api/demo/patients |
| 3 | call | Server (Express API) → Database (SQL Server) | SELECT vw_pacientes_demo |
| 4 | return | Server (Express API) → Browser | 200 test patients |
|  | other branch |  | [intended system: patient session started (CU-02); the server takes the patient from the session] |
| 5 | call | Patient → Browser | Opens «Agendar cita» and chooses for whom (self or a linked minor) |
|  | end |  |  |
| 6 | call | Browser → Server (Express API) | GET /api/specialties?patientId |
| 7 | call | Server (Express API) → Database (SQL Server) | EXEC usp_listar_especialidades @id_paciente |
| 8 | return | Server (Express API) → Browser | 200 specialties allowed for the age |
| 9 | call | Patient → Browser | Chooses a specialty |
| 10 | call | Browser → Server (Express API) | GET /api/doctors?specialtyId&patientId |
| 11 | call | Server (Express API) → Database (SQL Server) | EXEC usp_listar_doctores |
| 12 | return | Server (Express API) → Browser | 200 doctors |
| 13 | call | Patient → Browser | Chooses a doctor and a day |
| 14 | call | Browser → Server (Express API) | GET /api/doctors/{id}/slots?date |
| 15 | call | Server (Express API) → Database (SQL Server) | EXEC usp_horarios_doctor |
| 16 | return | Server (Express API) → Browser | 200 free time slots (48 h to 3 months) |
| 17 | call | Patient → Browser | Chooses a time slot, reviews and presses «Confirmar cita» |
| 18 | call | Browser → Server (Express API) | POST /api/appointments {patientId, doctorId, specialtyId, startAt} |
| 19 | call | Server (Express API) → Database (SQL Server) | EXEC usp_agendar_cita |
| 20 | self | Database (SQL Server) | Agenda lock; expires the affected unpaid appointments (RT-01); revalidates all rules |
|  | alt |  | [rules met] |
| 21 | self | Database (SQL Server) | INSERT cita (status 1), linea_captura (8 h), bitacora_estado_cita; COMMIT |
| 22 | return | Database (SQL Server) → Server (Express API) | folio, status, payment reference, deadline, price |
| 23 | return | Server (Express API) → Browser | 201 appointment |
| 24 | call | Browser → Patient | Receipt: «Agendada pendiente de pago»; option to pay now (extend → SD-02) |
|  | other branch |  | [another patient took the slot before confirmation (SLOT_TAKEN)] |
| 25 | return | Database (SQL Server) → Server (Express API) | THROW 51001; ROLLBACK |
| 26 | return | Server (Express API) → Browser | 409 SLOT_TAKEN |
| 27 | call | Browser → Patient | «El horario ya fue ocupado»; reloads the time slots and the patient chooses again; nothing was created |
|  | other branch |  | [another rule violated (code table)] |
| 28 | return | Database (SQL Server) → Server (Express API) | THROW 51002–51010; ROLLBACK |
| 29 | return | Server (Express API) → Browser | 4xx/503 {code, message} |
| 30 | call | Browser → Patient | Shows the message and returns to the step the table indicates; nothing was created |
|  | other branch |  | [no response from the server (network failure): outcome unknown] |
| 31 | call | Browser → Patient | «No se pudo confirmar la cita. Revisa “Mis citas” antes de intentar de nuevo» |
| 32 | call | Patient → Browser | Opens «Mis citas» (CU-11) to see whether the appointment was created |
|  | end |  |  |

### SD-02 Pay the appointment online

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Patient → Browser | Presses «Pagar» on a pending appointment |
| 2 | call | Browser → Server (Express API) | POST pay appointment {folio} (pending route) |
| 3 | call | Server (Express API) → Database (SQL Server) | EXEC pagar_cita_en_linea (pending procedure) |
| 4 | self | Database (SQL Server) | Applies RT-01 to the appointment; status 1 and deadline still valid? |
|  | alt |  | [pending and within the deadline] |
| 5 | self | Database (SQL Server) | INSERT pago_en_linea; payment reference «paid»; appointment 1 → 2; audit log; COMMIT |
| 6 | return | Server (Express API) → Browser | 200 appointment paid |
| 7 | call | Browser → Patient | Confirmation: «Pagada pendiente por atender» |
|  | other branch |  | [deadline expired or appointment no longer pending] |
| 8 | return | Server (Express API) → Browser | 409 appointment cancelled for non-payment |
| 9 | call | Browser → Patient | Reports it; no payment is recorded |
|  | other branch |  | [the simulated payment fails] |
| 10 | return | Server (Express API) → Browser | 402 payment rejected |
| 11 | call | Browser → Patient | The appointment stays in status 1; the patient can retry within the deadline |
|  | end |  |  |

### SD-03 Attend the consultation and close it

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Doctor → Browser | On the agenda presses «Iniciar consulta» |
| 2 | call | Browser → Server (Express API) | POST start consultation {appointment} |
| 3 | self | Server (Express API) | requireHospitalNetwork: is the IP in HOSPITAL_NETWORK_CIDRS? (R-RED) |
|  | break |  | [outside the hospital network] |
| 4 | return | Server (Express API) → Browser | 403 OUTSIDE_HOSPITAL_NETWORK |
| 5 | call | Browser → Doctor | «Disponible solo desde la red del hospital»; ends without reading data |
|  | end |  |  |
| 6 | call | Server (Express API) → Database (SQL Server) | EXEC iniciar_consulta: the doctor's appointment, status 2 and with an arrival? |
| 7 | return | Server (Express API) → Browser | 201 in-progress prescription + medical record (CU-23) and results |
|  | loop |  | [while the doctor writes] |
| 8 | call | Browser → Server (Express API) | PUT autosave {revision, data} |
| 9 | call | Server (Express API) → Database (SQL Server) | EXEC guardar_consulta with revision check |
|  | alt |  | [revision current] |
| 10 | return | Server (Express API) → Browser | 200 «Guardado» |
|  | other branch |  | [another tab saved first] |
| 11 | return | Server (Express API) → Browser | 409 conflict; does not overwrite |
|  | end |  |  |
|  | end |  |  |
|  | alt |  | [the doctor closes the consultation] |
| 12 | call | Doctor → Browser | Presses «Cerrar consulta» and confirms |
| 13 | self | Browser | Are there pending or failed saves? If so, it blocks and ends here |
| 14 | call | Browser → Server (Express API) | POST close consultation |
| 15 | call | Server (Express API) → Database (SQL Server) | EXEC cerrar_consulta (transaction) |
| 16 | self | Database (SQL Server) | Validates required fields; issues the prescription with folio and frozen data; appointment 2 → 6; audit log |
| 17 | return | Server (Express API) → Browser | 200 prescription issued |
| 18 | call | Browser → Doctor | Shows the final prescription |
|  | other branch |  | [the consultation cannot be completed (CU-22)] |
| 19 | call | Doctor → Browser | «Declarar incompleta» with a reason |
| 20 | call | Browser → Server (Express API) | POST declare incomplete {reason} |
| 21 | call | Server (Express API) → Database (SQL Server) | EXEC declarar_consulta_incompleta |
| 22 | self | Database (SQL Server) | Prescription → incomplete (not issued); appointment → 8; opens caso_seguimiento_consulta |
| 23 | return | Server (Express API) → Browser | 200 case opened |
|  | other branch |  | [the doctor leaves without closing] |
| 24 | self | Database (SQL Server) | The consultation stays in progress under «Por cerrar» for up to 24 h (RT-03) |
|  | end |  |  |

### SD-04 Register the arrival

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Receptionist → Browser | Looks up the appointment or service in «Registro de llegada» |
| 2 | call | Browser → Server (Express API) | GET arrival registration |
| 3 | self | Server (Express API) | requireHospitalNetwork: is the IP in HOSPITAL_NETWORK_CIDRS? (R-RED) |
|  | break |  | [outside the hospital network] |
| 4 | return | Server (Express API) → Browser | 403 OUTSIDE_HOSPITAL_NETWORK |
| 5 | call | Browser → Receptionist | «Disponible solo desde la red del hospital»; ends without reading data |
|  | end |  |  |
| 6 | call | Server (Express API) → Database (SQL Server) | Queries the day's appointments and services |
| 7 | return | Server (Express API) → Browser | 200 list with status and window |
| 8 | call | Receptionist → Browser | Chooses the row and checks the identification in person |
|  | alt |  | [no official identification, or a minor without a guardian with identification] |
| 9 | call | Browser → Receptionist | Not registered; the patient may come back within the window. Ends without saving |
|  | other branch |  | [identification verified] |
| 10 | call | Receptionist → Browser | Enters the document type and confirms |
| 11 | call | Browser → Server (Express API) | POST register arrival {appointment or service, document type} |
| 12 | call | Server (Express API) → Database (SQL Server) | EXEC registrar_llegada: validates before saving |
|  | alt |  | [appointment cancelled (statuses 3, 4, 5)] |
| 13 | return | Server (Express API) → Browser | 409 «La cita está cancelada»; ends without saving |
|  | other branch |  | [unpaid appointment (status 1)] |
| 14 | return | Server (Express API) → Browser | 409 «La cita no está pagada»; ends without saving |
|  | other branch |  | [before the window (more than 15 min early)] |
| 15 | return | Server (Express API) → Browser | 409 «Aún no abre el registro»; the patient may come back |
|  | other branch |  | [after the window (more than 15 min late)] |
| 16 | return | Server (Express API) → Browser | 409 «Fuera de tiempo»; the appointment stays as «No acudió» (RT-02) |
| 17 | call | Browser → Receptionist | If the appointment was not a free one and 48 h have not passed since the «No acudió», offers the free replacement (CU-45) |
|  | other branch |  | [consultation in status 2 within the window] |
| 18 | self | Database (SQL Server) | INSERT arrival (document type); final |
| 19 | return | Server (Express API) → Browser | 201 arrival registered |
| 20 | call | Browser → Receptionist | The doctor sees it as «Llegada registrada» |
|  | other branch |  | [paid service within the window] |
| 21 | return | Server (Express API) → Browser | active technicians of the service's laboratory |
| 22 | call | Receptionist → Browser | Assigns a technician |
| 23 | self | Database (SQL Server) | INSERT arrival + assigned technician; final |
| 24 | return | Server (Express API) → Browser | 201 arrival and technician registered |
|  | end |  |  |
|  | end |  |  |

### SD-05 Sell medications

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Cashier → Browser | Starts a sale |
| 2 | call | Browser → Server (Express API) | POST new sale |
| 3 | self | Server (Express API) | requireHospitalNetwork: is the IP in HOSPITAL_NETWORK_CIDRS? (R-RED) |
|  | break |  | [outside the hospital network] |
| 4 | return | Server (Express API) → Browser | 403 OUTSIDE_HOSPITAL_NETWORK |
| 5 | call | Browser → Cashier | «Disponible solo desde la red del hospital»; ends without reading data |
|  | end |  |  |
|  | opt |  | [brings a hospital prescription] |
| 6 | call | Cashier → Browser | Enters the folio |
| 7 | call | Browser → Server (Express API) | GET prescription by folio |
| 8 | call | Server (Express API) → Database (SQL Server) | Reads only the folio and medication names (RN-31) |
| 9 | return | Server (Express API) → Browser | 200 folio and medications |
|  | end |  |  |
|  | loop |  | [for each medication] |
| 10 | call | Cashier → Browser | Adds medication and quantity |
| 11 | call | Browser → Server (Express API) | POST sale line |
| 12 | call | Server (Express API) → Database (SQL Server) | Validates stock and whether it requires a prescription |
|  | alt |  | [requires a prescription and it is not verified] |
| 13 | return | Server (Express API) → Browser | 422 «Verifica la receta»; the line is not added |
|  | other branch |  | [insufficient stock] |
| 14 | return | Server (Express API) → Browser | 409 «Existencias insuficientes»; the line is not added |
|  | other branch |  | [valid] |
| 15 | return | Server (Express API) → Browser | 200 line added and total |
|  | end |  |  |
|  | end |  |  |
| 16 | call | Cashier → Browser | Reviews the sale with the buyer and presses «Cobrar» |
| 17 | call | Browser → Server (Express API) | POST collect sale |
| 18 | call | Server (Express API) → Database (SQL Server) | EXEC cobrar_venta (transaction) |
|  | alt |  | [stock is still sufficient] |
| 19 | self | Database (SQL Server) | Final sale; inventory movement (outflow); total fn_total_venta |
| 20 | return | Server (Express API) → Browser | 200 sale collected |
| 21 | call | Browser → Cashier | Issues the ticket |
|  | other branch |  | [another sale exhausted the stock in the meantime] |
| 22 | return | Server (Express API) → Browser | 409; ROLLBACK, nothing is collected |
|  | end |  |  |

### SD-06 Register and collect the purchase of services

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Receptionist → Server (Express API) | Identifies the patient or looks up a customer without an account (suggestions, D-58) |
| 2 | self | Server (Express API) | Network control (R-RED) on every staff request |
|  | alt |  | [new customer without an account] |
| 3 | call | Server (Express API) → Database (SQL Server) | INSERT cliente_sin_cuenta |
|  | other branch |  | [returning customer] |
| 4 | call | Server (Express API) → Database (SQL Server) | Reuses the record and updates contact details |
|  | end |  |  |
| 5 | call | Receptionist → Server (Express API) | Services, date and time → register purchase |
| 6 | call | Server (Express API) → Database (SQL Server) | INSERT reserva_servicio + requests «por cobrar» |
| 7 | return | Server (Express API) → Receptionist | purchase registered; sent to the cash desk |
| 8 | call | Cashier → Server (Express API) | Looks up the customer by name or phone |
| 9 | call | Server (Express API) → Database (SQL Server) | Purchases to collect |
|  | alt |  | [has purchases to collect] |
| 10 | call | Cashier → Server (Express API) | Reviews and collects |
| 11 | call | Server (Express API) → Database (SQL Server) | Final sale with service lines; services → «Por realizar» |
| 12 | return | Server (Express API) → Cashier | 200; issues the ticket (same step as SD-05) |
|  | other branch |  | [has no purchases to collect] |
| 13 | return | Server (Express API) → Cashier | «No hay compras por cobrar»; ends |
|  | end |  |  |

### SD-07 Cancel an appointment

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Patient → Browser | In the detail presses «Cancelar» |
| 2 | call | Browser → Server (Express API) | GET refund percentage |
| 3 | call | Server (Express API) → Database (SQL Server) | fn_porcentaje_reembolso(start, now) |
| 4 | return | Server (Express API) → Browser | 100 / 50 / 0 % |
| 5 | call | Patient → Browser | Confirms after seeing the percentage |
| 6 | call | Browser → Server (Express API) | POST cancel appointment |
| 7 | call | Server (Express API) → Database (SQL Server) | EXEC cancelar_cita_paciente |
|  | alt |  | [the appointment has already started or is not in status 1 or 2] |
| 8 | return | Server (Express API) → Browser | 409; nothing changes |
|  | other branch |  | [status 1 (unpaid)] |
| 9 | self | Database (SQL Server) | appointment → 4; payment reference voided; no refund |
| 10 | return | Server (Express API) → Browser | 200 cancelled |
|  | other branch |  | [status 2 (paid)] |
| 11 | self | Database (SQL Server) | appointment → 4; solicitud_reembolso with the percentage if greater than 0 |
| 12 | return | Server (Express API) → Browser | 200 cancelled and refund created |
|  | end |  |  |

### SD-08 Cancellation requested by the doctor

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Doctor → Server (Express API) | Request cancellation {appointment, reason} |
| 2 | self | Server (Express API) | Network control (R-RED) |
| 3 | call | Server (Express API) → Database (SQL Server) | Validates: the doctor's appointment, not started, no other request |
| 4 | self | Database (SQL Server) | INSERT solicitud_cancelacion «Pendiente» |
| 5 | return | Server (Express API) → Doctor | request sent |
| 6 | call | Receptionist → Server (Express API) | Opens the request and decides |
|  | alt |  | [approves] |
| 7 | call | Server (Express API) → Database (SQL Server) | appointment → 5; 100% refund if it was paid; request «Aprobada» |
| 8 | return | Server (Express API) → Receptionist | approved |
|  | other branch |  | [rejects with a note] |
| 9 | call | Server (Express API) → Database (SQL Server) | request «Rechazada»; the appointment does not change |
| 10 | return | Server (Express API) → Receptionist | rejected |
|  | end |  |  |
| 11 | return | Server (Express API) → Doctor | the doctor sees the decision |

### SD-09 Choose follow-up or refund

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Patient → Browser | Opens the incomplete-consultation case |
| 2 | call | Browser → Server (Express API) | GET case |
| 3 | return | Server (Express API) → Browser | reason and options; follow-up only if 48 h have not passed |
|  | alt |  | [chooses refund] |
| 4 | call | Browser → Server (Express API) | POST choose refund |
| 5 | call | Server (Express API) → Database (SQL Server) | solicitud_reembolso 100% of the original payment; closes the case |
| 6 | return | Server (Express API) → Browser | refund created |
|  | other branch |  | [chooses follow-up and 48 h have not passed] |
| 7 | call | Patient → Browser | Chooses doctor (same specialty) and time slot |
| 8 | call | Browser → Server (Express API) | POST book follow-up |
| 9 | call | Server (Express API) → Database (SQL Server) | Agenda rules; appointment in status 2 without payment reference, linked to the case; closes the case |
| 10 | return | Server (Express API) → Browser | follow-up appointment |
|  | other branch |  | [48 h have passed] |
| 11 | return | Server (Express API) → Browser | 409 only the refund remains |
|  | end |  |  |

### SD-10 Buy services online

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Patient → Browser | Chooses person, services, date and time |
| 2 | call | Browser → Server (Express API) | GET service time slots (next 30-min slot up to 3 months) |
| 3 | call | Patient → Browser | Reviews and pays |
| 4 | call | Browser → Server (Express API) | POST buy services |
|  | alt |  | [payment approved] |
| 5 | call | Server (Express API) → Database (SQL Server) | Transaction: reserva_servicio, requests «Por realizar», payment |
| 6 | return | Server (Express API) → Browser | 201 receipt |
|  | other branch |  | [payment rejected] |
| 7 | return | Server (Express API) → Browser | 402; nothing is created |
|  | end |  |  |

### SD-11 Sign in

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | User → Browser | Identifier and password |
| 2 | call | Browser → Server (Express API) | POST sign in |
| 3 | call | Server (Express API) → Database (SQL Server) | EXEC validar_credenciales (hash) |
|  | alt |  | [incorrect credentials or inactive account] |
| 4 | call | Server (Express API) → Database (SQL Server) | Records the attempt |
| 5 | return | Server (Express API) → Browser | 401 generic message |
|  | other branch |  | [staff outside the hospital network] |
| 6 | return | Server (Express API) → Browser | 403 OUTSIDE_HOSPITAL_NETWORK |
|  | other branch |  | [valid] |
| 7 | call | Server (Express API) → Database (SQL Server) | Records the sign-in |
| 8 | return | Server (Express API) → Browser | 200 session and role |
| 9 | call | Browser → User | Home screen of the role |
|  | end |  |  |

### SD-12 Time-based rules

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
|  | loop |  | [every minute (mechanism pending) or when the agenda is queried] |
| 1 | call | Server scheduled process → Database (SQL Server) | EXEC usp_vencer_citas (RT-01, implemented) |
| 2 | self | Database (SQL Server) | Appointments in status 1 with an expired deadline → 3; payment reference expired; audit log |
| 3 | call | Server scheduled process → Database (SQL Server) | marcar_no_acudio (RT-02) |
| 4 | self | Database (SQL Server) | Status 2 without arrival at start + 15 min → 7; services without arrival → «No acudió» |
| 5 | call | Server scheduled process → Database (SQL Server) | cerrar_ventana_clinica (RT-03) |
| 6 | self | Database (SQL Server) | Consultation in progress at start + 24 h → incomplete prescription, appointment 8, case opened |
| 7 | call | Server scheduled process → Database (SQL Server) | realizar_servicios (RT-04) |
| 8 | self | Database (SQL Server) | Service with arrival at the end of its hour → «Realizado» and result |
|  | end |  |  |

### SD-13 Read-only queries

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Actor → Browser | Opens the list or the detail |
| 2 | call | Browser → Server (Express API) | GET resource |
|  | opt |  | [the actor is staff] |
| 3 | self | Server (Express API) | Network control (R-RED) and role |
|  | end |  |  |
| 4 | call | Server (Express API) → Database (SQL Server) | SELECT from the view that corresponds to the role |
|  | alt |  | [there is data] |
| 5 | return | Server (Express API) → Browser | 200 data |
|  | other branch |  | [no data] |
| 6 | return | Server (Express API) → Browser | 200 []; empty state |
|  | end |  |  |

### SD-14 Record creation and changes

| No. | Type | From → to | Message or fragment |
| --- | --- | --- | --- |
| 1 | call | Actor → Browser | Enters or changes the data and confirms |
| 2 | call | Browser → Server (Express API) | POST or PUT |
|  | opt |  | [the actor is staff] |
| 3 | self | Server (Express API) | Network control (R-RED) and role |
|  | end |  |  |
| 4 | call | Server (Express API) → Database (SQL Server) | EXEC procedure of the operation |
|  | alt |  | [lock violated (duplicate, pending items, active guardian, minimum number of specialties…)] |
| 5 | return | Server (Express API) → Browser | 409/422 reason; ROLLBACK |
|  | other branch |  | [valid] |
| 6 | self | Database (SQL Server) | Saves and records in the audit log |
| 7 | return | Server (Express API) → Browser | 200/201 |
|  | end |  |  |

## 5. Pending decisions

| Topic | Detail |
| --- | --- |
| Mixed sale (medications and services on one ticket) | The database allows it (linea_venta has a medication or a service), but no decision says whether the cash desk collects both in the same sale. They were drawn as separate flows (SD-05 and SD-06) that share the ticket issuing. |
| Mechanism of the time-based rules (SD-12) | SQL Server Express does not include SQL Agent: it remains to decide between a scheduled process of the Node.js server, evaluation on query, or both. |
| Routes and procedures of SD-02 to SD-11 and SD-14 | The route and procedure names are proposed business operations; they will be fixed when the 3rd submission is implemented. |
| Response to a network failure outside Book an appointment | Only Book an appointment currently distinguishes the unknown outcome. It remains to confirm that paying, cancelling and collecting follow the same rule: with no response, check the status before retrying. |
| Arrival-registration window before the start | The message «Aún no abre el registro» assumes that before start − 15 min the request is rejected and the patient may come back; RN-51 sets the window but not the message. |
