// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// «Próximo horario libre en …»: the chosen specialty, its next free slot and up to two others.
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import { select } from '../../ui/select.js';
import { currentSpecialty, state } from '../state.js';

export interface BookerActions {
  onSpecialty: (id: number) => void;
  onSlot: (index: number) => void;
}

function board(a: BookerActions): Node[] {
  const sp = currentSpecialty();
  if (state.status === 'failed' || sp?.failed) return [el('p', { class: 'text-error', text: 'No se pudieron cargar los horarios. Intente de nuevo en unos minutos.' })];
  if (!sp || sp.slots === undefined) return [el('p', { class: 'text-ink-soft', text: 'Buscando el próximo horario libre…' })];
  if (!sp.slots.length) return [el('p', { class: 'text-lg font-medium', text: 'Sin horarios por ahora' }), el('p', { class: 'text-ink-soft', text: 'Elija otra especialidad para ver su próximo horario libre.' })];
  const i = Math.min(state.index, sp.slots.length - 1);
  const slot = sp.slots[i];
  if (!slot) return [];
  const others = sp.slots.map((o, j) => ({ o, j })).filter(({ j }) => j !== i).map(({ o, j }) => {
    const b = el('button', { class: 'min-h-11 rounded-md border border-line px-3 text-sm', text: `${formatTime(o.startAt)}, ${formatDate(o.startAt)}, con ${o.doctor}`, attrs: { type: 'button', id: `slot-${j}` } });
    b.addEventListener('click', () => a.onSlot(j));
    return b;
  });
  return [
    el('p', { class: 'text-4xl font-semibold text-mint', text: formatTime(slot.startAt) }),
    el('p', { class: 'text-lg', text: formatDate(slot.startAt) }),
    el('p', { class: 'text-ink-soft', text: `con ${slot.doctor}.` }),
    others.length
      ? el('div', { class: 'flex flex-wrap items-center gap-2' }, [el('span', { class: 'text-sm', text: 'Otros horarios:' }), ...others])
      : el('p', { class: 'text-sm text-ink-soft', text: 'Es el único horario libre por ahora.' }),
    el('a', { class: 'inline-flex min-h-11 items-center self-start rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Apartar este horario', attrs: { href: '/final/iniciar-sesion.html' } }),
  ];
}

export function booker(a: BookerActions): HTMLElement {
  const options: [string, string][] = state.specialties.map((s) => [String(s.id), s.name]);
  return el('section', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-6', attrs: { id: 'agendar', 'aria-labelledby': 'booker-title' } }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Próximo horario libre', attrs: { id: 'booker-title' } }),
    select({ id: 'specialty', label: 'Especialidad', value: String(state.current), options, onChange: (v) => a.onSpecialty(Number(v)) }),
    el('div', { class: 'flex flex-col gap-2' }, board(a)),
  ]);
}
