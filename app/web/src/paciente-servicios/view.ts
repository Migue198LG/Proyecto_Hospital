// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// Draws «Servicios»: filters, upcoming and past services of the account and its minors, and the chosen one's detail.
import type { SessionPatient } from '../../../shared/contract.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate } from '../ui/format.js';
import { detail } from './components/detail.js';
import { filters } from './components/filters.js';
import { row, type RowActions } from './components/row.js';
import { state, upcoming, visible, type Filters, type ServiceRow } from './state.js';

const BUY = 'inline-flex min-h-11 items-center self-start rounded-md bg-mint px-4 py-2 font-medium text-white';

export interface ViewActions extends RowActions {
  onFilter: (key: keyof Filters, value: string) => void;
  onClear: () => void;
  onRetry: () => void;
}

const at = (r: ServiceRow): string => r.startAt ?? r.purchasedAt;

function group(title: string, list: ServiceRow[], chosen: ServiceRow | undefined, a: ViewActions): HTMLElement {
  return el('section', { class: 'flex flex-col gap-1' }, [el('h2', { class: 'text-xl font-semibold', text: title }), el('ul', {}, list.map((r) => row(r, r === chosen, a)))]);
}

export function render(main: HTMLElement, people: SessionPatient[], a: ViewActions): void {
  const buy = el('a', { class: BUY, text: 'Comprar servicios', attrs: { href: '/final/paciente/comprar-servicios.html' } });
  const head = el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [heading('Servicios', formatDate(new Date().toISOString()), 'portal'), buy]);
  if (state.status === 'loading') return main.replaceChildren(head, message('loading', 'Cargando sus servicios…'));
  if (state.status === 'failed') return main.replaceChildren(head, message('error', `No se pudieron cargar sus servicios. ${state.error}`), button('Intentar de nuevo', a.onRetry));
  if (!state.rows.length) {
    return main.replaceChildren(heading('Servicios', formatDate(new Date().toISOString()), 'portal'), el('div', { class: 'flex flex-col gap-3' }, [
      el('h2', { class: 'text-xl font-semibold', text: 'Aún no tiene servicios' }),
      el('p', { text: 'Aquí verá sus servicios próximos y anteriores, con su lugar, su técnico y su resultado.' }), buy,
    ]));
  }
  const vis = visible();
  const next = vis.filter(upcoming).sort((x, y) => at(x).localeCompare(at(y)));
  const past = vis.filter((r) => !upcoming(r)).sort((x, y) => at(y).localeCompare(at(x)));
  const chosen = vis.find((r) => r.key === state.selected) ?? next[0] ?? past[0];
  const list: Node[] = [filters(people.filter((p) => state.rows.some((r) => r.person === p)), a.onFilter), el('p', { class: 'text-sm text-ink-soft', attrs: { role: 'status' }, text: `${vis.length} de ${state.rows.length} servicios` })];
  if (!vis.length) {
    list.push(el('div', { class: 'flex flex-col gap-2' }, [
      el('h2', { class: 'text-lg font-semibold', text: 'No hay servicios con estos filtros' }), el('p', { text: 'Cambie la persona, la realización o las fechas.' }), button('Quitar filtros', a.onClear, false),
    ]));
  }
  if (next.length) list.push(group('Próximos', next, chosen, a));
  if (past.length) list.push(group('Anteriores', past, chosen, a));
  list.push(el('p', { class: 'rounded-md bg-mint-bg px-4 py-3 text-sm', text: 'Registre su llegada en recepción entre 15 minutos antes y 15 minutos después de la hora de cada servicio. Los servicios no se cancelan ni se reembolsan, como un medicamento.' }));
  const columns: Node[] = [el('div', { class: 'flex min-w-0 flex-col gap-4' }, list)];
  if (chosen) columns.push(detail(chosen));
  main.replaceChildren(head, el('div', { class: 'grid items-start gap-6 lg:grid-cols-[minmax(0,1fr)_22rem]' }, columns));
}
