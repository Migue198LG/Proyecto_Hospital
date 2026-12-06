// Owner: server/DB team (project owner), carril servicios-a. Changes through a reviewed PR. xd
// Services routes in mock mode (M6 online purchase and reads; reception check-in): session, role, hospital network, patient subject, idempotency key,
// body validation and the error mapping of the block 51160-51179. Mock answers do NOT prove the real behavior: the SQL side is in
// espanol/DB/pruebas/prueba_servicios.sql. They run without a database and without a fixed port. xd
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
const { toApiError } = await import('../errors.js');
const { toOffsetIso } = await import('../time.js');
const servicesMock = await import('../servicesMock.js');

const INSIDE = '10.1.1.5';
const OUTSIDE = '203.0.113.9';
const ORIGIN = 'http://localhost:3000';
const KEY_1 = '7a1c2a54-0b7e-4d0e-9a53-3b9f4f0c1a01';
const KEY_2 = '7a1c2a54-0b7e-4d0e-9a53-3b9f4f0c1a02';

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
  servicesMock.resetServicesMock();
});

interface Reply {
  status: number;
  body: any;
  cookie: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; origin?: string | null; key?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? OUTSIDE };
  if (opts.origin !== null) headers.Origin = opts.origin ?? ORIGIN;
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.key) headers['Idempotency-Key'] = opts.key;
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
const patient = () => login('paciente.demo@correo.demo');

// A day-shift start five days ahead at 10:00 local, on the grid xd
function startAt(days = 5, hour = 10): string {
  const date = toOffsetIso(new Date(Date.now() + days * 86_400_000)).slice(0, 10);
  return `${date}T${String(hour).padStart(2, '0')}:00:00-06:00`;
}
const buy = (cookie: string | null, body: unknown, key: string | null = KEY_1) => call('POST', '/api/services/purchases', { cookie, key, body });

describe('online catalog and slots (public)', () => {
  it('the catalog lists a laboratory per offered specialty without a session', async () => {
    const r = await call('GET', '/api/services/catalog');
    assert.equal(r.status, 200);
    assert.ok(r.body.length >= 2);
    assert.ok(r.body.some((s: any) => s.scope === 'general' && s.specialtyId === null && s.laboratory === 'Laboratorio de Servicios generales'));
  });

  it('the slots need a real date (400 VALIDATION_ERROR) and never offer 13:30 or 20:30 (P-24)', async () => {
    assert.equal((await call('GET', '/api/services/slots?date=2026-02-30')).status, 400);
    const date = startAt(5).slice(0, 10);
    const r = await call('GET', `/api/services/slots?date=${date}`);
    assert.equal(r.status, 200);
    assert.equal(r.body.length, 45);
    assert.ok(!r.body.some((s: any) => s.startAt.includes('T13:30') || s.startAt.includes('T20:30')));
  });
});

