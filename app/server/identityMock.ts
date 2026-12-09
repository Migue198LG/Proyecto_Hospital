// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory implementation of the identity service for USE_MOCKS=true: fictional accounts and sessions that follow the same rules as the
// stored procedures (revocation, compare-and-set of the password hash, role matrix of the account states). Never used with a database. xd
import type { AccountStateResponse, ReceptionistAccountItem, Role, SessionPatient, StaffListItem } from '../shared/contract.js';
import { config } from './config.js';
import { AppError } from './errors.js';
import type { Actor, Credential, SessionCheck } from './identity.js';
import { resetOwnChangeLimiter } from './ownChangeLimiter.js';
import { hashPassword } from './password.js';

// Fictional demo password of every mock account; documented in app/README.md. It only works with USE_MOCKS=true and is not a secret xd
export const MOCK_PASSWORD = 'demo-hospital-2026';

interface MockAccount {
  id: number;
  role: Role;
  access: string; // login e-mail (patients) or institutional identifier (staff), as stored xd
  identifier: string | null;
  displayName: string;
  active: boolean;
  patientId: number | null;
  employeeId: number | null;
  doctorId: number | null;
  patients: SessionPatient[];
  contactEmail: string | null;
  phone: string | null;
  createdAt: string;
  deactivatedAt: string | null;
  reactivatedAt: string | null;
  hash: string;
  mustChange: boolean; // D-150: password set by someone else, not yet changed by its owner xd
  curp?: string; // patient accounts created in this process (041, GET /api/me); the seeds read theirs from SEED_CURP xd
}

interface MockSession {
  accountId: number;
  last: number;
  revoked: boolean;
  expiresAt: number | null;
}

const minor: SessionPatient = { patientId: 2, name: 'Paciente Demo Menor', birthDate: '2018-03-10', isOwn: false, isMinor: true };
const seeds: Array<Omit<MockAccount, 'hash' | 'mustChange' | 'contactEmail' | 'phone' | 'createdAt' | 'deactivatedAt' | 'reactivatedAt'>> = [
  { id: 1, role: 'patient', access: 'paciente.demo@correo.demo', identifier: null, displayName: 'Paciente Demo', active: true, patientId: 1, employeeId: null, doctorId: null,
    patients: [{ patientId: 1, name: 'Paciente Demo Adulto', birthDate: '1990-05-15', isOwn: true, isMinor: false }, minor] },
  { id: 2, role: 'patient', access: 'otro.demo@correo.demo', identifier: null, displayName: 'Paciente Demo Inactivo', active: true, patientId: 3, employeeId: null, doctorId: null,
    patients: [{ patientId: 3, name: 'Paciente Demo Inactivo', birthDate: '1985-01-01', isOwn: true, isMinor: false }] },
  { id: 3, role: 'receptionist', access: 'REC-00001', identifier: 'REC-00001', displayName: 'Recepción Demo', active: true, patientId: null, employeeId: 1, doctorId: null, patients: [] },
  { id: 4, role: 'doctor', access: 'DOC-MGE-00001', identifier: 'DOC-MGE-00001', displayName: 'Dr. Demo Uno', active: true, patientId: null, employeeId: 2, doctorId: 1, patients: [] },
  { id: 5, role: 'cashier', access: 'CAJ-00001', identifier: 'CAJ-00001', displayName: 'Caja Demo', active: true, patientId: null, employeeId: 3, doctorId: null, patients: [] },
  { id: 6, role: 'administrator', access: 'ADM-00001', identifier: 'ADM-00001', displayName: 'Administración Demo', active: true, patientId: null, employeeId: 4, doctorId: null, patients: [] },
  { id: 7, role: 'receptionist', access: 'REC-00002', identifier: 'REC-00002', displayName: 'Recepción Demo Dos', active: true, patientId: null, employeeId: 5, doctorId: null, patients: [] },
  { id: 8, role: 'receptionist', access: 'REC-00003', identifier: 'REC-00003', displayName: 'Recepción Demo Inactiva', active: false, patientId: null, employeeId: 6, doctorId: null, patients: [] },
  { id: 9, role: 'cashier', access: 'CAJ-00002', identifier: 'CAJ-00002', displayName: 'Caja Demo Dos', active: true, patientId: null, employeeId: 7, doctorId: null, patients: [] },
];

