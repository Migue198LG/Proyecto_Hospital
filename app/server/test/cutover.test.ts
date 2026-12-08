// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Identity cut-over tests in mock mode (SPEC-009, step 7; espanol/DB/015_corte_identidad.sql): booking, cancelling and the cancellation preview take the
// account and the patient only from the session, with no demo actors; a patient never acts for another, and a guardian of an adult keeps reading but never
// books or cancels. The SQL side is in espanol/DB/pruebas/prueba_corte_identidad.sql. xd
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
const { assertCanActForPatient } = await import('../auth.js');
const { AppError } = await import('../errors.js');

const OUTSIDE = '203.0.113.9';
const INSIDE = '10.1.1.5';
const ORIGIN = 'http://localhost:3000';
const FOLIO = 'CIT-2026-000110';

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

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string; from?: string } = {}) {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? OUTSIDE, Origin: ORIGIN };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null };
}

async function login(access: string, from = OUTSIDE): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.ok(r.cookie);
  return r.cookie;
}

const BOOK = { patientId: 1, doctorId: 1, specialtyId: 1, startAt: '2030-01-07T10:00:00-06:00' };

describe('cut-over: no demo actors in the patient routes (015, D-87 ended)', () => {
  it('booking, the cancellation preview, cancelling and refunds answer 401 SESSION_INVALID without a session', async () => {
    assert.equal((await call('POST', '/api/appointments', { body: BOOK })).body.code, 'SESSION_INVALID');
    assert.equal((await call('GET', `/api/appointments/${FOLIO}/cancellation?patientId=1`)).body.code, 'SESSION_INVALID');
    assert.equal((await call('POST', `/api/appointments/${FOLIO}/cancel`, { body: { patientId: 1 } })).body.code, 'SESSION_INVALID');
    assert.equal((await call('GET', '/api/patients/1/refunds')).body.code, 'SESSION_INVALID');
  });

  it('a receptionist or a doctor session cannot use them: 403 FORBIDDEN_ROLE', async () => {
    for (const access of ['REC-00001', 'DOC-MGE-00001']) {
      const c = await login(access, INSIDE);
      assert.equal((await call('POST', '/api/appointments', { body: BOOK, cookie: c, from: INSIDE })).body.code, 'FORBIDDEN_ROLE');
      assert.equal((await call('GET', `/api/appointments/${FOLIO}/cancellation?patientId=1`, { cookie: c, from: INSIDE })).body.code, 'FORBIDDEN_ROLE');
      assert.equal((await call('POST', `/api/appointments/${FOLIO}/cancel`, { body: { patientId: 1 }, cookie: c, from: INSIDE })).body.code, 'FORBIDDEN_ROLE');
    }
  });

  it('a patient never acts for another: a foreign patientId is 403 PATIENT_ACCESS_DENIED in the body, the query and the path', async () => {
    const other = await login('otro.demo@correo.demo');
    assert.equal((await call('POST', '/api/appointments', { body: BOOK, cookie: other })).body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal((await call('GET', `/api/appointments/${FOLIO}/cancellation?patientId=1`, { cookie: other })).body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal((await call('POST', `/api/appointments/${FOLIO}/cancel`, { body: { patientId: 1 }, cookie: other })).body.code, 'PATIENT_ACCESS_DENIED');
    assert.equal((await call('GET', '/api/patients/1/refunds', { cookie: other })).body.code, 'PATIENT_ACCESS_DENIED');
  });

  it('without a patientId the subject is the session\'s own patient, and the folio of another patient is not found (APPOINTMENT_NOT_FOUND)', async () => {
    const own = await login('paciente.demo@correo.demo');
    assert.equal((await call('GET', `/api/appointments/${FOLIO}/cancellation`, { cookie: own })).status, 200);
    const other = await login('otro.demo@correo.demo');
    const r = await call('GET', `/api/appointments/${FOLIO}/cancellation`, { cookie: other });
    assert.equal(r.status, 404);
    assert.equal(r.body.code, 'APPOINTMENT_NOT_FOUND');
    assert.equal((await call('POST', `/api/appointments/${FOLIO}/cancel`, { body: {}, cookie: other })).body.code, 'APPOINTMENT_NOT_FOUND');
  });

  it('the session patient cancels its own appointment', async () => {
    const own = await login('paciente.demo@correo.demo');
    const r = await call('POST', `/api/appointments/${FOLIO}/cancel`, { body: {}, cookie: own });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.folio, FOLIO);
  });
});

describe('assertCanActForPatient: the rule the database wrappers apply (015)', () => {
  const actor = {
    accountId: 1, role: 'patient' as const, identifier: null, displayName: 'Tutor', patientId: 1, employeeId: null, doctorId: null, mustChangePassword: false,
    patients: [
      { patientId: 1, name: 'Propio', birthDate: '1990-01-01', isOwn: true, isMinor: false },
      { patientId: 2, name: 'Menor', birthDate: '2018-01-01', isOwn: false, isMinor: true },
      { patientId: 5, name: 'Adulto con vinculo', birthDate: '1980-01-01', isOwn: false, isMinor: false },
    ],
  };
  it('the own record and a linked minor pass', () => {
    assert.doesNotThrow(() => assertCanActForPatient(actor, 1, 'VALIDATION_ERROR'));
    assert.doesNotThrow(() => assertCanActForPatient(actor, 2, 'CANCEL_ACCOUNT_UNAUTHORIZED'));
  });
  it('a patient of another account is PATIENT_ACCESS_DENIED', () => {
    assert.throws(() => assertCanActForPatient(actor, 9, 'VALIDATION_ERROR'), (e) => e instanceof AppError && e.code === 'PATIENT_ACCESS_DENIED');
  });
  it('a guardian of an adult is refused with the error of the operation (51009 booking, 51021 cancelling)', () => {
    assert.throws(() => assertCanActForPatient(actor, 5, 'VALIDATION_ERROR'), (e) => e instanceof AppError && e.code === 'VALIDATION_ERROR');
    assert.throws(() => assertCanActForPatient(actor, 5, 'CANCEL_ACCOUNT_UNAUTHORIZED'), (e) => e instanceof AppError && e.code === 'CANCEL_ACCOUNT_UNAUTHORIZED');
  });
});