describe('online purchase paid in the same step (D-83)', () => {
  it('without a session 401; staff roles get 403 FORBIDDEN_ROLE', async () => {
    const a = await buy(null, { lines: [{ serviceId: 1, startAt: startAt() }] });
    assert.equal(a.status, 401);
    assert.equal(a.body.code, 'SESSION_INVALID');
    const cookie = await login('REC-00001', INSIDE);
    const b = await call('POST', '/api/services/purchases', { cookie, key: KEY_1, from: INSIDE, body: { lines: [{ serviceId: 1, startAt: startAt() }] } });
    assert.equal(b.status, 403);
    assert.equal(b.body.code, 'FORBIDDEN_ROLE');
  });

  it('the Idempotency-Key header is required and must be a UUID', async () => {
    const cookie = await patient();
    for (const key of [null, 'abc']) {
      const r = await buy(cookie, { lines: [{ serviceId: 1, startAt: startAt() }] }, key);
      assert.equal(r.status, 400);
      assert.equal(r.body.code, 'VALIDATION_ERROR');
    }
  });

  it('rejects malformed bodies with 400: no lines, more than 10, a start without zone, a non-integer service', async () => {
    const cookie = await patient();
    const line = { serviceId: 1, startAt: startAt() };
    for (const body of [{}, { lines: [] }, { lines: Array(11).fill(line) }, { lines: [{ serviceId: 1, startAt: startAt().slice(0, 19) }] }, { lines: [{ serviceId: 1.5, startAt: startAt() }] }]) {
      const r = await buy(cookie, body);
      assert.equal(r.status, 400, JSON.stringify(body));
    }
  });

  it('a patientId outside the session is 403 PATIENT_ACCESS_DENIED', async () => {
    const cookie = await patient();
    const r = await buy(cookie, { patientId: 3, lines: [{ serviceId: 1, startAt: startAt() }] });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'PATIENT_ACCESS_DENIED');
  });

  it('a new purchase answers 201 with the folio, the same key replays 200, another body with the key is 409', async () => {
    const cookie = await patient();
    const body = { lines: [{ serviceId: 1, startAt: startAt() }, { serviceId: 2, specialtyId: 2, startAt: startAt(6, 22) }] };
    const a = await buy(cookie, body);
    assert.equal(a.status, 201, JSON.stringify(a.body));
    assert.match(a.body.folio, /^SRV-\d{4}-\d{6}$/);
    assert.equal(a.body.lines.length, 2);
    assert.equal(a.body.total, 770);
    const b = await buy(cookie, body);
    assert.equal(b.status, 200);
    assert.equal(b.body.alreadyProcessed, true);
    assert.equal(b.body.folio, a.body.folio);
    const c = await buy(cookie, { lines: [{ serviceId: 1, startAt: startAt(7) }] });
    assert.equal(c.status, 409);
    assert.equal(c.body.code, 'ONLINE_SERVICE_KEY_REUSED');
  });

  it('a specialty the service is not offered in is 422 ONLINE_SERVICE_NOT_BOOKABLE; a start spanning two shifts is 422 ONLINE_SERVICE_START_INVALID', async () => {
    const cookie = await patient();
    const a = await buy(cookie, { lines: [{ serviceId: 2, specialtyId: 9, startAt: startAt() }] });
    assert.equal(a.status, 422);
    assert.equal(a.body.code, 'ONLINE_SERVICE_NOT_BOOKABLE');
    const b = await buy(cookie, { lines: [{ serviceId: 1, startAt: startAt(5, 13).replace('T13:00', 'T13:30') }] }, KEY_2);
    assert.equal(b.status, 422);
    assert.equal(b.body.code, 'ONLINE_SERVICE_START_INVALID');
  });

  it('the guardian buys for the linked minor; the reads list it and another patient\'s folio is 404', async () => {
    const cookie = await patient();
    const a = await buy(cookie, { patientId: 2, lines: [{ serviceId: 3, specialtyId: 7, startAt: startAt() }] });
    assert.equal(a.status, 201, JSON.stringify(a.body));
    const list = await call('GET', '/api/services?patientId=2', { cookie });
    assert.equal(list.status, 200);
    assert.equal(list.body.length, 1);
    assert.equal(list.body[0].state, 'to_perform');
    assert.equal(list.body[0].paymentChannel, 'online');
    const own = await call('GET', `/api/services/purchases/${a.body.folio}?patientId=2`, { cookie });
    assert.equal(own.status, 200);
    assert.equal(own.body.total, 400);
    const other = await call('GET', `/api/services/purchases/${a.body.folio}`, { cookie });
    assert.equal(other.status, 404);
    assert.equal(other.body.code, 'PATIENT_SERVICE_NOT_FOUND');
    const res = await call('GET', `/api/services/${a.body.lines[0].requestId}/result?patientId=2`, { cookie });
    assert.equal(res.status, 409);
    assert.equal(res.body.code, 'SERVICE_RESULT_NOT_READY');
  });
});

