# SPEC-015 — Medication sale and prescription verification

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-12-01. Covers module M7 of `plans/2026-12-01-post-entrega-plan.md`: the cashier's medication sale, the verification of prescription-required medications (fractions I–IV), the receipt folio, stock movements, and the cashier's reading screens. Void requests and the administrator's decision are SPEC-016; the collection of service purchases is parked (phase 9), no longer waiting for the owner since D-94 and D-105–D-111 (2026-12-04).

## Need and scope

The cashier sells catalog medications to a registered patient, a walk-in customer record, or a named buyer, optionally starting from the folio of an issued hospital prescription, and issues a receipt. A medication that requires a prescription is never recorded as sold without the cashier's verification first. Every sale freezes its prices, assigns a receipt folio `VTA-AAAA-NNNNNN`, and writes stock movements that are never edited. The result is observable in the cashier screens UI-K01, UI-K03, UI-K04, and UI-K06 and in the stock figures.

In scope: hospital prescription lookup by folio (folio and medication names only); the sale and its atomic finalization; the verification record; the receipt; the stock list and the stock movements written by a sale; stock reconciliation; the cashier's patient search, receipt list, and day summary (proposed). Sale incidents are covered only as a data object (see "Behavior", item 9).

Out of scope: sale void requests and the administrator's decision (SPEC-016); stock entries and adjustments, and the medication catalog (administrator, SPEC-017; who records them is open, P-02); consultation payments or refunds (D-04); the collection of service purchases registered by reception (RN-65; D-83), which stays parked for phase 9 (D-94 and D-105–D-111 settle its rules) and is specified in SPEC-007's flow, to be rewritten for them; prescription closure and the PDF (SPEC-002); sign-in (SPEC-009).

## References

- Requirements: RF-13, RF-14, RF-32 (the collection part only as a reference); RNF-03, RNF-07.
- Rules: RN-16, RN-17, RN-21, RN-22, RN-31, RN-33, RN-34, RN-55, RN-60, RN-61, RN-66. No PRN-* proposal is adopted here.
- Decisions: D-04, D-24, D-38, D-39, D-41, D-45, D-49, D-51, D-56, D-70, D-83, D-85, D-86. Open questions: P-02, P-07, P-08, P-31.
- Screens: UI-K01, UI-K03, UI-K04, UI-K06 (UI-K02 and UI-K05 are retired); UI-R07 produces the purchases the cashier collects. Canvas "Caja" (D-86).
- Alignment plan (`plans/2026-11-30-artifact-alignment.md`) items: CAJ-06, CAJ-07 (canvas reading of the verification, not a decision; P-08 stays open), CAJ-08, CAJ-09, CAJ-10, CAJ-11, CAJ-15, CAJ-16, CAJ-17, CAJ-19, CAJ-20, CAJ-21, CAJ-22, CAJ-23; plan rows C-26 and C-30.
- Data: `medicamento`, `venta`, `linea_venta`, `movimiento_inventario`, `incidencia_venta`, `receta`, `partida_receta`, `cliente_sin_cuenta`, `paciente` in `espanol/DB/001`–`007` (dictionary in `docs/07-data-model.md`).

## Actors, permissions, and data

- **Cashier (hospital network only, on site; D-41; RN-21; RNF-03):** looks up a prescription folio, builds and collects a sale, reads stock, own receipts, and the patient search. Never sees diagnosis, instructions, findings, weight, height, doctor, patient, or the medical record of a prescription (RN-31).
- **Reception and administrator:** no part in the sale. The administrator reads sales and stock with the administrator's own read access (RF-30); stock entries and adjustments are SPEC-017.
- **Patient:** none; a patient is only the buyer. For a minor, the medication is sold to the guardian present (D-70; RN-55); whether the guardian is recorded at the sale is open (P-31).
- **Inputs:** one buyer (registered patient, walk-in record, or only a name; exactly one reference), lines (medication and integer quantity of sellable units, at least 1), the hospital prescription folio if any, the verification record, and a client token that makes the collection idempotent.
- **Outputs:** the receipt (folio, local date and 12-hour time, cashier identifier, buyer, prescription folio if any, lines, total, "Pago registrado en caja"). Money uses two decimals (RNF-07; D-24).
- **Not exposed to the cashier:** any clinical field; the patient search returns only identifier, full name, and login e-mail (CAJ-09).

## Behavior

