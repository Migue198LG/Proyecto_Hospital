// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// A new temporary password for an existing account (D-136, D-149; 040_contrasena_temporal.sql). Reception does it for patient, doctor and cashier accounts and
// the administrator for receptionist accounts, after the holder shows an official identification at the hospital. Mounted under /api/staff, behind the
// hospital network; each route then runs session and role (D-41). The password is generated here with the cryptographic generator, hashed with Argon2id
// (D-88), sent to the database only as a hash and returned once (no-store); it is never logged. The account must change it at its next sign-in (D-150) and
// its sessions are revoked. PROVISIONAL (owner has not decided): rejecting an inactive account (409), revoking all sessions, and not cutting the D-103 lockout streak xd
import { Router, type Request, type Response } from 'express';
import type { TemporaryPasswordResponse } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_ISSUE_TEMPORARY_PASSWORD } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../identityMock.js';
import * as minorsMock from '../minorsMock.js';
import { isMockInactivePatient } from '../mocks.js';
import { clientAddress } from '../network.js';
import { generateTemporaryPassword, hashPassword } from '../password.js';
import * as regMock from '../registrationMock.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

export const temporaryPasswordsRouter = Router();

type Kind = 'account' | 'employee' | 'patient';

// A patient record that has no account (a minor, or an adult that reception registered without one) in the mock: block 5 replaces both helpers with one patient list xd
const recordWithoutAccount = (patientId: number) => regMock.isMockPatientRecord(patientId) || minorsMock.isMockMinorRecord(patientId);

// Shared behavior: the id is validated before any work, the body is not read (D-149 asks for no reason), and the answer is never cached xd
async function issue(req: Request, res: Response, kind: Kind, rawId: unknown): Promise<void> {
  const id = parseIdText(rawId);
  const temporaryPassword = generateTemporaryPassword();
  const passwordHash = await hashPassword(temporaryPassword);
  let row: { accountId: number; role: TemporaryPasswordResponse['role']; identifier: string | null; issuedAt: string };
  if (config.useMocks) {
    row = await mock.issueTemporaryPassword(req.sessionTokenHash!, kind, id, passwordHash, recordWithoutAccount, isMockInactivePatient);
  } else {
    const [rows] = await execProc<Record<string, unknown>>(PROC_ISSUE_TEMPORARY_PASSWORD, {
      hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
      tipo_objetivo: { type: sql.VarChar(10), value: kind },
      id_objetivo: { type: sql.Int, value: id },
      hash_contrasena: { type: sql.VarChar(8000), value: passwordHash },
      ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
    });
    const r = rows?.[0];
    if (!r) throw new AppError('INTERNAL_ERROR');
    row = {
      accountId: Number(r.accountId),
      role: r.role as TemporaryPasswordResponse['role'],
      identifier: r.identifier === null ? null : String(r.identifier),
      issuedAt: toOffsetIso(r.issuedAt as Date),
    };
  }
  const body: TemporaryPasswordResponse = { ...row, temporaryPassword };
  res.setHeader('Cache-Control', 'no-store'); // the temporary password is shown once xd
  res.status(200).json(body);
}

// POST /api/staff/reception/staff/:employeeId/temporary-password: the account of a doctor or a cashier (a technician has no account: ACCOUNT_NOT_FOUND) xd
temporaryPasswordsRouter.post('/reception/staff/:employeeId/temporary-password', requireStaffRole('receptionist'), async (req, res) => {
  await issue(req, res, 'employee', req.params.employeeId);
});

// POST /api/staff/reception/patients/:patientId/temporary-password: the account of a patient, or of a guardian who is a patient; a record without an account is ACCOUNT_NOT_FOUND xd
temporaryPasswordsRouter.post('/reception/patients/:patientId/temporary-password', requireStaffRole('receptionist'), async (req, res) => {
  await issue(req, res, 'patient', req.params.patientId);
});

// POST /api/staff/admin/receptionist-accounts/:accountId/temporary-password: the administrator on receptionist accounts only (D-149; P-02 leaves administrators out) xd
temporaryPasswordsRouter.post('/admin/receptionist-accounts/:accountId/temporary-password', requireStaffRole('administrator'), async (req, res) => {
  await issue(req, res, 'account', req.params.accountId);
});

temporaryPasswordsRouter.use(onBadPathEncoding);
