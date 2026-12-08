// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// State of «Citas sin costo»: the patient's benefits and the booking of one of them by reception (D-80; D-102).
import type { Doctor, FreeAppointmentResponse, FreeBenefitItem, Slot } from '../../../shared/contract.js';

export interface Booking {
  benefit: FreeBenefitItem;
  doctors: Doctor[];
  doctorStatus: 'loading' | 'ready' | 'failed';
  doctorId: number | undefined;
  date: string;
  slots: Slot[];
  slotStatus: 'idle' | 'loading' | 'ready' | 'failed';
  slotStart: string | undefined;
  errors: { doctor?: string; slot?: string; server?: string };
  sending: boolean;
}

export interface FreeState {
  patientId: string;
  patientError: string | undefined;
  status: 'idle' | 'loading' | 'ready' | 'failed';
  loadError: string;
  benefits: FreeBenefitItem[];
  booking: Booking | undefined;
  done: FreeAppointmentResponse | undefined;
}

export const state: FreeState = { patientId: '', patientError: undefined, status: 'idle', loadError: '', benefits: [], booking: undefined, done: undefined };

export function startBooking(benefit: FreeBenefitItem): Booking {
  state.done = undefined;
  state.booking = { benefit, doctors: [], doctorStatus: 'loading', doctorId: benefit.originalDoctorId, date: '', slots: [], slotStatus: 'idle', slotStart: undefined, errors: {}, sending: false };
  return state.booking;
}

export function checkBooking(b: Booking): boolean {
  b.errors = { doctor: b.doctorId ? undefined : 'Elija el médico.', slot: b.slotStart ? undefined : 'Elija el día y el horario.' };
  return !b.errors.doctor && !b.errors.slot;
}

export const STATE_TEXT: Record<FreeBenefitItem['state'], string> = {
  available: 'Disponible', used: 'Ya agendada', forfeited: 'Perdida', refund_chosen: 'Eligió reembolso', expired: 'Vencida',
};

export const REASON_TEXT: Record<FreeBenefitItem['reason'], string> = {
  incomplete_consultation: 'Consulta incompleta', no_show: 'Inasistencia',
};
