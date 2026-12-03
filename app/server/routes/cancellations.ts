// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { Router } from 'express';
import type { CancelAppointmentResponse, CancellationPreview, RecentCancellationItem, RefundItem } from '../../shared/contract.js';
import { config } from '../config.js';
import { execProc, getPool, sql } from '../db.js';
import { PARAMS, PROC_CANCEL_APPOINTMENT, PROC_CANCEL_APPOINTMENT_RECEPTION, PROC_CANCELLATION_PREVIEW, PROC_RUN_SWEEPS, VIEW_PATIENT_REFUNDS, VIEW_RECENT_CANCELLATIONS } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { requireStaffRole } from '../network.js';
import { toOffsetIso } from '../time.js';
import { isId, onBadPathEncoding, parseIdText } from './catalog.js';

// Patient routes (no network check, like booking); demo: patientId comes from the selector until login, SPEC-009 xd
export const cancellationsRouter = Router();
// Staff routes, mounted under /api/staff behind requireHospitalNetwork (D-03/D-09/D-41) xd
export const staffCancellationsRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;

function parseFolio(value: unknown): string {
  if (typeof value !== 'string' || !FOLIO.test(value)) throw new AppError('VALIDATION_ERROR');
  return value;
}

function parsePatientBody(body: unknown): number {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const { patientId } = body as Record<string, unknown>;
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
cancellationsRouter.get('/appointments/:folio/cancellation', async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const patientId = parseIdText(req.query.patientId);
  if (config.useMocks) return res.json(mocks.cancellationPreview(folio, patientId));
  const [summary, bands] = await execProc<Record<string, unknown>>(PROC_CANCELLATION_PREVIEW, {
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
cancellationsRouter.post('/appointments/:folio/cancel', async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const patientId = parsePatientBody(req.body);
  if (config.useMocks) return res.json(mocks.cancelAppointment(folio, patientId));
  const [rows] = await execProc<CancelRow>(PROC_CANCEL_APPOINTMENT, {
    [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
  });
  res.json(toCancelResponse(rows?.[0]));
});

// GET /api/patients/1/refunds: the patient's refunds, newest first xd
cancellationsRouter.get('/patients/:id/refunds', async (req, res) => {
  const patientId = parseIdText(req.params.id);
  if (config.useMocks) return res.json(mocks.listRefunds(patientId));
  // D-89: the sweeps also run when the data are read, so a refund past its delay shows as completed even if the timer has not ticked xd
  try {
    await execProc(PROC_RUN_SWEEPS, { [PARAMS.refundDelayMinutes]: { type: sql.Int, value: config.refundSimulatedDelayMinutes } });
  } catch (e) {
    // A busy agenda or a failed sweep must not hide the list; the next read or timer tick retries (the scheduler logs persistent failures) xd
    if (typeof (e as { number?: unknown }).number !== 'number') throw e;
  }
  const result = await (await getPool())
    .request()
    .input(PARAMS.patientId, sql.Int, patientId)
    .query(
      `SELECT refundId, folio, specialty, doctor, paidAmount, [percent], amount, origin, state, requestedAt, executedAt FROM ${VIEW_PATIENT_REFUNDS} WHERE id_paciente = @${PARAMS.patientId} ORDER BY requestedAt DESC, refundId DESC`,
    );
  const items: RefundItem[] = result.recordset.map((r) => ({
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
  res.json(items);
});
cancellationsRouter.use(onBadPathEncoding);

// POST /api/staff/appointments/CIT-2026-000110/cancel: reception cancels on the patient's behalf (provisional actor, D-87) xd
staffCancellationsRouter.post('/appointments/:folio/cancel', requireStaffRole('receptionist'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  if (config.useMocks) return res.json(mocks.staffCancel(folio));
  const [rows] = await execProc<CancelRow>(PROC_CANCEL_APPOINTMENT_RECEPTION, {
    [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
    [PARAMS.receptionId]: { type: sql.VarChar(20), value: config.demoActors.receptionist },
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
