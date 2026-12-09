// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Public payment page of a pending appointment (041; D-139, D-04, D-38, D-138): no session, no hospital-network check (it is a patient-side page like the patient portal; it is
// mounted under /api/public, outside /api/staff). The person gives the appointment folio AND the 20-digit payment reference together; the answer is only the amount, the deadline and
// the state, never a name, doctor, specialty or time. Every failed pair (unknown folio, wrong reference, bad format, a free appointment) is the same 404 PUBLIC_PAYMENT_NOT_FOUND, with the
// same body, so an answer never says which half of the pair was wrong. It does NOT make the pair unguessable: folios and payment references are sequential today (005_procedimientos.sql), so
// whoever knows one pair can try its neighbours; the attempt limits (publicLimiter.ts) are PROVISIONAL and only the per-address one slows that guessing down (the per-folio failure counter never blocks a correct pair), until the owner decides whether the references
// become random (open question B7/8; generation is not changed here). Both routes are POST so the folio and the reference never travel in a URL; the answers are never cached; the server
// never logs them. A staff cookie used from outside the hospital counts as anonymous here (D-134). xd
import { Router } from 'express';
import type { PublicPaymentPayRequest, PublicPaymentResult, PublicPaymentStatus } from '../../shared/contract.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_PUBLIC_PAYMENT_LOOKUP, PROC_PUBLIC_PAYMENT_PAY } from '../dbNames.js';
import { AppError, toApiError } from '../errors.js';
import * as mocks from '../mocks.js';
import { clientAddress } from '../network.js';
import { addressBucket } from '../registrationLimiter.js';
import { countAddress, countFolioFailure } from '../publicLimiter.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding } from './catalog.js';

export const publicPaymentRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;
const REFERENCE = /^\d{20}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

const STATUS_OF_PAYMENT_STATE: Record<string, PublicPaymentStatus['status']> = { issued: 'pending', paid: 'paid', expired: 'expired', canceled: 'canceled' };

interface Pair {
  folio: string;
  reference: string;
  simulate: 'declined' | null;
}

// The body must be an object with a folio and a reference that are text; their FORMAT is checked later and answers the same 404 as a pair that does not exist xd
function parseBody(body: unknown): Pair {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const b = body as Record<keyof PublicPaymentPayRequest, unknown>;
  if (typeof b.folio !== 'string' || typeof b.reference !== 'string') throw new AppError('VALIDATION_ERROR');
  if (b.simulate !== undefined && b.simulate !== 'declined') throw new AppError('VALIDATION_ERROR');
  return { folio: b.folio, reference: b.reference, simulate: b.simulate ?? null };
}

const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : v instanceof Date ? toOffsetIso(v) : String(v));

async function lookup(folio: string, reference: string): Promise<PublicPaymentStatus> {
  if (config.useMocks) return mocks.publicLookup(folio, reference);
  const [rows] = await execProc<Record<string, unknown>>(
    PROC_PUBLIC_PAYMENT_LOOKUP,
    { folio: { type: sql.VarChar(20), value: folio }, codigo_referencia: { type: sql.Char(20), value: reference } },
    { retryDeadlock: true },
  );
  const r = rows?.[0];
  if (!r) throw new AppError('PUBLIC_PAYMENT_NOT_FOUND');
  return { amount: Number(r.amount), currency: 'MXN', paymentDeadline: String(isoOrNull(r.paymentDeadline)), status: r.status as PublicPaymentStatus['status'] };
}

async function pay(folio: string, reference: string, key: string): Promise<PublicPaymentResult> {
  if (config.useMocks) return mocks.publicPay(folio, reference, key);
  // A plain EXEC in the procedure: its own rollback would otherwise hide the real error number. Nothing but these four values leaves the server (D-139) xd
  const [rows] = await execProc<Record<string, unknown>>(PROC_PUBLIC_PAYMENT_PAY, {
    folio: { type: sql.VarChar(20), value: folio },
    codigo_referencia: { type: sql.Char(20), value: reference },
    clave_idempotencia: { type: sql.UniqueIdentifier, value: key },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  return {
    outcome: r.outcome as PublicPaymentResult['outcome'],
    status: STATUS_OF_PAYMENT_STATE[String(r.paymentState)] ?? 'pending',
    amount: Number(r.amount),
    currency: 'MXN',
    paidAt: isoOrNull(r.paidAt),
  };
}

// Runs the lookup or the payment. A failed pair counts against the folio (when the folio has a valid format, the only one that can exist); at the folio's maximum the answer is
// RATE_LIMITED instead of the 404. The pair is always checked first, so a correct pair never meets the folio counter xd
async function guarded<T>(p: Pair, now: number, run: () => Promise<T>): Promise<T> {
  const formatOk = FOLIO.test(p.folio) && REFERENCE.test(p.reference);
  try {
    if (!formatOk) throw new AppError('PUBLIC_PAYMENT_NOT_FOUND');
    return await run();
  } catch (e) {
    if (toApiError(e).body.code !== 'PUBLIC_PAYMENT_NOT_FOUND') throw e;
    if (FOLIO.test(p.folio)) countFolioFailure(p.folio, now);
    throw new AppError('PUBLIC_PAYMENT_NOT_FOUND'); // one body for every miss, whatever the database said xd
  }
}

// POST /api/public/appointment-payment/lookup body { folio, reference }: amount, deadline and state of the pending payment xd
publicPaymentRouter.post('/appointment-payment/lookup', async (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  const now = Date.now();
  countAddress(addressBucket(clientAddress(req) ?? 'unknown'), now);
  const p = parseBody(req.body);
  res.json(await guarded(p, now, () => lookup(p.folio, p.reference)));
});

// POST /api/public/appointment-payment/pay, header Idempotency-Key (a UUID), body { folio, reference, simulate? }: the simulated online payment (D-38). simulate 'declined' (D-138)
// reads the state and writes nothing. The answer has only outcome, status, amount, currency and paidAt xd
publicPaymentRouter.post('/appointment-payment/pay', async (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  const now = Date.now();
  countAddress(addressBucket(clientAddress(req) ?? 'unknown'), now);
  const p = parseBody(req.body);
  const rawKey = req.header('Idempotency-Key');
  if (typeof rawKey !== 'string' || !UUID.test(rawKey)) throw new AppError('VALIDATION_ERROR'); // a repeated header arrives joined by a comma and fails the pattern xd
  const key = rawKey.toLowerCase();
  if (p.simulate === 'declined') {
    const s = await guarded(p, now, () => lookup(p.folio, p.reference));
    const declined: PublicPaymentResult = { outcome: 'declined', status: s.status, amount: s.amount, currency: 'MXN', paidAt: null };
    return res.json(declined);
  }
  res.json(await guarded(p, now, () => pay(p.folio, p.reference, key)));
});

publicPaymentRouter.use(onBadPathEncoding);
