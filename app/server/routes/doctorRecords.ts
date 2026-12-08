// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The doctor's own records for the rubric (038_rubrica_3p.sql): the log of the appointments of a patient the doctor has (D-114, D-117) and the whole
// history of the prescriptions the doctor issued (D-122, D-142). Mounted under /api/staff behind the hospital-network check of app.ts, with no exception for any
// role or route (D-41; D-122; D-134). The doctor is the institutional identifier of the session, never a value of the request (D-87). xd
import { Router } from 'express';
import type { Request } from 'express';
import type { DoctorPatientLogItem, DoctorPrescriptionListItem, LogPage } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import * as adminMock from '../adminMock.js';
import * as consultationMock from '../consultationMock.js';
import { getPool, sql } from '../db.js';
import { PROC_DOCTOR_PATIENT_LOG, PROC_DOCTOR_PRESCRIPTION_LIST } from '../dbNames.js';
import { AppError } from '../errors.js';
import { toOffsetIso } from '../time.js';
import { isRealDate, onBadPathEncoding } from './catalog.js';

export const doctorRecordsRouter = Router();

function doctorIdentifier(req: Request): string {
  const id = req.actor?.identifier;
  if (!id) throw new AppError('SESSION_INVALID');
  return id;
}

// One query value as text: absent is undefined; a repeated or nested value is an invalid filter xd
function queryText(value: unknown): string | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== 'string') throw new AppError('READ_FILTER_INVALID');
  return value;
}

function wholeNumber(value: unknown, fallback: number): number {
  const text = queryText(value);
  if (text === undefined) return fallback;
  if (!/^\d{1,7}$/.test(text)) throw new AppError('READ_FILTER_INVALID');
  return Number(text);
}

// A local date YYYY-MM-DD that exists; anything else is an invalid period (the database still checks the order and the range) xd
function periodDate(value: unknown): string | null {
  const text = queryText(value);
  if (text === undefined) return null;
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(text);
  if (!m || !isRealDate(Number(m[1]), Number(m[2]), Number(m[3]))) throw new AppError('PERIOD_INVALID');
  return text;
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const textOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));

// RN-17: the log is read-only. Any verb other than GET and HEAD is rejected after session and role, with nothing read or written xd
doctorRecordsRouter.all('/doctor/patient-log', requireStaffRole('doctor'), (req, _res, next) => {
  if (req.method === 'GET' || req.method === 'HEAD') return next();
  next(new AppError('METHOD_NOT_ALLOWED'));
});

// GET /api/staff/doctor/patient-log?patientId=12 or ?name=Lucía Hernández Ortega&page=&pageSize=: exactly one of the two filters xd
doctorRecordsRouter.get('/doctor/patient-log', requireStaffRole('doctor'), async (req, res) => {
  const identifier = doctorIdentifier(req);
  const idText = queryText(req.query.patientId);
  const nameText = queryText(req.query.name);
  if ((idText === undefined) === (nameText === undefined)) throw new AppError('READ_FILTER_INVALID');
  let patientId: number | null = null;
  let name: string | null = null;
  if (idText !== undefined) {
    if (!/^\d{1,9}$/.test(idText) || Number(idText) < 1) throw new AppError('READ_FILTER_INVALID');
    patientId = Number(idText);
  } else {
    name = nameText!.trim();
    if (name.length < 3 || name.length > 200) throw new AppError('READ_FILTER_INVALID');
  }
  const page = wholeNumber(req.query.page, 1);
  const pageSize = wholeNumber(req.query.pageSize, 25);
  if (config.useMocks) return res.json(adminMock.doctorPatientLog(identifier, { patientId, name }, page, pageSize));
  const result = await (await getPool())
    .request()
    .input('identificador_doctor', sql.VarChar(20), identifier)
    .input('id_paciente', sql.Int, patientId)
    .input('nombre_paciente', sql.NVarChar(4000), name)
    .input('pagina', sql.Int, page)
    .input('tamano', sql.Int, pageSize)
    .output('total', sql.Int)
    .execute(PROC_DOCTOR_PATIENT_LOG);
  const rows = result.recordset as unknown as Array<Record<string, unknown>>;
  const body: LogPage<DoctorPatientLogItem> = {
    total: Number(result.output.total ?? 0),
    page,
    pageSize,
    items: rows.map((r) => ({
      logId: Number(r.logId),
      loggedAt: iso(r.loggedAt),
      folio: String(r.folio),
      appointmentAt: iso(r.appointmentAt),
      status: String(r.status),
      doctor: String(r.doctor),
      specialty: String(r.specialty),
      cost: Number(r.cost),
      patient: String(r.patient),
      diagnosis: r.diagnosis === null || r.diagnosis === undefined || r.diagnosis === '—' ? null : String(r.diagnosis), // '—' is another doctor's appointment (D-114) xd
    })),
  };
  res.json(body);
});

