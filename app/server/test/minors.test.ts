// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// «Mis menores» in mock mode (UI-P12; D-34, D-67, D-133; routes/minors.ts): list, add by CURP, the rejections (adult, other guardian, already linked, an
// existing record this account never guarded, another birth date), relink by the earlier guardian, unlink by the active guardian only, and that the session's
// patients follow the link. The same rules against the real database are in espanol/DB/pruebas/prueba_menores_tutor.sql. xd
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, beforeEach, describe, it } from 'node:test';

process.env.USE_MOCKS = 'true';
process.env.HOSPITAL_NETWORK_CIDRS = '10.0.0.0/8';
process.env.TRUSTED_PROXIES = '127.0.0.1/32, ::1/128';
process.env.APP_ORIGIN = 'http://localhost:3000';
process.env.SESSION_IDLE_MINUTES_STAFF = '';
process.env.SESSION_IDLE_MINUTES_PATIENT = '';

const { createApp } = await import('../app.js');
const { resetMockIdentity, MOCK_PASSWORD } = await import('../identityMock.js');
const { resetMinorsMock } = await import('../minorsMock.js');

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
  resetMinorsMock();
});

interface Reply {
  status: number;
  body: any;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? OUTSIDE, Origin: ORIGIN };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null };
}

async function login(access: string, from = OUTSIDE): Promise<string> {
  const res = await fetch(`${base}/api/auth/login`, { method: 'POST', headers: { 'Content-Type': 'application/json', Origin: ORIGIN, 'X-Forwarded-For': from }, body: JSON.stringify({ access, password: MOCK_PASSWORD }) });
  assert.equal(res.status, 200);
  return res.headers.get('set-cookie')!.split(';')[0]!;
}

const PATIENT = 'paciente.demo@correo.demo'; // account 1: patient 1 and guardian of minor 2
const OTHER = 'otro.demo@correo.demo'; // account 2, no minors
const RECEPTION = 'REC-00001';
const yearsAgo = (n: number) => { const d = new Date(Date.now() - 6 * 3_600_000); d.setUTCFullYear(d.getUTCFullYear() - n); return d.toISOString().slice(0, 10); };
const NEW = { curp: 'HEOM180622HDFRRT06', names: ' Mateo ', lastName1: 'Hernández', lastName2: 'Ortega', birthDate: yearsAgo(8), gender: 'male', relationship: 'Madre' };

describe('list (D-34, D-67)', () => {
  it('the guardian lists the linked minor; another patient lists none', async () => {
    const r = await call('GET', '/api/me/minors', { cookie: await login(PATIENT) });
    assert.equal(r.status, 200);
    assert.deepEqual(r.body.map((m: { patientId: number }) => m.patientId), [2]);
    assert.equal(r.body[0].canBook, true);
    assert.equal(r.body[0].relationship, 'Madre');
    const o = await call('GET', '/api/me/minors', { cookie: await login(OTHER) });
    assert.deepEqual(o.body, []);
  });

  it('reception reaches no route here, not even from inside the hospital network', async () => {
    const c = await login(RECEPTION, INSIDE);
    assert.equal((await call('GET', '/api/me/minors', { cookie: c, from: INSIDE })).status, 403);
    assert.equal((await call('DELETE', '/api/me/minors/2', { cookie: c, from: INSIDE })).status, 403);
  });

  it('without a session it is 401', async () => {
    assert.equal((await call('GET', '/api/me/minors')).status, 401);
  });
});

