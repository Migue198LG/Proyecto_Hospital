// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory «Mis menores» for USE_MOCKS=true (routes/minors.ts): the same rules as 034_menores_tutor.sql (add by CURP, reject an adult or a minor of another
// guardian, relink only by the earlier guardian, unlink only by the active guardian). It also updates the mock session's patients, as the database session does.
// Never used with a database. xd
import type { LinkMinorRequest, LinkMinorResponse, MinorItem, PatientGender } from '../shared/contract.js';
import { AppError } from './errors.js';
import { mockAccountPatients, setMockAccountPatients } from './identityMock.js';
import * as mocks from './mocks.js';

interface MockMinor {
  patientId: number;
  names: string;
  lastName1: string;
  lastName2: string | null;
  birthDate: string;
  gender: PatientGender | null;
  curp: string;
  ownAccount: boolean;
  /** Active link: the guardian's account, its relationship and when; null without an active link */
  link: { accountId: number; guardianName: string; relationship: string; linkedAt: string } | null;
  /** Accounts that unlinked this person before: only they may relink (D-67) */
  unlinkedBy: Set<number>;
}

let nextId = 900;
let minors: MockMinor[] = [];

// Writes or refreshes the card of a minor in the single patient list: name, CURP, own account flag and the active guardian xd
function publish(m: MockMinor): void {
  mocks.addDemoPatient({
    id: m.patientId, name: fullName(m), birthDate: m.birthDate, curp: m.curp, gender: m.gender, hasAccount: m.ownAccount, origin: 'minors',
    guardian: m.link ? { accountId: m.link.accountId, name: m.link.guardianName, relationship: m.link.relationship } : null,
  });
}

// Patient 2 is the demo minor of account 1 (as in identityMock); one more minor has an active link with another guardian, and one was unlinked by account 1 xd
function seed(): void {
  nextId = 900;
  minors = [
    { patientId: 2, names: 'Paciente Demo', lastName1: 'Menor', lastName2: null, birthDate: '2018-03-10', gender: 'male', curp: 'DEME180310HDFMNR02', ownAccount: false,
      link: { accountId: 1, guardianName: 'Paciente Demo Adulto', relationship: 'Madre', linkedAt: '2026-01-10T09:00:00.000-06:00' }, unlinkedBy: new Set() },
    { patientId: 4, names: 'Sofía', lastName1: 'Ruiz', lastName2: 'Arriaga', birthDate: '2015-08-08', gender: 'female', curp: 'RUAS150808MDFZRF07', ownAccount: false,
      link: { accountId: 99, guardianName: 'Tutor Demo Noventa y Nueve', relationship: 'Padre', linkedAt: '2026-02-01T09:00:00.000-06:00' }, unlinkedBy: new Set() },
    { patientId: 5, names: 'Diego', lastName1: 'Demo', lastName2: null, birthDate: '2012-03-05', gender: 'male', curp: 'DEMD120305HDFMRG04', ownAccount: false,
      link: null, unlinkedBy: new Set([1]) },
    { patientId: 3, names: 'Paciente Demo', lastName1: 'Inactivo', lastName2: null, birthDate: '1985-01-01', gender: null, curp: 'DEMI850101HDFMNC03', ownAccount: true,
      link: null, unlinkedBy: new Set() },
  ];
  // Block 5: the minors are on the single patient list of mocks.ts (patients 2 and 3 already are: the base list keeps them) xd
  mocks.removeDemoPatientsOf('minors');
  for (const m of minors) publish(m);
}
seed();

export function resetMinorsMock(): void {
  seed();
}

// Mexico City has no daylight saving time since 2022: the local date is UTC - 6 h xd
function today(): string {
  return new Date(Date.now() - 6 * 3_600_000).toISOString().slice(0, 10);
}
export function ageOn(birthDate: string, on = today()): number {
  const [by, bm, bd] = birthDate.split('-').map(Number);
  const [y, m, d] = on.split('-').map(Number);
  return y! - by! - (m! < bm! || (m === bm && d! < bd!) ? 1 : 0);
}
function fullName(m: MockMinor): string {
  return [m.names, m.lastName1, m.lastName2].filter(Boolean).join(' ');
}

async function syncSession(accountId: number): Promise<void> {
  const own = (await mockAccountPatients(accountId)).filter((p) => p.isOwn);
  const linked = minors.filter((m) => m.link?.accountId === accountId)
    .map((m) => ({ patientId: m.patientId, name: fullName(m), birthDate: m.birthDate, isOwn: false, isMinor: ageOn(m.birthDate) < 18 }));
  await setMockAccountPatients(accountId, [...own, ...linked]);
}

// True for a minor record of the single patient list (block 5: a query over mocks.ts; it was a lookup in this mock's own array, used with isMockPatientRecord by the
// temporary-password route to tell a record without an account from an id that does not exist) xd
export function isMockMinorRecord(patientId: number): boolean {
  const c = mocks.findPatientCard(patientId);
  return c !== undefined && ageOn(c.birthDate) < 18;
}

