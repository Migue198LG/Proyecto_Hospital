// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-hospital service purchases (D-94 phase 9; D-109; 021_d94_servicios_hospital.sql and 031), lane servicios-c. Mounted under /api/staff behind the
// hospital network check of app.ts (RNF-03, D-41); each route runs session and role before reading anything, and the actor of every procedure is the session's
// institutional identifier (D-87), never a value of the request. Reception registers and reschedules purchases and reads their derived label (REC-23); the
// cashier lists what it may collect and sells medications with the collection of those purchases (the procedure of 012 extended by 021). Reception and the cashier
// never see results or clinical data. Mock mode keeps a small in-memory store: it checks shapes, roles and idempotency, not the time rules, which the SQL test
// proves (prueba_compras_servicios_hospital.sql) xd
import { Router } from 'express';
import type { Request } from 'express';
import type {
  CashierReceiptServiceLine, CashierServiceLine, CashierServicePurchase, CashierServiceSaleLine, CashierServiceSaleRequest, CashierServiceSaleResponse,
  ServicePurchaseLineRequest, ServicePurchaseRequest, ServicePurchaseRequestLine, ServicePurchaseResponse, ServicePurchaseStatus,
  ServiceRescheduleResponse,
} from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, getPool, sql } from '../db.js';
import {
  PROC_CASHIER_COLLECT_SALE, PROC_RECEPTION_REGISTER_SERVICE_PURCHASE, PROC_RECEPTION_RESCHEDULE_SERVICE_REQUEST,
  VIEW_CASHIER_RECEIPT_SERVICE_LINES, VIEW_CASHIER_RECEIPTS, VIEW_CASHIER_SERVICE_LINES, VIEW_CASHIER_SERVICE_PURCHASES,
  VIEW_RECEPTION_SERVICE_PURCHASE_STATUS,
} from '../dbNames.js';
import { AppError } from '../errors.js';
import { hospitalPrescriptionPatient, listCashierMedications } from '../adminMock.js';
import { findCatalogService } from '../servicesMock.js';
import { toOffsetIso } from '../time.js';
import { isId, onBadPathEncoding, parseIdText } from './catalog.js';

export const servicesHospitalRouter = Router();

const KEY = /^[-A-Za-z0-9_]{1,40}$/;
// ISO 8601 with an explicit offset (Z or +hh:mm/-hh:mm); the database converts it to UTC and checks the 30-minute grid xd
const ISO_OFFSET = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,3})?(Z|[+-]\d{2}:\d{2})$/;
const MAX_SMALLINT = 32_767;
const MAX_QUANTITY = 2_147_483_647;

function actorIdentifier(req: Request): string {
  const id = req.actor?.identifier;
  if (!id) throw new AppError('SESSION_INVALID');
  return id;
}

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}

// Money with at most two decimals, greater than zero and inside decimal(12,2) xd
function isMoney(value: unknown): value is number {
  return typeof value === 'number' && Number.isFinite(value) && value > 0 && value < 1e10 && Math.abs(value * 100 - Math.round(value * 100)) < 1e-6;
}

function isIsoWithOffset(value: unknown): value is string {
  return typeof value === 'string' && ISO_OFFSET.test(value) && !Number.isNaN(new Date(value).getTime());
}

function optionalFlag(value: unknown): boolean | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== 'boolean') throw new AppError('VALIDATION_ERROR');
  return value;
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));
const textOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));
const numOrNull = (v: unknown) => (v === null || v === undefined ? null : Number(v));

// ---- Strict bodies xd

const PURCHASE_KEYS = new Set(['registrationKey', 'patientId', 'walkInCustomerId', 'lines', 'expectedTotal']);

