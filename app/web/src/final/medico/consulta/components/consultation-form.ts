// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The form of a consultation in progress: examination, diagnosis and treatment, medication and service lines, observations and result. xd
import { el } from '../../../../ui/dom.js';
import { readMore } from '../../comun/piezas.js';
import { UNAVAILABLE } from '../../comun/constantes.js';
import type { Draft } from '../draft.js';
import { medicationLines } from './medication-lines.js';
import { serviceLines } from './service-lines.js';
import { textField, type TextFieldProps } from './text-field.js';

const SECTION = 'flex flex-col gap-4';

/** A disabled box for allergies: the API has no field for them yet, so it says so and sends the doctor to «Hallazgos». xd */
function allergyField(): HTMLElement {
  const box = el('textarea', { class: 'min-h-24 w-full rounded-md border border-line px-3 py-2 opacity-60', attrs: { id: 'd-allergy', disabled: '' } });
  return el('div', { class: 'flex flex-col gap-1' }, [
    el('label', { class: 'font-medium', text: 'Alergias encontradas', attrs: { for: 'd-allergy' } }),
    readMore(UNAVAILABLE, 'Si encontró alergias, escríbalas en «Hallazgos».', 'allergy-more'),
    box,
  ]);
}

/** The form; every change goes to the draft and calls `onEdit` (the page schedules the autosave). xd */
export function consultationForm(draft: Draft, onEdit: () => void): HTMLFormElement {
  const f = (key: TextFieldProps['key'], label: string, extra: Partial<TextFieldProps> = {}): HTMLElement =>
    textField(draft, { key, label, onEdit, ...extra });
  const form = el('form', { class: 'mt-6 flex flex-col gap-8', attrs: { novalidate: '' } }, [
    el('section', { class: SECTION, attrs: { 'aria-labelledby': 'h-exp' } }, [
      el('h2', { class: 'text-lg font-semibold', text: 'Exploración', attrs: { id: 'h-exp' } }),
      el('div', { class: 'grid gap-4 sm:grid-cols-2' }, [f('weight', 'Peso (kg)', { decimal: true }), f('height', 'Estatura (m)', { decimal: true })]),
      allergyField(),
      f('findings', 'Hallazgos', { multiline: true }),
    ]),
    el('section', { class: SECTION, attrs: { 'aria-labelledby': 'h-dx' } }, [
      el('h2', { class: 'text-lg font-semibold', text: 'Diagnóstico y tratamiento', attrs: { id: 'h-dx' } }),
      f('diagnosis', 'Diagnóstico (obligatorio para cerrar)', { multiline: true }),
      f('treatment', 'Tratamiento (obligatorio para cerrar)', { multiline: true }),
      f('duration', 'Duración del tratamiento (obligatoria para cerrar)', { hint: 'Por ejemplo, 30 días.', maxLength: 100 }),
    ]),
    medicationLines(draft, onEdit),
    serviceLines(draft, onEdit),
    el('section', { class: SECTION, attrs: { 'aria-labelledby': 'h-obs' } }, [
      el('h2', { class: 'text-lg font-semibold', text: 'Observaciones y resultado', attrs: { id: 'h-obs' } }),
      f('observations', 'Observaciones', { multiline: true }),
      f('outcome', 'Resultado de la consulta (obligatorio para cerrar)', { maxLength: 300 }),
    ]),
  ]);
  form.addEventListener('submit', (event) => event.preventDefault());
  return form;
}
