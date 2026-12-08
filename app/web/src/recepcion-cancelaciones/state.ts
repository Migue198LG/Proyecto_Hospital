// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// State of «Cancelaciones»: doctors' requests and the one decision being written (D-122).
import type { ReceptionCancellationRequestItem } from '../../../shared/contract.js';

export interface Decision {
  requestId: number;
  approve: boolean;
  reason: string;
  error: string;
  sending: boolean;
}

export interface CancelState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  items: ReceptionCancellationRequestItem[];
  decision: Decision | undefined;
  done: string;
}

export const state: CancelState = { status: 'loading', error: '', items: [], decision: undefined, done: '' };

export function startDecision(requestId: number, approve: boolean): void {
  state.done = '';
  state.decision = { requestId, approve, reason: '', error: '', sending: false };
}

// A rejection needs a reason of 1 to 300 characters (REC-31); an approval may carry none.
export function checkDecision(d: Decision): boolean {
  const n = d.reason.trim().length;
  d.error = !d.approve && n === 0 ? 'Escriba el motivo del rechazo.' : n > 300 ? 'Use 300 caracteres o menos.' : '';
  return d.error === '';
}
