// Owner: team front-paciente (UI-P06). Other teams change this file only through a reviewed PR.
// State of «Cancelar cita»: the appointment, the server's refund preview (D-36; D-75) and the result.
import type { CancellationPreview } from '../../../shared/contract.js';
import type { Appointment } from '../paciente-comun/records.js';

export interface CancelState {
  status: 'loading' | 'ready' | 'missing' | 'failed';
  error: string;
  appointment: Appointment | undefined;
  preview: CancellationPreview | undefined;
  paidAt: string;
  sending: boolean;
  failed: string;
  done: { percent: number; amount: number; refundId: number | undefined } | undefined;
}

export const state: CancelState = {
  status: 'loading', error: '', appointment: undefined, preview: undefined, paidAt: '', sending: false, failed: '', done: undefined,
};

export const folio = new URLSearchParams(location.search).get('folio') ?? '';
