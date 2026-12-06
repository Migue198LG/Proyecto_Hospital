// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Doctor schedules by blocks, breaks and absences in mock mode (027_personal_horarios.sql; SPEC-011 conductas 7 y 8, CA-06, CA-07, CA-11, CA-13): network, session and role
// before anything is read, the body validation, the shape rules of the procedure and the folios in the error body. The SQL itself is proved by
// espanol/DB/pruebas/prueba_horarios.sql; these answers come from the mock and prove none of it. xd
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, beforeEach, describe, it } from 'node:test';

process.env.USE_MOCKS = 'true';
process.env.HOSPITAL_NETWORK_CIDRS = '10.0.0.0/8';
process.env.TRUSTED_PROXIES = '127.0.0.1/32, ::1/128';
process.env.APP_ORIGIN = 'http://localhost:3000';
process.env.SESSION_IDLE_MINUTES = '';

const { createApp } = await import('../app.js');
const { resetMockIdentity, MOCK_PASSWORD } = await import('../identityMock.js');
const { resetMockSchedules } = await import('../scheduleMock.js');
const { parseScheduleBody, parseAbsenceBody } = await import('../routes/schedules.js');
const { toApiError, ERROR_TABLE } = await import('../errors.js');
const mocks = await import('../mocks.js');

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
  resetMockSchedules();
});

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string } = {}) {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE, Origin: ORIGIN };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null };
}

async function login(access: string, from = INSIDE): Promise<string> {
  const res = await fetch(`${base}/api/auth/login`, {
    method: 'POST',
    headers: { 'X-Forwarded-For': from, Origin: ORIGIN, 'Content-Type': 'application/json' },
    body: JSON.stringify({ access, password: MOCK_PASSWORD }),
  });
  assert.equal(res.status, 200);
  return res.headers.get('set-cookie')!.split(';')[0]!;
}

const specialtyId = mocks.listSpecialties()[0]!.id;
const [doctorA, doctorB] = mocks.listDoctors(specialtyId).map((d) => d.id) as [number, number];
const day = (n: number) => new Date(Date.now() - 6 * 3600000 + n * 86400000).toISOString().slice(0, 10);
const blk = (weekday: number, startTime: string, endTime: string, roomId = 1) => ({ weekday, startTime, endTime, roomId });
const sched = (path: string) => `/api/staff/reception/doctors/${doctorA}/${path}`;

