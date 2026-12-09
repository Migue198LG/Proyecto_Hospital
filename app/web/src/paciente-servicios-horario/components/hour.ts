// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «¿En qué turno?» and «¿A qué hora?»: one hour each service; the night shift ends the next day.
import { el } from '../../ui/dom.js';
import { addDays } from '../../ui/days.js';
import { formatDay, formatTime } from '../../ui/format.js';
import { SECTION } from '../../ui/look-list.js';
import { WAIT } from '../../paciente-comun/look.js';
import { cardGroup, question, radioCard } from '../../paciente-comun/choice.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { ORDER, pick, SHIFTS, startOf, startsOf, state, type Shift } from '../state.js';

const ISO_HOUR = 60 * 60_000;

function hourCard(day: string, t: number, checked: boolean, invalid: string | undefined, onHour: (t: number) => void): HTMLElement {
  const start = startOf(day, t);
  const end = new Date(Date.parse(start) + ISO_HOUR).toISOString();
  const next = lowerFirst(formatDay(addDays(day, 1)));
  const sub = t >= 1440 ? `Del ${next}` : t + 60 > 1440 ? `Termina el ${next}` : undefined;
  return radioCard({ name: 'hour', value: String(t), title: `${formatTime(start)} a ${formatTime(end)}`, meta: sub ? [sub] : [], checked, invalid, variant: 'hour', onSelect: (v) => onHour(Number(v)) });
}

export function shiftQuestion(onShift: (s: Shift) => void): HTMLElement {
  const p = pick(state.current);
  const parts: Node[] = [question(3, '¿En qué turno?', 'q-shift')];
  if (!p.day) parts.push(el('p', { class: WAIT, text: 'Elija primero un día en la pregunta 2. Aquí aparecerán los turnos.' }));
  else parts.push(cardGroup('Turno', ORDER.map((s) => radioCard({ name: 'shift', value: s, title: SHIFTS[s].name, meta: [SHIFTS[s].meta], checked: p.shift === s, variant: 'row', onSelect: () => onShift(s) })), 'rows'));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-shift' } }, parts);
}

export function hourQuestion(onHour: (t: number) => void): HTMLElement {
  const p = pick(state.current);
  const parts: Node[] = [question(4, '¿A qué hora?', 'q-hour')];
  const starts = p.day && p.shift ? startsOf(p.day, p.shift) : [];
  if (!p.day || !p.shift) parts.push(el('p', { class: WAIT, text: 'Elija primero un día y un turno. Aquí aparecerán los horarios.' }));
  else if (!starts.length) parts.push(el('p', { class: WAIT, text: `Ya no quedan horarios libres en el ${SHIFTS[p.shift].name.toLowerCase()} de este día. Elija otro turno u otro día.` }));
  else {
    const day = p.day;
    const error = state.tried && p.hour === undefined ? { id: 'hour-error', text: 'Elija un horario para continuar.' } : undefined;
    parts.push(el('p', { class: 'text-base font-medium', text: `Horarios disponibles, ${SHIFTS[p.shift].name.toLowerCase()}:` }),
      cardGroup('Horarios', starts.map((t) => hourCard(day, t, p.hour === t, error?.id, onHour)), 'tiles3', error));
  }
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-hour' } }, parts);
}
