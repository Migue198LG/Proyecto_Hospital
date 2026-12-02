# SPEC-015 — Medication sale and prescription verification

Status: **draft; SQL design settled 2026-12-01, not built**. Owner: project owner with Claude/Codex. Date: 2026-12-01. Covers module M7 of `plans/2026-12-01-post-entrega-plan.md`: the cashier's medication sale, the verification of prescription-required medications (fractions I–IV), the receipt folio, stock movements, and the cashier's reading screens. Void requests and the administrator's decision are SPEC-016 and are not built here; the collection of service purchases is parked (phase 9). The SQL part (migration `012`, its tests, and the dictionary update) is built first; the API, routes, and screens follow in a later commit of this module, as for SPEC-017.

## Need and scope

The cashier sells catalog medications to a registered patient, a walk-in customer record, or a named buyer, optionally starting from the folio of an issued hospital prescription, and issues a receipt. A medication that requires a prescription is never recorded as sold without the cashier's verification. Every sale freezes its prices, assigns a receipt folio `VTA-AAAA-NNNNNN`, and writes stock movements that are never edited. The result is observable in the cashier screens UI-K01, UI-K03, UI-K04, and UI-K06 and in the stock figures.

In scope: hospital prescription lookup by folio (folio and medication names only); the sale and its atomic, idempotent collection; the per-sale verification record; the receipt; the stock list and the stock movements written by a sale; stock reconciliation; the cashier's patient search and receipt list; insert-only protection of sales, lines, verifications, and movements; the migration of the verification data already stored on sale lines.

Out of scope: sale void requests and the administrator's decision (SPEC-016); the day summary (CAJ-17 stays a canvas proposal and is not built); reporting sale incidents (see "Behavior", item 9); stock entries and adjustments, and the medication catalog (administrator, SPEC-017; who records them in production is open, P-02); consultation payments or refunds (D-04); the collection of service purchases registered by reception (RN-65; D-83), which stays parked until the owner answers the open questions below and is specified in SPEC-007's flow; prescription closure and the PDF (SPEC-002); sign-in (SPEC-009).

## References

- Requirements: RF-13, RF-14, RF-32 (the collection part only as a reference); RNF-03, RNF-07.
- Rules: RN-16, RN-17, RN-21, RN-22, RN-31, RN-33, RN-34, RN-55, RN-60, RN-61, RN-66. No PRN-* proposal is adopted here.
- Decisions: D-04, D-24, D-38, D-39, D-41, D-45, D-49, D-51, D-56, D-70, D-83, D-85, D-86, D-87. Open questions: P-02, P-07, P-08, P-31.
- Screens: UI-K01, UI-K03, UI-K04, UI-K06 (UI-K02 and UI-K05 are retired); UI-R07 produces the purchases the cashier collects. Canvas "Caja" (D-86).
- Alignment plan (`plans/2026-11-30-artifact-alignment.md`, which prevails over conflicting documents for the second assessment under D-86) items: CAJ-06 and CAJ-07 (applied: one verification per sale), CAJ-08, CAJ-09, CAJ-10, CAJ-11, CAJ-15, CAJ-16, CAJ-17, CAJ-19, CAJ-20, CAJ-21, CAJ-22, CAJ-23; plan rows C-26 and C-30.
- Data: `medicamento`, `venta`, `linea_venta`, `movimiento_inventario`, `incidencia_venta`, `solicitud_anulacion_venta`, `receta`, `partida_receta`, `cliente_sin_cuenta`, `paciente`, `cuenta_usuario` in `espanol/DB/001`–`011` (dictionary in `docs/07-data-model.md`); patterns from `009_cancelaciones.sql` (wrapper and internal `_con_referencia` procedure, applock, `SET XACT_ABORT ON`) and `011_catalogos_admin.sql` (row lock `UPDLOCK, HOLDLOCK` on `medicamento`, the `existencia` cache). Related: SPEC-016 (void request, error 51036 reserved for it), SPEC-017 (stock entries and adjustments).

## Actors, permissions, and data

- **Cashier (hospital network only, on site; D-41; RN-21; RNF-03):** looks up a prescription folio, builds and collects a sale, reads stock, receipts, and the patient search. Never sees diagnosis, instructions, findings, weight, height, doctor, patient, or the medical record of a prescription (RN-31). Until sign-in exists, the operation runs as the configured demo cashier `CAJ-00001` (D-87); every procedure re-checks that the account is active and has the `cashier` role.
- **Reception and administrator:** no part in the sale. The administrator reads sales and stock with the administrator's own read access (RF-30); stock entries and adjustments are SPEC-017.
- **Patient:** none; a patient is only the buyer. For a minor, the medication is sold to the guardian present (D-70; RN-55); whether the guardian is recorded at the sale is open (P-31).
- **Database identity:** the single application identity, member of `rol_portal_paciente`, with `EXECUTE` on the wrapper procedures and `SELECT` on the cashier views only (D-51); no database role split is made.
- **Inputs:** the cashier's institutional identifier; one buyer (registered patient, walk-in record, or only a name; exactly one reference); lines as JSON (medication and integer quantity of sellable units, at least 1); the verification as separate parameters (source, hospital prescription folio when hospital, the confirmation that the prescription names the medicines sold, and the antibiotic checks and document destination); a client collection token that makes the collection idempotent.
- **Outputs:** the receipt (folio, UTC instant shown in local 12-hour time by the application, cashier identifier, buyer, prescription source and folio if any, lines, total, "Pago registrado en caja"; CAJ-21). Money uses two decimals (RNF-07; D-24).
- **Not exposed to the cashier:** any clinical field; the patient search returns only identifier, full name, and login e-mail (CAJ-09).

