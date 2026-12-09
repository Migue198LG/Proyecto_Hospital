// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory doctor schedules for USE_MOCKS=true (027_personal_horarios.sql; SPEC-011; no absences, D-132). It repeats the shape rules of the procedures (JSON shape, shift fit, at
// least 120 minutes, two blocks of one shift may not overlap or touch and no break is imposed (D-127), room conflict D-73, past dates) so the screens can be built. Every
// simulated doctor starts with a seeded weekly schedule that follows its shift and days. It does NOT prove the SQL (that is espanol/DB/pruebas/prueba_horarios.sql). Block 5 (D-141):
// it knows two seeded appointments of one doctor (one in state 1 and one in state 2), so a change that would leave them outside the schedule is SCHEDULE_STRANDS_APPOINTMENTS with
// their folios; as in the procedure, only an appointment that fits today and would no longer fit counts, so a doctor with no schedule is never blocked. xd
import type { ChangeScheduleRequest, ChangeScheduleResponse, RoomOption, ScheduleBlockItem } from '../shared/contract.js';
import { AppError } from './errors.js';
import * as mocks from './mocks.js';

const ROOMS: Array<RoomOption & { active: boolean }> = [
  { roomId: 1, code: '101', name: 'Consultorio 101', floor: 1, active: true },
  { roomId: 2, code: '102', name: 'Consultorio 102', floor: 1, active: true },
  { roomId: 3, code: '201', name: 'Consultorio 201', floor: 2, active: true },
  { roomId: 4, code: '202', name: 'Consultorio 202 (inactivo)', floor: 2, active: false },
];
const DAYS = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
const MIN_BLOCK = 120;

interface Block { blockId: number; doctorId: number; weekday: number; start: number; end: number; shift: 'morning' | 'afternoon'; roomId: number; from: string; to: string | null }

let blocks: Block[] = [];
let nextBlock = 1;

// D-141: appointments in effective state 1 or 2 of a simulated doctor (Dra. Demo Cuatro, afternoons Monday to Friday), a Monday and a Tuesday at 15:00 local about three weeks ahead xd
interface SeededAppointment { folio: string; doctorId: number; startMs: number }
const OFFSET_MS = 6 * 3600000;
function nextWeekdayAt(weekday: number, hour: number, minDaysAhead: number): number {
  const local = new Date(Date.now() - OFFSET_MS + minDaysAhead * 86400000);
  while (((local.getUTCDay() + 6) % 7) + 1 !== weekday) local.setUTCDate(local.getUTCDate() + 1);
  return Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate(), hour) + OFFSET_MS;
}
const seededAppointments = (): SeededAppointment[] => [
  { folio: 'CIT-2026-000601', doctorId: 4, startMs: nextWeekdayAt(1, 15, 21) }, // state 2
  { folio: 'CIT-2026-000602', doctorId: 4, startMs: nextWeekdayAt(2, 15, 21) }, // state 1
];
let appointments: SeededAppointment[] = seededAppointments();

// The weekday numbers of mocks.listDoctors (names) as the procedures number them: 1 Monday to 7 Sunday xd
const DAY_NUMBER: Record<string, number> = { Lunes: 1, Martes: 2, Miércoles: 3, Jueves: 4, Viernes: 5, Sábado: 6, Domingo: 7 };

// One whole-shift block per working day for every simulated doctor, valid since before today; rooms rotate so no two doctors share a room at the same hours xd
function seededBlocks(): Block[] {
  const out: Block[] = [];
  let id = 1;
  for (const doctor of mocks.listSpecialties().flatMap((s) => mocks.listDoctors(s.id))) {
    const morning = doctor.shift === 'Matutino';
    for (const day of doctor.days) {
      out.push({ blockId: id++, doctorId: doctor.id, weekday: DAY_NUMBER[day]!, start: morning ? 420 : 840, end: morning ? 840 : 1260, shift: morning ? 'morning' : 'afternoon', roomId: ((doctor.id - 1) % 3) + 1, from: '2026-01-01', to: null });
    }
  }
  return out;
}

// seed=false starts with no schedule at all (the tests of the change rules) xd
export function resetMockSchedules(seed = true): void {
  blocks = seed ? seededBlocks() : [];
  nextBlock = blocks.length + 1;
  appointments = seededAppointments();
}

