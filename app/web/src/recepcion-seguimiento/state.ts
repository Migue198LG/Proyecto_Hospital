// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// State of «Consultas en curso»: consultations reception may declare incomplete (D-92; D-140) and the follow-up list.
import type { ReceptionFollowUpItem, ReceptionInProgressItem } from '../../../shared/contract.js';

export type Care = 'none' | 'partial';

export interface Declaration {
  folio: string;
  care: Care | undefined;
  reason: string;
  errors: { care?: string; reason?: string; server?: string };
  sending: boolean;
}

export interface FollowState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  inProgress: ReceptionInProgressItem[];
  followUp: ReceptionFollowUpItem[];
  declaration: Declaration | undefined;
  done: string;
}

export const state: FollowState = { status: 'loading', error: '', inProgress: [], followUp: [], declaration: undefined, done: '' };

export function startDeclaration(folio: string): void {
  state.done = '';
  state.declaration = { folio, care: undefined, reason: '', errors: {}, sending: false };
}

export function checkDeclaration(d: Declaration): boolean {
  d.errors = {};
  if (!d.care) d.errors.care = 'Elija si hubo atención.';
  if (!d.reason.trim()) d.errors.reason = 'Escriba el motivo administrativo.';
  return !d.errors.care && !d.errors.reason;
}
