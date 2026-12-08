// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// The actions above the prescription: «Descargar PDF para imprimir» (D-52), the way back, and the slot for a failed download. xd
import { el } from '../../../../ui/dom.js';
import { doctorPage } from '../../comun/reglas.js';

const BUTTON = 'inline-flex min-h-11 items-center rounded-md bg-mint px-4 py-2 font-medium text-white disabled:opacity-60';
const QUIET = 'inline-flex min-h-11 items-center rounded-md border border-line px-4 py-2 font-medium text-ink';

export interface PdfActions {
  root: HTMLElement;
  button: HTMLButtonElement;
  /** Where the page puts the alert of a failed download. xd */
  message: HTMLElement;
}

export function actions(): PdfActions {
  const button = el('button', { class: BUTTON, text: 'Descargar PDF para imprimir', attrs: { type: 'button' } });
  const back = el('a', { class: QUIET, text: 'Volver a Consultas', attrs: { href: doctorPage('consultas') } });
  const message = el('div');
  const root = el('div', { class: 'mb-6 print:hidden' }, [el('div', { class: 'flex flex-wrap gap-3' }, [button, back]), message]);
  return { root, button, message };
}
