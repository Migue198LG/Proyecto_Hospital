// Owner: team front-caja (UI-K04). Other teams change this file only through a reviewed PR.
// State of «Recibos»: the latest receipts and the one opened (a collected sale is final, D-119).
import type { CashierReceipt, CashierReceiptDetail, CashierReceiptServiceLine } from '../../../shared/contract.js';

export interface Opened {
  folio: string;
  status: 'loading' | 'ready' | 'failed';
  error: string;
  detail: CashierReceiptDetail | undefined;
  services: CashierReceiptServiceLine[];
}

export interface ReceiptsState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  receipts: CashierReceipt[];
  filter: string;
  opened: Opened | undefined;
}

export const state: ReceiptsState = { status: 'loading', error: '', receipts: [], filter: '', opened: undefined };

export function visible(): CashierReceipt[] {
  const f = state.filter.trim().toLowerCase();
  return f ? state.receipts.filter((r) => r.folio.toLowerCase().includes(f) || r.buyer.toLowerCase().includes(f)) : state.receipts;
}
