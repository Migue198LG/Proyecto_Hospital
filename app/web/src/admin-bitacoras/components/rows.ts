// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// The rows of each log; the consultation history carries no clinical column (D-42).
import type { AppointmentStatusLogItem, CatalogChangeLogItem, ConsultationHistoryLogItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';

const when = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;
const OUTCOME: Record<ConsultationHistoryLogItem['outcome'], string> = {
  completed: 'Completada', incomplete: 'Incompleta', no_show: 'No asistió', canceled_by_doctor: 'Cancelada por el médico', request_rejected: 'Solicitud rechazada',
};

// The log stores the column name in English; the screen says it in Spanish and leaves an unknown one as it came.
const FIELD: Record<string, string> = {
  price: 'precio', active: 'activo', name: 'nombre', description: 'descripción', online: 'venta en línea', onlineAvailable: 'venta en línea',
  scope: 'laboratorio', specialtyId: 'especialidad', specialty: 'especialidad',
};

function item(title: string, lines: string[]): HTMLElement {
  return el('li', { class: 'border-b border-line-soft py-3' }, [
    el('p', { class: 'font-medium', text: title }),
    ...lines.filter(Boolean).map((t) => el('p', { class: 'text-sm text-ink-soft', text: t })),
  ]);
}

// A system event has no user and no role worth repeating («Sistema (Sistema)»); roles read in Spanish xd
const ROLE: Record<string, string> = { doctor: 'médico', receptionist: 'recepción', cashier: 'caja', administrator: 'administración', patient: 'paciente' };
const who = (user: string | null, role: string): string => (user ? `${user} (${ROLE[role] ?? role})` : 'Sistema');

export const statusRow = (x: AppointmentStatusLogItem): HTMLElement => item(`${x.folio}: ${x.previousStatus} → ${x.newStatus}`, [
  `${when(x.loggedAt)}; ${x.actor}`,
  `Costo ${formatMoney(x.cost)}; ${x.policy}${x.band ? `; ${x.band}` : ''}${x.refundedAmount ? `; reembolso ${formatMoney(x.refundedAmount)}` : ''}`,
  x.reason ? `Motivo: ${x.reason}` : '',
]);

export const historyRow = (x: ConsultationHistoryLogItem): HTMLElement => item(`${x.folio}: ${OUTCOME[x.outcome]}`, [
  `${when(x.loggedAt)}; ${who(x.username, x.role)}${x.ip ? `; IP ${x.ip}` : ''}`,
  `${x.patient} con ${x.doctor}; ${x.specialty}; ${x.room}`,
  x.prescriptionFolio ? `Receta ${x.prescriptionFolio}` : '',
]);

export const catalogRow = (x: CatalogChangeLogItem): HTMLElement => item(`${x.entityName ?? `Servicio ${x.entityId}`}: ${x.operation === 'insert' ? 'Alta' : 'Cambio'} de ${FIELD[x.field] ?? x.field}`, [
  `${when(x.loggedAt)}; ${x.actor ?? 'Sistema'}`,
  `${x.previousValue ?? '—'} → ${x.newValue ?? '—'}`,
  x.reason ? `Motivo: ${x.reason}` : '',
]);
