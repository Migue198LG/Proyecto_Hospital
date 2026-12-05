# SPEC-017 — Administrator catalogs

Status: **draft**. Owner: to be assigned. Date: 2026-12-01. Module M8 of `plans/2026-12-01-post-entrega-plan.md`; nothing here is implemented, tested, or confirmed by the team, and every item marked "gated" waits for the owner's answer on P-02 before it is built.

## Need and scope

The administrator keeps the catalogs that booking and sales read: specialties and their consultation price, the service catalog with the custom service, the pharmacy (medications, stock entries and adjustments), the read-only occupation of the consultation rooms, and the review of schedule blocks. The observable results are catalogs changed only through server procedures, each change rejected or accepted with a clear reason and recorded, and bookings and sales that keep the price they were made with.

In scope: specialties (D-62), services and the `Servicio personalizado` (D-39; RN-37/RN-38), medications and their stock movements (RN-60/RN-61), rooms (read-only occupation) and schedule review (UI-A03), and a catalog change log (ADM-28, proposal). Out of scope: doctor absences (ADM-10) are SPEC-011, the review queue and sale voids (SPEC-016), audit-log and records reading (SPEC-018), receptionist accounts (SPEC-004), schedule-block creation and change by reception (SPEC-011), the in-hospital service purchase (phase 9; SPEC-007) and the flag "Requiere fecha y hora" (gated, see Open questions), and any rendered diagram or mockup.

## References

- Requirements: RF-04, RF-13, RF-14, RF-23; RNF-03, RNF-04, RNF-08.
- Rules: RN-13, RN-17, RN-18, RN-19, RN-21, RN-37, RN-38, RN-60, RN-61.
- Decisions: D-32, D-35, D-39, D-41, D-51, D-62, D-73, D-83, D-85, D-86. Open questions: P-02, P-03, P-07, P-08, P-12.
- Screens: UI-A03, UI-A04, UI-A05, UI-A07 (canvas Administración, boards A03 to A07, D-86).
- Alignment items of `plans/2026-11-30-artifact-alignment.md`: ADM-05, ADM-09, ADM-11, ADM-13, ADM-28, C-29. Canvas readings, not decisions.
- Existing objects: `espanol/DB/001_tablas.sql` (`especialidad`, `consultorio`, `servicio`, `especialidad_servicio`, `medicamento`, `movimiento_inventario`, `bloque_horario`, `indisponibilidad_doctor`), `006_permisos.sql`, `app/server/routes/staff.ts` and `network.ts`.

## Actors, permissions, and data

- **Administrator (hospital network, on site; RN-21, D-41):** the only actor of the operations below. It reads all hospital data and changes only the catalogs named here; it has no clinical write access and never acts on a consultation in progress (D-35; RN-58).
- **Reception:** creates and changes schedule blocks (SPEC-011); room maintenance is unowned: open under P-02 (ADM-09 shows rooms read-only); it never edits these catalogs. **Cashier and doctor:** read catalogs only. **Patient:** reads the active catalogs through booking.
- **Inputs:** specialty name, three-letter institutional code (creation only), consultation price; service name, description, price, scope (`general` or `specialty`), specialty links, activation, online availability; medication name and concentration, sale unit, price, LGS art. 226 fraction, antibiotic mark; entry quantity; adjustment direction, quantity, and mandatory reason.
- **Outputs:** the updated catalog row, the stock movement, and the change-log entry; rejections name the rule broken with a generic, non-technical message (RNF-11).
- **Not exposed:** clinical content, other staff's credentials, and any network detail. Prices and unit labels are shown exactly as stored.

## Behavior

**Specialties (D-62; RN-18; RN-19).** The administrator creates a specialty (name, code, price), edits its name and price, and deactivates and reactivates it; it is never deleted and its code never changes after creation. A price change applies to new bookings only, because each appointment keeps its frozen price. Deactivation is rejected while the specialty has active doctors, future appointments in a booked or paid state, or when it would leave fewer than ten active specialties. The canvas shows only "Cambiar costo" (ADM-09); creation, renaming, and (de)activation are decided by D-62; the canvas shows only "Cambiar costo" (ADM-09), so whether to build them for the final submission is the owner's call on the ADM-09/D-62 difference (D-86).

