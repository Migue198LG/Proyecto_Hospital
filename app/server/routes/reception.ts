// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Reception, block 5 (042_recepcion_pacientes_registro_bajas.sql): patient search and record, the status of patients and technicians (D-125, D-126), the booking and the minor registration on behalf
// of a patient (D-124), the administrative details of an appointment and a service (D-130, D-120), the open free replacements (UI-R08 1) and the catalog reads with a patient (D-69). Mounted
// under /api/staff: the prefix requires the hospital network and each route runs session and role receptionist. The actor is the session token, never a value of the request (the procedures
// resolve it by @hash_token). No route returns clinical content (RN-14). One new file, so it does not collide with accounts.ts, registration.ts or people.ts xd
import { Router } from 'express';
import type {
  AppointmentStatusChange, BookAppointmentResponse, Doctor, FreeBenefitItem, PatientGender, PatientStateRequest, PatientStateResponse, ReceptionAppointmentDetail,
  ReceptionBookAppointmentRequest, ReceptionFreeReplacementItem, ReceptionGuardian, ReceptionLinkedMinor, ReceptionMinorCreated, ReceptionMinorRequest, ReceptionPatientAppointment,
  ReceptionPatientRecord, ReceptionPatientSearchItem, ReceptionPatientService, ReceptionServiceDetail, Specialty, TechnicianStateResponse,
} from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import {
  PARAMS, PROC_APPOINTMENT_DETAIL_RECEPTION, PROC_BOOK_APPOINTMENT_RECEPTION, PROC_FREE_REPLACEMENTS_RECEPTION, PROC_LIST_DOCTORS, PROC_LIST_SPECIALTIES, PROC_PATIENT_RECORD_RECEPTION,
  PROC_REGISTER_MINOR_RECEPTION, PROC_SEARCH_PATIENTS_RECEPTION, PROC_SERVICE_DETAIL_RECEPTION, PROC_SET_PATIENT_STATE, PROC_SET_TECHNICIAN_STATE,
} from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { clientAddress } from '../network.js';
import * as mock from '../receptionMock.js';
import { toOffsetIso } from '../time.js';
import { isStartAt } from './appointments.js';
import { MAX_SQL_SMALLINT, isId, onBadPathEncoding, parseIdText } from './catalog.js';
import { toBenefit } from './freeAppointments.js';
import { parseLinkMinorBody } from './minors.js';

export const receptionRouter = Router();

const CIT_FOLIO = /^CIT-\d{4}-\d{6}$/;
type Row = Record<string, unknown>;

const iso = (v: unknown): string => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown): string | null => (v === null || v === undefined ? null : iso(v));
const strOrNull = (v: unknown): string | null => (v === null || v === undefined ? null : String(v));
const numOrNull = (v: unknown): number | null => (v === null || v === undefined ? null : Number(v));
// A date column (no time) as YYYY-MM-DD, never shifted by the server's time zone xd
const dateText = (v: unknown): string => (v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10));

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}
// The reason of a status change: 1 to 300 characters after trim (D-125, D-126) xd
function reasonOf(value: unknown): string {
  if (typeof value !== 'string') throw new AppError('VALIDATION_ERROR');
  const v = value.trim();
  if (v.length === 0 || v.length > 300) throw new AppError('VALIDATION_ERROR');
  return v;
}
function stateBody(raw: unknown): PatientStateRequest {
  const b = bodyOf(raw);
  if (typeof b.active !== 'boolean') throw new AppError('VALIDATION_ERROR');
  return { active: b.active, reason: reasonOf(b.reason) };
}
function parseFolio(value: unknown): string {
  if (typeof value !== 'string' || !CIT_FOLIO.test(value)) throw new AppError('VALIDATION_ERROR');
  return value;
}

function toSearchItem(r: Row): ReceptionPatientSearchItem {
  return {
    patientId: Number(r.patientId), fullName: String(r.fullName), birthDate: dateText(r.birthDate), isMinor: Boolean(r.isMinor), curp: String(r.curp), phone: strOrNull(r.phone),
    contactEmail: strOrNull(r.contactEmail), hasAccount: Boolean(r.hasAccount), isActive: Boolean(r.isActive), guardianId: numOrNull(r.guardianId), guardianName: strOrNull(r.guardianName),
  };
}

