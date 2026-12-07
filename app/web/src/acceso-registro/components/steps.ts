// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// The two steps outside the form: «Active su cuenta» (D-68) and the account created.
import { button, field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import type { RegisterActions } from '../actions.js';
import { state } from '../state.js';

export function activateStep(a: RegisterActions): HTMLElement {
  const back = el('button', { class: 'min-h-11 font-medium text-mint underline underline-offset-4', text: 'Volver a crear una cuenta nueva', attrs: { type: 'button', id: 'activate-back' } });
  back.addEventListener('click', a.onActivateBack);
  const go = button('Continuar', a.onActivate);
  go.id = 'activate-go';
  return el('div', { class: 'flex flex-col gap-4' }, [
    el('div', { class: 'max-w-sm' }, [field({
      id: 'activation-curp', label: 'Su CURP', value: state.activation.curp, error: state.activation.error || undefined,
      hint: 'Con ella encontramos el expediente que tenía cuando era menor de edad.', placeholder: 'HEOV081009MDFRRL02',
      attrs: { maxlength: '18', autocapitalize: 'characters', spellcheck: 'false' }, onInput: a.onActivationCurp,
    })]),
    el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3' }, [go, back]),
  ]);
}

export function doneStep(): HTMLElement {
  const text = state.healthSaved
    ? 'Inicie sesión con su correo y su contraseña para agendar su primera consulta.'
    : 'Inicie sesión con su correo y su contraseña. No se pudieron guardar su estatura, peso o alergias: agréguelos en «Mis datos».';
  return el('div', { class: 'flex flex-col gap-4', attrs: { role: 'status' } }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Su cuenta está lista' }),
    el('p', { text }),
    el('a', { class: 'inline-flex min-h-11 items-center self-start rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Iniciar sesión', attrs: { href: '/final/iniciar-sesion.html' } }),
  ]);
}
