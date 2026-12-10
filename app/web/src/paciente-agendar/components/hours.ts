// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// «¿A qué hora?»: the free starts of the chosen day; each consultation lasts 2 hours (D-32).
import { el } from '../../ui/dom.js';
import { isoAt } from '../../ui/days.js';
import { formatTime } from '../../ui/format.js';
import { SECTION, SECTION_HELP_INDENT } from '../../ui/look-list.js';
import { WAIT } from '../../paciente-comun/look.js';
import { cardGroup, question, radioCard } from '../../paciente-comun/choice.js';
import { chosenDoctor, slotKey, state } from '../state.js';

export const hourText = (day: string, start: number): string => `${formatTime(isoAt(day, start))} a ${formatTime(isoAt(day, start + 120))}`;

export function hours(n: number, onHour: (m: number) => void): HTMLElement {
  const doc = chosenDoctor();
  const day = state.day;
  const parts: Node[] = [question(n, '¿A qué hora?', 'q-hour')];
  const starts = doc && day ? state.slots[slotKey(doc.id, day)] : undefined;
  if (!doc || !day) parts.push(el('p', { class: WAIT, text: `Elija primero un día en la pregunta ${n - 1}. Aquí aparecerán sus horarios libres.` }));
  else if (!starts?.length) parts.push(el('p', { class: WAIT, text: 'Ese día ya no tiene horarios libres. Elija otro día.' }));
  else {
    const error = state.tried && state.hour === undefined ? { id: 'hour-error', text: 'Elija un horario para continuar.' } : undefined;
    const cards = starts.map((t) => radioCard({
      name: 'hour', value: String(t), title: hourText(day, t), checked: t === state.hour, invalid: error?.id, variant: 'hour', chosenMark: 'Su elección', onSelect: (v) => onHour(Number(v)),
    }));
    parts.push(el('p', { class: SECTION_HELP_INDENT, text: 'Cada consulta dura 2 horas.' }), cardGroup('Horarios disponibles', cards, 'tiles3', error));
  }
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-hour' } }, parts);
}
