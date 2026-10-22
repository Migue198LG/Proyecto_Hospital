# Brief: role navigation map and six initial views

Status: draft v0.4, 2026-10-21; the assignment text comes from `../04-view-design.md` v0.1 (2026-10-12) and was moved here without changing its scope; brought up to date with D-25–D-28, D-30, D-31, the hospital name `Por definir`, and RNF-07 on 2026-10-19, and with D-32–D-41 on 2026-10-21. Producer: Claude Design. Result: pending; no design has been produced.

## Purpose

Confirmed objective D-06: explore the general map of the five roles before any system development. The result feeds the view inventory in `../04-view-design.md`, uncovers requirements and questions, and is not a deliverable of the first academic submission.

## Content

1. Navigation map for the five profiles and the points where their tasks connect, including check-in and technician assignment, the administrator's review queue, and a guardian's linked minors.
2. Low-fidelity mockups of login and one main screen per role: six initial views (UI-C01, UI-P01, UI-D01, UI-R01, UI-K01, UI-A01).
3. Minimal navigable prototype connecting the initial views, with fictional data.
4. Inventory of secondary screens, named with the identifiers of `../04-view-design.md` (including UI-R06, UI-P12, UI-P13, UI-K07, UI-A08, and UI-A09, added on 2026-10-21), and a list of decisions/questions discovered.

If a role selector is used to present the prototype, it must indicate **demonstration mode**. In production, access depends on the authenticated account; the selector does not grant permissions. After reviewing the map, detail one workflow at a time. Do not design every screen with final polish in the first iteration.

## Style and notation

Interface in Spanish, readable and restrained; operational content first. Consistent components across profiles: search controls, forms, tables, appointment cards, status labels, and confirmations. Labels include text, not just color.

Brand, palette, and typography will be chosen later. Show the hospital name as `Por definir` (P-09) and use fictional data. Do not add photographs or decoration that compete with schedules and forms. Currency, dates, and example fields are for demonstration until their formats are agreed. Following RNF-07 (proposed), appointment statuses use the seven source names, amounts show two decimals, and a folio looks identical on every screen that shows it.

## Format

Patient views for mobile and computer; doctor views for computer and tablet; reception, cashier, and administration for computer. The deliverable is a navigable design (Claude Design artifact, or its exported HTML or image) stored under `design/role-navigation-map/` when brought into the repository, plus the decisions and questions recorded in the Result section and then in their owner documents.

## Constraints

The section "Agreements the mockup must preserve" in `../04-view-design.md` applies in full: reception/cashier separation, hospital-network-only states (D-41), no rescheduling, online prepayment (D-04), the doctor's sensitive data (RN-12/RN-13). Menu placement, the administrator's catalog, pharmacy, and summary functions, and PRN-* rules are proposals and must look like proposals. The review corrections adopted as D-24 are recorded in `../00-context.md` and do not change the six initial views. Confirmed after the first version and also binding: staff sign in with their institutional identifier and patients with their registered e-mail (D-27); account permissions follow D-35, which supersedes D-28 in part: reception's Staff view (UI-R04) registers doctors, receptionists, technicians, and cashiers and deactivates or reactivates doctors, cashiers, and technicians, but never acts on receptionist or administrator accounts and never changes roles, while the administrator (UI-A02) creates and deactivates receptionist accounts only and shows receptionist reactivation as "por definir (P-27)"; technicians are staff records, not a sixth profile, and never sign in (D-33); every patient checks in with reception before a consultation or service, and reception's home leads to UI-R06 (D-33); the cashier home (UI-K01) queues pending in-hospital payment orders, never shows consultation payments or refunds (D-04, D-25, D-26), and offers medication sales only at night (D-32); the doctor's consultation (UI-D02) is an autosaved consultation in progress, never labeled a draft prescription, closed explicitly to create the final prescription (D-30); the prescription e-mail is sent automatically with no retry or resend action anywhere, the doctor sees its status read-only in UI-D04, and the patient sees it in UI-P05 (D-31, D-40); the administrator reads hospital data read-only in UI-A09, never a consultation in progress (D-35), and decides refund and void requests in UI-A08 (D-36, D-38); a guardian with an account reaches linked minors in UI-P12 (D-34); the online consultation payment is simulated, and its presentation follows one of the two alternatives in `../04-view-design.md`, both labeled "propuesta" until the owner chooses (D-38); `Servicio personalizado` shows MXN $100.00 and is never labeled simulated (D-39). Nothing in the mockup demonstrates that permissions, the hospital-network restriction, or the rules are implemented. Do not choose the production stack.

