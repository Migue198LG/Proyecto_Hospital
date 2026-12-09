// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// A10 (block 6): the administrator's catalog routes of SPEC-017: specialties and their consultation price (D-62), rooms, pharmacy (UI-A04), services (UI-A05/A07) and, with
// D-119 point 4, entries and adjustments of the inventory. Rooms and the editing of medications are built "ahead of the owner's call" (P-02 is still open in who maintains
// the other prices and the inventory): the front decides whether to show them. Mounted under /api/staff behind the hospital network check of app.ts (RNF-03, D-41); each
// route runs session and role administrator before reading the body or the database. The actor of every procedure is the session's identifier (D-87), never a value of
// the request. The catalog procedures must run outside an open transaction (SPEC-017), so they are called with request().execute. A write answers with the full row,
// read again from its view, in both modes. Mock mode answers with the same codes and shapes. xd
import { Router } from 'express';
import type { Request } from 'express';
import type {
  AdminMedication, AdminMedicationCreate, AdminMedicationPatch, AdminRoom, AdminRoomCreate, AdminRoomOccupancyItem, AdminRoomPatch, AdminService, AdminServiceCreate, AdminServicePatch,
  AdminSpecialty, AdminSpecialtyCreate, AdminSpecialtyPatch, AdminStockChange, AdminStockMovement, AdminStockResult, Fraction, LogPage,
} from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import {
  PROC_ADMIN_CREATE_MEDICATION, PROC_ADMIN_CREATE_ROOM, PROC_ADMIN_CREATE_SERVICE, PROC_ADMIN_CREATE_SPECIALTY, PROC_ADMIN_EDIT_MEDICATION, PROC_ADMIN_EDIT_ROOM, PROC_ADMIN_EDIT_SERVICE,
  PROC_ADMIN_EDIT_SPECIALTY, PROC_ADMIN_SET_MEDICATION_STATE, PROC_ADMIN_SET_ROOM_STATE, PROC_ADMIN_SET_SPECIALTY_STATE, PROC_ADMIN_STOCK_ADJUSTMENT, PROC_ADMIN_STOCK_ENTRY,
  VIEW_ADMIN_MEDICATIONS, VIEW_ADMIN_ROOM_OCCUPANCY, VIEW_ADMIN_ROOMS, VIEW_ADMIN_SERVICES, VIEW_ADMIN_SPECIALTIES, VIEW_ADMIN_STOCK_MOVEMENTS,
} from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../adminMock.js';
import { withMovementLabels, withServiceLabels } from '../adminLabels.js';
import { toOffsetIso } from '../time.js';
import { MAX_SQL_INT, MAX_SQL_SMALLINT, onBadPathEncoding, parseIdText } from './catalog.js';
import { pageParams, queryText } from './adminReview.js';

export const adminCatalogsRouter = Router();

function adminIdentifier(req: Request): string {
  const id = req.actor?.identifier;
  if (!id) throw new AppError('SESSION_INVALID');
  return id;
}

type Row = Record<string, unknown>;
const textOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));
const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const day = (v: unknown) => (v === null || v === undefined ? null : v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10));

// ---- Body validation: strict keys (an unknown key is VALIDATION_ERROR), the business rules are applied again by the database xd

function bodyOf(value: unknown, allowed: readonly string[]): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  if (Object.keys(value).some((k) => !allowed.includes(k))) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}
const has = (b: Record<string, unknown>, k: string) => b[k] !== undefined;
function text(value: unknown, max = 4000): string {
  if (typeof value !== 'string' || value.length > max) throw new AppError('VALIDATION_ERROR');
  return value;
}
// Money: a finite number inside decimal(12,2) with at most two decimals. Zero or negative passes: the database answers CATALOG_VALIDATION (51041) xd
function money(value: unknown): number {
  if (typeof value !== 'number' || !Number.isFinite(value) || Math.abs(value) >= 1e10 || Math.abs(value * 100 - Math.round(value * 100)) > 1e-6) throw new AppError('VALIDATION_ERROR');
  return value;
}
function flag(value: unknown): boolean {
  if (typeof value !== 'boolean') throw new AppError('VALIDATION_ERROR');
  return value;
}
function whole(value: unknown, min: number, max: number): number {
  if (typeof value !== 'number' || !Number.isInteger(value) || value < min || value > max) throw new AppError('VALIDATION_ERROR');
  return value;
}
function fractionOf(value: unknown): Fraction {
  if (value !== 'IV' && value !== 'V' && value !== 'VI') throw new AppError('VALIDATION_ERROR');
  return value;
}
function scopeOf(value: unknown): 'general' | 'specialty' {
  if (value !== 'general' && value !== 'specialty') throw new AppError('VALIDATION_ERROR');
  return value;
}
function idList(value: unknown): number[] {
  if (!Array.isArray(value) || value.length > 50) throw new AppError('VALIDATION_ERROR');
  const ids = value.map((v) => whole(v, 1, MAX_SQL_SMALLINT));
  if (new Set(ids).size !== ids.length) throw new AppError('VALIDATION_ERROR');
  return ids;
}
const atLeastOne = (b: Record<string, unknown>) => {
  if (Object.keys(b).length === 0) throw new AppError('VALIDATION_ERROR');
};
function statusBody(raw: unknown): boolean {
  const b = bodyOf(raw, ['active']);
  return flag(b.active);
}

