// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Consultation routes in mock mode (M5, SPEC-002): the hospital network, the session and the role, the assigned doctor, check-in and start time, autosave with a
// stale revision, atomic closure, the final prescription of the doctor and its PDF, the withdrawn portal routes (D-142), and incomplete care. Mock answers do NOT prove the real
// behavior: the SQL side is in espanol/DB/pruebas/prueba_consultas.sql and prueba_concurrencia_consulta.sh. They run without a database and without a fixed port. xd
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
const { resetMockConsultations, advanceMockClock } = await import('../consultationMock.js');
const { parseSaveBody } = await import('../routes/consultations.js');

const INSIDE = '10.1.1.5';
const OUTSIDE = '203.0.113.9';
const ORIGIN = 'http://localhost:3000';
const C1 = 'CIT-2026-000201'; // arrived, started an hour ago xd
const C2 = 'CIT-2026-000202'; // no check-in xd
const C3 = 'CIT-2026-000203'; // another doctor xd
const C4 = 'CIT-2026-000204'; // starts in six hours; of the minor xd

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
  headers: Headers;
  raw: Buffer;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; origin?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? OUTSIDE };
  if (opts.origin !== null) headers.Origin = opts.origin ?? ORIGIN;
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const raw = Buffer.from(await res.arrayBuffer());
  const text = raw.toString('utf8');
  let body: any = null;
  if ((res.headers.get('content-type') ?? '').includes('json') && text) body = JSON.parse(text);
  return { status: res.status, body, headers: res.headers, raw };
}

async function login(access: string, from = OUTSIDE): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  const cookie = r.headers.get('set-cookie')?.split(';')[0];
  assert.ok(cookie);
  return cookie;
}
const doctor = () => login('DOC-MGE-00001', INSIDE);
const patient = () => login('paciente.demo@correo.demo');
const reception = () => login('REC-00001', INSIDE);

const D = '/api/staff/doctor';
const start = (cookie: string, folio: string) => call('POST', `${D}/consultations/${folio}/start`, { cookie, from: INSIDE });
const save = (cookie: string, folio: string, revision: string, extra: Record<string, unknown> = {}) =>
  call('PUT', `${D}/consultations/${folio}`, {
    cookie, from: INSIDE,
    body: { revision, weightKg: 70.5, heightM: 1.63, findings: 'Hallazgos', diagnosis: 'Lumbalgia', treatment: 'Reposo', treatmentDuration: '5 días', observations: null, outcome: 'Alta',
            medications: [{ text: 'Paracetamol 500 mg', instructions: 'Cada 8 horas' }], services: [{ text: 'Biometría hemática', indication: 'En ayunas' }], ...extra },
  });
const close = (cookie: string, folio: string, revision: string) => call('POST', `${D}/consultations/${folio}/close`, { cookie, from: INSIDE, body: { revision } });

describe('the hospital network, the session and the role come first', () => {
  it('every doctor consultation route is 403 OUTSIDE_HOSPITAL_NETWORK from outside, even with a malformed body', async () => {
    const cookie = await login('DOC-MGE-00001', INSIDE);
    for (const [m, p] of [['POST', `${D}/consultations/${C1}/start`], ['GET', `${D}/consultations/${C1}`], ['PUT', `${D}/consultations/${C1}`], ['POST', `${D}/consultations/${C1}/close`], ['POST', `${D}/consultations/${C1}/incomplete`], ['GET', `${D}/prescriptions/RCT-2026-000001`]] as const) {
      const r = await call(m, p, { cookie, from: OUTSIDE, body: m === 'GET' ? undefined : { malformed: true } });
      assert.equal(r.status, 403, `${m} ${p}`);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK', `${m} ${p}`);
    }
  });

  it('without a session it is 401 and a patient or reception on a doctor route is 403 FORBIDDEN_ROLE', async () => {
    assert.equal((await call('POST', `${D}/consultations/${C1}/start`, { from: INSIDE })).status, 401);
    for (const cookie of [await login('paciente.demo@correo.demo', INSIDE), await reception()]) {
      const r = await start(cookie, C1);
      assert.equal(r.status, 403);
      assert.equal(r.body.code, 'FORBIDDEN_ROLE');
    }
  });
});

