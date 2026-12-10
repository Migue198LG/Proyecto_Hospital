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
}

export const state: FollowState = { status: 'loading', error: '', inProgress: [], followUp: [], done: '', unknown: false };