// ---- Reading rows back xd

async function execOne(proc: string, inputs: Record<string, [sql.ISqlTypeFactoryWithNoParams | sql.ISqlType, unknown]>, idColumn: string): Promise<number> {
  const request = (await getPool()).request();
  for (const [k, [t, v]] of Object.entries(inputs)) request.input(k, t, v);
  const result = await request.execute(proc);
  const first = (result.recordset as unknown as Row[] | undefined)?.[0];
  const id = Number(first?.[idColumn]);
  if (!first || !Number.isInteger(id)) throw new AppError('INTERNAL_ERROR');
  return id;
}
async function readView(view: string, idColumn: string, id: number, columns: string): Promise<Row> {
  const result = await (await getPool()).request().input('id', sql.Int, id).query(`SELECT ${columns} FROM ${view} WHERE ${idColumn} = @id`);
  const row = (result.recordset as unknown as Row[])[0];
  if (!row) throw new AppError('INTERNAL_ERROR');
  return row;
}

const SPECIALTY_COLUMNS = 'specialtyId, name, code, price, active, activeDoctors';
const ROOM_COLUMNS = 'roomId, code, name, floor, active, activeBlocks';
const MEDICATION_COLUMNS = 'medicationId, name, presentation, saleUnit, unitPrice, stock, fraction, prescriptionRequired, antibiotic, active';
const SERVICE_COLUMNS = 'serviceId, name, description, price, scope, specialtyIds, specialties, onlineBookable, prescriptionRequired, active';

const toSpecialty = (r: Row): AdminSpecialty => ({ specialtyId: Number(r.specialtyId), name: String(r.name), code: String(r.code), price: Number(r.price), active: Boolean(r.active), activeDoctors: Number(r.activeDoctors) });
const toRoom = (r: Row): AdminRoom => ({ roomId: Number(r.roomId), code: String(r.code), name: String(r.name), floor: r.floor === null || r.floor === undefined ? null : Number(r.floor), active: Boolean(r.active), activeBlocks: Number(r.activeBlocks) });
const toMedication = (r: Row): AdminMedication => ({
  medicationId: Number(r.medicationId), name: String(r.name), presentation: String(r.presentation), saleUnit: String(r.saleUnit), unitPrice: Number(r.unitPrice), stock: Number(r.stock),
  fraction: String(r.fraction) as Fraction, prescriptionRequired: Boolean(r.prescriptionRequired), antibiotic: Boolean(r.antibiotic), active: Boolean(r.active),
});
const toService = (r: Row): AdminService => {
  let ids: number[] = [];
  try {
    const parsed: unknown = JSON.parse(String(r.specialtyIds ?? '[]'));
    if (Array.isArray(parsed)) ids = parsed.map(Number);
  } catch {
    throw new AppError('INTERNAL_ERROR');
  }
  return withServiceLabels({
    serviceId: Number(r.serviceId), name: String(r.name), description: textOrNull(r.description), price: Number(r.price), scope: String(r.scope) as 'general' | 'specialty', specialtyIds: ids,
    specialties: textOrNull(r.specialties), onlineBookable: Boolean(r.onlineBookable), prescriptionRequired: Boolean(r.prescriptionRequired), active: Boolean(r.active),
  });
};

// ---- Specialties xd

