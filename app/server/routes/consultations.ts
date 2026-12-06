// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Consultation in progress, autosave, atomic closure, incomplete care and the final prescription (M5, SPEC-002; 018_consultas.sql).
// The doctor and the receptionist are the identifier of the session, never a value of the request. The doctor's routes are clinical, so they are NOT in the
// off-site list of network.ts: they need the hospital network (D-41), checked before the body is read. The patient's routes need only the session (RN-67). xd
import { Router, type Request } from 'express';
import type {
  CloseConsultationResponse, ConsultationDetail, DeclareIncompleteResponse, MedicationLine, PatientPrescriptionItem, PrescriptionView, ReceptionInProgressItem,
  SaveConsultationRequest, SaveConsultationResponse, ServiceLine,
} from '../../shared/contract.js';
import { requirePatient, requireStaffRole, resolvePatientSubject } from '../auth.js';
import { config } from '../config.js';
import * as mock from '../consultationMock.js';
import { execProc, getPool, sql } from '../db.js';
import {
  PARAMS, PROC_CLOSE_CONSULTATION, PROC_DECLARE_INCOMPLETE, PROC_DECLARE_INCOMPLETE_RECEPTION, PROC_DOCTOR_PRESCRIPTION, PROC_GET_CONSULTATION, PROC_LIST_PATIENT_PRESCRIPTIONS,
  PROC_PATIENT_PRESCRIPTION, PROC_SAVE_CONSULTATION, PROC_START_CONSULTATION, VIEW_RECEPTION_CONSULTATIONS_IN_PROGRESS,
} from '../dbNames.js';
import { AppError } from '../errors.js';
import { clientAddress } from '../network.js';
import { renderPrescriptionPdf } from '../pdfReceta.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

// Mounted under /api/staff (behind the hospital-network check) xd
export const staffConsultationsRouter = Router();
// Mounted under /api: the patient or the guardian of a linked minor reads the final prescription xd
export const prescriptionsRouter = Router();

const APPOINTMENT_FOLIO = /^CIT-\d{4}-\d{6}$/;
const ANY_FOLIO = /^(CIT|RCT|REC)-\d{4}-\d{6}$/;
const REVISION = /^0x[0-9A-Fa-f]{16}$/;
const MAX_LINES = 30;

function parseFolio(value: unknown, re: RegExp = APPOINTMENT_FOLIO): string {
  if (typeof value !== 'string' || !re.test(value)) throw new AppError('VALIDATION_ERROR');
  return value;
}
const object = (v: unknown): Record<string, unknown> => {
  if (typeof v !== 'object' || v === null || Array.isArray(v)) throw new AppError('VALIDATION_ERROR');
  return v as Record<string, unknown>;
};
const textOrNull = (v: unknown, max: number): string | null => {
  if (v === null || v === undefined) return null;
  if (typeof v !== 'string' || v.length > max) throw new AppError('VALIDATION_ERROR');
  return v;
};
const numberOrNull = (v: unknown, max = 1000): number | null => {
  if (v === null || v === undefined) return null;
  if (typeof v !== 'number' || !Number.isFinite(v) || v <= 0 || v >= max) throw new AppError('VALIDATION_ERROR');
  return v;
};
function lines<K extends string>(v: unknown, textKey: 'text', other: K): Array<{ text: string } & Record<K, string>> {
  if (!Array.isArray(v) || v.length > MAX_LINES) throw new AppError('VALIDATION_ERROR');
  return v.map((x) => {
    const o = object(x);
    if (typeof o[textKey] !== 'string' || typeof o[other] !== 'string') throw new AppError('VALIDATION_ERROR');
    return { text: o[textKey] as string, [other]: o[other] as string } as { text: string } & Record<K, string>;
  });
}

export function parseSaveBody(body: unknown): SaveConsultationRequest {
  const o = object(body);
  if (typeof o.revision !== 'string' || !REVISION.test(o.revision)) throw new AppError('VALIDATION_ERROR');
  return {
    revision: o.revision,
    weightKg: numberOrNull(o.weightKg),
    heightM: numberOrNull(o.heightM, 10), // metres: under 10, so 170 (centimetres) is a 400 and never an overflow of Decimal(4,2) xd
    findings: textOrNull(o.findings, 20000),
    diagnosis: textOrNull(o.diagnosis, 20000),
    treatment: textOrNull(o.treatment, 20000),
    treatmentDuration: textOrNull(o.treatmentDuration, 100),
    observations: textOrNull(o.observations, 20000),
    outcome: textOrNull(o.outcome, 300),
    medications: lines(o.medications, 'text', 'instructions') as MedicationLine[],
    services: lines(o.services, 'text', 'indication') as ServiceLine[],
  };
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));
const day = (v: unknown) => (v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10));
const numOrNull = (v: unknown) => (v === null || v === undefined ? null : Number(v));

