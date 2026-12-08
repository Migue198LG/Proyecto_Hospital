// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR.
// State of «Pagar con línea de captura» (D-139): the folio and reference typed, the line found and the result of the simulated payment (D-38).
import type { PublicCaptureLine, PublicPaymentResponse } from '../../../shared/contract.js';

export type Key = 'folio' | 'reference';

export interface LineState {
  values: Record<Key, string>;
  errors: Partial<Record<Key, string>>;
  alert: string;
  busy: boolean;
  line: PublicCaptureLine | undefined;
  paid: PublicPaymentResponse | undefined;
  // One key per payment attempt: a retry after a lost answer reuses it and gets the stored result
  key: string;
}

export const state: LineState = {
  values: { folio: '', reference: '' }, errors: {}, alert: '', busy: false, line: undefined, paid: undefined, key: crypto.randomUUID(),
};

export const cleanFolio = (v: string): string => v.trim().toUpperCase();
export const cleanReference = (v: string): string => v.replace(/\s/g, '');

export function validate(): Key[] {
  state.errors = {};
  if (!/^CIT-\d{4}-\d{6}$/.test(cleanFolio(state.values.folio))) state.errors.folio = 'Escriba el folio como aparece en su comprobante, por ejemplo CIT-2026-000073.';
  if (!/^\d{20}$/.test(cleanReference(state.values.reference))) state.errors.reference = 'La referencia de pago tiene 20 dígitos.';
  return Object.keys(state.errors) as Key[];
}
