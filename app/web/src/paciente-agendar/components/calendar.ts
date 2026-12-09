// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// «¿Qué día?»: a month list and one radio per day, with how many free starts it has.
import { el } from '../../ui/dom.js';
import { icon } from '../../ui/icon.js';
import { addMonths, daysInMonth, weekday } from '../../ui/days.js';
import { formatDay } from '../../ui/format.js';
import { FIELD_ERROR } from '../../ui/look-form.js';
import { SECTION, SECTION_HELP_INDENT } from '../../ui/look-list.js';
import { select } from '../../ui/select.js';
import { question } from '../../paciente-comun/choice.js';
import { WAIT } from '../../paciente-comun/look.js';
import { closedReason, workDays } from '../data.js';
import { chosenDoctor, lastDay, slotKey, state, today } from '../state.js';

const MONTHS = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];
const WEEK = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const monthName = (m: string): string => `${MONTHS[Number(m.slice(5)) - 1] ?? ''} de ${m.slice(0, 4)}`;

// Day cell: seven columns split by thin lines; the selected day has a light mint fill, a day without hours is grey. Whole strings. xd
const DAY = 'relative -ml-px flex min-h-17 flex-col items-center justify-center gap-0.5 border-x border-line px-0.5 py-1.5 text-center has-focus-visible:outline-3 has-focus-visible:outline-offset-2 has-focus-visible:outline-ink @max-[481px]:min-h-14';
const LOOK = { selected: 'bg-mint-bg text-ink', off: 'cursor-default bg-transparent text-ink-off', free: 'cursor-pointer bg-paper hover:bg-hover' };
const NUM = 'text-xl leading-tight font-medium @max-[481px]:text-md';
const NUM_ON = 'text-xl leading-tight font-semibold underline decoration-mint decoration-3 underline-offset-5 @max-[481px]:text-md';
const SUB = { plain: 'text-xs leading-tight text-ink-soft', selected: 'text-xs leading-tight text-ink', today: 'text-xs leading-tight font-semibold text-ink' };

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
  const picked = day === state.day;
  const sub: (Node | string)[] = day === today ? ['Hoy'] : count ? [String(count), el('span', { class: '@max-[481px]:hidden', text: ` ${count === 1 ? 'libre' : 'libres'}` })] : [starts !== undefined && !closed ? 'Lleno' : ''];
  const look = picked ? LOOK.selected : off ? LOOK.off : LOOK.free;
  return el('label', { class: `${DAY} ${look}`, attrs: { for: `day-${day}` } }, [
    input, el('span', { class: picked ? NUM_ON : NUM, text: String(Number(day.slice(8))), attrs: { 'aria-hidden': 'true' } }),
    el('span', { class: day === today ? SUB.today : picked ? SUB.selected : SUB.plain, attrs: { 'aria-hidden': 'true' } }, sub),
  ]);
}

export function calendar(n: number, onMonth: (m: string) => void, onDay: (d: string) => void): HTMLElement {
  const doc = chosenDoctor();
  const parts: Node[] = [question(n, '¿Qué día?', 'q-day')];
  if (!doc) {
    parts.push(el('p', { class: WAIT, text: `Elija primero un médico en la pregunta ${n - 1}. Aquí aparecerán sus días con horarios libres.` }));
    return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-day' } }, parts);
  }
  const days = workDays(doc.days);
  const months = [0, 1, 2, 3].map((i) => addMonths(`${today.slice(0, 7)}-01`, i).slice(0, 7));
  const options = months.map((m, i): [string, string] => [m, `${monthName(m)}${i === months.length - 1 ? ` (hasta el día ${Number(lastDay.slice(8))})` : ''}`]);
  const blanks = (weekday(`${state.month}-01`) + 6) % 7;
  const cells: Node[] = [...WEEK.map((w) => el('span', { class: 'pb-1 text-center text-sm text-ink-soft', text: w, attrs: { 'aria-hidden': 'true' } })),
    ...Array.from({ length: blanks }, () => el('span', { attrs: { 'aria-hidden': 'true' } })), ...monthDays(state.month).map((d) => dayCell(d, days, onDay))];
  parts.push(
    el('p', { class: SECTION_HELP_INDENT, text: 'Puede agendar con al menos 48 horas y hasta 3 meses de anticipación. Debajo de cada día dice cuántos horarios quedan libres; los días apagados no tienen horarios.' }),
    el('div', { class: 'flex flex-wrap items-end gap-x-6 gap-y-2' }, [
      el('div', { class: 'w-80 max-w-full' }, [select({ id: 'month', label: 'Mes', value: state.month, options, onChange: onMonth })]),
      el('p', { class: 'flex min-h-13 items-center text-md font-medium', text: state.day ? `Día elegido: ${formatDay(state.day)}` : 'Elija un día en el calendario.' }),
    ]),
  );
  if (state.tried && !state.day) parts.push(el('p', { class: FIELD_ERROR }, [icon('alert', { size: 16 }), el('span', { text: 'Elija un día para continuar.' })]));
  parts.push(el('fieldset', { class: 'min-w-0' }, [el('legend', { class: 'sr-only', text: `Días de ${monthName(state.month)}` }), el('div', { class: 'grid grid-cols-7 gap-x-0 gap-y-2.5 pl-px' }, cells)]));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-day' } }, parts);
}
