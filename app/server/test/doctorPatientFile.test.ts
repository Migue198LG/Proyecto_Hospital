// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The doctor's patient record and own profile (041_medico_paciente_publico.sql, the front contract of Diego's branch) in mock mode: GET /api/staff/doctor/patient-file/:folio and GET /api/staff/doctor/profile.
// Network, session and role come before anything is read, both routes are on site only (D-122) and read-only (RN-17), and a malformed folio is rejected. The window,
// the doctor's ownership and the hidden prescriptions of other doctors (D-142) are also proved in the database: espanol/DB/pruebas/prueba_medico_paciente_publico.sql; the mock answers here do NOT prove them. xd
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
const { toOffsetIso } = await import('../time.js');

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

describe('the profile (D-121)', () => {
  it('answers the own profile with the DoctorProfile contract and only current and future blocks', async () => {
    const r = await call('GET', PROFILE, { cookie: await login('DOC-MGE-00001') });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    for (const k of ['identifier', 'fullName', 'specialty', 'license', 'curp', 'employeeNumber', 'hiredOn', 'seesMinors', 'email', 'phone', 'schedule']) assert.ok(k in r.body, k);
    assert.equal(r.body.identifier, 'DOC-MGE-00001');
    assert.ok(!('password' in r.body));
    assert.ok(Array.isArray(r.body.schedule));
    assert.ok(r.body.schedule.length > 0);
    for (const b of r.body.schedule) {
      for (const k of ['weekday', 'weekdayName', 'shift', 'startTime', 'endTime', 'roomCode', 'validFrom', 'validTo', 'isCurrent']) assert.ok(k in b, k);
      assert.ok(b.isCurrent || b.isFuture, 'a past block must not be listed');
    }
  });
});

describe('the profile shows the contact the doctor keeps (D-121)', () => {
  it('after PATCH /api/staff/me/contact the profile answers the new e-mail and phone', async () => {
    const cookie = await login('DOC-MGE-00001');
    const patch = await call('PATCH', '/api/staff/me/contact', { cookie, body: { contactEmail: 'nuevo.contacto@hospital.demo', phone: '5550001111' } });
    assert.equal(patch.status, 204, JSON.stringify(patch.body));
    const r = await call('GET', PROFILE, { cookie });
    assert.equal(r.status, 200);
    assert.equal(r.body.email, 'nuevo.contacto@hospital.demo');
    assert.equal(r.body.phone, '5550001111');
  });
});

