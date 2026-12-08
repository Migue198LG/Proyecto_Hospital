// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Staff own credentials and account states (SPEC-009, SPEC-004). Mounted under /api/staff, behind requireHospitalNetwork; each route then
// runs session and role before reading anything. xd
import { Router } from 'express';
import type { AccountStateRequest, StaffAccountStateRequest, UpdateStaffContactRequest } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { AppError } from '../errors.js';
import { identity } from '../identity.js';
import { clientAddress, requireNetworkUnlessDoctor } from '../network.js';
import { changeOwnPassword } from './me.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

export const accountsRouter = Router();

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}

function reasonOf(value: unknown): string {
  if (typeof value !== 'string') throw new AppError('VALIDATION_ERROR');
  const v = value.trim();
  if (v.length === 0 || v.length > 300) throw new AppError('VALIDATION_ERROR');
  return v;
}

// PATCH /api/staff/me/contact: only the contact e-mail and phone of the own employee record (MED-10); any other field is rejected (CA-16).
// The doctor's profile is a non-clinical function: reachable from outside the hospital network with a session (D-99) xd
accountsRouter.patch('/me/contact', requireStaffRole('doctor'), requireNetworkUnlessDoctor, async (req, res) => {
  const b = bodyOf(req.body);
  const keys = Object.keys(b);
  if (keys.length !== 2 || !keys.includes('contactEmail') || !keys.includes('phone')) throw new AppError('VALIDATION_ERROR');
  const { contactEmail, phone } = b as unknown as UpdateStaffContactRequest;
  if ((contactEmail !== null && typeof contactEmail !== 'string') || (phone !== null && typeof phone !== 'string')) throw new AppError('VALIDATION_ERROR');
  // The same limits as the procedure (254 and 20 after trimming): an oversized value is a 400 in mock and database modes alike (Codex review of PR 9) xd
  if ((contactEmail !== null && contactEmail.trim().length > 254) || (phone !== null && phone.trim().length > 20)) throw new AppError('VALIDATION_ERROR');
  await identity.updateOwnContact(req.sessionTokenHash!, contactEmail, phone);
  res.status(204).end();
});

// PATCH /api/staff/me/password: every staff role changes its own password (owner's answer D-150, findings F1/F3/F28; the doctor MED-10). Reception, cash
// desk and administration stay network-only; the doctor may use it off site (D-99) xd
accountsRouter.patch('/me/password', requireStaffRole('doctor', 'receptionist', 'cashier', 'administrator'), requireNetworkUnlessDoctor, async (req, res) => {
  await changeOwnPassword(req.sessionTokenHash!, req.body, req.actor!.mustChangePassword);
  res.status(204).end();
});

// GET /api/staff/admin/receptionist-accounts (UI-A02; no hash, no e-mail) xd
accountsRouter.get('/admin/receptionist-accounts', requireStaffRole('administrator'), async (_req, res) => {
  res.json(await identity.listReceptionistAccounts());
});

// POST /api/staff/admin/receptionist-accounts/:accountId/deactivate and /reactivate with { reason }: the administrator on receptionists only (D-47) xd
for (const [action, active] of [['deactivate', false], ['reactivate', true]] as const) {
  accountsRouter.post(`/admin/receptionist-accounts/:accountId/${action}`, requireStaffRole('administrator'), async (req, res) => {
    const accountId = parseIdText(req.params.accountId);
    const reason = reasonOf((bodyOf(req.body) as Partial<AccountStateRequest>).reason);
    res.json(await identity.setReceptionistAccountState(req.sessionTokenHash!, accountId, active, reason, clientAddress(req) ?? null));
  });
}

// POST /api/staff/reception/staff/:employeeId/status with { active, reason }: reception on doctors and cashiers (D-35). Deactivating a doctor depends
// on the doctor's assigned pending appointments: a doctor with any is rejected with 409 DOCTOR_DEACTIVATION_BLOCKED and their folios (D-126) xd
accountsRouter.post('/reception/staff/:employeeId/status', requireStaffRole('receptionist'), async (req, res) => {
  const employeeId = parseIdText(req.params.employeeId);
  const b = bodyOf(req.body) as Partial<StaffAccountStateRequest>;
  if (typeof b.active !== 'boolean') throw new AppError('VALIDATION_ERROR');
  const reason = reasonOf(b.reason);
  res.json(await identity.setStaffAccountState(req.sessionTokenHash!, employeeId, b.active, reason, clientAddress(req) ?? null));
});

accountsRouter.use(onBadPathEncoding);
