// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Own-credential changes of the patient (D-64; SPEC-009/CA-14, CA-15). The current password is verified here (Argon2id, D-88) and the database
// compares the hash it was verified against under lock, so a concurrent change cannot overwrite a newer password (CA-17). xd
import { Router } from 'express';
import type { ChangeLoginEmailRequest, ChangePasswordRequest } from '../../shared/contract.js';
import { requirePatient } from '../auth.js';
import { config } from '../config.js';
import { AppError } from '../errors.js';
import { identity } from '../identity.js';
import { assertOwnChangeAllowed, clearOwnChangeAttempts, recordOwnChangeAttempt, releaseOwnChangeAttempt } from '../ownChangeLimiter.js';
import { hashPassword, PASSWORD_MAX_LENGTH, verifyPassword } from '../password.js';

export const meRouter = Router();

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}

function password(value: unknown): string {
  if (typeof value !== 'string' || value.length === 0 || value.length > PASSWORD_MAX_LENGTH) throw new AppError('VALIDATION_ERROR');
  return value;
}

// Verifies the current password of the session's account. Wrong ones count per account and, at the limit, the route answers RATE_LIMITED before
// verifying (findings F12 and F5 of the security scan; ownChangeLimiter.ts); a verified one ends the streak. The attempt is counted before the
// Argon2id verification is awaited, so parallel guesses cannot all pass the check before any is counted xd
async function verifyCurrentPassword(accountId: number, storedHash: string, current: string): Promise<void> {
  const key = `password:${accountId}`;
  assertOwnChangeAllowed(key);
  recordOwnChangeAttempt(key);
  if (!(await verifyPassword(storedHash, current))) throw new AppError('CURRENT_PASSWORD_WRONG');
  clearOwnChangeAttempts(key);
}

// Password change shared by the patient and the doctor: current password, new password and confirmation (CA-14).
// A wrong current password answers 403 without calling the change and without an event xd
// A forced change (D-119) always revokes the account's other sessions, whatever PASSWORD_REVOKE_OTHER_SESSIONS says: a session opened with the
// password someone else set must not become usable once the mark is cleared xd
export async function changeOwnPassword(tokenHash: Buffer, rawBody: unknown, forced: boolean): Promise<void> {
  const b = bodyOf(rawBody) as Partial<Record<keyof ChangePasswordRequest, unknown>>;
  const current = password(b.currentPassword);
  const next = password(b.newPassword);
  if (password(b.confirmPassword) !== next) throw new AppError('VALIDATION_ERROR');
  // D-119 rule 5: 8 characters at least and different from the current one; checked before the limiter and Argon2id work xd
  if (next.length < 8 || next === current) throw new AppError('VALIDATION_ERROR');
  const stored = await identity.sessionCredential(tokenHash);
  await verifyCurrentPassword(stored.accountId, stored.passwordHash, current);
  await identity.changePassword(tokenHash, stored.passwordHash, await hashPassword(next), forced || config.session.revokeOtherSessionsOnPasswordChange);
}

// PATCH /api/me/password xd
meRouter.patch('/me/password', requirePatient, async (req, res) => {
  await changeOwnPassword(req.sessionTokenHash!, req.body, req.actor!.mustChangePassword);
  res.status(204).end();
});

// PATCH /api/me/email: the new e-mail becomes the login identifier (D-64); stored trimmed and lowercase. "Ya existe una cuenta con este correo"
// stays (D-60), but every change that reaches the uniqueness check counts per account, so the route cannot be used to test many addresses (finding
// F5 of the security scan) xd
meRouter.patch('/me/email', requirePatient, async (req, res) => {
  const b = bodyOf(req.body) as Partial<Record<keyof ChangeLoginEmailRequest, unknown>>;
  const current = password(b.currentPassword);
  if (typeof b.newEmail !== 'string') throw new AppError('VALIDATION_ERROR');
  const email = b.newEmail.trim().toLowerCase();
  if (email.length === 0 || email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new AppError('VALIDATION_ERROR');
  const stored = await identity.sessionCredential(req.sessionTokenHash!);
  const emailKey = `email:${stored.accountId}`;
  assertOwnChangeAllowed(emailKey);
  // Counted before the first await, like the password, so parallel changes cannot all pass the check; taken back when the current password does
  // not verify, because such a request never reaches the uniqueness check xd
  const counted = recordOwnChangeAttempt(emailKey);
  try {
    await verifyCurrentPassword(stored.accountId, stored.passwordHash, current);
  } catch (error) {
    releaseOwnChangeAttempt(emailKey, counted);
    throw error;
  }
  const loginEmail = await identity.changeLoginEmail(req.sessionTokenHash!, stored.passwordHash, email);
  res.json({ loginEmail });
});
