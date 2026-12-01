// Owner: team api. Other teams change this file only through a reviewed PR. xd
import { Router } from 'express';
import type { DemoPatient, Doctor, Slot, Specialty } from '../../shared/contract.js';
import { execProc, query, sql } from '../db.js';
import { config } from '../config.js';
import { PROC_DOCTOR_SLOTS, PROC_LIST_DOCTORS, PROC_LIST_SPECIALTIES, VIEW_DEMO_PATIENTS } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { toOffsetIso } from '../time.js';

export const catalogRouter = Router();

function positiveInt(value: unknown): number | undefined {
  const n = Number(value);
  return typeof value === 'string' && Number.isInteger(n) && n > 0 ? n : undefined;
}

catalogRouter.get('/specialties', async (req, res) => {
  const patientId = req.query.patientId === undefined ? undefined : positiveInt(req.query.patientId);
  if (req.query.patientId !== undefined && !patientId) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(mocks.listSpecialties(patientId));
  const [rows] = await execProc<Specialty>(PROC_LIST_SPECIALTIES, { patient_id: { type: sql.Int, value: patientId ?? null } });
  res.json(rows);
});

catalogRouter.get('/doctors', async (req, res) => {
  const specialtyId = positiveInt(req.query.specialtyId);
  if (!specialtyId) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(mocks.listDoctors(specialtyId));
  const [rows] = await execProc<Omit<Doctor, 'days'> & { days: string }>(PROC_LIST_DOCTORS, { specialty_id: { type: sql.Int, value: specialtyId } });
  res.json((rows ?? []).map((d) => ({ ...d, days: d.days.split(',') })));
});

catalogRouter.get('/doctors/:id/slots', async (req, res) => {
  const doctorId = positiveInt(req.params.id);
  const date = String(req.query.date ?? '');
  if (!doctorId || !/^\d{4}-\d{2}-\d{2}$/.test(date) || Number.isNaN(Date.parse(date))) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(mocks.listSlots(doctorId, date));
  const [rows] = await execProc<{ startAt: Date; endAt: Date }>(PROC_DOCTOR_SLOTS, {
    doctor_id: { type: sql.Int, value: doctorId },
    date: { type: sql.Date, value: date },
  });
  const slots: Slot[] = (rows ?? []).map((r) => ({ startAt: toOffsetIso(r.startAt), endAt: toOffsetIso(r.endAt) }));
  res.json(slots);
});

catalogRouter.get('/demo/patients', async (_req, res) => {
  if (config.useMocks) return res.json(mocks.listDemoPatients());
  const rows = await query<DemoPatient>(`SELECT id, name, birthDate FROM ${VIEW_DEMO_PATIENTS}`);
  res.json(rows);
});
