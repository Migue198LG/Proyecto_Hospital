// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// Draws the list page once (title, search, results area); the results area is redrawn for each search or page. xd
import { el } from '../../../ui/dom.js';
import { message } from '../../../ui/controls.js';
import { icon } from '../../../ui/icon.js';
import { COUNT, EMPTY, EMPTY_LINE, EMPTY_TITLE, LOADING, SECTION } from '../../../ui/look-list.js';
import { TITLE_STAFF } from '../../../ui/look-frame.js';
import { pager } from '../comun/paginas.js';
import { readMore } from '../comun/piezas.js';
import { prescriptionTable } from './components/prescription-list.js';
import { searchForm } from './components/search-form.js';
import { state } from './state.js';

export interface ListActions {
  onSearch: (text: string) => void;
  onPage: (page: number) => void;
}

export const countText = (n: number): string => (n === 1 ? '1 receta.' : `${n} recetas.`);

/** The rows of the current page with the pager, or the empty state. xd */
export function results(a: ListActions): HTMLElement {
  const r = state.result;
  if (r && r.items.length) {
    const parts: HTMLElement[] = [el('p', { class: COUNT, text: countText(r.total), attrs: { id: 'recetas-total', tabindex: '-1' } }), prescriptionTable(r.items)];
    const nav = pager(r, a.onPage);
    if (nav) parts.push(nav);
    return el('div', { class: 'flex flex-col gap-3.5' }, parts);
  }
  const filtered = state.query !== '';
  return el('div', { class: EMPTY }, [
    ...(filtered ? [] : [icon('file-text', { size: 28, class: 'text-ink-soft' })]),
    el('h2', { class: EMPTY_TITLE, text: filtered ? 'Ninguna receta coincide' : 'Aún no ha emitido recetas' }),
    el('p', { class: EMPTY_LINE, text: filtered ? 'Revise lo que escribió.' : 'Se emiten al cerrar una consulta.' }),
  ]);
}

export const searching = (): HTMLElement => el('p', { class: LOADING, text: 'Buscando…' });

/** A failed search or page: the server's message, focusable. xd */
export const failed = (text: string): HTMLElement => message('error', text);

/** Draws the page and returns the results area, which main.ts redraws. xd */
export function render(main: HTMLElement, a: ListActions): HTMLElement {
  const area = el('div', {}, [results(a)]);
  const intro = readMore(
    'Todas las recetas que usted emitió, de la más reciente a la más antigua.',
    'Busque por nombre del paciente, folio de la receta o folio de la cita; no importan los acentos. El paciente la recibe impresa: no la ve en su portal.',
    'recetas-ayuda',
  );
  const search = searchForm({ query: state.query, onSearch: a.onSearch });
  const section = el('section', { class: SECTION, attrs: { 'aria-labelledby': 'recetas-historial' } }, [
    el('h2', { class: 'sr-only', text: 'Historial de recetas', attrs: { id: 'recetas-historial' } }),
    area,
  ]);
  main.replaceChildren(el('div', {}, [el('h1', { class: TITLE_STAFF, text: 'Recetas' }), intro]), search, section);
  return area;
}
