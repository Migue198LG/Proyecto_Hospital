// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// The state of Solicitudes de cancelación: the selected state filter, kept in the address hash. xd
import type { DoctorCancellationRequestItem } from '../../../../../shared/contract.js';

export type RequestFilter = 'all' | DoctorCancellationRequestItem['state'];

export const FILTERS: [RequestFilter, string][] = [
  ['all', 'Todas'],
  ['pending', 'Pendientes'],
  ['approved', 'Aprobadas'],
  ['rejected', 'Rechazadas'],
];

const HASH: Record<RequestFilter, string> = { all: '#todas', pending: '#pendientes', approved: '#aprobadas', rejected: '#rechazadas' };

function fromHash(hash: string): RequestFilter {
  return (Object.keys(HASH) as RequestFilter[]).find((key) => HASH[key] === hash) ?? 'all';
}

export const state: { filter: RequestFilter } = { filter: fromHash(location.hash) };

export function selectFilter(filter: RequestFilter): void {
  state.filter = filter;
  history.replaceState(null, '', HASH[filter]);
}

export const matches = (r: DoctorCancellationRequestItem): boolean => state.filter === 'all' || r.state === state.filter;

/** What the live region says after a filter change: the filter and how many requests it shows. xd */
export function filterMessage(shown: number): string {
  const label = FILTERS.find(([value]) => value === state.filter)?.[1] ?? 'Todas';
  return `${label}: ${shown === 1 ? '1 solicitud' : `${shown} solicitudes`}.`;
}