describe('doctor schedules by blocks (027; SPEC-011 conducta 7)', () => {
  it('reception sets the first schedule: a break between two blocks of one shift, a block that is not a whole shift (D-97), and reads it back', async () => {
    const rec = await login('REC-00001');
    const body = { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00'), blk(1, '11:30', '14:00'), blk(1, '14:00', '18:00'), blk(3, '15:00', '20:00', 2)], reason: 'Alta' };
    const r = await call('PUT', sched('schedule'), { cookie: rec, body });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.openedBlocks, 4);
    assert.equal(r.body.closedBlocks, 0);
    const got = await call('GET', sched('schedule'), { cookie: rec });
    assert.equal(got.status, 200);
    assert.equal(got.body.length, 4);
    assert.deepEqual(got.body.filter((b: { weekday: number }) => b.weekday === 1).map((b: { startTime: string; endTime: string }) => `${b.startTime}-${b.endTime}`), ['07:00-11:00', '11:30-14:00', '14:00-18:00']);
    assert.ok(got.body.every((b: { isFuture: boolean; validTo: null }) => b.isFuture && b.validTo === null));
  });

  it('a later change closes the blocks that are not kept the day before and keeps the equal ones; repeating it is SCHEDULE_UNCHANGED', async () => {
    const rec = await login('REC-00001');
    await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00'), blk(3, '14:00', '20:00', 2)] } });
    const change = { effectiveFrom: day(20), blocks: [blk(1, '07:00', '11:00'), blk(3, '15:00', '20:00', 2)] };
    const r = await call('PUT', sched('schedule'), { cookie: rec, body: change });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.openedBlocks, 1);
    assert.equal(r.body.closedBlocks, 1);
    const closed = r.body.blocks.find((b: { startTime: string; validTo: string | null }) => b.startTime === '14:00');
    assert.equal(closed.validTo, day(19));
    const again = await call('PUT', sched('schedule'), { cookie: rec, body: change });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'SCHEDULE_UNCHANGED');
    const earlier = await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(15), blocks: [blk(1, '08:00', '12:00')] } });
    assert.equal(earlier.status, 422);
    assert.equal(earlier.body.code, 'SCHEDULE_RULE');
  });

  it('shape rules: night, a shift boundary, under two hours, overlapping or touching blocks of one shift, past date and inactive room are SCHEDULE_RULE (422)', async () => {
    const rec = await login('REC-00001');
    const bads: Array<{ effectiveFrom: string; blocks: ReturnType<typeof blk>[] }> = [
      { effectiveFrom: day(10), blocks: [blk(1, '21:00', '23:30')] },
      { effectiveFrom: day(10), blocks: [blk(1, '12:00', '16:00')] },
      { effectiveFrom: day(10), blocks: [blk(1, '07:00', '08:30')] },
      { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00'), blk(1, '10:00', '13:00')] },
      { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00'), blk(1, '11:00', '14:00')] },
      { effectiveFrom: day(-3), blocks: [blk(1, '07:00', '11:00')] },
      { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00', 4)] },
      { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00', 1), blk(1, '11:30', '14:00', 2)] },
      { effectiveFrom: day(400), blocks: [blk(1, '07:00', '11:00')] },
    ];
    for (const b of bads) {
      const r = await call('PUT', sched('schedule'), { cookie: rec, body: b });
      assert.equal(r.status, 422, JSON.stringify(b));
      assert.equal(r.body.code, 'SCHEDULE_RULE');
    }
    assert.deepEqual((await call('GET', sched('schedule'), { cookie: rec })).body, []);
  });

  it('a change that only closes blocks is a scheduled change: [A,B] then [A] from f3 blocks [A,B] from f2 < f3', async () => {
    const rec = await login('REC-00001');
    const A = blk(1, '07:00', '11:00');
    const B = blk(1, '14:00', '18:00');
    assert.equal((await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(10), blocks: [A, B] } })).status, 200);
    assert.equal((await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(30), blocks: [A] } })).status, 200);
    const r = await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(20), blocks: [A, B] } });
    assert.equal(r.status, 422);
    assert.equal(r.body.code, 'SCHEDULE_RULE');
  });

  it('D-73: another doctor cannot hold the room at overlapping hours (409 SCHEDULE_ROOM_CONFLICT); a different shift is fine', async () => {
    const rec = await login('REC-00001');
    const ok = await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00')] } });
    assert.equal(ok.status, 200);
    const other = (blocks: unknown[]) => call('PUT', `/api/staff/reception/doctors/${doctorB}/schedule`, { cookie: rec, body: { effectiveFrom: day(10), blocks } });
    const clash = await other([blk(1, '08:00', '12:00')]);
    assert.equal(clash.status, 409);
    assert.equal(clash.body.code, 'SCHEDULE_ROOM_CONFLICT');
    assert.equal((await other([blk(1, '14:00', '18:00')])).status, 200);
  });

  it('validation (400): bad weekday, time not on the 30-minute grid, start not before end, empty list, bad date, unknown doctor is 422', async () => {
    const rec = await login('REC-00001');
    const bads: unknown[] = [
      { effectiveFrom: day(10), blocks: [blk(8, '07:00', '11:00')] },
      { effectiveFrom: day(10), blocks: [blk(1, '07:15', '11:00')] },
      { effectiveFrom: day(10), blocks: [blk(1, '11:00', '07:00')] },
      { effectiveFrom: day(10), blocks: [] },
      { effectiveFrom: '2026-02-30', blocks: [blk(1, '07:00', '11:00')] },
      { effectiveFrom: day(10), blocks: 'x' },
      { effectiveFrom: day(10), blocks: [{ weekday: 1, startTime: '07:00', endTime: '11:00' }] },
      { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00')], reason: 'x'.repeat(301) },
    ];
    for (const b of bads) assert.equal((await call('PUT', sched('schedule'), { cookie: rec, body: b })).status, 400, JSON.stringify(b));
    assert.equal((await call('PUT', sched('schedule'), { cookie: rec, body: [] })).status, 400);
    assert.equal((await call('PUT', '/api/staff/reception/doctors/abc/schedule', { cookie: rec, body: { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00')] } })).status, 400);
    assert.equal((await call('PUT', '/api/staff/reception/doctors/999/schedule', { cookie: rec, body: { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00')] } })).status, 422);
  });

  it('parseScheduleBody keeps only what the procedure takes', () => {
    const p = parseScheduleBody({ effectiveFrom: '2026-12-14', blocks: [{ weekday: 1, startTime: '07:00', endTime: '11:00', roomId: 3, extra: 1 }], reason: '  Cambio  ' });
    assert.deepEqual(p, { effectiveFrom: '2026-12-14', blocks: [{ weekday: 1, startTime: '07:00', endTime: '11:00', roomId: 3 }], reason: 'Cambio' });
  });

  it('rooms: the active ones only', async () => {
    const rec = await login('REC-00001');
    const r = await call('GET', '/api/staff/reception/rooms', { cookie: rec });
    assert.equal(r.status, 200);
    assert.ok(r.body.length >= 3 && !r.body.some((x: { name: string }) => x.name.includes('inactivo')));
  });
});

describe('doctor absences (027; SPEC-011 conducta 8, CA-13)', () => {
  it('reception registers whole days and an absence by hours, and lists them', async () => {
    const rec = await login('REC-00001');
    const a = await call('POST', sched('absences'), { cookie: rec, body: { startDate: day(30), endDate: day(32), reason: 'Congreso' } });
    assert.equal(a.status, 201, JSON.stringify(a.body));
    assert.equal(a.body.startTime, null);
    assert.equal(a.body.endTime, null);
    const b = await call('POST', sched('absences'), { cookie: rec, body: { startDate: day(40), startTime: '10:00', endDate: day(40), endTime: '12:00' } });
    assert.equal(b.status, 201);
    assert.equal(b.body.startTime, '10:00');
    const list = await call('GET', sched('absences'), { cookie: rec });
    assert.deepEqual(list.body.map((x: { startDate: string }) => x.startDate), [day(30), day(40)]);
  });

  it('CA-13: starting in the past, ending before starting, an empty interval and more than 366 days are ABSENCE_RULE (422)', async () => {
    const rec = await login('REC-00001');
    const bads = [
      { startDate: day(-1), endDate: day(-1) },
      { startDate: day(10), endDate: day(9) },
      { startDate: day(10), startTime: '10:00', endDate: day(10), endTime: '09:00' },
      { startDate: day(10), endDate: day(500) },
    ];
    for (const b of bads) {
      const r = await call('POST', sched('absences'), { cookie: rec, body: b });
      assert.equal(r.status, 422, JSON.stringify(b));
      assert.equal(r.body.code, 'ABSENCE_RULE');
    }
    assert.deepEqual((await call('GET', sched('absences'), { cookie: rec })).body, []);
  });

  it('whole days may start today; 366 days counting both ends pass and 367 do not; an absence cannot start over a year away', async () => {
    const rec = await login('REC-00001');
    assert.equal((await call('POST', sched('absences'), { cookie: rec, body: { startDate: day(0), endDate: day(0) } })).status, 201);
    assert.equal((await call('POST', sched('absences'), { cookie: rec, body: { startDate: day(10), endDate: day(10 + 365) } })).status, 201);
    const r = await call('POST', sched('absences'), { cookie: rec, body: { startDate: day(10), endDate: day(10 + 366) } });
    assert.equal(r.status, 422);
    assert.equal((await call('POST', sched('absences'), { cookie: rec, body: { startDate: day(400), endDate: day(400) } })).status, 422);
  });

  it('validation (400): one time without the other, off the grid, bad dates, long reason', async () => {
    const rec = await login('REC-00001');
    const bads: unknown[] = [
      { startDate: day(10), startTime: '10:00', endDate: day(10) },
      { startDate: day(10), startTime: '10:15', endDate: day(10), endTime: '12:00' },
      { startDate: '2026-13-01', endDate: day(10) },
      { startDate: day(10), endDate: day(10), reason: 'x'.repeat(201) },
    ];
    for (const b of bads) assert.equal((await call('POST', sched('absences'), { cookie: rec, body: b })).status, 400, JSON.stringify(b));
    assert.throws(() => parseAbsenceBody({ startDate: day(10), endDate: day(10), endTime: '12:00' }));
  });
});

describe('who may call the schedule routes (CA-06, CA-07, D-41)', () => {
  const routes: Array<[string, string, unknown?]> = [
    ['GET', '/api/staff/reception/rooms'],
    ['GET', `/api/staff/reception/doctors/${doctorA}/schedule`],
    ['PUT', `/api/staff/reception/doctors/${doctorA}/schedule`, { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00')] }],
    ['GET', `/api/staff/reception/doctors/${doctorA}/absences`],
    ['POST', `/api/staff/reception/doctors/${doctorA}/absences`, { startDate: day(10), endDate: day(10) }],
  ];

  it('administrator, cashier and doctor are 403 FORBIDDEN_ROLE; a patient is 403; no session is 401', async () => {
    for (const acc of ['ADM-00001', 'CAJ-00001', 'DOC-MGE-00001']) {
      const c = await login(acc);
      for (const [m, p, b] of routes) {
        const r = await call(m, p, { cookie: c, ...(b === undefined ? {} : { body: b }) });
        assert.equal(r.status, 403, `${acc} ${m} ${p}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
    for (const [m, p, b] of routes) assert.equal((await call(m, p, b === undefined ? {} : { body: b })).status, 401, `${m} ${p}`);
  });

  it('from outside the hospital network every route answers 403 OUTSIDE_HOSPITAL_NETWORK, even with a valid session', async () => {
    const rec = await login('REC-00001');
    for (const [m, p, b] of routes) {
      const r = await call(m, p, { cookie: rec, from: OUTSIDE, ...(b === undefined ? {} : { body: b }) });
      assert.equal(r.status, 403, `${m} ${p}`);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    }
  });
});

describe('error answers of 027', () => {
  it('the new codes keep their SQL numbers and statuses, and the folios are taken from the message, at most 20, never the SQL text', () => {
    assert.deepEqual(
      (['SCHEDULE_RULE', 'SCHEDULE_ROOM_CONFLICT', 'SCHEDULE_STRANDS_APPOINTMENTS', 'SCHEDULE_UNCHANGED', 'ABSENCE_RULE', 'ABSENCE_OVERLAPS_APPOINTMENTS'] as const).map((c) => [ERROR_TABLE[c].sqlNumber, ERROR_TABLE[c].status]),
      [[51190, 422], [51191, 409], [51192, 409], [51193, 409], [51194, 422], [51195, 409]],
    );
    const many = Array.from({ length: 25 }, (_, i) => `CIT-2026-${String(i + 1).padStart(6, '0')}`);
    const e = toApiError({ number: 51192, message: `El cambio dejaría citas fuera del horario: ${many.join(', ')}` });
    assert.equal(e.status, 409);
    assert.equal(e.body.code, 'SCHEDULE_STRANDS_APPOINTMENTS');
    assert.equal(e.body.folios?.length, 20);
    assert.ok(!e.body.message.includes('CIT-'));
    const o = toApiError({ number: 51195, message: 'Hay citas del médico en ese intervalo: CIT-2026-000007' });
    assert.deepEqual(o.body.folios, ['CIT-2026-000007']);
    assert.equal(toApiError({ number: 51190, message: 'CIT-2026-000001' }).body.folios, undefined);
  });
});