adminCatalogsRouter.get('/admin/specialties', requireStaffRole('administrator'), async (req, res) => {
  adminIdentifier(req);
  if (config.useMocks) return res.json(mock.listSpecialties());
  const result = await (await getPool()).request().query(`SELECT ${SPECIALTY_COLUMNS} FROM ${VIEW_ADMIN_SPECIALTIES} ORDER BY name`);
  res.json((result.recordset as unknown as Row[]).map(toSpecialty));
});

adminCatalogsRouter.post('/admin/specialties', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const b = bodyOf(req.body, ['name', 'code', 'price']);
  const input: AdminSpecialtyCreate = { name: text(b.name), code: text(b.code, 20), price: money(b.price) };
  if (config.useMocks) return res.status(201).json(mock.createSpecialty(input));
  const id = await execOne(PROC_ADMIN_CREATE_SPECIALTY, {
    identificador_administrador: [sql.VarChar(20), identifier], nombre: [sql.NVarChar(sql.MAX), input.name], codigo: [sql.VarChar(20), input.code], precio: [sql.Decimal(12, 2), input.price],
  }, 'specialtyId');
  res.status(201).json(toSpecialty(await readView(VIEW_ADMIN_SPECIALTIES, 'specialtyId', id, SPECIALTY_COLUMNS)));
});

adminCatalogsRouter.patch('/admin/specialties/:id', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const id = parseIdText(req.params.id, MAX_SQL_SMALLINT);
  const b = bodyOf(req.body, ['name', 'price', 'code']);
  // The code never changes after creation: the database answers 51043 to a changed code, and so does the route, without sending the code to the procedure xd
  if (has(b, 'code')) throw new AppError('CATALOG_DUPLICATE');
  atLeastOne(b);
  const patch: AdminSpecialtyPatch = {};
  if (has(b, 'name')) patch.name = text(b.name);
  if (has(b, 'price')) patch.price = money(b.price);
  if (config.useMocks) return res.json(mock.editSpecialty(id, { name: patch.name ?? null, price: patch.price ?? null }));
  await execOne(PROC_ADMIN_EDIT_SPECIALTY, {
    identificador_administrador: [sql.VarChar(20), identifier], id_especialidad: [sql.SmallInt, id], nombre: [sql.NVarChar(sql.MAX), patch.name ?? null], precio: [sql.Decimal(12, 2), patch.price ?? null],
  }, 'specialtyId');
  res.json(toSpecialty(await readView(VIEW_ADMIN_SPECIALTIES, 'specialtyId', id, SPECIALTY_COLUMNS)));
});

adminCatalogsRouter.post('/admin/specialties/:id/status', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const id = parseIdText(req.params.id, MAX_SQL_SMALLINT);
  const active = statusBody(req.body);
  if (config.useMocks) return res.json(mock.setSpecialtyActive(id, active));
  await execOne(PROC_ADMIN_SET_SPECIALTY_STATE, { identificador_administrador: [sql.VarChar(20), identifier], id_especialidad: [sql.SmallInt, id], activo: [sql.Bit, active] }, 'specialtyId');
  res.json(toSpecialty(await readView(VIEW_ADMIN_SPECIALTIES, 'specialtyId', id, SPECIALTY_COLUMNS)));
});

// ---- Rooms (D-73; built ahead of the owner's call on P-02) xd

adminCatalogsRouter.get('/admin/rooms', requireStaffRole('administrator'), async (req, res) => {
  adminIdentifier(req);
  if (config.useMocks) return res.json(mock.listRooms().sort((a, b) => a.code.localeCompare(b.code)));
  const result = await (await getPool()).request().query(`SELECT ${ROOM_COLUMNS} FROM ${VIEW_ADMIN_ROOMS} ORDER BY code`);
  res.json((result.recordset as unknown as Row[]).map(toRoom));
});

