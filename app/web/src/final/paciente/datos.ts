// Patient portal data on the real API. It keeps the shapes the pages used with the simulated data (mock.ts, now removed):
// everything is loaded once when a page opens (top-level await), and every change goes to the server and reloads the data.
import type { FreeBenefitItem, HealthProfile, OnlineServiceItem, PatientGender, ServiceRequestState } from '../../../../shared/contract.js';
import { api, ApiClientError } from '../../api.js';
import { cuenta } from './cuenta';
import { dayKey, parseDay } from './fechas';

export const NOW = new Date();
const addH = (isoStr: string, h: number) => new Date(new Date(isoStr).getTime() + h * 3_600_000).toISOString();
const codeOf = (e: unknown): string => (e instanceof ApiClientError ? e.code : 'INTERNAL_ERROR');
const messageOf = (e: unknown): string => (e instanceof Error ? e.message : 'Ocurrió un error inesperado.');

// Appointment statuses, as in dbo.estado_cita (D-86; D-81).
export const STATUS: Record<number, string> = {
  1: 'Agendada pendiente de pago', 2: 'Pagada pendiente por atender', 3: 'Cancelada por falta de pago', 4: 'Cancelada por el paciente',
  5: 'Cancelada por el doctor', 6: 'Atendida', 7: 'No acudió', 8: 'Atención incompleta',
};
const statusNumber = (text: string): number => Number(Object.entries(STATUS).find(([, t]) => t === text)?.[0] ?? 0);

// ---------- Catalog ----------
export type Shift = 'mat' | 'ves' | 'amb';
export type Doctor = { id: string; name: string; shift: Shift; days: number[]; office: string; minors?: boolean };
export type Specialty = { id: string; num: number; name: string; price: number; doctors: Doctor[] };

export const SHIFT_TEXT: Record<Shift, string> = {
  mat: 'Turno matutino (7:00 a. m. a 2:00 p. m.)',
  ves: 'Turno vespertino (2:00 p. m. a 9:00 p. m.)',
  amb: 'Turnos matutino y vespertino (7:00 a. m. a 9:00 p. m.)',
};
const DAY_NUMBER: Record<string, number> = { Domingo: 0, Lunes: 1, Martes: 2, 'Miércoles': 3, Jueves: 4, Viernes: 5, 'Sábado': 6 };
const shiftOf = (text: string): Shift => (/matutino/i.test(text) && /vespertino/i.test(text) ? 'amb' : /vespertino/i.test(text) ? 'ves' : 'mat');

export const SPECIALTIES: Specialty[] = [];
const doctorsById = new Map<string, Doctor>();
export const specialty = (id: string): Specialty =>
  SPECIALTIES.find((e) => e.id === id) ?? { id, num: 0, name: 'Especialidad', price: 0, doctors: [] };
export const doctor = (id: string): Doctor => doctorsById.get(id) ?? { id, name: 'Médico', shift: 'mat', days: [], office: 'por asignar' };
export const specialtyOf = (docId: string): Specialty => SPECIALTIES.find((e) => e.doctors.some((d) => d.id === docId)) ?? specialty('');
const specialtyIdByName = (name: string) => SPECIALTIES.find((e) => e.name === name)?.id ?? '';
const doctorIdByName = (name: string) => [...doctorsById.values()].find((d) => d.name === name)?.id ?? '';

export type ServiceType = { id: string; name: string; desc: string; price: number; area: string; serviceId: number; specialtyId: number | null; lab: string };
export const SERVICE_AREAS: { id: string; name: string }[] = [];
export const SERVICES: ServiceType[] = [];
export const service = (id: string): ServiceType =>
  SERVICES.find((s) => s.id === id) ?? { id, name: 'Servicio', desc: '', price: 0, area: '', serviceId: 0, specialtyId: null, lab: '' };
export const labOf = (svcId: string) => service(svcId).lab;

