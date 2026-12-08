// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// «¿Qué día?»: a month list and one radio per day, with how many free starts it has.
import { el } from '../../ui/dom.js';
import { addMonths, daysInMonth, weekday } from '../../ui/days.js';
import { formatDay } from '../../ui/format.js';
import { select } from '../../ui/select.js';
import { question } from '../../paciente-comun/choice.js';
import { closedReason, workDays } from '../data.js';
import { chosenDoctor, lastDay, slotKey, state, today } from '../state.js';

const MONTHS = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];
const WEEK = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const monthName = (m: string): string => `${MONTHS[Number(m.slice(5)) - 1] ?? ''} de ${m.slice(0, 4)}`;

export const monthDays = (month: string): string[] => Array.from({ length: daysInMonth(month) }, (_, i) => `${month}-${String(i + 1).padStart(2, '0')}`);
export const calendarDays = (): string[] => monthDays(state.month);

function dayCell(day: string, doctorDays: number[], onDay: (d: string) => void): HTMLElement {
  const doc = chosenDoctor();
  const starts = doc ? state.slots[slotKey(doc.id, day)] : undefined;
  const closed = closedReason(doctorDays, day);
  const count = starts?.length ?? 0;
  const reason = closed || (starts === undefined ? 'buscando horarios' : 'ya no hay lugar');
  const off = count === 0;
  const input = el('input', { class: 'sr-only', attrs: { type: 'radio', name: 'day', value: day, id: `day-${day}` } });
  input.checked = day === state.day;
  input.disabled = off;
  input.setAttribute('aria-label', `${formatDay(day)}${day === today ? ', hoy' : ''}: ${count ? `${count} ${count === 1 ? 'horario libre' : 'horarios libres'}` : `sin horarios, ${reason}`}`);
  if (state.tried && !state.day) input.setAttribute('aria-invalid', 'true');
  input.addEventListener('change', () => onDay(day));
  const sub = day === today ? 'Hoy' : count ? `${count} ${count === 1 ? 'libre' : 'libres'}` : starts !== undefined && !closed ? 'Lleno' : '';
  const look = day === state.day ? 'border-mint bg-mint text-white' : off ? 'border-line-soft text-ink-soft opacity-60' : 'border-line hover:bg-mint-bg cursor-pointer';
  return el('label', { class: `flex min-h-11 flex-col items-center justify-center rounded-md border text-center has-focus-visible:outline-3 has-focus-visible:outline-mint ${look}`, attrs: { for: `day-${day}` } }, [
    input, el('span', { class: 'font-medium', text: String(Number(day.slice(8))), attrs: { 'aria-hidden': 'true' } }),
    el('span', { class: 'text-xs', text: sub, attrs: { 'aria-hidden': 'true' } }),
  ]);
}

export function calendar(n: number, onMonth: (m: string) => void, onDay: (d: string) => void): HTMLElement {
  const doc = chosenDoctor();
  const parts: Node[] = [question(n, '¿Qué día?', 'q-day')];
  if (!doc) {
    parts.push(el('p', { class: 'text-ink-soft', text: `Elija primero un médico en la pregunta ${n - 1}. Aquí aparecerán sus días con horarios libres.` }));
    return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'q-day' } }, parts);
  }
  const days = workDays(doc.days);
  const months = [0, 1, 2, 3].map((i) => addMonths(`${today.slice(0, 7)}-01`, i).slice(0, 7));
  const options = months.map((m, i): [string, string] => [m, `${monthName(m)}${i === months.length - 1 ? ` (hasta el día ${Number(lastDay.slice(8))})` : ''}`]);
  const blanks = (weekday(`${state.month}-01`) + 6) % 7;
  const cells: Node[] = [...WEEK.map((w) => el('span', { class: 'text-center text-xs text-ink-soft', text: w, attrs: { 'aria-hidden': 'true' } })),
    ...Array.from({ length: blanks }, () => el('span', { attrs: { 'aria-hidden': 'true' } })), ...monthDays(state.month).map((d) => dayCell(d, days, onDay))];
  parts.push(
    el('p', { class: 'text-sm text-ink-soft', text: 'Puede agendar con al menos 48 horas y hasta 3 meses de anticipación. Debajo de cada día dice cuántos horarios quedan libres; los días apagados no tienen horarios.' }),
    el('div', { class: 'flex flex-wrap items-end gap-4' }, [
      el('div', { class: 'w-64' }, [select({ id: 'month', label: 'Mes', value: state.month, options, onChange: onMonth })]),
      el('p', { text: state.day ? `Día elegido: ${formatDay(state.day)}` : 'Elija un día en el calendario.' }),
    ]),
  );
  if (state.tried && !state.day) parts.push(el('p', { class: 'text-sm text-error', text: 'Elija un día para continuar.' }));
  parts.push(el('fieldset', { class: 'min-w-0' }, [el('legend', { class: 'sr-only', text: `Días de ${monthName(state.month)}` }), el('div', { class: 'grid grid-cols-7 gap-1' }, cells)]));
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'q-day' } }, parts);
}
