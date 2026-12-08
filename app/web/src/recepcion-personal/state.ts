// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// State of «Personal»: staff of one kind and the one activation change being written (D-35; D-126).
import type { StaffKind, StaffListItem } from '../../../shared/contract.js';

export interface Change {
  employeeId: number;
  active: boolean;
  reason: string;
  error: string;
  // Folios that block a doctor's deactivation, as the server lists them (D-126) xd
  folios: string[];
  // The server's rejection, shown apart from the reason field (D-126) xd
  serverError: string;
  sending: boolean;
}

export interface StaffState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  kind: StaffKind;
  items: StaffListItem[];
  change: Change | undefined;
  done: string;
  // D-145: the last change got no answer; the list was reloaded to show what really happened xd
  unknown: boolean;
}

export const state: StaffState = { status: 'loading', error: '', kind: 'doctor', items: [], change: undefined, done: '', unknown: false };

// Reception activates and deactivates doctors and cashiers only; receptionists belong to the administrator (D-47).
export const canToggle = (item: StaffListItem): boolean => item.kind === 'doctor' || item.kind === 'cashier';
