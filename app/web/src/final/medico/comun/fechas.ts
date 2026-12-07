// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Calendar helpers of the doctor's pages: day keys YYYY-MM-DD in hospital time, UTC-only arithmetic, and texts built from ui/format.ts. xd
import { formatDate, formatTime, hospitalDay } from '../../../ui/format.js';

const HOUR_MS = 3_600_000;
const pad = (n: number): string => String(n).padStart(2, '0');

/** Today's hospital day, 'YYYY-MM-DD'. xd */
export const todayKey = (): string => hospitalDay();

/** The hospital day of an instant, 'YYYY-MM-DD'. xd */
export const dayKeyOf = (iso: string): string => hospitalDay(iso);

export const isDayKey = (value: string): boolean => /^\d{4}-\d{2}-\d{2}$/.test(value);

/** The day key `n` days after `key` (n may be negative); pure calendar math, no time zone involved. xd */
export function addDays(key: string, n: number): string {
  const [year, month, day] = key.split('-').map(Number);
  const t = new Date(Date.UTC(year, month - 1, day + n));
  return `${t.getUTCFullYear()}-${pad(t.getUTCMonth() + 1)}-${pad(t.getUTCDate())}`;
}

/** Keys from `from` for `count` days; a negative count gives the days before `from`, newest first. xd */
export function dayRange(from: string, count: number): string[] {
  const step = count < 0 ? -1 : 1;
  return Array.from({ length: Math.abs(count) }, (_, i) => addDays(from, step * (i + (count < 0 ? 1 : 0))));
}

/** 'Jueves 5 de noviembre de 2026' for a day key (noon avoids any change of day). xd */
export const keyDate = (key: string): string => formatDate(`${key}T12:00:00-06:00`);

/** 'Jueves 5 de noviembre de 2026, 9:00 a. m.' xd */
export const dateTime = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;

/** 'jueves 5 de noviembre de 2026', for the middle of a sentence. xd */
export function dateInSentence(iso: string): string {
  const text = formatDate(iso);
  return text.charAt(0).toLowerCase() + text.slice(1);
}

/** 'jueves 5 de noviembre de 2026' for a day key, in the middle of a sentence. xd */
export const keyDateInSentence = (key: string): string => dateInSentence(`${key}T12:00:00-06:00`);

/** 'jueves 5 de noviembre de 2026, 9:00 a. m.', in the middle of a sentence. xd */
export const dateTimeInSentence = (iso: string): string => `${dateInSentence(iso)}, ${formatTime(iso)}`;

/** '9:00 a. m. a 11:00 a. m.' xd */
export const timeRange = (start: string, end: string): string => `${formatTime(start)} a ${formatTime(end)}`;

/** True when both instants fall on the same hospital day. xd */
export const sameDay = (a: string, b: string): boolean => hospitalDay(a) === hospitalDay(b);

/** The instant `hours` after `iso`, as an ISO string (UTC). xd */
export const plusHours = (iso: string, hours: number): string => new Date(Date.parse(iso) + hours * HOUR_MS).toISOString();

/** The current instant as an ISO string. xd */
export const nowIso = (): string => new Date().toISOString();

/** True when the instant `iso` has already passed. xd */
export const isPast = (iso: string): boolean => Date.parse(iso) <= Date.now();

/** The Monday of the calendar week (Monday to Sunday) that holds the day `key`. xd */
export function weekStart(key: string): string {
  const [year, month, day] = key.split('-').map(Number);
  const weekday = new Date(Date.UTC(year, month - 1, day)).getUTCDay();
  return addDays(key, -((weekday + 6) % 7));
}

/** 'jueves 5 de noviembre de 2026' for a day key, for the middle of a sentence. xd */
export function keyInSentence(key: string): string {
  const text = keyDate(key);
  return text.charAt(0).toLowerCase() + text.slice(1);
}
