// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Identity and session tests in mock mode (SPEC-009): the middleware chain network -> session -> role, the subject taken from the session, and the
// own-credential and account-state routes. They run without a database and without opening a fixed port. The SQL side is in
// espanol/DB/pruebas/prueba_identidad.sql and prueba_concurrencia_identidad.sh. xd
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, beforeEach, describe, it } from 'node:test';

// Configuration before any server module is loaded (config.ts reads the environment once); the client is always 127.0.0.1, a trusted proxy,
// so the X-Forwarded-For header of each request chooses where the request "comes from" xd
process.env.USE_MOCKS = 'true';
process.env.HOSPITAL_NETWORK_CIDRS = '10.0.0.0/8';
process.env.TRUSTED_PROXIES = '127.0.0.1/32, ::1/128';
process.env.APP_ORIGIN = 'http://localhost:3000';
process.env.SESSION_IDLE_MINUTES_STAFF = '';
process.env.SESSION_IDLE_MINUTES_PATIENT = '';

const { createApp } = await import('../app.js');
const { config } = await import('../config.js');
const { resetMockIdentity, setMockHash, setMockMustChange, MOCK_PASSWORD, getCredential, startSession, validateSession, recordFailure, accessLockRemainingMs } = await import('../identityMock.js');
const { parseMinutesWithDefault, warnRemoved } = await import('../config.js');
const { assertOwnChangeAllowed, recordOwnChangeAttempt } = await import('../ownChangeLimiter.js');
const { hashPassword, needsRehash, verifyPassword, verifyStats, DUMMY_HASH } = await import('../password.js');
const { clientAddress } = await import('../network.js');
const { parseAccess } = await import('../routes/auth.js');
const { toApiError, AppError } = await import('../errors.js');

const INSIDE = '10.1.1.5';
const OUTSIDE = '203.0.113.9';
const ORIGIN = 'http://localhost:3000';

let base = '';
let server: ReturnType<ReturnType<typeof createApp>['listen']>;

before(async () => {
  server = createApp().listen(0);
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
});
after(() => {
  server.close();
  server.closeAllConnections?.();
});
beforeEach(() => resetMockIdentity());

interface Reply {
  status: number;
  body: any;
  cookie: string | null;
  retryAfter: string | null;
  setCookie: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; origin?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE };
  if (opts.origin !== null) headers.Origin = opts.origin ?? ORIGIN;
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  const setCookie = res.headers.get('set-cookie');
  return { status: res.status, body: text ? JSON.parse(text) : null, cookie: setCookie?.split(';')[0] ?? null, setCookie, retryAfter: res.headers.get('retry-after') };
}

// Signs in and returns the cookie ("name=token") of the session xd
async function login(access: string, from = INSIDE, password = MOCK_PASSWORD): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.ok(r.cookie);
  return r.cookie;
}

describe('password (D-88, AT-02)', () => {
  it('the same password gives different hashes, both verify, and the hash encodes its parameters', async () => {
    const a = await hashPassword('una contraseña de prueba');
    const b = await hashPassword('una contraseña de prueba');
    assert.notEqual(a, b);
    assert.match(a, /^\$argon2id\$v=19\$m=19456,t=2,p=1\$/);
    assert.equal(await verifyPassword(a, 'una contraseña de prueba'), true);
    assert.equal(await verifyPassword(b, 'otra'), false);
    assert.equal(needsRehash(a), false);
    assert.equal(needsRehash('$argon2id$v=19$m=4096,t=1,p=1$c2Fs$aGFzaA'), true);
  });

  it('a truncated, altered or foreign hash answers false and never throws', async () => {
    const h = await hashPassword('x');
    assert.equal(await verifyPassword(h.slice(0, 40), 'x'), false);
    assert.equal(await verifyPassword(h.slice(0, -3) + 'AAA', 'x'), false);
    assert.equal(await verifyPassword('demo-hash-no-valido', 'x'), false);
    assert.equal(await verifyPassword('', 'x'), false);
  });

  it('every path that is not a plain match pays exactly one Argon2 verification: bad hash, malformed hash and unknown account cost the same (CA-02)', async () => {
    await DUMMY_HASH;
    const h = await hashPassword('x');
    const cost = async (stored: string) => {
      const before = verifyStats.calls;
      assert.equal(await verifyPassword(stored, 'otra'), false);
      return verifyStats.calls - before;
    };
    assert.equal(await cost(h), 1); // well-formed, wrong password
    assert.equal(await cost('demo-hash-no-valido'), 1); // seeded placeholder marker
    assert.equal(await cost(''), 1);
    assert.equal(await cost('$argon2id$basura'), 1); // prefix but malformed: the library throws before computing
    assert.equal(await cost(h.slice(0, 40)), 1);
  });

  it('console output never carries the password or the hash', async () => {
    const seen: string[] = [];
    const orig = { log: console.log, warn: console.warn, error: console.error };
    console.log = console.warn = console.error = (...a: unknown[]) => void seen.push(a.map(String).join(' '));
    try {
      const h = await hashPassword('secreto-de-prueba');
      await verifyPassword(h, 'secreto-de-prueba');
      await call('POST', '/api/auth/login', { body: { access: 'REC-00001', password: 'secreto-de-prueba' } });
    } finally {
      Object.assign(console, orig);
    }
    assert.ok(!seen.some((l) => l.includes('secreto-de-prueba') || l.includes('$argon2id$')));
  });
});

describe('access format (CA-01, CA-04)', () => {
  it('accepts e-mails and institutional identifiers, normalized; DOC...@... is an e-mail', () => {
    assert.deepEqual(parseAccess('  Paciente.Demo@Correo.Demo '), { access: 'paciente.demo@correo.demo', kind: 'email' });
    assert.deepEqual(parseAccess('rec-00001'), { access: 'REC-00001', kind: 'staff' });
    assert.deepEqual(parseAccess('doc-car-00027'), { access: 'DOC-CAR-00027', kind: 'staff' });
    assert.deepEqual(parseAccess('DOC-x@y.mx'), { access: 'doc-x@y.mx', kind: 'email' });
  });
  it('rejects anything else', () => {
    for (const bad of ['abc', 'XYZ-00001', 'DOC-CA-00001', 'REC-0001', '', 'a@b', 5, null, undefined]) assert.equal(parseAccess(bad), undefined, String(bad));
  });
});

describe('client address (AT-04)', () => {
  const req = (remote: string, xff?: string) => ({ socket: { remoteAddress: remote }, headers: xff === undefined ? {} : { 'x-forwarded-for': xff } }) as never;
  it('a forged X-Forwarded-For from an untrusted peer is ignored', () => {
    assert.equal(clientAddress(req('203.0.113.9', '10.1.1.1')), '203.0.113.9');
  });
  it('an IPv4-mapped address is normalized and a trusted proxy lets the header speak', () => {
    assert.equal(clientAddress(req('::ffff:203.0.113.9')), '203.0.113.9');
    assert.equal(clientAddress(req('::ffff:127.0.0.1', '10.1.1.5')), '10.1.1.5');
  });
  it('a malformed entry is treated as outside', () => {
    assert.equal(clientAddress(req('127.0.0.1', 'no-es-ip')), undefined);
  });
});

