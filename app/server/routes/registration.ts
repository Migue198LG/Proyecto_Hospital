// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Registration of people (SPEC-010, SPEC-011; 016_registro_personas.sql): receptionist, cashier, technician and patient by reception under /api/staff/registration
// (behind the hospital network, session and role: D-35, D-47, D-84, D-41), and the public adult self-registration at /api/auth/register.
// The role of a new account comes from the route, never from the body. The initial password of a staff or patient account is generated here, hashed with
// Argon2id and returned once to whoever creates it (D-136). xd
import { Router, type Request } from 'express';
import type {
  ActivateFormerMinorRequest,
  EnablePortalAccessRequest,
  FormerMinorLookup,
  PatientGender,
  PortalAccessEnabled,
  RegisterPatientByReceptionRequest,
  RegisterPatientByReceptionResponse,
  RegisterPatientRequest,
  RegisterPatientResponse,
  RegisterStaffMemberRequest,
  RegisterStaffResponse,
  RegisterTechnicianRequest,
  RegisterTechnicianResponse,
  RegisterWalkInRequest,
  RegisterWalkInResponse,
} from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import {
  PROC_ENABLE_PATIENT_PORTAL, PROC_FORMER_MINOR_ACTIVATE, PROC_FORMER_MINOR_LOOKUP, PROC_REGISTER_PATIENT_RECEPTION, PROC_REGISTER_PATIENT_SELF, PROC_REGISTER_STAFF, PROC_REGISTER_TECHNICIAN,
  PROC_REGISTER_WALK_IN,
} from '../dbNames.js';
import { registerWalkIn } from '../adminMock.js';
import { AppError, toApiError } from '../errors.js';
import * as mock from '../identityMock.js';
import * as minorsMock from '../minorsMock.js';
import * as mocks from '../mocks.js';
import { clientAddress } from '../network.js';
import { generateTemporaryPassword, hashPassword, PASSWORD_MAX_LENGTH } from '../password.js';
import * as regMock from '../registrationMock.js';
import { addressBucket, digest, hit, registrationLimits, resetRegistrationLimiter } from '../registrationLimiter.js';
import { onBadPathEncoding, parseDateText, parseIdText } from './catalog.js';
import { generateInitialPassword } from './people.js';

export const registrationRouter = Router();
// The limiter moved to registrationLimiter.ts in 041 (the former-minor routes share it); the tests still import these two from here xd
export { registrationLimits, resetRegistrationLimiter };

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

// Whole years between a date of birth and today, both 'YYYY-MM-DD'
function ageOn(birthDate: string, today: string): number {
  const years = Number(today.slice(0, 4)) - Number(birthDate.slice(0, 4));
  return today.slice(5) < birthDate.slice(5) ? years - 1 : years;
}

const oneContact = (phoneValue: string | null, emailValue: string | null): number => (phoneValue ? 1 : 0) + (emailValue ? 1 : 0);

// The same rules as usp_registrar_cliente_sin_cuenta (044), so the front desk reads which one failed
export function parseWalkInBody(b: Record<string, unknown>, today = localToday()): RegisterWalkInRequest {
  const gender = genderOf(b.gender);
  if (gender === null) throw new AppError('VALIDATION_ERROR', 'Elija el género del cliente.');
  const out: RegisterWalkInRequest = {
    firstName: text(b.firstName, 60)!,
    lastNamePaternal: text(b.lastNamePaternal, 60)!,
    lastNameMaternal: text(b.lastNameMaternal, 60, false),
    gender,
    birthDate: birthDateOf(b.birthDate),
    phone: phone(b.phone),
    contactEmail: email(b.contactEmail, false),
    guardian: null,
  };
  const minor = ageOn(out.birthDate, today) < 18;
  const contacts = oneContact(out.phone ?? null, out.contactEmail ?? null);
  if (contacts > 1) throw new AppError('VALIDATION_ERROR', 'Deje un solo medio de contacto: teléfono o correo.');
  const g = b.guardian === undefined || b.guardian === null ? null : bodyOf(b.guardian);
  if (!minor) {
    if (g) throw new AppError('WALK_IN_GUARDIAN_RULE', 'Un cliente adulto se registra sin tutor.');
    if (contacts === 0) throw new AppError('VALIDATION_ERROR', 'Escriba un medio de contacto: teléfono o correo.');
    return out;
  }
  if (!g) throw new AppError('WALK_IN_GUARDIAN_RULE', 'Un menor se registra solo con su tutor presente: escriba los datos del tutor.');
  const guardianGender = genderOf(g.gender);
  if (guardianGender === null) throw new AppError('VALIDATION_ERROR', 'Elija el género del tutor.');
  out.guardian = {
    firstName: text(g.firstName, 60)!,
    lastNamePaternal: text(g.lastNamePaternal, 60)!,
    lastNameMaternal: text(g.lastNameMaternal, 60, false),
    gender: guardianGender,
    birthDate: birthDateOf(g.birthDate),
    relationship: text(g.relationship, 40)!,
    phone: phone(g.phone),
    contactEmail: email(g.contactEmail, false),
  };
  if (oneContact(out.guardian.phone ?? null, out.guardian.contactEmail ?? null) !== 1) throw new AppError('VALIDATION_ERROR', 'El tutor deja un solo medio de contacto: teléfono o correo.');
  if (ageOn(out.guardian.birthDate, today) < 18) throw new AppError('WALK_IN_GUARDIAN_RULE', 'El tutor debe ser mayor de edad.');
  return out;
}

