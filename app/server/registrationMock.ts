// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory registration of people for USE_MOCKS=true (routes/registration.ts): the same errors and order of checks as 016_registro_personas.sql, with
// fictional existing records. It never creates a session or a real account; the SQL test covers the account itself. Never used with a database. xd
import { AppError } from './errors.js';

// Existing fictional records that a registration can clash with (the database answers these with 51060, 51061, 51062 and 51063/51065) xd
export const MOCK_CURP_WITH_ACCOUNT = 'PADA900515HDFRRN01';
export const MOCK_CURP_FORMER_MINOR = 'FOMA050101HDFRRN03';
export const MOCK_CURP_LINKED_MINOR = 'PADM180310HDFRRN05';
export const MOCK_CURP_WITHOUT_ACCOUNT = 'SINC850101HDFRRN02';
export const MOCK_EMAIL_TAKEN = 'paciente.demo@correo.demo';

const curps = new Set<string>();
const emails = new Set<string>();
const staffKeys = new Set<string>();
const patientIds = new Set<number>(); // every patient this mock creates, with or without an account xd
let nextId = 1000;
const counters: Record<string, number> = {};

export function resetRegistrationMock(): void {
  curps.clear();
  emails.clear();
  staffKeys.clear();
  patientIds.clear();
  nextId = 1000;
  for (const k of Object.keys(counters)) delete counters[k];
}

// Age in whole years on the local date (the hospital works at -06:00) xd
export function ageOn(birthDate: string, now = new Date()): number {
  const today = new Date(now.getTime() - 6 * 3600 * 1000).toISOString().slice(0, 10);
  const [by, bm, bd] = birthDate.split('-').map(Number) as [number, number, number];
  const [ty, tm, td] = today.split('-').map(Number) as [number, number, number];
  return ty - by - (tm < bm || (tm === bm && td < bd) ? 1 : 0);
}

export interface MockPatientInput {
  curp: string;
  birthDate: string;
  email: string | null;
}

// Self-registration: the order of 51060, 51061, 51062, 51063 and 51078 follows the procedure (CURP first, D-60) xd
export function registerPatientSelf(p: MockPatientInput): void {
  if (ageOn(p.birthDate) < 18) throw new AppError('REGISTRATION_UNDER_18');
  if (p.curp === MOCK_CURP_WITH_ACCOUNT || curps.has(p.curp)) throw new AppError('CURP_TAKEN');
  if (p.curp === MOCK_CURP_FORMER_MINOR) throw new AppError('CURP_FORMER_LINKED_MINOR');
  if (p.curp === MOCK_CURP_LINKED_MINOR) throw new AppError('REGISTRATION_UNDER_18');
  if (p.curp === MOCK_CURP_WITHOUT_ACCOUNT) throw new AppError('CURP_RECORD_WITHOUT_ACCOUNT');
  if (p.email === MOCK_EMAIL_TAKEN || (p.email && emails.has(p.email))) throw new AppError('EMAIL_TAKEN');
  curps.add(p.curp);
  if (p.email) emails.add(p.email);
}

// Reception: an existing record is 51060 (account), 51061 (former minor) or 51065 (registered by reception); then the e-mail xd
// emailTaken: an access e-mail that only the identity mock knows (a seeded or changed login), checked at the same step as the database's 51078, so a rejection
// writes nothing here and a retry with another e-mail succeeds, as the single transaction of 033 does xd
export function registerPatientByReception(actorRole: string, p: MockPatientInput, fullName: string, emailTaken: (email: string) => boolean = () => false): { patientId: number; accountId: number | null; hasAccount: boolean; fullName: string } {
  if (actorRole !== 'receptionist') throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  if (ageOn(p.birthDate) < 18) throw new AppError('REGISTRATION_UNDER_18');
  if (p.curp === MOCK_CURP_WITH_ACCOUNT) throw new AppError('CURP_TAKEN');
  if (p.curp === MOCK_CURP_FORMER_MINOR) throw new AppError('CURP_FORMER_LINKED_MINOR');
  if (p.curp === MOCK_CURP_WITHOUT_ACCOUNT || p.curp === MOCK_CURP_LINKED_MINOR || curps.has(p.curp)) throw new AppError('PATIENT_ALREADY_REGISTERED');
  if (p.email && (p.email === MOCK_EMAIL_TAKEN || emails.has(p.email) || emailTaken(p.email))) throw new AppError('EMAIL_TAKEN');
  curps.add(p.curp);
  if (p.email) emails.add(p.email);
  nextId += 1;
  patientIds.add(nextId);
  return { patientId: nextId, accountId: p.email ? nextId + 5000 : null, hasAccount: p.email !== null, fullName };
}

// True for a patient record this mock created (with or without an account). The temporary-password route combines it with isMockMinorRecord to tell
// a record without an account from an id that does not exist; block 5 replaces both helpers with one patient list xd
export function isMockPatientRecord(patientId: number): boolean {
  return patientIds.has(patientId);
}

// Staff accounts: reception creates doctors, receptionists and cashiers; the administrator only receptionists (D-35, D-47) xd
export function registerStaff(actorRole: string, targetRole: 'receptionist' | 'cashier', d: { curp: string; employeeNumber: string }, fullName: string): { employeeId: number; accountId: number; role: 'receptionist' | 'cashier'; identifier: string; fullName: string } {
  if (!(actorRole === 'receptionist' || (actorRole === 'administrator' && targetRole === 'receptionist'))) throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  const keys = [`c:${d.curp}`, `n:${d.employeeNumber}`];
  if (keys.some((k) => staffKeys.has(k))) throw new AppError('STAFF_DUPLICATE');
  keys.forEach((k) => staffKeys.add(k));
  nextId += 1;
  const prefix = targetRole === 'receptionist' ? 'REC' : 'CAJ';
  counters[prefix] = (counters[prefix] ?? 100) + 1;
  return { employeeId: nextId, accountId: nextId + 5000, role: targetRole, identifier: `${prefix}-${String(counters[prefix]).padStart(5, '0')}`, fullName };
}

// Technician: no account; the laboratory is general or an active specialty other than general medicine (D-84; REC-38) xd
export function registerTechnician(
  actorRole: string,
  d: { curp: string; employeeNumber: string; laboratory: 'general' | 'specialty'; specialtyId: number | null; specialties: Array<{ id: number; code: string; name: string }> },
  fullName: string,
): { employeeId: number; fullName: string; employeeNumber: string; laboratoryId: number | null; laboratory: string; active: boolean } {
  if (actorRole !== 'receptionist') throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  if (!((d.laboratory === 'specialty' && d.specialtyId !== null) || (d.laboratory === 'general' && d.specialtyId === null))) throw new AppError('TECHNICIAN_LABORATORY_INVALID');
  let laboratory = 'Laboratorio de Servicios generales';
  if (d.laboratory === 'specialty') {
    const s = d.specialties.find((x) => x.id === d.specialtyId);
    if (!s || s.code === 'MGE') throw new AppError('TECHNICIAN_LABORATORY_INVALID');
    laboratory = `Laboratorio de ${s.name}`;
  }
  const keys = [`c:${d.curp}`, `n:${d.employeeNumber}`];
  if (keys.some((k) => staffKeys.has(k))) throw new AppError('STAFF_DUPLICATE');
  keys.forEach((k) => staffKeys.add(k));
  nextId += 1;
  return { employeeId: nextId, fullName, employeeNumber: d.employeeNumber, laboratoryId: d.laboratory === 'specialty' ? d.specialtyId : null, laboratory, active: true };
}
