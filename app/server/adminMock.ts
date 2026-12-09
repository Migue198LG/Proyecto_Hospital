// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory implementation of the cashier, administrator and doctor-log operations for USE_MOCKS=true (lane L6): fictional data that follows the rules of
// the stored procedures of 011, 012 and 020 closely enough to try the screens and to test the routes. Mock answers do NOT prove the real behavior: the SQL
// side is in espanol/DB/pruebas/ (prueba_catalogos_admin, prueba_ventas_caja, prueba_administracion_lecturas). Never used with a database. xd
import type {
  AccountEventLogItem, AdminMedication, AdminRoom, AdminRoomOccupancyItem, AdminService, AdminSpecialty, AdminStockMovement, AdminStockResult, AppointmentStatusLogItem, CashierBuyer, CashierMedication,
  CashierPrescription, CashierReceipt, CashierReceiptDetail, CashierSaleRequest, CashierSaleResponse, ConsultationHistoryLogItem, DoctorPatientLogItem, Fraction, LogPage,
} from '../shared/contract.js';
import { AppError } from './errors.js';

// ---- State xd

interface MockSale extends CashierReceiptDetail {
  token: string;
  buyerKey: string;
  signature: string;
}

let specialties: AdminSpecialty[] = [];
let services: AdminService[] = [];
let medications: AdminMedication[] = [];
let movements: AdminStockMovement[] = [];
let rooms: AdminRoom[] = [];
let sales: MockSale[] = [];
let nextId = { specialty: 0, service: 0, medication: 0, movement: 0, room: 0, sale: 0 };

const SPECIALTY_NAMES = ['Medicina general', 'Pediatría', 'Ginecología', 'Cardiología', 'Dermatología', 'Neurología', 'Oftalmología', 'Ortopedia', 'Oncología', 'Psiquiatría'];
const SPECIALTY_CODES = ['MGE', 'PED', 'GIN', 'CAR', 'DER', 'NEU', 'OFT', 'ORT', 'ONC', 'PSI'];

export function resetAdminMock(): void {
  specialties = SPECIALTY_NAMES.map((name, i) => ({ specialtyId: i + 1, name, code: SPECIALTY_CODES[i]!, price: 500 + i * 50, active: true, activeDoctors: i === 0 ? 2 : 0 }));
  services = [
    { serviceId: 2, name: 'Análisis de sangre', description: 'Biometría hemática', price: 180, scope: 'general', specialtyIds: [], specialties: null, onlineBookable: true, prescriptionRequired: false, active: true },
    { serviceId: 3, name: 'Electrocardiograma', description: null, price: 320, scope: 'specialty', specialtyIds: [4], specialties: 'Cardiología', onlineBookable: true, prescriptionRequired: false, active: true },
    { serviceId: 4, name: 'Radiografía', description: null, price: 400, scope: 'general', specialtyIds: [], specialties: null, onlineBookable: true, prescriptionRequired: false, active: true },
    { serviceId: 5, name: 'Ultrasonido', description: null, price: 650, scope: 'general', specialtyIds: [], specialties: null, onlineBookable: true, prescriptionRequired: false, active: true },
  ];
  medications = [
    { medicationId: 1, name: 'Paracetamol', presentation: 'Tabletas 500 mg', saleUnit: 'caja', unitPrice: 45.5, stock: 20, fraction: 'VI', prescriptionRequired: false, antibiotic: false, active: true },
    { medicationId: 2, name: 'Amoxicilina', presentation: 'Cápsulas 500 mg', saleUnit: 'caja', unitPrice: 120, stock: 10, fraction: 'IV', prescriptionRequired: true, antibiotic: true, active: true },
    { medicationId: 3, name: 'Loratadina', presentation: 'Tabletas 10 mg', saleUnit: 'caja', unitPrice: 60, stock: 0, fraction: 'V', prescriptionRequired: false, antibiotic: false, active: true },
    { medicationId: 4, name: 'Medicamento retirado', presentation: 'Jarabe', saleUnit: 'frasco', unitPrice: 80, stock: 5, fraction: 'VI', prescriptionRequired: false, antibiotic: false, active: false },
  ];
  movements = [];
  rooms = [
    { roomId: 1, code: '101', name: 'Consultorio 101', floor: 1, active: true, activeBlocks: 3 },
    { roomId: 2, code: '102', name: 'Consultorio 102', floor: 1, active: true, activeBlocks: 0 },
  ];
  sales = [];
  nextId = { specialty: 11, service: 6, medication: 5, movement: 1, room: 3, sale: 1 };
}
resetAdminMock();

const blank = (s: string | null | undefined): boolean => s === null || s === undefined || s.replace(/[ \t\r\n]/g, '') === '';
const clean = (s: string): string => s.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '');

// ---- Specialties (011) xd

export const listSpecialties = (): AdminSpecialty[] => specialties.map((s) => ({ ...s }));

