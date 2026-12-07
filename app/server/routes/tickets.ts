// Owner: server/DB team (project owner). Changes through a reviewed PR.
// Patient ticket of the final-submission rubric (D-113; D-147): the total the patient already paid for services and medications. Reception and the
// administrator issue it. The administrator goes through usp_ticket_paciente; that procedure only accepts an administrator, so reception reads
// fn_ticket_paciente directly (a SELECT, allowed by D-51) until the database gives reception its own procedure. Reception sees only the ticket lines.
import { Router } from 'express';
import type { PatientTicket } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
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

ticketsRouter.get('/tickets/patients/:id', requireStaffRole('receptionist', 'administrator'), async (req, res) => {
  const id = parseIdText(req.params.id);
  const actor = req.actor;
  if (!actor?.identifier) throw new AppError('SESSION_INVALID');
  if (config.useMocks) return res.json(mockTicket(id));
  const pool = await getPool();
  const person = await pool.request().input('id', sql.Int, id).query(
    `SELECT CONCAT(p.nombre, N' ', p.apellido_paterno, CASE WHEN p.apellido_materno IS NULL THEN N'' ELSE N' ' + p.apellido_materno END) AS fullName
     FROM dbo.paciente AS p WHERE p.id_paciente = @id`,
  );
  const fullName = (person.recordset[0] as Row | undefined)?.fullName;
  if (fullName === undefined) throw new AppError('TICKET_PATIENT_NOT_FOUND');
  const rows = actor.role === 'administrator'
    ? (await pool.request().input('identificador_administrador', sql.VarChar(20), actor.identifier).input('id_paciente', sql.Int, id).execute('usp_ticket_paciente')).recordset as Row[]
    : (await pool.request().input('id', sql.Int, id).query(
      'SELECT t.kind, t.reference, t.itemName, t.quantity, t.unitPrice, t.lineTotal, t.createdAt FROM dbo.fn_ticket_paciente(@id) AS t ORDER BY t.createdAt, t.reference',
    )).recordset as Row[];
  const lines: PatientTicket['lines'] = rows.map((r) => ({
    kind: r.kind === 'service' ? 'service' : 'medication', reference: String(r.reference), itemName: String(r.itemName), quantity: Number(r.quantity),
    unitPrice: Number(r.unitPrice), lineTotal: Number(r.lineTotal), createdAt: iso(r.createdAt),
  }));
  const body: PatientTicket = { patientId: id, patientName: String(fullName), issuedAt: toOffsetIso(new Date()), lines, total: Math.round(lines.reduce((n, l) => n + l.lineTotal * 100, 0)) / 100 };
  res.json(body);
});

ticketsRouter.use(onBadPathEncoding);
