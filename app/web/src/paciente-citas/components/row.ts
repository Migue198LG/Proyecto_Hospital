// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// One appointment of the list, with its status and the actions it allows.
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import { LINK_ACTION } from '../../ui/look-form.js';
import { R_TAG, ROW, ROW_END, ROW_META, ROW_NAME, ROW_SELECTED } from '../../ui/look-list.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { statusLabel } from '../../paciente-comun/texts.js';
import { caseOf, refundOf, replacementOf, upcoming } from '../state.js';
import { freeKind } from '../../paciente-comun/free.js';
import { caseLine, extraLine } from './case-line.js';

// The end column and the row, in whole strings: the chosen row has a light mint fill. xd
const END = `${ROW_END} @min-[521px]:max-w-80`;
const ROW_PLAIN = `${ROW} px-3`;
const ROW_CHOSEN = `${ROW} ${ROW_SELECTED}`;

export interface RowActions {
  onSelect: (folio: string) => void;
  onOriginal: (folio: string) => void;
}

const link = (text: string, href: string, label: string): HTMLElement => el('a', { class: LINK_ACTION, text, attrs: { href, 'aria-label': label } });

function actions(a: Appointment, selected: boolean, r: RowActions): HTMLElement {
  const see = el('button', { class: LINK_ACTION, text: 'Ver detalle', attrs: { type: 'button', id: `see-${a.folio}`, 'aria-pressed': String(selected), 'aria-label': `Ver detalle de la cita ${a.folio}` } });
  see.addEventListener('click', () => r.onSelect(a.folio));
  const list: HTMLElement[] = [see];
  const origin = a.freeOrigin;
  if (origin) {
    const b = el('button', { class: LINK_ACTION, text: 'Ver cita original', attrs: { type: 'button', 'aria-label': `Ver cita original ${origin.folio}` } });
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
  return el('div', { class: 'flex flex-wrap gap-x-5 @min-[521px]:justify-end' }, list);
}

export function row(a: Appointment, selected: boolean, r: RowActions): HTMLElement {
  const kid = !a.person.isOwn;
  const meta = (text: string): HTMLElement => el('p', { class: ROW_META, text });
  const left: Node[] = [
    el('p', { class: ROW_NAME, text: `${a.specialty} con ${a.doctor}` }),
    meta(`${formatDate(a.startAt)}, ${formatTime(a.startAt)} a ${formatTime(a.endAt)}`),
    meta(`${a.person.name}${kid ? ', menor a su cargo' : ''}${a.freeOrigin ? `, cita de ${freeKind(a)} sin costo` : ''}. Folio ${a.folio}`),
  ];
  if (a.freeOrigin) left.push(meta(`Ligada a la cita original ${a.freeOrigin.folio}.`));
  if (kid && upcoming(a)) left.push(meta('Puede cancelar las citas de su menor con las mismas reglas que las suyas.'));
  const c = caseOf(a.folio);
  if (c) left.push(meta(caseLine(c.item)));
  const end: Node[] = [statusLabel(a)];
  if (a.statusNo === 8) end.push(el('span', { class: R_TAG, text: 'Consulta incompleta' }));
  // One tag as in the canvas: the follow-up says its origin aloud; «Sin costo» is hidden where the status chip already says it. xd
  const origin = a.freeOrigin;
  if (origin?.reason === 'incomplete_consultation') end.push(el('span', { class: `${R_TAG} max-[380px]:whitespace-normal`, text: 'Seguimiento de consulta incompleta' }));
  else if (origin && a.statusNo !== 2) end.push(el('span', { class: R_TAG, text: 'Sin costo', attrs: { 'aria-hidden': 'true' } }));
  const extra = extraLine(a);
  if (extra) end.push(el('p', { class: extra.late ? 'text-sm font-medium text-amber @min-[521px]:text-right' : 'text-sm text-ink-soft @min-[521px]:text-right', text: extra.text }));
  end.push(actions(a, selected, r));
  return el('li', { class: selected ? ROW_CHOSEN : ROW_PLAIN }, [el('div', { class: 'min-w-0' }, left), el('div', { class: END }, end)]);
}
