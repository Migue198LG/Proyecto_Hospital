// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Administrator catalog routes in mock mode (block 6, A10, SPEC-017): who may call (network, session, role), the strict bodies, the rules the routes pass through to the database,
// the stock entries and adjustments of D-119 point 4, the Spanish labels of A12 and the error mapping of 51041-51048. Mock answers do NOT prove the SQL behavior: that is
// espanol/DB/pruebas/prueba_catalogos_admin.sql. They run without a database. Nothing here depends on the clock. xd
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
  resetAdminMock();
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


const admin = () => login('ADM-00001');
const P = '/api/staff/admin';

describe('who may call (RNF-03, RNF-04, D-41)', () => {
  const routes: Array<[string, string, unknown?]> = [
    ['GET', '/specialties'], ['POST', '/specialties', {}], ['PATCH', '/specialties/1', {}], ['POST', '/specialties/1/status', {}],
    ['GET', '/rooms'], ['GET', '/rooms/occupancy'], ['POST', '/rooms', {}], ['PATCH', '/rooms/1', {}], ['POST', '/rooms/1/status', {}],
    ['GET', '/medications'], ['POST', '/medications', {}], ['PATCH', '/medications/1', {}], ['POST', '/medications/1/status', {}],
    ['POST', '/medications/1/stock-entries', {}], ['POST', '/medications/1/stock-adjustments', {}], ['GET', '/stock-movements'],
    ['GET', '/services'], ['POST', '/services', {}], ['PATCH', '/services/2', {}],
  ];
  it('answers 401 without a session and 403 for every other role, before reading the body', async () => {
    const cookies: Array<[string, string]> = [];
    for (const access of ['REC-00001', 'CAJ-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo']) cookies.push([access, await login(access)]);
    for (const [method, path, body] of routes) {
      const none = await call(method, P + path, { body });
      assert.equal(none.status, 401, `${method} ${path}`);
      for (const [access, cookie] of cookies) {
        const r = await call(method, P + path, { cookie, body });
        assert.equal(r.status, 403, `${access} ${method} ${path}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
  });
  it('rejects a request from outside the hospital network before any data', async () => {
    const cookie = await admin();
    for (const [method, path, body] of routes) {
      const r = await call(method, P + path, { cookie, from: OUTSIDE, body });
      assert.equal(r.status, 403, `${method} ${path}`);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    }
  });
});

describe('specialties (D-62)', () => {
  it('lists, creates (201, full row), edits and changes the state', async () => {
    const a = await admin();
    const list = await call('GET', `${P}/specialties`, { cookie: a });
    assert.equal(list.status, 200);
    assert.equal(list.body.length, 10);
    const created = await call('POST', `${P}/specialties`, { cookie: a, body: { name: 'Nefrología', code: 'NEF', price: 700.5 } });
    assert.equal(created.status, 201, JSON.stringify(created.body));
    assert.deepEqual(Object.keys(created.body).sort(), ['activeDoctors', 'active', 'code', 'name', 'price', 'specialtyId'].sort());
    const id = created.body.specialtyId;
    const edited = await call('PATCH', `${P}/specialties/${id}`, { cookie: a, body: { price: 710 } });
    assert.equal(edited.status, 200);
    assert.equal(edited.body.price, 710);
    assert.equal(edited.body.code, 'NEF');
    const off = await call('POST', `${P}/specialties/${id}/status`, { cookie: a, body: { active: false } });
    assert.equal(off.status, 200);
    assert.equal(off.body.active, false);
    assert.equal(off.body.activeDoctors, 0); // the full row, not the partial one of the procedure
  });
  it('rejects bad bodies and money, and answers 409 to a code in the PATCH', async () => {
    const a = await admin();
    const post = (body: unknown) => call('POST', `${P}/specialties`, { cookie: a, body });
    assert.equal((await post({ name: 'X', code: 'XXX', price: 10, extra: 1 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ name: 'X', code: 'XXX', price: 10.123 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ name: 'X', code: 'XXX', price: '10' })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ name: 'X', code: 'XXX', price: 1e10 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ name: 'X', code: 'XXX', price: 0 })).body.code, 'CATALOG_VALIDATION');
    assert.equal((await post({ name: 'X', code: 'XXX', price: -5 })).body.code, 'CATALOG_VALIDATION');
    assert.equal((await post({ name: 'Pediatría', code: 'ZZZ', price: 10 })).body.code, 'CATALOG_DUPLICATE');
    assert.equal((await call('PATCH', `${P}/specialties/1`, { cookie: a, body: { code: 'ZZZ' } })).body.code, 'CATALOG_DUPLICATE');
    assert.equal((await call('PATCH', `${P}/specialties/1`, { cookie: a, body: {} })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('PATCH', `${P}/specialties/1`, { cookie: a, body: { name: 'Otra', foo: 1 } })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('PATCH', `${P}/specialties/999`, { cookie: a, body: { price: 10 } })).body.code, 'CATALOG_NOT_FOUND');
    assert.equal((await call('PATCH', `${P}/specialties/abc`, { cookie: a, body: { price: 10 } })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('POST', `${P}/specialties/1/status`, { cookie: a, body: { active: 'no' } })).body.code, 'VALIDATION_ERROR');
  });
  it('passes the in-use rules through: ten active are the minimum and a specialty with doctors stays', async () => {
    const a = await admin();
    assert.equal((await call('POST', `${P}/specialties/3/status`, { cookie: a, body: { active: false } })).body.code, 'SPECIALTY_IN_USE'); // only ten active
    const eleventh = await call('POST', `${P}/specialties`, { cookie: a, body: { name: 'Nefrología', code: 'NEF', price: 700 } });
    assert.equal((await call('POST', `${P}/specialties/1/status`, { cookie: a, body: { active: false } })).body.code, 'SPECIALTY_IN_USE'); // has active doctors
    assert.equal((await call('POST', `${P}/specialties/${eleventh.body.specialtyId}/status`, { cookie: a, body: { active: false } })).status, 200);
  });
});

describe('rooms (built ahead of P-02)', () => {
  it('lists, creates, edits, deactivates and reads the occupancy', async () => {
    const a = await admin();
    assert.equal((await call('GET', `${P}/rooms`, { cookie: a })).body.length, 2);
    const created = await call('POST', `${P}/rooms`, { cookie: a, body: { code: '201', name: 'Consultorio 201', floor: 2 } });
    assert.equal(created.status, 201);
    assert.equal(created.body.floor, 2);
    assert.equal((await call('POST', `${P}/rooms`, { cookie: a, body: { code: '202', name: 'Consultorio 202' } })).body.floor, null);
    const edited = await call('PATCH', `${P}/rooms/${created.body.roomId}`, { cookie: a, body: { name: 'Consultorio 201 B' } });
    assert.equal(edited.body.name, 'Consultorio 201 B');
    assert.equal((await call('POST', `${P}/rooms/${created.body.roomId}/status`, { cookie: a, body: { active: false } })).body.active, false);
    const all = await call('GET', `${P}/rooms/occupancy`, { cookie: a });
    assert.equal(all.status, 200);
    assert.equal(all.body.length, 3);
    assert.deepEqual(Object.keys(all.body[0]).sort(), ['blockId', 'doctor', 'doctorId', 'roomCode', 'roomId', 'shift', 'validFrom', 'validTo', 'weekday']);
    assert.equal((await call('GET', `${P}/rooms/occupancy?roomId=2`, { cookie: a })).body.length, 0);
  });
  it('rejects a wrong floor or body, passes ROOM_IN_USE and duplicates through, and a bad roomId is READ_FILTER_INVALID', async () => {
    const a = await admin();
    const post = (body: unknown) => call('POST', `${P}/rooms`, { cookie: a, body });
    assert.equal((await post({ code: '9', name: 'N', floor: 40000 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ code: '9', name: 'N', floor: 1.5 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ code: '9', name: 'N', other: 1 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ code: '101', name: 'Nuevo' })).body.code, 'CATALOG_DUPLICATE');
    assert.equal((await call('PATCH', `${P}/rooms/1`, { cookie: a, body: {} })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('POST', `${P}/rooms/1/status`, { cookie: a, body: { active: false } })).body.code, 'ROOM_IN_USE'); // three schedule blocks
    for (const bad of ['0', 'abc', '99999', '1.5', '-1']) assert.equal((await call('GET', `${P}/rooms/occupancy?roomId=${bad}`, { cookie: a })).body.code, 'READ_FILTER_INVALID', bad);
  });
});

describe('pharmacy and inventory (UI-A04; D-119 point 4)', () => {
  it('lists, creates with stock 0, edits and changes the state', async () => {
    const a = await admin();
    assert.equal((await call('GET', `${P}/medications`, { cookie: a })).body.length, 4);
    const created = await call('POST', `${P}/medications`, { cookie: a, body: { name: 'Ibuprofeno', presentation: 'Tabletas 400 mg', saleUnit: 'caja', unitPrice: 55, fraction: 'V' } });
    assert.equal(created.status, 201, JSON.stringify(created.body));
    assert.equal(created.body.stock, 0);
    assert.equal(created.body.antibiotic, false);
    const id = created.body.medicationId;
    assert.equal((await call('PATCH', `${P}/medications/${id}`, { cookie: a, body: { unitPrice: 60.25 } })).body.unitPrice, 60.25);
    assert.equal((await call('POST', `${P}/medications/${id}/status`, { cookie: a, body: { active: false } })).body.active, false);
  });
  it('rejects fractions I to III and unknown keys, and passes the medication rule through', async () => {
    const a = await admin();
    const post = (body: unknown) => call('POST', `${P}/medications`, { cookie: a, body });
    const ok = { name: 'Z', presentation: 'P', saleUnit: 'caja', unitPrice: 10, fraction: 'V' };
    assert.equal((await post({ ...ok, fraction: 'III' })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ ...ok, extra: 1 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ ...ok, unitPrice: 10.005 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ ...ok, antibiotic: true })).body.code, 'MEDICATION_RULE'); // an antibiotic needs fraction IV
    assert.equal((await post({ ...ok, name: 'Paracetamol', presentation: 'Tabletas 500 mg' })).body.code, 'CATALOG_DUPLICATE');
    assert.equal((await call('PATCH', `${P}/medications/999`, { cookie: a, body: { unitPrice: 10 } })).body.code, 'CATALOG_NOT_FOUND');
  });
  it('an entry needs no reason; an adjustment without a reason or below zero is STOCK_RULE; zero and decimals are 400', async () => {
    const a = await admin();
    const entry = await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: 5 } });
    assert.equal(entry.status, 201);
    assert.deepEqual(entry.body, { medicationId: 1, stock: 25 });
    assert.equal((await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: 2, reason: 'Compra' } })).body.stock, 27);
    assert.equal((await call('POST', `${P}/medications/1/stock-adjustments`, { cookie: a, body: { quantity: -1 } })).body.code, 'STOCK_RULE');
    assert.equal((await call('POST', `${P}/medications/1/stock-adjustments`, { cookie: a, body: { quantity: -1, reason: '   ' } })).body.code, 'STOCK_RULE');
    assert.equal((await call('POST', `${P}/medications/1/stock-adjustments`, { cookie: a, body: { quantity: -1000, reason: 'Merma' } })).body.code, 'STOCK_RULE');
    const adj = await call('POST', `${P}/medications/1/stock-adjustments`, { cookie: a, body: { quantity: -7, reason: 'Merma' } });
    assert.equal(adj.status, 201);
    assert.equal(adj.body.stock, 20);
    for (const q of [0, 1.5, '3', null]) {
      assert.equal((await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: q } })).body.code, 'VALIDATION_ERROR', String(q));
      assert.equal((await call('POST', `${P}/medications/1/stock-adjustments`, { cookie: a, body: { quantity: q, reason: 'x' } })).body.code, 'VALIDATION_ERROR', String(q));
    }
    assert.equal((await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: -3 } })).body.code, 'VALIDATION_ERROR'); // an entry is positive
    assert.equal((await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: 1, reason: 'x'.repeat(301) } })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: 1, reason: 'x', identifier: 'ADM-99999' } })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('POST', `${P}/medications/999/stock-entries`, { cookie: a, body: { quantity: 1 } })).body.code, 'CATALOG_NOT_FOUND');
  });
  it('pages the movements newest first with a total and Spanish labels; the actor is the session', async () => {
    const a = await admin();
    for (let i = 1; i <= 3; i++) await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: i, reason: i === 3 ? 'Último' : undefined } });
    await call('POST', `${P}/medications/2/stock-adjustments`, { cookie: a, body: { quantity: -1, reason: 'Merma' } });
    const all = await call('GET', `${P}/stock-movements`, { cookie: a });
    assert.equal(all.body.total, 4);
    assert.equal(all.body.items[0].medicationId, 2);
    assert.equal(all.body.items[0].typeLabel, 'Ajuste');
    assert.equal(all.body.items[0].type, 'adjustment');
    assert.equal(all.body.items[0].creatorTypeLabel, 'Cuenta');
    assert.equal(all.body.items[0].actor, 'ADM-00001');
    const page = await call('GET', `${P}/stock-movements?medicationId=1&page=2&pageSize=2`, { cookie: a });
    assert.equal(page.body.total, 3);
    assert.equal(page.body.items.length, 1);
    assert.equal(page.body.items[0].quantity, 1);
    assert.equal((await call('GET', `${P}/stock-movements?medicationId=0`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${P}/stock-movements?pageSize=101`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
    assert.equal((await call('GET', `${P}/stock-movements?page=0`, { cookie: a })).body.code, 'READ_FILTER_INVALID');
  });
});

describe('services (RN-38; UI-A05, UI-A07)', () => {
  it('lists with the scope label, creates, edits and deactivates until the minimum', async () => {
    const a = await admin();
    const list = await call('GET', `${P}/services`, { cookie: a });
    assert.equal(list.body.length, 4);
    assert.equal(list.body.find((s: any) => s.serviceId === 3).scopeLabel, 'De especialidad');
    assert.equal(list.body.find((s: any) => s.serviceId === 2).scopeLabel, 'General');
    const created = await call('POST', `${P}/services`, { cookie: a, body: { name: 'Audiometría', price: 450, scope: 'specialty', specialtyIds: [4, 5], onlineBookable: true } });
    assert.equal(created.status, 201, JSON.stringify(created.body));
    assert.deepEqual(created.body.specialtyIds, [4, 5]);
    assert.equal(created.body.prescriptionRequired, false);
    const edited = await call('PATCH', `${P}/services/${created.body.serviceId}`, { cookie: a, body: { price: 460, active: false } });
    assert.equal(edited.body.price, 460);
    assert.equal(edited.body.active, false);
    assert.equal((await call('PATCH', `${P}/services/2`, { cookie: a, body: { active: false } })).status, 200); // three left
    assert.equal((await call('PATCH', `${P}/services/3`, { cookie: a, body: { active: false } })).body.code, 'SERVICE_RULE');
  });
  it('rejects bad scopes, repeated or out-of-range specialty ids and unknown keys; passes the service rules through', async () => {
    const a = await admin();
    const post = (body: unknown) => call('POST', `${P}/services`, { cookie: a, body });
    const ok = { name: 'Nuevo', price: 100, scope: 'general' };
    assert.equal((await post({ ...ok, scope: 'other' })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ ...ok, scope: 'specialty', specialtyIds: [1, 1] })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ ...ok, scope: 'specialty', specialtyIds: [0] })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ ...ok, scope: 'specialty', specialtyIds: [32768] })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ ...ok, requiresPrescription: true })).body.code, 'VALIDATION_ERROR'); // requiere_receta is not exposed
    assert.equal((await post({ ...ok, price: 12.345 })).body.code, 'VALIDATION_ERROR');
    assert.equal((await post({ ...ok, scope: 'specialty' })).body.code, 'SERVICE_RULE'); // a specialty service needs a link
    assert.equal((await post({ ...ok, scope: 'general', specialtyIds: [1] })).body.code, 'SERVICE_RULE');
    assert.equal((await post({ ...ok, scope: 'specialty', specialtyIds: [999] })).body.code, 'CATALOG_NOT_FOUND');
    assert.equal((await post({ ...ok, name: 'Radiografía' })).body.code, 'CATALOG_DUPLICATE');
    assert.equal((await call('PATCH', `${P}/services/2`, { cookie: a, body: {} })).body.code, 'VALIDATION_ERROR');
    assert.equal((await call('PATCH', `${P}/services/999`, { cookie: a, body: { price: 10 } })).body.code, 'CATALOG_NOT_FOUND');
  });
});

