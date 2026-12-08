// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-hospital service purchase routes in mock mode (D-94 phase 9, lane servicios-c): who may use them (network, session, role), the strict bodies, the
// idempotent registration and sale, the retired incident, custom-service and cashier-added-service parts (404 or VALIDATION_ERROR), and the mapping of the SQL
// numbers 51121-51131. Mock answers do NOT prove the real behavior (s+15, derived labels): the SQL side is espanol/DB/pruebas/prueba_compras_servicios_hospital.sql.
// They run without a database xd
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
const { resetServicesHospitalMock, parseServicePurchaseBody, parseServiceSaleBody, purchaseLinesJson, saleLinesJson, toRequestLine } = await import('../routes/servicesHospital.js');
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

// The ids and prices are the ones of GET /api/services/catalog (servicesMock.ts): 1 costs 320, 2 costs 450, 3 costs 400 xd
const PURCHASE = { registrationKey: 'reg-0001', patientId: 1, expectedTotal: 770, lines: [{ serviceId: 1, startAt: '2026-12-10T10:30:00-06:00' }, { serviceId: 2, startAt: '2026-12-10T11:00:00-06:00' }] };

const ROUTES: Array<{ method: string; path: string; role: string; body?: unknown }> = [
  { method: 'POST', path: '/api/staff/reception/service-purchases', role: 'REC-00001', body: PURCHASE },
  { method: 'GET', path: '/api/staff/reception/service-purchases', role: 'REC-00001' },
  { method: 'POST', path: '/api/staff/reception/service-requests/1/reschedule', role: 'REC-00001', body: { startAt: '2026-12-10T12:00:00-06:00' } },
  { method: 'GET', path: '/api/staff/cashier/service-purchases', role: 'CAJ-00001' },
  { method: 'GET', path: '/api/staff/cashier/service-lines?patientId=1', role: 'CAJ-00001' },
  { method: 'POST', path: '/api/staff/cashier/service-sales', role: 'CAJ-00001', body: { collectionToken: 't-1', expectedTotal: 320, patientId: 1, lines: [{ requestId: 1 }] } },
  { method: 'GET', path: '/api/staff/cashier/receipts/VTA-2026-000001/service-lines', role: 'CAJ-00001' },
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
    assert.deepEqual(first.body.requests.map((r: any) => r.state), ['pending_collection', 'pending_collection']);
    assert.deepEqual(first.body.requests.map((r: any) => r.price), [320, 450]);
    assert.ok(first.body.requests.every((r: any) => r.collectibleUntil !== null && !('payBefore' in r)));
    const again = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, lines: [...PURCHASE.lines].reverse() } });
    assert.equal(again.status, 200);
    assert.equal(again.body.alreadyRegistered, true);
    assert.equal(again.body.folio, first.body.folio);
    const other = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, lines: [PURCHASE.lines[0]], expectedTotal: 320 } });
    assert.equal(other.status, 409);
    assert.equal(other.body.code, 'SERVICE_REGISTRATION_KEY_CONFLICT');
    const list = await call('GET', '/api/staff/reception/service-purchases', { cookie: rec });
    assert.equal(list.status, 200);
    assert.equal(list.body.length, 1);
  });

  it('R1: reception sells only the services of the catalog (an unknown id, the old custom service id 4, is SERVICE_NOT_SELLABLE) and a changed total is SALE_TOTAL_CHANGED', async () => {
    const rec = await login('REC-00001');
    const unknown = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, registrationKey: 'reg-2', lines: [{ serviceId: 4, startAt: '2026-12-10T10:30:00-06:00' }], expectedTotal: 100 } });
    assert.equal(unknown.body.code, 'SERVICE_NOT_SELLABLE');
    const total = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, registrationKey: 'reg-3', expectedTotal: 769 } });
    assert.equal(total.body.code, 'SALE_TOTAL_CHANGED');
    const vaccine = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, registrationKey: 'reg-4', lines: [{ serviceId: 3, startAt: '2026-12-10T10:30:00-06:00' }], expectedTotal: 400 } });
    assert.equal(vaccine.status, 201, JSON.stringify(vaccine.body));
    assert.equal(vaccine.body.requests[0].state, 'pending_collection'); // no pay-after service any more (D-83)
    assert.equal(vaccine.body.requests[0].laboratory, 'Laboratorio de Pediatría');
  });

  it('reschedules a pending purchase and refuses a request that is not pending', async () => {
    const rec = await login('REC-00001');
    const first = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: PURCHASE });
    const [pending, other] = first.body.requests;
    // collecting a request takes it out of «Pendiente de cobro»
    const caj = await login('CAJ-00001');
    const paid = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { collectionToken: 'tok-resch', expectedTotal: 450, patientId: 1, lines: [{ requestId: other.requestId }] } });
    assert.equal(paid.status, 201, JSON.stringify(paid.body));
    const ok = await call('POST', `/api/staff/reception/service-requests/${pending.requestId}/reschedule`, { cookie: rec, body: { startAt: '2026-12-11T09:00:00-06:00' } });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    assert.equal(ok.body.startAt, '2026-12-11T09:00:00-06:00');
    assert.equal(ok.body.folio, first.body.folio);
    const no = await call('POST', `/api/staff/reception/service-requests/${other.requestId}/reschedule`, { cookie: rec, body: { startAt: '2026-12-11T09:00:00-06:00' } });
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

  it('parseServiceSaleBody keeps the two kinds of line, needs a service line and rejects a name-only buyer with SERVICE_BUYER_MISMATCH', () => {
    const base = { collectionToken: 'tok-1', expectedTotal: 520, patientId: 1 };
    const ok = parseServiceSaleBody({ ...base, lines: [{ medicationId: 1, quantity: 2 }, { requestId: 9 }] });
    assert.equal(saleLinesJson(ok.lines), '[{"idMedicamento":1,"cantidad":2},{"idSolicitudServicio":9}]');
    const bad: unknown[] = [
      { ...base, lines: [{ medicationId: 1, quantity: 1 }] },
      { ...base, lines: [{ serviceId: 1, quantity: 1 }] },
      { ...base, lines: [{ serviceId: 4, specialtyId: 2 }, { requestId: 9 }] }, // the cashier adds no service (D-119 point 1)
      { ...base, lines: [{ serviceId: 3, description: 'Toma de glucosa', reason: 'Indicación' }, { requestId: 9 }] }, // nor the custom one
      { ...base, lines: [{ requestId: 9 }, { requestId: 9 }] },
      { ...base, lines: [{ requestId: 9, medicationId: 1 }] },
      { ...base, walkInCustomerId: 2, lines: [{ requestId: 9 }] },
      { ...base, extra: 1, lines: [{ requestId: 9 }] },
      { ...base, documentAction: 'retained', lines: [{ requestId: 9 }] }, // withdrawn by 035
      { ...base, validityAndBalanceConfirmed: true, lines: [{ requestId: 9 }] }, // withdrawn by 035
    ];
    for (const b of bad) assert.throws(() => parseServiceSaleBody(b), (e: any) => e.code === 'VALIDATION_ERROR', JSON.stringify(b));
    assert.throws(() => parseServiceSaleBody({ collectionToken: 'tok-1', expectedTotal: 10, buyerName: 'Juan', lines: [{ requestId: 9 }] }), (e: any) => e.code === 'SERVICE_BUYER_MISMATCH');
  });
});

