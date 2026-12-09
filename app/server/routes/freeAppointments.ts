// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Free follow-up appointment (after an incomplete consultation) and free replacement (after a No-show): SPEC-006; D-80, D-101, D-102; 029_reposicion_gratuita.sql.
// The patient (or the guardian of a linked minor) books from the portal; reception books on behalf of the present patient from the hospital network. The
// person and the specialty come from the original appointment, never from the client. The database checks the account, the 48 hours and the date rules. xd
import { Router } from 'express';
import type { BookFreeAppointmentRequest, FreeAppointmentResponse, FreeBenefitItem, IncompleteRefundResult } from '../../shared/contract.js';
import { requirePatient, requireStaffRole, resolvePatientSubject } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PARAMS, PARAM_ORIGINAL_FOLIO, PROC_BOOK_FREE_APPOINTMENT, PROC_CHOOSE_INCOMPLETE_REFUND, PROC_BOOK_FREE_APPOINTMENT_RECEPTION, PROC_LIST_FREE_BENEFITS, PROC_LIST_FREE_BENEFITS_RECEPTION } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../freeAppointmentsMock.js';
import { toOffsetIso } from '../time.js';
import { isId, isRealDate, onBadPathEncoding, parseIdText } from './catalog.js';

// Patient routes (session and role patient, no network check, like booking) xd
export const freeAppointmentsRouter = Router();
// Reception routes, mounted under /api/staff behind requireHospitalNetwork (D-03/D-09/D-41) xd
export const staffFreeAppointmentsRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;
// startAt like 2026-12-09T13:00:00-06:00: hospital-local time with the fixed -06:00 offset, as in POST /api/appointments xd
const START_AT = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})-06:00$/;

function parseFolio(value: unknown): string {
  if (typeof value !== 'string' || !FOLIO.test(value)) throw new AppError('VALIDATION_ERROR');
  return value;
}

function isStartAt(value: unknown): value is string {
  const m = typeof value === 'string' ? START_AT.exec(value) : null;
  if (!m) return false;
  return isRealDate(Number(m[1]), Number(m[2]), Number(m[3])) && Number(m[4]) <= 23 && Number(m[5]) <= 59 && Number(m[6]) <= 59;
}

function parseBody(body: unknown): BookFreeAppointmentRequest {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const b = body as Record<string, unknown>;
  if ((b.patientId !== undefined && !isId(b.patientId)) || !isId(b.doctorId) || !isStartAt(b.startAt)) throw new AppError('VALIDATION_ERROR');
  return { patientId: b.patientId, doctorId: b.doctorId, startAt: b.startAt };
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));

export function toBenefit(r: Record<string, unknown>): FreeBenefitItem {
  return {
    folio: String(r.folio),
    reason: r.reason as FreeBenefitItem['reason'],
    patientId: Number(r.patientId),
    specialtyId: Number(r.specialtyId),
    specialty: String(r.specialty),
    originalDoctorId: Number(r.originalDoctorId),
    originalDoctor: String(r.originalDoctor),
    originalStartAt: iso(r.originalStartAt),
    openedAt: iso(r.openedAt),
    deadline: iso(r.deadline),
    state: r.state as FreeBenefitItem['state'],
    freeFolio: r.freeFolio === null || r.freeFolio === undefined ? null : String(r.freeFolio),
    canBook: Boolean(r.canBook),
    caseReason: r.caseReason === null || r.caseReason === undefined ? null : String(r.caseReason),
    declaredBy: (r.declaredBy ?? 'system') as FreeBenefitItem['declaredBy'],
    choiceAt: r.choiceAt === null || r.choiceAt === undefined ? null : iso(r.choiceAt),
  };
}

function toBooked(r: Record<string, unknown> | undefined): FreeAppointmentResponse {
  if (!r) throw new AppError('INTERNAL_ERROR');
  return { folio: String(r.folio), status: 'Pagada pendiente por atender', price: 0, originalFolio: String(r.originalFolio), reason: r.reason as FreeAppointmentResponse['reason'], startAt: iso(r.startAt) };
}

// GET /api/patients/1/free-appointments: the patient's free-appointment benefits (own record or a linked minor) xd
freeAppointmentsRouter.get('/patients/:id/free-appointments', requirePatient, async (req, res) => {
  const patientId = resolvePatientSubject(req, parseIdText(req.params.id));
  if (config.useMocks) return res.json(mock.listFreeBenefits(patientId, req.actor!));
  const [rows] = await execProc<Record<string, unknown>>(PROC_LIST_FREE_BENEFITS, {
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId }, // the session's account, checked against the patient in SQL (51082 when it may not act for that patient) xd
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
  });
  res.json((rows ?? []).map(toBenefit));
});

