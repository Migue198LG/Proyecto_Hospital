// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Row pieces shared by Agenda, Consultas and Solicitudes: one appointment or one cancellation request, as a list item. xd
import type { DoctorCancellationRequestItem } from '../../../../../shared/contract.js';
import { el } from '../../../ui/dom.js';
import { formatDate, formatTime } from '../../../ui/format.js';
import { LINK_ROW } from '../../../ui/look-form.js';
import { listRow } from '../../../ui/list-row.js';
import { ROW_META, ROW_NAME, ROW_SELECTED } from '../../../ui/look-list.js';
import type { Appt } from './citas.js';
import { apptStatus, requestStatus } from './estado.js';
import { dateInSentence, nowIso, sameDay, timeRange } from './fechas.js';
import { link, statusLabel } from './piezas.js';
import { apptHref, consultationOpen, STATUS_PAID, deadline, prescriptionHref, recordOpen, started, toClose } from './reglas.js';
import { requestOf } from './solicitudes.js';

export interface ApptRowOptions {
  /** Marks the next consultation of the day («Siguiente»). xd */
  next?: boolean;
  /** Text of the next-consultation tag; «Siguiente» when omitted. xd */
  nextLabel?: string;
  /** Shows the full date above the time (week view, past lists); «Por cerrar» rows always show it. xd */
  date?: boolean;
  /**
   * Agenda mode: replaces the consultation and prescription links with «Ir a consultas» to this address (paid appointments only;
   * '' when Consultas cannot list the appointment) and keeps «Ver expediente», open 24 hours before a paid appointment (D-24). xd
   */
  goTo?: string;
  /** An «Iniciar consulta» button put in place of the «Ir a la consulta» link (Consultas, arrival registered). xd */
  start?: HTMLButtonElement;
  /** Marks the row the person was sent to: id `cita-<folio>`, selected background, focusable. xd */
  highlight?: boolean;
}

// Three columns from 641 px of the list (time, patient, end column), one column below (canvas .ag). xd
const APPT_ROW = 'grid grid-cols-1 items-start gap-x-5 gap-y-1.5 border-b border-line-soft py-3.5 @min-[641px]:grid-cols-[minmax(150px,210px)_minmax(0,1fr)_auto]';
// D-122 next consultation: blue band with a 4 px bar at the left (canvas li.is-next). xd
export const NEXT_BAND = 'rounded-md border-l-4 border-l-info bg-info-bg pr-3 pl-4';
// «Sin costo»: ink border, never a status color (canvas .free); «Siguiente»: blue-ruled tag on paper (canvas .next-tag). xd
const FREE_TAG = 'inline-flex w-fit items-center rounded-md border border-ink px-2 py-0.5 text-sm font-semibold text-ink';
export const NEXT_TAG = 'inline-flex w-fit items-center rounded-md border border-info-line bg-paper px-2 py-0.5 text-sm font-semibold text-info';
const meta = (text: string): HTMLElement => el('p', { class: ROW_META, text });
const rowLink = (text: string, href: string): HTMLAnchorElement => link(text, href, LINK_ROW);

/** Adds the canvas screen-reader suffix « de la cita de {patient}» to a row action. xd */
export function withPatient<T extends HTMLElement>(node: T, patient: string): T {
  node.append(el('span', { class: 'sr-only', text: ` de la cita de ${patient}` }));
  return node;
}

/** The links of an appointment: consultation, record, prescription and a pending cancellation request. xd */
export function apptActions(a: Appt, opts: ApptRowOptions = {}): HTMLAnchorElement[] {
  const out: HTMLAnchorElement[] = [];
  if (opts.goTo !== undefined) {
    if (opts.goTo && a.status === STATUS_PAID) out.push(rowLink('Ir a consultas', opts.goTo));
    if (recordOpen(a)) out.push(rowLink('Ver expediente', apptHref('expediente', a)));
  } else {
    if (consultationOpen(a) && !opts.start) out.push(rowLink(started(a) ? 'Continuar consulta' : 'Ir a la consulta', apptHref('consulta', a)));
    if (recordOpen(a)) out.push(rowLink('Ver expediente', apptHref('expediente', a)));
    if (a.state === 'closed') out.push(rowLink('Ver receta', prescriptionHref(a.folio)));
  }
  const r = requestOf(a.folio);
  if (r?.state === 'pending' && r.isOpen) out.push(rowLink('Cancelación solicitada', apptHref('solicitud', a)));
  return out;
}

/** «Cierre a más tardar 9:00 a. m. de hoy» or «… del jueves 5 de noviembre de 2026». xd */
export function closeBy(a: Appt): string {
  const limit = deadline(a);
  const when = sameDay(limit, nowIso()) ? 'de hoy' : `del ${dateInSentence(limit)}`;
  return `Cierre a más tardar ${formatTime(limit)} ${when}`;
}

/** The «Siguiente» and «Sin costo» tags of an appointment, or nothing when it has neither. xd */
export function apptTags(a: Appt, next: boolean, label = 'Siguiente'): HTMLElement | undefined {
  if (!next && !a.free) return undefined;
  return el('div', { class: 'flex flex-wrap items-center gap-2 pt-1' }, [
    ...(next ? [el('span', { class: NEXT_TAG, text: label })] : []),
    ...(a.free ? [el('span', { class: FREE_TAG, text: 'Sin costo' })] : []),
  ]);
}

/** One appointment: time (and date), patient, folio and room, tags, status and links. xd */
export function apptRow(a: Appt, opts: ApptRowOptions = {}): HTMLElement {
  const pending = toClose(a);
  const when: Node[] = [];
  if (opts.date || pending) when.push(el('span', { class: 'block', text: formatDate(a.start) }));
  when.push(el('span', { class: 'block', text: timeRange(a.start, a.end) }));
  const lines = [meta(`Folio ${a.folio}`)];
  if (a.room) lines.push(meta(a.room));
  const tags = apptTags(a, opts.next === true, opts.nextLabel);
  const end: Node[] = [statusLabel(apptStatus(a))];
  if (pending) end.push(el('p', { class: 'max-w-[38ch] text-sm text-amber @min-[641px]:text-right', text: closeBy(a) }));
  end.push(...(opts.start ? [opts.start] : []), ...apptActions(a, opts));
  const attrs: Record<string, string> = opts.highlight ? { id: `cita-${a.folio}`, tabindex: '-1' } : {};
  const look = opts.highlight ? ROW_SELECTED : opts.next ? NEXT_BAND : '';
  return el('li', { class: `${APPT_ROW} ${look}`.trim(), attrs }, [
    el('p', { class: 'pt-0.75 text-base font-medium' }, when),
    el('div', { class: 'min-w-0' }, [el('p', { class: ROW_NAME, text: a.patient }), ...lines, ...(tags ? [tags] : [])]),
    el('div', { class: 'flex flex-col items-start gap-1.5 @min-[641px]:items-end' }, end),
  ]);
}

/** One cancellation request: patient, appointment date and time, folio, reason, state and a link to its page. xd */
export function requestRow(r: DoctorCancellationRequestItem, href: string): HTMLElement {
  return listRow(
    r.patient,
    [`${formatDate(r.startAt)}, ${formatTime(r.startAt)}`, `Folio ${r.folio}`, `Motivo: ${r.reason}`],
    [statusLabel(requestStatus(r)), withPatient(rowLink('Ver solicitud', href), r.patient)],
  );
}