// medications arrives as the JSON text of the procedure (NULL when the prescription has no medication line); anything unreadable is an empty list xd
function parseMedications(value: unknown): DoctorPrescriptionListItem['medications'] {
  if (typeof value !== 'string' || value === '') return [];
  try {
    const parsed: unknown = JSON.parse(value);
    if (!Array.isArray(parsed)) return [];
    return parsed.map((m: Record<string, unknown>) => ({ lineNumber: Number(m.lineNumber), text: String(m.text), instructions: String(m.instructions ?? '') }));
  } catch {
    return [];
  }
}

// GET /api/staff/doctor/prescriptions?from=2026-10-01&to=2026-12-07&q=lucia&page=&pageSize=: the signed-in doctor's own issued prescriptions, all of them xd
doctorRecordsRouter.get('/doctor/prescriptions', requireStaffRole('doctor'), async (req, res) => {
  const identifier = doctorIdentifier(req);
  const from = periodDate(req.query.from);
  const to = periodDate(req.query.to);
  const qText = queryText(req.query.q);
  const q = qText === undefined || qText.trim() === '' ? null : qText.trim();
  if (q !== null && q.length > 200) throw new AppError('READ_FILTER_INVALID');
  const page = wholeNumber(req.query.page, 1);
  const pageSize = wholeNumber(req.query.pageSize, 25);
  if (config.useMocks) return res.json(consultationMock.doctorPrescriptionList(identifier, { from, to, q }, page, pageSize));
  const result = await (await getPool())
    .request()
    .input('identificador_doctor', sql.VarChar(20), identifier)
    .input('desde', sql.Date, from === null ? null : new Date(`${from}T00:00:00Z`)) // UTC midnight: the server's time zone cannot shift the day xd
    .input('hasta', sql.Date, to === null ? null : new Date(`${to}T00:00:00Z`))
    .input('texto', sql.NVarChar(200), q)
    .input('pagina', sql.Int, page)
    .input('tamano', sql.Int, pageSize)
    .output('total', sql.Int)
    .execute(PROC_DOCTOR_PRESCRIPTION_LIST);
  const rows = result.recordset as unknown as Array<Record<string, unknown>>;
  const body: LogPage<DoctorPrescriptionListItem> = {
    total: Number(result.output.total ?? 0),
    page,
    pageSize,
    items: rows.map((r) => ({
      prescriptionFolio: String(r.prescriptionFolio),
      issuedAt: iso(r.issuedAt),
      appointmentFolio: String(r.appointmentFolio),
      patientId: Number(r.patientId),
      patient: String(r.patient),
      patientAgeYears: Number(r.patientAgeYears),
      doctor: String(r.doctor),
      doctorLicense: String(r.doctorLicense),
      diagnosis: String(r.diagnosis),
      treatment: String(r.treatment),
      treatmentDuration: String(r.treatmentDuration),
      observations: textOrNull(r.observations),
      medications: parseMedications(r.medications),
    })),
  };
  res.json(body);
});

doctorRecordsRouter.use(onBadPathEncoding);
