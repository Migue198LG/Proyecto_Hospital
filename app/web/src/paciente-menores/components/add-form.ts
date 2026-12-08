// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// «Agregar o vincular menor» by CURP (D-67): a minor unlinked before is relinked with the record. xd
import { button, field, type FieldProps } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { select } from '../../ui/select.js';
import { state, type FormKey } from '../state.js';

export interface AddActions {
  onOpen: () => void;
  onClose: () => void;
  onField: (key: FormKey, value: string) => void;
  onSubmit: () => void;
}

const GENDERS: [string, string][] = [['', 'Elija una opción'], ['female', 'Femenino'], ['male', 'Masculino'], ['other', 'Otro'], ['undisclosed', 'Prefiero no decir']];
const RELATIONS: [string, string][] = [['', 'Elija una opción'], ...['Madre', 'Padre', 'Tutor legal', 'Otro familiar'].map((v): [string, string] => [v, v])];

function text(key: FormKey, label: string, extra: Partial<FieldProps>, a: AddActions): HTMLElement {
  return field({ id: `add-${key}`, label, value: state.form[key], error: state.errors[key], onInput: (v) => a.onField(key, key === 'curp' ? v.toUpperCase() : v), ...extra });
}

function choose(key: FormKey, label: string, options: [string, string][], a: AddActions): HTMLElement {
  return select({ id: `add-${key}`, label, value: state.form[key], options, error: state.errors[key], onChange: (v) => a.onField(key, v) });
}

function openButton(a: AddActions): HTMLButtonElement {
  const open = button('Agregar o vincular menor', a.onOpen, false);
  open.id = 'add-open';
  return open;
}

export function addSection(a: AddActions, today: string): HTMLElement {
  const parts: Node[] = [el('h2', { class: 'text-xl font-semibold', text: 'Agregar o vincular menor', attrs: { id: 'add-title' } })];
  if (state.addOk) parts.push(el('p', { class: 'text-mint', text: state.addOk }));
  if (!state.addOpen) return el('section', { class: 'flex flex-col gap-2', attrs: { 'aria-labelledby': 'add-title' } }, [...parts, el('div', {}, [openButton(a)])]);
  if (state.formError) parts.push(el('p', { class: 'text-error', text: state.formError, attrs: { id: 'add-error', tabindex: '-1' } }));
  const save = el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white disabled:opacity-60', text: state.sending ? 'Agregando…' : 'Agregar menor', attrs: { type: 'submit' } });
  save.disabled = state.sending;
  const form = el('form', { class: 'flex max-w-xl flex-col gap-3', attrs: { novalidate: '' } }, [
    el('p', { class: 'text-ink-soft', text: 'Su menor queda vinculado solo a usted. Podrá agendar por él, ver su información y reportar sus datos de salud hasta que cumpla 18 años.' }),
    text('curp', 'CURP del menor', {
      placeholder: 'HEOM180622HDFRRT06', hint: 'Si desvinculó a un menor por error, escriba aquí su CURP para volver a vincularlo.',
      attrs: { maxlength: '18', autocapitalize: 'characters', spellcheck: 'false' },
    }, a),
    text('names', 'Nombre(s)', {}, a),
    text('lastName1', 'Primer apellido', {}, a),
    text('lastName2', 'Segundo apellido (si tiene)', {}, a),
    text('birthDate', 'Fecha de nacimiento', { type: 'date', attrs: { max: today } }, a),
    choose('gender', 'Género', GENDERS, a),
    choose('relationship', 'Parentesco', RELATIONS, a),
    el('p', { class: 'text-ink-soft', text: 'Sus datos de salud los puede agregar después, en su información.' }),
    el('div', { class: 'flex flex-wrap gap-3' }, [save, button('Cancelar', a.onClose, false)]),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onSubmit(); });
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'add-title' } }, [...parts, form]);
}