const hhmm = (m: number) => `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;
const minutes = (t: string) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
const localToday = () => new Date(Date.now() - 6 * 3600000).toISOString().slice(0, 10);
const addDays = (d: string, n: number) => new Date(Date.parse(`${d}T00:00:00Z`) + n * 86400000).toISOString().slice(0, 10);

function assertDoctor(doctorId: number): void {
  const ids = new Set(mocks.listSpecialties().flatMap((s) => mocks.listDoctors(s.id).map((d) => d.id)));
  if (!ids.has(doctorId)) throw new AppError('DOCTOR_OR_SPECIALTY_INACTIVE');
}

function item(b: Block): ScheduleBlockItem {
  const today = localToday();
  const room = ROOMS.find((r) => r.roomId === b.roomId)!;
  return {
    blockId: b.blockId, doctorId: b.doctorId, weekday: b.weekday, weekdayName: DAYS[b.weekday - 1]!, shift: b.shift, startTime: hhmm(b.start), endTime: hhmm(b.end),
    roomId: b.roomId, roomCode: room.code, validFrom: b.from, validTo: b.to, isCurrent: b.from <= today, isFuture: b.from > today,
  };
}

export function listBlocks(doctorId: number): ScheduleBlockItem[] {
  const today = localToday();
  return blocks
    .filter((b) => b.doctorId === doctorId && (b.to === null || b.to >= today))
    .sort((a, b) => a.weekday - b.weekday || a.start - b.start || a.blockId - b.blockId)
    .map(item);
}

export function listRooms(): RoomOption[] {
  return ROOMS.filter((r) => r.active).map(({ roomId, code, name, floor }) => ({ roomId, code, name, floor }));
}

export function changeSchedule(doctorId: number, req: ChangeScheduleRequest): ChangeScheduleResponse {
  assertDoctor(doctorId);
  const from = req.effectiveFrom;
  if (from < localToday() || from > addDays(localToday(), 366)) throw new AppError('SCHEDULE_RULE');
  const wanted = req.blocks.map((b) => ({ weekday: b.weekday, start: minutes(b.startTime), end: minutes(b.endTime), roomId: b.roomId, shift: '' as 'morning' | 'afternoon' | '' }));
  for (const w of wanted) {
    if (w.start >= w.end) throw new AppError('VALIDATION_ERROR');
    if (w.start >= 420 && w.end <= 840) w.shift = 'morning';
    else if (w.start >= 840 && w.end <= 1260) w.shift = 'afternoon';
    if (w.shift === '' || w.end - w.start < MIN_BLOCK) throw new AppError('SCHEDULE_RULE');
    const room = ROOMS.find((r) => r.roomId === w.roomId);
    if (!room || !room.active) throw new AppError('SCHEDULE_RULE');
  }
  for (const [i, a] of wanted.entries()) {
    for (const b of wanted.slice(i + 1)) {
      // D-73/RN-13: one room per doctor, weekday and shift (PROVISIONAL) xd
      if (a.weekday === b.weekday && a.shift === b.shift && a.roomId !== b.roomId) throw new AppError('SCHEDULE_RULE');
      // D-127: no break is imposed, but two blocks of one shift may not overlap or touch xd
      if (a.weekday === b.weekday && a.shift === b.shift && a.start <= b.end && b.start <= a.end) throw new AppError('SCHEDULE_RULE');
    }
  }
  const mine = blocks.filter((b) => b.doctorId === doctorId);
  const same = (b: Block, w: { weekday: number; start: number; end: number; roomId: number }) => b.weekday === w.weekday && b.start === w.start && b.end === w.end && b.roomId === w.roomId;
  if (mine.some((b) => b.from >= from || (b.to !== null && b.to >= from))) {
    const open = mine.filter((b) => b.to === null);
    const unchanged = wanted.every((w) => open.some((b) => same(b, w))) && open.every((b) => wanted.some((w) => same(b, w)));
    throw new AppError(unchanged ? 'SCHEDULE_UNCHANGED' : 'SCHEDULE_RULE');
  }
  const current = mine.filter((b) => b.from < from && (b.to === null || b.to >= from));
  const toClose = current.filter((b) => !(b.to === null && wanted.some((w) => same(b, w))));
  const toOpen = wanted.filter((w) => !current.some((b) => b.to === null && same(b, w)));
  if (toClose.length === 0 && toOpen.length === 0) throw new AppError('SCHEDULE_UNCHANGED');
  // D-73: another doctor holds the room at overlapping hours and validity xd
  for (const w of toOpen) {
    if (blocks.some((o) => o.doctorId !== doctorId && o.roomId === w.roomId && o.weekday === w.weekday && o.start < w.end && w.start < o.end && (o.to === null || o.to >= from))) {
      throw new AppError('SCHEDULE_ROOM_CONFLICT');
    }
  }
  // D-141 (051192): an appointment that fits today and would stay outside the new schedule stops the change, named by its folio xd
  const localOf = (ms: number) => new Date(ms - OFFSET_MS);
  const dateOf = (ms: number) => localOf(ms).toISOString().slice(0, 10);
  const weekdayOf = (ms: number) => ((localOf(ms).getUTCDay() + 6) % 7) + 1;
  const minuteOf = (ms: number) => localOf(ms).getUTCHours() * 60 + localOf(ms).getUTCMinutes();
  const fits = (a: { weekday: number; start: number; end: number }, ms: number) => a.weekday === weekdayOf(ms) && a.start <= minuteOf(ms) && minuteOf(ms) + MIN_BLOCK <= a.end;
  const stranded = appointments
    .filter((a) => a.doctorId === doctorId && dateOf(a.startMs) >= from)
    .filter((a) => mine.some((b) => b.from <= dateOf(a.startMs) && (b.to === null || b.to >= dateOf(a.startMs)) && fits(b, a.startMs)) && !wanted.some((w) => fits(w, a.startMs)))
    .map((a) => a.folio)
    .sort()
    .slice(0, 20);
  if (stranded.length > 0) throw new AppError('SCHEDULE_STRANDS_APPOINTMENTS', undefined, undefined, stranded);
  for (const b of toClose) b.to = addDays(from, -1);
  for (const w of toOpen) blocks.push({ blockId: nextBlock++, doctorId, weekday: w.weekday, start: w.start, end: w.end, shift: w.shift as 'morning' | 'afternoon', roomId: w.roomId, from, to: null });
  return { doctorId, effectiveFrom: from, openedBlocks: toOpen.length, closedBlocks: toClose.length, blocks: listBlocks(doctorId) };
}

resetMockSchedules(); // the simulated doctors start with their seeded schedule xd