type Row = Record<string, any>;

function toDetail(sets: Row[][]): ConsultationDetail {
  const r = sets[0]?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  return {
    folio: r.folio, patient: r.patient, birthDate: day(r.birthDate), ageYears: Number(r.ageYears), gender: r.gender ?? null, specialty: r.specialty, room: r.room ? `Consultorio ${r.room}` : null,
    startAt: iso(r.startAt), endAt: iso(r.endAt), arrivedAt: isoOrNull(r.arrivedAt), state: r.state, revision: r.revision, startedAt: iso(r.startedAt), lastSavedAt: iso(r.lastSavedAt),
    windowEndsAt: iso(r.windowEndsAt), toClose: Boolean(r.toClose), weightKg: numOrNull(r.weightKg), heightM: numOrNull(r.heightM), findings: r.findings ?? null, diagnosis: r.diagnosis ?? null,
    treatment: r.treatment ?? null, treatmentDuration: r.treatmentDuration ?? null, observations: r.observations ?? null, outcome: r.outcome ?? null,
    prescriptionFolio: r.prescriptionFolio ?? null, issuedAt: isoOrNull(r.issuedAt), alreadyStarted: r.alreadyStarted === null || r.alreadyStarted === undefined ? null : Boolean(r.alreadyStarted),
    medications: (sets[1] ?? []).map((m) => ({ text: m.text, instructions: m.instructions })),
    services: (sets[2] ?? []).map((s) => ({ text: s.text, indication: s.indication })),
  };
}

function toPrescription(sets: Row[][]): PrescriptionView {
  const r = sets[0]?.[0];
  if (!r) throw new AppError('CONSULTATION_PRESCRIPTION_NOT_FOUND');
  return {
    prescriptionFolio: r.prescriptionFolio, issuedAt: iso(r.issuedAt), appointmentFolio: r.appointmentFolio, specialty: r.specialty, doctor: r.doctor, doctorLicense: r.doctorLicense,
    patient: r.patient, patientAgeYears: Number(r.patientAgeYears), weightKg: numOrNull(r.weightKg), heightM: numOrNull(r.heightM), findings: r.findings ?? null, diagnosis: r.diagnosis,
    treatment: r.treatment, treatmentDuration: r.treatmentDuration, observations: r.observations ?? null,
    medications: (sets[1] ?? []).map((m) => ({ text: m.text, instructions: m.instructions })),
    services: (sets[2] ?? []).map((s) => ({ text: s.text, indication: s.indication })),
  };
}

const doctorId = (req: Request) => req.actor!.identifier!;
const ipOf = (req: Request) => clientAddress(req) ?? null;
const doctorParams = (req: Request, folio: string) => ({
  folio_cita: { type: sql.VarChar(20), value: folio },
  identificador_doctor: { type: sql.VarChar(20), value: doctorId(req) },
});

// ---- Doctor: the consultation xd

// POST /api/staff/doctor/consultations/CIT-2027-000123/start: only the assigned doctor, with the check-in, state 2 and the clinical window open xd
staffConsultationsRouter.post('/doctor/consultations/:folio/start', requireStaffRole('doctor'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  if (config.useMocks) return res.json(mock.startConsultation(folio, doctorId(req)));
  res.json(toDetail(await execProc<Row>(PROC_START_CONSULTATION, doctorParams(req, folio))));
});

// GET /api/staff/doctor/consultations/CIT-2027-000123: the assigned doctor only; an administrator never reads a consultation in progress (D-42) xd
staffConsultationsRouter.get('/doctor/consultations/:folio', requireStaffRole('doctor'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  if (config.useMocks) return res.json(mock.getConsultation(folio, doctorId(req)));
  res.json(toDetail(await execProc<Row>(PROC_GET_CONSULTATION, doctorParams(req, folio))));
});

