// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The public «Pagar con línea de captura» page (041_reembolso_caso_pago_publico_alergias.sql; D-139, D-124): no session and no network check, for the
// appointment that reception booked for a patient without an account. The folio and the payment reference go together; a mismatch, or a patient with an
// account (who pays from the portal), gives the same 404. The answer never carries personal or clinical data (D-04). PROVISIONAL: the failed lookups of
// one address count in the own-change limiter (5 in 15 minutes by default), so the pair cannot be guessed by trying; a found pair does not count xd
import { Router } from 'express';
import type { Request } from 'express';
import type { PublicCaptureLine, PublicPaymentResponse } from '../../shared/contract.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_PUBLIC_LINE_PAY, PROC_PUBLIC_LINE_READ } from '../dbNames.js';
import { AppError } from '../errors.js';
import { clientAddress } from '../network.js';
import { assertOwnChangeAllowed, recordOwnChangeAttempt, releaseOwnChangeAttempt } from '../ownChangeLimiter.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding } from './catalog.js';

export const publicPaymentRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;
const REFERENCE = /^\d{20}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

type Row = Record<string, unknown>;
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : v instanceof Date ? toOffsetIso(v) : String(v));

function pair(folio: unknown, reference: unknown): { folio: string; reference: string } {
  const f = typeof folio === 'string' ? folio.trim().toUpperCase() : '';
  const r = typeof reference === 'string' ? reference.replace(/\s/g, '') : '';
  if (!FOLIO.test(f) || !REFERENCE.test(r)) throw new AppError('VALIDATION_ERROR');
  return { folio: f, reference: r };
}

// Counts the attempt before the first await; only a pair that matches nothing stays counted xd
async function limited<T>(req: Request, run: () => Promise<T>): Promise<T> {
  const key = `public-line:${clientAddress(req) ?? 'unknown'}`; // the address behind a trusted proxy, as the network check reads it xd
  assertOwnChangeAllowed(key);
  const at = recordOwnChangeAttempt(key);
  try {
    const result = await run();
    releaseOwnChangeAttempt(key, at);
    return result;
  } catch (e) {
    const notFound = (e as { number?: number } | null)?.number === 51284 || (e instanceof AppError && e.code === 'PUBLIC_LINE_NOT_FOUND');
    if (!notFound) releaseOwnChangeAttempt(key, at);
    throw e;
  }
}

// GET /api/public/capture-line?folio=CIT-2026-000073&reference=04826120330100000073 xd
publicPaymentRouter.get('/public/capture-line', async (req, res) => {
  const p = pair(req.query.folio, req.query.reference);
  const rows = await limited(req, async () => {
    if (config.useMocks) throw new AppError('PUBLIC_LINE_NOT_FOUND'); // the mock data have no accountless appointment xd
    const [set] = await execProc<Row>(PROC_PUBLIC_LINE_READ, {
      folio: { type: sql.VarChar(20), value: p.folio },
      referencia: { type: sql.Char(20), value: p.reference },
    }, { retryDeadlock: true });
    return set ?? [];
  });
  const r = rows[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: PublicCaptureLine = {
    folio: String(r.folio), appointmentStatus: String(r.appointmentStatus), paymentState: r.paymentState as PublicCaptureLine['paymentState'],
    paymentDeadline: isoOrNull(r.paymentDeadline), amount: Number(r.amount), currency: 'MXN', paidAt: isoOrNull(r.paidAt),
  };
  res.json(body);
});

// POST /api/public/capture-line/payment, header Idempotency-Key, body { folio, reference }: the simulated payment (D-38); 200 for every business outcome xd
publicPaymentRouter.post('/public/capture-line/payment', async (req, res) => {
  const key = req.header('Idempotency-Key');
  if (typeof key !== 'string' || !UUID.test(key)) throw new AppError('VALIDATION_ERROR');
  const b = (typeof req.body === 'object' && req.body !== null && !Array.isArray(req.body) ? req.body : {}) as Record<string, unknown>;
  const p = pair(b.folio, b.reference);
  const rows = await limited(req, async () => {
    if (config.useMocks) throw new AppError('PUBLIC_LINE_NOT_FOUND');
    const [set] = await execProc<Row>(PROC_PUBLIC_LINE_PAY, {
      folio: { type: sql.VarChar(20), value: p.folio },
      referencia: { type: sql.Char(20), value: p.reference },
      clave_idempotencia: { type: sql.UniqueIdentifier, value: key.toLowerCase() },
    });
    return set ?? [];
  });
  const r = rows[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: PublicPaymentResponse = {
    folio: String(r.folio), outcome: r.outcome as PublicPaymentResponse['outcome'], appointmentStatus: String(r.appointmentStatus),
    paymentState: r.paymentState as PublicPaymentResponse['paymentState'], amount: Number(r.amount), paidAt: isoOrNull(r.paidAt),
    transactionId: r.transactionId === null || r.transactionId === undefined ? null : String(r.transactionId),
    refundAmount: r.refundAmount === null || r.refundAmount === undefined ? null : Number(r.refundAmount), replayed: Boolean(r.replayed),
  };
  res.json(body);
});

publicPaymentRouter.use(onBadPathEncoding);
