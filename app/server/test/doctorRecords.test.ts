// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The doctor's records of the rubric (038_rubrica_3p.sql) in mock mode: GET /api/staff/doctor/patient-log and GET /api/staff/doctor/prescriptions. Network, session
// and role come before anything is read; the doctor is the session's, never a value of the request (D-87); the filters; the read-only verb rule (RN-17). Mock answers do
// NOT prove the real behavior: the SQL side is espanol/DB/pruebas/prueba_rubrica_3p.sql. They run without a database. xd
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, beforeEach, describe, it } from 'node:test';

process.env.USE_MOCKS = 'true';
process.env.HOSPITAL_NETWORK_CIDRS = '10.0.0.0/8';
process.env.TRUSTED_PROXIES = '127.0.0.1/32, ::1/128';
process.env.APP_ORIGIN = 'http://localhost:3000';
process.env.SESSION_IDLE_MINUTES_STAFF = '';
process.env.SESSION_IDLE_MINUTES_PATIENT = '';
process.env.SESSION_MAX_MINUTES = '';

const { createApp } = await import('../app.js');
const { resetMockIdentity, MOCK_PASSWORD } = await import('../identityMock.js');
const { resetMockConsultations } = await import('../consultationMock.js');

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
beforeEach(() => {
  resetMockIdentity();
  resetMockConsultations();
});

interface Reply {
  status: number;
  body: any;
  cookie: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE, Origin: ORIGIN };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null };
}

async function login(access: string, from?: string): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.ok(r.cookie);
  return r.cookie;
}

const LOG = '/api/staff/doctor/patient-log';
const LIST = '/api/staff/doctor/prescriptions';

