// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Doctor schedules by blocks, breaks and absences, for reception (027_personal_horarios.sql; SPEC-011 conductas 7 y 8; D-73, D-97). Mounted under /api/staff, behind the
// hospital network; each route then runs session and role (D-41). The actor always comes from the session (the procedures resolve it from the token hash and re-check
// the role). Breaks (P-03) and who registers absences (P-02) are PROVISIONAL readings documented in SPEC-011. xd
import { Router } from 'express';
import type { AddAbsenceRequest, ChangeScheduleRequest, ChangeScheduleResponse, DoctorAbsenceItem, RoomOption, ScheduleBlockItem } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, query, sql } from '../db.js';
import { PROC_ADD_DOCTOR_ABSENCE, PROC_CHANGE_DOCTOR_SCHEDULE, VIEW_DOCTOR_ABSENCES, VIEW_DOCTOR_SCHEDULE, VIEW_RECEPTION_ROOMS } from '../dbNames.js';
import { AppError } from '../errors.js';
import { clientAddress } from '../network.js';
import * as mock from '../scheduleMock.js';
import { onBadPathEncoding, parseDateText, parseIdText } from './catalog.js';

export const schedulesRouter = Router();

const GRID_TIME = /^([01]\d|2[0-3]):(00|30)$/;
const MAX_BLOCKS = 70;

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}

function gridTime(value: unknown): string {
  if (typeof value !== 'string' || !GRID_TIME.test(value)) throw new AppError('VALIDATION_ERROR');
  return value;
}

function optionalText(value: unknown, max: number): string | undefined {
  if (value === undefined || value === null) return undefined;
  if (typeof value !== 'string') throw new AppError('VALIDATION_ERROR');
  const v = value.trim();
  if (v.length === 0) return undefined;
  if (v.length > max) throw new AppError('VALIDATION_ERROR');
  return v;
}

// Validates the body of a schedule change with the same limits as the procedure, so a bad value is a 400 in mock and database modes alike xd
export function parseScheduleBody(raw: unknown): ChangeScheduleRequest {
  const b = bodyOf(raw);
  if (!Array.isArray(b.blocks) || b.blocks.length < 1 || b.blocks.length > MAX_BLOCKS) throw new AppError('VALIDATION_ERROR');
  const blocks = b.blocks.map((x) => {
    const o = bodyOf(x);
    const weekday = o.weekday;
    const roomId = o.roomId;
    if (typeof weekday !== 'number' || !Number.isInteger(weekday) || weekday < 1 || weekday > 7) throw new AppError('VALIDATION_ERROR');
    if (typeof roomId !== 'number' || !Number.isInteger(roomId) || roomId < 1 || roomId > 32767) throw new AppError('VALIDATION_ERROR');
    const startTime = gridTime(o.startTime);
    const endTime = gridTime(o.endTime);
    if (startTime >= endTime) throw new AppError('VALIDATION_ERROR');
    return { weekday, startTime, endTime, roomId };
  });
  const reason = optionalText(b.reason, 300);
  return { effectiveFrom: parseDateText(b.effectiveFrom), blocks, ...(reason === undefined ? {} : { reason }) };
}

// Validates an absence: whole days when no time is given; times come together, in the 30-minute grid xd
export function parseAbsenceBody(raw: unknown): AddAbsenceRequest {
  const b = bodyOf(raw);
  const hasStart = b.startTime !== undefined && b.startTime !== null;
  const hasEnd = b.endTime !== undefined && b.endTime !== null;
  if (hasStart !== hasEnd) throw new AppError('VALIDATION_ERROR');
  const reason = optionalText(b.reason, 200);
  const out: AddAbsenceRequest = { startDate: parseDateText(b.startDate), endDate: parseDateText(b.endDate) };
  if (hasStart) {
    out.startTime = gridTime(b.startTime);
    out.endTime = gridTime(b.endTime);
  }
  if (reason !== undefined) out.reason = reason;
  return out;
}

const text = (v: unknown): string | null => (v === null || v === undefined ? null : String(v));

function blockItem(r: Record<string, unknown>): ScheduleBlockItem {
  return {
    blockId: Number(r.blockId), doctorId: Number(r.doctorId), weekday: Number(r.weekday), weekdayName: String(r.weekdayName), shift: r.shift as ScheduleBlockItem['shift'],
    startTime: String(r.startTime), endTime: String(r.endTime), roomId: Number(r.roomId), roomCode: String(r.roomCode), validFrom: String(r.validFrom), validTo: text(r.validTo),
    isCurrent: Boolean(r.isCurrent), isFuture: Boolean(r.isFuture),
  };
}

function absenceItem(r: Record<string, unknown>): DoctorAbsenceItem {
  return { absenceId: Number(r.absenceId), doctorId: Number(r.doctorId), startDate: String(r.startDate), startTime: text(r.startTime), endDate: String(r.endDate), endTime: text(r.endTime), reason: text(r.reason) };
}

