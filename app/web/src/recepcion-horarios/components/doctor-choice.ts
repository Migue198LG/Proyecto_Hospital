// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Specialty, then doctor, both as radio groups.
import { radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { emptyLine } from '../../ui/list-row.js';
import { SECTION } from '../../ui/look-list.js';
import { state } from '../state.js';

export interface ChoiceActions {
  onSpecialty: (id: number) => void;
  onDoctor: (id: number) => void;
}

export function doctorChoice(a: ChoiceActions): HTMLElement {
  const parts: HTMLElement[] = [radios<string>({ name: 'specialty', legend: 'Especialidad', layout: 'columns', options: state.specialties.map((s) => [String(s.id), s.name]),
    selected: state.specialtyId === undefined ? undefined : String(state.specialtyId), onSelect: (v) => a.onSpecialty(Number(v)) })];
  if (state.specialtyId !== undefined) {
    parts.push(state.doctors.length
      ? radios<string>({ name: 'doctor', legend: 'Médico', layout: 'columns', options: state.doctors.map((d) => [String(d.id), d.name]),
        selected: state.doctorId === undefined ? undefined : String(state.doctorId), onSelect: (v) => a.onDoctor(Number(v)) })
      : emptyLine('No hay médicos activos en esta especialidad.'));
  }
  return el('section', { class: `${SECTION} @container` }, [el('div', { class: 'flex flex-col gap-6' }, parts)]);
}