// ---- Patients: search, record, status xd

// The four sets of usp_ficha_paciente_recepcion as the contract: the links set has a relation column (guardian | minor) and, being a UNION, names both kinds of row by `name`;
// an empty header means the patient does not exist xd
export function buildPatientRecord(header: Row[], links: Row[], appointments: Row[], servicesRows: Row[]): ReceptionPatientRecord {
  const h = header[0];
  if (!h) throw new AppError('PATIENT_RECORD_NOT_FOUND');
  const guardianRow = links.find((l) => l.relation === 'guardian');
  const guardian: ReceptionGuardian | null = guardianRow
    ? { guardianId: Number(guardianRow.guardianId), name: String(guardianRow.name), phone: strOrNull(guardianRow.phone), email: strOrNull(guardianRow.email), relationship: String(guardianRow.relationship ?? ''), hasAccount: Boolean(guardianRow.hasAccount) }
    : null;
  const minors: ReceptionLinkedMinor[] = links.filter((l) => l.relation === 'minor').map((l) => ({ patientId: Number(l.patientId), fullName: String(l.name), birthDate: dateText(l.birthDate) }));
  return {
    patient: { ...toSearchItem(h), gender: strOrNull(h.gender) as PatientGender | null, createdAt: iso(h.createdAt) },
    guardian,
    minors,
    appointments: appointments.map((a): ReceptionPatientAppointment => ({
      folio: String(a.folio), specialty: String(a.specialty), doctor: String(a.doctor), startAt: iso(a.startAt), statusCode: String(a.statusCode), status: String(a.status), paid: Boolean(a.paid), isFree: Boolean(a.isFree),
    })),
    services: servicesRows.map((r): ReceptionPatientService => ({
      requestId: Number(r.requestId), folio: String(r.folio), service: String(r.service), laboratory: String(r.laboratory), startAt: isoOrNull(r.startAt), statusCode: String(r.statusCode), status: String(r.status), paid: Boolean(r.paid),
    })),
  };
}

// GET /api/staff/reception/patients/search?q=: 3 to 100 characters, at most 50 rows; by CURP, CIT or SRV folio, e-mail, telephone or name, never by the internal id. Registered before
// /patients/:patientId so "search" is not read as an id xd
receptionRouter.get('/reception/patients/search', requireStaffRole('receptionist'), async (req, res) => {
  const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
  if (q.length < 3 || q.length > 100) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(await mock.searchPatients(q));
  const [rows] = await execProc<Row>(PROC_SEARCH_PATIENTS_RECEPTION, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    texto: { type: sql.NVarChar(100), value: q },
  });
  const body: ReceptionPatientSearchItem[] = (rows ?? []).map(toSearchItem);
  res.json(body);
});

// GET /api/staff/reception/patients/:patientId: header, links, appointments and services (four sets); never clinical content. The free benefits stay in GET /api/staff/patients/:id/free-appointments xd
receptionRouter.get('/reception/patients/:patientId', requireStaffRole('receptionist'), async (req, res) => {
  const patientId = parseIdText(req.params.patientId);
  if (config.useMocks) return res.json(await mock.patientRecord(patientId));
  const [header, links, appointments, servicesRows] = await execProc<Row>(PROC_PATIENT_RECORD_RECEPTION, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
  });
  res.json(buildPatientRecord(header ?? [], links ?? [], appointments ?? [], servicesRows ?? []));
});

