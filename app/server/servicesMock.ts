// Owner: server/DB team (project owner), carril servicios-a. Changes through a reviewed PR. xd
// In-memory services for USE_MOCKS=true (M6 online purchase and reads; reception check-in): the same rules as 019_servicios.sql in a reduced form.
// Fictional data; the real behavior is proved in espanol/DB/pruebas/prueba_servicios.sql, not here. xd
import type {
  ArrivalRegistryItem, OnlineServiceItem, PatientServiceItem, PatientServicePurchase, PatientServiceResult, PurchaseServicesRequest, PurchaseServicesResponse,
  ServiceCheckInRequest, ServiceCheckInResponse, ServiceSlot, ServiceTechnicianItem, StaffServiceTodayItem,
} from '../shared/contract.js';
import { AppError } from './errors.js';
import * as mocks from './mocks.js';
import { toOffsetIso } from './time.js';

const OFFSET_MS = 6 * 3_600_000; // America/Mexico_City, fixed UTC-6 (fn_hora_local) xd
const HALF_HOUR = 30 * 60_000;

const CATALOG: OnlineServiceItem[] = [
  { serviceId: 1, name: 'Química sanguínea', description: 'Glucosa, urea, creatinina y colesterol.', price: 320, scope: 'general', specialtyId: null, area: 'Servicios generales', laboratory: 'Laboratorio de Servicios generales' },
  { serviceId: 2, name: 'Electrocardiograma', description: 'Registro de la actividad eléctrica del corazón.', price: 450, scope: 'specialty', specialtyId: 2, area: 'Cardiología', laboratory: 'Laboratorio de Cardiología' },
  { serviceId: 3, name: 'Vacunación infantil', description: 'Aplicación del esquema de vacunación.', price: 400, scope: 'specialty', specialtyId: 7, area: 'Pediatría', laboratory: 'Laboratorio de Pediatría' },
];

interface MockRequest extends PatientServiceItem {
  patientId: number;
  laboratorySpecialtyId: number | null;
  /** The document reception verified at the check-in (D-128) */
  documentType?: 'ine' | 'passport' | 'other';
}
interface StoredPurchase {
  key: string;
  hash: string;
  response: PurchaseServicesResponse;
}

let requests: MockRequest[] = [];
let purchases: StoredPurchase[] = [];
let nextRequest = 1;
let nextFolio = 900;

export function resetServicesMock(): void {
  technicians = seedTechnicians();
  requests = [];
  purchases = [];
  nextRequest = 1;
  nextFolio = 900;
}

export const listOnlineServices = (): OnlineServiceItem[] => CATALOG.map((c) => ({ ...c }));

// One catalog for every simulated service route: reception's registration and the cashier's collection read their ids, names, laboratories and prices here too (R1) xd
export const findCatalogService = (serviceId: number): OnlineServiceItem | undefined => CATALOG.find((c) => c.serviceId === serviceId);

// Local midnight (UTC instant) of a YYYY-MM-DD date xd
const localMidnight = (date: string) => new Date(Date.parse(`${date}T00:00:00Z`) + OFFSET_MS);
const localMinutes = (d: Date) => {
  const l = new Date(d.getTime() - OFFSET_MS);
  return l.getUTCHours() * 60 + l.getUTCMinutes();
};
// Shift of a one-hour service start: morning [07:00, 14:00), afternoon [14:00, 21:00), night [21:00, 07:00); null when it spans two (P-24) xd
function shiftOf(start: Date): { id: number; name: string } | null {
  const m = localMinutes(start);
  if (m >= 420 && m + 60 <= 840) return { id: 1, name: 'Matutino' };
  if (m >= 840 && m + 60 <= 1260) return { id: 2, name: 'Vespertino' };
  const m2 = m < 420 ? m + 1440 : m;
  if (m2 >= 1260 && m2 + 60 <= 1860) return { id: 3, name: 'Nocturno' };
  return null;
}
const firstStart = (now: Date) => new Date((Math.floor(now.getTime() / HALF_HOUR) + 1) * HALF_HOUR);
// D-74, as fn_limite_tres_meses: the last bookable day is the local date three months ahead, clamped to the end of that month (Nov 30 -> Feb 28),
// and the limit is the local midnight after it (review 2026-12-06: the overflow of Date.UTC gave Mar 3 instead of Mar 1) xd
export function threeMonthLimit(now: Date): Date {
  const l = new Date(now.getTime() - OFFSET_MS);
  const y = l.getUTCFullYear(), m = l.getUTCMonth() + 3;
  const daysInTarget = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
  const last = Date.UTC(y, m, Math.min(l.getUTCDate(), daysInTarget));
  return new Date(last + 86_400_000 + OFFSET_MS);
}

