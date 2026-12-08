// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// Draws the list page once (title, search, results area); the results area is redrawn for each search or page. xd
import { el } from '../../../ui/dom.js';
import { pager } from '../comun/paginas.js';
import { alertBox, readMore } from '../comun/piezas.js';
import { prescriptionList } from './components/prescription-list.js';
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
    const parts: HTMLElement[] = [el('p', { class: 'mb-2 text-ink-soft', text: countText(r.total), attrs: { id: 'recetas-total', tabindex: '-1' } }), prescriptionList(r.items)];
    const nav = pager(r, a.onPage);
    if (nav) parts.push(nav);
    return el('div', {}, parts);
  }
  const filtered = state.query !== '';
  return el('div', { class: 'py-6' }, [
    el('h2', { class: 'text-lg font-semibold', text: filtered ? 'Ninguna receta coincide' : 'Todavía no emite recetas' }),
    el('p', { class: 'text-ink-soft', text: filtered ? 'Revise lo que escribió.' : 'Se emiten al cerrar una consulta.' }),
  ]);
}

export const searching = (): HTMLElement => el('p', { class: 'py-6 text-ink-soft', text: 'Buscando…' });

/** A failed search or page: the server's message, focusable. xd */
export const failed = (text: string): HTMLElement => alertBox(text);

/** Draws the page and returns the results area, which main.ts redraws. xd */
export function render(main: HTMLElement, a: ListActions): HTMLElement {
  const area = el('div', {}, [results(a)]);
  const intro = readMore(
    'Todas las recetas que usted emitió, de la más reciente a la más antigua.',
    'Busque por nombre del paciente, folio de la receta o folio de la cita; no importan los acentos. El paciente la recibe impresa: no la ve en su portal.',
    'recetas-ayuda',
  );
  const search = searchForm({ query: state.query, onSearch: a.onSearch });
  main.replaceChildren(el('div', { class: 'mb-6' }, [el('h1', { class: 'text-2xl font-semibold', text: 'Recetas' }), intro]), search, area);
  return area;
}
