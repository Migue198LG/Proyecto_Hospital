// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The patient's health profile (SPEC-010; D-46, D-61, D-64, D-66; 028_perfil_alta_paciente.sql): the patient sees and declares height, weight and allergies
// with the source and date of every value, adds and withdraws only self-reported allergies, edits phone and gender, and reads previous conditions without
// editing them. The guardian of a linked minor does the same for the minor until the 18th birthday and only views afterwards. Reception, cash desk, doctor and
// administrator have no route here: every route requires the patient role and the identity comes from the session (SPEC-009). xd
import { Router, type Request } from 'express';
import type {
  AddAllergyRequest,
  HealthAllergy,
  HealthCondition,
  HealthMeasurement,
  HealthProfile,
  HealthReporter,
  PatientGender,
  RecordBloodTypeRequest,
  ReportMeasurementRequest,
  UpdateContactRequest,
  WithdrawAllergyRequest,
} from '../../shared/contract.js';
import { requirePatient, resolvePatientSubject } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import {
  PROC_PATIENT_ADD_ALLERGY,
  PROC_PATIENT_HEALTH,
  PROC_PATIENT_RECORD_BLOOD_TYPE,
  PROC_PATIENT_REPORT_MEASUREMENT,
  PROC_PATIENT_UPDATE_CONTACT,
  PROC_PATIENT_WITHDRAW_ALLERGY,
} from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../healthMock.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

export const healthRouter = Router();

const GENDERS: PatientGender[] = ['female', 'male', 'other', 'undisclosed'];
const BLOOD_TYPES = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
const PHONE = /^[0-9 +-]{1,20}$/;

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}

function text(value: unknown, max: number): string {
  if (typeof value !== 'string') throw new AppError('VALIDATION_ERROR');
  const v = value.trim();
  if (v.length === 0 || v.length > max) throw new AppError('VALIDATION_ERROR');
  return v;
}

// A finite positive number inside the range of the procedure, with the decimals the column keeps (1 for height, 2 for weight) xd
function measure(value: unknown, min: number, max: number, decimals: number): number | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'number' || !Number.isFinite(value) || value < min || value > max) throw new AppError('VALIDATION_ERROR');
  const f = 10 ** decimals;
  return Math.round(value * f) / f;
}

// The patient of the request: the session's own record without :id, or one of the session's patients (own or linked minor); the database checks it again (51082) xd
function subject(req: Request): number {
  return req.params.id === undefined ? resolvePatientSubject(req) : resolvePatientSubject(req, parseIdText(req.params.id));
}

// Current height and weight: the most recent of the patient's reports and the issued consultations, each with its source and date (D-61, D-66) xd
function withCurrent(p: HealthProfile): HealthProfile {
  const latest = (pick: (m: HealthMeasurement) => number | null) => p.measurements.reduce<HealthMeasurement | null>((best, m) => (pick(m) !== null && (best === null || m.recordedAt > best.recordedAt) ? m : best), null);
  return { ...p, currentHeight: latest((m) => m.heightCm), currentWeight: latest((m) => m.weightKg) };
}

async function readProfile(req: Request, patientId: number): Promise<HealthProfile> {
  if (config.useMocks) return withCurrent(mock.getProfile(req.actor!, patientId));
  const sets = await execProc<Record<string, unknown>>(PROC_PATIENT_HEALTH, {
    id_cuenta_actor: { type: sql.Int, value: req.actor!.accountId },
    id_paciente: { type: sql.Int, value: patientId },
  });
  const head = sets[0]?.[0];
  if (!head) throw new AppError('PATIENT_ACCESS_DENIED');
  const allergies: HealthAllergy[] = (sets[1] ?? []).map((r) => ({
    allergyId: Number(r.allergyId),
    description: String(r.description),
    source: r.source as HealthAllergy['source'],
    reportedBy: r.reportedBy as HealthReporter,
    recordedAt: toOffsetIso(r.recordedAt as Date),
    active: Boolean(r.active),
    deactivatedAt: r.deactivatedAt ? toOffsetIso(r.deactivatedAt as Date) : null,
    deactivationReason: r.deactivationReason === null ? null : String(r.deactivationReason),
    withdrawable: Boolean(r.withdrawable),
  }));
  const measurements: HealthMeasurement[] = (sets[2] ?? []).map((r) => ({
    heightCm: r.heightCm === null ? null : Number(r.heightCm),
    weightKg: r.weightKg === null ? null : Number(r.weightKg),
    source: r.source as HealthMeasurement['source'],
    reportedBy: r.reportedBy as HealthReporter,
    recordedAt: toOffsetIso(r.recordedAt as Date),
  }));
  const conditions: HealthCondition[] = (sets[3] ?? []).map((r) => ({
    description: String(r.description),
    recordedBy: String(r.recordedBy),
    recordedAt: toOffsetIso(r.recordedAt as Date),
    active: Boolean(r.active),
  }));
  return withCurrent({
    patientId: Number(head.patientId),
    isOwn: Boolean(head.isOwn),
    canReport: Boolean(head.canReport),
    phone: head.phone === null ? null : String(head.phone),
    gender: head.gender === null ? null : (String(head.gender) as PatientGender),
    bloodType: head.bloodType === null ? null : String(head.bloodType),
    allergiesStatus: String(head.allergiesStatus) as HealthProfile['allergiesStatus'],
    currentHeight: null,
    currentWeight: null,
    measurements,
    allergies,
    conditions,
  });
}

const actor = (req: Request) => ({ id_cuenta_actor: { type: sql.Int, value: req.actor!.accountId } });

// The same handlers answer for the own record (/api/me/health) and for a linked minor (/api/patients/:id/health) xd
const BASES = ['/me/health', '/patients/:id/health'];