let accounts: Promise<MockAccount[]> | undefined;
const sessions = new Map<string, MockSession>();

// Hashes are calculated once, at first use, with the same Argon2id parameters as the real ones xd
// The promise is memoized, so concurrent first requests share one initialization and one hash (Codex review of PR 9) xd
function load(): Promise<MockAccount[]> {
  accounts ??= hashPassword(MOCK_PASSWORD).then((hash) =>
    seeds.map((s) => ({
      ...s, hash, mustChange: false, contactEmail: null, phone: null, createdAt: '2026-01-01T00:00:00.000-06:00',
      deactivatedAt: s.active ? null : '2026-06-01T00:00:00.000-06:00', reactivatedAt: null,
    })),
  );
  return accounts;
}

const keyOf = (tokenHash: Buffer) => tokenHash.toString('hex');
// NFKC stands in for the database collation, which also treats width variants as equal xd
const normalize = (access: string) => (access.includes('@') ? access.normalize('NFKC').trim().toLowerCase() : access.normalize('NFKC').trim().toUpperCase());

function toActor(a: MockAccount): Actor {
  return { accountId: a.id, role: a.role, identifier: a.identifier, displayName: a.displayName, patientId: a.patientId, employeeId: a.employeeId, doctorId: a.doctorId, patients: a.patients, mustChangePassword: a.mustChange };
}

// Valid, non revoked session of an active account; refreshes the activity when asked (same rules as usp_validar_sesion) xd
// With a check it also applies the network rule and the idle limit of the account's role group, in the database's order (D-134, D-135): unknown or
// revoked, then a staff session from outside (nothing is written), then deactivation, lifetime and idleness; the internal calls pass none xd
async function resolve(tokenHash: Buffer, check: SessionCheck | null, touch: boolean): Promise<{ account: MockAccount; session: MockSession }> {
  const all = await load();
  const s = sessions.get(keyOf(tokenHash));
  const account = s ? all.find((a) => a.id === s.accountId) : undefined;
  if (!s || !account || s.revoked) throw new AppError('SESSION_INVALID');
  if (check && account.role !== 'patient' && !check.insideHospitalNetwork) throw new AppError('OUTSIDE_HOSPITAL_NETWORK');
  const idleMinutes = check === null ? null : account.role === 'patient' ? check.patientIdleMinutes : check.staffIdleMinutes;
  const now = Date.now();
  // Absolute lifetime (SESSION_MAX_MINUTES) as in usp_validar_sesion: the cookie's Max-Age alone does not stop a replayed token xd
  if (!account.active || (s.expiresAt !== null && s.expiresAt <= now) || (idleMinutes !== null && s.last < now - idleMinutes * 60000)) {
    s.revoked = true;
    throw new AppError('SESSION_INVALID');
  }
  if (touch) s.last = now;
  return { account, session: s };
}

function revokeAll(accountId: number, except?: MockSession): number {
  let n = 0;
  for (const s of sessions.values()) {
    if (s.accountId === accountId && !s.revoked && s !== except) {
      s.revoked = true;
      n += 1;
    }
  }
  return n;
}

// Test helper: forget every session and restore the seeded accounts xd
export function resetMockIdentity(): void {
  sessions.clear();
  accounts = undefined;
  failures.clear();
  resetOwnChangeLimiter();
  successes.length = 0;
  staffKeys.clear();
  doctorsWithAppointments.clear();
  registered.clear();
}

