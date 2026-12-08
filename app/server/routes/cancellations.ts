// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { Router } from 'express';
import type { CancelAppointmentResponse, CancellationPreview, RecentCancellationItem, RefundItem } from '../../shared/contract.js';
import { config } from '../config.js';
import { assertCanActForPatient, requirePatient, requireStaffRole, resolvePatientSubject } from '../auth.js';
import { execProc, sql } from '../db.js';
import { PARAMS, PROC_CANCEL_APPOINTMENT, PROC_CANCEL_APPOINTMENT_RECEPTION, PROC_CANCELLATION_PREVIEW, PROC_LIST_PATIENT_REFUNDS, VIEW_RECENT_CANCELLATIONS } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { requestSweep } from '../scheduler.js';
import { getPool } from '../db.js';
import { toOffsetIso } from '../time.js';
import { isId, onBadPathEncoding, parseIdText } from './catalog.js';

// Patient routes (no network check, like booking): session and role patient, and the patient is one of the session's (SPEC-009/CA-08) xd
export const cancellationsRouter = Router();
// Staff routes, mounted under /api/staff behind requireHospitalNetwork (D-03/D-09/D-41) xd
export const staffCancellationsRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;

function parseFolio(value: unknown): string {
  if (typeof value !== 'string' || !FOLIO.test(value)) throw new AppError('VALIDATION_ERROR');
  return value;
}

// The body may carry a patientId only as a selector among the patients of the session; without it the session's own patient is used xd
function parsePatientBody(body: unknown): number | undefined {
  if (body === undefined || body === null) return undefined;
  if (typeof body !== 'object' || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const { patientId } = body as Record<string, unknown>;
  if (patientId === undefined) return undefined;
  if (!isId(patientId)) throw new AppError('VALIDATION_ERROR');
  return patientId;
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const money = (v: unknown) => Number(v);

interface CancelRow {
  folio: string;
  status: string;
  refundPercent: number;
  refundAmount: number;
  refundState: 'processing' | null;
}

function toCancelResponse(row: CancelRow | undefined): CancelAppointmentResponse {
  if (!row) throw new AppError('INTERNAL_ERROR');
  return { folio: row.folio, status: row.status, refundPercent: money(row.refundPercent), refundAmount: money(row.refundAmount), refundState: row.refundState ?? null };
}

// GET /api/appointments/CIT-2026-000110/cancellation?patientId=1: refund bands and estimate (RN-07; PAC-40: no reason asked) xd
cancellationsRouter.get('/appointments/:folio/cancellation', requirePatient, async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const patientId = resolvePatientSubject(req, req.query.patientId === undefined ? undefined : parseIdText(req.query.patientId));
  if (config.useMocks) return res.json(mocks.cancellationPreview(folio, patientId));
  const [summary, bands] = await execProc<Record<string, unknown>>(PROC_CANCELLATION_PREVIEW, {
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId }, // the session's account, checked against the patient in SQL (015) xd
    [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
  });
  const s = summary?.[0];
  if (!s) throw new AppError('INTERNAL_ERROR');
  const body: CancellationPreview = {
    folio: String(s.folio),
    status: String(s.status),
    cancelable: Boolean(s.cancelable),
    reason: s.reason === null || s.reason === undefined ? null : String(s.reason),
    startAt: iso(s.startAt),
    paidAmount: money(s.paidAmount),
    refundable: Boolean(s.refundable),
    currentPercent: s.currentPercent === null ? 0 : money(s.currentPercent),
    estimatedRefund: s.estimatedRefund === null ? 0 : money(s.estimatedRefund),
    bands: (bands ?? []).map((b) => ({ percent: money(b.percent), fromAt: b.fromAt === null ? null : iso(b.fromAt), toAt: iso(b.toAt), isCurrent: Boolean(b.isCurrent) })),
  };
  res.json(body);
});

// POST /api/appointments/CIT-2026-000110/cancel body { patientId }: cancels and creates the refund in 'processing' (PAC-15) xd
cancellationsRouter.post('/appointments/:folio/cancel', requirePatient, async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const patientId = resolvePatientSubject(req, parsePatientBody(req.body));
  if (config.useMocks) {
    assertCanActForPatient(req.actor!, patientId, 'CANCEL_ACCOUNT_UNAUTHORIZED'); // same rule as the database wrapper (015) xd
    return res.json(mocks.cancelAppointment(folio, patientId));
  }
  const [rows] = await execProc<CancelRow>(PROC_CANCEL_APPOINTMENT, {
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId }, // the session's account, checked against the patient in SQL (015) xd
    [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
  });
  res.json(toCancelResponse(rows?.[0]));
});