// PUT /api/staff/doctor/consultations/CIT-2027-000123: autosave with the revision; a stale revision is 409 and writes nothing (D-30, RN-45) xd
staffConsultationsRouter.put('/doctor/consultations/:folio', requireStaffRole('doctor'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const body = parseSaveBody(req.body);
  if (config.useMocks) return res.json(mock.saveConsultation(folio, doctorId(req), body));
  const [rows] = await execProc<Row>(PROC_SAVE_CONSULTATION, {
    ...doctorParams(req, folio),
    revision: { type: sql.VarChar(18), value: body.revision },
    peso_kg: { type: sql.Decimal(5, 2), value: body.weightKg },
    estatura_m: { type: sql.Decimal(4, 2), value: body.heightM },
    hallazgos: { type: sql.NVarChar(sql.MAX), value: body.findings },
    diagnostico: { type: sql.NVarChar(sql.MAX), value: body.diagnosis },
    tratamiento: { type: sql.NVarChar(sql.MAX), value: body.treatment },
    duracion: { type: sql.NVarChar(100), value: body.treatmentDuration },
    observaciones: { type: sql.NVarChar(sql.MAX), value: body.observations },
    desenlace: { type: sql.NVarChar(4000), value: body.outcome },
    medicamentos: { type: sql.NVarChar(sql.MAX), value: JSON.stringify(body.medications) },
    servicios: { type: sql.NVarChar(sql.MAX), value: JSON.stringify(body.services) },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const out: SaveConsultationResponse = { revision: r.revision, savedAt: iso(r.savedAt) };
  res.json(out);
});

// POST /api/staff/doctor/consultations/CIT-2027-000123/close body { revision }: explicit and atomic; creates the final prescription (D-30, D-76) xd
staffConsultationsRouter.post('/doctor/consultations/:folio/close', requireStaffRole('doctor'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const o = object(req.body);
  if (typeof o.revision !== 'string' || !REVISION.test(o.revision)) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(mock.closeConsultation(folio, doctorId(req), o.revision));
  const [rows] = await execProc<Row>(PROC_CLOSE_CONSULTATION, {
    ...doctorParams(req, folio),
    revision: { type: sql.VarChar(18), value: o.revision },
    ip_cliente: { type: sql.VarChar(45), value: ipOf(req) },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const out: CloseConsultationResponse = { prescriptionFolio: r.prescriptionFolio, issuedAt: iso(r.issuedAt), appointmentFolio: r.appointmentFolio, appointmentStatus: String(r.appointmentStatus) };
  res.json(out);
});

function parseDeclare(body: unknown): { reason: string; careProvided: 'none' | 'partial' } {
  const o = object(body);
  if (typeof o.reason !== 'string' || o.reason.trim() === '' || o.reason.length > 4000) throw new AppError('VALIDATION_ERROR');
  if (o.careProvided !== 'none' && o.careProvided !== 'partial') throw new AppError('VALIDATION_ERROR');
  return { reason: o.reason, careProvided: o.careProvided };
}
function toDeclared(r: Row | undefined): DeclareIncompleteResponse {
  if (!r) throw new AppError('INTERNAL_ERROR');
  return { caseId: Number(r.caseId), appointmentFolio: r.appointmentFolio, appointmentStatus: String(r.appointmentStatus) };
}

// POST /api/staff/doctor/consultations/CIT-2027-000123/incomplete body { reason, careProvided }: the assigned doctor declares incomplete care (D-92, D-81) xd
staffConsultationsRouter.post('/doctor/consultations/:folio/incomplete', requireStaffRole('doctor'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const body = parseDeclare(req.body);
  if (config.useMocks) return res.json(mock.declareIncomplete(folio, doctorId(req), body.careProvided));
  const [rows] = await execProc<Row>(PROC_DECLARE_INCOMPLETE, {
    ...doctorParams(req, folio),
    motivo: { type: sql.NVarChar(4000), value: body.reason },
    atencion: { type: sql.VarChar(8), value: body.careProvided },
    ip_cliente: { type: sql.VarChar(45), value: ipOf(req) },
  });
  res.json(toDeclared(rows?.[0]));
});

// ---- Doctor: the final prescription xd

// GET /api/staff/doctor/prescriptions/RCT-2027-000001 (or the appointment folio): the doctor's own issued prescription xd
staffConsultationsRouter.get('/doctor/prescriptions/:folio', requireStaffRole('doctor'), async (req, res) => {
  const folio = parseFolio(req.params.folio, ANY_FOLIO);
  if (config.useMocks) return res.json(mock.doctorPrescription(folio, doctorId(req)));
  res.json(toPrescription(await execProc<Row>(PROC_DOCTOR_PRESCRIPTION, { identificador_doctor: { type: sql.VarChar(20), value: doctorId(req) }, folio: { type: sql.VarChar(20), value: folio } })));
});

function sendPdf(res: import('express').Response, view: PrescriptionView, pdf: Buffer): void {
  res.setHeader('Content-Type', 'application/pdf');
  res.setHeader('Content-Disposition', `attachment; filename="receta-${view.prescriptionFolio}.pdf"`);
  res.setHeader('Cache-Control', 'no-store');
  res.send(pdf);
}

staffConsultationsRouter.get('/doctor/prescriptions/:folio/pdf', requireStaffRole('doctor'), async (req, res) => {
  const folio = parseFolio(req.params.folio, ANY_FOLIO);
  const view = config.useMocks
    ? mock.doctorPrescription(folio, doctorId(req))
    : toPrescription(await execProc<Row>(PROC_DOCTOR_PRESCRIPTION, { identificador_doctor: { type: sql.VarChar(20), value: doctorId(req) }, folio: { type: sql.VarChar(20), value: folio } }));
  sendPdf(res, view, await renderPrescriptionPdf(view));
});

// ---- Reception: incomplete care only; reception never sees a prescription (RN-31) xd

// GET /api/staff/reception/consultations-in-progress: folio, patient, doctor and times; no clinical content xd
staffConsultationsRouter.get('/reception/consultations-in-progress', requireStaffRole('receptionist'), async (_req, res) => {
  if (config.useMocks) return res.json(mock.receptionInProgress());
  const result = await (await getPool())
    .request()
    .query(`SELECT folio, patient, doctor, room, startAt, startedAt, windowEndsAt, canDeclare FROM ${VIEW_RECEPTION_CONSULTATIONS_IN_PROGRESS} ORDER BY startAt`);
  const items: ReceptionInProgressItem[] = result.recordset.map((r) => ({
    folio: r.folio, patient: r.patient, doctor: r.doctor, room: r.room ? `Consultorio ${r.room}` : null, startAt: iso(r.startAt), startedAt: iso(r.startedAt),
    windowEndsAt: iso(r.windowEndsAt), canDeclare: Boolean(r.canDeclare),
  }));
  res.json(items);
});

// POST /api/staff/reception/consultations/CIT-2027-000123/incomplete body { reason, careProvided } (D-92; PROVISIONAL MED-07: a consultation started that same day) xd
staffConsultationsRouter.post('/reception/consultations/:folio/incomplete', requireStaffRole('receptionist'), async (req, res) => {
  const folio = parseFolio(req.params.folio);
  const body = parseDeclare(req.body);
  if (config.useMocks) return res.json(mock.declareIncompleteByReception(folio, body.careProvided));
  const [rows] = await execProc<Row>(PROC_DECLARE_INCOMPLETE_RECEPTION, {
    folio_cita: { type: sql.VarChar(20), value: folio },
    identificador_recepcion: { type: sql.VarChar(20), value: req.actor!.identifier },
    motivo: { type: sql.NVarChar(4000), value: body.reason },
    atencion: { type: sql.VarChar(8), value: body.careProvided },
    ip_cliente: { type: sql.VarChar(45), value: ipOf(req) },
  });
  res.json(toDeclared(rows?.[0]));
});
staffConsultationsRouter.use(onBadPathEncoding);

// ---- Patient or guardian: final prescriptions (RN-67; D-52, D-76) xd

// GET /api/patients/1/prescriptions: the final prescriptions of the patient (or of a linked minor), newest first xd
prescriptionsRouter.get('/patients/:id/prescriptions', requirePatient, async (req, res) => {
  const patientId = resolvePatientSubject(req, parseIdText(req.params.id));
  if (config.useMocks) return res.json(mock.listPatientPrescriptions(patientId));
  const [rows] = await execProc<Row>(PROC_LIST_PATIENT_PRESCRIPTIONS, {
    id_cuenta_actor: { type: sql.Int, value: req.actor!.accountId },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
  });
  const items: PatientPrescriptionItem[] = (rows ?? []).map((r) => ({ appointmentFolio: r.appointmentFolio, prescriptionFolio: r.prescriptionFolio, issuedAt: iso(r.issuedAt), doctor: r.doctor, specialty: r.specialty }));
  res.json(items);
});

async function patientView(req: Request): Promise<PrescriptionView> {
  const patientId = resolvePatientSubject(req, parseIdText(req.params.id));
  const folio = parseFolio(req.params.folio, ANY_FOLIO);
  if (config.useMocks) return mock.patientPrescription(patientId, folio);
  return toPrescription(
    await execProc<Row>(PROC_PATIENT_PRESCRIPTION, {
      id_cuenta_actor: { type: sql.Int, value: req.actor!.accountId },
      [PARAMS.patientId]: { type: sql.Int, value: patientId },
      folio: { type: sql.VarChar(20), value: folio },
    }),
  );
}

// GET /api/patients/1/prescriptions/RCT-2027-000001: another patient's, an in-progress or an incomplete one is the same 404 (RN-67) xd
prescriptionsRouter.get('/patients/:id/prescriptions/:folio', requirePatient, async (req, res) => {
  res.json(await patientView(req));
});

// GET /api/patients/1/prescriptions/RCT-2027-000001/pdf: attachment receta-<folio>.pdf, never cached xd
prescriptionsRouter.get('/patients/:id/prescriptions/:folio/pdf', requirePatient, async (req, res) => {
  const view = await patientView(req);
  sendPdf(res, view, await renderPrescriptionPdf(view));
});
prescriptionsRouter.use(onBadPathEncoding);
