// Owner: front teams (access, patient, reception, cashier and administration). Changes through a reviewed PR.
// Calendar arithmetic on 'YYYY-MM-DD' days and instants in hospital time (UTC-6 all year since 2022), without the laptop's time zone.
const pad = (n: number): string => String(n).padStart(2, '0');
const HOUR_MS = 3_600_000;

function utc(day: string): Date {
  const [y = 0, m = 1, d = 1] = day.split('-').map(Number);
  return new Date(Date.UTC(y, m - 1, d));
}

/** The day `n` days after `day` (negative goes back). */
export function addDays(day: string, n: number): string {
  const t = utc(day);
  t.setUTCDate(t.getUTCDate() + n);
  return `${t.getUTCFullYear()}-${pad(t.getUTCMonth() + 1)}-${pad(t.getUTCDate())}`;
}

/** 0 = Sunday … 6 = Saturday. */
export const weekday = (day: string): number => utc(day).getUTCDay();

/** The instant of `minutes` after midnight of `day` in hospital time. */
export const isoAt = (day: string, minutes: number): string => `${day}T${pad(Math.floor(minutes / 60))}:${pad(minutes % 60)}:00-06:00`;

export const addHours = (iso: string, hours: number): string => new Date(Date.parse(iso) + hours * HOUR_MS).toISOString();

/** Hours from now until the instant (negative once it passed). */
export const hoursUntil = (iso: string): number => (Date.parse(iso) - Date.now()) / HOUR_MS;

/** Whole years from a birth date to a day, both 'YYYY-MM-DD'. */
export function yearsBetween(birth: string, day: string): number {
  return Number(day.slice(0, 4)) - Number(birth.slice(0, 4)) - (day.slice(5) < birth.slice(5) ? 1 : 0);
}

/** The same day `n` months later, clamped to the month's last day (31 Jan + 1 → 28 or 29 Feb). */
export function addMonths(day: string, n: number): string {
  const [y = 0, m = 1, d = 1] = day.split('-').map(Number);
  const first = new Date(Date.UTC(y, m - 1 + n, 1));
  const last = new Date(Date.UTC(first.getUTCFullYear(), first.getUTCMonth() + 1, 0)).getUTCDate();
  return `${first.getUTCFullYear()}-${pad(first.getUTCMonth() + 1)}-${pad(Math.min(d, last))}`;
}

/** Number of days of the month of 'YYYY-MM'. */
export function daysInMonth(month: string): number {
  const [y = 0, m = 1] = month.split('-').map(Number);
  return new Date(Date.UTC(y, m, 0)).getUTCDate();
}
