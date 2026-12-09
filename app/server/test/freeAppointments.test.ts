// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Free follow-up and free replacement routes in mock mode (SPEC-006; D-80, D-101, D-102): the session, the role, the network, the patient subject, the state errors and
// the request validation. Mock answers do NOT prove the real behavior: the SQL side is in espanol/DB/pruebas/prueba_reposicion_gratuita.sql. They run without a database. xd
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
const { resetFreeAppointmentsMock } = await import('../freeAppointmentsMock.js');
const { toOffsetIso } = await import('../time.js');
const { listFreeBenefits, bookFreeAppointment } = await import('../freeAppointmentsMock.js');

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
  resetFreeAppointmentsMock();
});

interface Reply {
  status: number;
  body: any;
  cookie: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; origin?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? OUTSIDE };
  if (opts.origin !== null) headers.Origin = opts.origin ?? ORIGIN;
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null };
}

async function login(access: string, from = OUTSIDE): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.ok(r.cookie);
  return r.cookie;
}

const patient = () => login('paciente.demo@correo.demo');
const reception = () => login('REC-00001', INSIDE);

// A bookable start: the first weekday from five days ahead at the given local hour (the mock does not check the doctor's schedule) xd
function startOn(hour: number, daysAhead = 5): string {
  const date = toOffsetIso(new Date(Date.now() + daysAhead * 86_400_000)).slice(0, 10);
  return `${date}T${String(hour).padStart(2, '0')}:00:00-06:00`;
}
// Doctor 2 (Medicina general) works Monday, Wednesday and Friday, 14:00 to 21:00: the first such day at least minDays ahead, so a booking with it never depends on today's weekday xd
function doctor2At(hour: number, minDays = 5): string {
  for (let d = minDays; d < minDays + 7; d++) {
    const date = toOffsetIso(new Date(Date.now() + d * 86_400_000)).slice(0, 10);
    if ([1, 3, 5].includes(new Date(`${date}T12:00:00-06:00`).getUTCDay())) return `${date}T${String(hour).padStart(2, '0')}:00:00-06:00`;
  }
  throw new Error('no Monday, Wednesday or Friday');
}

const ORIGINAL_NO_SHOW = 'CIT-2026-000501'; // patient 1, specialty 1, available
const ORIGINAL_INCOMPLETE = 'CIT-2026-000502'; // patient 1, specialty 1, available
const ORIGINAL_EXPIRED = 'CIT-2026-000503';
const ORIGINAL_REFUND = 'CIT-2026-000504';
const ORIGINAL_MINOR = 'CIT-2026-000505'; // patient 2 (the minor), specialty 2

const book = (folio: string, cookie: string | null, body: unknown, from = OUTSIDE) => call('POST', `/api/appointments/${folio}/free-appointment`, { cookie, body, from });

