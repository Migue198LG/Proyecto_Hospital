# SPEC-001 — Schedule an appointment and generate a confirmation document

Status: **draft specification example**. Owner: team, to be assigned. Date: 2026-10-12, revised 2026-10-21 (shifts and grid under D-32, guardian bookings under D-34, simulated payment under D-38, hospital-network wording under D-41) and 2026-10-22 (age-18 notice on the consultation booking and adult self-registration under D-45, consultation check-in window under D-43, and a pointer to SPEC-005 and SPEC-006 for free replacement and follow-up appointments under D-42/D-43) and 2026-11-26 (no guardian booking for a person who turned 18 under D-67, and pediatric attention under D-69) and 2026-11-29 (the follow-up mode of UI-P03 for free appointments under D-80, and status 8 under D-81) and 2026-11-30 (reception's registration of adults under D-124, working schedules without breaks under D-127, and reception's booking from the patient's record, with no separate agenda view, under D-130; the no-show the system sets once the check-in window closes, under D-131, in the confirmation reminder and CA-14; no doctor absences, under D-132, so a doctor's availability is the working schedule minus booked appointments). This is not yet an instruction to implement.

## Need and scope

A patient must be able to find a valid slot with a doctor and request an appointment, for themselves or, as a guardian with an account, for a linked minor (D-34). The observable result is an appointment **Scheduled, awaiting payment**, with an appointment reference number, confirmation document, and payment reference. Reception can also schedule on behalf of a patient, following the same availability rules.

This spec covers creation and the confirmation document. Online consultation prepayment by línea de captura and online cancellation/refund management are confirmed by D-04; in the academic version the payment is simulated with a fictional payment reference and a simulated payment button (D-38); the cashier handles only medication and additional-service payments. Payment verification, automatic expiration, and cancellation details will be specified separately; their statuses and data must be considered when modeling appointments. The in-person check-in that precedes the consultation (D-33) happens after this journey, from 15 minutes before through 15 minutes after the scheduled start (D-43), and is only announced on the confirmation document. A new adult who wants a consultation registers on the website and books from that account (D-45). Free replacement appointments after a no-show and free follow-up appointments of an incomplete consultation are new consultation appointments with no charge, linked to the original (D-42; D-43; RF-31; RN-64); they are created by reception and specified in SPEC-005 and SPEC-006, not in this journey.

## References