1. **Preconditions:** the cashier session is valid and the request comes from the hospital network. If the owner answers plan Q-1 with option (b), a configured demo actor is used and the procedure re-checks the role; otherwise the actor comes from the SPEC-009 session.
2. **Prescription lookup:** the cashier enters a folio `RCT-AAAA-NNNNNN`; the system returns the folio and the medication names of an issued prescription, and nothing else. A missing or not-issued folio returns "receta no encontrada". Prescription lines have no link to the catalog (RN-34; D-56), so the screen marks each name as in the catalog, in the sale, or not added by name matching in the application (plan row C-26); a medicine the hospital does not stock never blocks the lookup, and a sale never changes the prescription.
3. **Building the sale:** the cashier adds catalog medications; quantity is an integer from 1 up to the current stock, shown in the medication's sellable unit (D-24; RN-61). Buying is optional and may include all, some, or none of the prescribed names (RN-34). A sale with no lines or no buyer cannot be collected (CAJ-22).
4. **Verification (RN-60; D-38; D-49):** when any line is a medication with `requiere_receta = 1` (fractions I–IV), a verification must be recorded before the sale. Canvas reading (CAJ-06, CAJ-07; a proposal, not a decision, P-08 open): one verification per sale with source (hospital prescription with its folio, or external paper prescription), a confirmation that it names the medicines sold, and, for antibiotics (fraction IV), two checks (entered in the antibiotics register; prescription valid with quantity left) and a document destination (returned stamped, or retained). Fractions V–VI need no verification. No prescriber name, license number, or date is captured under this reading. The simulation is academic and not a legal-compliance claim (D-49).
5. **Atomic finalization:** one procedure, in one transaction, re-reads the stock under a per-medication lock, rejects a line above stock, freezes `precio_unitario` from the catalog (RN-33), assigns the VTA folio, writes the sale already finalized, one `linea_venta` per line, one negative `movimiento_inventario` of type `sale` per medication line, updates the `existencia` cache, and sets the total with `fn_total_venta`. Any failure rolls everything back.
6. **Idempotent collection:** a repeated request with the same client token returns the existing receipt and never charges or deducts stock twice ("venta ya cobrada").
7. **After the sale:** a finalized sale, its lines, and its stock movements are never edited or deleted (D-38; RN-61). Any error is handled through a void request (SPEC-016); its money and stock effect is open (P-07) and this spec implements neither.
8. **Stock and reconciliation:** the stock list shows medication, sellable unit, fraction, prescription requirement, antibiotic flag, price, and stock, read only (UI-K06). `existencia` equals the sum of the medication's movements; a verification query reports any difference. Stock never goes below zero; concurrent sales of the last unit serialize and exactly one succeeds. No expiry or batches are tracked (D-38).
9. **Sale incidents (D-24):** `incidencia_venta` is kept with fixtures only and read by the administrator review queue; no cashier screen reports one (CAJ-16). Whether to keep or drop it is the owner's confirmation in plan row C-30; this spec builds no reporting procedure.
10. **Service purchases (parked, phase 9):** before D-94 and D-105–D-111, collecting reception's service purchases was a branch of the sale procedure under D-83. The canvas readings CAJ-01, CAJ-02, CAJ-03, and CAJ-05 partly reverse D-83 and are adopted by D-94 and D-105–D-111 (2026-12-04); they are built in phase 9, not here. That work includes the cashier collecting a purchase "Pendiente de cobro" (D-94 point 3; D-109), collecting a performed unpaid service as "Pagada después" from 07:00 (D-106; D-107), and adding a catalog service or the custom service straight to a sale (D-94 point 4; D-108; D-110). This spec adds no service line, and the medication path must not assume one. Open, not rules: forcing the buyer's unpaid services as lines that cannot be removed, and pay-after for walk-in customers.
11. **Day summary (proposed, CAJ-17):** counts by content and gross total per cashier and shift, labeled as a proposal.

## Acceptance criteria

- CA-01: Given a cashier on the hospital network and an issued prescription, when the cashier looks up its folio, then only the folio and medication names are returned, with no diagnosis, instructions, doctor, patient, weight, or height field.
- CA-02: Given a folio that does not exist or whose prescription is not issued, when it is looked up, then the result is empty and the screen shows "receta no encontrada".
- CA-03: Given a sale with a fraction I–IV medication and no verification, when it is collected, then it is rejected, no sale, folio, or movement is created, and stock is unchanged.
- CA-04: Given a sale with a fraction IV antibiotic, when the verification lacks either check or the document destination, then it is rejected; with both checks and a destination it is accepted.
- CA-05: Given a sale of fraction V–VI medications only, when it is collected, then no verification is required.
- CA-06: Given a valid sale of 2 units and 1 unit of two medications, when it is collected, then one VTA folio is assigned, the total equals the sum of quantity by frozen price with two decimals, stock drops by 2 and 1, and one `sale` movement per line exists.
- CA-07: Given a quantity above stock, zero, negative, or non-integer, when the sale is collected, then it is rejected with "Existencias insuficientes" or a validation error and nothing is written.
- CA-08: Given two cashiers collecting the last unit of one medication at the same moment, when both submit, then exactly one succeeds, the other is rejected, and stock is 0, never negative.
- CA-09: Given a repeated collection request with the same client token, when it arrives, then the original receipt is returned and neither a second sale nor a second stock deduction exists.
- CA-10: Given a sale with no buyer, two buyer references, or no lines, when it is collected, then it is rejected.
- CA-11: Given a medication price changed in the catalog after a sale, when the old receipt is shown, then it keeps the frozen price.
- CA-12: Given a request from outside the hospital network, from a non-cashier role, or without a valid session, when any cashier endpoint is called, then it is rejected before any data is read or written.
- CA-13: Given the application identity, when it tries to update or delete a finalized sale, a line, or a stock movement, then the database refuses, and the application identity (or the cashier role, if plan Q-6 splits roles) has `EXECUTE` and `SELECT` only (D-51).
- CA-14: Given the seeded data and a series of sales, when the reconciliation query runs, then `existencia` equals the sum of movements for every medication.
- CA-15: Given a minor's medication sale, when it is collected, then it is recorded to the guardian as buyer (D-70); whether the guardian is stored is not asserted (P-31).
- CA-16: Given any stock or sale operation, when it is requested for a consultation payment or refund, then the system offers none (RN-22; D-04). This criterion is about consultations only: a service line in a sale (D-94 point 4; D-108) is not a consultation payment, and it belongs to phase 9, so this spec still adds none.