// Patients a mock account may act for, read and replaced by the minors mock (minorsMock.ts) when a minor is linked or unlinked; a new array
// is assigned each time so the seeds are never changed and resetMockIdentity restores them xd
export async function mockAccountPatients(accountId: number): Promise<SessionPatient[]> {
  return (await load()).find((a) => a.id === accountId)?.patients ?? [];
}
export async function setMockAccountPatients(accountId: number, patients: SessionPatient[]): Promise<void> {
  const a = (await load()).find((x) => x.id === accountId);
  if (a) a.patients = patients;
}

// Test helper: replaces the stored hash of an account (for example with the seeded placeholder marker) xd
export async function setMockHash(access: string, hash: string): Promise<void> {
  const a = (await load()).find((x) => normalize(x.access) === normalize(access));
  if (a) a.hash = hash;
}

// Failed sign-ins by normalized access value. A map with a key cap (like the registration limiter) instead of one array scanned on every sign-in, so
// anonymous failures with fresh values neither grow memory without limit nor slow every login (finding F10 of the security scan) xd
const failures = new Map<string, Array<{ ip: string | null; at: number; seq: number }>>();
const MAX_FAILURE_KEYS = 50000;
const successes: Array<{ accountId: number; seq: number }> = []; // sign-in successes end the streak of failures (D-103) xd
let seq = 0;

export async function getCredential(access: string): Promise<Credential | undefined> {
  const a = (await load()).find((x) => normalize(x.access) === normalize(access));
  return a ? { accountId: a.id, role: a.role, passwordHash: a.hash, isActive: a.active } : undefined;
}

export async function recordFailure(_accountId: number | null, access: string, ip: string | null): Promise<void> {
  const key = normalize(access);
  const list = failures.get(key) ?? [];
  list.push({ ip, at: Date.now(), seq: (seq += 1) });
  failures.delete(key);
  failures.set(key, list);
  if (failures.size > MAX_FAILURE_KEYS) failures.delete(evictableFailureKey(key));
}

// The key to evict when the map is full. First the least recently touched key with a single failure or whose newest failure is older than the lock
// duration (the lock starts at a failure, so it has ended); then one with fewer failures than the limit; only when every key may be locking does the
// least recently touched one go. Flooding the map with fresh values (one failure each) therefore drops those values, not the streak of a locked or
// partly locked value (D-103) xd
function evictableFailureKey(current: string): string {
  const { maxAttempts, windowMinutes } = config.loginThrottle;
  if (maxAttempts === null || windowMinutes === null) return failures.keys().next().value as string;
  const now = Date.now();
  let partial: string | undefined;
  for (const [k, list] of failures) {
    if (k === current) continue;
    if (list.length === 1 || now - list[list.length - 1]!.at >= windowMinutes * 60000) return k;
    if (partial === undefined && list.length < maxAttempts) partial = k;
  }
  return partial ?? (failures.keys().next().value as string);
}

// Stand-in for usp_clave_candado_acceso: the normalized value (NFKC plays the part of the collation) xd
export async function accessLockKey(access: string): Promise<string> {
  return normalize(access);
}

// Same rule as fn_bloqueo_acceso: the streak is every failure after the last success of the account the access resolves to (no time limit); the
// failure number k * maxAttempts locks the value for lockMinutes from its instant xd
export async function accessLockRemainingMs(access: string, maxAttempts: number, lockMinutes: number): Promise<number> {
  const key = normalize(access);
  const account = (await load()).find((x) => normalize(x.access) === key);
  const lastSuccess = Math.max(0, ...successes.filter((s) => s.accountId === account?.id).map((s) => s.seq));
  const streak = (failures.get(key) ?? []).filter((f) => f.seq > lastSuccess);
  if (streak.length < maxAttempts) return 0;
  const trigger = streak[Math.floor(streak.length / maxAttempts) * maxAttempts - 1]!;
  return Math.max(0, trigger.at + lockMinutes * 60000 - Date.now());
}

