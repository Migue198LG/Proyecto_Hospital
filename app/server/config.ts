// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import 'dotenv/config';
import { isIP } from 'node:net';

// Parses a comma-separated CIDR list; a bare address means /32 or /128; invalid entries stop startup xd
export function parseCidrs(name: string, raw: string | undefined): string[] {
  const out: string[] = [];
  for (const part of (raw ?? '').split(',').map((s) => s.trim()).filter(Boolean)) {
    const [addr, bits, extra] = part.split('/');
    const family = isIP(addr ?? '');
    const max = family === 4 ? 32 : 128;
    const n = bits === undefined ? max : /^\d{1,3}$/.test(bits) ? Number(bits) : NaN;
    if (!family || extra !== undefined || !Number.isInteger(n) || n < 0 || n > max) {
      throw new Error(`Invalid entry "${part}" in ${name}: expected an IPv4/IPv6 address or CIDR such as 192.168.50.0/24.`);
    }
    out.push(`${addr}/${n}`);
  }
  return out;
}

// USE_MOCKS must be exactly true or false (unset means true); anything else stops startup xd
export function parseUseMocks(raw: string | undefined): boolean {
  if (raw === undefined || raw.trim() === '') return true;
  const v = raw.trim().toLowerCase();
  if (v === 'true') return true;
  if (v === 'false') return false;
  throw new Error(`Invalid USE_MOCKS="${raw}": use "true" or "false".`);
}

// Origins allowed to send state-changing requests (CSRF defense with Sec-Fetch-Site); comma separated; default is the dev server and the Vite proxy xd
export function parseOrigins(raw: string | undefined, port: number): string[] {
  const list = (raw ?? '').split(',').map((s) => s.trim().replace(/\/$/, '')).filter(Boolean);
  const origins = list.length > 0 ? list : [`http://localhost:${port}`, 'http://localhost:5173'];
  for (const o of origins) {
    if (!/^https?:\/\/[^/\s]+$/.test(o)) throw new Error(`Invalid entry "${o}" in APP_ORIGIN: expected an origin such as http://localhost:3000.`);
  }
  return origins;
}

// Optional positive integer; unset means the default, an explicit empty value means "not configured" (null); invalid stops startup xd
export function parseMinutesWithDefault(name: string, raw: string | undefined, fallback: number | null, max = 525600): number | null {
  if (raw === undefined) return fallback;
  return parseOptionalMinutes(name, raw, max);
}

// Optional positive integer (minutes); empty means "not configured" (null); invalid stops startup. The session limits are set by D-103 and D-135; empty is for tests only xd
export function parseOptionalMinutes(name: string, raw: string | undefined, max = 525600): number | null {
  if (raw === undefined || raw.trim() === '') return null;
  const v = raw.trim();
  const n = /^\d{1,7}$/.test(v) ? Number(v) : NaN;
  if (!Number.isInteger(n) || n < 1 || n > max) throw new Error(`Invalid ${name}="${v}": expected a positive whole number of minutes or empty.`);
  return n;
}

// "true" or "false" exactly; unset or empty gives the default xd
export function parseFlag(name: string, raw: string | undefined, fallback: boolean): boolean {
  if (raw === undefined || raw.trim() === '') return fallback;
  const v = raw.trim().toLowerCase();
  if (v === 'true') return true;
  if (v === 'false') return false;
  throw new Error(`Invalid ${name}="${raw}": use "true" or "false".`);
}

// Removed settings: ignored, with a warning, because ignoring them can only make access stricter (D-134, D-135) xd
export function warnRemoved(name: string, raw: string | undefined, why: string): void {
  if (raw !== undefined && raw.trim() !== '') console.warn(`${name} is no longer used and is ignored: ${why}. Delete it from app/.env.`);
}
warnRemoved('STAFF_ROLES_NETWORK_ONLY', process.env.STAFF_ROLES_NETWORK_ONLY, 'every staff role signs in only from the hospital network (D-134)');
warnRemoved('SESSION_IDLE_MINUTES', process.env.SESSION_IDLE_MINUTES, 'use SESSION_IDLE_MINUTES_STAFF and SESSION_IDLE_MINUTES_PATIENT (D-135)');

// Session cookie name: letters, digits, and dash or underscore (value open under Q-2) xd
export function parseCookieName(raw: string | undefined): string {
  const v = (raw ?? 'hosp_sid').trim();
  if (!/^[A-Za-z0-9_-]{1,40}$/.test(v)) throw new Error(`Invalid SESSION_COOKIE_NAME="${v}".`);
  return v;
}

