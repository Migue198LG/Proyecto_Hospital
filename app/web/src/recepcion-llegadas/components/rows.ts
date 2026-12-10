// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// One row per consultation or service of today, with its state and the «Registrar llegada» action when it applies.
import type { ArrivalItem, StaffServiceTodayItem } from '../../../../shared/contract.js';
import { arrivalRow, wrapChip } from '../../recepcion-comun/arrival-row.js';
import { formatTime } from '../../ui/format.js';
import { linkButton } from '../../ui/list-row.js';
import type { Tone } from '../../ui/look-list.js';

/** The id of a row's action, so the focus returns to it when its form closes. xd */
export const rowActionId = (kind: 'consultation' | 'service', id: number): string => `${kind}-${id}`;

// Several rows carry the same action, so its accessible name says whose it is xd
function rowAction(text: string, whose: string, id: string, onClick: () => void): HTMLButtonElement {
  const b = linkButton(text, onClick);
  b.id = id;
  b.setAttribute('aria-label', `${text}: ${whose}`);
  return b;
}

export function consultationRow(a: ArrivalItem, onCheckIn: () => void, form: HTMLElement | undefined): HTMLElement {
  const lines = [`Consulta ${a.folio}: ${a.doctor}${a.room ? `, ${a.room}` : ''}`, `${formatTime(a.startAt)} a ${formatTime(a.endAt)}`];
  if (a.isMinor) lines.push(`Menor. Tutora o tutor: ${a.guardianName ?? 'sin registrar'}`);
  // An unpaid appointment is either waiting for its payment or canceled for lack of it; its status says which xd
  const tone: Tone = a.arrivedAt ? 'done' : a.status.startsWith('Cancelada') || a.status === 'No acudió' ? 'bad' : 'normal';
  const end: Node[] = [wrapChip(a.arrivedAt ? `Llegó ${formatTime(a.arrivedAt)}` : a.status, tone)];
  if (!a.arrivedAt && a.paid && a.windowOpen && !form) end.push(rowAction('Registrar llegada', `${a.patient}, cita ${a.folio}`, rowActionId('consultation', a.appointmentId), onCheckIn));
  return arrivalRow(formatTime(a.startAt), a.patient, lines, end, form);
}

// D-109: unpaid once start + 15 minutes passed, so the cashier can no longer collect it in its hour xd
export const collectionExpired = (s: StaffServiceTodayItem): boolean =>
  !s.paid && s.state === 'pending_collection' && Date.now() > Date.parse(s.startAt) + 15 * 60_000;

export function serviceRow(s: StaffServiceTodayItem, onCheckIn: () => void, onMove: () => void, form: HTMLElement | undefined): HTMLElement {
  const timed = Boolean(s.startAt && s.endAt);
  const lines = [`Servicio ${s.folio}: ${s.service}, ${s.laboratory}`];
  if (timed && s.endAt) lines.push(`${formatTime(s.startAt)} a ${formatTime(s.endAt)}`);
  if (s.technician) lines.push(`Técnico: ${s.technician}`);
  const expired = collectionExpired(s);
  const tone: Tone = expired || s.state === 'no_show' ? 'bad' : s.arrivedAt || s.state === 'performed' ? 'done' : 'normal';
  const end: Node[] = [wrapChip(expired ? 'Cobro vencido' : s.arrivedAt ? `Llegó ${formatTime(s.arrivedAt)}` : s.stateLabel, tone)];
  const id = rowActionId('service', s.requestId);
  const whose = `${s.customer}, servicio ${s.folio}`;
  if (!form && !s.arrivedAt && s.paid && s.state === 'to_perform') end.push(rowAction('Registrar llegada y asignar técnico', whose, id, onCheckIn));
  else if (!form && expired) end.push(rowAction('Reprogramar', whose, id, onMove));
  return arrivalRow(timed ? formatTime(s.startAt) : 'Sin horario asignado', s.customer, lines, end, form);
}