## Behavior

1. **Preconditions:** the request comes from the hospital network and the cashier role (checked by the server). The server passes the demo cashier's identifier (D-87); the procedures resolve it to an active `cashier` account or stop with 51037 before reading or writing anything else.
2. **Prescription lookup:** the cashier enters a folio `RCT-AAAA-NNNNNN`; the system returns the folio and the medication names of an issued prescription, and nothing else. A missing folio returns no rows and the screen shows "receta no encontrada" (a prescription that is not issued has no folio, so it cannot be found by folio). Prescription lines have no link to the catalog (RN-34; D-56), so the screen marks each name as in the catalog, in the sale, or not added by name matching in the application (plan row C-26); a medicine the hospital does not stock never blocks the lookup, and a sale never changes the prescription.
3. **Building the sale:** the cashier adds active catalog medications; quantity is an integer from 1 up to the current stock, in the medication's sellable unit (D-24; RN-61). Each medication appears once, and a sale has at most 50 lines. Buying is optional and may include all, some, or none of the prescribed names (RN-34). A sale with no lines or no buyer cannot be collected (CAJ-22). Service lines are not accepted (item 10).
4. **Verification (RN-60; D-38; D-49; CAJ-06; CAJ-07):** when any line is a medication with `requiere_receta = 1` (fractions I–IV), the sale carries one verification: source (`hospital` with the folio of an issued prescription, or `external` for a paper prescription) and the cashier's confirmation that the prescription names the medicines sold; the stored row is that confirmation. When any line is an antibiotic (`es_antibiotico = 1`, fraction IV), the verification also carries both checks (entered in the antibiotics register; prescription valid with quantity left) and the document destination (`stamped_returned` or `retained`); otherwise those three fields are empty. Fractions V–VI need no verification; a verification may still be recorded for them (for example, a sale started from a hospital folio, whose folio the ticket shows). No prescriber name, license number, or date is captured. Not enforced and still open under P-08: whether the academic catalog sells fractions I–III at all, retention of the prescription and of verification records, prescriber data, validity windows by fraction, whether the buyer must be the prescription's patient, and matching the prescription's medication names to the sale. The simulation is academic and not a legal-compliance claim (D-49).
5. **Atomic finalization:** one procedure, in one transaction, locks the medication rows in ascending id order (the row lock of `011`), re-reads stock, rejects a line above stock, freezes `precio_unitario` from the catalog (RN-33), assigns the VTA folio, inserts the sale already finalized with its total, one `linea_venta` per line, the verification row, one negative `movimiento_inventario` of type `sale` per line, and updates the `existencia` cache. Any failure rolls everything back.
6. **Idempotent collection:** a repeated request with the same collection token and the same payload returns the original receipt marked as already collected and never charges or deducts stock twice ("venta ya cobrada"); the same token with a different payload is rejected (51034).
7. **After the sale:** a finalized sale, its lines, its verification, and its stock movements are never updated or deleted; the database refuses it (51039) for every identity (D-38; RN-61). Any error is handled through a void request (SPEC-016); its money and stock effect is open (P-07) and this spec implements neither.
8. **Stock and reconciliation:** the stock list shows medication, presentation, sellable unit, fraction, prescription requirement, antibiotic flag, price, and stock, read only (UI-K06). `existencia` equals the sum of the medication's movements; a reconciliation view, not granted to the application, reports any difference. Stock never goes below zero; concurrent sales of the last unit serialize and exactly one succeeds. No expiry or batches are tracked (D-38).
9. **Sale incidents (D-24):** `incidencia_venta` is kept with fixtures only and read by the administrator review queue; no cashier screen reports one (CAJ-16). Whether to keep or drop it is the owner's confirmation in plan row C-30; this spec builds no reporting procedure.
10. **Service purchases (parked, phase 9):** collecting reception's service purchases is a branch of the sale procedure under D-83. The canvas readings CAJ-01, CAJ-02, CAJ-03, and CAJ-05 partly reverse D-83 and need the owner's sign-off, so they are not built here. This spec accepts no service line, and the medication path must not assume one; the `linea_venta.cantidad = 1` CHECK for service lines (CAJ-23) belongs to that work (SPEC-007). The receipt views still show the fixture sales that collected services, read only.
11. **Day summary (CAJ-17):** a canvas proposal, not built.

## Acceptance criteria