export async function startSession(accountId: number, verifiedHash: string, tokenHash: Buffer, _ip: string | null, maxMinutes: number | null, newHash: string | null): Promise<Actor> {
  const a = (await load()).find((x) => x.id === accountId);
  if (!a) throw new AppError('VALIDATION_ERROR');
  if (!a.active) throw new AppError('ACCOUNT_INACTIVE');
  if (a.hash !== verifiedHash) throw new AppError('PASSWORD_STALE');
  if (newHash) a.hash = newHash;
  const now = Date.now();
  successes.push({ accountId, seq: (seq += 1) });
  sessions.set(keyOf(tokenHash), { accountId, last: now, revoked: false, expiresAt: maxMinutes === null ? null : now + maxMinutes * 60000 });
  return toActor(a);
}

export async function validateSession(tokenHash: Buffer, check: SessionCheck): Promise<Actor> {
  return toActor((await resolve(tokenHash, check, true)).account);
}

export async function endSession(tokenHash: Buffer): Promise<void> {
  const s = sessions.get(keyOf(tokenHash));
  if (s) s.revoked = true;
}

export async function sessionCredential(tokenHash: Buffer): Promise<{ accountId: number; passwordHash: string }> {
  const { account } = await resolve(tokenHash, null, false);
  return { accountId: account.id, passwordHash: account.hash };
}

export async function changePassword(tokenHash: Buffer, currentHash: string, newHash: string, revokeOthers: boolean): Promise<void> {
  const { account, session } = await resolve(tokenHash, null, false);
  if (account.hash !== currentHash) throw new AppError('PASSWORD_STALE');
  account.hash = newHash;
  account.mustChange = false; // only the own change clears the flag (D-150) xd
  if (revokeOthers) revokeAll(account.id, session);
}

export async function changeLoginEmail(tokenHash: Buffer, currentHash: string, newEmail: string): Promise<string> {
  const { account } = await resolve(tokenHash, null, false);
  if (account.role !== 'patient') throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  if (account.hash !== currentHash) throw new AppError('PASSWORD_STALE');
  const email = newEmail.trim().toLowerCase();
  // Same comparison as the sign-in lookup, as the database's unique index does with its collation: an equivalent spelling is taken xd
  if ((await load()).some((a) => a.id !== account.id && normalize(a.access) === normalize(email))) throw new AppError('EMAIL_TAKEN');
  account.access = email;
  return email;
}

export async function updateOwnContact(tokenHash: Buffer, email: string | null, phone: string | null): Promise<void> {
  const { account } = await resolve(tokenHash, null, false);
  if (account.employeeId === null) throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  account.contactEmail = email;
  account.phone = phone;
}

// The contact data the account itself keeps (what updateOwnContact writes), for the mock doctor profile; null when none was set xd
export async function ownStaffContact(accountId: number): Promise<{ email: string | null; phone: string | null; createdAt: string } | null> {
  const a = (await load()).find((x) => x.id === accountId);
  return a ? { email: a.contactEmail, phone: a.phone, createdAt: a.createdAt } : null;
}

export async function listReceptionistAccounts(): Promise<ReceptionistAccountItem[]> {
  return (await load())
    .filter((a) => a.role === 'receptionist')
    .map((a) => ({ accountId: a.id, identifier: a.identifier ?? '', name: a.displayName, isActive: a.active, createdAt: a.createdAt, deactivatedAt: a.deactivatedAt, reactivatedAt: a.reactivatedAt }));
}

// Same matrix as usp_cambiar_estado_cuenta_interno: the administrator only on receptionists (D-47), reception on doctors and cashiers (D-35) xd
async function setState(actor: MockAccount, target: MockAccount | undefined, active: boolean, reason: string): Promise<AccountStateResponse> {
  if (!target) throw new AppError('ACCOUNT_NOT_FOUND');
  const allowed = (actor.role === 'administrator' && target.role === 'receptionist') || (actor.role === 'receptionist' && ['doctor', 'cashier', 'patient'].includes(target.role));
  if (!allowed) throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  if (!reason.trim() || reason.trim().length > 300) throw new AppError('VALIDATION_ERROR');
  if (target.active === active) throw new AppError('ACCOUNT_STATE_UNCHANGED');
  const now = new Date().toISOString();
  target.active = active;
  if (active) target.reactivatedAt = now;
  else {
    target.deactivatedAt = now;
    revokeAll(target.id);
  }
  return { accountId: target.id, isActive: active, changedAt: now };
}

