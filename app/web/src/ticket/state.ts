// Owner: front teams (reception and administration). Changes through a reviewed PR.
// State of «Ticket del paciente» (D-113; D-147; D-151): the name searched, the patients and customers without an account found, the one chosen and the ticket.
import type { CashierBuyer, PatientTicket } from '../../../shared/contract.js';

export interface TicketState {
  query: string;
  error: string | undefined;
  search: 'idle' | 'loading' | 'ready' | 'failed';
  found: CashierBuyer[];
  /** The chosen person, as 'patient:12' or 'walk_in:4'. */
  chosen: string | undefined;
  status: 'idle' | 'loading' | 'ready' | 'failed';
  loadError: string;
  ticket: PatientTicket | undefined;
}

export const state: TicketState = { query: '', error: undefined, search: 'idle', found: [], chosen: undefined, status: 'idle', loadError: '', ticket: undefined };
