// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// PROVISIONAL (findings F5 and F12 of the Claude Security scan of 2026-12-07; values open under Q-2 and P-10, like D-103): an in-process attempt
// counter for the own-credential routes. A wrong current password on PATCH /api/me/password, /api/me/email or /api/staff/me/password counts per
// account, and so does every e-mail change that reaches the uniqueness check, because each one tells whether an address already has an account.
// With LOGIN_THROTTLE_MAX_ATTEMPTS attempts in the last LOGIN_THROTTLE_WINDOW_MINUTES minutes (defaults 5 and 15, the sign-in values of D-103)
// the route answers RATE_LIMITED before verifying any password; an explicit empty value of either variable disables the counter, as it disables the
// sign-in throttle. A single Node process (D-85), like the registration limiter xd
import { config } from './config.js';
import { AppError } from './errors.js';

const attempts = new Map<string, number[]>();
const MAX_KEYS = 50000;

// Test helper (called by resetMockIdentity) xd
export function resetOwnChangeLimiter(): void {
  attempts.clear();
}

function limits(): { max: number; windowMs: number } | null {
  const { maxAttempts, windowMinutes } = config.loginThrottle;
  return maxAttempts === null || windowMinutes === null ? null : { max: maxAttempts, windowMs: windowMinutes * 60000 };
}

function recent(key: string, now: number, windowMs: number): number[] {
  return (attempts.get(key) ?? []).filter((t) => now - t < windowMs);
}

// Throws RATE_LIMITED when the key already has the maximum number of attempts in the window; Retry-After is when the oldest counted one ages out xd
export function assertOwnChangeAllowed(key: string): void {
  const l = limits();
  if (!l) return;
  const now = Date.now();
  const list = recent(key, now, l.windowMs);
  if (list.length >= l.max) {
    const freesAt = list[list.length - l.max]! + l.windowMs;
    throw new AppError('RATE_LIMITED', undefined, Math.max(1, Math.ceil((freesAt - now) / 1000)));
  }
}

// Counts one attempt under the key; the least recently touched key is evicted when the map is full xd
export function recordOwnChangeAttempt(key: string): void {
  const l = limits();
  if (!l) return;
  const now = Date.now();
  const list = recent(key, now, l.windowMs);
  list.push(now);
  attempts.delete(key);
  attempts.set(key, list);
  if (attempts.size > MAX_KEYS) attempts.delete(attempts.keys().next().value as string);
}

// A verified current password ends the streak of wrong ones for that account xd
export function clearOwnChangeAttempts(key: string): void {
  attempts.delete(key);
}