export async function setReceptionistAccountState(tokenHash: Buffer, targetAccountId: number, active: boolean, reason: string, _ip: string | null): Promise<AccountStateResponse> {
  const { account } = await resolve(tokenHash, null, false);
  if (account.role !== 'administrator') throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  return setState(account, (await load()).find((a) => a.id === targetAccountId), active, reason);
}

export async function setStaffAccountState(tokenHash: Buffer, employeeId: number, active: boolean, reason: string, _ip: string | null): Promise<AccountStateResponse> {
  const { account } = await resolve(tokenHash, null, false);
  if (account.role !== 'receptionist') throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  const target = (await load()).find((a) => a.employeeId === employeeId);
  if (!target) throw new AppError('ACCOUNT_NOT_FOUND');
  if (!['doctor', 'cashier'].includes(target.role)) throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  // D-116: a doctor with appointments in effective state 1 or 2 is not deactivated (PROVISIONAL until the owner confirms the exact rule), as in usp_cambiar_estado_cuenta_personal xd
  if (target.role === 'doctor' && !active && target.active && doctorsWithAppointments.has(employeeId)) throw new AppError('DOCTOR_DEACTIVATION_BLOCKED', undefined, undefined, doctorsWithAppointments.get(employeeId));
  return setState(account, target, active, reason);
}

// ---- Block 5 (reception's patient status): the account of a patient record, and its state change with the sessions it closes (usp_cambiar_estado_paciente) xd
// The patient account whose own record is patientId (null for a record without an account); accounts of other roles never match xd
export async function accountOfPatient(patientId: number): Promise<{ accountId: number; active: boolean; displayName: string } | null> {
  const a = (await load()).find((x) => x.role === 'patient' && (x.patientId === patientId || x.patients.some((p) => p.patientId === patientId && p.isOwn)));
  return a ? { accountId: a.id, active: a.active, displayName: a.displayName } : null;
}
// Moves the account of the record to the requested state when it differs (the database logs one deactivated or reactivated event; with no account or an account already there it
// logs the record event instead, which the mock does not keep). Returns how many sessions the change closed xd
export async function setPatientAccountState(patientId: number, active: boolean): Promise<{ hasAccount: boolean; revokedSessions: number }> {
  const target = (await load()).find((x) => x.role === 'patient' && (x.patientId === patientId || x.patients.some((p) => p.patientId === patientId && p.isOwn)));
  if (!target) return { hasAccount: false, revokedSessions: 0 };
  if (target.active === active) return { hasAccount: true, revokedSessions: 0 };
  const now = new Date().toISOString();
  target.active = active;
  if (active) target.reactivatedAt = now;
  else {
    target.deactivatedAt = now;
    return { hasAccount: true, revokedSessions: revokeAll(target.id) };
  }
  return { hasAccount: true, revokedSessions: 0 };
}

// ---- Registration of doctors (016_registro_personas.sql; D-116) xd
const staffKeys = new Set<string>(); // CURP, employee number and license already used by a registered doctor (the seeds are not listed) xd
const doctorsWithAppointments = new Map<number, string[]>(); // employee id -> folios of the appointments in effective state 1 or 2 that block the deactivation (test helper) xd
// Doctors keep their registration data; a receptionist or cashier created in the mock keeps only the number and the full name xd
interface RegisteredStaff { number: string; fullName: string; curp?: string; license?: string; specialtyId?: number; specialty?: string; attendsMinors?: boolean }
const registered = new Map<number, RegisteredStaff>();

// Test helper: marks a mock doctor as having assigned pending appointments, so the deactivation is rejected like the database does xd
export function setMockDoctorHasAppointments(employeeId: number, has: boolean, folios: string[] = ['CIT-2026-000001']): void {
  if (has) doctorsWithAppointments.set(employeeId, folios);
  else doctorsWithAppointments.delete(employeeId);
}