export function createSpecialty(a: { name: string; code: string; price: number }): AdminSpecialty {
  const name = clean(a.name);
  if (name === '' || name.length > 80 || !/^[A-Z]{3}$/.test(a.code) || !(a.price > 0)) throw new AppError('CATALOG_VALIDATION');
  if (name.toLowerCase() === 'servicios generales') throw new AppError('CATALOG_DUPLICATE');
  if (specialties.some((s) => s.name.toLowerCase() === name.toLowerCase() || s.code === a.code)) throw new AppError('CATALOG_DUPLICATE');
  const row: AdminSpecialty = { specialtyId: nextId.specialty++, name, code: a.code, price: a.price, active: true, activeDoctors: 0 };
  specialties.push(row);
  return { ...row };
}

// The code is never an input of an edit (the route never sends it) xd
export function editSpecialty(id: number, a: { name: string | null; price: number | null }): AdminSpecialty {
  const row = specialties.find((s) => s.specialtyId === id);
  if (!row) throw new AppError('CATALOG_NOT_FOUND');
  const name = a.name === null ? null : clean(a.name);
  if (name === '' || (name !== null && name.length > 80) || (a.price !== null && !(a.price > 0))) throw new AppError('CATALOG_VALIDATION');
  if (name !== null) {
    if (name.toLowerCase() === 'servicios generales' || specialties.some((s) => s.specialtyId !== id && s.name.toLowerCase() === name.toLowerCase())) throw new AppError('CATALOG_DUPLICATE');
    row.name = name;
  }
  if (a.price !== null) row.price = a.price;
  return { ...row };
}

export function setSpecialtyActive(id: number, active: boolean): AdminSpecialty {
  const row = specialties.find((s) => s.specialtyId === id);
  if (!row) throw new AppError('CATALOG_NOT_FOUND');
  if (!active && row.active) {
    if (row.activeDoctors > 0 || specialties.filter((s) => s.active).length <= 10) throw new AppError('SPECIALTY_IN_USE');
  }
  row.active = active;
  return { ...row };
}

// ---- Services (011; D-96: one or several specialty links) xd

export const listServices = (): AdminService[] => services.map((s) => ({ ...s, specialtyIds: [...s.specialtyIds] }));

function namesOf(ids: number[]): string | null {
  return ids.length === 0 ? null : ids.map((i) => specialties.find((s) => s.specialtyId === i)?.name ?? '').join(', ');
}

function checkLinks(scope: 'general' | 'specialty', ids: number[] | null): void {
  if (scope === 'general' && ids !== null && ids.length > 0) throw new AppError('SERVICE_RULE');
  if (scope === 'specialty') {
    if (ids === null || ids.length === 0 || ids.length > 50 || new Set(ids).size !== ids.length || ids.some((i) => !Number.isInteger(i) || i < 1 || i > 32767)) throw new AppError('SERVICE_RULE');
    for (const i of ids) {
      const sp = specialties.find((s) => s.specialtyId === i);
      if (!sp) throw new AppError('CATALOG_NOT_FOUND');
      if (!sp.active) throw new AppError('SERVICE_RULE');
    }
  }
}

export function createService(a: { name: string; description: string | null; price: number; scope: 'general' | 'specialty'; ids: number[] | null; onlineBookable: boolean }): AdminService {
  const name = clean(a.name);
  if (name === '' || name.length > 80 || !(a.price > 0) || (a.description !== null && a.description.length > 300)) throw new AppError('CATALOG_VALIDATION');
  checkLinks(a.scope, a.ids);
  if (services.some((s) => s.name.toLowerCase() === name.toLowerCase())) throw new AppError('CATALOG_DUPLICATE');
  const ids = a.scope === 'specialty' ? [...(a.ids ?? [])].sort((x, y) => x - y) : [];
  const row: AdminService = { serviceId: nextId.service++, name, description: blank(a.description) ? null : clean(a.description!), price: a.price, scope: a.scope, specialtyIds: ids, specialties: namesOf(ids), onlineBookable: a.onlineBookable, prescriptionRequired: false, active: true };
  services.push(row);
  return { ...row, specialtyIds: [...ids] };
}