- CA-01: Given a cashier on the hospital network and an issued prescription, when the cashier looks up its folio, then only the folio, line number, and medication names are returned, with no diagnosis, instructions, doctor, patient, weight, or height field.
- CA-02: Given a folio that does not exist, when it is looked up, then the result is empty and the screen shows "receta no encontrada"; given it as the hospital source of a sale, the sale is rejected with 51032.
- CA-03: Given a sale with a fraction I–IV medication and no verification, or with a source but no confirmation, when it is collected, then it is rejected with 51031, no sale, folio, verification, or movement is created, and stock is unchanged.
- CA-04: Given a sale with a fraction IV antibiotic, when the verification lacks either check or the document destination, then it is rejected with 51031; with both checks and a destination it is accepted and the row stores them. Given a sale without an antibiotic, when antibiotic fields are sent, then it is rejected with 51031.
- CA-05: Given a sale of fraction V–VI medications only, when it is collected without a verification, then it is accepted and no verification row exists.
- CA-06: Given a valid sale of 2 units and 1 unit of two medications, when it is collected, then one VTA folio is assigned, the total equals the sum of quantity by frozen price with two decimals and equals `fn_total_venta`, stock drops by 2 and 1, and one `sale` movement per line exists with the line's id.
- CA-07: Given a quantity above stock, it is rejected with 51030; given zero, negative, non-integer, or non-numeric quantities, it is rejected with 51009; in both cases nothing is written.
- CA-08: Given two cashiers collecting the last unit of one medication at the same moment, when both submit, then exactly one succeeds, the other is rejected with 51030, and stock is 0, never negative.
- CA-09: Given a repeated collection request with the same collection token and the same payload, when it arrives, then the original receipt is returned with `alreadyCollected = 1` and neither a second sale nor a second stock deduction exists.
- CA-10: Given a sale with no buyer, two buyer references, or no lines, when it is collected, then it is rejected with 51009.
- CA-11: Given a medication price changed in the catalog after a sale, when the old receipt is shown, then it keeps the frozen price.
- CA-12: Given a request from outside the hospital network, from a non-cashier role, or without a valid session, when any cashier endpoint is called, then it is rejected before any data is read or written (API step); at the database, an identifier that is not an active cashier is rejected with 51037 before any read or write.
- CA-13: Given the application identity, when it tries to update or delete a finalized sale, a line, a verification, or a stock movement, or to execute an internal procedure or read the reconciliation view, then the database refuses; it has `EXECUTE` on the wrappers and `SELECT` on the cashier views only (D-51).
- CA-14: Given the seeded data and a series of sales, when the reconciliation view is read, then `existencia` equals the sum of movements for every medication.
- CA-15: Given a minor's medication sale, when it is collected, then it is recorded to the guardian as buyer (D-70); whether the guardian is stored is not asserted (P-31). The database adds no rule for it (CAJ-10), so it is checked at the screen (step 2).
- CA-16: Given any stock or sale operation, when it is requested for a consultation payment or refund or with a service line, then the system offers none and a line with any key other than the medication and quantity is rejected with 51009 (RN-22; D-04).
- CA-17: Given a database built with `001`–`011` and the fixtures of `007`, when migration `012` runs, then each finalized fixture sale with verified lines has exactly one verification row (source external, no prescription, the verifier of its lowest-numbered verified line and the earliest verification instant of its verified lines), only the antibiotic sale carries `retained` and both checks, the other rows have the three antibiotic fields empty, `linea_venta` no longer has the eight verification columns, and running `012` again changes nothing.
- CA-18: Given a collection token already used, when it arrives with a different cashier, buyer, line set, or verification, then it is rejected with 51034 and nothing is written.
- CA-19: Given any identity, including the database owner, when it updates or deletes a row of `movimiento_inventario`, `linea_venta`, or `verificacion_receta_venta`, or a finalized `venta`, then it is refused with 51039; a draft `venta` can still be updated.
- CA-20: Given a folio that does not match `VTA-AAAA-NNNNNN`, when it is written to `venta.folio_recibo`, then the CHECK refuses it; migration `012` stops with 50004 without changing anything if existing data does not match.
- CA-21: Given lines that are not a JSON array of objects, more than 50 lines, a repeated medication, or a missing or non-integer id, when the sale is collected, then it is rejected with 51009; an unknown or inactive medication gives 51033 and an unknown buyer 51038.
- CA-22: Given two sales that lock the same two medications in opposite line orders, or a sale and an administrator adjustment of the same medication at the same moment, when both run, then neither fails with deadlock 1205, both finish or one is rejected with its business error, and stock is never negative.

## Technical plan and tasks

Stack: Node.js, TypeScript, Express, and `mssql`; HTML, Tailwind CSS, and TypeScript in the browser (D-85). Existing: `espanol/DB/001`–`011` (tables `venta`, `linea_venta`, `movimiento_inventario`, `medicamento`; `fn_total_venta`, `fn_hora_local`, `fn_edad_paciente`; sequence `seq_folio_recibo_venta`; `fn_texto_limpio` of `011`), and `app/server` (`network.ts` `requireHospitalNetwork`). Everything below is planned, not built. Object names are Spanish; result columns carry the English camelCase aliases of the API contract, like the existing views; every comment ends with " xd".

### Step 1 (this PR): migration `espanol/DB/012_ventas_caja.sql`

Never an edit of `001`–`011`. It starts with the block of `009`–`011` (`USE Hospital; GO SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON; GO`) so it also runs alone, and every schema change is guarded so a rerun does nothing. Its header comment lists the new error numbers and the rules applied. Sections, in this order:

**1a. New table `dbo.verificacion_receta_venta`** (English `sale_prescription_verification`; one row per sale; created only if `OBJECT_ID` is null):

