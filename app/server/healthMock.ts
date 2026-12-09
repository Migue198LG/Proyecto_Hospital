// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory health profile of the patient for USE_MOCKS=true (routes/healthProfile.ts): the same rules as 028_perfil_alta_paciente.sql (labels by reporter,
// withdrawal with a reason, nothing deleted, the guardian declares only until 18). Never used with a database. xd
import type { HealthAllergy, HealthCondition, HealthMeasurement, HealthProfile, PatientGender } from '../shared/contract.js';
import { AppError } from './errors.js';
import type { Actor } from './identity.js';

interface MockAllergy extends HealthAllergy {
  patientId: number;
}
interface MockMeasurement extends HealthMeasurement {
  patientId: number;
}
interface Contact {
  phone: string | null;
  gender: PatientGender | null;
}

const T0 = '2026-01-10T09:00:00.000-06:00';
let nextAllergyId = 500;
let allergies: MockAllergy[] = [];
let measurements: MockMeasurement[] = [];
let contacts = new Map<number, Contact>();
let conditions: Array<HealthCondition & { patientId: number }> = [];
// Name of the doctor who recorded a clinician allergy (the doctor's record shows it, 041); kept apart so HealthAllergy keeps its shape xd
let authors = new Map<number, string>();

// Fictional starting state of patient 1 (the adult demo patient): one allergy and one measurement recorded by a doctor, one previous condition xd
function seed(): void {
  nextAllergyId = 500;
  allergies = [{ patientId: 1, allergyId: 400, description: 'Sulfas', source: 'clinician', reportedBy: 'doctor', recordedAt: T0, active: true, deactivatedAt: null, deactivationReason: null, withdrawable: false }];
  measurements = [{ patientId: 1, heightCm: 172, weightKg: 70, source: 'clinician', reportedBy: 'doctor', recordedAt: T0 }];
  contacts = new Map();
  authors = new Map([[400, 'Dr. Demo Uno']]);
  conditions = [{ patientId: 1, description: 'Hipertensión', recordedBy: 'Dr. Demo Uno', recordedAt: T0, active: true }];
}
seed();

export function resetHealthMock(): void {
  seed();
}

// What the session says about the subject: the patient's own record, or a linked minor under 18 (the session lists only linked patients) xd
function entryOf(actor: Actor, patientId: number) {
  const e = actor.patients.find((p) => p.patientId === patientId);
  if (!e) throw new AppError('PATIENT_ACCESS_DENIED');
  return e;
}
const canReport = (actor: Actor, patientId: number) => {
  const e = entryOf(actor, patientId);
  return e.isOwn || e.isMinor;
};
function assertReport(actor: Actor, patientId: number): void {
  if (!canReport(actor, patientId)) throw new AppError('HEALTH_REPORT_NOT_ALLOWED');
}

export function getProfile(actor: Actor, patientId: number): HealthProfile {
  const e = entryOf(actor, patientId);
  const can = e.isOwn || e.isMinor;
  const contact = contacts.get(patientId) ?? { phone: null, gender: null };
  const mine = allergies.filter((a) => a.patientId === patientId);
  const ms = measurements.filter((m) => m.patientId === patientId).slice().reverse();
  const strip = <T extends { patientId: number }>({ patientId: _p, ...rest }: T) => rest;
  return {
    patientId,
    isOwn: e.isOwn,
    canReport: can,
    phone: contact.phone,
    gender: contact.gender,
    bloodType: null,
    allergiesStatus: mine.length > 0 ? 'recorded' : 'unknown',
    currentHeight: null,
    currentWeight: null,
    measurements: ms.map((m) => strip(m)),
    allergies: mine.slice().reverse().map((a) => ({ ...strip(a), withdrawable: a.source === 'self_reported' && a.active && can })),
    conditions: conditions.filter((c) => c.patientId === patientId).map((c) => strip(c)),
  };
}

const reporter = (actor: Actor, patientId: number) => (entryOf(actor, patientId).isOwn ? ('patient' as const) : ('guardian' as const));

