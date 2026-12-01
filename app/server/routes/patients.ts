// Owner: team api. Other teams change this file only through a reviewed PR. xd
import { Router } from 'express';
import type { PatientAppointment } from '../../shared/contract.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import { VIEW_PATIENT_APPOINTMENTS } from '../dbNames.js';
import * as mocks from '../mocks.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

export const patientsRouter = Router();

type Row = Omit<PatientAppointment, 'startAt' | 'endAt' | 'paymentDeadline'> & {
  startAt: Date;
  endAt: Date;
  paymentDeadline: Date | null;
};

// GET /api/patients/1/appointments: the patient's appointments, newest first xd
patientsRouter.get('/patients/:id/appointments', async (req, res) => {
  const id = parseIdText(req.params.id);
  if (config.useMocks) return res.json(mocks.listPatientAppointments(id));
  // The view filters by id_paciente; the columns are listed so that id_paciente never reaches the JSON. xd
  const result = await (await getPool())
    .request()
    .input('id_paciente', sql.Int, id)
    .query<Row>(
      `SELECT folio, specialty, doctor, startAt, endAt, room, status, paymentReference, paymentDeadline, price FROM ${VIEW_PATIENT_APPOINTMENTS} WHERE id_paciente = @id_paciente ORDER BY startAt DESC`,
    );
  const body: PatientAppointment[] = result.recordset.map((r) => ({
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
  }));
  res.json(body);
});

patientsRouter.use(onBadPathEncoding);
