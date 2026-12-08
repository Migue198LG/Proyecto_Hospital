// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// One appointment of the list, with its status and the actions it allows.
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { statusClass, statusText } from '../../paciente-comun/texts.js';
import { caseOf, refundOf, replacementOf, upcoming } from '../state.js';
import { caseLine, extraLine } from './case-line.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export interface RowActions {
  onSelect: (folio: string) => void;
  onOriginal: (folio: string) => void;
}

const link = (text: string, href: string, label: string): HTMLElement => el('a', { class: LINK, text, attrs: { href, 'aria-label': label } });

function actions(a: Appointment, selected: boolean, r: RowActions): HTMLElement {
  const see = el('button', { class: LINK, text: 'Ver detalle', attrs: { type: 'button', id: `see-${a.folio}`, 'aria-pressed': String(selected), 'aria-label': `Ver detalle de la cita ${a.folio}` } });
  see.addEventListener('click', () => r.onSelect(a.folio));
  const list: HTMLElement[] = [see];
  const origin = a.freeOrigin;
  if (origin) {
    const b = el('button', { class: LINK, text: 'Ver cita original', attrs: { type: 'button', 'aria-label': `Ver cita original ${origin.folio}` } });
    b.addEventListener('click', () => r.onOriginal(origin.folio));
    list.push(b);
  }
  const f = encodeURIComponent(a.folio);
  if (a.statusNo === 1) list.push(link('Pagar en línea', `/final/paciente/agendar-comprobante.html?folio=${f}`, `Pagar en línea la cita ${a.folio}`));
  if (upcoming(a) && Date.parse(a.startAt) > Date.now()) list.push(link('Cancelar cita', `/final/paciente/cancelar.html?folio=${f}`, `Cancelar cita ${a.folio}`));
  if (replacementOf(a.folio)) list.push(link('Agendar reposición sin costo', `/final/paciente/agendar.html?caso=${f}`, `Agendar reposición sin costo de la cita ${a.folio}`));
  if (caseOf(a.folio)) list.push(link('Ver caso', `/final/paciente/consulta-incompleta.html?caso=${f}`, `Ver caso de la cita ${a.folio}`));
  const refund = refundOf(a.folio);
  if (refund) list.push(link('Seguimiento del reembolso', `/final/paciente/reembolsos.html?id=${refund.refundId}`, `Seguimiento del reembolso de la cita ${a.folio}`));
  return el('div', { class: 'flex flex-wrap gap-x-4' }, list);
}

export function row(a: Appointment, selected: boolean, r: RowActions): HTMLElement {
  const kid = !a.person.isOwn;
  const meta = (text: string): HTMLElement => el('p', { class: 'text-sm text-ink-soft', text });
  const parts: Node[] = [
    el('p', { class: 'font-semibold', text: `${a.specialty} con ${a.doctor}` }),
    meta(`${formatDate(a.startAt)}, ${formatTime(a.startAt)} a ${formatTime(a.endAt)}`),
    meta(`${a.person.name}${kid ? ', menor a su cargo' : ''}${a.freeOrigin ? ', cita de seguimiento sin costo' : ''}. Folio ${a.folio}`),
  ];
  if (a.freeOrigin) parts.push(meta(`Ligada a la cita original ${a.freeOrigin.folio}.`));
  if (kid && upcoming(a)) parts.push(meta('Puede cancelar las citas de su menor con las mismas reglas que las suyas.'));
  const c = caseOf(a.folio);
  if (c) parts.push(meta(caseLine(c.item)));
  parts.push(el('p', { class: `text-sm font-medium ${statusClass(a)}`, text: statusText(a) }));
  if (a.statusNo === 8) parts.push(meta('Consulta incompleta'));
  const extra = extraLine(a);
  if (extra) parts.push(el('p', { class: `text-sm ${extra.late ? 'text-amber' : 'text-ink-soft'}`, text: extra.text }));
  parts.push(actions(a, selected, r));
  return el('li', { class: `flex flex-col gap-1 border-l-4 py-3 pl-3 ${selected ? 'border-mint bg-mint-bg' : 'border-transparent'}` }, parts);
}
