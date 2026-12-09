// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Day lists of M4-C (reception registry, doctor consultations) and the appointment receipt PDF, in mock mode: sessions, roles, hospital network and the
// PDF itself. Mock answers do NOT prove the SQL: that is espanol/DB/pruebas/prueba_listas_llegadas.sql and prueba_pagos_en_linea.sql. xd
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
const { toOffsetIso } = await import('../time.js');
const mocks = await import('../mocks.js');
const servicesMock = await import('../servicesMock.js');
const { carryOverSince } = await import('../routes/lists.js');
const { renderPdf, pdfHeader, pdfFieldTable } = await import('../pdf.js');

const INSIDE = '10.1.1.5';
const OUTSIDE = '203.0.113.9';
const ORIGIN = 'http://localhost:3000';
const KEY = '6f1c2a54-0b7e-4d0e-9a53-3b9f4f0c1b01';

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
  raw: Buffer;
  type: string | null;
  cookie: string | null;
}

async function call(method: string, path: string, opts: { body?: unknown; cookie?: string | null; from?: string; key?: string | null } = {}): Promise<Reply> {
  const headers: Record<string, string> = { 'X-Forwarded-For': opts.from ?? OUTSIDE, Origin: ORIGIN };
  if (opts.cookie) headers.Cookie = opts.cookie;
  if (opts.key) headers['Idempotency-Key'] = opts.key;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  const res = await fetch(base + path, { method, headers, body: opts.body === undefined ? undefined : JSON.stringify(opts.body) });
  const raw = Buffer.from(await res.arrayBuffer());
  const type = res.headers.get('content-type');
  const body = type?.includes('json') && raw.length ? JSON.parse(raw.toString('utf8')) : null;
  return { status: res.status, body, raw, type, cookie: res.headers.get('set-cookie')?.split(';')[0] ?? null };
}

async function login(access: string, from = OUTSIDE): Promise<string> {
  const r = await call('POST', '/api/auth/login', { body: { access, password: MOCK_PASSWORD }, from });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.ok(r.cookie);
  return r.cookie;
}

// The text of an uncompressed pdfkit file: every hex string of the content streams decoded as Latin-1 and joined xd
function pdfText(buf: Buffer): string {
  return [...buf.toString('latin1').matchAll(/<([0-9a-f]+)>/gi)].map((m) => Buffer.from(m[1]!, 'hex').toString('latin1')).join('');
}

function startOn(hour: number): string {
  for (let d = 5; d < 15; d++) {
    const date = toOffsetIso(new Date(Date.now() + d * 86_400_000)).slice(0, 10);
    const weekday = new Date(`${date}T12:00:00-06:00`).getUTCDay();
    if (weekday >= 1 && weekday <= 5) return `${date}T${String(hour).padStart(2, '0')}:00:00-06:00`;
  }
  throw new Error('no weekday found');
}

async function bookFor(cookie: string, hour: number, patientId?: number): Promise<string> {
  const r = await call('POST', '/api/appointments', { cookie, body: patientId === 2 ? { patientId, doctorId: 3, specialtyId: 2, startAt: startOn(hour) } : { doctorId: 1, specialtyId: 1, startAt: startOn(hour) } });
  assert.equal(r.status, 201, JSON.stringify(r.body));
  return r.body.folio;
}

const today = () => mocks.listArrivals()[0]!.startAt.slice(0, 10);

