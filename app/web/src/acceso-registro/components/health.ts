// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Section 3 «Datos de salud» (optional, D-61): allergies, height and weight reported by the patient.
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import type { RegisterActions } from '../actions.js';
import { state } from '../state.js';
import { section } from './section.js';

function allergyRow(a: RegisterActions, value: string, i: number): HTMLElement {
  const input = el('input', {
    class: 'min-h-11 min-w-0 flex-1 rounded-md border border-line px-3 py-2',
    attrs: { id: `allergy-${i}`, type: 'text', placeholder: 'Por ejemplo, penicilina', 'aria-label': `Alergia ${i + 1}`, autocomplete: 'off' },
  });
  input.value = value;
  input.addEventListener('input', () => a.onAllergy(i, input.value));
  const remove = el('button', { class: 'min-h-11 rounded-md border border-line px-3 text-sm', text: 'Quitar', attrs: { type: 'button', id: `allergy-remove-${i}`, 'aria-label': `Quitar alergia ${i + 1}` } });
  remove.addEventListener('click', () => a.onRemoveAllergy(i));
  return el('li', { class: 'flex gap-2' }, [input, remove]);
}

export function health(a: RegisterActions): HTMLElement {
  const f = state.form;
  const add = el('button', {
    class: 'min-h-11 self-start font-medium text-mint underline underline-offset-4',
    text: f.allergies.length ? '+ Agregar otra alergia' : '+ Agregar una alergia',
    attrs: { type: 'button', id: 'allergy-add' },
  });
  add.addEventListener('click', a.onAddAllergy);
  const allergies = el('fieldset', { class: 'flex min-w-0 flex-col gap-2' }, [
    el('legend', { class: 'mb-1 font-medium', text: 'Alergias' }),
    el('ul', { class: 'flex flex-col gap-2' }, f.allergies.map((v, i) => allergyRow(a, v, i))),
    add,
  ]);
  return section(3, 'Datos de salud', [
    el('p', { class: 'text-sm font-medium text-info', text: 'Reportado por el paciente' }),
    el('p', { class: 'text-ink-soft', text: 'Su médico podrá verlos en la consulta. Lo que usted escriba aquí no cambia lo que registre el médico, y puede actualizarlo después en «Mis datos».' }),
    allergies,
    el('div', { class: 'grid gap-4 sm:grid-cols-2' }, [
      field({ id: 'height', label: 'Estatura en centímetros', value: f.height, error: state.errors.height, placeholder: '165', inputmode: 'numeric', onInput: (v) => a.onField('height', v) }),
      field({ id: 'weight', label: 'Peso en kilogramos', value: f.weight, error: state.errors.weight, placeholder: '70', inputmode: 'decimal', onInput: (v) => a.onField('weight', v) }),
    ]),
  ], true);
}
