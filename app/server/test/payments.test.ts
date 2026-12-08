// Owner: server/DB team (project owner), proposed pending the team's agreement (PD-8 of the M3 design). Changes through a reviewed PR. xd
// Online payment routes in mock mode (SPEC-012, M3): the session, the role and the patient subject (CA-06 over HTTP), the idempotency key, the outcomes
// of the simulated payment and the error mapping. Mock answers do NOT prove the real behavior: the SQL side is in espanol/DB/pruebas/prueba_pagos_en_linea.sql
// and prueba_concurrencia_pagos.sh, and the contrast with the database is recorded in SPEC-012. They run without a database and without a fixed port. xd
import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import { after, before, beforeEach, describe, it } from 'node:test';

// Configuration before any server module is loaded (config.ts reads the environment once); the client is always 127.0.0.1, a trusted proxy xd
process.env.USE_MOCKS = 'true';
process.env.HOSPITAL_NETWORK_CIDRS = '10.0.0.0/8';
process.env.TRUSTED_PROXIES = '127.0.0.1/32, ::1/128';
process.env.APP_ORIGIN = 'http://localhost:3000';
process.env.SESSION_IDLE_MINUTES_STAFF = '';
process.env.SESSION_IDLE_MINUTES_PATIENT = '';
process.env.SESSION_MAX_MINUTES = '';

const { createApp } = await import('../app.js');
const { resetMockIdentity, MOCK_PASSWORD } = await import('../identityMock.js');
const { toApiError } = await import('../errors.js');
const { toOffsetIso } = await import('../time.js');
const mocks = await import('../mocks.js');

const INSIDE = '10.1.1.5';
const OUTSIDE = '203.0.113.9';
const ORIGIN = 'http://localhost:3000';
const KEY_1 = '6f1c2a54-0b7e-4d0e-9a53-3b9f4f0c1a01';
const KEY_2 = '6f1c2a54-0b7e-4d0e-9a53-3b9f4f0c1a02';
const KEY_3 = '6f1c2a54-0b7e-4d0e-9a53-3b9f4f0c1a03';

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

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; origin?: string | null; key?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? OUTSIDE };
  if (opts.origin !== null) headers.Origin = opts.origin ?? ORIGIN;
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.key) headers['Idempotency-Key'] = opts.key;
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

// A bookable start for a doctor who works Monday to Friday: the first weekday from five days ahead, at the given local hour xd
function startOn(hour: number): string {
  for (let d = 5; d < 15; d++) {
    const date = toOffsetIso(new Date(Date.now() + d * 86_400_000)).slice(0, 10);
    const weekday = new Date(`${date}T12:00:00-06:00`).getUTCDay();
    if (weekday >= 1 && weekday <= 5) return `${date}T${String(hour).padStart(2, '0')}:00:00-06:00`;
  }
  throw new Error('no weekday found');
}

// Books through the API (the mock keeps the booking in memory for this process) and returns the folio xd
async function book(cookie: string, body: { patientId?: number; doctorId: number; specialtyId: number; hour: number }): Promise<string> {
  const r = await call('POST', '/api/appointments', { cookie, body: { patientId: body.patientId, doctorId: body.doctorId, specialtyId: body.specialtyId, startAt: startOn(body.hour) } });
  assert.equal(r.status, 201, JSON.stringify(r.body));
  return r.body.folio;
}

const pay = (folio: string, cookie: string | null, key: string | null = KEY_1, body?: unknown) =>
  call('POST', `/api/appointments/${folio}/payment`, { cookie, key, body });