describe('the record of an appointment (UI-D03; D-24, D-122, D-142)', () => {
  const file = (folio: string, cookie: string | null, query = '') => call('GET', `/api/staff/doctor/patient-file/${folio}${query}`, { cookie });

  it('the doctor reads the record of one of its own paid appointments inside the window, with the DoctorPatientFile shape', async () => {
    const r = await file('CIT-2026-000201', await login('DOC-MGE-00001'));
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.deepEqual(Object.keys(r.body).sort(), ['consultations', 'header', 'health', 'results']);
    assert.equal(r.body.header.patientId, 1);
    for (const k of ['fullName', 'birthDate', 'age', 'gender', 'bloodType']) assert.ok(k in r.body.header, k);
    assert.ok(['unknown', 'none_known', 'recorded'].includes(r.body.header.allergyState));
    assert.ok(Date.parse(r.body.header.accessUntil) > Date.now());
    assert.ok(Array.isArray(r.body.health));
    for (const h of r.body.health) {
      assert.ok(['allergy', 'condition', 'measurement'].includes(h.kind));
      for (const k of ['description', 'source', 'recordedAt', 'active']) assert.ok(k in h, k);
    }
    assert.ok(Array.isArray(r.body.consultations));
    assert.ok(Array.isArray(r.body.results));
  });

  it('shows the last three attended consultations and the incomplete one as metadata only, and the last three results', async () => {
    const r = await file('CIT-2026-000201', await login('DOC-MGE-00001'));
    assert.equal(r.status, 200);
    const folios = r.body.consultations.map((c: any) => c.appointmentFolio);
    // The seeded incomplete case of the doctor (000205) and the fixed history: three attended, the fourth attended (000804) is older than the span and left out
    assert.deepEqual(folios, ['CIT-2026-000205', 'CIT-2026-000805', 'CIT-2026-000801', 'CIT-2026-000802', 'CIT-2026-000803']);
    const incomplete = r.body.consultations.filter((c: any) => c.statusCode === 8);
    assert.deepEqual(incomplete.map((c: any) => c.appointmentFolio), ['CIT-2026-000205', 'CIT-2026-000805']);
    for (const c of incomplete) {
      assert.equal(c.prescriptionFolio, null); // no content of an incomplete consultation (D-42)
      assert.equal(c.diagnosis, null);
    }
    assert.equal(r.body.consultations.filter((c: any) => c.statusCode === 6).length, 3);
    assert.deepEqual(r.body.results.map((x: any) => x.requestId), [701, 702, 703]);
    for (const x of r.body.results) for (const k of ['reservationFolio', 'service', 'laboratory', 'startAt', 'generatedAt', 'version', 'summary', 'isSimulated']) assert.ok(k in x, k);
  });

  it("never returns another doctor's prescription (D-142): its folio and diagnosis are null, the doctor's own are shown", async () => {
    const r = await file('CIT-2026-000201', await login('DOC-MGE-00001'));
    const byFolio = Object.fromEntries(r.body.consultations.map((c: any) => [c.appointmentFolio, c]));
    assert.equal(byFolio['CIT-2026-000802'].prescriptionFolio, null);
    assert.equal(byFolio['CIT-2026-000802'].diagnosis, null);
    assert.equal(byFolio['CIT-2026-000802'].statusCode, 6);
    assert.equal(byFolio['CIT-2026-000801'].prescriptionFolio, 'RCT-2026-000801');
    assert.equal(byFolio['CIT-2026-000801'].diagnosis, 'Faringitis aguda');
    assert.ok(!JSON.stringify(r.body).includes('Hipertensión arterial')); // the other doctor's diagnosis is nowhere in the answer
    assert.ok(!JSON.stringify(r.body).includes('RCT-2026-000802'));
  });

  it('with ?date= lists only the consultations and results of that local day, and a bad date is 400', async () => {
    const cookie = await login('DOC-MGE-00001');
    const day = toOffsetIso(new Date(Date.now() - 10 * 86_400_000)).slice(0, 10);
    const r = await file('CIT-2026-000201', cookie, `?date=${day}`);
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.deepEqual(r.body.consultations.map((c: any) => c.appointmentFolio), ['CIT-2026-000801']);
    assert.equal((await file('CIT-2026-000201', cookie, '?date=2026-13-45')).status, 400);
  });

  it('an appointment of the doctor that starts later still opens 24 hours before its start', async () => {
    const r = await file('CIT-2026-000204', await login('DOC-MGE-00001')); // starts in six hours, patient 2
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.header.patientId, 2);
  });

  it('an unknown folio and the folio of another doctor are the same 404 RECORD_APPOINTMENT_NOT_FOUND', async () => {
    const cookie = await login('DOC-MGE-00001');
    const unknown = await file('CIT-2026-999999', cookie);
    const other = await file('CIT-2026-000203', cookie); // belongs to DOC-PED-00001
    assert.equal(unknown.status, 404);
    assert.equal(unknown.body.code, 'RECORD_APPOINTMENT_NOT_FOUND');
    assert.equal(other.status, 404);
    assert.deepEqual(other.body, unknown.body); // existence is not revealed
  });

  it('a paid appointment with no check-in 15 minutes after its start is an effective No-show (D-131): 409 RECORD_NOT_OPEN, as the database answers', async () => {
    const r = await file('CIT-2026-000202', await login('DOC-MGE-00001')); // started about 90 minutes ago, never arrived xd
    assert.equal(r.status, 409, JSON.stringify(r.body));
    assert.equal(r.body.code, 'RECORD_NOT_OPEN');
  });

  it('an own appointment outside the window or no longer paid is 409 RECORD_NOT_OPEN', async () => {
    const cookie = await login('DOC-MGE-00001');
    const incomplete = await file('CIT-2026-000205', cookie); // status 8: the content of an incomplete consultation is not read (D-42)
    assert.equal(incomplete.status, 409);
    assert.equal(incomplete.body.code, 'RECORD_NOT_OPEN');
    advanceMockClock(25 * 3_600_000);
    const late = await file('CIT-2026-000201', cookie); // more than 24 hours after its start
    assert.equal(late.status, 409);
    assert.equal(late.body.code, 'RECORD_NOT_OPEN');
  });
});

