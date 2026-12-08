// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Database implementation of the identity service: only stored procedures and one view (D-51). The session token never reaches
// the database, only its SHA-256 as binary(32). Passwords are verified by the caller (Argon2id, D-88); the procedures compare hashes. xd
import type { AccountStateResponse, ReceptionistAccountItem, Role, SessionPatient } from '../shared/contract.js';
import { execProc, getPool, sql } from './db.js';
import {
  PROC_CHANGE_OWN_LOGIN_EMAIL, PROC_CHANGE_OWN_PASSWORD, PROC_ACCESS_LOCK, PROC_ACCESS_LOCK_KEY, PROC_END_SESSION, PROC_GET_CREDENTIAL, PROC_GET_SESSION_CREDENTIAL,
  PROC_RECORD_FAILED_LOGIN, PROC_SET_RECEPTIONIST_ACCOUNT_STATE, PROC_SET_STAFF_ACCOUNT_STATE, PROC_START_SESSION, PROC_UPDATE_OWN_STAFF_CONTACT,
  PROC_VALIDATE_SESSION, VIEW_ADMIN_RECEPTIONIST_ACCOUNTS,
} from './dbNames.js';
import { AppError } from './errors.js';
import type { Actor, Credential, SessionCheck } from './identity.js';
import { toOffsetIso } from './time.js';

const TOKEN = (value: Buffer) => ({ type: sql.VarBinary(32), value });

interface ActorRow {
  accountId: number;
  role: Role;
  identifier: string | null;
  displayName: string;
  patientId: number | null;
  employeeId: number | null;
  doctorId: number | null;
  mustChangePassword: unknown; // bit column of usp_leer_actor_sesion (D-150) xd
}

// The session procedures answer two result sets: the account and the patients it may act for xd
function toActor(sets: Array<Record<string, unknown>[]>): Actor {
  const row = sets[0]?.[0] as unknown as ActorRow | undefined;
  if (!row) throw new AppError('INTERNAL_ERROR');
  const patients = (sets[1] ?? []).map((p) => ({
    patientId: Number(p.patientId),
    name: String(p.name),
    birthDate: String(p.birthDate),
    isOwn: Boolean(p.isOwn),
    isMinor: Boolean(p.isMinor),
  })) satisfies SessionPatient[];
  return {
    accountId: row.accountId,
    role: row.role,
    identifier: row.identifier,
    displayName: row.displayName,
    patientId: row.patientId,
    employeeId: row.employeeId,
    doctorId: row.doctorId,
    patients,
    mustChangePassword: Boolean(row.mustChangePassword),
  };
}

export async function getCredential(access: string): Promise<Credential | undefined> {
  const [rows] = await execProc<Credential>(PROC_GET_CREDENTIAL, { acceso: { type: sql.NVarChar(4000), value: access } });
  const r = rows?.[0];
  return r ? { accountId: r.accountId, role: r.role, passwordHash: r.passwordHash, isActive: Boolean(r.isActive) } : undefined;
}

export async function recordFailure(accountId: number | null, access: string, ip: string | null): Promise<void> {
  await execProc(PROC_RECORD_FAILED_LOGIN, {
    id_cuenta: { type: sql.Int, value: accountId },
    acceso: { type: sql.NVarChar(4000), value: access },
    ip_cliente: { type: sql.VarChar(45), value: ip },
  });
}

// Key of the in-process sign-in lock, computed by the database so every spelling its collation treats as equal gets the same one (D-103) xd
export async function accessLockKey(access: string): Promise<string> {
  const [rows] = await execProc<{ lockKey: number }>(PROC_ACCESS_LOCK_KEY, { acceso: { type: sql.NVarChar(4000), value: access } });
  return String(rows?.[0]?.lockKey ?? '');
}

// Milliseconds left of the lock of an access value (0 when it is not locked): 5 consecutive failures lock it for the window from the 5th (D-103) xd
export async function accessLockRemainingMs(access: string, maxAttempts: number, lockMinutes: number): Promise<number> {
  const [rows] = await execProc<{ lockRemainingMs: number }>(PROC_ACCESS_LOCK, {
    acceso: { type: sql.NVarChar(4000), value: access },
    max_intentos: { type: sql.Int, value: maxAttempts },
    minutos_bloqueo: { type: sql.Int, value: lockMinutes },
  });
  return Number(rows?.[0]?.lockRemainingMs ?? 0);
}

export async function startSession(accountId: number, verifiedHash: string, tokenHash: Buffer, ip: string | null, maxMinutes: number | null, newHash: string | null): Promise<Actor> {
  const sets = await execProc<Record<string, unknown>>(PROC_START_SESSION, {
    id_cuenta: { type: sql.Int, value: accountId },
    hash_verificado: { type: sql.VarChar(8000), value: verifiedHash },
    hash_token: TOKEN(tokenHash),
    ip_cliente: { type: sql.VarChar(45), value: ip },
    minutos_vida_maxima: { type: sql.Int, value: maxMinutes },
    hash_nuevo: { type: sql.VarChar(8000), value: newHash },
  });
  return toActor(sets);
}

