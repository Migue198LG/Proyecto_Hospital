// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { Slot } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatTime } from '../../ui/format.js';

interface Props { items: Slot[]; selected: Slot | undefined; error?: string; onSelect: (slot: Slot) => void; }

export function renderSlotList(props: Props): HTMLElement {
  const nodes: Node[] = [el('legend', { class: 'mb-2 text-lg font-semibold', text: '¿A qué hora?' }), el('p', { class: 'mb-3 text-sm text-ink-soft', text: 'Cada consulta dura 2 horas.' })];
  if (props.error) nodes.push(el('p', { class: 'mb-2 text-error', text: props.error, attrs: { id: 'question-5-error' } }));
  for (const slot of props.items) {
    const value = `${slot.startAt}|${slot.endAt}`;
    const input = el('input', { class: 'sr-only', attrs: { type: 'radio', name: 'slot', value } });
    input.checked = props.selected?.startAt === slot.startAt;
    if (props.error) input.setAttribute('aria-describedby', 'question-5-error');
    input.addEventListener('change', () => props.onSelect(slot));
    const selected = input.checked ? el('span', { class: 'text-sm font-semibold text-mint', text: 'Su elección' }) : el('span');
    nodes.push(el('label', { class: 'relative flex cursor-pointer items-center justify-between gap-3 border-b border-line-soft px-3 py-4 has-checked:bg-mint-bg has-focus-visible:outline-3 has-focus-visible:outline-mint' }, [
      input, el('span', { class: 'font-medium', text: `${formatTime(slot.startAt)} a ${formatTime(slot.endAt)}` }), selected,
    ]));
  }
  return el('fieldset', {}, nodes);
}
