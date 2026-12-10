// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// State of the booking page: one free-appointment benefit, named by the query parameters, and its booking (D-80; D-102).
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

// The list page links here with the patient number and the original appointment's folio xd
const q = new URLSearchParams(location.search);
export const patientId = Number(q.get('paciente'));
export const folio = q.get('cita') ?? '';

export interface BookState {
  status: 'loading' | 'ready' | 'failed' | 'missing';
  loadError: string;
  benefit: FreeBenefitItem | undefined;
  booking: Booking | undefined;
  done: FreeAppointmentResponse | undefined;
}

export const state: BookState = { status: 'loading', loadError: '', benefit: undefined, booking: undefined, done: undefined };

export const TITLE: Record<FreeBenefitItem['reason'], string> = {
  incomplete_consultation: 'Crear cita de seguimiento sin costo',
  no_show: 'Crear cita de reposición sin costo',
};

export function startBooking(benefit: FreeBenefitItem): Booking {
  state.done = undefined;
  state.booking = { benefit, doctors: [], doctorStatus: 'loading', doctorId: benefit.originalDoctorId, date: '', slots: [], slotStatus: 'idle', slotStart: undefined, errors: {}, sending: false };
  return state.booking;
}

export function checkBooking(b: Booking): boolean {
  b.errors = { doctor: b.doctorId ? undefined : 'Elija el médico.', slot: b.slotStart ? undefined : 'Elija el día y el horario.' };
  return !b.errors.doctor && !b.errors.slot;
}
