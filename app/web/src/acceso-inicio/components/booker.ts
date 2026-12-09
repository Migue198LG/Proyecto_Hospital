// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// «Próximo horario libre en …»: the chosen specialty, its next free slot and up to two others.
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import { ACTION_PRIMARY, FIELD_ERROR } from '../../ui/look-form.js';
import { select } from '../../ui/select.js';
import { currentSpecialty, state } from '../state.js';

export interface BookerActions {
  onSpecialty: (id: number) => void;
  onSlot: (index: number) => void;
}

// The board: «top» sits under a 2 px ink line with a fixed height (time, date and doctor, or the one state line), so nothing jumps;
// «rest» (the other times and the action) follows outside it. xd
function board(a: BookerActions): { top: Node[]; rest: Node[] } {
  const sp = currentSpecialty();
  if (state.status === 'failed' || sp?.failed) return { top: [el('p', { class: FIELD_ERROR, text: 'No se pudieron cargar los horarios. Intente de nuevo en unos minutos.' })], rest: [] };
  if (!sp || sp.slots === undefined) return { top: [el('p', { class: 'text-lg text-ink-soft', text: 'Buscando el próximo horario libre…' })], rest: [] };
  if (!sp.slots.length) {
    return {
      top: [el('p', { class: 'text-2xl font-semibold', text: 'Sin horarios por ahora' })],
      rest: [el('p', { class: 'mt-2 mb-4 text-base text-ink-soft', text: 'Elija otra especialidad para ver su próximo horario libre.' })],
    };
  }
  const i = Math.min(state.index, sp.slots.length - 1);
  const slot = sp.slots[i];
  if (!slot) return { top: [], rest: [] };
  const others = sp.slots.map((o, j) => ({ o, j })).filter(({ j }) => j !== i).map(({ o, j }) => {
    const b = el('button', {
      class: 'min-h-12 cursor-pointer text-left font-medium text-mint hover:text-mint-deep hover:underline hover:underline-offset-3',
      text: `${formatTime(o.startAt)}, ${formatDate(o.startAt)}, con ${o.doctor}`,
      attrs: { type: 'button', id: `slot-${j}` },
    });
    b.addEventListener('click', () => a.onSlot(j));
    return b;
  });
  const OTHERS = 'mt-2 mb-4 flex flex-wrap items-center gap-x-4.5 text-base text-ink-soft';
  return {
    top: [
      el('p', { class: 'text-[length:clamp(48px,6vw,72px)] leading-none font-semibold tracking-[-0.03em] whitespace-nowrap', text: formatTime(slot.startAt) }),
      el('p', { class: 'min-h-[2.8em] text-lg', text: formatDate(slot.startAt) }),
      el('p', { class: 'text-ink-soft', text: `con ${slot.doctor}.` }),
    ],
    rest: [
      others.length
        ? el('div', { class: OTHERS }, [el('span', { text: 'Otros horarios:' }), ...others])
        : el('p', { class: OTHERS, text: 'Es el único horario libre por ahora.' }),
      el('a', { class: `${ACTION_PRIMARY} mt-1`, text: 'Apartar este horario', attrs: { href: '/final/iniciar-sesion.html' } }),
    ],
  };
}

// No box: the booker sits on the band, 320 to 420 px wide. xd
export function booker(a: BookerActions): HTMLElement {
  const options: [string, string][] = state.specialties.map((s) => [String(s.id), s.name]);
  const { top, rest } = board(a);
  return el('section', { class: 'flex min-w-0 max-w-105 grow basis-80 flex-col gap-1.5', attrs: { id: 'agendar', 'aria-labelledby': 'booker-title' } }, [
    el('h2', { class: 'text-lg font-semibold text-ink-soft', text: 'Próximo horario libre', attrs: { id: 'booker-title' } }),
    select({ id: 'specialty', label: 'Especialidad', value: String(state.current), options, bare: true, onChange: (v) => a.onSpecialty(Number(v)) }),
    el('div', { class: 'mt-3.5 flex min-h-[calc(clamp(48px,6vw,72px)+100px)] flex-col gap-0.5 border-t-2 border-ink pt-4.5' }, top),
    ...rest,
  ]);
}
