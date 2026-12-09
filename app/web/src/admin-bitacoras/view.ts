// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// Draws «Bitácoras»: filters, the page of entries and the page buttons.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { ACTS, EMPTY, EMPTY_LINE, ROWS, SECTION } from '../ui/look-list.js';
import { filters, type FilterActions } from './components/filters.js';
import { catalogRow, historyRow, statusRow } from './components/rows.js';
import { state } from './state.js';

export interface ViewActions extends FilterActions {
  onPage: (page: number) => void;
}

// Count line of 16 px; becomes COUNT from ui/ when it exists xd
const COUNT = 'text-base text-ink-soft';

function rows(): HTMLElement[] {
  const l = state.loaded;
  if (!l) return [];
  switch (l.kind) {
    case 'status': return l.page.items.map(statusRow);
    case 'history': return l.page.items.map(historyRow);
    case 'catalog': return l.page.items.map(catalogRow);
  }
}

function results(a: ViewActions): HTMLElement[] {
  if (state.status === 'idle') return [message('empty', 'Elija la bitácora y presione «Consultar».')];
  if (state.status === 'loading') return [message('loading', 'Consultando…')];
  if (state.status === 'failed') return [message('error', state.error)];
  const page = state.loaded?.page;
  if (!page || !page.total) return [el('div', { class: EMPTY }, [el('p', { class: EMPTY_LINE, text: 'No hay registros con esos filtros.' })])]; // Empty line; becomes emptyLine() from ui/ when it exists xd
  const pages = Math.max(1, Math.ceil(page.total / page.pageSize));
  const prev = button('Página anterior', () => a.onPage(page.page - 1), false);
  const next = button('Página siguiente', () => a.onPage(page.page + 1), false);
  prev.id = 'page-prev';
  next.id = 'page-next';
  prev.disabled = page.page <= 1;
  next.disabled = page.page >= pages;
  return [
    el('p', { class: COUNT, text: `${page.total} registro(s), página ${page.page} de ${pages}` }),
    el('ul', { class: `${ROWS} max-w-205` }, rows()),
    el('div', { class: ACTS }, [prev, next]),
  ];
}

export function render(main: HTMLElement, a: ViewActions): void {
  main.replaceChildren(
    heading('Bitácoras', 'Solo lectura: nadie modifica ni borra un registro. La consulta de administración no se registra en la versión académica.', 'staff'),
    filters(a),
    el('section', { class: SECTION, attrs: { 'aria-label': 'Resultados' } }, results(a)),
  );
}
