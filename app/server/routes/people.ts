// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Registration of doctors by reception and the staff list (016_registro_personas.sql; D-116, D-27, D-35). Mounted under /api/staff, behind the hospital
// network; each route then runs session and role (D-41). The initial password is generated here (D-136), hashed with
// Argon2id (D-88), sent to the database only as a hash and returned once to whoever creates the account; it is never logged or stored in clear. xd
import { Router } from 'express';
import type { RegisterDoctorRequest, RegisterStaffResponse, StaffListItem } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, query, sql } from '../db.js';
import { PROC_REGISTER_STAFF, VIEW_RECEPTION_STAFF } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../identityMock.js';
import * as mocks from '../mocks.js';
import * as servicesMock from '../servicesMock.js';
import { clientAddress } from '../network.js';
import { generateTemporaryPassword, hashPassword } from '../password.js';
import { onBadPathEncoding, parseDateText } from './catalog.js';

export const peopleRouter = Router();

const CURP = /^[A-Z]{4}\d{6}[HMX][A-Z]{5}[A-Z0-9]\d$/;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE = /^[0-9 +-]{1,20}$/;

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}

function text(value: unknown, max: number, required = true): string | null {
  if (value === undefined || value === null) {
    if (required) throw new AppError('VALIDATION_ERROR');
    return null;
  }
  if (typeof value !== 'string') throw new AppError('VALIDATION_ERROR');
  const v = value.trim();
  if (v.length === 0) {
    if (required) throw new AppError('VALIDATION_ERROR');
    return null;
  }
  if (v.length > max) throw new AppError('VALIDATION_ERROR');
  return v;
}

// Initial password of a new account: the same generator as a temporary password (D-136); shown once to whoever creates the account xd
export function generateInitialPassword(): string {
  return generateTemporaryPassword();
}

// Validates the body of a doctor registration against the same limits as the procedure (a bad value is a 400 in mock and database modes alike) xd
export function parseDoctorBody(raw: unknown): RegisterDoctorRequest & { lastNameMaternal: string | null; contactEmail: string | null; phone: string | null; attendsMinors: boolean } {
  const b = bodyOf(raw);
  const curp = text(b.curp, 18)!.toUpperCase();
  if (!CURP.test(curp)) throw new AppError('VALIDATION_ERROR');
  const hireDate = parseDateText(b.hireDate);
  if (hireDate > new Date().toISOString().slice(0, 10)) throw new AppError('VALIDATION_ERROR');
  const specialtyId = b.specialtyId;
  if (typeof specialtyId !== 'number' || !Number.isInteger(specialtyId) || specialtyId < 1 || specialtyId > 32767) throw new AppError('VALIDATION_ERROR');
  if (b.attendsMinors !== undefined && typeof b.attendsMinors !== 'boolean') throw new AppError('VALIDATION_ERROR');
  const contactEmail = text(b.contactEmail, 254, false);
  if (contactEmail !== null && !EMAIL.test(contactEmail)) throw new AppError('VALIDATION_ERROR');
  const phone = text(b.phone, 20, false);
  if (phone !== null && !PHONE.test(phone)) throw new AppError('VALIDATION_ERROR');
  return {
    firstName: text(b.firstName, 60)!,
    lastNamePaternal: text(b.lastNamePaternal, 60)!,
    lastNameMaternal: text(b.lastNameMaternal, 60, false),
    curp,
    employeeNumber: text(b.employeeNumber, 20)!,
    hireDate,
    specialtyId,
    professionalLicense: text(b.professionalLicense, 20)!,
    attendsMinors: b.attendsMinors === true,
    contactEmail,
    phone,
  };
}