// ---------- Data of the signed-in account ----------
export type Person = { id: string; first: string; name: string; birth: string; curp: string; gender: string; kind: 'self' | 'minor' | 'adult18'; relation?: string; linkedAt?: string; endedAt?: string };
export type Appointment = {
  folio: string; personId: string; espId: string; docId: string; day: string; start: number; status: number; price: number;
  createdAt: string; ref?: string; paidAt?: string; free?: { caseId?: string; originFolio: string };
  cancelledAt?: string; reason?: string; prescription?: string; caseId?: string;
};
export type Refund = { id: string; folio: string; origin: 'usted' | 'medico' | 'incompleta'; amount: number; pct: number; requestedAt: string; doneAt?: string; caseId?: string };
export type Case = { id: string; folio: string; declaredAt: string; deadline: string; choice?: 'seguimiento' | 'reembolso'; choiceAt?: string; followFolio?: string; by: 'medico' | 'recepcion' | 'sistema'; reason: string };
export type ServiceItem = { svcId: string; day: string; start: number; state: 'por_realizar' | 'llegada' | 'realizado' | 'no_acudio'; technician?: string; result?: string };
export type Purchase = { folio: string; personId: string; items: ServiceItem[]; total: number; paidAt: string; channel: 'en_linea' | 'caja' };
export type Measure = { value: number; src: 'pac' | 'med'; at: string; ctx: string };
export type Allergy = { id: string; name: string; src: 'pac' | 'med'; at: string; ctx: string; active: boolean; reason?: string };
export type Health = { height: Measure[]; weight: Measure[]; allergies: Allergy[]; conditions: { name: string; at: string; ctx: string }[] };

type Store = { email: string; phone: string; gender: string; people: Person[]; appointments: Appointment[]; refunds: Refund[]; cases: Case[]; purchases: Purchase[] };
const store: Store = { email: '', phone: '', gender: '', people: [], appointments: [], refunds: [], cases: [], purchases: [] };

const GENDER_TEXT: Record<PatientGender, string> = { female: 'Femenino', male: 'Masculino', other: 'Otro', undisclosed: 'Prefiero no decir' };
const genderText = (g: PatientGender | null): string => (g ? GENDER_TEXT[g] : 'Sin registrar');
const genderCode = (text: string): PatientGender | null => (Object.entries(GENDER_TEXT).find(([, t]) => t === text)?.[0] as PatientGender | undefined) ?? null;

const minutesOf = (d: Date) => d.getHours() * 60 + d.getMinutes();
const SESSION = 'portal.sesion';

/** Id of the signed-in patient (the own record). */
export let SELF_ID = '';

type RawCatalog = {
  at: number; minorId: number | null; services: OnlineServiceItem[];
  lists: { s: { id: number; name: string; price: number }; all: { id: number; name: string; shift: string; days: string[] }[]; minors: number[] }[];
};
const CATALOG = 'paciente.catalogo';
const CATALOG_MINUTES = 10;

// Specialties, doctors and services change rarely: one read every few minutes is kept for the browser session.
async function readCatalog(minorId: number | undefined): Promise<RawCatalog> {
  try {
    const c = JSON.parse(sessionStorage.getItem(CATALOG) ?? 'null') as RawCatalog | null;
    if (c && c.minorId === (minorId ?? null) && Date.now() - c.at < CATALOG_MINUTES * 60_000) return c;
  } catch { /* read again */ }
  const specialties = await api.specialties();
  const lists = await Promise.all(specialties.map(async (s) => {
    const all = await api.doctors(s.id);
    // D-69: doctors a minor may see; with no minor linked nobody needs the flag.
    const forMinors = minorId === undefined ? [] : await api.doctors(s.id, minorId).catch(() => []);
    return { s: { id: s.id, name: s.name, price: s.price }, all, minors: forMinors.map((d) => d.id) };
  }));
  const c: RawCatalog = { at: Date.now(), minorId: minorId ?? null, services: await api.serviceCatalog(), lists };
  sessionStorage.setItem(CATALOG, JSON.stringify(c));
  return c;
}