describe('who may read and book (SPEC-006, SPEC-009/CA-06 over HTTP)', () => {
  it('without a session the list and the booking answer 401 SESSION_INVALID', async () => {
    for (const r of [await call('GET', '/api/patients/1/free-appointments'), await book(ORIGINAL_NO_SHOW, null, { doctorId: 2, startAt: doctor2At(15) })]) {
      assert.equal(r.status, 401);
      assert.equal(r.body.code, 'SESSION_INVALID');
    }
  });

  it('reception, a doctor and the cashier get 403 FORBIDDEN_ROLE on the patient routes', async () => {
    for (const staff of ['REC-00001', 'DOC-MGE-00001', 'CAJ-00001']) {
      const cookie = await login(staff, INSIDE);
      for (const r of [await call('GET', '/api/patients/1/free-appointments', { cookie, from: INSIDE }), await book(ORIGINAL_NO_SHOW, cookie, { doctorId: 2, startAt: doctor2At(15) }, INSIDE)]) {
        assert.equal(r.status, 403, staff);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE', staff);
      }
    }
  });

  it('a patient is 403 FORBIDDEN_ROLE on the reception routes, and reception from outside the hospital network is 403 OUTSIDE_HOSPITAL_NETWORK', async () => {
    const own = await call('GET', '/api/staff/patients/1/free-appointments', { cookie: await patient(), from: INSIDE });
    assert.equal(own.status, 403);
    assert.equal(own.body.code, 'FORBIDDEN_ROLE');
    const rec = await reception();
    for (const r of [await call('GET', '/api/staff/patients/1/free-appointments', { cookie: rec }), await call('POST', `/api/staff/appointments/${ORIGINAL_NO_SHOW}/free-appointment`, { cookie: rec, body: { doctorId: 2, startAt: doctor2At(15) } })]) {
      assert.equal(r.status, 403);
      assert.equal(r.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    }
  });

  it('a patientId that is not one of the session\'s patients is 403 PATIENT_ACCESS_DENIED, on the list and on the booking', async () => {
    const cookie = await patient();
    const a = await call('GET', '/api/patients/3/free-appointments', { cookie });
    assert.equal(a.status, 403);
    assert.equal(a.body.code, 'PATIENT_ACCESS_DENIED');
    const b = await book(ORIGINAL_NO_SHOW, cookie, { patientId: 3, doctorId: 2, startAt: doctor2At(15) });
    assert.equal(b.status, 403);
    assert.equal(b.body.code, 'PATIENT_ACCESS_DENIED');
  });

  it('the folio of another patient answers 404 APPOINTMENT_NOT_FOUND, the same as an unknown one', async () => {
    const cookie = await login('otro.demo@correo.demo');
    const r = await book(ORIGINAL_NO_SHOW, cookie, { doctorId: 2, startAt: doctor2At(15) });
    assert.equal(r.status, 404);
    assert.equal(r.body.code, 'APPOINTMENT_NOT_FOUND');
  });

  it('the state-changing routes need the app origin: 403 ORIGIN_REJECTED without it', async () => {
    const cookie = await patient();
    const r = await call('POST', `/api/appointments/${ORIGINAL_NO_SHOW}/free-appointment`, { cookie, origin: null, body: { doctorId: 2, startAt: doctor2At(15) } });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'ORIGIN_REJECTED');
  });
});

describe('reception reads the benefits of a patient that does not exist (block 5, A4)', () => {
  it('patient 999 is 404 PATIENT_RECORD_NOT_FOUND, not an empty list; an existing patient is 200', async () => {
    const rec = await reception();
    const missing = await call('GET', '/api/staff/patients/999/free-appointments', { cookie: rec, from: INSIDE });
    assert.equal(missing.status, 404, JSON.stringify(missing.body));
    assert.equal(missing.body.code, 'PATIENT_RECORD_NOT_FOUND');
    const known = await call('GET', '/api/staff/patients/1/free-appointments', { cookie: rec, from: INSIDE });
    assert.equal(known.status, 200);
    assert.ok(known.body.length >= 1);
  });
});

