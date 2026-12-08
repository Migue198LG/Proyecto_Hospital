// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Patient record and catalog change log in mock mode (lane administracion-revision; SPEC-018, ADM-28): who may call (network, session, role), the rules the routes
// pass through to the database, the retired void and review routes (035: 404) and the error mapping of the SQL numbers. Mock answers do NOT prove the SQL
// behavior: that is espanol/DB/pruebas/prueba_administracion_revision.sql. They run without a database. xd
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
const { resetAdminReviewMock } = await import('../adminReviewMock.js');
const { toApiError } = await import('../errors.js');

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
  resetAdminReviewMock();
});

interface Reply {
  status: number;
  body: any;
  cookie: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; origin?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE };
  if (opts.origin !== null) headers.Origin = opts.origin ?? ORIGIN;
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null };
}

async function login(access: string): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD }, from: INSIDE });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.ok(r.cookie);
  return r.cookie;
}

const cashier = () => login('CAJ-00001');
const admin = () => login('ADM-00001');
const RECORD = '/api/staff/admin/records/patients/1';
const CATALOG_LOG = '/api/staff/admin/logs/catalog';

describe('who may call (RNF-03, RNF-04, D-41)', () => {
  it('rejects every route without a session (401) and for the wrong role (403)', async () => {
    const adminOnly = [['GET', RECORD], ['GET', CATALOG_LOG]];
    for (const [method, path] of adminOnly) {
      const none = await call(method!, path!);
      assert.equal(none.status, 401, `${method} ${path}`);
      assert.equal(none.body.code, 'SESSION_INVALID');
    }
    for (const [method, path] of adminOnly) {
      for (const access of ['REC-00001', 'CAJ-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo']) {
        const r = await call(method!, path!, { cookie: await login(access) });
        assert.equal(r.status, 403, `${access} ${method} ${path} ${JSON.stringify(r.body)}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
  });

  it('rejects a request from outside the hospital network, also with a forged forwarding header, before any data', async () => {
    const a = await admin();
    for (const path of [RECORD, CATALOG_LOG]) {
      const r = await call('GET', path, { cookie: a, from: OUTSIDE });
      assert.equal(r.status, 403, path);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
      const forged = await call('GET', path, { cookie: a, from: `${INSIDE}, ${OUTSIDE}` });
      assert.equal(forged.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    }
  });
});

describe('the sale void requests and the review queue are gone (D-119 points 2 and 5; 035)', () => {
  it('answers 404 NOT_FOUND to every retired route, with a cashier or an administrator session', async () => {
    const c = await cashier();
    const a = await admin();
    const retired: Array<[string, string, string]> = [
      ['POST', '/api/staff/cashier/void-requests', c], ['GET', '/api/staff/cashier/void-requests', c],
      ['GET', '/api/staff/admin/review', a], ['GET', '/api/staff/admin/review?type=void_request', a],
      ['POST', '/api/staff/admin/review/voids/ANU-2026-000001/decision', a], ['POST', '/api/staff/admin/review/sale-incidents/1/review', a],
      ['GET', '/api/staff/admin-review', a],
    ];
    for (const [method, path, cookie] of retired) {
      const r = await call(method, path, { cookie, body: method === 'POST' ? {} : undefined });
      assert.equal(r.status, 404, `${method} ${path}`);
      assert.equal(r.body.code, 'NOT_FOUND', `${method} ${path}`);
    }
  });
});

describe('the patient record and the catalog change log (SPEC-018, ADM-28)', () => {
  it('returns the record with the fixed text for a consultation in progress and no clinical content for it (D-42)', async () => {
    const a = await admin();
    const r = await call('GET', RECORD, { cookie: a });
    assert.equal(r.status, 200);
    const inProgress = r.body.appointments.find((x: any) => x.consultationState === 'in_progress');
    assert.equal(inProgress.consultationNote, 'Consulta en curso — visible solo para el médico asignado');
    assert.equal(inProgress.prescriptionFolio, null);
    assert.equal(r.body.prescriptions.length, 1);
    assert.equal((await call('GET', '/api/staff/admin/records/patients/99', { cookie: a })).body.code, 'PATIENT_RECORD_NOT_FOUND');
    assert.equal((await call('GET', '/api/staff/admin/records/patients/0', { cookie: a })).body.code, 'VALIDATION_ERROR');
  });

  it('lists the sales of the record without a voided mark (D-118 is superseded)', async () => {
    const r = await call('GET', RECORD, { cookie: await admin() });
    assert.equal(r.body.sales.length, 1);
    assert.deepEqual(Object.keys(r.body.sales[0]).sort(), ['cashierId', 'folio', 'soldAt', 'total']);
  });

  it('rejects every write verb under the records path with 405 (RN-17)', async () => {
    const a = await admin();
    for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) {
      const r = await call(method, RECORD, { cookie: a, body: {} });
      assert.equal(r.status, 405, method);
      assert.equal(r.body.code, 'METHOD_NOT_ALLOWED');
      assert.ok(!/bitácora/i.test(r.body.message), r.body.message);
    }
  });

  it('reads the catalog change log with filters and rejects write verbs', async () => {
    const a = await admin();
    const all = await call('GET', CATALOG_LOG, { cookie: a });
    assert.equal(all.status, 200);
    assert.equal(all.body.total, 2);
    assert.equal(all.body.items[0].logId, 2); // newest first
    assert.equal((await call('GET', `${CATALOG_LOG}?serviceId=3`, { cookie: a })).body.total, 1);
    assert.equal((await call('GET', `${CATALOG_LOG}?from=2026-12-04&to=2026-12-04`, { cookie: a })).body.total, 2);
    assert.equal((await call('GET', `${CATALOG_LOG}?from=2026-02-30`, { cookie: a })).body.code, 'PERIOD_INVALID');
    assert.equal((await call('GET', `${CATALOG_LOG}?serviceId=0`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${CATALOG_LOG}?serviceId=99999999999`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${CATALOG_LOG}?from=2026-12-05&to=2026-12-04`, { cookie: a })).body.code, 'PERIOD_INVALID');
    assert.equal((await call('GET', `${CATALOG_LOG}?pageSize=101`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${CATALOG_LOG}?page=0`, { cookie: a })).body.code, 'READ_FILTER_INVALID'); // the route checks the same page rules as the database
    for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) assert.equal((await call(method, CATALOG_LOG, { cookie: a, body: {} })).status, 405, method);
  });
});

describe('error mapping of the SQL numbers', () => {
  const expectations: Array<[number, string, number]> = [
    [51242, 'PATIENT_RECORD_NOT_FOUND', 404], [51244, 'CATALOG_LOG_IMMUTABLE', 409], [51180, 'PERIOD_INVALID', 400], [51181, 'READ_FILTER_INVALID', 400],
  ];
  it('maps each number to its code and status without leaking SQL text', () => {
    for (const [number, code, status] of expectations) {
      const r = toApiError({ number, message: 'secret SQL text' });
      assert.equal(r.status, status, String(number));
      assert.equal(r.body.code, code, String(number));
      assert.ok(!r.body.message.includes('secret'));
    }
  });

  it('the numbers retired by 035 (void and incident errors, 51230 to 51240) are no longer mapped: they fall to INTERNAL_ERROR', () => {
    for (const number of [51230, 51231, 51232, 51233, 51234, 51235, 51236, 51237, 51238, 51239, 51240, 51132]) {
      const r = toApiError({ number, message: 'secret SQL text' });
      assert.equal(r.status, 500, String(number));
      assert.equal(r.body.code, 'INTERNAL_ERROR', String(number));
    }
  });
});