describe('login (CA-02 to CA-06)', () => {
  it('a malformed access is rejected before any lookup', async () => {
    const r = await call('POST', '/api/auth/login', { body: { access: 'abc', password: 'x' } });
    assert.equal(r.status, 400);
    assert.equal(r.body.code, 'LOGIN_FORMAT_INVALID');
    assert.equal(r.setCookie, null);
  });

  it('unknown account and wrong password give the same status and body', async () => {
    const unknown = await call('POST', '/api/auth/login', { body: { access: 'nadie@correo.demo', password: 'mal' } });
    const wrong = await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: 'mal' } });
    assert.equal(unknown.status, 401);
    assert.equal(unknown.status, wrong.status);
    assert.deepEqual(unknown.body, wrong.body);
    assert.equal(unknown.body.code, 'LOGIN_FAILED');
  });

  it('an account whose stored hash is the placeholder marker costs the same Argon2 work as an unknown one (CA-02, RNF-11)', async () => {
    await setMockHash('paciente.demo@correo.demo', 'demo-hash-no-valido');
    const cost = async (access: string) => {
      const before = verifyStats.calls;
      const r = await call('POST', '/api/auth/login', { body: { access, password: 'mal' } });
      assert.equal(r.body.code, 'LOGIN_FAILED');
      return verifyStats.calls - before;
    };
    assert.equal(await cost('nadie@correo.demo'), 1);
    assert.equal(await cost('paciente.demo@correo.demo'), 1);
  });

  it('a patient signs in from outside the hospital network: session cookie HttpOnly, no hash in the answer (D-41)', async () => {
    const r = await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: MOCK_PASSWORD }, from: OUTSIDE });
    assert.equal(r.status, 200);
    assert.match(r.setCookie ?? '', /HttpOnly/);
    assert.match(r.setCookie ?? '', /SameSite=Lax/);
    assert.equal(r.body.role, 'patient');
    assert.equal(r.body.patients.length, 2);
    assert.ok(!JSON.stringify(r.body).includes('argon2'));
  });

  it('each staff identifier signs in from the network and gets its own role', async () => {
    for (const [access, role] of [['REC-00001', 'receptionist'], ['rec-00001', 'receptionist'], ['CAJ-00001', 'cashier'], ['ADM-00001', 'administrator'], ['DOC-MGE-00001', 'doctor']] as const) {
      const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD } });
      assert.equal(r.status, 200, access);
      assert.equal(r.body.role, role);
    }
  });

  it('D-134: every staff identifier from outside gets one answer before any lookup, whatever the account or the password (CA-05)', async () => {
    const accesses = ['REC-00001', 'DOC-MGE-00001', 'CAJ-00001', 'ADM-00001', 'REC-00003', 'REC-99999']; // the last two: inactive and unknown xd
    const first = await call('POST', '/api/auth/login', { body: { access: 'REC-00001', password: MOCK_PASSWORD }, from: OUTSIDE });
    assert.equal(first.status, 403);
    assert.equal(first.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    const calls = verifyStats.calls;
    for (const access of accesses) {
      for (const password of [MOCK_PASSWORD, 'incorrecta']) {
        const r = await call('POST', '/api/auth/login', { body: { access, password }, from: OUTSIDE });
        assert.equal(r.status, 403, access);
        assert.deepEqual(r.body, first.body, access);
        assert.equal(r.setCookie, null, access);
      }
    }
    assert.equal(verifyStats.calls, calls, 'no Argon2 verification ran');
  });

  it('D-134: attempts from outside are not counted (D-103 is unaffected)', async () => {
    for (let i = 0; i < 6; i++) assert.equal((await call('POST', '/api/auth/login', { body: { access: 'REC-00001', password: 'incorrecta' }, from: OUTSIDE })).status, 403);
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'REC-00001', password: MOCK_PASSWORD }, from: INSIDE })).status, 200);
  });

  it('an inactive account with the right password says so; with a wrong password it stays generic (CA-06)', async () => {
    const right = await call('POST', '/api/auth/login', { body: { access: 'REC-00003', password: MOCK_PASSWORD } });
    assert.equal(right.body.code, 'ACCOUNT_INACTIVE');
    const wrong = await call('POST', '/api/auth/login', { body: { access: 'REC-00003', password: 'mal' } });
    assert.equal(wrong.body.code, 'LOGIN_FAILED');
  });

  it('state-changing requests need the app origin (or Sec-Fetch-Site: same-origin)', async () => {
    const noOrigin = await call('POST', '/api/auth/login', { body: { access: 'REC-00001', password: MOCK_PASSWORD }, origin: null });
    assert.equal(noOrigin.status, 403);
    assert.equal(noOrigin.body.code, 'ORIGIN_REJECTED');
    const foreign = await call('POST', '/api/auth/login', { body: { access: 'REC-00001', password: MOCK_PASSWORD }, origin: 'https://otro.example' });
    assert.equal(foreign.body.code, 'ORIGIN_REJECTED');
  });

  it('an Origin equal to the Host of the request is accepted (a LAN device over plain HTTP sends no Sec-Fetch-Site)', async () => {
    const same = await call('POST', '/api/auth/login', { body: { access: 'REC-00001', password: MOCK_PASSWORD }, origin: base });
    assert.equal(same.status, 200);
  });
});