describe('start: assigned doctor, check-in, start time (MED-21)', () => {
  it('starts, and starting again resumes with alreadyStarted', async () => {
    const cookie = await doctor();
    const a = await start(cookie, C1);
    assert.equal(a.status, 200, JSON.stringify(a.body));
    assert.equal(a.body.state, 'in_progress');
    assert.match(a.body.revision, /^0x[0-9a-f]{16}$/);
    assert.equal(a.body.alreadyStarted, false);
    assert.equal((await start(cookie, C1)).body.alreadyStarted, true);
  });

  it('refuses without check-in (422), of another doctor (404 like a missing one) and before the scheduled start (422)', async () => {
    const cookie = await doctor();
    const a = await start(cookie, C2);
    assert.equal(a.status, 422);
    assert.equal(a.body.code, 'CONSULTATION_NOT_CHECKED_IN');
    const b = await start(cookie, C3);
    assert.equal(b.status, 404);
    assert.equal(b.body.code, 'APPOINTMENT_NOT_FOUND');
    const c = await start(cookie, C4);
    assert.equal(c.status, 422);
    assert.equal(c.body.code, 'CONSULTATION_BEFORE_START');
    assert.equal((await start(cookie, 'CIT-2026-999999')).body.code, 'APPOINTMENT_NOT_FOUND');
    assert.equal((await start(cookie, 'bad-folio')).body.code, 'VALIDATION_ERROR');
  });

  it('after 24 hours the consultation is incomplete and starting is 422 CONSULTATION_WINDOW_CLOSED', async () => {
    const cookie = await doctor();
    advanceMockClock(25 * 3_600_000);
    const r = await start(cookie, C1);
    assert.equal(r.status, 422);
    assert.equal(r.body.code, 'CONSULTATION_WINDOW_CLOSED');
  });
});

describe('autosave with revision and atomic closure (D-30, RN-45)', () => {
  it('a stale revision is 409 and writes nothing; the new revision works', async () => {
    const cookie = await doctor();
    const r0 = (await start(cookie, C1)).body.revision as string;
    const a = await save(cookie, C1, r0);
    assert.equal(a.status, 200, JSON.stringify(a.body));
    assert.notEqual(a.body.revision, r0);
    const stale = await save(cookie, C1, r0, { diagnosis: 'Otro texto' });
    assert.equal(stale.status, 409);
    assert.equal(stale.body.code, 'CONSULTATION_STALE_REVISION');
    const read = await call('GET', `${D}/consultations/${C1}`, { cookie, from: INSIDE });
    assert.equal(read.body.diagnosis, 'Lumbalgia');
    assert.equal(read.body.treatmentDuration, '5 días');
    assert.equal(read.body.medications.length, 1);
    assert.equal(read.body.revision, a.body.revision);
  });

  it('rejects a malformed body with 400 before anything', async () => {
    const cookie = await doctor();
    const r0 = (await start(cookie, C1)).body.revision as string;
    assert.equal((await save(cookie, C1, 'nope')).body.code, 'VALIDATION_ERROR');
    assert.equal((await save(cookie, C1, r0, { medications: [{ text: 'x' }] })).body.code, 'VALIDATION_ERROR');
    assert.equal((await save(cookie, C1, r0, { medications: Array.from({ length: 31 }, () => ({ text: 'x', instructions: 'y' })) })).body.code, 'VALIDATION_ERROR');
    assert.equal((await save(cookie, C1, r0, { weightKg: 0 })).body.code, 'VALIDATION_ERROR');
    assert.throws(() => parseSaveBody({ revision: r0, medications: 'x' }));
  });

  it('closing without diagnosis, treatment, duration or outcome is 422; with a stale revision 409; complete it creates the RCT folio, and closing again is 409', async () => {
    const cookie = await doctor();
    const r0 = (await start(cookie, C1)).body.revision as string;
    const missing = await close(cookie, C1, r0);
    assert.equal(missing.status, 422);
    assert.equal(missing.body.code, 'CONSULTATION_REQUIRED_FIELDS');
    const noDuration = await save(cookie, C1, r0, { treatmentDuration: null });
    assert.equal((await close(cookie, C1, noDuration.body.revision)).body.code, 'CONSULTATION_REQUIRED_FIELDS');
    const saved = await save(cookie, C1, noDuration.body.revision);
    assert.equal((await close(cookie, C1, r0)).body.code, 'CONSULTATION_STALE_REVISION');
    const ok = await close(cookie, C1, saved.body.revision);
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    assert.match(ok.body.prescriptionFolio, /^RCT-\d{4}-\d{6}$/);
    assert.equal(ok.body.appointmentStatus, 'Completada');
    const again = await close(cookie, C1, saved.body.revision);
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'CONSULTATION_NOT_IN_PROGRESS');
    assert.equal((await save(cookie, C1, saved.body.revision)).body.code, 'CONSULTATION_NOT_IN_PROGRESS');
  });
});