describe('the benefit list (D-80, D-102)', () => {
  it('the patient reads the benefits of the own record with their states and 48-hour deadline', async () => {
    const r = await call('GET', '/api/patients/1/free-appointments', { cookie: await patient() });
    assert.equal(r.status, 200);
    const byFolio = Object.fromEntries(r.body.map((b: any) => [b.folio, b]));
    assert.equal(byFolio[ORIGINAL_NO_SHOW].state, 'available');
    assert.equal(byFolio[ORIGINAL_NO_SHOW].reason, 'no_show');
    assert.equal(byFolio[ORIGINAL_NO_SHOW].originalDoctorId, 1);
    assert.equal(byFolio[ORIGINAL_INCOMPLETE].reason, 'incomplete_consultation');
    assert.equal(byFolio[ORIGINAL_EXPIRED].state, 'expired');
    assert.equal(byFolio[ORIGINAL_REFUND].state, 'refund_chosen');
    const b = byFolio[ORIGINAL_NO_SHOW];
    assert.equal(new Date(b.deadline).getTime() - new Date(b.openedAt).getTime(), 48 * 3_600_000);
    assert.equal(b.freeFolio, null);
    assert.equal(b.canBook, true); // own record, available xd
    assert.equal(byFolio[ORIGINAL_EXPIRED].canBook, false);
    assert.equal(byFolio[ORIGINAL_REFUND].canBook, false);
  });

  it('the guardian reads the benefits of the linked minor with patientId 2', async () => {
    const r = await call('GET', '/api/patients/2/free-appointments', { cookie: await patient() });
    assert.equal(r.status, 200);
    assert.deepEqual(r.body.map((b: any) => b.folio), [ORIGINAL_MINOR]);
  });

  it('reception reads the benefits of any patient from the hospital network, and a bad id is 400 VALIDATION_ERROR', async () => {
    const cookie = await reception();
    const r = await call('GET', '/api/staff/patients/2/free-appointments', { cookie, from: INSIDE });
    assert.equal(r.status, 200);
    assert.deepEqual(r.body.map((b: any) => b.folio), [ORIGINAL_MINOR]);
    const bad = await call('GET', '/api/staff/patients/abc/free-appointments', { cookie, from: INSIDE });
    assert.equal(bad.status, 400);
    assert.equal(bad.body.code, 'VALIDATION_ERROR');
  });
});

describe('booking the free appointment (D-80, D-101)', () => {
  it('the patient books it: 201, status "Pagada pendiente por atender", price 0, the original and the reason; the benefit becomes used', async () => {
    const cookie = await patient();
    const r = await book(ORIGINAL_NO_SHOW, cookie, { doctorId: 2, startAt: doctor2At(15) });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.status, 'Pagada pendiente por atender');
    assert.equal(r.body.price, 0);
    assert.equal(r.body.originalFolio, ORIGINAL_NO_SHOW);
    assert.equal(r.body.reason, 'no_show');
    assert.equal(r.body.paymentReference, undefined); // no línea de captura xd
    const list = await call('GET', '/api/patients/1/free-appointments', { cookie });
    const item = list.body.find((b: any) => b.folio === ORIGINAL_NO_SHOW);
    assert.equal(item.state, 'used');
    assert.equal(item.freeFolio, r.body.folio);
  });

  it('only one per original appointment: the second try is 409 FREE_APPOINTMENT_ALREADY_USED', async () => {
    const cookie = await patient();
    assert.equal((await book(ORIGINAL_INCOMPLETE, cookie, { doctorId: 2, startAt: doctor2At(15) })).status, 201);
    const again = await book(ORIGINAL_INCOMPLETE, cookie, { doctorId: 2, startAt: doctor2At(17, 6) });
    assert.equal(again.status, 409);
    assert.equal(again.body.code, 'FREE_APPOINTMENT_ALREADY_USED');
  });

  it('the doctor may be another one of the same specialty, but not one of another specialty', async () => {
    const cookie = await patient();
    const other = await book(ORIGINAL_NO_SHOW, cookie, { doctorId: 2, startAt: doctor2At(15) });
    assert.equal(other.status, 201, JSON.stringify(other.body));
    const wrong = await book(ORIGINAL_INCOMPLETE, cookie, { doctorId: 3, startAt: startOn(10) });
    assert.equal(wrong.status, 422);
    assert.equal(wrong.body.code, 'FREE_APPOINTMENT_SPECIALTY_MISMATCH');
  });

  it('past the 48 hours is 422 FREE_APPOINTMENT_WINDOW_EXPIRED and a chosen refund is 409 FREE_APPOINTMENT_REFUND_CHOSEN', async () => {
    const cookie = await patient();
    const expired = await book(ORIGINAL_EXPIRED, cookie, { doctorId: 2, startAt: doctor2At(15) });
    assert.equal(expired.status, 422);
    assert.equal(expired.body.code, 'FREE_APPOINTMENT_WINDOW_EXPIRED');
    const refund = await book(ORIGINAL_REFUND, cookie, { doctorId: 2, startAt: doctor2At(15) });
    assert.equal(refund.status, 409);
    assert.equal(refund.body.code, 'FREE_APPOINTMENT_REFUND_CHOSEN');
  });

  it('a start outside the doctor\'s working days or shift is 422 OUTSIDE_DOCTOR_SCHEDULE (51002 of 029)', async () => {
    const r = await book(ORIGINAL_NO_SHOW, await patient(), { doctorId: 2, startAt: doctor2At(9) }); // doctor 2 works 14:00 to 21:00 xd
    assert.equal(r.status, 422, JSON.stringify(r.body));
    assert.equal(r.body.code, 'OUTSIDE_DOCTOR_SCHEDULE');
  });

  it('the normal date rules apply: less than 48 hours ahead is 422 TOO_SOON_48H and beyond three months is 422 TOO_FAR_3_MONTHS', async () => {
    const cookie = await patient();
    const soon = await book(ORIGINAL_NO_SHOW, cookie, { doctorId: 2, startAt: startOn(10, 1) });
    assert.equal(soon.status, 422);
    assert.equal(soon.body.code, 'TOO_SOON_48H');
    const far = await book(ORIGINAL_NO_SHOW, cookie, { doctorId: 2, startAt: startOn(10, 120) });
    assert.equal(far.status, 422);
    assert.equal(far.body.code, 'TOO_FAR_3_MONTHS');
  });

  it('the guardian books the free appointment of the linked minor', async () => {
    const r = await book(ORIGINAL_MINOR, await patient(), { patientId: 2, doctorId: 3, startAt: doctor2At(10) });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.originalFolio, ORIGINAL_MINOR);
  });

  it('reception books on behalf of the patient from the hospital network: 201 with the same answer', async () => {
    const cookie = await reception();
    const r = await call('POST', `/api/staff/appointments/${ORIGINAL_NO_SHOW}/free-appointment`, { cookie, from: INSIDE, body: { doctorId: 2, startAt: doctor2At(15) } });
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.price, 0);
    assert.equal(r.body.originalFolio, ORIGINAL_NO_SHOW);
    const unknown = await call('POST', '/api/staff/appointments/CIT-2026-999999/free-appointment', { cookie, from: INSIDE, body: { doctorId: 2, startAt: doctor2At(15) } });
    assert.equal(unknown.status, 404);
    assert.equal(unknown.body.code, 'APPOINTMENT_NOT_FOUND');
  });

  it('the cashier gets 403 FORBIDDEN_ROLE on the reception route', async () => {
    const r = await call('POST', `/api/staff/appointments/${ORIGINAL_NO_SHOW}/free-appointment`, { cookie: await login('CAJ-00001', INSIDE), from: INSIDE, body: { doctorId: 2, startAt: doctor2At(15) } });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'FORBIDDEN_ROLE');
  });
});

