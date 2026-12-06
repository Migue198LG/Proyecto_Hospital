// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The patient's health profile in mock mode (SPEC-010; D-46, D-61, D-64, D-66; routes/healthProfile.ts): what the patient and the guardian of a linked minor
// see and declare, the labels by reporter, the withdrawal of an allergy with a reason, and that reception, cash desk, doctor and administrator never reach it.
// The same rules against the real database, with the 18th birthday, are in espanol/DB/pruebas/prueba_perfil_alta_paciente.sql. xd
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
const { resetHealthMock } = await import('../healthMock.js');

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
  resetHealthMock();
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

const PATIENT = 'paciente.demo@correo.demo'; // patient 1 and, as guardian, the minor 2
const OTHER = 'otro.demo@correo.demo'; // patient 3, unrelated

describe('read: the profile with source and date on every value (D-61, D-66)', () => {
  it('the patient reads own profile from outside the hospital network: doctor data read-only, current values with their source', async () => {
    const c = await login(PATIENT);
    const r = await call('GET', '/api/me/health', { cookie: c });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.patientId, 1);
    assert.equal(r.body.isOwn, true);
    assert.equal(r.body.canReport, true);
    assert.equal(r.body.currentHeight.heightCm, 172);
    assert.equal(r.body.currentHeight.source, 'clinician');
    assert.equal(r.body.currentHeight.reportedBy, 'doctor');
    assert.equal(r.body.conditions[0].description, 'Hipertensión');
    assert.ok(r.body.conditions[0].recordedBy && r.body.conditions[0].recordedAt);
    const sulfas = r.body.allergies.find((a: { description: string }) => a.description === 'Sulfas');
    assert.equal(sulfas.reportedBy, 'doctor');
    assert.equal(sulfas.withdrawable, false);
  });

  it('the guardian reads the linked minor; an unrelated patient reads neither; a bad id is 400', async () => {
    const g = await login(PATIENT);
    const minor = await call('GET', '/api/patients/2/health', { cookie: g });
    assert.equal(minor.status, 200);
    assert.equal(minor.body.isOwn, false);
    assert.equal(minor.body.canReport, true);
    const o = await login(OTHER);
    for (const id of [1, 2]) {
      const r = await call('GET', `/api/patients/${id}/health`, { cookie: o });
      assert.equal(r.status, 403, `patient ${id}`);
      assert.equal(r.body.code, 'PATIENT_ACCESS_DENIED');
    }
    assert.equal((await call('GET', '/api/patients/abc/health', { cookie: g })).status, 400);
    assert.equal((await call('GET', '/api/patients/%E0/health', { cookie: g })).status, 400);
  });
});

