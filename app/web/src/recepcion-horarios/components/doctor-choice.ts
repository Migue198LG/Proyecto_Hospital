// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Specialty, then doctor, both as radio groups.
import { message, radios } from '../../recepcion-comun/controls.js';
import { el } from '../../ui/dom.js';
import { state } from '../state.js';

export interface ChoiceActions {
  onSpecialty: (id: number) => void;
  onDoctor: (id: number) => void;
}

export function doctorChoice(a: ChoiceActions): HTMLElement {
  const parts: HTMLElement[] = [radios<string>({ name: 'specialty', legend: 'Especialidad', options: state.specialties.map((s) => [String(s.id), s.name]),
    selected: state.specialtyId === undefined ? undefined : String(state.specialtyId), onSelect: (v) => a.onSpecialty(Number(v)) })];
  if (state.specialtyId !== undefined) {
    parts.push(state.doctors.length
      ? radios<string>({ name: 'doctor', legend: 'Médico', options: state.doctors.map((d) => [String(d.id), d.name]),
        selected: state.doctorId === undefined ? undefined : String(state.doctorId), onSelect: (v) => a.onDoctor(Number(v)) })
      : message('empty', 'No hay médicos activos en esta especialidad.'));
  }
  return el('section', { class: 'grid max-w-3xl gap-6 sm:grid-cols-2' }, parts);
}