export function editService(id: number, a: { name: string | null; description: string | null; price: number | null; scope: 'general' | 'specialty' | null; ids: number[] | null; onlineBookable: boolean | null; active: boolean | null }): AdminService {
  const row = services.find((s) => s.serviceId === id);
  if (!row) throw new AppError('CATALOG_NOT_FOUND');
  const name = a.name === null ? null : clean(a.name);
  if (name === '' || (name !== null && name.length > 80) || (a.price !== null && !(a.price > 0))) throw new AppError('CATALOG_VALIDATION');
  const scope = a.scope ?? row.scope;
  if (a.scope !== null || a.ids !== null) checkLinks(scope, a.ids ?? (a.scope !== null && a.scope !== row.scope ? null : row.specialtyIds));
  if (name !== null && services.some((s) => s.serviceId !== id && s.name.toLowerCase() === name.toLowerCase())) throw new AppError('CATALOG_DUPLICATE');
  if (a.active === false && row.active && services.filter((s) => s.active).length <= 3) throw new AppError('SERVICE_RULE'); // RN-18 xd
  if (name !== null) row.name = name;
  if (a.description !== null) row.description = blank(a.description) ? null : clean(a.description);
  if (a.price !== null) row.price = a.price;
  if (a.onlineBookable !== null) row.onlineBookable = a.onlineBookable;
  if (a.active !== null) row.active = a.active;
  row.scope = scope;
  if (scope === 'general') row.specialtyIds = [];
  else if (a.ids !== null) row.specialtyIds = [...a.ids].sort((x, y) => x - y);
  row.specialties = namesOf(row.specialtyIds);
  return { ...row, specialtyIds: [...row.specialtyIds] };
}

// ---- Pharmacy (011) xd

export const listMedications = (): AdminMedication[] => medications.map((m) => ({ ...m }));
export const listStockMovements = (medicationId: number | null): AdminStockMovement[] => movements.filter((m) => medicationId === null || m.medicationId === medicationId).map((m) => ({ ...m })).reverse();

const receta = (f: Fraction): boolean => f === 'IV';

export function createMedication(a: { name: string; presentation: string; saleUnit: string; unitPrice: number; fraction: Fraction; antibiotic: boolean }): AdminMedication {
  const name = clean(a.name);
  const presentation = clean(a.presentation);
  const saleUnit = clean(a.saleUnit);
  if (name === '' || presentation === '' || saleUnit === '' || name.length > 120 || presentation.length > 80 || saleUnit.length > 30 || !(a.unitPrice > 0)) throw new AppError('CATALOG_VALIDATION');
  if (!['IV', 'V', 'VI'].includes(a.fraction) || (a.antibiotic && a.fraction !== 'IV')) throw new AppError('MEDICATION_RULE');
  if (medications.some((m) => m.name === name && m.presentation === presentation)) throw new AppError('CATALOG_DUPLICATE');
  const row: AdminMedication = { medicationId: nextId.medication++, name, presentation, saleUnit, unitPrice: a.unitPrice, stock: 0, fraction: a.fraction, prescriptionRequired: receta(a.fraction), antibiotic: a.antibiotic, active: true };
  medications.push(row);
  return { ...row };
}

export function editMedication(id: number, a: { unitPrice: number | null; saleUnit: string | null; fraction: Fraction | null; antibiotic: boolean | null }): AdminMedication {
  const row = medications.find((m) => m.medicationId === id);
  if (!row) throw new AppError('CATALOG_NOT_FOUND');
  const saleUnit = a.saleUnit === null ? null : clean(a.saleUnit);
  if (saleUnit === '' || (saleUnit !== null && saleUnit.length > 30) || (a.unitPrice !== null && !(a.unitPrice > 0))) throw new AppError('CATALOG_VALIDATION');
  const fraction = a.fraction ?? row.fraction;
  const antibiotic = a.antibiotic ?? row.antibiotic;
  if (!['IV', 'V', 'VI'].includes(fraction) || (antibiotic && fraction !== 'IV')) throw new AppError('MEDICATION_RULE');
  if (a.unitPrice !== null) row.unitPrice = a.unitPrice;
  if (saleUnit !== null) row.saleUnit = saleUnit;
  row.fraction = fraction;
  row.antibiotic = antibiotic;
  row.prescriptionRequired = receta(fraction);
  return { ...row };
}

export function setMedicationActive(id: number, active: boolean): AdminMedication {
  const row = medications.find((m) => m.medicationId === id);
  if (!row) throw new AppError('CATALOG_NOT_FOUND');
  row.active = active;
  return { ...row };
}

function applyMovement(id: number, type: 'entry' | 'adjustment', quantity: number, reason: string | null, actor: string): AdminStockResult {
  const row = medications.find((m) => m.medicationId === id);
  if (!row) throw new AppError('CATALOG_NOT_FOUND');
  if (!Number.isInteger(quantity) || (type === 'entry' ? quantity <= 0 : quantity === 0)) throw new AppError('CATALOG_VALIDATION');
  if (reason !== null && reason.length > 300) throw new AppError('CATALOG_VALIDATION');
  if (type === 'adjustment' && blank(reason)) throw new AppError('STOCK_RULE');
  if (row.stock + quantity < 0) throw new AppError('STOCK_RULE');
  if (row.stock + quantity > 2_147_483_647) throw new AppError('CATALOG_VALIDATION');
  row.stock += quantity;
  movements.push({ movementId: nextId.movement++, medicationId: id, medication: row.name, type, quantity, reason: blank(reason) ? null : clean(reason!), creatorType: 'account', actor, createdAt: new Date().toISOString() });
  return { medicationId: id, stock: row.stock };
}
export const stockEntry = (id: number, quantity: number, reason: string | null, actor: string) => applyMovement(id, 'entry', quantity, reason, actor);
export const stockAdjustment = (id: number, quantity: number, reason: string | null, actor: string) => applyMovement(id, 'adjustment', quantity, reason, actor);

