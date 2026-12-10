// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// Draws «Servicios»: filters, upcoming and past services of the account and its minors, and the chosen one's detail.
import type { SessionPatient } from '../../../shared/contract.js';
import { DOC_WRAP, COLS, FORM, TOP } from '../paciente-comun/look.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate } from '../ui/format.js';
import { icon } from '../ui/icon.js';
import { ACTION_PRIMARY } from '../ui/look-form.js';
import { COUNT, EMPTY, EMPTY_LINE, EMPTY_TITLE, ROWS, SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
import { detail } from './components/detail.js';
import { filters } from './components/filters.js';
import { row, type RowActions } from './components/row.js';
import { state, upcoming, visible, type Filters, type ServiceRow } from './state.js';

export interface ViewActions extends RowActions {
  onFilter: (key: keyof Filters, value: string) => void;
  onClear: () => void;
  onRetry: () => void;
}

const at = (r: ServiceRow): string => r.startAt ?? r.purchasedAt;

function group(title: string, list: ServiceRow[], chosen: ServiceRow | undefined, a: ViewActions): HTMLElement {
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: title }), el('ul', { class: ROWS }, list.map((r) => row(r, r === chosen, a)))]);
}

export function render(main: HTMLElement, people: SessionPatient[], a: ViewActions): void {
  const title = heading('Servicios', formatDate(new Date().toISOString()), 'portal');
  const buy = el('a', { class: ACTION_PRIMARY, text: 'Comprar servicios', attrs: { href: '/final/paciente/comprar-servicios.html' } });
  const head = el('div', { class: TOP }, [title, buy]);
  if (state.status === 'loading') return main.replaceChildren(head, message('loading', 'Cargando sus servicios…'));
  if (state.status === 'failed') return main.replaceChildren(head, message('error', `No se pudieron cargar sus servicios. ${state.error}`), button('Intentar de nuevo', a.onRetry));
  if (!state.rows.length) {
    return main.replaceChildren(el('div', { class: TOP }, [title]), el('div', { class: EMPTY }, [
      icon('calendar', { size: 28, class: 'text-ink-soft' }),
      el('h2', { class: EMPTY_TITLE, text: 'Aún no tiene servicios' }),
      el('p', { class: EMPTY_LINE, text: 'Aquí verá sus servicios próximos y anteriores, con su lugar, su técnico y su resultado.' }), buy,
    ]));
  }
  const vis = visible();
  const next = vis.filter(upcoming).sort((x, y) => at(x).localeCompare(at(y)));
  const past = vis.filter((r) => !upcoming(r)).sort((x, y) => at(y).localeCompare(at(x)));
  const chosen = vis.find((r) => r.key === state.selected) ?? next[0] ?? past[0];
  const top = el('div', { class: 'flex flex-col gap-3.5 pb-7' }, [
    filters(people.filter((p) => state.rows.some((r) => r.person === p)), a.onFilter),
    el('p', { class: COUNT, attrs: { role: 'status' }, text: `${vis.length} de ${state.rows.length} servicios` }),
  ]);
  const list: Node[] = [top];
  if (!vis.length) {
    list.push(el('div', { class: EMPTY }, [
      el('h2', { class: EMPTY_TITLE, text: 'No hay servicios con estos filtros' }), el('p', { class: EMPTY_LINE, text: 'Cambie la persona, la realización o las fechas.' }), button('Quitar filtros', a.onClear, false),
    ]));
  }
  if (next.length) list.push(group('Próximos', next, chosen, a));
  if (past.length) list.push(group('Anteriores', past, chosen, a));
  list.push(notice('info', ['Registre su llegada en recepción entre 15 minutos antes y 15 minutos después de la hora de cada servicio. Los servicios no se cancelan ni se reembolsan, como un medicamento.']));
  const columns: Node[] = [el('div', { class: FORM }, list)];
  if (chosen) columns.push(el('div', { class: DOC_WRAP }, [detail(chosen)]));
  main.replaceChildren(head, el('div', { class: COLS }, columns));
}
