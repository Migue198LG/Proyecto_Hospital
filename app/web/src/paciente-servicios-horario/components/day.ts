// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «¿Qué día?» of a service: every day from today to 3 months ahead has hours (D-83).
import { el } from '../../ui/dom.js';
import { addMonths, daysInMonth, weekday } from '../../ui/days.js';
import { formatDay } from '../../ui/format.js';
import { SECTION, SECTION_HELP_INDENT } from '../../ui/look-list.js';
import { select } from '../../ui/select.js';
import { question } from '../../paciente-comun/choice.js';
import { lastDay, ORDER, pick, startsOf, state, today } from '../state.js';

const MONTHS = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];
const WEEK = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const monthName = (m: string): string => `${MONTHS[Number(m.slice(5)) - 1] ?? ''} de ${m.slice(0, 4)}`;

function cell(day: string, chosen: string | undefined, onDay: (d: string) => void): HTMLElement {
  const free = ORDER.some((sh) => startsOf(day, sh).length > 0);
  const input = el('input', { class: 'sr-only', attrs: { type: 'radio', name: 'day', value: day, id: `day-${day}` } });
  input.checked = day === chosen;
  input.disabled = !free;
  input.setAttribute('aria-label', `${formatDay(day)}${day === today ? ', hoy' : ''}${free ? '' : `: sin horarios, ${day < today ? 'ya pasó' : 'más de 3 meses después'}`}`);
  input.addEventListener('change', () => onDay(day));
  const on = day === chosen;
  const look = on ? 'bg-mint-bg text-ink' : free ? 'cursor-pointer bg-paper hover:bg-hover' : 'cursor-default bg-transparent text-ink-off';
  const number = on ? 'font-semibold underline decoration-mint decoration-3 underline-offset-5' : 'font-medium';
  const line = day === today ? 'text-xs leading-tight font-semibold text-ink' : 'text-xs leading-tight text-ink-soft';
  return el('label', { class: `relative -ml-px flex min-h-17 flex-col items-center justify-center gap-0.5 border-x border-line px-0.5 py-1.5 text-center has-focus-visible:outline-3 has-focus-visible:outline-offset-2 has-focus-visible:outline-ink @max-[481px]:min-h-14 ${look}`, attrs: { for: `day-${day}` } }, [
    input, el('span', { class: `text-xl leading-tight @max-[481px]:text-md ${number}`, text: String(Number(day.slice(8))), attrs: { 'aria-hidden': 'true' } }),
    el('span', { class: line, text: day === today ? 'Hoy' : '', attrs: { 'aria-hidden': 'true' } }),
  ]);
}

export function dayQuestion(serviceName: string, onMonth: (m: string) => void, onDay: (d: string) => void): HTMLElement {
  const p = pick(state.current);
  const months = [0, 1, 2, 3].map((i) => addMonths(`${today.slice(0, 7)}-01`, i).slice(0, 7));
  const options = months.map((m, i): [string, string] => [m, `${monthName(m)}${i === 0 ? ` (desde hoy, día ${Number(today.slice(8))})` : i === 3 ? ` (hasta el día ${Number(lastDay.slice(8))})` : ''}`]);
  const days = Array.from({ length: daysInMonth(p.month) }, (_, i) => `${p.month}-${String(i + 1).padStart(2, '0')}`);
  const blanks = (weekday(`${p.month}-01`) + 6) % 7;
  const cells: Node[] = [...WEEK.map((w) => el('span', { class: 'pb-1 text-center text-sm text-ink-soft', text: w, attrs: { 'aria-hidden': 'true' } })),
    ...Array.from({ length: blanks }, () => el('span', { attrs: { 'aria-hidden': 'true' } })), ...days.map((d) => cell(d, p.day, onDay))];
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-day' } }, [
    question(2, `¿Qué día? (${serviceName})`, 'q-day'),
    el('p', { class: SECTION_HELP_INDENT, text: 'Puede comprarlo para hoy, desde el siguiente horario, y hasta 3 meses después. Todos los horarios están disponibles.' }),
    el('div', { class: 'flex flex-wrap items-end gap-x-6 gap-y-2' }, [
      el('div', { class: 'w-80 max-w-full' }, [select({ id: 'month', label: 'Mes', value: p.month, options, onChange: onMonth })]),
      el('p', { class: 'flex min-h-13 items-center text-md font-medium', text: p.day ? `Día elegido: ${formatDay(p.day)}` : 'Elija un día en el calendario.' }),
    ]),
    el('fieldset', { class: 'min-w-0' }, [el('legend', { class: 'sr-only', text: `Días de ${monthName(p.month)}` }), el('div', { class: 'grid grid-cols-7 gap-x-0 gap-y-2.5 pl-px @max-[481px]:gap-y-1' }, cells)]),
  ]);
}
