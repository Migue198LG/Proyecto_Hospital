// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// State of «Revisión» (UI-P03, step 2): the draft from step 1 and what happened when confirming.
import { readBooking, type BookingDraft } from '../paciente-comun/draft.js';
import { isoAt } from '../ui/days.js';

export type Outcome = '' | 'taken' | 'pending' | 'failed';

export interface ReviewState {
  draft: BookingDraft | undefined;
  outcome: Outcome;
  sending: boolean;
}

export const state: ReviewState = { draft: readBooking(), outcome: '', sending: false };

export const startAt = (d: BookingDraft): string => isoAt(d.day, d.start);
export const backHref = (d: BookingDraft | undefined): string => `/final/paciente/agendar.html${d?.caseId ? `?caso=${encodeURIComponent(d.caseId)}` : ''}`;
