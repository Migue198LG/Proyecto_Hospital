// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// What the doctor reads of a patient and of themself (040_expediente_perfil_medico.sql): the patient's record during the doctor's window (UI-D03; D-24,
// D-122, D-142) and the doctor's own profile with the schedule (D-121). Mounted under /api/staff behind the hospital-network check of app.ts; neither route
// is in the off-site list of network.ts, so both are on site only (D-122). The doctor is the session's identifier, never a value of the request (D-87). xd
import { Router } from 'express';
import type { Request } from 'express';
import type { DoctorPatientFile, DoctorProfile } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import { PROC_DOCTOR_PATIENT_FILE, PROC_DOCTOR_PROFILE } from '../dbNames.js';
import { AppError } from '../errors.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding } from './catalog.js';

export const doctorFileRouter = Router();

type Row = Record<string, unknown>;
const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const day = (v: unknown) => (v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10));
const textOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));

function doctorIdentifier(req: Request): string {
  const id = req.actor?.identifier;
  if (!id) throw new AppError('SESSION_INVALID');
  return id;
}

// RN-17 and UI-D03: both are read-only; any verb other than GET and HEAD is rejected after session and role xd
doctorFileRouter.all(['/doctor/patient-file/*splat', '/doctor/profile'], requireStaffRole('doctor'), (req, _res, next) => {
  if (req.method === 'GET' || req.method === 'HEAD') return next();
  next(new AppError('METHOD_NOT_ALLOWED'));
});

// GET /api/staff/doctor/patient-file/CIT-2026-000097 xd
doctorFileRouter.get('/doctor/patient-file/:folio', requireStaffRole('doctor'), async (req, res) => {
  const folio = String(req.params.folio);
  if (!/^CIT-\d{4}-\d{6}$/.test(folio)) throw new AppError('READ_FILTER_INVALID');
  const identifier = doctorIdentifier(req);
  if (config.useMocks) throw new AppError('RECORD_APPOINTMENT_NOT_FOUND'); // the mock data have no record window xd
  const result = await (await getPool())
    .request()
    .input('identificador_doctor', sql.VarChar(20), identifier)
    .input('folio_cita', sql.VarChar(20), folio)
    .execute(PROC_DOCTOR_PATIENT_FILE);
  const sets = result.recordsets as unknown as Row[][];
  const h = sets[0]?.[0];
  if (!h || sets.length < 4) throw new AppError('INTERNAL_ERROR');
  const body: DoctorPatientFile = {
    header: {
      patientId: Number(h.patientId), fullName: String(h.fullName), birthDate: day(h.birthDate), age: Number(h.age),
      gender: textOrNull(h.gender), bloodType: textOrNull(h.bloodType),
    },
    health: sets[1]!.map((r) => ({
      kind: r.kind as DoctorPatientFile['health'][number]['kind'], description: String(r.description), source: String(r.source),
      recordedAt: iso(r.recordedAt), active: Boolean(r.active),
    })),
    consultations: sets[2]!.map((r) => ({
      appointmentFolio: String(r.appointmentFolio), startAt: iso(r.startAt), specialty: String(r.specialty), doctor: String(r.doctor),
      prescriptionFolio: textOrNull(r.prescriptionFolio),
    })),
    results: sets[3]!.map((r) => ({
      requestId: Number(r.requestId), reservationFolio: String(r.reservationFolio), service: String(r.service), laboratory: String(r.laboratory),
      startAt: iso(r.startAt), generatedAt: iso(r.generatedAt), version: Number(r.version), summary: textOrNull(r.summary), isSimulated: Boolean(r.isSimulated),
    })),
  };
  res.json(body);
});

// GET /api/staff/doctor/profile xd
doctorFileRouter.get('/doctor/profile', requireStaffRole('doctor'), async (req, res) => {
  const identifier = doctorIdentifier(req);
  if (config.useMocks) throw new AppError('SESSION_INVALID'); // the mock data have no doctor profile xd
  const result = await (await getPool()).request().input('identificador_doctor', sql.VarChar(20), identifier).execute(PROC_DOCTOR_PROFILE);
  const sets = result.recordsets as unknown as Row[][];
  const d = sets[0]?.[0];
  if (!d || sets.length < 2) throw new AppError('INTERNAL_ERROR');
  const body: DoctorProfile = {
    identifier: String(d.identifier), fullName: String(d.fullName), specialty: String(d.specialty), license: String(d.license), curp: String(d.curp),
    employeeNumber: String(d.employeeNumber), hiredOn: day(d.hiredOn), seesMinors: Boolean(d.seesMinors), email: textOrNull(d.email), phone: textOrNull(d.phone),
    schedule: sets[1]!.map((r) => ({
      weekday: Number(r.weekday), weekdayName: String(r.weekdayName), shift: String(r.shift), startTime: String(r.startTime), endTime: String(r.endTime),
      roomCode: String(r.roomCode), validFrom: day(r.validFrom), validTo: r.validTo === null || r.validTo === undefined ? null : day(r.validTo), isCurrent: Boolean(r.isCurrent),
    })),
  };
  res.json(body);
});

doctorFileRouter.use(onBadPathEncoding);