describe('who never reaches the health profile (RN-14: reception and cash desk never see it)', () => {
  it('reception, cashier, doctor and administrator are refused on every route; without a session it is 401', async () => {
    for (const acc of ['REC-00001', 'CAJ-00001', 'DOC-MGE-00001', 'ADM-00001']) {
      const c = await login(acc, INSIDE);
      const calls: Array<[string, string, unknown?]> = [
        ['GET', '/api/me/health'], ['GET', '/api/patients/1/health'], ['POST', '/api/me/health/measurements', { weightKg: 60 }], ['POST', '/api/me/health/allergies', { description: 'Polen' }],
        ['POST', '/api/me/health/allergies/400/withdraw', { reason: 'x' }], ['PUT', '/api/me/health/blood-type', { bloodType: 'O+' }], ['PATCH', '/api/me/profile', { phone: '5555' }],
      ];
      for (const [m, p, b] of calls) {
        const r = await call(m, p, { cookie: c, from: INSIDE, body: b });
        assert.equal(r.status, 403, `${acc} ${m} ${p}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE');
      }
    }
    assert.equal((await call('GET', '/api/me/health')).status, 401);
    assert.equal((await call('POST', '/api/patients/1/health/allergies', { body: { description: 'Polen' } })).status, 401);
  });
});

describe('measurements: a new value keeps the earlier ones (D-46) and carries who reported it (CA-14)', () => {
  it('the patient adds height and weight: the newest is current, both stay, label "patient"', async () => {
    const c = await login(PATIENT);
    const a = await call('POST', '/api/me/health/measurements', { cookie: c, body: { heightCm: 173.04, weightKg: 71.5 } });
    assert.equal(a.status, 201, JSON.stringify(a.body));
    assert.equal(a.body.currentHeight.heightCm, 173);
    assert.equal(a.body.currentHeight.reportedBy, 'patient');
    assert.equal(a.body.currentWeight.weightKg, 71.5);
    const b = await call('POST', '/api/me/health/measurements', { cookie: c, body: { weightKg: 72 } });
    assert.equal(b.body.currentWeight.weightKg, 72);
    assert.equal(b.body.currentHeight.heightCm, 173);
    assert.equal(b.body.measurements.length, 3); // the doctor's one and the two reports
    assert.ok(b.body.measurements.some((m: { source: string }) => m.source === 'clinician'));
  });

  it('the guardian reports for the minor: the entry says "guardian", never "patient"', async () => {
    const c = await login(PATIENT);
    const r = await call('POST', '/api/patients/2/health/measurements', { cookie: c, body: { weightKg: 25.5 } });
    assert.equal(r.status, 201);
    assert.equal(r.body.currentWeight.reportedBy, 'guardian');
    assert.ok(!r.body.measurements.some((m: { reportedBy: string }) => m.reportedBy === 'patient'));
    const o = await login(OTHER);
    assert.equal((await call('POST', '/api/patients/2/health/measurements', { cookie: o, body: { weightKg: 30 } })).status, 403);
  });

  it('bad values are 400 and change nothing', async () => {
    const c = await login(PATIENT);
    for (const bad of [{}, { weightKg: 0 }, { weightKg: -2 }, { heightCm: 300 }, { heightCm: 'alto' }, { weightKg: 501 }, { heightCm: 10 }, { weightKg: null, heightCm: null }]) {
      assert.equal((await call('POST', '/api/me/health/measurements', { cookie: c, body: bad })).status, 400, JSON.stringify(bad));
    }
    assert.equal((await call('POST', '/api/me/health/measurements', { cookie: c, body: [] })).status, 400);
    assert.equal((await call('GET', '/api/me/health', { cookie: c })).body.measurements.length, 1);
  });
});

describe('allergies: add, withdraw with a reason, never delete (D-61, D-66, CA-08)', () => {
  it('adds a self-reported allergy; a repeated one is 400; the doctor\'s allergy is not withdrawable (409)', async () => {
    const c = await login(PATIENT);
    const a = await call('POST', '/api/me/health/allergies', { cookie: c, body: { description: '  Polen  ' } });
    assert.equal(a.status, 201);
    const polen = a.body.allergies.find((x: { description: string }) => x.description === 'Polen');
    assert.equal(polen.reportedBy, 'patient');
    assert.equal(polen.withdrawable, true);
    assert.equal(a.body.allergiesStatus, 'recorded');
    assert.equal((await call('POST', '/api/me/health/allergies', { cookie: c, body: { description: 'polen' } })).status, 400);
    const sulfas = a.body.allergies.find((x: { description: string }) => x.description === 'Sulfas');
    const w = await call('POST', `/api/me/health/allergies/${sulfas.allergyId}/withdraw`, { cookie: c, body: { reason: 'Ya no la tengo' } });
    assert.equal(w.status, 409);
    assert.equal(w.body.code, 'ALLERGY_NOT_WITHDRAWABLE');
  });

  it('withdrawing needs a reason, keeps the entry in the history with its reason and date, and a second time is 409', async () => {
    const c = await login(PATIENT);
    const a = await call('POST', '/api/me/health/allergies', { cookie: c, body: { description: 'Penicilina' } });
    const id = a.body.allergies.find((x: { description: string }) => x.description === 'Penicilina').allergyId;
    for (const reason of [undefined, '', '   ', 'x'.repeat(301), 5]) {
      assert.equal((await call('POST', `/api/me/health/allergies/${id}/withdraw`, { cookie: c, body: { reason } })).status, 400, JSON.stringify(reason));
    }
    const w = await call('POST', `/api/me/health/allergies/${id}/withdraw`, { cookie: c, body: { reason: ' Ya no la tengo ' } });
    assert.equal(w.status, 200);
    const kept = w.body.allergies.find((x: { allergyId: number }) => x.allergyId === id);
    assert.equal(kept.active, false);
    assert.equal(kept.deactivationReason, 'Ya no la tengo');
    assert.ok(kept.deactivatedAt);
    assert.equal(kept.withdrawable, false);
    assert.equal((await call('POST', `/api/me/health/allergies/${id}/withdraw`, { cookie: c, body: { reason: 'otra vez' } })).body.code, 'ALLERGY_NOT_WITHDRAWABLE');
    assert.equal((await call('POST', '/api/me/health/allergies', { cookie: c, body: { description: 'Penicilina' } })).status, 201);
  });

  it('an allergy id that is not the patient\'s is 404 and the guardian handles the minor\'s only', async () => {
    const g = await login(PATIENT);
    const mine = await call('POST', '/api/me/health/allergies', { cookie: g, body: { description: 'Latex' } });
    const id = mine.body.allergies.find((x: { description: string }) => x.description === 'Latex').allergyId;
    const o = await login(OTHER);
    const r = await call('POST', `/api/me/health/allergies/${id}/withdraw`, { cookie: o, body: { reason: 'x' } });
    assert.equal(r.status, 404);
    assert.equal(r.body.code, 'ALLERGY_NOT_FOUND');
    assert.equal((await call('POST', `/api/patients/1/health/allergies/${id}/withdraw`, { cookie: o, body: { reason: 'x' } })).status, 403);
    const m = await call('POST', '/api/patients/2/health/allergies', { cookie: g, body: { description: 'Cacahuate' } });
    assert.equal(m.status, 201);
    assert.equal(m.body.allergies[0].reportedBy, 'guardian');
    const mid = m.body.allergies[0].allergyId;
    assert.equal((await call('POST', `/api/patients/2/health/allergies/${mid}/withdraw`, { cookie: g, body: { reason: 'Se descartó' } })).status, 200);
    // the minor's allergy id is not found under the guardian's own record xd
    assert.equal((await call('POST', `/api/me/health/allergies/${mid}/withdraw`, { cookie: g, body: { reason: 'x' } })).status, 404);
  });

  it('bad descriptions are 400', async () => {
    const c = await login(PATIENT);
    for (const bad of [{}, { description: '' }, { description: '   ' }, { description: 'x'.repeat(201) }, { description: 7 }]) {
      assert.equal((await call('POST', '/api/me/health/allergies', { cookie: c, body: bad })).status, 400, JSON.stringify(bad));
    }
  });
});

describe('blood type (PROVISIONAL): only when empty, never overwritten', () => {
  it('the first value is kept, a second is 409 and an invalid one is 400', async () => {
    const c = await login(PATIENT);
    const a = await call('PUT', '/api/me/health/blood-type', { cookie: c, body: { bloodType: 'o+' } });
    assert.equal(a.status, 200);
    assert.equal(a.body.bloodType, 'O+');
    const b = await call('PUT', '/api/me/health/blood-type', { cookie: c, body: { bloodType: 'A-' } });
    assert.equal(b.status, 409);
    assert.equal(b.body.code, 'BLOOD_TYPE_ALREADY_RECORDED');
    assert.equal((await call('GET', '/api/me/health', { cookie: c })).body.bloodType, 'O+');
    assert.equal((await call('PUT', '/api/me/health/blood-type', { cookie: await login(OTHER), body: { bloodType: 'Z+' } })).status, 400);
  });
});

describe('phone and gender (D-63, D-64)', () => {
  it('the patient edits both, clears the phone and an invalid value is 400', async () => {
    const c = await login(PATIENT);
    const a = await call('PATCH', '/api/me/profile', { cookie: c, body: { phone: '55 1234 5678', gender: 'female' } });
    assert.equal(a.status, 200);
    assert.equal(a.body.phone, '55 1234 5678');
    assert.equal(a.body.gender, 'female');
    const b = await call('PATCH', '/api/me/profile', { cookie: c, body: { phone: null } });
    assert.equal(b.body.phone, null);
    assert.equal(b.body.gender, 'female');
    for (const bad of [{}, { phone: 'abc' }, { gender: 'x' }, { phone: 5 }, { name: 'Otro' }]) {
      assert.equal((await call('PATCH', '/api/me/profile', { cookie: c, body: bad })).status, 400, JSON.stringify(bad));
    }
  });
});
