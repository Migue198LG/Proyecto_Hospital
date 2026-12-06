# Project requirements from the original sources

Status: source extraction for project planning, 2026-10-16. This document retains the project requirements, rules, data, examples, and assessment criteria from the three PDFs. Institutional headings, logos, and repeated page footers are omitted. Wording and field labels are translated into English for readability; this is not a literal transcription or a proposed database schema.

These are academic source requirements. Later team decisions and unresolved interpretations are recorded separately in [context and decisions](00-context.md). Use [requirements](02-requirements.md) and [business rules](03-business-rules.md) for the existing RF/RNF/RN identifiers; this document does not replace or renumber them.

## Sources

| Key | Original document | Coverage |
| --- | --- | --- |
| S1 | [Project specifications](../contexto/ESPECIFICACIONES%20PROYECTO%20FINAL%20BASES%20DE%20DATOS%2026-2.pdf) | Project scope, functionality, data, and permissions; five physical pages |
| S2 | [First assessment rubric](../contexto/Ru%CC%81brica_Eval_Proyecto_1P.pdf) | First submission deliverables and weights; one page |
| S3 | [Second assessment rubric](../contexto/Ru%CC%81brica_Eval_Proyecto_2P.pdf) | Second submission deliverables and weights; one page |

## Objective and general requirements

Source: S1, p. 1. Related requirements: RF-01 and RNF-01.

- Develop a database management system that manages hospital appointments, pharmacy, services, prescriptions, and consultation rooms.
- Teams may have at most four students.
- The programming language is unrestricted.
- The database engine must be Microsoft SQL Server.
- The system must include a login module.
- The source requires at least three profiles: doctor, patient, and receptionist. Cashier or pharmacist profiles are optional in the source.

Minimum entities to develop (S1, p. 2): employees, doctors, patients, appointments, consultation rooms, specialties, prescriptions, pharmacy/medications, audit log, payment, and services.

## Appointment scheduling and payment

Source: S1, pp. 1–2. Related requirements: RF-05/RF-06/RF-07; rules RN-01 through RN-06 and RN-09.

- Appointments must be booked at least 48 hours and no more than three months in advance. Same-day appointments and past dates are not allowed.
- A doctor cannot be booked when already occupied at that date and time.
- A patient cannot book another appointment with the same doctor while they have a pending appointment with that doctor.
- Appointments must fall within the doctor's working schedule.
- Appointments cannot be rescheduled. They must be canceled and a new appointment requested.
- When booking, the patient is given eight hours to confirm payment.
- Cancellation for nonpayment releases the appointment slot.

The seven appointment statuses listed in the source are:

1. Scheduled, awaiting payment.
2. Paid, awaiting consultation.
3. Canceled for nonpayment (slot released).
4. Canceled by patient (cancellation policy applies).
5. Canceled by doctor (100% refund).
6. Completed.
7. No-show.

## Cancellations and refunds

Source: S1, pp. 1–3 and 5. Related requirements: RF-09/RF-10; rules RN-07/RN-08.

The patient cancellation policy is expressed in the source as follows:

| Advance notice stated in the source | Refund of the payment |
| --- | --- |
| 48 hours | 100% |
| 24 hours | 50% |
| Less than 24 hours | 0% |

Patients may cancel their appointments under this policy. Doctors require prior approval from reception to cancel an appointment, and doctor cancellations receive a 100% refund. Reception may cancel appointments on behalf of the patient or doctor.

Planning note: the source does not explicitly define complete time intervals, cancellation after the appointment starts, the refund calculation base, or how refunds are issued. D-75 (2026-11-27) confirms the interval interpretation in RN-07 and that a patient cannot cancel at or after the start; the rest of P-06 and P-07 remain open.

## Patient functions and booking flow

Source: S1, pp. 2–3. Related requirements: RF-02/RF-05/RF-06/RF-08/RF-09; rules RN-10/RN-18/RN-19.

Patients can register themselves, view their personal data, view their appointment history, and cancel their appointments. The appointment list must show every appointment the patient has made, with all its data and current status, provide cancellation, and allow filtering by date(s) or status.

The source's example patient interface has personal data, scheduled appointments, and new appointment booking sections. Its booking sequence is:

1. Select a specialty. Consultation cost differs by specialty, and there must be at least ten specialties.
2. Select a doctor. There must be at least four doctors per specialty.
3. Select a date, showing only available dates.
4. Select a time slot, showing only available time slots.
5. On success, generate an appointment confirmation document and payment reference. On failure, display the error(s) in a message and restart the flow.

The specialties listed are cardiology, dermatology, gynecology, general medicine, nephrology, nutrition, ophthalmology, oncology, orthopedics, and pediatrics.

