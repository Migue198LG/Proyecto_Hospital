// Owner: team front-paciente (UI-P08). Other teams change this file only through a reviewed PR.
// State of «Seguimiento de reembolsos»: every refund of the account and its minors, the origin filter and the one open.
import type { RefundItem } from '../../../shared/contract.js';
import type { Appointment, Records } from '../paciente-comun/records.js';

export type Origin = RefundItem['origin'];

export interface RefundsState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  records: Records;
  origin: Origin | 'todos';
  view: 'list' | 'detail';
  selected: number | undefined;
}

const id = new URLSearchParams(location.search).get('id');

export const state: RefundsState = {
  status: 'loading', error: '', records: { appointments: [], cases: [], replacements: [], refunds: [] }, origin: 'todos',
  view: id ? 'detail' : 'list', selected: id ? Number(id) : undefined,
};

export const ORIGIN: Record<Origin, string> = {
  patient_cancellation: 'Cancelación de consulta', doctor_cancellation: 'Cancelación del médico',
  incomplete_consultation: 'Reembolso de consulta incompleta', unapplied_payment: 'Pago no aplicado',
};

export const FILTER: [Origin | 'todos', string][] = [
  ['todos', 'Todos'], ['patient_cancellation', 'Cancelada por usted'], ['doctor_cancellation', 'Cancelada por el médico'], ['incomplete_consultation', 'Consulta incompleta'],
];

export const appointmentOf = (r: RefundItem): Appointment | undefined => state.records.appointments.find((a) => a.folio === r.folio);
