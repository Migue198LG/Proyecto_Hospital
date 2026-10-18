# View map and design agreements

Status: draft v0.2, 2026-10-17. Confirmed objective D-06: explore the general map of the five roles. This document owns the `UI-*` identifiers and the agreements every mockup must preserve; the design assignment for Claude Design is the [role navigation map brief](briefs/role-navigation-map.md). Mockups are pending.

## Agreements the mockup must preserve

- Everything is web-based. Patient: mobile and computer. Doctor: computer/tablet. Reception, cashier, and administration: web interfaces focused on computer use.
- Reception, cashier, and administrator functions require VPN access to the hospital's private network. The same restriction applies to the doctor's consultation, medical record, and prescription views (UI-D02/UI-D03/UI-D04; D-09). Without VPN access, show the access-denied state without patient or clinical content. The prototype only represents the behavior; policy for other doctor views remains in P-10.
- Reception manages scheduling and online cancellation approvals. Consultation prepayment by línea de captura, cancellations, and refunds are managed online without cashier intervention (D-04). The cashier collects only medication and additional-service payments. Cancellation does not mean a refund has already been executed.
- Reception has no prescriptions, medical records, or payment collection actions.
- Doctors cannot register themselves or edit their name, CURP, professional license number, employee number, or specialty. They request cancellation for reception's approval.
- There is no Reschedule button. Canceling and requesting a new appointment are separate operations.
- Scheduling: specialty/cost → doctor → date → time slot → review → appointment confirmation document with a línea de captura for online prepayment and an 8-hour deadline.
- Dates from 48 hours to three months in advance; available time slots within the working schedule; no other pending appointment with the same doctor.
- The online consultation channel is confirmed; the provider, verification mechanism, and real-versus-simulated integration remain open (P-01/P-05/P-07), as do detailed administrator permissions and inventory rules. Do not turn a visual control into a business decision.

## Proposed navigation

| Profile | Main menu | Landing view |
| --- | --- | --- |
| Patient | Home, Schedule, My appointments, My data | Next appointment and payment deadline, if applicable |
| Doctor | Schedule, Consultations, Prescriptions, Requests, My profile | Today's schedule |
| Receptionist | Home, Schedule, Patients, Staff, Cancellations | Appointments and pending requests |
| Cashier | Home, Sales, Receipts, Stock | Medication and additional-service sales |
| Administrator | Home, Users, Catalogs, Pharmacy, Services, Audit logs | Proposed administrative summary |

The placement of functions in menus is proposed. Permissions for shared administrative registration operations must be resolved in P-02.

## View inventory and traceability

IDs are preserved even if names change. A view can be implemented as a page, tab, or dialog; that decision is validated through the mockup.

| ID | View | Content and main action | References |
| --- | --- | --- | --- |
| UI-C01 | Login | Credentials, account-based access, patient registration link | RF-01 |
| UI-C02 | Patient registration | Personal and access data; fields pending | RF-02; P-09 |
| UI-C03 | Internal access unavailable | Explain the VPN restriction and allow retrying; also represent an expired session | RNF-03; P-10 |
| UI-P01 | Patient home | Next appointment, status, payment deadline, and access to scheduling | RF-06/08 |
| UI-P02 | My data | View personal details; editing only if agreed | RF-02; P-09 |
| UI-P03 | Schedule appointment | Steps for specialty, doctor, date, time slot, and review | RF-05; RN-01/02/03/04 |
| UI-P04 | Appointment confirmation | Reference number, appointment data, línea de captura, deadline, and online prepayment instructions; no cashier step | RF-06; D-04; P-01 |
| UI-P05 | My appointments and details | Date/status filters, confirmation document, cancellation, history, and link to the pending payment order of an attended appointment (UI-P09) | RF-08/09; D-25 |
| UI-P06 | Confirm cancellation | Applicable policy and estimated refund before accepting online; link to refund tracking | RF-09/10; RN-07; D-04 |
| UI-P07 | Online consultation payment | Línea de captura, amount, deadline, payment instructions, and verified status; integration not yet selected | RF-07; D-04; P-01/P-05 |
| UI-P08 | Online consultation refund tracking | Entitlement, processing, verified execution or failure; no cashier visit | RF-10; D-04; P-07 |
| UI-P09 | Pending payment order | Folio, items, quantities, prices, total, validity, and state of the order issued at the consultation, also printed at the consultation; item names only, no clinical content | RF-19; D-25; RN-30/RN-31; P-18/P-19; proposed view |
| UI-D01 | Doctor schedule | Day/week, patients, time slots, and consultation rooms | RF-08 |
| UI-D02 | Consultation | Identity panel with the patient's name and the relevant appointment and medical-record data; findings, weight, height, diagnosis, treatment, and observations; prescription with medications and instructions; selection of additional services from the general catalog and the specialty catalog (candidate entries labeled as proposals) with the summary of the service order and the pending payment order issued at closure; care outcome; requires hospital-network VPN access | RF-11/RF-12/RF-19; RNF-03; D-09; D-25; RN-29/RN-30; PRN-15/PRN-16; P-06/P-18/P-19 |
| UI-D03 | Medical record | Allergies, blood type, medical history, weight, height, and consultations; requires hospital-network VPN access | RF-11; RNF-03; D-09; P-04/P-12 |
| UI-D04 | Prescriptions | List, issuance with medications and medical instructions, and printable view; requires hospital-network VPN access | RF-12; RNF-03; D-09; D-25 |
| UI-D05 | My profile | Sensitive data for viewing and working schedule | RN-12/13 |
| UI-D06 | Cancellation requests | Submit a request and track reception's response | RF-09; RN-08 |
| UI-R01 | Reception home | Today's schedule and cancellation requests | RF-08/09 |
| UI-R02 | General schedule | Filters by doctor, specialty, consultation room, and date; appointment creation and details | RF-05/08/09 |
| UI-R03 | Patients | Search, registration, administrative record, and appointments | RF-02/08; RN-14 |
| UI-R04 | Staff | Register/view doctors and receptionists; working schedules according to agreed permissions | RF-03/04; RN-11/15; P-02 |
| UI-R05 | Cancellations | Doctors' requests, approval, and patient cancellations | RF-09; RN-07/08 |
| UI-K01 | Cashier home | Queue of pending payment orders from consultations, medication/additional-service sales, and proposed daily summary; no consultation payments | RF-14/RF-19; D-04; D-25; RN-31 |
| UI-K02 | Retired: appointment payments at cashier | Historical identifier retained; excluded from navigation and permissions; online replacement UI-P07 | D-04; RF-07 |
| UI-K03 | Sale | Start from a pending payment order (by folio or patient name) or from scratch for a walk-in customer; items, quantities, prices, total, and payment collection; optional medication lines removable at the patient's request; no diagnosis, findings, prescription instructions, or medical record | RF-14/RF-19; RN-16/22; RN-30/RN-31; D-25; P-18/P-19 |
| UI-K04 | Sales receipts | View and retrieve receipts again | RF-14; reprinting proposed |
| UI-K05 | Retired: consultation refunds at cashier | Historical identifier retained; excluded from navigation and permissions; online tracking UI-P08 | D-04; RF-10 |
| UI-K06 | Stock | View available medications, without clinical content | RF-13; proposed permissions P-02 |
| UI-A01 | Administrator home | Administrative summary; metrics to validate | Proposal; RF-08/13/15 |
| UI-A02 | Users and employees | Accounts, profiles, and access; permissions to resolve | RF-03; P-02 |
| UI-A03 | Catalogs | Specialties/costs, consultation rooms, and working schedules according to P-02 | RF-04 |
| UI-A04 | Pharmacy | Medications, prices, inventory, and proposed stock entries | RF-13; P-02/P-08 |
| UI-A05 | Services | Catalog and prices for additional services | RF-14; RN-18; P-02 |
| UI-A06 | Audit logs | Filters and activity viewing; no editing/deleting or opening clinical content by default | RF-15; RN-17; P-12 |

