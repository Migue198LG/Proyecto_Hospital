// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// The status and history logs as wide tables; the consultation history carries no clinical column (D-42). xd
import type { AppointmentStatusLogItem, ConsultationHistoryLogItem } from '../../../../shared/contract.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import type { Loaded } from '../state.js';
import { catalogTable } from './catalog-row.js';
import { cell, logRow, logTable, TABLE_WIDE, TABLE_WIDER, type Column } from './log-table.js';

const when = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;
const OUTCOME: Record<ConsultationHistoryLogItem['outcome'], string> = {
  completed: 'Completada', incomplete: 'Incompleta', no_show: 'No asistió', canceled_by_doctor: 'Cancelada por el médico', request_rejected: 'Solicitud rechazada',
};
// A system event has no user and no role worth repeating («Sistema (Sistema)»); roles read in Spanish xd
const ROLE: Record<string, string> = { doctor: 'médico', receptionist: 'recepción', cashier: 'caja', administrator: 'administración', patient: 'paciente' };

const STATUS_COLUMNS: Column[] = [
  { head: 'Fecha de la actividad' }, { head: 'Folio de la cita' }, { head: 'Estatus (anterior → nuevo)' }, { head: 'Costo', num: true },
  { head: 'Política de cancelación' }, { head: 'Monto reembolsado', num: true }, { head: 'Actor' }, { head: 'Motivo' },
];
const HISTORY_COLUMNS: Column[] = [
  { head: 'N.º de historial' }, { head: 'Usuario que realizó la acción' }, { head: 'Equipo' }, { head: 'Folio de la cita' }, { head: 'Paciente' },
  { head: 'Folio de la receta' }, { head: 'Médico' }, { head: 'Estatus de la consulta' }, { head: 'Especialidad' }, { head: 'Consultorio' },
];

const statusRow = (x: AppointmentStatusLogItem): HTMLTableRowElement => logRow([
  cell(formatTime(x.loggedAt), { main: true, sub: formatDate(x.loggedAt) }),
  cell(x.folio, { main: true }),
  cell(x.newStatus, { main: true, before: x.previousStatus }),
  cell(formatMoney(x.cost), { num: true }),
  cell(x.policy, { sub: x.band }),
  cell(x.refundedAmount ? formatMoney(x.refundedAmount) : '—', { num: true }),
  cell(x.actor),
  cell(x.reason ?? '—'),
]);

const historyRow = (x: ConsultationHistoryLogItem): HTMLTableRowElement => logRow([
  cell(String(x.logId), { main: true, sub: when(x.loggedAt) }),
  x.username ? cell(x.username, { sub: ROLE[x.role] ?? x.role }) : cell('Sistema'),
  cell(x.ip ?? '—'),
  cell(x.folio, { main: true }),
  cell(x.patient),
  cell(x.prescriptionFolio ?? '—'),
  cell(x.doctor),
  cell(OUTCOME[x.outcome], { main: true }),
  cell(x.specialty),
  cell(x.room),
]);

/** The table of the loaded page; the region is named by the selected segment (log-picker.ts). xd */
export function logTableOf(l: Loaded): HTMLElement {
  switch (l.kind) {
    case 'status': return logTable('bitacora-status', TABLE_WIDE, STATUS_COLUMNS, l.page.items.map(statusRow));
    case 'history': return logTable('bitacora-history', TABLE_WIDER, HISTORY_COLUMNS, l.page.items.map(historyRow));
    case 'catalog': return catalogTable(l.page.items);
  }
}