export function listSlots(date: string, now = new Date()): ServiceSlot[] {
  const out: ServiceSlot[] = [];
  const base = localMidnight(date).getTime();
  for (let k = 0; k < 48; k++) {
    const start = new Date(base + k * HALF_HOUR);
    const shift = shiftOf(start);
    if (!shift || start < firstStart(now) || start >= threeMonthLimit(now)) continue;
    out.push({ startAt: toOffsetIso(start), endAt: toOffsetIso(new Date(start.getTime() + 3_600_000)), shiftId: shift.id, shift: shift.name });
  }
  return out;
}

export function purchase(patientId: number, body: PurchaseServicesRequest, key: string, now = new Date()): PurchaseServicesResponse {
  const hash = JSON.stringify([patientId, body.expectedTotal, [...body.lines].map((l) => [l.serviceId, l.specialtyId ?? null, Date.parse(l.startAt)]).sort()]);
  const stored = purchases.find((p) => p.key === key);
  if (stored) {
    if (stored.hash !== hash) throw new AppError('ONLINE_SERVICE_KEY_REUSED');
    return { ...stored.response, alreadyProcessed: true };
  }
  const lines = body.lines.map((l) => {
    const item = CATALOG.find((c) => c.serviceId === l.serviceId && (c.specialtyId ?? null) === (l.specialtyId ?? null));
    if (!item) throw new AppError('ONLINE_SERVICE_NOT_BOOKABLE');
    const start = new Date(l.startAt);
    const shift = shiftOf(start);
    if (!shift || start < firstStart(now) || start >= threeMonthLimit(now)) throw new AppError('ONLINE_SERVICE_START_INVALID');
    return { item, start, shift };
  });
  const folio = `SRV-${new Date(now.getTime() - OFFSET_MS).getUTCFullYear()}-${String(nextFolio++).padStart(6, '0')}`;
  const paidAt = toOffsetIso(now);
  const total = lines.reduce((s, l) => s + l.item.price, 0);
  // Review 2026-12-06: the live price is compared with the total the screen showed, as the database does (51028) xd
  if (Math.round(total * 100) !== Math.round(body.expectedTotal * 100)) throw new AppError('SALE_TOTAL_CHANGED');
  const transactionId = `SIM-SRV-${key.replace(/-/g, '')}`;
  const out: PurchaseServicesResponse = { outcome: 'matched', folio, paidAt, total, transactionId, alreadyProcessed: false, lines: [] };
  for (const l of lines) {
    const row: MockRequest = {
      patientId, laboratorySpecialtyId: l.item.specialtyId, requestId: nextRequest++, folio, service: l.item.name, laboratory: l.item.laboratory,
      startAt: toOffsetIso(l.start), endAt: toOffsetIso(new Date(l.start.getTime() + 3_600_000)), shift: l.shift.name, state: 'to_perform', stateLabel: 'Por realizar',
      collectionOverdue: false, technician: null, arrivedAt: null, outcomeAt: null, paid: true, paymentChannel: 'online', paidAt, price: l.item.price,
      bookingChannel: 'online', purchasedAt: paidAt, resultAvailable: false,
    };
    requests.push(row);
    out.lines.push({ requestId: row.requestId, service: row.service, laboratory: row.laboratory, startAt: row.startAt!, endAt: row.endAt!, shift: row.shift, price: row.price });
  }
  purchases.push({ key, hash, response: out });
  return out;
}

const strip = (r: MockRequest): PatientServiceItem => {
  const { patientId: _p, laboratorySpecialtyId: _l, ...rest } = r;
  return { ...rest };
};

