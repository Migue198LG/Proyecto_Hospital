// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { Specialty } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';

interface Props { items: Specialty[]; selectedId: number | undefined; error?: string; minorNotice?: string; onSelect: (id: number) => void; }

export function renderSpecialtyList(props: Props): HTMLElement {
  const nodes: Node[] = [el('legend', { class: 'mb-2 text-lg font-semibold', text: '¿Qué especialidad necesita?' })];
  nodes.push(el('p', { class: 'mb-2 text-sm text-ink-soft', text: 'Precio por consulta de 2 horas.', attrs: { id: 'question-2-help' } }));
  if (props.minorNotice) nodes.push(el('p', { class: 'mb-2 text-sm text-ink-soft', text: props.minorNotice }));
  const more = el('details', { class: 'mb-3 text-sm text-ink-soft' }, [
    el('summary', { class: 'cursor-pointer underline', text: 'Leer más' }),
    el('p', { class: 'mt-2', text: 'El precio ya no cambia cuando reciba su línea de captura (referencia de pago).' }),
  ]);
  nodes.push(more);
  if (props.error) nodes.push(el('p', { class: 'mb-2 text-error', text: props.error, attrs: { id: 'question-2-error' } }));
  for (const item of props.items) {
    const input = el('input', { class: 'sr-only', attrs: { type: 'radio', name: 'specialty', value: String(item.id) } });
    input.checked = item.id === props.selectedId;
    if (props.error) input.setAttribute('aria-describedby', 'question-2-error');
    input.addEventListener('change', () => props.onSelect(item.id));
    nodes.push(el('label', { class: 'relative flex cursor-pointer items-center justify-between gap-3 border-b border-line-soft px-3 py-4 has-checked:bg-mint-bg has-focus-visible:outline-3 has-focus-visible:outline-mint' }, [
      input, el('span', { class: 'font-medium', text: item.name }), el('span', { class: 'text-sm text-ink-soft', text: formatMoney(item.price) }),
    ]));
  }
  return el('fieldset', {}, nodes);
}
