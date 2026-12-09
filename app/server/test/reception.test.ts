// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Reception, block 5 (042_recepcion_pacientes_registro_bajas.sql) in mock mode: patient search and record, the status of patients and technicians with the guards of D-125 and D-126, the booking
// and the minor registration on behalf of a patient (D-124), the details (D-130, D-120), the open free replacements (UI-R08 1) and the catalog reads with a patient (R2, D-69). Mock answers
// do NOT prove the real behavior: the SQL side is espanol/DB/pruebas/prueba_recepcion_bloque5.sql. They run without a database and without a fixed port. xd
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
const { resetServicesMock, seedRequestForCheckIn, findServiceRequest } = await import('../servicesMock.js');
const { resetFreeAppointmentsMock } = await import('../freeAppointmentsMock.js');
const { resetMockConsultations } = await import('../consultationMock.js');
const { resetReceptionMock, advanceReceptionClock } = await import('../receptionMock.js');
const { toApiError, AppError } = await import('../errors.js');
const { toOffsetIso } = await import('../time.js');
const { listArrivals } = await import('../mocks.js');
const { buildPatientRecord, buildAppointmentDetail } = await import('../routes/reception.js');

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
  resetServicesMock();
  resetFreeAppointmentsMock();
  resetMockConsultations();
  resetReceptionMock(); // clock, the patient list, registrationMock's records and minorsMock's minors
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
async function login(access: string, password = MOCK_PASSWORD, from = INSIDE): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  return r.cookie!;
}
const reception = () => login('REC-00001');
const cashier = () => login('CAJ-00001');
const doctor = () => login('DOC-MGE-00001');
const R = '/api/staff/reception';

// A weekday between 4 and 20 days ahead (local), at the given hour, as an ISO text with -06:00 xd
function startAt(hour: number, minDays = 4): string {
  for (let d = minDays; d < minDays + 10; d++) {
    const date = toOffsetIso(new Date(Date.now() + d * 86_400_000)).slice(0, 10);
    const weekday = new Date(`${date}T12:00:00-06:00`).getUTCDay();
    if ([1, 3, 5].includes(weekday)) return `${date}T${String(hour).padStart(2, '0')}:00:00-06:00`; // Monday, Wednesday or Friday: every seeded doctor used here works then, doctor 2 only those days xd
  }
  throw new Error('no weekday');
}
const MINOR = { curp: 'LOPE150615HDFPRS09', names: 'Emilio', lastName1: 'López', lastName2: 'Pérez', birthDate: '2015-06-15', gender: 'male', relationship: 'Padre' };

describe('every reception route: role, network and body (block 5)', () => {
  const routes: Array<[string, string, unknown?]> = [
    ['GET', `${R}/patients/search?q=Demo`],
    ['GET', `${R}/patients/1`],
    ['POST', `${R}/patients/7/status`, { active: false, reason: 'Baja' }],
    ['POST', `${R}/patients/7/appointments`, { doctorId: 1, specialtyId: 1, startAt: '2030-01-07T10:00:00-06:00' }],
    ['POST', `${R}/minors`, { guardianPatientId: 1, ...MINOR }],
    ['POST', `${R}/technicians/56/status`, { active: false, reason: 'Baja' }],
    ['GET', `${R}/appointments/CIT-2026-000110`],
    ['GET', `${R}/service-requests/1`],
    ['GET', `${R}/free-replacements`],
    ['GET', `${R}/specialties`],
    ['GET', `${R}/doctors?specialtyId=1`],
  ];
  it('a cashier and a doctor get 403 FORBIDDEN_ROLE, no session gets 401, and a session used from outside the hospital gets 403 OUTSIDE_HOSPITAL_NETWORK', async () => {
    const cash = await cashier();
    const doc = await doctor();
    const rec = await reception();
    for (const [method, path, body] of routes) {
      for (const cookie of [cash, doc]) {
        const r = await call(method, path, { cookie, body });
        assert.equal(r.status, 403, `${method} ${path}`);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE', `${method} ${path}`);
      }
      assert.equal((await call(method, path, { body })).status, 401, `${method} ${path} without a session`);
      const outside = await call(method, path, { cookie: rec, body, from: OUTSIDE });
      assert.equal(outside.status, 403, `${method} ${path} from outside`);
      assert.equal(outside.body.code, 'OUTSIDE_HOSPITAL_NETWORK', `${method} ${path} from outside`);
    }
  });

  it('an invalid id or body is 400 VALIDATION_ERROR', async () => {
    const rec = await reception();
    const bad: Array<[string, string, unknown?]> = [
      ['GET', `${R}/patients/abc`],
      ['POST', `${R}/patients/abc/status`, { active: false, reason: 'x' }],
      ['POST', `${R}/patients/7/status`, { active: 'no', reason: 'x' }],
      ['POST', `${R}/patients/7/status`, { active: false }],
      ['POST', `${R}/patients/7/status`, { active: false, reason: '   ' }],
      ['POST', `${R}/patients/7/status`, { active: false, reason: 'x'.repeat(301) }],
      ['POST', `${R}/patients/7/appointments`, { doctorId: 1, specialtyId: 1 }],
      ['POST', `${R}/patients/7/appointments`, { doctorId: 1, specialtyId: 1, startAt: '2030-01-07T10:00:00Z' }],
      ['POST', `${R}/minors`, { ...MINOR }],
      ['POST', `${R}/minors`, { guardianPatientId: 'x', ...MINOR }],
      ['POST', `${R}/technicians/abc/status`, { active: false, reason: 'x' }],
      ['POST', `${R}/technicians/56/status`, { reason: 'x' }],
      ['GET', `${R}/appointments/CIT-1`],
      ['GET', `${R}/service-requests/0`],
      ['GET', `${R}/doctors`],
      ['GET', `${R}/doctors?specialtyId=1&patientId=0`],
    ];
    for (const [method, path, body] of bad) {
      const r = await call(method, path, { cookie: rec, body });
      assert.equal(r.status, 400, `${method} ${path} ${JSON.stringify(body)}`);
    }
    const noMinorBody = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: 1, ...MINOR, curp: 'MALA' } });
    assert.equal(noMinorBody.body.code, 'MINOR_INVALID');
  });
});