// POST /reception/service-purchases: exactly one person, 1 to 10 lines of { serviceId, startAt, specialtyId? }, no repeated (service, start) xd
export function parseServicePurchaseBody(raw: unknown): ServicePurchaseRequest {
  const b = bodyOf(raw);
  if (Object.keys(b).some((k) => !PURCHASE_KEYS.has(k))) throw new AppError('VALIDATION_ERROR');
  if (typeof b.registrationKey !== 'string' || !KEY.test(b.registrationKey) || !isMoney(b.expectedTotal)) throw new AppError('VALIDATION_ERROR');
  if ((b.patientId === undefined) === (b.walkInCustomerId === undefined)) throw new AppError('VALIDATION_ERROR');
  if (b.patientId !== undefined && !isId(b.patientId)) throw new AppError('VALIDATION_ERROR');
  if (b.walkInCustomerId !== undefined && !isId(b.walkInCustomerId)) throw new AppError('VALIDATION_ERROR');
  if (!Array.isArray(b.lines) || b.lines.length < 1 || b.lines.length > 10) throw new AppError('VALIDATION_ERROR');
  const lines = b.lines.map((l: unknown): ServicePurchaseLineRequest => {
    const o = bodyOf(l);
    const keys = Object.keys(o);
    if (keys.some((k) => k !== 'serviceId' && k !== 'startAt' && k !== 'specialtyId')) throw new AppError('VALIDATION_ERROR');
    if (!isId(o.serviceId, MAX_SMALLINT) || !isIsoWithOffset(o.startAt)) throw new AppError('VALIDATION_ERROR');
    if (o.specialtyId !== undefined && !isId(o.specialtyId, MAX_SMALLINT)) throw new AppError('VALIDATION_ERROR');
    const line: ServicePurchaseLineRequest = { serviceId: o.serviceId, startAt: o.startAt };
    if (o.specialtyId !== undefined) line.specialtyId = o.specialtyId as number;
    return line;
  });
  if (new Set(lines.map((l) => `${l.serviceId}|${new Date(l.startAt).getTime()}`)).size !== lines.length) throw new AppError('VALIDATION_ERROR');
  const out: ServicePurchaseRequest = { registrationKey: b.registrationKey, lines, expectedTotal: b.expectedTotal };
  if (b.patientId !== undefined) out.patientId = b.patientId as number;
  if (b.walkInCustomerId !== undefined) out.walkInCustomerId = b.walkInCustomerId as number;
  return out;
}

const SALE_KEYS = new Set(['collectionToken', 'expectedTotal', 'patientId', 'walkInCustomerId', 'buyerName', 'lines', 'prescriptionSource', 'prescriptionFolio', 'prescriptionConfirmed', 'antibioticRecorded']);

function parseSaleLine(l: unknown): CashierServiceSaleLine {
  const o = bodyOf(l);
  const keys = Object.keys(o);
  if (keys.length === 2 && keys.includes('medicationId') && keys.includes('quantity')) {
    if (!isId(o.medicationId) || !isId(o.quantity, MAX_QUANTITY)) throw new AppError('VALIDATION_ERROR');
    return { medicationId: o.medicationId, quantity: o.quantity };
  }
  if (keys.length === 1 && keys[0] === 'requestId') {
    if (!isId(o.requestId)) throw new AppError('VALIDATION_ERROR');
    return { requestId: o.requestId };
  }
  throw new AppError('VALIDATION_ERROR');
}

