// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// State of «Bitácoras»: which log, its filters and the page shown. The logs are read-only: no one edits or deletes an entry (RN-17; D-120).
import type { AppointmentStatusLogItem, CatalogChangeLogItem, ConsultationHistoryLogItem, LogPage } from '../../../shared/contract.js';

export type LogKind = 'status' | 'history' | 'catalog';

export type Loaded =
  | { kind: 'status'; page: LogPage<AppointmentStatusLogItem> }
  | { kind: 'history'; page: LogPage<ConsultationHistoryLogItem> }
  | { kind: 'catalog'; page: LogPage<CatalogChangeLogItem> };

export interface LogsState {
  kind: LogKind;
  from: string;
  to: string;
  folio: string;
  serviceId: string;
  page: number;
  status: 'idle' | 'loading' | 'ready' | 'failed';
  error: string;
  errors: { to?: string; serviceId?: string };
  loaded: Loaded | undefined;
}

export const PAGE_SIZE = 25;

export const state: LogsState = { kind: 'status', from: '', to: '', folio: '', serviceId: '', page: 1, status: 'idle', error: '', errors: {}, loaded: undefined };

export function checkFilters(): boolean {
  const id = Number(state.serviceId);
  state.errors = {
    to: state.from && state.to && state.to < state.from ? 'La fecha final va después de la inicial.' : undefined,
    serviceId: state.kind === 'catalog' && state.serviceId.trim() && !(Number.isInteger(id) && id > 0) ? 'Escriba un número de servicio válido o déjelo vacío.' : undefined,
  };
  return !state.errors.to && !state.errors.serviceId;
}