describe('patient search and record (A7)', () => {
  it('a short text is 400; the folio, the CURP, the e-mail, the telephone and the name each find the patient; "search" is not read as an id', async () => {
    const rec = await reception();
    assert.equal((await call('GET', `${R}/patients/search?q=ab`, { cookie: rec })).status, 400);
    assert.equal((await call('GET', `${R}/patients/search`, { cookie: rec })).status, 400);
    const ids = async (q: string): Promise<number[]> => {
      const r = await call('GET', `${R}/patients/search?q=${encodeURIComponent(q)}`, { cookie: rec });
      assert.equal(r.status, 200, q);
      return r.body.map((x: { patientId: number }) => x.patientId);
    };
    assert.deepEqual(await ids('CIT-2026-000101'), [1]); // the folio of a seeded appointment of patient 1
    assert.deepEqual(await ids('PADA900515HDFRRN01'), [1]);
    assert.deepEqual(await ids('paciente.demo@correo'), [1]);
    assert.deepEqual(await ids('55 5555-0101'), [1]);
    assert.deepEqual(await ids('Demo Menor'), [2]);
    assert.deepEqual(await ids('demo menór'), [2], 'accents and case do not matter');
    assert.deepEqual(await ids('100%_[x'), [], 'a wildcard is only text');
    assert.deepEqual(await ids('SRV-2026-000999'), []);
    const item = (await call('GET', `${R}/patients/search?q=Demo Menor`, { cookie: rec })).body[0];
    assert.deepEqual(Object.keys(item).sort(), ['birthDate', 'contactEmail', 'curp', 'fullName', 'guardianId', 'guardianName', 'hasAccount', 'isActive', 'isMinor', 'patientId', 'phone']);
    assert.equal(item.isMinor, true);
    assert.equal(item.guardianName, 'Paciente Demo Adulto');
    assert.equal(item.hasAccount, false);
  });

  it('a patient is found by the SRV folio of a service and by a patient registered in this session (the single patient list)', async () => {
    const rec = await reception();
    const id = seedRequestForCheckIn(new Date(Date.now() + 5 * 60_000), 7);
    const folio = (await call('GET', `${R}/service-requests/${id}`, { cookie: rec })).body.folio;
    const found = await call('GET', `${R}/patients/search?q=${folio}`, { cookie: rec });
    assert.deepEqual(found.body.map((x: { patientId: number }) => x.patientId), [7]);
    // registered by reception in this session, with an account, it is in the search and can be booked and deactivated
    const reg = await call('POST', '/api/staff/registration/patients', { cookie: rec, body: { firstName: 'Lucía', lastNamePaternal: 'Hernández', birthDate: '1992-04-03', curp: 'HELU920403MDFRCC05', loginEmail: 'lucia.h@correo.demo' } });
    assert.equal(reg.status, 201, JSON.stringify(reg.body));
    const again = await call('GET', `${R}/patients/search?q=HELU920403MDFRCC05`, { cookie: rec });
    assert.deepEqual(again.body.map((x: { patientId: number; hasAccount: boolean }) => [x.patientId, x.hasAccount]), [[reg.body.patientId, true]]);
  });

  it('the record has four sections and no clinical field: a guardian lists the minors, a minor names the guardian, an unknown patient is 404', async () => {
    const rec = await reception();
    const adult = await call('GET', `${R}/patients/1`, { cookie: rec });
    assert.equal(adult.status, 200);
    assert.deepEqual(Object.keys(adult.body).sort(), ['appointments', 'guardian', 'minors', 'patient', 'services']);
    assert.equal(adult.body.patient.hasAccount, true);
    assert.deepEqual(adult.body.minors.map((m: { patientId: number }) => m.patientId), [2]);
    assert.equal(adult.body.guardian, null);
    assert.ok(adult.body.appointments.some((a: { folio: string }) => a.folio === 'CIT-2026-000110'));
    const minor = await call('GET', `${R}/patients/2`, { cookie: rec });
    assert.equal(minor.body.guardian.name, 'Paciente Demo Adulto');
    assert.equal(minor.body.guardian.relationship, 'Madre');
    assert.deepEqual(minor.body.minors, []);
    for (const r of [adult, minor]) {
      const text = JSON.stringify(r.body);
      for (const k of ['diagnosis', 'findings', 'prescription', 'treatment', 'medications', 'result']) assert.ok(!text.includes(`"${k}`), k);
    }
    const missing = await call('GET', `${R}/patients/999`, { cookie: rec });
    assert.equal(missing.status, 404);
    assert.equal(missing.body.code, 'PATIENT_RECORD_NOT_FOUND');
  });

  it('the database sets become the same record (buildPatientRecord) and an empty header is PATIENT_RECORD_NOT_FOUND', () => {
    const header = [{ patientId: 12, fullName: 'Ana Ruiz', birthDate: new Date('2015-03-01T00:00:00Z'), isMinor: 1, curp: 'RUAA150301MDFZNA03', phone: null, contactEmail: null, hasAccount: 0, isActive: 1, guardianId: 4, guardianName: 'Luis Ruiz', gender: 'female', createdAt: new Date('2026-12-01T15:00:00Z') }];
    const links = [{ relation: 'guardian', guardianId: 4, name: 'Luis Ruiz', phone: '5551234567', email: null, relationship: 'Padre', hasAccount: 1 }, { relation: 'minor', guardianId: null, patientId: 13, name: 'Otro', birthDate: new Date('2016-01-01T00:00:00Z'), phone: null, email: null, relationship: 'Padre', hasAccount: 0 }];
    const rec = buildPatientRecord(header, links, [{ folio: 'CIT-2026-000001', specialty: 'Pediatría', doctor: 'Dra. X', startAt: new Date('2026-12-09T16:00:00Z'), statusCode: '2', status: 'Pagada pendiente por atender', paid: 1, isFree: 0 }], []);
    assert.equal(rec.patient.birthDate, '2015-03-01');
    assert.equal(rec.patient.isMinor, true);
    assert.equal(rec.patient.createdAt, '2026-12-01T09:00:00-06:00');
    assert.equal(rec.guardian?.name, 'Luis Ruiz');
    assert.deepEqual(rec.minors, [{ patientId: 13, fullName: 'Otro', birthDate: '2016-01-01' }]);
    assert.equal(rec.appointments[0]!.startAt, '2026-12-09T10:00:00-06:00');
    assert.throws(() => buildPatientRecord([], [], [], []), (e: { code?: string }) => e.code === 'PATIENT_RECORD_NOT_FOUND');
  });
});

