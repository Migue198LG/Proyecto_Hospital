// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// State of «Comprobante de cita»: the appointment and the phase of its simulated online payment (D-38; D-138; D-145).
import type { Appointment } from '../paciente-comun/records.js';

export type Phase = 'loading' | 'missing' | 'failedLoad' | 'pending' | 'verifying' | 'declined' | 'noanswer' | 'paid' | 'expired' | 'free';

export interface ReceiptState {
  phase: Phase;
  error: string;
  appointment: Appointment | undefined;
  paidAt: string | undefined;
  justPaid: boolean;
  copied: '' | 'ok' | 'no';
}

export const folio = new URLSearchParams(location.search).get('folio') ?? '';
export const state: ReceiptState = { phase: 'loading', error: '', appointment: undefined, paidAt: undefined, justPaid: false, copied: '' };

export const pendingPhase = (): boolean => ['pending', 'verifying', 'declined', 'noanswer'].includes(state.phase);

/** The phase an appointment's stored status gives; undefined when this page does not show it (it goes to «Citas»). */
export function phaseOf(a: Appointment): Phase | undefined {
  if (a.freeOrigin && a.statusNo === 2) return 'free';
  if (a.statusNo === 1) return 'pending';
  if (a.statusNo === 2) return 'paid';
  return a.statusNo === 3 ? 'expired' : undefined;
}
