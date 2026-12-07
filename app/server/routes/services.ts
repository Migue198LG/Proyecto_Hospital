// Owner: server/DB team (project owner), carril servicios-a. Changes through a reviewed PR. xd
import { Router, type Request } from 'express';
import type {
  OnlineServiceItem, PatientServiceItem, PatientServicePurchase, PatientServiceResult, PurchaseServicesRequest, PurchaseServicesResponse, ServiceSlot,
} from '../../shared/contract.js';
import { assertCanActForPatient, requirePatient, resolvePatientSubject } from '../auth.js';
import { config } from '../config.js';
import { execProc, query, sql } from '../db.js';
import {
  PARAMS, PROC_PATIENT_SERVICE_PURCHASE, PROC_PATIENT_SERVICE_RESULT, PROC_PATIENT_SERVICES, PROC_PURCHASE_SERVICES, PROC_SERVICE_SLOTS, VIEW_ONLINE_SERVICES,
} from '../dbNames.js';
import { AppError } from '../errors.js';
import { pdfFieldTable, pdfHeader, pdfNote, renderPdf } from '../pdf.js';
import * as mocks from '../servicesMock.js';
import { toOffsetIso } from '../time.js';
import { MAX_SQL_SMALLINT, isId, onBadPathEncoding, parseDateText, parseIdText } from './catalog.js';
import { localText } from './receipts.js';

// Patient routes of the services (M6; D-83, D-96; 019_servicios.sql). Like booking, no hospital-network check (D-41). The catalog and the slots are public;
// the purchase and the reads need the session and the role patient, and the subject is one of the session's patients. The paying account is always
// req.actor.accountId, never a value from the client, and the database checks it again (fn_cuenta_puede_ver_paciente, 51082) xd
export const servicesRouter = Router();

const FOLIO = /^SRV-\d{4}-\d{6}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
// An ISO instant with an explicit zone (Z or +hh:mm), as the procedure demands xd
const INSTANT = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d{1,3})?)?(Z|[+-]\d{2}:\d{2})$/;

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const isoOrNull = (v: unknown) => (v === null || v === undefined ? null : iso(v));
const strOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));

function parseKey(value: unknown): string {
  if (typeof value !== 'string' || !UUID.test(value)) throw new AppError('VALIDATION_ERROR');
  return value.toLowerCase();
}

function parsePurchase(body: unknown): PurchaseServicesRequest {
  if (typeof body !== 'object' || body === null || Array.isArray(body)) throw new AppError('VALIDATION_ERROR');
  const { patientId, lines, expectedTotal, simulate } = body as Record<string, unknown>;
  if (patientId !== undefined && !isId(patientId)) throw new AppError('VALIDATION_ERROR');
  if (simulate !== undefined && simulate !== 'declined') throw new AppError('VALIDATION_ERROR');
  // Money with at most two decimals, greater than zero and inside decimal(12,2) xd
  if (typeof expectedTotal !== 'number' || !Number.isFinite(expectedTotal) || expectedTotal <= 0 || expectedTotal >= 1e10
      || Math.abs(expectedTotal * 100 - Math.round(expectedTotal * 100)) > 1e-6) throw new AppError('VALIDATION_ERROR');
  if (!Array.isArray(lines) || lines.length < 1 || lines.length > 10) throw new AppError('VALIDATION_ERROR');
  const parsed = lines.map((l) => {
    if (typeof l !== 'object' || l === null || Array.isArray(l)) throw new AppError('VALIDATION_ERROR');
    const { serviceId, specialtyId, startAt } = l as Record<string, unknown>;
    if (!isId(serviceId, MAX_SQL_SMALLINT)) throw new AppError('VALIDATION_ERROR');
    if (specialtyId !== undefined && specialtyId !== null && !isId(specialtyId, MAX_SQL_SMALLINT)) throw new AppError('VALIDATION_ERROR');
    if (typeof startAt !== 'string' || !INSTANT.test(startAt) || Number.isNaN(Date.parse(startAt))) throw new AppError('VALIDATION_ERROR');
    return { serviceId, specialtyId: (specialtyId as number | null | undefined) ?? null, startAt };
  });
  return { patientId: patientId as number | undefined, lines: parsed, expectedTotal, ...(simulate === 'declined' ? { simulate: 'declined' as const } : {}) };
}

