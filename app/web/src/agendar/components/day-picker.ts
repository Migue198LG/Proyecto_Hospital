// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { Doctor } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate } from '../../ui/format.js';
import { addDays, addMonths, dateParts, formatMonth, hospitalToday, weekdayName } from '../format.js';

interface Props { doctor: Doctor; selectedDay: string | undefined; month: string | undefined; error?: string; onSelect: (day: string) => void; onMonthChange: (month: string) => void; }

function monthKey(day: string): string {
  const { year, month } = dateParts(day);
  return `${year}-${String(month).padStart(2, '0')}`;
}

export function renderDayPicker(props: Props): HTMLElement {
  const today = hospitalToday();
  const first = addDays(today, 2);
  const last = addMonths(today, 3);
  const availableDays: string[] = [];
  for (let day = first; day <= last; day = addDays(day, 1)) {
    if (props.doctor.days.includes(weekdayName(day))) availableDays.push(day);
  }
  const months = [...new Set(availableDays.map(monthKey))];
  const selectedMonth = props.month && months.includes(props.month) ? props.month : (props.selectedDay ? monthKey(props.selectedDay) : (months[0] ?? monthKey(first)));
  const [year, month] = selectedMonth.split('-').map(Number);
  const monthDays = availableDays.filter((day) => monthKey(day) === selectedMonth);
  const options = months.map((key) => {
    const [optionYear, optionMonth] = key.split('-').map(Number);
    return el('option', { text: formatMonth(optionYear, optionMonth), attrs: { value: key } });
  });
  const select = el('select', { class: 'mt-1 w-full rounded-md border border-line bg-white px-3 py-2 text-ink focus-visible:outline-3 focus-visible:outline-mint', attrs: { id: 'booking-month', name: 'month' } }, options);
  select.value = selectedMonth;
  if (props.error) select.setAttribute('aria-describedby', 'question-4-error');
  select.addEventListener('change', () => props.onMonthChange(select.value));
  const monthLabel = el('label', { class: 'block text-sm font-medium', text: 'Mes', attrs: { for: 'booking-month' } }, [select]);
  const heading = el('h3', { class: 'mt-4 mb-2 font-semibold', text: `Días de ${formatMonth(year, month)}` });
  const grid = el('div', { class: 'grid grid-cols-7 gap-1', attrs: { id: 'calendar-days' } });
  for (const name of ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom']) {
    grid.append(el('span', { class: 'py-2 text-center text-xs font-semibold text-ink-soft', text: name }));
  }
  const firstWeekday = new Date(Date.UTC(year, month - 1, 1)).getUTCDay();
  const offset = (firstWeekday + 6) % 7;
  for (let i = 0; i < offset; i += 1) grid.append(el('span', { class: 'p-2' }));
  const daysInMonth = new Date(Date.UTC(year, month, 0)).getUTCDate();
  for (let number = 1; number <= daysInMonth; number += 1) {
    const day = `${year}-${String(month).padStart(2, '0')}-${String(number).padStart(2, '0')}`;
    const enabled = monthDays.includes(day);
    const dayButton = el('button', {
      class: `min-h-10 rounded-md border px-1 text-sm focus-visible:outline-3 focus-visible:outline-mint ${day === props.selectedDay ? 'border-mint bg-mint-bg font-semibold text-mint' : 'border-line-soft'} ${enabled ? 'text-ink' : 'cursor-not-allowed text-ink-soft opacity-35'}`,
      text: String(number),
      attrs: { type: 'button', disabled: String(!enabled), 'aria-label': formatDate(`${day}T12:00:00-06:00`), 'aria-pressed': String(day === props.selectedDay), ...(props.error ? { 'aria-describedby': 'question-4-error' } : {}) },
    });
    dayButton.disabled = !enabled;
    dayButton.addEventListener('click', () => props.onSelect(day));
    grid.append(dayButton);
  }
  const nodes: Node[] = [el('h2', { class: 'mb-2 text-lg font-semibold', text: '¿Qué día?' }), el('p', { class: 'mb-3 text-sm text-ink-soft', text: 'Elija el día de su consulta. Puede agendar con al menos 48 horas y hasta 3 meses de anticipación.' }), el('details', { class: 'mb-3 text-sm text-ink-soft' }, [
    el('summary', { class: 'cursor-pointer underline', text: 'Leer más' }),
    el('p', { class: 'mt-2', text: 'Los días apagados no tienen horarios: faltan menos de 48 horas, el médico no atiende ese día o ya no hay lugar.' }),
  ]), monthLabel, heading, grid];
  if (props.selectedDay) nodes.push(el('p', { class: 'mt-3 text-sm text-mint', text: `Día elegido: ${formatDate(`${props.selectedDay}T12:00:00-06:00`)}.` }));
  if (props.error) nodes.push(el('p', { class: 'mt-2 text-error', text: props.error, attrs: { id: 'question-4-error' } }));
  return el('div', {}, nodes);
}