async function loadCatalog(minorId: number | undefined): Promise<void> {
  const { lists: raw, services } = await readCatalog(minorId);
  const lists = raw.map((l) => ({ ...l, minors: new Set(l.minors) }));
  SPECIALTIES.length = 0;
  doctorsById.clear();
  for (const { s, all, minors } of lists) {
    const doctors = all.map((d): Doctor => ({
      id: String(d.id), name: d.name, shift: shiftOf(d.shift), days: d.days.map((x) => DAY_NUMBER[x] ?? -1).filter((n) => n >= 0),
      office: 'por asignar', minors: minors.has(d.id),
    }));
    doctors.forEach((d) => doctorsById.set(d.id, d));
    SPECIALTIES.push({ id: s.name === 'Pediatría' ? 'ped' : String(s.id), num: s.id, name: s.name, price: s.price, doctors });
  }
  SERVICES.length = 0;
  SERVICE_AREAS.length = 0;
  for (const x of services) {
    SERVICES.push({ id: `${x.serviceId}-${x.specialtyId ?? 0}`, name: x.name, desc: x.description ?? '', price: x.price, area: x.laboratory, serviceId: x.serviceId, specialtyId: x.specialtyId, lab: x.laboratory });
    if (!SERVICE_AREAS.some((a) => a.id === x.laboratory)) SERVICE_AREAS.push({ id: x.laboratory, name: x.area });
  }
}

const SERVICE_STATE: Record<ServiceRequestState, ServiceItem['state']> = {
  pending_collection: 'por_realizar', to_perform: 'por_realizar', arrival_registered: 'llegada', performed: 'realizado', no_show: 'no_acudio',
};