// POST /api/staff/registration/walk-ins: reception records a customer without an account after the name search found nobody (UI-R07, D-58, D-70); no account
registrationRouter.post('/staff/registration/walk-ins', requireStaffRole('receptionist'), async (req, res) => {
  const w = parseWalkInBody(bodyOf(req.body));
  const name = fullName({ firstName: w.firstName, lastNamePaternal: w.lastNamePaternal, lastNameMaternal: w.lastNameMaternal ?? null });
  let body: RegisterWalkInResponse;
  if (config.useMocks) {
    body = { ...registerWalkIn(name, w.birthDate, w.phone ?? null), fullName: name, isMinor: w.guardian !== null };
  } else {
    const g = w.guardian;
    const date = (v: string | undefined) => (v ? new Date(`${v}T00:00:00Z`) : null);
    const [rows] = await execProc<Record<string, unknown>>(PROC_REGISTER_WALK_IN, {
      hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
      nombre: { type: sql.NVarChar(4000), value: w.firstName },
      apellido_paterno: { type: sql.NVarChar(4000), value: w.lastNamePaternal },
      apellido_materno: { type: sql.NVarChar(4000), value: w.lastNameMaternal ?? null },
      genero: { type: sql.VarChar(100), value: w.gender },
      fecha_nacimiento: { type: sql.Date, value: date(w.birthDate) },
      telefono: { type: sql.VarChar(100), value: w.phone ?? null },
      correo_contacto: { type: sql.NVarChar(4000), value: w.contactEmail ?? null },
      tutor_nombre: { type: sql.NVarChar(4000), value: g?.firstName ?? null },
      tutor_apellido_paterno: { type: sql.NVarChar(4000), value: g?.lastNamePaternal ?? null },
      tutor_apellido_materno: { type: sql.NVarChar(4000), value: g?.lastNameMaternal ?? null },
      tutor_genero: { type: sql.VarChar(100), value: g?.gender ?? null },
      tutor_fecha_nacimiento: { type: sql.Date, value: date(g?.birthDate) },
      tutor_telefono: { type: sql.VarChar(100), value: g?.phone ?? null },
      tutor_correo: { type: sql.NVarChar(4000), value: g?.contactEmail ?? null },
      parentesco: { type: sql.NVarChar(4000), value: g?.relationship ?? null },
    });
    const row = rows?.[0];
    if (!row) throw new AppError('INTERNAL_ERROR');
    body = { customerId: Number(row.customerId), fullName: String(row.fullName), isMinor: Boolean(row.isMinor) };
  }
  noStore(res);
  res.status(201).json(body);
});

// ---- Public adult self-registration (UI-C02) xd

