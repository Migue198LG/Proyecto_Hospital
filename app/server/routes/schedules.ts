// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Doctor schedules by blocks, for reception (027_personal_horarios.sql; SPEC-011 conducta 7; D-73, D-97, D-127; no absences, D-132). Mounted under /api/staff, behind the
// hospital network; each route then runs session and role (D-41). The actor always comes from the session (the procedures resolve it from the token hash and re-check
// the role). Two blocks of one shift may not overlap or touch (D-127). xd
import { Router } from 'express';
import type { ChangeScheduleRequest, ChangeScheduleResponse, RoomOccupancyItem, RoomOption, ScheduleBlockItem } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, query, sql } from '../db.js';
import { PROC_CHANGE_DOCTOR_SCHEDULE, VIEW_ADMIN_DOCTOR_SCHEDULES, VIEW_DOCTOR_SCHEDULE, VIEW_RECEPTION_ROOMS } from '../dbNames.js';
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

const text = (v: unknown): string | null => (v === null || v === undefined ? null : String(v));

export function blockItem(r: Record<string, unknown>): ScheduleBlockItem {
  return {
    blockId: Number(r.blockId), doctorId: Number(r.doctorId), weekday: Number(r.weekday), weekdayName: String(r.weekdayName), shift: r.shift as ScheduleBlockItem['shift'],
    startTime: String(r.startTime), endTime: String(r.endTime), roomId: Number(r.roomId), roomCode: String(r.roomCode), validFrom: String(r.validFrom), validTo: text(r.validTo),
    isCurrent: Boolean(r.isCurrent), isFuture: Boolean(r.isFuture),
  };
}

// GET /api/staff/reception/rooms: the active rooms to choose in a block xd
schedulesRouter.get('/reception/rooms', requireStaffRole('receptionist'), async (_req, res) => {
  if (config.useMocks) return res.json(mock.listRooms());
  const rows = await query<Record<string, unknown>>(`SELECT roomId, code, name, floor FROM ${VIEW_RECEPTION_ROOMS} ORDER BY code`);
  const list: RoomOption[] = rows.map((r) => ({ roomId: Number(r.roomId), code: String(r.code), name: String(r.name), floor: r.floor === null ? null : Number(r.floor) }));
  res.json(list);
});

// GET /api/staff/reception/rooms/occupancy: every doctor's open blocks (in force or scheduled) with the room and the doctor's name, so the editor marks the taken
// rooms (D-73). Inactive doctors' blocks are listed too, because usp_cambiar_horario_doctor still counts them. The procedure keeps the final word (51191).
schedulesRouter.get('/reception/rooms/occupancy', requireStaffRole('receptionist'), async (_req, res) => {
  if (config.useMocks) return res.json(mock.listOccupancy());
  const rows = await query<Record<string, unknown>>(
    `SELECT h.roomId, h.doctorId, a.doctor, h.[weekday], h.startTime, h.endTime, h.validFrom, h.validTo FROM ${VIEW_DOCTOR_SCHEDULE} AS h `
      + `JOIN ${VIEW_ADMIN_DOCTOR_SCHEDULES} AS a ON a.blockId = h.blockId WHERE h.isCurrent = 1 OR h.isFuture = 1 ORDER BY h.roomId, h.[weekday], h.startTime`,
  );
  const list: RoomOccupancyItem[] = rows.map((r) => ({
    roomId: Number(r.roomId), doctorId: Number(r.doctorId), doctor: String(r.doctor), weekday: Number(r.weekday), startTime: String(r.startTime).slice(0, 5),
    endTime: String(r.endTime).slice(0, 5), validFrom: String(r.validFrom), validTo: text(r.validTo),
  }));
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

schedulesRouter.use(onBadPathEncoding);