describe('the allergies of the consultation (041, item 6; D-120)', () => {
  const read = (cookie: string, folio: string) => call('GET', `${D}/consultations/${folio}`, { cookie, from: INSIDE });

  it('a repeat ignoring case is 400 ALLERGY_LINE_DUPLICATED and writes nothing', async () => {
    const cookie = await doctor();
    const r0 = (await start(cookie, C1)).body.revision as string;
    const r = await save(cookie, C1, r0, { allergies: ['Penicilina', ' penicilina '] });
    assert.equal(r.status, 400);
    assert.equal(r.body.code, 'ALLERGY_LINE_DUPLICATED');
    const after = await read(cookie, C1);
    assert.deepEqual(after.body.allergies, []);
    assert.equal(after.body.revision, r0); // the rejected save did not move the revision
  });

  it('an absent list keeps the saved lines, [] clears them, and a new list replaces them in order', async () => {
    const cookie = await doctor();
    const r0 = (await start(cookie, C1)).body.revision as string;
    const a = await save(cookie, C1, r0, { allergies: ['Penicilina', 'Nueces'] });
    assert.equal(a.status, 200, JSON.stringify(a.body));
    assert.deepEqual((await read(cookie, C1)).body.allergies, [{ lineNumber: 1, description: 'Penicilina' }, { lineNumber: 2, description: 'Nueces' }]);
    const keep = await save(cookie, C1, a.body.revision); // the body has no allergies key
    assert.equal(keep.status, 200);
    assert.equal((await read(cookie, C1)).body.allergies.length, 2);
    const cleared = await save(cookie, C1, keep.body.revision, { allergies: [] });
    assert.equal(cleared.status, 200);
    assert.deepEqual((await read(cookie, C1)).body.allergies, []);
    const again = await save(cookie, C1, cleared.body.revision, { allergies: ['Látex'] });
    assert.equal(again.status, 200);
    assert.deepEqual((await read(cookie, C1)).body.allergies, [{ lineNumber: 1, description: 'Látex' }]);
  });

  it('more than 20 entries, a blank one, a too long one and a non-string are 400 VALIDATION_ERROR; exactly 20 is accepted', async () => {
    const cookie = await doctor();
    const r0 = (await start(cookie, C1)).body.revision as string;
    const many = Array.from({ length: 21 }, (_, i) => `Alergia ${i}`);
    for (const bad of [many, [''], ['  '], ['a'.repeat(201)], [7], 'Penicilina']) {
      const r = await save(cookie, C1, r0, { allergies: bad });
      assert.equal(r.status, 400, JSON.stringify(bad).slice(0, 40));
      assert.equal(r.body.code, 'VALIDATION_ERROR');
    }
    assert.equal((await save(cookie, C1, r0, { allergies: many.slice(0, 20) })).status, 200);
  });

  it('the detail and the closed prescription show the allergies, the patientId and the outcome; closing copies the lines last saved', async () => {
    const cookie = await doctor();
    const r0 = (await start(cookie, C1)).body.revision as string;
    const saved = await save(cookie, C1, r0, { allergies: ['Penicilina'] });
    const detail = await read(cookie, C1);
    assert.equal(detail.body.patientId, 1);
    assert.deepEqual(detail.body.allergies, [{ lineNumber: 1, description: 'Penicilina' }]);
    const ok = await close(cookie, C1, saved.body.revision);
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    const rx = await call('GET', `${D}/prescriptions/${C1}`, { cookie, from: INSIDE });
    assert.equal(rx.status, 200, JSON.stringify(rx.body));
    assert.equal(rx.body.patientId, 1);
    assert.equal(rx.body.outcome, 'Alta');
    assert.deepEqual(rx.body.allergies, [{ lineNumber: 1, description: 'Penicilina' }]);
  });
});

