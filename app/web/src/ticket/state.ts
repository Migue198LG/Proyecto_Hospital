// Owner: front teams (reception and administration). Changes through a reviewed PR.
// State of «Ticket del paciente» (D-113; D-147): the patient number and the ticket issued.
import type { PatientTicket } from '../../../shared/contract.js';

export interface TicketState {
  patientId: string;
  error: string | undefined;
  status: 'idle' | 'loading' | 'ready' | 'failed';
  loadError: string;
  ticket: PatientTicket | undefined;
}

export const state: TicketState = { patientId: '', error: undefined, status: 'idle', loadError: '', ticket: undefined };
