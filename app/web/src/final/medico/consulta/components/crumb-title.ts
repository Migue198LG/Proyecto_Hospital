// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The breadcrumb back to «Consultas» and the title of the consultation page. xd
import { el } from '../../../../ui/dom.js';
import { CRUMB_LINK } from '../../../../ui/look-list.js';
import { doctorPage } from '../../comun/reglas.js';
import { link } from '../../comun/piezas.js';

export function consultTitle(folio: string, title: string): HTMLElement {
  return el('div', { class: 'mb-4' }, [
    el('p', { class: 'text-sm text-ink-soft' }, [link('Consultas', doctorPage('consultas'), CRUMB_LINK), ` / ${folio}`]),
    el('h1', { class: 'mt-1 text-2xl font-semibold', text: title, attrs: { tabindex: '-1' } }),
  ]);
}