// ---- Rooms (011) xd

export const listRooms = (): AdminRoom[] => rooms.map((r) => ({ ...r }));

export function createRoom(a: { code: string; name: string; floor: number | null }): AdminRoom {
  const code = clean(a.code);
  const name = clean(a.name);
  if (code === '' || name === '' || code.length > 10 || name.length > 60) throw new AppError('CATALOG_VALIDATION');
  if (rooms.some((r) => r.code === code || r.name.toLowerCase() === name.toLowerCase())) throw new AppError('CATALOG_DUPLICATE');
  const row: AdminRoom = { roomId: nextId.room++, code, name, floor: a.floor, active: true, activeBlocks: 0 };
  rooms.push(row);
  return { ...row };
}

export function editRoom(id: number, a: { code: string | null; name: string | null; floor: number | null }): AdminRoom {
  const row = rooms.find((r) => r.roomId === id);
  if (!row) throw new AppError('CATALOG_NOT_FOUND');
  const code = a.code === null ? null : clean(a.code);
  const name = a.name === null ? null : clean(a.name);
  if (code === '' || name === '' || (code !== null && code.length > 10) || (name !== null && name.length > 60)) throw new AppError('CATALOG_VALIDATION');
  if ((code !== null && rooms.some((r) => r.roomId !== id && r.code === code)) || (name !== null && rooms.some((r) => r.roomId !== id && r.name.toLowerCase() === name.toLowerCase()))) throw new AppError('CATALOG_DUPLICATE');
  if (code !== null) row.code = code;
  if (name !== null) row.name = name;
  if (a.floor !== null) row.floor = a.floor;
  return { ...row };
}

export function setRoomActive(id: number, active: boolean): AdminRoom {
  const row = rooms.find((r) => r.roomId === id);
  if (!row) throw new AppError('CATALOG_NOT_FOUND');
  if (!active && row.active && row.activeBlocks > 0) throw new AppError('ROOM_IN_USE');
  row.active = active;
  return { ...row };
}

// Occupancy of the rooms (vw_admin_consultorios_ocupacion): one row per schedule block; room 1 has three blocks, as its activeBlocks says, room 2 none xd
export function listRoomOccupancy(roomId: number | null): AdminRoomOccupancyItem[] {
  const all: AdminRoomOccupancyItem[] = [
    { roomId: 1, roomCode: '101', shift: 'Matutino', weekday: 1, blockId: 1, doctorId: 2, doctor: 'Dr. Demo Uno', validFrom: '2026-01-01', validTo: null },
    { roomId: 1, roomCode: '101', shift: 'Matutino', weekday: 2, blockId: 2, doctorId: 2, doctor: 'Dr. Demo Uno', validFrom: '2026-01-01', validTo: null },
    { roomId: 1, roomCode: '101', shift: 'Vespertino', weekday: 1, blockId: 3, doctorId: 3, doctor: 'Dra. Demo Dos', validFrom: '2026-01-01', validTo: null },
  ];
  return all.filter((r) => (roomId === null || r.roomId === roomId) && rooms.some((x) => x.roomId === r.roomId)).sort((a, b) => a.roomCode.localeCompare(b.roomCode) || a.weekday - b.weekday || a.shift.localeCompare(b.shift));
}

// ---- Cashier (012) xd

// The cashier sees only the folio and the medication names, never the instructions (RN-31). Each issued prescription keeps the patient it was written for: a hospital prescription is sold in that patient's name (D-119 point 3, RN-31) xd
const prescriptions = new Map<string, { patientId: number; lines: string[] }>([['RCT-2026-000001', { patientId: 1, lines: ['Amoxicilina 500 mg', 'Paracetamol 500 mg'] }]]);
const patientsForSale = [
  { id: 1, fullName: 'Paciente Demo Adulto', email: 'paciente.demo@correo.demo' },
  { id: 2, fullName: 'Paciente Demo Menor', email: null },
];
const walkIns = [{ id: 1, fullName: 'Cliente Demo Sin Cuenta', phone: '5552001001' }];

// A folio that exists as an issued prescription gives its medication lines; any other folio gives no rows (the route answers PRESCRIPTION_NOT_FOUND) xd
export function findPrescription(folio: string): CashierPrescription | null {
  const found = prescriptions.get(folio);
  return found ? { folio, medications: found.lines.map((name, i) => ({ lineNumber: i + 1, name })) } : null;
}

// The patient a hospital prescription was written for, or undefined when the folio is unknown xd
export const hospitalPrescriptionPatient = (folio: string): number | undefined => prescriptions.get(folio)?.patientId;

