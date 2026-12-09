// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Public payment page (041; D-139, D-138) in mock mode: exact answer shapes, one identical 404 for every failed pair, the two limiters and the idempotent payment. Mock answers do NOT prove
// the SQL; that is the SQL test of migration 041. xd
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
const { resetPublicLimiter, publicPaymentLimits } = await import('../publicLimiter.js');
const { toOffsetIso } = await import('../time.js');

const OUTSIDE = '203.0.113.9';
const ORIGIN = 'http://localhost:3000';
const K1 = '6f1c2a54-0b7e-4d0e-9a53-3b9f4f0c1b01';
const LOOKUP = '/api/public/appointment-payment/lookup';
const PAY = '/api/public/appointment-payment/pay';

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
  resetPublicLimiter();
});

interface Reply {
  status: number;
  body: any;
  headers: Headers;
  cookie: string | null;
}
async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; key?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? OUTSIDE, Origin: ORIGIN };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.key) headers['Idempotency-Key'] = opts.key;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, headers: res.headers, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null };
}

function startOn(hour: number): string {
  for (let d = 5; d < 15; d++) {
    const date = toOffsetIso(new Date(Date.now() + d * 86_400_000)).slice(0, 10);
    const weekday = new Date(`${date}T12:00:00-06:00`).getUTCDay();
    if (weekday >= 1 && weekday <= 5) return `${date}T${String(hour).padStart(2, '0')}:00:00-06:00`;
  }
  throw new Error('no weekday found');
}

// Books through the patient API and returns the pair the public page asks for xd
async function booked(doctorId: number, specialtyId: number, hour: number): Promise<{ folio: string; reference: string }> {
  const login = await call('POST', '/api/auth/login', { body: { access: 'paciente.demo@correo.demo', password: MOCK_PASSWORD } });
  const r = await call('POST', '/api/appointments', { cookie: login.cookie, body: { doctorId, specialtyId, startAt: startOn(hour) } });
  assert.equal(r.status, 201, JSON.stringify(r.body));
  assert.match(r.body.paymentReference, /^\d{20}$/);
  return { folio: r.body.folio, reference: r.body.paymentReference };
}

describe('public payment: lookup and pay (D-139)', () => {
  // The mock keeps its bookings between tests: two appointments are made once, one only read and one paid xd
  let readOnly: { folio: string; reference: string };
  let toPay: { folio: string; reference: string };
  before(async () => {
    readOnly = await booked(1, 1, 10);
    toPay = await booked(4, 3, 15);
  });

  it('lookup answers exactly four keys, no store, and needs no session', async () => {
    const pair = readOnly;
    const r = await call('POST', LOOKUP, { body: pair });
    assert.equal(r.status, 200);
    assert.deepEqual(Object.keys(r.body).sort(), ['amount', 'currency', 'paymentDeadline', 'status']);
    assert.equal(r.body.status, 'pending');
    assert.equal(r.body.currency, 'MXN');
    assert.equal(r.headers.get('cache-control'), 'no-store');
  });

  it('pay answers exactly five keys, then the lookup shows paid; a replay with the same key is matched again', async () => {
    const pair = toPay;
    const r = await call('POST', PAY, { body: pair, key: K1 });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.deepEqual(Object.keys(r.body).sort(), ['amount', 'currency', 'outcome', 'paidAt', 'status']);
    assert.equal(r.body.outcome, 'matched');
    assert.equal(r.body.status, 'paid');
    assert.equal((await call('POST', LOOKUP, { body: pair })).body.status, 'paid');
    const again = await call('POST', PAY, { body: pair, key: K1 });
    assert.equal(again.status, 200);
    assert.equal(again.body.status, 'paid');
    // The replay is the same answer, not just another paid one: the same outcome and the same paidAt (the payment is not made twice)
    assert.equal(again.body.outcome, r.body.outcome);
    assert.equal(again.body.paidAt, r.body.paidAt);
    assert.deepEqual(again.body, r.body);
  });

  it('simulate declined writes nothing: the lookup stays pending', async () => {
    const pair = readOnly;
    const r = await call('POST', PAY, { body: { ...pair, simulate: 'declined' }, key: K1 });
    assert.equal(r.status, 200);
    assert.equal(r.body.outcome, 'declined');
    assert.equal(r.body.paidAt, null);
    assert.equal((await call('POST', LOOKUP, { body: pair })).body.status, 'pending');
  });

  it('pay without a valid Idempotency-Key is 400 VALIDATION_ERROR', async () => {
    const pair = readOnly;
    assert.equal((await call('POST', PAY, { body: pair })).status, 400);
    assert.equal((await call('POST', PAY, { body: pair, key: 'not-a-uuid' })).status, 400);
  });

  it('wrong folio, wrong reference and bad format give the same 404 body', async () => {
    const pair = readOnly;
    const replies = [
      await call('POST', LOOKUP, { body: { folio: 'CIT-2026-999999', reference: pair.reference } }),
      await call('POST', LOOKUP, { body: { folio: pair.folio, reference: '0'.repeat(20) } }),
      await call('POST', LOOKUP, { body: { folio: 'x', reference: 'y' } }),
      await call('POST', PAY, { body: { folio: pair.folio, reference: '1'.repeat(20) }, key: K1 }),
    ];
    for (const r of replies) {
      assert.equal(r.status, 404);
      assert.equal(r.body.code, 'PUBLIC_PAYMENT_NOT_FOUND');
      assert.deepEqual(r.body, replies[0]!.body);
    }
  });

  it('a body that is not an object is 400 VALIDATION_ERROR', async () => {
    assert.equal((await call('POST', LOOKUP, { body: { folio: 1, reference: 2 } })).status, 400);
  });

  it('the address limiter answers 429 RATE_LIMITED past its maximum, on every request', async () => {
    const pair = readOnly;
    for (let i = 0; i < publicPaymentLimits.perAddress; i++) assert.equal((await call('POST', LOOKUP, { body: pair, from: '198.51.100.7' })).status, 200);
    const r = await call('POST', LOOKUP, { body: pair, from: '198.51.100.7' });
    assert.equal(r.status, 429);
    assert.equal(r.body.code, 'RATE_LIMITED');
  });

  it('the folio limiter counts failures over all addresses and never blocks the correct pair', async () => {
    const pair = readOnly;
    for (let i = 0; i < publicPaymentLimits.failuresPerFolio; i++) {
      const r = await call('POST', LOOKUP, { body: { folio: pair.folio, reference: String(i).padStart(20, '0') }, from: `198.51.100.${i + 10}` });
      assert.equal(r.status, 404);
    }
    const blocked = await call('POST', LOOKUP, { body: { folio: pair.folio, reference: '9'.repeat(20) }, from: '192.0.2.200' });
    assert.equal(blocked.status, 429);
    const ok = await call('POST', LOOKUP, { body: pair, from: '192.0.2.201' });
    assert.equal(ok.status, 200);
  });
});
