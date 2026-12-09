// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Row pieces shared by Agenda, Consultas and Solicitudes: one appointment or one cancellation request, as a list item. xd
import type { DoctorCancellationRequestItem } from '../../../../../shared/contract.js';
import { el } from '../../../ui/dom.js';
import { formatDate, formatTime } from '../../../ui/format.js';
import { LINK_ROW } from '../../../ui/look-form.js';
import { R_TAG, ROW_SELECTED } from '../../../ui/look-list.js';
import type { Appt } from './citas.js';
import { apptStatus, requestStatus } from './estado.js';
import { dateInSentence, nowIso, sameDay, timeRange } from './fechas.js';
import { link, statusLabel } from './piezas.js';
import { apptHref, consultationOpen, STATUS_PAID, deadline, prescriptionHref, recordOpen, started, toClose } from './reglas.js';
import { requestOf } from './solicitudes.js';

export interface ApptRowOptions {
  /** Marks the next consultation of the day («Siguiente»). xd */
  next?: boolean;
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

// Stacked on narrow screens so the status column never squeezes the patient's name to one word per line. xd
const ROW = 'flex flex-col gap-3 border-b border-line-soft py-3.5 sm:flex-row sm:items-start sm:justify-between';
// «Siguiente» keeps its quiet text (owner decision pending); «Sin costo» is a neutral tag, never mint. xd
const tag = (text: string): HTMLElement => el('span', { class: 'ml-2 text-sm text-ink-soft', text });
const freeTag = (): HTMLElement => el('span', { class: `ml-2 ${R_TAG}`, text: 'Sin costo' });
const meta = (text: string): HTMLElement => el('p', { class: 'text-sm text-ink-soft', text });
const rowLink = (text: string, href: string): HTMLAnchorElement => link(text, href, LINK_ROW);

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

// «Cierre a más tardar 9:00 a. m. de hoy» or «… del jueves 5 de noviembre de 2026». xd
function closeBy(a: Appt): string {
  const limit = deadline(a);
  const when = sameDay(limit, nowIso()) ? 'de hoy' : `del ${dateInSentence(limit)}`;
  return `Cierre a más tardar ${formatTime(limit)} ${when}`;
}

/** One appointment: time (and date), patient with tags, folio and room, status and links. xd */
export function apptRow(a: Appt, opts: ApptRowOptions = {}): HTMLElement {
  const pending = toClose(a);
  const when: Node[] = [];
  if (opts.date || pending) when.push(el('span', { class: 'block', text: formatDate(a.start) }));
  when.push(el('span', { class: 'block', text: timeRange(a.start, a.end) }));
  const name = el('p', { class: 'text-md font-medium', text: a.patient });
  if (opts.next) name.append(tag('Siguiente'));
  if (a.free) name.append(freeTag());
  const lines = [meta(`Folio ${a.folio}`)];
  if (a.room) lines.push(meta(a.room));
  if (pending) lines.push(el('p', { class: 'text-sm text-amber', text: closeBy(a) }));
  const actions: HTMLElement[] = [...(opts.start ? [opts.start] : []), ...apptActions(a, opts)];
  const attrs: Record<string, string> = opts.highlight ? { id: `cita-${a.folio}`, tabindex: '-1' } : {};
  return el('li', { class: opts.highlight ? `${ROW} ${ROW_SELECTED}` : ROW, attrs }, [
    el('div', { class: 'min-w-0 flex-1' }, [el('p', { class: 'text-sm text-ink-soft' }, when), name, ...lines]),
    el('div', { class: 'flex flex-col items-start gap-1 sm:items-end' }, [statusLabel(apptStatus(a)), ...actions]),
  ]);
}

/** One cancellation request: patient, appointment date and time, folio, reason, state and a link to its page. xd */
export function requestRow(r: DoctorCancellationRequestItem, href: string): HTMLElement {
  return el('li', { class: ROW }, [
    el('div', { class: 'min-w-0 flex-1' }, [
      el('p', { class: 'text-md font-medium', text: r.patient }),
      meta(`${formatDate(r.startAt)}, ${formatTime(r.startAt)}`),
      meta(`Folio ${r.folio}`),
      meta(`Motivo: ${r.reason}`),
    ]),
    el('div', { class: 'flex flex-col items-start gap-1 sm:items-end' }, [statusLabel(requestStatus(r)), rowLink('Ver solicitud', href)]),
  ]);
}
