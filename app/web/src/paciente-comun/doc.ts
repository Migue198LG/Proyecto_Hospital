// Owner: team front-paciente (UI-P01–UI-P13). Other teams change this file only through a reviewed PR.
// «Su cita» panel of the patient portal: no box, a 2 px line under its head, thin lines between rows and a large total. xd
import { el } from '../ui/dom.js';
import { DD_SUMMARY, DL_SUMMARY, DT_SUMMARY } from '../ui/look-list.js';

export interface DocProps {
  label: string;
  title: string;
  /** When given, the aside is named by the h2 (which takes this id and can take the focus). xd */
  titleId?: string;
  meta?: string;
  folio?: string;
  /** Label, value (undefined shows «Sin elegir») and whether the value is a folio or a line de captura. xd */
  rows: [string, string | undefined, boolean?][];
  sum?: [string, string];
  payLine?: string;
}

const HEAD = 'flex flex-wrap items-baseline justify-between gap-3 border-b-2 border-ink pb-2';
const DD_WIDE = `${DD_SUMMARY} tracking-[0.04em]`;

function head(o: DocProps): HTMLElement {
  const attrs: Record<string, string> = o.titleId ? { id: o.titleId, tabindex: '-1' } : {};
  const parts: Node[] = [el('h2', { class: 'text-xl font-semibold', text: o.title, attrs })];
  if (o.meta) parts.push(el('span', { class: 'text-sm text-ink-soft', text: o.meta }));
  if (o.folio) parts.push(el('span', { class: 'text-base font-semibold text-ink', text: o.folio }));
  return el('div', { class: HEAD }, parts);
}

function rowOf([name, value, wide]: [string, string | undefined, boolean?]): HTMLElement {
  const dd = value === undefined ? 'min-w-0 text-right text-ink-soft' : wide ? DD_WIDE : DD_SUMMARY;
  return el('div', { class: DL_SUMMARY }, [el('dt', { class: DT_SUMMARY, text: name }), el('dd', { class: dd, text: value ?? 'Sin elegir' })]);
}

export function docAside(o: DocProps, extra: Node[]): HTMLElement {
  const parts: Node[] = [head(o), el('dl', {}, o.rows.map(rowOf))];
  if (o.sum) {
    parts.push(el('p', { class: 'flex items-baseline justify-between pt-2.5 pb-0.5' }, [
      el('span', { class: 'font-medium', text: o.sum[0] }), el('strong', { class: 'text-2xl font-semibold', text: o.sum[1] }),
    ]));
  }
  if (o.payLine) parts.push(el('p', { class: 'mt-1.5 text-base', text: o.payLine }));
  const attrs: Record<string, string> = o.titleId ? { 'aria-labelledby': o.titleId } : { 'aria-label': o.label };
  return el('aside', { class: 'flex flex-col text-base', attrs }, [...parts, ...extra]);
}
