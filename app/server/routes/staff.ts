// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { Router } from 'express';
import type { AdminReviewItem, ArrivalItem, CreateCancellationRequest, CreateCancellationResponse, DecideCancellationRequest, DecideCancellationResponse, DoctorAgendaItem, DoctorCancellationRequestItem, ReceptionCancellationRequestItem, ReceptionFollowUpItem, RegisterArrivalRequest, RegisterArrivalResponse } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, getPool, sql } from '../db.js';
import { PARAMS, PROC_DECIDE_CANCELLATION_REQUEST, PROC_REGISTER_ARRIVAL, PROC_REQUEST_DOCTOR_CANCELLATION, VIEW_DOCTOR_CANCELLATION_REQUESTS, VIEW_DOCTOR_CANCELLATION_REQUESTS_DOCTOR_COLUMN, VIEW_RECEPTION_CANCELLATION_REQUESTS, VIEW_ADMIN_REVIEW, VIEW_DOCTOR_AGENDA, VIEW_RECEPTION_ARRIVALS, VIEW_RECEPTION_FOLLOW_UP } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { requireHospitalNetworkForStaff, requireNetworkUnlessDoctor } from '../network.js';
import { toOffsetIso } from '../time.js';
import { isId, parseDateText, parseIdText } from './catalog.js';

export const staffRouter = Router();

// Network check first for every staff route; each route then runs its own role hook before reading data xd
staffRouter.use(requireHospitalNetworkForStaff);

// time(0) columns arrive as Date (UTC fields) or as text; returns hh:mm:ss xd
function hhmmss(v: unknown): string {
  if (v instanceof Date) return v.toISOString().slice(11, 19);
  return String(v).slice(0, 8);
}

function isoDate(v: unknown): string {
  return v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10);
}

function room(code: unknown): string | null {
  return code ? `Consultorio ${code}` : null;
}

staffRouter.get('/doctor-agenda', requireStaffRole('doctor', 'receptionist'), requireNetworkUnlessDoctor, async (req, res) => {
  const doctorId = parseIdText(req.query.doctorId); // canonical positive int32 or VALIDATION_ERROR xd
  const date = parseDateText(req.query.date); // real calendar date or VALIDATION_ERROR xd
  // A doctor reads only the own agenda: the id of the session, never the one asked for (SPEC-009/CA-10); reception may ask for any doctor xd
  if (req.actor!.role === 'doctor' && req.actor!.doctorId !== doctorId) throw new AppError('FORBIDDEN_ROLE');
  if (config.useMocks) return res.json(mocks.listDoctorAgenda(doctorId, date));
  const result = await (await getPool())
    .request()
    .input('id_doctor', sql.Int, doctorId)
    .input('fecha', sql.Date, new Date(date + 'T00:00:00Z')) // UTC midnight: the server's time zone cannot shift the day xd
    .query(
      `SELECT folio, paciente, fecha_local, hora_inicio_local, hora_fin_local, consultorio, estado FROM ${VIEW_DOCTOR_AGENDA} WHERE id_doctor = @id_doctor AND fecha_local = @fecha ORDER BY hora_inicio_local`,
    );
  const items: DoctorAgendaItem[] = result.recordset.map((r) => ({
    folio: r.folio,
    patient: r.paciente,
    startAt: `${date}T${hhmmss(r.hora_inicio_local)}-06:00`,
    endAt: `${date}T${hhmmss(r.hora_fin_local)}-06:00`,
    room: room(r.consultorio),
    status: r.estado,
  }));
  res.json(items);
});

// Reception only: the view lists every doctor's patients and folios; a doctor reads the own agenda through /doctor-agenda (RF-08; Codex review of PR 9) xd
staffRouter.get('/reception-follow-up', requireStaffRole('receptionist'), async (_req, res) => {
  if (config.useMocks) return res.json(mocks.listReceptionFollowUp());
  const result = await (await getPool())
    .request()
    .query(
      `SELECT tipo_seguimiento, folio, paciente, doctor, consultorio, fecha_local, hora_inicio_local, minutos_transcurridos FROM ${VIEW_RECEPTION_FOLLOW_UP}`,
    );
  const items: ReceptionFollowUpItem[] = result.recordset.map((r) => ({
    kind: r.tipo_seguimiento,
    folio: r.folio,
    patient: r.paciente,
    doctor: r.doctor,
    room: room(r.consultorio),
    startAt: `${isoDate(r.fecha_local)}T${hhmmss(r.hora_inicio_local)}-06:00`,
    minutesElapsed: Number(r.minutos_transcurridos),
  }));
  res.json(items);
});