// GET: the profile with source and date on every value; previous conditions come read-only (D-66) xd
healthRouter.get(BASES, requirePatient, async (req, res) => {
  res.json(await readProfile(req, subject(req)));
});

// POST .../measurements: adds a new self-reported height (cm) and/or weight (kg); earlier values stay (D-46) xd
healthRouter.post(BASES.map((b) => `${b}/measurements`), requirePatient, async (req, res) => {
  const patientId = subject(req);
  const b = bodyOf(req.body) as Partial<Record<keyof ReportMeasurementRequest, unknown>>;
  const heightCm = measure(b.heightCm, 20, 260, 1);
  const weightKg = measure(b.weightKg, 0.5, 500, 2);
  if (heightCm === null && weightKg === null) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) mock.reportMeasurement(req.actor!, patientId, heightCm, weightKg);
  else {
    await execProc(PROC_PATIENT_REPORT_MEASUREMENT, {
      ...actor(req),
      id_paciente: { type: sql.Int, value: patientId },
      estatura_cm: { type: sql.Decimal(5, 1), value: heightCm },
      peso_kg: { type: sql.Decimal(5, 2), value: weightKg },
    });
  }
  res.status(201).json(await readProfile(req, patientId));
});

// POST .../allergies: adds a self-reported allergy (D-61) xd
healthRouter.post(BASES.map((b) => `${b}/allergies`), requirePatient, async (req, res) => {
  const patientId = subject(req);
  const b = bodyOf(req.body) as Partial<Record<keyof AddAllergyRequest, unknown>>;
  const description = text(b.description, 200);
  if (config.useMocks) mock.addAllergy(req.actor!, patientId, description);
  else {
    await execProc(PROC_PATIENT_ADD_ALLERGY, {
      ...actor(req),
      id_paciente: { type: sql.Int, value: patientId },
      descripcion: { type: sql.NVarChar(4000), value: description },
    });
  }
  res.status(201).json(await readProfile(req, patientId));
});

// POST .../allergies/:allergyId/withdraw: "Ya no la tengo", with a mandatory reason; the entry stays in the history and a doctor's allergy is never withdrawn xd
healthRouter.post(BASES.map((b) => `${b}/allergies/:allergyId/withdraw`), requirePatient, async (req, res) => {
  const patientId = subject(req);
  const allergyId = parseIdText(req.params.allergyId);
  const b = bodyOf(req.body) as Partial<Record<keyof WithdrawAllergyRequest, unknown>>;
  const reason = text(b.reason, 300);
  if (config.useMocks) mock.withdrawAllergy(req.actor!, patientId, allergyId, reason);
  else {
    await execProc(PROC_PATIENT_WITHDRAW_ALLERGY, {
      ...actor(req),
      id_paciente: { type: sql.Int, value: patientId },
      id_alergia: { type: sql.Int, value: allergyId },
      motivo: { type: sql.NVarChar(4000), value: reason },
    });
  }
  res.json(await readProfile(req, patientId));
});

// PUT .../blood-type: PROVISIONAL (no ID): only when the record has none, never overwritten; no procedure corrects it afterwards (question for the owner) xd
healthRouter.put(BASES.map((b) => `${b}/blood-type`), requirePatient, async (req, res) => {
  const patientId = subject(req);
  const b = bodyOf(req.body) as Partial<Record<keyof RecordBloodTypeRequest, unknown>>;
  const bloodType = text(b.bloodType, 3).toUpperCase();
  if (!BLOOD_TYPES.includes(bloodType)) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) mock.recordBloodType(req.actor!, patientId, bloodType);
  else {
    await execProc(PROC_PATIENT_RECORD_BLOOD_TYPE, {
      ...actor(req),
      id_paciente: { type: sql.Int, value: patientId },
      tipo_sangre: { type: sql.VarChar(3), value: bloodType },
    });
  }
  res.json(await readProfile(req, patientId));
});

// PATCH /api/me/profile: the patient edits phone and gender (D-63, D-64); a guardian does not edit a minor's, that goes through reception xd
healthRouter.patch('/me/profile', requirePatient, async (req, res) => {
  const patientId = subject(req);
  const b = bodyOf(req.body) as Partial<Record<keyof UpdateContactRequest, unknown>>;
  const changePhone = 'phone' in b;
  const changeGender = 'gender' in b;
  if (!changePhone && !changeGender) throw new AppError('VALIDATION_ERROR');
  let phone: string | null = null;
  if (changePhone && b.phone !== null) {
    phone = text(b.phone, 20);
    if (!PHONE.test(phone)) throw new AppError('VALIDATION_ERROR');
  }
  let gender: PatientGender | null = null;
  if (changeGender && b.gender !== null) {
    if (typeof b.gender !== 'string' || !(GENDERS as string[]).includes(b.gender)) throw new AppError('VALIDATION_ERROR');
    gender = b.gender as PatientGender;
  }
  if (config.useMocks) {
    mock.updateContact(req.actor!, patientId, { ...(changePhone ? { phone } : {}), ...(changeGender ? { gender } : {}) });
  } else {
    await execProc(PROC_PATIENT_UPDATE_CONTACT, {
      ...actor(req),
      id_paciente: { type: sql.Int, value: patientId },
      telefono: { type: sql.VarChar(100), value: phone },
      genero: { type: sql.VarChar(100), value: gender },
      cambiar_telefono: { type: sql.Bit, value: changePhone },
      cambiar_genero: { type: sql.Bit, value: changeGender },
    });
  }
  res.json(await readProfile(req, patientId));
});

healthRouter.use(onBadPathEncoding);
