// Owner: team api. Other teams change this file only through a reviewed PR. xd
// Administrator calls: receptionist accounts (D-47), read-only logs (D-120), records (D-35; D-42) and the patient ticket (D-113; D-147). xd
import type {
  AccountStateResponse,
  AppointmentStatusLogItem,
  CatalogChangeLogItem,
  ConsultationHistoryLogItem,
  LogPage,
  PatientRecord,
  PatientTicket,
  ReceptionistAccountItem,
} from '../../shared/contract.js';
import { enc, post, request } from './api.js';

/** Filters of a log read: local dates YYYY-MM-DD, both ends included; folio for the appointment logs, serviceId for the catalog log. xd */
export interface LogFilter {
  from?: string;
  to?: string;
  folio?: string;
  serviceId?: number;
  page: number;
  pageSize: number;
}

function logQuery(f: LogFilter): string {
  const q = new URLSearchParams({ page: String(f.page), pageSize: String(f.pageSize) });
  if (f.from) q.set('from', f.from);
  if (f.to) q.set('to', f.to);
  if (f.folio) q.set('folio', f.folio);
  if (f.serviceId !== undefined) q.set('serviceId', String(f.serviceId));
  return q.toString();
}

export const adminApi = {
  receptionistAccounts: () => request<ReceptionistAccountItem[]>('/api/staff/admin/receptionist-accounts'),
  setReceptionistState: (accountId: number, active: boolean, reason: string) =>
    post<AccountStateResponse>(`/api/staff/admin/receptionist-accounts/${enc(accountId)}/${active ? 'reactivate' : 'deactivate'}`, { reason }),
  appointmentStatusLog: (f: LogFilter) => request<LogPage<AppointmentStatusLogItem>>(`/api/staff/admin/logs/appointment-status?${logQuery(f)}`),
  consultationHistoryLog: (f: LogFilter) => request<LogPage<ConsultationHistoryLogItem>>(`/api/staff/admin/logs/consultation-history?${logQuery(f)}`),
  catalogLog: (f: LogFilter) => request<LogPage<CatalogChangeLogItem>>(`/api/staff/admin/logs/catalog?${logQuery(f)}`),
  // Patient ticket (D-113; D-147): reception and the administrator xd
  patientTicket: (patientId: number) => request<PatientTicket>(`/api/staff/tickets/patients/${enc(patientId)}`),
  patientRecord: (patientId: number) => request<PatientRecord>(`/api/staff/admin/records/patients/${enc(patientId)}`),
};