// Items waiting for the administrator: sale cancellations, sale incidents, repeated custom services xd
staffRouter.get('/admin-review', requireStaffRole('administrator'), async (_req, res) => {
  if (config.useMocks) return res.json(mocks.listAdminReview());
  const result = await (await getPool())
    .request()
    .query(`SELECT tipo_revision, id_referencia, fecha, descripcion, ocurrencias, estado FROM ${VIEW_ADMIN_REVIEW} ORDER BY fecha DESC`);
  const items: AdminReviewItem[] = result.recordset.map((r) => ({
    kind: r.tipo_revision,
    referenceId: Number(r.id_referencia),
    date: r.fecha instanceof Date ? toOffsetIso(r.fecha) : String(r.fecha),
    description: r.descripcion,
    occurrences: Number(r.ocurrencias),
    status: r.estado,
  }));
  res.json(items);
});

// Today's appointments for the reception arrival desk (D-43 window computed by the view) xd
staffRouter.get('/arrivals', requireStaffRole('receptionist'), async (_req, res) => {
  if (config.useMocks) return res.json(mocks.listArrivals());
  const result = await (await getPool())
    .request()
    .query(
      `SELECT appointmentId, folio, patient, isMinor, guardianId, guardianName, doctor, room, startAt, endAt, status, paid, arrivedAt, windowOpen FROM ${VIEW_RECEPTION_ARRIVALS} ORDER BY startAt, appointmentId`,
    );
  const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
  const items: ArrivalItem[] = result.recordset.map((r) => ({
    appointmentId: Number(r.appointmentId),
    folio: r.folio,
    patient: r.patient,
    isMinor: Boolean(r.isMinor),
    guardianId: r.guardianId === null ? null : Number(r.guardianId),
    guardianName: r.guardianName ?? null,
    doctor: r.doctor,
    room: room(r.room),
    startAt: iso(r.startAt),
    endAt: iso(r.endAt),
    status: r.status,
    paid: Boolean(r.paid),
    arrivedAt: r.arrivedAt === null ? null : iso(r.arrivedAt),
    windowOpen: Boolean(r.windowOpen),
  }));
  res.json(items);
});

const DOCUMENT_TYPES = ['ine', 'passport', 'other'] as const;
const MAX_NOTES = 300;
const MAX_DOCUMENT_OTHER = 60;

// Strict body check; unknown fields are ignored xd
function parseArrivalBody(body: unknown): RegisterArrivalRequest {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const b = body as Record<string, unknown>;
  const documentType = DOCUMENT_TYPES.find((t) => t === b.documentType);
  if (!isId(b.appointmentId) || !documentType) throw new AppError('VALIDATION_ERROR');
  if (b.guardianId !== undefined && !isId(b.guardianId)) throw new AppError('VALIDATION_ERROR');
  if (b.notes !== undefined && (typeof b.notes !== 'string' || b.notes.length > MAX_NOTES)) throw new AppError('VALIDATION_ERROR');
  // The document name is required with 'other' and not allowed with the other types (REC-14) xd
  let documentOtherName: string | undefined;
  if (b.documentOtherName !== undefined && b.documentOtherName !== null) {
    if (typeof b.documentOtherName !== 'string') throw new AppError('VALIDATION_ERROR');
    documentOtherName = b.documentOtherName.trim();
    if (documentOtherName.length > MAX_DOCUMENT_OTHER) throw new AppError('VALIDATION_ERROR');
    if (documentType !== 'other' || documentOtherName.length === 0) throw new AppError('VALIDATION_ERROR');
  } else if (documentType === 'other') {
    throw new AppError('VALIDATION_ERROR');
  }
  const out: RegisterArrivalRequest = { appointmentId: b.appointmentId, documentType };
  if (documentOtherName !== undefined) out.documentOtherName = documentOtherName;
  if (b.guardianId !== undefined) out.guardianId = b.guardianId;
  if (b.notes !== undefined) out.notes = b.notes;
  return out;
}