describe('the status of a patient (D-125)', () => {
  it('a pending appointment blocks with its CIT folio (409, folios); the answer never carries the SQL text', async () => {
    const rec = await reception();
    const r = await call('POST', `${R}/patients/1/status`, { cookie: rec, body: { active: false, reason: 'Baja solicitada' } });
    assert.equal(r.status, 409);
    assert.equal(r.body.code, 'PATIENT_DEACTIVATION_PENDING');
    assert.ok(r.body.folios.length > 0 && r.body.folios.every((f: string) => /^CIT-\d{4}-\d{6}$/.test(f)));
    assert.deepEqual(Object.keys(r.body).sort(), ['code', 'folios', 'message']);
  });

  it('a service to perform or with the arrival registered blocks with its SRV folio; one that is done does not', async () => {
    const rec = await reception();
    const id = seedRequestForCheckIn(new Date(Date.now() + 5 * 60_000), 7);
    const blocked = await call('POST', `${R}/patients/7/status`, { cookie: rec, body: { active: false, reason: 'Baja' } });
    assert.equal(blocked.status, 409);
    assert.equal(blocked.body.code, 'PATIENT_DEACTIVATION_PENDING');
    assert.ok(blocked.body.folios.every((f: string) => /^SRV-\d{4}-\d{6}$/.test(f)) && blocked.body.folios.length === 1);
    // with the arrival registered it still blocks
    const arrived = await call('POST', `/api/staff/services/${id}/check-in`, { cookie: rec, body: { technicianId: 56, documentType: 'ine' } });
    assert.equal(arrived.status, 200, JSON.stringify(arrived.body));
    assert.equal((await call('POST', `${R}/patients/7/status`, { cookie: rec, body: { active: false, reason: 'Baja' } })).body.code, 'PATIENT_DEACTIVATION_PENDING');
  });

  it('a record with no account and nothing pending is deactivated and reactivated; repeating either is 409 ACCOUNT_STATE_UNCHANGED; the unknown patient is 404', async () => {
    const rec = await reception();
    const off = await call('POST', `${R}/patients/8/status`, { cookie: rec, body: { active: false, reason: 'Cambio de domicilio' } });
    assert.equal(off.status, 200, JSON.stringify(off.body));
    assert.deepEqual([off.body.patientId, off.body.isActive, off.body.revokedSessions], [8, false, 0]);
    assert.equal((await call('GET', `${R}/patients/8`, { cookie: rec })).body.patient.isActive, false);
    assert.equal((await call('POST', `${R}/patients/8/status`, { cookie: rec, body: { active: false, reason: 'Otra vez' } })).body.code, 'ACCOUNT_STATE_UNCHANGED');
    const on = await call('POST', `${R}/patients/8/status`, { cookie: rec, body: { active: true, reason: 'Regresó' } });
    assert.equal(on.status, 200);
    assert.equal(on.body.isActive, true);
    assert.equal((await call('POST', `${R}/patients/8/status`, { cookie: rec, body: { active: true, reason: 'Otra vez' } })).body.code, 'ACCOUNT_STATE_UNCHANGED');
    const none = await call('POST', `${R}/patients/999/status`, { cookie: rec, body: { active: false, reason: 'x' } });
    assert.equal(none.status, 404);
    assert.equal(none.body.code, 'PATIENT_RECORD_NOT_FOUND');
  });

  it('the active guardian of a minor is not deactivated (409 PATIENT_DEACTIVATION_GUARDIAN); a patient with an account is deactivated and its session closes', async () => {
    const rec = await reception();
    const reg = await call('POST', '/api/staff/registration/patients', { cookie: rec, body: { firstName: 'Mario', lastNamePaternal: 'Salas', birthDate: '1985-02-02', curp: 'SAMA850202HDFLRR07', loginEmail: 'mario.s@correo.demo' } });
    assert.equal(reg.status, 201, JSON.stringify(reg.body));
    const guardianId = reg.body.patientId;
    const minor = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: guardianId, ...MINOR } });
    assert.equal(minor.status, 201, JSON.stringify(minor.body));
    const blocked = await call('POST', `${R}/patients/${guardianId}/status`, { cookie: rec, body: { active: false, reason: 'Baja' } });
    assert.equal(blocked.status, 409);
    assert.equal(blocked.body.code, 'PATIENT_DEACTIVATION_GUARDIAN');
    assert.equal(blocked.body.folios, undefined);
    // a patient with an account and nothing pending: the sessions of the account close with the change
    const other = await call('POST', '/api/staff/registration/patients', { cookie: rec, body: { firstName: 'Sara', lastNamePaternal: 'Nava', birthDate: '1990-09-09', curp: 'NASA900909MDFVRR02', loginEmail: 'sara.n@correo.demo' } });
    const session = await login('sara.n@correo.demo', other.body.initialPassword);
    assert.equal((await call('GET', '/api/auth/session', { cookie: session })).status, 200);
    const off = await call('POST', `${R}/patients/${other.body.patientId}/status`, { cookie: rec, body: { active: false, reason: 'Baja voluntaria' } });
    assert.equal(off.status, 200, JSON.stringify(off.body));
    assert.equal(off.body.revokedSessions, 1);
    assert.equal((await call('GET', '/api/auth/session', { cookie: session })).status, 401);
  });
});

