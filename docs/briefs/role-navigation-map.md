# Brief: role navigation map and six initial views

Status: draft v0.3, 2026-10-19; the assignment text comes from `../04-view-design.md` v0.1 (2026-10-12) and was moved here without changing its scope; brought up to date with D-25–D-28, D-30, D-31, the hospital name `Por definir`, and RNF-07 on 2026-10-19. Producer: Claude Design. Result: pending; no design has been produced.

## Purpose

Confirmed objective D-06: explore the general map of the five roles before any system development. The result feeds the view inventory in `../04-view-design.md`, uncovers requirements and questions, and is not a deliverable of the first academic submission.

## Content

1. Navigation map for the five profiles and the points where their tasks connect.
2. Low-fidelity mockups of login and one main screen per role: six initial views (UI-C01, UI-P01, UI-D01, UI-R01, UI-K01, UI-A01).
3. Minimal navigable prototype connecting the initial views, with fictional data.
4. Inventory of secondary screens, named with the identifiers of `../04-view-design.md`, and a list of decisions/questions discovered.

If a role selector is used to present the prototype, it must indicate **demonstration mode**. In production, access depends on the authenticated account; the selector does not grant permissions. After reviewing the map, detail one workflow at a time. Do not design every screen with final polish in the first iteration.

## Style and notation

Interface in Spanish, readable and restrained; operational content first. Consistent components across profiles: search controls, forms, tables, appointment cards, status labels, and confirmations. Labels include text, not just color.

Brand, palette, and typography will be chosen later. Show the hospital name as `Por definir` (P-09) and use fictional data. Do not add photographs or decoration that compete with schedules and forms. Currency, dates, and example fields are for demonstration until their formats are agreed. Following RNF-07 (proposed), appointment statuses use the seven source names, amounts show two decimals, and a folio looks identical on every screen that shows it.

## Format

Patient views for mobile and computer; doctor views for computer and tablet; reception, cashier, and administration for computer. The deliverable is a navigable design (Claude Design artifact, or its exported HTML or image) stored under `design/role-navigation-map/` when brought into the repository, plus the decisions and questions recorded in the Result section and then in their owner documents.

## Constraints

The section "Agreements the mockup must preserve" in `../04-view-design.md` applies in full: reception/cashier separation, VPN states, no rescheduling, online prepayment (D-04), the doctor's sensitive data (RN-12/RN-13). Menu placement, administrator functions, and PRN-* rules are proposals and must look like proposals. The review corrections adopted as D-24 are recorded in `../00-context.md` and do not change the six initial views. Confirmed after the first version and also binding: staff sign in with their institutional identifier and patients with their registered e-mail (D-27); reception's Staff view (UI-R04) registers, views, and deactivates cashier accounts but never acts on administrator accounts, never reactivates, and never changes roles, while the administrator (UI-A02) also reactivates them (D-28); the cashier home (UI-K01) queues pending in-hospital payment orders and never shows consultation payments or refunds (D-04, D-25, D-26); the doctor's consultation (UI-D02) is an autosaved consultation in progress, never labeled a draft prescription, closed explicitly to create the final prescription (D-30); the doctor's prescriptions (UI-D04) show e-mail delivery as pending, sent, failed with retry, or no registered e-mail, with printing always available (D-31). Nothing in the mockup demonstrates that permissions, the VPN, or the rules are implemented. Do not choose the production stack.

## Instructions for Claude Design

Attach `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, `docs/00-context.md`, `docs/02-requirements.md`, `docs/03-business-rules.md`, `docs/04-view-design.md`, and this brief. When the design is created from a Claude Code session, Claude reads those files directly from the repository. Prompt:

```text
We are designing an academic hospital management system project at an early stage. We want to explore navigation and content layout before developing the system.

Read the original PDF “ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf” and the attached derived documents: 00-context.md, 02-requirements.md, 03-business-rules.md, 04-view-design.md, and this brief. Use the PDF to check the academic requirements; the Markdown files also record the team's later decisions. Distinguish confirmed decisions from proposals and open questions. If you find a discrepancy, flag it for review. Preserve UI/RF/RN IDs so design and specifications can be linked.

The entire application is web-based and has five roles: patient, doctor, receptionist, cashier, and administrator. Reception, cashier, and administration require VPN access to the hospital's private network. Doctors require the same access for consultation, medical record, and prescription functions (UI-D02/UI-D03/UI-D04); without it, show access denied without clinical content. The network policy for other doctor functions remains open in P-10. The patient interface needs mobile adaptation; the other profiles need a comfortable computer layout, and the doctor also needs a tablet layout.