describe('sign-in protection (D-103): 5 consecutive failures lock the access value for 15 minutes; sessions last 8 hours', () => {
  const bad = (access: string, from = INSIDE) => call('POST', '/api/auth/login', { body: { access, password: 'incorrecta' }, from });
  const good = (access: string, from = INSIDE) => call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD }, from });
  const withClock = async (offsetMinutes: number, fn: () => Promise<void>) => {
    const realNow = Date.now;
    try {
      Date.now = () => realNow() + offsetMinutes * 60000;
      await fn();
    } finally {
      Date.now = realNow;
    }
  };

  it('five failures lock the access: the sixth attempt is 429 even with the right password', async () => {
    for (let i = 0; i < 5; i++) assert.equal((await bad('REC-00001')).status, 401);
    const locked = await good('REC-00001');
    assert.equal(locked.status, 429);
    assert.equal(locked.body.code, 'RATE_LIMITED');
    assert.equal(locked.setCookie, null);
  });

  it('the lock answer carries the minutes left (body and Retry-After) and is the same for a value that does not exist', async () => {
    for (let i = 0; i < 5; i++) await bad('REC-00001');
    for (let i = 0; i < 5; i++) await bad('REC-99999');
    const known = await good('REC-00001');
    const unknown = await good('REC-99999');
    for (const r of [known, unknown]) {
      assert.equal(r.status, 429);
      assert.equal(r.body.code, 'RATE_LIMITED');
      assert.equal(r.body.retryAfterMinutes, 15);
      assert.ok(Number(r.retryAfter) > 14 * 60 && Number(r.retryAfter) <= 15 * 60);
    }
    await withClock(10, async () => {
      const later = await good('REC-00001');
      assert.equal(later.status, 429);
      assert.equal(later.body.retryAfterMinutes, 5);
    });
  });

  it('four failures do not lock', async () => {
    for (let i = 0; i < 4; i++) await bad('REC-00001');
    assert.equal((await good('REC-00001')).status, 200);
  });

  it('a success ends the streak: only failures after the last success count', async () => {
    for (let i = 0; i < 4; i++) await bad('REC-00001');
    assert.equal((await good('REC-00001')).status, 200);
    for (let i = 0; i < 4; i++) assert.equal((await bad('REC-00001')).status, 401);
    assert.equal((await good('REC-00001')).status, 200);
  });

  it('the lock is per access value, not per address: another address is locked too, other accesses are not', async () => {
    for (let i = 0; i < 5; i++) await bad('REC-00001', INSIDE);
    assert.equal((await good('rec-00001', '10.2.2.2')).status, 429); // normalized value xd
    assert.equal((await good('CAJ-00001')).status, 200);
  });

  it('an unknown access value is locked the same way, with the same response', async () => {
    for (let i = 0; i < 5; i++) assert.equal((await bad('nadie@correo.demo')).status, 401);
    const unknown = await bad('nadie@correo.demo', '10.3.3.3');
    for (let i = 0; i < 5; i++) await bad('paciente.demo@correo.demo');
    const known = await bad('paciente.demo@correo.demo', '10.3.3.3');
    assert.equal(unknown.status, 429);
    assert.deepEqual(unknown.body, known.body);
  });

  it('after 15 minutes the access works again, and failures older than the window do not count', async () => {
    for (let i = 0; i < 5; i++) await bad('REC-00001');
    assert.equal((await good('REC-00001')).status, 429);
    await withClock(14, async () => assert.equal((await good('REC-00001')).status, 429));
    await withClock(16, async () => assert.equal((await good('REC-00001')).status, 200));
  });

  it('the lock lasts the full 15 minutes from the 5th failure, whatever the spread of the earlier ones (minutes 0, 3, 6, 9, 14)', async () => {
    for (const minute of [0, 3, 6, 9, 14]) await withClock(minute, async () => assert.equal((await bad('REC-00001')).status, 401));
    await withClock(15, async () => assert.equal((await good('REC-00001')).status, 429)); // a rolling window would let this one in xd
    await withClock(28, async () => assert.equal((await good('REC-00001')).status, 429));
    await withClock(30, async () => assert.equal((await good('REC-00001')).status, 200));
  });

  it('after the lock expires the next cycle needs five new failures', async () => {
    for (let i = 0; i < 5; i++) await bad('REC-00001');
    await withClock(16, async () => {
      for (let i = 0; i < 4; i++) assert.equal((await bad('REC-00001')).status, 401); // failures 6 to 9: not locked xd
      assert.equal((await bad('REC-00001')).status, 401); // the 10th is processed and triggers the second lock xd
      assert.equal((await good('REC-00001')).status, 429);
    });
  });

  it('the streak has no time limit: old failures still count until a success', async () => {
    for (const day of [0, 1, 2, 3]) await withClock(day * 1440, async () => assert.equal((await bad('REC-00001')).status, 401));
    await withClock(4 * 1440, async () => assert.equal((await bad('REC-00001')).status, 401));
    await withClock(4 * 1440, async () => assert.equal((await good('REC-00001')).status, 429));
  });

  it('concurrent guesses cannot bypass the limit: after 4 failures, 20 parallel wrong passwords process one and lock the rest without verifying', async () => {
    for (let i = 0; i < 4; i++) await bad('REC-00001');
    const before = verifyStats.calls;
    const replies = await Promise.all(Array.from({ length: 20 }, () => bad('REC-00001')));
    assert.equal(replies.filter((r) => r.status === 401).length, 1);
    assert.equal(replies.filter((r) => r.status === 429).length, 19);
    assert.equal(verifyStats.calls - before, 1);
  });

  it('concurrent guesses split across spellings the database treats as one account share one lock', async () => {
    const plain = 'paciente.demo@correo.demo';
    const wide = '\uFF50aciente.demo@correo.demo'; // fullwidth first letter: another string for JavaScript, the same account for the collation xd
    for (let i = 0; i < 4; i++) await bad(plain);
    const before = verifyStats.calls;
    const replies = await Promise.all(Array.from({ length: 20 }, (_, i) => bad(i % 2 === 0 ? plain : wide)));
    assert.equal(replies.filter((r) => r.status === 401).length, 1);
    assert.equal(replies.filter((r) => r.status === 429).length, 19);
    assert.equal(verifyStats.calls - before, 1);
  });

  it('an unknown value split across spellings answers like a known one: one processed, the rest locked', async () => {
    const plain = 'nadie@correo.demo';
    const wide = '\uFF4Eadie@correo.demo';
    for (let i = 0; i < 4; i++) await bad(plain);
    const replies = await Promise.all(Array.from({ length: 20 }, (_, i) => bad(i % 2 === 0 ? plain : wide)));
    assert.equal(replies.filter((r) => r.status === 401).length, 1);
    assert.equal(replies.filter((r) => r.status === 429).length, 19);
  });

  it('concurrent guesses on an unknown access value are limited the same way', async () => {
    for (let i = 0; i < 4; i++) await bad('nadie@correo.demo');
    const replies = await Promise.all(Array.from({ length: 20 }, () => bad('nadie@correo.demo')));
    assert.equal(replies.filter((r) => r.status === 401).length, 1);
    assert.equal(replies.filter((r) => r.status === 429).length, 19);
  });

  it('a session older than 8 hours is refused by default, and one younger is not', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    await withClock(479, async () => assert.equal((await call('GET', '/api/auth/session', { cookie: c, from: OUTSIDE })).status, 200));
    await withClock(481, async () => assert.equal((await call('GET', '/api/auth/session', { cookie: c, from: OUTSIDE })).status, 401));
  });
});

