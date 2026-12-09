// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The doctor's own profile and the record of the patient of one of the doctor's appointments (041_medico_paciente_publico.sql; block 4; D-24, D-114, D-121, D-122, D-142), in the
// front contract of Diego's branch (GET .../doctor/patient-file/:folio and GET .../doctor/profile; DoctorPatientFile and DoctorProfile). Mounted under
// /api/staff behind the hospital-network check of app.ts, with no exception for any role or route (D-41; D-122; D-134). The doctor is the institutional identifier of the
// session, never a value of the request (D-87). The doctor's history of issued prescriptions and the patient log are NOT here: the rubric block (038) built them in
// doctorRecords.ts. This file is deliberately apart from that one. xd
import { Router } from 'express';
import type { Request } from 'express';
import type { DoctorPatientFile, DoctorProfile, IncompleteCaseDetail, PatientServiceResult } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import * as consultationMock from '../consultationMock.js';
import { execProc, sql } from '../db.js';
import { PROC_DOCTOR_INCOMPLETE_CASE, PROC_DOCTOR_PATIENT_RECORD, PROC_DOCTOR_PROFILE, PROC_DOCTOR_SERVICE_RESULT } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as identityMock from '../identityMock.js';
import * as scheduleMock from '../scheduleMock.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseDateText, parseIdText } from './catalog.js';

export const doctorPatientRecordRouter = Router();

const APPOINTMENT_FOLIO = /^CIT-\d{4}-\d{6}$/;

function doctorIdentifier(req: Request): string {
  const id = req.actor?.identifier;
  if (!id) throw new AppError('SESSION_INVALID');
  return id;
}

type Row = Record<string, unknown>;
const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));
const textOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));
const dateText = (v: unknown) => (v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10));

// A patient id in the path: a whole number from 1; anything else is the invalid-filter error of the database (51181), as the log reads (this route has no value to hide) xd
function patientIdOf(raw: unknown): number {
  if (typeof raw !== 'string' || !/^\d{1,9}$/.test(raw) || Number(raw) < 1) throw new AppError('READ_FILTER_INVALID');
  return Number(raw);
}

// RN-17 and UI-D03: the profile and the record are read-only; any verb other than GET and HEAD is rejected with 405 after the session and the role xd
doctorPatientRecordRouter.all(['/doctor/patient-file/*splat', '/doctor/profile'], requireStaffRole('doctor'), (req, _res, next) => {
  if (req.method === 'GET' || req.method === 'HEAD') return next();
  next(new AppError('METHOD_NOT_ALLOWED'));
});

// GET /api/staff/doctor/profile: the signed-in doctor's own data and current and future schedule, read-only (D-121): the doctor edits only contact e-mail, telephone and password elsewhere xd
doctorPatientRecordRouter.get('/doctor/profile', requireStaffRole('doctor'), async (req, res) => {
  const identifier = doctorIdentifier(req);
  if (config.useMocks) {
    const schedule = scheduleMock.listBlocks(req.actor!.doctorId ?? 0).filter((b) => b.isCurrent || b.isFuture);
    const staff = (await identityMock.listDoctorStaff()).find((s) => s.identifier === identifier);
    // The seeded doctor has a fixed profile; a registered one takes its name, number, license and specialty from the staff list xd
    const overrides: Partial<DoctorProfile> = staff && staff.employeeNumber !== ''
      ? {
          fullName: staff.fullName, employeeNumber: staff.employeeNumber, license: staff.professionalLicense ?? '', specialtyId: staff.specialtyId ?? 0, specialty: staff.specialty ?? '',
          seesMinors: staff.attendsMinors ?? false, curp: identityMock.registeredCurp(staff.employeeId) ?? 'XXXX000000XXXXXX00',
        }
      : {};
    // The contact the doctor set (PATCH /api/staff/me/contact) wins over the seeded one; a registered doctor never shows the seeded doctor's contact or hire date xd
    const own = await identityMock.ownStaffContact(req.actor!.accountId);
    const registered = Object.keys(overrides).length > 0;
    if (own && (registered || own.email !== null || own.phone !== null)) {
      overrides.email = own.email;
      overrides.phone = own.phone;
    }
    if (own && registered) overrides.hiredOn = own.createdAt.slice(0, 10);
    return res.json(consultationMock.doctorProfile(identifier, schedule, overrides));
  }
  const sets = await execProc<Row>(PROC_DOCTOR_PROFILE, { identificador_doctor: { type: sql.VarChar(20), value: identifier } }, { retryDeadlock: true });
  const r = sets[0]?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: DoctorProfile = {
    identifier: String(r.identifier), fullName: String(r.fullName), specialty: String(r.specialty), license: String(r.license), curp: String(r.curp), employeeNumber: String(r.employeeNumber),
    hiredOn: dateText(r.hiredOn), seesMinors: Boolean(r.seesMinors), email: textOrNull(r.email), phone: textOrNull(r.phone),
    schedule: (sets[1] ?? []).map((b) => ({
      weekday: Number(b.weekday), weekdayName: String(b.weekdayName), shift: String(b.shift), startTime: String(b.startTime), endTime: String(b.endTime), roomCode: String(b.roomCode),
      validFrom: dateText(b.validFrom), validTo: b.validTo === null || b.validTo === undefined ? null : dateText(b.validTo), isCurrent: Boolean(b.isCurrent),
      blockId: Number(b.blockId), roomId: Number(b.roomId), isFuture: Boolean(b.isFuture),
    })),
    specialtyId: Number(r.specialtyId),
  };
  res.json(body);
});

