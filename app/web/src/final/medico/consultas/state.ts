// Owner: team front-medico (UI-D02). Other teams change this file only through a reviewed PR. xd
// The state of Consultas: tab, filters, the load of earlier days, and the start error shown near the list. xd
import type { StateKey } from '../comun/estado.js';

export type ConsultasTab = 'hoy' | 'anteriores';
export type PastLoad = 'idle' | 'loading' | 'ready' | 'failed';

export const TAB_LABELS: [ConsultasTab, string][] = [
  ['hoy', 'Hoy'],
  ['anteriores', 'Anteriores'],
];

export interface Filters {
  text: string;
  /** '' means every state. xd */
  state: StateKey | '';
  /** First day to show, 'YYYY-MM-DD', or ''. xd */
  since: string;
}

export interface ConsultasState {
  tab: ConsultasTab;
  filters: Filters;
  past: PastLoad;
  pastError: unknown;
  /** The folio the person was sent to from Agenda, or ''. xd */
  highlight: string;
  /** A sentence when that folio is not in either list. xd */
  notice: string;
  startError: string;
}

export const state: ConsultasState = {
  tab: 'hoy',
  filters: { text: '', state: '', since: '' },
  past: 'idle',
  pastError: undefined,
  highlight: '',
  notice: '',
  startError: '',
};

/**
 * The states the filter offers in each tab: «Por cerrar» is always listed on top, unfiltered, and «Anteriores» holds only
 * doctor-canceled, attended, no-show and incomplete appointments. xd
 */
export const STATE_OPTIONS: Record<ConsultasTab, StateKey[]> = {
  hoy: ['pending_payment', 'paid', 'arrived', 'in_progress', 'expired', 'attended', 'canceled', 'no_show', 'incomplete'],
  anteriores: ['attended', 'canceled', 'no_show', 'incomplete'],
};

/** «Desde» exists only in «Anteriores». xd */
export const sinceActive = (): string => (state.tab === 'anteriores' ? state.filters.since : '');

export const hasFilters = (): boolean => state.filters.text !== '' || state.filters.state !== '' || sinceActive() !== '';

export function clearFilters(): void {
  state.filters = { text: '', state: '', since: '' };
}

/** Changes the tab and drops a state filter the new tab does not offer, so no hidden filter empties the list. xd */
export function setTab(tab: ConsultasTab): void {
  state.tab = tab;
  state.startError = '';
  if (state.filters.state !== '' && !STATE_OPTIONS[tab].includes(state.filters.state)) state.filters = { ...state.filters, state: '' };
}
