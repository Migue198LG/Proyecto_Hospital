// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Default idle expiry over HTTP (D-135): 15 minutes for staff and 30 for patients, on by default. config.ts reads the environment once per process and
// node --test runs each file in its own process, so this file leaves SESSION_IDLE_MINUTES_STAFF and _PATIENT unset to test the defaults xd
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, beforeEach, describe, it } from 'node:test';

process.env.USE_MOCKS = 'true';
process.env.HOSPITAL_NETWORK_CIDRS = '10.0.0.0/8';
process.env.TRUSTED_PROXIES = '127.0.0.1/32, ::1/128';
process.env.APP_ORIGIN = 'http://localhost:3000';
delete process.env.SESSION_IDLE_MINUTES_STAFF;
delete process.env.SESSION_IDLE_MINUTES_PATIENT;

const { createApp } = await import('../app.js');
const { config } = await import('../config.js');
const { resetMockIdentity, MOCK_PASSWORD } = await import('../identityMock.js');

const INSIDE = '10.1.1.5';
const OUTSIDE = '203.0.113.9';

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
beforeEach(() => resetMockIdentity());

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string; from?: string } = {}) {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE, Origin: 'http://localhost:3000' };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null };
}

async function login(access: string, from: string): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  return r.cookie!;
}

async function withClock(minutes: number, fn: () => Promise<void>) {
  const realNow = Date.now;
  try {
    Date.now = () => realNow() + minutes * 60000;
    await fn();
  } finally {
    Date.now = realNow;
  }
}

describe('idle expiry on by default (D-135)', () => {
  it('the defaults are 15 minutes for staff and 30 for patients', () => {
    assert.equal(config.session.staffIdleMinutes, 15);
    assert.equal(config.session.patientIdleMinutes, 30);
  });

  it('staff: 200 at +14 minutes and 401 at +16 (one session per point, each request refreshes the activity)', async () => {
    const a = await login('REC-00001', INSIDE);
    const b = await login('REC-00001', INSIDE);
    await withClock(14, async () => assert.equal((await call('GET', '/api/auth/session', { cookie: a })).status, 200));
    await withClock(16, async () => assert.equal((await call('GET', '/api/auth/session', { cookie: b })).status, 401));
  });

  it('patients: 200 at +29 minutes and 401 at +31, from outside the network', async () => {
    const a = await login('paciente.demo@correo.demo', OUTSIDE);
    const b = await login('paciente.demo@correo.demo', OUTSIDE);
    await withClock(29, async () => assert.equal((await call('GET', '/api/auth/session', { cookie: a, from: OUTSIDE })).status, 200));
    await withClock(31, async () => assert.equal((await call('GET', '/api/auth/session', { cookie: b, from: OUTSIDE })).status, 401));
  });

  it('a staff request from outside at +10 is refused (403) and does not refresh: at +16 from inside it is 401', async () => {
    const c = await login('REC-00001', INSIDE);
    await withClock(10, async () => assert.equal((await call('GET', '/api/auth/session', { cookie: c, from: OUTSIDE })).status, 403));
    await withClock(16, async () => assert.equal((await call('GET', '/api/auth/session', { cookie: c })).status, 401));
  });
});