// POST /api/appointments/CIT-2026-000110/free-appointment body { patientId?, doctorId, startAt }: the folio is the original appointment's xd
freeAppointmentsRouter.post('/appointments/:folio/free-appointment', requirePatient, async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const body = parseBody(req.body);
  if (body.patientId !== undefined) resolvePatientSubject(req, body.patientId); // a selector among the session's patients: another one is PATIENT_ACCESS_DENIED xd
  if (config.useMocks) return res.status(201).json(mock.bookFreeAppointment(folio, body, req.actor!)); // same rule as the database: own record or guardian of a minor only xd
  // The booking account is the session's, never the client's: the database checks it may see the patient of the original appointment (51019 otherwise) xd
  const [rows] = await execProc<Record<string, unknown>>(PROC_BOOK_FREE_APPOINTMENT, {
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId },
    [PARAM_ORIGINAL_FOLIO]: { type: sql.VarChar(20), value: folio },
    [PARAMS.doctorId]: { type: sql.Int, value: body.doctorId },
    [PARAMS.startAt]: { type: sql.DateTimeOffset(3), value: new Date(body.startAt) },
  });
  res.status(201).json(toBooked(rows?.[0]));
});
// POST /api/appointments/CIT-2026-000110/incomplete-refund (no body): the patient, or the guardian of a minor, chooses the 100 % refund of an incomplete consultation (D-79); it
// needs no administrator validation. The account is the session's, never the client's; the database checks it may act for the patient of the appointment (and answers 51019, as for an unknown folio). A repeat of
// the same choice is 200 with replayed true and writes nothing xd
freeAppointmentsRouter.post('/appointments/:folio/incomplete-refund', requirePatient, async (req, res) => {
  const folio = parseFolio(req.params.folio);
  if (config.useMocks) return res.json(mock.chooseIncompleteRefund(folio, req.actor!));
  const [rows] = await execProc<Record<string, unknown>>(PROC_CHOOSE_INCOMPLETE_REFUND, {
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId },
    folio_cita: { type: sql.VarChar(20), value: folio },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: IncompleteRefundResult = {
    folio: String(r.folio), caseState: 'closed', choice: 'refund', choiceAt: iso(r.choiceAt), refundAmount: Number(r.refundAmount), refundState: String(r.refundState), replayed: Boolean(r.replayed),
  };
  res.json(body);
});
freeAppointmentsRouter.use(onBadPathEncoding);

// GET /api/staff/patients/1/free-appointments: reception reads a patient's benefits (folio, dates, specialty and doctor: no clinical data) xd
staffFreeAppointmentsRouter.get('/patients/:id/free-appointments', requireStaffRole('receptionist'), async (req, res) => {
  const patientId = parseIdText(req.params.id);
  if (config.useMocks) return res.json(mock.listFreeBenefits(patientId, null));
  const [rows] = await execProc<Record<string, unknown>>(PROC_LIST_FREE_BENEFITS_RECEPTION, {
    [PARAMS.receptionId]: { type: sql.VarChar(20), value: req.actor!.identifier },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
  });
  res.json((rows ?? []).map(toBenefit));
});

// POST /api/staff/appointments/CIT-2026-000110/free-appointment body { doctorId, startAt }: reception books on behalf of the patient who is present (D-80) xd
staffFreeAppointmentsRouter.post('/appointments/:folio/free-appointment', requireStaffRole('receptionist'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const body = parseBody(req.body);
  if (config.useMocks) return res.status(201).json(mock.bookFreeAppointment(folio, body, null));
  const [rows] = await execProc<Record<string, unknown>>(PROC_BOOK_FREE_APPOINTMENT_RECEPTION, {
    [PARAMS.receptionId]: { type: sql.VarChar(20), value: req.actor!.identifier },
    [PARAM_ORIGINAL_FOLIO]: { type: sql.VarChar(20), value: folio },
    [PARAMS.doctorId]: { type: sql.Int, value: body.doctorId },
    [PARAMS.startAt]: { type: sql.DateTimeOffset(3), value: new Date(body.startAt) },
  });
  res.status(201).json(toBooked(rows?.[0]));
});
staffFreeAppointmentsRouter.use(onBadPathEncoding);