**Services and the custom service (RF-23; RN-38; D-39; RN-37).** The administrator creates and edits services: name, description, price, scope, specialty links, activation, and online availability. A specialty service links to the specialties of the canvas reading ADM-05, which is several, against RN-38 and D-83 that give one (owner to confirm); a general service has no link (C-29). `Servicio personalizado` exists once, keeps the fixed price of MXN 100.00, is never online-bookable, and its price control stays "por definir (P-02)". A price or flag change applies to new bookings and sales only. **Updated by D-94 and D-111 (2026-12-04):** the flag "Se paga antes de realizarse" is a settled service attribute (D-94 point 2): online bookings are always prepaid, and with the flag off a reception-registered service may be performed before it is paid, with the incident of D-105–D-107 if it stays unpaid. `Servicio personalizado` has it fixed on (D-108). The test catalog sets it off only for `Vacunación infantil`, `Examen de agudeza visual`, and `Antropometría completa` and on for every other service (D-111). The night rule itself is settled by D-94 point 1 (the cash desk sells medications only at night, and night services are online only); only whether it is kept as editable night-shift bits in the shift catalog, and the flag "Requiere fecha y hora", stay gated (Open questions).

**Pharmacy (RN-60; RN-61; ADM-13).** The administrator adds a medication with its fraction; the prescription-required mark follows from the fraction (I to IV require one, V and VI do not) and the antibiotic mark is accepted only for fraction IV. Initial-stock registration is open (P-08); until then stock is zero until an entry is recorded. Entries and adjustments are gated (P-02): who manages inventory is open. An entry adds a positive quantity; an adjustment moves stock up or down, requires a reason, and is rejected if it would leave negative stock. Stock changes exist only as movements and each updates the cached stock in the same transaction; the movement history is read-only. No price edit or deactivation action appears on the canvas.

**Rooms and schedule review (UI-A03; D-73; RN-13).** Rooms and their occupation by shift are shown read-only. Reading a doctor's schedule shows each block with room and validity. "Quitar bloque" (ADM-11, proposal, gated) ends a block by setting its end date and keeps its history; it is rejected while an appointment in a booked or paid state, starting in the future, falls inside it. A block is never deleted. Shifts are a fixed reference (D-32).

**Catalog change log (ADM-28, proposal).** Each accepted change to specialties, services, or block endings writes one insert-only entry with the entity, field, previous and new value, actor, and time, in the same transaction; no one updates or deletes entries (RN-17; RNF-08).

## Acceptance criteria

- CA-01: Given an administrator on the hospital network, when it creates a specialty with a new name and an unused three-letter code, then the row is active, the change is logged (if ADM-28 is accepted), and booking lists it.
- CA-02: Given an existing code, when the administrator creates another specialty with it or tries to change the code, then the change is rejected and nothing is written.
- CA-03: Given a specialty with an active doctor, when the administrator deactivates it, then it is rejected; the same when it has a future booked or paid appointment.
- CA-04: Given ten active specialties, when the administrator deactivates one, then it is rejected (RN-18); with eleven it succeeds.
- CA-05: Given a booked appointment at the old price, when the administrator changes the price, then the appointment keeps the old price and a new booking uses the new one.
- CA-06: Given a request that is not from an administrator account, or from outside the hospital network, when any operation of this spec is called, then it is rejected before reading or changing data (RN-21; RNF-03/RNF-04) and no row changes, including by calling the procedure directly as the application identity.
- CA-07: Given `Servicio personalizado`, when the administrator tries to change its price, make it online-bookable, or create a second one, then it is rejected.
- CA-08: Given a service with a duplicate name, an unknown scope, a non-positive price, or a general scope with specialty links, when it is saved, then it is rejected with no partial links written.
- CA-09: Given a medication with fraction V, when it is created with the antibiotic mark, then it is rejected; with fraction IV it is accepted and requires a prescription.
- CA-10: Given stock 5, when an adjustment down of 6, or an adjustment with no reason, is submitted, then it is rejected and the stock and movements are unchanged.
- CA-11: Given two simultaneous adjustments down of 3 on stock 5, when both run, then exactly one succeeds and stock never goes below zero.
- CA-12: Given ADM-28 accepted and an accepted change, when the log is read, then one entry holds the previous and new value, actor, and time, and an update or delete of that entry fails.
- CA-13: Given a block with a future booked appointment inside it, when the administrator ends it (gated), then it is rejected and the block stays open; with none, the end date is set and the row remains.
- CA-14: Given a room already used by another doctor in the same shift, when the room occupation is read, then it shows that doctor and no second assignment; this spec never creates a room overlap (D-73).