// Test helper: sets or clears the must-change-password flag of the account with that access value (D-150) xd
export async function setMockMustChange(access: string, value: boolean): Promise<void> {
  const a = (await load()).find((x) => x.access === normalize(access));
  if (a) a.mustChange = value;
}

export interface DoctorRegistration {
  firstName: string;
  lastNamePaternal: string;
  lastNameMaternal: string | null;
  curp: string;
  employeeNumber: string;
  professionalLicense: string;
  specialtyId: number;
  specialtyCode: string;
  specialtyName: string;
  attendsMinors: boolean;
}

// Same rules as usp_registrar_empleado for the doctor: receptionist only, duplicates 51064, identifier DOC-<code>-NNNNN, hash only xd
export async function registerDoctor(tokenHash: Buffer, d: DoctorRegistration, passwordHash: string): Promise<{ employeeId: number; accountId: number; role: 'doctor'; identifier: string; fullName: string }> {
  const { account } = await resolve(tokenHash, null, false);
  if (account.role !== 'receptionist') throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  if (!passwordHash.startsWith('$argon2id$')) throw new AppError('VALIDATION_ERROR');
  const keys = [`c:${d.curp}`, `n:${d.employeeNumber}`, `l:${d.professionalLicense}`];
  if (keys.some((k) => staffKeys.has(k))) throw new AppError('STAFF_DUPLICATE');
  const all = await load();
  const employeeId = Math.max(0, ...all.map((a) => a.employeeId ?? 0)) + 1;
  const id = Math.max(0, ...all.map((a) => a.id)) + 1;
  const identifier = `DOC-${d.specialtyCode}-${String(id + 100).padStart(5, '0')}`;
  const fullName = [d.firstName, d.lastNamePaternal, d.lastNameMaternal].filter(Boolean).join(' ');
  all.push({
    id, role: 'doctor', access: identifier, identifier, displayName: `Dr. ${d.firstName} ${d.lastNamePaternal}`, active: true, patientId: null, employeeId, doctorId: employeeId,
    patients: [], contactEmail: null, phone: null, createdAt: new Date().toISOString(), deactivatedAt: null, reactivatedAt: null, hash: passwordHash, mustChange: true, // D-150, finding F28 xd
  });
  keys.forEach((k) => staffKeys.add(k));
  registered.set(employeeId, { curp: d.curp, number: d.employeeNumber, license: d.professionalLicense, specialtyId: d.specialtyId, specialty: d.specialtyName, fullName, attendsMinors: d.attendsMinors });
  return { employeeId, accountId: id, role: 'doctor', identifier, fullName };
}

// Staff list of reception: doctors, receptionists and cashiers, with kind equal to the role and without the administrator, as vw_personal_recepcion does.
// Technicians have no account here; block 5 completes kind=technician xd
export async function listStaff(): Promise<StaffListItem[]> {
  return (await load())
    .filter((a) => a.role === 'doctor' || a.role === 'receptionist' || a.role === 'cashier')
    .sort((a, b) => (a.employeeId ?? 0) - (b.employeeId ?? 0))
    .map((a) => {
      const r = registered.get(a.employeeId ?? 0);
      return {
        employeeId: a.employeeId ?? 0, kind: a.role as 'doctor' | 'receptionist' | 'cashier', fullName: r?.fullName ?? a.displayName, employeeNumber: r?.number ?? '', identifier: a.identifier, active: a.active,
        specialtyId: r?.specialtyId ?? null, specialty: r?.specialty ?? null, professionalLicense: r?.license ?? null, attendsMinors: r?.attendsMinors ?? null, laboratory: null,
      };
    });
}
export const listDoctorStaff = async (): Promise<StaffListItem[]> => (await listStaff()).filter((s) => s.kind === 'doctor');