// PROVISIONAL (sin ID; review of 2026-12-06): the route keeps the distinct answers of SPEC-010 (D-60, D-68; CA-02, CA-03) for "CURP taken" (51060), "e-mail
// taken" (51078), "former linked minor, activate your account" (51061) and, since 041, "already registered, go to reception" (51063; D-137: the owner decided it, so the
// record without an account has its own answer). Only one answer stays generic: a CURP that already belongs to a minor with a guardian (the 51062 the database raises for an adult's
// submitted date; D-60 does not accept revealing it). The idea of not enumerating CURP or e-mail at all is a proposal for the owner, not built: it would contradict
// D-60, D-68 and CA-02/CA-03, and a success still differs from a conflict (an e-mail confirmation would close that, and D-76 sends no e-mail). The attempt limit below
// is what slows enumeration down. xd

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
    if (code === 'REGISTRATION_UNDER_18') {
      console.warn(`registration clash: ${code}`); // never a value of the request, not even a hash of it
      throw new AppError('REGISTRATION_NOT_AVAILABLE');
    }
    throw e;
  }
  const body: RegisterPatientResponse = { registered: true };
  res.status(201).json(body);
});

// ---- "Active su cuenta" of a former minor (D-68, D-45; SPEC-008; 041). Public: no session. They share the counters of the self-registration (address bucket and per value) xd

// POST /api/auth/former-minor/lookup body { curp }: the outcome by CURP; the name and birth date come only when the person is eligible (D-68 asks for it; open question 5) xd
registrationRouter.post('/auth/former-minor/lookup', async (req, res) => {
  noStore(res);
  const now = Date.now();
  hit(`ip:${addressBucket(clientAddress(req) ?? 'unknown')}`, registrationLimits.perAddress, now);
  const curp = curpOf(bodyOf(req.body).curp);
  hit(`former-curp:${digest(curp)}`, registrationLimits.perValue, now);
  let out: FormerMinorLookup;
  if (config.useMocks) {
    out = regMock.lookupFormerMinor(curp);
  } else {
    const [rows] = await execProc<Record<string, unknown>>(PROC_FORMER_MINOR_LOOKUP, { curp: { type: sql.VarChar(18), value: curp } });
    const r = rows?.[0];
    if (!r) throw new AppError('INTERNAL_ERROR');
    out = { outcome: r.outcome as FormerMinorLookup['outcome'] };
    if (out.outcome === 'eligible') {
      out.fullName = String(r.fullName);
      out.birthDate = r.birthDate instanceof Date ? r.birthDate.toISOString().slice(0, 10) : String(r.birthDate).slice(0, 10);
    }
  }
  res.json(out);
});

// POST /api/auth/former-minor/activate body { curp, email, password, phone?, gender? }: creates the account of a former minor with the password the person chose (no forced change)
// and ends every active guardian link (D-45). The same validation as the self-registration; a repeat is FORMER_MINOR_NOT_ELIGIBLE; the ids are never sent back xd
registrationRouter.post('/auth/former-minor/activate', async (req, res) => {
  noStore(res);
  const now = Date.now();
  const address = clientAddress(req) ?? 'unknown';
  hit(`ip:${addressBucket(address)}`, registrationLimits.perAddress, now);
  const b = bodyOf(req.body) as Partial<Record<keyof ActivateFormerMinorRequest, unknown>>;
  const password = b.password;
  if (typeof password !== 'string' || password.length < 8 || password.length > PASSWORD_MAX_LENGTH || (b.confirmPassword !== undefined && b.confirmPassword !== password)) throw new AppError('VALIDATION_ERROR');
  const curp = curpOf(b.curp);
  const mail = email(b.email, true)!;
  const tel = phone(b.phone);
  const gender = genderOf(b.gender);
  hit(`former-curp:${digest(curp)}`, registrationLimits.perValue, now);
  hit(`mail:${digest(mail)}`, registrationLimits.perValue, now);
  const passwordHash = await hashPassword(password); // always computed before the database, so a clash costs what a success costs xd
  if (config.useMocks) {
    const identityTaken = await mock.isAccessTaken(mail);
    const rec = regMock.activateFormerMinor(curp, mail, () => identityTaken);
    // The person chose the password, so no D-150 flag. Block 5 unifies the mock patient lists: this account and the record of regMock will hang from one list xd
    await mock.addCreatedPatientAccount({ patientId: rec.patientId, loginEmail: mail, fullName: rec.fullName, birthDate: rec.birthDate, passwordHash, mustChange: false, curp });
  } else {
    await execProc(PROC_FORMER_MINOR_ACTIVATE, {
      curp: { type: sql.VarChar(18), value: curp },
      correo: { type: sql.NVarChar(4000), value: mail },
      hash_contrasena: { type: sql.VarChar(8000), value: passwordHash },
      telefono: { type: sql.VarChar(100), value: tel },
      genero: { type: sql.VarChar(100), value: gender },
      ip_cliente: { type: sql.VarChar(45), value: address === 'unknown' ? null : address },
    });
  }
  const body: RegisterPatientResponse = { registered: true };
  res.status(201).json(body);
});