describe('the status of a technician (D-126)', () => {
  it('a technician with a service in course is 409 TECHNICIAN_DEACTIVATION_BLOCKED with its folio; after the scheduled end it is deactivated and leaves the list of technicians', async () => {
    const rec = await reception();
    const id = seedRequestForCheckIn(new Date(Date.now() + 5 * 60_000));
    assert.equal((await call('POST', `/api/staff/services/${id}/check-in`, { cookie: rec, body: { technicianId: 56, documentType: 'ine' } })).status, 200);
    const blocked = await call('POST', `${R}/technicians/56/status`, { cookie: rec, body: { active: false, reason: 'Renuncia' } });
    assert.equal(blocked.status, 409);
    assert.equal(blocked.body.code, 'TECHNICIAN_DEACTIVATION_BLOCKED');
    assert.ok(blocked.body.folios.length === 1 && /^SRV-/.test(blocked.body.folios[0]));
    advanceReceptionClock(2 * 3_600_000); // past the scheduled end
    const ok = await call('POST', `${R}/technicians/56/status`, { cookie: rec, body: { active: false, reason: 'Renuncia' } });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    assert.deepEqual([ok.body.technicianId, ok.body.isActive], [56, false]);
    const list = await call('GET', '/api/staff/services/technicians', { cookie: rec });
    assert.ok(!list.body.some((t: { technicianId: number }) => t.technicianId === 56));
    const staff = await call('GET', `${R}/staff?kind=technician`, { cookie: rec });
    assert.equal(staff.body.find((s: { employeeId: number }) => s.employeeId === 56).active, false);
  });

  it('an unknown technician is 404, a repeat is 409 ACCOUNT_STATE_UNCHANGED, an inactive one is reactivated, and the staff route still answers ACCOUNT_NOT_FOUND for a technician', async () => {
    const rec = await reception();
    const none = await call('POST', `${R}/technicians/9999/status`, { cookie: rec, body: { active: false, reason: 'x' } });
    assert.equal(none.status, 404);
    assert.equal(none.body.code, 'TECHNICIAN_NOT_FOUND');
    assert.equal((await call('POST', `${R}/technicians/60/status`, { cookie: rec, body: { active: false, reason: 'x' } })).body.code, 'ACCOUNT_STATE_UNCHANGED');
    const on = await call('POST', `${R}/technicians/60/status`, { cookie: rec, body: { active: true, reason: 'Regresa' } });
    assert.equal(on.status, 200);
    assert.ok((await call('GET', '/api/staff/services/technicians', { cookie: rec })).body.some((t: { technicianId: number }) => t.technicianId === 60));
    assert.equal((await call('POST', '/api/staff/reception/staff/56/status', { cookie: rec, body: { active: false, reason: 'x' } })).body.code, 'ACCOUNT_NOT_FOUND');
  });
});