// True when the account is the active guardian of at least one record: reception cannot deactivate it (D-125) xd
export function isActiveGuardianAccount(accountId: number): boolean {
  return minors.some((m) => m.link?.accountId === accountId);
}

export function listMinors(accountId: number): MinorItem[] {
  return minors.filter((m) => m.link?.accountId === accountId)
    .sort((a, b) => b.birthDate.localeCompare(a.birthDate) || a.patientId - b.patientId)
    .map((m) => ({
      patientId: m.patientId, names: m.names, lastName1: m.lastName1, lastName2: m.lastName2, birthDate: m.birthDate, gender: m.gender, curp: m.curp,
      relationship: m.link!.relationship, linkedAt: m.link!.linkedAt, age: ageOn(m.birthDate), canBook: ageOn(m.birthDate) < 18,
    }));
}

export async function linkMinor(accountId: number, r: Required<Omit<LinkMinorRequest, 'lastName2'>> & { lastName2: string | null }): Promise<LinkMinorResponse> {
  if (r.birthDate > today()) throw new AppError('MINOR_INVALID');
  if (ageOn(r.birthDate) >= 18) throw new AppError('MINOR_ADULT');
  let m = minors.find((x) => x.curp === r.curp);
  let created = false;
  if (!m) {
    m = { patientId: nextId++, names: r.names, lastName1: r.lastName1, lastName2: r.lastName2, birthDate: r.birthDate, gender: r.gender, curp: r.curp, ownAccount: false, link: null, unlinkedBy: new Set() };
    minors.push(m);
    created = true;
  } else {
    if (m.link?.accountId === accountId) throw new AppError('MINOR_ALREADY_LINKED');
    if (m.link) throw new AppError('MINOR_OTHER_GUARDIAN');
    if (m.ownAccount || !m.unlinkedBy.has(accountId)) throw new AppError('MINOR_NOT_LINKABLE');
    if (m.birthDate !== r.birthDate) throw new AppError('MINOR_BIRTH_MISMATCH');
    if (ageOn(m.birthDate) >= 18) throw new AppError('MINOR_ADULT');
  }
  const own = (await mockAccountPatients(accountId)).find((p) => p.isOwn);
  m.link = { accountId, guardianName: own?.name ?? 'Tutor', relationship: r.relationship, linkedAt: new Date().toISOString() };
  publish(m);
  await syncSession(accountId);
  return { patientId: m.patientId, created, names: m.names, lastName1: m.lastName1, lastName2: m.lastName2, birthDate: m.birthDate, relationship: r.relationship };
}

export async function unlinkMinor(accountId: number, patientId: number): Promise<{ patientId: number; unlinkedAt: string }> {
  const m = minors.find((x) => x.patientId === patientId && x.link?.accountId === accountId);
  if (!m) throw new AppError('MINOR_NOT_LINKED');
  m.link = null;
  m.unlinkedBy.add(accountId);
  publish(m);
  await syncSession(accountId);
  return { patientId, unlinkedAt: new Date().toISOString() };
}

// 042 (D-124, D-67): reception registers a minor under an existing guardian. The order is the procedure's: the minor's data (51250, 51251), then the guardian (the callback throws
// PATIENT_RECORD_NOT_FOUND or GUARDIAN_NOT_ELIGIBLE), then the CURP (an active link is 51252, an existing record without one is 51065: reception never relinks here). The minor has no account
export async function registerMinorByReception(
  r: Required<Omit<LinkMinorRequest, 'lastName2'>> & { lastName2: string | null },
  resolveGuardian: () => Promise<{ accountId: number; name: string }>,
): Promise<{ patientId: number; fullName: string; guardianId: number; guardianName: string }> {
  if (r.birthDate > today()) throw new AppError('MINOR_INVALID');
  if (ageOn(r.birthDate) >= 18) throw new AppError('MINOR_ADULT');
  const guardian = await resolveGuardian();
  const known = mocks.allPatientCards().find((c) => c.curp === r.curp);
  if (known) throw new AppError(known.guardian ? 'MINOR_OTHER_GUARDIAN' : 'PATIENT_ALREADY_REGISTERED');
  const m: MockMinor = {
    patientId: nextId++, names: r.names, lastName1: r.lastName1, lastName2: r.lastName2, birthDate: r.birthDate, gender: r.gender, curp: r.curp, ownAccount: false,
    link: { accountId: guardian.accountId, guardianName: guardian.name, relationship: r.relationship, linkedAt: new Date().toISOString() }, unlinkedBy: new Set(),
  };
  minors.push(m);
  publish(m);
  await syncSession(guardian.accountId);
  return { patientId: m.patientId, fullName: fullName(m), guardianId: guardian.accountId, guardianName: guardian.name };
}