describe('reception arrival registry (REC-41)', () => {
  it('needs the session, the hospital network and the receptionist role', async () => {
    const date = today();
    assert.equal((await call('GET', `/api/staff/arrival-registry?date=${date}`, { from: INSIDE })).status, 401);
    const reception = await login('REC-00001', INSIDE);
    const outside = await call('GET', `/api/staff/arrival-registry?date=${date}`, { cookie: reception, from: OUTSIDE });
    assert.equal(outside.status, 403);
    assert.equal(outside.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    const doctor = await login('DOC-MGE-00001', INSIDE);
    const wrong = await call('GET', `/api/staff/arrival-registry?date=${date}`, { cookie: doctor, from: INSIDE });
    assert.equal(wrong.status, 403);
    assert.equal(wrong.body.code, 'FORBIDDEN_ROLE');
  });

  it('lists the day with arrival and window state and no clinical field', async () => {
    const reception = await login('REC-00001', INSIDE);
    const r = await call('GET', `/api/staff/arrival-registry?date=${today()}`, { cookie: reception, from: INSIDE });
    assert.equal(r.status, 200);
    assert.ok(r.body.length >= 1);
    for (const row of r.body) {
      assert.equal(row.kind, 'consultation');
      assert.ok(['arrived', 'before', 'open', 'closed', 'not_applicable'].includes(row.windowState));
      for (const clinical of ['diagnosis', 'findings', 'prescription', 'treatment']) assert.equal(clinical in row, false);
    }
  });

  it('rejects a malformed date with 400 VALIDATION_ERROR', async () => {
    const reception = await login('REC-00001', INSIDE);
    const r = await call('GET', '/api/staff/arrival-registry?date=2026-13-40', { cookie: reception, from: INSIDE });
    assert.equal(r.status, 400);
    assert.equal(r.body.code, 'VALIDATION_ERROR');
  });
});

describe('the arrival registry by range, kind, status and text (D-130, block 5)', () => {
  const plusDays = (iso: string, n: number) => new Date(Date.parse(`${iso}T00:00:00Z`) + n * 86_400_000).toISOString().slice(0, 10);
  const REG = '/api/staff/arrival-registry';

  it('a range returns the rows of every day in it and keeps the single date working; ?date with ?from, one end alone, from after to and an invalid text are refused', async () => {
    const reception = await login('REC-00001', INSIDE);
    const d = today();
    const one = await call('GET', `${REG}?date=${d}`, { cookie: reception, from: INSIDE });
    const range = await call('GET', `${REG}?from=${plusDays(d, -3)}&to=${plusDays(d, 3)}`, { cookie: reception, from: INSIDE });
    assert.equal(range.status, 200, JSON.stringify(range.body));
    assert.ok(range.body.length >= one.body.length && one.body.length >= 1);
    assert.ok(range.body.every((r: { localDate: string }) => r.localDate >= plusDays(d, -3) && r.localDate <= plusDays(d, 3)));
    const outside = await call('GET', `${REG}?from=${plusDays(d, 1)}&to=${plusDays(d, 5)}`, { cookie: reception, from: INSIDE });
    assert.ok(outside.body.every((r: { localDate: string }) => r.localDate >= plusDays(d, 1)), 'a row before the range is listed');
    assert.equal((await call('GET', `${REG}?date=${d}&from=${d}&to=${d}`, { cookie: reception, from: INSIDE })).status, 400);
    assert.equal((await call('GET', `${REG}?date=${d}&from=${d}`, { cookie: reception, from: INSIDE })).status, 400);
    assert.equal((await call('GET', `${REG}?from=${d}`, { cookie: reception, from: INSIDE })).status, 400);
    assert.equal((await call('GET', `${REG}?to=${d}`, { cookie: reception, from: INSIDE })).status, 400);
    const reversed = await call('GET', `${REG}?from=${plusDays(d, 2)}&to=${d}`, { cookie: reception, from: INSIDE });
    assert.equal(reversed.status, 400);
    assert.equal(reversed.body.code, 'PERIOD_INVALID');
    assert.equal((await call('GET', `${REG}?from=2026-13-40&to=${d}`, { cookie: reception, from: INSIDE })).status, 400);
  });

  it('the limit is 93 days inclusive: 93 days are accepted, 94 are 400 VALIDATION_ERROR (PROVISIONAL, open question 7.7)', async () => {
    const reception = await login('REC-00001', INSIDE);
    const d = today();
    const ok = await call('GET', `${REG}?from=${d}&to=${plusDays(d, 92)}`, { cookie: reception, from: INSIDE });
    assert.equal(ok.status, 200, JSON.stringify(ok.body));
    const over = await call('GET', `${REG}?from=${d}&to=${plusDays(d, 93)}`, { cookie: reception, from: INSIDE });
    assert.equal(over.status, 400);
    assert.equal(over.body.code, 'VALIDATION_ERROR');
  });

  it('kind, status and q filter; a service row has its laboratory as place (never a Consultorio) and no doctor; a bad kind, status or text is 400', async () => {
    // The consultation rows are rounded to the nearest half hour: the service is seeded on the date of those rows so one date serves every query (no run near midnight misses them) xd
    const id = servicesMock.seedRequestForCheckIn(new Date(Date.parse(mocks.listArrivals()[0]!.startAt)));
    const reception = await login('REC-00001', INSIDE);
    const d = today();
    const all = await call('GET', `${REG}?date=${d}`, { cookie: reception, from: INSIDE });
    const services = await call('GET', `${REG}?date=${d}&kind=service`, { cookie: reception, from: INSIDE });
    assert.equal(services.status, 200);
    assert.ok(services.body.length >= 1 && services.body.every((r: { kind: string }) => r.kind === 'service'));
    const seeded = services.body.find((r: { itemId: number }) => r.itemId === id);
    assert.ok(seeded, 'the seeded service is not listed');
    assert.ok(!/Consultorio/.test(seeded.place) && /^Laboratorio/.test(seeded.place), seeded.place);
    assert.equal(seeded.doctor, null);
    assert.ok(seeded.service);
    const consultations = await call('GET', `${REG}?date=${d}&kind=consultation`, { cookie: reception, from: INSIDE });
    assert.ok(consultations.body.length >= 1 && consultations.body.every((r: { kind: string }) => r.kind === 'consultation'));
    assert.equal(consultations.body.length + services.body.length, all.body.length);
    const byStatus = await call('GET', `${REG}?date=${d}&status=to_perform`, { cookie: reception, from: INSIDE });
    assert.ok(byStatus.body.length >= 1 && byStatus.body.every((r: { statusCode: string }) => r.statusCode === 'to_perform'));
    const byFolio = await call('GET', `${REG}?date=${d}&q=${seeded.folio.toLowerCase()}`, { cookie: reception, from: INSIDE });
    assert.deepEqual(byFolio.body.map((r: { itemId: number }) => r.itemId), [id]);
    const byName = await call('GET', `${REG}?date=${d}&q=adulto`, { cookie: reception, from: INSIDE });
    assert.ok(byName.body.length >= 1 && byName.body.every((r: { patient: string }) => /adulto/i.test(r.patient)));
    const combined = await call('GET', `${REG}?date=${d}&kind=service&status=to_perform&q=${seeded.folio}`, { cookie: reception, from: INSIDE });
    assert.equal(combined.body.length, 1);
    for (const bad of ['kind=other', 'status=BAD%20STATUS', 'status=', 'q=']) {
      assert.equal((await call('GET', `${REG}?date=${d}&${bad}`, { cookie: reception, from: INSIDE })).status, 400, bad);
    }
    assert.equal((await call('GET', `${REG}?date=${d}&q=${'x'.repeat(101)}`, { cookie: reception, from: INSIDE })).status, 400);
  });
});

describe('doctor consultations (MED-22, D-57)', () => {
  it('is on site only (D-122)', async () => {
    const date = today();
    const doctor = await login('DOC-MGE-00001', INSIDE);
    const outside = await call('GET', `/api/staff/doctor/consultations?date=${date}`, { cookie: doctor, from: OUTSIDE });
    assert.equal(outside.status, 403);
    assert.equal(outside.body.code, 'OUTSIDE_HOSPITAL_NETWORK');
    const ok = await call('GET', `/api/staff/doctor/consultations?date=${date}`, { cookie: doctor, from: INSIDE });
    assert.equal(ok.status, 200);
    for (const row of ok.body) assert.ok(['not_started', 'in_progress', 'to_close', 'window_expired', 'closed', 'incomplete', 'not_applicable'].includes(row.consultationState));
  });

  it('carries over the to-close consultations of the last 24 hours only on the requested day of today', () => {
    const now = new Date('2026-12-05T15:00:00Z'); // 09:00 at -06:00
    assert.equal(carryOverSince('2026-12-05', now)?.toISOString(), '2026-12-04T15:00:00.000Z');
    assert.equal(carryOverSince('2026-12-04', now), null);
    assert.equal(carryOverSince('2026-12-06', now), null);
    // 02:00 UTC is still the previous day at -06:00: the hospital's today decides, not the server's
    assert.equal(carryOverSince('2026-12-04', new Date('2026-12-05T02:00:00Z'))?.toISOString(), '2026-12-04T02:00:00.000Z');
  });

  it('an unpaid appointment is not_applicable, never not_started', async () => {
    const doctor = await login('DOC-MGE-00001', INSIDE);
    const ok = await call('GET', `/api/staff/doctor/consultations?date=${today()}`, { cookie: doctor, from: INSIDE });
    for (const row of ok.body) if (row.statusCode === '1') assert.equal(row.consultationState, 'not_applicable');
  });

  it('a receptionist gets 403 FORBIDDEN_ROLE', async () => {
    const reception = await login('REC-00001', INSIDE);
    const r = await call('GET', `/api/staff/doctor/consultations?date=${today()}`, { cookie: reception, from: INSIDE });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'FORBIDDEN_ROLE');
  });
});