export async function validateSession(tokenHash: Buffer, check: SessionCheck): Promise<Actor> {
  const sets = await execProc<Record<string, unknown>>(PROC_VALIDATE_SESSION, {
    hash_token: TOKEN(tokenHash),
    minutos_inactividad_personal: { type: sql.Int, value: check.staffIdleMinutes },
    minutos_inactividad_paciente: { type: sql.Int, value: check.patientIdleMinutes },
    en_red_hospital: { type: sql.Bit, value: check.insideHospitalNetwork },
  });
  return toActor(sets);
}

export async function endSession(tokenHash: Buffer): Promise<void> {
  await execProc(PROC_END_SESSION, { hash_token: TOKEN(tokenHash) });
}

export async function sessionCredential(tokenHash: Buffer): Promise<{ accountId: number; passwordHash: string }> {
  const [rows] = await execProc<{ accountId: number; passwordHash: string }>(PROC_GET_SESSION_CREDENTIAL, { hash_token: TOKEN(tokenHash) });
  const r = rows?.[0];
  if (!r) throw new AppError('SESSION_INVALID');
  return r;
}

export async function changePassword(tokenHash: Buffer, currentHash: string, newHash: string, revokeOthers: boolean): Promise<void> {
  await execProc(PROC_CHANGE_OWN_PASSWORD, {
    hash_token: TOKEN(tokenHash),
    hash_actual_verificado: { type: sql.VarChar(8000), value: currentHash },
    hash_nuevo: { type: sql.VarChar(8000), value: newHash },
    revocar_otras: { type: sql.Bit, value: revokeOthers },
  });
}

export async function changeLoginEmail(tokenHash: Buffer, currentHash: string, newEmail: string): Promise<string> {
  const [rows] = await execProc<{ loginEmail: string }>(PROC_CHANGE_OWN_LOGIN_EMAIL, {
    hash_token: TOKEN(tokenHash),
    hash_actual_verificado: { type: sql.VarChar(8000), value: currentHash },
    correo_nuevo: { type: sql.NVarChar(4000), value: newEmail },
  });
  return String(rows?.[0]?.loginEmail ?? newEmail.trim().toLowerCase());
}

export async function updateOwnContact(tokenHash: Buffer, email: string | null, phone: string | null): Promise<void> {
  await execProc(PROC_UPDATE_OWN_STAFF_CONTACT, {
    hash_token: TOKEN(tokenHash),
    // Same width as the procedure parameters: an oversized value reaches SQL whole and is rejected as VALIDATION_ERROR, never cut or a 500 xd
    correo_contacto: { type: sql.NVarChar(4000), value: email },
    telefono: { type: sql.VarChar(8000), value: phone },
  });
}

export async function listReceptionistAccounts(): Promise<ReceptionistAccountItem[]> {
  const result = await (await getPool())
    .request()
    .query(`SELECT accountId, identifier, name, isActive, createdAt, deactivatedAt, reactivatedAt FROM ${VIEW_ADMIN_RECEPTIONIST_ACCOUNTS} ORDER BY identifier`);
  const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : null);
  return result.recordset.map((r) => ({
    accountId: Number(r.accountId),
    identifier: String(r.identifier),
    name: String(r.name),
    isActive: Boolean(r.isActive),
    createdAt: iso(r.createdAt) ?? '',
    deactivatedAt: iso(r.deactivatedAt),
    reactivatedAt: iso(r.reactivatedAt),
  }));
}

function toStateResponse(row: Record<string, unknown> | undefined): AccountStateResponse {
  if (!row) throw new AppError('INTERNAL_ERROR');
  return { accountId: Number(row.accountId), isActive: Boolean(row.isActive), changedAt: row.changedAt instanceof Date ? toOffsetIso(row.changedAt) : String(row.changedAt) };
}

export async function setReceptionistAccountState(tokenHash: Buffer, targetAccountId: number, active: boolean, reason: string, ip: string | null): Promise<AccountStateResponse> {
  const [rows] = await execProc<Record<string, unknown>>(PROC_SET_RECEPTIONIST_ACCOUNT_STATE, {
    hash_token: TOKEN(tokenHash),
    id_cuenta_objetivo: { type: sql.Int, value: targetAccountId },
    activar: { type: sql.Bit, value: active },
    motivo: { type: sql.NVarChar(4000), value: reason },
    ip_cliente: { type: sql.VarChar(45), value: ip },
  });
  return toStateResponse(rows?.[0]);
}

export async function setStaffAccountState(tokenHash: Buffer, employeeId: number, active: boolean, reason: string, ip: string | null): Promise<AccountStateResponse> {
  const [rows] = await execProc<Record<string, unknown>>(PROC_SET_STAFF_ACCOUNT_STATE, {
    hash_token: TOKEN(tokenHash),
    id_empleado: { type: sql.Int, value: employeeId },
    activar: { type: sql.Bit, value: active },
    motivo: { type: sql.NVarChar(4000), value: reason },
    ip_cliente: { type: sql.VarChar(45), value: ip },
  });
  return toStateResponse(rows?.[0]);
}