describe('the cashier collects services (D-94 points 2 to 4, D-119 point 1)', () => {
  async function register(patientId = 1) {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/service-purchases', { cookie: rec, body: { ...PURCHASE, patientId } });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    return r.body;
  }

  it('lists the collectible lines, collects one with a medication at its real price idempotently, and lists the receipt lines', async () => {
    const purchase = await register();
    const [first] = purchase.requests;
    const caj = await login('CAJ-00001');
    const lines = await call('GET', '/api/staff/cashier/service-lines?patientId=1', { cookie: caj });
    assert.equal(lines.status, 200);
    assert.equal(lines.body.length, 2);
    assert.deepEqual(lines.body.map((l: any) => l.stateLabel), ['Pendiente de cobro', 'Pendiente de cobro']);
    assert.ok(lines.body.every((l: any) => !('payBefore' in l) && !('incidentState' in l) && !('mandatory' in l)));
    assert.ok(!('result' in lines.body[0]) && !('diagnosis' in lines.body[0]));
    const purchases = await call('GET', '/api/staff/cashier/service-purchases', { cookie: caj });
    assert.equal(purchases.body[0].pendingCount, 2);
    assert.ok(!('mandatoryCount' in purchases.body[0]));
    // C6: the medication is charged at its real unit price (Paracetamol, 45.50): 2 x 45.50 + 320 = 411
    const body = { collectionToken: 't-1', expectedTotal: 411, patientId: 1, lines: [{ medicationId: 1, quantity: 2 }, { requestId: first.requestId }] };
    const wrong = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { ...body, collectionToken: 't-0', expectedTotal: 340 } }); // the old simulated 10 per unit
    assert.equal(wrong.body.code, 'SALE_TOTAL_CHANGED');
    const sale = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body });
    assert.equal(sale.status, 201, JSON.stringify(sale.body));
    assert.equal(sale.body.alreadyCollected, false);
    assert.equal(sale.body.total, 411);
    assert.equal(sale.body.serviceLines[0].serviceFolio, purchase.folio);
    assert.ok(!('documentAction' in sale.body));
    const again = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { ...body, lines: [...body.lines].reverse() } });
    assert.equal(again.status, 200);
    assert.equal(again.body.alreadyCollected, true);
    const conflict = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { ...body, lines: [{ requestId: first.requestId }], expectedTotal: 320 } });
    assert.equal(conflict.body.code, 'COLLECTION_TOKEN_CONFLICT');
    const twice = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { ...body, collectionToken: 't-2', lines: [{ requestId: first.requestId }], expectedTotal: 320 } });
    assert.equal(twice.body.code, 'SERVICE_NOT_COLLECTIBLE');
    const receiptLines = await call('GET', `/api/staff/cashier/receipts/${sale.body.folio}/service-lines`, { cookie: caj });
    assert.equal(receiptLines.status, 200);
    assert.equal(receiptLines.body.length, 1);
    assert.equal((await call('GET', '/api/staff/cashier/service-lines?patientId=1', { cookie: caj })).body.length, 1);
  });

  it('a buyer that is not the person of the purchase is SERVICE_BUYER_MISMATCH; an unknown request is SERVICE_PURCHASE_NOT_FOUND; the cashier adds no service line', async () => {
    const purchase = await register();
    const caj = await login('CAJ-00001');
    const other = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { collectionToken: 't-3', expectedTotal: 320, patientId: 2, lines: [{ requestId: purchase.requests[0].requestId }] } });
    assert.equal(other.body.code, 'SERVICE_BUYER_MISMATCH');
    assert.equal((await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { collectionToken: 't-3b', expectedTotal: 320, patientId: 1, lines: [{ requestId: 99999 }] } })).body.code, 'SERVICE_PURCHASE_NOT_FOUND');
    for (const line of [{ serviceId: 1 }, { serviceId: 3, description: 'Toma de glucosa', reason: 'Indicación' }]) {
      const added = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body: { collectionToken: 't-4', expectedTotal: 100, patientId: 2, lines: [line] } });
      assert.equal(added.status, 400, JSON.stringify(line));
      assert.equal(added.body.code, 'VALIDATION_ERROR');
    }
    assert.equal((await call('GET', '/api/staff/cashier/service-lines?patientId=1&walkInCustomerId=2', { cookie: caj })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('GET', '/api/staff/cashier/service-lines', { cookie: caj })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('GET', '/api/staff/cashier/receipts/VTA-1/service-lines', { cookie: caj })).body.code, 'VALIDATION_ERROR');
  });

  it('a sale with a hospital prescription is in the name of its patient: another buyer is PRESCRIPTION_PATIENT_MISMATCH', async () => {
    const purchase = await register(2);
    const caj = await login('CAJ-00001');
    const body = { collectionToken: 't-5', expectedTotal: 320, patientId: 2, lines: [{ requestId: purchase.requests[0].requestId }], prescriptionSource: 'hospital', prescriptionFolio: 'RCT-2026-000001' };
    const r = await call('POST', '/api/staff/cashier/service-sales', { cookie: caj, body });
    assert.equal(r.status, 422, JSON.stringify(r.body));
    assert.equal(r.body.code, 'PRESCRIPTION_PATIENT_MISMATCH');
  });
});

