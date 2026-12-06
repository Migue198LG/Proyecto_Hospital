// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-hospital service purchases (D-94 phase 9; D-105 to D-111; 021_d94_servicios_hospital.sql and 031), lane servicios-c. Mounted under /api/staff behind the
// hospital network check of app.ts (RNF-03, D-41); each route runs session and role before reading anything, and the actor of every procedure is the session's
// institutional identifier (D-87), never a value of the request. Reception registers and reschedules purchases and reads their derived label (REC-23); the
// cashier lists what it may collect and sells medications with service lines (the procedure of 012 extended by 021); the administrator reads and reviews
// the «Servicio realizado sin pagar» incidents (D-107). Reception and the cashier never see results or clinical data. Mock mode keeps a small in-memory store:
// it checks shapes, roles and idempotency, not the time rules, which the SQL test proves (prueba_compras_servicios_hospital.sql) xd
import { Router } from 'express';
import type { Request } from 'express';
import type {
  CashierReceiptServiceLine, CashierServiceLine, CashierServicePurchase, CashierServiceSaleLine, CashierServiceSaleRequest, CashierServiceSaleResponse,
  ServicePaymentIncident, ServicePurchaseLineRequest, ServicePurchaseRequest, ServicePurchaseRequestLine, ServicePurchaseResponse, ServicePurchaseStatus,
  ServiceRescheduleResponse,
} from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, getPool, sql } from '../db.js';
import {
  PROC_ADMIN_REVIEW_SERVICE_INCIDENT, PROC_CASHIER_COLLECT_SALE, PROC_RECEPTION_REGISTER_SERVICE_PURCHASE, PROC_RECEPTION_RESCHEDULE_SERVICE_REQUEST,
  VIEW_ADMIN_SERVICE_INCIDENTS, VIEW_CASHIER_RECEIPT_SERVICE_LINES, VIEW_CASHIER_RECEIPTS, VIEW_CASHIER_SERVICE_LINES, VIEW_CASHIER_SERVICE_PURCHASES,
  VIEW_RECEPTION_SERVICE_PURCHASE_STATUS,
} from '../dbNames.js';
import { AppError } from '../errors.js';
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

const SALE_KEYS = new Set(['collectionToken', 'expectedTotal', 'patientId', 'walkInCustomerId', 'buyerName', 'lines', 'prescriptionSource', 'prescriptionFolio', 'prescriptionConfirmed', 'antibioticRecorded', 'validityAndBalanceConfirmed', 'documentAction']);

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
  if (keys.includes('serviceId') && keys.every((k) => ['serviceId', 'specialtyId', 'description', 'reason'].includes(k))) {
    if (!isId(o.serviceId, MAX_SMALLINT)) throw new AppError('VALIDATION_ERROR');
    if (o.specialtyId !== undefined && !isId(o.specialtyId, MAX_SMALLINT)) throw new AppError('VALIDATION_ERROR');
    for (const k of ['description', 'reason'] as const) {
      const v = o[k];
      if (v !== undefined && (typeof v !== 'string' || v.trim().length < 1 || v.trim().length > 300)) throw new AppError('VALIDATION_ERROR');
    }
    const line: { serviceId: number; specialtyId?: number; description?: string; reason?: string } = { serviceId: o.serviceId };
    if (o.specialtyId !== undefined) line.specialtyId = o.specialtyId as number;
    if (o.description !== undefined) line.description = (o.description as string).trim();
    if (o.reason !== undefined) line.reason = (o.reason as string).trim();
    return line;
  }
  throw new AppError('VALIDATION_ERROR');
}