// POST /api/staff/reception/patients/:patientId/status body { active, reason } (D-125): deactivation is refused with the folios of the appointments and services in the way, or while the
// patient is the active guardian of a minor; a deactivation closes the account's sessions xd
receptionRouter.post('/reception/patients/:patientId/status', requireStaffRole('receptionist'), async (req, res) => {
  const patientId = parseIdText(req.params.patientId);
  const b = stateBody(req.body);
  if (config.useMocks) return res.json(await mock.setPatientState(patientId, b.active, b.reason));
  const [rows] = await execProc<Row>(PROC_SET_PATIENT_STATE, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
    activar: { type: sql.Bit, value: b.active },
    motivo: { type: sql.NVarChar(4000), value: b.reason },
    ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: PatientStateResponse = { patientId: Number(r.patientId), isActive: Boolean(r.isActive), changedAt: iso(r.changedAt), revokedSessions: Number(r.revokedSessions ?? 0) };
  res.json(body);
});

// POST /api/staff/reception/patients/:patientId/appointments body { doctorId, specialtyId, startAt }: reception books for the patient with the same rules as the patient (D-35); payment stays
// online (D-04) xd
receptionRouter.post('/reception/patients/:patientId/appointments', requireStaffRole('receptionist'), async (req, res) => {
  const patientId = parseIdText(req.params.patientId);
  const b = bodyOf(req.body);
  if (!isId(b.doctorId) || !isId(b.specialtyId, MAX_SQL_SMALLINT) || !isStartAt(b.startAt)) throw new AppError('VALIDATION_ERROR');
  const input: ReceptionBookAppointmentRequest = { doctorId: b.doctorId, specialtyId: b.specialtyId, startAt: b.startAt };
  if (config.useMocks) return res.status(201).json(mock.bookForPatient(patientId, input));
  const [rows] = await execProc<Row>(PROC_BOOK_APPOINTMENT_RECEPTION, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
    [PARAMS.doctorId]: { type: sql.Int, value: input.doctorId },
    [PARAMS.specialtyId]: { type: sql.SmallInt, value: input.specialtyId },
    [PARAMS.startAt]: { type: sql.DateTimeOffset(3), value: new Date(input.startAt) },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: BookAppointmentResponse = { folio: String(r.folio), status: r.status as BookAppointmentResponse['status'], paymentReference: String(r.paymentReference), paymentDeadline: iso(r.paymentDeadline), price: Number(r.price) };
  res.status(201).json(body);
});

// POST /api/staff/reception/minors body { guardianPatientId, curp, names, lastName1, lastName2?, birthDate, gender, relationship } (D-124, D-67): the guardian is an adult patient with an active
// account (GUARDIAN_NOT_ELIGIBLE otherwise; PROVISIONAL: a guardian without an account is open question 7.1) xd
receptionRouter.post('/reception/minors', requireStaffRole('receptionist'), async (req, res) => {
  const input = parseLinkMinorBody(req.body);
  const guardianPatientId = (bodyOf(req.body) as Partial<Record<keyof ReceptionMinorRequest, unknown>>).guardianPatientId;
  if (!isId(guardianPatientId)) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.status(201).json(await mock.registerMinor({ ...input, guardianPatientId }));
  const [rows] = await execProc<Row>(PROC_REGISTER_MINOR_RECEPTION, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    id_paciente_tutor: { type: sql.Int, value: guardianPatientId },
    curp: { type: sql.VarChar(30), value: input.curp },
    nombre: { type: sql.NVarChar(4000), value: input.names },
    apellido_paterno: { type: sql.NVarChar(4000), value: input.lastName1 },
    apellido_materno: { type: sql.NVarChar(4000), value: input.lastName2 },
    fecha_nacimiento: { type: sql.Date, value: new Date(`${input.birthDate}T00:00:00Z`) }, // UTC midnight: the server's time zone cannot shift the day xd
    genero: { type: sql.VarChar(20), value: input.gender },
    parentesco: { type: sql.NVarChar(4000), value: input.relationship },
    ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: ReceptionMinorCreated = { patientId: Number(r.patientId), fullName: String(r.fullName), guardianId: Number(r.guardianId), guardianName: String(r.guardianName) };
  res.status(201).json(body);
});

// POST /api/staff/reception/technicians/:technicianId/status body { active, reason } (D-126): a technician has no account (D-33), so this is apart from /reception/staff/:employeeId/status,
// which still answers ACCOUNT_NOT_FOUND for a technician xd
receptionRouter.post('/reception/technicians/:technicianId/status', requireStaffRole('receptionist'), async (req, res) => {
  const technicianId = parseIdText(req.params.technicianId);
  const b = stateBody(req.body);
  if (config.useMocks) return res.json(mock.setTechnicianState(technicianId, b.active, b.reason));
  const [rows] = await execProc<Row>(PROC_SET_TECHNICIAN_STATE, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    id_tecnico: { type: sql.Int, value: technicianId },
    activar: { type: sql.Bit, value: b.active },
    motivo: { type: sql.NVarChar(4000), value: b.reason },
    ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: TechnicianStateResponse = { technicianId: Number(r.technicianId), isActive: Boolean(r.isActive), changedAt: iso(r.changedAt) };
  res.json(body);
});

// ---- Details and replacements xd

// The three sets of usp_detalle_cita_recepcion as the contract; an empty header is APPOINTMENT_NOT_FOUND with the text "La cita no existe." xd
export function buildAppointmentDetail(header: Row[], history: Row[], requests: Row[]): ReceptionAppointmentDetail {
  const h = header[0];
  if (!h) throw new AppError('APPOINTMENT_NOT_FOUND', 'La cita no existe.');
  return {
    folio: String(h.folio), patientId: Number(h.patientId), patient: String(h.patient), isMinor: Boolean(h.isMinor), guardianName: strOrNull(h.guardianName), specialty: String(h.specialty), doctor: String(h.doctor),
    room: h.room ? `Consultorio ${h.room}` : null, startAt: iso(h.startAt), endAt: iso(h.endAt), statusCode: String(h.statusCode), status: String(h.status), isFree: Boolean(h.isFree), paid: Boolean(h.paid),
    paidAt: isoOrNull(h.paidAt), paymentDeadline: isoOrNull(h.paymentDeadline), refundState: strOrNull(h.refundState), arrivedAt: isoOrNull(h.arrivedAt), arrivalRegisteredBy: strOrNull(h.arrivalRegisteredBy),
    identityDocumentType: strOrNull(h.identityDocumentType) as ReceptionAppointmentDetail['identityDocumentType'], arrivalGuardianName: strOrNull(h.arrivalGuardianName),
    replacesFolio: strOrNull(h.replacesFolio), replacementFolio: strOrNull(h.replacementFolio),
    statusHistory: history.map((c): AppointmentStatusChange => ({ fromStatus: strOrNull(c.fromStatus) ?? '', toStatus: String(c.toStatus), changedAt: iso(c.changedAt), actor: String(c.actor ?? '') })),
    cancellationRequests: requests.map((c) => ({ requestedAt: iso(c.requestedAt), reason: String(c.reason), decision: String(c.decision), decidedAt: isoOrNull(c.decidedAt) })),
  };
}

// GET /api/staff/reception/appointments/:folio: header, status history (never its reason) and the doctor's cancellation requests (D-130, D-120); no clinical content xd
receptionRouter.get('/reception/appointments/:folio', requireStaffRole('receptionist'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  if (config.useMocks) return res.json(mock.appointmentDetail(folio));
  // SQL 51019 carries the patient-side text; reception reads "La cita no existe." as the mock does xd
  const [header, history, requests] = await execProc<Row>(PROC_APPOINTMENT_DETAIL_RECEPTION, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    folio_cita: { type: sql.VarChar(20), value: folio },
  }).catch((err: unknown) => {
    if ((err as { number?: number } | null)?.number === 51019) throw new AppError('APPOINTMENT_NOT_FOUND', 'La cita no existe.');
    throw err;
  });
  res.json(buildAppointmentDetail(header ?? [], history ?? [], requests ?? []));
});

// GET /api/staff/reception/service-requests/:requestId: administrative detail of a service request; never its result (RN-14) xd
receptionRouter.get('/reception/service-requests/:requestId', requireStaffRole('receptionist'), async (req, res) => {
  const requestId = parseIdText(req.params.requestId);
  if (config.useMocks) return res.json(mock.serviceDetail(requestId));
  const [rows] = await execProc<Row>(PROC_SERVICE_DETAIL_RECEPTION, {
    hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
    id_solicitud_servicio: { type: sql.Int, value: requestId },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('SERVICE_PURCHASE_NOT_FOUND');
  const body: ReceptionServiceDetail = {
    requestId: Number(r.requestId), folio: String(r.folio), customer: String(r.customer), customerKind: r.customerKind as ReceptionServiceDetail['customerKind'], isMinor: Boolean(r.isMinor),
    guardianName: strOrNull(r.guardianName), service: String(r.service), laboratory: String(r.laboratory), startAt: isoOrNull(r.startAt), endAt: isoOrNull(r.endAt), statusCode: String(r.statusCode),
    status: String(r.status), paid: Boolean(r.paid), paymentChannel: strOrNull(r.paymentChannel) as ReceptionServiceDetail['paymentChannel'], paidAt: isoOrNull(r.paidAt),
    bookingChannel: r.bookingChannel as ReceptionServiceDetail['bookingChannel'], purchasedAt: iso(r.purchasedAt), arrivedAt: isoOrNull(r.arrivedAt), arrivalRegisteredBy: strOrNull(r.arrivalRegisteredBy),
    identityDocumentType: strOrNull(r.identityDocumentType) as ReceptionServiceDetail['identityDocumentType'], technician: strOrNull(r.technician),
  };
  res.json(body);
});

// GET /api/staff/reception/free-replacements (UI-R08 1): the open free replacements after a No-show, for every patient; booking one stays POST /api/staff/appointments/:folio/free-appointment xd
receptionRouter.get('/reception/free-replacements', requireStaffRole('receptionist'), async (req, res) => {
  if (config.useMocks) return res.json(mock.freeReplacements());
  const [rows] = await execProc<Row>(PROC_FREE_REPLACEMENTS_RECEPTION, { hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash } });
  const body: ReceptionFreeReplacementItem[] = (rows ?? []).map((r) => ({
    ...(toBenefit(r) as FreeBenefitItem), patient: String(r.patient), isMinor: Boolean(r.isMinor), guardianName: strOrNull(r.guardianName),
  }));
  res.json(body);
});

// ---- Catalog reads with a patient (R2, D-69): the public procedures already filter by @id_paciente; the only change is who may pass patientId (any patient for reception, not only the
// session's own). GET /api/doctors/:id/slots is public and carries no patient, so reception uses it as it is xd

// GET /api/staff/reception/specialties?patientId= (patientId optional): a minor sees Pediatría and the specialties with a doctor who attends minors xd
receptionRouter.get('/reception/specialties', requireStaffRole('receptionist'), async (req, res) => {
  const patientId = req.query.patientId === undefined ? undefined : parseIdText(req.query.patientId);
  if (config.useMocks) return res.json(mocks.listSpecialties(patientId));
  const [rows] = await execProc<Specialty>(PROC_LIST_SPECIALTIES, { [PARAMS.patientId]: { type: sql.Int, value: patientId ?? null } });
  res.json((rows ?? []).map((r) => ({ id: r.id, code: r.code, name: r.name, price: r.price })));
});

// GET /api/staff/reception/doctors?specialtyId=&patientId= (specialtyId required, patientId optional): with a minor, only doctors who attend minors (D-69) xd
receptionRouter.get('/reception/doctors', requireStaffRole('receptionist'), async (req, res) => {
  const specialtyId = parseIdText(req.query.specialtyId, MAX_SQL_SMALLINT);
  const patientId = req.query.patientId === undefined ? undefined : parseIdText(req.query.patientId);
  if (config.useMocks) return res.json(mocks.listDoctors(specialtyId, patientId));
  const [rows] = await execProc<{ id: number; name: string; shift: Doctor['shift']; days: string | null }>(PROC_LIST_DOCTORS, {
    [PARAMS.specialtyId]: { type: sql.SmallInt, value: specialtyId },
    [PARAMS.patientId]: { type: sql.Int, value: patientId ?? null },
  });
  const doctors: Doctor[] = (rows ?? []).map((d) => ({ id: d.id, name: d.name, shift: d.shift, days: (d.days ?? '').split(',').map((s) => s.trim()).filter(Boolean) }));
  res.json(doctors);
});

receptionRouter.use(onBadPathEncoding);