describe('appointment receipt PDF (D-52, D-76, UI-P05)', () => {
  it('a paid appointment gives a PDF that starts with %PDF and carries the folio', async () => {
    const cookie = await login('paciente.demo@correo.demo');
    const folio = await bookFor(cookie, 10);
    const paid = await call('POST', `/api/appointments/${folio}/payment`, { cookie, key: KEY, body: {} });
    assert.equal(paid.status, 200, JSON.stringify(paid.body));
    const r = await call('GET', `/api/appointments/${folio}/receipt.pdf`, { cookie });
    assert.equal(r.status, 200);
    assert.equal(r.type, 'application/pdf');
    assert.equal(r.raw.subarray(0, 4).toString('latin1'), '%PDF');
    assert.ok(pdfText(r.raw).includes(folio), 'the folio is in the document');
    // The refund bands are RN-07/D-75: 48 h for the full refund and 24 h for the partial one (Codex P2), never 72 h
    const text = pdfText(r.raw);
    assert.ok(text.includes('al menos 48 horas') && text.includes('al menos 24 horas'), text);
    assert.equal(text.includes('72 horas'), false);
  });

  it('the guardian downloads the receipt of a linked minor with patientId', async () => {
    const cookie = await login('paciente.demo@correo.demo');
    const folio = await bookFor(cookie, 11, 2);
    assert.equal((await call('POST', `/api/appointments/${folio}/payment`, { cookie, key: KEY, body: { patientId: 2 } })).status, 200);
    const r = await call('GET', `/api/appointments/${folio}/receipt.pdf?patientId=2`, { cookie });
    assert.equal(r.status, 200);
    assert.ok(pdfText(r.raw).includes(folio));
  });

  it('an unpaid appointment is 409 RECEIPT_NOT_AVAILABLE and a foreign or unknown folio is 404', async () => {
    const cookie = await login('paciente.demo@correo.demo');
    const b = await call('POST', '/api/appointments', { cookie, body: { doctorId: 4, specialtyId: 3, startAt: startOn(15) } });
    assert.equal(b.status, 201, JSON.stringify(b.body));
    const folio: string = b.body.folio;
    const unpaid = await call('GET', `/api/appointments/${folio}/receipt.pdf`, { cookie });
    assert.equal(unpaid.status, 409);
    assert.equal(unpaid.body.code, 'RECEIPT_NOT_AVAILABLE');
    const foreign = await call('GET', '/api/appointments/CIT-2026-999999/receipt.pdf', { cookie });
    assert.equal(foreign.status, 404);
    assert.equal(foreign.body.code, 'APPOINTMENT_NOT_FOUND');
  });

  it('needs a session and the patient role', async () => {
    assert.equal((await call('GET', '/api/appointments/CIT-2026-000110/receipt.pdf')).status, 401);
    const doctor = await login('DOC-MGE-00001', INSIDE);
    const r = await call('GET', '/api/appointments/CIT-2026-000110/receipt.pdf', { cookie: doctor, from: INSIDE });
    assert.equal(r.status, 403);
    assert.equal(r.body.code, 'FORBIDDEN_ROLE');
  });
});

