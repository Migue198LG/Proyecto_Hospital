// Texts about an appointment shared by Inicio, Citas and the booking receipt.
import { clock, dayKey, longDate, parseDay, range, stamp } from './fechas';
import { type Appointment, NOW, STATUS, doctor, payBy, specialty } from './datos';

const today = dayKey(NOW);
const tomorrow = (() => { const d = new Date(NOW); d.setDate(d.getDate() + 1); return dayKey(d); })();

/** «mañana, miércoles 18 de noviembre, 10:00 a. m.» */
export function when(a: { day: string; start: number }, year = false): string {
  const pre = a.day === today ? 'hoy, ' : a.day === tomorrow ? 'mañana, ' : '';
  return `${pre}${longDate(parseDay(a.day), year)}, ${clock(a.start)}`;
}
export const whenRange = (a: Appointment) => `${longDate(parseDay(a.day), true)}, ${range(a.start, 120)}`;

/** Check-in window: 15 minutes before to 15 minutes after the start (D-128; D-131). */
export function arrival(a: { day: string; start: number }): string {
  const d = a.day === today ? ' de hoy' : a.day === tomorrow ? ' de mañana' : ` del ${longDate(parseDay(a.day))}`;
  return `${clock(a.start - 15)} y ${clock(a.start + 15)}${d}`;
}

export function payAction(a: Appointment): string {
  const due = new Date(payBy(a));
  return dayKey(due) === today ? `Pague hoy antes de las ${clock(due.getHours() * 60 + due.getMinutes())}` : `Pague antes del ${stamp(payBy(a))}`;
}

export const espName = (a: Appointment) => specialty(a.espId).name;
export const docName = (a: Appointment) => doctor(a.docId).name;

/** Status tag of the canvas: text plus a shape class. */
export function statusTag(a: Appointment): { text: string; cls: string } {
  const cls: Record<number, string> = { 1: '', 2: 'paid', 3: 'bad', 4: 'bad', 5: 'bad', 6: 'done', 7: 'off', 8: 'warn' };
  return { text: a.free && a.status === 2 ? 'Sin costo, pendiente por atender' : STATUS[a.status], cls: cls[a.status] };
}

/** «martes 3 de noviembre a las 10:00 a. m.» */
export const atTime = (dt: Date) => `${longDate(dt)} a las ${clock(dt.getHours() * 60 + dt.getMinutes())}`;

/** Days a doctor works, as the canvas writes them: «Lunes a viernes», «Lunes, miércoles y viernes». */
export function daysText(days: number[]): string {
  const name = (d: number) => DOW_CAP[d];
  const run = days.every((d, i) => i === 0 || d === days[i - 1] + 1);
  if (run && days.length > 2) return `${name(days[0])} a ${DOW_LOW[days[days.length - 1]]}`;
  const low = days.map((d, i) => (i === 0 ? name(d) : DOW_LOW[d]));
  return low.length > 1 ? `${low.slice(0, -1).join(', ')} y ${low[low.length - 1]}` : low[0];
}
const DOW_LOW = ['domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'];
const DOW_CAP = DOW_LOW.map((d) => d.charAt(0).toUpperCase() + d.slice(1));

/** Refund policy of a consultation (D-36): 100% up to 48 h before, 50% up to 24 h before, then nothing. */
export function refundPolicy(a: { day: string; start: number }, price: number): string {
  const s = parseDay(a.day); s.setMinutes(a.start);
  const d48 = new Date(s.getTime() - 48 * 3_600_000), d24 = new Date(s.getTime() - 24 * 3_600_000);
  const m = (pct: number) => (price ? ` ${mxnText(price * pct / 100)} (${pct}%)` : ` el ${pct}%`);
  return `<ul class="refund"><li>Hasta el ${atTime(d48)}:${m(100)}.</li><li>Después, hasta el ${atTime(d24)}:${m(50)}.</li><li>Después de esa hora y antes de la consulta: puede cancelar, pero sin reembolso.</li></ul>`;
}
const mxnText = (n: number) => '$' + n.toFixed(2).replace(/\B(?=(\d{3})+(?!\d))/g, ',') + ' MXN';
