// Owner: team front-caja (UI-K01, UI-K03). Other teams change this file only through a reviewed PR.
// State of «Venta»: buyer, service lines to collect, medications, prescription verification and the receipt (D-49; D-56; D-83).
import type {
  CashierBuyer, CashierMedication, CashierPrescription, CashierSaleResponse, CashierServiceLine, CashierServicePurchase,
} from '../../../shared/contract.js';

export type BuyerMode = 'registered' | 'name';
export type Source = 'hospital' | 'external';
export type Status = 'idle' | 'loading' | 'ready' | 'failed';

export interface MedLine {
  med: CashierMedication;
  quantity: number;
}

export interface SaleErrors {
  buyer?: string; query?: string; buyerName?: string; med?: string; quantity?: string; lines?: string;
  source?: string; folio?: string; confirmed?: string; antibiotic?: string; server?: string;
}

export interface SaleState {
  status: 'loading' | 'ready' | 'failed';
  loadError: string;
  medications: CashierMedication[];
  purchases: CashierServicePurchase[];
  mode: BuyerMode | undefined;
  query: string;
  results: CashierBuyer[];
  resultStatus: Status;
  buyer: CashierBuyer | undefined;
  buyerName: string;
  services: CashierServiceLine[];
  serviceStatus: Status;
  // The server's reason when the buyer's services could not be read xd
  serviceError: string;
  chosen: Set<number>;
  lookupFolio: string;
  lookup: CashierPrescription | undefined;
  lookupStatus: Status;
  lookupError: string;
  medId: number | undefined;
  quantity: string;
  lines: MedLine[];
  source: Source | undefined;
  folio: string;
  confirmed: boolean;
  antibioticRecorded: boolean;
  errors: SaleErrors;
  token: string;
  sending: boolean;
  receipt: CashierSaleResponse | undefined;
}

const fresh = (): Omit<SaleState, 'status' | 'loadError' | 'medications' | 'purchases'> => ({
  mode: undefined, query: '', results: [], resultStatus: 'idle', buyer: undefined, buyerName: '', services: [], serviceStatus: 'idle', serviceError: '', chosen: new Set(),
  lookupFolio: '', lookup: undefined, lookupStatus: 'idle', lookupError: '', medId: undefined, quantity: '1', lines: [], source: undefined, folio: '',
  confirmed: false, antibioticRecorded: false, errors: {}, token: crypto.randomUUID(), sending: false, receipt: undefined,
});

export const state: SaleState = { status: 'loading', loadError: '', medications: [], purchases: [], ...fresh() };

export function newSale(): void {
  Object.assign(state, fresh());
}

// The mandatory service lines are always collected; the others only when the cashier marks them.
export function chooseServices(lines: CashierServiceLine[]): void {
  state.services = lines;
  state.chosen = new Set(lines.filter((l) => l.mandatory).map((l) => l.requestId));
}

export const needsPrescription = (): boolean => state.lines.some((l) => l.med.prescriptionRequired);
export const hasAntibiotic = (): boolean => state.lines.some((l) => l.med.antibiotic);
// A sale with a hospital prescription is the prescription's patient's: no buyer, or that patient; the server checks it (D-119 point 3; 51260).
export const hospitalPrescription = (): boolean => needsPrescription() && state.source === 'hospital';
export const chosenServices = (): CashierServiceLine[] => state.services.filter((l) => state.chosen.has(l.requestId));

export function total(): number {
  const cents = state.lines.reduce((n, l) => n + Math.round(l.med.unitPrice * 100) * l.quantity, 0) + chosenServices().reduce((n, l) => n + Math.round(l.price * 100), 0);
  return cents / 100;
}

// Adds the chosen medication; a medication already in the sale adds to its quantity.
export function addMedication(): boolean {
  const med = state.medications.find((m) => m.medicationId === state.medId);
  const qty = Number(state.quantity);
  const current = state.lines.find((l) => l.med.medicationId === state.medId)?.quantity ?? 0;
  state.errors = {
    med: med ? undefined : 'Elija el medicamento.',
    quantity: !Number.isInteger(qty) || qty < 1 ? 'Escriba una cantidad entera mayor que cero.' : med && current + qty > med.stock ? `Solo hay ${med.stock} en existencia.` : undefined,
  };
  if (!med || state.errors.quantity) return false;
  const line = state.lines.find((l) => l.med.medicationId === med.medicationId);
  if (line) line.quantity += qty;
  else state.lines.push({ med, quantity: qty });
  Object.assign(state, { medId: undefined, quantity: '1', errors: {} });
  return true;
}

export function checkSale(): boolean {
  const e: SaleErrors = {};
  if (hospitalPrescription()) {
    if (state.mode === 'name' || state.buyer?.kind === 'walk_in') e.source = 'Con receta del hospital, la venta queda a nombre del paciente de la receta: elija a ese paciente o no elija comprador.';
  } else if (!state.mode) e.buyer = 'Elija el tipo de comprador.';
  else if (state.mode === 'registered' && !state.buyer) e.buyer = 'Busque y elija al comprador.';
  else if (state.mode === 'name' && !state.buyerName.trim()) e.buyerName = 'Escriba el nombre del comprador.';
  if (!state.lines.length && !state.chosen.size) e.lines = 'Agregue un medicamento o marque un servicio por cobrar.';
  if (needsPrescription()) {
    if (!state.source) e.source = 'Elija el origen de la receta.';
    if (state.source === 'hospital' && !state.folio.trim()) e.folio = 'Escriba el folio de la receta del hospital.';
    if (!state.confirmed) e.confirmed = 'Confirme que verificó la receta.';
    if (hasAntibiotic()) {
      if (!state.antibioticRecorded) e.antibiotic = 'Confirme que anotó el registro del antibiótico.';
    }
  }
  state.errors = e;
  return Object.values(e).every((v) => v === undefined);
}
