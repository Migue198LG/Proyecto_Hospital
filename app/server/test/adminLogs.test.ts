// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Administrator log routes in mock mode (lane L6, SPEC-018 minimum): who may read (network, session, role), the read-only rule over the logs (RN-17),
// the filters and their errors, the error mapping of the new SQL numbers, and that the actor of the procedures is the session's, never a value sent by
// the client. Mock answers do NOT prove the SQL behavior: that is espanol/DB/pruebas/prueba_administracion_lecturas.sql. They run without a database. xd
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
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
const { toApiError, ERROR_TABLE } = await import('../errors.js');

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
beforeEach(() => resetMockIdentity());

interface Reply {
  status: number;
  body: any;
  cookie: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; origin?: string | null; headers?: Record<string, string> } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE, ...(opts.headers ?? {}) };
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
const STATUS = '/api/staff/admin/logs/appointment-status';
const HISTORY = '/api/staff/admin/logs/consultation-history';

describe('who may read the logs (RNF-03, RNF-04, D-41)', () => {
  it('an administrator inside the hospital network reads both logs', async () => {
    const cookie = await admin();
    for (const path of [STATUS, HISTORY]) {
      const r = await call('GET', path, { cookie });
      assert.equal(r.status, 200, JSON.stringify(r.body));
      assert.ok(r.body.total > 0 && Array.isArray(r.body.items) && r.body.page === 1 && r.body.pageSize === 25);
    }
  });

  it('answers 401 without a session and 403 for every other role', async () => {
    for (const path of [STATUS, HISTORY]) {
      const none = await call('GET', path);
      assert.equal(none.status, 401);
      assert.equal(none.body.code, 'SESSION_INVALID');
      for (const access of ['REC-00001', 'CAJ-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo']) {
        const r = await call('GET', path, { cookie: await login(access) });
        assert.equal(r.status, 403, `${access} ${JSON.stringify(r.body)}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
        assert.equal(r.body.items, undefined);
      }
    }
  });

  it('rejects a request from outside the hospital network even with an administrator session, before any data', async () => {
    const cookie = await admin();
    for (const path of [STATUS, HISTORY]) {
      const r = await call('GET', path, { cookie, from: OUTSIDE });
      assert.equal(r.status, 403);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
      // A forged forwarding header: the right-most untrusted entry is the real client, so the spoofed inside address in front does not help xd
      const forged = await call('GET', path, { cookie, from: `${INSIDE}, ${OUTSIDE}` });
      assert.equal(forged.status, 403);
      assert.equal(forged.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    }
  });
});

describe('the logs are read-only (RN-17, CA-04)', () => {
  it('rejects every write verb on the log paths with 405 and changes nothing', async () => {
    const cookie = await admin();
    const before = (await call('GET', STATUS, { cookie })).body.total;
    for (const path of [STATUS, HISTORY, '/api/staff/admin/logs', '/api/staff/admin/logs/anything', '/api/staff/admin/logs/appointment-status/1']) {
      for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) {
        const r = await call(method, path, { cookie, body: { folio: 'CIT-2026-000001', reason: 'x' } });
        assert.equal(r.status, 405, `${method} ${path} ${JSON.stringify(r.body)}`);
        assert.equal(r.body.code, 'METHOD_NOT_ALLOWED');
      }
    }
    assert.equal((await call('GET', STATUS, { cookie })).body.total, before);
  });

  it('keeps the role and origin checks in front of the verb check', async () => {
    const rec = await login('REC-00001');
    assert.equal((await call('DELETE', STATUS, { cookie: rec })).body.code, 'FORBIDDEN_ROLE');
    assert.equal((await call('POST', STATUS)).body.code, 'SESSION_INVALID');
    const cookie = await admin();
    const cross = await call('POST', STATUS, { cookie, origin: 'http://evil.example' });
    assert.equal(cross.status, 403);
    assert.equal(cross.body.code, 'ORIGIN_REJECTED');
    const outside = await call('DELETE', STATUS, { cookie, from: OUTSIDE });
    assert.equal(outside.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
  });
});

describe('filters, pages and errors', () => {
  it('filters by local day with both ends included (CA-10)', async () => {
    const cookie = await admin();
    const one = await call('GET', `${STATUS}?from=2026-11-03&to=2026-11-03`, { cookie });
    assert.equal(one.status, 200);
    assert.deepEqual(one.body.items.map((i: any) => i.logId), [3]); // 23:59:59 local belongs to the 3rd, not the 4th xd
    const two = await call('GET', `${STATUS}?from=2026-11-03&to=2026-11-04`, { cookie });
    assert.deepEqual(two.body.items.map((i: any) => i.logId), [4, 3]); // newest first xd
    const onlyFrom = await call('GET', `${STATUS}?from=2026-11-05`, { cookie });
    assert.equal(onlyFrom.body.total, 1);
  });

  it('filters by exact folio, pages with a total and lists the newest first', async () => {
    const cookie = await admin();
    const byFolio = await call('GET', `${STATUS}?folio=CIT-2026-000001`, { cookie });
    assert.equal(byFolio.body.total, 3);
    assert.ok(byFolio.body.items.every((i: any) => i.folio === 'CIT-2026-000001'));
    assert.equal(byFolio.body.items[0].previousStatus, 'Pagada');
    assert.equal(byFolio.body.items[2].previousStatus, 'Sin estatus (cita nueva)');
    const page = await call('GET', `${STATUS}?page=2&pageSize=2`, { cookie });
    assert.equal(page.body.total, 5);
    assert.deepEqual(page.body.items.map((i: any) => i.logId), [3, 2]);
    const empty = await call('GET', `${STATUS}?folio=CIT-1999-000001`, { cookie });
    assert.equal(empty.status, 200);
    assert.deepEqual(empty.body, { total: 0, page: 1, pageSize: 25, items: [] });
  });

  it('answers 400 PERIOD_INVALID for a bad period and READ_FILTER_INVALID for a bad filter', async () => {
    const cookie = await admin();
    const bad: Array<[string, string]> = [
      ['?from=2026-11-04&to=2026-11-03', 'PERIOD_INVALID'],
      ['?from=abc', 'PERIOD_INVALID'],
      ['?to=2026-02-30', 'PERIOD_INVALID'],
      ['?from=1999-12-31', 'PERIOD_INVALID'],
      ['?page=0', 'READ_FILTER_INVALID'],
      ['?page=abc', 'READ_FILTER_INVALID'],
      ['?page=1000001', 'READ_FILTER_INVALID'],
      ['?pageSize=0', 'READ_FILTER_INVALID'],
      ['?pageSize=101', 'READ_FILTER_INVALID'],
      ['?folio=abc', 'READ_FILTER_INVALID'],
      ['?folio=', 'READ_FILTER_INVALID'],
      ['?from=2026-11-03&from=2026-11-04', 'READ_FILTER_INVALID'],
      ['?folio=CIT-2026-000001&folio=CIT-2026-000002', 'READ_FILTER_INVALID'],
    ];
    for (const path of [STATUS, HISTORY]) {
      for (const [query, code] of bad) {
        const r = await call('GET', path + query, { cookie });
        assert.equal(r.status, 400, `${path}${query} ${JSON.stringify(r.body)}`);
        assert.equal(r.body.code, code, `${path}${query}`);
      }
    }
  });

  it('never returns a clinical field or a prescription for an incomplete consultation (D-42)', async () => {
    const cookie = await admin();
    const r = await call('GET', HISTORY, { cookie });
    assert.equal(r.status, 200);
    const keys = new Set(r.body.items.flatMap((i: object) => Object.keys(i)));
    for (const clinical of ['diagnosis', 'findings', 'treatment', 'observations', 'instructions', 'notes']) assert.ok(!keys.has(clinical), clinical);
    const incomplete = r.body.items.find((i: any) => i.outcome === 'incomplete');
    assert.ok(incomplete);
    assert.equal(incomplete.prescriptionFolio, null);
    assert.ok(r.body.items.some((i: any) => i.outcome === 'completed' && i.prescriptionFolio));
    const noShow = r.body.items.find((i: any) => i.outcome === 'no_show');
    assert.equal(noShow.username, null);
    assert.equal(noShow.role, 'Sistema');
  });
});

describe('the actor is the session (D-87)', () => {
  it('ignores an identifier forged in the query, body or headers', async () => {
    const cookie = await admin();
    const r = await call('GET', `${STATUS}?identificador_administrador=ADM-99999&identifier=ADM-99999&administratorId=ADM-99999`, {
      cookie,
      headers: { 'X-Administrator-Id': 'ADM-99999', 'X-Identifier': 'ADM-99999' },
    });
    assert.equal(r.status, 200);
    assert.ok(r.body.total > 0);
  });

  it('the route code reads only the known filters from the request and passes the session identifier to the procedures', () => {
    const source = readFileSync(new URL('../routes/admin.ts', import.meta.url), 'utf8');
    assert.ok(!/req\.body|req\.params|req\.headers/.test(source), 'the log routes must not read a body, params or headers');
    const keys = [...source.matchAll(/req\.query\.(\w+)/g)].map((m) => m[1]).sort();
    assert.deepEqual([...new Set(keys)], ['account', 'folio', 'from', 'page', 'pageSize', 'to', 'type']); // account and type: the account-event log of block 6 xd
    assert.ok(source.includes('req.actor?.identifier'));
    assert.ok(source.includes(".input('identificador_administrador', sql.VarChar(20), identifier)"));
    // A missing institutional identifier is SESSION_INVALID before any procedure runs xd
    assert.ok(source.includes("throw new AppError('SESSION_INVALID')"));
  });
});

describe('error mapping of the new SQL numbers', () => {
  const expectations: Array<[number, string, number]> = [
    [51041, 'CATALOG_VALIDATION', 400],
    [51042, 'CATALOG_NOT_FOUND', 404],
    [51043, 'CATALOG_DUPLICATE', 409],
    [51044, 'SPECIALTY_IN_USE', 409],
    [51045, 'SERVICE_RULE', 422],
    [51046, 'MEDICATION_RULE', 422],
    [51047, 'ROOM_IN_USE', 409],
    [51048, 'STOCK_RULE', 422],
    [51180, 'PERIOD_INVALID', 400],
    [51181, 'READ_FILTER_INVALID', 400],
  ];
  it('maps each number to its code and status without leaking SQL text', () => {
    for (const [number, code, status] of expectations) {
      const r = toApiError({ number, message: 'secret SQL text' });
      assert.equal(r.status, status, String(number));
      assert.equal(r.body.code, code, String(number));
      assert.ok(!r.body.message.includes('secret'));
    }
  });

  it('maps an unavailable administrator (51040) and doctor (51022) to an invalid session, and the verb error to 405', () => {
    assert.equal(toApiError({ number: 51040 }).body.code, 'SESSION_INVALID');
    assert.equal(toApiError({ number: 51022 }).body.code, 'SESSION_INVALID');
    assert.equal(ERROR_TABLE.METHOD_NOT_ALLOWED.status, 405);
  });
});

describe('the account-event log (block 6; UI-A06, D-120)', () => {
  const EVENTS = '/api/staff/admin/logs/account-events';
  it('is read by the administrator only, inside the network, and every write verb is 405', async () => {
    const none = await call('GET', EVENTS);
    assert.equal(none.status, 401);
    for (const access of ['REC-00001', 'CAJ-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo']) {
      const r = await call('GET', EVENTS, { cookie: await login(access) });
      assert.equal(r.status, 403, access);
      assert.equal(r.body.items, undefined);
    }
    const a = await admin();
    assert.equal((await call('GET', EVENTS, { cookie: a, from: OUTSIDE })).body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    for (const method of ['POST', 'PUT', 'PATCH', 'DELETE']) assert.equal((await call(method, EVENTS, { cookie: a, body: {} })).status, 405, method);
  });
  it('returns labels next to the codes, newest first, and never the text typed at a failed sign-in', async () => {
    const a = await admin();
    const r = await call('GET', EVENTS, { cookie: a });
    assert.equal(r.status, 200);
    assert.ok(r.body.total >= 6);
    assert.deepEqual(r.body.items.map((i: any) => i.logId), [...r.body.items.map((i: any) => i.logId)].sort((x: number, y: number) => y - x));
    const failed = r.body.items.find((i: any) => i.eventType === 'login_failed');
    assert.equal(failed.subjectAccount, null);
    assert.equal(failed.eventLabel, 'Inicio de sesión fallido');
    assert.equal(failed.actorType, 'system');
    assert.equal(failed.actorTypeLabel, 'Sistema');
    const off = r.body.items.find((i: any) => i.eventType === 'deactivated');
    assert.equal(off.reason, 'Baja del personal');
    assert.equal(off.actor, 'ADM-00001');
    assert.equal(off.subjectRoleLabel, 'Recepción');
    const keys = new Set(r.body.items.flatMap((i: any) => Object.keys(i)));
    assert.deepEqual([...keys].sort(), ['actor', 'actorType', 'actorTypeLabel', 'eventLabel', 'eventType', 'ip', 'loggedAt', 'logId', 'newValue', 'previousValue', 'reason', 'subjectAccount', 'subjectName', 'subjectRole', 'subjectRoleLabel'].sort());
    assert.ok(!JSON.stringify(r.body).includes('acceso_intentado') && !JSON.stringify(r.body).includes('attempted'));
  });
  it('filters by type, exact account and local day, and pages with a total', async () => {
    const a = await admin();
    assert.equal((await call('GET', `${EVENTS}?type=deactivated`, { cookie: a })).body.total, 1);
    assert.equal((await call('GET', `${EVENTS}?account=REC-00003`, { cookie: a })).body.total, 2);
    assert.equal((await call('GET', `${EVENTS}?account=REC-0000`, { cookie: a })).body.total, 0); // exact, not a prefix
    assert.equal((await call('GET', `${EVENTS}?from=2026-11-10&to=2026-11-12`, { cookie: a })).body.total, 2);
    const page = await call('GET', `${EVENTS}?page=2&pageSize=3`, { cookie: a });
    assert.equal(page.body.items.length, 3);
    assert.equal(page.body.page, 2);
    assert.ok(page.body.total >= 8);
  });
  it('answers PERIOD_INVALID and READ_FILTER_INVALID', async () => {
    const a = await admin();
    const code = async (q: string) => (await call('GET', `${EVENTS}?${q}`, { cookie: a })).body.code;
    assert.equal(await code('from=2026-02-30'), 'PERIOD_INVALID');
    assert.equal(await code('from=2026-12-05&to=2026-12-04'), 'PERIOD_INVALID');
    assert.equal(await code('type=Login'), 'READ_FILTER_INVALID');
    assert.equal(await code('type=' + 'a'.repeat(33)), 'READ_FILTER_INVALID');
    assert.equal(await code('type=a&type=b'), 'READ_FILTER_INVALID');
    assert.equal(await code('account=' + 'x'.repeat(255)), 'READ_FILTER_INVALID');
    assert.equal(await code('account=%20'), 'READ_FILTER_INVALID');
    assert.equal(await code('pageSize=101'), 'READ_FILTER_INVALID');
    assert.equal(await code('page=0'), 'READ_FILTER_INVALID');
  });
  it('gives an unknown event type the fallback label', async () => {
    const { eventLabel, label, ACTOR_ROLE } = await import('../adminLabels.js');
    assert.equal(eventLabel('brand_new_event'), 'Evento: brand_new_event');
    assert.equal(eventLabel('temporary_password_issued'), 'Contraseña temporal emitida');
    assert.equal(label(ACTOR_ROLE, 'robot'), 'Otro (robot)');
  });
});