// A11: the receptionist or cashier that registerStaff validated becomes an account of this mock (same push as registerDoctor): it is listed, can sign in with
// the initial password and carries the D-150 flag. The ids come from here, so there is a single allocator of account and employee ids. An access value
// already in use is rejected: a reset of only one of the mocks would otherwise leave an old account that shadows the new one xd
export async function addCreatedStaffAccount(s: { role: 'receptionist' | 'cashier'; identifier: string; fullName: string; employeeNumber: string; passwordHash: string }): Promise<{ accountId: number; employeeId: number }> {
  if (!s.passwordHash.startsWith('$argon2id$')) throw new AppError('VALIDATION_ERROR');
  const all = await load();
  if (all.some((a) => normalize(a.access) === normalize(s.identifier))) throw new AppError('STAFF_DUPLICATE');
  const employeeId = Math.max(0, ...all.map((a) => a.employeeId ?? 0)) + 1;
  const id = Math.max(0, ...all.map((a) => a.id)) + 1;
  all.push({
    id, role: s.role, access: s.identifier, identifier: s.identifier, displayName: s.fullName, active: true, patientId: null, employeeId, doctorId: null,
    patients: [], contactEmail: null, phone: null, createdAt: new Date().toISOString(), deactivatedAt: null, reactivatedAt: null, hash: s.passwordHash, mustChange: true, // D-150 xd
  });
  registered.set(employeeId, { number: s.employeeNumber, fullName: s.fullName });
  return { accountId: id, employeeId };
}

// True when an account of this mock already uses the access value (same NFKC comparison as sign-in); the registration route asks before regMock writes xd
export async function isAccessTaken(access: string): Promise<boolean> {
  return (await load()).some((a) => normalize(a.access) === normalize(access));
}

// A11: the patient that reception registers with a login e-mail becomes a patient account of this mock, flagged by D-150; patientId is the one regMock gave xd
// mustChange is true for a password someone else set (reception's registration and portal enabling, D-150, D-136); the former-minor activation passes false because the
// person chose their own password (041). curp feeds GET /api/me. Block 5 unifies the mock patient lists (critique B5): this account and regMock/minorsMock records will
// then hang from one list xd
export async function addCreatedPatientAccount(p: { patientId: number; loginEmail: string; fullName: string; birthDate: string; passwordHash: string; mustChange?: boolean; curp?: string }): Promise<{ accountId: number }> {
  if (!p.passwordHash.startsWith('$argon2id$')) throw new AppError('VALIDATION_ERROR');
  const all = await load();
  if (all.some((a) => normalize(a.access) === normalize(p.loginEmail))) throw new AppError('EMAIL_TAKEN');
  const id = Math.max(0, ...all.map((a) => a.id)) + 1;
  all.push({
    id, role: 'patient', access: p.loginEmail.trim().toLowerCase(), identifier: null, displayName: p.fullName, active: true, patientId: p.patientId, employeeId: null, doctorId: null,
    patients: [{ patientId: p.patientId, name: p.fullName, birthDate: p.birthDate, isOwn: true, isMinor: false }],
    contactEmail: null, phone: null, createdAt: new Date().toISOString(), deactivatedAt: null, reactivatedAt: null, hash: p.passwordHash, mustChange: p.mustChange ?? true, // D-150 xd
    ...(p.curp === undefined ? {} : { curp: p.curp }),
  });
  return { accountId: id };
}

// True when an account of this mock is already linked to the patient record (041: the portal enabling and the former-minor lookup ask before they write) xd
export async function hasPatientAccount(patientId: number): Promise<boolean> {
  return (await load()).some((a) => a.role === 'patient' && a.patientId === patientId);
}

// CURP of the seeded patient records (the same values registrationMock and minorsMock use for them) xd
const SEED_CURP: Record<number, string> = { 1: 'PADA900515HDFRRN01', 3: 'DEMI850101HDFMNC03' };