describe('request pipeline: network, then session, then role (CA-07, CA-08, CA-10)', () => {
  it('a protected route without a session answers 401 SESSION_INVALID', async () => {
    const r = await call('GET', '/api/patients/1/appointments');
    assert.equal(r.status, 401);
    assert.equal(r.body.code, 'SESSION_INVALID');
    assert.equal((await call('GET', '/api/auth/session')).status, 401);
  });

  it('an unknown or forged cookie is cleared and the request goes on without actor', async () => {
    const r = await call('GET', '/api/patients/1/appointments', { cookie: 'hosp_sid=forjada' });
    assert.equal(r.status, 401);
    assert.match(r.setCookie ?? '', /Max-Age=0/);
  });

  it('the patient is the session\'s own: another patient in the path, the query or the body is 403 without reaching data', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    assert.equal((await call('GET', '/api/patients/1/appointments', { cookie: c, from: OUTSIDE })).status, 200);
    assert.equal((await call('GET', '/api/patients/2/appointments', { cookie: c, from: OUTSIDE })).status, 200); // linked minor
    const path = await call('GET', '/api/patients/3/appointments', { cookie: c, from: OUTSIDE });
    assert.equal(path.status, 403);
    assert.equal(path.body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal((await call('GET', '/api/appointments/CIT-2026-000110/cancellation?patientId=3', { cookie: c, from: OUTSIDE })).body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal((await call('POST', '/api/appointments/CIT-2026-000110/cancel', { cookie: c, from: OUTSIDE, body: { patientId: 3 } })).body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal((await call('GET', '/api/patients/3/refunds', { cookie: c, from: OUTSIDE })).body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal((await call('GET', '/api/specialties?patientId=3', { cookie: c, from: OUTSIDE })).body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal((await call('GET', '/api/doctors?specialtyId=1&patientId=3', { cookie: c, from: OUTSIDE })).body.code, 'PATIENT_ACCESS_DENIED');
    const book = await call('POST', '/api/appointments', { cookie: c, from: OUTSIDE, body: { patientId: 3, doctorId: 1, specialtyId: 1, startAt: '2030-01-07T10:00:00-06:00' } });
    assert.equal(book.body.code, 'PATIENT_ACCESS_DENIED');
  });

  it('the public catalogs stay public without patientId, and need a patient session with one', async () => {
    assert.equal((await call('GET', '/api/specialties')).status, 200);
    assert.equal((await call('GET', '/api/specialties?patientId=1')).body.code, 'SESSION_INVALID');
  });

  it('a receptionist session (from the network) cannot use the patient routes: 403 FORBIDDEN_ROLE', async () => {
    const c = await login('REC-00001');
    const r = await call('POST', '/api/appointments/CIT-2026-000110/cancel', { cookie: c, body: {} });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'FORBIDDEN_ROLE');
  });

  it('a patient cannot use the staff routes; and outside the network the network answer comes first', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    assert.equal((await call('GET', '/api/staff/arrivals', { cookie: c, from: OUTSIDE })).body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    assert.equal((await call('GET', '/api/staff/arrivals', { cookie: c, from: INSIDE })).body.code, 'FORBIDDEN_ROLE');
    assert.equal((await call('GET', '/api/staff/arrivals', { from: OUTSIDE })).body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    assert.equal((await call('GET', '/api/staff/arrivals')).body.code, 'SESSION_INVALID');
  });

  it('roles are separated: reception does not read the administrator patient record', async () => {
    const c = await login('REC-00001');
    assert.equal((await call('GET', '/api/staff/admin/records/patients/1', { cookie: c })).body.code, 'FORBIDDEN_ROLE');
    assert.equal((await call('GET', '/api/staff/arrivals', { cookie: c })).status, 200);
  });

  it('a doctor reads only the own agenda (CA-10)', async () => {
    const c = await login('DOC-MGE-00001');
    assert.equal((await call('GET', '/api/staff/doctor-agenda?doctorId=1&date=2030-01-07', { cookie: c })).status, 200);
    const other = await call('GET', '/api/staff/doctor-agenda?doctorId=2&date=2030-01-07', { cookie: c });
    assert.equal(other.status, 403);
    assert.equal(other.body.code, 'FORBIDDEN_ROLE');
    const rec = await login('REC-00001');
    assert.equal((await call('GET', '/api/staff/doctor-agenda?doctorId=2&date=2030-01-07', { cookie: rec })).status, 200);
  });

  it('the reception follow-up lists every doctor\'s patients, so a doctor gets 403 and reception 200 (Codex review of PR 9)', async () => {
    const doc = await login('DOC-MGE-00001');
    const r = await call('GET', '/api/staff/reception-follow-up', { cookie: doc });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'FORBIDDEN_ROLE');
    const rec = await login('REC-00001');
    assert.equal((await call('GET', '/api/staff/reception-follow-up', { cookie: rec })).status, 200);
  });

  it('the demo patient list exists only in mock mode', async () => {
    assert.equal((await call('GET', '/api/demo/patients')).status, 200); // USE_MOCKS=true in this suite xd
  });
});

describe('every staff function on site only (D-122, D-134)', () => {
  it('a doctor identifier from outside is refused before the password and no cookie is set', async () => {
    const r = await call('POST', '/api/auth/login', { body: { access: 'DOC-MGE-00001', password: MOCK_PASSWORD }, from: OUTSIDE });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    assert.equal(r.setCookie, null);
  });

  it('with a doctor session opened on site, the five formerly off-site routes answer 403 from outside and work from inside', async () => {
    const c = await login('DOC-MGE-00001', INSIDE);
    const cancel = { folio: 'CIT-2099-000001', reason: 'Prueba' };
    const pw = { currentPassword: MOCK_PASSWORD, newPassword: 'Nueva-Clave-Medico-2026', confirmPassword: 'Nueva-Clave-Medico-2026' };
    const routes: Array<[string, string, unknown]> = [
      ['GET', '/api/staff/doctor-agenda?doctorId=1&date=2030-01-07', undefined],
      ['GET', '/api/staff/doctor/cancellation-requests', undefined],
      ['POST', '/api/staff/doctor/cancellation-requests', cancel],
      ['PATCH', '/api/staff/me/contact', { contactEmail: 'a@b.mx', phone: null }],
      ['PATCH', '/api/staff/me/password', pw],
    ];
    const listBefore = (await call('GET', '/api/staff/doctor/cancellation-requests', { cookie: c })).body;
    for (const [method, path, body] of routes) {
      const r = await call(method, path, { cookie: c, from: OUTSIDE, body });
      assert.equal(r.status, 403, `${method} ${path}`);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK', `${method} ${path}`);
    }
    assert.deepEqual((await call('GET', '/api/staff/doctor/cancellation-requests', { cookie: c })).body, listBefore); // nothing was created xd
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'DOC-MGE-00001', password: MOCK_PASSWORD }, from: INSIDE })).status, 200); // the password did not change xd
    assert.equal((await call('GET', '/api/staff/doctor-agenda?doctorId=1&date=2030-01-07', { cookie: c })).status, 200);
    assert.equal((await call('GET', '/api/staff/doctor/cancellation-requests', { cookie: c })).status, 200);
    assert.equal((await call('POST', '/api/staff/doctor/cancellation-requests', { cookie: c, body: cancel })).body.code, 'APPOINTMENT_NOT_FOUND'); // reaches the mock: not the doctor's folio xd
    assert.equal((await call('PATCH', '/api/staff/me/contact', { cookie: c, body: { contactEmail: 'a@b.mx', phone: null } })).status, 204);
    assert.equal((await call('PATCH', '/api/staff/me/password', { cookie: c, body: pw })).status, 204);
  });

  it('a receptionist outside the network still cannot read the agenda, and another spelling of the path is on site only too', async () => {
    const rec = await login('REC-00001');
    const r = await call('GET', '/api/staff/doctor-agenda?doctorId=1&date=2030-01-07', { cookie: rec, from: OUTSIDE });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    const doc = await login('DOC-MGE-00001');
    for (const path of ['/api/staff/doctor-agenda/', '/api/staff/Doctor-Agenda', '/api/staff/doctor/cancellation-requests/']) {
      const x = await call('GET', `${path}?doctorId=1&date=2030-01-07`, { cookie: doc, from: OUTSIDE });
      assert.equal(x.status, 403, path);
      assert.equal(x.body.code, 'OUTSIDE_HOSPITAL_NETWORK', path);
    }
  });
});

describe('a staff session from outside (D-134, UI-C03, CA-11)', () => {
  it('GET /api/auth/session answers 403, sets no cookie, and the session is kept for the network', async () => {
    const c = await login('REC-00001');
    const out = await call('GET', '/api/auth/session', { cookie: c, from: OUTSIDE });
    assert.equal(out.status, 403);
    assert.equal(out.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    assert.equal(out.setCookie, null);
    assert.equal((await call('GET', '/api/auth/session', { cookie: c })).status, 200);
  });

  it('a route that needs a session answers 403 (not 401) in every guard: session, role, patient and optional patient', async () => {
    const c = await login('REC-00001');
    for (const [method, path] of [['GET', '/api/patients/1/appointments'], ['GET', '/api/specialties?patientId=1'], ['PATCH', '/api/me/password'], ['GET', '/api/auth/session']] as const) {
      const r = await call(method, path, { cookie: c, from: OUTSIDE, body: method === 'PATCH' ? {} : undefined });
      assert.equal(r.status, 403, path);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK', path);
    }
  });

  it('a public route ignores the staff session from outside: it answers as anonymous and keeps the cookie', async () => {
    const c = await login('REC-00001');
    const r = await call('GET', '/api/specialties', { cookie: c, from: OUTSIDE });
    assert.equal(r.status, 200);
    assert.equal(r.setCookie, null);
    assert.equal((await call('GET', '/api/specialties', { from: OUTSIDE })).status, 200);
    assert.equal((await call('GET', '/api/health', { cookie: c, from: OUTSIDE })).status, 200);
    const reg = await call('POST', '/api/auth/register', { cookie: c, from: OUTSIDE, body: {} });
    const regAnon = await call('POST', '/api/auth/register', { from: OUTSIDE, body: {} });
    assert.notEqual(reg.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    assert.equal(reg.status, regAnon.status);
    assert.equal((await call('GET', '/api/auth/session', { cookie: c })).status, 200); // still valid on site xd
  });

  it('a patient signs in from outside over the staff cookie and gets a new cookie', async () => {
    const c = await login('REC-00001');
    const r = await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: MOCK_PASSWORD }, cookie: c, from: OUTSIDE });
    assert.equal(r.status, 200);
    assert.ok(r.cookie && r.cookie !== c);
  });

  it('signing out from outside revokes the token and clears the cookie', async () => {
    const c = await login('REC-00001');
    const out = await call('POST', '/api/auth/logout', { cookie: c, from: OUTSIDE });
    assert.equal(out.status, 204);
    assert.match(out.setCookie ?? '', /Max-Age=0/);
    assert.equal((await call('GET', '/api/auth/session', { cookie: c })).status, 401);
  });

  it('the network comes before the password-change flag: 403 OUTSIDE_HOSPITAL_NETWORK, not PASSWORD_CHANGE_REQUIRED', async () => {
    const c = await login('REC-00001');
    await setMockMustChange('REC-00001', true);
    const r = await call('GET', '/api/auth/session', { cookie: c, from: OUTSIDE });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    assert.equal((await call('GET', '/api/auth/session', { cookie: c })).body.mustChangePassword, true);
  });
});

