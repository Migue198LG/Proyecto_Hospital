// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// «Registrar cliente nuevo»: shown when the name search finds no customer without an account (D-58); a minor needs the guardian present (D-70).
import type { PatientGender } from '../../../../shared/contract.js';
import { button, field, message, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { isMinor, state, type WalkInField } from '../state.js';

export interface WalkInActions {
  onChange: () => void;
  onSaveWalkIn: () => void;
  onCancelWalkIn: () => void;
}

const GENDERS: [PatientGender, string][] = [['female', 'Femenino'], ['male', 'Masculino'], ['other', 'Otro'], ['undisclosed', 'Prefiere no decir']];

function input(key: WalkInField, label: string, opts: { type?: string; hint?: string; autocomplete?: string } = {}): HTMLElement {
  return field({ id: `wi-${key}`, label, value: state.walkIn.values[key], error: state.walkIn.errors[key], ...opts,
    onInput: (v) => { state.walkIn.values[key] = v; } });
}

function gender(key: 'gender' | 'gGender', legend: string, a: WalkInActions): HTMLElement {
  return radios<PatientGender>({ name: `wi-${key}`, legend, options: GENDERS, selected: (state.walkIn.values[key] || undefined) as PatientGender | undefined,
    error: state.walkIn.errors[key], onSelect: (v) => { state.walkIn.values[key] = v; a.onChange(); } });
}

function guardian(a: WalkInActions): HTMLElement {
  return el('fieldset', { class: 'flex flex-col gap-3 rounded-md border border-line p-4' }, [
    el('legend', { class: 'px-1 font-semibold', text: 'Tutor presente' }),
    el('p', { class: 'text-sm text-ink-soft', text: 'Es menor de edad: se registra solo con su tutor presente, que debe ser mayor de edad.' }),
    input('gFirstName', 'Nombre del tutor'),
    input('gLastNamePaternal', 'Apellido paterno del tutor'),
    input('gLastNameMaternal', 'Apellido materno del tutor (opcional)'),
    gender('gGender', 'Género del tutor', a),
    input('gBirthDate', 'Fecha de nacimiento del tutor', { type: 'date' }),
    input('gRelationship', 'Parentesco con el menor', { hint: 'Por ejemplo: madre, padre, abuela' }),
    input('gPhone', 'Teléfono del tutor', { type: 'tel', hint: 'Teléfono o correo, solo uno' }),
    input('gEmail', 'Correo del tutor', { type: 'email' }),
  ]);
}

export function walkInForm(a: WalkInActions): HTMLElement {
  const w = state.walkIn;
  const save = button(w.sending ? 'Registrando…' : 'Registrar cliente', a.onSaveWalkIn);
  save.disabled = w.sending;
  const parts: HTMLElement[] = [
    el('h3', { class: 'text-lg font-semibold', text: 'Registrar cliente nuevo' }),
    el('p', { class: 'text-sm text-ink-soft', text: 'No se crea ninguna cuenta: solo el registro para la compra.' }),
    input('firstName', 'Nombre'),
    input('lastNamePaternal', 'Apellido paterno'),
    input('lastNameMaternal', 'Apellido materno (opcional)'),
    gender('gender', 'Género', a),
    el('div', { class: 'w-56' }, [field({ id: 'wi-birthDate', label: 'Fecha de nacimiento', type: 'date', value: w.values.birthDate, error: w.errors.birthDate,
      onInput: (v) => { w.values.birthDate = v; a.onChange(); } })]),
    input('phone', isMinor() ? 'Teléfono del menor (opcional)' : 'Teléfono', { type: 'tel', hint: 'Teléfono o correo, solo uno' }),
    input('email', isMinor() ? 'Correo del menor (opcional)' : 'Correo', { type: 'email' }),
  ];
  if (isMinor()) parts.push(guardian(a));
  if (w.error) parts.push(message('error', w.error));
  parts.push(el('div', { class: 'flex flex-wrap gap-3' }, [save, button('Cancelar', a.onCancelWalkIn, false)]));
  return el('section', { class: 'flex flex-col gap-3 rounded-md border border-line-soft p-4', attrs: { 'aria-label': 'Registrar cliente nuevo' } }, parts);
}