## Technical plan and tasks

Stack of the academic version (D-85): Node.js, TypeScript, Express, and `mssql`; the application identity holds only `EXECUTE` and `SELECT` (D-51). Planned, not built:

- **Procedures (Spanish names, `espanol/DB/`, new migration after `007`):** `usp_crear_especialidad`, `usp_editar_especialidad`, `usp_cambiar_estado_especialidad`, `usp_crear_servicio`, `usp_editar_servicio`, `usp_crear_medicamento`, `usp_registrar_entrada_inventario`, `usp_registrar_ajuste_inventario`, and, gated, `usp_quitar_bloque_horario`. Each takes the actor account, re-checks that its role is administrator, uses `SET XACT_ABORT ON`, locks the medication row for stock changes, writes the change log in the same transaction, and uses numbers from the shared error registry of M0.
- **Views:** `vw_admin_especialidades`, `vw_admin_servicios`, `vw_admin_medicamentos`, `vw_admin_movimientos_inventario`, `vw_admin_consultorios_ocupacion`, `vw_admin_horarios_doctor`.
- **Schema changes (proposed):** `bitacora_cambio_catalogo` (insert-only, `DENY UPDATE, DELETE`); `bloque_horario` columns for who and when a block was ended; `medicamento` reconciled with the canvas fields (the dictionary has a separate presentation, the canvas has none: ADM-13); the service-to-specialty link relaxed only if the several-specialties reading is confirmed. Dictionary changes follow `sql-conventions` and regenerate the exports.
- **Routes:** a new `adminRouter` under the staff prefix chosen in M0 (planned `/api/admin/catalogs/*`, `/api/admin/pharmacy/*`, `/api/admin/services/*`), behind `requireHospitalNetwork` and then the administrator role check, like `routes/staff.ts`.
- **Grants (`006_permisos.sql`):** `EXECUTE` on the new procedures and `SELECT` on the views; no table permission; a separate database role is the owner's choice (plan Q-6).
- **Tasks:** (1) specialties and log; (2) services and custom-service lock; (3) pharmacy (entries and adjustments gated, P-02); (4) rooms and schedule read views; (5) gated block ending once P-02 is answered; (6) tests per rule in `espanol/DB/pruebas/`, a concurrency test for stock, and a run as the application identity. File owners follow plan section 4; shared files have one owner each.

## Verification and result

Not executed. Pending: the cases above against SQL Server as the application identity, including rejection, role and network, and concurrency cases. The fixtures of `007` differ from the canvas (rooms, services, medications) and are realigned in a separate task; do not mark any criterion verified until it runs against a real implementation.

### Open questions (owner)

- P-02 (partly open): which catalog actions the administrator holds beyond D-62 and RN-38, namely the custom-service price, rooms, blocks, and the whole pharmacy; the canvas marks several as proposals.
- P-03: how breaks and shifts align with schedules; whether "Quitar bloque" belongs to the administrator or only to reception.
- P-08: initial stock registration and whether fractions I to III are sold; the canvas catalog holds fractions IV to VI only.
- Several-specialty links of ADM-05 against RN-38/D-83 (one specialty); and the canvas flag "Requiere fecha y hora" and the representation of the night rule as editable night-shift bits (the rule itself is settled by D-94 point 1), which stay gated (the "Se paga antes de realizarse" flag, C-01, C-02, and plan Q-9 are answered by D-94 and D-111).
- ADM-28 (change log) is a canvas reading that needs the owner's acceptance.
- P-12: whether the administrator's catalog reads are logged. Whether a repeated custom-service description opens a review belongs to SPEC-016.