// GET /admin/rooms/occupancy?roomId= : one row per schedule block, optionally of one room xd
adminCatalogsRouter.get('/admin/rooms/occupancy', requireStaffRole('administrator'), async (req, res) => {
  adminIdentifier(req);
  const raw = queryText(req.query.roomId);
  let roomId: number | null = null;
  if (raw !== undefined) {
    if (!/^[1-9]\d{0,4}$/.test(raw) || Number(raw) > MAX_SQL_SMALLINT) throw new AppError('READ_FILTER_INVALID');
    roomId = Number(raw);
  }
  if (config.useMocks) return res.json(mock.listRoomOccupancy(roomId));
  const request = (await getPool()).request();
  if (roomId !== null) request.input('r', sql.SmallInt, roomId);
  const result = await request.query(
    `SELECT roomId, roomCode, shift, weekday, blockId, doctorId, doctor, validFrom, validTo FROM ${VIEW_ADMIN_ROOM_OCCUPANCY}${roomId === null ? '' : ' WHERE roomId = @r'} ORDER BY roomCode, weekday, shift`,
  );
  const body: AdminRoomOccupancyItem[] = (result.recordset as unknown as Row[]).map((r) => ({
    roomId: Number(r.roomId), roomCode: String(r.roomCode), shift: String(r.shift), weekday: Number(r.weekday), blockId: Number(r.blockId), doctorId: Number(r.doctorId),
    doctor: String(r.doctor), validFrom: day(r.validFrom)!, validTo: day(r.validTo),
  }));
  res.json(body);
});

adminCatalogsRouter.post('/admin/rooms', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const b = bodyOf(req.body, ['code', 'name', 'floor']);
  const input: AdminRoomCreate = { code: text(b.code, 50), name: text(b.name) };
  if (has(b, 'floor')) input.floor = whole(b.floor, -32768, 32767);
  if (config.useMocks) return res.status(201).json(mock.createRoom({ code: input.code, name: input.name, floor: input.floor ?? null }));
  const id = await execOne(PROC_ADMIN_CREATE_ROOM, {
    identificador_administrador: [sql.VarChar(20), identifier], codigo: [sql.VarChar(50), input.code], nombre: [sql.NVarChar(sql.MAX), input.name], piso: [sql.SmallInt, input.floor ?? null],
  }, 'roomId');
  res.status(201).json(toRoom(await readView(VIEW_ADMIN_ROOMS, 'roomId', id, ROOM_COLUMNS)));
});

adminCatalogsRouter.patch('/admin/rooms/:id', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const id = parseIdText(req.params.id, MAX_SQL_SMALLINT);
  const b = bodyOf(req.body, ['code', 'name', 'floor']);
  atLeastOne(b);
  const patch: AdminRoomPatch = {};
  if (has(b, 'code')) patch.code = text(b.code, 50);
  if (has(b, 'name')) patch.name = text(b.name);
  if (has(b, 'floor')) patch.floor = whole(b.floor, -32768, 32767);
  if (config.useMocks) return res.json(mock.editRoom(id, { code: patch.code ?? null, name: patch.name ?? null, floor: patch.floor ?? null }));
  await execOne(PROC_ADMIN_EDIT_ROOM, {
    identificador_administrador: [sql.VarChar(20), identifier], id_consultorio: [sql.SmallInt, id], codigo: [sql.VarChar(50), patch.code ?? null], nombre: [sql.NVarChar(sql.MAX), patch.name ?? null],
    piso: [sql.SmallInt, patch.floor ?? null],
  }, 'roomId');
  res.json(toRoom(await readView(VIEW_ADMIN_ROOMS, 'roomId', id, ROOM_COLUMNS)));
});

adminCatalogsRouter.post('/admin/rooms/:id/status', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const id = parseIdText(req.params.id, MAX_SQL_SMALLINT);
  const active = statusBody(req.body);
  if (config.useMocks) return res.json(mock.setRoomActive(id, active));
  await execOne(PROC_ADMIN_SET_ROOM_STATE, { identificador_administrador: [sql.VarChar(20), identifier], id_consultorio: [sql.SmallInt, id], activo: [sql.Bit, active] }, 'roomId');
  res.json(toRoom(await readView(VIEW_ADMIN_ROOMS, 'roomId', id, ROOM_COLUMNS)));
});

// ---- Pharmacy (UI-A04) and inventory (D-119 point 4) xd

adminCatalogsRouter.get('/admin/medications', requireStaffRole('administrator'), async (req, res) => {
  adminIdentifier(req);
  if (config.useMocks) return res.json(mock.listMedications().sort((a, b) => a.name.localeCompare(b.name) || a.presentation.localeCompare(b.presentation)));
  const result = await (await getPool()).request().query(`SELECT ${MEDICATION_COLUMNS} FROM ${VIEW_ADMIN_MEDICATIONS} ORDER BY name, presentation`);
  res.json((result.recordset as unknown as Row[]).map(toMedication));
});

