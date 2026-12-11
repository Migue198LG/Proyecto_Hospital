// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Cashier routes (lane L6, SPEC-015 priority 3): prescription lookup by folio, buyer search, medications with stock, the sale and the receipts. Mounted under
// /api/staff behind the hospital network check of app.ts (RNF-03, D-41); each route runs session and role cashier before reading anything. Paths are
// /api/staff/cashier/* (a deviation from the planned prefix, recorded in SPEC-015). The actor of every procedure is the session's institutional identifier
// (D-87), never a value of the request. xd
import { Router } from 'express';
import type { Request } from 'express';
import type { CashierBuyer, CashierMedication, CashierPrescription, CashierReceipt, CashierReceiptDetail, CashierReceiptLine, CashierSaleRequest, CashierSaleResponse } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { execProc, getPool, sql } from '../db.js';
import {
  PROC_CASHIER_COLLECT_SALE, PROC_CASHIER_FIND_PRESCRIPTION, FN_CASHIER_CUSTOMER_SEARCH, VIEW_CASHIER_PATIENT_SEARCH, VIEW_CASHIER_RECEIPT_LINES, VIEW_CASHIER_RECEIPTS, VIEW_CASHIER_STOCK,
} from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../adminMock.js';
import { toOffsetIso } from '../time.js';
import { isId, onBadPathEncoding } from './catalog.js';

export const cashierRouter = Router();

function cashierIdentifier(req: Request): string {
  const id = req.actor?.identifier;
  if (!id) throw new AppError('SESSION_INVALID');
  return id;
}

const TOKEN = /^[-A-Za-z0-9_]{1,40}$/;
const PRESCRIPTION_FOLIO = /^[-A-Za-z0-9]{1,20}$/;
const RECEIPT_FOLIO = /^VTA-\d{4}-\d{6}$/;
const MAX_QUANTITY = 2_147_483_647;

function bodyOf(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) throw new AppError('VALIDATION_ERROR');
  return value as Record<string, unknown>;
}

// Money with at most two decimals, greater than zero and inside decimal(12,2) xd
function isMoney(value: unknown): value is number {
  return typeof value === 'number' && Number.isFinite(value) && value > 0 && value < 1e10 && Math.abs(value * 100 - Math.round(value * 100)) < 1e-6;
}

function optionalFlag(value: unknown): boolean | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== 'boolean') throw new AppError('VALIDATION_ERROR');
  return value;
}

const SALE_KEYS = new Set(['collectionToken', 'expectedTotal', 'patientId', 'walkInCustomerId', 'buyerName', 'lines', 'prescriptionSource', 'prescriptionFolio', 'prescriptionConfirmed', 'antibioticRecorded']);