// GET /api/services/catalog: the online catalog with its laboratory (public, like the specialties) xd
servicesRouter.get('/services/catalog', async (_req, res) => {
  if (config.useMocks) return res.json(mocks.listOnlineServices());
  const rows = await query<Record<string, unknown>>(
    `SELECT serviceId, name, description, price, scope, specialtyId, area, laboratory FROM ${VIEW_ONLINE_SERVICES} ORDER BY name, area`,
  );
  const items: OnlineServiceItem[] = rows.map((r) => ({
    serviceId: Number(r.serviceId),
    name: String(r.name),
    description: strOrNull(r.description),
    price: Number(r.price),
    scope: r.scope === 'specialty' ? 'specialty' : 'general',
    specialtyId: r.specialtyId === null || r.specialtyId === undefined ? null : Number(r.specialtyId),
    area: String(r.area),
    laboratory: String(r.laboratory),
  }));
  res.json(items);
});

// GET /api/services/slots?date=YYYY-MM-DD: offered starts of a local day (no capacity, D-83) xd
servicesRouter.get('/services/slots', async (req, res) => {
  const date = parseDateText(req.query.date);
  if (config.useMocks) return res.json(mocks.listSlots(date));
  const [rows] = await execProc<Record<string, unknown>>(PROC_SERVICE_SLOTS, { [PARAMS.date]: { type: sql.Date, value: new Date(`${date}T00:00:00Z`) } }, { retryDeadlock: true });
  const items: ServiceSlot[] = (rows ?? []).map((r) => ({ startAt: iso(r.startAt), endAt: iso(r.endAt), shiftId: Number(r.shiftId), shift: String(r.shift) }));
  res.json(items);
});

// POST /api/services/purchases, header Idempotency-Key (UUID), body { patientId?, lines: [{ serviceId, specialtyId?, startAt }], expectedTotal }: paid in the same step
// (D-83, D-38). 201 for a new purchase, 200 for a replay of the same key; a declined payment is 200 with outcome declined and creates nothing (D-50).
// With body simulate: 'declined' (D-138, «Simular pago rechazado») the request is validated as usual and answered declined without calling the database:
// no purchase, no request, no payment event is recorded xd
servicesRouter.post('/services/purchases', requirePatient, async (req, res) => {
  const key = parseKey(req.header('Idempotency-Key'));
  const body = parsePurchase(req.body);
  const patientId = resolvePatientSubject(req, body.patientId);
  // Buying is booking: own record or a linked minor; a guardian of an adult reads but does not buy (D-67; the database gives 51079) xd
  assertCanActForPatient(req.actor!, patientId, 'VALIDATION_ERROR');
  let out: PurchaseServicesResponse;
  if (body.simulate === 'declined') {
    out = { outcome: 'declined', folio: null, paidAt: null, total: null, transactionId: null, alreadyProcessed: false, lines: [] };
  } else if (config.useMocks) {
    out = mocks.purchase(patientId, body, key);
  } else {
    const lines = JSON.stringify(body.lines.map((l) => ({ idServicio: l.serviceId, idEspecialidad: l.specialtyId ?? null, inicio: l.startAt })));
    // Not a read: no retry; the client retries a busy agenda with the SAME key and gets the stored result xd
    const [rows] = await execProc<Record<string, unknown>>(PROC_PURCHASE_SERVICES, {
      [PARAMS.patientId]: { type: sql.Int, value: patientId },
      [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId },
      lineas: { type: sql.NVarChar(sql.MAX), value: lines },
      [PARAMS.idempotencyKey]: { type: sql.UniqueIdentifier, value: key },
      total_esperado: { type: sql.Decimal(12, 2), value: body.expectedTotal },
    });
    const first = rows?.[0];
    if (!first) throw new AppError('INTERNAL_ERROR');
    out = {
      outcome: first.outcome === 'declined' ? 'declined' : 'matched',
      folio: strOrNull(first.folio),
      paidAt: isoOrNull(first.paidAt),
      total: first.total === null || first.total === undefined ? null : Number(first.total),
      transactionId: strOrNull(first.transactionId),
      alreadyProcessed: Boolean(first.alreadyProcessed),
      lines: first.outcome === 'declined' ? [] : rows.map((r) => ({
        requestId: Number(r.requestId), service: String(r.service), laboratory: String(r.laboratory), startAt: iso(r.startAt), endAt: iso(r.endAt),
        shift: strOrNull(r.shift), price: Number(r.price),
      })),
    };
  }
  res.status(out.outcome === 'matched' && !out.alreadyProcessed ? 201 : 200).json(out);
});