describe('service result of a patient inside the window (D-24, D-122)', () => {
  const result = (patient: number, request: number, cookie: string | null) => call('GET', `/api/staff/doctor/patients/${patient}/service-results/${request}`, { cookie });

  it('reads the text of a performed service with a result', async () => {
    const r = await result(1, 701, await login('DOC-MGE-00001'));
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.requestId, 701);
    assert.equal(r.body.isSimulated, true);
    assert.ok(r.body.summary);
  });

  it('a service without a result is 404 SERVICE_RESULT_NOT_FOUND', async () => {
    const r = await result(1, 704, await login('DOC-MGE-00001'));
    assert.equal(r.status, 404);
    assert.equal(r.body.code, 'SERVICE_RESULT_NOT_FOUND');
  });

  it('a patient with no open appointment, and any patient once the window passed, are the same 404 PATIENT_RECORD_NOT_AVAILABLE', async () => {
    const cookie = await login('DOC-MGE-00001');
    const none = await result(999999, 701, cookie);
    assert.equal(none.status, 404);
    assert.equal(none.body.code, 'PATIENT_RECORD_NOT_AVAILABLE');
    advanceMockClock(25 * 3_600_000);
    const late = await result(1, 701, cookie);
    assert.equal(late.status, 404);
    assert.deepEqual(late.body, none.body);
  });

  it('a bad patient id is 400 READ_FILTER_INVALID', async () => {
    const r = await result(0, 701, await login('DOC-MGE-00001'));
    assert.equal(r.status, 400);
    assert.equal(r.body.code, 'READ_FILTER_INVALID');
  });

  it("another doctor cannot read the result of a patient whose open appointment is the first doctor's (fn_doctor_puede_leer_expediente): PATIENT_RECORD_NOT_AVAILABLE", async () => {
    // A doctor registered by reception, who must change the initial password first (D-150); the open appointment of patient 1 (000201) is DOC-MGE-00001's xd
    const reg = await call('POST', '/api/staff/reception/doctors', {
      cookie: await login('REC-00001'),
      body: { firstName: 'Dora', lastNamePaternal: 'Cruz', lastNameMaternal: 'Leal', curp: 'CULD800101MDFRRA05', employeeNumber: 'EMP-905', hireDate: '2020-01-01', specialtyId: 4, professionalLicense: 'CED-905', attendsMinors: true },
    });
    assert.equal(reg.status, 201, JSON.stringify(reg.body));
    const signIn = await call('POST', '/api/auth/login', { body: { access: reg.body.identifier, password: reg.body.initialPassword } });
    assert.equal(signIn.status, 200, JSON.stringify(signIn.body));
    const next = 'Clave-Nueva-Medico-2026';
    const changed = await call('PATCH', '/api/staff/me/password', { cookie: signIn.cookie, body: { currentPassword: reg.body.initialPassword, newPassword: next, confirmPassword: next } });
    assert.equal(changed.status, 204, JSON.stringify(changed.body));
    const other = await result(1, 701, signIn.cookie);
    assert.equal(other.status, 404, JSON.stringify(other.body));
    assert.equal(other.body.code, 'PATIENT_RECORD_NOT_AVAILABLE');
    assert.equal((await result(1, 701, await login('DOC-MGE-00001'))).status, 200); // the assigned doctor still reads it
  });

  it('is on site only, doctor only and needs a session: 401, 403 outside the network and 403 for another role', async () => {
    const path = '/api/staff/doctor/patients/1/service-results/701';
    const none = await call('GET', path);
    assert.equal(none.status, 401);
    assert.equal(none.body.code, 'SESSION_INVALID');
    const out = await call('GET', path, { cookie: await login('DOC-MGE-00001'), from: OUTSIDE });
    assert.equal(out.status, 403);
    assert.equal(out.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    for (const access of ['REC-00001', 'CAJ-00001', 'ADM-00001', 'paciente.demo@correo.demo']) {
      const r = await call('GET', path, { cookie: await login(access) });
      assert.equal(r.status, 403, access);
      assert.equal(r.body.code, 'FORBIDDEN_ROLE');
    }
  });
});

describe('the incomplete case of an appointment (D-57, D-81, D-140)', () => {
  const incomplete = (folio: string, cookie: string | null) => call('GET', `/api/staff/doctor/consultations/${folio}/incomplete-case`, { cookie });

  it('the seeded incomplete case answers 200 with who declared it, when and why, without a prescription', async () => {
    const r = await incomplete('CIT-2026-000205', await login('DOC-MGE-00001'));
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.declaredBy, 'system');
    assert.equal(r.body.caseState, 'awaiting_choice');
    assert.ok(r.body.reason);
    assert.ok(Date.parse(r.body.declaredAt));
    assert.ok(!('prescription' in r.body));
  });

  it('an unknown folio and the folio of another doctor are the same 404 APPOINTMENT_NOT_FOUND', async () => {
    const cookie = await login('DOC-MGE-00001');
    const unknown = await incomplete('CIT-2026-999999', cookie);
    const other = await incomplete('CIT-2026-000203', cookie);
    assert.equal(unknown.status, 404);
    assert.equal(unknown.body.code, 'APPOINTMENT_NOT_FOUND');
    assert.deepEqual(other.body, unknown.body);
  });

  it('an own appointment with no case is 404 INCOMPLETE_CASE_NOT_FOUND and a malformed folio is 400', async () => {
    const cookie = await login('DOC-MGE-00001');
    const none = await incomplete('CIT-2026-000201', cookie);
    assert.equal(none.status, 404);
    assert.equal(none.body.code, 'INCOMPLETE_CASE_NOT_FOUND');
    assert.equal((await incomplete('bad', cookie)).status, 400);
  });

  it('is on site only, doctor only and needs a session', async () => {
    const path = '/api/staff/doctor/consultations/CIT-2026-000205/incomplete-case';
    assert.equal((await call('GET', path)).status, 401);
    assert.equal((await call('GET', path, { cookie: await login('REC-00001') })).body.code, 'FORBIDDEN_ROLE');
    assert.equal((await call('GET', path, { cookie: await login('DOC-MGE-00001'), from: OUTSIDE })).body.code, 'OUTSIDE_HOSPITAL_NETWORK');
  });
});