// Strict body: unknown fields are rejected; exactly one buyer, except a hospital prescription, which gives the buyer itself (D-119 point 3) and so takes none or the prescription's patient; 1 to 50 lines of { medicationId, quantity }, no repeated medication xd
export function parseSaleBody(raw: unknown): CashierSaleRequest {
  const b = bodyOf(raw);
  if (Object.keys(b).some((k) => !SALE_KEYS.has(k))) throw new AppError('VALIDATION_ERROR');
  if (typeof b.collectionToken !== 'string' || !TOKEN.test(b.collectionToken) || !isMoney(b.expectedTotal)) throw new AppError('VALIDATION_ERROR');
  const buyers = [b.patientId, b.walkInCustomerId, b.buyerName].filter((x) => x !== undefined);
  const hospitalPrescription = b.prescriptionSource === 'hospital' && b.prescriptionFolio !== undefined;
  if (buyers.length > 1 || (buyers.length === 0 && !hospitalPrescription)) throw new AppError('VALIDATION_ERROR');
  if (b.patientId !== undefined && !isId(b.patientId)) throw new AppError('VALIDATION_ERROR');
  if (b.walkInCustomerId !== undefined && !isId(b.walkInCustomerId)) throw new AppError('VALIDATION_ERROR');
  if (b.buyerName !== undefined && (typeof b.buyerName !== 'string' || b.buyerName.trim().length < 1 || b.buyerName.trim().length > 150)) throw new AppError('VALIDATION_ERROR');
  if (!Array.isArray(b.lines) || b.lines.length < 1 || b.lines.length > 50) throw new AppError('VALIDATION_ERROR');
  const lines = b.lines.map((l: unknown) => {
    const o = bodyOf(l);
    const keys = Object.keys(o);
    if (keys.length !== 2 || !keys.includes('medicationId') || !keys.includes('quantity') || !isId(o.medicationId) || !isId(o.quantity, MAX_QUANTITY)) throw new AppError('VALIDATION_ERROR');
    return { medicationId: o.medicationId, quantity: o.quantity };
  });
  if (new Set(lines.map((l) => l.medicationId)).size !== lines.length) throw new AppError('VALIDATION_ERROR');
  if (b.prescriptionSource !== undefined && b.prescriptionSource !== 'hospital' && b.prescriptionSource !== 'external') throw new AppError('VALIDATION_ERROR');
  if (b.prescriptionFolio !== undefined && (typeof b.prescriptionFolio !== 'string' || b.prescriptionFolio.length < 1 || b.prescriptionFolio.length > 20)) throw new AppError('VALIDATION_ERROR');
  const out: CashierSaleRequest = { collectionToken: b.collectionToken, expectedTotal: b.expectedTotal, lines };
  if (b.patientId !== undefined) out.patientId = b.patientId as number;
  if (b.walkInCustomerId !== undefined) out.walkInCustomerId = b.walkInCustomerId as number;
  if (b.buyerName !== undefined) out.buyerName = (b.buyerName as string).trim();
  if (b.prescriptionSource !== undefined) out.prescriptionSource = b.prescriptionSource;
  if (b.prescriptionFolio !== undefined) out.prescriptionFolio = b.prescriptionFolio as string;
  const flags = { prescriptionConfirmed: optionalFlag(b.prescriptionConfirmed), antibioticRecorded: optionalFlag(b.antibioticRecorded) };
  for (const [k, v] of Object.entries(flags)) if (v !== undefined) (out as unknown as Record<string, unknown>)[k] = v;
  return out;
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const textOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));

function toReceipt(r: Record<string, unknown>): CashierReceipt {
  return {
    saleId: Number(r.saleId),
    folio: String(r.folio),
    soldAt: iso(r.soldAt),
    cashierId: String(r.cashierId),
    buyer: String(r.buyer),
    buyerKind: r.buyerKind as CashierReceipt['buyerKind'],
    prescriptionSource: (textOrNull(r.prescriptionSource) as CashierReceipt['prescriptionSource']),
    prescriptionFolio: textOrNull(r.prescriptionFolio),
    lineCount: Number(r.lineCount),
    total: Number(r.total),
    status: String(r.status),
  };
}

// GET /api/staff/cashier/prescriptions/:folio: only the folio and the medication names (RN-31). No row at all means the folio is not an issued
// prescription (PRESCRIPTION_NOT_FOUND); the null row of a prescription without lines is dropped xd
cashierRouter.get('/cashier/prescriptions/:folio', requireStaffRole('cashier'), async (req, res) => {
  const folio = req.params.folio;
  if (typeof folio !== 'string' || !PRESCRIPTION_FOLIO.test(folio)) throw new AppError('VALIDATION_ERROR');
  const identifier = cashierIdentifier(req);
  if (config.useMocks) {
    const found = mock.findPrescription(folio);
    if (!found) throw new AppError('PRESCRIPTION_NOT_FOUND');
    return res.json(found);
  }
  const [rows] = await execProc<{ folio: string; lineNumber: number | null; medicationName: string | null }>(PROC_CASHIER_FIND_PRESCRIPTION, {
    identificador_cajero: { type: sql.VarChar(20), value: identifier },
    folio: { type: sql.VarChar(8000), value: folio },
  });
  if (!rows || rows.length === 0) throw new AppError('PRESCRIPTION_NOT_FOUND');
  const body: CashierPrescription = {
    folio: rows[0]!.folio,
    medications: rows.filter((r) => r.lineNumber !== null && r.medicationName !== null).map((r) => ({ lineNumber: Number(r.lineNumber), name: String(r.medicationName) })),
  };
  res.json(body);
});

// A query that is only a telephone (digits with spaces, dashes, dots, parentheses or a leading +) also searches walk-in customers by telephone xd
export function phoneDigits(text: string): string | null {
  if (!/^\+?[\d\s().-]+$/.test(text)) return null;
  const digits = text.replace(/\D/g, '');
  return digits.length >= 4 && digits.length <= 15 ? digits : null;
}

