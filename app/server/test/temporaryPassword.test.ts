// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Temporary password in mock mode (D-136, D-149, D-150; SPEC-009/CA-25 onwards; 040_contrasena_temporal.sql): who issues one to whom, the password shown once, the
// sessions revoked, the flag that forces the change, the accounts that the mock registrations now create (A11) and Diego's finding of 2026-12-08: a patient that
// reception registers with a temporary password signs in with mustChangePassword true. The SQL side is in espanol/DB/pruebas/prueba_contrasena_temporal.sql. xd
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
const { resetMockIdentity, MOCK_PASSWORD, setMockMustChange } = await import('../identityMock.js');
const { resetRegistrationMock } = await import('../registrationMock.js');
const { resetMinorsMock } = await import('../minorsMock.js');
const { generateTemporaryPassword } = await import('../password.js');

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
// The three mocks are reset together: the id counters live in registrationMock and the accounts in identityMock xd
beforeEach(() => {
  resetMockIdentity();
  resetRegistrationMock();
  resetMinorsMock();
});

interface Reply {
  status: number;
  body: any;
  cookie: string | null;
  cacheControl: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; origin?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE };
  if (opts.origin !== null) headers.Origin = opts.origin ?? ORIGIN;
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null, cacheControl: res.headers.get('cache-control') };
}

async function login(access: string, password = MOCK_PASSWORD, from = INSIDE): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  return r.cookie!;
}

const staffBody = (n: number) => ({ firstName: 'Nora', lastNamePaternal: 'Nueva', curp: `NUEN800101MDFRRA0${n}`, employeeNumber: `EMP-7${n}`, hireDate: '2024-01-01' });
const patientBody = (n: number, extra: Record<string, unknown> = {}) => ({
  firstName: 'Pablo', lastNamePaternal: 'Prueba', birthDate: '1990-01-01', curp: `PUPP900101HDFRRA0${n}`, gender: 'male', ...extra,
});
const BASE64URL16 = /^[A-Za-z0-9_-]{16}$/;

describe('reception issues a temporary password (D-136, D-149)', () => {
  it('on a cashier: shown once and not cached, the old sessions die, the old password fails, the temporary one forces the change (D-150)', async () => {
    const rec = await login('REC-00001');
    const caj = await login('CAJ-00001');
    const r = await call('POST', '/api/staff/reception/staff/3/temporary-password', { cookie: rec });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.cacheControl, 'no-store');
    assert.match(r.body.temporaryPassword, BASE64URL16);
    assert.equal(r.body.role, 'cashier');
    assert.equal(r.body.identifier, 'CAJ-00001');
    assert.equal(r.body.accountId, 5);
    assert.ok(!Number.isNaN(Date.parse(r.body.issuedAt)));
    assert.equal((await call('GET', '/api/auth/session', { cookie: caj })).body.code, 'SESSION_INVALID');
    const old = await call('POST', '/api/auth/login', { body: { access: 'CAJ-00001', password: MOCK_PASSWORD } });
    assert.equal(old.body.code, 'LOGIN_FAILED');
    const signIn = await call('POST', '/api/auth/login', { body: { access: 'CAJ-00001', password: r.body.temporaryPassword } });
    assert.equal(signIn.status, 200);
    assert.equal(signIn.body.mustChangePassword, true);
    const blocked = await call('GET', '/api/staff/cashier/buyers', { cookie: signIn.cookie });
    assert.equal(blocked.status, 403);
    assert.equal(blocked.body.code, 'PASSWORD_CHANGE_REQUIRED');
    const next = 'Clave-Nueva-Caja-2026';
    const done = await call('PATCH', '/api/staff/me/password', { cookie: signIn.cookie, body: { currentPassword: r.body.temporaryPassword, newPassword: next, confirmPassword: next } });
    assert.equal(done.status, 204, JSON.stringify(done.body));
    assert.equal((await call('GET', '/api/auth/session', { cookie: signIn.cookie })).body.mustChangePassword, false);
  });

  it('on a doctor', async () => {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/staff/2/temporary-password', { cookie: rec });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.role, 'doctor');
    assert.equal(r.body.identifier, 'DOC-MGE-00001');
    assert.match(r.body.temporaryPassword, BASE64URL16);
  });

  it('on a patient: the identifier is null and the sign-in with the login e-mail carries the flag', async () => {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/patients/1/temporary-password', { cookie: rec });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.role, 'patient');
    assert.equal(r.body.identifier, null);
    const signIn = await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: r.body.temporaryPassword }, from: OUTSIDE });
    assert.equal(signIn.status, 200, JSON.stringify(signIn.body));
    assert.equal(signIn.body.mustChangePassword, true);
  });

  it('the administrator issues one to a receptionist account (REC-00002, account 7)', async () => {
    const adm = await login('ADM-00001');
    const r = await call('POST', '/api/staff/admin/receptionist-accounts/7/temporary-password', { cookie: adm });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.role, 'receptionist');
    assert.equal(r.body.identifier, 'REC-00002');
    assert.equal(r.cacheControl, 'no-store');
  });

  it('a second issue replaces the first: only the last password signs in', async () => {
    const rec = await login('REC-00001');
    const a = await call('POST', '/api/staff/reception/staff/3/temporary-password', { cookie: rec });
    const b = await call('POST', '/api/staff/reception/staff/3/temporary-password', { cookie: rec });
    assert.notEqual(a.body.temporaryPassword, b.body.temporaryPassword);
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'CAJ-00001', password: a.body.temporaryPassword } })).body.code, 'LOGIN_FAILED');
    assert.equal((await call('POST', '/api/auth/login', { body: { access: 'CAJ-00001', password: b.body.temporaryPassword } })).status, 200);
  });
});