// digits: the query as telephone digits, or null (cashier.ts phoneDigits); walk-in customers also match by telephone, which is never returned xd
export function searchBuyers(q: string, digits: string | null = null): CashierBuyer[] {
  const needle = q.toLowerCase();
  const out: CashierBuyer[] = [];
  for (const p of patientsForSale) if (p.fullName.toLowerCase().includes(needle) || (p.email ?? '').toLowerCase().includes(needle)) out.push({ kind: 'patient', id: p.id, fullName: p.fullName, email: p.email });
  for (const w of walkIns) if (w.fullName.toLowerCase().includes(needle) || (digits !== null && w.phone.includes(digits))) out.push({ kind: 'walk_in', id: w.id, fullName: w.fullName, email: null });
  return out;
}

export const listCashierMedications = (): CashierMedication[] =>
  medications.filter((m) => m.active).map((m) => ({ medicationId: m.medicationId, name: m.name, presentation: m.presentation, saleUnit: m.saleUnit, fraction: m.fraction, prescriptionRequired: m.prescriptionRequired, antibiotic: m.antibiotic, unitPrice: m.unitPrice, stock: m.stock }));

const asReceipt = (s: MockSale): CashierReceipt => ({ saleId: s.saleId, folio: s.folio, soldAt: s.soldAt, cashierId: s.cashierId, buyer: s.buyer, buyerKind: s.buyerKind, prescriptionSource: s.prescriptionSource, prescriptionFolio: s.prescriptionFolio, lineCount: s.lineCount, total: s.total, status: s.status });

export function collectSale(a: CashierSaleRequest, cashierId: string): { sale: CashierSaleResponse; created: boolean } {
  const buyers = [a.patientId, a.walkInCustomerId, a.buyerName].filter((x) => x !== undefined).length;
  // A hospital prescription gives the buyer itself, so it takes no buyer field (decision 5); any other sale takes exactly one xd
  const hospitalRx = a.prescriptionSource === 'hospital' && a.prescriptionFolio !== undefined ? prescriptions.get(a.prescriptionFolio) : undefined;
  if (buyers > 1 || (buyers === 0 && a.prescriptionSource !== 'hospital')) throw new AppError('VALIDATION_ERROR');
  if (buyers === 0 && hospitalRx === undefined) throw new AppError('PRESCRIPTION_NOT_FOUND');
  let buyer: string;
  let buyerKind: CashierReceipt['buyerKind'];
  if (buyers === 0) {
    const p = patientsForSale.find((x) => x.id === hospitalRx!.patientId)!;
    buyer = p.fullName;
    buyerKind = 'patient';
  } else if (a.patientId !== undefined) {
    const p = patientsForSale.find((x) => x.id === a.patientId);
    if (!p) throw new AppError('BUYER_NOT_FOUND');
    buyer = p.fullName;
    buyerKind = 'patient';
  } else if (a.walkInCustomerId !== undefined) {
    const w = walkIns.find((x) => x.id === a.walkInCustomerId);
    if (!w) throw new AppError('BUYER_NOT_FOUND');
    buyer = w.fullName;
    buyerKind = 'walk_in';
  } else {
    buyer = clean(a.buyerName!);
    buyerKind = 'name';
  }
  const signature = JSON.stringify([buyerKind, buyer, [...a.lines].sort((x, y) => x.medicationId - y.medicationId), a.prescriptionSource ?? null, a.prescriptionFolio ?? null]);
  const previous = sales.find((s) => s.token === a.collectionToken);
  if (previous) {
    if (previous.signature !== signature || previous.cashierId !== cashierId) throw new AppError('COLLECTION_TOKEN_CONFLICT');
    return { sale: { ...asReceipt(previous), alreadyCollected: true }, created: false };
  }
  // D-119 point 3: a hospital prescription is sold only in the name of its patient (a different patient, a customer without an account or a free name is 51260); xd
  // as in the database, it comes after the token, so a reused token answers COLLECTION_TOKEN_CONFLICT first xd
  if (hospitalRx !== undefined && (buyerKind !== 'patient' || (a.patientId !== undefined && a.patientId !== hospitalRx.patientId))) throw new AppError('PRESCRIPTION_PATIENT_MISMATCH');
  if (new Set(a.lines.map((l) => l.medicationId)).size !== a.lines.length) throw new AppError('VALIDATION_ERROR');
  let total = 0;
  let needsPrescription = false;
  const lines = a.lines.map((l, i) => {
    const m = medications.find((x) => x.medicationId === l.medicationId);
    if (!m || !m.active) throw new AppError('MEDICATION_UNAVAILABLE');
    if (l.quantity > m.stock) throw new AppError('INSUFFICIENT_STOCK');
    if (m.prescriptionRequired) needsPrescription = true;
    const lineTotal = Math.round(l.quantity * m.unitPrice * 100) / 100;
    total = Math.round((total + lineTotal) * 100) / 100;
    return { lineNumber: i + 1, itemKind: 'medication' as const, itemId: m.medicationId, itemName: m.name, presentation: m.presentation, saleUnit: m.saleUnit, quantity: l.quantity, unitPrice: m.unitPrice, lineTotal };
  });
  if (needsPrescription && (a.prescriptionSource === undefined || a.prescriptionConfirmed !== true)) throw new AppError('PRESCRIPTION_VERIFICATION_INVALID');
  if (a.prescriptionSource === 'hospital' && (a.prescriptionFolio === undefined || !prescriptions.has(a.prescriptionFolio))) throw new AppError('PRESCRIPTION_NOT_FOUND');
  if (Math.abs(total - a.expectedTotal) > 0.001) throw new AppError('SALE_TOTAL_CHANGED');
  for (const l of a.lines) medications.find((x) => x.medicationId === l.medicationId)!.stock -= l.quantity;
  const n = nextId.sale++;
  const sale: MockSale = {
    token: a.collectionToken, buyerKey: buyer, signature, saleId: n, folio: `VTA-2026-${String(n).padStart(6, '0')}`, soldAt: new Date().toISOString(), cashierId, buyer, buyerKind,
    prescriptionSource: a.prescriptionSource ?? null, prescriptionFolio: a.prescriptionFolio ?? null, lineCount: lines.length, total, status: 'Cobrada', lines,
  };
  sales.push(sale);
  return { sale: { ...asReceipt(sale), alreadyCollected: false }, created: true };
}

