// Owner: team front-paciente (UI-P01–UI-P16). Other teams change this file only through a reviewed PR.
// Texts about an appointment shared by Inicio, Citas and the booking pages, all in hospital time.
import { el } from '../ui/dom.js';
import { addDays, addHours } from '../ui/days.js';
import { formatDate, formatDay, formatMoney, formatTime, hospitalDay } from '../ui/format.js';
import { STATUS_TONE, statusChip } from '../ui/look-list.js';
import { STATUS_CHIP_LG } from './look.js';
import { STATUS, type Appointment } from './records.js';

const lower = (t: string): string => t.charAt(0).toLowerCase() + t.slice(1);

/** «mañana, miércoles 18 de noviembre de 2026, 10:00 a. m.» */
export function when(iso: string): string {
  const day = hospitalDay(iso);
  const today = hospitalDay();
  const pre = day === today ? 'hoy, ' : day === addDays(today, 1) ? 'mañana, ' : '';
  return `${pre}${lower(formatDate(iso))}, ${formatTime(iso)}`;
}

/** Check-in window: 15 minutes before to 15 minutes after the start (D-128; D-131). */
export function arrival(startAt: string): string {
  const day = hospitalDay(startAt);
  const today = hospitalDay();
  const of = day === today ? ' de hoy' : day === addDays(today, 1) ? ' de mañana' : ` del ${lower(formatDay(day))}`;
  return `${formatTime(addHours(startAt, -0.25))} y ${formatTime(addHours(startAt, 0.25))}${of}`;
}

/** «Pague hoy antes de las 6:00 p. m.» or «Pague antes del lunes 2 de noviembre de 2026, 6:00 p. m.» */
export function payAction(a: Appointment): string {
  const due = a.paymentDeadline;
  if (!due) return 'Pague su consulta';
  return hospitalDay(due) === hospitalDay() ? `Pague hoy antes de las ${formatTime(due)}` : `Pague antes del ${lower(formatDate(due))}, ${formatTime(due)}`;
}

export function statusText(a: Appointment): string {
  return a.freeOrigin && a.statusNo === 2 ? 'Sin costo, pendiente por atender' : STATUS[a.statusNo] ?? a.status;
}

/** The appointment's state as a bordered chip with a shape and its text. xd */
export const statusLabel = (a: Appointment): HTMLElement => statusChip(statusText(a), STATUS_TONE[a.statusNo] ?? 'normal');

/** The same chip, large, for under a page title. xd */
export const statusLabelLg = (a: Appointment): HTMLElement =>
  el('span', { class: STATUS_CHIP_LG[STATUS_TONE[a.statusNo] ?? 'normal'], text: statusText(a) });

/** Refund policy of a consultation (D-36; D-75): 100% up to 48 h before, 50% up to 24 h before, then nothing. */
export function refundPolicy(startAt: string, price: number): string[] {
  const m = (pct: number): string => (price ? ` ${formatMoney((price * pct) / 100)} (${pct}%)` : ` el ${pct}%`);
  const at = (iso: string): string => `${lower(formatDate(iso))} a las ${formatTime(iso)}`;
  return [
    `Hasta el ${at(addHours(startAt, -48))}:${m(100)}.`,
    `Después, hasta el ${at(addHours(startAt, -24))}:${m(50)}.`,
    'Después de esa hora y antes de la consulta: puede cancelar, pero sin reembolso.',
  ];
}

export const lowerFirst = lower;

/** Ends a sentence with a period unless it already ends with one («a. m.»). */
export const sentence = (t: string): string => (t.endsWith('.') ? t : `${t}.`);
