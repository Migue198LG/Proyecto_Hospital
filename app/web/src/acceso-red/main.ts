// Owner: team front-acceso (UI-C03). Other teams change this file only through a reviewed PR.
// Entry point of «Solo desde la red del hospital» and «Su sesión terminó»: one message per case, and the way back.
import '../style.css';
import { INDEX, mountPublicFrame } from '../acceso-comun/frame.js';
import { button } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { CASES, currentCase } from './state.js';

const LOGIN = '/final/iniciar-sesion.html';
const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';
const { main } = mountPublicFrame();
const c = CASES[currentCase()];
document.title = `${c.title} · Hospital Callejas`;

// Retrying opens again the page that was refused; the server checks the network again there.
function retry(): void {
  const back = document.referrer && new URL(document.referrer).origin === location.origin ? document.referrer : LOGIN;
  location.assign(back);
}

const actions: HTMLElement[] = c.ended
  ? [el('a', { class: 'inline-flex min-h-11 items-center rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Iniciar sesión de nuevo', attrs: { href: LOGIN } })]
  : [button('Intentar de nuevo', retry), el('a', { class: LINK, text: 'Volver a iniciar sesión', attrs: { href: LOGIN } })];
actions.push(el('a', { class: LINK, text: 'Ir al inicio del hospital', attrs: { href: INDEX } }));

main.replaceChildren(el('div', { class: 'flex flex-col gap-4 rounded-lg border border-line-soft p-6' }, [
  el('h1', { class: 'text-2xl font-semibold', text: c.title }),
  el('p', { class: 'text-lg', text: c.text }),
  el('p', { class: 'text-ink-soft', text: c.help }),
  el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3 pt-2' }, actions),
]));
