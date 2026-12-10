// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR. xd
// State of «Pagar con línea de captura» (D-139): the folio and reference typed, the status found and the result of the simulated payment (D-38). xd
import type { PublicPaymentResult, PublicPaymentStatus } from '../../../shared/contract.js';

export type Key = 'folio' | 'reference';

export interface LineState {
  values: Record<Key, string>;
  errors: Partial<Record<Key, string>>;
  alert: string;
  /** The request on its way: only its own button shows the busy text. xd */
  busy: 'search' | 'pay' | 'recheck' | undefined;
  /** The cleaned pair the status was found with; the payment sends the same pair. xd */
  pair: { folio: string; reference: string } | undefined;
  status: PublicPaymentStatus | undefined;
  result: PublicPaymentResult | undefined;
  /** The result of the last payment is unknown: its answer was lost and the re-read failed too (D-145). xd */
  unknown: boolean;
  /** A payment was tried on this line since it was found: only then is a paid line known to be of a current appointment. xd */
  tried: boolean;
  /** One key per payment attempt: a retry after a lost answer reuses it, a new attempt after a decline gets another. xd */
  key: string;
  /** Counts the requests started or abandoned: a late answer of an older one is ignored. xd */
  attempt: number;
}

export const state: LineState = {
  values: { folio: '', reference: '' }, errors: {}, alert: '', busy: undefined, pair: undefined, status: undefined, result: undefined, unknown: false, tried: false, key: crypto.randomUUID(), attempt: 0,
};

export const cleanFolio = (v: string): string => v.trim().toUpperCase();
export const cleanReference = (v: string): string => v.replace(/\s/g, '');

/** The form stays editable all the time: false when it no longer holds that pair. xd */
export const holds = (pair: LineState['pair']): boolean => pair?.folio === cleanFolio(state.values.folio) && pair.reference === cleanReference(state.values.reference);
/** Whether the form still names the line found below it. xd */
export const sameLine = (): boolean => holds(state.pair);

export function validate(): Key[] {
  state.errors = {};
  if (!/^CIT-\d{4}-\d{6}$/.test(cleanFolio(state.values.folio))) state.errors.folio = 'Escriba el folio como aparece en su comprobante, por ejemplo CIT-2026-000073.';
  if (!/^\d{20}$/.test(cleanReference(state.values.reference))) state.errors.reference = 'La referencia de pago tiene 20 dígitos.';
  return Object.keys(state.errors) as Key[];
}

/** Back to the empty form for another appointment. xd */
export function reset(): void {
  state.attempt += 1;
  Object.assign(state, { pair: undefined, status: undefined, result: undefined, unknown: false, tried: false, alert: '', errors: {}, values: { folio: '', reference: '' }, key: crypto.randomUUID() });
}