export const listPatientServices = (patientId: number): PatientServiceItem[] => requests.filter((r) => r.patientId === patientId).map(strip).reverse();

export function purchaseDetail(folio: string, patientId: number): PatientServicePurchase {
  const rows = requests.filter((r) => r.folio === folio && r.patientId === patientId);
  if (rows.length === 0) throw new AppError('PATIENT_SERVICE_NOT_FOUND');
  const stored = purchases.find((p) => p.response.folio === folio);
  return {
    folio, patientName: 'Paciente Demo', purchasedAt: rows[0].purchasedAt, bookingChannel: rows[0].bookingChannel,
    total: rows.reduce((s, r) => s + r.price, 0), transactionId: stored?.response.transactionId ?? null,
    lines: rows.map((r) => ({ requestId: r.requestId, service: r.service, laboratory: r.laboratory, startAt: r.startAt, endAt: r.endAt, shift: r.shift, state: r.state,
      stateLabel: r.stateLabel, collectionOverdue: r.collectionOverdue, paid: r.paid, paymentChannel: r.paymentChannel, paidAt: r.paidAt, price: r.price })),
  };
}

export function result(patientId: number, requestId: number): PatientServiceResult {
  const r = requests.find((x) => x.requestId === requestId && x.patientId === patientId);
  if (!r) throw new AppError('PATIENT_SERVICE_NOT_FOUND');
  if (r.state !== 'performed') throw new AppError('SERVICE_RESULT_NOT_READY');
  return {
    requestId, folio: r.folio, service: r.service, laboratory: r.laboratory, technician: r.technician, startAt: r.startAt, endAt: r.endAt, arrivedAt: r.arrivedAt,
    generatedAt: r.outcomeAt ?? toOffsetIso(new Date()), version: 1, summary: `Resultado simulado de ${r.service}.`, isSimulated: true, reportReference: null, chartData: null,
  };
}

// ---- Reception (stage 3): today's services and the check-in with a technician of the laboratory (D-84) xd
// Each technician belongs to one laboratory, recorded by reception (D-84); an inactive one is listed by reception but never offered at check-in xd
interface MockTechnician { technicianId: number; name: string; specialtyId: number | null; active: boolean }
const seedTechnicians = (): MockTechnician[] => [
  { technicianId: 56, name: 'Itzel Barragán Toro', specialtyId: null, active: true },
  { technicianId: 49, name: 'Daniel Fierro Lozano', specialtyId: 2, active: true },
  { technicianId: 60, name: 'Beatriz Ocampo Vite', specialtyId: 2, active: false },
];
let technicians: MockTechnician[] = seedTechnicians();

const LABORATORY: Record<number, string> = { 2: 'Laboratorio de Cardiología', 7: 'Laboratorio de Pediatría' };
const laboratoryOf = (specialtyId: number | null) => (specialtyId === null ? 'Laboratorio de Servicios generales' : LABORATORY[specialtyId] ?? 'Laboratorio de Servicios generales');
// Active technicians, optionally of one laboratory (D-84), as vw_tecnicos_laboratorio xd
export const listTechnicians = (laboratory?: string): ServiceTechnicianItem[] =>
  technicians.filter((t) => t.active && (laboratory === undefined || laboratoryOf(t.specialtyId) === laboratory))
    .map((t) => ({ technicianId: t.technicianId, name: t.name, laboratory: laboratoryOf(t.specialtyId) }))
    .sort((a, b) => a.laboratory.localeCompare(b.laboratory) || a.name.localeCompare(b.name));

// Test helper: a paid, to_perform general service of patient 1 starting at the given instant (no grid rule), so the check-in can be tried at any hour xd
export function seedRequestForCheckIn(start: Date, patientId = 1): number {
  const at = toOffsetIso(new Date(start.getTime() - 86_400_000));
  const row: MockRequest = {
    patientId, laboratorySpecialtyId: null, requestId: nextRequest++, folio: `SRV-2026-${String(nextFolio++).padStart(6, '0')}`, service: 'Química sanguínea',
    laboratory: 'Laboratorio de Servicios generales', startAt: toOffsetIso(start), endAt: toOffsetIso(new Date(start.getTime() + 3_600_000)), shift: 'Matutino',
    state: 'to_perform', stateLabel: 'Por realizar', collectionOverdue: false, technician: null, arrivedAt: null, outcomeAt: null, paid: true,
    paymentChannel: 'online', paidAt: at, price: 320, bookingChannel: 'online', purchasedAt: at, resultAvailable: false,
  };
  requests.push(row);
  return row.requestId;
}

