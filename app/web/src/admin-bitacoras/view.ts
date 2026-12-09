// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// Draws «Bitácoras»: filters, the page of entries and the page buttons.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { emptyLine } from '../ui/list-row.js';
import { ACTS, COUNT, SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { filters, type FilterActions } from './components/filters.js';
import { LOG_NAMES } from './components/log-picker.js';
import { logTableOf } from './components/rows.js';
import { state } from './state.js';

export interface ViewActions extends FilterActions {
  onPage: (page: number) => void;
}

function results(a: ViewActions): HTMLElement[] {
  if (state.status === 'idle') return [message('empty', 'Elija la bitácora y presione «Consultar».')];
  if (state.status === 'loading') return [message('loading', 'Consultando…')];
  if (state.status === 'failed') return [message('error', state.error)];
  const l = state.loaded;
  if (!l || !l.page.total) return [emptyLine('No hay registros con esos filtros.', 'file-text')];
  const page = l.page;
  const pages = Math.max(1, Math.ceil(page.total / page.pageSize));
  const prev = button('Página anterior', () => a.onPage(page.page - 1), false);
  const next = button('Página siguiente', () => a.onPage(page.page + 1), false);
  prev.id = 'page-prev';
  next.id = 'page-next';
  prev.disabled = page.page <= 1;
  next.disabled = page.page >= pages;
  return [
    el('p', { class: COUNT, text: `${page.total} registro(s), página ${page.page} de ${pages}` }),
    logTableOf(l),
    el('div', { class: ACTS }, [prev, next]),
  ];
}

export function render(main: HTMLElement, a: ViewActions): void {
  main.replaceChildren(
    heading('Bitácoras', 'Solo lectura: nadie modifica ni borra un registro. La consulta de administración no se registra en la versión académica.', 'staff'),
    filters(a),
    // The canvas titles the results with the log's name; a ready page takes it from the loaded data, not the radio xd
    el('section', { class: SECTION, attrs: { 'aria-label': 'Resultados' } }, [el('h2', { class: SECTION_TITLE, text: LOG_NAMES[state.status === 'ready' ? (state.loaded?.kind ?? state.kind) : state.kind] }), ...results(a)]),
  );
}