## Instructions for Claude Design

Attach `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, `docs/00-context.md`, `docs/02-requirements.md`, `docs/03-business-rules.md`, `docs/04-view-design.md`, and this brief. When the design is created from a Claude Code session, Claude reads those files directly from the repository. Prompt:

```text
We are designing an academic hospital management system project at an early stage. We want to explore navigation and content layout before developing the system.

Read the original PDF “ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf” and the attached derived documents: 00-context.md, 02-requirements.md, 03-business-rules.md, 04-view-design.md, and this brief. Use the PDF to check the academic requirements; the Markdown files also record the team's later decisions. Distinguish confirmed decisions from proposals and open questions. If you find a discrepancy, flag it for review. Preserve UI/RF/RN IDs so design and specifications can be linked.

The entire application is web-based and has five roles: patient, doctor, receptionist, cashier, and administrator; technicians are staff records managed by reception, not a sixth role, and never sign in. Reception, cashier, and administration are available only from the hospital network, on site, and the doctor's consultation, medical record, prescription, and service views (UI-D02/UI-D03/UI-D04/UI-D07) follow the same rule (D-41). Off site, show "Disponible solo desde la red del hospital" without clinical content, and never mention a VPN, IP addresses, or network details. The network policy for other doctor functions remains open in P-10. The patient interface needs mobile adaptation; the other profiles need a comfortable computer layout, and the doctor also needs a tablet layout.

First create the general navigation map for the five roles and low-fidelity mockups of six views: login (UI-C01, with two accesses: "Acceso de pacientes" by "Correo electrónico" and "Acceso de personal" by "Identificador institucional" such as DOC-CAR-00001, with generic error messages), patient home (UI-P01), doctor schedule (UI-D01), reception home (UI-R01), cashier home (UI-K01), and administrator home (UI-A01). Include menus for their secondary views, identifying which still need to be designed. Make this minimal presentation navigable with fictional data. If you use a profile selector to explore the prototype, label it as demonstration mode.

Critical rules: reception does not collect payments, approve refunds, or view prescriptions, medical records, or results; the cashier collects only medication and additional-service payments and, from 21:00 to 07:00, sells medications only. Every patient checks in with reception in person before a consultation or service (UI-R06), and reception assigns a qualified technician to each service. Consultations are prepaid online using a línea de captura; consultation payments, cancellations, and refunds are managed online without cashier intervention (D-04). In this academic version the payment is a simulated button with a fictional reference (D-38); present it with the two alternatives of 04-view-design.md, both labeled "propuesta". A doctor's cancellation always goes through reception's online approval. There is no rescheduling. Consultations last two hours, fit within the morning (07:00–14:00) or afternoon (14:00–21:00) shift, and are requested between 48 hours and three months in advance, with an available doctor and time slot within their working schedule; the patient cannot have another pending appointment with that same doctor. Services last one hour, may be scheduled in any shift, and are booked from 24 hours to three months in advance. The confirmation includes the línea de captura and an 8-hour deadline. Patient cancellation of a consultation: proposed intervals of 100% at least 48 hours in advance, 50% from 24 to less than 48 hours, and 0% with less than 24 hours’ notice; cancellation by a doctor gives a 100% refund; a service cancellation gives 100% at 24 hours or more, 50% from 8 to less than 24 hours, and 0% below 8 hours (D-37). Executing the online refund is separate from canceling. Audit logs cannot be edited or deleted. Accounts (D-35): reception's Staff view registers doctors, receptionists, technicians, and cashiers and deactivates or reactivates doctors, cashiers, and technicians, never receptionist or administrator accounts and never role changes; the administrator creates and deactivates receptionist accounts only, and who reactivates a receptionist is "por definir". The cashier home lists pending in-hospital payment orders from consultations and never shows consultation payments or refunds (D-25). The doctor's consultation is a consultation in progress with visible autosave states (Guardando, Guardado a las <hora>, No se pudo guardar, conflicto de revisión); never call it a draft prescription; an explicit close action creates the final prescription (D-30). The prescription e-mail is sent automatically; the doctor's prescriptions show its status read-only as pending, sent, failed, or no registered e-mail, with no retry or resend button, and printing stays available (D-31, D-40). The administrator reads all hospital data read-only except a consultation in progress (D-35) and has a review queue for incomplete-consultation refunds and sale void requests (D-36, D-38). A guardian with an account manages linked minors (D-34). Servicio personalizado shows MXN $100.00 and is never labeled simulated (D-39). Show the hospital name as "Por definir".

