// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-hospital service purchase routes in mock mode (D-94 phase 9, lane servicios-c): who may use them (network, session, role), the strict bodies, the
// idempotent registration and sale, the review of an incident, and the mapping of the SQL numbers 51120-51132. Mock answers do NOT prove the real behavior
// (night, s+15, mandatory charge, derived labels): the SQL side is espanol/DB/pruebas/prueba_compras_servicios_hospital.sql. They run without a database xd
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
const { resetServicesHospitalMock, parseServicePurchaseBody, parseServiceSaleBody, purchaseLinesJson, saleLinesJson } = await import('../routes/servicesHospital.js');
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
  resetServicesHospitalMock();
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

async function login(access: string): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD } });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.ok(r.cookie);
  return r.cookie;
}

const PURCHASE = { registrationKey: 'reg-0001', patientId: 1, expectedTotal: 550, lines: [{ serviceId: 1, startAt: '2026-12-10T10:30:00-06:00' }, { serviceId: 2, startAt: '2026-12-10T11:00:00-06:00' }] };

const ROUTES: Array<{ method: string; path: string; role: string; body?: unknown }> = [
  { method: 'POST', path: '/api/staff/reception/service-purchases', role: 'REC-00001', body: PURCHASE },
  { method: 'GET', path: '/api/staff/reception/service-purchases', role: 'REC-00001' },
  { method: 'POST', path: '/api/staff/reception/service-requests/1/reschedule', role: 'REC-00001', body: { startAt: '2026-12-10T12:00:00-06:00' } },
  { method: 'GET', path: '/api/staff/cashier/service-purchases', role: 'CAJ-00001' },
  { method: 'GET', path: '/api/staff/cashier/service-lines?patientId=1', role: 'CAJ-00001' },
  { method: 'POST', path: '/api/staff/cashier/service-sales', role: 'CAJ-00001', body: { collectionToken: 't-1', expectedTotal: 400, patientId: 1, lines: [{ requestId: 900 }] } },
  { method: 'GET', path: '/api/staff/cashier/receipts/VTA-2026-000001/service-lines', role: 'CAJ-00001' },
  { method: 'GET', path: '/api/staff/admin/service-incidents', role: 'ADM-00001' },
  { method: 'POST', path: '/api/staff/admin/service-incidents/1/review', role: 'ADM-00001', body: { reason: 'Revisada' } },
];

describe('who may use the in-hospital service routes (RNF-03, RNF-04, D-41)', () => {
  it('answers 403 outside the hospital network, 401 without a session and 403 FORBIDDEN_ROLE for every other role', async () => {
    const all = ['REC-00001', 'CAJ-00001', 'ADM-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo'];
    for (const r of ROUTES) {
      const out = await call(r.method, r.path, { body: r.body, from: OUTSIDE });
      assert.equal(out.status, 403, r.path);
      assert.equal(out.body.code, 'OUTSIDE_HOSPITAL_NETWORK', r.path);
      assert.equal((await call(r.method, r.path, { body: r.body })).body.code, 'SESSION_INVALID', r.path);
      for (const access of all.filter((a) => a !== r.role)) {
        const o = await call(r.method, r.path, { body: r.body, cookie: await login(access) });
        assert.equal(o.status, 403, `${access} ${r.method} ${r.path}`);
        assert.equal(o.body.code, 'FORBIDDEN_ROLE');
      }
    }
  });
});

