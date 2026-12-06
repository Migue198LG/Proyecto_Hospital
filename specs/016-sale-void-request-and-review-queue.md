# SPEC-016 — Sale void request and review queue

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-12-01. Covers the cashier's request to void a finalized sale and the administrator's review section for the final submission (D-86; `plans/2026-12-01-post-entrega-plan.md`). Nothing here is implemented, mocked up, or tested yet. The money and stock effect of an approved void is open (P-07) and this specification does not decide it.

## Need and scope

A finalized sale is never edited (RN-62; D-38). When the cashier made a mistake, the only path is a void request with a reason and optional evidence, which the administrator approves or rejects with a reason. The administrator's review section (UI-A08) is the single queue of everything awaiting an administrator decision (D-47): sale void requests and the reviews that remain from D-24/D-26, namely sale incidents and repeated `Servicio personalizado` descriptions, plus the "Servicio realizado sin pagar" incident that D-94 and D-107 bring back (2026-12-04). Observable result: the cashier gets an `ANU-AAAA-NNNNNN` folio and sees the request status in their own list; the administrator decides each item once, with a written reason; nothing in `venta`, `linea_venta`, stock, or any money record changes because of the decision.

In scope: the void request (UI-K04, UI-K07), the administrator's decision (UI-A08), the extension of the queue view `vw_revision_administrador` with folios, repeated custom-service reviews (ADM-18) and incident review (ADM-19), the administrator's review of "Servicio realizado sin pagar" incidents (D-107), which is in scope here but depends on the table built in phase 9, and the pending counts on the administrator home (UI-A01). Out of scope: building the sale itself (SPEC-015), the effect of an approval on money and stock (P-07), registering and collecting service-payment incidents (D-105; D-106; built in phase 9; D-83 had withdrawn the incidents and D-94 brings them back), the incomplete-consultation refund (no review since D-79), creating a catalog service from a review (SPEC-017), and the audit-log screens (SPEC-018).

## References