async function loadPerson(p: Person): Promise<void> {
  const pid = Number(p.id);
  const [appts, refunds, benefits, rx, services] = await Promise.all([
    api.patientAppointments(pid), api.patientRefunds(pid), api.patientFreeBenefits(pid).catch((): FreeBenefitItem[] => []),
    api.patientPrescriptions(pid).catch(() => []), api.patientServices(pid).catch(() => []),
  ]);
  const rxOf = new Map(rx.map((r) => [r.appointmentFolio, r.prescriptionFolio]));
  const freeOf = new Map(benefits.filter((b) => b.freeFolio).map((b) => [b.freeFolio ?? '', b]));
  for (const a of appts) {
    const start = new Date(a.startAt);
    const docId = doctorIdByName(a.doctor);
    const doc = doctorsById.get(docId);
    if (doc && a.room) doc.office = a.room.replace(/^Consultorio\s*/i, '');
    const status = statusNumber(a.status);
    const origin = freeOf.get(a.folio);
    store.appointments.push({
      folio: a.folio, personId: p.id, espId: specialtyIdByName(a.specialty), docId, day: dayKey(start), start: minutesOf(start), status,
      price: origin ? 0 : a.price, createdAt: a.paymentDeadline ? addH(a.paymentDeadline, -8) : addH(a.startAt, -72),
      ref: a.paymentReference ?? undefined, prescription: rxOf.get(a.folio), caseId: status === 8 ? a.folio : undefined,
      free: origin ? { caseId: origin.reason === 'incomplete_consultation' ? origin.folio : undefined, originFolio: origin.folio } : undefined,
    });
  }
  // The list has no payment instant: it comes from the payment detail of each appointment that was paid (D-89).
  const paid = store.appointments.filter((a) => a.personId === p.id && a.price > 0 && [2, 4, 5, 6, 7, 8].includes(a.status));
  await Promise.all(paid.map(async (a) => {
    const d = await api.paymentDetail(a.folio, pid).catch(() => null);
    if (d?.paidAt) a.paidAt = d.paidAt;
  }));
  for (const r of refunds) {
    store.refunds.push({
      id: String(r.refundId), folio: r.folio, amount: r.amount, pct: r.percent, requestedAt: r.requestedAt, doneAt: r.executedAt ?? undefined,
      origin: r.origin === 'doctor_cancellation' ? 'medico' : r.origin === 'incomplete_consultation' ? 'incompleta' : 'usted',
      caseId: r.origin === 'incomplete_consultation' ? r.folio : undefined,
    });
  }
  for (const b of benefits.filter((x) => x.reason === 'incomplete_consultation')) {
    store.cases.push({
      id: b.folio, folio: b.folio, declaredAt: b.openedAt, deadline: b.deadline, by: 'medico', reason: 'La consulta no se pudo completar.',
      choice: b.state === 'used' || b.state === 'forfeited' ? 'seguimiento' : b.state === 'refund_chosen' ? 'reembolso' : undefined,
      followFolio: b.freeFolio ?? undefined,
    });
  }
  const byFolio = new Map<string, Purchase>();
  for (const s of services) {
    const svc = SERVICES.find((x) => x.name === s.service && x.lab === s.laboratory);
    const svcId = svc?.id ?? `x-${s.requestId}`;
    if (!svc) SERVICES.push({ id: svcId, name: s.service, desc: '', price: s.price, area: s.laboratory, serviceId: 0, specialtyId: null, lab: s.laboratory });
    const start = s.startAt ? new Date(s.startAt) : new Date(s.purchasedAt);
    const result = s.resultAvailable ? await api.serviceResult(s.requestId, pid).then((r) => r.summary ?? 'Resultado disponible.').catch(() => undefined) : undefined;
    const item: ServiceItem = { svcId, day: dayKey(start), start: minutesOf(start), state: SERVICE_STATE[s.state], technician: s.technician ?? undefined, result };
    const pur = byFolio.get(s.folio) ?? { folio: s.folio, personId: p.id, items: [], total: 0, paidAt: s.paidAt ?? s.purchasedAt, channel: s.bookingChannel === 'online' ? 'en_linea' : 'caja' };
    pur.items.push(item);
    pur.total += s.price;
    byFolio.set(s.folio, pur);
  }
  store.purchases.push(...byFolio.values());
}

/** Loads everything the portal shows; without a patient session it goes to sign-in. */
async function load(): Promise<void> {
  let session;
  try {
    session = await api.session();
  } catch {
    location.replace('../iniciar-sesion.html');
    return new Promise(() => undefined); // the page stops here while the browser leaves
  }
  if (session.role !== 'patient') {
    location.replace('../iniciar-sesion.html');
    return new Promise(() => undefined);
  }
  const own = session.patients.find((p) => p.isOwn) ?? session.patients[0];
  SELF_ID = String(own?.patientId ?? '');
  const minors = await api.minors().catch(() => []);
  const firstMinor = minors.find((m) => m.canBook)?.patientId;
  await loadCatalog(firstMinor);
  const profile = await api.health().catch((): HealthProfile | null => null);
  const saved: unknown = JSON.parse(sessionStorage.getItem(SESSION) ?? 'null');
  const email = typeof saved === 'object' && saved !== null ? Reflect.get(saved, 'email') : undefined;
  Object.assign(store, {
    email: typeof email === 'string' ? email : '', phone: profile?.phone ?? '', gender: genderText(profile?.gender ?? null),
    appointments: [], refunds: [], cases: [], purchases: [],
  });
  const ownName = own?.name ?? session.displayName;
  store.people = [
    { id: SELF_ID, first: ownName.split(' ')[0] ?? ownName, name: ownName, birth: own?.birthDate ?? '', curp: 'No disponible en el portal', gender: store.gender, kind: 'self' },
    ...minors.map((m): Person => ({
      id: String(m.patientId), first: m.names.split(' ')[0] ?? m.names, name: [m.names, m.lastName1, m.lastName2].filter(Boolean).join(' '), birth: m.birthDate,
      curp: m.curp, gender: genderText(m.gender), kind: m.canBook ? 'minor' : 'adult18', relation: m.relationship, linkedAt: m.linkedAt,
    })),
  ];
  cuenta.who = ownName.split(' ').slice(0, 2).join(' ');
  cuenta.hasMinors = store.people.some((p) => p.kind !== 'self');
  await Promise.all(store.people.map(loadPerson));
  store.appointments.sort((a, b) => b.day.localeCompare(a.day) || b.start - a.start);
}

