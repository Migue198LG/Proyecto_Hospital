// Owner: team front-paciente (UI-P08). Other teams change this file only through a reviewed PR.
// Draws «Seguimiento de reembolsos»: the list by origin or the detail of one refund.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDateTime } from '../ui/format.js';
import { select } from '../ui/select.js';
import { detail } from './components/detail.js';
import { summary, summaryRow } from './components/summary.js';
import { FILTER, state } from './state.js';

export interface ViewActions {
  onOrigin: (value: string) => void;
  onOpen: (id: number) => void;
  onList: () => void;
  onRetry: () => void;
}

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

function list(a: ViewActions): HTMLElement[] {
  const all = state.records.refunds;
  const shown = all.filter((r) => state.origin === 'todos' || r.origin === state.origin);
  const rows = shown.map((r) => {
    const open = el('button', { class: LINK, text: 'Ver detalle', attrs: { type: 'button', 'aria-label': `Ver detalle de ${summary(r).title}` } });
    open.addEventListener('click', () => a.onOpen(r.refundId));
    return el('li', {}, [summaryRow(r, [open])]);
  });
  return [
    el('h2', { class: 'text-xl font-semibold', text: 'Sus reembolsos' }),
    el('div', { class: 'max-w-xs', attrs: { role: 'search', 'aria-label': 'Filtrar reembolsos' } }, [select({ id: 'f-origin', label: 'Origen', value: state.origin, options: FILTER, onChange: a.onOrigin })]),
    el('p', { class: 'text-sm text-ink-soft', text: `${shown.length} de ${all.length} ${all.length === 1 ? 'reembolso' : 'reembolsos'}` }),
    shown.length ? el('ul', {}, rows) : el('p', { class: 'text-ink-soft', text: 'No hay reembolsos con este origen.' }),
  ];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const head: Node[] = [
    el('a', { class: LINK, text: 'Volver a Citas', attrs: { href: '/final/paciente/citas.html' } }),
    heading('Seguimiento de reembolsos', formatDateTime(new Date().toISOString()), 'portal'),
  ];
  if (state.status === 'loading') return main.replaceChildren(...head, message('loading', 'Cargando sus reembolsos…'));
  if (state.status === 'failed') return main.replaceChildren(...head, message('error', `No se pudo cargar el seguimiento de sus reembolsos. ${state.error}`), button('Intentar de nuevo', a.onRetry));
  const all = state.records.refunds;
  let body: HTMLElement[];
  if (!all.length) {
    body = [
      el('h2', { class: 'text-xl font-semibold', text: 'No tiene reembolsos' }),
      el('p', { text: 'Aquí verá los reembolsos de las citas que usted cancele con anticipación, de las que cancele el médico y de las consultas incompletas en que pida reembolso.' }),
      el('a', { class: LINK, text: 'Ver mis citas', attrs: { href: '/final/paciente/citas.html' } }),
    ];
  } else {
    const chosen = all.find((r) => r.refundId === state.selected) ?? all[0];
    body = state.view === 'detail' && chosen ? detail(chosen, all.length > 1, a.onList) : list(a);
  }
  main.replaceChildren(el('div', { class: 'mx-auto flex max-w-3xl flex-col gap-4' }, [
    ...head,
    el('p', { class: 'rounded-md bg-mint-bg px-4 py-3', text: 'Reembolso de demostración académica: no se realiza ningún movimiento real.' }),
    ...body,
    el('p', { class: 'text-sm text-ink-soft', text: 'Los reembolsos se procesan en línea. No tiene que ir a caja.' }),
  ]));
}
