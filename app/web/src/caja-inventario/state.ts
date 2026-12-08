// Owner: team front-caja (UI-K06). Other teams change this file only through a reviewed PR.
// State of «Existencias»: the active medications with their stock, filtered by name.
import type { CashierMedication } from '../../../shared/contract.js';

export interface StockState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  medications: CashierMedication[];
  filter: string;
}

export const state: StockState = { status: 'loading', error: '', medications: [], filter: '' };

export function visible(): CashierMedication[] {
  const f = state.filter.trim().toLowerCase();
  return f ? state.medications.filter((m) => `${m.name} ${m.presentation}`.toLowerCase().includes(f)) : state.medications;
}
