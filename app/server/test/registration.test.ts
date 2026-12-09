// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Registration of people in mock mode (SPEC-010, SPEC-011; routes/registration.ts): who creates which account (D-35, D-47), the technician and his laboratory
// (D-84), the patient registered by reception, and the public self-registration without enumeration of CURP or e-mail (PROVISIONAL). The SQL side is in
// espanol/DB/pruebas/prueba_registro_personas.sql and prueba_perfil_alta_paciente.sql. xd
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, beforeEach, describe, it } from 'node:test';

process.env.USE_MOCKS = 'true';
process.env.HOSPITAL_NETWORK_CIDRS = '10.0.0.0/8';
process.env.TRUSTED_PROXIES = '127.0.0.1/32, ::1/128';
process.env.APP_ORIGIN = 'http://localhost:3000';
process.env.SESSION_IDLE_MINUTES_STAFF = '';
process.env.SESSION_IDLE_MINUTES_PATIENT = '';

const { createApp } = await import('../app.js');
const { resetMockIdentity, MOCK_PASSWORD } = await import('../identityMock.js');
const reg = await import('../registrationMock.js');
const { resetMinorsMock } = await import('../minorsMock.js');
const { resetRegistrationLimiter, registrationLimits } = await import('../routes/registration.js');

const INSIDE = '10.1.1.5';
const OUTSIDE = '203.0.113.9';
const ORIGIN = 'http://localhost:3000';
let base = '';
let server: ReturnType<ReturnType<typeof createApp>['listen']>;
let ipCounter = 0;

before(async () => {
  server = createApp().listen(0);
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
});
after(() => {
  server.close();
  server.closeAllConnections?.();
});
beforeEach(() => {
  resetMockIdentity();
  reg.resetRegistrationMock();
  resetMinorsMock();
  resetRegistrationLimiter();
  ipCounter = 0;
});

interface Reply {
  status: number;
  body: any;
  headers: Headers;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE, Origin: ORIGIN };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, headers: res.headers };
}

async function login(access: string, from = INSIDE): Promise<string> {
  const res = await fetch(`${base}/api/auth/login`, { method: 'POST', headers: { 'Content-Type': 'application/json', Origin: ORIGIN, 'X-Forwarded-For': from }, body: JSON.stringify({ access, password: MOCK_PASSWORD }) });
  assert.equal(res.status, 200);
  return res.headers.get('set-cookie')!.split(';')[0]!;
}

const staff = (n: number, extra: Record<string, unknown> = {}) => ({
  firstName: 'Rita', lastNamePaternal: 'Mora', lastNameMaternal: 'Soto', curp: `MOSR800101MDFRRA0${n}`, employeeNumber: `EMP-7${n}`, hireDate: '2021-03-01', ...extra,
});
const patient = (n: number, extra: Record<string, unknown> = {}) => ({
  firstName: 'Pablo', lastNamePaternal: 'Rey', lastNameMaternal: 'Lara', birthDate: '1988-04-12', curp: `RELP880412HDFRRA0${n}`, gender: 'male', phone: '55 1234 5678', ...extra,
});
const self = (n: number, extra: Record<string, unknown> = {}) => ({
  firstName: 'Sara', lastNamePaternal: 'Nava', lastNameMaternal: 'Paz', birthDate: '1992-09-30', curp: `NAPS920930MDFRRA0${n}`, email: `sara${n}@correo.demo`,
  password: 'una-clave-larga-123', confirmPassword: 'una-clave-larga-123', gender: 'female', ...extra,
});
// A new address for every call, so the per-address limit does not hide what a test checks xd
const fresh = () => `198.51.100.${(ipCounter += 1)}`;

