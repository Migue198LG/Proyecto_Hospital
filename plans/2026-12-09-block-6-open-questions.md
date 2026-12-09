# Block 6 open questions (administrator: catalogs, account-event log, search, guardian links, walk-in record)

Status: open questions for the project owner, 2026-12-09. Nothing here is a decision; each question lists the PROVISIONAL reading that the build of block 6 (migration `espanol/DB/043_administracion_bitacoras_busqueda.sql`, routes under `/api/staff/admin`, SPEC-017, SPEC-018) uses until the owner answers. Numbers keep the numbering of the block's design note (section 7), so the specs and the code cite them as "open question 7.N"; the numbers 7.5 to 7.8 belong to block 7 (not built) and are not listed. They are not identifiers of the project and create no decision. If the owner answers, the answer is recorded as the next free D-* in `docs/00-context.md`.

| No. | Question | PROVISIONAL reading in the build |
| --- | --- | --- |
| 7.1 | A maximum of 3 unpaid appointments per patient is not in any document (S1, `docs/00-context.md`, RN, PRN, the rubric). Only RN-03 (no pending appointment with the same doctor), PRN-13 (proposal: no overlapping appointments) and P-04 (the definition of "pending") exist. If it is adopted: do the appointments of the guardian's minors count, do free ones count, does it apply to booking by reception? | Not built; the current behavior is kept. The check would go in `usp_agendar_cita_con_referencia`, under the lock, right after the 51005 check, with a new error number and `ErrorCode`. |
| 7.2 | D-119 point 4, "entries, and adjustments with a reason": is the reason mandatory also on entries? | Mandatory on adjustments only (`STOCK_RULE`, 51048, when blank); optional on entries; over 300 characters is a 400 at the route. A change is an adjustment of `usp_registrar_entrada_inventario` and of its CHECK, which affects the dictionary. |
| 7.3 | P-02: does the administrator maintain the rooms (create, edit, deactivate) and edit the price and data of medications? | The routes exist, built ahead of the owner's call, as the SPEC-017 text already says. |
| 7.4 | Should the account-event log show the text typed at a failed sign-in (`acceso_intentado`)? It can be a password typed in the user field. | It is never returned, by the procedure or by the route. |
| 7.9 | The Spanish label of the gender code `undisclosed` ("Prefiere no decirlo") is not confirmed against the front's text. | The server label is "Prefiere no decirlo"; the front may show its own. |
| 7.10 | The payment reference of an appointment is guessable (critique B7 of `b2-b6-critica.md`). Does the owner want to harden it? | Not built; the public lookup limits of block 4 stay as they are. |
| 7.11 | QUOTED_IDENTIFIER (SPEC section 1.1): the `SET` header was added to the eight older migrations that lacked it (and `ANSI_NULLS` to 002). Only the build of the whole script with `sqlcmd -I` was proved; each file run alone without `-I` was not. | Header added; no object semantics changed. |
| 7.12 | Walk-in search by name: the administrator's search lists customers without an account separately and never joins one to a patient (D-129). Is the order "name, then number" and the cap of 20 per list enough, or does the screen need paging? | 20 rows per list, no paging. |
| 7.13 | Mock limits: the mock's walk-in list has two customers and shows only active guardian links, until block 7 builds the shared store. | Documented only; the database is the reference. |

Resolved by the build, not decisions: the error block 51360-51369 is confirmed in `espanol/DB/glosario.md` (51370-51379 reserved for block 7).

Not built (block 7): reception's registration and reuse of a customer without an account (D-58, D-129, D-72), the cashier's search by telephone, and the demonstration data with the pediatrician check.