const NO_IDLE = { staffIdleMinutes: null, patientIdleMinutes: null, insideHospitalNetwork: true };

describe('mock identity service (Codex review of PR 9)', () => {
  it('an oversized contact e-mail or phone is a 400 and nothing is stored', async () => {
    const c = await login('DOC-MGE-00001'); // the own-contact route is the doctor's (MED-10) xd
    const longMail = 'a'.repeat(240) + '@prueba.mx' + 'x'.repeat(20);
    for (const body of [{ contactEmail: longMail, phone: null }, { contactEmail: null, phone: '123456789012345678901' }]) {
      const r = await call('PATCH', '/api/staff/me/contact', { cookie: c, body });
      assert.equal(r.status, 400, JSON.stringify(r.body));
      assert.equal(r.body.code, 'VALIDATION_ERROR');
    }
  });

  it('concurrent first sign-ins share one initialization: all five succeed', async () => {
    const replies = await Promise.all(Array.from({ length: 5 }, () => call('POST', '/api/auth/login', { body: { access: 'REC-00001', password: MOCK_PASSWORD } })));
    assert.deepEqual(replies.map((r) => r.status), [200, 200, 200, 200, 200], JSON.stringify(replies.map((r) => r.body)));
  });

  it('a session with an absolute lifetime stops validating after it, independently of the idle timeout', async () => {
    const cred = await getCredential('REC-00001');
    assert.ok(cred);
    const token = Buffer.alloc(32, 7);
    await startSession(cred.accountId, cred.passwordHash, token, null, 1, null);
    await validateSession(token, NO_IDLE);
    const realNow = Date.now;
    try {
      Date.now = () => realNow() + 2 * 60000;
      await assert.rejects(validateSession(token, NO_IDLE), (e: unknown) => e instanceof AppError && e.code === 'SESSION_INVALID');
    } finally {
      Date.now = realNow;
    }
  });
});

describe('mock session validation by role and network (D-134, D-135)', () => {
  const CHECK = { staffIdleMinutes: 15, patientIdleMinutes: 30, insideHospitalNetwork: true };
  const withOffset = async (minutes: number, fn: () => Promise<void>) => {
    const realNow = Date.now;
    try {
      Date.now = () => realNow() + minutes * 60000;
      await fn();
    } finally {
      Date.now = realNow;
    }
  };
  const open = async (access: string, seed: number) => {
    const cred = await getCredential(access);
    assert.ok(cred);
    const token = Buffer.alloc(32, seed);
    await startSession(cred.accountId, cred.passwordHash, token, null, null, null);
    return token;
  };
  const invalid = (e: unknown) => e instanceof AppError && e.code === 'SESSION_INVALID';

  it('staff expire at 15 minutes of inactivity: valid at 14, refused at 16', async () => {
    const a = await open('REC-00001', 11);
    const b = await open('REC-00001', 12);
    await withOffset(14, async () => { await validateSession(a, CHECK); });
    await withOffset(16, async () => assert.rejects(validateSession(b, CHECK), invalid));
  });

  it('patients expire at 30 minutes: valid at 29, refused at 31', async () => {
    const a = await open('paciente.demo@correo.demo', 13);
    const b = await open('paciente.demo@correo.demo', 14);
    await withOffset(29, async () => { await validateSession(a, CHECK); });
    await withOffset(31, async () => assert.rejects(validateSession(b, CHECK), invalid));
  });

  it('a staff session from outside gives OUTSIDE_HOSPITAL_NETWORK and stays valid from inside; a patient from outside validates', async () => {
    const t = await open('REC-00001', 15);
    const out = { ...CHECK, insideHospitalNetwork: false };
    await assert.rejects(validateSession(t, out), (e: unknown) => e instanceof AppError && e.code === 'OUTSIDE_HOSPITAL_NETWORK');
    await validateSession(t, CHECK);
    await validateSession(await open('paciente.demo@correo.demo', 16), out);
  });

  it('a request from outside does not refresh the activity: 10 minutes outside, then 16 inside, is expired', async () => {
    const t = await open('REC-00001', 17);
    await withOffset(10, async () => assert.rejects(validateSession(t, { ...CHECK, insideHospitalNetwork: false }), (e: unknown) => e instanceof AppError && e.code === 'OUTSIDE_HOSPITAL_NETWORK'));
    await withOffset(16, async () => assert.rejects(validateSession(t, CHECK), invalid));
  });
});

describe('session settings (D-135) and removed settings', () => {
  it('parseMinutesWithDefault: unset is the default, empty disables, zero stops startup', () => {
    assert.equal(parseMinutesWithDefault('X', undefined, 15, 1440), 15);
    assert.equal(parseMinutesWithDefault('X', '', 15, 1440), null);
    assert.throws(() => parseMinutesWithDefault('X', '0', 15, 1440));
  });

  it('warnRemoved warns once for a set value, never throws, and is silent for empty or unset', () => {
    const calls: string[] = [];
    const real = console.warn;
    console.warn = (m: string) => { calls.push(String(m)); };
    try {
      warnRemoved('STAFF_ROLES_NETWORK_ONLY', 'doctor', 'why');
      warnRemoved('STAFF_ROLES_NETWORK_ONLY', '', 'why');
      warnRemoved('STAFF_ROLES_NETWORK_ONLY', undefined, 'why');
    } finally {
      console.warn = real;
    }
    assert.equal(calls.length, 1);
    assert.match(calls[0]!, /STAFF_ROLES_NETWORK_ONLY is no longer used/);
    assert.ok(!calls[0]!.includes('doctor'));
  });
});

describe('sign-out (CA-12)', () => {
  it('revokes the session, clears the cookie, and reusing it is 401', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    const out = await call('POST', '/api/auth/logout', { cookie: c, from: OUTSIDE });
    assert.equal(out.status, 204);
    assert.match(out.setCookie ?? '', /Max-Age=0/);
    assert.equal((await call('GET', '/api/auth/session', { cookie: c, from: OUTSIDE })).status, 401);
  });
  it('signing out without a session is still 204', async () => {
    assert.equal((await call('POST', '/api/auth/logout')).status, 204);
  });
  it('another session of the same account keeps working', async () => {
    const a = await login('paciente.demo@correo.demo', OUTSIDE);
    const b = await login('paciente.demo@correo.demo', OUTSIDE);
    await call('POST', '/api/auth/logout', { cookie: a, from: OUTSIDE });
    assert.equal((await call('GET', '/api/auth/session', { cookie: b, from: OUTSIDE })).status, 200);
  });
});