export const listReceipts = (): CashierReceipt[] => [...sales].reverse().map(asReceipt);
export function getReceipt(folio: string): CashierReceiptDetail | null {
  const s = sales.find((x) => x.folio === folio);
  return s ? { ...asReceipt(s), lines: s.lines.map((l) => ({ ...l })) } : null;
}

// ---- Logs (020) xd

// Fixed fictional rows; loggedAt carries the hospital offset so a local date is its first ten characters xd
const statusLog: AppointmentStatusLogItem[] = [
  { logId: 1, loggedAt: '2026-11-02T09:00:00-06:00', folio: 'CIT-2026-000001', previousStatus: 'Sin estatus (cita nueva)', newStatus: 'Agendada pendiente de pago', cost: 500, policy: 'Política general', band: null, refundedAmount: 0, actor: 'Paciente', reason: null },
  { logId: 2, loggedAt: '2026-11-02T09:10:00-06:00', folio: 'CIT-2026-000001', previousStatus: 'Agendada pendiente de pago', newStatus: 'Pagada', cost: 500, policy: 'Política general', band: null, refundedAmount: 0, actor: 'Verificación del pago en línea', reason: null },
  { logId: 3, loggedAt: '2026-11-03T23:59:59-06:00', folio: 'CIT-2026-000001', previousStatus: 'Pagada', newStatus: 'Cancelada por el paciente', cost: 500, policy: 'Política general', band: '50 %', refundedAmount: 250, actor: 'Paciente', reason: 'No puedo asistir' },
  { logId: 4, loggedAt: '2026-11-04T00:00:00-06:00', folio: 'CIT-2026-000002', previousStatus: 'Sin estatus (cita nueva)', newStatus: 'Agendada pendiente de pago', cost: 600, policy: 'Política general', band: null, refundedAmount: 0, actor: 'Paciente', reason: null },
  { logId: 5, loggedAt: '2026-11-05T08:00:00-06:00', folio: 'CIT-2026-000003', previousStatus: 'Sin estatus (cita nueva)', newStatus: 'Agendada pendiente de pago', cost: 750, policy: 'Política general', band: null, refundedAmount: 0, actor: 'Paciente', reason: null },
];
const historyLog: ConsultationHistoryLogItem[] = [
  { logId: 1, loggedAt: '2026-11-03T10:30:00-06:00', username: 'DOC-MGE-00001', role: 'Doctor', ip: '10.20.1.11', folio: 'CIT-2026-000001', doctor: 'Dr. Demo Uno', patient: 'Paciente Demo Adulto', prescriptionFolio: 'RCT-2026-000001', outcome: 'completed', specialty: 'Medicina general', room: '101' },
  { logId: 2, loggedAt: '2026-11-04T11:00:00-06:00', username: null, role: 'Sistema', ip: null, folio: 'CIT-2026-000002', doctor: 'Dr. Demo Uno', patient: 'Paciente Demo Menor', prescriptionFolio: null, outcome: 'no_show', specialty: 'Medicina general', room: '101' },
  { logId: 3, loggedAt: '2026-11-05T12:00:00-06:00', username: 'DOC-MGE-00001', role: 'Doctor', ip: '10.20.1.11', folio: 'CIT-2026-000003', doctor: 'Dr. Demo Uno', patient: 'Paciente Demo Adulto', prescriptionFolio: null, outcome: 'incomplete', specialty: 'Medicina general', room: '101' },
];
const doctorLog: Array<DoctorPatientLogItem & { patientId: number; doctorIdentifier: string }> = [
  { logId: 1, loggedAt: '2026-11-02T09:00:00-06:00', folio: 'CIT-2026-000001', appointmentAt: '2026-11-03T10:00:00-06:00', status: 'Agendada pendiente de pago', doctor: 'Dr. Demo Uno', specialty: 'Medicina general', cost: 500, patient: 'Paciente Demo Adulto', diagnosis: null, patientId: 1, doctorIdentifier: 'DOC-MGE-00001' },
  { logId: 2, loggedAt: '2026-11-03T10:45:00-06:00', folio: 'CIT-2026-000001', appointmentAt: '2026-11-03T10:00:00-06:00', status: 'Atendida', doctor: 'Dr. Demo Uno', specialty: 'Medicina general', cost: 500, patient: 'Paciente Demo Adulto', diagnosis: 'Infección viral de vías respiratorias altas', patientId: 1, doctorIdentifier: 'DOC-MGE-00001' },
  { logId: 3, loggedAt: '2026-11-05T12:30:00-06:00', folio: 'CIT-2026-000003', appointmentAt: '2026-11-05T12:00:00-06:00', status: 'Atención incompleta', doctor: 'Dr. Demo Uno', specialty: 'Medicina general', cost: 500, patient: 'Paciente Demo Adulto', diagnosis: null, patientId: 1, doctorIdentifier: 'DOC-MGE-00001' },
  { logId: 4, loggedAt: '2026-11-04T11:00:00-06:00', folio: 'CIT-2026-000002', appointmentAt: '2026-11-04T09:00:00-06:00', status: 'Paciente ausente', doctor: 'Dr. Demo Uno', specialty: 'Medicina general', cost: 500, patient: 'Paciente Demo Menor', diagnosis: null, patientId: 2, doctorIdentifier: 'DOC-MGE-00001' },
];