Do not give administrators all access by default: their detailed matrix must be agreed. Their expanded functions in this inventory are proposals.

## Relationships between profiles

- **Appointment:** patient or reception schedules → confirmation document/línea de captura/deadline → patient pays online → system verifies payment → doctor views the schedule and provides care.
- **Expiration:** appointment without confirmation within the deadline → cancellation for nonpayment → slot becomes available. The actual automatic process is designed later.
- **Doctor cancellation:** doctor requests online → reception decides online → if approved, appointment canceled with 100% refund entitlement → online refund processing and verified result; no cashier intervention.
- **Patient cancellation:** patient or reception cancels online → calculation according to policy → online refund processing and verified result, when applicable.
- **Consultation and services (D-25):** doctor verifies identity → records findings, diagnosis, treatment, and prescription → indicates additional services → at closure the system issues the service order and the pending payment order → patient pays medications and services at the cashier if they buy them (P-18) → cashier issues the receipt; the consultation fee was prepaid online.
- **Sale:** cashier starts from a pending payment order or selects medication/service for a walk-in customer → records payment and sales receipt → inventory is updated according to rules to be validated.
- **Administration:** maintains the catalogs and accounts used by other profiles, according to permissions still to be agreed.

The online prepayment channel is confirmed (D-04). Do not require a cashier visit for consultation payment/cancellation/refund, or claim a live payment integration while P-01 remains open. Doctor approvals by reception remain in the online workflow.

## States to explore

| Area | States and variants |
| --- | --- |
| Common | Loading, empty, error, expired session, access denied by role/VPN |
| Schedule | With appointments, no appointments, no time slots, slot taken during confirmation, invalid date |
| Patient | No upcoming appointment, awaiting payment, paid, expired, canceled, completed, no-show |
| Cancellation | Refund of 100/50/0%; doctor's request pending/approved/rejected, as a proposal |
| Cashier | Sale/receipt not found, sale already collected, sale without items, insufficient stock; pending order not found, already paid, expired, or canceled; optional line removed at the patient's request (P-18); no consultation-payment/refund actions |
| Online consultation payment/refund | Invalid or expired línea de captura, awaiting verification, duplicate/late notification, payment failure, refund pending/processing/completed/failed; detailed reconciliation in P-01/P-05/P-07 |
| Doctor | Patient with no medical history, recorded allergy, new prescription, and existing prescription; identity not confirmed, specialty catalog without candidates, inactive service, order summary with nothing to pay |

The error states shown are design scenarios; they must be linked to acceptance criteria before implementation. Do not create new appointment statuses without updating their specification.

The visual direction, the prompt for Claude Design, the acceptance checklist, and the record of what was actually produced live in the [role navigation map brief](briefs/role-navigation-map.md); when the design comes back, its decisions are incorporated here and in the owner documents before any implementation is assigned.