await load();

/** Reloads every list after a change, so the page shows what the database now holds. */
async function refresh(): Promise<void> {
  slotCache.clear();
  await load();
}

/** Nothing to reset: the data live in the database. Kept so the footer link reloads the page. */
export function resetDemo(): void {
  slotCache.clear();
}

export const payBy = (a: Appointment) => addH(a.createdAt, 8);
export const startOf = (a: { day: string; start: number }) => { const d = parseDay(a.day); d.setMinutes(a.start); return d; };
export const hoursBefore = (a: Appointment) => (startOf(a).getTime() - Date.now()) / 3_600_000;

// ---------- Reads ----------
export const ageOf = (p: Pick<Person, 'birth'>) => { const b = parseDay(p.birth); let y = NOW.getFullYear() - b.getFullYear(); if (NOW < new Date(NOW.getFullYear(), b.getMonth(), b.getDate())) y--; return y; };
export async function me() { const s = store; return { person: s.people[0] ?? personById(SELF_ID), email: s.email, phone: s.phone, gender: s.gender }; }
export function peopleNow(): Person[] { return store.people.filter((p) => !p.endedAt); }
export function personById(id: string): Person {
  return store.people.find((p) => p.id === id) ?? { id, first: '', name: 'Paciente', birth: '', curp: '', gender: '', kind: 'self' };
}
export const hasMinors = () => store.people.some((p) => p.kind !== 'self' && !p.endedAt);
export async function appointments() { return [...store.appointments]; }
export function appointmentNow(folio: string) { return store.appointments.find((a) => a.folio === folio) ?? null; }
export async function refunds() { return [...store.refunds]; }
export const refundOf = (folio: string) => store.refunds.find((r) => r.folio === folio) ?? null;
export async function cases() { return [...store.cases]; }
export const caseById = (id: string) => store.cases.find((c) => c.id === id) ?? null;
export async function purchases() { return [...store.purchases]; }
export const purchaseNow = (folio: string) => store.purchases.find((p) => p.folio === folio) ?? null;
export function refundDone(r: Refund): boolean {
  return !!r.doneAt;
}

