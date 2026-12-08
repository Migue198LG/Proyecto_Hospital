// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Boxes above the form: the error summary, the server's refusal, and the way to «Active su cuenta» (D-68).
import { el } from '../../ui/dom.js';
import type { RegisterActions } from '../actions.js';
import { LABELS, state, type FieldId } from '../state.js';

const ORDER: FieldId[] = ['name', 'day', 'curp', 'email', 'password', 'password2', 'height', 'weight'];

export function summary(): HTMLElement | undefined {
  const ids = ORDER.filter((id) => state.errors[id]);
  if (!state.summary || !ids.length) return undefined;
  return el('div', { class: 'rounded-md border border-error px-4 py-3 text-error', attrs: { id: 'summary', tabindex: '-1', role: 'alert' } }, [
    el('p', { class: 'font-semibold', text: ids.length === 1 ? 'Revise 1 dato antes de continuar:' : `Revise ${ids.length} datos antes de continuar:` }),
    el('ul', { class: 'mt-1 list-disc pl-6' }, ids.map((id) => el('li', {}, [el('a', { class: 'underline underline-offset-4', text: LABELS[id], attrs: { href: `#${id}` } })]))),
  ]);
}

export function serverError(): HTMLElement | undefined {
  const s = state.server;
  if (!s) return undefined;
  const parts: Node[] = [el('p', { class: 'font-semibold', text: s.title }), el('p', { text: s.text })];
  if (s.login) parts.push(el('p', {}, [el('a', { class: 'underline underline-offset-4', text: 'Iniciar sesión', attrs: { href: '/final/iniciar-sesion.html' } })]));
  return el('div', { class: 'flex flex-col gap-1 rounded-md border border-error px-4 py-3 text-error', attrs: { id: 'server-error', tabindex: '-1', role: 'alert' } }, parts);
}

export function activatePrompt(a: RegisterActions): HTMLElement {
  const open = el('button', { class: 'min-h-11 font-medium text-mint underline underline-offset-4', text: 'Active su cuenta', attrs: { type: 'button', id: 'activate-open' } });
  open.addEventListener('click', a.onActivateOpen);
  return el('div', { class: 'flex flex-wrap items-center gap-x-3 rounded-md bg-mint-bg px-4 py-2' }, [
    el('p', { text: '¿Fue menor vinculado a un tutor y ya cumplió 18 años?' }),
    open,
  ]);
}