describe('own credentials (CA-14, CA-15, CA-16)', () => {
  it('password: a wrong current password is 403 and nothing changes; then the change revokes the other sessions and the old password stops working', async () => {
    const a = await login('paciente.demo@correo.demo', OUTSIDE);
    const b = await login('paciente.demo@correo.demo', OUTSIDE);
    const bad = await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: { currentPassword: 'mal', newPassword: 'nueva-clave-1', confirmPassword: 'nueva-clave-1' } });
    assert.equal(bad.status, 403);
    assert.equal(bad.body.code, 'CURRENT_PASSWORD_WRONG');
    const mismatch = await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newPassword: 'nueva-clave-1', confirmPassword: 'otra' } });
    assert.equal(mismatch.body.code, 'VALIDATION_ERROR');
    const ok = await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newPassword: 'nueva-clave-1', confirmPassword: 'nueva-clave-1' } });
    assert.equal(ok.status, 204);
    assert.equal((await call('GET', '/api/auth/session', { cookie: a, from: OUTSIDE })).status, 200);
    assert.equal((await call('GET', '/api/auth/session', { cookie: b, from: OUTSIDE })).status, 401);
    const old = await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: MOCK_PASSWORD }, from: OUTSIDE });
    assert.equal(old.body.code, 'LOGIN_FAILED');
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: 'nueva-clave-1' }, from: OUTSIDE })).status, 200);
  });

  it('e-mail: taken e-mail (any case) is 409, a free one becomes the login, and staff cannot use the patient route', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    const taken = await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: 'OTRO.demo@correo.demo' } });
    assert.equal(taken.status, 409);
    assert.equal(taken.body.code, 'EMAIL_TAKEN');
    // A spelling the database collation treats as the same address (fullwidth first letter) is taken too, and both accounts keep their logins xd
    const wide = await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: '\uFF4Ftro.demo@correo.demo' } });
    assert.equal(wide.status, 409);
    assert.equal(wide.body.code, 'EMAIL_TAKEN');
    assert.equal((await getCredential('otro.demo@correo.demo'))?.accountId, (await getCredential('OTRO.demo@correo.demo'))?.accountId);
    assert.notEqual((await getCredential('otro.demo@correo.demo'))?.accountId, (await getCredential('paciente.demo@correo.demo'))?.accountId);
    const ok = await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: '  Nuevo.Demo@Correo.Demo ' } });
    assert.equal(ok.status, 200);
    assert.equal(ok.body.loginEmail, 'nuevo.demo@correo.demo');
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'nuevo.demo@correo.demo', password: MOCK_PASSWORD }, from: OUTSIDE })).status, 200);
    const rec = await login('REC-00001');
    assert.equal((await call('PATCH', '/api/me/email', { cookie: rec, body: { currentPassword: MOCK_PASSWORD, newEmail: 'x@y.mx' } })).body.code, 'FORBIDDEN_ROLE');
  });

  it('password (scan F12): five wrong current passwords lock the check for that account, even the right one, with Retry-After; other accounts are not affected', async () => {
    const a = await login('paciente.demo@correo.demo', OUTSIDE);
    const body = (current: string) => ({ currentPassword: current, newPassword: 'nueva-clave-1', confirmPassword: 'nueva-clave-1' });
    for (let i = 0; i < 5; i += 1) assert.equal((await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: body(`mal-${i}`) })).body.code, 'CURRENT_PASSWORD_WRONG');
    const locked = await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: body(MOCK_PASSWORD) });
    assert.equal(locked.status, 429);
    assert.equal(locked.body.code, 'RATE_LIMITED');
    assert.ok(Number(locked.retryAfter) > 0);
    // The e-mail route checks the same counter, and the password did not change xd
    assert.equal((await call('PATCH', '/api/me/email', { cookie: a, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: 'libre@correo.demo' } })).body.code, 'RATE_LIMITED');
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: MOCK_PASSWORD }, from: OUTSIDE })).status, 200);
    const doc = await login('DOC-MGE-00001', INSIDE);
    assert.equal((await call('PATCH', '/api/staff/me/password', { cookie: doc, from: INSIDE, body: body('mal') })).body.code, 'CURRENT_PASSWORD_WRONG');
  });

  it('password (scan F12): a verified current password ends the streak of wrong ones', async () => {
    const a = await login('paciente.demo@correo.demo', OUTSIDE);
    const body = (current: string, next: string) => ({ currentPassword: current, newPassword: next, confirmPassword: next });
    for (let i = 0; i < 4; i += 1) await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: body('mal', 'nueva-clave-1') });
    assert.equal((await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: body(MOCK_PASSWORD, 'nueva-clave-1') })).status, 204);
    for (let i = 0; i < 4; i += 1) assert.equal((await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: body('mal', 'nueva-clave-2') })).body.code, 'CURRENT_PASSWORD_WRONG');
    assert.equal((await call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: body('nueva-clave-1', 'nueva-clave-2') })).status, 204);
  });

  it('e-mail (scan F5): five changes that reach the uniqueness check per account, then RATE_LIMITED before any lookup', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    for (let i = 0; i < 5; i += 1) {
      const r = await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: i % 2 === 0 ? 'otro.demo@correo.demo' : `libre${i}@correo.demo` } });
      assert.ok(r.status === 409 || r.status === 200, `intento ${i}: ${r.status}`);
    }
    const limited = await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: 'otro.demo@correo.demo' } });
    assert.equal(limited.status, 429);
    assert.equal(limited.body.code, 'RATE_LIMITED');
  });

  it('password (scan F12, review): 20 parallel wrong current passwords verify only five; the rest are RATE_LIMITED without Argon2 work', async () => {
    const a = await login('paciente.demo@correo.demo', OUTSIDE);
    const before = verifyStats.calls;
    const replies = await Promise.all(Array.from({ length: 20 }, (_, i) => call('PATCH', '/api/me/password', { cookie: a, from: OUTSIDE, body: { currentPassword: `mal-${i}`, newPassword: 'nueva-clave-1', confirmPassword: 'nueva-clave-1' } })));
    assert.equal(replies.filter((r) => r.body.code === 'CURRENT_PASSWORD_WRONG').length, 5);
    assert.equal(replies.filter((r) => r.body.code === 'RATE_LIMITED').length, 15);
    assert.equal(verifyStats.calls - before, 5);
  });

  it('e-mail (scan F5, review): 20 parallel changes reach the uniqueness check at most five times', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    const replies = await Promise.all(Array.from({ length: 20 }, (_, i) => call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: i === 0 ? 'otro.demo@correo.demo' : `libre${i}@correo.demo` } })));
    assert.equal(replies.filter((r) => r.status === 200 || r.status === 409).length, 5);
    assert.equal(replies.filter((r) => r.body.code === 'RATE_LIMITED').length, 15);
  });

  it('e-mail (scan F5, review): a change whose current password is wrong does not use the e-mail budget', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    for (let i = 0; i < 3; i += 1) assert.equal((await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: 'mal', newEmail: 'otro.demo@correo.demo' } })).body.code, 'CURRENT_PASSWORD_WRONG');
    for (let i = 0; i < 5; i += 1) assert.equal((await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: 'otro.demo@correo.demo' } })).status, 409, `intento ${i}`);
    assert.equal((await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newEmail: 'otro.demo@correo.demo' } })).body.code, 'RATE_LIMITED');
  });

  it('key caps (scan F10, review): flooding the maps with fresh keys keeps a key that is at the limit', async () => {
    for (let i = 0; i < 5; i += 1) recordOwnChangeAttempt('password:victima');
    for (let i = 0; i <= 50000; i += 1) recordOwnChangeAttempt(`password:relleno-${i}`);
    assert.throws(() => assertOwnChangeAllowed('password:victima'), (e: unknown) => e instanceof AppError && e.code === 'RATE_LIMITED');
    for (let i = 0; i < 4; i += 1) await recordFailure(null, 'parcial.demo@correo.demo', OUTSIDE);
    for (let i = 0; i < 5; i += 1) await recordFailure(null, 'victima.demo@correo.demo', OUTSIDE);
    assert.ok((await accessLockRemainingMs('victima.demo@correo.demo', 5, 15)) > 0);
    for (let i = 0; i <= 50000; i += 1) await recordFailure(null, `relleno-${i}@correo.demo`, OUTSIDE);
    assert.ok((await accessLockRemainingMs('victima.demo@correo.demo', 5, 15)) > 0);
    await recordFailure(null, 'parcial.demo@correo.demo', OUTSIDE); // the partial streak of four survived the flood: the fifth failure locks xd
    assert.ok((await accessLockRemainingMs('parcial.demo@correo.demo', 5, 15)) > 0);
  });

  it('staff contact: only the two fields; any other field is 400', async () => {
    const c = await login('DOC-MGE-00001');
    assert.equal((await call('PATCH', '/api/staff/me/contact', { cookie: c, body: { contactEmail: 'a@b.mx', phone: '5512345678' } })).status, 204);
    for (const body of [{ contactEmail: 'a@b.mx', phone: null, identifier: 'DOC-MGE-00099' }, { contactEmail: 'a@b.mx', phone: null, name: 'X' }, { contactEmail: 'a@b.mx' }, { contactEmail: 5, phone: null }]) {
      assert.equal((await call('PATCH', '/api/staff/me/contact', { cookie: c, body })).body.code, 'VALIDATION_ERROR', JSON.stringify(body));
    }
    const rec = await login('REC-00001');
    assert.equal((await call('PATCH', '/api/staff/me/contact', { cookie: rec, body: { contactEmail: null, phone: null } })).body.code, 'FORBIDDEN_ROLE'); // only the doctor for now xd
  });
});