export function parseSameSite(raw: string | undefined): 'Strict' | 'Lax' {
  const v = (raw ?? 'Lax').trim();
  if (v !== 'Strict' && v !== 'Lax') throw new Error(`Invalid SESSION_COOKIE_SAMESITE="${v}": use Strict or Lax.`);
  return v;
}

// Simulated refund delay in minutes (D-38; SPEC-013 open question 2): integer 1-1440, default 5; invalid stops startup xd
export function parseRefundDelay(raw: string | undefined): number {
  if (raw === undefined || raw.trim() === '') return 5;
  const v = raw.trim();
  const n = /^\d{1,4}$/.test(v) ? Number(v) : NaN;
  if (!Number.isInteger(n) || n < 1 || n > 1440) throw new Error(`Invalid REFUND_SIMULATED_DELAY_MINUTES="${v}": expected an integer from 1 to 1440.`);
  return n;
}

export const config = {
  port: Number(process.env.PORT ?? 3000),
  useMocks: parseUseMocks(process.env.USE_MOCKS),
  refundSimulatedDelayMinutes: parseRefundDelay(process.env.REFUND_SIMULATED_DELAY_MINUTES), // simulated refunds complete after this delay (D-38) xd
  // Identity and sessions (SPEC-009). D-135 turns the idle expiry on by default (15 minutes for staff, 30 for patients); D-103 sets 5 failed attempts per 15 minutes and an 8-hour lifetime; only the cookie attributes stay open (Q-2) xd
  appOrigins: parseOrigins(process.env.APP_ORIGIN, Number(process.env.PORT ?? 3000)),
  session: {
    cookieName: parseCookieName(process.env.SESSION_COOKIE_NAME),
    cookieSameSite: parseSameSite(process.env.SESSION_COOKIE_SAMESITE),
    cookieSecure: parseFlag('SESSION_COOKIE_SECURE', process.env.SESSION_COOKIE_SECURE, false), // true when the site runs on HTTPS (SPEC-019) xd
    staffIdleMinutes: parseMinutesWithDefault('SESSION_IDLE_MINUTES_STAFF', process.env.SESSION_IDLE_MINUTES_STAFF, 15, 1440), // D-135: 15 minutes of inactivity for staff; an explicit empty value disables it (tests that move the clock only) xd
    patientIdleMinutes: parseMinutesWithDefault('SESSION_IDLE_MINUTES_PATIENT', process.env.SESSION_IDLE_MINUTES_PATIENT, 30, 1440), // D-135: 30 minutes of inactivity for the patient; an explicit empty value disables it (tests only) xd
    maxMinutes: parseMinutesWithDefault('SESSION_MAX_MINUTES', process.env.SESSION_MAX_MINUTES, 480), // 8 hours from sign-in (D-103); an explicit empty value means no absolute lifetime xd
    revokeOtherSessionsOnPasswordChange: parseFlag('PASSWORD_REVOKE_OTHER_SESSIONS', process.env.PASSWORD_REVOKE_OTHER_SESSIONS, true), // SPEC-009 behavior; the owner may decline xd
  },
  loginThrottle: {
    maxAttempts: parseMinutesWithDefault('LOGIN_THROTTLE_MAX_ATTEMPTS', process.env.LOGIN_THROTTLE_MAX_ATTEMPTS, 5, 1000), // 5 consecutive failures per access value (D-103); an explicit empty value disables the throttle xd
    windowMinutes: parseMinutesWithDefault('LOGIN_THROTTLE_WINDOW_MINUTES', process.env.LOGIN_THROTTLE_WINDOW_MINUTES, 15, 1440), // lock duration and counting window (D-103) xd
  },
  network: {
    hospitalCidrs: parseCidrs('HOSPITAL_NETWORK_CIDRS', process.env.HOSPITAL_NETWORK_CIDRS),
    trustedProxies: parseCidrs('TRUSTED_PROXIES', process.env.TRUSTED_PROXIES),
  },
  db: {
    server: process.env.DB_SERVER ?? 'localhost',
    port: Number(process.env.DB_PORT ?? 1433),
    database: process.env.DB_NAME ?? 'Hospital',
    user: process.env.DB_USER ?? '',
    password: process.env.DB_PASSWORD ?? '',
    trustServerCertificate: process.env.DB_TRUST_SERVER_CERTIFICATE !== 'false',
  },
};