// ---------- Doctor availability from GET /api/doctors/:id/slots (working schedule minus booked appointments, D-132) ----------
const slotCache = new Map<string, number[]>();
const pending = new Set<string>();
let onSlots: (() => void) | null = null;
/** The page registers its render here: it runs again when slots arrive from the server. */
export function whenSlotsArrive(fn: () => void): void {
  onSlots = fn;
}
function fetchSlots(docId: string, key: string): void {
  const k = `${docId}|${key}`;
  if (slotCache.has(k) || pending.has(k)) return;
  pending.add(k);
  void api.doctorSlots(Number(docId), key).then((l) => l.map((x) => minutesOf(new Date(x.startAt)))).catch(() => [])
    .then((starts) => { slotCache.set(k, starts); pending.delete(k); if (pending.size === 0) onSlots?.(); });
}
/** Starts (minutes) of free 2-hour consultations for a doctor on a day, from 48 hours ahead up to 3 months (D-74). */
export function freeStarts(docId: string, key: string, opts: { minHours?: number; maxMonths?: number } = {}): { starts: number[]; reason: string } {
  const doc = doctor(docId);
  const dt = parseDay(key);
  const min = new Date(Date.now() + (opts.minHours ?? 48) * 3_600_000);
  const max = new Date(NOW); max.setMonth(max.getMonth() + (opts.maxMonths ?? 3));
  const endOfDay = new Date(dt); endOfDay.setHours(23, 59);
  if (endOfDay < min) return { starts: [], reason: 'faltan menos de 48 horas' };
  if (dt > max) return { starts: [], reason: 'más de 3 meses de anticipación' };
  if (doc.days.length && !doc.days.includes(dt.getDay())) return { starts: [], reason: 'el médico no atiende ese día' };
  const cached = slotCache.get(`${docId}|${key}`);
  if (cached === undefined) {
    fetchSlots(docId, key);
    return { starts: [], reason: 'buscando horarios' };
  }
  const starts = cached.filter((t) => { const at = new Date(dt); at.setMinutes(t); return at >= min; });
  return { starts, reason: starts.length ? '' : 'ya no hay lugar' };
}
/** Next day with a free slot; undefined while the days are still being read from the server. */
export function nextFree(docId: string): string | null | undefined {
  const d = new Date(NOW);
  let waiting = false;
  for (let i = 0; i < 92; i++) {
    d.setDate(d.getDate() + 1);
    const k = dayKey(d);
    const inf = freeStarts(docId, k);
    if (inf.starts.length) return k;
    if (inf.reason === 'buscando horarios') {
      waiting = true;
      if (i > 21) break; // read three weeks at a time
    }
  }
  return waiting ? undefined : null;
}

// ---------- Booking and payment ----------
export type BookResult = { ok: true; folio: string } | { ok: false; error: 'horario_ocupado' | 'pendiente_mismo_medico' | 'traslape' | 'falla'; message?: string };
const startAtOf = (day: string, start: number) => `${day}T${String(Math.floor(start / 60)).padStart(2, '0')}:${String(start % 60).padStart(2, '0')}:00-06:00`;

// POST /api/appointments (or the free one of a case, D-80): the server checks the slot again under lock.
export async function book(input: { personId: string; docId: string; day: string; start: number; caseId?: string }): Promise<BookResult> {
  const startAt = startAtOf(input.day, input.start);
  try {
    const folio = input.caseId
      ? (await api.bookFreeOwn(input.caseId, { patientId: Number(input.personId), doctorId: Number(input.docId), startAt })).folio
      : (await api.bookAppointment({ patientId: Number(input.personId), doctorId: Number(input.docId), specialtyId: specialtyOf(input.docId).num, startAt })).folio;
    await refresh();
    return { ok: true, folio };
  } catch (e) {
    const c = codeOf(e);
    if (/SLOT|TAKEN|UNAVAILABLE|OCCUPIED/.test(c)) return { ok: false, error: 'horario_ocupado', message: messageOf(e) };
    if (/PENDING|UNPAID/.test(c)) return { ok: false, error: 'pendiente_mismo_medico', message: messageOf(e) };
    if (/OVERLAP/.test(c)) return { ok: false, error: 'traslape', message: messageOf(e) };
    return { ok: false, error: 'falla', message: messageOf(e) };
  }
}

export type PayResult = { ok: true; paidAt: string } | { ok: false; error: 'rechazado' | 'vencida' | 'sin_respuesta' };
// POST /api/appointments/:folio/payment (simulated, D-38). A rejected payment records nothing (D-138).
export async function payAppointment(folio: string, outcome: 'aprobado' | 'rechazado'): Promise<PayResult> {
  const a = appointmentNow(folio);
  try {
    const r = await api.payAppointment(folio, { patientId: a ? Number(a.personId) : undefined, simulate: outcome === 'rechazado' ? 'declined' : undefined }, crypto.randomUUID());
    if (r.outcome === 'declined') return { ok: false, error: 'rechazado' };
    if (r.outcome === 'late') return { ok: false, error: 'vencida' };
    await refresh();
    return { ok: true, paidAt: r.paidAt ?? new Date().toISOString() };
  } catch (e) {
    return { ok: false, error: /EXPIRED|LATE|NOT_PAYABLE/.test(codeOf(e)) ? 'vencida' : 'sin_respuesta' };
  }
}

