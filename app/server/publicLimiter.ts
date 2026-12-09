// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Attempt limits of the public payment page (041; D-139: the page takes a folio and a payment reference and has no session). Two counters, in process (D-85), so a restart
// clears them. Per address: every request counts, in a window; this is the only limit that slows guessing. Per folio: only the FAILED attempts count, added over all addresses; the correct pair never consumes or meets that counter
// (publicPayment.ts always looks the pair up first, deliberately: owner question 17), so nobody can lock the real payer out by exhausting the failures of a folio, but for the same reason that counter
// does NOT slow guessing: a correct guess is served anyway and a wrong one is wrong either way (it only turns the 404 into a 429). The per-address limit only SLOWS DOWN guessing; it does not stop enumeration:
// folios and payment references are sequential today (005_procedimientos.sql), so a guesser that already holds one pair can walk to the neighbours one folio at a time, each folio with its
// own failure budget (which does not hold it back), and many addresses multiply the per-address budget. The values are PROVISIONAL (not decided by the owner) and stay so until the owner decides on random payment
// references (open question B7/8; generation is not changed here). Accepted trade-off (open question 17): a folio's failures can be exhausted by a stranger, which only blocks wrong guesses.
// The pattern is that of registrationLimiter.ts. xd
import { AppError } from './errors.js';

const toInt = (raw: string | undefined, fallback: number) => (raw !== undefined && /^\d{1,6}$/.test(raw) && Number(raw) > 0 ? Number(raw) : fallback);

export const publicPaymentLimits = {
  perAddress: toInt(process.env.PUBLIC_PAYMENT_MAX_PER_ADDRESS, 20),
  failuresPerFolio: toInt(process.env.PUBLIC_PAYMENT_MAX_FAILURES_PER_FOLIO, 20),
  windowMs: toInt(process.env.PUBLIC_PAYMENT_WINDOW_MINUTES, 15) * 60000,
};

const byAddress = new Map<string, number[]>();
const failuresByFolio = new Map<string, number[]>();
const MAX_KEYS = 50000;

export function resetPublicLimiter(): void {
  byAddress.clear();
  failuresByFolio.clear();
}

function fresh(map: Map<string, number[]>, key: string, now: number): number[] {
  return (map.get(key) ?? []).filter((t) => now - t < publicPaymentLimits.windowMs);
}

function store(map: Map<string, number[]>, key: string, times: number[]): void {
  map.delete(key);
  map.set(key, times); // re-inserted at the end: a blocked key is the last to be evicted when the map is full
  if (map.size > MAX_KEYS) map.delete(map.keys().next().value as string);
}

function limited(times: number[], now: number): AppError {
  const oldest = times[0] ?? now;
  return new AppError('RATE_LIMITED', undefined, Math.max(1, Math.ceil((oldest + publicPaymentLimits.windowMs - now) / 1000)));
}

// Counts a request of the address bucket; RATE_LIMITED when it already has the maximum in the window xd
export function countAddress(bucket: string, now: number): void {
  const times = fresh(byAddress, bucket, now);
  if (times.length >= publicPaymentLimits.perAddress) {
    store(byAddress, bucket, times);
    throw limited(times, now);
  }
  times.push(now);
  store(byAddress, bucket, times);
}

// A failed attempt on the folio: RATE_LIMITED when the folio already has the maximum of failures, otherwise it is counted (the caller then answers its own 404) xd
export function countFolioFailure(folioKey: string, now: number): void {
  const times = fresh(failuresByFolio, folioKey, now);
  if (times.length >= publicPaymentLimits.failuresPerFolio) {
    store(failuresByFolio, folioKey, times);
    throw limited(times, now);
  }
  times.push(now);
  store(failuresByFolio, folioKey, times);
}