describe('who may read the doctor records (RNF-03, RNF-04, D-41)', () => {
  it('answers 401 without a session, 403 outside the hospital network and 403 for every other role, on both routes', async () => {
    for (const path of [`${LOG}?patientId=1`, LIST]) {
      assert.equal((await call('GET', path)).status, 401, path);
      assert.equal((await call('GET', path)).body.code, 'SESSION_INVALID');
      const doctor = await login('DOC-MGE-00001');
      const out = await call('GET', path, { cookie: doctor, from: OUTSIDE });
      assert.equal(out.status, 403, path);
      assert.equal(out.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
      for (const access of ['REC-00001', 'CAJ-00001', 'ADM-00001', 'paciente.demo@correo.demo']) {
        const r = await call('GET', path, { cookie: await login(access) });
        assert.equal(r.status, 403, `${access} ${path}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
  });
});

describe('GET /api/staff/doctor/patient-log (D-114, D-117)', () => {
  it('reads by patient id and by name without capitals, and returns the contract page', async () => {
    const doctor = await login('DOC-MGE-00001');
    const byId = await call('GET', `${LOG}?patientId=1`, { cookie: doctor });
    assert.equal(byId.status, 200, JSON.stringify(byId.body));
    assert.equal(byId.body.total, 3);
    assert.equal(byId.body.page, 1);
    assert.equal(byId.body.pageSize, 25);
    assert.deepEqual(Object.keys(byId.body.items[0]).sort(), ['appointmentAt', 'cost', 'diagnosis', 'doctor', 'folio', 'logId', 'loggedAt', 'patient', 'specialty', 'status']);
    const byName = await call('GET', `${LOG}?name=${encodeURIComponent(' paciente demo adulto ')}`, { cookie: doctor });
    assert.deepEqual(byName.body, byId.body);
  });

  it('a patient the doctor has no relation with gives 200 with total 0 (RNF-11)', async () => {
    const r = await call('GET', `${LOG}?patientId=999999`, { cookie: await login('DOC-MGE-00001') });
    assert.equal(r.status, 200);
    assert.deepEqual(r.body, { total: 0, page: 1, pageSize: 25, items: [] });
  });

  it('exactly one of patientId and name; invalid values and a page size over 100 are READ_FILTER_INVALID', async () => {
    const doctor = await login('DOC-MGE-00001');
    for (const q of ['', '?patientId=1&name=abc', '?patientId=0', '?patientId=abc', '?patientId=1000000000', '?name=ab', `?name=${'a'.repeat(201)}`, '?name=', '?patientId=1&patientId=2', '?patientId=1&pageSize=101', '?patientId=1&pageSize=0', '?patientId=1&page=0', '?patientId=1&page=x']) {
      const r = await call('GET', LOG + q, { cookie: doctor });
      assert.equal(r.status, 400, q);
      assert.equal(r.body.code, 'READ_FILTER_INVALID', q);
    }
  });

  it('pages: page size and page number are honored', async () => {
    const r = await call('GET', `${LOG}?patientId=1&pageSize=2&page=2`, { cookie: await login('DOC-MGE-00001') });
    assert.equal(r.body.total, 3);
    assert.equal(r.body.items.length, 1);
    assert.equal(r.body.pageSize, 2);
  });

  it('ignores a doctor named in the request: the rows are the session doctor\'s', async () => {
    const doctor = await login('DOC-MGE-00001');
    const plain = await call('GET', `${LOG}?patientId=1`, { cookie: doctor });
    const forged = await call('GET', `${LOG}?patientId=1&doctorId=DOC-PED-00001&identificador_doctor=DOC-PED-00001&doctor=DOC-PED-00001`, { cookie: doctor });
    assert.deepEqual(forged.body, plain.body);
  });

  it('any verb that writes is 405 METHOD_NOT_ALLOWED after session and role, and nothing is read', async () => {
    const doctor = await login('DOC-MGE-00001');
    for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) {
      const r = await call(method, `${LOG}?patientId=1`, { cookie: doctor, body: {} });
      assert.equal(r.status, 405, method);
      assert.equal(r.body.code, 'METHOD_NOT_ALLOWED');
    }
    assert.equal((await call('POST', LOG, { cookie: await login('REC-00001'), body: {} })).status, 403); // the role first xd
  });
});

describe('GET /api/staff/doctor/prescriptions (D-122, D-142)', () => {
  it('lists the whole history, with medications as an array and a prescription older than 30 days', async () => {
    const r = await call('GET', LIST, { cookie: await login('DOC-MGE-00001') });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.total, 2);
    for (const item of r.body.items) {
      assert.ok(Array.isArray(item.medications));
      assert.deepEqual(Object.keys(item).sort(), ['appointmentFolio', 'diagnosis', 'doctor', 'doctorLicense', 'issuedAt', 'medications', 'observations', 'patient', 'patientAge' + 'Years', 'patientId', 'prescriptionFolio', 'treatment', 'treatmentDuration']);
    }
    assert.deepEqual(r.body.items[1].medications.map((m: { lineNumber: number }) => m.lineNumber), [1]);
    const oldest = Math.min(...r.body.items.map((i: { issuedAt: string }) => Date.parse(i.issuedAt)));
    assert.ok(Date.now() - oldest > 30 * 24 * 3_600_000, 'a prescription older than 30 days is listed');
  });

  it('filters by period and by text without accents, and orders the newest first', async () => {
    const doctor = await login('DOC-MGE-00001');
    const text = await call('GET', `${LIST}?q=${encodeURIComponent('PACIENTE DEMO menór')}`, { cookie: doctor });
    assert.equal(text.body.total, 1);
    assert.equal(text.body.items[0].patient, 'Paciente Demo Menor');
    const all = await call('GET', LIST, { cookie: doctor });
    assert.ok(Date.parse(all.body.items[0].issuedAt) > Date.parse(all.body.items[1].issuedAt));
    const day = all.body.items[1].issuedAt.slice(0, 10);
    assert.equal((await call('GET', `${LIST}?from=${day}&to=${day}`, { cookie: doctor })).body.total, 1);
    assert.equal((await call('GET', `${LIST}?from=2000-01-01&to=2000-01-02`, { cookie: doctor })).body.total, 0);
  });

  it('answers 400 PERIOD_INVALID for an inverted or impossible period, 400 READ_FILTER_INVALID for the page and the text', async () => {
    const doctor = await login('DOC-MGE-00001');
    for (const q of ['?from=2026-12-31&to=2026-01-01', '?from=2026-02-30', '?from=hoy', '?to=2026-13-01']) {
      const r = await call('GET', LIST + q, { cookie: doctor });
      assert.equal(r.status, 400, q);
      assert.equal(r.body.code, 'PERIOD_INVALID', q);
    }
    for (const q of ['?pageSize=101', '?pageSize=0', '?page=0', '?page=x', `?q=${'a'.repeat(201)}`, '?q=a&q=b']) {
      const r = await call('GET', LIST + q, { cookie: doctor });
      assert.equal(r.status, 400, q);
      assert.equal(r.body.code, 'READ_FILTER_INVALID', q);
    }
  });

  it('ignores a doctor named in the request', async () => {
    const doctor = await login('DOC-MGE-00001');
    const plain = await call('GET', LIST, { cookie: doctor });
    const forged = await call('GET', `${LIST}?doctorId=DOC-PED-00001&identificador_doctor=DOC-PED-00001`, { cookie: doctor });
    assert.deepEqual(forged.body, plain.body);
  });

  it('the exact route does not shadow the prescription by folio of the consultations router', async () => {
    const r = await call('GET', '/api/staff/doctor/prescriptions/RCT-2026-009999', { cookie: await login('DOC-MGE-00001') });
    assert.equal(r.status, 404);
  });
});