export function updateContact(actor: Actor, patientId: number, change: { phone?: string | null; gender?: PatientGender | null }): Contact {
  if (!entryOf(actor, patientId).isOwn) throw new AppError('HEALTH_REPORT_NOT_ALLOWED');
  const c = { ...(contacts.get(patientId) ?? { phone: null, gender: null }) };
  if ('phone' in change) c.phone = change.phone ?? null;
  if ('gender' in change) c.gender = change.gender ?? null;
  contacts.set(patientId, c);
  return c;
}

export function reportMeasurement(actor: Actor, patientId: number, heightCm: number | null, weightKg: number | null): void {
  entryOf(actor, patientId);
  assertReport(actor, patientId);
  measurements.push({ patientId, heightCm, weightKg, source: 'self_reported', reportedBy: reporter(actor, patientId), recordedAt: new Date().toISOString() });
}

export function addAllergy(actor: Actor, patientId: number, description: string): number {
  entryOf(actor, patientId);
  assertReport(actor, patientId);
  const key = description.normalize('NFD').replace(/\p{Diacritic}/gu, '').toLowerCase();
  if (allergies.some((a) => a.patientId === patientId && a.active && a.description.normalize('NFD').replace(/\p{Diacritic}/gu, '').toLowerCase() === key)) throw new AppError('VALIDATION_ERROR');
  nextAllergyId += 1;
  allergies.push({ patientId, allergyId: nextAllergyId, description, source: 'self_reported', reportedBy: reporter(actor, patientId), recordedAt: new Date().toISOString(), active: true, deactivatedAt: null, deactivationReason: null, withdrawable: true });
  return nextAllergyId;
}

export function withdrawAllergy(actor: Actor, patientId: number, allergyId: number, reason: string): { allergyId: number; deactivatedAt: string } {
  entryOf(actor, patientId);
  assertReport(actor, patientId);
  const a = allergies.find((x) => x.allergyId === allergyId && x.patientId === patientId);
  if (!a) throw new AppError('ALLERGY_NOT_FOUND');
  if (a.source !== 'self_reported' || !a.active) throw new AppError('ALLERGY_NOT_WITHDRAWABLE');
  a.active = false;
  a.deactivatedAt = new Date().toISOString();
  a.deactivationReason = reason;
  return { allergyId, deactivatedAt: a.deactivatedAt };
}

// D-120 (041): the allergies a consultation adds enter the record as new clinician entries; the earlier ones, from the patient or a doctor, stay xd
export function addClinicianAllergies(patientId: number, descriptions: string[], doctorName: string, atMs: number): void {
  for (const description of descriptions) {
    nextAllergyId += 1;
    allergies.push({ patientId, allergyId: nextAllergyId, description, source: 'clinician', reportedBy: 'doctor', recordedAt: new Date(atMs).toISOString(), active: true, deactivatedAt: null, deactivationReason: null, withdrawable: false });
    authors.set(nextAllergyId, doctorName);
  }
}

// What a doctor with an open window reads of a patient's health (041, usp_expediente_doctor set 2): active allergies with who recorded them, the measurements and the conditions xd
export function recordOf(patientId: number): {
  allergyState: 'unknown' | 'none_known' | 'recorded';
  allergies: Array<{ lineNumber: number; description: string; source: 'self_reported' | 'clinician'; reportedBy: MockAllergy['reportedBy']; recordedAt: string; recordedBy: string | null; active: boolean }>;
  measurements: HealthMeasurement[];
  conditions: HealthCondition[];
} {
  // Every allergy with its flag, as set 2 of usp_expediente_doctor (a withdrawn one comes with active = 0); the mock keeps no stored 'none_known' state xd
  const mine = allergies.filter((a) => a.patientId === patientId);
  const strip = <T extends { patientId: number }>({ patientId: _p, ...rest }: T) => rest;
  return {
    allergyState: mine.some((a) => a.active) ? 'recorded' : 'unknown',
    allergies: mine.map((a, i) => ({ lineNumber: i + 1, description: a.description, source: a.source, reportedBy: a.reportedBy, recordedAt: a.recordedAt, recordedBy: a.source === 'clinician' ? authors.get(a.allergyId) ?? null : null, active: a.active })),
    measurements: measurements.filter((m) => m.patientId === patientId).slice().reverse().map((m) => strip(m)),
    conditions: conditions.filter((c) => c.patientId === patientId).map((c) => strip(c)),
  };
}