describe('booking on behalf of a patient (A8) and the catalog with a patient (R2)', () => {
  it('reception books for an adult: 201 with the payment line, status 1; the same doctor again is 409 PENDING_WITH_SAME_DOCTOR with the folio of the pending one (SPEC-011/CA-15)', async () => {
    const rec = await reception();
    const first = await call('POST', `${R}/patients/7/appointments`, { cookie: rec, body: { doctorId: 1, specialtyId: 1, startAt: startAt(10) } });
    assert.equal(first.status, 201, JSON.stringify(first.body));
    assert.equal(first.body.status, 'Agendada pendiente de pago');
    assert.match(first.body.paymentReference, /^\d+$/);
    const again = await call('POST', `${R}/patients/7/appointments`, { cookie: rec, body: { doctorId: 1, specialtyId: 1, startAt: startAt(12) } });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'PENDING_WITH_SAME_DOCTOR');
    assert.deepEqual(again.body.folios, [first.body.folio]);
    const record = await call('GET', `${R}/patients/7`, { cookie: rec });
    assert.ok(record.body.appointments.some((a: { folio: string; statusCode: string }) => a.folio === first.body.folio && a.statusCode === '1'));
  });

  it('the rules of the patient apply: a minor with a doctor that does not attend minors, an inactive patient, an unknown patient and a start outside the schedule', async () => {
    const rec = await reception();
    const minor = await call('POST', `${R}/patients/2/appointments`, { cookie: rec, body: { doctorId: 1, specialtyId: 1, startAt: startAt(10) } });
    assert.equal(minor.status, 422);
    assert.equal(minor.body.code, 'AGE_SPECIALTY_MISMATCH');
    assert.equal((await call('POST', `${R}/patients/2/appointments`, { cookie: rec, body: { doctorId: 3, specialtyId: 2, startAt: startAt(10) } })).status, 201);
    assert.equal((await call('POST', `${R}/patients/3/appointments`, { cookie: rec, body: { doctorId: 1, specialtyId: 1, startAt: startAt(11) } })).body.code, 'PATIENT_INACTIVE');
    assert.equal((await call('POST', `${R}/patients/999/appointments`, { cookie: rec, body: { doctorId: 1, specialtyId: 1, startAt: startAt(11) } })).body.code, 'PATIENT_RECORD_NOT_FOUND');
    // Today at 22:00 local: inside the 48 hours and outside every simulated shift at any hour of the run (the old now + 1 h fell inside the morning shift between 06:00 and 13:00)
    const soon = toOffsetIso(new Date()).slice(0, 10) + 'T22:00:00-06:00';
    assert.equal((await call('POST', `${R}/patients/7/appointments`, { cookie: rec, body: { doctorId: 1, specialtyId: 1, startAt: soon } })).body.code, 'OUTSIDE_DOCTOR_SCHEDULE'); // the schedule rule comes before the 48 h rule in the mock, as in the procedure
  });

  it('R2: specialties and doctors for a minor list only what a minor may see (D-69); an unknown patient is 400; without a patient the public list', async () => {
    const rec = await reception();
    const all = await call('GET', `${R}/doctors?specialtyId=1`, { cookie: rec });
    assert.deepEqual(all.body.map((d: { id: number }) => d.id), [1, 2]);
    const forMinor = await call('GET', `${R}/doctors?specialtyId=1&patientId=2`, { cookie: rec });
    assert.deepEqual(forMinor.body, [], 'no doctor of Medicina general attends minors');
    assert.deepEqual((await call('GET', `${R}/doctors?specialtyId=4&patientId=2`, { cookie: rec })).body.map((d: { id: number }) => d.id), [5]);
    const specialties = await call('GET', `${R}/specialties?patientId=2`, { cookie: rec });
    assert.ok(specialties.body.some((s: { code: string }) => s.code === 'PED') && !specialties.body.some((s: { code: string }) => s.code === 'MGE'));
    assert.ok(!(await call('GET', `${R}/specialties?patientId=1`, { cookie: rec })).body.some((s: { code: string }) => s.code === 'PED'));
    assert.equal((await call('GET', `${R}/specialties?patientId=999`, { cookie: rec })).status, 400);
    assert.ok((await call('GET', `${R}/specialties`, { cookie: rec })).body.length >= 4);
  });
});

describe('registration of a minor by reception (A9; D-124, D-67)', () => {
  it('a minor is registered under an adult patient with an account: 201, no account of its own, and the guardian sees it in "Mis menores"', async () => {
    const rec = await reception();
    const r = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: 1, ...MINOR } });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.deepEqual([r.body.fullName, r.body.guardianName], ['Emilio López Pérez', 'Paciente Demo Adulto']);
    const record = await call('GET', `${R}/patients/${r.body.patientId}`, { cookie: rec });
    assert.equal(record.body.patient.isMinor, true);
    assert.equal(record.body.patient.hasAccount, false);
    assert.equal(record.body.guardian.name, 'Paciente Demo Adulto');
    const guardian = await call('GET', `${R}/patients/1`, { cookie: rec });
    assert.ok(guardian.body.minors.some((m: { patientId: number }) => m.patientId === r.body.patientId));
    const portal = await login('paciente.demo@correo.demo');
    const mine = await call('GET', '/api/me/minors', { cookie: portal });
    assert.ok(mine.body.some((m: { patientId: number }) => m.patientId === r.body.patientId));
    assert.deepEqual((await call('GET', `${R}/patients/search?q=${MINOR.curp}`, { cookie: rec })).body.map((x: { patientId: number }) => x.patientId), [r.body.patientId]);
  });

  it('the guardian must be an adult patient with an active account (422 GUARDIAN_NOT_ELIGIBLE; PROVISIONAL, open question 7.1); an unknown guardian is 404', async () => {
    const rec = await reception();
    for (const guardianPatientId of [7, 2, 3]) {
      const r = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId, ...MINOR } });
      assert.equal(r.status, 422, String(guardianPatientId));
      assert.equal(r.body.code, 'GUARDIAN_NOT_ELIGIBLE');
    }
    const none = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: 999, ...MINOR } });
    assert.equal(none.status, 404);
    assert.equal(none.body.code, 'PATIENT_RECORD_NOT_FOUND');
  });

  it('the data of the minor are checked first (an adult is 422 MINOR_ADULT), then the CURP: a linked minor is 409 MINOR_OTHER_GUARDIAN and an existing record with no link is 409 PATIENT_ALREADY_REGISTERED', async () => {
    const rec = await reception();
    const adult = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: 999, ...MINOR, birthDate: '1990-01-01' } });
    assert.equal(adult.status, 422);
    assert.equal(adult.body.code, 'MINOR_ADULT');
    const linked = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: 1, ...MINOR, curp: 'DEME180310HDFMNR02', birthDate: '2018-03-10' } });
    assert.equal(linked.body.code, 'MINOR_OTHER_GUARDIAN');
    const unlinked = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: 1, ...MINOR, curp: 'DEMD120305HDFMRG04', birthDate: '2012-03-05' } });
    assert.equal(unlinked.status, 409);
    assert.equal(unlinked.body.code, 'PATIENT_ALREADY_REGISTERED');
    const twice = await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: 1, ...MINOR } });
    assert.equal(twice.status, 201);
    assert.equal((await call('POST', `${R}/minors`, { cookie: rec, body: { guardianPatientId: 1, ...MINOR } })).body.code, 'MINOR_OTHER_GUARDIAN');
  });
});