adminCatalogsRouter.post('/admin/medications', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const b = bodyOf(req.body, ['name', 'presentation', 'saleUnit', 'unitPrice', 'fraction', 'antibiotic']);
  const input: AdminMedicationCreate = { name: text(b.name), presentation: text(b.presentation), saleUnit: text(b.saleUnit), unitPrice: money(b.unitPrice), fraction: fractionOf(b.fraction) };
  if (has(b, 'antibiotic')) input.antibiotic = flag(b.antibiotic);
  if (config.useMocks) return res.status(201).json(mock.createMedication({ ...input, antibiotic: input.antibiotic ?? false }));
  const id = await execOne(PROC_ADMIN_CREATE_MEDICATION, {
    identificador_administrador: [sql.VarChar(20), identifier], nombre: [sql.NVarChar(sql.MAX), input.name], presentacion: [sql.NVarChar(sql.MAX), input.presentation],
    unidad_venta: [sql.NVarChar(sql.MAX), input.saleUnit], precio_unitario: [sql.Decimal(12, 2), input.unitPrice], clase_dispensacion: [sql.VarChar(10), input.fraction],
    es_antibiotico: [sql.Bit, input.antibiotic ?? false],
  }, 'medicationId');
  res.status(201).json(toMedication(await readView(VIEW_ADMIN_MEDICATIONS, 'medicationId', id, MEDICATION_COLUMNS)));
});

adminCatalogsRouter.patch('/admin/medications/:id', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const id = parseIdText(req.params.id, MAX_SQL_INT);
  const b = bodyOf(req.body, ['unitPrice', 'saleUnit', 'fraction', 'antibiotic']);
  atLeastOne(b);
  const patch: AdminMedicationPatch = {};
  if (has(b, 'unitPrice')) patch.unitPrice = money(b.unitPrice);
  if (has(b, 'saleUnit')) patch.saleUnit = text(b.saleUnit);
  if (has(b, 'fraction')) patch.fraction = fractionOf(b.fraction);
  if (has(b, 'antibiotic')) patch.antibiotic = flag(b.antibiotic);
  if (config.useMocks) return res.json(mock.editMedication(id, { unitPrice: patch.unitPrice ?? null, saleUnit: patch.saleUnit ?? null, fraction: patch.fraction ?? null, antibiotic: patch.antibiotic ?? null }));
  await execOne(PROC_ADMIN_EDIT_MEDICATION, {
    identificador_administrador: [sql.VarChar(20), identifier], id_medicamento: [sql.Int, id], precio_unitario: [sql.Decimal(12, 2), patch.unitPrice ?? null],
    unidad_venta: [sql.NVarChar(sql.MAX), patch.saleUnit ?? null], clase_dispensacion: [sql.VarChar(10), patch.fraction ?? null], es_antibiotico: [sql.Bit, patch.antibiotic ?? null],
  }, 'medicationId');
  res.json(toMedication(await readView(VIEW_ADMIN_MEDICATIONS, 'medicationId', id, MEDICATION_COLUMNS)));
});

adminCatalogsRouter.post('/admin/medications/:id/status', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const id = parseIdText(req.params.id, MAX_SQL_INT);
  const active = statusBody(req.body);
  if (config.useMocks) return res.json(mock.setMedicationActive(id, active));
  await execOne(PROC_ADMIN_SET_MEDICATION_STATE, { identificador_administrador: [sql.VarChar(20), identifier], id_medicamento: [sql.Int, id], activo: [sql.Bit, active] }, 'medicationId');
  res.json(toMedication(await readView(VIEW_ADMIN_MEDICATIONS, 'medicationId', id, MEDICATION_COLUMNS)));
});