// POST /cashier/service-sales: the body of /cashier/sales with two kinds of line; at least one service line (a sale of medications only keeps using
// /cashier/sales); no repeated medication or request; a buyer who only gives a name cannot buy services (SERVICE_BUYER_MISMATCH, as the database). xd
// Unlike /cashier/sales, the buyer is always sent: the service lines come from one buyer's list, and with a hospital prescription that buyer must be xd
// the prescription's patient (PRESCRIPTION_PATIENT_MISMATCH from the database) xd
export function parseServiceSaleBody(raw: unknown): CashierServiceSaleRequest {
  const b = bodyOf(raw);
  if (Object.keys(b).some((k) => !SALE_KEYS.has(k))) throw new AppError('VALIDATION_ERROR');
  if (typeof b.collectionToken !== 'string' || !KEY.test(b.collectionToken) || !isMoney(b.expectedTotal)) throw new AppError('VALIDATION_ERROR');
  const buyers = [b.patientId, b.walkInCustomerId, b.buyerName].filter((x) => x !== undefined);
  if (buyers.length !== 1) throw new AppError('VALIDATION_ERROR');
  if (b.patientId !== undefined && !isId(b.patientId)) throw new AppError('VALIDATION_ERROR');
  if (b.walkInCustomerId !== undefined && !isId(b.walkInCustomerId)) throw new AppError('VALIDATION_ERROR');
  if (b.buyerName !== undefined && (typeof b.buyerName !== 'string' || b.buyerName.trim().length < 1 || b.buyerName.trim().length > 150)) throw new AppError('VALIDATION_ERROR');
  if (!Array.isArray(b.lines) || b.lines.length < 1 || b.lines.length > 50) throw new AppError('VALIDATION_ERROR');
  const lines = b.lines.map(parseSaleLine);
  const meds = lines.filter((l): l is { medicationId: number; quantity: number } => 'medicationId' in l).map((l) => l.medicationId);
  const requests = lines.filter((l): l is { requestId: number } => 'requestId' in l).map((l) => l.requestId);
  if (new Set(meds).size !== meds.length || new Set(requests).size !== requests.length) throw new AppError('VALIDATION_ERROR');
  if (meds.length === lines.length) throw new AppError('VALIDATION_ERROR');
  if (b.buyerName !== undefined) throw new AppError('SERVICE_BUYER_MISMATCH');
  if (b.prescriptionSource !== undefined && b.prescriptionSource !== 'hospital' && b.prescriptionSource !== 'external') throw new AppError('VALIDATION_ERROR');
  if (b.prescriptionFolio !== undefined && (typeof b.prescriptionFolio !== 'string' || b.prescriptionFolio.length < 1 || b.prescriptionFolio.length > 20)) throw new AppError('VALIDATION_ERROR');
  const out: CashierServiceSaleRequest = { collectionToken: b.collectionToken, expectedTotal: b.expectedTotal, lines };
  if (b.patientId !== undefined) out.patientId = b.patientId as number;
  if (b.walkInCustomerId !== undefined) out.walkInCustomerId = b.walkInCustomerId as number;
  if (b.prescriptionSource !== undefined) out.prescriptionSource = b.prescriptionSource;
  if (b.prescriptionFolio !== undefined) out.prescriptionFolio = b.prescriptionFolio as string;
  const flags = { prescriptionConfirmed: optionalFlag(b.prescriptionConfirmed), antibioticRecorded: optionalFlag(b.antibioticRecorded) };
  for (const [k, v] of Object.entries(flags)) if (v !== undefined) (out as unknown as Record<string, unknown>)[k] = v;
  return out;
}

// The JSON the procedures read: Spanish keys, the same order as the request xd
export function purchaseLinesJson(lines: ServicePurchaseLineRequest[]): string {
  return JSON.stringify(lines.map((l) => (l.specialtyId === undefined ? { idServicio: l.serviceId, inicio: l.startAt } : { idServicio: l.serviceId, inicio: l.startAt, idEspecialidad: l.specialtyId })));
}

export function saleLinesJson(lines: CashierServiceSaleLine[]): string {
  return JSON.stringify(lines.map((l) => {
    if ('medicationId' in l) return { idMedicamento: l.medicationId, cantidad: l.quantity };
    return { idSolicitudServicio: l.requestId };
  }));
}

// ---- Row mappers xd

export function toRequestLine(r: Record<string, unknown>): ServicePurchaseRequestLine {
  return {
    requestId: Number(r.requestId), serviceId: Number(r.serviceId), service: String(r.service), laboratory: String(r.laboratory),
    startAt: iso(r.startAt), endAt: iso(r.endAt), state: String(r.state), price: Number(r.price),
    collectibleUntil: isoOrNull(r.collectibleUntil),
  };
}

function toStatus(r: Record<string, unknown>): ServicePurchaseStatus {
  return {
    folio: String(r.folio), registeredAt: iso(r.registeredAt), patientId: numOrNull(r.patientId), customerId: numOrNull(r.customerId), customer: String(r.customer),
    customerKind: r.customerKind as ServicePurchaseStatus['customerKind'], bookedByRole: String(r.bookedByRole), requestCount: Number(r.requestCount),
    total: Number(r.total), status: String(r.status), paidAt: isoOrNull(r.paidAt),
  };
}

