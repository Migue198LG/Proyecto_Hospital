// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Fields of a doctor (license, specialty, minors) or a technician (one laboratory, D-84).
import { field, radios } from '../../recepcion-comun/controls.js';
import { el } from '../../ui/dom.js';
import { state } from '../state.js';

function specialtyRadios(onChange: () => void): HTMLElement {
  const options: [string, string][] = state.specialties.map((s) => [String(s.id), s.name]);
  return radios<string>({ name: 'specialty', legend: 'Especialidad', options, error: state.errors.specialty,
    selected: state.specialtyId === undefined ? undefined : String(state.specialtyId), onSelect: (v) => { state.specialtyId = Number(v); onChange(); } });
}

function minorsBox(onChange: () => void): HTMLElement {
  const box = el('input', { class: 'size-5 accent-mint', attrs: { type: 'checkbox', id: 'minors' } });
  box.checked = state.attendsMinors;
  box.addEventListener('change', () => { state.attendsMinors = box.checked; onChange(); });
  return el('label', { class: 'flex min-h-11 items-center gap-3', attrs: { for: 'minors' } }, [box, el('span', { text: 'Atiende menores de edad (Pediatría siempre los atiende)' })]);
}

export function roleFields(onChange: () => void): HTMLElement[] {
  if (state.kind === 'doctor') {
    return [
      field({ id: 'license', label: 'Cédula profesional (obligatorio)', hint: '7 u 8 dígitos.', value: state.values.license, error: state.errors.license, onInput: (v) => { state.values.license = v; } }),
      specialtyRadios(onChange),
      minorsBox(onChange),
      el('p', { class: 'text-sm text-ink-soft', text: 'El horario y el consultorio se asignan después; sin horario no recibe citas.' }),
    ];
  }
  if (state.kind !== 'technician') return [];
  const out: HTMLElement[] = [radios<'general' | 'specialty'>({ name: 'lab', legend: 'Laboratorio', error: state.errors.laboratory, selected: state.laboratory,
    options: [['general', 'Laboratorio de Servicios generales'], ['specialty', 'Laboratorio de una especialidad']], onSelect: (v) => { state.laboratory = v; onChange(); } })];
  if (state.laboratory === 'specialty') out.push(specialtyRadios(onChange));
  return out;
}