The administrator's catalog, pharmacy, and summary functions and some rules remain open. Give the administrator no write access to clinical content and no account action beyond receptionist accounts. Flag every new proposal in a separate list without presenting it as a confirmed requirement.

Include empty and populated view variants, and representations of errors and of the hospital-network-only state. There is no need to detail every screen now. Propose a consistent visual layout in Spanish and record the decisions. The result is a mockup with simulations; do not connect a database, a network control, or real payments.

Deliver: map by role, six initial views, minimal navigable walkthrough, inventory of secondary views with their IDs, and a short list of questions. Do not choose the production stack. When a question does not block the general map, record it and continue.
```

## Acceptance checklist

- [ ] All five profiles and the six requested initial views appear.
- [ ] Reception/cashier separation and the doctor's clinical access are respected.
- [ ] Navigation makes it clear who schedules, checks in, confirms, provides care, and cancels.
- [ ] Empty states and errors are present, and proposals are not presented as approved functions.
- [ ] Views are named with `UI-*` identifiers and linked to RF/RN.
- [ ] New business questions are listed separately for the team.
- [ ] The hospital name appears as `Por definir`; statuses, amounts, and folios follow RNF-07.
- [ ] UI-R04 gives reception only the D-35 account actions (none on receptionist or administrator accounts, no role change); UI-A02 creates and deactivates receptionists only and shows receptionist reactivation as "por definir"; technicians appear only as staff records (D-33, D-35).
- [ ] UI-K01 shows pending in-hospital payment orders, no consultation payment or refund, and the night medication-only mode (D-04, D-25, D-32).
- [ ] The doctor's navigation reaches UI-D02 as a consultation in progress with autosave states and an explicit close action, never a draft prescription, and UI-D04 shows the e-mail delivery status read-only, with no retry or resend action, and printing available (D-30, D-31, D-40).
- [ ] Protected screens show "Disponible solo desde la red del hospital" off site, and no message mentions a VPN or network details (D-41).
- [ ] Reception's home leads to check-in and technician assignment (UI-R06); the administrator's home leads to the review queue (UI-A08) and to read-only hospital records (UI-A09) with no content of a consultation in progress (D-33, D-35, D-36).
- [ ] The simulated payment follows one of the two alternatives of `../04-view-design.md`, labeled as a proposal; `Servicio personalizado` shows MXN $100.00 without a simulated label (D-38, D-39).

## Result

Pending as of 2026-10-17: no artifact or export exists. When it does, record the date, the tool actually used (Claude Design from Claude Code, Claude Design in the Claude app, or other), the artifact link or export path, the reviewer, and the decisions or questions discovered. Incorporate business changes into the shared documents before asking Codex or Claude Code to implement that behavior.

2026-10-19: brief updated to the current decisions (D-25–D-28, D-30, D-31, hospital name `Por definir`, RNF-07). No Claude Design artifact exists for this brief, so none was updated; none was commissioned, because this pass updates existing artifacts only and the project rule forbids commissioning briefs outside M1 without a request. Status: brief ready; artifact pending a commission by the project owner.

2026-10-21: brief updated to D-32–D-41. No Claude Design artifact exists for this brief, so nothing was updated or re-commissioned; a future commission must use this version. Status: brief ready; artifact pending a commission by the project owner.

Reference on workflows, prototypes, and design handoff: [official Claude Design guide](https://academy.claude.com/tutorials/using-claude-design-for-prototypes-and-ux).