function toCashierPurchase(r: Record<string, unknown>): CashierServicePurchase {
  return {
    folio: String(r.folio), registeredAt: iso(r.registeredAt), patientId: numOrNull(r.patientId), customerId: numOrNull(r.customerId), customer: String(r.customer),
    customerKind: r.customerKind as CashierServicePurchase['customerKind'], amount: Number(r.amount), pendingCount: Number(r.pendingCount),
  };
}

function toCashierLine(r: Record<string, unknown>): CashierServiceLine {
  return {
    folio: String(r.folio), requestId: Number(r.requestId), service: String(r.service), laboratory: String(r.laboratory), startAt: iso(r.startAt), endAt: iso(r.endAt),
    price: Number(r.price), state: String(r.state), stateLabel: String(r.stateLabel), collectibleUntil: isoOrNull(r.collectibleUntil),
  };
}

function toReceiptServiceLine(r: Record<string, unknown>): CashierReceiptServiceLine {
  return {
    lineNumber: Number(r.lineNumber), requestId: Number(r.requestId), serviceFolio: String(r.serviceFolio), service: String(r.service), laboratory: String(r.laboratory),
    startAt: iso(r.startAt), endAt: iso(r.endAt), state: String(r.state), unitPrice: Number(r.unitPrice),
  };
}

// ---- Mock store (USE_MOCKS=true): shapes, roles and idempotency only xd

interface MockRequest extends ServicePurchaseRequestLine { folio: string; patientId: number | null; customerId: number | null; paid: boolean }
interface MockPurchase { key: string; folio: string; patientId: number | null; customerId: number | null; registeredAt: string; signature: string; requestIds: number[] }
let mockPurchases = new Map<string, MockPurchase>();
let mockRequests = new Map<number, MockRequest>();
let mockSales = new Map<string, { signature: string; response: CashierServiceSaleResponse }>();
let mockNext = { request: 1, folio: 1, sale: 1 };

export function resetServicesHospitalMock(): void {
  mockPurchases = new Map();
  mockRequests = new Map();
  mockSales = new Map();
  mockNext = { request: 1, folio: 1, sale: 1 };
}
resetServicesHospitalMock();

function mockRegister(input: ServicePurchaseRequest): { body: ServicePurchaseResponse; created: boolean } {
  const signature = JSON.stringify([input.patientId ?? null, input.walkInCustomerId ?? null, input.lines.map((l) => `${l.serviceId}|${new Date(l.startAt).getTime()}`).sort()]);
  const found = mockPurchases.get(input.registrationKey);
  const view = (p: MockPurchase, already: boolean): ServicePurchaseResponse => {
    const requests = p.requestIds.map((id) => mockRequests.get(id)!).map(({ folio: _f, patientId: _p, customerId: _c, paid: _x, ...line }) => line);
    return { folio: p.folio, registeredAt: p.registeredAt, customer: 'Paciente Demo', customerKind: p.patientId !== null ? 'patient' : 'walk_in', total: requests.reduce((s, r) => s + r.price, 0), alreadyRegistered: already, requests };
  };
  if (found) {
    if (found.signature !== signature) throw new AppError('SERVICE_REGISTRATION_KEY_CONFLICT');
    return { body: view(found, true), created: false };
  }
  // The ids and prices are the ones of GET /api/services/catalog (R1) xd
  const items = input.lines.map((l) => ({ l, s: findCatalogService(l.serviceId) }));
  if (items.some((x) => !x.s)) throw new AppError('SERVICE_NOT_SELLABLE');
  const total = items.reduce((sum, x) => sum + x.s!.price, 0);
  if (Math.round(total * 100) !== Math.round(input.expectedTotal * 100)) throw new AppError('SALE_TOTAL_CHANGED');
  const folio = `SRV-2026-${String(mockNext.folio++).padStart(6, '0')}`;
  const purchase: MockPurchase = { key: input.registrationKey, folio, patientId: input.patientId ?? null, customerId: input.walkInCustomerId ?? null, registeredAt: toOffsetIso(new Date()), signature, requestIds: [] };
  for (const { l, s } of items) {
    const id = mockNext.request++;
    const start = new Date(l.startAt);
    const startAt = toOffsetIso(start);
    mockRequests.set(id, {
      requestId: id, folio, patientId: purchase.patientId, customerId: purchase.customerId, serviceId: l.serviceId, service: s!.name, laboratory: s!.laboratory,
      startAt, endAt: toOffsetIso(new Date(start.getTime() + 3_600_000)), state: 'pending_collection', price: s!.price,
      collectibleUntil: toOffsetIso(new Date(start.getTime() + 900_000)), paid: false,
    });
    purchase.requestIds.push(id);
  }
  mockPurchases.set(input.registrationKey, purchase);
  return { body: view(purchase, false), created: true };
}

