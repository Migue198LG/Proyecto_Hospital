// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { Router } from 'express';
import type { ArrivalRegistryItem, DoctorConsultationItem } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import { VIEW_ARRIVAL_REGISTRY, VIEW_DOCTOR_CONSULTATIONS, VIEW_DOCTOR_CONSULTATIONS_DOCTOR_COLUMN } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../receptionMock.js';
import * as doctorMocks from '../mocks.js';
import { toOffsetIso } from '../time.js';
import { parseDateText } from './catalog.js';

// Day lists of M4-C (SPEC-005, SPEC-011; 017_listas_llegadas.sql). Mounted under /api/staff: the prefix check requires the hospital network for both, and
// every doctor route is on site only (D-41; D-122). Each route then runs session and role xd
export const listsRouter = Router();

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));
const dateText = (v: unknown) => (v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10));
const roomText = (code: unknown) => (code ? `Consultorio ${code}` : null);
// Midnight UTC of the requested date, so the server's time zone cannot shift the day xd
const day = (date: string) => new Date(`${date}T00:00:00Z`);

const MAX_REGISTRY_DAYS = 93; // PROVISIONAL technical limit of block 5 (open question 7.7): a range of at most 93 days xd
const STATUS_CODE = /^[a-z0-9_]{1,18}$/;
const REGISTRY_FOLIO = /^(CIT|SRV)-\d{4}-\d{6}$/i;
const localToday = () => toOffsetIso(new Date()).slice(0, 10);
const daysBetween = (from: string, to: string) => Math.round((Date.parse(`${to}T00:00:00Z`) - Date.parse(`${from}T00:00:00Z`)) / 86_400_000);

// GET /api/staff/arrival-registry (D-130, UI-R06): reception's history of consultations and services. ?date=YYYY-MM-DD keeps working; ?from=&to= (both, inclusive, from <= to, at most 93 days) is a range;
// with neither, today. Optional ?kind=consultation|service, ?status=<statusCode> (1 to 18 of [a-z0-9_]) and ?q= (1 to 100 characters: a folio, or part of the patient's name). At most 500 rows, by start; there is
// no paging (open question 7.7). No clinical columns (RN-14); for a service, place is the laboratory xd
listsRouter.get('/arrival-registry', requireStaffRole('receptionist'), async (req, res) => {
  const ranged = req.query.from !== undefined || req.query.to !== undefined;
  if (ranged && (req.query.date !== undefined || req.query.from === undefined || req.query.to === undefined)) throw new AppError('VALIDATION_ERROR');
  let from: string;
  let to: string;
  if (ranged) {
    from = parseDateText(req.query.from);
    to = parseDateText(req.query.to);
    if (from > to) throw new AppError('PERIOD_INVALID');
    if (daysBetween(from, to) + 1 > MAX_REGISTRY_DAYS) throw new AppError('VALIDATION_ERROR');
  } else {
    from = to = req.query.date === undefined ? localToday() : parseDateText(req.query.date);
  }
  const kind = req.query.kind;
  if (kind !== undefined && kind !== 'consultation' && kind !== 'service') throw new AppError('VALIDATION_ERROR');
  const status = req.query.status;
  if (status !== undefined && (typeof status !== 'string' || !STATUS_CODE.test(status))) throw new AppError('VALIDATION_ERROR');
  const q = req.query.q === undefined ? undefined : typeof req.query.q === 'string' ? req.query.q.trim() : '';
  if (q !== undefined && (q.length < 1 || q.length > 100)) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(mocks.listArrivalRegistry({ from, to, kind, status, q }));
  const folioQuery = q !== undefined && REGISTRY_FOLIO.test(q);
  const request = (await getPool()).request().input('desde', sql.Date, day(from)).input('hasta', sql.Date, day(to));
  let where = 'localDate BETWEEN @desde AND @hasta';
  if (kind !== undefined) {
    request.input('tipo', sql.VarChar(12), kind);
    where += ' AND kind = @tipo';
  }
  if (status !== undefined) {
    request.input('estado', sql.VarChar(18), status);
    where += ' AND statusCode = @estado';
  }
  if (q !== undefined && folioQuery) {
    request.input('folio', sql.VarChar(20), q.toUpperCase());
    where += ' AND folio = @folio';
  } else if (q !== undefined) {
    request.input('q', sql.NVarChar(300), `%${q.replace(/[\\%_[]/g, (c) => `\\${c}`)}%`);
    where += " AND patient COLLATE Latin1_General_CI_AI LIKE @q ESCAPE '\\'";
  }
  const result = await request.query(
    `SELECT TOP (500) kind, itemId, folio, patient, isMinor, guardianId, guardianName, doctor, [service], place, technician, startAt, endAt, localDate, shift, statusCode, [status], paid, isFree, channel, arrivedAt, windowState FROM ${VIEW_ARRIVAL_REGISTRY} WHERE ${where} ORDER BY startAt, kind, itemId`,
  );
  const items: ArrivalRegistryItem[] = result.recordset.map((r) => ({
    kind: r.kind,
    itemId: Number(r.itemId),
    folio: r.folio,
    patient: r.patient,
    isMinor: Boolean(r.isMinor),
    guardianId: r.guardianId === null ? null : Number(r.guardianId),
    guardianName: r.guardianName ?? null,
    doctor: r.doctor ?? null,
    service: r.service ?? null,
    // A consultation's place is the room code; a service's is the laboratory name xd
    place: r.kind === 'consultation' ? roomText(r.place) : r.place ?? null,
    technician: r.technician ?? null,
    startAt: iso(r.startAt),
    endAt: iso(r.endAt),
    localDate: dateText(r.localDate),
    shift: r.shift,
    statusCode: String(r.statusCode),
    status: r.status,
    paid: Boolean(r.paid),
    isFree: Boolean(r.isFree),
    channel: r.channel ?? null,
    arrivedAt: isoOrNull(r.arrivedAt),
    windowState: r.windowState,
  }));
  res.json(items);
});

