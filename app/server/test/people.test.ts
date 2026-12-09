// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Doctor registration and deactivation in mock mode (016_registro_personas.sql; D-116, D-27, D-35, SPEC-011): network, session and role before anything
// is read, the validation, the initial password shown once, and the deactivation rejected while the doctor has pending appointments. The SQL side is in
// espanol/DB/pruebas/prueba_registro_personas.sql. xd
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
const { resetMockIdentity, MOCK_PASSWORD, setMockDoctorHasAppointments } = await import('../identityMock.js');
const { resetRegistrationMock } = await import('../registrationMock.js');
const { resetMinorsMock } = await import('../minorsMock.js');
const { generateInitialPassword, parseDoctorBody } = await import('../routes/people.js');
const { verifyPassword } = await import('../password.js');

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
// The three mocks are reset together: the id counters live in registrationMock and the accounts in identityMock xd
beforeEach(() => {
  resetMockIdentity();
  resetRegistrationMock();
  resetMinorsMock();
});

interface Reply {
  status: number;
  body: any;
  cookie: string | null;
  cacheControl: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? INSIDE, Origin: ORIGIN };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null, cacheControl: res.headers.get('cache-control') };
}

async function login(access: string, password = MOCK_PASSWORD, from = INSIDE): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  return r.cookie!;
}

const doctor = (n: number, extra: Record<string, unknown> = {}) => ({
  firstName: 'Dora', lastNamePaternal: 'Cruz', lastNameMaternal: 'Leal', curp: `CULD800101MDFRRA0${n}`, employeeNumber: `EMP-9${n}`, hireDate: '2020-01-01',
  specialtyId: 4, professionalLicense: `CED-9${n}`, attendsMinors: true, ...extra,
});