describe('who may pay (SPEC-012/CA-06 over HTTP)', () => {
  it('without a session the payment and the detail answer 401 SESSION_INVALID', async () => {
    for (const r of [await pay('CIT-2026-000123', null), await call('GET', '/api/appointments/CIT-2026-000123')]) {
      assert.equal(r.status, 401);
      assert.equal(r.body.code, 'SESSION_INVALID');
    }
  });

  it('reception, a doctor and the cashier (from the hospital network) get 403 FORBIDDEN_ROLE on both routes', async () => {
    for (const staff of ['REC-00001', 'DOC-MGE-00001', 'CAJ-00001']) {
      const cookie = await login(staff, INSIDE);
      for (const r of [await call('POST', '/api/appointments/CIT-2026-000110/payment', { cookie, key: KEY_1, from: INSIDE, body: { patientId: 1 } }), await call('GET', '/api/appointments/CIT-2026-000110', { cookie, from: INSIDE })]) {
        assert.equal(r.status, 403, staff);
        assert.equal(r.body.code, 'FORBIDDEN_ROLE', staff);
      }
    }
  });

  it('a patientId that is not one of the session\'s patients is 403 PATIENT_ACCESS_DENIED, in the body and in the query', async () => {
    const cookie = await patient();
    const a = await pay('CIT-2026-000110', cookie, KEY_1, { patientId: 3 });
    assert.equal(a.status, 403);
    assert.equal(a.body.code, 'PATIENT_ACCESS_DENIED');
    const b = await call('GET', '/api/appointments/CIT-2026-000110?patientId=3', { cookie });
    assert.equal(b.status, 403);
    assert.equal(b.body.code, 'PATIENT_ACCESS_DENIED');
  });

  it('the state-changing route needs the app origin: 403 ORIGIN_REJECTED without it', async () => {
    const cookie = await patient();
    const r = await call('POST', '/api/appointments/CIT-2026-000110/payment', { cookie, key: KEY_1, origin: null });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'ORIGIN_REJECTED');
  });

  it('the guardian of a linked minor pays for the minor with patientId 2', async () => {
    const cookie = await patient();
    const folio = await book(cookie, { patientId: 2, doctorId: 3, specialtyId: 2, hour: 10 });
    const r = await pay(folio, cookie, KEY_1, { patientId: 2 });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.outcome, 'matched');
    assert.equal(r.body.paymentState, 'paid');
    assert.equal(r.body.amount, 600);
  });

  it('there is no route for the receipt PDF yet (PD-7): the path answers the JSON 404, never 501', async () => {
    const cookie = await patient();
    const r = await call('GET', '/api/appointments/CIT-2026-000110/receipt', { cookie });
    assert.equal(r.status, 404);
    assert.equal(r.body.code, 'NOT_FOUND');
  });
});

describe('the request (validation before the data)', () => {
  it('the Idempotency-Key is required and must be a UUID: missing, malformed, empty and repeated are 400 VALIDATION_ERROR', async () => {
    const cookie = await patient();
    for (const key of [null, 'abc', '12345678-1234-1234-1234-123456789012', `${KEY_1}, ${KEY_2}`, '6f1c2a54-0b7e-4d0e-9a53-3b9f4f0c1a0g']) {
      const r = await pay('CIT-2026-000110', cookie, key);
      assert.equal(r.status, 400, String(key));
      assert.equal(r.body.code, 'VALIDATION_ERROR', String(key));
    }
  });

  it('a malformed folio or body is 400 VALIDATION_ERROR', async () => {
    const cookie = await patient();
    for (const folio of ['CIT-26-1', 'cit-2026-000110', 'CIT-2026-0001100']) assert.equal((await pay(folio, cookie)).status, 400, folio);
    for (const body of [{ patientId: 'x' }, { patientId: 0 }, { patientId: 1.5 }, [1]]) assert.equal((await pay('CIT-2026-000110', cookie, KEY_1, body)).status, 400, JSON.stringify(body));
  });

  it('an unknown folio, and the folio of another patient, give the same 404 APPOINTMENT_NOT_FOUND', async () => {
    const cookie = await patient();
    // CIT-2026-000105 belongs to the minor (patient 2): asking for it as patient 1 looks like an unknown folio xd
    for (const folio of ['CIT-2026-999999', 'CIT-2026-000105']) {
      const r = await pay(folio, cookie);
      assert.equal(r.status, 404, folio);
      assert.equal(r.body.code, 'APPOINTMENT_NOT_FOUND', folio);
      const d = await call('GET', `/api/appointments/${folio}`, { cookie });
      assert.equal(d.status, 404, folio);
      assert.equal(d.body.code, 'APPOINTMENT_NOT_FOUND', folio);
    }
  });
});

