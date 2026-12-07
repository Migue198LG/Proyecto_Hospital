// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// Draws «Expedientes»: search by patient number and the read-only record.
import { field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { header, recordSections } from './components/sections.js';
import { state } from './state.js';

export interface ViewActions {
  onPatient: (value: string) => void;
  onSearch: () => void;
}

function body(): HTMLElement[] {
  switch (state.status) {
    case 'idle': return [];
    case 'loading': return [message('loading', 'Cargando expediente…')];
    case 'failed': return [message('error', state.error)];
    case 'ready': return state.record ? [header(state.record), ...recordSections(state.record)] : [];
  }
}

export function render(main: HTMLElement, a: ViewActions): void {
  const search = el('form', { class: 'flex flex-wrap items-end gap-3', attrs: { novalidate: '' } }, [
    el('div', { class: 'w-56' }, [field({ id: 'patient', label: 'Número de paciente', type: 'number', value: state.patientId, error: state.patientError, onInput: a.onPatient })]),
    el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Abrir expediente', attrs: { type: 'submit' } }),
  ]);
  search.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  main.replaceChildren(
    heading('Expedientes', 'Solo lectura, solo desde la red del hospital. Una consulta en curso no se abre.'),
    search,
    el('div', { class: 'mt-8 flex max-w-3xl flex-col gap-8', attrs: { id: 'expediente', tabindex: '-1' } }, body()),
  );
}
