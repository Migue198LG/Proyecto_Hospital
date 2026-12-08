// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// State of «Horarios de médicos»: the chosen doctor, the blocks in force and the full new weekly schedule (D-121; D-127; D-141).
import type { Doctor, RoomOption, ScheduleBlockItem, Specialty } from '../../../shared/contract.js';
import { hospitalDay } from '../ui/format.js';

export interface DraftBlock {
  weekday: number | undefined;
  startTime: string;
  endTime: string;
  roomId: number | undefined;
}

export interface ScheduleState {
  status: 'loading' | 'ready' | 'failed';
  loadError: string;
  specialties: Specialty[];
  rooms: RoomOption[];
  specialtyId: number | undefined;
  doctors: Doctor[];
  doctorId: number | undefined;
  blocksStatus: 'idle' | 'loading' | 'ready' | 'failed';
  blocks: ScheduleBlockItem[];
  draft: DraftBlock[] | undefined;
  effectiveFrom: string;
  reason: string;
  errors: { draft?: string; effectiveFrom?: string; server?: string };
  folios: string[];
  sending: boolean;
  done: string;
}

export const state: ScheduleState = {
  status: 'loading', loadError: '', specialties: [], rooms: [], specialtyId: undefined, doctors: [], doctorId: undefined, blocksStatus: 'idle', blocks: [],
  draft: undefined, effectiveFrom: '', reason: '', errors: {}, folios: [], sending: false, done: '',
};

export const WEEKDAYS = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

// Starts and ends fall on the 30-minute grid ("HH:00" or "HH:30").
const onGrid = (t: string): boolean => /^\d{2}:(00|30)$/.test(t);

// The editor starts from the blocks that stay open (current or future), so reception changes only what differs.
export function startDraft(): void {
  state.done = '';
  state.errors = {};
  state.folios = [];
  state.draft = state.blocks.filter((b) => b.validTo === null).map((b) => ({ weekday: b.weekday, startTime: b.startTime, endTime: b.endTime, roomId: b.roomId }));
  state.effectiveFrom = hospitalDay();
  state.reason = '';
}

export function emptyBlock(): DraftBlock {
  return { weekday: undefined, startTime: '', endTime: '', roomId: undefined };
}

// Checks what the screen can know; the shift, room and stranded-appointment rules stay on the server.
export function checkDraft(d: DraftBlock[]): boolean {
  state.errors = {};
  if (!d.length) state.errors.draft = 'Agregue al menos un bloque.';
  else if (d.length > 70) state.errors.draft = 'Son demasiados bloques.';
  else if (d.some((b) => !b.weekday || !b.startTime || !b.endTime || !b.roomId)) state.errors.draft = 'Complete día, inicio, fin y consultorio de cada bloque.';
  else if (d.some((b) => !onGrid(b.startTime) || !onGrid(b.endTime))) state.errors.draft = 'Las horas van en punto o y media (por ejemplo 07:00 o 07:30).';
  else if (d.some((b) => b.startTime >= b.endTime)) state.errors.draft = 'En cada bloque el inicio va antes del fin.';
  if (!state.effectiveFrom) state.errors.effectiveFrom = 'Elija desde qué día aplica.';
  else if (state.effectiveFrom < hospitalDay()) state.errors.effectiveFrom = 'No puede ser un día pasado.';
  return !state.errors.draft && !state.errors.effectiveFrom;
}
