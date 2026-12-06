// Owner: team front-paciente (UI-P01). xd
// Radio rows to choose the demo patient (there is no login). xd
import type { DemoPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { ageOf } from '../state.js';

export interface PatientPickerProps {
  patients: DemoPatient[];
  selectedId: number | undefined;
  onSelect: (id: number) => void;
}

const ROW_CLASS =
  'relative flex cursor-pointer items-center justify-between gap-4 border-b border-line-soft px-3 py-4 ' +
  'has-checked:bg-mint-bg has-focus-visible:outline-3 has-focus-visible:outline-mint';

function renderRow(patient: DemoPatient, props: PatientPickerProps): HTMLElement {
  const input = el('input', { class: 'sr-only', attrs: { type: 'radio', name: 'demo-patient', value: String(patient.id) } });
  input.checked = patient.id === props.selectedId;
  input.addEventListener('change', () => props.onSelect(patient.id));
  const age = ageOf(patient.birthDate);
  return el('label', { class: ROW_CLASS }, [
    input,
    el('span', { class: 'font-medium', text: patient.name }),
    el('span', { class: 'text-ink-soft', text: age === 1 ? '1 año' : `${age} años` }),
  ]);
}

export function renderPatientPicker(props: PatientPickerProps): HTMLElement {
  return el('fieldset', { class: 'mt-4 border-t border-line-soft' }, [
    el('legend', { class: 'text-lg font-semibold', text: '¿Para quién es la consulta?' }),
    ...props.patients.map((patient) => renderRow(patient, props)),
  ]);
}