// GET /api/staff/cashier/buyers?q= (2 to 100 characters): patients by name or e-mail and walk-in customers by name or telephone (D-119 point 1); xd
// at most 20 each. The telephone only filters and is never returned xd
export function buyerQuery(req: Request): string {
  const q = req.query.q;
  if (typeof q !== 'string' || q.trim().length < 2 || q.trim().length > 100) throw new AppError('VALIDATION_ERROR');
  return q.trim();
}

// Patients by name or e-mail and walk-in customers by name or telephone, at most 20 each; caja and recepción share it
export async function findBuyers(text: string): Promise<CashierBuyer[]> {
  if (config.useMocks) return mock.searchBuyers(text, phoneDigits(text));
  const pattern = `%${text.replace(/[\\%_[]/g, (c) => `\\${c}`)}%`;
  const pool = await getPool();
  const patients = await pool.request().input('q', sql.NVarChar(300), pattern).query(
    `SELECT TOP (20) patientId, fullName, email FROM ${VIEW_CASHIER_PATIENT_SEARCH} WHERE fullName LIKE @q ESCAPE '\\' OR email LIKE @q ESCAPE '\\' ORDER BY fullName, patientId`,
  );
  const customers = await pool.request().input('q', sql.NVarChar(300), pattern).input('digits', sql.VarChar(15), phoneDigits(text)).query(
    `SELECT customerId, fullName FROM dbo.${FN_CASHIER_CUSTOMER_SEARCH}(@q, @digits) ORDER BY fullName, customerId`,
  );
  const body: CashierBuyer[] = [
    ...patients.recordset.map((r): CashierBuyer => ({ kind: 'patient', id: Number(r.patientId), fullName: String(r.fullName), email: textOrNull(r.email) })),
    ...customers.recordset.map((r): CashierBuyer => ({ kind: 'walk_in', id: Number(r.customerId), fullName: String(r.fullName), email: null })),
  ];
  return body;
}

cashierRouter.get('/cashier/buyers', requireStaffRole('cashier'), async (req, res) => {
  const text = buyerQuery(req);
  cashierIdentifier(req);
  res.json(await findBuyers(text));
});

// GET /api/staff/reception/buyers?q=: the same search for «Compra de servicios», so reception finds the person by name instead of asking for a number
cashierRouter.get('/reception/buyers', requireStaffRole('receptionist'), async (req, res) => {
  res.json(await findBuyers(buyerQuery(req)));
});

// GET /api/staff/cashier/medications: active medications with stock and inventory (UI-K06) xd
cashierRouter.get('/cashier/medications', requireStaffRole('cashier'), async (req, res) => {
  cashierIdentifier(req);
  if (config.useMocks) return res.json(mock.listCashierMedications());
  const result = await (await getPool())
    .request()
    .query(`SELECT medicationId, name, presentation, saleUnit, fraction, prescriptionRequired, antibiotic, unitPrice, stock FROM ${VIEW_CASHIER_STOCK} ORDER BY name, medicationId`);
  const body: CashierMedication[] = result.recordset.map((r) => ({
    medicationId: Number(r.medicationId),
    name: String(r.name),
    presentation: String(r.presentation),
    saleUnit: String(r.saleUnit),
    fraction: String(r.fraction),
    prescriptionRequired: Boolean(r.prescriptionRequired),
    antibiotic: Boolean(r.antibiotic),
    unitPrice: Number(r.unitPrice),
    stock: Number(r.stock),
  }));
  res.json(body);
});