| Column (English) | Type | Null | Constraints |
| --- | --- | --- | --- |
| `id_venta` (`sale_id`) | int | no | `pk_verificacion_receta_venta`; `fk_verificacion_receta_venta_id_venta` → `venta` |
| `origen_receta` (`prescription_source`) | varchar(10) | no | `ck_verificacion_receta_venta_origen_valido`: in ('hospital', 'external') |
| `id_receta` (`prescription_id`) | int | yes | `fk_verificacion_receta_venta_id_receta` → `receta`; `ck_verificacion_receta_venta_receta_si_hospital`: present exactly when origen_receta = 'hospital' |
| `id_cuenta_verifica` (`verified_by_account_id`) | int | no | `fk_verificacion_receta_venta_id_cuenta_verifica` → `cuenta_usuario` |
| `fecha_verificacion` (`verified_at`) | datetime2(3) | no | `df_verificacion_receta_venta_fecha_verificacion` SYSUTCDATETIME() |
| `registro_antibiotico_anotado` (`antibiotic_register_recorded`) | bit | yes | `ck_verificacion_receta_venta_registro_marcado`: null or 1 |
| `vigencia_y_saldo_confirmados` (`validity_and_remaining_confirmed`) | bit | yes | `ck_verificacion_receta_venta_vigencia_marcada`: null or 1 |
| `accion_documento` (`document_action`) | varchar(16) | yes | `ck_verificacion_receta_venta_accion_valida`: null or in ('stamped_returned', 'retained') |

Table CHECK `ck_verificacion_receta_venta_antibiotico_completo`: the three antibiotic fields are all null or all present. The cross-table rules (present when any line requires a prescription; antibiotic trio present exactly when any line is an antibiotic) are enforced by the collect procedure and recorded as "Regla fuera del CHECK" comments.

**1b. Migration of the verification stored on lines** (one batch, `SET XACT_ABORT ON`, inside `BEGIN TRANSACTION … COMMIT`, run only when `COL_LENGTH('dbo.linea_venta', 'origen_receta')` is not null; every statement that names an old column runs through `EXEC (N'…')` so the batch compiles after the columns are gone):

1. Conflict check: if any sale has verified lines (`origen_receta` not null) with more than one distinct (`origen_receta`, `ISNULL(id_receta, 0)`), or a sale with at least one verified line has an antibiotic line whose `accion_documento` is null, `THROW 50005` (internal; the transaction rolls back and nothing changes).
2. Insert one row per sale with at least one verified line, skipping sales that already have a row: `origen_receta` and `id_receta` of its verified lines; `id_cuenta_verifica` = `id_cuenta_verifica_receta` of the verified line with the lowest `numero_linea`; `fecha_verificacion` = the minimum `fecha_verificacion_receta` of its verified lines. When any line of the sale is a medication with `es_antibiotico = 1`: `registro_antibiotico_anotado = 1`, `vigencia_y_saldo_confirmados = 1`, and `accion_documento` mapped from the antibiotic line with the lowest `numero_linea` (`retained` → `retained`; `stamped` or `returned` → `stamped_returned`). Otherwise the three are null and the old `accion_documento` of non-antibiotic lines is discarded (CAJ-07 gives them no document action). Lines without verification collapse into the same sale row. With the `007` fixtures this gives five rows (the sales of Losartán, Metformina with Paracetamol, Amoxicilina, Omeprazol with Ácido acetilsalicílico, and Salbutamol), all external; only the Amoxicilina sale carries `retained` and both checks.
3. Drop every CHECK and foreign key of `linea_venta` that references a dropped column, found through `sys.check_constraints` (definition text) and `sys.foreign_key_columns`; in a fresh build these are the ten CHECKs `ck_linea_venta_origen_receta_valido`, `ck_linea_venta_receta_solo_medicamento`, `ck_linea_venta_receta_si_hospital`, `ck_linea_venta_prescriptor_si_externa`, `ck_linea_venta_cedula_si_externa`, `ck_linea_venta_fecha_receta_si_externa`, `ck_linea_venta_accion_valida`, `ck_linea_venta_accion_si_receta`, `ck_linea_venta_verifica_si_receta`, `ck_linea_venta_fecha_verifica_si_receta` and the two foreign keys `fk_linea_venta_id_receta`, `fk_linea_venta_id_cuenta_verifica_receta`.
4. Drop the eight columns `origen_receta`, `id_receta`, `nombre_prescriptor`, `cedula_prescriptor`, `fecha_prescripcion`, `accion_documento`, `id_cuenta_verifica_receta`, `fecha_verificacion_receta`. The "Regla fuera del CHECK, origen_receta" comment stays in `001`, which is never edited; the new table carries its own comment with the cross-table rules. `fn_total_venta` is schema-bound to `linea_venta` but references only `cantidad` and `precio_unitario`, so the drop is allowed; if the engine refuses it, the builder drops and re-creates that function in the same transaction and records it.

**1c. `venta.token_cobro`** (English `sale.collection_token`): `varchar(40) NULL`, added if `COL_LENGTH` is null; in the next batch, the filtered unique index `uq_venta_token_cobro ON dbo.venta (token_cobro) WHERE token_cobro IS NOT NULL` if absent. It is a dictionary column, not a canvas adjustment. Fixture sales keep it null.