describe('forced password change (D-150; findings F1, F3, F28)', () => {
  const NEW = 'Clave-Nueva-2026';
  const change = (cookie: string, body: Record<string, string>, from = INSIDE) => call('PATCH', '/api/staff/me/password', { cookie, from, body });

  it('a flagged account signs in with mustChangePassword true and the flag is read on every request; unflagged accounts say false', async () => {
    await setMockMustChange('paciente.demo@correo.demo', true);
    const r = await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: MOCK_PASSWORD }, from: OUTSIDE });
    assert.equal(r.status, 200);
    assert.equal(r.body.mustChangePassword, true);
    const ok = await login('REC-00001');
    assert.equal((await call('GET', '/api/auth/session', { cookie: ok })).body.mustChangePassword, false);
    await setMockMustChange('REC-00001', true); // set after the session exists: the next request already sees it xd
    assert.equal((await call('GET', '/api/staff/doctor-agenda?doctorId=1&date=2030-01-07', { cookie: ok })).body.code, 'PASSWORD_CHANGE_REQUIRED');
  });

  it('a flagged session reaches only the session read, sign-out and the own password change; any other route is 403', async () => {
    await setMockMustChange('paciente.demo@correo.demo', true);
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    const refused = await call('GET', '/api/patients/1/appointments', { cookie: c, from: OUTSIDE });
    assert.equal(refused.status, 403);
    assert.equal(refused.body.code, 'PASSWORD_CHANGE_REQUIRED');
    assert.equal((await call('POST', '/api/appointments', { cookie: c, from: OUTSIDE, body: {} })).body.code, 'PASSWORD_CHANGE_REQUIRED');
    assert.equal((await call('PATCH', '/api/me/email', { cookie: c, from: OUTSIDE, body: {} })).body.code, 'PASSWORD_CHANGE_REQUIRED');
    assert.equal((await call('GET', '/api/auth/session', { cookie: c, from: OUTSIDE })).body.mustChangePassword, true);
    const ok = await call('PATCH', '/api/me/password', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newPassword: NEW, confirmPassword: NEW } });
    assert.equal(ok.status, 204);
    const after = await call('GET', '/api/patients/1/appointments', { cookie: c, from: OUTSIDE });
    assert.notEqual(after.body?.code, 'PASSWORD_CHANGE_REQUIRED');
    assert.equal((await call('GET', '/api/auth/session', { cookie: c, from: OUTSIDE })).body.mustChangePassword, false);
  });

  it('sign-out works while flagged', async () => {
    await setMockMustChange('REC-00001', true);
    const c = await login('REC-00001');
    assert.equal((await call('POST', '/api/auth/logout', { cookie: c })).status, 204);
    assert.equal((await call('GET', '/api/auth/session', { cookie: c })).status, 401);
  });

  it('spelling variants of a non-listed route never get through (trailing slash, case, double slash, encoded slash, query, HEAD)', async () => {
    await setMockMustChange('paciente.demo@correo.demo', true);
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    for (const path of ['/api/patients/1/appointments/', '/api/Patients/1/appointments', '/api//patients/1/appointments', '/api/patients%2F1/appointments', '/api/patients/1/appointments?x=1', '/api/me/email/', '/api/ME/email']) {
      const r = await call('GET', path, { cookie: c, from: OUTSIDE });
      assert.notEqual(r.status, 200, path);
      assert.ok(['PASSWORD_CHANGE_REQUIRED', 'NOT_FOUND', 'VALIDATION_ERROR'].includes(r.body?.code), `${path} ${JSON.stringify(r.body)}`);
    }
    // Variants of the listed routes are refused as well: only the exact pair passes xd
    for (const [method, path] of [['GET', '/api/auth/session/'], ['GET', '/api/AUTH/session'], ['PATCH', '/api/me/password/'], ['PATCH', '/api//me/password'], ['POST', '/api/auth/logout/']] as const) {
      const r = await call(method, path, { cookie: c, from: OUTSIDE, body: method === 'PATCH' ? {} : undefined });
      assert.equal(r.body?.code, 'PASSWORD_CHANGE_REQUIRED', `${method} ${path}`);
    }
    // A method that is not the listed one on a listed path is refused too xd
    assert.equal((await call('GET', '/api/me/password', { cookie: c, from: OUTSIDE })).body?.code, 'PASSWORD_CHANGE_REQUIRED');
  });

  it('the own change must differ from the current password and have at least 8 characters, checked before the verification', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    const same = await call('PATCH', '/api/me/password', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newPassword: MOCK_PASSWORD, confirmPassword: MOCK_PASSWORD } });
    assert.equal(same.body.code, 'VALIDATION_ERROR');
    const short = await call('PATCH', '/api/me/password', { cookie: c, from: OUTSIDE, body: { currentPassword: MOCK_PASSWORD, newPassword: '1234567', confirmPassword: '1234567' } });
    assert.equal(short.body.code, 'VALIDATION_ERROR');
    // A wrong current password with an invalid new one is still a validation error, and it did not count against the limiter xd
    const noCount = await call('PATCH', '/api/me/password', { cookie: c, from: OUTSIDE, body: { currentPassword: 'mal', newPassword: 'corta', confirmPassword: 'corta' } });
    assert.equal(noCount.body.code, 'VALIDATION_ERROR');
  });

  it('PATCH /api/staff/me/password: reception, cash desk and administration change their own and sign in with the new one', async () => {
    for (const access of ['REC-00001', 'CAJ-00001', 'ADM-00001']) {
      const c = await login(access);
      const r = await change(c, { currentPassword: MOCK_PASSWORD, newPassword: NEW, confirmPassword: NEW });
      assert.equal(r.status, 204, `${access} ${JSON.stringify(r.body)}`);
      assert.equal((await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD } })).body.code, 'LOGIN_FAILED');
      assert.equal((await call('POST', '/api/auth/login', { body: { access, password: NEW } })).status, 200);
    }
  });

  it('a patient is still refused on the staff route; a cashier from outside answers OUTSIDE_HOSPITAL_NETWORK', async () => {
    const pat = await login('paciente.demo@correo.demo', OUTSIDE);
    assert.equal((await change(pat, { currentPassword: MOCK_PASSWORD, newPassword: NEW, confirmPassword: NEW }, OUTSIDE)).status, 403);
    const caj = await login('CAJ-00001');
    const r = await change(caj, { currentPassword: MOCK_PASSWORD, newPassword: NEW, confirmPassword: NEW }, OUTSIDE);
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
  });

  it('a flagged cashier changes the password through the staff route and then works', async () => {
    await setMockMustChange('CAJ-00001', true);
    const c = await login('CAJ-00001');
    assert.equal((await call('GET', '/api/staff/cashier/sales', { cookie: c })).body.code, 'PASSWORD_CHANGE_REQUIRED');
    assert.equal((await change(c, { currentPassword: MOCK_PASSWORD, newPassword: NEW, confirmPassword: NEW })).status, 204);
    assert.notEqual((await call('GET', '/api/staff/cashier/sales', { cookie: c })).body?.code, 'PASSWORD_CHANGE_REQUIRED');
  });

  it('a forced change revokes the other sessions even when PASSWORD_REVOKE_OTHER_SESSIONS is off; a voluntary one then keeps them (review of D-150)', async () => {
    const saved = config.session.revokeOtherSessionsOnPasswordChange;
    config.session.revokeOtherSessionsOnPasswordChange = false;
    try {
      await setMockMustChange('REC-00001', true);
      const first = await login('REC-00001');
      const second = await login('REC-00001'); // someone else who saw the initial password xd
      assert.equal((await change(second, { currentPassword: MOCK_PASSWORD, newPassword: NEW, confirmPassword: NEW })).status, 204);
      assert.equal((await call('GET', '/api/auth/session', { cookie: first })).status, 401);
      assert.equal((await call('GET', '/api/auth/session', { cookie: second })).body.mustChangePassword, false);
      const third = await login('REC-00001', INSIDE, NEW);
      const NEWER = 'Clave-Mas-Nueva-2026';
      assert.equal((await change(third, { currentPassword: NEW, newPassword: NEWER, confirmPassword: NEWER })).status, 204);
      assert.equal((await call('GET', '/api/auth/session', { cookie: second })).status, 200);
    } finally {
      config.session.revokeOtherSessionsOnPasswordChange = saved;
    }
  });
});

