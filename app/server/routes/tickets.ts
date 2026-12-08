// Owner: server/DB team (project owner). Changes through a reviewed PR.
// Patient ticket of the final-submission rubric (D-113; D-147): the total the patient already paid for services and medications. Reception and the
// administrator issue it through usp_emitir_ticket_paciente (038_rubrica_3p.sql), which accepts both roles; the database sums the total and the app identity
// has no SELECT on patients (D-51). Reception sees only the ticket lines. xd
import { Router } from 'express';
import type { PatientTicket } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_ISSUE_PATIENT_TICKET } from '../dbNames.js';
import { AppError } from '../errors.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

export const ticketsRouter = Router();

type Row = Record<string, unknown>;
const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));

// Fictional ticket for USE_MOCKS=true: patient 1 has a paid service and a medication sale; patient 2 has nothing paid yet.
const MOCK_PATIENTS = new Map([[1, 'Paciente Demo Adulto'], [2, 'Paciente Demo Menor'], [3, 'Paciente Demo Tres']]);
function mockTicket(id: number): PatientTicket {
  const name = MOCK_PATIENTS.get(id);
  if (!name) throw new AppError('TICKET_PATIENT_NOT_FOUND');
  const lines: PatientTicket['lines'] = id === 1 ? [
    { kind: 'service', reference: 'SRV-2026-000101', itemName: 'Química sanguínea', quantity: 1, unitPrice: 320, lineTotal: 320, createdAt: '2026-12-03T09:15:00-06:00' },
    { kind: 'medication', reference: 'VTA-2026-000050', itemName: 'Paracetamol', quantity: 2, unitPrice: 45.5, lineTotal: 91, createdAt: '2026-12-04T12:40:00-06:00' },
  ] : [];
  return { patientId: id, patientName: name, issuedAt: toOffsetIso(new Date()), lines, total: lines.reduce((n, l) => n + l.lineTotal, 0) };
}

// One procedure for both roles (038): it checks the account (reception or administrator, 51016) and the patient (51242) and the database sums the total.
// exec is a parameter only so a test can stand in for the database xd
export async function runTicketWithProcedure(exec: typeof execProc, identifier: string, patientId: number): Promise<PatientTicket> {
  let sets: Row[][];
  try {
    sets = await exec<Row>(PROC_ISSUE_PATIENT_TICKET, { identificador_personal: { type: sql.VarChar(20), value: identifier }, id_paciente: { type: sql.Int, value: patientId } });
  } catch (e) {
    if ((e as { number?: number } | null)?.number === 51242) throw new AppError('TICKET_PATIENT_NOT_FOUND'); // keeps the contract of the ticket view xd
    throw e;
  }
  const head = sets[0]?.[0];
  if (!head) throw new AppError('INTERNAL_ERROR');
  const lines: PatientTicket['lines'] = (sets[1] ?? []).map((r) => ({
    kind: r.kind === 'service' ? 'service' : 'medication', reference: String(r.reference), itemName: String(r.itemName), quantity: Number(r.quantity),
    unitPrice: Number(r.unitPrice), lineTotal: Number(r.lineTotal), createdAt: iso(r.createdAt),
  }));
  return { patientId: Number(head.patientId), patientName: String(head.patientName), issuedAt: toOffsetIso(new Date()), lines, total: Number(head.total) };
}

ticketsRouter.get('/tickets/patients/:id', requireStaffRole('receptionist', 'administrator'), async (req, res) => {
  const id = parseIdText(req.params.id);
  const actor = req.actor;
  if (!actor?.identifier) throw new AppError('SESSION_INVALID');
  if (config.useMocks) return res.json(mockTicket(id));
  res.json(await runTicketWithProcedure(execProc, actor.identifier, id));
});

ticketsRouter.use(onBadPathEncoding);
