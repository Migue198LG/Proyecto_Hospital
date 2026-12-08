// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Cashier routes in mock mode (lane L6, SPEC-015): who may use them (network, session, role), the strict request bodies, the idempotent sale and its
// error mapping, and that the actor is the session's. Mock answers do NOT prove the real behavior: the SQL side is espanol/DB/pruebas/prueba_ventas_caja.sql
// and prueba_concurrencia_caja.sh. They run without a database. xd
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
const { resetAdminMock } = await import('../adminMock.js');
const { phoneDigits } = await import('../routes/cashier.js');

const INSIDE = '10.1.1.5';
const OUTSIDE = '203.0.113.9';
const ORIGIN = 'http://localhost:3000';
const BASE_PATH = '/api/staff/cashier';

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
  resetAdminMock();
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

const cashier = () => login('CAJ-00001');
const sale = (cookie: string, body: Record<string, unknown>) => call('POST', `${BASE_PATH}/sales`, { cookie, body });
const SALE = { collectionToken: 'tok-0001', expectedTotal: 91, patientId: 1, lines: [{ medicationId: 1, quantity: 2 }] };

describe('who may use the cashier routes (RNF-03, RNF-04, D-41)', () => {
  it('answers 401 without a session and 403 for every other role, on every route', async () => {
    const reads = [`${BASE_PATH}/medications`, `${BASE_PATH}/receipts`, `${BASE_PATH}/buyers?q=demo`, `${BASE_PATH}/prescriptions/REC-2026-000001`, `${BASE_PATH}/receipts/VTA-2026-000001`];
    for (const path of reads) {
      assert.equal((await call('GET', path)).body.code, 'SESSION_INVALID', path);
      for (const access of ['ADM-00001', 'REC-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo']) {
        const r = await call('GET', path, { cookie: await login(access) });
        assert.equal(r.status, 403, `${access} ${path}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
    const post = await call('POST', `${BASE_PATH}/sales`, { cookie: await login('REC-00001'), body: SALE });
    assert.equal(post.body.code, 'FORBIDDEN_ROLE');
  });

  it('rejects the cashier from outside the hospital network, before any data', async () => {
    const cookie = await cashier();
    for (const [method, path] of [['GET', `${BASE_PATH}/medications`], ['POST', `${BASE_PATH}/sales`]] as const) {
      const r = await call(method, path, { cookie, from: OUTSIDE, body: method === 'POST' ? SALE : undefined });
      assert.equal(r.status, 403);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    }
  });
});

describe('reads', () => {
  it('looks a prescription up by folio and returns only the folio and the medication names (RN-31)', async () => {
    const cookie = await cashier();
    const r = await call('GET', `${BASE_PATH}/prescriptions/REC-2026-000001`, { cookie });
    assert.equal(r.status, 200);
    assert.deepEqual(Object.keys(r.body).sort(), ['folio', 'medications']);
    assert.deepEqual(r.body.medications.map((m: any) => Object.keys(m).sort()), [['lineNumber', 'name'], ['lineNumber', 'name']]);
    const none = await call('GET', `${BASE_PATH}/prescriptions/REC-2026-999999`, { cookie });
    assert.equal(none.status, 404);
    assert.equal(none.body.code, 'PRESCRIPTION_NOT_FOUND');
    assert.equal((await call('GET', `${BASE_PATH}/prescriptions/a%20b`, { cookie })).body.code, 'VALIDATION_ERROR');
  });

  it('searches buyers and lists the active medications with stock', async () => {
    const cookie = await cashier();
    const buyers = await call('GET', `${BASE_PATH}/buyers?q=demo`, { cookie });
    assert.equal(buyers.status, 200);
    assert.ok(buyers.body.some((b: any) => b.kind === 'patient') && buyers.body.some((b: any) => b.kind === 'walk_in'));
    // D-119 point 1: a walk-in customer is also found by telephone, which the answer never carries xd
    const byPhone = await call('GET', `${BASE_PATH}/buyers?q=${encodeURIComponent('55 5200-1001')}`, { cookie });
    assert.deepEqual(byPhone.body, [{ kind: 'walk_in', id: 1, fullName: 'Cliente Demo Sin Cuenta', email: null }]);
    assert.deepEqual((await call('GET', `${BASE_PATH}/buyers?q=999`, { cookie })).body, []);
    assert.equal(phoneDigits('+52 (55) 5200-1001'), '525552001001');
    assert.equal(phoneDigits('Ana 5552'), null);
    assert.equal(phoneDigits('123'), null);
    assert.equal((await call('GET', `${BASE_PATH}/buyers?q=a`, { cookie })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('GET', `${BASE_PATH}/buyers`, { cookie })).body.code, 'VALIDATION_ERROR');
    const meds = await call('GET', `${BASE_PATH}/medications`, { cookie });
    assert.equal(meds.status, 200);
    assert.ok(meds.body.every((m: any) => typeof m.stock === 'number'));
    assert.ok(!meds.body.some((m: any) => m.medicationId === 4)); // inactive xd
  });
});

describe('the sale', () => {
  it('answers 201 the first time and 200 with alreadyCollected for the same token, taking the stock once', async () => {
    const cookie = await cashier();
    const first = await sale(cookie, SALE);
    assert.equal(first.status, 201, JSON.stringify(first.body));
    assert.equal(first.body.alreadyCollected, false);
    assert.equal(first.body.total, 91);
    assert.equal(first.body.cashierId, 'CAJ-00001'); // the actor is the session's xd
    assert.match(first.body.folio, /^VTA-\d{4}-\d{6}$/);
    const again = await sale(cookie, SALE);
    assert.equal(again.status, 200);
    assert.equal(again.body.alreadyCollected, true);
    assert.equal(again.body.folio, first.body.folio);
    const meds = await call('GET', `${BASE_PATH}/medications`, { cookie });
    assert.equal(meds.body.find((m: any) => m.medicationId === 1).stock, 18);
  });

  it('answers 409 when the token is reused with another sale, and when the total or the stock changed', async () => {
    const cookie = await cashier();
    assert.equal((await sale(cookie, SALE)).status, 201);
    const other = await sale(cookie, { ...SALE, expectedTotal: 136.5, lines: [{ medicationId: 1, quantity: 3 }] });
    assert.equal(other.status, 409);
    assert.equal(other.body.code, 'COLLECTION_TOKEN_CONFLICT');
    const total = await sale(cookie, { ...SALE, collectionToken: 'tok-0002', expectedTotal: 90 });
    assert.equal(total.body.code, 'SALE_TOTAL_CHANGED');
    const stock = await sale(cookie, { ...SALE, collectionToken: 'tok-0003', expectedTotal: 955.5, lines: [{ medicationId: 1, quantity: 21 }] });
    assert.equal(stock.status, 409);
    assert.equal(stock.body.code, 'INSUFFICIENT_STOCK');
  });

  it('rejects an inactive medication, a missing prescription verification and an unknown buyer', async () => {
    const cookie = await cashier();
    const inactive = await sale(cookie, { ...SALE, collectionToken: 'tok-0004', expectedTotal: 80, lines: [{ medicationId: 4, quantity: 1 }] });
    assert.equal(inactive.status, 422);
    assert.equal(inactive.body.code, 'MEDICATION_UNAVAILABLE');
    const rx = { ...SALE, collectionToken: 'tok-0005', expectedTotal: 120, lines: [{ medicationId: 2, quantity: 1 }] };
    const noVerification = await sale(cookie, rx);
    assert.equal(noVerification.status, 422);
    assert.equal(noVerification.body.code, 'PRESCRIPTION_VERIFICATION_INVALID');
    const verified = await sale(cookie, { ...rx, prescriptionSource: 'hospital', prescriptionFolio: 'REC-2026-000001', prescriptionConfirmed: true, antibioticRecorded: true });
    assert.equal(verified.status, 201, JSON.stringify(verified.body));
    const buyer = await sale(cookie, { ...SALE, collectionToken: 'tok-0006', patientId: 99 });
    assert.equal(buyer.status, 404);
    assert.equal(buyer.body.code, 'BUYER_NOT_FOUND');
  });

  it('D-119 point 3: a hospital prescription is sold in the name of its patient; another patient, a customer or a free name is 422 PRESCRIPTION_PATIENT_MISMATCH', async () => {
    const cookie = await cashier();
    const rx = { collectionToken: 'tok-0100', expectedTotal: 120, lines: [{ medicationId: 2, quantity: 1 }], prescriptionSource: 'hospital', prescriptionFolio: 'REC-2026-000001', prescriptionConfirmed: true, antibioticRecorded: true };
    const mismatches: Array<Record<string, unknown>> = [{ patientId: 2 }, { walkInCustomerId: 1 }, { buyerName: 'Otra Persona' }];
    for (const [i, buyer] of mismatches.entries()) {
      const r = await sale(cookie, { ...rx, collectionToken: `tok-010${i + 1}`, ...buyer });
      assert.equal(r.status, 422, JSON.stringify(buyer));
      assert.equal(r.body.code, 'PRESCRIPTION_PATIENT_MISMATCH');
    }
    // the server no longer demands a buyer: with none, the sale is in the name of the prescription's patient
    const derived = await sale(cookie, rx);
    assert.equal(derived.status, 201, JSON.stringify(derived.body));
    assert.equal(derived.body.buyerKind, 'patient');
    assert.equal(derived.body.buyer, 'Paciente Demo Adulto');
    const named = await sale(cookie, { ...rx, collectionToken: 'tok-0110', patientId: 1 });
    assert.equal(named.status, 201, JSON.stringify(named.body));
    // no buyer and no hospital prescription is still a 400, and so is no buyer with an unknown hospital folio (404 PRESCRIPTION_NOT_FOUND)
    assert.equal((await sale(cookie, { ...rx, collectionToken: 'tok-0111', prescriptionSource: 'external' })).status, 400);
    assert.equal((await sale(cookie, { ...rx, collectionToken: 'tok-0112', prescriptionFolio: 'REC-2026-999999' })).body.code, 'PRESCRIPTION_NOT_FOUND');
  });

  it('validates the body strictly: unknown fields (also a forged cashier), service lines, two buyers, bad token and bad lines', async () => {
    const cookie = await cashier();
    const bad: Array<Record<string, unknown>> = [
      { ...SALE, cashierId: 'CAJ-99999' },
      { ...SALE, identificador_cajero: 'CAJ-99999' },
      { ...SALE, lines: [{ medicationId: 1, quantity: 2, serviceId: 3 }] },
      { ...SALE, lines: [{ serviceId: 3, quantity: 1 }] },
      { ...SALE, walkInCustomerId: 1 },
      { ...SALE, patientId: undefined },
      { ...SALE, collectionToken: 'has space' },
      { ...SALE, collectionToken: 'x'.repeat(41) },
      { ...SALE, expectedTotal: 0 },
      { ...SALE, expectedTotal: 10.123 },
      { ...SALE, expectedTotal: '91' },
      { ...SALE, lines: [] },
      { ...SALE, lines: [{ medicationId: 1, quantity: 0 }] },
      { ...SALE, lines: [{ medicationId: 1, quantity: 1.5 }] },
      { ...SALE, lines: [{ medicationId: 1, quantity: 1 }, { medicationId: 1, quantity: 1 }] },
      { ...SALE, prescriptionSource: 'other' },
      { ...SALE, documentAction: 'x' }, // withdrawn by 035: now an unknown key
      { ...SALE, validityAndBalanceConfirmed: true }, // withdrawn by 035
    ];
    for (const body of bad) {
      const r = await sale(cookie, body);
      assert.equal(r.status, 400, JSON.stringify(body));
      assert.equal(r.body.code, 'VALIDATION_ERROR');
    }
    const notObject = await call('POST', `${BASE_PATH}/sales`, { cookie, body: [] });
    assert.equal(notObject.status, 400);
  });

  it('lists the receipts and gives one with its lines; an unknown folio is 404 SALE_NOT_FOUND', async () => {
    const cookie = await cashier();
    const made = await sale(cookie, SALE);
    const list = await call('GET', `${BASE_PATH}/receipts`, { cookie });
    assert.equal(list.status, 200);
    assert.equal(list.body[0].folio, made.body.folio);
    const detail = await call('GET', `${BASE_PATH}/receipts/${made.body.folio}`, { cookie });
    assert.equal(detail.status, 200);
    assert.equal(detail.body.lines.length, 1);
    assert.equal(detail.body.lines[0].lineTotal, 91);
    const none = await call('GET', `${BASE_PATH}/receipts/VTA-2026-999999`, { cookie });
    assert.equal(none.status, 404);
    assert.equal(none.body.code, 'SALE_NOT_FOUND');
    assert.equal((await call('GET', `${BASE_PATH}/receipts/abc`, { cookie })).body.code, 'VALIDATION_ERROR');
  });
});
