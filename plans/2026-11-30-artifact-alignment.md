# Artifact alignment for the second assessment (2026-11-30)

Status: in progress, 2026-11-30. Under D-86 the six consolidated role canvases ("Acceso al sistema", "Paciente", "Médico", "Recepción", "Caja", and "Administración", linked in [the view map](../docs/04-view-design.md)) are the source of what the second assessment builds. This plan lists every difference between those canvases and the documents, what the database and the application build (the canvas version), and which documents must be reconciled later if time allows. Until then, this list prevails over the affected entries for the second assessment. The complete per-canvas inventory is being added; the items below were already confirmed by the audit of 2026-11-30.

## Differences already confirmed

| ID | Canvas and screen | Canvas | Documents | What is built | Documents to reconcile |
| --- | --- | --- | --- | --- | --- |
| AL-01 | Paciente, Médico, Recepción (P05, D02, R08) | The system marks a consultation as "No acudió" automatically after the grace period | D-43: reception records the consultation no-show; never inferred | The canvas behavior, if built: an automatic no-show for consultations | D-43, RN-63, UI-R08 |
| AL-02 | Médico (D02), Recepción (R05), Administración (A09) | Administration validates the incomplete-consultation refund | D-79: the patient's choice creates the 100% refund with no review | Not part of the booking flow; recorded for reconciliation | D-79, RN-59 |
| AL-03 | Caja (K03), Administración (A07, A08, A01) | Services performed and collected afterwards, "Cargo obligatorio", unpaid-service incidents | D-83: services are paid before they are performed | Not part of the booking flow; recorded for reconciliation | D-83, RN-32, RN-50, `07-data-model.md` |
| AL-04 | Médico (D05, D02) | Cites its own decision numbers, starting at the repository's next free numbers, for its own rules | The repository's D-85 is the stack and D-86 is this alignment rule | The canvas rules are listed here as canvas-local; their numbers are not repository decisions | Renumber when the canvas is next edited |
| AL-05 | Acceso al sistema (C02) | One "Nombre completo" field; no gender field | Three name columns; gender with four values (D-63, D-68) | Recorded; the booking flow uses the existing patient records | D-63, D-68, UI-C02 |
| AL-06 | Paciente (P04) | Payment deadline of 8 hours, folio `CIT-AAAA-NNNNNN`, línea de captura of 20 digits | SPEC-001 leaves both formats undefined | The canvas formats | SPEC-001, `07-data-model.md` §7 |
