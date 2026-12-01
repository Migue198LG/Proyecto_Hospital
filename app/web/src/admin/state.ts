// Owner: team admin-caja (UI-A08). Other teams change this file only through a reviewed PR. xd
// The page state: one typed object and the functions that change it. xd
import type { AdminReviewItem, ErrorCode } from '../../../shared/contract.js';

export interface AdminState {
  status: 'loading' | 'ready' | 'failed';
  items: AdminReviewItem[];
  errorCode: ErrorCode | undefined;
  errorMessage: string | undefined;
}

export const state: AdminState = { status: 'loading', items: [], errorCode: undefined, errorMessage: undefined };

export function setLoading(): void {
  state.status = 'loading';
  state.errorCode = undefined;
  state.errorMessage = undefined;
}

export function setReady(items: AdminReviewItem[]): void {
  state.status = 'ready';
  state.items = items;
}

export function setFailed(code: ErrorCode, message: string): void {
  state.status = 'failed';
  state.errorCode = code;
  state.errorMessage = message;
}