export interface LogFilters {
  from: string | null;
  to: string | null;
  folio: string | null;
  page: number;
  pageSize: number;
}

function checkFilters(f: LogFilters): void {
  const inRange = (d: string | null) => d === null || (d >= '2000-01-01' && d <= '2999-12-31');
  if (!inRange(f.from) || !inRange(f.to) || (f.from !== null && f.to !== null && f.to < f.from)) throw new AppError('PERIOD_INVALID');
  if (f.page < 1 || f.page > 1_000_000 || f.pageSize < 1 || f.pageSize > 100) throw new AppError('READ_FILTER_INVALID');
  if (f.folio !== null && !/^CIT-\d{4}-\d{6}$/.test(f.folio)) throw new AppError('READ_FILTER_INVALID');
}

function pageOf<T extends { loggedAt: string; logId: number }>(rows: T[], f: LogFilters): LogPage<T> {
  const hit = rows
    .filter((r) => (f.from === null || r.loggedAt.slice(0, 10) >= f.from) && (f.to === null || r.loggedAt.slice(0, 10) <= f.to) && (f.folio === null || (r as unknown as { folio: string }).folio === f.folio))
    .sort((a, b) => Date.parse(b.loggedAt) - Date.parse(a.loggedAt) || b.logId - a.logId);
  return { total: hit.length, page: f.page, pageSize: f.pageSize, items: hit.slice((f.page - 1) * f.pageSize, f.page * f.pageSize) };
}

export function appointmentStatusLog(f: LogFilters): LogPage<AppointmentStatusLogItem> {
  checkFilters(f);
  return pageOf(statusLog, f);
}
export function consultationHistoryLog(f: LogFilters): LogPage<ConsultationHistoryLogItem> {
  checkFilters(f);
  return pageOf(historyLog, f);
}

// The doctor of the session sees only the appointments they hold with the asked patient (id or exact full name); nobody else's rows, no rows for a stranger xd
export function doctorPatientLog(doctorIdentifier: string, q: { patientId: number | null; name: string | null }, page: number, pageSize: number): LogPage<DoctorPatientLogItem> {
  if (doctorIdentifier !== 'DOC-MGE-00001') throw new AppError('SESSION_INVALID');
  checkFilters({ from: null, to: null, folio: null, page, pageSize });
  const name = q.name === null ? null : clean(q.name).toLowerCase();
  if ((q.patientId === null) === (name === null) || (name !== null && (name.length < 3 || name.length > 200))) throw new AppError('READ_FILTER_INVALID');
  const hit = doctorLog
    .filter((r) => r.doctorIdentifier === doctorIdentifier && (q.patientId !== null ? r.patientId === q.patientId : r.patient.toLowerCase() === name))
    .sort((a, b) => Date.parse(b.loggedAt) - Date.parse(a.loggedAt) || b.logId - a.logId)
    .map(({ patientId: _p, doctorIdentifier: _d, ...row }) => row);
  return { total: hit.length, page, pageSize, items: hit.slice((page - 1) * pageSize, page * pageSize) };
}

