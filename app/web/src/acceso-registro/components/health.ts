// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Section 3 «Datos de salud» (optional, D-61): allergies, height and weight reported by the patient.
import { field } from '../../ui/controls.js';
import { SECTION_HELP_INDENT } from '../../acceso-comun/look.js';
import { el } from '../../ui/dom.js';
import { ACTION_QUIET, INPUT, LEGEND, LINK_ACTION } from '../../ui/look-form.js';
import { R_TAG } from '../../ui/look-list.js';
import type { RegisterActions } from '../actions.js';
import { state } from '../state.js';
import { section } from './section.js';

function allergyRow(a: RegisterActions, value: string, i: number): HTMLElement {
  const input = el('input', {
    class: `${INPUT} min-w-0 flex-1`,
    attrs: { id: `allergy-${i}`, type: 'text', placeholder: 'Por ejemplo, penicilina', 'aria-label': `Alergia ${i + 1}`, autocomplete: 'off' },
  });
  input.value = value;
  input.addEventListener('input', () => a.onAllergy(i, input.value));
  const remove = el('button', { class: `${ACTION_QUIET} flex-none`, text: 'Quitar', attrs: { type: 'button', id: `allergy-remove-${i}`, 'aria-label': `Quitar alergia ${i + 1}` } });
  remove.addEventListener('click', () => a.onRemoveAllergy(i));
  return el('li', { class: 'flex items-center gap-2' }, [input, remove]);
}

export function health(a: RegisterActions): HTMLElement {
  const f = state.form;
  const add = el('button', {
    class: `${LINK_ACTION} self-start`,
    text: f.allergies.length ? '+ Agregar otra alergia' : '+ Agregar una alergia',
    attrs: { type: 'button', id: 'allergy-add' },
  });
  add.addEventListener('click', a.onAddAllergy);
  const allergies = el('fieldset', { class: 'flex min-w-0 flex-col gap-2.5' }, [
    el('legend', { class: LEGEND, text: 'Alergias' }),
    el('ul', { class: 'flex min-w-0 flex-col gap-2.5' }, f.allergies.map((v, i) => allergyRow(a, v, i))),
    add,
  ]);
  return section(3, 'Datos de salud', [
    el('p', { class: `${R_TAG} self-start`, text: 'Reportado por el paciente' }),
    el('p', { class: SECTION_HELP_INDENT, text: 'Su médico podrá verlos en la consulta. Lo que usted escriba aquí no cambia lo que registre el médico, y puede actualizarlo después en «Mis datos».' }),
    allergies,
    el('div', { class: 'grid grid-cols-1 gap-x-5 gap-y-4 @min-[521px]:grid-cols-2' }, [
      field({ id: 'height', label: 'Estatura en centímetros', value: f.height, error: state.errors.height, placeholder: '165', inputmode: 'numeric', onInput: (v) => a.onField('height', v) }),
      field({ id: 'weight', label: 'Peso en kilogramos', value: f.weight, error: state.errors.weight, placeholder: '70', inputmode: 'decimal', onInput: (v) => a.onField('weight', v) }),
    ]),
  ], true);
}
