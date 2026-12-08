# Final-delivery rubric checklist

Status: draft, 2026-12-06. Maps each item of the third-term rubric (`contexto/Rúbrica_Eval_Proyecto_3P.pdf`) to the decisions that cover it and to what the final system must show. Nothing here is implemented yet; the final database, back end, and front end are built after the canvases are approved.

Update 2026-12-07: the rubric block (migration `espanol/DB/038_rubrica_3p.sql` and its server routes) is built; where each row is shown, the route, the SQL object, and the differences to mention to the instructor are in [the rubric map](../docs/rubric-3p-map.md). The front runs on the API (PR 41); only two doctor screens (prescription list with the whole history, patient log) do not use the new routes yet, so those two points are demonstrated through the API and SSMS until they are connected.

| Rubric item | Weight | What the rubric asks | Covered by | Notes |
| --- | --- | --- | --- | --- |
| Cancel an appointment | 15% | After booking, show on screen: under 24 h 0% refund, under 48 h 50%, 48 h or more 100%, nonpayment after 8 h sets "Cancelada por falta de pago", doctor unavailability sets its status with a 100% refund | RN-06; RN-07; D-75; RN-08; D-36 | The doctor case is the doctor's cancellation request approved by reception (D-132) |
| Update the appointment status | 15% | From pending payment to pending care; from pending care to No-show once the appointment day has passed | D-38; D-131; D-148 | D-148 keeps the No-show at start + 15 minutes, earlier than the rubric's "once the day has passed"; mention it to the instructor |
| Register and deactivate a doctor | 5% | Check that the doctor has no assigned appointments before deactivating; never delete the user or its history | D-126; D-116 | |
| Show only the doctor's appointments | 5% | Given the doctor's full name, show only attended and pending-care appointments | D-122 | |
| Generate a prescription | 10% | From the appointment folio, enabled only on the appointment date; prescription number, date, patient name and age, doctor name, professional license, diagnosis, medications (one row per medication), treatment, duration, observations; then set the appointment to attended | D-30; D-55; D-112; D-120 | |
| Issue the patient's total (ticket) | 10% | Issued by reception or the administrator; sum of purchased services and medications; stored procedure or function | D-113; D-144; D-147 | D-147: reception and the administrator issue it; reception sees only the ticket, never the sales module |
| Show every prescription the doctor issued | 10% | Given the doctor's full name or license: number, date, patient, doctor, diagnosis, medications, treatment, observations | D-142 | |
| Doctor's view of the patients' appointment history (log) | 10% | Given the patient id or name: log id, movement date, folio, appointment date, status, doctor, specialty, cost, patient, diagnosis; a view is valid | D-114; D-117 | |
| Two stored procedures | 5% | Repetitive processes, shown in SQL Server | D-51 | |
| Two triggers (INSERT and UPDATE) | 10% | Shown in SQL Server; may be the log triggers | D-115 | |
| Patient's appointment history | 5% | Given the patient id or full name, every appointment and its status | UI-P05 | |