// POST /cashier/service-sales: the body of /cashier/sales with three kinds of line; at least one service line (a sale of medications only keeps using
// /cashier/sales); no repeated medication or request; a buyer who only gives a name cannot buy services (SERVICE_BUYER_MISMATCH, as the database) xd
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
  if (b.documentAction !== undefined && b.documentAction !== 'stamped_returned' && b.documentAction !== 'retained') throw new AppError('VALIDATION_ERROR');
  const out: CashierServiceSaleRequest = { collectionToken: b.collectionToken, expectedTotal: b.expectedTotal, lines };
  if (b.patientId !== undefined) out.patientId = b.patientId as number;
  if (b.walkInCustomerId !== undefined) out.walkInCustomerId = b.walkInCustomerId as number;
  if (b.prescriptionSource !== undefined) out.prescriptionSource = b.prescriptionSource;
  if (b.prescriptionFolio !== undefined) out.prescriptionFolio = b.prescriptionFolio as string;
  const flags = { prescriptionConfirmed: optionalFlag(b.prescriptionConfirmed), antibioticRecorded: optionalFlag(b.antibioticRecorded), validityAndBalanceConfirmed: optionalFlag(b.validityAndBalanceConfirmed) };
  for (const [k, v] of Object.entries(flags)) if (v !== undefined) (out as unknown as Record<string, unknown>)[k] = v;
  if (b.documentAction !== undefined) out.documentAction = b.documentAction;
  return out;
}

// The JSON the procedures read: Spanish keys, the same order as the request xd
export function purchaseLinesJson(lines: ServicePurchaseLineRequest[]): string {
  return JSON.stringify(lines.map((l) => (l.specialtyId === undefined ? { idServicio: l.serviceId, inicio: l.startAt } : { idServicio: l.serviceId, inicio: l.startAt, idEspecialidad: l.specialtyId })));
}

export function saleLinesJson(lines: CashierServiceSaleLine[]): string {
  return JSON.stringify(lines.map((l) => {
    if ('medicationId' in l) return { idMedicamento: l.medicationId, cantidad: l.quantity };
    if ('requestId' in l) return { idSolicitudServicio: l.requestId };
    const o: Record<string, unknown> = { idServicio: l.serviceId };
    if (l.specialtyId !== undefined) o.idEspecialidad = l.specialtyId;
    if (l.description !== undefined) o.descripcion = l.description;
    if (l.reason !== undefined) o.motivo = l.reason;
    return o;
  }));
}

// ---- Row mappers xd

function toRequestLine(r: Record<string, unknown>): ServicePurchaseRequestLine {
  return {
    requestId: Number(r.requestId), serviceId: Number(r.serviceId), service: String(r.service), laboratory: String(r.laboratory),
    startAt: isoOrNull(r.startAt), endAt: isoOrNull(r.endAt), state: String(r.state), price: Number(r.price), payBefore: Boolean(r.payBefore),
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
    customerKind: r.customerKind as CashierServicePurchase['customerKind'], amount: Number(r.amount), pendingCount: Number(r.pendingCount), mandatoryCount: Number(r.mandatoryCount),
  };
}

function toCashierLine(r: Record<string, unknown>): CashierServiceLine {
  return {
    folio: String(r.folio), requestId: Number(r.requestId), service: String(r.service), laboratory: String(r.laboratory), startAt: isoOrNull(r.startAt), endAt: isoOrNull(r.endAt),
    price: Number(r.price), payBefore: Boolean(r.payBefore), state: String(r.state), stateLabel: String(r.stateLabel), collectibleUntil: isoOrNull(r.collectibleUntil),
    incidentState: (textOrNull(r.incidentState) as CashierServiceLine['incidentState']), mandatory: Boolean(r.mandatory),
  };
}

function toReceiptServiceLine(r: Record<string, unknown>): CashierReceiptServiceLine {
  return {
    lineNumber: Number(r.lineNumber), requestId: Number(r.requestId), serviceFolio: String(r.serviceFolio), service: String(r.service), laboratory: String(r.laboratory),
    startAt: isoOrNull(r.startAt), endAt: isoOrNull(r.endAt), state: String(r.state), unitPrice: Number(r.unitPrice),
  };
}