// Lower bound (UTC) for the "to close" consultations carried over from the previous day: only when the requested day is today in the hospital's offset, rows still
// in to_close whose start falls within the last 24 hours (D-57 window) are added to the list; any other day gets null (no carry-over) xd
export function carryOverSince(date: string, now: Date = new Date()): Date | null {
  return toOffsetIso(now).slice(0, 10) === date ? new Date(now.getTime() - 24 * 60 * 60 * 1000) : null;
}

function toDoctorItem(r: Record<string, any>): DoctorConsultationItem {
  return {
    appointmentId: Number(r.appointmentId),
    folio: r.folio,
    patientId: Number(r.patientId),
    patient: r.patient,
    isMinor: Boolean(r.isMinor),
    startAt: iso(r.startAt),
    endAt: iso(r.endAt),
    localDate: dateText(r.localDate),
    room: roomText(r.room),
    statusCode: String(r.statusCode),
    status: r.status,
    isFree: Boolean(r.isFree),
    arrivedAt: isoOrNull(r.arrivedAt),
    consultationState: r.consultationState,
  };
}

const DOCTOR_COLUMNS = 'appointmentId, folio, patientId, patient, isMinor, startAt, endAt, localDate, room, statusCode, [status], isFree, arrivedAt, consultationState';

// GET /api/staff/doctor/consultations?date=YYYY-MM-DD or ?from=YYYY-MM-DD&to=YYYY-MM-DD: only the consultations of the doctor of the session, filtered by the session's institutional
// identifier, never by a value from the client (D-87). ?date keeps the carry-over of the "to close" rows of the last 24 hours. ?from and ?to (either may be missing) are a range
// of local days with no day limit and no carry-over (041, item 3); from after to is PERIOD_INVALID (the read is a SELECT on a view, so the order is checked here); date with
// from or to is VALIDATION_ERROR xd
listsRouter.get('/doctor/consultations', requireStaffRole('doctor'), async (req, res) => {
  const ranged = req.query.from !== undefined || req.query.to !== undefined;
  if (ranged && req.query.date !== undefined) throw new AppError('VALIDATION_ERROR');
  if (ranged) {
    const from = req.query.from === undefined ? null : parseDateText(req.query.from);
    const to = req.query.to === undefined ? null : parseDateText(req.query.to);
    if (from !== null && to !== null && from > to) throw new AppError('PERIOD_INVALID');
    if (config.useMocks) return res.json(doctorMocks.listDoctorConsultationsRange(from, to));
    const result = await (await getPool())
      .request()
      .input('identificador', sql.VarChar(20), req.actor!.identifier)
      .input('desde_fecha', sql.Date, from === null ? null : day(from))
      .input('hasta_fecha', sql.Date, to === null ? null : day(to))
      .query(
        `SELECT ${DOCTOR_COLUMNS} FROM ${VIEW_DOCTOR_CONSULTATIONS} WHERE ${VIEW_DOCTOR_CONSULTATIONS_DOCTOR_COLUMN} = @identificador AND (@desde_fecha IS NULL OR localDate >= @desde_fecha) AND (@hasta_fecha IS NULL OR localDate <= @hasta_fecha) ORDER BY startAt, appointmentId`,
      );
    return res.json(result.recordset.map(toDoctorItem));
  }
  const date = parseDateText(req.query.date);
  if (config.useMocks) return res.json(doctorMocks.listDoctorConsultations(date));
  const result = await (await getPool())
    .request()
    .input('identificador', sql.VarChar(20), req.actor!.identifier)
    .input('fecha', sql.Date, day(date))
    .input('desde', sql.DateTime2, carryOverSince(date))
    .query(
      `SELECT ${DOCTOR_COLUMNS} FROM ${VIEW_DOCTOR_CONSULTATIONS} WHERE ${VIEW_DOCTOR_CONSULTATIONS_DOCTOR_COLUMN} = @identificador AND (localDate = @fecha OR (@desde IS NOT NULL AND localDate < @fecha AND consultationState = 'to_close' AND startAt >= @desde)) ORDER BY startAt, appointmentId`,
    );
  res.json(result.recordset.map(toDoctorItem));
});