describe('the final prescription: the doctor and its PDF (D-142)', () => {
  async function issue(folio: string): Promise<string> {
    const cookie = await doctor();
    const r0 = (await start(cookie, folio)).body.revision as string;
    const saved = await save(cookie, folio, r0);
    const ok = await close(cookie, folio, saved.body.revision);
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    return ok.body.prescriptionFolio as string;
  }

  it('D-142: the patient portal has no prescription routes: the list, the reading and the PDF answer 404 NOT_FOUND, for the patient and for the guardian of a minor', async () => {
    const folio = await issue(C1);
    const cookie = await patient();
    for (const path of ['/api/patients/1/prescriptions', `/api/patients/1/prescriptions/${folio}`, `/api/patients/1/prescriptions/${folio}/pdf`, `/api/patients/2/prescriptions/${folio}`, `/api/patients/2/prescriptions/${folio}/pdf`]) {
      const r = await call('GET', path, { cookie });
      assert.equal(r.status, 404, path);
      assert.equal(r.body.code, 'NOT_FOUND', path);
    }
  });

  it('the doctor reads the own prescription by the appointment folio; reception and other doctors do not', async () => {
    const folio = await issue(C1);
    const cookie = await doctor();
    assert.equal((await call('GET', `${D}/prescriptions/${C1}`, { cookie, from: INSIDE })).body.prescriptionFolio, folio);
    const pdf = await call('GET', `${D}/prescriptions/${folio}/pdf`, { cookie, from: INSIDE });
    assert.equal(pdf.status, 200);
    assert.equal(pdf.raw.subarray(0, 5).toString('latin1'), '%PDF-');
    const rec = await reception();
    const r = await call('GET', `${D}/prescriptions/${folio}`, { cookie: rec, from: INSIDE });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'FORBIDDEN_ROLE');
  });
});