// GET /api/me (041, usp_cuenta_propia_paciente): the account's own data; a role other than patient or an inactive account is ACCOUNT_ACTION_NOT_ALLOWED (51079), a patient account
// with no patient record linked is PATIENT_ACCESS_DENIED (51082) xd
export async function ownPatientAccount(accountId: number): Promise<{ accountId: number; patientId: number; fullName: string; birthDate: string; curp: string; loginEmail: string; contactEmail: string | null; phone: string | null }> {
  const a = (await load()).find((x) => x.id === accountId);
  if (!a || a.role !== 'patient' || !a.active) throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  const own = a.patients.find((p) => p.isOwn);
  if (a.patientId === null || !own) throw new AppError('PATIENT_ACCESS_DENIED');
  return { accountId: a.id, patientId: a.patientId, fullName: own.name, birthDate: own.birthDate, curp: a.curp ?? SEED_CURP[a.patientId] ?? '', loginEmail: a.access, contactEmail: a.contactEmail, phone: a.phone };
}

// CURP a registered doctor was created with (the doctor's own profile in mock mode) xd
export function registeredCurp(employeeId: number): string | undefined {
  return registered.get(employeeId)?.curp;
}

// D-136, D-149: a new temporary password for an existing account, with the order of checks of usp_emitir_contrasena_temporal_con_referencia: hash format, actor
// against kind, target, role matrix, state, then every session of the target is revoked and the hash and the D-150 flag are set. The internal resolve passes
// no check (attachSession already applied the network and idle rules) and does not touch the activity. recordWithoutAccount tells a patient record that has no
// account (ACCOUNT_NOT_FOUND) from an id that does not exist (PATIENT_RECORD_NOT_FOUND). There is no account log in the mock; the SQL test covers the event.
// PROVISIONAL (owner has not decided): rejecting an inactive account, revoking all sessions, and not cutting the D-103 lockout streak (failures stay) xd
export async function issueTemporaryPassword(
  tokenHash: Buffer,
  kind: 'account' | 'employee' | 'patient',
  id: number,
  passwordHash: string,
  recordWithoutAccount: (patientId: number) => boolean,
  patientRecordInactive: (patientId: number) => boolean = () => false,
): Promise<{ accountId: number; role: 'patient' | 'doctor' | 'receptionist' | 'cashier'; identifier: string | null; issuedAt: string }> {
  if (!passwordHash.startsWith('$argon2id$')) throw new AppError('VALIDATION_ERROR');
  const { account: actor } = await resolve(tokenHash, null, false);
  if (!((kind === 'account' && actor.role === 'administrator') || (kind !== 'account' && actor.role === 'receptionist'))) throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  const all = await load();
  let target: MockAccount | undefined;
  if (kind === 'account') target = all.find((a) => a.id === id);
  else if (kind === 'employee') target = all.find((a) => a.employeeId === id);
  else {
    target = all.find((a) => a.patientId === id || a.patients.some((p) => p.patientId === id && p.isOwn));
    if (!target) throw new AppError(recordWithoutAccount(id) ? 'ACCOUNT_NOT_FOUND' : 'PATIENT_RECORD_NOT_FOUND');
  }
  if (!target) throw new AppError('ACCOUNT_NOT_FOUND');
  const matrix = (kind === 'account' && target.role === 'receptionist') || (kind === 'employee' && ['doctor', 'cashier'].includes(target.role)) || (kind === 'patient' && target.role === 'patient');
  if (!matrix) throw new AppError('ACCOUNT_ACTION_NOT_ALLOWED');
  // As 040: the account or its record inactive; the mock only models an inactive patient record (mocks.ts), not an inactive employee record xd
  const recordId = kind === 'patient' ? id : target.patientId;
  if (!target.active || (target.role === 'patient' && recordId !== null && patientRecordInactive(recordId))) throw new AppError('TEMPORARY_PASSWORD_ACCOUNT_INACTIVE');
  revokeAll(target.id);
  target.hash = passwordHash;
  target.mustChange = true;
  return { accountId: target.id, role: target.role as 'patient' | 'doctor' | 'receptionist' | 'cashier', identifier: target.role === 'patient' ? null : target.identifier, issuedAt: new Date().toISOString() };
}
