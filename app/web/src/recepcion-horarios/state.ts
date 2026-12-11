// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// State of «Horarios de médicos»: the chosen doctor, the blocks in force and the full new weekly schedule (D-121; D-127; D-141).
import type { Doctor, RoomOccupancyItem, RoomOption, ScheduleBlockItem, Specialty } from '../../../shared/contract.js';
import { hospitalDay } from '../ui/format.js';
import { timeLabel } from './components/time-select.js';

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
  /** Every doctor's open blocks with their room, to mark the taken rooms (D-73). */
  occupancy: RoomOccupancyItem[];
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
  status: 'loading', loadError: '', specialties: [], rooms: [], occupancy: [], specialtyId: undefined, doctors: [], doctorId: undefined, blocksStatus: 'idle', blocks: [],
  draft: undefined, effectiveFrom: '', reason: '', errors: {}, folios: [], sending: false, done: '',
};

export const WEEKDAYS = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

// Starts and ends fall on the 30-minute grid ("HH:00" or "HH:30").
const onGrid = (t: string): boolean => /^\d{2}:(00|30)$/.test(t);

const minutes = (t: string): number => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
// D-97: a block fits whole in the morning (07:00 to 14:00) or afternoon (14:00 to 21:00) consultation shift; 0 when it fits in neither xd
const shiftOf = (b: DraftBlock): number => (b.startTime >= '07:00' && b.endTime <= '14:00' ? 1 : b.startTime >= '14:00' && b.endTime <= '21:00' ? 2 : 0);
// D-127: two blocks of the same day and shift may not overlap or touch; they are one block xd
const clash = (d: DraftBlock[]): boolean => d.some((a, i) => d.some((b, j) => j > i && a.weekday === b.weekday && shiftOf(a) === shiftOf(b)
  && a.startTime <= b.endTime && b.startTime <= a.endTime));

// The editor starts from the blocks that stay open (current or future), so reception changes only what differs.
export function startDraft(): void {
  state.done = '';
  state.errors = {};
  state.folios = [];
  state.draft = state.blocks.filter((b) => b.validTo === null).map((b) => ({ weekday: b.weekday, startTime: b.startTime, endTime: b.endTime, roomId: b.roomId }));
  state.effectiveFrom = hospitalDay();
  state.reason = '';
}

// Other doctors' blocks that hold this room on the block's day: those whose hours overlap the block's, or all of that day while its hours are incomplete, and
// that are still open on the first day of the new schedule. The server keeps the final word (51191).
export function roomTakers(b: DraftBlock, roomId: number): RoomOccupancyItem[] {
  if (b.weekday === undefined) return [];
  const timed = onGrid(b.startTime) && onGrid(b.endTime) && b.startTime < b.endTime;
  return state.occupancy.filter((o) => o.roomId === roomId && o.doctorId !== state.doctorId && o.weekday === b.weekday
    && (o.validTo === null || state.effectiveFrom === '' || o.validTo >= state.effectiveFrom)
    && (!timed || (o.startTime < b.endTime && b.startTime < o.endTime)));
}

// «Consultorio 204 (ocupado: Dra. Marisol Treviño Cárdenas, 7:00 a. m. a 2:00 p. m.)» when another doctor holds it at those hours.
export function roomLabel(room: RoomOption, b: DraftBlock): string {
  const takers = roomTakers(b, room.roomId);
  if (!takers.length) return room.name;
  return `${room.name} (ocupado: ${takers.map((o) => `${o.doctor}, ${timeLabel(o.startTime)} a ${timeLabel(o.endTime)}`).join('; ')})`;
}

export function emptyBlock(): DraftBlock {
  return { weekday: undefined, startTime: '', endTime: '', roomId: undefined };
}

// Checks what the screen can know (grid, shift limits, two hours, no touching blocks); the room and stranded-appointment rules stay on the server.
export function checkDraft(d: DraftBlock[]): boolean {
  state.errors = {};
  if (!d.length) state.errors.draft = 'Agregue al menos un bloque.';
  else if (d.length > 70) state.errors.draft = 'Son demasiados bloques.';
  else if (d.some((b) => !b.weekday || !b.startTime || !b.endTime || !b.roomId)) state.errors.draft = 'Complete día, inicio, fin y consultorio de cada bloque.';
  else if (d.some((b) => !onGrid(b.startTime) || !onGrid(b.endTime))) state.errors.draft = 'Las horas van en punto o y media (por ejemplo 07:00 o 07:30).';
  else if (d.some((b) => b.startTime >= b.endTime)) state.errors.draft = 'En cada bloque el inicio va antes del fin.';
  else if (d.some((b) => shiftOf(b) === 0)) state.errors.draft = 'Cada bloque cabe en el turno matutino (7:00 a. m. a 2:00 p. m.) o en el vespertino (2:00 p. m. a 9:00 p. m.).';
  else if (d.some((b) => minutes(b.endTime) - minutes(b.startTime) < 120)) state.errors.draft = 'Cada bloque mide al menos dos horas, lo que dura una consulta.';
  else if (clash(d)) state.errors.draft = 'Dos bloques del mismo día y turno no pueden traslaparse ni tocarse: únalos en uno.';
  if (!state.effectiveFrom) state.errors.effectiveFrom = 'Elija desde qué día aplica.';
  else if (state.effectiveFrom < hospitalDay()) state.errors.effectiveFrom = 'No puede ser un día pasado.';
  return !state.errors.draft && !state.errors.effectiveFrom;
}
