// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The page state of UI-D02: the appointment, the consultation, the form and the autosave status; one object and the functions that change it. xd
import type { ConsultationDetail, DoctorPatientFile, SaveConsultationRequest } from '../../../../../shared/contract.js';
import type { Appt } from '../comun/citas.js';
import type { DoctorFrame } from '../comun/marco.js';
import type { SaveBar } from './components/save-bar.js';
import type { Draft } from './draft.js';

/** Why the last autosave did not go through, or 'none'; 'unknown' when its answer was lost and it could not be checked. xd */
export type Problem = 'none' | 'failed' | 'unknown' | 'conflict' | 'off_network' | 'bad_number';

/** A message above the page content: 'alert' is an error, 'warn' a note. xd */
export interface Notice {
  kind: 'alert' | 'warn';
  text: string;
}

export interface ConsultState {
  folio: string;
  dayHint: string;
  appt: Appt | undefined;
  detail: ConsultationDetail | null;
  /** The patient's record while the consultation is in progress (UI-D03). xd */
  file: DoctorPatientFile | null;
  /** The Spanish message when the record could not be read for a reason other than «not open»; empty otherwise. xd */
  fileProblem: string;
  draft: Draft | undefined;
  /** The server's opaque revision of what is saved. xd */
  revision: string;
  savedAt: string;
  dirty: boolean;
  saving: boolean;
  problem: Problem;
  problemText: string;
  timer: number;
  /** The saves whose answer was lost since the last confirmed one; the server may hold one of them. xd */
  lost: SaveConsultationRequest[];
  notice: Notice | undefined;
  bar: SaveBar | undefined;
}

export const state: ConsultState = {
  folio: '',
  dayHint: '',
  appt: undefined,
  detail: null,
  file: null,
  fileProblem: '',
  draft: undefined,
  revision: '',
  savedAt: '',
  dirty: false,
  saving: false,
  problem: 'none',
  problemText: '',
  timer: 0,
  lost: [],
  notice: undefined,
  bar: undefined,
};

/** The page no longer shows a form (closed, incomplete, not found): nothing is pending, so leaving the page asks nothing. xd */
export function leaveForm(): void {
  clearTimeout(state.timer);
  state.draft = undefined;
  state.lost = [];
  state.dirty = false;
  state.problem = 'none';
}

/** What the views call back; page.ts builds it. xd */
export interface Actions {
  start: (button: HTMLButtonElement) => Promise<void>;
  edited: () => void;
  retrySave: () => void;
  reloadSaved: () => Promise<void>;
  askClose: () => void;
  askIncomplete: () => void;
}

/** What the flows need of the page: the frame and the ways to draw again or reload after a change. xd */
export interface Page {
  frame: DoctorFrame;
  redraw: (notice?: Notice) => void;
  /** Reads again after the server said the consultation is no longer in progress, and shows why. xd */
  reloadWith: (error: unknown) => Promise<void>;
  reloadQuietly: () => Promise<void>;
}