// The customer of a request is the patient of the single list (block 5), with the minor and guardian facts that D-128 and the check-in need xd
interface Customer { name: string; isMinor: boolean; guardianId: number | null; guardianName: string | null }
function customerOf(patientId: number, startAt: string | null = null): Customer {
  const c = mocks.findPatientCard(patientId);
  if (!c) return { name: 'Paciente Demo', isMinor: false, guardianId: null, guardianName: null };
  // Like fn_registro_llegadas and usp_detalle_servicio_recepcion: the age is the one on the local date of the service, and an adult shows no guardian xd
  const isMinor = ageOnLocal(c.birthDate, startAt === null ? new Date() : new Date(startAt)) < 18;
  return { name: c.name, isMinor, guardianId: isMinor ? c.guardian?.accountId ?? null : null, guardianName: isMinor ? c.guardian?.name ?? null : null };
}
function ageOnLocal(birthDate: string, now = new Date()): number {
  const [by, bm, bd] = birthDate.split('-').map(Number) as [number, number, number];
  const l = new Date(now.getTime() - OFFSET_MS);
  const y = l.getUTCFullYear(), m = l.getUTCMonth() + 1, d = l.getUTCDate();
  return y - by - (m < bm || (m === bm && d < bd) ? 1 : 0);
}
// The check-in window of D-83: from 15 minutes before the start to 15 minutes after, for a paid service that is still to perform xd
const windowOpenAt = (r: MockRequest, now: Date): boolean => r.state === 'to_perform' && r.paid && r.startAt !== null && Math.abs(now.getTime() - Date.parse(r.startAt)) <= 15 * 60_000;

// The day's services by local start date, as the view does xd
export const listTodayServices = (date: string, now = new Date()): StaffServiceTodayItem[] =>
  requests.filter((r) => r.startAt !== null && toOffsetIso(new Date(r.startAt)).slice(0, 10) === date).map((r) => {
    const c = customerOf(r.patientId, r.startAt);
    return {
      requestId: r.requestId, folio: r.folio, customer: c.name, service: r.service, laboratory: r.laboratory, startAt: r.startAt!, endAt: r.endAt!,
      state: r.state, stateLabel: r.stateLabel, paid: r.paid, arrivedAt: r.arrivedAt, technician: r.technician,
      isMinor: c.isMinor, guardianId: c.guardianId, guardianName: c.guardianName, windowOpen: windowOpenAt(r, now),
    };
  });

// Block 5: the service rows of "Registro de llegada" (D-130), with the columns of vw_registro_llegadas (place is the laboratory, channel the booking channel) xd
export function serviceRegistryRows(now = new Date()): ArrivalRegistryItem[] {
  return requests.filter((r) => r.startAt !== null).map((r) => {
    const c = customerOf(r.patientId, r.startAt);
    const startMs = Date.parse(r.startAt!);
    const windowState: ArrivalRegistryItem['windowState'] = r.arrivedAt ? 'arrived'
      : r.state !== 'to_perform' || !r.paid ? 'not_applicable'
      : now.getTime() < startMs - 15 * 60_000 ? 'before' : now.getTime() <= startMs + 15 * 60_000 ? 'open' : 'closed';
    return {
      kind: 'service', itemId: r.requestId, folio: r.folio, patient: c.name, isMinor: c.isMinor, guardianId: c.guardianId, guardianName: c.guardianName, doctor: null,
      service: r.service, place: r.laboratory, technician: r.technician, startAt: r.startAt!, endAt: r.endAt!, localDate: toOffsetIso(new Date(startMs)).slice(0, 10), shift: r.shift ?? '',
      statusCode: r.state, status: r.stateLabel, paid: r.paid, isFree: false, channel: r.bookingChannel === 'online' ? 'online' : 'reception', arrivedAt: r.arrivedAt, windowState,
    };
  });
}

