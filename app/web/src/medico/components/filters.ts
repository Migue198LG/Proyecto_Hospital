// Owner: team front-staff (Médico). Other teams change this file only through a reviewed PR. xd
// Specialty, doctor and date controls; built once so focus is never lost on redraw. xd
import { el } from '../../ui/dom.js';

const FIELD = 'w-full rounded border-2 border-line bg-white px-3 py-2 text-ink';

export interface FilterControls {
  root: HTMLElement;
  specialty: HTMLSelectElement;
  doctor: HTMLSelectElement;
  date: HTMLInputElement;
}

function field(id: string, label: string, control: HTMLElement): HTMLElement {
  return el('div', { class: 'flex min-w-[12rem] flex-1 flex-col gap-1' }, [
    el('label', { class: 'text-sm font-medium', text: label, attrs: { for: id } }),
    control,
  ]);
}

export function createFilters(date: string): FilterControls {
  const specialty = el('select', { class: FIELD, attrs: { id: 'f-specialty' } });
  const doctor = el('select', { class: FIELD, attrs: { id: 'f-doctor' } });
  const dateInput = el('input', { class: FIELD, attrs: { id: 'f-date', type: 'date', value: date } });
  const root = el('form', { class: 'mt-6 flex flex-wrap gap-4', attrs: { 'aria-label': 'Filtros de la agenda' } }, [
    field('f-specialty', 'Especialidad', specialty),
    field('f-doctor', 'Médico', doctor),
    field('f-date', 'Fecha', dateInput),
  ]);
  root.addEventListener('submit', (event) => event.preventDefault());
  return { root, specialty, doctor, date: dateInput };
}

// Fills a select with a placeholder plus options; value is the numeric id as text. xd
export function fillSelect(select: HTMLSelectElement, placeholder: string, options: { id: number; label: string }[], selected: number | null): void {
  select.replaceChildren(el('option', { text: placeholder, attrs: { value: '' } }));
  for (const option of options) {
    const node = el('option', { text: option.label, attrs: { value: String(option.id) } });
    node.selected = option.id === selected;
    select.append(node);
  }
}