describe('details and replacements (A4, A11)', () => {
  it('the appointment detail has the status history in order, with the actor and no reason, and the doctor requests; an unknown folio is 404 "La cita no existe."', async () => {
    const rec = await reception();
    const r = await call('GET', `${R}/appointments/CIT-2026-000110`, { cookie: rec });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.patientId, 1);
    assert.ok(r.body.statusHistory.length >= 2);
    const times = r.body.statusHistory.map((c: { changedAt: string }) => Date.parse(c.changedAt));
    assert.deepEqual(times, [...times].sort((a, b) => a - b));
    for (const c of r.body.statusHistory) {
      assert.deepEqual(Object.keys(c).sort(), ['actor', 'changedAt', 'fromStatus', 'toStatus']);
      assert.ok(!('reason' in c) && !('motivo' in c));
    }
    assert.equal(r.body.statusHistory.at(-1).toStatus, 'Pagada pendiente por atender');
    assert.deepEqual(r.body.cancellationRequests, []);
    for (const k of ['diagnosis', 'findings', 'prescription', 'result']) assert.ok(!JSON.stringify(r.body).includes(`"${k}`), k);
    const missing = await call('GET', `${R}/appointments/CIT-2026-999999`, { cookie: rec });
    assert.equal(missing.status, 404);
    assert.equal(missing.body.code, 'APPOINTMENT_NOT_FOUND');
    assert.equal(missing.body.message, 'La cita no existe.');
  });

  it('the database sets become the same detail (buildAppointmentDetail)', () => {
    const header = [{
      folio: 'CIT-2026-000002', patientId: 5, patient: 'Ana', isMinor: 0, guardianName: null, specialty: 'Medicina general', doctor: 'Dr. X', room: '101', startAt: new Date('2026-12-09T16:00:00Z'), endAt: new Date('2026-12-09T18:00:00Z'),
      statusCode: 2, status: 'Pagada pendiente por atender', isFree: 0, paid: 1, paidAt: new Date('2026-12-07T16:00:00Z'), paymentDeadline: null, refundState: null, arrivedAt: null, arrivalRegisteredBy: null,
      identityDocumentType: null, arrivalGuardianName: null, replacesFolio: null, replacementFolio: null,
    }];
    const detail = buildAppointmentDetail(header, [{ fromStatus: null, toStatus: 'Agendada pendiente de pago', changedAt: new Date('2026-12-07T15:00:00Z'), actor: 'Ana' }], [{ requestedAt: new Date('2026-12-08T15:00:00Z'), reason: 'Congreso', decision: 'pending', decidedAt: null }]);
    assert.equal(detail.room, 'Consultorio 101');
    assert.equal(detail.statusCode, '2');
    assert.equal(detail.statusHistory[0]!.fromStatus, '');
    assert.deepEqual(detail.cancellationRequests, [{ requestedAt: '2026-12-08T09:00:00-06:00', reason: 'Congreso', decision: 'pending', decidedAt: null }]);
    assert.throws(() => buildAppointmentDetail([], [], []), (e: { code?: string; message?: string }) => e.code === 'APPOINTMENT_NOT_FOUND' && e.message === 'La cita no existe.');
  });

  it('the service detail has the payment channel and never the result; an unknown id is 404 SERVICE_PURCHASE_NOT_FOUND', async () => {
    const rec = await reception();
    const id = seedRequestForCheckIn(new Date(Date.now() + 5 * 60_000));
    const r = await call('GET', `${R}/service-requests/${id}`, { cookie: rec });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.deepEqual([r.body.paymentChannel, r.body.bookingChannel, r.body.statusCode, r.body.customerKind], ['online', 'online', 'to_perform', 'patient']);
    assert.ok(!('summary' in r.body) && !('result' in r.body));
    const gone = await call('GET', `${R}/service-requests/9999`, { cookie: rec });
    assert.equal(gone.status, 404);
    assert.equal(gone.body.code, 'SERVICE_PURCHASE_NOT_FOUND');
  });

  it('the open free replacements after a No-show are listed for every patient by deadline; booking one removes it (the booking route is the one of 029)', async () => {
    const rec = await reception();
    const list = await call('GET', `${R}/free-replacements`, { cookie: rec });
    assert.equal(list.status, 200);
    assert.deepEqual(list.body.map((x: { folio: string }) => x.folio), ['CIT-2026-000501', 'CIT-2026-000505']);
    assert.ok(list.body.every((x: { reason: string; state: string }) => x.reason === 'no_show' && x.state === 'available'));
    const minor = list.body.find((x: { folio: string }) => x.folio === 'CIT-2026-000505');
    assert.deepEqual([minor.patient, minor.isMinor, minor.guardianName, minor.patientId], ['Paciente Demo Menor', true, 'Paciente Demo Adulto', 2]);
    const booked = await call('POST', '/api/staff/appointments/CIT-2026-000501/free-appointment', { cookie: rec, body: { doctorId: 2, startAt: startAt(15) } });
    assert.equal(booked.status, 201, JSON.stringify(booked.body));
    assert.deepEqual((await call('GET', `${R}/free-replacements`, { cookie: rec })).body.map((x: { folio: string }) => x.folio), ['CIT-2026-000505']);
    const detail = await call('GET', `${R}/appointments/${booked.body.folio}`, { cookie: rec });
    assert.equal(detail.body.replacesFolio, 'CIT-2026-000501');
  });
});