// A stock body: { quantity, reason? }. An entry takes 1..2 147 483 647 and an optional reason (D-119 point 4 PROVISIONAL reading: the reason is mandatory only in an adjustment,
// as the database has it; the question stays open); an adjustment takes any whole number but 0. A missing or blank reason of an adjustment is NOT rejected here: the database answers
// STOCK_RULE (51048), and so does the mock. A reason over 300 characters is rejected by both xd
function stockBody(raw: unknown, adjustment: boolean): AdminStockChange {
  const b = bodyOf(raw, ['quantity', 'reason']);
  const quantity = adjustment ? whole(b.quantity, -2_147_483_648, 2_147_483_647) : whole(b.quantity, 1, 2_147_483_647);
  if (quantity === 0) throw new AppError('VALIDATION_ERROR');
  const out: AdminStockChange = { quantity };
  if (b.reason !== undefined && b.reason !== null) {
    const reason = text(b.reason, 4000);
    if (reason.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '').length > 300) throw new AppError('VALIDATION_ERROR');
    out.reason = reason;
  }
  return out;
}
async function stockMove(req: Request, adjustment: boolean): Promise<AdminStockResult> {
  const identifier = adminIdentifier(req);
  const id = parseIdText(req.params.id, MAX_SQL_INT);
  const input = stockBody(req.body, adjustment);
  if (config.useMocks) return adjustment ? mock.stockAdjustment(id, input.quantity, input.reason ?? null, identifier) : mock.stockEntry(id, input.quantity, input.reason ?? null, identifier);
  const result = await (await getPool())
    .request()
    .input('identificador_administrador', sql.VarChar(20), identifier)
    .input('id_medicamento', sql.Int, id)
    .input('cantidad', sql.Int, input.quantity)
    .input('motivo', sql.NVarChar(sql.MAX), input.reason ?? null)
    .execute(adjustment ? PROC_ADMIN_STOCK_ADJUSTMENT : PROC_ADMIN_STOCK_ENTRY);
  const row = (result.recordset as unknown as Row[] | undefined)?.[0];
  if (!row) throw new AppError('INTERNAL_ERROR');
  return { medicationId: Number(row.medicationId), stock: Number(row.stock) };
}
adminCatalogsRouter.post('/admin/medications/:id/stock-entries', requireStaffRole('administrator'), async (req, res) => {
  res.status(201).json(await stockMove(req, false));
});
adminCatalogsRouter.post('/admin/medications/:id/stock-adjustments', requireStaffRole('administrator'), async (req, res) => {
  res.status(201).json(await stockMove(req, true));
});

// GET /admin/stock-movements?medicationId=&page=&pageSize=: newest first, with the total of the filter xd
adminCatalogsRouter.get('/admin/stock-movements', requireStaffRole('administrator'), async (req, res) => {
  adminIdentifier(req);
  const raw = queryText(req.query.medicationId);
  let medicationId: number | null = null;
  if (raw !== undefined) {
    if (!/^[1-9]\d{0,9}$/.test(raw) || Number(raw) > MAX_SQL_INT) throw new AppError('READ_FILTER_INVALID');
    medicationId = Number(raw);
  }
  const { page, pageSize } = pageParams(req);
  if (config.useMocks) {
    const rows = mock.listStockMovements(medicationId).sort((a, b) => Date.parse(b.createdAt) - Date.parse(a.createdAt) || b.movementId - a.movementId);
    const body: LogPage<AdminStockMovement> = { total: rows.length, page, pageSize, items: rows.slice((page - 1) * pageSize, page * pageSize).map(withMovementLabels) };
    return res.json(body);
  }
  const where = medicationId === null ? '' : ' WHERE medicationId = @m';
  const bind = (r: sql.Request) => (medicationId === null ? r : r.input('m', sql.Int, medicationId));
  const pool = await getPool();
  const count = await bind(pool.request()).query(`SELECT COUNT(*) AS total FROM ${VIEW_ADMIN_STOCK_MOVEMENTS}${where}`);
  const rows = await bind(pool.request()).input('skip', sql.Int, (page - 1) * pageSize).input('take', sql.Int, pageSize).query(
    `SELECT movementId, medicationId, medication, type, quantity, reason, creatorType, actor, createdAt FROM ${VIEW_ADMIN_STOCK_MOVEMENTS}${where} ORDER BY createdAt DESC, movementId DESC OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY`,
  );
  const body: LogPage<AdminStockMovement> = {
    total: Number((count.recordset as unknown as Row[])[0]?.total ?? 0), page, pageSize,
    items: (rows.recordset as unknown as Row[]).map((r) => withMovementLabels({
      movementId: Number(r.movementId), medicationId: Number(r.medicationId), medication: String(r.medication), type: String(r.type), quantity: Number(r.quantity), reason: textOrNull(r.reason),
      creatorType: String(r.creatorType), actor: textOrNull(r.actor), createdAt: iso(r.createdAt),
    })),
  };
  res.json(body);
});

// ---- Services (RN-38; UI-A05, UI-A07). requiere_receta is not exposed: RN-38 does not list it and the procedure's default (0) stays xd

