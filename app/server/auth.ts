// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Session and role middleware (SPEC-009). Pipeline for protected routes: network (staff, in network.ts), then session, then role, all before any
// data is read (RNF-04). The subject of a request (account, patient, doctor) comes only from the validated session, never from the URL, query, or body. xd
import { createHash, randomBytes } from 'node:crypto';
import type { NextFunction, Request, RequestHandler, Response } from 'express';
import type { Role } from '../shared/contract.js';
import { config } from './config.js';
import { AppError, toApiError } from './errors.js';
import { identity, type Actor } from './identity.js';
import { isInsideHospitalNetwork } from './network.js';

declare module 'express-serve-static-core' {
  interface Request {
    actor?: Actor;
    sessionTokenHash?: Buffer;
    staffOffSite?: boolean;
  }
}

// ---- Token and cookie xd

// Opaque random token for the browser; the database only ever receives its SHA-256 xd
export function newToken(): { token: string; hash: Buffer } {
  const token = randomBytes(32).toString('base64url');
  return { token, hash: hashToken(token) };
}

export function hashToken(token: string): Buffer {
  return createHash('sha256').update(token).digest();
}

// Own cookie parser (no dependency): returns the value of one cookie or undefined xd
export function readCookie(header: string | undefined, name: string): string | undefined {
  if (!header) return undefined;
  for (const part of header.split(';')) {
    const i = part.indexOf('=');
    if (i < 0) continue;
    if (part.slice(0, i).trim() === name) return part.slice(i + 1).trim();
  }
  return undefined;
}

// Cookie attributes are configurable because Q-2 is open: HttpOnly always, Path=/, SameSite and Secure from config, Max-Age only with a lifetime xd
export function sessionCookie(token: string): string {
  const { cookieName, cookieSameSite, cookieSecure, maxMinutes } = config.session;
  return [`${cookieName}=${token}`, 'Path=/', 'HttpOnly', `SameSite=${cookieSameSite}`, ...(cookieSecure ? ['Secure'] : []), ...(maxMinutes ? [`Max-Age=${maxMinutes * 60}`] : [])].join('; ');
}

export function clearSessionCookie(): string {
  const { cookieName, cookieSameSite, cookieSecure } = config.session;
  return [`${cookieName}=`, 'Path=/', 'HttpOnly', `SameSite=${cookieSameSite}`, ...(cookieSecure ? ['Secure'] : []), 'Max-Age=0'].join('; ');
}

// ---- Middleware xd

// True when the Origin header names the very host the request was sent to (a page served by this server). Browsers do not send Sec-Fetch-Site
// over plain HTTP to a LAN address (it is only sent to "trustworthy" origins), so this keeps the demo working from another device without
// listing its address. A cross-site page cannot produce it: its Origin is its own host, never ours xd
function originMatchesHost(origin: string, host: string | undefined): boolean {
  if (!host) return false;
  try {
    return new URL(origin).host === host;
  } catch {
    return false;
  }
}

// Rejects a state-changing request unless it comes from the app's own origin: an Origin that is listed in APP_ORIGIN or equals the Host of the
// request, or a browser that says same-origin xd
export const requireSameOrigin: RequestHandler = (req, _res, next) => {
  if (['GET', 'HEAD', 'OPTIONS'].includes(req.method)) return next();
  const origin = req.headers.origin;
  const site = req.headers['sec-fetch-site'];
  if ((typeof origin === 'string' && (config.appOrigins.includes(origin) || originMatchesHost(origin, req.headers.host))) || site === 'same-origin') return next();
  next(new AppError('ORIGIN_REJECTED'));
};

// Reads the session cookie and, when it is valid, leaves req.actor. It never answers 401 by itself: only an invalid session number is swallowed
// (the cookie is cleared and the request goes on without actor); a database outage still ends as 503.
// D-134, applied on the owner's instruction of 2026-12-08: "before it reads any data" means that only the session row (by token hash) and its account's
// role are read; a staff session used from outside the hospital network is not refreshed, not revoked and its actor is not read. The request goes on as
// anonymous with req.staffOffSite set and the cookie is kept: public routes answer as they would without a cookie, and the guards that need a session
// answer 403 OUTSIDE_HOSPITAL_NETWORK (not 401) through noSessionError xd
export const attachSession: RequestHandler = async (req: Request, res: Response, next: NextFunction) => {
  const token = readCookie(req.headers.cookie, config.session.cookieName);
  if (!token) return next();
  const hash = hashToken(token);
  try {
    req.actor = await identity.validateSession(hash, {
      staffIdleMinutes: config.session.staffIdleMinutes,
      patientIdleMinutes: config.session.patientIdleMinutes,
      insideHospitalNetwork: isInsideHospitalNetwork(req),
    });
    req.sessionTokenHash = hash;
  } catch (e) {
    // Classified through the error registry, so renumbering the provisional block in errors.ts needs no change here xd
    const code = toApiError(e).body.code;
    if (code === 'OUTSIDE_HOSPITAL_NETWORK') {
      req.staffOffSite = true; // anonymous for this request; the session and its cookie stay as they are (CA-11) xd
      return next();
    }
    if (code !== 'SESSION_INVALID') return next(e);
    res.append('Set-Cookie', clearSessionCookie());
  }
  next();
};

