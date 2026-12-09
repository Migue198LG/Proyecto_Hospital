// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Attempt limits of the public registration routes: the adult self-registration and, since 041, the former-minor lookup and activation (routes/registration.ts). In process (D-85),
// so a restart clears it. Extracted from registration.ts so the three routes share one set of counters and one address bucket. xd
import { createHash } from 'node:crypto';
import { AppError } from './errors.js';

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
export function hit(key: string, max: number, now: number): void {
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

export const digest = (v: string) => createHash('sha256').update(v).digest('hex');

// One bucket per IPv4 address and per IPv6 /64 (a single subscriber holds a whole /64) xd
export function addressBucket(address: string): string {
  if (!address.includes(':')) return address;
  const [head = '', tail] = address.split('::');
  const first = head === '' ? [] : head.split(':');
  const last = tail === undefined || tail === '' ? [] : tail.split(':');
  const groups = tail === undefined ? first : [...first, ...Array(Math.max(0, 8 - first.length - last.length)).fill('0'), ...last];
  return `${groups.slice(0, 4).map((g) => g.toLowerCase().padStart(4, '0')).join(':')}::/64`;
}