- Source: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf` (cashier and administrator functions); the owner documents below.
- Requirements: RF-14, RF-29, RF-30; RNF-03.
- Rules: RN-17, RN-21, RN-37, RN-61, RN-62. Proposals (PRN-*) are not used.
- Decisions: D-24, D-26, D-38, D-39, D-41, D-47, D-51, D-79, D-83, D-85, D-86, D-94, D-105, D-106, D-107; open questions: P-02, P-07, P-08, P-10.
- Alignment items (`plans/2026-11-30-artifact-alignment.md`, which prevails over documents for the second assessment under D-86): CAJ-11, CAJ-12, CAJ-13, CAJ-14, CAJ-16, ADM-17, ADM-18, ADM-19, ADM-20; owner confirmation C-30.
- Screens: UI-K04, UI-K07, UI-A01, UI-A07, UI-A08 in the canvases "Caja" and "Administración".
- Data: `solicitud_anulacion_venta`, `incidencia_venta`, `venta`, `solicitud_servicio` in `espanol/DB/001_tablas.sql` (see `docs/07-data-model.md`).

## Actors, permissions, and data

- **Cashier (on site, hospital network only; RN-21; D-41; RNF-03):** requests the void of a finalized sale with a required reason and an optional evidence file; lists only their own requests. Cannot decide, cannot edit the sale or its stock movements, and sees no clinical data (RN-31). Whether a cashier may request the void of a sale another cashier made is open (UI-K04 lists the cashier's own tickets).
- **Administrator (on site, hospital network only):** lists and decides the items of the review section; every decision needs a reason, for approval and for rejection (ADM-20; RF-29). Cannot decide a request they created (existing check `ck_solicitud_anulacion_venta_decide_distinto_solicita`).
- **Reception:** no part in voids or in the review (RN-62; RF-29).
- **Inputs of the request:** sale folio (`VTA-AAAA-NNNNNN`), reason (non-empty, at most 300 characters, as `solicitud_anulacion_venta.motivo`), optional evidence reference (file name or storage key, `nvarchar(300)`, CAJ-13; RF-29 says "reason and evidence" while UI-K07 and CAJ-13 make the file optional, to be confirmed).
- **Outputs:** `ANU-AAAA-NNNNNN` folio (CAJ-12), request and decision records (requester, decider, reasons, evidence reference, status, timestamps), list rows with the derived sale label "Anulación solicitada", "aprobada", or "rechazada".
- **Data not exposed:** the evidence content to anyone but the requester and the administrator; no clinical data in the queue.

## Behavior

1. **Request.** Preconditions: the sale is finalized, the reason is non-empty, and no pending request exists for it (`uq_solicitud_anulacion_venta_pendiente`). The procedure assigns the ANU folio, stores the request as `pending`, and records the requester and time. It never touches `venta`, `linea_venta`, existence, or `movimiento_inventario`. Proposal, not decided: a sale whose void was approved accepts no new request; after a rejection a new request is allowed.
2. **Evidence.** The file is stored outside the database and only its name or key is kept (minimal reading of CAJ-13); size and type limits are open. Whether it lives inside the database is the owner's choice.
3. **Decision.** The administrator opens the item (UI-A08), chooses approve or reject, and writes a reason. The procedure changes state only from `pending`, records decider, time, and reason once, and the item leaves the pending queue. A written decision is never changed afterwards. Approval records the state only: no stock is restored and no money is returned until P-07 is decided, and the screen keeps the text "efecto por definir (P-07)".
4. **Review queue.** `vw_revision_administrador` is extended into one list, pending items first, with type, folio, date, description, occurrences, and state: sale void requests (ANU folio); open sale incidents (`incidencia_venta`; the canvas shows no screen that reports one, so these exist from fixtures only, C-30); repeated `Servicio personalizado` descriptions as reviews with a `REV-AAAA-NNNNNN` folio, normalized description, count, and period (ADM-18; RN-37; D-39). The threshold that makes a repetition reviewable is open: the current view uses two or more, the canvas example shows three in a week. **Updated by D-94 and D-107 (2026-12-04):** the queue also lists the "Servicio realizado sin pagar" incidents that are still pending (D-105), and only the administrator reviews them. "Revisada" needs a mandatory reason and records the reviewer and the time; it takes the incident out of the pending queue and never forgives the debt, which stays collectible, and a later sale moves a pending or reviewed incident to "Pagada después" (D-106). The cashier closes no incident by hand. The review of the service-payment incident is in scope of this specification (D-107) and depends on the phase 9 table, which is not defined here; until that table exists, the queue lists no such item. Incomplete-consultation refunds never appear (D-79).
5. **Incident review.** Reviewing a sale incident or a repeated-description review needs a mandatory reason, sets "Revisada", and records reviewer and time (ADM-19). Closing the review is separate from creating a catalog service from it (SPEC-017).
6. **Counts.** The pending counts of the administrator home (UI-A01) and of UI-A08 come from this one view, so they cannot disagree.
7. **Errors.** Missing reason, unknown or non-finalized sale, duplicate pending request, request already decided, decider equal to requester, and role or network violations are rejected with the stable error codes of the shared registry (not yet assigned; each module must not invent its own range).

## Acceptance criteria

- CA-01: Given a finalized sale without a pending request, when the cashier sends a non-empty reason, then a `pending` request with a unique `ANU-AAAA-NNNNNN` folio is created, and the sale, its lines, stock, and movements are byte-for-byte unchanged.
- CA-02: Given a request without reason, or with only spaces, then it is rejected and nothing is stored.
- CA-03: Given a sale that already has a pending request, when the cashier requests again, then the request is rejected (409-type conflict) and still one pending request exists.
- CA-04: Given a request with an evidence file, then the list shows the file name; given none, it shows "Sin evidencia".
- CA-05: Given a pending request, when the administrator approves or rejects with a reason, then state, decider, time, and reason are recorded, and neither stock nor money changes (P-07 not implemented).
- CA-06: Given a decision without a reason, then it is rejected for approval and for rejection.
- CA-07: Given a request already approved or rejected, when any administrator decides again, then it is rejected and the first decision is kept.
- CA-08: Given two administrators deciding the same pending request at once, then exactly one decision is stored and the other receives the already-decided error.
- CA-09: Given the requester's own account holds the administrator role in a test, when it decides its own request, then it is rejected.
- CA-10: Given a cashier, receptionist, doctor, or patient identity, when it calls a decision or queue endpoint, then it is rejected; given a cashier, when it lists void requests, then only its own appear.
- CA-11: Given a valid administrator or cashier session from an address outside the configured hospital network (including a forged `X-Forwarded-For`), then every endpoint of this specification is rejected (RN-21; RNF-03; D-41).
- CA-12: Given pending items of the three kinds, when the administrator opens UI-A08, then they appear pending first with their folios, the type filter works, and the home count equals the list count.
- CA-13: Given a description repeated up to the confirmed threshold, then one review with a `REV` folio, the count, and the period appears; below it, none; after its review, "Revisada" with reason, reviewer, and time.
- CA-14: Given a sale incident reviewed without a reason, then it is rejected; with a reason, it leaves the pending count.
- CA-15: Given the database identity of the application, then it holds only `EXECUTE` on the request and decision procedures and `SELECT` on the queue and list views, with no `INSERT`, `UPDATE`, or `DELETE` on the tables (D-51).

## Technical plan and tasks

Stack: Node.js, TypeScript, Express, and `mssql`; HTML, Tailwind CSS, and TypeScript in the browser (D-85). Existing: `espanol/DB/001`–`007` (tables `solicitud_anulacion_venta`, `incidencia_venta`, view `vw_revision_administrador` in `004_vistas.sql`, role `rol_portal_paciente` in `006_permisos.sql`), and `app/server` (`network.ts` guard, `errors.ts`, `db.ts`). All items below are planned, none exist.

- **Schema (new migration after 007):** `solicitud_anulacion_venta.folio varchar(20)` unique with an `ANU-AAAA-NNNNNN` check, from a new sequence (CAJ-12); decision reason column required when `estado <> 'pending'` (today `nota_decision` is nullable); `incidencia_venta` review reason required when reviewed and the `closed` value dropped (ADM-19); new table for repeated-description reviews with `REV` folio, normalized description, count, period, state, reviewer, time, and reason (ADM-18). The folio function and sequences belong to the shared foundation, not to this module. Fixtures in `007` that restore stock on approval must be aligned with P-07 (open); no sale-related audit table exists, and whether `solicitud_anulacion_venta` itself is the audit trail (RN-17) is open.
- **Procedures (Spanish names):** `usp_solicitar_anulacion_venta`, `usp_decidir_anulacion_venta` (administration owns it), `usp_revisar_incidencia_venta`, `usp_cerrar_revision_servicio_personalizado`, plus the routine that opens a repeated-description review. If the owner answers plan Q-1 with option (b), a configured demo actor is used and the procedure re-checks the role; otherwise the actor comes from the SPEC-009 session.
- **Views:** `vw_admin_cola_revision` (extends `vw_revision_administrador`), `vw_solicitudes_anulacion_caja` (own requests), `vw_admin_solicitud_anulacion` (detail).
- **Endpoints:** `POST /api/cashier/void-requests`, `GET /api/cashier/void-requests`, `GET /api/admin/review`, `POST /api/admin/review/voids/:id/decision`, `POST /api/admin/review/sale-incidents/:id/review`; route prefixes are open until one scheme is chosen. Each passes `requireHospitalNetwork`.
- **Permissions:** a role for the cashier and one for the administrator, or the single existing role, is the owner's choice; either way no table access (D-51).
- **Tasks:** (1) migration and fixtures; (2) request procedure and cashier views; (3) decision and review procedures; (4) queue view and counts; (5) endpoints and contract types; (6) the criteria above as repeatable checks.

## Verification and result

Not executed. Record here the cases run against a real SQL Server, separating simulated data. Open questions for the owner: P-07 (effect of an approved void), P-08 (evidence and prescription handling in sales), P-02 (stock entries and adjustments), P-10 (sessions); whether evidence is required or optional; whether another cashier's sale can be voided; the repetition threshold; C-30 (sale incidents with fixtures only); the evidence storage and limits; the audit table for sales; the error-code registry.
