// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «Su compra»: the services chosen, their hour and place, and the total, shared by the three purchase steps.
import { el } from '../ui/dom.js';
import { addHours } from '../ui/days.js';
import { formatDate, formatMoney, formatTime } from '../ui/format.js';
import type { ServiceLineDraft } from './draft.js';

/** «Martes 8 de diciembre de 2026, 9:00 p. m. a 10:00 p. m.» */
export const lineWhen = (startAt: string): string => `${formatDate(startAt)}, ${formatTime(startAt)} a ${formatTime(addHours(startAt, 1))}`;

const row = (k: string, v: string, todo = false): HTMLElement => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [
  el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: todo ? 'text-ink-soft' : 'font-medium', text: v }),
]);

export function purchaseSummary(personName: string, lines: ServiceLineDraft[], payLine: string, withHours: boolean): HTMLElement {
  const total = lines.reduce((t, l) => t + l.price, 0);
  const when = withHours
    ? lines.map((l) => row(l.name, l.startAt ? `${lineWhen(l.startAt)}, ${l.laboratory}` : 'Sin fecha ni horario todavía', !l.startAt))
    : [row('Fecha y horario', 'Pendiente (paso 2)', true)];
  const prices = lines.length ? lines.map((l) => row(l.name, formatMoney(l.price))) : [row('Servicios', 'Sin elegir', true)];
  return el('aside', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-5', attrs: { 'aria-label': 'Su compra' } }, [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-2' }, [el('h2', { class: 'text-xl font-semibold', text: 'Su compra' }), el('span', { class: 'text-sm text-ink-soft', text: 'Folio: se asigna al pagar' })]),
    el('dl', {}, [row('Paciente', personName), ...when]),
    el('dl', { attrs: { 'aria-label': 'Precios' } }, prices),
    el('p', { class: 'flex justify-between text-lg' }, [el('span', { text: 'Total' }), el('strong', { text: lines.length ? formatMoney(total) : 'Por calcular' })]),
    el('p', { class: 'text-sm', text: payLine }),
  ]);
}
