// Owner: server/DB team (project owner), carril servicios-a. Changes through a reviewed PR. xd
import { Router } from 'express';
import type { ServiceCheckInRequest, ServiceCheckInResponse, ServiceTechnicianItem, StaffServiceTodayItem } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, getPool, sql } from '../db.js';
import { PARAMS, PROC_SERVICE_CHECK_IN, VIEW_ARRIVAL_REGISTRY, VIEW_SERVICE_TECHNICIANS } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../servicesMock.js';
import { toOffsetIso } from '../time.js';
import { isId, onBadPathEncoding, parseDateText, parseIdText } from './catalog.js';

// Reception routes of the services (D-83, D-84; 019_servicios.sql). Mounted under /api/staff: the prefix check requires the hospital network
// (D-03/D-09/D-41), and each route runs session and role receptionist. The receptionist is the session's institutional identifier, never a value from
// the client (D-87). No route returns a result, an indication or any clinical data (RN-14) xd
export const servicesStaffRouter = Router();

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));
const strOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));

function parseCheckIn(body: unknown): ServiceCheckInRequest {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const b = body as Record<string, unknown>;
  if (!isId(b.technicianId)) throw new AppError('VALIDATION_ERROR');
  if (b.documentType !== 'ine' && b.documentType !== 'passport' && b.documentType !== 'other') throw new AppError('VALIDATION_ERROR');
  const optText = (v: unknown, max: number) => {
    if (v === undefined || v === null) return null;
    if (typeof v !== 'string' || v.length > max) throw new AppError('VALIDATION_ERROR');
    return v;
  };
  if (b.guardianId !== undefined && b.guardianId !== null && !isId(b.guardianId)) throw new AppError('VALIDATION_ERROR');
  return {
    technicianId: b.technicianId,
    documentType: b.documentType,
    documentOtherName: optText(b.documentOtherName, 60),
    guardianId: (b.guardianId as number | null | undefined) ?? null,
    notes: optText(b.notes, 300),
  };
}

// GET /api/staff/services/today?date=YYYY-MM-DD: the day's services by start. Block 5 (A10): read from the service rows of vw_registro_llegadas (D-130), which adds isMinor, guardianId and
// guardianName for the check-in of a minor (D-128) and windowOpen (the check-in window of D-83) xd
servicesStaffRouter.get('/services/today', requireStaffRole('receptionist'), async (req, res) => {
  const date = parseDateText(req.query.date);
  if (config.useMocks) return res.json(mocks.listTodayServices(date));
  const result = await (await getPool())
    .request()
    .input('fecha', sql.Date, new Date(`${date}T00:00:00Z`))
    .query(
      `SELECT itemId, folio, patient, [service], place, startAt, endAt, statusCode, [status], paid, arrivedAt, technician, isMinor, guardianId, guardianName, windowState FROM ${VIEW_ARRIVAL_REGISTRY} WHERE kind = 'service' AND localDate = @fecha ORDER BY startAt, itemId`,
    );
  const items: StaffServiceTodayItem[] = result.recordset.map((r) => ({
    requestId: Number(r.itemId),
    folio: String(r.folio),
    customer: String(r.patient),
    service: String(r.service),
    laboratory: String(r.place),
    startAt: iso(r.startAt),
    endAt: iso(r.endAt),
    state: r.statusCode,
    stateLabel: String(r.status),
    paid: Boolean(r.paid),
    arrivedAt: isoOrNull(r.arrivedAt),
    technician: strOrNull(r.technician),
    isMinor: Boolean(r.isMinor),
    guardianId: r.guardianId === null || r.guardianId === undefined ? null : Number(r.guardianId),
    guardianName: strOrNull(r.guardianName),
    windowOpen: r.windowState === 'open',
  }));
  res.json(items);
});

// GET /api/staff/services/technicians?laboratory=...: active technicians, optionally of one laboratory (D-84) xd
servicesStaffRouter.get('/services/technicians', requireStaffRole('receptionist'), async (req, res) => {
  const lab = req.query.laboratory;
  if (lab !== undefined && (typeof lab !== 'string' || lab.length < 1 || lab.length > 100)) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(mocks.listTechnicians(typeof lab === 'string' ? lab : undefined));
  const request = (await getPool()).request();
  let text = `SELECT technicianId, name, laboratory FROM ${VIEW_SERVICE_TECHNICIANS}`;
  if (typeof lab === 'string') {
    request.input('laboratorio', sql.NVarChar(100), lab);
    text += ' WHERE laboratory = @laboratorio';
  }
  const result = await request.query(`${text} ORDER BY laboratory, name`);
  const items: ServiceTechnicianItem[] = result.recordset.map((r) => ({ technicianId: Number(r.technicianId), name: String(r.name), laboratory: String(r.laboratory) }));
  res.json(items);
});

// POST /api/staff/services/123/check-in, body { technicianId, documentType, documentOtherName?, guardianId?, notes? }: records the arrival, assigns the
// technician. A purchase still "Pendiente de cobro" is rejected (D-94 point 3) xd
servicesStaffRouter.post('/services/:requestId/check-in', requireStaffRole('receptionist'), async (req, res) => {
  const requestId = parseIdText(req.params.requestId);
  const body = parseCheckIn(req.body);
  if (config.useMocks) return res.json(mocks.checkIn(requestId, body));
  const [rows] = await execProc<Record<string, unknown>>(PROC_SERVICE_CHECK_IN, {
    id_solicitud_servicio: { type: sql.Int, value: requestId },
    id_tecnico: { type: sql.Int, value: body.technicianId },
    [PARAMS.documentType]: { type: sql.VarChar(10), value: body.documentType },
    [PARAMS.documentOtherName]: { type: sql.NVarChar(60), value: body.documentOtherName ?? null },
    [PARAMS.guardianId]: { type: sql.Int, value: body.guardianId ?? null },
    [PARAMS.notes]: { type: sql.NVarChar(300), value: body.notes ?? null },
    [PARAMS.receptionId]: { type: sql.VarChar(20), value: req.actor!.identifier },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const out: ServiceCheckInResponse = {
    requestId: Number(r.requestId),
    folio: String(r.folio),
    customer: String(r.customer),
    service: String(r.service),
    laboratory: String(r.laboratory),
    technician: String(r.technician),
    startAt: iso(r.startAt),
    endAt: iso(r.endAt),
    arrivedAt: iso(r.arrivedAt),
  };
  res.json(out);
});
servicesStaffRouter.use(onBadPathEncoding);
