// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// Draws «Expedientes»: search by patient number and the read-only record.
import { field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { FILTERS } from '../ui/look-list.js';
import { appointments, header, health, payments, prescriptions, sales, services } from './components/sections.js';
import { state } from './state.js';

// The wide filter field of the canvas (.field.grow); ui/ has FILTER_FIELD only, capped at 300 px xd
const FIELD_GROW = 'flex min-w-0 max-w-130 flex-[2_1_320px] flex-col gap-1.5';

export interface ViewActions {
  onPatient: (value: string) => void;
  onSearch: () => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const form = el('form', { class: FILTERS, attrs: { novalidate: '' } }, [
    el('div', { class: FIELD_GROW }, [field({ id: 'patient', label: 'Número de paciente', type: 'number', value: state.patientId, error: state.error, onInput: a.onPatient, action: { text: 'Buscar', type: 'submit' } })]),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  const parts: HTMLElement[] = [heading('Expedientes del hospital', 'Solo lectura. Solo desde la red del hospital.', 'staff'), form];
  if (state.status === 'loading') parts.push(message('loading', 'Cargando expediente…'));
  if (state.status === 'failed') parts.push(message('error', state.loadError));
  const r = state.record;
  if (state.status === 'ready' && r) {
    parts.push(el('div', { class: 'flex max-w-205 flex-col', attrs: { id: 'expediente', tabindex: '-1', 'aria-label': 'Expediente' } },
      [header(r), health(r), appointments(r), prescriptions(r), services(r), payments(r), sales(r)]));
  }
  main.replaceChildren(...parts);
}