The appointment confirmation document includes:

- Appointment reference number.
- Patient name.
- Date and time slot.
- Consultation room.
- Specialty and doctor.
- Payment reference.
- A notice stating the eight-hour payment deadline.
- A notice stating the cancellation policy.

## Doctor functions and clinical data

Source: S1, p. 3. Related requirements: RF-03/RF-04/RF-08/RF-11/RF-12; rules RN-11/RN-12/RN-13.

The example doctor interface includes doctor data, prescriptions, patient data, appointments, and the patient's medical record.

- Doctors cannot register themselves; reception registers them.
- Doctors cannot edit their employee number, professional license number, CURP, name, or specialty.
- Doctors may cancel an appointment only with prior approval from a receptionist.
- A doctor may practice only one specialty at a time.
- Each doctor has a working schedule; appointments cannot be booked outside it.

| Document | Fields listed in the source |
| --- | --- |
| Prescription | Prescription reference number, date, doctor name, professional license number, patient name, age, diagnosis, medication(s), treatment(s), observations |
| Patient medical record | Medical record identifier, patient identifier, patient name, allergies, blood type, previous conditions, weight, height |

## Reception, pharmacy, services, and sales

Source: S1, pp. 3–5. Related requirements: RF-03/RF-04/RF-09/RF-13/RF-14; rules RN-14/RN-15/RN-16/RN-18.

The source's example reception interface contains receptionists, doctors, specialties, consultation rooms, patients, appointments, additional services, pharmacy/medication inventory, payment collection/sales receipts, and the two audit logs described below.

- A receptionist can be registered by another receptionist or by an administrator.
- Reception can register and view receptionists, doctors, and patients.
- Reception cannot view medical prescriptions or a patient's medical record.
- Reception can cancel appointments on behalf of the patient or doctor.
- The source allows a receptionist to collect payments for medications and services, or a separate profile to be created for that activity. The team's later reassignment is noted below.
- Additional services must be different from consultations and medications. At least three are required. Examples: injection, vaccination, wound care, and blood test.
- The pharmacy section covers medication inventory.
- The payment collection/sales receipt section adds the service and medication amounts, as applicable.
- A customer does not need to be registered as a hospital patient to buy a service or medication.

## Audit logs and permissions

Source: S1, pp. 4–5. Related requirement: RF-15; rule RN-17.

| Audit log | Fields listed in the source |
| --- | --- |
| Appointment status | Appointment reference number, activity date, appointment status, appointment date, specialty identifier, cost, cancellation policy, refunded amount |
| Doctor–patient appointment history | History identifier, user performing the action (patient/doctor/receptionist), machine/IP (optional), appointment reference number, appointment date, appointment time, patient identifier, prescription reference number, doctor identifier, consultation status (completed/no-show), specialty, consultation room |

Audit logs allow reading and insertion only. Updating and deleting entries are prohibited for all users. Listing a prescription reference in an audit log does not override reception's prohibition on viewing prescriptions. The source prints the consultation status of this log as "Atendida / No aumentará"; this document reads the second value as no-show ("No acudió"), the only value consistent with appointment status 7, and the teammate review of 2026-10-17 reached the same reading independently (IQ-10).

## First assessment deliverables

Source: S2, p. 1.

| Deliverable | Source instructions | Weight |
| --- | --- | --- |
| Problem statement | Describe the problem to solve | 5% |
| Business rules | Define the rules applicable to the project; only some were supplied | 5% |
| Functional requirements | No additional observation in the rubric | 8% |
| Non-functional requirements | No additional observation in the rubric | 7% |
| Three context diagrams | Levels 0, 1, and 2 | 30% |
| Entity–relationship diagram | Indicate PK, FK, cardinality, multivalued and composite attributes, etc. | 30% |
| Data dictionary in Excel tables | Include key, field, data type, size, and whether nulls are accepted | 15% |
| Total | | 100% |

## Second assessment deliverables

Source: S3, p. 1.

| Deliverable | Source instructions | Weight |
| --- | --- | --- |
| Use case diagram | Documentation | 10% |
| Sequence diagrams | Documentation | 10% |
| Normalized relational model | Documentation | 10% |
| Database structure script | Attach a `.sql` script | 10% |
| Database connection | Demonstrate during the in-class review | 10% |
| At least ten records per table, where applicable | Insert before the review | 5% |
| Four views | Document and implement in SQL | 7.5% |
| Four functions | Document and implement in SQL | 7.5% |
| Insert an appointment from the application, with its validations | From an application or web page | 30% |
| Total | | 100% |

## Validation and delivery expectations

Source: S1, p. 5.

