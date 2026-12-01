// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { DemoPatient, Doctor, Slot, Specialty, ErrorCode } from '../../../shared/contract.js';

export interface BookingState {
  step: 1 | 2;
  patientsStatus: 'loading' | 'ready' | 'failed';
  specialtiesStatus: 'idle' | 'loading' | 'ready' | 'failed';
  doctorsStatus: 'idle' | 'loading' | 'ready' | 'failed';
  slotsStatus: 'idle' | 'loading' | 'ready' | 'failed';
  patients: DemoPatient[];
  specialties: Specialty[];
  doctors: Doctor[];
  slots: Slot[];
  patientId: number | undefined;
  specialtyId: number | undefined;
  doctorId: number | undefined;
  day: string | undefined;
  calendarMonth: string | undefined;
  slot: Slot | undefined;
  errors: Partial<Record<1 | 2 | 3 | 4 | 5, string>>;
  bookingError: { code: ErrorCode; message: string } | undefined;
  sending: boolean;
}

export const state: BookingState = {
  step: 1, patientsStatus: 'loading', specialtiesStatus: 'idle',
  doctorsStatus: 'idle', slotsStatus: 'idle', patients: [], specialties: [],
  doctors: [], slots: [], patientId: undefined, specialtyId: undefined,
  doctorId: undefined, day: undefined, calendarMonth: undefined, slot: undefined, errors: {},
  bookingError: undefined, sending: false,
};

export function clearAfterPatient(): void {
  state.specialtyId = undefined; state.doctorId = undefined; state.day = undefined; state.calendarMonth = undefined; state.slot = undefined;
  state.specialties = []; state.doctors = []; state.slots = [];
  state.specialtiesStatus = 'idle'; state.doctorsStatus = 'idle'; state.slotsStatus = 'idle';
  state.errors = {}; state.bookingError = undefined;
}

export function clearAfterSpecialty(): void {
  state.specialtyId = undefined; state.doctorId = undefined; state.day = undefined; state.calendarMonth = undefined; state.slot = undefined;
  state.doctors = []; state.slots = []; state.doctorsStatus = 'idle'; state.slotsStatus = 'idle';
  state.errors = {}; state.bookingError = undefined;
}

export function clearAfterDoctor(): void {
  state.doctorId = undefined; state.day = undefined; state.calendarMonth = undefined; state.slot = undefined; state.slots = [];
  state.slotsStatus = 'idle'; state.errors = {}; state.bookingError = undefined;
}

export function clearAfterDay(): void {
  state.slot = undefined; state.slots = []; state.slotsStatus = 'idle';
  state.errors = {}; state.bookingError = undefined;
}

export function selectedPatient(): DemoPatient | undefined {
  return state.patients.find((item) => item.id === state.patientId);
}
export function selectedSpecialty(): Specialty | undefined {
  return state.specialties.find((item) => item.id === state.specialtyId);
}
export function selectedDoctor(): Doctor | undefined {
  return state.doctors.find((item) => item.id === state.doctorId);
}
