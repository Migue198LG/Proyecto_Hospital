// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// «Contacto»: contact e-mail and telephone; saving replaces both (PATCH /api/staff/me/contact needs the two keys). xd
import { el } from '../../../../ui/dom.js';
import { readMore } from '../../comun/piezas.js';
import { state } from '../state.js';
import { renderOutcome } from './outcome.js';
import { textField } from './text-field.js';

export interface ContactProps {
  onInput: (key: 'email' | 'phone', value: string) => void;
  onSubmit: (button: HTMLButtonElement) => void;
}

export function renderContactForm(p: ContactProps): HTMLElement {
  const save = el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white disabled:opacity-60', text: 'Guardar contacto', attrs: { type: 'submit' } });
  const form = el('form', { class: 'mt-3 flex max-w-xl flex-col gap-4', attrs: { novalidate: '' } }, [
    textField({ id: 'contacto-correo', label: 'Correo de contacto', type: 'email', autocomplete: 'email', maxLength: 254, value: state.values.email, error: state.errors.email, onInput: (v) => p.onInput('email', v) }),
    textField({ id: 'contacto-telefono', label: 'Teléfono', type: 'tel', autocomplete: 'tel', value: state.values.phone, error: state.errors.phone, onInput: (v) => p.onInput('phone', v) }),
    el('div', {}, [save]),
  ]);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    p.onSubmit(save);
  });
  const outcome = renderOutcome(state.contact);
  return el('section', { class: 'mb-8', attrs: { 'aria-labelledby': 'perfil-contacto' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Contacto', attrs: { id: 'perfil-contacto' } }),
    readMore(
      'Su correo y su teléfono actuales todavía no se pueden mostrar aquí.',
      'Escriba los dos: al guardar, ambos reemplazan a los anteriores. Estos datos nunca sirven para iniciar sesión.',
      'ayuda-contacto',
    ),
    ...(outcome ? [outcome] : []),
    form,
  ]);
}
