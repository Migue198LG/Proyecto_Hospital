// Owner: team api. Other teams change this file only through a reviewed PR. xd
import { Router } from 'express';
import type { PatientAppointment } from '../../shared/contract.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import { VIEW_PATIENT_APPOINTMENTS } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { toOffsetIso } from '../time.js';

export const patientsRouter = Router();

type Row = Omit<PatientAppointment, 'startAt' | 'endAt' | 'paymentDeadline'> & {
  startAt: Date;
  endAt: Date;
  paymentDeadline: Date | null;
};

patientsRouter.get('/patients/:id/appointments', async (req, res) => {
  const id = Number(req.params.id);
  if (!/^\d+$/.test(req.params.id) || !Number.isInteger(id) || id <= 0) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) return res.json(mocks.listPatientAppointments(id));
  // TODO: final column names (here id_paciente) come from the SQL scripts. xd
  const result = await (await getPool())
    .request()
    .input('patient_id', sql.Int, id)
    .query<Row>(`SELECT * FROM ${VIEW_PATIENT_APPOINTMENTS} WHERE id_paciente = @patient_id ORDER BY startAt DESC`);
  const body: PatientAppointment[] = result.recordset.map((r) => ({
    ...r,
    startAt: toOffsetIso(r.startAt),
    endAt: toOffsetIso(r.endAt),
    paymentDeadline: r.paymentDeadline ? toOffsetIso(r.paymentDeadline) : null,
  }));
  res.json(body);
});