// The only requests a session with the must-change-password flag may make (D-150): method plus exact path. Anything else, spelling variants
// included, is refused, because only an exact match passes xd
const OPEN_WHILE_MUST_CHANGE = new Set(['GET /api/auth/session', 'POST /api/auth/logout', 'POST /api/auth/login', 'PATCH /api/me/password', 'PATCH /api/staff/me/password']);

export const requirePasswordChangeDone: RequestHandler = (req, _res, next) => {
  if (!req.actor?.mustChangePassword) return next();
  const path = req.originalUrl.split('?')[0] ?? '';
  if (OPEN_WHILE_MUST_CHANGE.has(`${req.method} ${path}`)) return next();
  next(new AppError('PASSWORD_CHANGE_REQUIRED'));
};

// The error of a request that needs a session and has no actor: 403 OUTSIDE_HOSPITAL_NETWORK when attachSession ignored a staff session used from
// outside the hospital network (D-134), 401 SESSION_INVALID otherwise xd
export function noSessionError(req: Request): AppError {
  return new AppError(req.staffOffSite ? 'OUTSIDE_HOSPITAL_NETWORK' : 'SESSION_INVALID');
}

export const requireSession: RequestHandler = (req, _res, next) => {
  if (!req.actor) return next(noSessionError(req));
  next();
};

export function requireRole(...roles: Role[]): RequestHandler {
  return (req, _res, next) => {
    if (!req.actor) return next(noSessionError(req));
    if (!roles.includes(req.actor.role)) return next(new AppError('FORBIDDEN_ROLE'));
    next();
  };
}

// Session, then role, as one handler (a single handler keeps the route types simple) xd
function sessionThenRole(...roles: Role[]): RequestHandler {
  const role = requireRole(...roles);
  return (req, res, next) => requireSession(req, res, (err?: unknown) => (err ? next(err) : role(req, res, next)));
}

// Session, then role, for staff routes mounted under /api/staff (behind requireHospitalNetwork); network position complements this, never replaces it (D-41) xd
export function requireStaffRole(...roles: Array<'doctor' | 'receptionist' | 'cashier' | 'administrator'>): RequestHandler {
  return sessionThenRole(...roles);
}

// Patient subject of a request: without a value it is the session's own patient record; with a value it must be one of the patients of the session
// (the own record or a minor with an active guardian link), which the database checks again in the *_paciente procedures xd
export function resolvePatientSubject(req: Request, raw?: number): number {
  const actor = req.actor;
  if (!actor) throw noSessionError(req);
  if (raw === undefined) {
    if (actor.patientId === null) throw new AppError('PATIENT_ACCESS_DENIED');
    return actor.patientId;
  }
  if (!actor.patients.some((p) => p.patientId === raw)) throw new AppError('PATIENT_ACCESS_DENIED');
  return raw;
}

// Booking or cancelling for a patient: the session's own record or a minor with an active guardian link; a guardian keeps reading an adult (D-67) but never
// books or cancels for one. The database enforces the same rule (015 cut-over: the wrapper checks the link, the internal procedure the minor); this mirrors it
// so mock mode behaves alike. The error is the one the database gives: 51009 on booking, 51021 on cancelling xd
export function assertCanActForPatient(actor: Actor, patientId: number, code: 'VALIDATION_ERROR' | 'CANCEL_ACCOUNT_UNAUTHORIZED'): void {
  const entry = actor.patients.find((p) => p.patientId === patientId);
  if (!entry) throw new AppError('PATIENT_ACCESS_DENIED');
  if (!entry.isOwn && !entry.isMinor) throw new AppError(code);
}

// For routes where the patient is optional (public catalogs): without a patient the route stays public; with one it needs a patient session xd
export function optionalPatientSubject(req: Request, raw: number | undefined): number | undefined {
  if (raw === undefined) return undefined;
  if (!req.actor) throw noSessionError(req);
  if (req.actor.role !== 'patient') throw new AppError('FORBIDDEN_ROLE');
  return resolvePatientSubject(req, raw);
}

// Session and the patient role, explicit on every route of the patient (SPEC-009: not only by where the router is mounted) xd
export const requirePatient: RequestHandler = sessionThenRole('patient');