describe('reception check-in (hospital network and role receptionist)', () => {
  it('outside the hospital network the staff routes answer 403 OUTSIDE_HOSPITAL_NETWORK', async () => {
    const cookie = await login('REC-00001', INSIDE);
    const r = await call('GET', '/api/staff/services/today?date=2027-07-05', { cookie, from: OUTSIDE });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
  });

  it('a cashier or a doctor gets 403 FORBIDDEN_ROLE; a bad date or body is 400', async () => {
    for (const staff of ['CAJ-00001', 'DOC-MGE-00001']) {
      const cookie = await login(staff, INSIDE);
      const r = await call('POST', '/api/staff/services/1/check-in', { cookie, from: INSIDE, body: { technicianId: 56, documentType: 'ine' } });
      assert.equal(r.status, 403, staff);
      assert.equal(r.body.code, 'FORBIDDEN_ROLE', staff);
    }
    const cookie = await login('REC-00001', INSIDE);
    assert.equal((await call('GET', '/api/staff/services/today?date=2027-13-01', { cookie, from: INSIDE })).status, 400);
    for (const body of [{}, { technicianId: 56 }, { technicianId: 56, documentType: 'licencia' }, { technicianId: 'x', documentType: 'ine' }]) {
      const r = await call('POST', '/api/staff/services/1/check-in', { cookie, from: INSIDE, body });
      assert.equal(r.status, 400, JSON.stringify(body));
    }
  });

  it('reception records the arrival with a technician of the laboratory; another laboratory is 422 SERVICE_TECHNICIAN_INVALID; a second time 409', async () => {
    const patientCookie = await patient();
    const now = new Date();
    const slot = new Date((Math.floor(now.getTime() / 1_800_000) + 1) * 1_800_000);
    const local = new Date(slot.getTime() - 6 * 3_600_000).getUTCHours();
    // The mock check-in window is +-15 minutes, so the purchase needs a start within 15 minutes of now: skip when the next slot is too far or at night xd
    if (slot.getTime() - now.getTime() > 15 * 60_000 || local < 7 || local >= 20) return;
    const a = await buy(patientCookie, { lines: [{ serviceId: 1, startAt: toOffsetIso(slot) }] });
    assert.equal(a.status, 201, JSON.stringify(a.body));
    const id = a.body.lines[0].requestId;
    const cookie = await login('REC-00001', INSIDE);
    const wrong = await call('POST', `/api/staff/services/${id}/check-in`, { cookie, from: INSIDE, body: { technicianId: 49, documentType: 'ine' } });
    assert.equal(wrong.status, 422);
    assert.equal(wrong.body.code, 'SERVICE_TECHNICIAN_INVALID');
    const ok = await call('POST', `/api/staff/services/${id}/check-in`, { cookie, from: INSIDE, body: { technicianId: 56, documentType: 'ine' } });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    assert.equal(ok.body.technician, 'Itzel Barragán Toro');
    const again = await call('POST', `/api/staff/services/${id}/check-in`, { cookie, from: INSIDE, body: { technicianId: 56, documentType: 'ine' } });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'SERVICE_CHECKIN_ALREADY_DONE');
  });

  it('the day list never carries result columns (RN-14)', async () => {
    const cookie = await login('REC-00001', INSIDE);
    const r = await call('GET', '/api/staff/services/today?date=2027-07-05', { cookie, from: INSIDE });
    assert.equal(r.status, 200);
    for (const item of r.body) for (const k of Object.keys(item)) assert.ok(!/result|summary|chart|report|diagn/i.test(k), k);
  });
});

describe('error mapping of the block 51160-51179', () => {
  it('each SQL number maps to its code and status', () => {
    const cases: Array<[number, string, number]> = [
      [51160, 'ONLINE_SERVICE_NOT_BOOKABLE', 422], [51161, 'ONLINE_SERVICE_START_INVALID', 422], [51162, 'ONLINE_SERVICE_KEY_REUSED', 409],
      [51165, 'PATIENT_SERVICE_NOT_FOUND', 404], [51166, 'SERVICE_RESULT_NOT_READY', 409], [51167, 'SERVICE_CHECKIN_PENDING_COLLECTION', 422],
      [51168, 'SERVICE_CHECKIN_ALREADY_DONE', 409], [51169, 'SERVICE_CHECKIN_WRONG_STATE', 422], [51170, 'SERVICE_CHECKIN_OUTSIDE_WINDOW', 422],
      [51171, 'SERVICE_CHECKIN_NO_SLOT_TODAY', 422], [51172, 'SERVICE_TECHNICIAN_INVALID', 422],
    ];
    for (const [n, code, status] of cases) {
      const r = toApiError({ number: n, message: 'x' });
      assert.equal(r.body.code, code, String(n));
      assert.equal(r.status, status, String(n));
    }
  });
});
