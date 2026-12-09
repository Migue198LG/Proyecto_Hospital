// Owner: team front-paciente (UI-P08). Other teams change this file only through a reviewed PR.
// Draws «Seguimiento de reembolsos»: the list by origin or the detail of one refund.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { icon } from '../ui/icon.js';
import { formatDateTime } from '../ui/format.js';
import { linkButton } from '../ui/list-row.js';
import { LINK_ACTION } from '../ui/look-form.js';
import { EMPTY, EMPTY_LINE, EMPTY_TITLE, FILTER_FIELD, ROWS, SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
import { select } from '../ui/select.js';
import { BACK, TOP } from '../paciente-comun/look.js';
import { detail } from './components/detail.js';
import { summary, summaryRow } from './components/summary.js';
import { FILTER, state } from './state.js';

export interface ViewActions {
  onOrigin: (value: string) => void;
  onOpen: (id: number) => void;
  onList: () => void;
  onRetry: () => void;
}

function list(a: ViewActions): HTMLElement[] {
  const all = state.records.refunds;
  const shown = all.filter((r) => state.origin === 'todos' || r.origin === state.origin);
  const rows = shown.map((r) => {
    const open = linkButton('Ver detalle', () => a.onOpen(r.refundId));
    open.setAttribute('aria-label', `Ver detalle de ${summary(r).title}`);
    return el('li', {}, [summaryRow(r, [open])]);
  });
  return [el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: 'Sus reembolsos' }),
    el('div', { class: FILTER_FIELD, attrs: { role: 'search', 'aria-label': 'Filtrar reembolsos' } }, [select({ id: 'f-origin', label: 'Origen', value: state.origin, options: FILTER, onChange: a.onOrigin })]),
    el('p', { class: 'text-base text-ink-soft', text: `${shown.length} de ${all.length} ${all.length === 1 ? 'reembolso' : 'reembolsos'}` }),
    shown.length ? el('ul', { class: ROWS }, rows) : el('p', { class: 'text-sm text-ink-soft', text: 'No hay reembolsos con este origen.' }),
  ])];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const head: Node[] = [
    el('a', { class: BACK, text: 'Volver a Citas', attrs: { href: '/final/paciente/citas.html' } }),
    el('div', { class: TOP }, [heading('Seguimiento de reembolsos', formatDateTime(new Date().toISOString()), 'portal')]),
  ];
  if (state.status === 'loading') return main.replaceChildren(...head, message('loading', 'Cargando sus reembolsos…'));
  if (state.status === 'failed') return main.replaceChildren(...head, message('error', `No se pudo cargar el seguimiento de sus reembolsos. ${state.error}`), button('Intentar de nuevo', a.onRetry));
  const all = state.records.refunds;
  let body: HTMLElement[];
  if (!all.length) {
    body = [el('div', { class: EMPTY }, [
      icon('credit-card', { size: 28, class: 'text-ink-soft' }),
      el('h2', { class: EMPTY_TITLE, text: 'No tiene reembolsos' }),
      el('p', { class: EMPTY_LINE, text: 'Aquí verá los reembolsos de las citas que usted cancele con anticipación, de las que cancele el médico y de las consultas incompletas en que pida reembolso.' }),
      el('a', { class: LINK_ACTION, text: 'Ver mis citas', attrs: { href: '/final/paciente/citas.html' } }),
    ])];
  } else {
    const chosen = all.find((r) => r.refundId === state.selected) ?? all[0];
    body = state.view === 'detail' && chosen ? detail(chosen, all.length > 1, a.onList) : list(a);
  }
  main.replaceChildren(el('div', { class: '@container flex max-w-225 flex-col gap-5' }, [
    ...head,
    notice('info', ['Reembolso de demostración académica: no se realiza ningún movimiento real.']),
    ...body,
    el('p', { class: 'text-sm text-ink-soft', text: 'Los reembolsos se procesan en línea. No tiene que ir a caja.' }),
  ]));
}