// D-125: the folios of the patient's services that are still to perform or with the arrival registered (a pending collection or an ended service does not block) xd
export const pendingServiceFolios = (patientId: number): string[] =>
  requests.filter((r) => r.patientId === patientId && (r.state === 'to_perform' || r.state === 'arrival_registered')).sort((a, b) => Date.parse(a.startAt ?? '') - Date.parse(b.startAt ?? '')).map((r) => r.folio);

// D-126: the folios of the services a technician attends right now (arrival registered and the scheduled end not yet reached) xd
export function technicianBlockingFolios(technicianId: number, now = new Date()): string[] {
  const t = technicians.find((x) => x.technicianId === technicianId);
  if (!t) return [];
  return requests.filter((r) => r.state === 'arrival_registered' && r.technician === t.name && r.endAt !== null && now.getTime() < Date.parse(r.endAt)).map((r) => r.folio);
}
export const findTechnician = (technicianId: number): { technicianId: number; name: string; active: boolean } | undefined => {
  const t = technicians.find((x) => x.technicianId === technicianId);
  return t ? { technicianId: t.technicianId, name: t.name, active: t.active } : undefined;
};
export function setTechnicianActive(technicianId: number, active: boolean): void {
  const t = technicians.find((x) => x.technicianId === technicianId);
  if (t) t.active = active;
}
// Every technician of the mock, inactive ones included, for the staff list of reception (kind=technician) xd
export const listAllTechnicians = (): Array<{ technicianId: number; name: string; specialtyId: number | null; laboratory: string; active: boolean }> =>
  technicians.map((t) => ({ technicianId: t.technicianId, name: t.name, specialtyId: t.specialtyId, laboratory: laboratoryOf(t.specialtyId), active: t.active }));

// The administrative detail of one request (never the result, RN-14) xd
export function findServiceRequest(requestId: number): { row: MockRequest; customer: Customer } | undefined {
  const row = requests.find((r) => r.requestId === requestId);
  return row ? { row, customer: customerOf(row.patientId, row.startAt) } : undefined;
}

export function checkIn(requestId: number, body: ServiceCheckInRequest, now = new Date()): ServiceCheckInResponse {
  const r = requests.find((x) => x.requestId === requestId);
  if (!r) throw new AppError('VALIDATION_ERROR');
  if (r.state === 'pending_collection') throw new AppError('SERVICE_CHECKIN_PENDING_COLLECTION');
  if (r.arrivedAt) throw new AppError('SERVICE_CHECKIN_ALREADY_DONE');
  if (r.state !== 'to_perform') throw new AppError('SERVICE_CHECKIN_WRONG_STATE');
  const start = Date.parse(r.startAt!);
  if (now.getTime() < start - 15 * 60_000 || now.getTime() > start + 15 * 60_000) throw new AppError('SERVICE_CHECKIN_OUTSIDE_WINDOW');
  // A minor registers the arrival with the guardian present (D-128; 51015 as the consultation's check-in) xd
  const customer = customerOf(r.patientId, r.startAt);
  if (customer.isMinor && body.guardianId !== customer.guardianId) throw new AppError('CHECKIN_GUARDIAN_REQUIRED');
  const tech = technicians.find((t) => t.technicianId === body.technicianId);
  if (!tech || !tech.active || tech.specialtyId !== r.laboratorySpecialtyId) throw new AppError('SERVICE_TECHNICIAN_INVALID');
  r.documentType = body.documentType;
  r.state = 'arrival_registered';
  r.stateLabel = 'Llegada registrada';
  r.arrivedAt = toOffsetIso(now);
  r.technician = tech.name;
  return { requestId, folio: r.folio, customer: customer.name, service: r.service, laboratory: r.laboratory, technician: tech.name, startAt: r.startAt!, endAt: r.endAt!, arrivedAt: r.arrivedAt };
}

// Block 5: the patients that own a purchase folio (reception's search by SRV folio) xd
export const patientIdsOfFolio = (folio: string): number[] => [...new Set(requests.filter((r) => r.folio === folio).map((r) => r.patientId))];