const toItem = (r: Record<string, unknown>): PatientServiceItem => ({
  requestId: Number(r.requestId),
  folio: String(r.folio),
  service: String(r.service),
  laboratory: String(r.laboratory),
  startAt: isoOrNull(r.startAt),
  endAt: isoOrNull(r.endAt),
  shift: strOrNull(r.shift),
  state: r.state as PatientServiceItem['state'],
  stateLabel: String(r.stateLabel),
  collectionOverdue: Boolean(r.collectionOverdue),
  technician: strOrNull(r.technician),
  arrivedAt: isoOrNull(r.arrivedAt),
  outcomeAt: isoOrNull(r.outcomeAt),
  paid: Boolean(r.paid),
  paymentChannel: r.paymentChannel === 'online' || r.paymentChannel === 'cashier' ? r.paymentChannel : null,
  paidAt: isoOrNull(r.paidAt),
  price: Number(r.price),
  bookingChannel: r.bookingChannel === 'online' ? 'online' : 'cashier',
  purchasedAt: iso(r.purchasedAt),
  resultAvailable: Boolean(r.resultAvailable),
});

const querySubject = (req: Parameters<typeof resolvePatientSubject>[0]) =>
  resolvePatientSubject(req, req.query.patientId === undefined ? undefined : parseIdText(req.query.patientId));

// GET /api/services?patientId=: the patient's services, newest first, with the effective state (D-89) and the derived payment xd
servicesRouter.get('/services', requirePatient, async (req, res) => {
  const patientId = querySubject(req);
  if (config.useMocks) return res.json(mocks.listPatientServices(patientId));
  const [rows] = await execProc<Record<string, unknown>>(
    PROC_PATIENT_SERVICES,
    { [PARAMS.patientId]: { type: sql.Int, value: patientId }, [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId } },
    { retryDeadlock: true },
  );
  res.json((rows ?? []).map(toItem));
});