// ---- Reception enables the portal of an existing adult record without an account (D-137; D-150; D-136) xd

// A record the mock knows by id: the three demo patients, the records of registrationMock (seeded or created) and the minors of minorsMock; block 5 replaces this lookup xd
function mockPortalSubject(patientId: number): { fullName: string; birthDate: string; active: boolean; hasAccount: boolean; formerLinked: boolean; curp?: string } | undefined {
  const demo = mocks.listDemoPatients().find((p) => p.id === patientId);
  if (demo) return { fullName: demo.name, birthDate: demo.birthDate, active: !mocks.isMockInactivePatient(patientId), hasAccount: false, formerLinked: false };
  const rec = regMock.findPatientRecord(patientId);
  if (rec) return { fullName: rec.fullName, birthDate: rec.birthDate, active: true, hasAccount: rec.hasAccount, formerLinked: rec.hadGuardian, curp: rec.curp };
  const minor = minorsMock.minorRecordInfo(patientId);
  return minor ? { fullName: minor.fullName, birthDate: minor.birthDate, active: true, hasAccount: false, formerLinked: false } : undefined;
}

// POST /api/staff/reception/patients/12/portal-access body { loginEmail }: reception verifies an official identification at the desk (not recorded here: open question 16),
// then a temporary password is generated, hashed and shown once. The account must change it at its first sign-in (D-150). The order of the checks is the procedure's:
// the record exists (51242), it is active, an adult and without an account (51309), a former linked minor goes to "Active su cuenta" (51061), then the e-mail (51078) xd
registrationRouter.post('/staff/reception/patients/:patientId/portal-access', requireStaffRole('receptionist'), async (req, res) => {
  const patientId = parseIdText(req.params.patientId);
  const b = bodyOf(req.body) as Partial<Record<keyof EnablePortalAccessRequest, unknown>>;
  const loginEmail = email(b.loginEmail, true)!;
  const temporaryPassword = generateTemporaryPassword();
  const passwordHash = await hashPassword(temporaryPassword);
  let r: { patientId: number; fullName: string };
  if (config.useMocks) {
    const subject = mockPortalSubject(patientId);
    if (!subject) throw new AppError('PATIENT_RECORD_NOT_FOUND');
    if (!subject.active || regMock.ageOn(subject.birthDate) < 18 || subject.hasAccount || (await mock.hasPatientAccount(patientId))) throw new AppError('PORTAL_ACCESS_NOT_ALLOWED');
    if (subject.formerLinked) throw new AppError('CURP_FORMER_LINKED_MINOR');
    if (regMock.emailUsed(loginEmail) || (await mock.isAccessTaken(loginEmail))) throw new AppError('EMAIL_TAKEN');
    // D-150 + D-136: reception set the password, so the account is flagged. Block 5 unifies the mock patient lists (critique B5) xd
    await mock.addCreatedPatientAccount({ patientId, loginEmail, fullName: subject.fullName, birthDate: subject.birthDate, passwordHash, ...(subject.curp === undefined ? {} : { curp: subject.curp }) });
    regMock.markPortalEnabled(patientId, loginEmail);
    r = { patientId, fullName: subject.fullName };
  } else {
    const [rows] = await execProc<Record<string, unknown>>(PROC_ENABLE_PATIENT_PORTAL, {
      hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
      id_paciente: { type: sql.Int, value: patientId },
      correo_acceso: { type: sql.NVarChar(4000), value: loginEmail },
      hash_contrasena: { type: sql.VarChar(8000), value: passwordHash },
      ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
    });
    const row = rows?.[0];
    if (!row) throw new AppError('INTERNAL_ERROR');
    r = { patientId: Number(row.patientId), fullName: String(row.fullName) };
  }
  const body: PortalAccessEnabled = { ...r, loginEmail, temporaryPassword };
  noStore(res);
  res.status(200).json(body);
});

registrationRouter.use(onBadPathEncoding);