// ---------- Cancellation (D-75: 100% from 48 h, 50% from 24 h, 0% under 24 h; unpaid: no refund) ----------
export function refundPct(a: Appointment): number {
  if (a.status !== 2 || a.price === 0) return 0;
  const h = hoursBefore(a);
  return h >= 48 ? 100 : h >= 24 ? 50 : 0;
}
export type CancelResult = { ok: true; refund: Refund | null } | { ok: false; error: 'ya_empezo' | 'no_cancelable' };
export async function cancelAppointment(folio: string): Promise<CancelResult> {
  const a = appointmentNow(folio);
  if (!a) return { ok: false, error: 'no_cancelable' };
  try {
    const r = await api.cancelAppointment(folio, Number(a.personId));
    await refresh();
    const refund = r.refundAmount > 0 ? (refundOf(folio) ?? { id: '', folio, origin: 'usted' as const, amount: r.refundAmount, pct: r.refundPercent, requestedAt: new Date().toISOString() }) : null;
    return { ok: true, refund };
  } catch (e) {
    return { ok: false, error: codeOf(e) === 'CANCEL_AFTER_START' ? 'ya_empezo' : 'no_cancelable' };
  }
}

// ---------- Incomplete consultation (D-57; D-79; D-80) ----------
// The server has no route yet for the patient to choose the refund of an incomplete consultation (D-79): the choice is not recorded.
export async function chooseRefund(caseId: string): Promise<{ ok: boolean }> {
  void caseId;
  return { ok: false };
}

// ---------- Services (D-83: paid when bought, any hour from the next 30-minute slot, up to 3 months) ----------
export type BuyResult = { ok: true; folio: string } | { ok: false; error: 'rechazado' | 'sin_respuesta'; message?: string };
export async function buyServices(personId: string, items: { svcId: string; day: string; start: number }[], outcome: 'aprobado' | 'rechazado'): Promise<BuyResult> {
  const lines = items.map((i) => ({ serviceId: service(i.svcId).serviceId, specialtyId: service(i.svcId).specialtyId, startAt: startAtOf(i.day, i.start) }));
  const expectedTotal = items.reduce((t, i) => t + service(i.svcId).price, 0);
  try {
    const r = await api.purchaseServices({ patientId: Number(personId), lines, expectedTotal, simulate: outcome === 'rechazado' ? 'declined' : undefined }, crypto.randomUUID());
    if (r.outcome === 'declined' || !r.folio) return { ok: false, error: 'rechazado' };
    await refresh();
    return { ok: true, folio: r.folio };
  } catch (e) {
    return { ok: false, error: 'sin_respuesta', message: messageOf(e) };
  }
}
export function firstServiceSlot(): Date { const d = new Date(); d.setSeconds(0, 0); d.setMinutes(Math.floor(d.getMinutes() / 30) * 30 + 30); return d; }

