// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { Router } from 'express';
import type { DoctorAgendaItem, ReceptionFollowUpItem } from '../../shared/contract.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import { VIEW_DOCTOR_AGENDA, VIEW_RECEPTION_FOLLOW_UP } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { requireHospitalNetwork, requireStaffRole } from '../network.js';
import { parseDateText, parseIdText } from './catalog.js';

export const staffRouter = Router();

// Network check first, then the role hook, before any handler reads data xd
staffRouter.use(requireHospitalNetwork);
staffRouter.use(requireStaffRole('doctor', 'receptionist'));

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

staffRouter.get('/doctor-agenda', async (req, res) => {
  const doctorId = parseIdText(req.query.doctorId); // canonical positive int32 or VALIDATION_ERROR xd
  const date = parseDateText(req.query.date); // real calendar date or VALIDATION_ERROR xd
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

staffRouter.get('/reception-follow-up', async (_req, res) => {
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
