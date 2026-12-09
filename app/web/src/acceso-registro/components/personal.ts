// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Section 1 «Sus datos»: name, birth date (day, month, year), CURP, gender and telephone.
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { FIELD_ERROR, LEGEND } from '../../ui/look-form.js';
import { select } from '../../ui/select.js';
import type { RegisterActions } from '../actions.js';
import { state } from '../state.js';
import { section } from './section.js';

const MONTHS: [string, string][] = [['', 'Elija'], ...['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre']
  .map((m, i): [string, string] => [String(i + 1), m])];
const GENDERS: [string, string][] = [['', 'Elija una opción'], ['female', 'Femenino'], ['male', 'Masculino'], ['other', 'Otro'], ['undisclosed', 'Prefiero no decir']];

function birth(a: RegisterActions): HTMLElement {
  const f = state.form;
  const error = state.errors.day;
  const day = field({ id: 'day', label: 'Día', value: f.day, inputmode: 'numeric', placeholder: '15', autocomplete: 'bday-day', attrs: { maxlength: '2' }, onInput: (v) => a.onField('day', v) });
  const month = select({ id: 'month', label: 'Mes', value: f.month, options: MONTHS, autocomplete: 'bday-month', onChange: (v) => a.onField('month', v) });
  const year = field({ id: 'year', label: 'Año', value: f.year, inputmode: 'numeric', placeholder: '1985', autocomplete: 'bday-year', attrs: { maxlength: '4' }, onInput: (v) => a.onField('year', v) });
  const set = el('fieldset', { class: 'min-w-0' }, [
    el('legend', { class: LEGEND, text: 'Fecha de nacimiento' }),
    // Day, month and year: 90 px / flexible / 120 px when the form is wider than 520 px; narrower columns below, so the month never clips. xd
    el('div', { class: 'grid grid-cols-[4.5rem_minmax(0,1fr)_5.5rem] gap-2 @min-[521px]:grid-cols-[90px_minmax(0,1fr)_120px] @min-[521px]:gap-2.5' }, [day, month, year]),
  ]);
  if (error) {
    set.append(el('p', { class: `${FIELD_ERROR} mt-1.5`, text: error, attrs: { id: 'day-error' } }));
    const input = day.querySelector('input');
    input?.setAttribute('aria-invalid', 'true');
    input?.setAttribute('aria-describedby', 'day-error');
  }
  return set;
}

export function personal(a: RegisterActions): HTMLElement {
  const f = state.form;
  return section(1, 'Sus datos', [
    field({ id: 'name', label: 'Nombre completo', value: f.name, error: state.errors.name, placeholder: 'María López García', autocomplete: 'name', onInput: (v) => a.onField('name', v) }),
    birth(a),
    field({
      id: 'curp', label: 'CURP', value: f.curp, error: state.errors.curp, placeholder: 'LOGM850315MDFPRR09',
      hint: 'Tiene 18 letras y números. Sirve para que cada paciente tenga una sola cuenta.',
      inputClass: 'tracking-[0.04em]', attrs: { maxlength: '18', autocapitalize: 'characters', spellcheck: 'false' },
      onInput: (v) => a.onField('curp', v.toUpperCase()),
    }),
    select({ id: 'gender', label: 'Género', optional: true, value: f.gender, options: GENDERS, autocomplete: 'sex', onChange: (v) => a.onField('gender', v) }),
    field({ id: 'phone', label: 'Teléfono', optional: true, type: 'tel', value: f.phone, placeholder: '55 1234 5678', autocomplete: 'tel', inputmode: 'tel', onInput: (v) => a.onField('phone', v) }),
  ]);
}
