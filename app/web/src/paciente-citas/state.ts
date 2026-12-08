// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// State of «Citas»: the records, the filters and the appointment whose detail is open.
import { bookable, type Appointment, type Records } from '../paciente-comun/records.js';

export interface Filters {
  person: string;
  status: string;
  from: string;
  to: string;
}

export interface CitasState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  records: Records;
  filters: Filters;
  selected: string;
  /** When the chosen appointment was paid (D-89), read from its payment detail. */
  paidAt: Record<string, string>;
}

export const NO_FILTERS: Filters = { person: 'todas', status: 'todos', from: '', to: '' };

export const state: CitasState = {
  status: 'loading', error: '', records: { appointments: [], cases: [], replacements: [], refunds: [] }, filters: { ...NO_FILTERS },
  selected: new URLSearchParams(location.search).get('folio') ?? '', paidAt: {},
};

export const upcoming = (a: Appointment): boolean => a.statusNo === 1 || a.statusNo === 2;
export const rangeWrong = (): boolean => Boolean(state.filters.from && state.filters.to && state.filters.from > state.filters.to);
export const refundOf = (folio: string): Records['refunds'][number] | undefined => state.records.refunds.find((r) => r.folio === folio);
/** The open free replacement of a No-show appointment (D-80; D-102), if it can still be booked. */
export const replacementOf = (folio: string): Records['replacements'][number] | undefined => state.records.replacements.find((b) => b.folio === folio && bookable(b));
export const caseOf = (folio: string): Records['cases'][number] | undefined => state.records.cases.find((c) => c.item.folio === folio);
