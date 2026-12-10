// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «Su compra»: the services chosen, their hour and place, and the total, shared by the three purchase steps.
import { el } from '../ui/dom.js';
import { addHours } from '../ui/days.js';
import { formatDate, formatMoney, formatTime } from '../ui/format.js';
import { DD_SUMMARY, DL_SUMMARY, DT_SUMMARY } from '../ui/look-list.js';
import type { ServiceLineDraft } from './draft.js';

/** «Martes 8 de diciembre de 2026, 9:00 p. m. a 10:00 p. m.» */
export const lineWhen = (startAt: string): string => `${formatDate(startAt)}, ${formatTime(startAt)} a ${formatTime(addHours(startAt, 1))}`;

export interface PanelProps {
  label: string;
  meta: string;
  strongMeta: boolean;
  /** Label, value and whether the value is a pending one (grey). xd */
  details: [string, string, boolean?][];
  prices: [string, string, boolean?][];
  totalLabel: string;
  total: string;
  payLine: string;
}

const DD_TODO = 'min-w-0 text-right text-ink-soft';

const rowOf = (k: string, v: string, dtClass: string, ddClass: string): HTMLElement =>
  el('div', { class: DL_SUMMARY }, [el('dt', { class: dtClass, text: k }), el('dd', { class: ddClass, text: v })]);

/** The «Su compra» panel: no box, a 2 px line under its head, thin lines between rows and a large total. xd */
export function purchasePanel(o: PanelProps): HTMLElement {
  const meta = el('span', { class: o.strongMeta ? 'text-base font-semibold text-ink' : 'text-sm text-ink-soft', text: o.meta });
  return el('aside', { class: 'flex flex-col text-base', attrs: { 'aria-label': o.label } }, [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-3 border-b-2 border-ink pb-2' }, [el('h2', { class: 'text-xl font-semibold', text: o.label }), meta]),
    el('dl', {}, o.details.map(([k, v, todo]) => rowOf(k, v, DT_SUMMARY, todo ? DD_TODO : DD_SUMMARY))),
    el('dl', { attrs: { 'aria-label': 'Precios' } }, o.prices.map(([k, v, todo]) => rowOf(k, v, 'min-w-0 flex-auto text-ink-soft', todo ? 'whitespace-nowrap text-ink-soft' : 'whitespace-nowrap font-medium'))),
    el('p', { class: 'flex items-baseline justify-between pt-2.5 pb-0.5' }, [el('span', { class: 'font-medium', text: o.totalLabel }), el('span', { class: 'text-2xl font-semibold', text: o.total })]),
    el('p', { class: 'mt-1.5 text-base', text: o.payLine }),
  ]);
}

export function purchaseSummary(personName: string, lines: ServiceLineDraft[], payLine: string, withHours: boolean): HTMLElement {
  const total = lines.reduce((t, l) => t + l.price, 0);
  const when: [string, string, boolean?][] = withHours
    ? lines.map((l) => [l.name, l.startAt ? `${lineWhen(l.startAt)}, ${l.laboratory}` : 'Sin fecha ni horario todavía', !l.startAt])
    : [['Fecha y horario', 'Pendiente (paso 2)', true]];
  const prices: [string, string, boolean?][] = lines.length ? lines.map((l) => [l.name, formatMoney(l.price)]) : [['Servicios', 'Sin elegir', true]];
  return purchasePanel({
    label: 'Su compra', meta: 'Folio: se asigna al pagar', strongMeta: false, details: [['Paciente', personName], ...when], prices,
    totalLabel: 'Total', total: lines.length ? formatMoney(total) : 'Por calcular', payLine,
  });
}
