// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// The two steps outside the form: «Active su cuenta» (D-68) and the account created.
import { button, field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { ACTION_PRIMARY, LINK_ACTION_STRONG } from '../../ui/look-form.js';
import { ACTS } from '../../ui/look-list.js';
import type { RegisterActions } from '../actions.js';
import { state } from '../state.js';

export function activateStep(a: RegisterActions): HTMLElement {
  const back = el('button', { class: LINK_ACTION_STRONG, text: 'Volver a crear una cuenta nueva', attrs: { type: 'button', id: 'activate-back' } });
  back.addEventListener('click', a.onActivateBack);
  const go = button('Continuar', a.onActivate);
  go.id = 'activate-go';
  return el('div', { class: 'flex flex-col gap-4' }, [
    el('div', { class: 'max-w-105' }, [field({
      id: 'activation-curp', label: 'Su CURP', value: state.activation.curp, error: state.activation.error || undefined,
      hint: 'Con ella encontramos el expediente que tenía cuando era menor de edad.', placeholder: 'HEOV081009MDFRRL02',
      inputClass: 'uppercase tracking-[0.04em]', attrs: { maxlength: '18', autocapitalize: 'characters', spellcheck: 'false' }, onInput: a.onActivationCurp,
    })]),
    el('div', { class: ACTS }, [go, back]),
  ]);
}

export function doneStep(): HTMLElement {
  const text = state.healthSaved
    ? 'Inicie sesión con su correo y su contraseña para agendar su primera consulta.'
    : 'Inicie sesión con su correo y su contraseña. No se pudieron guardar su estatura, peso o alergias: agréguelos en «Mis datos».';
  return el('div', { class: 'flex flex-col gap-4 pt-2', attrs: { role: 'status' } }, [
    el('h2', { class: 'text-2xl font-semibold', text: 'Su cuenta está lista' }),
    el('p', { class: 'text-lg', text }),
    el('a', { class: ACTION_PRIMARY, text: 'Iniciar sesión', attrs: { href: '/final/iniciar-sesion.html' } }),
  ]);
}
