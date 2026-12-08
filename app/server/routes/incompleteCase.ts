// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The patient's refund choice in an incomplete-consultation case (041_reembolso_caso_pago_publico_alergias.sql; D-79, D-80, D-81): the patient, or the
// active guardian of a minor, chooses «Solicitar reembolso» and the database closes the case and creates the 100 % refund, processing, with no
// administrator validation. The other choice, the free follow-up, is the free booking of freeAppointments.ts. No network check, like booking (D-41) xd
import { Router } from 'express';
import type { IncompleteCaseRefundResponse } from '../../shared/contract.js';
import { requirePatient, resolvePatientSubject } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PARAMS, PROC_CHOOSE_CASE_REFUND } from '../dbNames.js';
import { AppError } from '../errors.js';
import { toOffsetIso } from '../time.js';
import { isId, onBadPathEncoding } from './catalog.js';

export const incompleteCaseRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;

// The body may carry a patientId only as a selector among the patients of the session; without it the session's own patient is used xd
function parsePatientBody(body: unknown): number | undefined {
  if (body === undefined || body === null) return undefined;
  if (typeof body !== 'object' || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const { patientId } = body as Record<string, unknown>;
  if (patientId === undefined) return undefined;
  if (!isId(patientId)) throw new AppError('VALIDATION_ERROR');
  return patientId;
}

// POST /api/appointments/CIT-2026-000060/incomplete-case/refund, body { patientId? } xd
incompleteCaseRouter.post('/appointments/:folio/incomplete-case/refund', requirePatient, async (req, res) => {
  const folio = String(req.params.folio);
  if (!FOLIO.test(folio)) throw new AppError('VALIDATION_ERROR');
  const patientId = resolvePatientSubject(req, parsePatientBody(req.body));
  if (config.useMocks) throw new AppError('CASE_NOT_AWAITING_CHOICE'); // the mock data have no incomplete-consultation case xd
  const [rows] = await execProc<Record<string, unknown>>(PROC_CHOOSE_CASE_REFUND, {
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId }, // the session's account, checked against the patient in SQL xd
    [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: IncompleteCaseRefundResponse = {
    folio: String(r.folio),
    refundAmount: Number(r.refundAmount),
    refundState: r.refundState as IncompleteCaseRefundResponse['refundState'],
    chosenAt: r.chosenAt instanceof Date ? toOffsetIso(r.chosenAt) : String(r.chosenAt),
  };
  res.json(body);
});

incompleteCaseRouter.use(onBadPathEncoding);
