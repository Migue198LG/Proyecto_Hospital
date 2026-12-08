// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// One row per consultation or service of today, with its state and the «Registrar llegada» action when it applies.
import type { ArrivalItem, StaffServiceTodayItem } from '../../../../shared/contract.js';
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatTime } from '../../ui/format.js';

function row(name: string, lines: string[], badge: string, action: HTMLElement | undefined, extra: HTMLElement | undefined): HTMLElement {
  const info = el('div', { class: 'min-w-0' }, [el('p', { class: 'font-medium', text: name }), ...lines.map((t) => el('p', { class: 'text-sm text-ink-soft', text: t }))]);
  const end = el('div', { class: 'flex flex-wrap items-center gap-3' }, [el('span', { class: 'text-sm', text: badge })]);
  if (action) end.append(action);
  const top = el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [info, end]);
  return el('li', { class: 'border-b border-line-soft py-3' }, extra ? [top, extra] : [top]);
}

export function consultationRow(a: ArrivalItem, onCheckIn: () => void, form: HTMLElement | undefined): HTMLElement {
  const lines = [`Consulta ${a.folio}: ${a.doctor}${a.room ? `, ${a.room}` : ''}`, `${formatTime(a.startAt)} a ${formatTime(a.endAt)}`];
  if (a.isMinor) lines.push(`Menor. Tutora o tutor: ${a.guardianName ?? 'sin registrar'}`);
  const badge = a.arrivedAt ? `Llegó ${formatTime(a.arrivedAt)}` : !a.paid ? 'Pendiente de pago' : a.status;
  const canCheck = !a.arrivedAt && a.paid && a.windowOpen && !form;
  return row(a.patient, lines, badge, canCheck ? button('Registrar llegada', onCheckIn, false) : undefined, form);
}

// D-109: unpaid once start + 15 minutes passed, so the cashier can no longer collect it in its hour xd
export const collectionExpired = (s: StaffServiceTodayItem): boolean =>
  !s.paid && s.state === 'pending_collection' && Date.now() > Date.parse(s.startAt) + 15 * 60_000;

export function serviceRow(s: StaffServiceTodayItem, onCheckIn: () => void, onMove: () => void, form: HTMLElement | undefined): HTMLElement {
  const when = s.startAt && s.endAt ? `${formatTime(s.startAt)} a ${formatTime(s.endAt)}` : 'Sin horario asignado';
  const lines = [`Servicio ${s.folio}: ${s.service}, ${s.laboratory}`, when];
  if (s.technician) lines.push(`Técnico: ${s.technician}`);
  const badge = s.arrivedAt ? `Llegó ${formatTime(s.arrivedAt)}` : s.stateLabel;
  const canCheck = !s.arrivedAt && s.paid && s.state === 'to_perform' && !form;
  const action = canCheck ? button('Registrar llegada', onCheckIn, false) : collectionExpired(s) && !form ? button('Reprogramar', onMove, false) : undefined;
  return row(s.customer, lines, collectionExpired(s) ? 'Cobro vencido' : badge, action, form);
}
