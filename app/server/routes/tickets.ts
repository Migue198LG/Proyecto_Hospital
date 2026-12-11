// Owner: server/DB team (project owner). Changes through a reviewed PR.
// Patient ticket of the final-submission rubric (D-113; D-147): the total the patient already paid for services and medications. Reception and the
// administrator issue it through usp_emitir_ticket_paciente (038_rubrica_3p.sql), which accepts both roles; the database sums the total and the app identity
// has no SELECT on patients (D-51). Reception sees only the ticket lines. xd
import { Router } from 'express';
import type { PatientTicket, ServicePurchaseTicket } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_ISSUE_PATIENT_TICKET, PROC_ISSUE_WALK_IN_TICKET, PROC_SERVICE_PURCHASE_TICKET } from '../dbNames.js';
import { AppError } from '../errors.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';
import { buyerQuery, findBuyers } from './cashier.js';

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

// GET /api/staff/tickets/customers?q=: patients (name or e-mail) and customers without an account (name or telephone), at most 20 each, so reception and the
// administrator choose whose ticket to issue instead of typing a number (D-151)
ticketsRouter.get('/tickets/customers', requireStaffRole('receptionist', 'administrator'), async (req, res) => {
  res.json(await findBuyers(buyerQuery(req)));
});

const toLines = (rows: Row[]): PatientTicket['lines'] => rows.map((r) => ({
  kind: r.kind === 'service' ? 'service' : 'medication', reference: String(r.reference), itemName: String(r.itemName), quantity: Number(r.quantity),
  unitPrice: Number(r.unitPrice), lineTotal: Number(r.lineTotal), createdAt: iso(r.createdAt),
}));

function actorOf(req: { actor?: { identifier?: string | null } }): string {
  if (!req.actor?.identifier) throw new AppError('SESSION_INVALID');
  return req.actor.identifier;
}

// GET /api/staff/tickets/walk-ins/:id: the ticket of a customer without an account (D-151): its paid services and medication sales
ticketsRouter.get('/tickets/walk-ins/:id', requireStaffRole('receptionist', 'administrator'), async (req, res) => {
  const id = parseIdText(req.params.id);
  const identifier = actorOf(req);
  if (config.useMocks) {
    if (id !== 1) throw new AppError('TICKET_CUSTOMER_NOT_FOUND');
    const body: PatientTicket = { customerKind: 'walk_in', patientId: 1, patientName: 'Cliente Demo Sin Cuenta', issuedAt: toOffsetIso(new Date()), lines: [], total: 0 };
    return res.json(body);
  }
  const sets = await execProc<Row>(PROC_ISSUE_WALK_IN_TICKET, { identificador_personal: { type: sql.VarChar(20), value: identifier }, id_cliente_sin_cuenta: { type: sql.Int, value: id } });
  const head = sets[0]?.[0];
  if (!head) throw new AppError('INTERNAL_ERROR');
  const body: PatientTicket = { customerKind: 'walk_in', patientId: Number(head.customerId), patientName: String(head.customerName), issuedAt: toOffsetIso(new Date()),
    lines: toLines(sets[1] ?? []), total: Number(head.total) };
  res.json(body);
});

const PURCHASE_FOLIO = /^SRV-\d{4}-\d{6}$/;

// GET /api/staff/tickets/purchases/:folio: the ticket of one service purchase, with what is paid and what is still due at the cashier (D-151)
ticketsRouter.get('/tickets/purchases/:folio', requireStaffRole('receptionist', 'administrator'), async (req, res) => {
  const folio = String(req.params.folio);
  if (!PURCHASE_FOLIO.test(folio)) throw new AppError('VALIDATION_ERROR');
  const identifier = actorOf(req);
  if (config.useMocks) throw new AppError('TICKET_PURCHASE_NOT_FOUND');
  const sets = await execProc<Row>(PROC_SERVICE_PURCHASE_TICKET, { identificador_personal: { type: sql.VarChar(20), value: identifier }, folio: { type: sql.VarChar(20), value: folio } });
  const head = sets[0]?.[0];
  if (!head) throw new AppError('INTERNAL_ERROR');
  const body: ServicePurchaseTicket = {
    folio: String(head.folio), registeredAt: iso(head.registeredAt), customer: String(head.customer),
    customerKind: head.customerKind === 'walk_in' ? 'walk_in' : 'patient', status: String(head.status), issuedAt: toOffsetIso(new Date()),
    lines: (sets[1] ?? []).map((r) => ({ service: String(r.service), laboratory: String(r.laboratory), startAt: iso(r.startAt), endAt: iso(r.endAt),
      quantity: Number(r.quantity), unitPrice: Number(r.unitPrice), lineTotal: Number(r.lineTotal), paid: Boolean(r.paid), receipt: r.receipt === null ? null : String(r.receipt) })),
    total: Number(head.total), paidTotal: Number(head.paidTotal), dueTotal: Number(head.dueTotal),
  };
  res.json(body);
});

ticketsRouter.get('/tickets/patients/:id', requireStaffRole('receptionist', 'administrator'), async (req, res) => {
  const id = parseIdText(req.params.id);
  const actor = req.actor;
  if (!actor?.identifier) throw new AppError('SESSION_INVALID');
  if (config.useMocks) return res.json(mockTicket(id));
  res.json(await runTicketWithProcedure(execProc, actor.identifier, id));
});

ticketsRouter.use(onBadPathEncoding);