function toIncident(r: Record<string, unknown>): ServicePaymentIncident {
  return {
    incidentId: Number(r.incidentId), folio: String(r.folio), requestId: Number(r.requestId), customer: String(r.customer),
    customerKind: r.customerKind as ServicePaymentIncident['customerKind'], service: String(r.service), laboratory: String(r.laboratory),
    technician: textOrNull(r.technician), performedAt: isoOrNull(r.performedAt), amount: Number(r.amount), state: r.state as ServicePaymentIncident['state'],
    stateLabel: String(r.stateLabel), recordedBy: String(r.recordedBy), recordedAt: iso(r.recordedAt), reason: String(r.reason), paidSaleFolio: textOrNull(r.paidSaleFolio),
    paidAt: isoOrNull(r.paidAt), reviewer: textOrNull(r.reviewer), reviewedAt: isoOrNull(r.reviewedAt), reviewReason: textOrNull(r.reviewReason),
  };
}

// ---- Mock store (USE_MOCKS=true): shapes, roles and idempotency only xd

interface MockRequest extends ServicePurchaseRequestLine { folio: string; patientId: number | null; customerId: number | null; paid: boolean }
interface MockPurchase { key: string; folio: string; patientId: number | null; customerId: number | null; registeredAt: string; signature: string; requestIds: number[] }
const MOCK_CATALOG: Record<number, { name: string; price: number; payBefore: boolean; custom: boolean }> = {
  1: { name: 'Toma de signos vitales', price: 150, payBefore: true, custom: false },
  2: { name: 'Vacunación infantil', price: 400, payBefore: false, custom: false },
  3: { name: 'Servicio personalizado', price: 100, payBefore: true, custom: true },
};
let mockPurchases = new Map<string, MockPurchase>();
let mockRequests = new Map<number, MockRequest>();
let mockIncidents = new Map<number, ServicePaymentIncident>();
let mockSales = new Map<string, { signature: string; response: CashierServiceSaleResponse }>();
let mockNext = { request: 1, folio: 1, sale: 1 };

