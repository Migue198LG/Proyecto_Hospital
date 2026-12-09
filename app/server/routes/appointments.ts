// Owner: team api. Other teams change this file only through a reviewed PR. xd
import { Router } from 'express';
import type { BookAppointmentRequest, BookAppointmentResponse } from '../../shared/contract.js';
import { assertCanActForPatient, requirePatient, resolvePatientSubject } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PARAMS, PROC_BOOK_APPOINTMENT } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { toOffsetIso } from '../time.js';
import { MAX_SQL_SMALLINT, isId, isRealDate } from './catalog.js';

export const appointmentsRouter = Router();

// startAt must look like 2026-12-09T13:00:00-06:00: local hospital time with the fixed -06:00 offset. xd
// "Z", other offsets, missing seconds and fractions of a second are rejected. xd
const START_AT = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})-06:00$/;

export function isStartAt(value: unknown): value is string {
  const m = typeof value === 'string' ? START_AT.exec(value) : null;
  if (!m) return false;
  const year = Number(m[1]);
  const month = Number(m[2]);
  const day = Number(m[3]);
  const hour = Number(m[4]);
  const minute = Number(m[5]);
  const second = Number(m[6]);
  return isRealDate(year, month, day) && hour <= 23 && minute <= 59 && second <= 59;
}

// Checks the JSON body: doctor, specialty and start must be present and of the right type; patientId is optional and is only a selector
// among the patients of the session (the own record or a linked minor), never a subject the client chooses freely (SPEC-009/CA-08). xd
function parseBody(body: unknown): BookAppointmentRequest {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const b = body as Record<string, unknown>;
  if ((b.patientId !== undefined && !isId(b.patientId)) || !isId(b.doctorId) || !isId(b.specialtyId, MAX_SQL_SMALLINT) || !isStartAt(b.startAt)) {
    throw new AppError('VALIDATION_ERROR');
  }
  return { patientId: b.patientId, doctorId: b.doctorId, specialtyId: b.specialtyId, startAt: b.startAt };
}

// POST /api/appointments: books an appointment; the business rules are checked by the stored procedure. xd
appointmentsRouter.post('/appointments', requirePatient, async (req, res) => {
  const parsed = parseBody(req.body);
  const input = { ...parsed, patientId: resolvePatientSubject(req, parsed.patientId) }; // the patient comes from the session xd
  if (config.useMocks) {
    assertCanActForPatient(req.actor!, input.patientId, 'VALIDATION_ERROR'); // same rule as the database wrapper and the internal procedure (015) xd
    return res.status(201).json(mocks.bookAppointment(input));
  }
  // The booking account is the session's, never chosen by the client: the database checks again that it may see the patient (015 cut-over, D-87 ended) xd
  const [rows] = await execProc<Omit<BookAppointmentResponse, 'paymentDeadline'> & { paymentDeadline: Date }>(PROC_BOOK_APPOINTMENT, {
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId },
    [PARAMS.patientId]: { type: sql.Int, value: input.patientId },
    [PARAMS.doctorId]: { type: sql.Int, value: input.doctorId },
    [PARAMS.specialtyId]: { type: sql.SmallInt, value: input.specialtyId },
    [PARAMS.startAt]: { type: sql.DateTimeOffset(3), value: new Date(input.startAt) },
  });
  const row = rows?.[0];
  if (!row) throw new AppError('INTERNAL_ERROR');
  const body: BookAppointmentResponse = {
    folio: row.folio,
    status: row.status,
    paymentReference: row.paymentReference,
    paymentDeadline: toOffsetIso(row.paymentDeadline),
    price: row.price,
  };
  res.status(201).json(body);
});
