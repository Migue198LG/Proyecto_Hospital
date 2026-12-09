// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Doctor schedules by blocks in mock mode (027_personal_horarios.sql; SPEC-011 conducta 7, CA-06, CA-07, CA-11; no absences, D-132): network, session and role
// before anything is read, the body validation, the shape rules of the procedure and the folios in the error body. The SQL itself is proved by
// espanol/DB/pruebas/prueba_horarios.sql; these answers come from the mock and prove none of it. xd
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
const { resetMockSchedules } = await import('../scheduleMock.js');
const { parseScheduleBody } = await import('../routes/schedules.js');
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
  resetMockSchedules(false); // no schedule at all: the change rules start from nothing (the seeded schedule has its own test)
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

describe('the doctor absences are gone (D-132)', () => {
  it('the two absence routes answer 404 NOT_FOUND to reception inside the network', async () => {
    const rec = await login('REC-00001');
    const get = await call('GET', sched('absences'), { cookie: rec });
    assert.equal(get.status, 404);
    assert.equal(get.body.code, 'NOT_FOUND');
    const post = await call('POST', sched('absences'), { cookie: rec, body: { startDate: day(30), endDate: day(32), reason: 'Congreso' } });
    assert.equal(post.status, 404);
    assert.equal(post.body.code, 'NOT_FOUND');
  });
});

describe('the seeded schedule of the simulated doctors (D-127: no break, no absences)', () => {
  it('every simulated doctor starts with whole-shift blocks on its working days, and the room of one is not the room of another at the same hours', async () => {
    resetMockSchedules();
    const rec = await login('REC-00001');
    const all: Array<{ doctorId: number; weekday: number; startTime: string; endTime: string; roomId: number; shift: string }> = [];
    for (const s of mocks.listSpecialties()) {
      for (const d of mocks.listDoctors(s.id)) {
        const r = await call('GET', `/api/staff/reception/doctors/${d.id}/schedule`, { cookie: rec });
        assert.equal(r.status, 200);
        assert.equal(r.body.length, d.days.length, d.name);
        assert.ok(r.body.every((b: { isCurrent: boolean; validTo: null }) => b.isCurrent && b.validTo === null));
        all.push(...r.body);
      }
    }
    assert.ok(all.length > 0);
    for (const [i, a] of all.entries()) {
      for (const b of all.slice(i + 1)) {
        if (a.doctorId !== b.doctorId && a.weekday === b.weekday && a.roomId === b.roomId) assert.notEqual(a.shift, b.shift, 'two doctors share a room in one shift');
      }
    }
  });

  it('no break is imposed (a gap of one slot between blocks of one shift is fine), but blocks of one shift that overlap or touch are SCHEDULE_RULE', async () => {
    const rec = await login('REC-00001');
    const gap = await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(10), blocks: [blk(1, '07:00', '09:00'), blk(1, '09:30', '12:00')] } });
    assert.equal(gap.status, 200, JSON.stringify(gap.body));
    const touching = await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(20), blocks: [blk(1, '07:00', '09:00'), blk(1, '09:00', '12:00')] } });
    assert.equal(touching.status, 422);
    assert.equal(touching.body.code, 'SCHEDULE_RULE');
  });

  it('a schedule change over a seeded doctor closes its seeded blocks the day before', async () => {
    resetMockSchedules();
    const rec = await login('REC-00001');
    const before = (await call('GET', sched('schedule'), { cookie: rec })).body.length;
    assert.ok(before > 0);
    const r = await call('PUT', sched('schedule'), { cookie: rec, body: { effectiveFrom: day(10), blocks: [blk(2, '07:00', '11:00', 1)] } });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.closedBlocks, before);
    assert.equal(r.body.openedBlocks, 1);
  });
});

describe('the seeded appointments of doctor 4 stop a change that would strand them (D-141, 51192)', () => {
  it('a schedule without Monday and Tuesday afternoons is 409 SCHEDULE_STRANDS_APPOINTMENTS with both folios; one that keeps them is accepted', async () => {
    resetMockSchedules();
    const rec = await login('REC-00001');
    const path = '/api/staff/reception/doctors/4/schedule';
    const strand = await call('PUT', path, { cookie: rec, body: { effectiveFrom: day(1), blocks: [blk(3, '14:00', '21:00', 1)], reason: 'Cambio' } });
    assert.equal(strand.status, 409, JSON.stringify(strand.body));
    assert.equal(strand.body.code, 'SCHEDULE_STRANDS_APPOINTMENTS');
    assert.deepEqual(strand.body.folios, ['CIT-2026-000601', 'CIT-2026-000602']);
    assert.ok(!('sql' in strand.body) && !/CIT-/.test(strand.body.message), 'the SQL text leaks');
    const keep = await call('PUT', path, { cookie: rec, body: { effectiveFrom: day(1), blocks: [blk(1, '14:00', '21:00', 1), blk(2, '14:00', '21:00', 1)], reason: 'Cambio' } });
    assert.equal(keep.status, 200, JSON.stringify(keep.body));
  });
});

describe('who may call the schedule routes (CA-06, CA-07, D-41)', () => {
  const routes: Array<[string, string, unknown?]> = [
    ['GET', '/api/staff/reception/rooms'],
    ['GET', `/api/staff/reception/doctors/${doctorA}/schedule`],
    ['PUT', `/api/staff/reception/doctors/${doctorA}/schedule`, { effectiveFrom: day(10), blocks: [blk(1, '07:00', '11:00')] }],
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
      (['SCHEDULE_RULE', 'SCHEDULE_ROOM_CONFLICT', 'SCHEDULE_STRANDS_APPOINTMENTS', 'SCHEDULE_UNCHANGED'] as const).map((c) => [ERROR_TABLE[c].sqlNumber, ERROR_TABLE[c].status]),
      [[51190, 422], [51191, 409], [51192, 409], [51193, 409]],
    );
    const many = Array.from({ length: 25 }, (_, i) => `CIT-2026-${String(i + 1).padStart(6, '0')}`);
    const e = toApiError({ number: 51192, message: `El cambio dejaría citas fuera del horario: ${many.join(', ')}` });
    assert.equal(e.status, 409);
    assert.equal(e.body.code, 'SCHEDULE_STRANDS_APPOINTMENTS');
    assert.equal(e.body.folios?.length, 20);
    assert.ok(!e.body.message.includes('CIT-'));
    // 51194 and 51195 were retired with the absences (D-132, 037) and are not reused: they are no longer mapped, and no folios are taken from them
    for (const number of [51194, 51195]) {
      const o = toApiError({ number, message: 'Hay citas del médico en ese intervalo: CIT-2026-000007' });
      assert.equal(o.status, 500);
      assert.equal(o.body.code, 'INTERNAL_ERROR');
      assert.equal(o.body.folios, undefined);
      assert.ok(!Object.values(ERROR_TABLE).some((e) => 'sqlNumber' in e && e.sqlNumber === number));
    }
    assert.equal(toApiError({ number: 51190, message: 'CIT-2026-000001' }).body.folios, undefined);
  });
});