describe('doctor registration (D-27, D-35, SPEC-011)', () => {
  it('reception registers a doctor: identifier from the system, initial password shown once, not cached', async () => {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/doctors', { cookie: rec, body: doctor(1) });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.match(r.body.identifier, /^DOC-CAR-\d{5}$/);
    assert.equal(r.body.role, 'doctor');
    assert.equal(r.body.fullName, 'Dora Cruz Leal');
    assert.equal(typeof r.body.initialPassword, 'string');
    assert.ok(r.body.initialPassword.length >= 16);
    assert.equal(r.cacheControl, 'no-store');
  });

  it('the new doctor signs in with the identifier and the initial password, and the list never carries a password or hash', async () => {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/doctors', { cookie: rec, body: doctor(2) });
    const doc = await login(r.body.identifier, r.body.initialPassword);
    assert.ok(doc);
    const list = await call('GET', '/api/staff/reception/staff?kind=doctor', { cookie: rec });
    assert.equal(list.status, 200);
    const mine = list.body.find((x: { identifier: string }) => x.identifier === r.body.identifier);
    assert.equal(mine.specialty, 'Cardiología');
    assert.equal(mine.professionalLicense, 'CED-92');
    assert.ok(!JSON.stringify(list.body).includes('argon2'));
    assert.ok(!JSON.stringify(list.body).toLowerCase().includes('password'));
    const again = await call('GET', '/api/staff/reception/staff?kind=doctor', { cookie: rec });
    assert.ok(!JSON.stringify(again.body).includes(r.body.initialPassword));
  });

  it('a doctor registered by reception must change the initial password before anything else (D-150, finding F28)', async () => {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/doctors', { cookie: rec, body: doctor(9) });
    const signIn = await call('POST', '/api/auth/login', { body: { access: r.body.identifier, password: r.body.initialPassword } });
    assert.equal(signIn.status, 200);
    assert.equal(signIn.body.mustChangePassword, true);
    const doc = signIn.cookie!;
    const agenda = '/api/staff/doctor-agenda?doctorId=1&date=2030-01-07';
    assert.equal((await call('GET', agenda, { cookie: doc })).body.code, 'PASSWORD_CHANGE_REQUIRED');
    assert.equal((await call('GET', agenda, { cookie: doc })).status, 403);
    const next = 'Clave-Nueva-Medico-2026';
    const done = await call('PATCH', '/api/staff/me/password', { cookie: doc, body: { currentPassword: r.body.initialPassword, newPassword: next, confirmPassword: next } });
    assert.equal(done.status, 204, JSON.stringify(done.body));
    assert.equal((await call('GET', '/api/auth/session', { cookie: doc })).body.mustChangePassword, false);
    assert.notEqual((await call('GET', agenda, { cookie: doc })).body?.code, 'PASSWORD_CHANGE_REQUIRED');
  });

  it('two doctors get different identifiers; a repeated CURP, number or license is STAFF_DUPLICATE (409)', async () => {
    const rec = await login('REC-00001');
    const a = await call('POST', '/api/staff/reception/doctors', { cookie: rec, body: doctor(3) });
    const b = await call('POST', '/api/staff/reception/doctors', { cookie: rec, body: doctor(4) });
    assert.notEqual(a.body.identifier, b.body.identifier);
    for (const dup of [{ curp: 'CULD800101MDFRRA03' }, { employeeNumber: 'EMP-93' }, { professionalLicense: 'CED-93' }]) {
      const r = await call('POST', '/api/staff/reception/doctors', { cookie: rec, body: { ...doctor(5), ...dup } });
      assert.equal(r.status, 409);
      assert.equal(r.body.code, 'STAFF_DUPLICATE');
    }
  });

  it('only reception registers doctors: administrator, cashier, doctor and patient are refused; no session is 401', async () => {
    for (const [acc, from] of [['ADM-00001', INSIDE], ['CAJ-00001', INSIDE], ['DOC-MGE-00001', INSIDE]] as const) {
      const c = await login(acc, MOCK_PASSWORD, from);
      const r = await call('POST', '/api/staff/reception/doctors', { cookie: c, body: doctor(6) });
      assert.equal(r.status, 403, acc);
      assert.equal(r.body.code, 'FORBIDDEN_ROLE');
    }
    const pat = await login('paciente.demo@correo.demo', MOCK_PASSWORD, OUTSIDE);
    assert.equal((await call('POST', '/api/staff/reception/doctors', { cookie: pat, from: OUTSIDE, body: doctor(6) })).status, 403);
    assert.equal((await call('POST', '/api/staff/reception/doctors', { body: doctor(6) })).status, 401);
  });

  it('from outside the hospital network the route answers 403 OUTSIDE_HOSPITAL_NETWORK even with a valid session (D-41)', async () => {
    const rec = await login('REC-00001');
    const r = await call('POST', '/api/staff/reception/doctors', { cookie: rec, from: OUTSIDE, body: doctor(7) });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    assert.equal((await call('GET', '/api/staff/reception/staff', { cookie: rec, from: OUTSIDE })).body.code, 'OUTSIDE_HOSPITAL_NETWORK');
  });

  it('validation: bad CURP, missing license, future hire date, unknown fields types and a bad specialty are 400 or 422 and create nothing', async () => {
    const rec = await login('REC-00001');
    const bads: Array<[Record<string, unknown>, number]> = [
      [{ curp: 'corta' }, 400], [{ professionalLicense: '' }, 400], [{ hireDate: '2999-01-01' }, 400], [{ hireDate: '2026-02-30' }, 400],
      [{ firstName: 'x'.repeat(61) }, 400], [{ specialtyId: 'cardio' }, 400], [{ attendsMinors: 'si' }, 400], [{ contactEmail: 'no' }, 400], [{ phone: 'abc' }, 400],
      [{ specialtyId: 999 }, 422],
    ];
    for (const [bad, status] of bads) {
      const r = await call('POST', '/api/staff/reception/doctors', { cookie: rec, body: { ...doctor(8), ...bad } });
      assert.equal(r.status, status, JSON.stringify(bad));
    }
    assert.equal((await call('POST', '/api/staff/reception/doctors', { cookie: rec, body: [] })).status, 400);
    const list = await call('GET', '/api/staff/reception/staff?kind=doctor', { cookie: rec });
    assert.ok(!list.body.some((x: { employeeNumber: string }) => x.employeeNumber === 'EMP-98'));
  });

  it('the CURP is normalized to uppercase before it is compared', () => {
    assert.equal(parseDoctorBody(doctor(1, { curp: 'culd800101mdfrra01' })).curp, 'CULD800101MDFRRA01');
  });

  it('the generated password is random, long enough, and verifies against its Argon2id hash', async () => {
    const a = generateInitialPassword();
    assert.notEqual(a, generateInitialPassword());
    assert.ok(a.length >= 16);
    const { hashPassword } = await import('../password.js');
    assert.equal(await verifyPassword(await hashPassword(a), a), true);
  });
});

