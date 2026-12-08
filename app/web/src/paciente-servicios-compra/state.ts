// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// State of «Comprar servicios», step 1: the person and the services chosen (D-83).
import type { OnlineServiceItem } from '../../../shared/contract.js';
import { readServices } from '../paciente-comun/draft.js';

export interface BuyState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  catalog: OnlineServiceItem[];
  person: number;
  area: string;
  picked: string[];
  tried: boolean;
}

const prev = readServices();
export const previous = prev;
export const state: BuyState = { status: 'loading', error: '', catalog: [], person: prev?.patientId ?? 0, area: 'todas', picked: prev?.lines.map((l) => l.key) ?? [], tried: false };

export const keyOf = (s: OnlineServiceItem): string => `${s.serviceId}-${s.specialtyId ?? 0}`;
export const chosen = (): OnlineServiceItem[] => state.picked.map((k) => state.catalog.find((s) => keyOf(s) === k)).filter((s): s is OnlineServiceItem => s !== undefined);
/** Laboratories in catalog order, each with the name of its area. */
export const areas = (): [string, string][] => [...new Map(state.catalog.map((s): [string, string] => [s.laboratory, s.area])).entries()];
