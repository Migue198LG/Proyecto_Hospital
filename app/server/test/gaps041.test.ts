// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// 041_reembolso_caso_pago_publico_alergias.sql in mock mode: the refund choice of an incomplete case (D-79), the public capture-line page (D-139) and the
// allergy the doctor records during the consultation (MED-04). Session, role, network, validation and the limiter of the public page are checked here; the
// rules themselves (who chooses, which line is public, the consultation in progress, duplicates) live in the database: espanol/DB/pruebas/prueba_041.sql. xd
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

const REFUND = '/api/appointments/CIT-2026-000060/incomplete-case/refund';
const ALLERGY = '/api/staff/doctor/consultations/CIT-2026-000112/allergies';
const LINE = '/api/public/capture-line?folio=CIT-2026-000073&reference=04826120330100000073';

describe('the refund choice of an incomplete case (D-79)', () => {
  it('needs a patient session and a valid folio, and reaches the database rule', async () => {
    assert.equal((await call('POST', REFUND, { body: {} })).status, 401);
    const staff = await call('POST', REFUND, { cookie: await login('REC-00001'), body: {} });
    assert.equal(staff.status, 403);
    assert.equal(staff.body.code, 'FORBIDDEN_ROLE');
    const patient = await login('paciente.demo@correo.demo');
    const bad = await call('POST', '/api/appointments/CIT-1/incomplete-case/refund', { cookie: patient, body: {} });
    assert.equal(bad.status, 400);
    const other = await call('POST', REFUND, { cookie: patient, body: { patientId: 999999 } });
    assert.equal(other.status, 403); // a patient outside the session xd
    const r = await call('POST', REFUND, { cookie: patient, body: {} });
    assert.equal(r.status, 409);
    assert.equal(r.body.code, 'CASE_NOT_AWAITING_CHOICE');
  });
});

describe('the allergy of the consultation (MED-04)', () => {
  it('is for the doctor on site, with a description of 2 to 200 characters', async () => {
    assert.equal((await call('POST', ALLERGY, { body: { description: 'Penicilina' } })).status, 401);
    const out = await call('POST', ALLERGY, { cookie: await login('DOC-MGE-00001'), from: OUTSIDE, body: { description: 'Penicilina' } });
    assert.equal(out.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    for (const access of ['REC-00001', 'CAJ-00001', 'ADM-00001']) {
      assert.equal((await call('POST', ALLERGY, { cookie: await login(access), body: { description: 'Penicilina' } })).body.code, 'FORBIDDEN_ROLE', access);
    }
    const doctor = await login('DOC-MGE-00001');
    for (const description of [undefined, '', ' x ', 'a'.repeat(201), 42]) {
      assert.equal((await call('POST', ALLERGY, { cookie: doctor, body: { description } })).status, 400, String(description));
    }
    const r = await call('POST', ALLERGY, { cookie: doctor, body: { description: 'Penicilina' } });
    assert.equal(r.status, 409);
    assert.equal(r.body.code, 'CONSULTATION_NOT_IN_PROGRESS');
  });
});

describe('the public capture-line page (D-139)', () => {
  it('needs no session, validates the pair and the payment key', async () => {
    const from = '198.51.100.20';
    assert.equal((await call('GET', '/api/public/capture-line?folio=CIT-2026-000073&reference=123', { from })).status, 400);
    assert.equal((await call('GET', '/api/public/capture-line?folio=x&reference=04826120330100000073', { from })).status, 400);
    const r = await call('GET', LINE, { from });
    assert.equal(r.status, 404);
    assert.equal(r.body.code, 'PUBLIC_LINE_NOT_FOUND');
    const noKey = await call('POST', '/api/public/capture-line/payment', { from, body: { folio: 'CIT-2026-000073', reference: '04826120330100000073' } });
    assert.equal(noKey.status, 400);
  });

  it('limits the failed lookups of one address (5 in 15 minutes)', async () => {
    const from = '198.51.100.21';
    for (let i = 0; i < 5; i++) assert.equal((await call('GET', LINE, { from })).status, 404, `attempt ${i + 1}`);
    const limited = await call('GET', LINE, { from });
    assert.equal(limited.status, 429);
    assert.equal(limited.body.code, 'RATE_LIMITED');
    assert.equal((await call('GET', LINE, { from: '198.51.100.22' })).status, 404); // another address is not affected xd
  });
});