describe('shared PDF helper', () => {
  it('renders a header and a field table into a valid PDF', async () => {
    const buf = await renderPdf('Prueba', (doc) => {
      pdfHeader(doc, 'Documento', 'Subtitulo');
      pdfFieldTable(doc, [['Campo', 'Valor']]);
    });
    assert.equal(buf.subarray(0, 4).toString('latin1'), '%PDF');
    assert.ok(pdfText(buf).includes('Valor'));
  });
});

describe('the doctor consultations range (041)', () => {
  const LIST = '/api/staff/doctor/consultations';
  const shift = (day: string, n: number) => new Date(Date.parse(`${day}T12:00:00Z`) + n * 86_400_000).toISOString().slice(0, 10);

  it('from and to give a range with patientId in every row, and a row outside the range is excluded', async () => {
    const doctor = await login('DOC-MGE-00001', INSIDE);
    const d = today();
    const inRange = await call('GET', `${LIST}?from=${d}&to=${d}`, { cookie: doctor, from: INSIDE });
    assert.equal(inRange.status, 200, JSON.stringify(inRange.body));
    assert.ok(inRange.body.length > 0, 'the seeded day must have consultations, or the loop below proves nothing');
    for (const row of inRange.body) {
      assert.equal(typeof row.patientId, 'number');
      assert.equal(row.startAt.slice(0, 10), d);
    }
    // A range that starts after the day, and one that ends before it, leave out every row of the day (the other end of each range stays open)
    const folios = new Set(inRange.body.map((r: any) => r.folio));
    const after = await call('GET', `${LIST}?from=${shift(d, 1)}`, { cookie: doctor, from: INSIDE });
    const before = await call('GET', `${LIST}?to=${shift(d, -1)}`, { cookie: doctor, from: INSIDE });
    assert.equal(after.status, 200);
    assert.equal(before.status, 200);
    for (const row of [...after.body, ...before.body]) assert.ok(!folios.has(row.folio), `${row.folio} is outside the range`);
  });

  it('from after to is PERIOD_INVALID; date together with from is 400', async () => {
    const doctor = await login('DOC-MGE-00001', INSIDE);
    const d = today();
    const bad = await call('GET', `${LIST}?from=2026-12-31&to=2026-01-01`, { cookie: doctor, from: INSIDE });
    assert.equal(bad.status, 400);
    assert.equal(bad.body.code, 'PERIOD_INVALID');
    assert.equal((await call('GET', `${LIST}?date=${d}&from=${d}`, { cookie: doctor, from: INSIDE })).status, 400);
  });
});

