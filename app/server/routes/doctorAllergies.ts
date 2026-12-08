// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The allergy the doctor records during the consultation in progress (041_reembolso_caso_pago_publico_alergias.sql; MED-04, D-46, D-61): written at once
// in the patient's record with origin clinician, never corrected afterwards (D-120). Mounted under /api/staff behind the hospital-network check, on site
// only like every doctor function (D-122). The doctor is the session's identifier, never a value of the request (D-87) xd
import { Router } from 'express';
import type { RecordedAllergy } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_RECORD_CONSULTATION_ALLERGY } from '../dbNames.js';
import { AppError } from '../errors.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding } from './catalog.js';

export const doctorAllergiesRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;

function parseDescription(body: unknown): string {
  const raw = typeof body === 'object' && body !== null && !Array.isArray(body) ? (body as Record<string, unknown>).description : undefined;
  const text = typeof raw === 'string' ? raw.trim() : '';
  if (text.length < 2 || text.length > 200) throw new AppError('VALIDATION_ERROR');
  return text;
}

// POST /api/staff/doctor/consultations/CIT-2026-000112/allergies, body { description } xd
doctorAllergiesRouter.post('/doctor/consultations/:folio/allergies', requireStaffRole('doctor'), async (req, res) => {
  const folio = String(req.params.folio);
  if (!FOLIO.test(folio)) throw new AppError('VALIDATION_ERROR');
  const description = parseDescription(req.body);
  const identifier = req.actor?.identifier;
  if (!identifier) throw new AppError('SESSION_INVALID');
  if (config.useMocks) throw new AppError('CONSULTATION_NOT_IN_PROGRESS'); // the mock data have no consultation in progress xd
  const [rows] = await execProc<Record<string, unknown>>(PROC_RECORD_CONSULTATION_ALLERGY, {
    identificador_doctor: { type: sql.VarChar(20), value: identifier },
    folio_cita: { type: sql.VarChar(20), value: folio },
    descripcion: { type: sql.NVarChar(200), value: description },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: RecordedAllergy = {
    allergyId: Number(r.allergyId), description: String(r.description),
    recordedAt: r.recordedAt instanceof Date ? toOffsetIso(r.recordedAt) : String(r.recordedAt),
  };
  res.status(201).json(body);
});

doctorAllergiesRouter.use(onBadPathEncoding);