**1d. Folio CHECK (CAJ-11):** if `ck_venta_folio_formato` is absent: when any `folio_recibo` is not null and fails the pattern, `THROW 50004` (nothing is changed or deleted); otherwise `ALTER TABLE dbo.venta WITH CHECK ADD CONSTRAINT ck_venta_folio_formato CHECK (folio_recibo IS NULL OR folio_recibo COLLATE Latin1_General_BIN2 LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]')`.

**1e. Insert-only triggers** (created after 1b, with `CREATE OR ALTER`, all `THROW 51039`):

| Trigger | Table | Kind | Refuses |
| --- | --- | --- | --- |
| `trg_movimiento_inventario_solo_insercion` | `movimiento_inventario` | INSTEAD OF UPDATE, DELETE | every update or delete |
| `trg_linea_venta_solo_insercion` | `linea_venta` | INSTEAD OF UPDATE, DELETE | every update or delete |
| `trg_verificacion_receta_venta_solo_insercion` | `verificacion_receta_venta` | INSTEAD OF UPDATE, DELETE | every update or delete |
| `trg_venta_finalizada_inmutable` | `venta` | AFTER UPDATE, DELETE | any statement whose `deleted` rows include `estado = 'finalized'` |

The sale is inserted already finalized, so no procedure updates `venta`; drafts (fixtures 16 and 17) stay updatable.

**1f. Internal helpers (not granted):**

- `dbo.fn_cuenta_cajero(@identificador varchar(20)) RETURNS int`: the `id_cuenta_usuario` of an active account with role code `cashier` and that institutional identifier, else null (same shape as `fn_cuenta_administrador`).
- `dbo.usp_resolver_cajero @identificador varchar(20), @cuenta int OUTPUT`: null identifier → 51009; `fn_cuenta_cajero` null → 51037.

**1g. Views** (created before the procedures that read them):

| View | Granted | Columns (alias) | Rows |
| --- | --- | --- | --- |
| `vw_existencias_caja` | yes | `medicationId`, `name`, `presentation`, `saleUnit`, `fraction`, `prescriptionRequired`, `antibiotic`, `unitPrice`, `stock` | active medications (UI-K06); `presentation` stays while the catalog keeps it (the medication catalog and fixture alignment of CAJ-19 and CAJ-20 is not done in this migration) |
| `vw_busqueda_paciente_caja` | yes | `patientId`, `fullName` (name, paternal and maternal surname), `email` (`cuenta_usuario.correo_acceso`, null without an account) | active patients; no other column (CAJ-09) |
| `vw_recibos_caja` | yes | `saleId`, `folio`, `soldAt` (`fecha_finalizacion`, UTC), `cashierId` (institutional identifier), `buyer` (patient or walk-in full name, or `nombre_cliente`), `buyerKind` ('patient', 'walk_in', 'name'), `prescriptionSource`, `prescriptionFolio` (`receta.folio` only), `documentAction`, `lineCount`, `total`, `status` | finalized sales, including the fixture service sales; `status` from the latest `solicitud_anulacion_venta` of the sale (by `fecha_solicitud` then id, descending): none → 'Cobrada', pending → 'Anulación solicitada', approved → 'Anulación aprobada', rejected → 'Anulación rechazada' (CAJ-15); the application filters by `cashierId` |
| `vw_lineas_recibo_caja` | yes | `saleId`, `folio`, `lineNumber`, `itemKind` ('medication' or 'service'), `itemId`, `itemName`, `presentation` (null for a service), `saleUnit`, `quantity`, `unitPrice` (the frozen line price), `lineTotal` | lines of finalized sales |
| `vw_conciliacion_inventario` | no | `medicationId`, `name`, `stock`, `movementSum`, `difference` (`stock − movementSum`) | every medication; `difference = 0` everywhere is CA-14 |

No view exposes a prescription's diagnosis, instructions, findings, measures, doctor, or patient (RN-31).

**1h. Procedures:**

`dbo.usp_buscar_receta_caja @identificador_cajero varchar(20), @folio varchar(20)` (granted): resolves the cashier (51009/51037); null or blank folio, or longer than 20 characters → 51009. Returns `folio`, `lineNumber`, `medicationName` (`partida_receta.texto_medicamento`) for the prescription with that folio and `estado = 'issued'`, ordered by line; an issued prescription with no medication lines returns one row with null `lineNumber` and `medicationName`; a missing folio returns no rows. It throws nothing for a missing folio and reads nothing else.

`dbo.usp_cobrar_venta_con_referencia` (internal, not granted) with parameters `@id_cuenta_cajero int`, `@token_cobro varchar(40)`, `@id_paciente int = NULL`, `@id_cliente_sin_cuenta int = NULL`, `@nombre_cliente nvarchar(4000) = NULL`, `@lineas nvarchar(max)`, `@origen_receta varchar(10) = NULL`, `@folio_receta varchar(20) = NULL`, `@receta_confirmada bit = 0`, `@registro_antibiotico_anotado bit = NULL`, `@vigencia_y_saldo_confirmados bit = NULL`, `@accion_documento varchar(16) = NULL`, `@fecha_referencia datetime2(3) = NULL`. `SET NOCOUNT ON; SET XACT_ABORT ON; SET LOCK_TIMEOUT 5000;` and the `@propia` transaction pattern of `009` (`@propia = 1` when `@@TRANCOUNT = 0`). Steps, in this order:

1. Input shape, before any transaction, all 51009: `@id_cuenta_cajero` or `@token_cobro` null; token longer than 40 characters, empty, or with a character outside `[A-Za-z0-9_-]` (compared with `COLLATE Latin1_General_BIN2`, as `011` does for codes); buyer: after `fn_texto_limpio`, a blank `@nombre_cliente` counts as absent, and exactly one of the three must be present; `@nombre_cliente` longer than 150 characters; lines: `@lineas` null, `ISJSON(@lineas) = 0`, first non-blank character not `[`, an element of `OPENJSON(@lineas)` whose type is not 5 (object), zero or more than 50 elements; per element, a key set other than exactly `idMedicamento` and `cantidad`, each once (an extra key is how a service or consultation line is refused; a repeated key is refused too), either value of JSON type other than 2 (number), a value text that is empty, longer than 10 characters, or contains a character outside `[0-9]` (with `COLLATE Latin1_General_BIN2`), or `TRY_CONVERT(int, …)` null; `idMedicamento` < 1 or `cantidad` < 1; the same medication twice. Lines go to a table variable keyed by medication, keeping the array index as `ordinal`. Verification shape: `@origen_receta` not null and not in ('hospital', 'external') → 51031; `@origen_receta = 'hospital'` without `@folio_receta`, or `'external'` with a folio → 51031; `@accion_documento` not null and not in ('stamped_returned', 'retained') → 51031; antibiotic fields sent without a source → 51031.
2. Internal re-check: `@id_cuenta_cajero` is an active `cashier` account, else 51037.
3. `BEGIN TRANSACTION` (when `@propia = 1`).
4. Lock **L1**: `sp_getapplock @Resource = 'venta_token_' + @token_cobro, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000`; result < 0 → 51010.
5. Token lookup in `venta` by `token_cobro`. When found: if the payload is the same (below), commit and return the receipt with `alreadyCollected = 1`; otherwise 51034. No medication lock is taken on this path.
6. Lock **L2**: for each medication of the lines in ascending `id_medicamento` (a `WHILE` loop over the table variable, one PK seek per row, never a set-based statement), `SELECT nombre, precio_unitario, existencia, requiere_receta, es_antibiotico, activo FROM dbo.medicamento WITH (UPDLOCK, HOLDLOCK) WHERE id_medicamento = @id`, stored in the table variable; missing or `activo = 0` → 51033.
7. Clock: `@ref = ISNULL(@fecha_referencia, SYSUTCDATETIME())`.
8. Verification rules: `@requiere` = any line with `requiere_receta = 1`; `@antibiotico` = any line with `es_antibiotico = 1`. When `@requiere = 1`: `@origen_receta` null or `@receta_confirmada` not 1 → 51031. When a source is sent and `@receta_confirmada` is not 1 → 51031. When `@antibiotico = 1`: `@registro_antibiotico_anotado = 1`, `@vigencia_y_saldo_confirmados = 1`, and `@accion_documento` present, else 51031; when `@antibiotico = 0`, any of the three present → 51031.
9. Hospital source: `receta` with `folio = @folio_receta` and `estado = 'issued'`, else 51032.
10. Buyer: `@id_paciente` not found → 51038, `activo = 0` → 51007 (reused); `@id_cliente_sin_cuenta` not found → 51038. No age rule (CAJ-10).
11. Stock: any line with `cantidad > existencia` → 51030. Total: `SUM(CAST(cantidad AS decimal(38,2)) * precio_unitario)`; above 9999999999.99 → 51009.
12. Folio: `@n = NEXT VALUE FOR dbo.seq_folio_recibo_venta`; `'VTA-' + CAST(YEAR(dbo.fn_hora_local(@ref)) AS char(4)) + '-' + RIGHT('000000' + CAST(@n AS varchar(10)), 6)`, as in `007`; `@n > 999999` → 50006 (internal: sequence exhausted for the folio format). No shared folio function is built.
13. Writes: `INSERT venta` (folio, cashier, buyer columns with the cleaned name, `estado = 'finalized'`, `monto_total` = the total, `fecha_finalizacion = @ref`, `fecha_creacion = @ref`, `token_cobro`); `INSERT linea_venta` with `numero_linea = ROW_NUMBER() OVER (ORDER BY ordinal)`, `id_medicamento`, `cantidad`, `precio_unitario` read under L2, `id_servicio` and `id_solicitud_servicio` null; `INSERT verificacion_receta_venta` when a source was sent (`id_cuenta_verifica = @id_cuenta_cajero`, `fecha_verificacion = @ref`, the three antibiotic fields as received); `INSERT movimiento_inventario` from the new lines joined by (`id_venta`, `id_medicamento`): `tipo_movimiento = 'sale'`, `cantidad = −cantidad`, `id_linea_venta`, `motivo` null, `tipo_creador = 'account'`, `id_cuenta_creacion = @id_cuenta_cajero` (as the `007` fixtures do), `fecha_creacion = @ref`; `UPDATE medicamento SET existencia = existencia − cantidad` for the locked rows (the CHECK `ck_medicamento_existencia_no_negativa` is the last guard).
14. Commit (when `@propia = 1`) and return the receipt: the `vw_recibos_caja` row of the new sale plus `CAST(0 AS bit) AS alreadyCollected`.
15. `CATCH`: when `@propia = 1` and `XACT_STATE() <> 0`, roll back; 1222 (lock timeout) and 2601/2627 (duplicate token or folio) → 51010; anything else is re-thrown.

