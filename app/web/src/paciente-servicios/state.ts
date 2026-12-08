// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// State of «Servicios»: every service bought for the account and its minors, the filters and the open detail (D-78; D-83).
import type { PatientServiceItem, PatientServiceResult, ServiceRequestState, SessionPatient } from '../../../shared/contract.js';
import { hospitalDay } from '../ui/format.js';

export interface ServiceRow extends PatientServiceItem {
  person: SessionPatient;
  key: string;
}

export interface Filters {
  person: string;
  state: string;
  from: string;
  to: string;
}

export const STATE_TEXT: Record<ServiceRequestState, string> = {
  pending_collection: 'Por realizar', to_perform: 'Por realizar', arrival_registered: 'Llegada registrada', performed: 'Realizado', no_show: 'No acudió',
};
export const STATE_CLASS: Record<ServiceRequestState, string> = {
  pending_collection: 'text-ink', to_perform: 'text-ink', arrival_registered: 'text-mint', performed: 'text-mint', no_show: 'text-error',
};

export const NO_FILTERS: Filters = { person: 'todas', state: 'todos', from: '', to: '' };

export interface ServicesState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  rows: ServiceRow[];
  filters: Filters;
  selected: string;
  /** Results read when asked for, by key: absent while reading, null when it could not be read. */
  results: Record<string, PatientServiceResult | null>;
  /** The key whose result is shown in the detail. */
  showing: string;
}

export const state: ServicesState = { status: 'loading', error: '', rows: [], filters: { ...NO_FILTERS }, selected: '', results: {}, showing: '' };

export const upcoming = (r: ServiceRow): boolean => r.state !== 'performed' && r.state !== 'no_show';
export const rangeWrong = (): boolean => Boolean(state.filters.from && state.filters.to && state.filters.from > state.filters.to);

export function visible(): ServiceRow[] {
  const f = state.filters;
  const wrong = rangeWrong();
  return state.rows.filter((r) => {
    const day = hospitalDay(r.startAt ?? r.purchasedAt);
    return (f.person === 'todas' || String(r.person.patientId) === f.person) && (f.state === 'todos' || STATE_TEXT[r.state] === f.state)
      && (wrong || ((!f.from || day >= f.from) && (!f.to || day <= f.to)));
  });
}
