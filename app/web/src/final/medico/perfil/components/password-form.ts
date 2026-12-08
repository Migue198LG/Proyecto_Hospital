// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// «Contraseña»: current, new and confirmation (D-121; D-150: at least 8 characters, different from the current one). xd
import { el } from '../../../../ui/dom.js';
import { MIN_PASSWORD, state, type FieldKey } from '../state.js';
import { renderOutcome } from './outcome.js';
import { textField } from './text-field.js';

export interface PasswordProps {
  onInput: (key: FieldKey, value: string) => void;
  onSubmit: (button: HTMLButtonElement) => void;
}

export function renderPasswordForm(p: PasswordProps): HTMLElement {
  const field = (key: 'current' | 'next' | 'confirm', id: string, label: string, autocomplete: string, hint?: string): HTMLElement =>
    textField({ id, label, type: 'password', autocomplete, hint, value: state.values[key], error: state.errors[key], onInput: (v) => p.onInput(key, v) });
  const save = el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white disabled:opacity-60', text: 'Cambiar contraseña', attrs: { type: 'submit' } });
  const form = el('form', { class: 'mt-3 flex max-w-xl flex-col gap-4', attrs: { novalidate: '' } }, [
    field('current', 'clave-actual', 'Contraseña actual', 'current-password'),
    field('next', 'clave-nueva', 'Contraseña nueva', 'new-password', `Al menos ${MIN_PASSWORD} caracteres y distinta de la actual.`),
    field('confirm', 'clave-confirmacion', 'Confirmar contraseña nueva', 'new-password'),
    el('div', {}, [save]),
  ]);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    p.onSubmit(save);
  });
  const outcome = renderOutcome(state.password);
  return el('section', { class: 'mb-8', attrs: { 'aria-labelledby': 'perfil-clave' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Contraseña', attrs: { id: 'perfil-clave' } }),
    ...(outcome ? [outcome] : []),
    form,
  ]);
}
