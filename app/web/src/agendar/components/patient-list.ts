// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { DemoPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { ageOn } from '../format.js';

interface Props { items: DemoPatient[]; selectedId: number | undefined; error?: string; onSelect: (id: number) => void; }

export function renderPatientList(props: Props): HTMLElement {
  const nodes: Node[] = [el('legend', { class: 'mb-3 text-lg font-semibold', text: '¿Para quién es la consulta?' })];
  if (props.error) nodes.push(el('p', { class: 'mb-2 text-error', text: props.error, attrs: { id: 'question-1-error' } }));
  for (const patient of props.items) {
    const input = el('input', { class: 'sr-only', attrs: { type: 'radio', name: 'patient', value: String(patient.id) } });
    input.checked = patient.id === props.selectedId;
    if (props.error) input.setAttribute('aria-describedby', 'question-1-error');
    input.addEventListener('change', () => props.onSelect(patient.id));
    const row = el('label', {
      class: 'relative flex cursor-pointer items-center justify-between gap-3 border-b border-line-soft px-3 py-4 has-checked:bg-mint-bg has-focus-visible:outline-3 has-focus-visible:outline-mint',
    }, [
      el('span', { class: 'font-medium', text: patient.name }),
      el('span', { class: 'text-sm text-ink-soft', text: `${ageOn(patient.birthDate)} años` }),
    ]);
    row.prepend(input);
    nodes.push(row);
  }
  return el('fieldset', {}, nodes);
}
