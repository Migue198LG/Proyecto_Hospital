# Brief: cashier sales, receipts, stock, and void requests (mid-fidelity screens)

Status: draft v0.1, 2026-11-18. Producer: Claude Design (Design artifact type; the repository never renders visuals). Result: see the Result section.

## Purpose

**Superseded in part by D-119 (2026-12-01):** there are no sale voids (a collected sale is final), so "Solicitar anulación" and UI-K07 are withdrawn; P-07 (void part) and P-08 are resolved. Also withdrawn by D-119: pay-after collection ("Realizado, por cobrar", "Pagada después", the "Servicio realizado sin pagar" incident; D-94 point 2, D-105, D-106 and the forced non-removable line), because no service is performed unpaid; the cashier never adds a service to a sale (D-119 point 1; D-94 point 4, D-108, D-110); and there is no `Servicio personalizado` (D-123; RN-37 withdrawn). Where the text below still mentions any of these, read it as withdrawn. The Result section is the historical record of what was produced.

Part of the owner's series of one canvas per role process, requested on 2026-11-01. This canvas covers the cashier's work at the hospital cash desk: the cashier home (UI-K01), the sale (UI-K03), receipts (UI-K04), stock (UI-K06), and the cashier's own sale void requests (UI-K07), as listed in [the view inventory](../04-view-design.md). It follows RF-13, RF-14, RF-22, RF-29, and RF-32; RN-16, RN-22, RN-31–RN-34, RN-36, RN-37, RN-50, RN-51, and RN-60–RN-62; and the decisions D-04, D-24, D-26 (as superseded in part by D-54–D-56), D-32, D-38, D-39, D-44, D-49, D-54, D-55, and D-56 in [the decision log](../00-context.md). Related specifications: [consultation and service order](../../specs/002-consultation-service-order.md) (the cashier's prescription lookup and medication sale) and [same-day service booking and results](../../specs/007-same-day-service-booking-and-results.md) (collection of reception's same-day bookings). Readers: the team, before any implementation. Not a deliverable of the first academic submission.

## Content

One canvas page per screen. Every screen uses the staff shell with the role "Caja", the signed-in cashier with their institutional identifier, and the proposed menu Inicio, Ventas, Tickets, Existencias, Solicitudes de anulación de venta; each has an example state "fuera de la red del hospital" that replaces the menu and the content with the network-only page (D-03; D-09; D-41).

1. **UI-K01 · Inicio de caja.** A "Nueva venta" action; a lookup of an issued hospital prescription by folio that shows only the folio and the medication names, with the text that buying is optional and that prescription lines are not linked to the catalog (D-56; RN-31; RN-34); a folio that matches no issued prescription shows a generic "not found" without revealing whether a prescription in progress or incomplete exists; same-day reception bookings awaiting collection (D-44); the service purchases reception registered, awaiting collection as "Pendiente de cobro" (D-83; D-119; the "Servicio realizado sin pagar" incidents and "Pagada después" of D-105 and D-106 are withdrawn); a daily summary labeled "propuesta"; a note that consultations are paid online and are never collected here (D-04). No payment-order queue (withdrawn by D-56). Example states: normal (prescription found), prescription not found, nothing pending, off network. A shift switch shows the night state from 9:00 p. m.: the notice "Solo venta de medicamentos en horario nocturno", no service collected, and no service purchase collected until 07:00 (D-32; D-44; RN-50; D-119).
2. **UI-K03 · Venta.** Customer: a registered patient or a named walk-in customer (RN-16). Optional prescription folio lookup showing medication names only; the cashier looks each name up in the catalog, and a name the hospital does not stock (Clortalidona 12.5 mg) never blocks anything. The person's services: the cashier collects only the service purchases reception registered as "Pendiente de cobro" and never adds a service from the catalog (D-83; D-119 point 1); no service is performed unpaid, so there is no "Realizado, por cobrar" status, no "Pagada después", and no forced line (D-119; D-94 point 2, D-105, and D-106 are withdrawn); a service prepaid online is shown as paid and is not chargeable (RN-33). Sale lines with quantity in the sellable unit, unit price, and amount (D-24; RN-61); optional medication lines can be removed. Before collecting a sale that includes a prescription-required medicine (the academic catalog sells LGS article 226 fractions IV–VI only, D-119 point 3), a prescription-verification step (hospital prescription by folio or external paper prescription, which is returned to the customer, neither stamped nor retained); an antibiotic (fraction IV) adds only its antibiotics-register entry as a simulated check; fractions V–VI need none (D-38; D-49; RN-60; D-119 point 3). For a hospital prescription the cashier sees only the folio and medication names, and the evidence is one confirmation per sale (D-98; D-119 point 3, which resolves P-08). There is no `Servicio personalizado` (D-123; D-39 superseded, RN-37 withdrawn); a purchased service sends the patient to reception for check-in before fulfillment (RN-51). Collection and receipt; no payment-method selector, because no document defines one. Example states: prescription with verification (Lucía Hernández Ortega), antibiotic (Ana Sofía Morales Paredes), service purchase to collect (Rodrigo Peña Salazar, walk-in record), prepaid service plus a fraction V medicine (Jorge Ramírez Solís), insufficient stock (Cefalexina 500 mg for Patricia Gómez Rivera), sale without items, sale already collected, collected with its receipt, off network; the night switch blocks every service line and keeps medication sales. Never diagnosis, findings, instructions, weight, height, or the medical record (RN-31), and no legal-compliance claim.
3. **UI-K04 · Tickets.** Search by folio or customer, date and status filters, the day's receipts with status, a receipt preview, a reprint action labeled "propuesta", and "Solicitar anulación" on a collected sale with a confirmation dialog that requires a reason and accepts optional evidence (RN-62). A sale with a pending request shows "Anulación solicitada" and links to UI-K07. Example states: normal, receipt not found, request sent, off network.
4. **UI-K06 · Existencias.** The medication catalog with the sellable unit, the LGS article 226 fraction, the prescription-required mark for fraction IV (the catalog sells IV–VI only), the antibiotic flag, price, and stock; a medicine with no stock is labeled with text. No expiration dates or batches (RN-61), no clinical content. The academic catalog sells no fraction I–III medicine (D-119 point 3); who records stock entries and adjustments reads "por definir (P-02)". Example states: normal, no results, off network.
5. **UI-K07 · Solicitudes de anulación de venta.** A request form (sale folio, required reason, optional evidence) and the list of the cashier's own requests with request folio, sale folio, date, amount, reason, status (pending, approved, rejected), decision-maker, and decision time (RF-29; RN-62). The finalized sale and its stock movements are never edited; the money and stock effect of an approved void reads "por definir (P-07)". Example states: pending, approved, rejected, no requests, missing reason, off network.

Shared fictional data (the canvases' shared dataset, all fictional): today is Thursday 5 November 2026; the day example is 12:40 p. m. with cashier Martín Escobar Delgado (CAJ-00001) and the night example 9:30 p. m. with Laura Benítez Soto (CAJ-00002). Prescription RCT-2026-002317 names Losartán 50 mg and Clortalidona 12.5 mg (not stocked); RCT-2026-002309 names Amoxicilina 500 mg and Paracetamol 500 mg. Sales VTA-2026-010198, VTA-2026-010231, VTA-2026-010238, and VTA-2026-010245; void request ANU-2026-000012 for VTA-2026-010198; same-day bookings SRV-2026-000766 and SRV-2026-000771; online booking SRV-2026-000702. The catalog holds eight medicines of fractions IV, V, and VI with fictional prices and stock; (`Servicio personalizado` withdrawn, D-123). Folio formats are mockup formats only. Hospital name "por definir (P-09)".

Deliberately left out: the verification step before fulfillment when a service supplies a prescription medicine (RN-36; RF-14; see question 9), consultation payments and refunds (D-04), the in-hospital payment order and any cart (D-56), the administrator's decision on a void (UI-A08), results and clinical content, expiration dates and batches.

## Style and notation

Design system "Clínica blanca" v0.1, as recorded in `patient-consultation-booking.md`: white as the main color, Rubik, mint accent #156B63 only on actions, selection, and the current location, sections separated by space and a 2 px line without framed boxes, 17 px base text, statuses always with text, light and dark themes with a light/dark/system switch on every screen, responsive down to phone width (the side menu moves into "Menú", wide tables scroll inside their own box), WCAG 2.1 AA in both themes, targets of at least 44 px on staff screens. Times in the 12-hour format with "a. m." and "p. m."; amounts with two decimals in the format of the existing canvases. No gradients, decorative shadows, emoji, stock photos, eyebrow labels, middle-dot meta strings, or invented figures. Pending project items use the purple dashed-underline marker "por definir (P-XX)"; proposals carry the word "propuesta".

## Format

One private Claude Design canvas named "Caja · Ventas y existencias", one canvas page per screen, each artboard a page that fills the window, sharing the base style block of the design system. An accepted export, if brought into the repository, goes to `design/cashier-sales/`.

## Constraints

- Confirmed: the cashier collects only medication and additional-service payments and never a consultation (D-04; RN-22); from 9:00 p. m. to 7:00 a. m. only medications are sold and no service line is collected (D-32; D-44; RN-50); no payment order and no cart, buying prescribed medications is optional, and the cashier sees of a hospital prescription only its folio and medication names (D-56; RN-31; RN-34); every service is paid before it is performed and prepaid services are never charged again (D-83; D-119; RN-33; the mandatory charge of D-26 and RN-32 is withdrawn); the academic prescription classification with the antibiotic flags, which is not a claim of legal compliance (D-49; RN-60); stock in the sellable unit without expiration dates (D-24; D-38; RN-61); void requests with a reason, decided by the administrator, never editing the sale (D-38; RN-62); no `Servicio personalizado` (D-123); access only from the hospital network, on site (D-41).
- Proposals, labeled "propuesta": the daily summary, the menu placement, the receipt reprint, and the presentation of the verification flags.
- Open, shown as "por definir" (P-07, void part, and P-08 are resolved by D-119): P-02 (stock management), P-09 (hospital name), P-10 (logout), and whether reception may register at night a purchase with a daytime start (all open; P-26 is superseded: D-83 and D-119 leave no pay-after service, so no unpaid performed service remains to collect; the earlier D-106 resolution is withdrawn).
- Fictional data only; nothing presented as implemented, connected, or legally compliant.

## Instructions for Claude Design

Created from a Claude Code session: Claude reads `../04-view-design.md`, `../00-context.md`, the two specifications above, and this brief directly. Prompt:

```text
Create a private Design canvas in Spanish named "Caja · Ventas y existencias" with one canvas page per screen: UI-K01 inicio de caja; UI-K03 venta; UI-K04 tickets; UI-K06 existencias; UI-K07 solicitudes de anulación de venta. Use the staff shell and the "Clínica blanca" v0.1 design system of the existing canvases exactly. Follow the brief's content, fictional data, and constraints; keep the UI identifiers; label proposals "propuesta" and write "por definir (P-XX)" for open questions instead of inventing values. No payment order, no cart, no consultation payments, no clinical content. Light/dark/system switch, an example-state switch per screen, responsive down to phone width, WCAG 2.1 AA. Do not add, remove, rename, or reinterpret project elements.
```

## Acceptance checklist

- [ ] Each screen is its own canvas page and its artboard title carries its UI identifier.
- [ ] The prescription lookup shows only the folio and the medication names, says that buying is optional, and never shows diagnosis, findings, instructions, weight, height, or the medical record.
- [ ] No payment order, cart, consultation payment, or consultation refund appears anywhere.
- [ ] A prepaid service is shown as paid and is not in the sale total; no performed unpaid service exists (D-119).
- [ ] A prescription-required medicine (the catalog sells fractions IV–VI only) requires the verification step before collection; the antibiotic adds only the antibiotics-register entry; a fraction V–VI medicine needs none; an external paper prescription is returned, neither stamped nor retained (D-119 point 3).
- [ ] No `Servicio personalizado` appears and the cashier cannot add a service to a sale (D-123; D-119 point 1).
- [ ] The night state shows "Solo venta de medicamentos en horario nocturno" and sells no service (D-119).
- [ ] Stock shows the sellable unit, fraction, prescription mark, and antibiotic flag, with no expiration dates or batches.
- [ ] Void requests show reason, optional evidence, status, decision-maker, and decision time; the effect of approval reads "por definir (P-07)".
- [ ] Every screen has the off-network example state without patient or clinical content and without VPN or network details.
- [ ] Statuses carry text, times use "a. m."/"p. m.", amounts have two decimals, and both themes meet WCAG 2.1 AA at phone width with 44 px targets.

## Result

2026-11-18: produced with Claude Design (Design artifact type) from a Claude Code session. Private canvas "Caja · Ventas y existencias", in Spanish: https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu. A first attempt to create it from a subagent was refused by the session's permission classifier; the main session created it and published the same files afterwards, which pass the static validator with 0 errors.

2026-11-18, consistency pass across the thirteen canvases: UI-K01 lists Héctor Fuentes Arreola's same-day Electrocardiograma SRV-2026-000768 awaiting collection, as booked by reception, and the Héctor variant of UI-K03 collects it at 12:55 p. m. (ticket VTA-2026-010247); UI-K03 shows the stock before each sale one unit above the later stock views; UI-K07 shows the page time after the decision in the approved and rejected variants.

Pages: Main (UI-K01 Inicio de caja), K03-Venta (UI-K03), K04-Tickets (UI-K04), K06-Existencias (UI-K06), K07-Solicitudes-Anulacion (UI-K07).

Status: review candidate; not accepted by the team.

Independent review: a reviewer read the canvas source against this brief, RN-31–RN-37, RN-50, RF-14, and D-52–D-57; its findings were applied: the required reason field of `Servicio personalizado` (RN-37) with focus-moving validation; antibiotic verification redesigned as register and validity checkboxes plus a stamp-or-retain choice; a real "Agregar" action on catalog results; errors announced with `role="alert"` and focus moved to the first missing answer; "Realizado, pendiente de cobro" kept distinct from the incident status; copy at night without services; consistent prescription-mark wording and filter label in stock; "Ver solicitud" on every pending void; editable search inputs; a wider breakpoint for the sale lines; the performer in the incident.

Not verified: reviewed from source; not viewed in a browser.

Questions and proposals found (not decisions):

8. A service sold at the cash desk (RF-14; RN-36; RF-22 origin "cashier sale") has no service booking, while RN-35 routes services through their own booking; who sets its time and technician is not stated. The canvas only sends the patient to reception for check-in (RN-51).
9. RN-36, RF-14, and the UI-K03 inventory row require the same prescription check before fulfillment when a service supplies a prescription medicine; the canvas has no such variant and leaves it out until the owner confirms how it should look.
10. Proposal: the antibiotic verification presents stamp versus retain as a choice, because both depend on the prescribed quantity and duration that the cashier never sees (RN-31; D-56); how validity and the remaining quantity are checked reads "por definir (P-08)".

Questions for the owner found while preparing the canvas (not decisions):

1. The "States to explore" cashier row of `../04-view-design.md` still lists "pending order not found, already paid, expired, or canceled"; under D-56 there is no payment order, so the canvas shows "prescription not found" instead.
2. UI-K04 is "Sales receipts" in English and "Tickets" in the Spanish inventory and menu; the canvas uses "Tickets".
3. Prescription lines have no catalog link (D-56), so the canvas has the cashier search each medication name in the catalog; whether the system suggests a catalog match is not decided.
4. No document defines the payment methods at the cash desk; the canvas shows no method selector.
5. The amount format of the canvases is "$1,234.00 MXN", while the documents write "MXN $100.00" in prose; the canvas follows the existing canvases.
6. Whether the cashier may see the prescriber, the date, or the validity to verify a prescription is open (P-08); the canvas shows only the folio and the medication names.
7. Whether a walk-in customer buying a service at the cash desk must first be recorded by reception (RF-33) is not stated for UI-K03; the canvas sells services only to registered patients or to walk-in records already created by reception.

**2026-11-30 update:** the canvas of this brief was consolidated into the role canvas [Caja](https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu), edited after 2026-11-18 outside this brief. Under D-86 that canvas is the source of the second assessment. The Content, Constraints, and checklist above predate D-58–D-84 and were not updated; the differences are listed in [the artifact alignment plan](../../plans/2026-11-30-artifact-alignment.md).
