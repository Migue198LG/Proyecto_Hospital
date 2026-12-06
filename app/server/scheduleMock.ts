// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory doctor schedules and absences for USE_MOCKS=true (027_personal_horarios.sql; SPEC-011). It repeats the shape rules of the procedures (JSON shape, shift fit, at
// least 120 minutes, 30-minute break between blocks of one shift (P-03, PROVISIONAL), room conflict D-73, past dates, absence rules) so the screens can be built. It does NOT
// prove the SQL (that is espanol/DB/pruebas/prueba_horarios.sql) and it knows no appointments, so it never rejects a change for stranding appointments. xd
import type { AddAbsenceRequest, ChangeScheduleRequest, ChangeScheduleResponse, DoctorAbsenceItem, RoomOption, ScheduleBlockItem } from '../shared/contract.js';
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
const MIN_BREAK = 30;

interface Block { blockId: number; doctorId: number; weekday: number; start: number; end: number; shift: 'morning' | 'afternoon'; roomId: number; from: string; to: string | null }
interface Absence { absenceId: number; doctorId: number; startDate: string; startMin: number | null; endDate: string; endMin: number | null; reason: string | null }

let blocks: Block[] = [];
let absences: Absence[] = [];
let nextBlock = 1;
let nextAbsence = 1;

export function resetMockSchedules(): void {
  blocks = [];
  absences = [];
  nextBlock = 1;
  nextAbsence = 1;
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
      if (a.weekday === b.weekday && a.shift === b.shift && a.start < b.end + MIN_BREAK && b.start < a.end + MIN_BREAK) throw new AppError('SCHEDULE_RULE');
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
  for (const b of toClose) b.to = addDays(from, -1);
  for (const w of toOpen) blocks.push({ blockId: nextBlock++, doctorId, weekday: w.weekday, start: w.start, end: w.end, shift: w.shift as 'morning' | 'afternoon', roomId: w.roomId, from, to: null });
  return { doctorId, effectiveFrom: from, openedBlocks: toOpen.length, closedBlocks: toClose.length, blocks: listBlocks(doctorId) };
}

export function listAbsences(doctorId: number): DoctorAbsenceItem[] {
  const today = localToday();
  return absences
    .filter((a) => a.doctorId === doctorId && a.endDate >= today)
    .sort((a, b) => a.startDate.localeCompare(b.startDate) || (a.startMin ?? 0) - (b.startMin ?? 0))
    .map((a) => ({ absenceId: a.absenceId, doctorId: a.doctorId, startDate: a.startDate, startTime: a.startMin === null ? null : hhmm(a.startMin), endDate: a.endDate, endTime: a.endMin === null ? null : hhmm(a.endMin), reason: a.reason }));
}

export function addAbsence(doctorId: number, req: AddAbsenceRequest): DoctorAbsenceItem {
  assertDoctor(doctorId);
  const startMin = req.startTime === undefined ? null : minutes(req.startTime);
  const endMin = req.endTime === undefined ? null : minutes(req.endTime);
  const startMs = Date.parse(`${req.startDate}T00:00:00Z`) + (startMin ?? 0) * 60000;
  const endMs = endMin === null ? Date.parse(`${req.endDate}T00:00:00Z`) + 86400000 : Date.parse(`${req.endDate}T00:00:00Z`) + endMin * 60000;
  const nowLocal = Date.now() - 6 * 3600000;
  // Whole days may start today; with times the instant is compared. At most 366 days counting both ends; not starting over a year from today xd
  const startPast = startMin === null ? req.startDate < localToday() : startMs < nowLocal;
  if (startPast || endMs <= startMs || req.startDate > addDays(localToday(), 366) || Date.parse(`${req.endDate}T00:00:00Z`) > Date.parse(`${req.startDate}T00:00:00Z`) + 365 * 86400000) throw new AppError('ABSENCE_RULE');
  const a: Absence = { absenceId: nextAbsence++, doctorId, startDate: req.startDate, startMin, endDate: req.endDate, endMin, reason: req.reason ?? null };
  absences.push(a);
  return listAbsences(doctorId).find((x) => x.absenceId === a.absenceId)!;
}