// GET /api/staff/reception/rooms: the active rooms to choose in a block xd
schedulesRouter.get('/reception/rooms', requireStaffRole('receptionist'), async (_req, res) => {
  if (config.useMocks) return res.json(mock.listRooms());
  const rows = await query<Record<string, unknown>>(`SELECT roomId, code, name, floor FROM ${VIEW_RECEPTION_ROOMS} ORDER BY code`);
  const list: RoomOption[] = rows.map((r) => ({ roomId: Number(r.roomId), code: String(r.code), name: String(r.name), floor: r.floor === null ? null : Number(r.floor) }));
  res.json(list);
});

// GET /api/staff/reception/doctors/:doctorId/schedule: the doctor's blocks in force and the scheduled ones (no clinical data) xd
schedulesRouter.get('/reception/doctors/:doctorId/schedule', requireStaffRole('receptionist'), async (req, res) => {
  const doctorId = parseIdText(req.params.doctorId);
  if (config.useMocks) return res.json(mock.listBlocks(doctorId));
  const rows = await query<Record<string, unknown>>(
    `SELECT doctorId, blockId, [weekday], weekdayName, shift, startTime, endTime, roomId, roomCode, validFrom, validTo, isCurrent, isFuture FROM ${VIEW_DOCTOR_SCHEDULE} WHERE doctorId = ${doctorId} ORDER BY [weekday], startTime, blockId`,
  );
  res.json(rows.map(blockItem));
});

// PUT /api/staff/reception/doctors/:doctorId/schedule: the complete list of blocks from a date; kept blocks stay, the others close the day before, nothing is deleted xd
schedulesRouter.put('/reception/doctors/:doctorId/schedule', requireStaffRole('receptionist'), async (req, res) => {
  const doctorId = parseIdText(req.params.doctorId);
  const body = parseScheduleBody(req.body);
  if (config.useMocks) return res.json(mock.changeSchedule(doctorId, body));
  const json = JSON.stringify(body.blocks.map((b) => ({ diaSemana: b.weekday, horaInicio: b.startTime, horaFin: b.endTime, idConsultorio: b.roomId })));
  const sets = await execProc<Record<string, unknown>>(PROC_CHANGE_DOCTOR_SCHEDULE, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    id_doctor: { type: sql.Int, value: doctorId },
    fecha_vigencia_inicio: { type: sql.Date, value: new Date(`${body.effectiveFrom}T00:00:00Z`) },
    bloques: { type: sql.NVarChar(sql.MAX), value: json },
    motivo: { type: sql.NVarChar(4000), value: body.reason ?? null },
    ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
  });
  const summary = sets[0]?.[0];
  if (!summary) throw new AppError('INTERNAL_ERROR');
  const out: ChangeScheduleResponse = {
    doctorId: Number(summary.doctorId), effectiveFrom: String(summary.effectiveFrom), openedBlocks: Number(summary.openedBlocks), closedBlocks: Number(summary.closedBlocks),
    blocks: (sets[1] ?? []).map(blockItem),
  };
  res.json(out);
});

// GET /api/staff/reception/doctors/:doctorId/absences: the absences that have not ended xd
schedulesRouter.get('/reception/doctors/:doctorId/absences', requireStaffRole('receptionist'), async (req, res) => {
  const doctorId = parseIdText(req.params.doctorId);
  if (config.useMocks) return res.json(mock.listAbsences(doctorId));
  const rows = await query<Record<string, unknown>>(
    `SELECT absenceId, doctorId, startDate, startTime, endDate, endTime, reason FROM ${VIEW_DOCTOR_ABSENCES} WHERE doctorId = ${doctorId} ORDER BY startDate, startTime, absenceId`,
  );
  res.json(rows.map(absenceItem));
});

// POST /api/staff/reception/doctors/:doctorId/absences: registers an absence; rejected while the doctor has appointments in it (folios in the answer) xd
schedulesRouter.post('/reception/doctors/:doctorId/absences', requireStaffRole('receptionist'), async (req, res) => {
  const doctorId = parseIdText(req.params.doctorId);
  const body = parseAbsenceBody(req.body);
  if (config.useMocks) return res.status(201).json(mock.addAbsence(doctorId, body));
  const [rows] = await execProc<Record<string, unknown>>(PROC_ADD_DOCTOR_ABSENCE, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    id_doctor: { type: sql.Int, value: doctorId },
    fecha_inicio: { type: sql.Date, value: new Date(`${body.startDate}T00:00:00Z`) },
    hora_inicio: { type: sql.VarChar(5), value: body.startTime ?? null },
    fecha_fin: { type: sql.Date, value: new Date(`${body.endDate}T00:00:00Z`) },
    hora_fin: { type: sql.VarChar(5), value: body.endTime ?? null },
    motivo: { type: sql.NVarChar(4000), value: body.reason ?? null },
    ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  res.status(201).json(absenceItem(r));
});

schedulesRouter.use(onBadPathEncoding);
