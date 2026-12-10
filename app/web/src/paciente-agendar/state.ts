// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// State of «Agendar consulta», step 1: person, specialty, doctor, month, day and hour (D-74: 48 hours to 3 months ahead).
import type { Doctor, FreeBenefitItem, Specialty } from '../../../shared/contract.js';
import { addMonths } from '../ui/days.js';
import { hospitalDay } from '../ui/format.js';

export interface SpecialtyOption extends Specialty {
  doctors: Doctor[];
}

export interface BookingState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  /** Specialties with the doctors the chosen person may see (D-69), by person id. */
  catalog: Record<number, SpecialtyOption[]>;
  person: number;
  specialty: number | undefined;
  doctor: number | undefined;
  month: string;
  day: string | undefined;
  hour: number | undefined;
  tried: boolean;
  /** Free starts (minutes) by `doctorId|day`; undefined while not read. */
  slots: Record<string, number[]>;
  /** Next day with a free slot by doctor; null when none in 3 months. */
  next: Record<number, string | null>;
  /** The incomplete-consultation case whose free follow-up is being booked (D-80). */
  kase: FreeBenefitItem | undefined;
  /** Why the appointment in the address is free, known also when it can no longer be booked. xd */
  reason: FreeBenefitItem['reason'] | undefined;
}

export const caseId = new URLSearchParams(location.search).get('caso') ?? '';
export const today = hospitalDay();
export const lastDay = addMonths(today, 3);

export const state: BookingState = {
  status: 'loading', error: '', catalog: {}, person: 0, specialty: undefined, doctor: undefined, month: today.slice(0, 7),
  day: undefined, hour: undefined, tried: false, slots: {}, next: {}, kase: undefined, reason: undefined,
};

export const slotKey = (doctorId: number, day: string): string => `${doctorId}|${day}`;
export const followUp = (): boolean => Boolean(state.kase);
export const specialties = (): SpecialtyOption[] => state.catalog[state.person] ?? [];
export const chosenSpecialty = (): SpecialtyOption | undefined => specialties().find((s) => s.id === state.specialty);
export const chosenDoctor = (): Doctor | undefined => chosenSpecialty()?.doctors.find((d) => d.id === state.doctor);