describe('free appointments in the single appointment list (mock parity)', () => {
  it('a free replacement booked by reception blocks the deactivation with its folio, is found by its CIT folio, is in the record and has paid true and a room in its detail', async () => {
    const rec = await reception();
    const booked = await call('POST', '/api/staff/appointments/CIT-2026-000501/free-appointment', { cookie: rec, body: { doctorId: 2, startAt: startAt(15) } });
    assert.equal(booked.status, 201, JSON.stringify(booked.body));
    const free = booked.body.folio as string;
    // Patient 1's other appointments (CIT-2026-000110, 111, 112, 113) also block; the free folio is among the folios of the 409 xd
    const blocked = await call('POST', `${R}/patients/1/status`, { cookie: rec, body: { active: false, reason: 'Baja' } });
    assert.equal(blocked.status, 409, JSON.stringify(blocked.body));
    assert.equal(blocked.body.code, 'PATIENT_DEACTIVATION_PENDING');
    assert.ok(blocked.body.folios.includes(free), JSON.stringify(blocked.body.folios));
    const found = await call('GET', `${R}/patients/search?q=${free}`, { cookie: rec });
    assert.deepEqual(found.body.map((x: { patientId: number }) => x.patientId), [1]);
    const record = await call('GET', `${R}/patients/1`, { cookie: rec });
    const row = record.body.appointments.find((a: { folio: string }) => a.folio === free);
    assert.ok(row, 'the free appointment is not in the record');
    assert.deepEqual([row.isFree, row.paid, row.statusCode], [true, true, '2']);
    const detail = await call('GET', `${R}/appointments/${free}`, { cookie: rec });
    assert.equal(detail.status, 200);
    assert.deepEqual([detail.body.isFree, detail.body.paid, detail.body.statusCode, detail.body.replacesFolio], [true, true, '2', 'CIT-2026-000501']);
    assert.ok(typeof detail.body.room === 'string' && detail.body.room.length > 0, 'a free appointment has a room, as in the database');
    assert.deepEqual(detail.body.statusHistory.map((h: { toStatus: string }) => h.toStatus), ['Pagada pendiente por atender']);
  });

  it('a free appointment is refused like 029 (51005 with the folio of the pending one, 51001 for a taken slot), is registered as pending and its folio is one of the 409 of a deactivation', async () => {
    const rec = await reception();
    // 51005: patient 2 books the only Pediatría doctor first (a 409 here only means an earlier test of this process already did), so the free appointment with the same doctor is refused with that folio xd
    await call('POST', `${R}/patients/2/appointments`, { cookie: rec, body: { doctorId: 3, specialtyId: 2, startAt: startAt(10) } });
    const refused = await call('POST', '/api/staff/appointments/CIT-2026-000505/free-appointment', { cookie: rec, body: { doctorId: 3, startAt: startAt(9) } });
    assert.equal(refused.status, 409, JSON.stringify(refused.body));
    assert.equal(refused.body.code, 'PENDING_WITH_SAME_DOCTOR');
    assert.equal(refused.body.folios.length, 1);
    assert.match(refused.body.folios[0], /^CIT-\d{4}-\d{6}$/);
    // A doctor with whom patient 1 has nothing pending: the free appointment is created and from then on it is the pending one with that doctor xd
    const booked = await call('POST', '/api/staff/appointments/CIT-2026-000501/free-appointment', { cookie: rec, body: { doctorId: 2, startAt: startAt(15) } });
    assert.equal(booked.status, 201, JSON.stringify(booked.body));
    const again = await call('POST', `${R}/patients/1/appointments`, { cookie: rec, body: { doctorId: 2, specialtyId: 1, startAt: startAt(16) } });
    assert.equal(again.status, 409, JSON.stringify(again.body));
    assert.equal(again.body.code, 'PENDING_WITH_SAME_DOCTOR');
    // 51001: another patient's free appointment in the interval the first one holds with the same doctor xd
    const taken = await call('POST', '/api/staff/appointments/CIT-2026-000507/free-appointment', { cookie: rec, body: { doctorId: 2, startAt: startAt(15) } });
    assert.equal(taken.status, 409, JSON.stringify(taken.body));
    assert.equal(taken.body.code, 'SLOT_TAKEN');
    const blocked = await call('POST', `${R}/patients/1/status`, { cookie: rec, body: { active: false, reason: 'Baja' } });
    assert.equal(blocked.status, 409, JSON.stringify(blocked.body));
    assert.ok(blocked.body.folios.includes(booked.body.folio), JSON.stringify(blocked.body.folios));
  });

  it('the history of a free appointment carries the real booking instant and actor (the patient from the portal, reception otherwise); a seeded free origin is registered at price 0', async () => {
    const rec = await reception();
    const before = Date.now();
    const booked = await call('POST', '/api/staff/appointments/CIT-2026-000501/free-appointment', { cookie: rec, body: { doctorId: 2, startAt: startAt(15) } });
    assert.equal(booked.status, 201, JSON.stringify(booked.body));
    const detail = await call('GET', `${R}/appointments/${booked.body.folio}`, { cookie: rec });
    const [row] = detail.body.statusHistory;
    assert.equal(row.actor, 'Recepción');
    assert.ok(Date.parse(row.changedAt) >= before - 1000 && Date.parse(row.changedAt) <= Date.now() + 1000, row.changedAt);
    const origin = await call('GET', `${R}/appointments/CIT-2026-000506`, { cookie: rec });
    assert.equal(origin.body.isFree, true, 'the origin that was itself a free replacement is free');
  });
});