adminCatalogsRouter.get('/admin/services', requireStaffRole('administrator'), async (req, res) => {
  adminIdentifier(req);
  if (config.useMocks) return res.json(mock.listServices().sort((a, b) => a.name.localeCompare(b.name)).map(withServiceLabels));
  const result = await (await getPool()).request().query(`SELECT ${SERVICE_COLUMNS} FROM ${VIEW_ADMIN_SERVICES} ORDER BY name`);
  res.json((result.recordset as unknown as Row[]).map(toService));
});

adminCatalogsRouter.post('/admin/services', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const b = bodyOf(req.body, ['name', 'description', 'price', 'scope', 'specialtyIds', 'onlineBookable']);
  const input: AdminServiceCreate = { name: text(b.name), price: money(b.price), scope: scopeOf(b.scope) };
  if (has(b, 'description')) input.description = text(b.description, 4000);
  if (has(b, 'specialtyIds')) input.specialtyIds = idList(b.specialtyIds);
  if (has(b, 'onlineBookable')) input.onlineBookable = flag(b.onlineBookable);
  if (config.useMocks) {
    return res.status(201).json(withServiceLabels(mock.createService({
      name: input.name, description: input.description ?? null, price: input.price, scope: input.scope, ids: input.specialtyIds ?? null, onlineBookable: input.onlineBookable ?? false,
    })));
  }
  const id = await execOne(PROC_ADMIN_CREATE_SERVICE, {
    identificador_administrador: [sql.VarChar(20), identifier], nombre: [sql.NVarChar(sql.MAX), input.name], descripcion: [sql.NVarChar(sql.MAX), input.description ?? null],
    precio: [sql.Decimal(12, 2), input.price], ambito: [sql.VarChar(10), input.scope], ids_especialidad: [sql.NVarChar(sql.MAX), input.specialtyIds === undefined ? null : JSON.stringify(input.specialtyIds)],
    reservable_en_linea: [sql.Bit, input.onlineBookable ?? false],
  }, 'serviceId');
  res.status(201).json(toService(await readView(VIEW_ADMIN_SERVICES, 'serviceId', id, SERVICE_COLUMNS)));
});

adminCatalogsRouter.patch('/admin/services/:id', requireStaffRole('administrator'), async (req, res) => {
  const identifier = adminIdentifier(req);
  const id = parseIdText(req.params.id, MAX_SQL_SMALLINT);
  const b = bodyOf(req.body, ['name', 'description', 'price', 'scope', 'specialtyIds', 'onlineBookable', 'active']);
  atLeastOne(b);
  const patch: AdminServicePatch = {};
  if (has(b, 'name')) patch.name = text(b.name);
  if (has(b, 'description')) patch.description = text(b.description, 4000);
  if (has(b, 'price')) patch.price = money(b.price);
  if (has(b, 'scope')) patch.scope = scopeOf(b.scope);
  if (has(b, 'specialtyIds')) patch.specialtyIds = idList(b.specialtyIds);
  if (has(b, 'onlineBookable')) patch.onlineBookable = flag(b.onlineBookable);
  if (has(b, 'active')) patch.active = flag(b.active);
  if (config.useMocks) {
    return res.json(withServiceLabels(mock.editService(id, {
      name: patch.name ?? null, description: patch.description ?? null, price: patch.price ?? null, scope: patch.scope ?? null, ids: patch.specialtyIds ?? null,
      onlineBookable: patch.onlineBookable ?? null, active: patch.active ?? null,
    })));
  }
  await execOne(PROC_ADMIN_EDIT_SERVICE, {
    identificador_administrador: [sql.VarChar(20), identifier], id_servicio: [sql.SmallInt, id], nombre: [sql.NVarChar(sql.MAX), patch.name ?? null],
    descripcion: [sql.NVarChar(sql.MAX), patch.description ?? null], precio: [sql.Decimal(12, 2), patch.price ?? null], ambito: [sql.VarChar(10), patch.scope ?? null],
    ids_especialidad: [sql.NVarChar(sql.MAX), patch.specialtyIds === undefined ? null : JSON.stringify(patch.specialtyIds)], reservable_en_linea: [sql.Bit, patch.onlineBookable ?? null],
    activo: [sql.Bit, patch.active ?? null],
  }, 'serviceId');
  res.json(toService(await readView(VIEW_ADMIN_SERVICES, 'serviceId', id, SERVICE_COLUMNS)));
});

adminCatalogsRouter.use(onBadPathEncoding);