## Technical plan and tasks

Stack: Node.js, TypeScript, Express, and `mssql`; HTML, Tailwind CSS, and TypeScript in the browser (D-85). Existing: `espanol/DB/001`–`007` (tables `venta`, `linea_venta`, `movimiento_inventario`, `medicamento`, `incidencia_venta`; `fn_total_venta`; sequence `seq_folio_recibo_venta`; `vw_revision_administrador`), and `app/server` (`network.ts` `requireHospitalNetwork`, a stub role check). Everything below is planned, not built, and runs after the foundation of shared folio function and error-code registry.

- Procedures (Spanish names): `usp_buscar_receta_caja`, `usp_cobrar_venta` (with the verification block), `usp_registrar_verificacion_receta` only if kept separate.
- Views and functions: `vw_existencias_caja`, `vw_busqueda_paciente_caja`, `vw_recibos_caja` (derived status uses SPEC-016 requests), `vw_resumen_turno_caja` (proposed), `fn_construir_folio` (shared foundation; VTA check per column), and a reconciliation view of `existencia` against movements.
- Schema changes (new migration, never an edit of applied ones): folio CHECK `VTA-AAAA-NNNNNN` (CAJ-11); a per-sale verification table replacing the per-line prescriber columns of `linea_venta` (CAJ-06, CAJ-07; name to be assigned in `mapa-nombres.csv`); (the `linea_venta.cantidad = 1` CHECK for service lines, CAJ-23, belongs to the parked phase-9 work, SPEC-007); insert-only protection of `movimiento_inventario` and of finalized `venta`/`linea_venta`; medication catalog and fixture alignment (CAJ-19, CAJ-20).
- Permissions: the application identity (or a cashier database role, if plan Q-6 splits roles) with `EXECUTE` on the procedures and `SELECT` on the cashier views only (006); splitting database roles is the owner's choice.
- Endpoints (prefix to be unified with the other staff routes), all behind `requireHospitalNetwork` and the cashier role: prescription lookup by folio, patient search, medication list, create sale, receipt list and detail, day summary.
- Interface: UI-K01, UI-K03, UI-K04 (list and detail only), UI-K06, with the states "receta no encontrada", "existencias insuficientes", "venta sin artículos", "venta ya cobrada", and "fuera de la red del hospital".
- Tasks: (1) migration and folio function; (2) lookup and views; (3) `usp_cobrar_venta` with locks and idempotency; (4) cashier role and permissions; (5) endpoints and contract types; (6) screens; (7) tests for CA-01 to CA-16, including a concurrency script like `espanol/DB/pruebas/prueba_concurrencia.sh`.

## Verification and result

Not executed. This spec is a draft; nothing described here is built or tested. When built, record the cases run against the real database, the concurrency evidence for CA-08, and the reconciliation result for CA-14.

Open questions for the owner:

- P-08: the evidence the cashier records, whether the document is returned, stamped, or retained for non-antibiotic medicines, what the cashier may see to verify, whether fractions I–III are sold at all, and retention of verification records; CAJ-06/CAJ-07 are a canvas reading only.
- P-02: who registers stock entries, adjustments, and initial stock.
- P-07: the money and stock effect of an approved void (SPEC-016).
- P-31: whether the guardian is recorded at a minor's medication sale.
- Plan row C-30: keep `incidencia_venta` with fixtures only or drop it.
- CAJ-01, CAJ-02, CAJ-03, CAJ-05, and C-27: the service collection readings that partly reverse D-83, adopted by D-94 and D-105–D-111 (parked, phase 9).
- Database role split, route prefix, and the folio and error-code registry, shared with the other modules.