describe('the simulated payment (D-38, D-24, D-50)', () => {
  it('approved before the deadline, the same key returns the stored result, another key is a duplicate, and the detail shows paid with its receipt', async () => {
    const cookie = await patient();
    const folio = await book(cookie, { doctorId: 1, specialtyId: 1, hour: 10 });
    const before = await call('GET', `/api/appointments/${folio}`, { cookie });
    assert.equal(before.status, 200);
    assert.equal(before.body.paymentState, 'issued');
    assert.match(before.body.paymentReference, /^\d{20}$/);
    assert.ok(before.body.paymentDeadline);
    assert.equal(before.body.receiptAvailable, false);

    const first = await pay(folio, cookie, KEY_1);
    assert.equal(first.status, 200, JSON.stringify(first.body));
    assert.equal(first.body.outcome, 'matched');
    assert.equal(first.body.paymentState, 'paid');
    assert.equal(first.body.appointmentStatus, 'Pagada pendiente por atender');
    assert.equal(first.body.replayed, false);
    assert.equal(first.body.refundAmount, null);
    assert.ok(first.body.transactionId);
    assert.ok(first.body.paidAt);

    const again = await pay(folio, cookie, KEY_1);
    assert.equal(again.status, 200);
    assert.equal(again.body.replayed, true);
    assert.equal(again.body.transactionId, first.body.transactionId);
    assert.equal(again.body.outcome, 'matched');

    const other = await pay(folio, cookie, KEY_2);
    assert.equal(other.status, 200);
    assert.equal(other.body.outcome, 'duplicate');
    assert.equal(other.body.replayed, false);
    assert.equal(other.body.refundAmount, null);

    const after = await call('GET', `/api/appointments/${folio}`, { cookie });
    assert.equal(after.body.paymentState, 'paid');
    assert.equal(after.body.paymentReference, null);
    assert.equal(after.body.paymentDeadline, null);
    assert.equal(after.body.receiptAvailable, true);
    assert.equal(after.body.currency, 'MXN');
    assert.equal(after.body.isFree, false);
  });

  it('a payment after the deadline is late: the appointment is not reactivated and the full amount is refunded (D-24)', async () => {
    const cookie = await patient();
    const folio = await book(cookie, { doctorId: 4, specialtyId: 3, hour: 15 });
    // The mock keeps the objects it lists: move the deadline into the past, as if the 8 hours had gone by xd
    const held = mocks.listPatientAppointments(1).find((a) => a.folio === folio)!;
    held.paymentDeadline = toOffsetIso(new Date(Date.now() - 60_000));

    const detail = await call('GET', `/api/appointments/${folio}`, { cookie });
    assert.equal(detail.body.paymentState, 'expired');
    assert.equal(detail.body.appointmentStatus, 'Cancelada por falta de pago');
    assert.equal(detail.body.paymentReference, null);
    assert.equal(detail.body.receiptAvailable, false);

    const late = await pay(folio, cookie, KEY_1);
    assert.equal(late.status, 200, JSON.stringify(late.body));
    assert.equal(late.body.outcome, 'late');
    assert.equal(late.body.appointmentStatus, 'Cancelada por falta de pago');
    assert.equal(late.body.paymentState, 'expired');
    assert.equal(late.body.refundAmount, 750);
    assert.equal(late.body.refundState, 'processing');

    const second = await pay(folio, cookie, KEY_2);
    assert.equal(second.body.outcome, 'duplicate');
    assert.equal(second.body.refundAmount, null);

    const refunds = await call('GET', '/api/patients/1/refunds', { cookie });
    const mine = refunds.body.filter((r: any) => r.folio === folio);
    assert.equal(mine.length, 1);
    assert.equal(mine[0].origin, 'unapplied_payment');
    assert.equal(mine[0].percent, 100);
    assert.equal(mine[0].amount, 750);
  });

  it('paying an appointment that was already paid before is a duplicate and charges nothing', async () => {
    const cookie = await patient();
    const r = await pay('CIT-2026-000110', cookie, KEY_3);
    assert.equal(r.status, 200);
    assert.equal(r.body.outcome, 'duplicate');
    assert.equal(r.body.paymentState, 'paid');
  });
});