describe('the request (validation before the data)', () => {
  it('a malformed folio, body, doctor or startAt is 400 VALIDATION_ERROR', async () => {
    const cookie = await patient();
    const good = { doctorId: 2, startAt: doctor2At(15) };
    const cases: Array<[string, unknown]> = [
      ['CIT-2026-12', good],
      [ORIGINAL_NO_SHOW, undefined],
      [ORIGINAL_NO_SHOW, 'text'],
      [ORIGINAL_NO_SHOW, { startAt: good.startAt }],
      [ORIGINAL_NO_SHOW, { doctorId: '1', startAt: good.startAt }],
      [ORIGINAL_NO_SHOW, { doctorId: 0, startAt: good.startAt }],
      [ORIGINAL_NO_SHOW, { doctorId: 1, startAt: '2026-12-09T13:00:00Z' }],
      [ORIGINAL_NO_SHOW, { doctorId: 1, startAt: '2026-02-30T13:00:00-06:00' }],
      [ORIGINAL_NO_SHOW, { doctorId: 1, startAt: good.startAt, patientId: 'x' }],
    ];
    for (const [folio, body] of cases) {
      const r = await book(folio, cookie, body);
      assert.equal(r.status, 400, `${folio} ${JSON.stringify(body)}`);
      assert.equal(r.body.code, 'VALIDATION_ERROR');
    }
  });
});

