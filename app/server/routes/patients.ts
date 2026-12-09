// Owner: team api. Other teams change this file only through a reviewed PR. xd
import { Router } from 'express';
import type { PatientAppointment } from '../../shared/contract.js';
import { config } from '../config.js';
import { requirePatient, resolvePatientSubject } from '../auth.js';
import { execProc, sql } from '../db.js';
import { PROC_LIST_PATIENT_APPOINTMENTS } from '../dbNames.js';
import * as mocks from '../mocks.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

export const patientsRouter = Router();

type Row = Omit<PatientAppointment, 'startAt' | 'endAt' | 'paymentDeadline' | 'paidAt' | 'cancelledAt'> & {
  startAt: Date;
  endAt: Date;
  paymentDeadline: Date | null;
  paidAt: Date | null;
  cancelledAt: Date | null;
};

// GET /api/patients/1/appointments: the patient's appointments, newest first xd
// The id must be a patient of the session (the own record or a linked minor); the database checks it again with the guardian rule (51082) xd
patientsRouter.get('/patients/:id/appointments', requirePatient, async (req, res) => {
  const id = resolvePatientSubject(req, parseIdText(req.params.id));
  if (config.useMocks) return res.json(mocks.listPatientAppointments(id));
  const [rows] = await execProc<Row>(PROC_LIST_PATIENT_APPOINTMENTS, {
    id_cuenta_actor: { type: sql.Int, value: req.actor!.accountId },
    id_paciente: { type: sql.Int, value: id },
  });
  const body: PatientAppointment[] = (rows ?? []).map((r) => ({
    folio: r.folio,
    specialty: r.specialty,
    doctor: r.doctor,
    room: r.room,
    status: r.status,
    paymentReference: r.paymentReference,
    price: r.price,
    startAt: toOffsetIso(r.startAt),
    endAt: toOffsetIso(r.endAt),
    paymentDeadline: r.paymentDeadline ? toOffsetIso(r.paymentDeadline) : null,
    paidAt: r.paidAt ? toOffsetIso(r.paidAt) : null,
    doctorId: Number(r.doctorId),
    specialtyId: Number(r.specialtyId),
    cancelledAt: r.cancelledAt ? toOffsetIso(r.cancelledAt) : null,
    cancellationReason: r.cancellationReason ?? null,
  }));
  res.json(body);
});

patientsRouter.use(onBadPathEncoding);