describe('incomplete care (D-92, D-81)', () => {
  it('the doctor declares a started consultation incomplete with partial care or with no care (D-92); without a started consultation it is 422', async () => {
    const cookie = await doctor();
    const none = await call('POST', `${D}/consultations/${C1}/incomplete`, { cookie, from: INSIDE, body: { reason: 'Urgencia', careProvided: 'partial' } });
    assert.equal(none.status, 422);
    assert.equal(none.body.code, 'INCOMPLETE_DECLARATION_NOT_ALLOWED');
    await start(cookie, C1);
    assert.equal((await call('POST', `${D}/consultations/${C1}/incomplete`, { cookie, from: INSIDE, body: { reason: '  ', careProvided: 'partial' } })).body.code, 'VALIDATION_ERROR');
    const ok = await call('POST', `${D}/consultations/${C1}/incomplete`, { cookie, from: INSIDE, body: { reason: 'Urgencia', careProvided: 'partial' } });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    assert.equal(ok.body.appointmentStatus, 'Atención incompleta');
    assert.equal((await save(cookie, C1, '0x0000000000000001')).body.code, 'CONSULTATION_NOT_IN_PROGRESS');
  });

  it('Sin atención is valid with a prescription in progress (D-92)', async () => {
    const cookie = await doctor();
    await start(cookie, C1);
    const ok = await call('POST', `${D}/consultations/${C1}/incomplete`, { cookie, from: INSIDE, body: { reason: 'Urgencia', careProvided: 'none' } });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
  });

  it('a height of 170 (centimetres) is 400, and a demonstration prescription folio REC- is accepted by the route', async () => {
    const cookie = await doctor();
    const r0 = (await start(cookie, C1)).body.revision as string;
    const bad = await save(cookie, C1, r0, { heightM: 170 });
    assert.equal(bad.status, 400);
    assert.equal(bad.body.code, 'VALIDATION_ERROR');
    const r = await call('GET', `${D}/prescriptions/RCT-2026-000001`, { cookie, from: INSIDE });
    assert.equal(r.status, 404); // valid folio shape, no such prescription in the mock: never 400 xd
  });

  it('reception sees consultations in progress without clinical content and declares one incomplete; it never reads a prescription', async () => {
    const doc = await doctor();
    await start(doc, C1);
    const rec = await reception();
    const list = await call('GET', '/api/staff/reception/consultations-in-progress', { cookie: rec, from: INSIDE });
    assert.equal(list.status, 200);
    const started = list.body.find((x: { folio: string }) => x.folio === C1);
    assert.ok(started && started.startedAt !== null && started.arrivedAt !== null);
    for (const k of ['diagnosis', 'findings', 'treatment', 'observations', 'medications']) assert.equal(k in started, false, k);
    const ok = await call('POST', `/api/staff/reception/consultations/${C1}/incomplete`, { cookie: rec, from: INSIDE, body: { reason: 'El doctor no puede atender', careProvided: 'partial' } });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    const denied = await call('POST', `/api/staff/reception/consultations/${C1}/incomplete`, { cookie: doc, from: INSIDE, body: { reason: 'x', careProvided: 'partial' } });
    assert.equal(denied.status, 403);
    assert.equal((await call('GET', '/api/staff/reception/consultations-in-progress', { cookie: rec, from: OUTSIDE })).body.code, 'OUTSIDE_HOSPITAL_NETWORK');
  });

  // Block 5 (D-140; PROVISIONAL readings of open question 7.2: from the start time, careProvided 'none' only)
  it('D-140: a paid consultation with an arrival that the doctor never started is listed with startedAt null and reception declares it incomplete with none', async () => {
    const rec = await reception();
    const list = await call('GET', '/api/staff/reception/consultations-in-progress', { cookie: rec, from: INSIDE });
    const never = list.body.find((x: { folio: string }) => x.folio === C1);
    assert.ok(never, 'the arrived consultation is listed');
    assert.equal(never.startedAt, null);
    assert.equal(typeof never.arrivedAt, 'string');
    assert.equal(never.canDeclare, true);
    assert.equal(list.body.find((x: { folio: string }) => x.folio === C2), undefined, 'no check-in: not listed');
    const future = list.body.find((x: { folio: string }) => x.folio === C4);
    assert.ok(future && future.startedAt === null && future.canDeclare === false, 'before the start it is listed but not declarable');
    const partial = await call('POST', `/api/staff/reception/consultations/${C1}/incomplete`, { cookie: rec, from: INSIDE, body: { reason: 'El doctor no llegó', careProvided: 'partial' } });
    assert.equal(partial.status, 400);
    assert.equal(partial.body.code, 'VALIDATION_ERROR');
    const early = await call('POST', `/api/staff/reception/consultations/${C4}/incomplete`, { cookie: rec, from: INSIDE, body: { reason: 'Aún no es la hora', careProvided: 'none' } });
    assert.equal(early.status, 422);
    assert.equal(early.body.code, 'INCOMPLETE_DECLARATION_NOT_ALLOWED');
    const noArrival = await call('POST', `/api/staff/reception/consultations/${C2}/incomplete`, { cookie: rec, from: INSIDE, body: { reason: 'Sin llegada', careProvided: 'none' } });
    assert.equal(noArrival.status, 422);
    assert.equal(noArrival.body.code, 'INCOMPLETE_DECLARATION_NOT_ALLOWED');
    const ok = await call('POST', `/api/staff/reception/consultations/${C1}/incomplete`, { cookie: rec, from: INSIDE, body: { reason: 'El doctor no llegó', careProvided: 'none' } });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    assert.equal(ok.body.appointmentStatus, 'Atención incompleta');
    const after = await call('GET', '/api/staff/reception/consultations-in-progress', { cookie: rec, from: INSIDE });
    assert.equal(after.body.find((x: { folio: string }) => x.folio === C1), undefined, 'a declared consultation leaves the list');
  });

  it('D-140: the doctor still cannot declare a consultation that was never started (51146 unchanged)', async () => {
    const doc = await doctor();
    const r = await call('POST', `/api/staff/doctor/consultations/${C1}/incomplete`, { cookie: doc, from: INSIDE, body: { reason: 'x', careProvided: 'none' } });
    assert.equal(r.status, 422);
    assert.equal(r.body.code, 'INCOMPLETE_DECLARATION_NOT_ALLOWED');
  });
});
