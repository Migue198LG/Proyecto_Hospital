// Owner: server/DB team (project owner), proposed pending the team's agreement (PD-8 of the M3 design). Changes through a reviewed PR. xd
import { Router } from 'express';
import type { AppointmentPaymentDetail, PayAppointmentResponse } from '../../shared/contract.js';
import { requirePatient, resolvePatientSubject } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PARAMS, PROC_PAY_APPOINTMENT, PROC_PAYMENT_DETAIL } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { toOffsetIso } from '../time.js';
import { isId, onBadPathEncoding, parseIdText } from './catalog.js';

// Patient routes (no network check, like booking, D-41): session and role patient, and the patient is one of the session's (SPEC-009/CA-08).
// The paying account is always req.actor.accountId, never a value from the client (SPEC-012). The receipt PDF route is NOT here: it waits for
// the owner's choice of the PDF package (PD-7) and for the receipt scope (PD-6); no route answers 501 in the meantime. xd
export const paymentsRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function parseFolio(value: unknown): string {
  if (typeof value !== 'string' || !FOLIO.test(value)) throw new AppError('VALIDATION_ERROR');
  return value;
}

// The Idempotency-Key header is required and must be a UUID; a repeated header arrives joined by a comma and fails the pattern xd
function parseKey(value: unknown): string {
  if (typeof value !== 'string' || !UUID.test(value)) throw new AppError('VALIDATION_ERROR');
  return value.toLowerCase();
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

// simulate: 'declined' asks for the demonstration's rejected payment (D-138); any other value is invalid xd
function wantsDecline(body: unknown): boolean {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) return false;
  const { simulate } = body as Record<string, unknown>;
  if (simulate === undefined) return false;
  if (simulate !== 'declined') throw new AppError('VALIDATION_ERROR');
  return true;
}

// The payment detail of the patient's appointment, read without writing (also checks the folio and the guardian rule, 51082 and 51019) xd
async function readDetail(accountId: number, patientId: number, folio: string): Promise<AppointmentPaymentDetail> {
  if (config.useMocks) return mocks.appointmentDetail(folio, patientId);
  const [rows] = await execProc<Record<string, unknown>>(
    PROC_PAYMENT_DETAIL,
    {
      [PARAMS.actorAccountId]: { type: sql.Int, value: accountId },
      [PARAMS.patientId]: { type: sql.Int, value: patientId },
      [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
    },
    { retryDeadlock: true },
  );
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  return {
    folio: String(r.folio),
    appointmentStatus: String(r.appointmentStatus),
    paymentState: r.paymentState as AppointmentPaymentDetail['paymentState'],
    paymentReference: r.paymentReference === null || r.paymentReference === undefined ? null : String(r.paymentReference),
    paymentDeadline: isoOrNull(r.paymentDeadline),
    amount: Number(r.amount),
    currency: 'MXN',
    paidAt: isoOrNull(r.paidAt),
    receiptAvailable: Boolean(r.receiptAvailable),
    isFree: Boolean(r.isFree),
  };
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));

// POST /api/appointments/CIT-2026-000110/payment, header Idempotency-Key, body { patientId? }: the simulated online payment (D-38). Always 200 for a
// business outcome (matched, declined, duplicate, late). With body simulate: 'declined' (D-138, «Simular pago rechazado») nothing is written: the answer is
// outcome declined with the appointment as it is (status 1 while its deadline lasts), read through the detail procedure, which checks access and folio xd
paymentsRouter.post('/appointments/:folio/payment', requirePatient, async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const key = parseKey(req.header('Idempotency-Key'));
  const patientId = resolvePatientSubject(req, parsePatientBody(req.body));
  if (wantsDecline(req.body)) {
    const d = await readDetail(req.actor!.accountId, patientId, folio);
    const declined: PayAppointmentResponse = {
      folio: d.folio, outcome: 'declined', appointmentStatus: d.appointmentStatus, paymentState: d.paymentState, amount: d.amount, paidAt: d.paidAt,
      transactionId: null, refundAmount: null, refundState: null, replayed: false,
    };
    return res.json(declined);
  }
  if (config.useMocks) return res.json(mocks.payAppointment(folio, patientId, key));
  // Not a read: no retry of a deadlock; the client retries a busy agenda with the SAME key and gets the stored result xd
  const [rows] = await execProc<Record<string, unknown>>(PROC_PAY_APPOINTMENT, {
    [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId },
    [PARAMS.idempotencyKey]: { type: sql.UniqueIdentifier, value: key },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: PayAppointmentResponse = {
    folio: String(r.folio),
    outcome: r.outcome as PayAppointmentResponse['outcome'],
    appointmentStatus: String(r.appointmentStatus),
    paymentState: r.paymentState as PayAppointmentResponse['paymentState'],
    amount: Number(r.amount),
    paidAt: isoOrNull(r.paidAt),
    transactionId: r.transactionId === null || r.transactionId === undefined ? null : String(r.transactionId),
    refundAmount: r.refundAmount === null || r.refundAmount === undefined ? null : Number(r.refundAmount),
    refundState: r.refundState === 'processing' ? 'processing' : null,
    replayed: Boolean(r.replayed),
  };
  res.json(body);
});

// GET /api/appointments/CIT-2026-000110?patientId=1: payment state of one appointment of the patient (an unpaid hold past its deadline reads as
// expired without writing, D-89). Read through the procedure, which checks that the account may see the patient (guardian rule, 51082) xd
paymentsRouter.get('/appointments/:folio', requirePatient, async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const patientId = resolvePatientSubject(req, req.query.patientId === undefined ? undefined : parseIdText(req.query.patientId));
  res.json(await readDetail(req.actor!.accountId, patientId, folio));
});
paymentsRouter.use(onBadPathEncoding);
