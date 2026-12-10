// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// «Datos personales»: name, birth date and CURP are read-only; phone and gender are edited in place (D-64). xd
import type { PatientGender } from '../../../../shared/contract.js';
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { INLINE_FORM, SECTION_SUB } from '../../paciente-comun/look-servicios.js';
import { formatBirthDate, hospitalDay } from '../../ui/format.js';
import { yearsBetween } from '../../ui/days.js';
import { select } from '../../ui/select.js';
import { state } from '../state.js';
import { link, notice, row, section, submit } from './parts.js';

export interface PersonalActions {
  onEdit: (which: 'phone' | 'gender') => void;
  onCancel: () => void;
  onPhone: (value: string) => void;
  onGender: (value: string) => void;
  onSave: () => void;
}

export const GENDER_TEXT: Record<PatientGender, string> = { female: 'Femenino', male: 'Masculino', other: 'Otro', undisclosed: 'Prefiero no decir' };
export const isGender = (value: string): value is PatientGender => Object.keys(GENDER_TEXT).includes(value);
// The same four labels as the registration; an empty choice appears only while no gender is recorded. xd
function genders(): [string, string][] {
  const list: [string, string][] = Object.entries(GENDER_TEXT);
  return state.profile?.gender ? list : [['', 'Elija una opción'], ...list];
}

function editor(control: HTMLElement, a: PersonalActions): Node[] {
  const form = el('form', { class: INLINE_FORM, attrs: { novalidate: '' } }, [
    el('div', { class: 'min-w-55 flex-1' }, [control]), submit('Guardar', 'personal'), link('Cancelar', a.onCancel),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onSave(); });
  return [form];
}

function phoneRow(a: PersonalActions): HTMLElement {
  const p = state.personal;
  if (p.editing === 'phone') {
    return row('Teléfono', editor(field({ id: 'phone', label: 'Teléfono', value: p.phone, type: 'tel', attrs: { maxlength: '20' }, inputmode: 'tel', autocomplete: 'tel', error: p.error || undefined, onInput: a.onPhone }), a));
  }
  const phone = state.profile?.phone ?? '';
  return row('Teléfono', [el('span', { text: phone || 'Sin teléfono registrado' }), link('Editar', () => a.onEdit('phone'), { label: 'Editar teléfono', id: 'edit-phone', end: true, icon: 'edit' })]);
}

function genderRow(a: PersonalActions): HTMLElement {
  const p = state.personal;
  if (p.editing === 'gender') {
    return row('Género', editor(select({ id: 'gender', label: 'Género', value: p.gender, options: genders(), error: p.error || undefined, onChange: a.onGender }), a));
  }
  const gender = state.profile?.gender;
  return row('Género', [el('span', { text: gender ? GENDER_TEXT[gender] : 'Sin registrar' }), link('Editar', () => a.onEdit('gender'), { label: 'Editar género', id: 'edit-gender', end: true, icon: 'edit' })]);
}

export function personal(a: PersonalActions): HTMLElement {
  const age = state.birth ? yearsBetween(state.birth, hospitalDay()) : undefined;
  return section('personal-title', 'Datos personales', [
    el('dl', { class: 'max-w-160' }, [
      row('Nombre', [el('span', { text: state.name })]),
      row('Fecha de nacimiento', [el('span', { text: state.birth ? `${formatBirthDate(state.birth)} (${age} años)` : 'Sin registrar' })]),
      row('CURP', [el('span', { text: 'No disponible en el portal' })]),
      phoneRow(a),
      genderRow(a),
    ]),
    ...notice(state.personal.notice, 'personal-notice'),
    el('p', { class: SECTION_SUB, text: 'Su nombre, fecha de nacimiento y CURP no se pueden cambiar aquí. Si necesita corregirlos, acuda a recepción del hospital.' }),
  ]);
}
