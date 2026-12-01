# Brief: public home, sign-in, and patient registration (mid-fidelity screens)

Status: draft v0.2, 2026-11-18. Producer: Claude Design (Design artifact type; the repository never renders visuals). Result: see the Result section.

## Purpose

Second canvas of the series of one canvas per role process requested by the project owner on 2026-11-01, asked for on 2026-11-02: the way into the system for every role. It covers a public home page of the hospital, sign-in for all roles (UI-C01; SPEC-004; RF-01; RNF-11), patient self-registration (UI-C02; RF-02; D-45; D-46), and the hospital-network-only state (UI-C03; D-41). Readers: the team, before any implementation. Not a deliverable of the first academic submission. It reuses the design system "Clínica blanca" v0.1 recorded in `patient-consultation-booking.md`.

## Content

One page per screen:

1. **Public home page.** No UI identifier exists for it in `../04-view-design.md`; it is a proposed view, and adding it to the inventory is a question for the owner. On 2026-11-02 the owner asked for an ordinary hospital website to get to know the hospital, with booking as its main section and a less serious, more creative look, and approved this structure: a mint hero band with a large headline and, beside it, a next-free-slot board (specialty selector, the next free time in large type with its full date, other times as text buttons, and "Apartar este horario", which leads to sign-in); a dated example from booking to the consultation (book, pay online within eight hours, check in at reception with an official identification that reception verifies (D-55); D-04; D-43); the ten specialties of the source catalog (`../06-source-requirements.md`) with line icons, each preselecting the board, beside some services of the academic catalog of D-26 with fictional prices, booked separately from the consultation (D-54); "Su visita" with how to get there and the map as "por definir (P-09)" markers and the hours by shift (D-32; D-44); frequently asked questions answered from the decided rules (payment, check-in tolerance, minors, cancellation bands RN-07, no rescheduling RN-05); a closing row on getting help to book; and a footer. Fictional doctors and slots; no invented statistics, testimonials, or photos.
2. **UI-C01 · Iniciar sesión.** One centered form, at the owner's request of 2026-11-02: it behaves as patient access ("Correo electrónico" and password) and switches to staff access ("Identificador institucional", with the format hint and the network-only note) when the typed value has the format of a staff identifier; the detection uses only the typed format and reveals nothing about accounts. UI-C01 still provides both accesses: patients with "Correo electrónico" and password, and staff with "Identificador institucional" (hint `DOC-CAR-00001`, `ADM-00001`, `REC-00001`, `CAJ-00001`; input normalized to uppercase) and password; registration link. Technicians have no access (D-33). Example states: invalid e-mail format, invalid identifier format, invalid credentials (generic), inactive account, unauthorized role, network-only access ("Disponible solo desde la red del hospital"), and generic failure; no message reveals whether the account exists, the specialty, permissions, medical data, a VPN, or network details (RNF-11). The order of the off-site check at sign-in stays open (P-10), so the screen does not fix it. Password recovery is out of scope (SPEC-004) and does not appear.
3. **UI-C02 · Crear cuenta de paciente.** Name, date of birth, e-mail (the future login identifier, D-27), password; optional allergies (several entries), height, and weight labeled "Reportado por el paciente" (proposed mockup text; labeling P-32), and optional phone. A second example flow for a former linked minor who turned 18: on save, the confirmation "Su cuenta quedó vinculada a su expediente; el acceso de su tutor terminó" with no guardian approval step (D-45; RN-56). Validation states for required fields, invalid e-mail, and invalid height or weight. A minor's record is not created here (P-31). Fields not decided (gender, P-09) do not appear.
4. **UI-C03 · Disponible solo desde la red del hospital.** For a staff function requested off site: the message, no patient or clinical content, no mention of a VPN, IP addresses, or allow-lists, and a retry action once connected on site; variants for a session that moved off site and an expired session.

Fictional data only. Deliberately left out: password recovery, session management and logout details (P-10), and any role navigation after sign-in.

## Style and notation

Design system "Clínica blanca" v0.1: white as the main color, Rubik, mint accent #156B63 only on actions, selection, and the current location, sections separated by a 2 px line without framed boxes, 17 px base text, 48 px or larger targets, status always with text, light and dark themes with a switch, responsive down to phone width, WCAG 2.1 AA. No gradients, decorative shadows, emoji, stock photos, or invented figures.

## Format

One private Claude Design canvas named "Acceso al sistema", one canvas page per screen, sharing the base style block of the design system. An accepted export, if brought into the repository, goes to `design/access-and-public-home/`.

## Constraints

Confirmed: D-03/D-09/D-41 (staff access only from the hospital network), D-04, D-27 (login identifiers), D-32, D-33 (technicians never sign in), D-34/D-45/D-46 (registration data, linked minors turning 18, self-reported data), D-44, D-54 (services booked separately from the consultation), D-55 (reception verifies an official identification at check-in); RF-01, RF-02, RNF-11. Open: P-09 (name, visual identity, remaining personal fields), P-10 (sessions, order of the off-site check), P-31, P-32. The public home page has no UI identifier and is a proposal. Nothing is presented as implemented or security-tested.

## Instructions for Claude Design

Created from a Claude Code session: Claude reads `docs/04-view-design.md`, `specs/004-authentication-and-staff-identifiers.md`, `docs/02-requirements.md`, and this brief directly. Prompt:

```text
Create a private Design canvas in Spanish named "Acceso al sistema" with one canvas page per screen: public home page of the hospital (proposed view, no UI identifier), UI-C01 iniciar sesión, UI-C02 crear cuenta de paciente, UI-C03 disponible solo desde la red del hospital. Reuse the design system "Clínica blanca" v0.1 and follow the brief's content and constraints exactly; write "por definir" for undecided data such as the hospital name and contact details, and never invent statistics, testimonials, prices, or images. Include the example states listed in the brief as switches. Do not add, remove, rename, or reinterpret project elements.
```