describe('doctor deactivation (D-116, REC-35)', () => {
  it('a doctor with pending appointments is not deactivated: 409 DOCTOR_DEACTIVATION_BLOCKED and the doctor stays active', async () => {
    const rec = await login('REC-00001');
    setMockDoctorHasAppointments(2, true, ['CIT-2026-000010', 'CIT-2026-000011']);
    const r = await call('POST', '/api/staff/reception/staff/2/status', { cookie: rec, body: { active: false, reason: 'Renuncia' } });
    assert.equal(r.status, 409);
    assert.equal(r.body.code, 'DOCTOR_DEACTIVATION_BLOCKED');
    assert.doesNotMatch(r.body.message, /D-\d+/, 'the message does not cite a decision');
    assert.equal(r.body.message, 'El médico tiene citas asignadas pendientes y no se puede dar de baja.');
    assert.deepEqual(r.body.folios, ['CIT-2026-000010', 'CIT-2026-000011'], 'the 409 of the route carries the folios that block it');
    const list = await call('GET', '/api/staff/reception/staff?kind=doctor', { cookie: rec });
    assert.equal(list.body.find((x: { employeeId: number }) => x.employeeId === 2).active, true);
    assert.ok((await login('DOC-MGE-00001')).length > 0); // nothing was revoked or deleted xd
  });

  it('without appointments the doctor is deactivated, signs out, stays in the list and reactivation works; nothing is deleted', async () => {
    const rec = await login('REC-00001');
    const doc = await login('DOC-MGE-00001');
    const off = await call('POST', '/api/staff/reception/staff/2/status', { cookie: rec, body: { active: false, reason: 'Renuncia' } });
    assert.equal(off.body.isActive, false);
    assert.equal((await call('GET', '/api/auth/session', { cookie: doc })).status, 401); // the session was revoked xd
    const list = await call('GET', '/api/staff/reception/staff?kind=doctor', { cookie: rec });
    assert.equal(list.body.find((x: { employeeId: number }) => x.employeeId === 2).active, false);
    assert.equal((await call('POST', '/api/staff/reception/staff/2/status', { cookie: rec, body: { active: false, reason: 'Otra vez' } })).body.code, 'ACCOUNT_STATE_UNCHANGED');
    assert.equal((await call('POST', '/api/staff/reception/staff/2/status', { cookie: rec, body: { active: true, reason: 'Regresa' } })).body.isActive, true);
  });

  it('only reception deactivates doctors: the administrator is refused', async () => {
    const adm = await login('ADM-00001');
    const r = await call('POST', '/api/staff/reception/staff/2/status', { cookie: adm, body: { active: false, reason: 'No' } });
    assert.equal(r.status, 403);
  });
});

describe('the folios in the way of a doctor deactivation (rubric 3P; D-126)', () => {
  it('the 51066 raised by the procedure carries the folios of its message in the body, deduplicated, never the SQL text', async () => {
    const { toApiError } = await import('../errors.js');
    const sqlError = Object.assign(new Error('Baja rechazada: citas CIT-2026-000010, CIT-2026-000011 y CIT-2026-000010.'), { number: 51066 });
    const { status, body } = toApiError(sqlError);
    assert.equal(status, 409);
    assert.equal(body.code, 'DOCTOR_DEACTIVATION_BLOCKED');
    assert.deepEqual(body.folios, ['CIT-2026-000010', 'CIT-2026-000011']);
    assert.doesNotMatch(body.message, /CIT-|Baja rechazada|D-\d+/);
  });

  it('an AppError can carry the folios too (for a mock of the deactivation)', async () => {
    const { toApiError, AppError } = await import('../errors.js');
    const { body } = toApiError(new AppError('DOCTOR_DEACTIVATION_BLOCKED', undefined, undefined, ['CIT-2026-000012', 'CIT-2026-000012']));
    assert.deepEqual(body.folios, ['CIT-2026-000012']);
  });
});

describe('the staff list of technicians (kind=technician, D-126)', () => {
  it('lists the technicians with their state, inactive ones included, in the same shape as the other staff, and never as a login', async () => {
    const rec = await login('REC-00001');
    const r = await call('GET', '/api/staff/reception/staff?kind=technician', { cookie: rec });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.ok(r.body.length >= 3 && r.body.every((x: { kind: string }) => x.kind === 'technician'));
    assert.ok(r.body.some((x: { active: boolean }) => x.active === false), 'the inactive technician is not listed');
    assert.ok(r.body.some((x: { active: boolean }) => x.active === true));
    assert.ok(r.body.every((x: { identifier: unknown; employeeNumber: string }) => x.identifier === null && /^TEC-\d{5}$/.test(x.employeeNumber)));
    assert.equal((await call('GET', '/api/staff/reception/staff?kind=other', { cookie: rec })).status, 400);
  });
});
