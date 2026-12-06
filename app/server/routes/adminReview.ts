// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Sale void requests, the administrator's review queue, the patient record and the catalog change log (lane administracion-revision; SPEC-016, SPEC-018,
// ADM-28). Mounted under /api/staff behind the hospital network check of app.ts (RNF-03, D-41); each route then runs session and role before reading or
// writing anything. The actor of every procedure is the session's institutional identifier (D-87), never a value of the request. An approved void only MARKS
// the sale (D-118): no money and no stock move while P-07 is open. xd
import { Router } from 'express';
import type { Request } from 'express';
import type {
  CashierVoidRequestItem, CatalogChangeLogItem, LogPage, PatientRecord, ReviewQueueItem, ReviewQueueKind, SaleIncidentReviewResult, VoidDecisionInput, VoidDecisionResult,
  VoidRequestCreated, VoidRequestInput,
} from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import {
  PROC_ADMIN_CATALOG_LOG, PROC_ADMIN_DECIDE_VOID, PROC_ADMIN_PATIENT_RECORD, PROC_ADMIN_REVIEW_INCIDENT, PROC_ADMIN_REVIEW_QUEUE, PROC_CASHIER_LIST_VOIDS, PROC_CASHIER_REQUEST_VOID,
} from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../adminReviewMock.js';
import { toOffsetIso } from '../time.js';
import { isRealDate, onBadPathEncoding, parseIdText } from './catalog.js';

export const adminReviewRouter = Router();

function identifierOf(req: Request): string {
  const id = req.actor?.identifier;
  if (!id) throw new AppError('SESSION_INVALID');
  return id;
}

function bodyOf(value: unknown, allowed: string[]): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  const body = value as Record<string, unknown>;
  if (Object.keys(body).some((k) => !allowed.includes(k))) throw new AppError('VALIDATION_ERROR');
  return body;
}

// The content rules (blank reason, the 300 and 500 character limits, folio format) belong to the database; the route checks the JSON types and a ceiling equal to
// the width of the procedure parameter (4000 characters, 8000 for the varchar ones), so an enormous text is a 400 and never a 500 from the driver xd
function text(value: unknown, max = 4000): string {
  if (typeof value !== 'string' || value.length > max) throw new AppError('VALIDATION_ERROR');
  return value;
}
function optionalText(value: unknown, max = 4000): string | null {
  if (value === undefined || value === null) return null;
  return text(value, max);
}

const NOT_ALLOWED = 'Método no permitido.';
// After session and role: only the listed verbs reach the route handlers, the rest is 405 with a neutral message xd
function onlyVerbs(...allowed: string[]) {
  return (req: Request, _res: unknown, next: (e?: unknown) => void): void => {
    if (allowed.includes(req.method)) return next();
    next(new AppError('METHOD_NOT_ALLOWED', NOT_ALLOWED));
  };
}

function queryText(value: unknown): string | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== 'string') throw new AppError('READ_FILTER_INVALID');
  return value;
}
function wholeNumber(value: unknown, fallback: number): number {
  const t = queryText(value);
  if (t === undefined) return fallback;
  if (!/^\d{1,7}$/.test(t)) throw new AppError('READ_FILTER_INVALID');
  return Number(t);
}
// The same page rules as the database (page 1 to 1 000 000, size 1 to 100), checked here too so both modes answer alike xd
function pageParams(req: Request): { page: number; pageSize: number } {
  const page = wholeNumber(req.query.page, 1);
  const pageSize = wholeNumber(req.query.pageSize, 25);
  if (page < 1 || page > 1_000_000 || pageSize < 1 || pageSize > 100) throw new AppError('READ_FILTER_INVALID');
  return { page, pageSize };
}
function serviceIdFilter(value: unknown): number | null {
  const t = queryText(value);
  if (t === undefined) return null;
  if (!/^[1-9]\d{0,9}$/.test(t) || Number(t) > 2_147_483_647) throw new AppError('READ_FILTER_INVALID');
  return Number(t);
}
function periodDate(value: unknown): string | null {
  const t = queryText(value);
  if (t === undefined) return null;
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(t);
  if (!m || !isRealDate(Number(m[1]), Number(m[2]), Number(m[3]))) throw new AppError('PERIOD_INVALID');
  return t;
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));
const textOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));
const numberOrNull = (v: unknown) => (v === null || v === undefined ? null : Number(v));
type Row = Record<string, unknown>;

// ---------------------------------------------------------------- Cashier xd