"Same payload" (step 5) compares the stored sale with the request, never the prices, the line order, or the instant: the same `id_cuenta_cajero`; the same buyer triple (`id_paciente`, `id_cliente_sin_cuenta`, and `nombre_cliente` after `fn_texto_limpio`, compared with `Latin1_General_BIN2`, nulls equal); the same set of (`id_medicamento`, `cantidad`) pairs (`EXCEPT` empty both ways); and the same verification: both absent, or the same `origen_receta`, the same prescription (the stored `id_receta`'s folio equals `@folio_receta`, or both null), and the same three antibiotic fields, nulls equal.

`dbo.usp_cobrar_venta` (granted): the same parameters with `@identificador_cajero varchar(20)` in place of `@id_cuenta_cajero` and without `@fecha_referencia`; it calls `usp_resolver_cajero` (51009/51037) and then the internal procedure with `@fecha_referencia = NULL`.

**Lock order (whole module):** L1 the token applock → the token lookup → L2 the `medicamento` rows in ascending id with `UPDLOCK, HOLDLOCK` (5 s lock timeout) → clock → validation → writes. There is no per-medication applock and no `agenda_citas` lock. An administrator entry or adjustment (`usp_aplicar_movimiento_inventario`, `011`) takes the same row lock on one medication, so it serializes with a sale of that medication and cannot form a cycle; two sales with different tokens meet only at L2 in the same order; two requests with the same token serialize at L1.

**1i. Permissions:** `GRANT EXECUTE` on `usp_buscar_receta_caja` and `usp_cobrar_venta`, and `GRANT SELECT` on `vw_existencias_caja`, `vw_busqueda_paciente_caja`, `vw_recibos_caja`, and `vw_lineas_recibo_caja`, to `rol_portal_paciente`; nothing on `fn_cuenta_cajero`, `usp_resolver_cajero`, `usp_cobrar_venta_con_referencia`, or `vw_conciliacion_inventario`. `DENY UPDATE, DELETE` on `venta`, `linea_venta`, `movimiento_inventario`, and `verificacion_receta_venta` to `rol_portal_paciente` (belt and braces, as `006`).

**Error numbers** (checked against `espanol/DB/glosario.md` and every `THROW` in `001`–`011`: 51028–51039, 50004, 50005, and 50006 are unused; 51007, 51009, and 51010 are reused with their registered meaning):

| Number | ErrorCode (HTTP) | Meaning |
| --- | --- | --- |
| 51030 | `INSUFFICIENT_STOCK` (409) | A line asks for more than the current stock |
| 51031 | `PRESCRIPTION_VERIFICATION_INVALID` (422) | Verification missing, unconfirmed, incomplete for an antibiotic, sent for a sale without an antibiotic, or malformed |
| 51032 | `PRESCRIPTION_NOT_FOUND` (404) | The hospital prescription folio does not exist or is not issued |
| 51033 | `MEDICATION_UNAVAILABLE` (422) | The medication does not exist or is inactive |
| 51034 | `COLLECTION_TOKEN_CONFLICT` (409) | The collection token was used for a different sale |
| 51035 | `SALE_NOT_FOUND` (404) | Sale not found; no procedure of `012` throws it: the receipt route answers it when `vw_recibos_caja` has no row, and SPEC-016 will throw it |
| 51036 | reserved | Reserved for the void request of SPEC-016; not used in `012` |
| 51037 | `CASHIER_ACTOR_UNAVAILABLE` (500) | The configured demo cashier is missing, inactive, or of another role (D-87); server error |
| 51038 | `BUYER_NOT_FOUND` (404) | The patient or walk-in customer does not exist |
| 51039 | `IMMUTABLE_RECORD` (409) | Update or delete of a movement, line, verification, or finalized sale |

Internal numbers that never reach the application: 50004 (`012` stops because an existing folio does not match the format), 50005 (`012` stops because a sale's verified lines conflict), 50006 (the folio sequence passed 999999).

### Step 1 (this PR): documents and generated files

- `docs/07-data-model.md` and `espanol/docs/07-data-model.md`: new `### sale_prescription_verification` dictionary entry with the eight columns of 1a (English names, types, nulls, the constraints above, and the cross-table rules); `sale` gains `collection_token` (`varchar(40)`, yes, `UQ uq_sale_collection_token filtered where not null`) and the folio-format CK in `receipt_folio`; `sale_line` loses its eight verification columns and its description no longer mentions the verification; `stock_movement.created_by_kind` and `created_by_account_id` describe `account` with the cashier for sale decrements; the entity inventory gains the new table (50 tables) and the `sale_line` row changes; the normalization notes and section 6 stop saying the evidence lives on `sale_line`; the version line records the change (v0.14). Then `python3 scripts/er_relationships.py` (after adding `sale_prescription_verification` to Panel 5, `er-logical-orders-sales`, in `scripts/er_relationships.py`: the panel loses relationships 8 and 9 and gains three), `python3 scripts/data_dictionary_xlsx.py` and its `--check` for both languages, and `python3 scripts/exports_manifest.py`.
- `espanol/DB/mapa-nombres.csv`: remove the eight `sale_line` verification rows; add `sale,collection_token,venta,token_cobro` and the eight rows of `sale_prescription_verification` → `verificacion_receta_venta` (485 rows, 50 tables).
- `espanol/DB/glosario.md`: header counts (dictionary 50 tables and 483 columns; 485 map rows), the table list, the objects of 1e–1h, the error rows above, and 50004–50006 among the internal numbers. `ajustes-lienzo.csv` does not change.
- `espanol/DB/hospital_completo.sql`: regenerated with `python3 scripts/db_build_script.py` (its `--check` passes).
- This spec and its mirror: record what was run in "Verification and result".

### Step 1 (this PR): tests

`espanol/DB/pruebas/prueba_ventas_caja.sql`: the guard of the other tests (no `USE`; refuse `Hospital`, `Hospital_tarea4`, `HospRevLleg`, and the system databases with `DB_NAME() COLLATE Latin1_General_CI_AS`, then `SET NOEXEC ON`); the application user is found as the member of `rol_portal_paciente` and the run fails if there is none; a per-run prefix `PruebaCaja<run>` for the medications it creates (fractions III, IV antibiotic, V, VI), each with an `entry` movement through `usp_aplicar_movimiento_inventario`, plus a per-run patient with an account, an inactive patient, and a walk-in customer; the seed cashiers `CAJ-00001` (active) and `CAJ-00003` (inactive) and an administrator identifier for 51037; an issued fixture prescription. Cases: CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-09, CA-10, CA-11, CA-13 (as the application user: `UPDATE`/`DELETE` refused, internal procedure and reconciliation view refused, wrappers and views allowed), CA-14, CA-16, CA-17 (on the fixture sales, identified by `token_cobro` null, because the test adds its own verification rows: five rows, the antibiotic trio only on the Amoxicilina sale, the eight columns absent; rerunning the guarded blocks of `012` changes no count), CA-18, CA-19 (as `dbo`, each statement in its own `TRY`), CA-20, CA-21, the 51037/51032/51033/51038 rejections, and `@@LOCK_TIMEOUT` unchanged in the caller's session after a call (the application pools connections); each rejection also asserts that no `venta`, line, verification, or movement was written and stock is unchanged.

`espanol/DB/pruebas/prueba_concurrencia_caja.sh`: the guard of `prueba_concurrencia_cancelacion.sh` (lowercase name check, characters `[A-Za-z0-9_]`, SQL-side `DB_NAME()` check before any write), three rounds with a new run number each, and a third lock-holder session with timestamp evidence (the two sessions under test must start while the holder holds the lock and before it releases it, or the round fails as "did not test concurrency"). Scenarios: (1) last unit: stock 1, the holder takes the `medicamento` row with `UPDLOCK, HOLDLOCK` for 1.5 s, two sales of 1 unit with different tokens → one success, one 51030, stock 0, one sale; (2) crossed orders: stock 10 each of X and Y, A sells `[X, Y]` and B `[Y, X]` while the holder holds X → both succeed, no 1205, stock 8 and 8, each receipt keeps its JSON line order; (3) same token: the holder takes the applock `venta_token_<token>` for 1.5 s, two identical requests → one sale, the other `alreadyCollected = 1`, stock deducted once; (4) sale versus adjustment: stock 5, the holder holds the row, A sells 5 and B calls `usp_registrar_ajuste_inventario` with −5 as `ADM-00001` → exactly one succeeds, the other fails with 51030 or 51048, stock 0, never negative, reconciliation difference 0.

### Step 2 (later commit of this module): API, routes, and screens

- Endpoints under the staff prefix shared with the other staff routes, all behind `requireHospitalNetwork` and the cashier role, running as the demo cashier (D-87): prescription lookup by folio, patient search, medication list, create sale (generates no token itself; the browser sends one per collection attempt), receipt list and detail.
- `app/server/errors.ts`: the ErrorCodes of the table above.
- Interface: UI-K01, UI-K03, UI-K04 (list and detail only), UI-K06, with the states "receta no encontrada", "existencias insuficientes", "venta sin artículos", "venta ya cobrada", and "fuera de la red del hospital".
- Tests: CA-12, CA-15, and the API side of CA-16.

## Verification and result

Not executed. This spec is a draft; nothing described here is built or tested. When built, record the cases run against a test copy of the database, the concurrency evidence for CA-08 and CA-22, the migration result for CA-17, and the reconciliation result for CA-14.

Open questions for the owner:

- P-08 (what remains open after CAJ-06 and CAJ-07): whether fractions I–III are sold at all, retention of the prescription and of verification records, prescriber data, validity windows by fraction, whether the buyer must be the prescription's patient, and matching the prescription's names to the sale; none is enforced.
- P-02: who registers stock entries, adjustments, and initial stock in production.
- P-07: the money and stock effect of an approved void (SPEC-016).
- P-31: whether the guardian is recorded at a minor's medication sale.
- Plan row C-30: keep `incidencia_venta` with fixtures only or drop it.
- CAJ-01, CAJ-02, CAJ-03, CAJ-05, and C-27: the service collection readings that partly reverse D-83 (parked, phase 9).
- Cashier-saved drafts are not built; the draft state stays for the fixtures only.
- The route prefix shared with the other staff modules.