## Acceptance checklist

- [ ] The home page shows the hospital name "Por definir", the online actions, the consultation shifts, night services as online-only, and no invented statistics or images; service prices are labeled fictional fixtures.
- [ ] UI-C01 separates patient and staff access, shows the identifier hint, and its error states reveal neither account existence nor role, specialty, network, or VPN details.
- [ ] UI-C02 asks only the fields of RF-02 and labels the optional health data "Reportado por el paciente"; the turned-18 flow shows the D-45 confirmation without any guardian step.
- [ ] UI-C03 shows "Disponible solo desde la red del hospital" with no clinical content and no workaround.
- [ ] Both themes meet WCAG 2.1 AA; every page works at phone width with 48 px targets.

## Result

2026-11-02: produced with Claude Design (Design artifact type) from a Claude Code session. Private canvas "Acceso al sistema", in Spanish: https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs. Status: review candidate; not accepted by the team.

- Pages: 1 · public home page (proposed view, no UI identifier); 2 · UI-C01 sign-in; 3 · UI-C02 patient registration; 4 · UI-C03 network-only state. Each page has a light/dark/system theme switch; UI-C01 has nine example states, UI-C02 has the "adulto nuevo" and turned-18 flows with form, error, and account-created states, and UI-C03 has the off-network, moved-off-network, and expired-session cases.
- Design system: the pages reuse "Clínica blanca" v0.1 and add three base components: a public header with compact buttons, form fields (label, hint, field, inline error, show-password button), and the phone layout of the public header.
- Review: an independent reviewer applied the accessibility review (WCAG 2.1 AA), design critique, and UX-copy skills; no contrast failure was found in either theme, and the findings were applied. Among them: the missing e-mail, weight, and date-of-birth errors with a six-item error summary; separate deactivated-account messages for patients and staff, because reception never reactivates receptionist or administrator accounts (D-35; D-47); read-only fields from the record in the turned-18 flow, with a note to ask reception for corrections; distinct "Entrar como paciente" and "Entrar como personal" buttons; and the footer moved outside the main content.
- Public home page: rebuilt several times with the owner on 2026-11-02; the owner approved the version described in Content, item 1, after correcting the specialties and services to the project catalog.
- Not verified: the pages were reviewed from their source; the owner reviewed the public home page in the canvas.

Questions and proposals found (not decisions; to be taken to their owner documents):

1. Whether to add the public home page to the view inventory of `../04-view-design.md` with its own UI identifier.
2. Who reactivates a deactivated patient account and how the patient learns it; the screen points to reception (D-35).
3. The UI-C03 browser tab title stays "Disponible solo desde la red del hospital" in the expired-session case; an implementation would change it with the heading.

2026-11-18: produced with Claude Design (Design artifact type) from a Claude Code session, updating the same private canvas "Acceso al sistema", in Spanish: https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs. Only the public home page was replaced; the sign-in, registration, and network-only pages were left as published. Status: review candidate; not accepted by the team.

- Pages: unchanged (1 · public home page; 2 · UI-C01; 3 · UI-C02; 4 · UI-C03).
- Changes on the public home page, three text edits for D-54 and D-55: the hero check-in sentence and the dated-example check-in step now say that reception verifies an official identification (D-55), and the services note now says they are booked separately from the consultation (D-54).
- Review: an independent reviewer compared the page with D-52 to D-57 and the view inventory; its findings were applied to this brief (D-54 and D-55 added to Constraints and Content, the checklist aligned with the fictional prices). The other findings became the questions below.
- Not verified: reviewed from source; not viewed in a browser. When publishing, the tool warned that the previous version had been saved from the canvas page itself and that the public home page file was replaced from the local copy; any hand edit made in the page to that file after the copy read on 2026-11-18 may be lost and should be checked by the owner.
- 2026-11-18, consistency pass across the thirteen canvases (republished): the next-free-slot data now uses the same fictional doctors and shifts as the other canvases, Radiografía costs $650.00 MXN as in the shared fictional catalog, the check-in time range writes "a. m." after each time, and the consultation refund bands in the frequently asked questions carry the mark "propuesta, por definir (P-06)". The word "estudios" approved by the owner was kept (question 8).

Additional questions and proposals found (not decisions):

4. Whether the footer ("Consultas de 7:00 a. m. a 9:00 p. m. Estudios y caja, 24 horas.") should state the night limits (services only with a booking paid online, cashier for medications only; D-32; D-44) or point to the "Su visita" section.
5. Whether the minors FAQ should say that the guardian presents their own official identification at reception (RN-51; RF-24; UI-R06).
6. Whether the services note should say "con al menos 24 horas de anticipación" only for online bookings, since reception's same-day service bookings are exempt and online bookings have a three-month limit (D-44; D-32).
7. The service prices on the page are fictional fixtures; the academic catalog (D-26) sets none, so whether to keep them is the owner's choice.
8. The public home page approved by the owner says "estudios", while the patient menu, the other canvases, and the view inventory say "servicios" for the same additional services; whether to align the wording is the owner's choice.

**2026-11-30 update:** the canvas of this brief was consolidated into the role canvas [Acceso al sistema](https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs), edited after 2026-11-18 outside this brief. Under D-86 that canvas is the source of the second assessment. The Content, Constraints, and checklist above predate D-58–D-84 and were not updated; the differences are listed in [the artifact alignment plan](../../plans/2026-11-30-artifact-alignment.md).
