// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { Router } from 'express';
import type { ArrivalRegistryItem, DoctorConsultationItem } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import { VIEW_ARRIVAL_REGISTRY, VIEW_DOCTOR_CONSULTATIONS, VIEW_DOCTOR_CONSULTATIONS_DOCTOR_COLUMN } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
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

// GET /api/staff/arrival-registry?date=YYYY-MM-DD: the day's consultations with arrival and no-show state (REC-41, REC-12); no clinical columns (RN-14) xd
listsRouter.get('/arrival-registry', requireStaffRole('receptionist'), async (req, res) => {
  const date = parseDateText(req.query.date);
  if (config.useMocks) return res.json(mocks.listArrivalRegistry(date));
  const result = await (await getPool())
    .request()
    .input('fecha', sql.Date, day(date))
    .query(
      `SELECT kind, itemId, folio, patient, isMinor, guardianId, guardianName, doctor, [service], place, technician, startAt, endAt, localDate, shift, statusCode, [status], paid, isFree, channel, arrivedAt, windowState FROM ${VIEW_ARRIVAL_REGISTRY} WHERE localDate = @fecha ORDER BY startAt, itemId`,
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
    place: roomText(r.place),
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
    if (config.useMocks) return res.json(mocks.listDoctorConsultationsRange(from, to));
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
  if (config.useMocks) return res.json(mocks.listDoctorConsultations(date));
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
