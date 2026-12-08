// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// Bitácora de citas: the search form and the results area; each search or page redraws only the results. xd
import { el } from '../../../ui/dom.js';
import { pager } from '../comun/paginas.js';
import { alertBox, readMore } from '../comun/piezas.js';
import { logList } from './components/log-list.js';
import { searchForm, type SearchActions } from './components/search-form.js';
import { state } from './state.js';

export interface LogActions extends SearchActions {
  onPage: (page: number) => void;
}

export interface LogAreas {
  form: HTMLElement;
  area: HTMLElement;
}

export const countText = (n: number): string => (n === 1 ? '1 movimiento.' : `${n} movimientos.`);

/** The rows of the current page with the pager, the empty state, or nothing before the first search. xd */
export function results(a: LogActions): HTMLElement {
  const r = state.result;
  if (!r) return el('div');
  if (!r.items.length) {
    return el('div', { class: 'py-6' }, [
      el('h2', { class: 'text-lg font-semibold', text: 'Sin movimientos', attrs: { id: 'bitacora-total', tabindex: '-1' } }),
      el('p', { class: 'text-ink-soft', text: 'Solo aparecen los pacientes que tienen o tuvieron cita con usted. Revise que el nombre esté completo, con sus apellidos, o el número.' }),
    ]);
  }
  const parts: HTMLElement[] = [
    el('p', { class: 'mb-2 text-ink-soft', text: countText(r.total), attrs: { id: 'bitacora-total', tabindex: '-1' } }),
    logList(r.items),
  ];
  const nav = pager(r, a.onPage);
  if (nav) parts.push(nav);
  return el('div', {}, parts);
}

export const searching = (): HTMLElement => el('p', { class: 'py-6 text-ink-soft', text: 'Buscando…' });

/** A failed search or page: the server's message, focusable. xd */
export const failed = (text: string): HTMLElement => alertBox(text);

/** Draws the page and returns the form and results areas, which main.ts redraws. xd */
export function render(main: HTMLElement, a: LogActions): LogAreas {
  const intro = readMore(
    'Cada cambio de estado de las citas de un paciente que tiene o tuvo cita con usted.',
    'Busque por el nombre completo o por el número de paciente. El diagnóstico solo aparece en sus propias consultas atendidas; en las demás se ve «—».',
    'bitacora-ayuda',
  );
  const form = el('div', {}, [searchForm(a)]);
  const area = el('div', {}, [results(a)]);
  main.replaceChildren(el('div', { class: 'mb-6' }, [el('h1', { class: 'text-2xl font-semibold', text: 'Bitácora de citas' }), intro]), form, area);
  return { form, area };
}