// POST /api/staff/reception/doctors: reception registers a doctor with the specialty, license and the account with its institutional identifier (D-27, D-35) xd
peopleRouter.post('/reception/doctors', requireStaffRole('receptionist'), async (req, res) => {
  const d = parseDoctorBody(req.body);
  const initialPassword = generateInitialPassword();
  const passwordHash = await hashPassword(initialPassword);
  let row: { employeeId: number; accountId: number; role: 'doctor'; identifier: string; fullName: string };
  if (config.useMocks) {
    const spec = mocks.listSpecialties().find((s) => s.id === d.specialtyId);
    if (!spec) throw new AppError('DOCTOR_OR_SPECIALTY_INACTIVE');
    row = await mock.registerDoctor(req.sessionTokenHash!, { ...d, specialtyCode: spec.code, specialtyName: spec.name }, passwordHash);
  } else {
    const [rows] = await execProc<Record<string, unknown>>(PROC_REGISTER_STAFF, {
      hash_token: { type: sql.VarBinary(32), value: req.sessionTokenHash },
      codigo_rol: { type: sql.VarChar(20), value: 'doctor' },
      nombre: { type: sql.NVarChar(4000), value: d.firstName },
      apellido_paterno: { type: sql.NVarChar(4000), value: d.lastNamePaternal },
      apellido_materno: { type: sql.NVarChar(4000), value: d.lastNameMaternal },
      curp: { type: sql.VarChar(100), value: d.curp },
      numero_empleado: { type: sql.VarChar(100), value: d.employeeNumber },
      fecha_contratacion: { type: sql.Date, value: new Date(`${d.hireDate}T00:00:00Z`) },
      correo_contacto: { type: sql.NVarChar(4000), value: d.contactEmail },
      telefono: { type: sql.VarChar(100), value: d.phone },
      id_especialidad: { type: sql.SmallInt, value: d.specialtyId },
      cedula_profesional: { type: sql.VarChar(100), value: d.professionalLicense },
      atiende_menores: { type: sql.Bit, value: d.attendsMinors },
      hash_contrasena: { type: sql.VarChar(8000), value: passwordHash },
      ip_cliente: { type: sql.VarChar(45), value: clientAddress(req) ?? null },
    });
    const r = rows?.[0];
    if (!r) throw new AppError('INTERNAL_ERROR');
    row = { employeeId: Number(r.employeeId), accountId: Number(r.accountId), role: 'doctor', identifier: String(r.identifier), fullName: String(r.fullName) };
  }
  const body: RegisterStaffResponse = { ...row, initialPassword };
  res.setHeader('Cache-Control', 'no-store'); // the initial password is shown once xd
  res.status(201).json(body);
});

// GET /api/staff/reception/staff?kind=doctor: the staff list for reception, without clinical, sales or payment data and without hashes (RN-14) xd
peopleRouter.get('/reception/staff', requireStaffRole('receptionist'), async (req, res) => {
  const kind = req.query.kind;
  if (kind !== undefined && !['doctor', 'receptionist', 'cashier', 'technician'].includes(String(kind))) throw new AppError('VALIDATION_ERROR');
  if (config.useMocks) {
    // Technicians have no account in the mock identity service: block 5 adds them from the services mock, inactive ones included (vw_personal_recepcion lists them) xd
    const technicians: StaffListItem[] = servicesMock.listAllTechnicians().map((t) => ({
      employeeId: t.technicianId, kind: 'technician', fullName: t.name, employeeNumber: `TEC-${String(t.technicianId).padStart(5, '0')}`, identifier: null, active: t.active, specialtyId: t.specialtyId,
      specialty: t.specialtyId === null ? null : t.laboratory.replace('Laboratorio de ', ''), professionalLicense: null, attendsMinors: null, laboratory: t.laboratory,
    }));
    const staff = [...(await mock.listStaff()), ...technicians];
    return res.json(staff.filter((s) => kind === undefined || s.kind === kind) as StaffListItem[]);
  }
  const rows = await query<Record<string, unknown>>(
    `SELECT employeeId, kind, fullName, employeeNumber, identifier, active, specialtyId, specialty, professionalLicense, attendsMinors, laboratory FROM ${VIEW_RECEPTION_STAFF} ORDER BY employeeId`,
  );
  const list: StaffListItem[] = rows
    .filter((r) => kind === undefined || r.kind === kind)
    .map((r) => ({
      employeeId: Number(r.employeeId),
      kind: r.kind as StaffListItem['kind'],
      fullName: String(r.fullName),
      employeeNumber: String(r.employeeNumber),
      identifier: r.identifier === null ? null : String(r.identifier),
      active: Boolean(r.active),
      specialtyId: r.specialtyId === null ? null : Number(r.specialtyId),
      specialty: r.specialty === null ? null : String(r.specialty),
      professionalLicense: r.professionalLicense === null ? null : String(r.professionalLicense),
      attendsMinors: r.attendsMinors === null ? null : Boolean(r.attendsMinors),
      laboratory: r.laboratory === null ? null : String(r.laboratory),
    }));
  res.json(list);
});

peopleRouter.use(onBadPathEncoding);
