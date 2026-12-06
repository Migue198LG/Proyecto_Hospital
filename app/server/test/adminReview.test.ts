// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Void requests, review queue, patient record and catalog change log in mock mode (lane administracion-revision; SPEC-016, SPEC-018, ADM-28): who may call
// (network, session, role), the rules the routes pass through to the database, and the error mapping of the new SQL numbers. Mock answers do NOT prove the
// SQL behavior: that is espanol/DB/pruebas/prueba_administracion_revision.sql. They run without a database. xd
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, beforeEach, describe, it } from 'node:test';

process.env.USE_MOCKS = 'true';
process.env.HOSPITAL_NETWORK_CIDRS = '10.0.0.0/8';
process.env.TRUSTED_PROXIES = '127.0.0.1/32, ::1/128';
process.env.APP_ORIGIN = 'http://localhost:3000';
process.env.SESSION_IDLE_MINUTES = '';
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
const VOIDS = '/api/staff/cashier/void-requests';
const QUEUE = '/api/staff/admin/review';
const decision = (folio: string) => `/api/staff/admin/review/voids/${folio}/decision`;

describe('who may call (RNF-03, RNF-04, D-41)', () => {
  it('rejects every route without a session (401) and for the wrong role (403)', async () => {
    const adminOnly = [
      ['GET', QUEUE], ['POST', decision('ANU-2026-000001')], ['POST', '/api/staff/admin/review/sale-incidents/1/review'], ['GET', '/api/staff/admin/records/patients/1'], ['GET', '/api/staff/admin/logs/catalog'],
    ];
    const cashierOnly = [['POST', VOIDS], ['GET', VOIDS]];
    for (const [method, path] of [...adminOnly, ...cashierOnly]) {
      const none = await call(method!, path!, { body: method === 'POST' ? {} : undefined });
      assert.equal(none.status, 401, `${method} ${path}`);
      assert.equal(none.body.code, 'SESSION_INVALID');
    }
    for (const [method, path] of adminOnly) {
      for (const access of ['REC-00001', 'CAJ-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo']) {
        const r = await call(method!, path!, { cookie: await login(access), body: method === 'POST' ? {} : undefined });
        assert.equal(r.status, 403, `${access} ${method} ${path} ${JSON.stringify(r.body)}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
    for (const [method, path] of cashierOnly) {
      for (const access of ['REC-00001', 'ADM-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo']) {
        const r = await call(method!, path!, { cookie: await login(access), body: method === 'POST' ? {} : undefined });
        assert.equal(r.status, 403, `${access} ${method} ${path}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
  });

  it('rejects a request from outside the hospital network, also with a forged forwarding header, before any data', async () => {
    const a = await admin();
    const c = await cashier();
    for (const [cookie, method, path] of [[a, 'GET', QUEUE], [a, 'GET', '/api/staff/admin/records/patients/1'], [c, 'GET', VOIDS], [c, 'POST', VOIDS]] as const) {
      const r = await call(method, path, { cookie, from: OUTSIDE, body: method === 'POST' ? { saleFolio: 'VTA-2026-000001', reason: 'x' } : undefined });
      assert.equal(r.status, 403, `${method} ${path}`);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
      const forged = await call(method, path, { cookie, from: `${INSIDE}, ${OUTSIDE}`, body: method === 'POST' ? { saleFolio: 'VTA-2026-000001', reason: 'x' } : undefined });
      assert.equal(forged.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    }
  });
});

describe('the void request (CA-01 to CA-04, CA-10)', () => {
  const ask = (cookie: string, body: unknown) => call('POST', VOIDS, { cookie, body });

  it('creates a pending request with an ANU folio, lists it for its cashier only, and never decides it', async () => {
    const c = await cashier();
    const r = await ask(c, { saleFolio: 'VTA-2026-000001', reason: '  Cobro duplicado ', evidence: 'ticket.pdf' });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.match(r.body.folio, /^ANU-\d{4}-\d{6}$/);
    assert.equal(r.body.status, 'pending');
    const own = await call('GET', VOIDS, { cookie: c });
    assert.equal(own.body.total, 1);
    assert.equal(own.body.items[0].folio, r.body.folio);
    assert.equal(own.body.items[0].reason, 'Cobro duplicado');
    assert.equal(own.body.items[0].evidence, 'ticket.pdf');
    const other = await call('GET', VOIDS, { cookie: await login('CAJ-00002') });
    assert.equal(other.body.total, 0);
  });

  it('rejects a blank or missing reason, a bad folio, an unknown or foreign sale, and a second pending request', async () => {
    const c = await cashier();
    for (const reason of ['', '   ', '\t\n', 'x'.repeat(301)]) {
      const r = await ask(c, { saleFolio: 'VTA-2026-000001', reason });
      assert.equal(r.status, 400, reason);
      assert.equal(r.body.code, 'VOID_REQUEST_INVALID');
    }
    assert.equal((await ask(c, { saleFolio: 'VTA-2026-000001', reason: 'ok', evidence: 'e'.repeat(301) })).body.code, 'VOID_REQUEST_INVALID');
    assert.equal((await ask(c, { saleFolio: 'abc', reason: 'ok' })).body.code, 'VOID_REQUEST_INVALID');
    assert.equal((await ask(c, { reason: 'ok' })).body.code, 'VALIDATION_ERROR');
    assert.equal((await ask(c, { saleFolio: 'VTA-2026-000001', reason: 5 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await ask(c, { saleFolio: 'VTA-2026-000001', reason: 'ok', extra: 1 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await ask(c, { saleFolio: 'VTA-2026-999999', reason: 'ok' })).status, 404);
    assert.equal((await ask(c, { saleFolio: 'VTA-2026-000003', reason: 'ok' })).body.code, 'VOID_SALE_NOT_FOUND'); // another cashier's sale, PROVISIONAL
    assert.equal((await ask(c, { saleFolio: 'VTA-2026-000001', reason: 'ok' })).status, 201);
    const dup = await ask(c, { saleFolio: 'VTA-2026-000001', reason: 'otra vez' });
    assert.equal(dup.status, 409);
    assert.equal(dup.body.code, 'VOID_REQUEST_PENDING');
    assert.equal((await call('GET', VOIDS, { cookie: c })).body.total, 1);
  });

  it('validates the page parameters of the cashier list', async () => {
    const c = await cashier();
    assert.equal((await call('GET', `${VOIDS}?page=abc`, { cookie: c })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${VOIDS}?page=1&pageSize=5`, { cookie: c })).status, 200);
  });
});

describe('the decision and the review queue (CA-05 to CA-09, CA-12, CA-14)', () => {
  async function pending(): Promise<string> {
    const r = await call('POST', VOIDS, { cookie: await cashier(), body: { saleFolio: 'VTA-2026-000001', reason: 'Cobro duplicado' } });
    assert.equal(r.status, 201);
    return r.body.folio;
  }

  it('lists the pending items of all kinds, filters by kind, and the total is the home count', async () => {
    const folio = await pending();
    const a = await admin();
    const all = await call('GET', QUEUE, { cookie: a });
    assert.equal(all.status, 200);
    assert.equal(all.body.total, 3);
    assert.deepEqual(all.body.items.map((i: any) => i.kind).sort(), ['custom_service_repeat', 'sale_incident', 'void_request']);
    const one = all.body.items.find((i: any) => i.kind === 'void_request');
    assert.equal(one.folio, folio);
    assert.equal(one.saleFolio, 'VTA-2026-000001');
    assert.equal(one.requester, 'CAJ-00001');
    const filtered = await call('GET', `${QUEUE}?type=void_request`, { cookie: a });
    assert.equal(filtered.body.total, 1);
    assert.equal((await call('GET', `${QUEUE}?type=otro`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${QUEUE}?page=0`, { cookie: a })).body.code, 'READ_FILTER_INVALID'); // the route checks the same page rules as the database
    assert.equal((await call('GET', `${QUEUE}?pageSize=101`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
  });

  it('approves with a reason, marks the sale and takes the item out of the queue; the first decision stays', async () => {
    const folio = await pending();
    const a = await admin();
    const r = await call('POST', decision(folio), { cookie: a, body: { decision: 'approved', reason: ' Se cobró dos veces ' } });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.status, 'approved');
    assert.equal(r.body.saleVoided, true);
    assert.equal(r.body.decisionReason, 'Se cobró dos veces');
    assert.equal((await call('GET', `${QUEUE}?type=void_request`, { cookie: a })).body.total, 0);
    const again = await call('POST', decision(folio), { cookie: a, body: { decision: 'rejected', reason: 'cambio de opinión' } });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'VOID_REQUEST_DECIDED');
    const askAgain = await call('POST', VOIDS, { cookie: await cashier(), body: { saleFolio: 'VTA-2026-000001', reason: 'otra' } });
    assert.equal(askAgain.body.code, 'SALE_ALREADY_VOIDED'); // PROVISIONAL: a voided sale accepts no new request
  });

  it('rejects a decision without a reason, with another word, or for an unknown folio, and rejecting leaves the sale unmarked', async () => {
    const folio = await pending();
    const a = await admin();
    for (const body of [{ decision: 'approved', reason: '' }, { decision: 'rejected', reason: '  ' }, { decision: 'pending', reason: 'x' }, { decision: 'approved', reason: 'x'.repeat(501) }]) {
      const r = await call('POST', decision(folio), { cookie: a, body });
      assert.equal(r.status, 400, JSON.stringify(body));
      assert.equal(r.body.code, 'REVIEW_DECISION_INVALID');
    }
    assert.equal((await call('POST', decision(folio), { cookie: a, body: { decision: 'approved' } })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('POST', decision('ANU-2026-999999'), { cookie: a, body: { decision: 'approved', reason: 'x' } })).body.code, 'VOID_REQUEST_NOT_FOUND');
    const rej = await call('POST', decision(folio), { cookie: a, body: { decision: 'rejected', reason: 'La receta coincide' } });
    assert.equal(rej.body.saleVoided, false);
    assert.equal((await call('POST', VOIDS, { cookie: await cashier(), body: { saleFolio: 'VTA-2026-000001', reason: 'segunda' } })).status, 201); // after a rejection another request is allowed
  });

  it('reviews a sale incident once, with a reason (ADM-19)', async () => {
    const a = await admin();
    const path = '/api/staff/admin/review/sale-incidents/1/review';
    assert.equal((await call('POST', path, { cookie: a, body: { reason: '  ' } })).body.code, 'REVIEW_DECISION_INVALID');
    assert.equal((await call('POST', '/api/staff/admin/review/sale-incidents/99/review', { cookie: a, body: { reason: 'x' } })).body.code, 'SALE_INCIDENT_NOT_FOUND');
    assert.equal((await call('POST', '/api/staff/admin/review/sale-incidents/abc/review', { cookie: a, body: { reason: 'x' } })).body.code, 'VALIDATION_ERROR');
    const ok = await call('POST', path, { cookie: a, body: { reason: 'Se corrigió el conteo' } });
    assert.equal(ok.status, 200);
    assert.equal(ok.body.status, 'reviewed');
    assert.equal((await call('POST', path, { cookie: a, body: { reason: 'otra' } })).body.code, 'SALE_INCIDENT_REVIEWED');
    assert.equal((await call('GET', `${QUEUE}?type=sale_incident`, { cookie: a })).body.total, 0);
  });
});

describe('the patient record and the catalog change log (SPEC-018, ADM-28)', () => {
  it('returns the record with the fixed text for a consultation in progress and no clinical content for it (D-42)', async () => {
    const a = await admin();
    const r = await call('GET', '/api/staff/admin/records/patients/1', { cookie: a });
    assert.equal(r.status, 200);
    const inProgress = r.body.appointments.find((x: any) => x.consultationState === 'in_progress');
    assert.equal(inProgress.consultationNote, 'Consulta en curso — visible solo para el médico asignado');
    assert.equal(inProgress.prescriptionFolio, null);
    assert.equal(r.body.prescriptions.length, 1);
    assert.equal((await call('GET', '/api/staff/admin/records/patients/99', { cookie: a })).body.code, 'PATIENT_RECORD_NOT_FOUND');
    assert.equal((await call('GET', '/api/staff/admin/records/patients/0', { cookie: a })).body.code, 'VALIDATION_ERROR');
  });

  it('rejects every write verb under the records path with 405 (RN-17)', async () => {
    const a = await admin();
    for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) {
      const r = await call(method, '/api/staff/admin/records/patients/1', { cookie: a, body: {} });
      assert.equal(r.status, 405, method);
      assert.equal(r.body.code, 'METHOD_NOT_ALLOWED');
    }
  });

  it('reads the catalog change log with filters and rejects write verbs', async () => {
    const a = await admin();
    const all = await call('GET', '/api/staff/admin/logs/catalog', { cookie: a });
    assert.equal(all.status, 200);
    assert.equal(all.body.total, 2);
    assert.equal(all.body.items[0].logId, 2); // newest first
    assert.equal((await call('GET', '/api/staff/admin/logs/catalog?serviceId=3', { cookie: a })).body.total, 1);
    assert.equal((await call('GET', '/api/staff/admin/logs/catalog?from=2026-12-04&to=2026-12-04', { cookie: a })).body.total, 2);
    assert.equal((await call('GET', '/api/staff/admin/logs/catalog?from=2026-02-30', { cookie: a })).body.code, 'PERIOD_INVALID');
    assert.equal((await call('GET', '/api/staff/admin/logs/catalog?serviceId=0', { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', '/api/staff/admin/logs/catalog?serviceId=99999999999', { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', '/api/staff/admin/logs/catalog?from=2026-12-05&to=2026-12-04', { cookie: a })).body.code, 'PERIOD_INVALID');
    assert.equal((await call('GET', '/api/staff/admin/logs/catalog?pageSize=101', { cookie: a })).body.code, 'READ_FILTER_INVALID');
    for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) assert.equal((await call(method, '/api/staff/admin/logs/catalog', { cookie: a, body: {} })).status, 405, method);
  });
});

describe('limits and verbs of the routes', () => {
  it('answers 400 to an enormous text and 405 with a neutral message to other verbs', async () => {
    const c = await cashier();
    const huge = await call('POST', VOIDS, { cookie: c, body: { saleFolio: 'VTA-2026-000001', reason: 'x'.repeat(4001) } });
    assert.equal(huge.status, 400);
    assert.equal(huge.body.code, 'VALIDATION_ERROR');
    const a = await admin();
    assert.equal((await call('POST', decision('ANU-2026-000001'), { cookie: a, body: { decision: 'approved', reason: 'x'.repeat(4001) } })).body.code, 'VALIDATION_ERROR');
    for (const [method, path, cookie] of [['DELETE', VOIDS, c], ['PUT', VOIDS, c], ['POST', QUEUE, a], ['DELETE', QUEUE, a], ['GET', '/api/staff/admin/review/sale-incidents/1/review', a], ['POST', '/api/staff/admin/records/patients/1', a]] as const) {
      const r = await call(method, path, { cookie, body: method === 'GET' ? undefined : {} });
      assert.equal(r.status, 405, `${method} ${path}`);
      assert.equal(r.body.code, 'METHOD_NOT_ALLOWED');
      assert.ok(!/bitácora/i.test(r.body.message), r.body.message);
    }
    assert.equal((await call('DELETE', VOIDS, { cookie: a })).body.code, 'FORBIDDEN_ROLE'); // role first, then verb
  });
});

describe('error mapping of the new SQL numbers', () => {
  const expectations: Array<[number, string, number]> = [
    [51230, 'VOID_REQUEST_INVALID', 400], [51231, 'VOID_SALE_NOT_FOUND', 404], [51232, 'VOID_REQUEST_PENDING', 409], [51233, 'SALE_ALREADY_VOIDED', 409],
    [51234, 'VOID_REQUEST_NOT_FOUND', 404], [51235, 'VOID_REQUEST_DECIDED', 409], [51236, 'VOID_DECIDER_IS_REQUESTER', 403], [51237, 'REVIEW_DECISION_INVALID', 400],
    [51238, 'VOID_REQUEST_IMMUTABLE', 409], [51239, 'SALE_INCIDENT_NOT_FOUND', 404], [51240, 'SALE_INCIDENT_REVIEWED', 409], [51242, 'PATIENT_RECORD_NOT_FOUND', 404],
    [51244, 'CATALOG_LOG_IMMUTABLE', 409], [51180, 'PERIOD_INVALID', 400], [51181, 'READ_FILTER_INVALID', 400],
  ];
  it('maps each number to its code and status without leaking SQL text', () => {
    for (const [number, code, status] of expectations) {
      const r = toApiError({ number, message: 'secret SQL text' });
      assert.equal(r.status, status, String(number));
      assert.equal(r.body.code, code, String(number));
      assert.ok(!r.body.message.includes('secret'));
    }
  });
});
