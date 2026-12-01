// Owner: team api. Other teams change this file only through a reviewed PR. xd
import { Router } from 'express';
import type { BookAppointmentRequest, BookAppointmentResponse } from '../../shared/contract.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_BOOK_APPOINTMENT } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { toOffsetIso } from '../time.js';

export const appointmentsRouter = Router();

const START_AT = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}-06:00$/;
const isId = (v: unknown): v is number => Number.isInteger(v) && (v as number) > 0;

function parseBody(body: unknown): BookAppointmentRequest {
  const b = (body ?? {}) as Record<string, unknown>;
  if (!isId(b.patientId) || !isId(b.doctorId) || !isId(b.specialtyId)) throw new AppError('VALIDATION_ERROR');
  if (typeof b.startAt !== 'string' || !START_AT.test(b.startAt) || Number.isNaN(Date.parse(b.startAt))) {
    throw new AppError('VALIDATION_ERROR');
  }
  return { patientId: b.patientId, doctorId: b.doctorId, specialtyId: b.specialtyId, startAt: b.startAt };
}

appointmentsRouter.post('/appointments', async (req, res) => {
  const input = parseBody(req.body);
  if (config.useMocks) return res.status(201).json(mocks.bookAppointment(input));
  const [rows] = await execProc<Omit<BookAppointmentResponse, 'paymentDeadline'> & { paymentDeadline: Date }>(PROC_BOOK_APPOINTMENT, {
    patient_id: { type: sql.Int, value: input.patientId },
    doctor_id: { type: sql.Int, value: input.doctorId },
    specialty_id: { type: sql.Int, value: input.specialtyId },
    start_at: { type: sql.DateTimeOffset, value: new Date(input.startAt) },
  });
  const row = rows?.[0];
  if (!row) throw new AppError('INTERNAL_ERROR');
  const body: BookAppointmentResponse = { ...row, paymentDeadline: toOffsetIso(row.paymentDeadline) };
  res.status(201).json(body);
});