As topics are covered in class, students must develop the deliverables identified in the welcome presentation. Each submission's rubric, weights, and date will be announced. Students must analyze, design, and implement all validations needed for the system to work correctly. The source does not enumerate every validation or decide every business detail.

## Later team decisions and open questions

This section is planning context, not text from the PDFs. See [00-context.md](00-context.md) for the authoritative decision and question register.

- D-01 confirms five roles: patient, doctor, receptionist, cashier, and administrator. The source's optional cashier wording does not undo this decision.
- D-02 confirms a fully web-based application. D-03 restricts receptionists, cashiers, and administrators to the hospital network; these requirements are later team decisions, not requirements stated in S1.
- D-03 restricts those operations to the hospital's private network through a VPN. D-09 applies the same access requirement to the doctor's consultation functions, including patient/clinical data, medical records, diagnoses, treatments, and prescriptions. D-41 (2026-10-21) settles the mechanism: these functions work only while physically connected within the hospital network and never through remote access or a remote-access VPN; the production design remains open in P-10, and D-122 (2026-11-30) extends the on-site rule to every doctor function.
- D-04, clarified by the user on 2026-10-16, limits the cashier to medication and additional-service payments; the cashier does not collect the consultation fee. The full consultation fee is paid online in advance through a payment reference (línea de captura); consultation payments, cancellations, and refunds are managed online without cashier intervention. Reception still approves doctor cancellation requests through the web application and does not collect payments. This clarification is a team decision; the source does not identify a payment provider or technical integration.
- D-28 (2026-10-18), a user-authorized team decision, lets reception register, view, and deactivate cashier accounts, a capability the administrator keeps. The source does not grant it: S1 p. 5 lists only receptionists, doctors, and patients among the people reception registers and views. D-35 (2026-10-21) supersedes its cashier-account allocation: reception registers patients, doctors, receptionists, technicians, and cashiers and deactivates and reactivates patients, doctors, cashiers, and technicians; the administrator creates and deactivates receptionist accounts only (S1 p. 5 also lets an administrator register receptionists) and reads all hospital data except consultations in progress. D-47 (2026-10-22) adds the administrator's reactivation of receptionist accounts; reception still never deactivates or reactivates them.
- D-29 (2026-10-18) delivers the S2 item "three context diagrams, levels 0, 1, and 2" as four separate diagrams (context diagram, level 0, level 1, level 2) in Gane and Sarson notation; the reading is validated with the instructor (IQ-01). On 2026-11-07 the instructor set three diagrams instead, with the context diagram as level 0 (D-53), which answers IQ-01. The rubric text above is unchanged.
- D-30 (2026-10-18), a project-owner workflow decision not stated in S1, autosaves the consultation in progress on the server and requires explicit atomic closure before the final prescription is created and the appointment becomes Completed. The interface does not present a draft prescription, and autosave does not make in-progress clinical content visible to reception, cashier, or administration.
- D-31 (2026-10-18), also not stated in S1, queues the final prescription PDF for delivery to the patient's registered e-mail after successful closure, when an address exists. S1 does not require e-mail delivery, so D-31 stays identified as a project-owner decision. Delivery failure does not reopen the consultation. D-40 (2026-10-21) replaces the doctor's manual retry with three automatic attempts and shows the patient the delivery status; the e-mail provider, credential handling, and failed-delivery retention remain P-25. **Superseded in part by D-76 (2026-11-28):** the system sends no e-mail; the final prescription and the appointment receipt are only viewed and downloaded as a PDF in the patient portal, P-25 is closed, and closure and its finality stay as decided.
- D-32–D-39 (2026-10-21), project-owner decisions beyond S1, set the hospital shifts and the 30-minute grid (two-hour consultations in the morning or afternoon shift, one-hour services in any shift, a 24-hour cash desk with only medication sales at night, which D-83 replaced with service collection in every shift), in-person check-in before consultations and services, technicians as staff records without an account who perform services and whose results are simulated, the patient, minor, and guardian data model, the incomplete-consultation refund validated by the administrator (no longer validated since D-79), the service cancellation bands, prescription verification and sale voids at the cashier, inventory without expiration dates, and the MXN 100.00 price of `Servicio personalizado` (removed with the custom service by D-123, 2026-11-30). S1 does not cover these points; the ones that depart from or extend an S1 rule are listed for instructor validation in `09-roadmap.md` (IQ-02, IQ-03, IQ-11, IQ-12). The research note `12-prescription-medicines-mexico.md` supports the prescription check and is not a compliance claim.
- D-42–D-49 (2026-10-22), project-owner decisions beyond S1, make the follow-up of an incomplete consultation a new, free consultation appointment created by reception and let the administrator validate the refund without seeing clinical content (D-42); set the consultation check-in window from 15 minutes before to 15 minutes after the start, after which reception records the no-show (status 7) with no refund and the patient may receive a free replacement consultation appointment (D-43; since D-131 the system records that no-show); confirm the service cancellation bands, offer night services only when booked and paid online in advance, and let reception book same-day daytime services for a person at the hospital without the 24-hour minimum (D-44); link a former minor's adult account automatically at 18, end the guardian's access, and record walk-in service customers and accompanying guardians without accounts (D-45); let patients update self-reported allergies, height, and weight with their history preserved (D-46); give the administrator the reactivation of receptionist accounts and close the scope of the administrator review section (D-47); fix when simulated service results are generated (D-48); and adopt LGS art. 226 fractions I–IV as the academic prescription classification (D-49). How they relate to S1: the no-show timing refines the source's status 7 without adding a status; the free replacement and follow-up appointments carry no charge although S1 makes the consultation cost depend on the specialty, and whether the 48-hour to three-month window of S1 applies to them is open (P-34) *(since D-80, 2026-11-29, it applies)*; reception's same-day booking concerns services, so it does not contradict the S1 ban on same-day appointments, which concerns consultations; the walk-in record keeps the S1 rule that a customer need not be registered as a patient and adds only the basic details a service record needs; the administrator's reactivation of receptionists extends S1 p. 5, which lets an administrator register receptionists; the minors model, including the automatic adult-account linking without guardian verification, is validated with the instructor (IQ-02); the incomplete-consultation refund remains IQ-11; and the prescription classification is an academic model, not a compliance claim, validated through IQ-12. S1 states none of these rules.
- D-77 (2026-11-28), a project-owner instruction beyond S1, adds to the prescription a services section, after the medications and before the observations, in which the doctor writes each indicated service and its indication as text; the S1 prescription fields above list no services. Getting the services stays separate from the consultation, as a service booking or a cashier sale (S1 p. 5), and is never linked to the prescription.
- D-78 (2026-11-29), a project-owner instruction beyond S1, makes services not cancelable by the patient, a guardian, or reception, and removes the service cancellation bands of D-37/D-44. S1 defines the cancellation policy and its refunds for appointments only (above) and states no service cancellation, so consultation cancellations keep the S1 policy (RN-07; D-75); a cancellation by the hospital stays open (P-22).
- D-79–D-81 (2026-11-29), project-owner instructions beyond S1, create the incomplete-consultation refund at 100% when the patient chooses it, with no administrator validation (D-79); let the patient book the free follow-up or no-show replacement appointment within 48 hours under the S1 date rules (D-80); and add the appointment status 8 "Atención incompleta" for a consultation declared incomplete (D-81). S1 lists the seven statuses above and no incomplete consultation, so status 8 extends the source and is validated with the instructor (IQ-15), and the 100% refund stays IQ-11.
- D-83 (2026-11-29), a project-owner instruction beyond S1, makes buying a service work like buying a medication: a service is paid before it is performed, online in the same step in which it is booked or at the cashier when reception registers the purchase, at any hour from the next 30-minute slot up to three months ahead, and it is performed in the laboratory of its specialty or in the Laboratorio de Servicios generales, with the realization states Por realizar, Llegada registrada, Realizado, and No acudió. S1 p. 5 lets the cashier collect services and sell to people without registration (above), which this keeps; the online booking, the laboratories, and the realization states are project decisions, and the instructor's view of the online journey is IQ-09.
- The online consultation payment channel is confirmed and simulated in the academic version (D-38); the production provider and verification remain in P-01, with late-notification handling in P-05 and online refund execution in P-07. Administrative permissions not granted by D-35/D-47 (P-02, which D-121, D-124, and D-125 narrow to the deactivation and reactivation of administrator accounts and who maintains the other prices and inventory), pending-appointment meaning (P-04), and remaining time boundaries (P-05) still need decisions, together with P-28 and P-31 (P-27 and P-29 were resolved by D-47, P-34 by D-80 except a doctor's cancellation of a free appointment, P-22 and P-26 by D-83, P-30 by D-122 and D-129, P-03 and P-21 by D-127, P-33 by D-128, and P-35 by D-129, and P-23 was withdrawn by D-123). Other cancellation details, pharmacy rules, personal data, infrastructure, consultation room conflicts, and clinical corrections/audit access remain in P-06 through P-12 (P-11 resolved by D-73 and P-12 by D-120).

Preserve these distinctions when writing feature specifications. Mockups and this extraction do not demonstrate that authentication, permissions, hospital-network access, or business rules have been implemented.
