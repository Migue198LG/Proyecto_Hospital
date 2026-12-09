# Block 5 open questions (reception: records, registry, deactivations)

Status: open questions for the project owner, 2026-12-09. Nothing here is a decision; each question lists the PROVISIONAL reading that the build of block 5 (migration `espanol/DB/042_recepcion_pacientes_registro_bajas.sql`, SPEC-011, SPEC-006/CA-19, SPEC-005/CA-19) uses until the owner answers. Numbers keep the numbering of the block's design note (section 7); the specs, the error glossary, and the code cite them as "open question 7.N". They are not identifiers of the project and create no decision.

| No. | Question | PROVISIONAL reading in the build |
| --- | --- | --- |
| 7.1 | Guardian without an account of a minor registered by reception. SPEC-011 behavior 2 says "chosen from existing patients, with or without an account" (REC-17), but the model links `tutor` to a patient only through its account. A loose `tutor` row or a new `tutor.id_paciente` column would be a schema decision. | The guardian must be an adult, active patient with an active account (`51344`); no table changes. |
| 7.2 | D-140: from when and with which care may reception declare a consultation that the doctor never started? | From the start time of the appointment and only with care `none`; a started consultation keeps the same-day rule of D-92. |
| 7.3 | D-125 and "Pendiente de cobro": D-125 names only Por realizar and Llegada registrada. Should a purchase still in `pending_collection` block a patient's deactivation? | It does not block. |
| 7.4 | Deactivation of a minor: should the link be ended or the guardian warned? | The same guards apply and the link is left alone. |
| 7.5 | Who builds the registration and reuse of a walk-in client by reception (D-58, D-129)? | Not built in block 5. |
| 7.6 | Reason in the status history. D-120 lets reception read the appointment status log; D-126 keeps a deactivation reason internal and the log may carry cancellation reasons. Is the reason shown? | The detail shows state, instant, and actor, never the reason. |
| 7.7 | Paging of the registry. | At most 500 rows and at most 93 days per query; no paging. |
| 7.8 | Doctor start times (R4): starts every 30 minutes that overlap inside a 2-hour block, with the booked ones removed (D-32, RN-47, D-127). Aligned 2-hour starts would be a new decision. | Unchanged. |
| 7.9 | `vw_servicios_recepcion` has no reader in the app after block 5. Revoke its `SELECT` or keep it? | Kept. |
| 7.10 | The reception ticket (D-147) is in the optional section of block 2 and in block 5 of the plan. | Built in migration 038 only; block 5 does not touch it. |
| 7.11 | An effective No-show (D-91) that the sweep has not written yet is absent from the status history although `statusCode` already says 7. Is that enough or should the detail add a computed row? | The history reads the log only. |
| 7.12 | SPEC-011/CA-15 asks for folio, doctor, and start of the pending appointment; error 51005 carries only the folio. | The route returns `folios`; the front reads the rest from the appointment detail. |

Not built in block 5 (critique B1): correction of a doctor's sensitive data by reception, change of "attends minors" after registration, and change of a technician's laboratory.
