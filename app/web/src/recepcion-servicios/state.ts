// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// State of «Compra de servicios»: the buyer, the lines being added and the answer of the registration (D-83; D-144).
import type { OnlineServiceItem, ServicePurchaseResponse, ServicePurchaseStatus, ServiceSlot } from '../../../shared/contract.js';

export type BuyerKind = 'patient' | 'walk_in';

export interface Line {
  service: OnlineServiceItem;
  startAt: string;
  endAt: string;
}

export interface PurchaseState {
  status: 'loading' | 'ready' | 'failed';
  loadError: string;
  catalog: OnlineServiceItem[];
  recent: ServicePurchaseStatus[];
  buyerKind: BuyerKind | undefined;
  buyerId: string;
  serviceId: number | undefined;
  date: string;
  slots: ServiceSlot[];
  slotStatus: 'idle' | 'loading' | 'ready' | 'failed';
  slotStart: string | undefined;
  lines: Line[];
  errors: { buyer?: string; buyerId?: string; service?: string; slot?: string; lines?: string; server?: string };
  key: string;
  sending: boolean;
  result: ServicePurchaseResponse | undefined;
}

export const state: PurchaseState = {
  status: 'loading', loadError: '', catalog: [], recent: [], buyerKind: undefined, buyerId: '', serviceId: undefined, date: '', slots: [], slotStatus: 'idle',
  slotStart: undefined, lines: [], errors: {}, key: crypto.randomUUID(), sending: false, result: undefined,
};

export function newPurchase(): void {
  Object.assign(state, { buyerKind: undefined, buyerId: '', serviceId: undefined, date: '', slots: [], slotStatus: 'idle', slotStart: undefined,
    lines: [], errors: {}, key: crypto.randomUUID(), sending: false, result: undefined });
}

// Adds the chosen service at the chosen start; returns false and stores the errors when something is missing.
export function addLine(): boolean {
  const service = state.catalog.find((s) => s.serviceId === state.serviceId);
  const slot = state.slots.find((s) => s.startAt === state.slotStart);
  state.errors = { service: service ? undefined : 'Elija el servicio.', slot: slot ? undefined : 'Elija el día y el horario.' };
  if (!service || !slot) return false;
  state.lines.push({ service, startAt: slot.startAt, endAt: slot.endAt });
  Object.assign(state, { serviceId: undefined, slotStart: undefined, errors: {} });
  return true;
}

export function checkPurchase(): boolean {
  const id = Number(state.buyerId);
  state.errors = {
    buyer: state.buyerKind ? undefined : 'Elija si es paciente o cliente sin cuenta.',
    buyerId: Number.isInteger(id) && id > 0 ? undefined : 'Escriba el número.',
    lines: state.lines.length ? undefined : 'Agregue al menos un servicio.',
  };
  return !state.errors.buyer && !state.errors.buyerId && !state.errors.lines;
}

export const total = (): number => state.lines.reduce((n, l) => n + l.service.price, 0);
