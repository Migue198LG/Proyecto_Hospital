// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// State of «Consultas en curso»: consultations reception may declare incomplete (D-92; D-140) and the follow-up list.
import type { ReceptionFollowUpItem, ReceptionInProgressItem } from '../../../shared/contract.js';

export interface FollowState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  inProgress: ReceptionInProgressItem[];
  followUp: ReceptionFollowUpItem[];
  done: string;
  // D-145: the last declaration got no answer; the lists were reloaded xd
  unknown: boolean;
  // The server's rejection, shown on the page because its consultation may no longer be in the list xd
  failure: string;
}

export const state: FollowState = { status: 'loading', error: '', inProgress: [], followUp: [], done: '', unknown: false, failure: '' };