// Registers the arrival; the stored procedure checks payment, status, window and guardian (D-43, D-55, D-70) xd
staffRouter.post('/arrivals', requireStaffRole('receptionist'), async (req, res) => {
  const input = parseArrivalBody(req.body);
  if (config.useMocks) return res.status(201).json(mocks.registerArrival(input));
  const [rows] = await execProc<Omit<RegisterArrivalResponse, 'arrivedAt'> & { arrivedAt: Date }>(PROC_REGISTER_ARRIVAL, {
    [PARAMS.appointmentId]: { type: sql.Int, value: input.appointmentId },
    [PARAMS.documentType]: { type: sql.VarChar(10), value: input.documentType },
    [PARAMS.documentOtherName]: { type: sql.NVarChar(60), value: input.documentOtherName ?? null },
    [PARAMS.guardianId]: { type: sql.Int, value: input.guardianId ?? null },
    [PARAMS.notes]: { type: sql.NVarChar(300), value: input.notes ?? null },
    [PARAMS.receptionId]: { type: sql.VarChar(20), value: req.actor!.identifier },
  });
  const row = rows?.[0];
  if (!row) throw new AppError('INTERNAL_ERROR');
  const body: RegisterArrivalResponse = { folio: row.folio, patient: row.patient, doctor: row.doctor, room: room(row.room), arrivedAt: toOffsetIso(row.arrivedAt) };
  res.status(201).json(body);
});

// Doctor cancellation requests (SPEC-014, D-36): the doctor asks, reception decides; the doctor never sees refund data (CA-13) xd
const MAX_REASON = 300;

function parseRequestBody(body: unknown): CreateCancellationRequest {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const b = body as Record<string, unknown>;
  if (typeof b.folio !== 'string' || !/^CIT-\d{4}-\d{6}$/.test(b.folio) || typeof b.reason !== 'string') throw new AppError('VALIDATION_ERROR');
  const reason = b.reason.trim();
  if (reason.length < 1 || reason.length > MAX_REASON) throw new AppError('VALIDATION_ERROR');
  return { folio: b.folio, reason };
}

function parseDecisionBody(body: unknown): DecideCancellationRequest {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const b = body as Record<string, unknown>;
  if (b.decision !== 'approve' && b.decision !== 'reject') throw new AppError('VALIDATION_ERROR');
  if (b.reason !== undefined && b.reason !== null && typeof b.reason !== 'string') throw new AppError('VALIDATION_ERROR');
  const reason = typeof b.reason === 'string' ? b.reason.trim() : '';
  if (reason.length > MAX_REASON || (b.decision === 'reject' && reason.length === 0)) throw new AppError('VALIDATION_ERROR'); // REC-31 xd
  return reason.length > 0 ? { decision: b.decision, reason } : { decision: b.decision };
}

// SQL 51019 is "not found" for the patient routes too, whose default text speaks of a patient's appointment; these routes give it a role-appropriate text, as the mocks do xd
async function withNotFoundText<T>(text: string, run: () => Promise<T>): Promise<T> {
  try {
    return await run();
  } catch (err) {
    if ((err as { number?: number } | null)?.number === 51019) throw new AppError('APPOINTMENT_NOT_FOUND', text);
    throw err;
  }
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));

staffRouter.post('/doctor/cancellation-requests', requireStaffRole('doctor'), requireNetworkUnlessDoctor, async (req, res) => {
  const input = parseRequestBody(req.body);
  if (config.useMocks) return res.status(201).json(mocks.createCancellationRequest(input));
  const [rows] = await withNotFoundText('La cita no existe para este doctor.', () => execProc<{ requestId: number; folio: string; state: 'pending'; requestedAt: Date }>(PROC_REQUEST_DOCTOR_CANCELLATION, {
    [PARAMS.folio]: { type: sql.VarChar(20), value: input.folio },
    motivo: { type: sql.NVarChar(4000), value: input.reason },
    identificador_doctor: { type: sql.VarChar(20), value: req.actor!.identifier },
  }));
  const row = rows?.[0];
  if (!row) throw new AppError('INTERNAL_ERROR');
  const body: CreateCancellationResponse = { requestId: Number(row.requestId), folio: row.folio, state: 'pending', requestedAt: iso(row.requestedAt) };
  res.status(201).json(body);
});

