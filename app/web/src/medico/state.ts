// Owner: team front-staff (Médico). Other teams change this file only through a reviewed PR. xd
// One typed state object for the doctor agenda page and the functions that change it. xd
import type { Doctor, DoctorAgendaItem, Specialty } from '../../../shared/contract.js';
import type { ViewError } from './errors.js';

export type LoadStatus = 'idle' | 'loading' | 'ready' | 'error';

export interface AgendaState {
  specialties: Specialty[];
  doctors: Doctor[];
  specialtyId: number | null;
  doctorId: number | null;
  date: string;
  items: DoctorAgendaItem[];
  status: LoadStatus;
  error: ViewError | null;
}

export const DEFAULT_DATE = '2026-12-09';

export const state: AgendaState = {
  specialties: [],
  doctors: [],
  specialtyId: null,
  doctorId: null,
  date: DEFAULT_DATE,
  items: [],
  status: 'idle',
  error: null,
};

export function setLoading(): void {
  state.status = 'loading';
  state.error = null;
  state.items = [];
}

export function setReady(items: DoctorAgendaItem[]): void {
  state.status = 'ready';
  state.items = items;
}

export function setFailed(error: ViewError): void {
  state.status = 'error';
  state.error = error;
  state.items = [];
}

export function resetResult(): void {
  state.status = 'idle';
  state.error = null;
  state.items = [];
}