describe('the guardian of an adult ward only reads (D-67; same rule as the database)', () => {
  // The mock identities have no adult ward, so the actor is built by hand: a linked guardian of patient 1, who is an adult xd
  const guardianOfAdult = {
    accountId: 99, role: 'patient' as const, identifier: null, displayName: 'Tutor de un adulto', patientId: null, employeeId: null, doctorId: null, mustChangePassword: false,
    patients: [{ patientId: 1, name: 'Paciente Demo Adulto', birthDate: '1990-05-15', isOwn: false, isMinor: false }],
  };

  it('the list shows the benefit with canBook false and the booking answers APPOINTMENT_NOT_FOUND, like 51019', () => {
    const item = listFreeBenefits(1, guardianOfAdult).find((b) => b.folio === ORIGINAL_NO_SHOW);
    assert.equal(item?.state, 'available');
    assert.equal(item?.canBook, false);
    assert.throws(() => bookFreeAppointment(ORIGINAL_NO_SHOW, { doctorId: 2, startAt: doctor2At(15) }, guardianOfAdult), (e: any) => e.code === 'APPOINTMENT_NOT_FOUND');
  });

  it('reception (no actor) always may book an available benefit', () => {
    assert.equal(listFreeBenefits(1, null).find((b) => b.folio === ORIGINAL_NO_SHOW)?.canBook, true);
  });
});

describe('the incomplete-consultation refund (D-79; 041)', () => {
  const refund = (folio: string, cookie: string | null, origin?: string | null) => call('POST', `/api/appointments/${folio}/incomplete-refund`, { cookie, origin });

  it('the patient chooses it: 200 with the case closed; a repeat is replayed true; staff is 403; no Origin is rejected', async () => {
    const cookie = await patient();
    const r = await refund(ORIGINAL_INCOMPLETE, cookie);
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.caseState, 'closed');
    assert.equal(r.body.choice, 'refund');
    assert.equal(r.body.replayed, false);
    assert.equal((await refund(ORIGINAL_INCOMPLETE, cookie)).body.replayed, true);
    assert.equal((await refund(ORIGINAL_INCOMPLETE, await reception())).status, 403);
    assert.equal((await refund(ORIGINAL_INCOMPLETE, cookie, null)).status, 403);
  });

  it('another patient\'s or an unknown folio is 404 APPOINTMENT_NOT_FOUND and a malformed one is 400', async () => {
    const cookie = await patient();
    const unknown = await refund('CIT-2026-999999', cookie);
    assert.equal(unknown.status, 404);
    assert.equal(unknown.body.code, 'APPOINTMENT_NOT_FOUND');
    // Another patient's real folio (CIT-2026-000507, patient 3) answers exactly as the unknown one: same status, code and message, so its existence is not revealed
    const other = await refund('CIT-2026-000507', cookie);
    assert.equal(other.status, unknown.status);
    assert.deepEqual(other.body, unknown.body);
    assert.equal((await refund('bad', cookie)).status, 400);
  });

  it('after the follow-up was chosen (booked) the refund is 409 INCOMPLETE_CASE_NOT_AWAITING', async () => {
    const cookie = await patient();
    assert.equal((await book(ORIGINAL_INCOMPLETE, cookie, { doctorId: 2, startAt: doctor2At(15) })).status, 201);
    const r = await refund(ORIGINAL_INCOMPLETE, cookie);
    assert.equal(r.status, 409);
    assert.equal(r.body.code, 'INCOMPLETE_CASE_NOT_AWAITING');
  });
});

describe('GET /api/me (041)', () => {
  it('a patient reads the own account; staff is 403 and no session is 401', async () => {
    const r = await call('GET', '/api/me', { cookie: await patient() });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.ok(r.body.loginEmail);
    assert.ok(r.body.curp);
    assert.equal((await call('GET', '/api/me', { cookie: await reception() })).status, 403);
    assert.equal((await call('GET', '/api/me')).status, 401);
  });
});