describe('payment state is kept apart from the appointment status (regressions of the Codex review of PR #10)', () => {
  const cancel = (folio: string, cookie: string) => call('POST', `/api/appointments/${folio}/cancel`, { cookie, body: {} });
  const refundsOf = async (folio: string, cookie: string) => (await call('GET', '/api/patients/1/refunds', { cookie })).body.filter((r: any) => r.folio === folio);
  const expire = (folio: string) => {
    const held = mocks.listPatientAppointments(1).find((a) => a.folio === folio)!;
    held.paymentDeadline = toOffsetIso(new Date(Date.now() - 60_000));
  };

  it('a seeded paid appointment, canceled and paid again with a new key, is a duplicate and creates no second refund', async () => {
    const cookie = await patient();
    const c = await cancel('CIT-2026-000111', cookie);
    assert.equal(c.status, 200, JSON.stringify(c.body));
    const r = await pay('CIT-2026-000111', cookie, KEY_3);
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.outcome, 'duplicate');
    assert.equal(r.body.paymentState, 'paid');
    assert.equal(r.body.refundAmount, null);
    const refunds = await refundsOf('CIT-2026-000111', cookie);
    assert.equal(refunds.length, 1);
    assert.equal(refunds[0].origin, 'patient_cancellation');
  });

  it('the seeded appointment paid and canceled before startup (CIT-2026-000098) answers duplicate and creates no refund', async () => {
    const cookie = await patient();
    const before = (await refundsOf('CIT-2026-000098', cookie)).length;
    const r = await pay('CIT-2026-000098', cookie, KEY_3);
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.outcome, 'duplicate');
    assert.equal(r.body.paymentState, 'paid');
    assert.equal(r.body.refundAmount, null);
    assert.equal((await refundsOf('CIT-2026-000098', cookie)).length, before);
  });

  it('an appointment booked, paid, canceled and paid again is a duplicate and creates no unapplied-payment refund', async () => {
    const cookie = await patient();
    const folio = await book(cookie, { doctorId: 4, specialtyId: 3, hour: 16 });
    assert.equal((await pay(folio, cookie, KEY_1)).body.outcome, 'matched');
    assert.equal((await cancel(folio, cookie)).status, 200);
    const r = await pay(folio, cookie, KEY_2);
    assert.equal(r.body.outcome, 'duplicate');
    assert.equal(r.body.paymentState, 'paid');
    assert.ok((await refundsOf(folio, cookie)).every((x: any) => x.origin === 'patient_cancellation'));
  });

  it('an appointment that was never paid, canceled and then paid, is a late payment refunded in full (D-24)', async () => {
    const cookie = await patient();
    const folio = await book(cookie, { doctorId: 4, specialtyId: 3, hour: 17 });
    assert.equal((await cancel(folio, cookie)).status, 200);
    const r = await pay(folio, cookie, KEY_1);
    assert.equal(r.body.outcome, 'late');
    assert.equal(r.body.refundAmount, 750);
    assert.equal((await pay(folio, cookie, KEY_2)).body.outcome, 'duplicate');
    assert.equal((await refundsOf(folio, cookie)).length, 1);
  });

  it('a booking that expired and was paid late frees the slot and the pending mark: the patient books the same doctor and time again (RN-06, CA-07)', async () => {
    const cookie = await patient();
    const folio = await book(cookie, { doctorId: 4, specialtyId: 3, hour: 18 });
    expire(folio);
    assert.equal((await pay(folio, cookie, KEY_1)).body.outcome, 'late');
    const again = await book(cookie, { doctorId: 4, specialtyId: 3, hour: 18 });
    assert.notEqual(again, folio);
    assert.equal((await cancel(again, cookie)).status, 200);
  });
});

