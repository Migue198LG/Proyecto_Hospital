// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Registration of people (SPEC-010, SPEC-011; 016_registro_personas.sql): receptionist, cashier, technician and patient by reception under /api/staff/registration
// (behind the hospital network, session and role: D-35, D-47, D-84, D-41), and the public adult self-registration at /api/auth/register.
// The role of a new account comes from the route, never from the body. The initial password of a staff or patient account is generated here, hashed with
// Argon2id and returned once to whoever creates it (D-136). xd
import { createHash } from 'node:crypto';
import { Router, type Request } from 'express';
import type {
  PatientGender,
  RegisterPatientByReceptionRequest,
  RegisterPatientByReceptionResponse,
  RegisterPatientRequest,
  RegisterPatientResponse,
  RegisterStaffMemberRequest,
  RegisterStaffResponse,
  RegisterTechnicianRequest,
  RegisterTechnicianResponse,
} from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_REGISTER_PATIENT_RECEPTION, PROC_REGISTER_PATIENT_SELF, PROC_REGISTER_STAFF, PROC_REGISTER_TECHNICIAN } from '../dbNames.js';
import { AppError, toApiError } from '../errors.js';
import * as mock from '../identityMock.js';
import * as mocks from '../mocks.js';
import { clientAddress } from '../network.js';
import { hashPassword, PASSWORD_MAX_LENGTH } from '../password.js';
import * as regMock from '../registrationMock.js';
import { onBadPathEncoding, parseDateText } from './catalog.js';
import { generateInitialPassword } from './people.js';

export const registrationRouter = Router();

const CURP = /^[A-Z]{4}\d{6}[HMX][A-Z]{5}[A-Z0-9]\d$/;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE = /^[0-9 +-]{1,20}$/;
const GENDERS: PatientGender[] = ['female', 'male', 'other', 'undisclosed'];

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}

function text(value: unknown, max: number, required = true): string | null {
  if (value === undefined || value === null) {
    if (required) throw new AppError('VALIDATION_ERROR');
    return null;
  }
  if (typeof value !== 'string') throw new AppError('VALIDATION_ERROR');
  const v = value.trim();
  if (v.length === 0) {
    if (required) throw new AppError('VALIDATION_ERROR');
    return null;
  }
  if (v.length > max) throw new AppError('VALIDATION_ERROR');
  return v;
}

function email(value: unknown, required: boolean): string | null {
  const v = text(value, 254, required);
  if (v === null) return null;
  if (!EMAIL.test(v) || v.split('@').length !== 2) throw new AppError('VALIDATION_ERROR');
  return v.toLowerCase();
}

function phone(value: unknown): string | null {
  const v = text(value, 20, false);
  if (v !== null && !PHONE.test(v)) throw new AppError('VALIDATION_ERROR');
  return v;
}

function curpOf(value: unknown): string {
  const v = text(value, 18)!.toUpperCase();
  if (!CURP.test(v)) throw new AppError('VALIDATION_ERROR');
  return v;
}

function genderOf(value: unknown): PatientGender | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'string' || !(GENDERS as string[]).includes(value)) throw new AppError('VALIDATION_ERROR');
  return value as PatientGender;
}

function localToday(): string {
  return new Date(Date.now() - 6 * 3600 * 1000).toISOString().slice(0, 10);
}

function birthDateOf(value: unknown): string {
  const v = parseDateText(value);
  if (v > localToday() || v < '1900-01-01') throw new AppError('VALIDATION_ERROR');
  return v;
}

type MemberFields = RegisterStaffMemberRequest & { lastNameMaternal: string | null; contactEmail: string | null; phone: string | null; curp: string };

// Same limits as the procedures: a bad value is a 400 in mock and database modes alike xd
export function parseMemberBody(b: Record<string, unknown>): MemberFields {
  const hireDate = parseDateText(b.hireDate);
  if (hireDate > localToday() || hireDate < '1950-01-01') throw new AppError('VALIDATION_ERROR');
  return {
    firstName: text(b.firstName, 60)!,
    lastNamePaternal: text(b.lastNamePaternal, 60)!,
    lastNameMaternal: text(b.lastNameMaternal, 60, false),
    curp: curpOf(b.curp),
    employeeNumber: text(b.employeeNumber, 20)!,
    hireDate,
    contactEmail: email(b.contactEmail, false),
    phone: phone(b.phone),
  };
}