describe('reception registers and reschedules (D-94 point 3, D-109)', () => {
  it('registers once and repeats idempotently with the same key; another content is SERVICE_REGISTRATION_KEY_CONFLICT', async () => {
    const rec = await login('REC-00001');
    const first = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: PURCHASE });
    assert.equal(first.status, 201, JSON.stringify(first.body));
    assert.equal(first.body.alreadyRegistered, false);
    assert.match(first.body.folio, /^SRV-\d{4}-\d{6}$/);
    assert.deepEqual(first.body.requests.map((r: any) => r.state), ['pending_collection', 'to_perform']);
    const again = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, lines: [...PURCHASE.lines].reverse() } });
    assert.equal(again.status, 200);
    assert.equal(again.body.alreadyRegistered, true);
    assert.equal(again.body.folio, first.body.folio);
    const other = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, lines: [PURCHASE.lines[0]], expectedTotal: 150 } });
    assert.equal(other.status, 409);
    assert.equal(other.body.code, 'SERVICE_REGISTRATION_KEY_CONFLICT');
    const list = await call('GET', '/api/staff/reception/service-purchases', { cookie: rec });
    assert.equal(list.status, 200);
    assert.equal(list.body.length, 1);
  });

  it('rejects the custom service at reception (D-108) and a changed total', async () => {
    const rec = await login('REC-00001');
    const custom = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, registrationKey: 'reg-2', lines: [{ serviceId: 3, startAt: '2026-12-10T10:30:00-06:00' }], expectedTotal: 100 } });
    assert.equal(custom.body.code, 'SERVICE_NOT_SELLABLE');
    const total = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, registrationKey: 'reg-3', expectedTotal: 549 } });
    assert.equal(total.body.code, 'SALE_TOTAL_CHANGED');
  });

  it('reschedules a pending purchase and refuses a request that is not pending', async () => {
    const rec = await login('REC-00001');
    const first = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: PURCHASE });
    const [pending, payAfter] = first.body.requests;
    const ok = await call('POST', `/api/staff/reception/service-requests/${pending.requestId}/reschedule`, { cookie: rec, body: { startAt: '2026-12-11T09:00:00-06:00' } });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    assert.equal(ok.body.startAt, '2026-12-11T09:00:00-06:00');
    assert.equal(ok.body.folio, first.body.folio);
    const no = await call('POST', `/api/staff/reception/service-requests/${payAfter.requestId}/reschedule`, { cookie: rec, body: { startAt: '2026-12-11T09:00:00-06:00' } });
    assert.equal(no.body.code, 'SERVICE_RESCHEDULE_NOT_ALLOWED');
    const missing = await call('POST', '/api/staff/reception/service-requests/99999/reschedule', { cookie: rec, body: { startAt: '2026-12-11T09:00:00-06:00' } });
    assert.equal(missing.body.code, 'SERVICE_PURCHASE_NOT_FOUND');
    for (const body of [{}, { startAt: '2026-12-11T09:00:00' }, { startAt: '2026-12-11T09:00:00-06:00', extra: 1 }]) {
      const bad = await call('POST', `/api/staff/reception/service-requests/${pending.requestId}/reschedule`, { cookie: rec, body });
      assert.equal(bad.body.code, 'VALIDATION_ERROR', JSON.stringify(body));
    }
    assert.equal((await call('POST', '/api/staff/reception/service-requests/abc/reschedule', { cookie: rec, body: { startAt: '2026-12-11T09:00:00-06:00' } })).body.code, 'VALIDATION_ERROR');
  });
});

describe('strict bodies', () => {
  it('parseServicePurchaseBody rejects unknown fields, two people, offsetless starts, repeated lines and more than 10 lines', () => {
    const bad: unknown[] = [
      null, [], { ...PURCHASE, extra: true }, { ...PURCHASE, walkInCustomerId: 2 }, { ...PURCHASE, patientId: undefined },
      { ...PURCHASE, registrationKey: 'con espacio' }, { ...PURCHASE, expectedTotal: 0 }, { ...PURCHASE, expectedTotal: 1.234 },
      { ...PURCHASE, lines: [] }, { ...PURCHASE, lines: [{ serviceId: 1, startAt: '2026-12-10T10:30:00' }] },
      { ...PURCHASE, lines: [{ serviceId: 1, startAt: '2026-12-10T10:30:00-06:00', quantity: 1 }] },
      { ...PURCHASE, lines: [{ serviceId: 1, startAt: '2026-12-10T10:30:00-06:00' }, { serviceId: 1, startAt: '2026-12-10T16:30:00Z' }] },
      { ...PURCHASE, lines: Array.from({ length: 11 }, (_, i) => ({ serviceId: i + 1, startAt: '2026-12-10T10:30:00-06:00' })) },
      { ...PURCHASE, lines: [{ serviceId: 40000, startAt: '2026-12-10T10:30:00-06:00' }] },
    ];
    for (const b of bad) assert.throws(() => parseServicePurchaseBody(b), (e: any) => e.code === 'VALIDATION_ERROR', JSON.stringify(b));
    const ok = parseServicePurchaseBody({ ...PURCHASE, lines: [{ serviceId: 4, startAt: '2026-12-10T10:30:00-06:00', specialtyId: 3 }], expectedTotal: 200 });
    assert.equal(purchaseLinesJson(ok.lines), '[{"idServicio":4,"inicio":"2026-12-10T10:30:00-06:00","idEspecialidad":3}]');
  });

  it('parseServiceSaleBody keeps the three kinds of line, needs a service line and rejects a name-only buyer with SERVICE_BUYER_MISMATCH', () => {
    const base = { collectionToken: 'tok-1', expectedTotal: 520, patientId: 1 };
    const ok = parseServiceSaleBody({ ...base, lines: [{ medicationId: 1, quantity: 2 }, { requestId: 9 }, { serviceId: 3, description: ' Toma de glucosa ', reason: 'Indicación' }, { serviceId: 4, specialtyId: 2 }] });
    assert.equal(saleLinesJson(ok.lines), '[{"idMedicamento":1,"cantidad":2},{"idSolicitudServicio":9},{"idServicio":3,"descripcion":"Toma de glucosa","motivo":"Indicación"},{"idServicio":4,"idEspecialidad":2}]');
    const bad: unknown[] = [
      { ...base, lines: [{ medicationId: 1, quantity: 1 }] },
      { ...base, lines: [{ serviceId: 1, quantity: 1 }] },
      { ...base, lines: [{ requestId: 9 }, { requestId: 9 }] },
      { ...base, lines: [{ requestId: 9, medicationId: 1 }] },
      { ...base, lines: [{ serviceId: 3, description: '   ', reason: 'x' }] },
      { ...base, lines: [{ serviceId: 3, description: 'x'.repeat(301), reason: 'x' }] },
      { ...base, walkInCustomerId: 2, lines: [{ requestId: 9 }] },
      { ...base, extra: 1, lines: [{ requestId: 9 }] },
    ];
    for (const b of bad) assert.throws(() => parseServiceSaleBody(b), (e: any) => e.code === 'VALIDATION_ERROR', JSON.stringify(b));
    assert.throws(() => parseServiceSaleBody({ collectionToken: 'tok-1', expectedTotal: 10, buyerName: 'Juan', lines: [{ requestId: 9 }] }), (e: any) => e.code === 'SERVICE_BUYER_MISMATCH');
  });
});