// GET /api/patients/1/refunds: the patient's refunds, newest first xd
cancellationsRouter.get('/patients/:id/refunds', requirePatient, async (req, res) => {
  const patientId = resolvePatientSubject(req, parseIdText(req.params.id));
  if (config.useMocks) return res.json(mocks.listRefunds(patientId));
  // D-89: a refund past its delay shows as completed when it is read. The procedure computes that effective state without writing and without waiting for
  // the agenda lock (038), so a busy agenda cannot hold the read; the sweep that really completes it is requested after the answer, never awaited xd
  await respondWithRefunds(execProc, requestSweep, req.actor!.accountId, patientId, (items) => res.json(items));
});

// The refund read with its collaborators passed in (a test seam like the one of scheduler.ts, unchanged in production): it calls only the list procedure,
// never PROC_RUN_SWEEPS, and asks for the sweep only after the answer was sent, without awaiting it xd
export async function respondWithRefunds(
  exec: typeof execProc,
  askForSweep: () => void,
  accountId: number,
  patientId: number,
  send: (items: RefundItem[]) => void,
): Promise<void> {
  const [refundRows] = await exec<Record<string, any>>(PROC_LIST_PATIENT_REFUNDS, {
    [PARAMS.actorAccountId]: { type: sql.Int, value: accountId },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
    [PARAMS.refundDelayMinutesList]: { type: sql.Int, value: config.refundSimulatedDelayMinutes },
  });
  const items: RefundItem[] = (refundRows ?? []).map((r) => ({
    refundId: Number(r.refundId),
    folio: r.folio,
    specialty: r.specialty,
    doctor: r.doctor,
    paidAmount: money(r.paidAmount),
    percent: money(r.percent),
    amount: money(r.amount),
    origin: r.origin,
    state: r.state,
    requestedAt: iso(r.requestedAt),
    executedAt: r.executedAt === null ? null : iso(r.executedAt),
  }));
  send(items);
  askForSweep();
}
cancellationsRouter.use(onBadPathEncoding);

// POST /api/staff/appointments/CIT-2026-000110/cancel: reception cancels on the patient's behalf; the actor is the signed-in receptionist xd
staffCancellationsRouter.post('/appointments/:folio/cancel', requireStaffRole('receptionist'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  if (config.useMocks) return res.json(mocks.staffCancel(folio));
  const [rows] = await execProc<CancelRow>(PROC_CANCEL_APPOINTMENT_RECEPTION, {
    [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
    [PARAMS.receptionId]: { type: sql.VarChar(20), value: req.actor!.identifier },
  });
  res.json(toCancelResponse(rows?.[0]));
});

// GET /api/staff/cancellations/recent: cancellations of the last 30 days, no clinical data xd
staffCancellationsRouter.get('/cancellations/recent', requireStaffRole('receptionist'), async (_req, res) => {
  if (config.useMocks) return res.json(mocks.recentCancellations());
  const result = await (await getPool())
    .request()
    .query(`SELECT folio, status, patient, doctor, startAt, canceledAt, canceledBy, refundAmount FROM ${VIEW_RECENT_CANCELLATIONS} ORDER BY canceledAt DESC`);
  const items: RecentCancellationItem[] = result.recordset.map((r) => ({
    folio: r.folio,
    status: String(r.status),
    patient: r.patient,
    doctor: r.doctor,
    startAt: iso(r.startAt),
    canceledAt: iso(r.canceledAt),
    canceledBy: r.canceledBy === null ? '' : String(r.canceledBy),
    refundAmount: money(r.refundAmount),
  }));
  res.json(items);
});
staffCancellationsRouter.use(onBadPathEncoding);
