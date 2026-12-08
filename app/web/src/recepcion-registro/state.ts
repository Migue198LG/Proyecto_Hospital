// Owner: team front-recepcion (UI-R06). Other teams change this file only through a reviewed PR.
// State of «Registro del día»: the chosen day and its consultations and services (D-130).
import type { ArrivalRegistryItem } from '../../../shared/contract.js';
import { hospitalDay } from '../ui/format.js';

export interface RegistryState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  date: string;
  items: ArrivalRegistryItem[];
}

export const state: RegistryState = { status: 'loading', error: '', date: hospitalDay(), items: [] };
