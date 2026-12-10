// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// The actions under the prescription: «Descargar PDF para imprimir» (D-52), the way back, and the slot for a failed download. xd
import { el } from '../../../../ui/dom.js';
import { ACTION_PRIMARY, ACTION_QUIET } from '../../../../ui/look-form.js';
import { ACTS } from '../../../../ui/look-list.js';
import { doctorPage } from '../../comun/reglas.js';

export interface PdfActions {
  root: HTMLElement;
  button: HTMLButtonElement;
  /** Where the page puts the alert of a failed download. xd */
  message: HTMLElement;
}

export function actions(): PdfActions {
  const button = el('button', { class: ACTION_PRIMARY, text: 'Descargar PDF para imprimir', attrs: { type: 'button' } });
  const back = el('a', { class: ACTION_QUIET, text: 'Volver a Consultas', attrs: { href: doctorPage('consultas') } });
  const message = el('div');
  const root = el('div', { class: 'flex flex-col gap-3 print:hidden' }, [el('div', { class: ACTS }, [button, back]), message]);
  return { root, button, message };
}