// GET /api/services/purchases/SRV-2026-000123?patientId=: the purchase receipt data; another patient's folio and an unknown one answer the same 404 xd
async function readPurchase(req: Request): Promise<PatientServicePurchase> {
  const folio = req.params.folio;
  if (typeof folio !== 'string' || !FOLIO.test(folio)) throw new AppError('VALIDATION_ERROR');
  const patientId = querySubject(req);
  if (config.useMocks) return mocks.purchaseDetail(folio, patientId);
  const [rows] = await execProc<Record<string, unknown>>(
    PROC_PATIENT_SERVICE_PURCHASE,
    {
      [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
      [PARAMS.patientId]: { type: sql.Int, value: patientId },
      [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId },
    },
    { retryDeadlock: true },
  );
  const first = rows?.[0];
  if (!first) throw new AppError('PATIENT_SERVICE_NOT_FOUND');
  const body: PatientServicePurchase = {
    folio: String(first.folio),
    patientName: String(first.patientName),
    purchasedAt: iso(first.purchasedAt),
    bookingChannel: first.bookingChannel === 'online' ? 'online' : 'cashier',
    total: Number(first.total),
    transactionId: strOrNull(first.transactionId),
    lines: rows.map((r) => {
      const i = toItem({ ...r, technician: null, arrivedAt: null, outcomeAt: null, purchasedAt: first.purchasedAt, resultAvailable: false });
      return {
        requestId: i.requestId, service: i.service, laboratory: i.laboratory, startAt: i.startAt, endAt: i.endAt, shift: i.shift, state: i.state, stateLabel: i.stateLabel,
        collectionOverdue: i.collectionOverdue, paid: i.paid, paymentChannel: i.paymentChannel, paidAt: i.paidAt, price: i.price,
      };
    }),
  };
  return body;
}
servicesRouter.get('/services/purchases/:folio', requirePatient, async (req, res) => {
  res.json(await readPurchase(req));
});

// GET /api/services/purchases/SRV-2026-000123/receipt.pdf?patientId=: the same purchase as a PDF receipt (UI-P10 «Descargar comprobante (PDF)»; D-83). The same
// access rule and 404 as the JSON route; prices, schedule, laboratory and payment, never a result or clinical data. Services are neither cancelable nor
// refundable (D-78), so the receipt has no refund policy xd
servicesRouter.get('/services/purchases/:folio/receipt.pdf', requirePatient, async (req, res) => {
  const p = await readPurchase(req);
  const money = (n: number) => `$${n.toFixed(2)} MXN`;
  const pdf = await renderPdf(`Comprobante de compra ${p.folio}`, (doc) => {
    pdfHeader(doc, 'Comprobante de compra de servicios', `Folio ${p.folio}`);
    pdfFieldTable(doc, [
      ['Paciente', p.patientName],
      ['Fecha de compra', localText(p.purchasedAt)],
      ['Canal de pago', p.bookingChannel === 'online' ? 'En línea' : 'En caja'],
      ['Transacción', p.transactionId ?? 'No disponible'],
      ['Total pagado', money(p.total)],
    ]);
    for (const l of p.lines) {
      pdfFieldTable(doc, [
        ['Servicio', l.service],
        ['Fecha y hora', l.startAt ? `${localText(l.startAt)} a ${localText(l.endAt).slice(11)}` : 'Sin horario'],
        ['Lugar', l.laboratory],
        ['Estado', l.stateLabel],
        ['Precio', money(l.price)],
      ]);
    }
    pdfNote(doc, 'Pago de demostración académica: no se realizó ningún cargo real. Los servicios no se cancelan ni se reembolsan y no se cobran otra vez en caja. Registre su llegada en recepción con una identificación oficial, de 15 minutos antes a 15 minutos después de la hora de cada servicio.');
  });
  res.setHeader('Content-Type', 'application/pdf');
  res.setHeader('Content-Disposition', `attachment; filename="comprobante-${p.folio}.pdf"`);
  res.setHeader('Cache-Control', 'private, no-store');
  res.send(pdf);
});

// GET /api/services/123/result?patientId=: the simulated result (D-48), only for the person of the booking or the guardian of a linked minor (RN-14, RN-53) xd
servicesRouter.get('/services/:requestId/result', requirePatient, async (req, res) => {
  const requestId = parseIdText(req.params.requestId);
  const patientId = querySubject(req);
  if (config.useMocks) return res.json(mocks.result(patientId, requestId));
  const [rows] = await execProc<Record<string, unknown>>(PROC_PATIENT_SERVICE_RESULT, {
    [PARAMS.patientId]: { type: sql.Int, value: patientId },
    [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId },
    id_solicitud_servicio: { type: sql.Int, value: requestId },
  });
  const r = rows?.[0];
  if (!r) throw new AppError('INTERNAL_ERROR');
  const body: PatientServiceResult = {
    requestId: Number(r.requestId),
    folio: String(r.folio),
    service: String(r.service),
    laboratory: String(r.laboratory),
    technician: strOrNull(r.technician),
    startAt: isoOrNull(r.startAt),
    endAt: isoOrNull(r.endAt),
    arrivedAt: isoOrNull(r.arrivedAt),
    generatedAt: iso(r.generatedAt),
    version: Number(r.version),
    summary: strOrNull(r.summary),
    isSimulated: Boolean(r.isSimulated),
    reportReference: strOrNull(r.reportReference),
    chartData: strOrNull(r.chartData),
  };
  res.json(body);
});
servicesRouter.use(onBadPathEncoding);
