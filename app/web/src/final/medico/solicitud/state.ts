// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// The state of one cancellation request page: the reason being typed, its error and the outcome of the last send. xd
import type { Appt } from '../comun/citas.js';

export const MAX_REASON = 300;

export interface RequestState {
  appt: Appt | undefined;
  reason: string;
  error: string;
  outcome: { kind: 'ok' | 'error'; text: string } | null;
}

export const state: RequestState = { appt: undefined, reason: '', error: '', outcome: null };