describe('the cashier collects services (D-94 points 2 to 4, D-107)', () => {
  it('lists the mandatory line, collects it with a medication idempotently and moves the incident to paid_later', async () => {
    const caj = await login('CAJ-00001');
    const lines = await call('GET', '/api/staff/cashier/service-lines?patientId=1', { cookie: caj });
    assert.equal(lines.status, 200);
    assert.equal(lines.body.length, 1);
    assert.equal(lines.body[0].mandatory, true);
    assert.equal(lines.body[0].stateLabel, 'Realizado, por cobrar');
    assert.ok(!('result' in lines.body[0]) && !('diagnosis' in lines.body[0]));
    const missing = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { collectionToken: 't-x', expectedTotal: 150, patientId: 1, lines: [{ serviceId: 1 }] } });
    assert.equal(missing.body.code, 'SERVICE_MANDATORY_CHARGE_MISSING');
    const body = { collectionToken: 't-1', expectedTotal: 420, patientId: 1, lines: [{ medicationId: 1, quantity: 2 }, { requestId: 900 }] };
    const sale = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body });
    assert.equal(sale.status, 201, JSON.stringify(sale.body));
    assert.equal(sale.body.alreadyCollected, false);
    assert.equal(sale.body.serviceLines[0].serviceFolio, 'SRV-2026-000900');
    const again = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { ...body, lines: [...body.lines].reverse() } });
    assert.equal(again.status, 200);
    assert.equal(again.body.alreadyCollected, true);
    const conflict = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { ...body, lines: [{ requestId: 900 }], expectedTotal: 400 } });
    assert.equal(conflict.body.code, 'COLLECTION_TOKEN_CONFLICT');
    const twice = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { ...body, collectionToken: 't-2', lines: [{ requestId: 900 }], expectedTotal: 400 } });
    assert.equal(twice.body.code, 'SERVICE_NOT_COLLECTIBLE');
    const receiptLines = await call('GET', `/api/staff/cashier/receipts/${sale.body.folio}/service-lines`, { cookie: caj });
    assert.equal(receiptLines.status, 200);
    assert.equal(receiptLines.body.length, 1);
    const adm = await login('ADM-00001');
    const incidents = await call('GET', '/api/staff/admin/service-incidents?state=paid_later', { cookie: adm });
    assert.equal(incidents.body.length, 1);
    assert.equal(incidents.body[0].paidSaleFolio, sale.body.folio);
  });

  it('a buyer that is not the person of the purchase is SERVICE_BUYER_MISMATCH; a cashier-added custom service needs description and reason', async () => {
    const caj = await login('CAJ-00001');
    const other = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { collectionToken: 't-3', expectedTotal: 400, patientId: 2, lines: [{ requestId: 900 }] } });
    assert.equal(other.body.code, 'SERVICE_BUYER_MISMATCH');
    const custom = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { collectionToken: 't-4', expectedTotal: 100, patientId: 2, lines: [{ serviceId: 3, description: 'Toma de glucosa' }] } });
    assert.equal(custom.body.code, 'VALIDATION_ERROR');
    const added = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { collectionToken: 't-5', expectedTotal: 100, patientId: 2, lines: [{ serviceId: 3, description: 'Toma de glucosa', reason: 'Indicación' }] } });
    assert.equal(added.status, 201, JSON.stringify(added.body));
    assert.equal(added.body.serviceLines[0].startAt, null);
    assert.equal((await call('GET', '/api/staff/cashier/service-lines?patientId=1&walkInCustomerId=2', { cookie: caj })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('GET', '/api/staff/cashier/service-lines', { cookie: caj })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('GET', '/api/staff/cashier/receipts/VTA-1/service-lines', { cookie: caj })).body.code, 'VALIDATION_ERROR');
  });
});

