// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// State of «Cancelaciones»: doctors' requests, the one decision being written (D-122) and the recent cancellations.
import type { ReceptionCancellationRequestItem, RecentCancellationItem } from '../../../shared/contract.js';

export interface Decision {
  requestId: number;
  approve: boolean;
  reason: string;
  error: string;
  // The server's rejection, shown apart from the reason field xd
  serverError: string;
  sending: boolean;
}

export interface CancelState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  items: ReceptionCancellationRequestItem[];
  decision: Decision | undefined;
  done: string;
  // D-145: the last decision got no answer; the list was reloaded xd
  unknown: boolean;
  recent: { status: 'loading' | 'ready' | 'failed'; error: string; items: RecentCancellationItem[] };
}

export const state: CancelState = {
  status: 'loading', error: '', items: [], decision: undefined, done: '', unknown: false,
  recent: { status: 'loading', error: '', items: [] },
};

export function startDecision(requestId: number, approve: boolean): void {
  state.done = '';
  state.unknown = false;
  state.decision = { requestId, approve, reason: '', error: '', serverError: '', sending: false };
}

// A rejection needs a reason of 1 to 300 characters (REC-31); an approval may carry none.
export function checkDecision(d: Decision): boolean {
  const n = d.reason.trim().length;
  d.error = !d.approve && n === 0 ? 'Escriba el motivo del rechazo.' : n > 300 ? 'Use 300 caracteres o menos.' : '';
  d.serverError = '';
  return d.error === '';
}