// POST /api/staff/cashier/sales: atomic and idempotent by collectionToken. 201 the first time, 200 with alreadyCollected true for the same token and the
// same sale; the same token with another sale is 409 COLLECTION_TOKEN_CONFLICT. expectedTotal is the total the screen showed xd
cashierRouter.post('/cashier/sales', requireStaffRole('cashier'), async (req, res) => {
  const input = parseSaleBody(req.body);
  const identifier = cashierIdentifier(req);
  if (config.useMocks) {
    const { sale, created } = mock.collectSale(input, identifier);
    return res.status(created ? 201 : 200).json(sale);
  }
  const [rows] = await execProc<Record<string, unknown>>(PROC_CASHIER_COLLECT_SALE, {
    identificador_cajero: { type: sql.VarChar(20), value: identifier },
    token_cobro: { type: sql.VarChar(8000), value: input.collectionToken },
    id_paciente: { type: sql.Int, value: input.patientId ?? null },
    id_cliente_sin_cuenta: { type: sql.Int, value: input.walkInCustomerId ?? null },
    nombre_cliente: { type: sql.NVarChar(4000), value: input.buyerName ?? null },
    lineas: { type: sql.NVarChar(sql.MAX), value: JSON.stringify(input.lines.map((l) => ({ idMedicamento: l.medicationId, cantidad: l.quantity }))) },
    total_esperado: { type: sql.Decimal(12, 2), value: input.expectedTotal },
    origen_receta: { type: sql.VarChar(8000), value: input.prescriptionSource ?? null },
    folio_receta: { type: sql.VarChar(8000), value: input.prescriptionFolio ?? null },
    receta_confirmada: { type: sql.Bit, value: input.prescriptionConfirmed ?? false },
    registro_antibiotico_anotado: { type: sql.Bit, value: input.antibioticRecorded ?? null },
  });
  const row = rows?.[0];
  if (!row) throw new AppError('INTERNAL_ERROR');
  const body: CashierSaleResponse = { ...toReceipt(row), alreadyCollected: Boolean(row.alreadyCollected) };
  res.status(body.alreadyCollected ? 200 : 201).json(body);
});

// GET /api/staff/cashier/receipts: the latest receipts (UI-K03) xd
cashierRouter.get('/cashier/receipts', requireStaffRole('cashier'), async (req, res) => {
  cashierIdentifier(req);
  if (config.useMocks) return res.json(mock.listReceipts());
  const result = await (await getPool())
    .request()
    .query(
      `SELECT TOP (100) saleId, folio, soldAt, cashierId, buyer, buyerKind, prescriptionSource, prescriptionFolio, lineCount, total, status FROM ${VIEW_CASHIER_RECEIPTS} ORDER BY soldAt DESC, saleId DESC`,
    );
  res.json(result.recordset.map((r) => toReceipt(r)));
});

// GET /api/staff/cashier/receipts/:folio: a receipt with its lines at the frozen prices (UI-K04); no row is SALE_NOT_FOUND xd
cashierRouter.get('/cashier/receipts/:folio', requireStaffRole('cashier'), async (req, res) => {
  const folio = req.params.folio;
  if (typeof folio !== 'string' || !RECEIPT_FOLIO.test(folio)) throw new AppError('VALIDATION_ERROR');
  cashierIdentifier(req);
  if (config.useMocks) {
    const found = mock.getReceipt(folio);
    if (!found) throw new AppError('SALE_NOT_FOUND');
    return res.json(found);
  }
  const pool = await getPool();
  const head = await pool
    .request()
    .input('folio', sql.VarChar(20), folio)
    .query(`SELECT saleId, folio, soldAt, cashierId, buyer, buyerKind, prescriptionSource, prescriptionFolio, lineCount, total, status FROM ${VIEW_CASHIER_RECEIPTS} WHERE folio = @folio`);
  const first = head.recordset[0];
  if (!first) throw new AppError('SALE_NOT_FOUND');
  const lines = await pool
    .request()
    .input('folio', sql.VarChar(20), folio)
    .query(`SELECT lineNumber, itemKind, itemId, itemName, presentation, saleUnit, quantity, unitPrice, lineTotal FROM ${VIEW_CASHIER_RECEIPT_LINES} WHERE folio = @folio ORDER BY lineNumber`);
  const body: CashierReceiptDetail = {
    ...toReceipt(first),
    lines: lines.recordset.map((l): CashierReceiptLine => ({
      lineNumber: Number(l.lineNumber),
      itemKind: l.itemKind,
      itemId: Number(l.itemId),
      itemName: String(l.itemName),
      presentation: textOrNull(l.presentation),
      saleUnit: textOrNull(l.saleUnit),
      quantity: Number(l.quantity),
      unitPrice: Number(l.unitPrice),
      lineTotal: Number(l.lineTotal),
    })),
  };
  res.json(body);
});

cashierRouter.use(onBadPathEncoding);
