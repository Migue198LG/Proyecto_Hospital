// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Identity service of the server (SPEC-009): one interface, two implementations. The database one calls the stored procedures of
// 013_identidad_sesiones.sql with the SHA-256 of the session token (never the token); the mock one keeps accounts and sessions in memory
// so the screens can be tried with USE_MOCKS=true. xd
import type { AccountStateResponse, ReceptionistAccountItem, Role, SessionPatient } from '../shared/contract.js';
import { config } from './config.js';
import * as db from './identityDb.js';
import * as mock from './identityMock.js';

// What the session says about the signed-in account; the subject of every protected route comes from here and never from the request xd
export interface Actor {
  accountId: number;
  role: Role;
  identifier: string | null;
  displayName: string;
  patientId: number | null;
  employeeId: number | null;
  doctorId: number | null;
  patients: SessionPatient[];
  // The password was set by someone else and not yet changed by its owner (D-150; findings F1, F3, F28); read on every request xd
  mustChangePassword: boolean;
}

export interface Credential {
  accountId: number;
  role: Role;
  passwordHash: string;
  isActive: boolean;
}

// What the database needs to validate a session (D-134, D-135): idle limits per role group (null: off for that group) and the network position xd
export interface SessionCheck {
  staffIdleMinutes: number | null;
  patientIdleMinutes: number | null;
  insideHospitalNetwork: boolean;
}

export interface IdentityService {
  getCredential(access: string): Promise<Credential | undefined>;
  recordFailure(accountId: number | null, access: string, ip: string | null): Promise<void>;
  // Key of the in-process sign-in lock: equal for every spelling the database treats as the same access value (D-103) xd
  accessLockKey(access: string): Promise<string>;
  // Milliseconds left of the D-103 lock of an access value (0: not locked) xd
  accessLockRemainingMs(access: string, maxAttempts: number, lockMinutes: number): Promise<number>;
  // Throws AppError ACCOUNT_INACTIVE or PASSWORD_STALE (the route answers LOGIN_FAILED for the second one) xd
  startSession(accountId: number, verifiedHash: string, tokenHash: Buffer, ip: string | null, maxMinutes: number | null, newHash: string | null): Promise<Actor>;
  // Throws AppError SESSION_INVALID, or OUTSIDE_HOSPITAL_NETWORK for a staff session used from outside (D-134: nothing is refreshed or revoked) xd
  validateSession(tokenHash: Buffer, check: SessionCheck): Promise<Actor>;
  endSession(tokenHash: Buffer): Promise<void>;
  sessionCredential(tokenHash: Buffer): Promise<{ accountId: number; passwordHash: string }>;
  changePassword(tokenHash: Buffer, currentHash: string, newHash: string, revokeOthers: boolean): Promise<void>;
  changeLoginEmail(tokenHash: Buffer, currentHash: string, newEmail: string): Promise<string>;
  updateOwnContact(tokenHash: Buffer, email: string | null, phone: string | null): Promise<void>;
  listReceptionistAccounts(): Promise<ReceptionistAccountItem[]>;
  setReceptionistAccountState(tokenHash: Buffer, targetAccountId: number, active: boolean, reason: string, ip: string | null): Promise<AccountStateResponse>;
  setStaffAccountState(tokenHash: Buffer, employeeId: number, active: boolean, reason: string, ip: string | null): Promise<AccountStateResponse>;
}

export const identity: IdentityService = config.useMocks ? mock : db;