describe('the retired parts answer 404 (D-119 points 4 and 5; 036)', () => {
  it('the administrator routes of the service incidents no longer exist, for the administrator or any other role', async () => {
    const adm = await login('ADM-00001');
    const caj = await login('CAJ-00001');
    for (const cookie of [adm, caj]) {
      for (const [method, path, body] of [['GET', '/api/staff/admin/service-incidents', undefined], ['GET', '/api/staff/admin/service-incidents?state=pending', undefined], ['POST', '/api/staff/admin/service-incidents/1/review', { reason: 'x' }]] as const) {
        const r = await call(method, path, { cookie, body });
        assert.equal(r.status, 404, `${method} ${path}`);
        assert.equal(r.body.code, 'NOT_FOUND');
      }
    }
  });
});

describe('SQL numbers of 021 map to their codes', () => {
  it('maps 51121 to 51131 (without 51122) to the ErrorCode and status of errors.ts; 51120, 51127, 51128 and 51132 are retired', () => {
    const expected: Array<[number, string, number]> = [
      [51121, 'SERVICE_COLLECTION_EXPIRED', 409], [51123, 'SERVICE_NOT_COLLECTIBLE', 409], [51124, 'SERVICE_BUYER_MISMATCH', 422],
      [51125, 'SERVICE_PURCHASE_NOT_FOUND', 404], [51126, 'SERVICE_REGISTRATION_KEY_CONFLICT', 409],
      [51129, 'SERVICE_RESCHEDULE_NOT_ALLOWED', 422], [51130, 'SERVICE_NOT_SELLABLE', 422], [51131, 'SERVICE_START_RULE', 422], [51260, 'PRESCRIPTION_PATIENT_MISMATCH', 422],
    ];
    for (const [number, code, status] of expected) {
      const out = toApiError(Object.assign(new Error('x'), { number }));
      assert.equal(out.body.code, code, String(number));
      assert.equal(out.status, status, String(number));
    }
    for (const number of [51120, 51127, 51128, 51132, 51171, 50021]) assert.equal(toApiError(Object.assign(new Error('x'), { number })).body.code, 'INTERNAL_ERROR', String(number));
  });
});

describe('request lines of the database path', () => {
  it('a same-key repeat of a collected purchase keeps collectibleUntil null, never the string "null" xd', () => {
    const base = { requestId: 1, serviceId: 2, service: 'Biometría hemática', laboratory: 'Laboratorio de Servicios generales', startAt: new Date('2026-12-10T16:30:00Z'), endAt: new Date('2026-12-10T17:30:00Z'), state: 'to_perform', price: 320 };
    assert.equal(toRequestLine({ ...base, collectibleUntil: null }).collectibleUntil, null);
    assert.equal(typeof toRequestLine({ ...base, collectibleUntil: new Date('2026-12-10T16:45:00Z') }).collectibleUntil, 'string');
  });
});
