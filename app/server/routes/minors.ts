// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// «Mis menores» of the patient portal (UI-P12; D-34, D-67, D-133; 034_menores_tutor.sql): the guardian lists linked minors, adds one by CURP or relinks one
// they unlinked before, and unlinks one. Only the patient role reaches these routes and the account comes from the session; reception and every other role
// never unlink (D-133). The database checks every rule again; the next request's session already lists the new set of patients. xd
import { Router } from 'express';
import type { LinkMinorRequest, LinkMinorResponse, MinorItem, PatientGender } from '../../shared/contract.js';
import { requirePatient } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PROC_LINK_MINOR, PROC_LIST_MINORS, PROC_UNLINK_MINOR } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../minorsMock.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

export const minorsRouter = Router();

const GENDERS: PatientGender[] = ['female', 'male', 'other', 'undisclosed'];
const CURP = /^[A-Z]{4}\d{6}[HMX][A-Z]{5}[A-Z0-9]\d$/;
const DATE = /^\d{4}-\d{2}-\d{2}$/;

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('MINOR_INVALID');
  return value as Record<string, unknown>;
}
function text(value: unknown, max: number, optional = false): string | null {
  if (optional && (value === undefined || value === null || value === '')) return null;
  if (typeof value !== 'string') throw new AppError('MINOR_INVALID');
  const v = value.trim().replace(/\s+/g, ' ');
  if (v.length === 0) {
    if (optional) return null;
    throw new AppError('MINOR_INVALID');
  }
  if (v.length > max) throw new AppError('MINOR_INVALID');
  return v;
}
// A real calendar date in yyyy-mm-dd xd
function date(value: unknown): string {
  if (typeof value !== 'string' || !DATE.test(value)) throw new AppError('MINOR_INVALID');
  const d = new Date(`${value}T00:00:00Z`);
  if (Number.isNaN(d.getTime()) || d.toISOString().slice(0, 10) !== value) throw new AppError('MINOR_INVALID');
  return value;
}
const stamp = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));

// GET /api/me/minors xd
minorsRouter.get('/me/minors', requirePatient, async (req, res) => {
  const accountId = req.actor!.accountId;
  if (config.useMocks) return void res.json(mock.listMinors(accountId));
  const [rows = []] = await execProc<Record<string, unknown>>(PROC_LIST_MINORS, { id_cuenta_actor: { type: sql.Int, value: accountId } });
  const list: MinorItem[] = rows.map((r) => ({
    patientId: Number(r.patientId), names: String(r.names), lastName1: String(r.lastName1), lastName2: r.lastName2 == null ? null : String(r.lastName2),
    birthDate: String(r.birthDate), gender: (r.gender ?? null) as PatientGender | null, curp: String(r.curp), relationship: String(r.relationship),
    linkedAt: stamp(r.linkedAt), age: Number(r.age), canBook: Boolean(r.canBook),
  }));
  res.json(list);
});

// The body of POST /api/me/minors and of reception's registration of a minor (block 5): the same fields and the same validation, 51250 (MINOR_INVALID) for any bad value xd
export function parseLinkMinorBody(raw: unknown): Required<Omit<LinkMinorRequest, 'lastName2'>> & { lastName2: string | null } {
  const b = bodyOf(raw) as Partial<Record<keyof LinkMinorRequest, unknown>>;
  const curp = typeof b.curp === 'string' ? b.curp.trim().toUpperCase() : '';
  if (!CURP.test(curp)) throw new AppError('MINOR_INVALID');
  if (typeof b.gender !== 'string' || !GENDERS.includes(b.gender as PatientGender)) throw new AppError('MINOR_INVALID');
  return {
    curp, names: text(b.names, 60)!, lastName1: text(b.lastName1, 60)!, lastName2: text(b.lastName2, 60, true), birthDate: date(b.birthDate),
    gender: b.gender as PatientGender, relationship: text(b.relationship, 40)!,
  };
}

// POST /api/me/minors: add a minor, or relink one this account unlinked before (D-67) xd
minorsRouter.post('/me/minors', requirePatient, async (req, res) => {
  const input = parseLinkMinorBody(req.body);
  const accountId = req.actor!.accountId;
  if (config.useMocks) return void res.status(201).json(await mock.linkMinor(accountId, input));
  const [rows = []] = await execProc<Record<string, unknown>>(PROC_LINK_MINOR, {
    id_cuenta_actor: { type: sql.Int, value: accountId },
    curp: { type: sql.VarChar(30), value: input.curp },
    nombre: { type: sql.NVarChar(4000), value: input.names },
    apellido_paterno: { type: sql.NVarChar(4000), value: input.lastName1 },
    apellido_materno: { type: sql.NVarChar(4000), value: input.lastName2 },
    fecha_nacimiento: { type: sql.Date, value: new Date(`${input.birthDate}T00:00:00Z`) }, // UTC midnight: the server's time zone cannot shift the day xd
    genero: { type: sql.VarChar(20), value: input.gender },
    parentesco: { type: sql.NVarChar(4000), value: input.relationship },
  });
  const r = rows[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const out: LinkMinorResponse = {
    patientId: Number(r.patientId), created: Boolean(r.created), names: String(r.names), lastName1: String(r.lastName1),
    lastName2: r.lastName2 == null ? null : String(r.lastName2), birthDate: String(r.birthDate), relationship: String(r.relationship),
  };
  res.status(201).json(out);
});

// DELETE /api/me/minors/:id: only the active guardian unlinks (D-133); the record and its history stay xd
minorsRouter.delete('/me/minors/:id', requirePatient, async (req, res) => {
  const patientId = parseIdText(req.params.id);
  const accountId = req.actor!.accountId;
  if (config.useMocks) return void res.json(await mock.unlinkMinor(accountId, patientId));
  const [rows = []] = await execProc<Record<string, unknown>>(PROC_UNLINK_MINOR, {
    id_cuenta_actor: { type: sql.Int, value: accountId },
    id_paciente: { type: sql.Int, value: patientId },
  });
  const r = rows[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  res.json({ patientId: Number(r.patientId), unlinkedAt: stamp(r.unlinkedAt) });
});

minorsRouter.use(onBadPathEncoding);
