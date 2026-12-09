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
const { resetDemoPatients } = await import('../mocks.js');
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
  resetDemoPatients();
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

describe('person search, guardian links and walk-in record (block 6; UI-A09)', () => {
  const SEARCH = '/api/staff/admin/records/search';
  it('is administrator-only, inside the network, and read-only', async () => {
    assert.equal((await call('GET', `${SEARCH}?q=demo`)).status, 401);
    for (const access of ['REC-00001', 'CAJ-00001', 'DOC-MGE-00001']) assert.equal((await call('GET', `${SEARCH}?q=demo`, { cookie: await login(access) })).status, 403, access);
    const a = await admin();
    assert.equal((await call('GET', `${SEARCH}?q=demo`, { cookie: a, from: OUTSIDE })).body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    for (const path of [SEARCH, '/api/staff/admin/records/walk-ins/1']) for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) assert.equal((await call(method, path, { cookie: a, body: {} })).status, 405, `${method} ${path}`);
  });
  it('answers two lists, by name without accents or case, CURP prefix, e-mail and telephone digits, never by the internal number', async () => {
    const a = await admin();
    const byName = await call('GET', `${SEARCH}?q=${encodeURIComponent('PACIENTE demo')}`, { cookie: a });
    assert.equal(byName.status, 200);
    assert.deepEqual(Object.keys(byName.body).sort(), ['patients', 'walkIns']);
    assert.equal(byName.body.patients.length, 3); // the three seeded patients, inactive one included
    assert.deepEqual(byName.body.patients.map((p: any) => p.fullName), [...byName.body.patients.map((p: any) => p.fullName)].sort());
    assert.equal(byName.body.walkIns.length, 0);
    assert.equal((await call('GET', `${SEARCH}?q=cliente%20demo%20sin`, { cookie: a })).body.walkIns[0].customerId, 1);
    assert.equal((await call('GET', `${SEARCH}?q=PADA9005`, { cookie: a })).body.patients[0].patientId, 1);
    assert.equal((await call('GET', `${SEARCH}?q=otro.demo@`, { cookie: a })).body.patients[0].patientId, 3);
    assert.equal((await call('GET', `${SEARCH}?q=${encodeURIComponent('555 555-0101')}`, { cookie: a })).body.patients[0].patientId, 1);
    assert.equal((await call('GET', `${SEARCH}?q=${encodeURIComponent('5552001001')}`, { cookie: a })).body.walkIns[0].customerId, 1);
    const none = await call('GET', `${SEARCH}?q=zzzz`, { cookie: a });
    assert.deepEqual(none.body, { patients: [], walkIns: [] });
    assert.equal((await call('GET', `${SEARCH}?q=12`, { cookie: a })).body.patients.length, 0); // the internal number 1 or 2 is not a search key
    const hit = byName.body.patients.find((p: any) => p.patientId === 2);
    assert.equal(hit.isMinor, true);
    assert.equal(hit.hasAccount, false);
  });
  it('rejects a text outside 2 to 100 characters', async () => {
    const a = await admin();
    for (const q of ['', '%20', 'a', '%20a%20', 'x'.repeat(101)]) assert.equal((await call('GET', `${SEARCH}?q=${q}`, { cookie: a })).body.code, 'READ_FILTER_INVALID', q);
    assert.equal((await call('GET', SEARCH, { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${SEARCH}?q=a&q=b`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${SEARCH}?q=${'x'.repeat(100)}`, { cookie: a })).status, 200);
  });
  it('opens the record of any listed patient from a result and adds the guardian links of both directions', async () => {
    const a = await admin();
    const found = (await call('GET', `${SEARCH}?q=Menor`, { cookie: a })).body.patients[0];
    const minor = await call('GET', `/api/staff/admin/records/patients/${found.patientId}`, { cookie: a });
    assert.equal(minor.status, 200);
    assert.equal(minor.body.header.patientId, found.patientId);
    assert.ok(Array.isArray(minor.body.guardianLinks));
    const adult = await call('GET', RECORD, { cookie: a });
    assert.ok(Array.isArray(adult.body.guardianLinks));
    for (const l of [...minor.body.guardianLinks, ...adult.body.guardianLinks]) {
      assert.ok(l.direction === 'guardian' || l.direction === 'minor');
      assert.equal(l.directionLabel, l.direction === 'guardian' ? 'Tutor del paciente' : 'Menor a su cargo');
      assert.equal(typeof l.active, 'boolean');
    }
  });
  it('returns the walk-in record with its services and finalized sales, labels next to the codes, and 404 for an unknown one', async () => {
    const a = await admin();
    const r = await call('GET', '/api/staff/admin/records/walk-ins/1', { cookie: a });
    assert.equal(r.status, 200);
    assert.deepEqual(Object.keys(r.body).sort(), ['header', 'sales', 'services']);
    assert.equal(r.body.header.customerId, 1);
    assert.equal(r.body.header.genderLabel, 'Femenino');
    assert.equal(r.body.header.gender, 'female');
    assert.equal(r.body.services[0].fulfillment, 'performed');
    assert.equal(r.body.services[0].fulfillmentLabel, 'Realizado');
    assert.equal(r.body.services[0].paid, true);
    assert.deepEqual(Object.keys(r.body.sales[0]).sort(), ['cashierId', 'folio', 'soldAt', 'total']);
    const minor = await call('GET', '/api/staff/admin/records/walk-ins/2', { cookie: a });
    assert.equal(minor.body.header.guardianName, 'Tutor Demo Presente');
    assert.deepEqual(minor.body.services, []);
    const missing = await call('GET', '/api/staff/admin/records/walk-ins/99', { cookie: a });
    assert.equal(missing.status, 404);
    assert.equal(missing.body.code, 'WALK_IN_RECORD_NOT_FOUND');
    assert.equal((await call('GET', '/api/staff/admin/records/walk-ins/0', { cookie: a })).body.code, 'VALIDATION_ERROR');
  });
});

describe('Spanish labels next to the codes (A12; block 6)', () => {
  it('adds them to the record and the catalog log and keeps every code intact', async () => {
    const a = await admin();
    const r = (await call('GET', RECORD, { cookie: a })).body;
    assert.equal(r.header.genderLabel, null); // the demo patient has no gender recorded
    assert.equal(r.health[0].kind, 'allergy');
    assert.equal(r.health[0].kindLabel, 'Alergia');
    const inProgress = r.appointments.find((x: any) => x.consultationState === 'in_progress');
    assert.equal(inProgress.consultationStateLabel, 'En curso');
    assert.equal(inProgress.caseStateLabel, null);
    const issued = r.appointments.find((x: any) => x.consultationState === 'issued');
    assert.equal(issued.consultationStateLabel, 'Receta emitida');
    assert.equal(r.prescriptionLines[0].kindLabel, 'Medicamento');
    assert.equal(r.payments[0].kind, 'consultation_payment');
    assert.equal(r.payments[0].kindLabel, 'Pago de consulta');
    assert.equal(r.payments[0].statusLabel, 'Pagado');
    const log = (await call('GET', CATALOG_LOG, { cookie: a })).body.items;
    const price = log.find((i: any) => i.field === 'price');
    assert.equal(price.fieldLabel, 'Precio');
    assert.equal(price.operationLabel, 'Cambio');
    assert.equal(price.operation, 'update');
    assert.equal(price.previousLabel, '$180.00');
    assert.equal(price.newLabel, '$190.00');
    assert.equal(price.previousValue, '180.00');
    const active = log.find((i: any) => i.field === 'active');
    assert.equal(active.fieldLabel, 'Activo');
    assert.equal(active.previousLabel, 'Sí');
    assert.equal(active.newLabel, 'No');
  });
  it('label helpers: values, flags, an unknown code and null', async () => {
    const { valueLabel, label, CATALOG_FIELD, labelOrNull, GENDER, withLinkLabels } = await import('../adminLabels.js');
    assert.equal(valueLabel('scope', 'specialty'), 'De especialidad');
    assert.equal(valueLabel('scope', 'general'), 'General');
    assert.equal(valueLabel('requires_prescription', '1'), 'Sí');
    assert.equal(valueLabel('is_custom', '0'), 'No');
    assert.equal(valueLabel('price', '1234.5'), '$1,234.50');
    assert.equal(valueLabel('name', 'Radiografía'), 'Radiografía');
    assert.equal(valueLabel('price', null), null);
    assert.equal(label(CATALOG_FIELD, 'is_custom'), 'Servicio personalizado (retirado)');
    assert.equal(label(CATALOG_FIELD, 'mystery'), 'Otro (mystery)');
    assert.equal(label(CATALOG_FIELD, 'constructor'), 'Otro (constructor)');
    assert.equal(labelOrNull(GENDER, null), null);
    assert.equal(labelOrNull(GENDER, 'undisclosed'), 'Prefiere no decirlo');
    const l = withLinkLabels({ linkId: 1, direction: 'minor', minorPatientId: 2, minorName: 'M', guardianName: 'G', guardianPatientId: null, relationship: 'Madre', active: false, linkedAt: 'x', endedAt: 'y', endReason: 'adult_account_linked' });
    assert.equal(l.endReasonLabel, 'Cuenta propia al cumplir 18 años');
  });
  it('maps 51360 to WALK_IN_RECORD_NOT_FOUND (404) without leaking SQL text', () => {
    const r = toApiError({ number: 51360, message: 'secret SQL text' });
    assert.equal(r.status, 404);
    assert.equal(r.body.code, 'WALK_IN_RECORD_NOT_FOUND');
    assert.ok(!r.body.message.includes('secret'));
  });
});
