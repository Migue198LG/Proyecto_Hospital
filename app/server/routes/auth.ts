// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Sign-in, sign-out and the current session (SPEC-009). One generic failure answer for an unknown account and a wrong password (RNF-11). xd
import { Router } from 'express';
import type { LoginRequest, SessionInfo } from '../../shared/contract.js';
import { clearSessionCookie, newToken, readCookie, requireSession, hashToken, sessionCookie } from '../auth.js';
import { config } from '../config.js';
import { AppError, toApiError } from '../errors.js';
import { identity, type Actor } from '../identity.js';
import { clientAddress, isInsideHospitalNetwork } from '../network.js';
import { DUMMY_HASH, hashPassword, needsRehash, PASSWORD_MAX_LENGTH, verifyPassword } from '../password.js';

export const authRouter = Router();

// Keyed async lock: a promise chain per normalized access value, removed when idle xd
const accessChains = new Map<string, Promise<unknown>>();
export async function withAccessLock<T>(key: string, fn: () => Promise<T>): Promise<T> {
  const previous = accessChains.get(key) ?? Promise.resolve();
  const run = previous.then(fn, fn);
  const tail = run.catch(() => undefined);
  accessChains.set(key, tail);
  try {
    return await run;
  } finally {
    if (accessChains.get(key) === tail) accessChains.delete(key);
  }
}

// Same forms as fn_tipo_acceso: an e-mail, or an institutional identifier when there is no arroba (ACC-10) xd
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const STAFF_ID = /^(DOC-[A-Z]{3}-\d{5}|ADM-\d{5}|REC-\d{5}|CAJ-\d{5})$/;

// Normalized access ("kind" tells which one) or undefined when the format is wrong; no lookup happens before this passes (CA-01) xd
export function parseAccess(value: unknown): { access: string; kind: 'email' | 'staff' } | undefined {
  if (typeof value !== 'string') return undefined;
  const v = value.trim();
  if (v.length === 0 || v.length > 254) return undefined;
  if (v.includes('@')) return EMAIL.test(v) ? { access: v.toLowerCase(), kind: 'email' } : undefined;
  const id = v.toUpperCase();
  return STAFF_ID.test(id) ? { access: id, kind: 'staff' } : undefined;
}

export function toSessionInfo(a: Actor): SessionInfo {
  return { role: a.role, displayName: a.displayName, identifier: a.identifier, patients: a.patients, mustChangePassword: a.mustChangePassword };
}

// POST /api/auth/login: format, throttle (D-103), credential, Argon2id, then state, then the session (RNF-11, CA-01 to CA-06). A staff identifier from outside the hospital network is refused before all of it (D-134) xd
authRouter.post('/login', async (req, res) => {
  const body = req.body as Partial<LoginRequest> | null;
  if (typeof body !== 'object' || body === null || Array.isArray(body) || typeof body.password !== 'string' || body.password.length === 0 || body.password.length > PASSWORD_MAX_LENGTH) {
    throw new AppError('VALIDATION_ERROR');
  }
  const parsed = parseAccess(body.access);
  if (!parsed) throw new AppError('LOGIN_FORMAT_INVALID');
  // D-134: a staff identifier from outside the hospital network is refused before any read (lock key, throttle, credential) and before Argon2;
  // the answer is the same whether the account exists, is active or the password is right, and nothing is recorded or counted xd
  if (parsed.kind === 'staff' && !isInsideHospitalNetwork(req)) throw new AppError('OUTSIDE_HOSPITAL_NETWORK');
  const ip = clientAddress(req) ?? null;
  const { maxAttempts, windowMinutes } = config.loginThrottle;
  const password = body.password;
  // The lock key comes from the database for every value, known or not: its collation also treats width variants, ligatures and some ignorable
  // characters as equal, which JavaScript strings do not, so spellings of one value share one key (a collision only serializes two values) xd
  const lockKey = await identity.accessLockKey(parsed.access);
  // Admission, account lookup, password verification and outcome recording run one at a time per key, so concurrent guesses cannot all pass the
  // check before any failure is recorded (D-103). In-process: valid for one Node process (D-85) xd
  const { token, actor } = await withAccessLock(`key:${lockKey}`, async () => {
    const lockedMs = maxAttempts !== null && windowMinutes !== null ? await identity.accessLockRemainingMs(parsed.access, maxAttempts, windowMinutes) : 0;
    if (lockedMs > 0) {
      // Before any account lookup or hash: an unknown value answers the same way, remaining time included, so nothing reveals whether the account exists xd
      throw new AppError('RATE_LIMITED', undefined, Math.ceil(lockedMs / 1000));
    }
    const credential = await identity.getCredential(parsed.access);
    // An unknown account is verified against a dummy hash, so the answer takes about the same time either way (CA-02) xd
    const verified = await verifyPassword(credential ? credential.passwordHash : await DUMMY_HASH, password);
    if (!credential || !verified) {
      await identity.recordFailure(credential?.accountId ?? null, parsed.access, ip);
      throw new AppError('LOGIN_FAILED');
    }
    if (!credential.isActive) {
      await identity.recordFailure(credential.accountId, parsed.access, ip); // RNF-11: with the internal key when it matched xd
      throw new AppError('ACCOUNT_INACTIVE');
    }
    // Defense after the credential: every non-patient role needs the hospital network (D-41; D-122); it covers a staff account reached with an e-mail xd
    if (credential.role !== 'patient' && !isInsideHospitalNetwork(req)) throw new AppError('OUTSIDE_HOSPITAL_NETWORK');
    const newHash = needsRehash(credential.passwordHash) ? await hashPassword(password) : null;
    const { token, hash } = newToken();
    let actor: Actor;
    try {
      actor = await identity.startSession(credential.accountId, credential.passwordHash, hash, ip, config.session.maxMinutes, newHash);
    } catch (e) {
      const code = toApiError(e).body.code; // through the error registry, never a literal SQL number xd
      if (code === 'PASSWORD_STALE') throw new AppError('LOGIN_FAILED'); // the password changed between the check and the start xd
      if (code === 'ACCOUNT_INACTIVE') throw new AppError('ACCOUNT_INACTIVE');
      throw e;
    }
    return { token, actor };
  });
  res.setHeader('Set-Cookie', sessionCookie(token));
  res.json(toSessionInfo(actor));
});

// POST /api/auth/logout: revokes only this session; always 204 and the cookie is cleared (D-65) xd
authRouter.post('/logout', async (req, res) => {
  const token = readCookie(req.headers.cookie, config.session.cookieName);
  if (token) await identity.endSession(hashToken(token));
  res.setHeader('Set-Cookie', clearSessionCookie());
  res.status(204).end();
});

// GET /api/auth/session: who is signed in xd
authRouter.get('/session', requireSession, (req, res) => {
  res.json(toSessionInfo(req.actor!));
});