export function resetServicesHospitalMock(): void {
  mockPurchases = new Map();
  mockRequests = new Map();
  mockSales = new Map();
  mockNext = { request: 1, folio: 1, sale: 1 };
  // A performed pay-after service of patient 1 left unpaid, with its system incident (D-105) xd
  mockRequests.set(900, {
    requestId: 900, folio: 'SRV-2026-000900', patientId: 1, customerId: null, serviceId: 2, service: 'Vacunación infantil', laboratory: 'Laboratorio de Pediatría',
    startAt: '2026-12-04T10:00:00-06:00', endAt: '2026-12-04T11:00:00-06:00', state: 'performed', price: 400, payBefore: false, collectibleUntil: null, paid: false,
  });
  mockIncidents = new Map([[1, {
    incidentId: 1, folio: 'SRV-2026-000900', requestId: 900, customer: 'Paciente Demo', customerKind: 'patient', service: 'Vacunación infantil',
    laboratory: 'Laboratorio de Pediatría', technician: 'Técnico Demo', performedAt: '2026-12-04T11:00:00-06:00', amount: 400, state: 'pending', stateLabel: 'Pendiente',
    recordedBy: 'system', recordedAt: '2026-12-04T21:00:00-06:00', reason: 'Servicio realizado sin pagar', paidSaleFolio: null, paidAt: null, reviewer: null, reviewedAt: null,
    reviewReason: null,
  }]]);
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
  const items = input.lines.map((l) => ({ l, s: MOCK_CATALOG[l.serviceId] }));
  if (items.some((x) => !x.s || x.s.custom)) throw new AppError('SERVICE_NOT_SELLABLE'); // D-108: reception does not offer the custom service xd
  const total = items.reduce((sum, x) => sum + x.s!.price, 0);
  if (Math.round(total * 100) !== Math.round(input.expectedTotal * 100)) throw new AppError('SALE_TOTAL_CHANGED');
  const folio = `SRV-2026-${String(mockNext.folio++).padStart(6, '0')}`;
  const purchase: MockPurchase = { key: input.registrationKey, folio, patientId: input.patientId ?? null, customerId: input.walkInCustomerId ?? null, registeredAt: toOffsetIso(new Date()), signature, requestIds: [] };
  for (const { l, s } of items) {
    const id = mockNext.request++;
    const start = new Date(l.startAt);
    const startAt = toOffsetIso(start);
    mockRequests.set(id, {
      requestId: id, folio, patientId: purchase.patientId, customerId: purchase.customerId, serviceId: l.serviceId, service: s!.name, laboratory: 'Laboratorio de Servicios generales',
      startAt, endAt: toOffsetIso(new Date(start.getTime() + 3_600_000)), state: s!.payBefore ? 'pending_collection' : 'to_perform', price: s!.price, payBefore: s!.payBefore,
      collectibleUntil: s!.payBefore ? toOffsetIso(new Date(start.getTime() + 900_000)) : null, paid: false,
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
    if ('medicationId' in l) { total += 10 * l.quantity; return; }
    if ('requestId' in l) {
      const r = mockRequests.get(l.requestId);
      if (!r) throw new AppError('SERVICE_PURCHASE_NOT_FOUND');
      if (r.patientId !== (input.patientId ?? null) || r.customerId !== (input.walkInCustomerId ?? null)) throw new AppError('SERVICE_BUYER_MISMATCH');
      if (r.paid || r.state === 'no_show') throw new AppError('SERVICE_NOT_COLLECTIBLE');
      total += r.price;
      lines.push({ lineNumber: i + 1, requestId: r.requestId, serviceFolio: r.folio, service: r.service, laboratory: r.laboratory, startAt: r.startAt, endAt: r.endAt, state: r.state === 'pending_collection' ? 'to_perform' : r.state, unitPrice: r.price });
      return;
    }
    const s = MOCK_CATALOG[l.serviceId];
    if (!s) throw new AppError('SERVICE_NOT_SELLABLE');
    if (s.custom !== (l.description !== undefined && l.reason !== undefined) || (!s.custom && (l.description !== undefined || l.reason !== undefined))) throw new AppError('VALIDATION_ERROR');
    total += s.price;
    lines.push({ lineNumber: i + 1, requestId: 0, serviceFolio: 'SRV-2026-999999', service: s.name, laboratory: 'Laboratorio de Servicios generales', startAt: null, endAt: null, state: 'to_perform', unitPrice: s.price });
  });
  // PROVISIONAL (no ID 16, reading (a)): the day sale must include the buyer's performed unpaid services with a pending or reviewed incident xd
  const owed = [...mockIncidents.values()].filter((x) => x.state !== 'paid_later' && mockRequests.get(x.requestId)?.patientId === (input.patientId ?? -1));
  const collected = new Set(input.lines.filter((l): l is { requestId: number } => 'requestId' in l).map((l) => l.requestId));
  if (owed.some((x) => !collected.has(x.requestId))) throw new AppError('SERVICE_MANDATORY_CHARGE_MISSING');
  if (Math.round(total * 100) !== Math.round(input.expectedTotal * 100)) throw new AppError('SALE_TOTAL_CHANGED');
  const folio = `VTA-2026-${String(900000 + mockNext.sale++).padStart(6, '0')}`;
  for (const id of collected) {
    const r = mockRequests.get(id)!;
    r.paid = true;
    if (r.state === 'pending_collection') r.state = 'to_perform';
    for (const inc of mockIncidents.values()) if (inc.requestId === id && inc.state !== 'paid_later') Object.assign(inc, { state: 'paid_later', stateLabel: 'Pagada después', paidSaleFolio: folio, paidAt: toOffsetIso(new Date()) });
  }
  const response: CashierServiceSaleResponse = {
    saleId: 900000 + mockNext.sale, folio, soldAt: toOffsetIso(new Date()), cashierId: cashier, buyer: 'Paciente Demo', buyerKind: input.patientId !== undefined ? 'patient' : 'walk_in',
    prescriptionSource: null, prescriptionFolio: null, documentAction: null, lineCount: input.lines.length, total, status: 'Cobrada', alreadyCollected: false, serviceLines: lines,
  };
  mockSales.set(input.collectionToken, { signature, response });
  return { body: response, created: true };
}

// ---- Reception (RN-22: reception registers and reschedules, never collects) xd

// POST /api/staff/reception/service-purchases: 201 the first time, 200 with alreadyRegistered for the same key and content, 409 for the same key with
// other content. Pay-before services are born «Pendiente de cobro»; pay-after services are born to perform without payment (D-94 point 2) xd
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
      const p = byFolio.get(r.folio) ?? { folio: r.folio, registeredAt: r.startAt ?? '', patientId: r.patientId, customerId: r.customerId, customer: 'Paciente Demo', customerKind: r.patientId !== null ? 'patient' : 'walk_in', amount: 0, pendingCount: 0, mandatoryCount: 0 };
      p.amount += r.price;
      p.pendingCount += 1;
      if ([...mockIncidents.values()].some((x) => x.requestId === r.requestId && x.state !== 'paid_later')) p.mandatoryCount += 1;
      byFolio.set(r.folio, p);
    }
    return res.json([...byFolio.values()]);
  }
  const result = await (await getPool()).request().query(
    `SELECT TOP (200) folio, registeredAt, patientId, customerId, customer, customerKind, amount, pendingCount, mandatoryCount FROM ${VIEW_CASHIER_SERVICE_PURCHASES} ORDER BY registeredAt, folio`,
  );
  res.json(result.recordset.map(toCashierPurchase));
});

