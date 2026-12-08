// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// State of «Fecha y horario» of a service purchase: a day, shift and hour for each service (D-83).
import { readServices } from '../paciente-comun/draft.js';
import { addDays, addMonths, isoAt } from '../ui/days.js';
import { hospitalDay, hospitalMinutes } from '../ui/format.js';

export type Shift = 'mat' | 'ves' | 'noc';
export const SHIFTS: Record<Shift, { name: string; meta: string; from: number; to: number }> = {
  mat: { name: 'Turno matutino', meta: '7:00 a. m. a 2:00 p. m.', from: 420, to: 810 },
  ves: { name: 'Turno vespertino', meta: '2:00 p. m. a 9:00 p. m.', from: 840, to: 1230 },
  noc: { name: 'Turno nocturno', meta: '9:00 p. m. de este día a 7:00 a. m. del día siguiente.', from: 1260, to: 1800 },
};
export const ORDER: Shift[] = ['mat', 'ves', 'noc'];

export interface Pick {
  month: string;
  day: string | undefined;
  shift: Shift | undefined;
  /** Minutes after midnight of `day`; the night shift goes past 1440 into the next day. */
  hour: number | undefined;
}

export const draft = readServices();
export const today = hospitalDay();
export const lastDay = addMonths(today, 3);
const nowMinutes = hospitalMinutes(new Date().toISOString());
// D-83: from the next 30-minute slot of today.
const firstMs = Date.parse(isoAt(today, 0)) + (Math.floor(nowMinutes / 30) * 30 + 30) * 60_000;

/** The instant a start of `day` stands for, also past midnight. */
export const startOf = (day: string, t: number): string => (t >= 1440 ? isoAt(addDays(day, 1), t - 1440) : isoAt(day, t));

export function startsOf(day: string, sh: Shift): number[] {
  if (day < today || day > lastDay) return [];
  const out: number[] = [];
  for (let t = SHIFTS[sh].from; t <= SHIFTS[sh].to; t += 30) if (Date.parse(startOf(day, t)) >= firstMs) out.push(t);
  return out;
}

function pickOf(startAt: string): Pick {
  if (!startAt) return { month: today.slice(0, 7), day: undefined, shift: undefined, hour: undefined };
  const m = hospitalMinutes(startAt);
  const day = m < 420 ? addDays(hospitalDay(startAt), -1) : hospitalDay(startAt);
  const hour = m < 420 ? m + 1440 : m;
  return { month: day.slice(0, 7), day, shift: hour >= 1260 ? 'noc' : hour >= 840 ? 'ves' : 'mat', hour };
}

const picks: Record<string, Pick> = {};
for (const l of draft?.lines ?? []) picks[l.key] = pickOf(l.startAt);

export const state = {
  picks,
  current: draft?.lines.find((l) => !l.startAt)?.key ?? draft?.lines[0]?.key ?? '',
  tried: false,
};

export const pick = (key: string): Pick => state.picks[key] ?? { month: today.slice(0, 7), day: undefined, shift: undefined, hour: undefined };
export const missing = (): string | undefined => draft?.lines.find((l) => !l.startAt)?.key;
