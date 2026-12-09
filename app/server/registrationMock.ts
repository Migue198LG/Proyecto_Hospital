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
const accountCurps = new Set<string>(); // CURPs of the records this mock created WITH an account, or whose former minor activated one (041) xd
const emails = new Set<string>();
const staffKeys = new Set<string>();
const patientIds = new Set<number>(); // every patient this mock creates, with or without an account xd
let nextId = 1000;
const counters: Record<string, number> = {};

// 041: the patient records the portal enabling and the former-minor lookup read. Two are seeded: an adult that reception registered without an account (MOCK_CURP_WITHOUT_ACCOUNT,
// patient 7) and a former minor who turned 18 and has not activated (MOCK_CURP_FORMER_MINOR, patient 8). Block 5 replaces this map with the single patient list of the mocks xd
export interface MockPatientRecord {
  patientId: number;
  fullName: string;
  birthDate: string;
  curp: string;
  hasAccount: boolean;
  /** The record had an active guardian link before turning 18 (D-68) */
  hadGuardian: boolean;
}
const records = new Map<number, MockPatientRecord>();
export const MOCK_FORMER_MINOR_NAME = 'Fabiola Montes Aguirre';
export const MOCK_FORMER_MINOR_BIRTH = '2005-01-01';

function seedRecords(): void {
  records.clear();
  records.set(7, { patientId: 7, fullName: 'Paciente Demo Sin Cuenta', birthDate: '1985-01-01', curp: MOCK_CURP_WITHOUT_ACCOUNT, hasAccount: false, hadGuardian: false });
  records.set(8, { patientId: 8, fullName: MOCK_FORMER_MINOR_NAME, birthDate: MOCK_FORMER_MINOR_BIRTH, curp: MOCK_CURP_FORMER_MINOR, hasAccount: false, hadGuardian: true });
  patientIds.add(7);
  patientIds.add(8);
}

export function resetRegistrationMock(): void {
  curps.clear();
  accountCurps.clear();
  emails.clear();
  staffKeys.clear();
  patientIds.clear();
  nextId = 1000;
  for (const k of Object.keys(counters)) delete counters[k];
  seedRecords();
}
seedRecords();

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
  // 51060 only for a CURP that has an account; a record reception created without one answers 51063 (D-137), like the database xd
  if (p.curp === MOCK_CURP_WITH_ACCOUNT || accountCurps.has(p.curp)) throw new AppError('CURP_TAKEN');
  if (p.curp === MOCK_CURP_FORMER_MINOR) throw new AppError('CURP_FORMER_LINKED_MINOR');
  if (p.curp === MOCK_CURP_LINKED_MINOR) throw new AppError('REGISTRATION_UNDER_18');
  if (p.curp === MOCK_CURP_WITHOUT_ACCOUNT || curps.has(p.curp)) throw new AppError('CURP_RECORD_WITHOUT_ACCOUNT');
  if (p.email === MOCK_EMAIL_TAKEN || (p.email && emails.has(p.email))) throw new AppError('EMAIL_TAKEN');
  curps.add(p.curp);
  accountCurps.add(p.curp);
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
  if (p.email) {
    emails.add(p.email);
    accountCurps.add(p.curp);
  }
  nextId += 1;
  patientIds.add(nextId);
  records.set(nextId, { patientId: nextId, fullName, birthDate: p.birthDate, curp: p.curp, hasAccount: p.email !== null, hadGuardian: false });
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

// ---- 041 (block 4): "Active su cuenta" of a former minor and the portal enabling by reception xd

export type FormerMinorOutcome = 'no_record' | 'account_exists' | 'under_18' | 'never_linked' | 'eligible';

// usp_consultar_exmenor: the outcomes of D-68 in this order. eligible also gives the locked name and birth date xd
export function lookupFormerMinor(curp: string): { outcome: FormerMinorOutcome; fullName?: string; birthDate?: string } {
  const known = curp === MOCK_CURP_WITH_ACCOUNT || curp === MOCK_CURP_FORMER_MINOR || curp === MOCK_CURP_LINKED_MINOR || curp === MOCK_CURP_WITHOUT_ACCOUNT || curps.has(curp);
  if (!known) return { outcome: 'no_record' };
  if (curp === MOCK_CURP_WITH_ACCOUNT || accountCurps.has(curp)) return { outcome: 'account_exists' };
  if (curp === MOCK_CURP_LINKED_MINOR) return { outcome: 'under_18' };
  if (curp !== MOCK_CURP_FORMER_MINOR) return { outcome: 'never_linked' };
  return { outcome: 'eligible', fullName: MOCK_FORMER_MINOR_NAME, birthDate: MOCK_FORMER_MINOR_BIRTH };
}

// usp_activar_cuenta_exmenor: re-checks inside the "transaction" (51308 when it is no longer eligible), then the e-mail (51078); the account is created by the route through
// identityMock.addCreatedPatientAccount, with the person's own password (no forced change). emailTaken covers the e-mails only the identity mock knows xd
export function activateFormerMinor(curp: string, email: string, emailTaken: (email: string) => boolean = () => false): MockPatientRecord {
  if (lookupFormerMinor(curp).outcome !== 'eligible') throw new AppError('FORMER_MINOR_NOT_ELIGIBLE');
  if (email === MOCK_EMAIL_TAKEN || emails.has(email) || emailTaken(email)) throw new AppError('EMAIL_TAKEN');
  const rec = [...records.values()].find((r) => r.curp === curp)!;
  rec.hasAccount = true;
  curps.add(curp);
  accountCurps.add(curp);
  emails.add(email);
  return rec;
}

export function findPatientRecord(patientId: number): MockPatientRecord | undefined {
  return records.get(patientId);
}

// True when the e-mail was used by a record this mock created or activated (the identity mock is asked separately) xd
export function emailUsed(email: string): boolean {
  return email === MOCK_EMAIL_TAKEN || emails.has(email);
}

// After reception enabled the portal of a record: it now has an account and its e-mail is used xd
export function markPortalEnabled(patientId: number, email: string): void {
  const rec = records.get(patientId);
  if (rec) {
    rec.hasAccount = true;
    accountCurps.add(rec.curp);
  }
  emails.add(email);
}