// GET /api/staff/cashier/service-lines?patientId= or ?walkInCustomerId=: one buyer's collectible lines, with «Realizado, por cobrar» and the mandatory flag xd
servicesHospitalRouter.get('/cashier/service-lines', requireStaffRole('cashier'), async (req, res) => {
  const hasPatient = req.query.patientId !== undefined;
  const hasCustomer = req.query.walkInCustomerId !== undefined;
  if (hasPatient === hasCustomer) throw new AppError('VALIDATION_ERROR');
  const id = parseIdText(hasPatient ? req.query.patientId : req.query.walkInCustomerId);
  actorIdentifier(req);
  if (config.useMocks) {
    const body: CashierServiceLine[] = [...mockRequests.values()]
      .filter((r) => !r.paid && r.state !== 'no_show' && (hasPatient ? r.patientId === id : r.customerId === id))
      .map((r) => {
        const inc = [...mockIncidents.values()].find((x) => x.requestId === r.requestId);
        return {
          folio: r.folio, requestId: r.requestId, service: r.service, laboratory: r.laboratory, startAt: r.startAt, endAt: r.endAt, price: r.price, payBefore: r.state === 'pending_collection',
          state: r.state, stateLabel: r.state === 'pending_collection' ? 'Pendiente de cobro' : r.state === 'performed' ? 'Realizado, por cobrar' : 'Por realizar, por cobrar',
          collectibleUntil: r.collectibleUntil, incidentState: inc?.state ?? null, mandatory: r.state === 'performed' && !!inc && inc.state !== 'paid_later',
        };
      });
    return res.json(body);
  }
  const column = hasPatient ? 'patientId' : 'customerId';
  const result = await (await getPool()).request().input('id', sql.Int, id).query(
    `SELECT folio, requestId, service, laboratory, startAt, endAt, price, payBefore, state, stateLabel, collectibleUntil, incidentState, mandatory FROM ${VIEW_CASHIER_SERVICE_LINES} WHERE ${column} = @id ORDER BY startAt, requestId`,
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
// 201 the first time, 200 with alreadyCollected for the same token and sale; at night the cash desk sells medications only (SERVICE_NIGHT_IN_PERSON) xd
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
    vigencia_y_saldo_confirmados: { type: sql.Bit, value: input.validityAndBalanceConfirmed ?? null },
    accion_documento: { type: sql.VarChar(8000), value: input.documentAction ?? null },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: CashierServiceSaleResponse = {
    saleId: Number(r.saleId), folio: String(r.folio), soldAt: iso(r.soldAt), cashierId: String(r.cashierId), buyer: String(r.buyer), buyerKind: r.buyerKind as CashierServiceSaleResponse['buyerKind'],
    prescriptionSource: textOrNull(r.prescriptionSource) as CashierServiceSaleResponse['prescriptionSource'], prescriptionFolio: textOrNull(r.prescriptionFolio),
    documentAction: textOrNull(r.documentAction), lineCount: Number(r.lineCount), total: Number(r.total), status: String(r.status), alreadyCollected: Boolean(r.alreadyCollected),
    serviceLines: await readServiceLines(Number(r.saleId)),
  };
  res.status(body.alreadyCollected ? 200 : 201).json(body);
});

// GET /api/staff/cashier/receipts/:folio/service-lines: the service lines of a receipt with their SRV folio and slot (null until check-in, D-110) xd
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

// ---- Administrator (D-107) xd

// GET /api/staff/admin/service-incidents?state=pending|reviewed|paid_later: the «Servicio realizado sin pagar» incidents, pending first xd
servicesHospitalRouter.get('/admin/service-incidents', requireStaffRole('administrator'), async (req, res) => {
  const state = req.query.state;
  if (state !== undefined && state !== 'pending' && state !== 'reviewed' && state !== 'paid_later') throw new AppError('VALIDATION_ERROR');
  actorIdentifier(req);
  if (config.useMocks) return res.json([...mockIncidents.values()].filter((x) => state === undefined || x.state === state));
  const request = (await getPool()).request();
  if (state !== undefined) request.input('state', sql.VarChar(12), state);
  const result = await request.query(
    `SELECT TOP (200) incidentId, folio, requestId, customer, customerKind, service, laboratory, technician, performedAt, amount, state, stateLabel, recordedBy, recordedAt, reason, paidSaleFolio, paidAt, reviewer, reviewedAt, reviewReason FROM ${VIEW_ADMIN_SERVICE_INCIDENTS}${state === undefined ? '' : ' WHERE state = @state'} ORDER BY CASE state WHEN 'pending' THEN 0 ELSE 1 END, recordedAt DESC, incidentId DESC`,
  );
  res.json(result.recordset.map(toIncident));
});

const REVIEW_KEYS = new Set(['reason']);

// POST /api/staff/admin/service-incidents/:id/review { reason }: «Revisada» with a mandatory reason, the reviewer and the time; it never forgives the debt (D-107) xd
servicesHospitalRouter.post('/admin/service-incidents/:id/review', requireStaffRole('administrator'), async (req, res) => {
  const id = parseIdText(req.params.id);
  const b = bodyOf(req.body);
  if (Object.keys(b).some((k) => !REVIEW_KEYS.has(k)) || typeof b.reason !== 'string' || b.reason.trim().length < 1 || b.reason.trim().length > 500) throw new AppError('VALIDATION_ERROR');
  const identifier = actorIdentifier(req);
  if (config.useMocks) {
    const inc = mockIncidents.get(id);
    if (!inc) throw new AppError('SERVICE_INCIDENT_NOT_FOUND');
    if (inc.state !== 'pending') throw new AppError('SERVICE_INCIDENT_NOT_PENDING');
    Object.assign(inc, { state: 'reviewed', stateLabel: 'Revisada', reviewer: identifier, reviewedAt: toOffsetIso(new Date()), reviewReason: b.reason.trim() });
    return res.json(inc);
  }
  const [rows] = await execProc<Record<string, unknown>>(PROC_ADMIN_REVIEW_SERVICE_INCIDENT, {
    identificador_administrador: { type: sql.VarChar(20), value: identifier },
    id_incidencia: { type: sql.Int, value: id },
    motivo_revision: { type: sql.NVarChar(4000), value: b.reason },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  res.json(toIncident(r));
});

servicesHospitalRouter.use(onBadPathEncoding);