describe('the actor is the session (D-87) and the error mapping', () => {
  it('rejects a forged identifier in the body or the query and never takes it as the actor', async () => {
    const a = await admin();
    assert.equal((await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: 1, identifier: 'ADM-99999' } })).body.code, 'VALIDATION_ERROR');
    await call('POST', `${P}/medications/1/stock-entries`, { cookie: a, body: { quantity: 1 } });
    const r = await call('GET', `${P}/stock-movements?identifier=ADM-99999&actor=ADM-99999`, { cookie: a });
    assert.equal(r.body.items[0].actor, 'ADM-00001');
  });
  it('maps 51041 to 51048 and 51010 without leaking SQL text', () => {
    const expectations: Array<[number, string, number]> = [
      [51041, 'CATALOG_VALIDATION', 400], [51042, 'CATALOG_NOT_FOUND', 404], [51043, 'CATALOG_DUPLICATE', 409], [51044, 'SPECIALTY_IN_USE', 409], [51045, 'SERVICE_RULE', 422],
      [51046, 'MEDICATION_RULE', 422], [51047, 'ROOM_IN_USE', 409], [51048, 'STOCK_RULE', 422], [51010, 'AGENDA_BUSY', 503],
    ];
    for (const [number, code, status] of expectations) {
      const r = toApiError({ number, message: 'secret SQL text' });
      assert.equal(r.status, status, String(number));
      assert.equal(r.body.code, code);
      assert.ok(!r.body.message.includes('secret'));
    }
  });
});
