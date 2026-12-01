// Owner: team front-staff (Recepción). Other teams change this file only through a reviewed PR. xd
// One typed state object for the reception follow-up page and the functions that change it. xd
import type { ReceptionFollowUpItem } from '../../../shared/contract.js';
import type { ViewError } from './errors.js';

export type LoadStatus = 'loading' | 'ready' | 'error';

export interface FollowUpState {
  items: ReceptionFollowUpItem[];
  status: LoadStatus;
  error: ViewError | null;
}

export const state: FollowUpState = { items: [], status: 'loading', error: null };

export function setLoading(): void {
  state.status = 'loading';
  state.error = null;
  state.items = [];
}

export function setReady(items: ReceptionFollowUpItem[]): void {
  state.status = 'ready';
  state.items = items;
}

export function setFailed(error: ViewError): void {
  state.status = 'error';
  state.error = error;
  state.items = [];
}
