// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { Doctor } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';

interface Props { items: Doctor[]; selectedId: number | undefined; error?: string; specialtyName: string; onSelect: (id: number) => void; }

export function renderDoctorList(props: Props): HTMLElement {
  const nodes: Node[] = [el('legend', { class: 'mb-2 text-lg font-semibold', text: '¿Con qué médico?' })];
  nodes.push(el('p', { class: 'mb-2 text-sm text-ink-soft', text: `Médicos de ${props.specialtyName}.` }));
  nodes.push(el('details', { class: 'mb-3 text-sm text-ink-soft' }, [
    el('summary', { class: 'cursor-pointer underline', text: 'Leer más' }),
    el('p', { class: 'mt-2', text: 'Cada médico atiende en un turno y días fijos. Al elegirlo, abajo verá sus días y horarios libres.' }),
  ]));
  if (props.error) nodes.push(el('p', { class: 'mb-2 text-error', text: props.error, attrs: { id: 'question-3-error' } }));
  for (const doctor of props.items) {
    const input = el('input', { class: 'sr-only', attrs: { type: 'radio', name: 'doctor', value: String(doctor.id) } });
    input.checked = doctor.id === props.selectedId;
    if (props.error) input.setAttribute('aria-describedby', 'question-3-error');
    input.addEventListener('change', () => props.onSelect(doctor.id));
    const details = el('span', { class: 'block text-sm text-ink-soft', text: `${doctor.shift} · ${doctor.days.join(', ')}` });
    const chosen = doctor.id === props.selectedId ? el('span', { class: 'text-sm font-semibold text-mint', text: 'Su elección' }) : el('span');
    nodes.push(el('label', { class: 'relative flex cursor-pointer items-center justify-between gap-3 border-b border-line-soft px-3 py-4 has-checked:bg-mint-bg has-focus-visible:outline-3 has-focus-visible:outline-mint' }, [
      input, el('span', {}, [el('span', { class: 'block font-medium', text: doctor.name }), details]), chosen,
    ]));
  }
  return el('fieldset', {}, nodes);
}