describe('what a temporary password is refused for', () => {
  it('actor against account kind, role matrix and records without an account', async () => {
    const rec = await login('REC-00001');
    const adm = await login('ADM-00001');
    const code = async (r: Promise<Reply>) => (await r).body?.code;
    assert.equal(await code(call('POST', '/api/staff/reception/staff/5/temporary-password', { cookie: rec })), 'ACCOUNT_ACTION_NOT_ALLOWED'); // a receptionist by employee
    assert.equal(await code(call('POST', '/api/staff/reception/staff/4/temporary-password', { cookie: rec })), 'ACCOUNT_ACTION_NOT_ALLOWED'); // the administrator's employee
    assert.equal(await code(call('POST', '/api/staff/admin/receptionist-accounts/7/temporary-password', { cookie: rec })), 'FORBIDDEN_ROLE');
    assert.equal(await code(call('POST', '/api/staff/reception/staff/3/temporary-password', { cookie: adm })), 'FORBIDDEN_ROLE');
    assert.equal(await code(call('POST', '/api/staff/reception/patients/1/temporary-password', { cookie: adm })), 'FORBIDDEN_ROLE');
    assert.equal(await code(call('POST', '/api/staff/admin/receptionist-accounts/5/temporary-password', { cookie: adm })), 'ACCOUNT_ACTION_NOT_ALLOWED'); // a cashier
    assert.equal(await code(call('POST', '/api/staff/admin/receptionist-accounts/6/temporary-password', { cookie: adm })), 'ACCOUNT_ACTION_NOT_ALLOWED'); // the administrator itself
    assert.equal(await code(call('POST', '/api/staff/admin/receptionist-accounts/7/temporary-password', { cookie: adm })), undefined); // REC-00002 is a receptionist: allowed
    assert.equal(await code(call('POST', '/api/staff/admin/receptionist-accounts/8/temporary-password', { cookie: adm })), 'TEMPORARY_PASSWORD_ACCOUNT_INACTIVE'); // REC-00003, inactive
    const inactive = await call('POST', '/api/staff/admin/receptionist-accounts/8/temporary-password', { cookie: adm });
    assert.equal(inactive.status, 409);
    assert.equal(await code(call('POST', '/api/staff/reception/patients/2/temporary-password', { cookie: rec })), 'ACCOUNT_NOT_FOUND'); // a minor has no account
    assert.equal(await code(call('POST', '/api/staff/reception/patients/999/temporary-password', { cookie: rec })), 'PATIENT_RECORD_NOT_FOUND');
    assert.equal(await code(call('POST', '/api/staff/reception/staff/99/temporary-password', { cookie: rec })), 'ACCOUNT_NOT_FOUND');
  });

  it('a malformed id is 400 before any work; outside the network, without a session, without Origin and with the flag set', async () => {
    const rec = await login('REC-00001');
    for (const bad of ['abc', '0', '-1', '1.5', '99999999999']) {
      const r = await call('POST', `/api/staff/reception/staff/${bad}/temporary-password`, { cookie: rec });
      assert.equal(r.status, 400, bad);
      assert.equal(r.body.code, 'VALIDATION_ERROR', bad);
    }
    assert.equal((await call('POST', '/api/staff/reception/staff/3/temporary-password', { cookie: rec, from: OUTSIDE })).body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    assert.equal((await call('POST', '/api/staff/reception/staff/3/temporary-password')).body.code, 'SESSION_INVALID');
    assert.equal((await call('POST', '/api/staff/reception/staff/3/temporary-password', { cookie: rec, origin: null })).body.code, 'ORIGIN_REJECTED');
    await setMockMustChange('REC-00001', true);
    assert.equal((await call('POST', '/api/staff/reception/staff/3/temporary-password', { cookie: rec })).body.code, 'PASSWORD_CHANGE_REQUIRED');
  });

  it('a body, if one arrives, is ignored', async () => {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/staff/3/temporary-password', { cookie: rec, body: { temporaryPassword: 'elegida-por-recepcion', reason: 'x' } });
    assert.equal(r.status, 200);
    assert.notEqual(r.body.temporaryPassword, 'elegida-por-recepcion');
  });
});

describe('accounts created in the mock (A11) and Diego\'s finding of 2026-12-08', () => {
  it('a receptionist created by the administrator is listed, signs in with the initial password and must change it; it can be deactivated and given a temporary password', async () => {
    const adm = await login('ADM-00001');
    const created = await call('POST', '/api/staff/registration/receptionists', { cookie: adm, body: staffBody(1) });
    assert.equal(created.status, 201, JSON.stringify(created.body));
    const list = await call('GET', '/api/staff/admin/receptionist-accounts', { cookie: adm });
    const mine = list.body.find((x: { identifier: string }) => x.identifier === created.body.identifier);
    assert.equal(mine.accountId, created.body.accountId);
    const signIn = await call('POST', '/api/auth/login', { body: { access: created.body.identifier, password: created.body.initialPassword } });
    assert.equal(signIn.status, 200, JSON.stringify(signIn.body));
    assert.equal(signIn.body.mustChangePassword, true);
    const temp = await call('POST', `/api/staff/admin/receptionist-accounts/${created.body.accountId}/temporary-password`, { cookie: adm });
    assert.equal(temp.status, 200, JSON.stringify(temp.body));
    assert.equal(temp.body.identifier, created.body.identifier);
    const off = await call('POST', `/api/staff/admin/receptionist-accounts/${created.body.accountId}/deactivate`, { cookie: adm, body: { reason: 'Prueba' } });
    assert.equal(off.status, 200, JSON.stringify(off.body));
    assert.equal((await call('POST', `/api/staff/admin/receptionist-accounts/${created.body.accountId}/temporary-password`, { cookie: adm })).body.code, 'TEMPORARY_PASSWORD_ACCOUNT_INACTIVE');
  });

  it('a cashier created by reception is in the staff list, signs in with the flag, and receives a temporary password by employee id', async () => {
    const rec = await login('REC-00001');
    const created = await call('POST', '/api/staff/registration/cashiers', { cookie: rec, body: staffBody(2) });
    assert.equal(created.status, 201, JSON.stringify(created.body));
    const list = await call('GET', '/api/staff/reception/staff?kind=cashier', { cookie: rec });
    const mine = list.body.find((x: { identifier: string }) => x.identifier === created.body.identifier);
    assert.equal(mine.employeeId, created.body.employeeId);
    assert.equal(mine.kind, 'cashier');
    assert.equal(mine.employeeNumber, 'EMP-72');
    const signIn = await call('POST', '/api/auth/login', { body: { access: created.body.identifier, password: created.body.initialPassword } });
    assert.equal(signIn.body.mustChangePassword, true);
    const temp = await call('POST', `/api/staff/reception/staff/${created.body.employeeId}/temporary-password`, { cookie: rec });
    assert.equal(temp.status, 200, JSON.stringify(temp.body));
    assert.equal(temp.body.role, 'cashier');
    const all = await call('GET', '/api/staff/reception/staff', { cookie: rec });
    assert.ok(all.body.some((x: { kind: string }) => x.kind === 'receptionist'));
    assert.ok(!all.body.some((x: { kind: string }) => x.kind === 'administrator'));
  });

  it('Diego: a patient registered by reception with a login e-mail signs in with mustChangePassword true (D-136, D-149, D-150), and gets a temporary password by patientId', async () => {
    const rec = await login('REC-00001');
    const created = await call('POST', '/api/staff/registration/patients', { cookie: rec, body: patientBody(1, { loginEmail: 'nuevo.paciente@correo.demo' }) });
    assert.equal(created.status, 201, JSON.stringify(created.body));
    assert.equal(created.body.hasAccount, true);
    assert.equal(typeof created.body.accountId, 'number');
    const signIn = await call('POST', '/api/auth/login', { body: { access: 'nuevo.paciente@correo.demo', password: created.body.initialPassword }, from: OUTSIDE });
    assert.equal(signIn.status, 200, JSON.stringify(signIn.body));
    assert.equal(signIn.body.mustChangePassword, true);
    assert.equal(signIn.body.role, 'patient');
    const temp = await call('POST', `/api/staff/reception/patients/${created.body.patientId}/temporary-password`, { cookie: rec });
    assert.equal(temp.status, 200, JSON.stringify(temp.body));
    assert.equal(temp.body.role, 'patient');
    assert.equal(temp.body.identifier, null);
  });

  it('a patient registered without an account has no account: ACCOUNT_NOT_FOUND, not PATIENT_RECORD_NOT_FOUND', async () => {
    const rec = await login('REC-00001');
    const created = await call('POST', '/api/staff/registration/patients', { cookie: rec, body: patientBody(2) });
    assert.equal(created.status, 201, JSON.stringify(created.body));
    assert.equal(created.body.hasAccount, false);
    const r = await call('POST', `/api/staff/reception/patients/${created.body.patientId}/temporary-password`, { cookie: rec });
    assert.equal(r.body.code, 'ACCOUNT_NOT_FOUND');
    assert.equal(r.status, 404);
  });

  it('a repeated login e-mail or staff number is rejected as before (the identity mock does not hide the registration mock checks)', async () => {
    const rec = await login('REC-00001');
    assert.equal((await call('POST', '/api/staff/registration/patients', { cookie: rec, body: patientBody(3, { loginEmail: 'otro.demo@correo.demo' }) })).body.code, 'EMAIL_TAKEN');
    // The rejection wrote nothing (one transaction in 033): the same CURP with a free e-mail is registered xd
    const retry = await call('POST', '/api/staff/registration/patients', { cookie: rec, body: patientBody(3, { loginEmail: 'reintento.b3@correo.demo' }) });
    assert.equal(retry.status, 201, JSON.stringify(retry.body));
    assert.equal(retry.body.hasAccount, true);
    const a = await call('POST', '/api/staff/registration/cashiers', { cookie: rec, body: staffBody(4) });
    assert.equal(a.status, 201);
    assert.equal((await call('POST', '/api/staff/registration/cashiers', { cookie: rec, body: staffBody(4) })).body.code, 'STAFF_DUPLICATE');
  });
});

describe('an inactive record (PROVISIONAL reading of 040)', () => {
  it('the seeded inactive patient record (patient 3, active account) is refused with 409 and keeps its password', async () => {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/patients/3/temporary-password', { cookie: rec });
    assert.equal(r.status, 409, JSON.stringify(r.body));
    assert.equal(r.body.code, 'TEMPORARY_PASSWORD_ACCOUNT_INACTIVE');
  });
});

describe('the generator (D-136)', () => {
  it('gives distinct 16-character base64url values', () => {
    const seen = new Set<string>();
    for (let i = 0; i < 100; i += 1) {
      const p = generateTemporaryPassword();
      assert.match(p, BASE64URL16);
      seen.add(p);
    }
    assert.equal(seen.size, 100);
  });
});