function mockSale(input: CashierServiceSaleRequest, cashier: string): { body: CashierServiceSaleResponse; created: boolean } {
  const signature = JSON.stringify([cashier, input.patientId ?? null, input.walkInCustomerId ?? null, saleLinesJson([...input.lines].sort((a, b) => JSON.stringify(a).localeCompare(JSON.stringify(b))))]);
  const found = mockSales.get(input.collectionToken);
  if (found) {
    if (found.signature !== signature) throw new AppError('COLLECTION_TOKEN_CONFLICT');
    return { body: { ...found.response, alreadyCollected: true }, created: false };
  }
  const lines: CashierReceiptServiceLine[] = [];
  let total = 0;
  input.lines.forEach((l, i) => {
    if ('medicationId' in l) {
      // The real unit price of the medication (C6), as the database charges it xd
      const m = listCashierMedications().find((x) => x.medicationId === l.medicationId);
      if (!m) throw new AppError('MEDICATION_UNAVAILABLE');
      total += Math.round(l.quantity * m.unitPrice * 100) / 100;
      return;
    }
    if ('requestId' in l) {
      const r = mockRequests.get(l.requestId);
      if (!r) throw new AppError('SERVICE_PURCHASE_NOT_FOUND');
      if (r.patientId !== (input.patientId ?? null) || r.customerId !== (input.walkInCustomerId ?? null)) throw new AppError('SERVICE_BUYER_MISMATCH');
      if (r.paid || r.state === 'no_show') throw new AppError('SERVICE_NOT_COLLECTIBLE');
      total += r.price;
      lines.push({ lineNumber: i + 1, requestId: r.requestId, serviceFolio: r.folio, service: r.service, laboratory: r.laboratory, startAt: r.startAt, endAt: r.endAt, state: r.state === 'pending_collection' ? 'to_perform' : r.state, unitPrice: r.price });
      return;
    }
  });
  // D-119 point 3: a hospital prescription is sold only in the name of its patient xd
  const rxPatient = input.prescriptionSource === 'hospital' && input.prescriptionFolio !== undefined ? hospitalPrescriptionPatient(input.prescriptionFolio) : undefined;
  if (rxPatient !== undefined && input.patientId !== rxPatient) throw new AppError('PRESCRIPTION_PATIENT_MISMATCH');
  const collected = new Set(input.lines.filter((l): l is { requestId: number } => 'requestId' in l).map((l) => l.requestId));
  if (Math.round(total * 100) !== Math.round(input.expectedTotal * 100)) throw new AppError('SALE_TOTAL_CHANGED');
  const folio = `VTA-2026-${String(900000 + mockNext.sale++).padStart(6, '0')}`;
  for (const id of collected) {
    const r = mockRequests.get(id)!;
    r.paid = true;
    if (r.state === 'pending_collection') r.state = 'to_perform';
  }
  const response: CashierServiceSaleResponse = {
    saleId: 900000 + mockNext.sale, folio, soldAt: toOffsetIso(new Date()), cashierId: cashier, buyer: 'Paciente Demo', buyerKind: input.patientId !== undefined ? 'patient' : 'walk_in',
    prescriptionSource: null, prescriptionFolio: null, lineCount: input.lines.length, total, status: 'Cobrada', alreadyCollected: false, serviceLines: lines,
  };
  mockSales.set(input.collectionToken, { signature, response });
  return { body: response, created: true };
}

// ---- Reception (RN-22: reception registers and reschedules, never collects) xd