describe('error mapping (SPEC-012)', () => {
  it('the PROVISIONAL numbers 51110 to 51112 and the reused ones map to their codes and statuses', () => {
    const expected: Array<[number, string, number]> = [
      [51110, 'PAYMENT_KEY_REUSED', 422],
      [51111, 'PAYMENT_NOT_APPLICABLE', 409],
      [51112, 'RECEIPT_NOT_AVAILABLE', 409],
      [51019, 'APPOINTMENT_NOT_FOUND', 404],
      [51082, 'PATIENT_ACCESS_DENIED', 403],
      [51079, 'ACCOUNT_ACTION_NOT_ALLOWED', 403],
      [51009, 'VALIDATION_ERROR', 400],
      [51010, 'AGENDA_BUSY', 503],
    ];
    for (const [number, code, status] of expected) {
      const e = toApiError({ number });
      assert.equal(e.body.code, code, String(number));
      assert.equal(e.status, status, String(number));
    }
  });

  it('a unique-key clash (2627) and the programming number 50002 stay 500 INTERNAL_ERROR and never leak SQL text', () => {
    for (const number of [2627, 50002, 50012]) {
      const e = toApiError({ number, message: 'Violation of UNIQUE KEY constraint uq_pago_en_linea_transaccion' });
      assert.equal(e.status, 500, String(number));
      assert.equal(e.body.code, 'INTERNAL_ERROR', String(number));
      assert.ok(!e.body.message.includes('UNIQUE'));
    }
  });
});

describe('«Simular pago rechazado» (D-138)', () => {
  it('declined records nothing (the appointment stays unpaid with its deadline), other values are 400, a foreign folio is refused, and paying still works', async () => {
    const cookie = await patient();
    // Doctor 2 (Monday, Wednesday and Friday afternoons): no other test of this file books it, so the one-pending-per-doctor rule does not interfere xd
    let startAt = '';
    for (let d = 5; d < 15 && !startAt; d++) {
      const date = toOffsetIso(new Date(Date.now() + d * 86_400_000)).slice(0, 10);
      if ([1, 3, 5].includes(new Date(`${date}T12:00:00-06:00`).getUTCDay())) startAt = `${date}T16:00:00-06:00`;
    }
    const booked = await call('POST', '/api/appointments', { cookie, body: { doctorId: 2, specialtyId: 1, startAt } });
    assert.equal(booked.status, 201, JSON.stringify(booked.body));
    const folio: string = booked.body.folio;
    const before = await call('GET', `/api/appointments/${folio}`, { cookie });
    const r = await pay(folio, cookie, KEY_1, { simulate: 'declined' });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.outcome, 'declined');
    assert.equal(r.body.paymentState, 'issued');
    assert.equal(r.body.transactionId, null);
    assert.equal(r.body.paidAt, null);
    const after = await call('GET', `/api/appointments/${folio}`, { cookie });
    assert.deepEqual(after.body, before.body);
    assert.equal((await pay(folio, cookie, KEY_2, { simulate: 'approved' })).status, 400);
    const other = await pay(folio, await login('otro.demo@correo.demo'), KEY_3, { simulate: 'declined' });
    assert.notEqual(other.status, 200);
    // The key of the declined attempt was never stored: it pays with it now xd
    const ok = await pay(folio, cookie, KEY_1);
    assert.equal(ok.body.outcome, 'matched', JSON.stringify(ok.body));
    assert.equal(ok.body.replayed, false);
  });
});