describe('add or relink by CURP (D-67)', () => {
  it('adds a new minor, trims the name, and the session can act for them at once', async () => {
    const c = await login(PATIENT);
    const r = await call('POST', '/api/me/minors', { cookie: c, body: NEW });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.created, true);
    assert.equal(r.body.names, 'Mateo');
    const s = await call('GET', '/api/auth/session', { cookie: c });
    assert.ok(s.body.patients.some((p: { patientId: number; isMinor: boolean }) => p.patientId === r.body.patientId && p.isMinor));
    const again = await call('POST', '/api/me/minors', { cookie: c, body: NEW });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'MINOR_ALREADY_LINKED');
  });

  it('rejects an adult, a minor of another guardian and a record this account never guarded', async () => {
    const c = await login(PATIENT);
    const adult = await call('POST', '/api/me/minors', { cookie: c, body: { ...NEW, curp: 'PEGA000101HDFRRN01', birthDate: yearsAgo(18) } });
    assert.equal(adult.body.code, 'MINOR_ADULT');
    const other = await call('POST', '/api/me/minors', { cookie: c, body: { ...NEW, curp: 'RUAS150808MDFZRF07', birthDate: '2015-08-08', gender: 'female' } });
    assert.equal(other.body.code, 'MINOR_OTHER_GUARDIAN');
    const own = await call('POST', '/api/me/minors', { cookie: await login(OTHER), body: { ...NEW, curp: 'DEMD120305HDFMRG04', birthDate: '2012-03-05' } });
    assert.equal(own.body.code, 'MINOR_NOT_LINKABLE');
  });

  it('validates the body: CURP format, gender, a real date', async () => {
    const c = await login(PATIENT);
    for (const body of [{ ...NEW, curp: 'ABC' }, { ...NEW, gender: 'x' }, { ...NEW, birthDate: '2018-02-30' }, { ...NEW, names: '   ' }, { ...NEW, relationship: 'x'.repeat(41) }]) {
      const r = await call('POST', '/api/me/minors', { cookie: c, body });
      assert.equal(r.status, 400, JSON.stringify(body));
      assert.equal(r.body.code, 'MINOR_INVALID');
    }
  });

  it('the earlier guardian relinks with the same birth date; the registered data stay', async () => {
    const c = await login(PATIENT);
    const wrong = await call('POST', '/api/me/minors', { cookie: c, body: { ...NEW, curp: 'DEMD120305HDFMRG04', birthDate: '2012-03-06' } });
    assert.equal(wrong.body.code, 'MINOR_BIRTH_MISMATCH');
    const r = await call('POST', '/api/me/minors', { cookie: c, body: { ...NEW, curp: 'DEMD120305HDFMRG04', birthDate: '2012-03-05', names: 'Otro' } });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.created, false);
    assert.equal(r.body.patientId, 5);
    assert.equal(r.body.names, 'Diego');
  });
});

describe('unlink: only the active guardian (D-133)', () => {
  it('another patient cannot unlink; the guardian can; the record can be relinked afterwards', async () => {
    const o = await call('DELETE', '/api/me/minors/2', { cookie: await login(OTHER) });
    assert.equal(o.status, 404);
    assert.equal(o.body.code, 'MINOR_NOT_LINKED');
    const c = await login(PATIENT);
    const r = await call('DELETE', '/api/me/minors/2', { cookie: c });
    assert.equal(r.status, 200);
    assert.equal(r.body.patientId, 2);
    assert.deepEqual((await call('GET', '/api/me/minors', { cookie: c })).body, []);
    const s = await call('GET', '/api/auth/session', { cookie: c });
    assert.ok(!s.body.patients.some((p: { patientId: number }) => p.patientId === 2));
    assert.equal((await call('GET', '/api/patients/2/health', { cookie: c })).status, 403);
    const again = await call('DELETE', '/api/me/minors/2', { cookie: c });
    assert.equal(again.status, 404);
    const back = await call('POST', '/api/me/minors', { cookie: c, body: { ...NEW, curp: 'DEME180310HDFMNR02', birthDate: '2018-03-10' } });
    assert.equal(back.status, 201, JSON.stringify(back.body));
    assert.equal(back.body.created, false);
  });

  it('a bad id is 400', async () => {
    assert.equal((await call('DELETE', '/api/me/minors/abc', { cookie: await login(PATIENT) })).status, 400);
  });
});