describe('the new appointment-list and slot fields (041, items 12, 13 and P18)', () => {
  it('the patient appointments carry doctorId, specialtyId, paidAt, cancelledAt and cancellationReason', async () => {
    const cookie = await login('paciente.demo@correo.demo');
    const r = await call('GET', '/api/patients/1/appointments', { cookie });
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.ok(r.body.length > 0);
    for (const a of r.body) {
      for (const k of ['doctorId', 'specialtyId', 'paidAt', 'cancelledAt', 'cancellationReason']) assert.ok(k in a, `${a.folio} lacks ${k}`);
      assert.ok(a.doctorId > 0 && a.specialtyId > 0, a.folio);
    }
    const byFolio = Object.fromEntries(r.body.map((a: any) => [a.folio, a]));
    const paid = byFolio['CIT-2026-000110']; // paid, still to attend
    assert.ok(Date.parse(paid.paidAt) > 0);
    assert.equal(paid.cancelledAt, null);
    assert.equal(paid.cancellationReason, null);
    const canceled = byFolio['CIT-2026-000098']; // canceled by the patient
    assert.equal(canceled.cancellationReason, 'Cancelada por el paciente');
    assert.ok(Date.parse(canceled.cancelledAt) > 0);
  });

  it('the slots carry the room of the schedule block that covers each start', async () => {
    const date = startOn(9).slice(0, 10);
    const r = await call('GET', `/api/doctors/1/slots?date=${date}`);
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.ok(r.body.length > 0);
    for (const s of r.body) {
      assert.ok('roomId' in s && 'room' in s);
      assert.ok((s.roomId === null && s.room === null) || (typeof s.roomId === 'number' && /^Consultorio /.test(s.room)), JSON.stringify(s));
    }
    assert.ok(r.body.some((s: any) => typeof s.roomId === 'number'), 'at least one slot has the room of its block');
  });
});