describe('the registry opens its details and the replacements open their originals (D-130, mock parity)', () => {
  it('every consultation folio of the registry is a valid folio and opens its detail; the origins of the free replacements open too', async () => {
    const rec = await reception();
    // The arrival rows are rounded to the nearest half hour, so the date comes from the rows (a run between 23:45 and midnight would otherwise miss them) xd
    const today = listArrivals()[0]!.startAt.slice(0, 10);
    const registry = await call('GET', `/api/staff/arrival-registry?date=${today}`, { cookie: rec });
    const rows = registry.body.filter((x: { kind: string }) => x.kind === 'consultation');
    assert.ok(rows.length > 0);
    for (const row of rows) {
      assert.match(row.folio, /^CIT-\d{4}-\d{6}$/, row.folio);
      const detail = await call('GET', `${R}/appointments/${row.folio}`, { cookie: rec });
      assert.equal(detail.status, 200, `${row.folio}: ${JSON.stringify(detail.body)}`);
      assert.equal(detail.body.folio, row.folio);
    }
    const list = await call('GET', `${R}/free-replacements`, { cookie: rec });
    for (const item of list.body) {
      const detail = await call('GET', `${R}/appointments/${item.folio}`, { cookie: rec });
      assert.equal(detail.status, 200, `${item.folio}: ${JSON.stringify(detail.body)}`);
      assert.equal(detail.body.statusCode, '7', 'the origin of a replacement is a No-show');
    }
    const booked = await call('POST', '/api/staff/appointments/CIT-2026-000501/free-appointment', { cookie: rec, body: { doctorId: 2, startAt: startAt(15) } });
    const replaced = await call('GET', `${R}/appointments/${booked.body.folio}`, { cookie: rec });
    assert.equal((await call('GET', `${R}/appointments/${replaced.body.replacesFolio}`, { cookie: rec })).status, 200);
  });
});

describe('the folios of a blocked change (FOLIO_CODES)', () => {
  const sqlError = (number: number, message: string) => Object.assign(new Error(message), { number });
  it('51340 and 51342 return the CIT and SRV folios (at most 20, no duplicates) and never the SQL text; 51005 returns the pending folio; 51001 never does', () => {
    const many = Array.from({ length: 25 }, (_, i) => `CIT-2026-${String(i + 1).padStart(6, '0')}`).join(', ');
    const a = toApiError(sqlError(51340, `El paciente tiene citas o servicios pendientes: ${many}, CIT-2026-000001, SRV-2026-000007`));
    assert.equal(a.status, 409);
    assert.equal(a.body.code, 'PATIENT_DEACTIVATION_PENDING');
    assert.equal(a.body.folios!.length, 20);
    assert.equal(a.body.message, 'El paciente tiene citas o servicios pendientes y no se puede dar de baja.');
    const b = toApiError(sqlError(51342, 'El técnico atiende un servicio en curso: SRV-2026-000007, SRV-2026-000008'));
    assert.deepEqual(b.body.folios, ['SRV-2026-000007', 'SRV-2026-000008']);
    assert.deepEqual(toApiError(sqlError(51005, 'Ya existe una cita pendiente con este medico (folio CIT-2026-000042)')).body.folios, ['CIT-2026-000042']);
    assert.equal(toApiError(sqlError(51001, 'El horario ya fue ocupado CIT-2026-000042')).body.folios, undefined);
    assert.equal(toApiError(sqlError(51341, 'El paciente es tutor activo de un menor.')).body.folios, undefined);
    assert.deepEqual(toApiError(new AppError('TECHNICIAN_DEACTIVATION_BLOCKED', undefined, undefined, ['SRV-2026-000001', 'SRV-2026-000001'])).body.folios, ['SRV-2026-000001']);
    assert.equal(toApiError(sqlError(51344, 'x')).status, 422);
    assert.equal(toApiError(sqlError(51343, 'x')).body.code, 'TECHNICIAN_NOT_FOUND');
  });
});

describe('the minority of a service is the one on its own local date (as fn_registro_llegadas and usp_detalle_servicio_recepcion)', () => {
  it('patient 2 (born 2018-03-10) is a minor with a guardian for a service tomorrow and an adult without one for a service after turning 18', () => {
    const soon = findServiceRequest(seedRequestForCheckIn(new Date(Date.now() + 86_400_000), 2))!;
    assert.equal(soon.customer.isMinor, true);
    const later = findServiceRequest(seedRequestForCheckIn(new Date('2036-06-01T16:00:00Z'), 2))!;
    assert.equal(later.customer.isMinor, false);
    assert.equal(later.customer.guardianId, null);
    assert.equal(later.customer.guardianName, null);
  });
});