// GET /api/staff/doctor/patient-file/CIT-2026-000097?date=2026-12-07: the record of the patient of one appointment of this doctor, while that paid appointment is inside its D-24 window.
// A folio that does not exist and one of another doctor answer the same 404 (RECORD_APPOINTMENT_NOT_FOUND); an own appointment outside the window is 409 RECORD_NOT_OPEN. Without ?date: the
// last three attended consultations and the last three results; with it, all of that local day (D-122). The doctor is the session's identifier, never a request value xd
doctorPatientRecordRouter.get('/doctor/patient-file/:folio', requireStaffRole('doctor'), async (req, res) => {
  const identifier = doctorIdentifier(req);
  const folio = String(req.params.folio);
  if (!APPOINTMENT_FOLIO.test(folio)) throw new AppError('READ_FILTER_INVALID');
  const date = req.query.date === undefined ? null : parseDateText(req.query.date);
  if (config.useMocks) return res.json(consultationMock.doctorPatientFile(identifier, folio, date));
  const sets = await execProc<Row>(PROC_DOCTOR_PATIENT_RECORD, {
    identificador_doctor: { type: sql.VarChar(20), value: identifier },
    folio_cita: { type: sql.VarChar(20), value: folio },
    fecha: { type: sql.Date, value: date === null ? null : new Date(`${date}T00:00:00Z`) }, // UTC midnight: the server's time zone cannot shift the day xd
  });
  const h = sets[0]?.[0];
  if (!h || sets.length < 4) throw new AppError('INTERNAL_ERROR');
  const body: DoctorPatientFile = {
    header: {
      patientId: Number(h.patientId), fullName: String(h.fullName), birthDate: dateText(h.birthDate), age: Number(h.age), gender: textOrNull(h.gender), bloodType: textOrNull(h.bloodType),
      allergyState: h.allergyState as NonNullable<DoctorPatientFile['header']['allergyState']>, accessUntil: iso(h.accessUntil),
    },
    health: (sets[1] ?? []).map((r) => ({
      kind: r.kind as DoctorPatientFile['health'][number]['kind'], description: String(r.description), source: String(r.source), recordedAt: iso(r.recordedAt), active: Boolean(r.active),
    })),
    consultations: (sets[2] ?? []).map((r) => ({
      appointmentFolio: String(r.appointmentFolio), startAt: iso(r.startAt), specialty: String(r.specialty), doctor: String(r.doctor), prescriptionFolio: textOrNull(r.prescriptionFolio),
      diagnosis: textOrNull(r.diagnosis), status: String(r.status), statusCode: Number(r.statusCode),
    })),
    results: (sets[3] ?? []).map((r) => ({
      requestId: Number(r.requestId), reservationFolio: String(r.reservationFolio), service: String(r.service), laboratory: String(r.laboratory), startAt: iso(r.startAt),
      generatedAt: iso(r.generatedAt), version: Number(r.version), summary: textOrNull(r.summary), isSimulated: Boolean(r.isSimulated),
    })),
  };
  res.json(body);
});

// GET /api/staff/doctor/patients/12/service-results/701: the text of one performed service of that patient, inside the same window; a read never sweeps or writes xd
doctorPatientRecordRouter.get('/doctor/patients/:patientId/service-results/:requestId', requireStaffRole('doctor'), async (req, res) => {
  const identifier = doctorIdentifier(req);
  const patientId = patientIdOf(req.params.patientId);
  const requestId = parseIdText(req.params.requestId);
  if (config.useMocks) return res.json(consultationMock.doctorServiceResult(identifier, patientId, requestId));
  const [rows] = await execProc<Row>(PROC_DOCTOR_SERVICE_RESULT, {
    identificador_doctor: { type: sql.VarChar(20), value: identifier },
    id_paciente: { type: sql.Int, value: patientId },
    id_solicitud: { type: sql.Int, value: requestId },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('SERVICE_RESULT_NOT_FOUND');
  const body: PatientServiceResult = {
    requestId: Number(r.requestId), folio: String(r.folio), service: String(r.service), laboratory: String(r.laboratory), technician: textOrNull(r.technician), startAt: isoOrNull(r.startAt),
    endAt: isoOrNull(r.endAt), arrivedAt: isoOrNull(r.arrivedAt), generatedAt: iso(r.generatedAt), version: Number(r.version), summary: textOrNull(r.summary), isSimulated: Boolean(r.isSimulated),
    reportReference: textOrNull(r.reportReference), chartData: textOrNull(r.chartData),
  };
  res.json(body);
});

// GET /api/staff/doctor/consultations/CIT-2026-000205/incomplete-case: who declared the incomplete care, when and why. It works with no prescription (D-140); the consultation
// detail route does not, so this one stays apart xd
doctorPatientRecordRouter.get('/doctor/consultations/:folio/incomplete-case', requireStaffRole('doctor'), async (req, res) => {
  const identifier = doctorIdentifier(req);
  const folio = req.params.folio;
  if (typeof folio !== 'string' || !APPOINTMENT_FOLIO.test(folio)) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(consultationMock.incompleteCase(folio, identifier));
  const [rows] = await execProc<Row>(PROC_DOCTOR_INCOMPLETE_CASE, {
    identificador_doctor: { type: sql.VarChar(20), value: identifier },
    folio_cita: { type: sql.VarChar(20), value: folio },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INCOMPLETE_CASE_NOT_FOUND');
  const body: IncompleteCaseDetail = {
    folio: String(r.folio), declaredBy: r.declaredBy as IncompleteCaseDetail['declaredBy'], declaredByName: textOrNull(r.declaredByName), declaredAt: iso(r.declaredAt), reason: String(r.reason),
    careProvided: r.careProvided === null || r.careProvided === undefined ? null : (String(r.careProvided) as 'none' | 'partial'), caseState: r.caseState as IncompleteCaseDetail['caseState'],
  };
  res.json(body);
});

doctorPatientRecordRouter.use(onBadPathEncoding);