// POST /api/staff/reception/service-purchases: 201 the first time, 200 with alreadyRegistered for the same key and content, 409 for the same key with
// other content. Every service is born «Pendiente de cobro» and is paid before it is performed (D-83) xd
servicesHospitalRouter.post('/reception/service-purchases', requireStaffRole('receptionist'), async (req, res) => {
  const input = parseServicePurchaseBody(req.body);
  const identifier = actorIdentifier(req);
  if (config.useMocks) {
    const { body, created } = mockRegister(input);
    return res.status(created ? 201 : 200).json(body);
  }
  const sets = await execProc<Record<string, unknown>>(PROC_RECEPTION_REGISTER_SERVICE_PURCHASE, {
    identificador_recepcion: { type: sql.VarChar(20), value: identifier },
    clave_registro: { type: sql.VarChar(8000), value: input.registrationKey },
    id_paciente: { type: sql.Int, value: input.patientId ?? null },
    id_cliente_sin_cuenta: { type: sql.Int, value: input.walkInCustomerId ?? null },
    lineas: { type: sql.NVarChar(sql.MAX), value: purchaseLinesJson(input.lines) },
    total_esperado: { type: sql.Decimal(12, 2), value: input.expectedTotal },
  });
  const head = sets[0]?.[0];
  if (!head) throw new AppError('INTERNAL_ERROR');
  const body: ServicePurchaseResponse = {
    folio: String(head.folio), registeredAt: iso(head.registeredAt), customer: String(head.customer), customerKind: head.customerKind as ServicePurchaseResponse['customerKind'],
    total: Number(head.total), alreadyRegistered: Boolean(head.alreadyRegistered), requests: (sets[1] ?? []).map(toRequestLine),
  };
  res.status(body.alreadyRegistered ? 200 : 201).json(body);
});

// GET /api/staff/reception/service-purchases: the latest 100 in-hospital purchases with their derived label (REC-23; D-105, D-109) xd
servicesHospitalRouter.get('/reception/service-purchases', requireStaffRole('receptionist'), async (req, res) => {
  actorIdentifier(req);
  if (config.useMocks) {
    const body: ServicePurchaseStatus[] = [...mockPurchases.values()].map((p) => ({
      folio: p.folio, registeredAt: p.registeredAt, patientId: p.patientId, customerId: p.customerId, customer: 'Paciente Demo', customerKind: p.patientId !== null ? 'patient' : 'walk_in',
      bookedByRole: 'receptionist', requestCount: p.requestIds.length, total: p.requestIds.reduce((s, id) => s + mockRequests.get(id)!.price, 0),
      status: p.requestIds.every((id) => mockRequests.get(id)!.paid) ? 'Cobrada' : 'Pendiente de cobro', paidAt: null,
    }));
    return res.json(body);
  }
  const result = await (await getPool()).request().query(
    `SELECT TOP (100) folio, registeredAt, patientId, customerId, customer, customerKind, bookedByRole, requestCount, total, status, paidAt FROM ${VIEW_RECEPTION_SERVICE_PURCHASE_STATUS} ORDER BY registeredAt DESC, folio DESC`,
  );
  res.json(result.recordset.map(toStatus));
});

const RESCHEDULE_KEYS = new Set(['startAt']);

