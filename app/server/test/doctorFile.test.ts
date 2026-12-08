// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The doctor's patient record and own profile (040_expediente_perfil_medico.sql) in mock mode: GET /api/staff/doctor/patient-file/:folio and GET /api/staff/doctor/profile.
// Network, session and role come before anything is read, both routes are on site only (D-122) and read-only (RN-17), and a malformed folio is rejected. The window,
// the doctor's ownership and the hidden prescriptions of other doctors (D-142) live in the database: espanol/DB/pruebas/prueba_expediente_medico.sql. xd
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

const FILE = '/api/staff/doctor/patient-file/CIT-2026-000001';
const PROFILE = '/api/staff/doctor/profile';

describe('who may read the record and the profile (RNF-03, D-41, D-122)', () => {
  it('answers 401 without a session, 403 outside the hospital network and 403 for every other role', async () => {
    for (const path of [FILE, PROFILE]) {
      const none = await call('GET', path);
      assert.equal(none.status, 401, path);
      assert.equal(none.body.code, 'SESSION_INVALID');
      const out = await call('GET', path, { cookie: await login('DOC-MGE-00001'), from: OUTSIDE });
      assert.equal(out.status, 403, path);
      assert.equal(out.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
      for (const access of ['REC-00001', 'CAJ-00001', 'ADM-00001', 'paciente.demo@correo.demo']) {
        const r = await call('GET', path, { cookie: await login(access) });
        assert.equal(r.status, 403, `${access} ${path}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
  });
});

describe('the record and the profile are read-only (RN-17)', () => {
  it('rejects every other verb with 405 after session and role', async () => {
    const doctor = await login('DOC-MGE-00001');
    for (const path of [FILE, PROFILE]) {
      for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) {
        const r = await call(method, path, { cookie: doctor, body: {} });
        assert.equal(r.status, 405, `${method} ${path}`);
        assert.equal(r.body.code, 'METHOD_NOT_ALLOWED');
      }
    }
    assert.equal((await call('POST', FILE, { cookie: await login('REC-00001'), body: {} })).status, 403); // the role first xd
  });
});

describe('the folio of the record', () => {
  it('rejects anything that is not an appointment folio before reading', async () => {
    const doctor = await login('DOC-MGE-00001');
    for (const folio of ['x', 'RCT-2026-000001', 'CIT-2026-1', '%27%20OR%201%3D1']) {
      const r = await call('GET', `/api/staff/doctor/patient-file/${folio}`, { cookie: doctor });
      assert.equal(r.status, 400, folio);
      assert.equal(r.body.code, 'READ_FILTER_INVALID');
    }
  });
});