- Source: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 1-3.
- Requirements: RF-01, RF-02, RF-04, RF-05, RF-06, RF-27; RNF-02, RNF-04, and RNF-05; RF-31 only as the boundary with SPEC-005/SPEC-006.
- Rules: RN-01, RN-02, RN-03, RN-04, RN-05, RN-06, RN-13, RN-18, RN-19, RN-47, RN-51, RN-55, RN-56, RN-63.
- Screens: UI-C02 for adult self-registration, UI-P03 and UI-P04; UI-P12 for a guardian's linked minors; UI-R03 ("Agendar cita") for reception's booking on a patient's behalf and UI-R09 for the appointment's detail, since reception has no separate agenda view (UI-R02 is withdrawn, D-130); the free replacement and follow-up appointments use the follow-up mode of UI-P03 or UI-R08 (SPEC-005; SPEC-006).
- Decisions: D-01, D-02, D-03 for internal access with its on-site mechanism D-41, D-04 for online consultation payments and cashier scope, D-32 for shifts and the scheduling grid, D-34 and D-45 for guardians, the age-18 notice, and adult self-registration, D-38 for the simulated payment, D-43 for the check-in window announced on the confirmation, D-42/D-43 for the boundary with free appointments, D-67 for the guardian's bookings and their end at 18, D-69 for the specialties and doctors a minor or an adult may book, D-73 for the room named by the schedule block, D-74 for the end of the three-month window, D-124 for reception's registration of adults, D-127 for working schedules without breaks, D-130 for reception's booking from the patient's record, and D-132 for a doctor's availability without absences or unavailability.
- Open questions affecting implementation: P-01, P-04, and P-05 (P-11 resolved by D-73, P-34 by D-80 except a doctor's cancellation of a free appointment, P-03 by D-127, and the reception-registration part of P-02 by D-124).
- Proposals to review: PRN-01, PRN-02, and PRN-05.

## Actors, data, and permissions

- **Authenticated patient:** schedules for themselves, or, as a guardian with an account, for a linked minor (RN-55). From that person's 18th birthday the guardian books nothing for them (D-67); the persistent age-18 notice appears on this consultation booking as well as on service bookings (D-45; RN-56). A new adult without an account registers on the website (UI-C02) and books from that account (D-45).
- **Authenticated receptionist on the hospital network, on site (D-03; D-41):** can create an appointment for a registered patient from the patient's record (UI-R03; D-130) and opens its detail in UI-R09. Access to the schedule does not grant access to medical records or prescriptions. Reception may register an adult who wants a consultation, for example one without Internet access, who may also self-register on the website (D-124). Free replacement and follow-up appointments are created in UI-R08 under SPEC-005 and SPEC-006.
- **Doctor:** appears as a search option if they belong to the selected specialty and their working schedule permits the time slot. They do not create this appointment from their profile in this workflow.
- **Visible inputs:** person (the patient or a linked minor), specialty and cost, doctor, date, time slot, and patient. The patient comes from the session, the guardian's linked minors, or reception's authorized selection.
- **Outputs:** reference number, initial status, date, start and end time, patient, doctor, specialty, consultation room, payment reference, eight-hour deadline notice, cancellation policy, and a reminder to check in at reception in person from 15 minutes before through 15 minutes after the start, after which the system sets the appointment to No-show with no refund (D-43; D-131; RN-51; RN-63).

The confirmation document fields come from the source. The format of the appointment reference number and payment reference requires definition before programming. The consultation room is the one named by the doctor's schedule block, and a room is never assigned to two doctors at overlapping times (D-73). The consultation duration is decided: two hours, four consecutive 30-minute slots, inside the morning (07:00–14:00) or afternoon (14:00–21:00) shift (D-32; RN-47).

## Expected main journey

1. The person opens Schedule appointment, chooses for whom the appointment is (themselves or a linked minor), selects a specialty, and sees its cost.
2. They select a doctor in that specialty. The specialties and doctors offered follow the person's age on the appointment date: a minor sees Pediatría with any of its doctors and other specialties only with doctors who attend minors, and an adult sees every specialty except Pediatría, with any doctor (D-69).
3. They see available dates and two-hour time slots within the permitted interval: each slot starts on the 30-minute grid, fits entirely within the morning or afternoon shift (latest start 12:00 or 19:00), and lies within the doctor's working schedule without overlapping another of that doctor's appointments; doctor absences are not modeled, so nothing else removes a slot (D-132).
4. They review the appointment data.
5. Upon confirmation, the server revalidates the rules and creates a single appointment awaiting payment.
6. The system presents the confirmation document and payment reference. It states that payment must be confirmed within eight hours and that the patient checks in at reception within the window from 15 minutes before to 15 minutes after the start.

Revalidation at confirmation and atomic reservation are implementation proposals to prevent simultaneous booking; document them explicitly when preparing the technical plan.

## Alternative cases and errors

- Date outside the RN-01 interval or in the past: show an understandable reason and do not create an appointment.
- Time slot already occupied by that doctor, outside their working schedule, off the 30-minute grid, or not fitting entirely within the morning or afternoon shift: show updated availability; do not create an appointment.
- Patient with a pending appointment with the same doctor: explain the conflict and do not create another.
- Time slot taken between viewing and confirmation: report the conflict and allow another selection; the source requires showing errors and restarting the request, so how to preserve already-entered data must be agreed.
- Specialty without doctors or time slot without availability: show an empty state with a clear next action.
- Booking for a minor who is not linked to the guardian's account: reject it on the server.
- Specialty or doctor not allowed for the patient's age on the appointment date (an adult with Pediatría, or a minor with a doctor outside Pediatría who does not attend minors): reject it on the server and create nothing (D-69).
- Person who turned 18 without an own account: the persistent age-18 notice appears on the consultation booking (D-45; RN-56); the guardian cannot book for that person, and the server rejects the attempt and creates nothing (D-67).
- Adult without an account: the journey asks them to register on the website (UI-C02) or sign in before booking (D-45).
- Free replacement or follow-up appointment: booked in the follow-up mode of UI-P03 within 48 hours, with the person and the specialty fixed, no charge, no línea de captura, and created in status 2 (SPEC-005; SPEC-006; D-80); an appointment in status 8 Incomplete care is not pending and does not count toward RN-03 (D-81).
- Request without a valid session or permission: reject it on the server.

## Draft acceptance criteria

| ID | Given / when / then | Rules |
| --- | --- | --- |
| CA-01 | Given an authenticated patient and a valid doctor and slot, when the patient confirms the request, then a single appointment awaiting payment is created and a confirmation document with all required fields is shown | RN-01/02/03/04/06; RF-05/06 |
| CA-02 | Given a date less than 48 hours or more than three months in advance, the three months ending on the same day of the month three months later or on that month's last day when that day does not exist, when confirmation is attempted, then the server rejects the request and does not create an appointment | RN-01; D-74; 48-hour boundary P-05 |
| CA-03 | Given an occupied doctor or a time slot outside their working schedule, when confirmation is attempted, then no appointment is created and the reason is stated | RN-02/04/47; no breaks D-127 |
| CA-04 | Given a patient with another pending appointment with the same doctor, when confirmation is attempted, then the new appointment is rejected | RN-03; definition of pending P-04 |
| CA-05 | Given two simultaneous requests for the same doctor's slot, when both attempt confirmation, then at most one obtains an appointment | RN-02; PRN-02 |
| CA-06 | Given an unrelated user, or a receptionist off the hospital network (including through remote access or a remote-access VPN), when they request creation of an appointment for another person, then the server rejects the operation | RF-01; RNF-03/04; D-41 |
| CA-07 | Given a created appointment, when its confirmation document is opened, then the reference number, patient, date, start and end time, consultation room, specialty, doctor, payment reference, eight-hour deadline, cancellation policy, and the reminder to check in at reception appear | RF-06; RN-06; RN-51 |
| CA-08 | Given failed validation or no available time slots, when the person views the result, then they see a specific message and can resume or restart the request according to the recorded interface decision | S1 p. 2; UI-P03 |
| CA-09 | Given a doctor whose working schedule covers the whole shift, when starts at 07:00, 12:00, 14:00, and 19:00 are confirmed, then each is accepted and ends two hours later; when a start at 12:30, 19:30, any time from 21:00 to 06:30, or off the grid such as 09:15 is attempted, then the server rejects it and creates nothing | RN-47; D-32 |
| CA-10 | Given an appointment of that doctor from 09:00 to 11:00, when a new appointment starting at 10:30 is attempted, then it is rejected because it shares a slot; when one starting at 11:00 is attempted, then it is accepted | RN-02/47 |
| CA-11 | Given a guardian with an account and a linked minor, when the guardian confirms an appointment for that minor, then the appointment belongs to the minor's patient record and records the guardian as the booking actor; given a minor not linked to that guardian, the server rejects the request; given a minor on the appointment date and a doctor outside Pediatría who does not attend minors, or an adult and a Pediatría doctor, the server rejects the request (D-69) | RN-55; RF-27; D-34; D-69 |
| CA-12 | Given a linked person who has turned 18 and has no own account, when the guardian opens the consultation booking for that person, with or without added services, then the persistent age-18 notice is shown on the consultation booking, and when the guardian attempts to confirm, the server rejects the booking and creates nothing | RN-56; D-45; D-67 |
| CA-13 | Given a visitor without a patient session, when they start a consultation booking, then they are asked to sign in or to register as an adult patient on the website (UI-C02), and the appointment can be created only under an authenticated patient account or a linked minor's record | RF-02; RF-05; D-45 |
| CA-14 | Given a created appointment, when its confirmation document is opened, then the check-in reminder states the window from 15 minutes before to 15 minutes after the start and that the system sets an appointment without a check-in by the end of that grace period to No-show with no refund | RN-51; RN-63; D-43; D-131 |

**Limit of this version:** CA-02 through CA-05 contain parts that are not sufficiently defined to be declared accepted or implemented. For example, “pending” requires specific statuses. The duration and the grid behind “occupied” are decided by D-32, working schedules without breaks by D-127, and “three months” by D-74.

## Questions to resolve with the team

1. Resolved by D-127 (2026-11-30): the duration is decided by D-32 (two hours, four slots), and a working schedule has no breaks: its blocks are filled with consecutive two-hour consultations, each fitting both the block and the morning or afternoon shift, and a doctor's absence is doctor unavailability recorded by reception. *Updated by D-132 (2026-11-30):* doctor absences are not modeled; availability is the working schedule minus booked appointments, and a doctor who will not attend requests the cancellation of each appointment, which reception approves (RN-08).
2. P-04: Which statuses count toward the restriction on a pending appointment with the same doctor?
3. P-05: How are the 48-hour boundary and the start of the payment deadline calculated? (Three months resolved by D-74, 2026-11-27: they end on the same day of the month three months later, or on that month's last day when that day does not exist.)
4. Resolved by D-73 (2026-11-27): the appointment takes the room named by the doctor's schedule block, and a room is never assigned to two doctors at overlapping times, which is checked when a block is created or changed.
5. P-01: The academic version simulates the payment with a fictional reference and a simulated button (D-38). For a production design, which provider issues and verifies the línea de captura, and what evidence is retained?
6. Resolved by D-67/D-68 (2026-11-26): a guardian books nothing for a person who turned 18, and a former linked minor's account is matched to the existing record by CURP through "Active su cuenta". (The notice on the consultation booking and the automatic linking through the linked-minor flow are decided by D-45.)
7. PRN-05: Is the cost shown at booking frozen in the appointment?
8. Resolved by D-124 (2026-11-30): reception may register an adult who wants a consultation, who may also self-register on the website.
9. *Answered by D-80 and D-81 (2026-11-29):* an appointment in status 8 Incomplete care does not count toward RN-03, and free replacement and follow-up appointments follow RN-01 and RN-03, are booked within 48 hours, and keep the specialty (SPEC-005, SPEC-006).

## Technical plan and tasks

Pending until the team confirms the rules above and selects a stack. When planning: SQL Server schema and constraints, availability service on the 30-minute grid and the fixed shifts, transactional creation, authorization (including guardian links), confirmation document generation, interface, and tests for criteria CA-01 through CA-14. Do not create final tables or endpoints from a mockup.

## Verification

For now, only the consistency of the document and prototype can be reviewed. There is no implementation or test results. After implementation, record evidence for each CA-*, including rejections, exact boundaries, concurrency, and permissions.