describe('staff registration: who creates which account (D-35, D-47)', () => {
  it('reception creates a receptionist and a cashier: identifier from the system, password shown once, not cached', async () => {
    const rec = await login('REC-00001');
    const a = await call('POST', '/api/staff/registration/receptionists', { cookie: rec, body: staff(1) });
    assert.equal(a.status, 201, JSON.stringify(a.body));
    assert.match(a.body.identifier, /^REC-\d{5}$/);
    assert.equal(a.body.role, 'receptionist');
    assert.ok(a.body.initialPassword.length >= 16);
    assert.equal(a.headers.get('cache-control'), 'no-store');
    const c = await call('POST', '/api/staff/registration/cashiers', { cookie: rec, body: staff(2) });
    assert.equal(c.status, 201);
    assert.match(c.body.identifier, /^CAJ-\d{5}$/);
    assert.equal(c.body.role, 'cashier');
  });

  it('the administrator creates receptionists only (D-47): a cashier is refused', async () => {
    const adm = await login('ADM-00001');
    const ok = await call('POST', '/api/staff/registration/receptionists', { cookie: adm, body: staff(3) });
    assert.equal(ok.status, 201);
    const no = await call('POST', '/api/staff/registration/cashiers', { cookie: adm, body: staff(4) });
    assert.equal(no.status, 403);
    assert.equal(no.body.code, 'FORBIDDEN_ROLE');
  });

  it('nobody creates an administrator or changes a role: the role comes from the route, never from the body', async () => {
    const rec = await login('REC-00001');
    assert.equal((await call('POST', '/api/staff/registration/administrators', { cookie: rec, body: staff(5) })).status, 404);
    const r = await call('POST', '/api/staff/registration/receptionists', { cookie: rec, body: staff(5, { role: 'administrator', codigo_rol: 'administrator' }) });
    assert.equal(r.status, 201);
    assert.equal(r.body.role, 'receptionist');
    assert.match(r.body.identifier, /^REC-/);
  });

  it('cashier, doctor and patient are refused on every staff registration route; no session is 401', async () => {
    const paths = ['receptionists', 'cashiers', 'technicians', 'patients'];
    for (const acc of ['CAJ-00001', 'DOC-MGE-00001']) {
      const c = await login(acc);
      for (const p of paths) {
        const r = await call('POST', `/api/staff/registration/${p}`, { cookie: c, body: {} });
        assert.equal(r.status, 403, `${acc} ${p}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
    const pat = await login('paciente.demo@correo.demo', OUTSIDE);
    const r = await call('POST', '/api/staff/registration/patients', { cookie: pat, from: OUTSIDE, body: patient(1) });
    assert.equal(r.status, 403);
    for (const p of paths) assert.equal((await call('POST', `/api/staff/registration/${p}`, { body: {} })).status, 401);
    const adm = await login('ADM-00001');
    for (const p of ['technicians', 'patients']) assert.equal((await call('POST', `/api/staff/registration/${p}`, { cookie: adm, body: {} })).body.code, 'FORBIDDEN_ROLE');
  });

  it('outside the hospital network every route answers OUTSIDE_HOSPITAL_NETWORK even with a valid session (D-41)', async () => {
    const rec = await login('REC-00001');
    for (const p of ['receptionists', 'cashiers', 'technicians', 'patients']) {
      const r = await call('POST', `/api/staff/registration/${p}`, { cookie: rec, from: OUTSIDE, body: staff(6) });
      assert.equal(r.status, 403, p);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    }
  });

  it('repeated CURP or employee number is STAFF_DUPLICATE; bad values are 400 and nothing is created', async () => {
    const rec = await login('REC-00001');
    await call('POST', '/api/staff/registration/cashiers', { cookie: rec, body: staff(7) });
    for (const dup of [{ employeeNumber: 'EMP-99' }, { curp: 'MOSR800101MDFRRA08' }]) {
      const r = await call('POST', '/api/staff/registration/cashiers', { cookie: rec, body: staff(7, dup) });
      assert.equal(r.status, 409);
      assert.equal(r.body.code, 'STAFF_DUPLICATE');
    }
    for (const bad of [{ curp: 'corta' }, { hireDate: '2999-01-01' }, { hireDate: '2026-02-30' }, { firstName: '' }, { employeeNumber: 'x'.repeat(21) }, { contactEmail: 'no' }, { phone: 'abc' }]) {
      assert.equal((await call('POST', '/api/staff/registration/cashiers', { cookie: rec, body: staff(9, bad) })).status, 400, JSON.stringify(bad));
    }
    assert.equal((await call('POST', '/api/staff/registration/cashiers', { cookie: rec, body: [] })).status, 400);
  });
});

describe('technician registration (D-33, D-84)', () => {
  it('a technician is a staff record without account or password, in the general laboratory or in the one of a specialty', async () => {
    const rec = await login('REC-00001');
    const g = await call('POST', '/api/staff/registration/technicians', { cookie: rec, body: staff(1, { laboratory: 'general', qualificationNote: 'Toma de muestras' }) });
    assert.equal(g.status, 201, JSON.stringify(g.body));
    assert.equal(g.body.laboratory, 'Laboratorio de Servicios generales');
    assert.equal(g.body.laboratoryId, null);
    assert.equal(g.body.initialPassword, undefined);
    assert.equal(g.body.identifier, undefined);
    const s = await call('POST', '/api/staff/registration/technicians', { cookie: rec, body: staff(2, { laboratory: 'specialty', specialtyId: 4 }) });
    assert.equal(s.status, 201);
    assert.equal(s.body.laboratory, 'Laboratorio de Cardiología');
    assert.equal(s.body.laboratoryId, 4);
  });

  it('the laboratory must match: general with a specialty, specialty without one, general medicine and an unknown specialty are 422', async () => {
    const rec = await login('REC-00001');
    const cases: Array<Record<string, unknown>> = [
      { laboratory: 'general', specialtyId: 4 }, { laboratory: 'specialty' }, { laboratory: 'specialty', specialtyId: 1 }, { laboratory: 'specialty', specialtyId: 999 },
    ];
    for (const c of cases) {
      const r = await call('POST', '/api/staff/registration/technicians', { cookie: rec, body: staff(3, c) });
      assert.equal(r.status, 422, JSON.stringify(c));
      assert.equal(r.body.code, 'TECHNICIAN_LABORATORY_INVALID');
    }
    for (const c of [{}, { laboratory: 'otro' }, { laboratory: 'specialty', specialtyId: 'x' }, { laboratory: 'general', qualificationNote: 'x'.repeat(301) }]) {
      assert.equal((await call('POST', '/api/staff/registration/technicians', { cookie: rec, body: staff(3, c) })).status, 400, JSON.stringify(c));
    }
  });
});

describe('patient registered by reception', () => {
  it('without account there is no password; with a login e-mail the account is created and the password is shown once', async () => {
    const rec = await login('REC-00001');
    const a = await call('POST', '/api/staff/registration/patients', { cookie: rec, body: patient(1) });
    assert.equal(a.status, 201, JSON.stringify(a.body));
    assert.equal(a.body.hasAccount, false);
    assert.equal(a.body.initialPassword, null);
    const b = await call('POST', '/api/staff/registration/patients', { cookie: rec, body: patient(2, { loginEmail: 'pablo2@correo.demo' }) });
    assert.equal(b.status, 201);
    assert.equal(b.body.hasAccount, true);
    assert.ok(b.body.initialPassword.length >= 16);
    assert.equal(b.headers.get('cache-control'), 'no-store');
  });

  it('reception sees the distinct codes: under 18, account exists, former minor, already registered, e-mail taken', async () => {
    const rec = await login('REC-00001');
    const code = async (extra: Record<string, unknown>) => (await call('POST', '/api/staff/registration/patients', { cookie: rec, body: patient(3, extra) })).body.code;
    assert.equal(await code({ birthDate: '2015-01-01' }), 'REGISTRATION_UNDER_18');
    assert.equal(await code({ curp: reg.MOCK_CURP_WITH_ACCOUNT }), 'CURP_TAKEN');
    assert.equal(await code({ curp: reg.MOCK_CURP_FORMER_MINOR }), 'CURP_FORMER_LINKED_MINOR');
    assert.equal(await code({ curp: reg.MOCK_CURP_WITHOUT_ACCOUNT }), 'PATIENT_ALREADY_REGISTERED');
    assert.equal(await code({ loginEmail: reg.MOCK_EMAIL_TAKEN }), 'EMAIL_TAKEN');
    assert.equal(await code({ gender: 'x' }), 'VALIDATION_ERROR');
    assert.equal(await code({ birthDate: '2999-01-01' }), 'VALIDATION_ERROR');
  });
});

describe('public self-registration without enumeration (PROVISIONAL)', () => {
  it('a valid adult registers: 201, no session cookie, no ids and no hash in the answer', async () => {
    const r = await call('POST', '/api/auth/register', { from: fresh(), body: self(1) });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.deepEqual(r.body, { registered: true });
    assert.equal(r.headers.get('set-cookie'), null);
  });

  it('CURP taken, former linked minor and e-mail taken keep their distinct answers (D-60, D-68; CA-02, CA-03)', async () => {
    const a = await call('POST', '/api/auth/register', { from: fresh(), body: self(2, { curp: reg.MOCK_CURP_WITH_ACCOUNT }) });
    assert.equal(a.status, 409);
    assert.equal(a.body.code, 'CURP_TAKEN');
    const f = await call('POST', '/api/auth/register', { from: fresh(), body: self(2, { curp: reg.MOCK_CURP_FORMER_MINOR }) });
    assert.equal(f.status, 409);
    assert.equal(f.body.code, 'CURP_FORMER_LINKED_MINOR');
    assert.match(f.body.message, /active su cuenta/i);
    const m = await call('POST', '/api/auth/register', { from: fresh(), body: self(2, { email: reg.MOCK_EMAIL_TAKEN }) });
    assert.equal(m.status, 409);
    assert.equal(m.body.code, 'EMAIL_TAKEN');
  });

  it('a record registered by reception without account has its own answer, "ya está registrado, acuda a recepción" (D-137, P17); a CURP of a minor with guardian keeps the generic one', async () => {
    const own = await call('POST', '/api/auth/register', { from: fresh(), body: self(2, { curp: reg.MOCK_CURP_WITHOUT_ACCOUNT }) });
    assert.equal(own.status, 409);
    assert.equal(own.body.code, 'CURP_RECORD_WITHOUT_ACCOUNT');
    assert.match(own.body.message, /acuda a recepción/i);
    assert.match(own.body.message, /identificación oficial/i);
    const minor = await call('POST', '/api/auth/register', { from: fresh(), body: self(2, { curp: reg.MOCK_CURP_LINKED_MINOR }) });
    assert.equal(minor.status, 409);
    assert.equal(minor.body.code, 'REGISTRATION_NOT_AVAILABLE');
    assert.equal(minor.headers.get('retry-after'), null);
    const text = JSON.stringify(minor.body).toLowerCase();
    assert.ok(!text.includes('curp') && !text.includes('correo'));
  });

  it('the CURP of a record that reception created WITHOUT an account is CURP_RECORD_WITHOUT_ACCOUNT, and one created WITH an account is CURP_TAKEN (D-137; as the database, 51063 and 51060)', async () => {
    const rec = await login('REC-00001');
    const noAccount = patient(6); // no loginEmail: no account
    assert.equal((await call('POST', '/api/staff/registration/patients', { cookie: rec, body: noAccount })).status, 201);
    const own = await call('POST', '/api/auth/register', { from: fresh(), body: self(6, { curp: noAccount.curp }) });
    assert.equal(own.status, 409);
    assert.equal(own.body.code, 'CURP_RECORD_WITHOUT_ACCOUNT');
    assert.match(own.body.message, /acuda a recepción/i);
    const withAccount = patient(7, { loginEmail: 'pablo7@correo.demo' });
    assert.equal((await call('POST', '/api/staff/registration/patients', { cookie: rec, body: withAccount })).status, 201);
    const taken = await call('POST', '/api/auth/register', { from: fresh(), body: self(7, { curp: withAccount.curp }) });
    assert.equal(taken.status, 409);
    assert.equal(taken.body.code, 'CURP_TAKEN');
  });

  it('a second registration with the CURP just registered is the same answer', async () => {
    assert.equal((await call('POST', '/api/auth/register', { from: fresh(), body: self(3) })).status, 201);
    const again = await call('POST', '/api/auth/register', { from: fresh(), body: self(3, { email: 'otro3@correo.demo' }) });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'CURP_TAKEN');
  });

  it('a submitted birth date under 18 is the caller\'s own input and answers REGISTRATION_UNDER_18; bad input is 400', async () => {
    assert.equal((await call('POST', '/api/auth/register', { from: fresh(), body: self(4, { birthDate: '2015-01-01' }) })).body.code, 'REGISTRATION_UNDER_18');
    for (const bad of [{ confirmPassword: 'otra' }, { password: '', confirmPassword: '' }, { password: 'corta', confirmPassword: 'corta' }, { curp: 'corta' }, { email: 'sin-arroba' }, { birthDate: '2999-01-01' }, { gender: 'x' }, { phone: 'abc' }, { firstName: '' }]) {
      assert.equal((await call('POST', '/api/auth/register', { from: fresh(), body: self(5, bad) })).status, 400, JSON.stringify(bad));
    }
  });

  it('attempts per CURP are limited and the limit answers alike whether the CURP exists or not', async () => {
    const limit = registrationLimits.perValue;
    const run = async (curp: string) => {
      let last!: Reply;
      for (let i = 0; i <= limit; i += 1) last = await call('POST', '/api/auth/register', { from: fresh(), body: self(6, { curp, email: `x${i}${curp}@correo.demo` }) });
      return last;
    };
    const existing = await run(reg.MOCK_CURP_WITH_ACCOUNT);
    const unknown = await run('ZZZZ900101HDFRRA06');
    for (const r of [existing, unknown]) {
      assert.equal(r.status, 429);
      assert.equal(r.body.code, 'RATE_LIMITED');
      assert.ok(Number(r.headers.get('retry-after')) > 0);
    }
    assert.deepEqual(existing.body, unknown.body);
  });

  it('attempts per e-mail are limited, and per address too', async () => {
    const limit = registrationLimits.perValue;
    let last!: Reply;
    for (let i = 0; i <= limit; i += 1) last = await call('POST', '/api/auth/register', { from: fresh(), body: self(7, { curp: `NAPS920930MDFRRB${i}1`, email: reg.MOCK_EMAIL_TAKEN }) });
    assert.equal(last.status, 429);
    const ip = fresh();
    for (let i = 0; i < registrationLimits.perAddress; i += 1) await call('POST', '/api/auth/register', { from: ip, body: self(8, { curp: `NAPS920930MDFRRC${i % 10}1`, email: `e${i}@correo.demo` }) });
    assert.equal((await call('POST', '/api/auth/register', { from: ip, body: self(8, { email: 'otro@correo.demo' }) })).status, 429);
  });

  it('addresses of one IPv6 /64 share a bucket', async () => {
    for (let i = 0; i < registrationLimits.perAddress; i += 1) await call('POST', '/api/auth/register', { from: `2001:db8:1:2::${i + 1}`, body: self(8, { curp: `NAPS920930MDFRRD${i % 10}1`, email: `v${i}@correo.demo` }) });
    const r = await call('POST', '/api/auth/register', { from: '2001:db8:1:2:ffff::9', body: self(8, { email: 'v-otro@correo.demo' }) });
    assert.equal(r.status, 429);
  });

  it('a request from another origin is refused before the body is read (CSRF)', async () => {
    const res = await fetch(`${base}/api/auth/register`, { method: 'POST', headers: { 'Content-Type': 'application/json', Origin: 'http://evil.example', 'X-Forwarded-For': fresh() }, body: JSON.stringify(self(9)) });
    assert.equal(res.status, 403);
  });
});

describe('former minor: lookup and activation (D-137; 041)', () => {
  const LOOKUP = '/api/auth/former-minor/lookup';
  const ACTIVATE = '/api/auth/former-minor/activate';
  const look = (curp: string) => call('POST', LOOKUP, { from: fresh(), body: { curp } });

  it('the lookup gives each of the five outcomes and the name and birth date only when eligible', async () => {
    const eligible = await look(reg.MOCK_CURP_FORMER_MINOR);
    assert.equal(eligible.status, 200);
    assert.equal(eligible.body.outcome, 'eligible');
    assert.ok(eligible.body.fullName && eligible.body.birthDate);
    assert.equal((await look('ZZZZ000101HDFRRA00')).body.outcome, 'no_record');
    assert.equal((await look(reg.MOCK_CURP_WITH_ACCOUNT)).body.outcome, 'account_exists');
    assert.equal((await look(reg.MOCK_CURP_LINKED_MINOR)).body.outcome, 'under_18');
    const never = await look(reg.MOCK_CURP_WITHOUT_ACCOUNT);
    assert.equal(never.body.outcome, 'never_linked');
    assert.deepEqual(Object.keys(never.body), ['outcome']);
  });

  it('activation creates the account (201), keeps the chosen password without a forced change, and a second one is 409 FORMER_MINOR_NOT_ELIGIBLE', async () => {
    const body = { curp: reg.MOCK_CURP_FORMER_MINOR, email: 'fabiola@correo.demo', password: 'una-clave-larga-123', confirmPassword: 'una-clave-larga-123' };
    const r = await call('POST', ACTIVATE, { from: fresh(), body });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.registered, true);
    const again = await call('POST', ACTIVATE, { from: fresh(), body: { ...body, email: 'otra@correo.demo' } });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'FORMER_MINOR_NOT_ELIGIBLE');
  });

  it('a taken e-mail is 409 EMAIL_TAKEN', async () => {
    const r = await call('POST', ACTIVATE, { from: fresh(), body: { curp: reg.MOCK_CURP_FORMER_MINOR, email: reg.MOCK_EMAIL_TAKEN, password: 'una-clave-larga-123', confirmPassword: 'una-clave-larga-123' } });
    assert.equal(r.status, 409);
    assert.equal(r.body.code, 'EMAIL_TAKEN');
  });

  it('the address limiter stops repeated lookups with 429 RATE_LIMITED', async () => {
    const from = fresh();
    // A different valid CURP on every attempt, so the per-CURP limit never fires first and only the per-address one can answer 429 xd
    const lookup = (i: number) => call('POST', LOOKUP, { from, body: { curp: `ZZZZ050101HDFRRN${String.fromCharCode(65 + i)}0` } });
    assert.ok(registrationLimits.perAddress < 26);
    for (let i = 0; i < registrationLimits.perAddress; i++) assert.notEqual((await lookup(i)).status, 429, `attempt ${i + 1}`);
    assert.equal((await lookup(registrationLimits.perAddress)).status, 429);
  });
});

describe('reception enables the portal of an existing record (D-137; 041)', () => {
  const path = (id: number) => `/api/staff/reception/patients/${id}/portal-access`;

  it('the receptionist gets a temporary password once, no-store, and the account must change it at its first sign-in', async () => {
    const cookie = await login('REC-00001');
    const r = await call('POST', path(7), { cookie, body: { loginEmail: 'sinc@correo.demo' } });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.headers.get('cache-control'), 'no-store');
    assert.deepEqual(Object.keys(r.body).sort(), ['fullName', 'loginEmail', 'patientId', 'temporaryPassword']);
    const signIn = await call('POST', '/api/auth/login', { from: fresh(), body: { access: 'sinc@correo.demo', password: r.body.temporaryPassword } });
    assert.equal(signIn.status, 200);
    assert.equal(signIn.body.mustChangePassword, true);
    const again = await call('POST', path(7), { cookie, body: { loginEmail: 'otro@correo.demo' } });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'PORTAL_ACCESS_NOT_ALLOWED');
  });

  it('the cashier is 403, a former linked minor is CURP_FORMER_LINKED_MINOR and an unknown record is PATIENT_RECORD_NOT_FOUND', async () => {
    assert.equal((await call('POST', path(7), { cookie: await login('CAJ-00001'), body: { loginEmail: 'x@correo.demo' } })).status, 403);
    const cookie = await login('REC-00001');
    assert.equal((await call('POST', path(8), { cookie, body: { loginEmail: 'x@correo.demo' } })).body.code, 'CURP_FORMER_LINKED_MINOR');
    assert.equal((await call('POST', path(999), { cookie, body: { loginEmail: 'x@correo.demo' } })).body.code, 'PATIENT_RECORD_NOT_FOUND');
  });
});