staffRouter.get('/doctor/cancellation-requests', requireStaffRole('doctor'), requireNetworkUnlessDoctor, async (req, res) => {
  if (config.useMocks) return res.json(mocks.listDoctorCancellationRequests());
  const result = await (await getPool())
    .request()
    .input('identificador', sql.VarChar(20), req.actor!.identifier)
    .query(
      `SELECT requestId, folio, patient, startAt, reason, [state], requestedAt, decidedAt, decidedBy, decidedByIdentifier, rejectionReason, isOpen FROM ${VIEW_DOCTOR_CANCELLATION_REQUESTS} WHERE ${VIEW_DOCTOR_CANCELLATION_REQUESTS_DOCTOR_COLUMN} = @identificador ORDER BY requestedAt DESC, requestId DESC`,
    );
  const items: DoctorCancellationRequestItem[] = result.recordset.map((r) => ({
    requestId: Number(r.requestId),
    folio: r.folio,
    patient: r.patient,
    startAt: iso(r.startAt),
    reason: r.reason,
    state: r.state,
    requestedAt: iso(r.requestedAt),
    decidedAt: isoOrNull(r.decidedAt),
    decidedBy: r.decidedBy ?? null,
    decidedByIdentifier: r.decidedByIdentifier ?? null,
    rejectionReason: r.rejectionReason ?? null,
    isOpen: Boolean(r.isOpen),
  }));
  res.json(items);
});

staffRouter.get('/reception/cancellation-requests', requireStaffRole('receptionist'), async (_req, res) => {
  if (config.useMocks) return res.json(mocks.listReceptionCancellationRequests());
  const result = await (await getPool())
    .request()
    .query(
      `SELECT requestId, folio, patient, doctor, startAt, reason, [state], requestedAt, decidedAt, decidedBy, rejectionReason, canDecide FROM ${VIEW_RECEPTION_CANCELLATION_REQUESTS} ORDER BY canDecide DESC, requestedAt DESC, requestId DESC`,
    );
  const items: ReceptionCancellationRequestItem[] = result.recordset.map((r) => ({
    requestId: Number(r.requestId),
    folio: r.folio,
    patient: r.patient,
    doctor: r.doctor,
    startAt: iso(r.startAt),
    reason: r.reason,
    state: r.state,
    requestedAt: iso(r.requestedAt),
    decidedAt: isoOrNull(r.decidedAt),
    decidedBy: r.decidedBy ?? null,
    rejectionReason: r.rejectionReason ?? null,
    canDecide: Boolean(r.canDecide),
  }));
  res.json(items);
});

staffRouter.post('/reception/cancellation-requests/:id/decision', requireStaffRole('receptionist'), async (req, res) => {
  const requestId = parseIdText(req.params.id);
  const input = parseDecisionBody(req.body);
  if (config.useMocks) return res.json(mocks.decideCancellationRequest(requestId, input, { name: req.actor!.displayName, identifier: req.actor!.identifier }));
  const [rows] = await withNotFoundText('La solicitud no existe.', () => execProc<DecideCancellationResponse>(PROC_DECIDE_CANCELLATION_REQUEST, {
    id_solicitud: { type: sql.Int, value: requestId },
    decision: { type: sql.VarChar(10), value: input.decision },
    motivo: { type: sql.NVarChar(4000), value: input.reason ?? null },
    [PARAMS.receptionId]: { type: sql.VarChar(20), value: req.actor!.identifier },
  }));
  const row = rows?.[0];
  if (!row) throw new AppError('INTERNAL_ERROR');
  const body: DecideCancellationResponse = {
    requestId: Number(row.requestId),
    state: row.state,
    folio: row.folio,
    appointmentStatus: row.appointmentStatus,
    refundAmount: Number(row.refundAmount ?? 0),
    refundState: row.refundState ?? null,
  };
  res.json(body);
});
