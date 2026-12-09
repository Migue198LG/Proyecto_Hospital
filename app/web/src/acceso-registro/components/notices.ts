// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Boxes above the form: the error summary, the server's refusal, and the way to «Active su cuenta» (D-68).
import { el } from '../../ui/dom.js';
import { NOTICE } from '../../ui/notice.js';
import type { RegisterActions } from '../actions.js';
import { LABELS, state, type FieldId } from '../state.js';

const ORDER: FieldId[] = ['name', 'day', 'curp', 'email', 'password', 'password2', 'height', 'weight'];

export function summary(): HTMLElement | undefined {
  const ids = ORDER.filter((id) => state.errors[id]);
  if (!state.summary || !ids.length) return undefined;
  return el('div', { class: `${NOTICE.error} mb-6 flex flex-col gap-2`, attrs: { id: 'summary', tabindex: '-1', role: 'alert' } }, [
    el('p', { class: 'font-semibold', text: ids.length === 1 ? 'Revise 1 dato antes de continuar:' : `Revise ${ids.length} datos antes de continuar:` }),
    el('ul', { class: 'list-disc pl-5' }, ids.map((id) => el('li', {}, [el('a', { class: 'inline-flex min-h-12 items-center', text: LABELS[id], attrs: { href: `#${id}` } })]))),
  ]);
}

export function serverError(): HTMLElement | undefined {
  const s = state.server;
  if (!s) return undefined;
  const parts: Node[] = [el('p', { class: 'font-semibold', text: s.title }), el('p', { text: s.text })];
  if (s.login) parts.push(el('p', {}, [el('a', { class: 'inline-flex min-h-12 items-center', text: 'Iniciar sesión', attrs: { href: '/final/iniciar-sesion.html' } })]));
  return el('div', { class: `${NOTICE.error} mb-6 flex flex-col gap-2`, attrs: { id: 'server-error', tabindex: '-1', role: 'alert' } }, parts);
}

export function activatePrompt(a: RegisterActions): HTMLElement {
  // The informative note (blue, never mint): the question at the left and its action at the right (.act-box). xd
  const open = el('button', { class: 'inline-flex min-h-12 cursor-pointer items-center font-semibold text-current underline underline-offset-3', text: 'Active su cuenta', attrs: { type: 'button', id: 'activate-open' } });
  open.addEventListener('click', a.onActivateOpen);
  return el('div', { class: `${NOTICE.info} mb-6 flex flex-wrap items-center justify-between gap-x-4.5 gap-y-2` }, [
    el('p', { class: 'text-base', text: '¿Fue menor vinculado a un tutor y ya cumplió 18 años?' }),
    open,
  ]);
}