// POST /api/staff/reception/service-requests/:id/reschedule { startAt }: same row, folio and frozen price; only once the collection expired (D-109, PROVISIONAL reading) xd
servicesHospitalRouter.post('/reception/service-requests/:id/reschedule', requireStaffRole('receptionist'), async (req, res) => {
  const id = parseIdText(req.params.id);
  const b = bodyOf(req.body);
  if (Object.keys(b).some((k) => !RESCHEDULE_KEYS.has(k)) || !isIsoWithOffset(b.startAt)) throw new AppError('VALIDATION_ERROR');
  const identifier = actorIdentifier(req);
  if (config.useMocks) {
    const r = mockRequests.get(id);
    if (!r) throw new AppError('SERVICE_PURCHASE_NOT_FOUND');
    if (r.state !== 'pending_collection') throw new AppError('SERVICE_RESCHEDULE_NOT_ALLOWED');
    const start = new Date(b.startAt);
    Object.assign(r, { startAt: toOffsetIso(start), endAt: toOffsetIso(new Date(start.getTime() + 3_600_000)), collectibleUntil: toOffsetIso(new Date(start.getTime() + 900_000)) });
    const body: ServiceRescheduleResponse = { requestId: r.requestId, folio: r.folio, service: r.service, laboratory: r.laboratory, startAt: r.startAt!, endAt: r.endAt!, state: r.state, price: r.price, collectibleUntil: r.collectibleUntil! };
    return res.json(body);
  }
  const [rows] = await execProc<Record<string, unknown>>(PROC_RECEPTION_RESCHEDULE_SERVICE_REQUEST, {
    identificador_recepcion: { type: sql.VarChar(20), value: identifier },
    id_solicitud_servicio: { type: sql.Int, value: id },
    nuevo_inicio: { type: sql.DateTimeOffset(3), value: new Date(b.startAt) },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: ServiceRescheduleResponse = {
    requestId: Number(r.requestId), folio: String(r.folio), service: String(r.service), laboratory: String(r.laboratory), startAt: iso(r.startAt), endAt: iso(r.endAt),
    state: String(r.state), price: Number(r.price), collectibleUntil: iso(r.collectibleUntil),
  };
  res.json(body);
});

// ---- Cashier xd

// GET /api/staff/cashier/service-purchases: purchases with something the cashier may collect now (CAJ-03) xd
servicesHospitalRouter.get('/cashier/service-purchases', requireStaffRole('cashier'), async (req, res) => {
  actorIdentifier(req);
  if (config.useMocks) {
    const byFolio = new Map<string, CashierServicePurchase>();
    for (const r of mockRequests.values()) {
      if (r.paid || r.state === 'no_show') continue;
      const p = byFolio.get(r.folio) ?? { folio: r.folio, registeredAt: r.startAt, patientId: r.patientId, customerId: r.customerId, customer: 'Paciente Demo', customerKind: r.patientId !== null ? 'patient' : 'walk_in', amount: 0, pendingCount: 0 };
      p.amount += r.price;
      p.pendingCount += 1;
      byFolio.set(r.folio, p);
    }
    return res.json([...byFolio.values()]);
  }
  const result = await (await getPool()).request().query(
    `SELECT TOP (200) folio, registeredAt, patientId, customerId, customer, customerKind, amount, pendingCount FROM ${VIEW_CASHIER_SERVICE_PURCHASES} ORDER BY registeredAt, folio`,
  );
  res.json(result.recordset.map(toCashierPurchase));
});

// GET /api/staff/cashier/service-lines?patientId= or ?walkInCustomerId=: one buyer's collectible lines xd
servicesHospitalRouter.get('/cashier/service-lines', requireStaffRole('cashier'), async (req, res) => {
  const hasPatient = req.query.patientId !== undefined;
  const hasCustomer = req.query.walkInCustomerId !== undefined;
  if (hasPatient === hasCustomer) throw new AppError('VALIDATION_ERROR');
  const id = parseIdText(hasPatient ? req.query.patientId : req.query.walkInCustomerId);
  actorIdentifier(req);
  if (config.useMocks) {
    const body: CashierServiceLine[] = [...mockRequests.values()]
      .filter((r) => !r.paid && r.state !== 'no_show' && (hasPatient ? r.patientId === id : r.customerId === id))
      .map((r): CashierServiceLine => ({
        folio: r.folio, requestId: r.requestId, service: r.service, laboratory: r.laboratory, startAt: r.startAt, endAt: r.endAt, price: r.price,
        state: r.state, stateLabel: 'Pendiente de cobro', collectibleUntil: r.collectibleUntil,
      }));
    return res.json(body);
  }
  const column = hasPatient ? 'patientId' : 'customerId';
  const result = await (await getPool()).request().input('id', sql.Int, id).query(
    `SELECT folio, requestId, service, laboratory, startAt, endAt, price, state, stateLabel, collectibleUntil FROM ${VIEW_CASHIER_SERVICE_LINES} WHERE ${column} = @id ORDER BY startAt, requestId`,
  );
  res.json(result.recordset.map(toCashierLine));
});

async function readServiceLines(saleId: number): Promise<CashierReceiptServiceLine[]> {
  const result = await (await getPool()).request().input('id', sql.Int, saleId).query(
    `SELECT lineNumber, requestId, serviceFolio, service, laboratory, startAt, endAt, state, unitPrice FROM ${VIEW_CASHIER_RECEIPT_SERVICE_LINES} WHERE saleId = @id ORDER BY lineNumber`,
  );
  return result.recordset.map(toReceiptServiceLine);
}

// POST /api/staff/cashier/service-sales: the sale with service lines (usp_cobrar_venta of 012 extended by 021: same procedure, signature and result).
// 201 the first time, 200 with alreadyCollected for the same token and sale; the cash desk collects services at any hour (D-83) xd
servicesHospitalRouter.post('/cashier/service-sales', requireStaffRole('cashier'), async (req, res) => {
  const input = parseServiceSaleBody(req.body);
  const identifier = actorIdentifier(req);
  if (config.useMocks) {
    const { body, created } = mockSale(input, identifier);
    return res.status(created ? 201 : 200).json(body);
  }
  const [rows] = await execProc<Record<string, unknown>>(PROC_CASHIER_COLLECT_SALE, {
    identificador_cajero: { type: sql.VarChar(20), value: identifier },
    token_cobro: { type: sql.VarChar(8000), value: input.collectionToken },
    id_paciente: { type: sql.Int, value: input.patientId ?? null },
    id_cliente_sin_cuenta: { type: sql.Int, value: input.walkInCustomerId ?? null },
    nombre_cliente: { type: sql.NVarChar(4000), value: null },
    lineas: { type: sql.NVarChar(sql.MAX), value: saleLinesJson(input.lines) },
    total_esperado: { type: sql.Decimal(12, 2), value: input.expectedTotal },
    origen_receta: { type: sql.VarChar(8000), value: input.prescriptionSource ?? null },
    folio_receta: { type: sql.VarChar(8000), value: input.prescriptionFolio ?? null },
    receta_confirmada: { type: sql.Bit, value: input.prescriptionConfirmed ?? false },
    registro_antibiotico_anotado: { type: sql.Bit, value: input.antibioticRecorded ?? null },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: CashierServiceSaleResponse = {
    saleId: Number(r.saleId), folio: String(r.folio), soldAt: iso(r.soldAt), cashierId: String(r.cashierId), buyer: String(r.buyer), buyerKind: r.buyerKind as CashierServiceSaleResponse['buyerKind'],
    prescriptionSource: textOrNull(r.prescriptionSource) as CashierServiceSaleResponse['prescriptionSource'], prescriptionFolio: textOrNull(r.prescriptionFolio),
    lineCount: Number(r.lineCount), total: Number(r.total), status: String(r.status), alreadyCollected: Boolean(r.alreadyCollected),
    serviceLines: await readServiceLines(Number(r.saleId)),
  };
  res.status(body.alreadyCollected ? 200 : 201).json(body);
});

// GET /api/staff/cashier/receipts/:folio/service-lines: the service lines of a receipt with their SRV folio and slot xd
servicesHospitalRouter.get('/cashier/receipts/:folio/service-lines', requireStaffRole('cashier'), async (req, res) => {
  const folio = req.params.folio;
  if (typeof folio !== 'string' || !/^VTA-\d{4}-\d{6}$/.test(folio)) throw new AppError('VALIDATION_ERROR');
  actorIdentifier(req);
  if (config.useMocks) {
    const sale = [...mockSales.values()].find((s) => s.response.folio === folio);
    if (!sale) throw new AppError('SALE_NOT_FOUND');
    return res.json(sale.response.serviceLines);
  }
  const pool = await getPool();
  const head = await pool.request().input('folio', sql.VarChar(20), folio).query(`SELECT saleId FROM ${VIEW_CASHIER_RECEIPTS} WHERE folio = @folio`);
  const first = head.recordset[0];
  if (!first) throw new AppError('SALE_NOT_FOUND');
  res.json(await readServiceLines(Number(first.saleId)));
});

servicesHospitalRouter.use(onBadPathEncoding);