// ---------- Profile and health (D-61; D-64; D-66) ----------
const subject = (personId?: string) => (personId === undefined || personId === SELF_ID ? undefined : Number(personId));
function toHealth(h: HealthProfile, personId: string): Health {
  const ctxPac = personId === SELF_ID ? 'desde Mis datos' : 'desde Mis menores';
  const m = (src: 'self_reported' | 'clinician') => (src === 'self_reported' ? 'pac' : 'med');
  return {
    height: h.measurements.filter((x) => x.heightCm !== null).map((x) => ({ value: x.heightCm ?? 0, src: m(x.source), at: x.recordedAt, ctx: x.source === 'self_reported' ? ctxPac : 'en consulta' })),
    weight: h.measurements.filter((x) => x.weightKg !== null).map((x) => ({ value: x.weightKg ?? 0, src: m(x.source), at: x.recordedAt, ctx: x.source === 'self_reported' ? ctxPac : 'en consulta' })),
    allergies: h.allergies.filter((a) => a.active).map((a) => ({ id: String(a.allergyId), name: a.description, src: m(a.source), at: a.recordedAt, ctx: a.source === 'self_reported' ? ctxPac : 'en consulta', active: a.active })),
    conditions: h.conditions.filter((c) => c.active).map((c) => ({ name: c.description, at: c.recordedAt, ctx: `registrado por ${c.recordedBy}` })),
  };
}
export async function health(personId = SELF_ID): Promise<Health> { return toHealth(await api.health(subject(personId)), personId); }
export async function saveMeasure(kind: 'height' | 'weight', value: number, personId = SELF_ID) {
  await api.reportMeasurement(kind === 'height' ? { heightCm: value } : { weightKg: value }, subject(personId));
}
export async function addAllergy(name: string, personId = SELF_ID) { await api.addAllergy({ description: name }, subject(personId)); }
export async function withdrawAllergy(id: string, reason: string, personId = SELF_ID) { await api.withdrawAllergy(Number(id), { reason }, subject(personId)); }
export async function saveContact(phone: string, gender: string) {
  await api.updateProfile({ phone: phone.trim() || null, gender: genderCode(gender) });
  store.phone = phone;
  store.gender = gender;
}
export async function changeEmail(newEmail: string, current: string): Promise<{ ok: true } | { ok: false; error: 'clave' | 'correo_registrado' }> {
  try {
    await api.changeEmail({ currentPassword: current, newEmail });
  } catch (e) {
    return { ok: false, error: codeOf(e) === 'CURRENT_PASSWORD_WRONG' ? 'clave' : 'correo_registrado' };
  }
  store.email = newEmail;
  const saved: unknown = JSON.parse(sessionStorage.getItem(SESSION) ?? '{}');
  sessionStorage.setItem(SESSION, JSON.stringify({ ...(typeof saved === 'object' && saved !== null ? saved : {}), email: newEmail }));
  return { ok: true };
}
export async function changePassword(current: string, next = ''): Promise<{ ok: boolean }> {
  try {
    await api.changePassword(false, { currentPassword: current, newPassword: next, confirmPassword: next });
    return { ok: true };
  } catch {
    return { ok: false };
  }
}

// ---------- Minors (D-34; D-67; D-133): add or link by CURP, unlink only by the guardian ----------
export type LinkResult = { ok: true; person: Person; created: boolean } | { ok: false; error: 'mayor_de_edad' | 'otro_tutor' | 'ya_vinculado' | 'datos_distintos'; message?: string };
export async function linkMinor(input: { curp: string; names: string; last1: string; last2: string; birth: string; gender: string; relation: string }): Promise<LinkResult> {
  try {
    const r = await api.linkMinor({
      curp: input.curp.trim().toUpperCase(), names: input.names.trim(), lastName1: input.last1.trim(), lastName2: input.last2.trim() || null,
      birthDate: input.birth, gender: genderCode(input.gender) ?? 'undisclosed', relationship: input.relation,
    });
    await refresh();
    return { ok: true, person: personById(String(r.patientId)), created: r.created };
  } catch (e) {
    const c = codeOf(e);
    const message = messageOf(e);
    if (/ADULT|18|AGE/.test(c)) return { ok: false, error: 'mayor_de_edad', message };
    if (/GUARDIAN|OTHER/.test(c)) return { ok: false, error: 'otro_tutor', message };
    if (/ALREADY|LINKED/.test(c)) return { ok: false, error: 'ya_vinculado', message };
    return { ok: false, error: 'datos_distintos', message };
  }
}
export async function unlinkMinor(id: string): Promise<{ ok: boolean }> {
  try {
    await api.unlinkMinor(Number(id));
    await refresh();
    return { ok: true };
  } catch {
    return { ok: false };
  }
}
/** The server lists only active links; former minors are not shown. */
export const formerMinors = (): Person[] => [];
