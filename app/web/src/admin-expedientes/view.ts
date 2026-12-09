// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// Draws «Expedientes»: search by patient number and the read-only record.
import { field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { appointments, header, health, payments, prescriptions, sales, services } from './components/sections.js';
import { state } from './state.js';

export interface ViewActions {
  onPatient: (value: string) => void;
  onSearch: () => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const form = el('form', { class: 'flex flex-wrap items-end gap-3', attrs: { novalidate: '' } }, [
    el('div', { class: 'w-56' }, [field({ id: 'patient', label: 'Número de paciente', type: 'number', value: state.patientId, error: state.error, onInput: a.onPatient })]),
    el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Consultar', attrs: { type: 'submit' } }),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  const parts: HTMLElement[] = [heading('Expedientes', 'Solo lectura. Solo desde la red del hospital.', 'staff'), form];
  if (state.status === 'loading') parts.push(message('loading', 'Cargando expediente…'));
  if (state.status === 'failed') parts.push(message('error', state.loadError));
  const r = state.record;
  if (state.status === 'ready' && r) {
    parts.push(el('div', { class: 'mt-6 flex max-w-3xl flex-col gap-8', attrs: { id: 'expediente', tabindex: '-1', 'aria-label': 'Expediente' } },
      [header(r), health(r), appointments(r), prescriptions(r), services(r), payments(r), sales(r)]));
  }
  main.replaceChildren(...parts);
}
