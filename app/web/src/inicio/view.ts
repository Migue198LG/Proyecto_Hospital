// Owner: team front-paciente (UI-P01). xd
// Draws the Inicio body from the state. xd
import { el } from '../ui/dom.js';
import { renderPatientPicker } from './components/patient-picker.js';
import { renderStaffLinks } from './components/staff-links.js';
import { state } from './state.js';

export interface HomeActions {
  onSelect: (id: number) => void;
}

function patientsBlock(actions: HomeActions): HTMLElement {
  if (state.patientsStatus === 'loading') return el('p', { class: 'mt-4 text-ink-soft', text: 'Cargando pacientes...' });
  if (state.patientsStatus === 'failed') {
    return el('p', { class: 'mt-4 text-error', text: state.patientsError, attrs: { role: 'alert' } });
  }
  if (state.patients.length === 0) return el('p', { class: 'mt-4 text-ink-soft', text: 'No hay pacientes de demostración.' });
  return renderPatientPicker({ patients: state.patients, selectedId: state.selectedId, onSelect: actions.onSelect });
}

export function render(body: HTMLElement, actions: HomeActions): void {
  const children: HTMLElement[] = [
    el('p', { class: 'mt-4 text-sm text-ink-soft', text: 'Elija a la persona para quien agenda: usted o un menor a su cargo.' }),
    patientsBlock(actions),
    el('a', {
      class: 'mt-6 inline-block bg-mint px-6 py-3 font-semibold text-white hover:opacity-90',
      text: 'Agendar consulta',
      attrs: { href: '/agendar.html' },
    }),
    renderStaffLinks(),
  ];
  body.replaceChildren(...children);
}