describe('the administrator reviews an incident (D-107)', () => {
  it('needs a reason, reviews once and keeps the debt collectible', async () => {
    const adm = await login('ADM-00001');
    for (const body of [{}, { reason: '   ' }, { reason: 'x'.repeat(501) }, { reason: 'ok', extra: 1 }]) {
      assert.equal((await call('POST', '/api/staff/admin/service-incidents/1/review', { cookie: adm, body })).body.code, 'VALIDATION_ERROR', JSON.stringify(body));
    }
    const ok = await call('POST', '/api/staff/admin/service-incidents/1/review', { cookie: adm, body: { reason: ' Se comprometió a pagar ' } });
    assert.equal(ok.status, 200);
    assert.equal(ok.body.state, 'reviewed');
    assert.equal(ok.body.reviewReason, 'Se comprometió a pagar');
    assert.equal(ok.body.reviewer, 'ADM-00001');
    assert.equal((await call('POST', '/api/staff/admin/service-incidents/1/review', { cookie: adm, body: { reason: 'otra' } })).body.code, 'SERVICE_INCIDENT_NOT_PENDING');
    assert.equal((await call('POST', '/api/staff/admin/service-incidents/99/review', { cookie: adm, body: { reason: 'otra' } })).body.code, 'SERVICE_INCIDENT_NOT_FOUND');
    assert.equal((await call('GET', '/api/staff/admin/service-incidents?state=other', { cookie: adm })).body.code, 'VALIDATION_ERROR');
    const caj = await login('CAJ-00001');
    const lines = await call('GET', '/api/staff/cashier/service-lines?patientId=1', { cookie: caj });
    assert.equal(lines.body[0].incidentState, 'reviewed');
    assert.equal(lines.body[0].mandatory, true);
  });
});

describe('SQL numbers of 021 map to their codes', () => {
  it('maps 51120 to 51132 (without 51122) to the ErrorCode and status of errors.ts', () => {
    const expected: Array<[number, string, number]> = [
      [51120, 'SERVICE_NIGHT_IN_PERSON', 422], [51121, 'SERVICE_COLLECTION_EXPIRED', 409], [51123, 'SERVICE_NOT_COLLECTIBLE', 409], [51124, 'SERVICE_BUYER_MISMATCH', 422],
      [51125, 'SERVICE_PURCHASE_NOT_FOUND', 404], [51126, 'SERVICE_REGISTRATION_KEY_CONFLICT', 409], [51127, 'SERVICE_INCIDENT_NOT_FOUND', 404], [51128, 'SERVICE_INCIDENT_NOT_PENDING', 409],
      [51129, 'SERVICE_RESCHEDULE_NOT_ALLOWED', 422], [51130, 'SERVICE_NOT_SELLABLE', 422], [51131, 'SERVICE_START_RULE', 422], [51132, 'SERVICE_MANDATORY_CHARGE_MISSING', 422],
    ];
    for (const [number, code, status] of expected) {
      const out = toApiError(Object.assign(new Error('x'), { number }));
      assert.equal(out.body.code, code, String(number));
      assert.equal(out.status, status, String(number));
    }
    assert.equal(toApiError(Object.assign(new Error('x'), { number: 50021 })).body.code, 'INTERNAL_ERROR');
  });
});
