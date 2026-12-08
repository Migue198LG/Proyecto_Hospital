// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Patient ticket of the rubric (D-113, D-147; 038_rubrica_3p.sql) in mock mode: who may issue it (network, session, role), the ids, the totals and the not-found
// answer of the ticket view (TICKET_PATIENT_NOT_FOUND). Mock answers do NOT prove the real behavior: the SQL side is espanol/DB/pruebas/prueba_rubrica_3p.sql and the
// error translation of the real route is covered below with a stubbed procedure. They run without a database. xd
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

const TICKET = '/api/staff/tickets/patients';

describe('GET /api/staff/tickets/patients/:id (D-113, D-147)', () => {
  it('reception and the administrator get the same ticket, with the total equal to the sum of the lines', async () => {
    const rec = await call('GET', `${TICKET}/1`, { cookie: await login('REC-00001') });
    const adm = await call('GET', `${TICKET}/1`, { cookie: await login('ADM-00001') });
    assert.equal(rec.status, 200, JSON.stringify(rec.body));
    assert.equal(adm.status, 200);
    assert.equal(rec.body.patientId, 1);
    assert.equal(rec.body.patientName, 'Paciente Demo Adulto');
    assert.equal(rec.body.lines.length, 2);
    assert.equal(rec.body.total, 411);
    assert.equal(rec.body.total, rec.body.lines.reduce((n: number, l: { lineTotal: number }) => n + l.lineTotal, 0));
    assert.deepEqual({ ...adm.body, issuedAt: null }, { ...rec.body, issuedAt: null });
    assert.deepEqual(Object.keys(rec.body.lines[0]).sort(), ['createdAt', 'itemName', 'kind', 'lineTotal', 'quantity', 'reference', 'unitPrice']);
  });

  it('a patient with nothing paid gets an empty ticket with total 0', async () => {
    const r = await call('GET', `${TICKET}/2`, { cookie: await login('REC-00001') });
    assert.equal(r.status, 200);
    assert.deepEqual([r.body.lines, r.body.total], [[], 0]);
  });

  it('the cashier, the doctor and a patient get 403 FORBIDDEN_ROLE; no session gets 401; outside the network gets 403', async () => {
    for (const access of ['CAJ-00001', 'DOC-MGE-00001', 'paciente.demo@correo.demo']) {
      const r = await call('GET', `${TICKET}/1`, { cookie: await login(access) });
      assert.equal(r.status, 403, access);
      assert.equal(r.body.code, 'FORBIDDEN_ROLE');
    }
    assert.equal((await call('GET', `${TICKET}/1`)).status, 401);
    const out = await call('GET', `${TICKET}/1`, { cookie: await login('REC-00001'), from: OUTSIDE });
    assert.equal(out.status, 403);
    assert.equal(out.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
  });

  it('an invalid id is 400 VALIDATION_ERROR and a missing patient is 404 TICKET_PATIENT_NOT_FOUND', async () => {
    const rec = await login('REC-00001');
    for (const id of ['0', 'abc', '-1', '1.5', '%E0%A4%A']) {
      const r = await call('GET', `${TICKET}/${id}`, { cookie: rec });
      assert.equal(r.status, 400, id);
      assert.equal(r.body.code, 'VALIDATION_ERROR');
    }
    const missing = await call('GET', `${TICKET}/999999`, { cookie: rec });
    assert.equal(missing.status, 404);
    assert.equal(missing.body.code, 'TICKET_PATIENT_NOT_FOUND');
    assert.equal(missing.body.message, 'El paciente no existe.');
  });
});

describe('the real route calls usp_emitir_ticket_paciente for both roles (stubbed procedure)', () => {
  it('maps the procedure sets to the ticket and translates 51242 to TICKET_PATIENT_NOT_FOUND and 51016 to SESSION_INVALID', async () => {
    const { PROC_ISSUE_PATIENT_TICKET } = await import('../dbNames.js');
    const { runTicketWithProcedure } = await import('../routes/tickets.js');
    const seen: Array<{ name: string; inputs: Record<string, { value: unknown }> }> = [];
    const ok = async (name: string, inputs: Record<string, { value: unknown }>) => {
      seen.push({ name, inputs });
      return [
        [{ patientId: 12, patientName: 'Lucía Hernández Ortega', total: 1080 }],
        [{ kind: 'service', reference: 'SRV-2026-000001', itemName: 'Rayos X', quantity: 1, unitPrice: 1080, lineTotal: 1080, createdAt: new Date('2026-12-01T15:00:00Z') }],
      ] as never;
    };
    for (const identifier of ['REC-00001', 'ADM-00001']) {
      const body = await runTicketWithProcedure(ok as never, identifier, 12);
      assert.equal(body.total, 1080);
      assert.equal(body.patientName, 'Lucía Hernández Ortega');
      assert.deepEqual(body.lines.map((l) => [l.kind, l.reference, l.createdAt]), [['service', 'SRV-2026-000001', '2026-12-01T09:00:00-06:00']]);
    }
    assert.deepEqual(seen.map((s) => [s.name, s.inputs.identificador_personal!.value, s.inputs.id_paciente!.value]), [[PROC_ISSUE_PATIENT_TICKET, 'REC-00001', 12], [PROC_ISSUE_PATIENT_TICKET, 'ADM-00001', 12]]);
    const failing = (number: number) => async () => { throw Object.assign(new Error('sql'), { number }); };
    await assert.rejects(runTicketWithProcedure(failing(51242) as never, 'REC-00001', 9999), (e: { code?: string }) => e.code === 'TICKET_PATIENT_NOT_FOUND');
    const { toApiError } = await import('../errors.js');
    const raw = await runTicketWithProcedure(failing(51016) as never, 'CAJ-00001', 12).catch((e) => e);
    assert.equal((raw as { number?: number }).number, 51016);
    const mapped = toApiError(raw); // the route sends the error through toApiError, which maps 51016 to SESSION_INVALID xd
    assert.equal(mapped.status, 401);
    assert.equal(mapped.body.code, 'SESSION_INVALID');
    await assert.rejects(runTicketWithProcedure((async () => [[], []]) as never, 'REC-00001', 12), (e: { code?: string }) => e.code === 'INTERNAL_ERROR');
  });
});