const fullName = (m: { firstName: string; lastNamePaternal: string; lastNameMaternal: string | null }) => [m.firstName, m.lastNamePaternal, m.lastNameMaternal].filter(Boolean).join(' ');
const noStore = (res: { setHeader(n: string, v: string): unknown }) => res.setHeader('Cache-Control', 'no-store'); // initial passwords are shown once xd

// ---- Staff routes under /api/staff/registration (network first, then session and role) xd

async function registerStaffMember(req: Request, targetRole: 'receptionist' | 'cashier'): Promise<RegisterStaffResponse> {
  const m = parseMemberBody(bodyOf(req.body));
  const initialPassword = generateInitialPassword();
  const passwordHash = await hashPassword(initialPassword);
  if (config.useMocks) {
    const created = regMock.registerStaff(req.actor!.role, targetRole, m, fullName(m));
    // A11: the mock account exists in the identity mock too (listed, can sign in with the initial password, flagged by D-150); its ids are the ones returned xd
    const account = await mock.addCreatedStaffAccount({ role: targetRole, identifier: created.identifier, fullName: created.fullName, employeeNumber: m.employeeNumber, passwordHash });
    return { ...created, ...account, initialPassword };
  }
  const [rows] = await execProc<Record<string, unknown>>(PROC_REGISTER_STAFF, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    codigo_rol: { type: sql.VarChar(20), value: targetRole },
    nombre: { type: sql.NVarChar(4000), value: m.firstName },
    apellido_paterno: { type: sql.NVarChar(4000), value: m.lastNamePaternal },
    apellido_materno: { type: sql.NVarChar(4000), value: m.lastNameMaternal },
    curp: { type: sql.VarChar(100), value: m.curp },
    numero_empleado: { type: sql.VarChar(100), value: m.employeeNumber },
    fecha_contratacion: { type: sql.Date, value: new Date(`${m.hireDate}T00:00:00Z`) },
    correo_contacto: { type: sql.NVarChar(4000), value: m.contactEmail },
    telefono: { type: sql.VarChar(100), value: m.phone },
    id_especialidad: { type: sql.SmallInt, value: null },
    cedula_profesional: { type: sql.VarChar(100), value: null },
    atiende_menores: { type: sql.Bit, value: false },
    hash_contrasena: { type: sql.VarChar(8000), value: passwordHash },
    ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  return { employeeId: Number(r.employeeId), accountId: Number(r.accountId), role: targetRole, identifier: String(r.identifier), fullName: String(r.fullName), initialPassword };
}

// POST /api/staff/registration/receptionists: reception or the administrator creates a receptionist (D-35; D-47). Nobody creates an administrator xd
registrationRouter.post('/staff/registration/receptionists', requireStaffRole('receptionist', 'administrator'), async (req, res) => {
  const body = await registerStaffMember(req, 'receptionist');
  noStore(res);
  res.status(201).json(body);
});

// POST /api/staff/registration/cashiers: only reception creates a cashier (D-35) xd
registrationRouter.post('/staff/registration/cashiers', requireStaffRole('receptionist'), async (req, res) => {
  const body = await registerStaffMember(req, 'cashier');
  noStore(res);
  res.status(201).json(body);
});

// POST /api/staff/registration/technicians: a staff record without account, in one laboratory (D-33, D-84) xd
registrationRouter.post('/staff/registration/technicians', requireStaffRole('receptionist'), async (req, res) => {
  const b = bodyOf(req.body);
  const m = parseMemberBody(b);
  const laboratory = b.laboratory;
  if (laboratory !== 'general' && laboratory !== 'specialty') throw new AppError('VALIDATION_ERROR');
  let specialtyId: number | null = null;
  if (b.specialtyId !== undefined && b.specialtyId !== null) {
    if (typeof b.specialtyId !== 'number' || !Number.isInteger(b.specialtyId) || b.specialtyId < 1 || b.specialtyId > 32767) throw new AppError('VALIDATION_ERROR');
    specialtyId = b.specialtyId;
  }
  const note = text(b.qualificationNote, 300, false);
  const input: RegisterTechnicianRequest = { ...m, laboratory, specialtyId, qualificationNote: note };
  let out: RegisterTechnicianResponse;
  if (config.useMocks) {
    out = regMock.registerTechnician(req.actor!.role, { curp: m.curp, employeeNumber: m.employeeNumber, laboratory, specialtyId, specialties: mocks.listSpecialties() }, fullName(m));
  } else {
    const [rows] = await execProc<Record<string, unknown>>(PROC_REGISTER_TECHNICIAN, {
      hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
      nombre: { type: sql.NVarChar(4000), value: input.firstName },
      apellido_paterno: { type: sql.NVarChar(4000), value: input.lastNamePaternal },
      apellido_materno: { type: sql.NVarChar(4000), value: m.lastNameMaternal },
      curp: { type: sql.VarChar(100), value: m.curp },
      numero_empleado: { type: sql.VarChar(100), value: m.employeeNumber },
      fecha_contratacion: { type: sql.Date, value: new Date(`${m.hireDate}T00:00:00Z`) },
      correo_contacto: { type: sql.NVarChar(4000), value: m.contactEmail },
      telefono: { type: sql.VarChar(100), value: m.phone },
      tipo_laboratorio: { type: sql.VarChar(10), value: laboratory },
      id_especialidad: { type: sql.SmallInt, value: specialtyId },
      nota_calificacion: { type: sql.NVarChar(4000), value: note },
      ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
    });
    const r = rows?.[0];
    if (!r) throw new AppError('INTERNAL_ERROR');
    out = { employeeId: Number(r.employeeId), fullName: String(r.fullName), employeeNumber: String(r.employeeNumber), laboratoryId: r.laboratoryId === null ? null : Number(r.laboratoryId), laboratory: String(r.laboratory), active: Boolean(r.active) };
  }
  res.status(201).json(out);
});

// POST /api/staff/registration/patients: reception registers an adult, with or without account (REC-03; SPEC-011). The codes here are distinct: the caller
// is authenticated, inside the hospital network and a receptionist, so the detail helps the front desk (the public route hides it) xd
registrationRouter.post('/staff/registration/patients', requireStaffRole('receptionist'), async (req, res) => {
  const b = bodyOf(req.body);
  const p: RegisterPatientByReceptionRequest = {
    firstName: text(b.firstName, 60)!,
    lastNamePaternal: text(b.lastNamePaternal, 60)!,
    lastNameMaternal: text(b.lastNameMaternal, 60, false),
    birthDate: birthDateOf(b.birthDate),
    curp: curpOf(b.curp),
    gender: genderOf(b.gender),
    phone: phone(b.phone),
    contactEmail: email(b.contactEmail, false),
    loginEmail: email(b.loginEmail, false),
  };
  const name = fullName({ firstName: p.firstName, lastNamePaternal: p.lastNamePaternal, lastNameMaternal: p.lastNameMaternal ?? null });
  const withAccount = p.loginEmail !== null && p.loginEmail !== undefined;
  const initialPassword = withAccount ? generateInitialPassword() : null;
  const passwordHash = initialPassword === null ? null : await hashPassword(initialPassword);
  let r: { patientId: number; accountId: number | null; hasAccount: boolean; fullName: string };
  if (config.useMocks) {
    const identityTaken = p.loginEmail ? await mock.isAccessTaken(p.loginEmail) : false;
    r = regMock.registerPatientByReception(req.actor!.role, { curp: p.curp, birthDate: p.birthDate, email: p.loginEmail ?? null }, name, () => identityTaken);
    // A11: a record with an account is also an account of the identity mock, flagged by D-150 xd
    if (passwordHash !== null && p.loginEmail) r = { ...r, ...(await mock.addCreatedPatientAccount({ patientId: r.patientId, loginEmail: p.loginEmail, fullName: name, birthDate: p.birthDate, passwordHash })) };
  } else {
    const [rows] = await execProc<Record<string, unknown>>(PROC_REGISTER_PATIENT_RECEPTION, {
      hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
      nombre: { type: sql.NVarChar(4000), value: p.firstName },
      apellido_paterno: { type: sql.NVarChar(4000), value: p.lastNamePaternal },
      apellido_materno: { type: sql.NVarChar(4000), value: p.lastNameMaternal ?? null },
      fecha_nacimiento: { type: sql.Date, value: new Date(`${p.birthDate}T00:00:00Z`) },
      curp: { type: sql.VarChar(100), value: p.curp },
      telefono: { type: sql.VarChar(100), value: p.phone ?? null },
      genero: { type: sql.VarChar(100), value: p.gender ?? null },
      correo_contacto: { type: sql.NVarChar(4000), value: p.contactEmail ?? null },
      correo_acceso: { type: sql.NVarChar(4000), value: p.loginEmail ?? null },
      hash_contrasena: { type: sql.VarChar(8000), value: passwordHash },
      ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
    });
    const row = rows?.[0];
    if (!row) throw new AppError('INTERNAL_ERROR');
    r = { patientId: Number(row.patientId), accountId: row.accountId === null ? null : Number(row.accountId), hasAccount: Boolean(row.hasAccount), fullName: String(row.fullName) };
  }
  const body: RegisterPatientByReceptionResponse = { ...r, initialPassword };
  noStore(res);
  res.status(201).json(body);
});

// ---- Public adult self-registration (UI-C02) xd

// PROVISIONAL (sin ID; review of 2026-12-06): the route keeps the distinct answers of SPEC-010 (D-60, D-68; CA-02, CA-03) for "CURP taken" (51060), "e-mail
// taken" (51078) and "former linked minor, activate your account" (51061). Only two answers stay generic and are not told apart: a record that reception
// registered without an account (51063; P-31 is open) and a CURP that already belongs to a minor with a guardian (the 51062 the database raises for an adult's
// submitted date; D-60 does not accept revealing it). The idea of not enumerating CURP or e-mail at all is a proposal for the owner, not built: it would contradict
// D-60, D-68 and CA-02/CA-03, and a success still differs from a conflict (an e-mail confirmation would close that, and D-76 sends no e-mail). The attempt limit below
// is what slows enumeration down. xd
const CLASH_CODES = new Set(['CURP_RECORD_WITHOUT_ACCOUNT']);

const toInt = (raw: string | undefined, fallback: number) => (raw !== undefined && /^\d{1,6}$/.test(raw) && Number(raw) > 0 ? Number(raw) : fallback);
// PROVISIONAL (D-103 pattern, values open under P-10): per address 20 attempts, per CURP or e-mail 5 attempts, in a 15-minute window; in process (D-85) xd
export const registrationLimits = {
  perAddress: toInt(process.env.REGISTRATION_MAX_PER_ADDRESS, 20),
  perValue: toInt(process.env.REGISTRATION_MAX_PER_VALUE, 5),
  windowMs: toInt(process.env.REGISTRATION_WINDOW_MINUTES, 15) * 60000,
};
const attempts = new Map<string, number[]>();
const MAX_KEYS = 50000;

export function resetRegistrationLimiter(): void {
  attempts.clear();
}

// Counts the attempt under the key and throws RATE_LIMITED when the key already has `max` attempts in the window; the answer is the same whether the value exists or not xd
function hit(key: string, max: number, now: number): void {
  const fresh = (attempts.get(key) ?? []).filter((t) => now - t < registrationLimits.windowMs);
  if (fresh.length >= max) {
    // Re-inserted at the end, so a blocked key is the last to be evicted when the map is full
    attempts.delete(key);
    attempts.set(key, fresh);
    const oldest = fresh[0] ?? now;
    throw new AppError('RATE_LIMITED', undefined, Math.max(1, Math.ceil((oldest + registrationLimits.windowMs - now) / 1000)));
  }
  fresh.push(now);
  attempts.delete(key);
  attempts.set(key, fresh);
  if (attempts.size > MAX_KEYS) attempts.delete(attempts.keys().next().value as string);
}

const digest = (v: string) => createHash('sha256').update(v).digest('hex');

// One bucket per IPv4 address and per IPv6 /64 (a single subscriber holds a whole /64) xd
function addressBucket(address: string): string {
  if (!address.includes(':')) return address;
  const [head = '', tail] = address.split('::');
  const first = head === '' ? [] : head.split(':');
  const last = tail === undefined || tail === '' ? [] : tail.split(':');
  const groups = tail === undefined ? first : [...first, ...Array(Math.max(0, 8 - first.length - last.length)).fill('0'), ...last];
  return `${groups.slice(0, 4).map((g) => g.toLowerCase().padStart(4, '0')).join(':')}::/64`;
}

function parseSelfBody(raw: unknown): RegisterPatientRequest & { lastNameMaternal: string | null; phone: string | null; gender: PatientGender | null } {
  const b = bodyOf(raw);
  const password = b.password;
  if (typeof password !== 'string' || password.length < 8 || password.length > PASSWORD_MAX_LENGTH || b.confirmPassword !== password) throw new AppError('VALIDATION_ERROR');
  return {
    firstName: text(b.firstName, 60)!,
    lastNamePaternal: text(b.lastNamePaternal, 60)!,
    lastNameMaternal: text(b.lastNameMaternal, 60, false),
    birthDate: birthDateOf(b.birthDate),
    curp: curpOf(b.curp),
    email: email(b.email, true)!,
    password,
    confirmPassword: password,
    phone: phone(b.phone),
    gender: genderOf(b.gender),
  };
}

function ageOf(birthDate: string): number {
  return regMock.ageOn(birthDate);
}

// POST /api/auth/register: no session. Order: attempts per address, the body, attempts per value, the age of the submitted date, the hash (always computed
// before the database, so a clash costs what a success costs), the registration. The clash detail goes to the server log only, with no personal value xd
registrationRouter.post('/auth/register', async (req, res) => {
  noStore(res);
  const now = Date.now();
  const address = clientAddress(req) ?? 'unknown';
  hit(`ip:${addressBucket(address)}`, registrationLimits.perAddress, now);
  const p = parseSelfBody(req.body);
  hit(`curp:${digest(p.curp)}`, registrationLimits.perValue, now);
  hit(`mail:${digest(p.email)}`, registrationLimits.perValue, now);
  // The submitted date of a minor is the caller's own input, so it may answer 422; a minor that already exists is told apart below only by the database xd
  if (ageOf(p.birthDate) < 18) throw new AppError('REGISTRATION_UNDER_18');
  const passwordHash = await hashPassword(p.password);
  try {
    if (config.useMocks) {
      regMock.registerPatientSelf({ curp: p.curp, birthDate: p.birthDate, email: p.email });
    } else {
      await execProc(PROC_REGISTER_PATIENT_SELF, {
        nombre: { type: sql.NVarChar(4000), value: p.firstName },
        apellido_paterno: { type: sql.NVarChar(4000), value: p.lastNamePaternal },
        apellido_materno: { type: sql.NVarChar(4000), value: p.lastNameMaternal },
        fecha_nacimiento: { type: sql.Date, value: new Date(`${p.birthDate}T00:00:00Z`) },
        curp: { type: sql.VarChar(100), value: p.curp },
        correo: { type: sql.NVarChar(4000), value: p.email },
        hash_contrasena: { type: sql.VarChar(8000), value: passwordHash },
        telefono: { type: sql.VarChar(100), value: p.phone },
        genero: { type: sql.VarChar(100), value: p.gender },
        ip_cliente: { type: sql.VarChar(45), value: address === 'unknown' ? null : address },
      });
    }
  } catch (e) {
    const code = toApiError(e).body.code;
    // 51062 here means the CURP already belongs to a minor with a guardian: the submitted date was an adult's, so it is a clash like the others xd
    if (CLASH_CODES.has(code) || code === 'REGISTRATION_UNDER_18') {
      console.warn(`registration clash: ${code}`); // never a value of the request, not even a hash of it
      throw new AppError('REGISTRATION_NOT_AVAILABLE');
    }
    throw e;
  }
  const body: RegisterPatientResponse = { registered: true };
  res.status(201).json(body);
});

registrationRouter.use(onBadPathEncoding);