describe('account states (CA-13, CA-29, CA-30, CA-33)', () => {
  it('the administrator deactivates a receptionist: the session dies, the sign-in says inactive, and reactivating brings the same identifier back', async () => {
    const admin = await login('ADM-00001');
    const rec2 = await login('REC-00002');
    const list = await call('GET', '/api/staff/admin/receptionist-accounts', { cookie: admin });
    assert.equal(list.status, 200);
    const target = list.body.find((a: { identifier: string }) => a.identifier === 'REC-00002');
    const off = await call('POST', `/api/staff/admin/receptionist-accounts/${target.accountId}/deactivate`, { cookie: admin, body: { reason: 'Prueba de baja' } });
    assert.equal(off.status, 200);
    assert.equal(off.body.isActive, false);
    assert.equal((await call('GET', '/api/auth/session', { cookie: rec2 })).status, 401);
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'REC-00002', password: MOCK_PASSWORD } })).body.code, 'ACCOUNT_INACTIVE');
    assert.equal((await call('POST', `/api/staff/admin/receptionist-accounts/${target.accountId}/deactivate`, { cookie: admin, body: { reason: 'otra vez' } })).body.code, 'ACCOUNT_STATE_UNCHANGED');
    assert.equal((await call('POST', `/api/staff/admin/receptionist-accounts/${target.accountId}/reactivate`, { cookie: admin, body: { reason: 'Prueba de alta' } })).body.isActive, true);
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'REC-00002', password: MOCK_PASSWORD } })).status, 200);
  });

  it('only the administrator uses the receptionist-account routes; a reason is required; a cashier is not a valid target', async () => {
    const rec = await login('REC-00001');
    assert.equal((await call('GET', '/api/staff/admin/receptionist-accounts', { cookie: rec })).body.code, 'FORBIDDEN_ROLE');
    const admin = await login('ADM-00001');
    assert.equal((await call('POST', '/api/staff/admin/receptionist-accounts/3/deactivate', { cookie: admin, body: { reason: '  ' } })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('POST', '/api/staff/admin/receptionist-accounts/5/deactivate', { cookie: admin, body: { reason: 'no' } })).body.code, 'ACCOUNT_ACTION_NOT_ALLOWED'); // account 5 is a cashier xd
    assert.equal((await call('POST', '/api/staff/admin/receptionist-accounts/6/deactivate', { cookie: admin, body: { reason: 'no' } })).body.code, 'ACCOUNT_ACTION_NOT_ALLOWED'); // the administrator xd
  });

  it('reception deactivates and reactivates a cashier by employee; a doctor without appointments is deactivated (D-116); a technician has no account', async () => {
    const rec = await login('REC-00001');
    assert.equal((await call('POST', '/api/staff/reception/staff/7/status', { cookie: rec, body: { active: false, reason: 'Baja del cajero' } })).body.isActive, false);
    assert.equal((await call('POST', '/api/staff/reception/staff/7/status', { cookie: rec, body: { active: true, reason: 'Alta del cajero' } })).body.isActive, true);
    assert.equal((await call('POST', '/api/staff/reception/staff/2/status', { cookie: rec, body: { active: false, reason: 'Baja del doctor' } })).body.isActive, false); // no pending appointments in the mock: the deactivation goes through (D-116) xd
    assert.equal((await call('POST', '/api/staff/reception/staff/99/status', { cookie: rec, body: { active: false, reason: 'x' } })).body.code, 'ACCOUNT_NOT_FOUND');
    assert.equal((await call('POST', '/api/staff/reception/staff/7/status', { cookie: rec, body: { active: 'si', reason: 'x' } })).body.code, 'VALIDATION_ERROR');
  });

  it('there is no self-deactivation route for a patient (CA-33)', async () => {
    const c = await login('paciente.demo@correo.demo', OUTSIDE);
    assert.equal((await call('POST', '/api/me/deactivate', { cookie: c, from: OUTSIDE, body: {} })).status, 404);
  });
});

describe('error mapping (CA-13, CA-19)', () => {
  it('the demo-actor numbers mean "the account of the session stopped being valid" after the cut-over: 401 SESSION_INVALID, not 500', () => {
    for (const number of [51016, 51022, 51040, 51037]) {
      const { status, body } = toApiError({ number });
      assert.equal(status, 401, String(number));
      assert.equal(body.code, 'SESSION_INVALID');
    }
  });
  it('the identity numbers map to their codes and unknown numbers stay 500', () => {
    assert.equal(toApiError({ number: 51075 }).body.code, 'SESSION_INVALID');
    assert.equal(toApiError({ number: 51076 }).body.code, 'ACCOUNT_INACTIVE');
    assert.equal(toApiError({ number: 51079 }).status, 403);
    assert.equal(toApiError({ number: 51082 }).body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal(toApiError({ number: 51083 }).body.code, 'INTERNAL_ERROR');
    assert.equal(toApiError(new AppError('RATE_LIMITED')).status, 429);
  });
});