adminReviewRouter.all('/cashier/void-requests', requireStaffRole('cashier'), onlyVerbs('GET', 'HEAD', 'POST'));
adminReviewRouter.all('/admin/review', requireStaffRole('administrator'), onlyVerbs('GET', 'HEAD'));
adminReviewRouter.all('/admin/review/*splat', requireStaffRole('administrator'), onlyVerbs('POST'));

// POST /api/staff/cashier/void-requests: 201 with the ANU folio; the sale is never touched xd
adminReviewRouter.post('/cashier/void-requests', requireStaffRole('cashier'), async (req, res) => {
  const b = bodyOf(req.body, ['saleFolio', 'reason', 'evidence']);
  const input: VoidRequestInput = { saleFolio: text(b.saleFolio, 8000), reason: text(b.reason), evidence: optionalText(b.evidence) };
  const identifier = identifierOf(req);
  if (config.useMocks) return res.status(201).json(mock.requestVoid(identifier, input));
  const result = await (await getPool())
    .request()
    .input('identificador_cajero', sql.VarChar(20), identifier)
    .input('folio_venta', sql.VarChar(8000), input.saleFolio)
    .input('motivo', sql.NVarChar(4000), input.reason)
    .input('referencia_evidencia', sql.NVarChar(4000), input.evidence ?? null)
    .execute(PROC_CASHIER_REQUEST_VOID);
  const r = (result.recordset as unknown as Row[])[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: VoidRequestCreated = { requestId: Number(r.requestId), folio: String(r.folio), saleFolio: String(r.saleFolio), status: 'pending', requestedAt: iso(r.requestedAt) };
  res.status(201).json(body);
});

// GET /api/staff/cashier/void-requests?page=&pageSize=: only the cashier's own requests (CA-10) xd
adminReviewRouter.get('/cashier/void-requests', requireStaffRole('cashier'), async (req, res) => {
  const { page, pageSize } = pageParams(req);
  const identifier = identifierOf(req);
  if (config.useMocks) return res.json(mock.listOwnVoids(identifier, page, pageSize));
  const result = await (await getPool())
    .request()
    .input('identificador_cajero', sql.VarChar(20), identifier)
    .input('pagina', sql.Int, page)
    .input('tamano', sql.Int, pageSize)
    .output('total', sql.Int)
    .execute(PROC_CASHIER_LIST_VOIDS);
  const body: LogPage<CashierVoidRequestItem> = {
    total: Number(result.output.total ?? 0),
    page,
    pageSize,
    items: (result.recordset as unknown as Row[]).map((r) => ({
      requestId: Number(r.requestId), folio: String(r.folio), saleFolio: String(r.saleFolio), saleTotal: Number(r.saleTotal), requestedAt: iso(r.requestedAt), reason: String(r.reason),
      evidence: textOrNull(r.evidence), status: r.status as CashierVoidRequestItem['status'], decidedAt: isoOrNull(r.decidedAt), decisionReason: textOrNull(r.decisionReason),
    })),
  };
  res.json(body);
});

// ---------------------------------------------------------------- Administrator xd

const REVIEW_KINDS: ReviewQueueKind[] = ['void_request', 'sale_incident', 'custom_service_repeat'];

// GET /api/staff/admin/review?type=&page=&pageSize=: the pending items of every kind; total is the count the home screen shows (CA-12) xd
adminReviewRouter.get('/admin/review', requireStaffRole('administrator'), async (req, res) => {
  const type = queryText(req.query.type);
  if (type !== undefined && !REVIEW_KINDS.includes(type as ReviewQueueKind)) throw new AppError('READ_FILTER_INVALID');
  const { page, pageSize } = pageParams(req);
  const identifier = identifierOf(req);
  if (config.useMocks) return res.json(mock.reviewQueue((type as ReviewQueueKind | undefined) ?? null, page, pageSize));
  const result = await (await getPool())
    .request()
    .input('identificador_administrador', sql.VarChar(20), identifier)
    .input('tipo', sql.VarChar(8000), type ?? null)
    .input('pagina', sql.Int, page)
    .input('tamano', sql.Int, pageSize)
    .output('total', sql.Int)
    .execute(PROC_ADMIN_REVIEW_QUEUE);
  const body: LogPage<ReviewQueueItem> = {
    total: Number(result.output.total ?? 0),
    page,
    pageSize,
    items: (result.recordset as unknown as Row[]).map((r) => ({
      kind: r.kind as ReviewQueueKind, kindLabel: String(r.kindLabel), referenceId: Number(r.referenceId), folio: textOrNull(r.folio), createdAt: iso(r.createdAt), description: String(r.description),
      occurrences: Number(r.occurrences), status: r.status as ReviewQueueItem['status'], saleFolio: textOrNull(r.saleFolio), saleTotal: numberOrNull(r.saleTotal), requester: textOrNull(r.requester),
      evidence: textOrNull(r.evidence),
    })),
  };
  res.json(body);
});

// POST /api/staff/admin/review/voids/:folio/decision: once, with a reason; approving only marks the sale as voided (D-118; P-07 open) xd
adminReviewRouter.post('/admin/review/voids/:folio/decision', requireStaffRole('administrator'), async (req, res) => {
  const b = bodyOf(req.body, ['decision', 'reason']);
  const input: VoidDecisionInput = { decision: text(b.decision, 8000) as VoidDecisionInput['decision'], reason: text(b.reason) };
  const folio = text(String(req.params.folio), 8000);
  const identifier = identifierOf(req);
  if (config.useMocks) return res.json(mock.decideVoid(identifier, folio, input));
  const result = await (await getPool())
    .request()
    .input('identificador_administrador', sql.VarChar(20), identifier)
    .input('folio_anulacion', sql.VarChar(8000), folio)
    .input('decision', sql.VarChar(8000), input.decision)
    .input('motivo', sql.NVarChar(4000), input.reason)
    .execute(PROC_ADMIN_DECIDE_VOID);
  const r = (result.recordset as unknown as Row[])[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: VoidDecisionResult = {
    requestId: Number(r.requestId), folio: String(r.folio), saleFolio: String(r.saleFolio), status: r.status as VoidDecisionResult['status'], decidedAt: iso(r.decidedAt),
    decisionReason: String(r.decisionReason), saleVoided: Boolean(r.saleVoided),
  };
  res.json(body);
});

// POST /api/staff/admin/review/sale-incidents/:id/review: a reason is mandatory (ADM-19; CA-14) xd
adminReviewRouter.post('/admin/review/sale-incidents/:id/review', requireStaffRole('administrator'), async (req, res) => {
  const b = bodyOf(req.body, ['reason']);
  const reason = text(b.reason);
  const id = parseIdText(req.params.id);
  const identifier = identifierOf(req);
  if (config.useMocks) return res.json(mock.reviewIncident(identifier, id, reason));
  const result = await (await getPool())
    .request()
    .input('identificador_administrador', sql.VarChar(20), identifier)
    .input('id_incidencia', sql.Int, id)
    .input('motivo', sql.NVarChar(4000), reason)
    .execute(PROC_ADMIN_REVIEW_INCIDENT);
  const r = (result.recordset as unknown as Row[])[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: SaleIncidentReviewResult = { incidentId: Number(r.incidentId), status: 'reviewed', reviewedAt: iso(r.reviewedAt), reviewReason: String(r.reviewReason) };
  res.json(body);
});

// GET /api/staff/admin/records/patients/:id: the patient record without a consultation in progress or the content of an incomplete one (D-42); read-only, no log row (P-12) xd
adminReviewRouter.all(['/admin/records', '/admin/records/*splat'], requireStaffRole('administrator'), (req, _res, next) => {
  if (req.method === 'GET' || req.method === 'HEAD') return next();
  next(new AppError('METHOD_NOT_ALLOWED', NOT_ALLOWED));
});
adminReviewRouter.get('/admin/records/patients/:id', requireStaffRole('administrator'), async (req, res) => {
  const id = parseIdText(req.params.id);
  const identifier = identifierOf(req);
  if (config.useMocks) return res.json(mock.patientRecord(id));
  const result = await (await getPool())
    .request()
    .input('identificador_administrador', sql.VarChar(20), identifier)
    .input('id_paciente', sql.Int, id)
    .execute(PROC_ADMIN_PATIENT_RECORD);
  const sets = result.recordsets as unknown as Row[][];
  const h = sets[0]?.[0];
  if (!h || sets.length < 8) throw new AppError('INTERNAL_ERROR');
  const day = (v: unknown) => (v instanceof Date ? v.toISOString().slice(0, 10) : String(v).slice(0, 10));
  const body: PatientRecord = {
    header: {
      patientId: Number(h.patientId), fullName: String(h.fullName), birthDate: day(h.birthDate), age: Number(h.age), gender: textOrNull(h.gender), email: textOrNull(h.email),
      phone: textOrNull(h.phone), bloodType: textOrNull(h.bloodType), hasAccount: Boolean(h.hasAccount), active: Boolean(h.active),
    },
    health: sets[1]!.map((r) => ({ kind: r.kind as PatientRecord['health'][number]['kind'], description: String(r.description), source: String(r.source), recordedAt: iso(r.recordedAt), active: Boolean(r.active) })),
    appointments: sets[2]!.map((r) => ({
      appointmentId: Number(r.appointmentId), folio: String(r.folio), startAt: iso(r.startAt), doctor: String(r.doctor), specialty: String(r.specialty), status: String(r.status),
      statusCode: Number(r.statusCode), price: Number(r.price), consultationState: (textOrNull(r.consultationState) as PatientRecord['appointments'][number]['consultationState']),
      consultationNote: textOrNull(r.consultationNote), prescriptionFolio: textOrNull(r.prescriptionFolio), caseDeclaredBy: textOrNull(r.caseDeclaredBy),
      careProvided: textOrNull(r.careProvided), patientChoice: textOrNull(r.patientChoice), caseState: textOrNull(r.caseState),
    })),
    prescriptions: sets[3]!.map((r) => ({
      prescriptionId: Number(r.prescriptionId), folio: String(r.folio), appointmentFolio: String(r.appointmentFolio), issuedAt: iso(r.issuedAt), doctor: String(r.doctor),
      weightKg: numberOrNull(r.weightKg), heightCm: numberOrNull(r.heightCm), findings: textOrNull(r.findings), diagnosis: textOrNull(r.diagnosis), treatment: textOrNull(r.treatment),
      treatmentDuration: textOrNull(r.treatmentDuration), notes: textOrNull(r.notes),
    })),
    prescriptionLines: sets[4]!.map((r) => ({ prescriptionFolio: String(r.prescriptionFolio), kind: r.kind as 'medication' | 'service', lineNumber: Number(r.lineNumber), itemText: String(r.itemText), instructions: String(r.instructions) })),
    services: sets[5]!.map((r) => ({
      reservationFolio: String(r.reservationFolio), serviceRequestId: Number(r.serviceRequestId), serviceName: String(r.serviceName), laboratory: String(r.laboratory),
      unitPrice: Number(r.unitPrice), quantity: Number(r.quantity), scheduledAt: iso(r.scheduledAt), fulfillment: String(r.fulfillment), resultSummary: textOrNull(r.resultSummary),
    })),
    payments: sets[6]!.map((r) => ({ kind: r.kind as PatientRecord['payments'][number]['kind'], reference: String(r.reference), amount: Number(r.amount), occurredAt: iso(r.occurredAt), status: String(r.status) })),
    sales: sets[7]!.map((r) => ({ folio: String(r.folio), soldAt: iso(r.soldAt), cashierId: String(r.cashierId), total: Number(r.total), voided: Boolean(r.voided) })),
  };
  res.json(body);
});

// GET /api/staff/admin/logs/catalog?from=&to=&serviceId=&page=&pageSize= (ADM-28). Other verbs under /admin/logs are already rejected with 405 by admin.ts xd
adminReviewRouter.get('/admin/logs/catalog', requireStaffRole('administrator'), async (req, res) => {
  const { page, pageSize } = pageParams(req);
  const f = { from: periodDate(req.query.from), to: periodDate(req.query.to), serviceId: serviceIdFilter(req.query.serviceId), page, pageSize };
  if (f.from !== null && f.to !== null && f.to < f.from) throw new AppError('PERIOD_INVALID');
  const identifier = identifierOf(req);
  if (config.useMocks) return res.json(mock.catalogChanges(f));
  const result = await (await getPool())
    .request()
    .input('identificador_administrador', sql.VarChar(20), identifier)
    .input('desde', sql.Date, f.from === null ? null : new Date(`${f.from}T00:00:00Z`)) // UTC midnight: the server's time zone cannot shift the day xd
    .input('hasta', sql.Date, f.to === null ? null : new Date(`${f.to}T00:00:00Z`))
    .input('id_servicio', sql.Int, f.serviceId)
    .input('pagina', sql.Int, f.page)
    .input('tamano', sql.Int, f.pageSize)
    .output('total', sql.Int)
    .execute(PROC_ADMIN_CATALOG_LOG);
  const body: LogPage<CatalogChangeLogItem> = {
    total: Number(result.output.total ?? 0),
    page: f.page,
    pageSize: f.pageSize,
    items: (result.recordset as unknown as Row[]).map((r) => ({
      logId: Number(r.logId), loggedAt: iso(r.loggedAt), entity: 'service', entityId: Number(r.entityId), entityName: textOrNull(r.entityName), operation: r.operation as 'insert' | 'update',
      field: String(r.field), previousValue: textOrNull(r.previousValue), newValue: textOrNull(r.newValue), actor: textOrNull(r.actor), reason: textOrNull(r.reason),
    })),
  };
  res.json(body);
});

adminReviewRouter.use(onBadPathEncoding);