First create the general navigation map for the five roles and low-fidelity mockups of six views: login (UI-C01, with two accesses: "Acceso de pacientes" by "Correo electrónico" and "Acceso de personal" by "Identificador institucional" such as DOC-CAR-00001, with generic error messages), patient home (UI-P01), doctor schedule (UI-D01), reception home (UI-R01), cashier home (UI-K01), and administrator home (UI-A01). Include menus for their secondary views, identifying which still need to be designed. Make this minimal presentation navigable with fictional data. If you use a profile selector to explore the prototype, label it as demonstration mode.

Critical rules: reception does not collect payments or view prescriptions or medical records; the cashier collects only medication and additional-service payments. Consultations are prepaid online using a línea de captura; consultation payments, cancellations, and refunds are managed online without cashier intervention (D-04). A doctor’s cancellation still requires reception’s online approval. There is no rescheduling. Appointments are requested between 48 hours and three months in advance, with an available doctor and time slot within their working schedule; the patient cannot have another pending appointment with that same doctor. The confirmation includes the línea de captura and an 8-hour deadline. The payment provider and verification mechanism remain open. Patient cancellation: proposed intervals of 100% at least 48 hours in advance, 50% from 24 to less than 48 hours, and 0% with less than 24 hours’ notice; cancellation by a doctor gives a 100% refund. Executing the online refund is separate from canceling. Audit logs cannot be edited or deleted. Also confirmed: reception's Staff view registers, views, and deactivates cashier accounts, never administrator accounts, reactivation, or role changes; only the administrator reactivates a cashier account (D-28). The cashier home lists pending in-hospital payment orders from consultations and never shows consultation payments or refunds (D-25). The doctor's consultation is a consultation in progress with visible autosave states (Guardando, Guardado a las <hora>, No se pudo guardar, conflicto de revisión); never call it a draft prescription; an explicit close action creates the final prescription (D-30). The doctor's prescriptions show the e-mail delivery as pending, sent, failed with retry, or no registered e-mail, and printing stays available (D-31). Show the hospital name as "Por definir".

Detailed administrator permissions and some rules remain open. Do not grant clinical access or universal permissions by default. Flag every new proposal in a separate list without presenting it as a confirmed requirement.

Include empty and populated view variants, and representations of errors/internal access without VPN. There is no need to detail every screen now. Propose a consistent visual layout in Spanish and record the decisions. The result is a mockup with simulations; do not connect a database, VPN, or real payments.

Deliver: map by role, six initial views, minimal navigable walkthrough, inventory of secondary views with their IDs, and a short list of questions. Do not choose the production stack. When a question does not block the general map, record it and continue.
```

## Acceptance checklist

- [ ] All five profiles and the six requested initial views appear.
- [ ] Reception/cashier separation and the doctor's clinical access are respected.
- [ ] Navigation makes it clear who schedules, confirms, provides care, and cancels.
- [ ] Empty states and errors are present, and proposals are not presented as approved functions.
- [ ] Views are named with `UI-*` identifiers and linked to RF/RN.
- [ ] New business questions are listed separately for the team.
- [ ] The hospital name appears as `Por definir`; statuses, amounts, and folios follow RNF-07.
- [ ] UI-R04 lets reception register, view, and deactivate cashier accounts only; UI-A02 alone reactivates them; no screen gives reception administrator-account actions or role changes (D-28).
- [ ] UI-K01 shows pending in-hospital payment orders and no consultation payment or refund (D-04, D-25).
- [ ] The doctor's navigation reaches UI-D02 as a consultation in progress with autosave states and an explicit close action, never a draft prescription, and UI-D04 shows the e-mail delivery states with printing available (D-30, D-31).

## Result

Pending as of 2026-10-17: no artifact or export exists. When it does, record the date, the tool actually used (Claude Design from Claude Code, Claude Design in the Claude app, or other), the artifact link or export path, the reviewer, and the decisions or questions discovered. Incorporate business changes into the shared documents before asking Codex or Claude Code to implement that behavior.

2026-10-19: brief updated to the current decisions (D-25–D-28, D-30, D-31, hospital name `Por definir`, RNF-07). No Claude Design artifact exists for this brief, so none was updated; none was commissioned, because this pass updates existing artifacts only and the project rule forbids commissioning briefs outside M1 without a request. Status: brief ready; artifact pending a commission by the project owner.

Reference on workflows, prototypes, and design handoff: [official Claude Design guide](https://academy.claude.com/tutorials/using-claude-design-for-prototypes-and-ux).
