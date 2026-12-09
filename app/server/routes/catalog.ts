// Owner: team api. Other teams change this file only through a reviewed PR. xd
import { Router, type ErrorRequestHandler } from 'express';
import type { Doctor, Slot, Specialty } from '../../shared/contract.js';
import { optionalPatientSubject } from '../auth.js';
import { execProc, sql } from '../db.js';
import { config } from '../config.js';
import { PARAMS, PROC_DOCTOR_SLOTS, PROC_LIST_DOCTORS, PROC_LIST_SPECIALTIES } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import * as scheduleMock from '../scheduleMock.js';
import { toOffsetIso } from '../time.js';

export const catalogRouter = Router();

// ---- Input validation helpers, also used by appointments.ts and patients.ts xd

// Largest value of a SQL Server int column; a bigger id could never exist. xd
export const MAX_SQL_INT = 2_147_483_647;

// Largest value of a SQL Server smallint column; the database stores specialty ids as smallint. xd
export const MAX_SQL_SMALLINT = 32_767;

// True for a whole number from 1 to max (used for ids that arrive as JSON numbers). xd
export function isId(value: unknown, max: number = MAX_SQL_INT): value is number {
  return typeof value === 'number' && Number.isInteger(value) && value >= 1 && value <= max;
}

// Reads an id that arrives as text (URL path or query string): only digits, no sign, no leading zero. xd
// Anything else (missing, empty, "abc", "0", "-1", "1.5", a repeated parameter) throws VALIDATION_ERROR. xd
export function parseIdText(value: unknown, max: number = MAX_SQL_INT): number {
  if (typeof value !== 'string' || !/^[1-9]\d*$/.test(value)) throw new AppError('VALIDATION_ERROR');
  const n = Number(value);
  if (!isId(n, max)) throw new AppError('VALIDATION_ERROR');
  return n;
}

// True when year, month and day form a real calendar date (2026-02-30 and 2026-13-01 are false). xd
// Date.parse is not enough: it rolls 2026-02-30 over to March 2 instead of rejecting it. xd
export function isRealDate(year: number, month: number, day: number): boolean {
  // The SQL Server driver (tedious) rejects dates it cannot store (year 0000, 0001-01-01) with a parameter error xd
  // that would become a 500; 9998 keeps any -06:00 time inside UTC year 9999. xd
  if (year < 1900 || year > 9998) return false;
  const d = new Date(Date.UTC(year, month - 1, day));
  return d.getUTCFullYear() === year && d.getUTCMonth() === month - 1 && d.getUTCDate() === day;
}

// Reads a date written exactly as YYYY-MM-DD that is a real calendar date. xd
export function parseDateText(value: unknown): string {
  const m = typeof value === 'string' ? /^(\d{4})-(\d{2})-(\d{2})$/.exec(value) : null;
  if (!m || !isRealDate(Number(m[1]), Number(m[2]), Number(m[3]))) throw new AppError('VALIDATION_ERROR');
  return value as string;
}

// ---- Routes xd

// GET /api/specialties?patientId=1 (patientId is optional) xd
catalogRouter.get('/specialties', async (req, res) => {
  // Public without patientId; with one it needs a patient session and the patient must be one of the session's (SPEC-009/CA-08) xd
  const patientId = optionalPatientSubject(req, req.query.patientId === undefined ? undefined : parseIdText(req.query.patientId));
  if (config.useMocks) return res.json(mocks.listSpecialties(patientId));
  const [rows] = await execProc<Specialty>(PROC_LIST_SPECIALTIES, { [PARAMS.patientId]: { type: sql.Int, value: patientId ?? null } });
  // Map explicitly to the contract so no extra column reaches the JSON. xd
  res.json((rows ?? []).map((r) => ({ id: r.id, code: r.code, name: r.name, price: r.price })));
});

// GET /api/doctors?specialtyId=1&patientId=2 (specialtyId is required, patientId is optional) xd
catalogRouter.get('/doctors', async (req, res) => {
  const specialtyId = parseIdText(req.query.specialtyId, MAX_SQL_SMALLINT);
  const patientId = optionalPatientSubject(req, req.query.patientId === undefined ? undefined : parseIdText(req.query.patientId));
  // With patientId of a minor, only doctors who may attend minors are listed (D-69). xd
  if (config.useMocks) return res.json(mocks.listDoctors(specialtyId, patientId));
  const [rows] = await execProc<{ id: number; name: string; shift: Doctor['shift']; days: string | null }>(PROC_LIST_DOCTORS, {
    [PARAMS.specialtyId]: { type: sql.SmallInt, value: specialtyId },
    [PARAMS.patientId]: { type: sql.Int, value: patientId ?? null },
  });
  // The database sends days as one text "Lunes,Miércoles"; the contract wants a list. xd
  const doctors: Doctor[] = (rows ?? []).map((d) => ({ id: d.id, name: d.name, shift: d.shift, days: (d.days ?? '').split(',').map((s) => s.trim()).filter(Boolean) }));
  res.json(doctors);
});

// GET /api/doctors/2/slots?date=2026-12-09 xd
catalogRouter.get('/doctors/:id/slots', async (req, res) => {
  const doctorId = parseIdText(req.params.id);
  const date = parseDateText(req.query.date);
  if (config.useMocks) {
    // The room of the doctor's schedule block that covers each start (041, item 12), from the schedule mock xd
    const blocks = scheduleMock.listBlocks(doctorId);
    const weekday = ((new Date(`${date}T12:00:00-06:00`).getUTCDay() + 6) % 7) + 1; // 1 Monday to 7 Sunday, as the procedures number them
    const withRoom: Slot[] = mocks.listSlots(doctorId, date).map((s) => {
      const hhmm = s.startAt.slice(11, 16);
      const b = blocks.find((x) => x.weekday === weekday && x.startTime <= hhmm && hhmm < x.endTime);
      return { ...s, roomId: b?.roomId ?? null, room: b ? `Consultorio ${b.roomCode}` : null };
    });
    return res.json(withRoom);
  }
  const [rows] = await execProc<{ startAt: Date; endAt: Date; roomId: number | null; room: string | null }>(PROC_DOCTOR_SLOTS, {
    [PARAMS.doctorId]: { type: sql.Int, value: doctorId },
    [PARAMS.date]: { type: sql.Date, value: new Date(date + 'T00:00:00Z') }, // UTC midnight: the server's time zone cannot shift the day xd
  });
  const slots: Slot[] = (rows ?? []).map((r) => ({ startAt: toOffsetIso(r.startAt), endAt: toOffsetIso(r.endAt), roomId: r.roomId === null || r.roomId === undefined ? null : Number(r.roomId), room: r.room ? `Consultorio ${r.room}` : null }));
  res.json(slots);
});

// GET /api/demo/patients: demo only, answered only with USE_MOCKS=true; with a database the patient comes from the session (SPEC-009/CA-20) xd
catalogRouter.get('/demo/patients', async (_req, res) => {
  if (!config.useMocks) throw new AppError('NOT_FOUND');
  res.json(mocks.listDemoPatients());
});

// A broken percent-encoding in a path id (for example %E0) makes Express throw a URIError; answer 400, not 500. xd
export const onBadPathEncoding: ErrorRequestHandler = (err, _req, _res, next) => {
  next(err instanceof URIError ? new AppError('VALIDATION_ERROR') : err);
};
catalogRouter.use(onBadPathEncoding);