// ---- Account-event log (block 6; usp_listar_bitacora_eventos_cuenta) xd

export type AccountEventRow = Omit<AccountEventLogItem, 'eventLabel' | 'subjectRoleLabel' | 'actorTypeLabel'>;
// Fixed fictional rows. The failed sign-in has NO subject and carries no typed text: the text the person typed is never exposed (spec 1.5). eventType is open text xd
const accountEvents: AccountEventRow[] = [
  { logId: 1, loggedAt: '2026-11-02T09:00:00-06:00', eventType: 'account_created', subjectAccount: 'REC-00004', subjectRole: 'receptionist', subjectName: 'Recepcionista Demo Cuatro', previousValue: null, newValue: null, actorType: 'administrator', actor: 'ADM-00001', ip: '10.20.1.5', reason: null },
  { logId: 2, loggedAt: '2026-11-02T09:00:01-06:00', eventType: 'identifier_issued', subjectAccount: 'REC-00004', subjectRole: 'receptionist', subjectName: 'Recepcionista Demo Cuatro', previousValue: null, newValue: 'REC-00004', actorType: 'administrator', actor: 'ADM-00001', ip: '10.20.1.5', reason: null },
  { logId: 3, loggedAt: '2026-11-10T10:00:00-06:00', eventType: 'deactivated', subjectAccount: 'REC-00003', subjectRole: 'receptionist', subjectName: 'Recepcionista Demo Tres', previousValue: '1', newValue: '0', actorType: 'administrator', actor: 'ADM-00001', ip: '10.20.1.5', reason: 'Baja del personal' },
  { logId: 4, loggedAt: '2026-11-12T11:30:00-06:00', eventType: 'reactivated', subjectAccount: 'REC-00003', subjectRole: 'receptionist', subjectName: 'Recepcionista Demo Tres', previousValue: '0', newValue: '1', actorType: 'administrator', actor: 'ADM-00001', ip: '10.20.1.5', reason: 'Regresa de licencia' },
  { logId: 5, loggedAt: '2026-11-15T08:15:00-06:00', eventType: 'login_failed', subjectAccount: null, subjectRole: null, subjectName: null, previousValue: null, newValue: null, actorType: 'system', actor: null, ip: '203.0.113.9', reason: null },
  { logId: 6, loggedAt: '2026-11-16T09:00:00-06:00', eventType: 'password_changed', subjectAccount: 'CAJ-00001', subjectRole: 'cashier', subjectName: 'Cajero Demo Uno', previousValue: null, newValue: null, actorType: 'cashier', actor: 'CAJ-00001', ip: '10.20.1.8', reason: null },
  { logId: 7, loggedAt: '2026-11-20T12:00:00-06:00', eventType: 'record_registered', subjectAccount: null, subjectRole: null, subjectName: 'Técnico Demo Uno', previousValue: null, newValue: null, actorType: 'receptionist', actor: 'REC-00001', ip: '10.20.1.4', reason: null },
  { logId: 8, loggedAt: '2026-11-21T12:00:00-06:00', eventType: 'attends_minors_set', subjectAccount: 'DOC-MGE-00001', subjectRole: 'doctor', subjectName: 'Dr. Demo Uno', previousValue: '0', newValue: '1', actorType: 'receptionist', actor: 'REC-00001', ip: '10.20.1.4', reason: null },
];

export interface AccountEventFilters { from: string | null; to: string | null; type: string | null; account: string | null; page: number; pageSize: number }

// Same checks and order as the procedure: period (51180), then the filters and the page (51181); the account is the exact identifier or the exact login e-mail xd
export function accountEventLog(f: AccountEventFilters): LogPage<AccountEventRow> {
  checkFilters({ from: f.from, to: f.to, folio: null, page: f.page, pageSize: f.pageSize });
  if (f.type !== null && !/^[a-z_]{1,32}$/.test(f.type)) throw new AppError('READ_FILTER_INVALID');
  const account = f.account === null ? null : clean(f.account);
  if (account !== null && account.length > 254) throw new AppError('READ_FILTER_INVALID');
  const needle = account === null || account === '' ? null : account.toLowerCase();
  const hit = accountEvents
    .filter((r) => (f.from === null || r.loggedAt.slice(0, 10) >= f.from) && (f.to === null || r.loggedAt.slice(0, 10) <= f.to) && (f.type === null || r.eventType === f.type)
      && (needle === null || (r.subjectAccount ?? '').toLowerCase() === needle))
    .sort((a, b) => Date.parse(b.loggedAt) - Date.parse(a.loggedAt) || b.logId - a.logId);
  return { total: hit.length, page: f.page, pageSize: f.pageSize, items: hit.slice((f.page - 1) * f.pageSize, f.page * f.pageSize).map((r) => ({ ...r })) };
}
