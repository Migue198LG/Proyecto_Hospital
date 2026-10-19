# View map and design agreements

Status: draft v0.4, 2026-10-18 (service screens under D-26; login identifiers under D-27; reception's cashier-account management under D-28). Confirmed objective D-06: explore the general map of the five roles. This document owns the `UI-*` identifiers and the agreements every mockup must preserve; the design assignment for Claude Design is the [role navigation map brief](briefs/role-navigation-map.md). Mockups are pending.

## Agreements the mockup must preserve

- Everything is web-based. Patient: mobile and computer. Doctor: computer/tablet. Reception, cashier, and administration: web interfaces focused on computer use.
- Reception, cashier, and administrator functions require VPN access to the hospital's private network. The same restriction applies to the doctor's consultation, medical record, and prescription views (UI-D02/UI-D03/UI-D04; D-09). Without VPN access, show the access-denied state without patient or clinical content. The prototype only represents the behavior; policy for other doctor views remains in P-10.
- Reception manages scheduling and online cancellation approvals. Consultation prepayment by línea de captura, cancellations, and refunds are managed online without cashier intervention (D-04). The cashier collects only medication and additional-service payments. Cancellation does not mean a refund has already been executed.
- Reception has no prescriptions, medical records, or payment collection actions.
- Reception registers, views, and deactivates cashier accounts (D-28); the administrator does the same and also reactivates them. Reception's staff screen offers no action on administrator accounts, no reactivation, and no role change, and shows no sales or payment data of the cashier.
- Doctors cannot register themselves or edit their name, CURP, professional license number, employee number, or specialty. They request cancellation for reception's approval.
- Patients sign in with their registered e-mail; doctors, administrators, receptionists, and cashiers sign in with their institutional identifier (D-27). The login screen separates both accesses, shows the identifier format as a hint, and its messages never reveal whether an account exists, the specialty, permissions, or medical data (RNF-11).
- There is no Reschedule button. Canceling and requesting a new appointment are separate operations.
- Scheduling: specialty/cost → doctor → date → time slot → review → appointment confirmation document with a línea de captura for online prepayment and an 8-hour deadline.
- Dates from 48 hours to three months in advance; available time slots within the working schedule; no other pending appointment with the same doctor.
- The online consultation channel is confirmed; the provider, verification mechanism, and real-versus-simulated integration remain open (P-01/P-05/P-07), as do detailed administrator permissions and inventory rules. Do not turn a visual control into a business decision.

## Proposed navigation

| Profile | Main menu | Landing view |
| --- | --- | --- |
| Patient | Home, Schedule, Services, My appointments, My data | Next appointment and payment deadline, if applicable; pending in-hospital order or scheduled service when applicable |
| Doctor | Schedule, Consultations, Services, Prescriptions, Requests, My profile | Today's schedule |
| Receptionist | Home, Schedule, Patients, Staff, Cancellations | Appointments and pending requests |
| Cashier | Home, Sales, Receipts, Stock | Medication and additional-service sales |
| Administrator | Home, Users, Catalogs, Pharmacy, Services, Service incidents, Audit logs | Proposed administrative summary |

The placement of functions in menus is proposed. Permissions for shared administrative registration operations must be resolved in P-02.

## View inventory and traceability

IDs are preserved even if names change. A view can be implemented as a page, tab, or dialog; that decision is validated through the mockup.

| ID | View | Content and main action | References |
| --- | --- | --- | --- |
| UI-C01 | Login | Two accesses on one screen: "Acceso de pacientes" with "Correo electrónico" and password, and "Acceso de personal" with "Identificador institucional" (format hint such as `DOC-CAR-00001`, `ADM-00001`, `REC-00001`, `CAJ-00001`; input normalized to uppercase) and password; patient registration link; states: invalid e-mail format, invalid identifier format, invalid credentials (generic), inactive account, unauthorized role, VPN access required, and a generic failure that does not reveal whether the account exists; no message shows specialty, permissions, or medical data | RF-01; RNF-03/RNF-04/RNF-11; D-27; RN-40/RN-41 |
| UI-C02 | Patient registration | Personal and access data; the registered e-mail becomes the login identifier (D-27); other fields pending | RF-02; D-27; P-09 |
| UI-C03 | Internal access unavailable | Explain the VPN restriction and allow retrying; also represent an expired session | RNF-03; P-10 |
| UI-P01 | Patient home | Next appointment, status, payment deadline, and access to scheduling | RF-06/08 |
| UI-P02 | My data | View personal details; editing only if agreed | RF-02; P-09 |
| UI-P03 | Schedule appointment | Steps for specialty, doctor, date, time slot, optional additional services marked as online-bookable (each with price; `Servicio personalizado` never offered), and review with the combined total | RF-05/RF-20; RN-01/02/03/04; RN-35/RN-37; D-26 |
| UI-P04 | Appointment confirmation | Reference number, appointment data, línea de captura, deadline, and online prepayment instructions; when services were added, each service with its frozen price and the combined total; no cashier step | RF-06/RF-20; D-04; D-26; RN-33; P-01 |
| UI-P05 | My appointments and details | Date/status filters, confirmation document, cancellation, history, and link to the pending payment order of an attended appointment (UI-P09) | RF-08/09; D-25 |
| UI-P06 | Confirm cancellation | Applicable policy and estimated refund before accepting online; link to refund tracking | RF-09/10; RN-07; D-04 |
| UI-P07 | Online payment of a reference | Línea de captura, amount (consultation fee plus added services, or services only), deadline, payment instructions, and verified status with the prepaid mark per service; integration not yet selected | RF-07/RF-20/RF-21; D-04; D-26; P-01/P-05 |
| UI-P08 | Online consultation refund tracking | Entitlement, processing, verified execution or failure; no cashier visit | RF-10; D-04; P-07 |
| UI-P09 | Pending in-hospital payment order | Folio, patient name and identifier, mandatory performed-service lines, optional prescribed-medication lines (name, presentation, unit, quantity, price), total, payment state, and issue time; prepaid services shown as already paid; printed at the consultation; no clinical content beyond item names | RF-19; D-25; D-26; RN-30/RN-31/RN-32/RN-34 |
| UI-P10 | Book services only | Select online-bookable services, date and time when the service requires scheduling, review the total, receive the service booking folio and the payment reference; never presented as a consultation; policy fields marked open (P-22) | RF-21; D-26; RN-35; P-22/P-24; proposed view |
| UI-P11 | My services | Requested, scheduled, paid, performed, canceled, or failed services with origin (consultation, booking, service-only booking), payment status and channel, date and place, and the prepaid mark; link to the pending order or payment reference | RF-22; D-26; RN-33/RN-39; proposed view |
| UI-D01 | Doctor schedule | Day/week, patients, time slots, and consultation rooms | RF-08 |
| UI-D02 | Consultation | Identity panel with the patient's name, appointment data, and permitted clinical information, and a mandatory identity-verification action; resumable consultation-in-progress fields for findings, measurements, diagnosis, treatment, observations, outcome, prescription entries, and service selections; persistent `Saving`, `Saved at <time>`, `Could not save`, and revision-conflict states plus manual save and an unsaved-changes exit warning; explicit close action disabled until the latest revision is saved and mandatory fields pass validation; closure creates the final prescription, service order, and in-hospital payment order, queues the prescription PDF for the patient's registered e-mail, and marks the appointment Completed; the screen reports e-mail pending/sent/failed without claiming success early, offers retry when failed, and, when no registered e-mail exists, reports that only the printable copy is available; requires hospital-network VPN access | RF-11/RF-12/RF-19; RNF-03; D-09; D-25; D-26; D-30/D-31; RN-29/RN-30/RN-32/RN-37/RN-45/RN-46; P-06/P-21/P-25 |
| UI-D03 | Medical record | Allergies, blood type, medical history, weight, height, and consultations; requires hospital-network VPN access | RF-11; RNF-03; D-09; P-04/P-12 |
| UI-D04 | Prescriptions | List of final prescriptions, medication instructions, printable view always available, and e-mail delivery state (pending, sent, failed with retry, or no registered e-mail); requires hospital-network VPN access | RF-12; RNF-03; D-09; D-25; D-31; RN-46; P-25 |
| UI-D05 | My profile | Sensitive data for viewing, including the institutional identifier read-only, and working schedule | RN-12/13; RN-43; D-27 |
| UI-D06 | Cancellation requests | Submit a request and track reception's response | RF-09; RN-08 |
| UI-D07 | Services of my consultations | Requested and performed services per consultation with their request, payment, and fulfillment states; mark a service the doctor personally performed as in progress or performed with start, completion, location, and outcome; corrections while the consultation is open, appended corrections afterwards; other performers pending P-21; requires hospital-network VPN access | RF-22; D-26; RN-39; PRN-17; P-21; proposed view |
| UI-R01 | Reception home | Today's schedule and cancellation requests | RF-08/09 |
| UI-R02 | General schedule | Filters by doctor, specialty, consultation room, and date; appointment creation and details; scheduled services and service-only bookings shown by date and room without clinical indication | RF-05/08/09; RF-21/RF-22; D-26; P-24 |
| UI-R03 | Patients | Search, registration, administrative record, and appointments | RF-02/08; RN-14 |
| UI-R04 | Staff | Register/view doctors, receptionists, and cashiers; deactivate a cashier account with a confirmation dialog that requires a reason (D-28); state shown as active or inactive; the institutional identifier is generated on save, shown read-only, and never editable; no create, deactivate, or reactivate action for administrators, no reactivation, and no role field; no sales, receipts, or clinical data; working schedules according to agreed permissions | RF-03/04; RN-11/15; RN-42/RN-43/RN-44; D-27; D-28; P-02 |
| UI-R05 | Cancellations | Doctors' requests, approval, and patient cancellations | RF-09; RN-07/08 |
| UI-K01 | Cashier home | Queue of unpaid in-hospital payment orders from consultations, distinguishing orders with mandatory performed-service lines; medication and additional-service sales; service-payment incidents recorded at end of visit; proposed daily summary; no consultation payments | RF-14/RF-19/RF-22; D-04; D-25; D-26; RN-31/RN-32 |
| UI-K02 | Retired: appointment payments at cashier | Historical identifier retained; excluded from navigation and permissions; online replacement UI-P07 | D-04; RF-07 |
| UI-K03 | Sale | Start from a pending in-hospital order (by folio or patient name) or from scratch for a registered patient or a named walk-in customer; mandatory performed-service lines cannot be removed, optional medication lines can; prepaid services shown as paid and not chargeable; prescription verification prompt before fulfillment when a service supplies a prescription medication; items, quantities, prices, total, collection, receipt; no diagnosis, findings, dosage instructions, or medical record | RF-14/RF-19; RN-16/22; RN-30/RN-31/RN-32/RN-33/RN-34/RN-36; D-25; D-26; P-08 |
| UI-K04 | Sales receipts | View and retrieve receipts again | RF-14; reprinting proposed |
| UI-K05 | Retired: consultation refunds at cashier | Historical identifier retained; excluded from navigation and permissions; online tracking UI-P08 | D-04; RF-10 |
| UI-K06 | Stock | View available medications, without clinical content | RF-13; proposed permissions P-02 |
| UI-A01 | Administrator home | Administrative summary; metrics to validate | Proposal; RF-08/13/15 |
| UI-A02 | Users and employees | Accounts, profiles, access, institutional identifiers (read-only), deactivation and reactivation with their audit trail, including cashier accounts that reception may also register and deactivate (D-28); remaining permissions to resolve | RF-03; RN-15; RN-43/RN-44; D-27; D-28; P-02 |
| UI-A03 | Catalogs | Specialties/costs, consultation rooms, and working schedules according to P-02 | RF-04 |
| UI-A04 | Pharmacy | Medications, prices, inventory, and proposed stock entries | RF-13; P-02/P-08 |
| UI-A05 | Services | Catalog and prices for additional services | RF-14; RN-18; P-02 |
| UI-A06 | Audit logs | Filters and activity viewing; no editing/deleting or opening clinical content by default | RF-15; RN-17; P-12 |
| UI-A07 | Service catalog, incidents, and custom-service review | Maintain names, descriptions, activation, prices, online availability, specialty mappings, scheduling and payment-before flags, and the `Servicio personalizado` fixed price; review service-payment incidents and repeated custom-service descriptions for promotion; no clinical content | RF-23/RF-22; D-26; RN-32/RN-37/RN-38; P-02/P-23; proposed view |

Do not give administrators all access by default: their detailed matrix must be agreed. Their expanded functions in this inventory are proposals.

## Relationships between profiles

- **Appointment:** patient or reception schedules → confirmation document/línea de captura/deadline → patient pays online → system verifies payment → doctor views the schedule and provides care.
- **Expiration:** appointment without confirmation within the deadline → cancellation for nonpayment → slot becomes available. The actual automatic process is designed later.
- **Doctor cancellation:** doctor requests online → reception decides online → if approved, appointment canceled with 100% refund entitlement → online refund processing and verified result; no cashier intervention.
- **Patient cancellation:** patient or reception cancels online → calculation according to policy → online refund processing and verified result, when applicable.
- **Consultation and services (D-25, D-26, D-30, D-31):** doctor verifies identity → system starts or resumes the consultation in progress → clinical fields, prescription entries, and service selections autosave with a visible state and revision check → doctor explicitly closes only after the latest save succeeds → one transaction creates the final prescription, service order, and in-hospital payment order, queues the prescription e-mail, marks the appointment Completed, and writes history → the system sends the PDF after commit and records the delivery result → patient pays mandatory services and chosen medications at the cashier during the visit → cashier issues the receipt; the consultation fee was prepaid online; a performed service left unpaid becomes an incident.
- **Services online (D-26):** patient adds services while booking, or books services only → payment reference with the combined total → verified payment marks services prepaid → service performed at the hospital on its date → fulfillment recorded with performer and times; prepaid services are never charged at the cashier.
- **Sale:** cashier starts from a pending payment order or selects medication/service for a walk-in customer → records payment and sales receipt → inventory is updated according to rules to be validated.
- **Administration:** maintains the catalogs and accounts used by other profiles, according to permissions still to be agreed.

The online prepayment channel is confirmed (D-04). Do not require a cashier visit for consultation payment/cancellation/refund, or claim a live payment integration while P-01 remains open. Doctor approvals by reception remain in the online workflow.

## States to explore

| Area | States and variants |
| --- | --- |
| Staff accounts | Cashier registered with its issued identifier; cashier deactivation confirmation with required reason; cashier already inactive; deactivated cashier with sales history (read-only, never deleted); action unavailable for administrator accounts; request rejected by the server (D-28) |
| Common | Loading, empty, error, expired session, access denied by role/VPN; login: invalid e-mail format, invalid institutional identifier format, invalid credentials, inactive account, unauthorized role, VPN access required, generic authentication failure |
| Schedule | With appointments, no appointments, no time slots, slot taken during confirmation, invalid date |
| Patient | No upcoming appointment, awaiting payment, paid, expired, canceled, completed, no-show; services requested, awaiting payment, paid or prepaid, scheduled, performed, canceled, failed; service-only booking awaiting payment or paid (policy open, P-22) |
| Cancellation | Refund of 100/50/0%; doctor's request pending/approved/rejected, as a proposal |
| Cashier | Sale/receipt not found, sale already collected, sale without items, insufficient stock; pending order not found, already paid, expired, or canceled; mandatory performed-service line (cannot be removed), optional medication line removed, prepaid service (not chargeable), prescription required before fulfillment, unpaid-after-performance incident; no consultation-payment/refund actions |
| Online consultation payment/refund | Invalid or expired línea de captura, awaiting verification, duplicate/late notification, payment failure, refund pending/processing/completed/failed; detailed reconciliation in P-01/P-05/P-07 |
| Doctor | Patient with no medical history, recorded allergy, new prescription, and existing prescription; identity not confirmed; consultation saving, saved, failed, resumed, or conflicting with a newer tab; unsaved exit warning; close blocked by an unsaved revision or missing mandatory field; prescription e-mail pending, sent, or failed with retry; specialty catalog empty, inactive service, `Servicio personalizado` without description or reason, service requested versus performed, correction after fulfillment, order summary with nothing to pay |

The error states shown are design scenarios; they must be linked to acceptance criteria before implementation. Do not create new appointment statuses without updating their specification.

The visual direction, the prompt for Claude Design, the acceptance checklist, and the record of what was actually produced live in the [role navigation map brief](briefs/role-navigation-map.md); when the design comes back, its decisions are incorporated here and in the owner documents before any implementation is assigned.
