// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// Cancellations of the last 30 days, patients' and doctors' apart, with the refund the patient receives online (D-04).
import type { RecentCancellationItem } from '../../../../shared/contract.js';
import { button, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { emptyLine, listRow } from '../../ui/list-row.js';
import { COUNT, ROWS, SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { state } from '../state.js';

const BY_PATIENT = 'Cancelada por el paciente';
// canceledBy is the actor's role code; an empty value (no recorded actor) names nobody xd
const ACTOR: Record<string, string> = { patient: 'el paciente', doctor: 'el médico', receptionist: 'recepción', cashier: 'caja', administrator: 'administración', system: 'el sistema' };
const by = (code: string): string => (code ? ` por ${ACTOR[code] ?? code}` : '');

function row(x: RecentCancellationItem): HTMLElement {
  return listRow(`${x.patient}, cita ${x.folio}`, [
    `${x.doctor}: ${formatDate(x.startAt)}, ${formatTime(x.startAt)}`,
    `Cancelada el ${formatDate(x.canceledAt)}, ${formatTime(x.canceledAt)}${by(x.canceledBy)}. Reembolso en línea: ${formatMoney(x.refundAmount)}`,
  ], []);
}

function group(title: string, items: RecentCancellationItem[]): HTMLElement {
  return el('section', { class: 'flex flex-col gap-2' }, [
    el('h3', { class: 'text-lg font-semibold', text: title }),
    items.length ? el('ul', { class: ROWS }, items.map(row)) : emptyLine('Ninguna en los últimos 30 días.'),
  ]);
}

export function recentSection(onRetry: () => void): HTMLElement {
  const r = state.recent;
  const parts: HTMLElement[] = [el('h2', { class: SECTION_TITLE, text: 'Cancelaciones recientes' })];
  if (r.status === 'loading') parts.push(message('loading', 'Cargando las cancelaciones recientes…'));
  else if (r.status === 'failed') parts.push(message('error', r.error), button('Reintentar', onRetry));
  else {
    parts.push(el('p', { class: COUNT, text: r.items.length === 1 ? '1 cancelación' : `${r.items.length} cancelaciones` }));
    parts.push(group('Del paciente', r.items.filter((x) => x.status === BY_PATIENT)));
    parts.push(group('Del médico (aprobadas por recepción)', r.items.filter((x) => x.status !== BY_PATIENT)));
  }
  return el('section', { class: SECTION }, parts);
}
