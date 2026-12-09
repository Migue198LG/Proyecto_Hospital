// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import type { PublicPaymentResult, PublicPaymentStatus, AppointmentReceiptData, ArrivalRegistryItem, DoctorConsultationItem, AppointmentPaymentDetail, ArrivalItem, CancelAppointmentResponse, CancellationPreview, CreateCancellationRequest, CreateCancellationResponse, DecideCancellationRequest, DecideCancellationResponse, DoctorCancellationRequestItem, ReceptionCancellationRequestItem, RecentCancellationItem, RefundItem, RegisterArrivalRequest, RegisterArrivalResponse, BookAppointmentRequest, BookAppointmentResponse, DemoPatient, Doctor, DoctorAgendaItem, ReceptionFollowUpItem, PatientAppointment, PayAppointmentResponse, PaymentState, Slot, Specialty } from '../shared/contract.js';
import { config } from './config.js';
import { AppError } from './errors.js';
import { toOffsetIso } from './time.js';

// The appointment as the mock stores it; the five fields of 041 (paidAt, doctorId, specialtyId, cancelledAt, cancellationReason) are derived when it is listed xd
type MockAppointment = Omit<PatientAppointment, 'paidAt' | 'doctorId' | 'specialtyId' | 'cancelledAt' | 'cancellationReason'>;

// All names below are fictional. Used only when USE_MOCKS=true. xd

const specialties: Specialty[] = [
  { id: 1, code: 'MGE', name: 'Medicina general', price: 500 },
  { id: 2, code: 'PED', name: 'Pediatría', price: 600 },
  { id: 3, code: 'GIN', name: 'Ginecología', price: 750 },
  { id: 4, code: 'CAR', name: 'Cardiología', price: 850 },
];

// Block 5 (critique B5): THE list of simulated patients. registrationMock, minorsMock (and the former-minor activation, the portal enabling and reception's minor registration that go through them)
// all add here, so reception's search, the patient card, the booking and the deactivation see a patient created by any path. This module stays a leaf (it imports no other mock); each card carries
// the origin that created it, so a mock's reset drops only its own cards. The guardian link and the account flag are kept in step by the module that owns them xd
export type PatientOrigin = 'base' | 'registration' | 'minors';
export interface PatientCard {
  id: number;
  name: string;
  birthDate: string;
  curp: string;
  gender: string | null;
  phone: string | null;
  email: string | null;
  hasAccount: boolean;
  /** paciente.activo of the record (an inactive record may still have an active account: patient 3) */
  active: boolean;
  /** The record had an active guardian link before turning 18 (D-68) */
  hadGuardian: boolean;
  /** The active guardian of a minor: the guardian's account and name (the account is the link of 034) */
  guardian: { accountId: number; name: string; relationship: string } | null;
  createdAt: string;
  origin: PatientOrigin;
}
const BASE_CREATED = '2026-01-01T09:00:00.000-06:00';
function basePatients(): PatientCard[] {
  const card = (id: number, name: string, birthDate: string, curp: string, over: Partial<PatientCard>): PatientCard =>
    ({ id, name, birthDate, curp, gender: null, phone: null, email: null, hasAccount: false, active: true, hadGuardian: false, guardian: null, createdAt: BASE_CREATED, origin: 'base', ...over });
  return [
    card(1, 'Paciente Demo Adulto', '1990-05-15', 'PADA900515HDFRRN01', { gender: 'female', phone: '5555550101', email: 'paciente.demo@correo.demo', hasAccount: true }),
    card(2, 'Paciente Demo Menor', '2018-03-10', 'DEME180310HDFMNR02', { gender: 'male' }),
    card(3, 'Paciente Demo Inactivo', '1985-01-01', 'DEMI850101HDFMNC03', { email: 'otro.demo@correo.demo', hasAccount: true, active: false }),
  ];
}
let patientCards: PatientCard[] = basePatients();
// The seeded inactive patient record (paciente.activo = 0 in the database); the temporary-password mock rejects it like 040 xd
export const isMockInactivePatient = (patientId: number): boolean => patientCards.some((p) => p.id === patientId && !p.active);

export const findPatientCard = (patientId: number): PatientCard | undefined => patientCards.find((p) => p.id === patientId);
export const hasDemoPatient = (patientId: number): boolean => findPatientCard(patientId) !== undefined;
export const allPatientCards = (): PatientCard[] => patientCards;

/** Adds a patient to the single list, or updates the one with the same id (the fields given replace the old ones) */
export function addDemoPatient(p: Partial<PatientCard> & Pick<PatientCard, 'id' | 'name' | 'birthDate'>): PatientCard {
  const old = findPatientCard(p.id);
  if (old) {
    const { origin: _origin, ...rest } = p; // a card keeps the origin that created it, so a mock's reset drops only its own
    return Object.assign(old, rest);
  }
  const card: PatientCard = { curp: '', gender: null, phone: null, email: null, hasAccount: false, active: true, hadGuardian: false, guardian: null, createdAt: new Date().toISOString(), origin: 'registration', ...p };
  patientCards.push(card);
  return card;
}
/** Test helper and reset of a mock: drops the cards an origin created (reset of registrationMock or minorsMock) */
export function removeDemoPatientsOf(origin: PatientOrigin): void {
  patientCards = patientCards.filter((p) => p.origin !== origin);
}
/** Test helper: restores the three base patients with their seeded flags and drops every other card */
export function resetDemoPatients(): void {
  patientCards = basePatients();
}
export function setPatientActive(patientId: number, active: boolean): void {
  const c = findPatientCard(patientId);
  if (c) c.active = active;
}
/** A minor record that now has (or no longer has) an active guardian; accountId is the guardian's account (034) */
export function setPatientGuardian(patientId: number, guardian: PatientCard['guardian']): void {
  const c = findPatientCard(patientId);
  if (c) c.guardian = guardian;
}
export function setPatientHasAccount(patientId: number, hasAccount: boolean, email?: string | null): void {
  const c = findPatientCard(patientId);
  if (!c) return;
  c.hasAccount = hasAccount;
  if (email !== undefined) c.email = email;
}
const INACTIVE_DOCTOR_ID = 99; // not listed, only reachable by id xd
const TAKEN_DOCTOR_ID = 1; // its 09:00 block always answers SLOT_TAKEN xd
const TAKEN_HOUR = 9;

const WEEKDAYS = ['Domingo', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];
// Shifts as [start, end) hours; a start is valid every 30 min while the 120-min consultation fits (fn_horarios_doctor) xd
const MORNING = { name: 'Matutino', from: 7, to: 14 };
const AFTERNOON = { name: 'Vespertino', from: 14, to: 21 };
const DURATION_MIN = 120;
const WORKDAYS = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes'];

interface MockDoctor extends Doctor {
  specialtyId: number;
  from: number;
  to: number;
  attendsMinors: boolean; // D-69: doctor also attends minors outside Pediatría xd
}
const doctors: MockDoctor[] = [
  { id: 1, name: 'Dr. Demo Uno', specialtyId: 1, shift: MORNING.name, from: MORNING.from, to: MORNING.to, days: WORKDAYS, attendsMinors: false },
  { id: 2, name: 'Dra. Demo Dos', specialtyId: 1, shift: AFTERNOON.name, from: AFTERNOON.from, to: AFTERNOON.to, days: ['Lunes', 'Miércoles', 'Viernes'], attendsMinors: false },
  { id: 3, name: 'Dra. Demo Tres', specialtyId: 2, shift: MORNING.name, from: MORNING.from, to: MORNING.to, days: WORKDAYS, attendsMinors: true },
  { id: 4, name: 'Dr. Demo Cuatro', specialtyId: 3, shift: AFTERNOON.name, from: AFTERNOON.from, to: AFTERNOON.to, days: WORKDAYS, attendsMinors: false },
  { id: 5, name: 'Dra. Demo Cinco', specialtyId: 4, shift: MORNING.name, from: MORNING.from, to: MORNING.to, days: ['Martes', 'Jueves'], attendsMinors: true },
];

const bookedStarts = new Map<number, number[]>(); // doctorId -> booked start times (ms) xd
const pending = new Set<string>(); // "patientId:doctorId" of appointments booked in this process xd
let lastFolio = 122;

export function ageOn(birthDate: string, now = new Date()): number {
  const b = new Date(`${birthDate}T00:00:00Z`);
  let age = now.getUTCFullYear() - b.getUTCFullYear();
  if (now.getUTCMonth() < b.getUTCMonth() || (now.getUTCMonth() === b.getUTCMonth() && now.getUTCDate() < b.getUTCDate())) age--;
  return age;
}

const isMinor = (patient: DemoPatient) => ageOn(patient.birthDate) < 18;

// D-69: a minor sees Pediatría and any other specialty with a doctor who attends minors; an adult sees all but Pediatría. xd
function specialtyAllowed(s: Specialty, patient: DemoPatient): boolean {
  if (!isMinor(patient)) return s.code !== 'PED';
  return s.code === 'PED' || doctors.some((d) => d.specialtyId === s.id && d.attendsMinors);
}

// Last bookable local date: local today + 3 months, clamped to the month end, whole day inclusive. xd
function lastBookableDate(now: Date): string {
  const [y, m, d] = toOffsetIso(now).slice(0, 10).split('-').map(Number) as [number, number, number];
  const monthEnd = new Date(Date.UTC(y, m - 1 + 3 + 1, 0)).getUTCDate();
  const last = new Date(Date.UTC(y, m - 1 + 3, Math.min(d, monthEnd)));
  return last.toISOString().slice(0, 10);
}

const weekdayOf = (date: string) => WEEKDAYS[new Date(`${date}T12:00:00-06:00`).getUTCDay()]!;

export function listDemoPatients(): DemoPatient[] {
  return patientCards.map(({ id, name, birthDate }) => ({ id, name, birthDate }));
}

export function listSpecialties(patientId?: number): Specialty[] {
  const patient = patientCards.find((p) => p.id === patientId);
  if (patientId !== undefined && !patient) throw new AppError('VALIDATION_ERROR'); // the database raises 51009 xd
  return patient ? specialties.filter((s) => specialtyAllowed(s, patient)) : specialties;
}

export function listDoctors(specialtyId: number, patientId?: number): Doctor[] {
  const patient = patientCards.find((p) => p.id === patientId);
  if (patientId !== undefined && !patient) throw new AppError('VALIDATION_ERROR'); // the database raises 51009 xd
  const specialty = specialties.find((s) => s.id === specialtyId);
  if (specialty === undefined) return []; // unknown or inactive specialty xd
  if (patient !== undefined && !isMinor(patient) && specialty.code === 'PED') return []; // adults are not seen in Pediatría xd
  const minorOutsidePediatrics = patient !== undefined && isMinor(patient) && specialty.code !== 'PED';
  return doctors
    .filter((d) => d.specialtyId === specialtyId && (!minorOutsidePediatrics || d.attendsMinors))
    .map(({ id, name, shift, days }) => ({ id, name, shift, days }));
}

const overlapsBooked = (doctorId: number, startMs: number) =>
  (bookedStarts.get(doctorId) ?? []).some((b) => Math.abs(b - startMs) < DURATION_MIN * 60000);

const pad2 = (n: number) => String(n).padStart(2, '0');
const localClock = (date: string, minutes: number) => `${date}T${pad2(Math.floor(minutes / 60) % 24)}:${pad2(minutes % 60)}:00-06:00`;

export function listSlots(doctorId: number, date: string): Array<Omit<Slot, 'roomId' | 'room'>> {
  const doctor = doctors.find((d) => d.id === doctorId);
  if (!doctor || !doctor.days.includes(weekdayOf(date))) return [];
  const out: Array<Omit<Slot, 'roomId' | 'room'>> = [];
  // Starts every 30 min while the whole 120-min block fits in the shift; overlapping starts are allowed (D-32). xd
  for (let m = doctor.from * 60; m + DURATION_MIN <= doctor.to * 60; m += 30) {
    const startAt = localClock(date, m);
    // The demo taken block stays listed on purpose, so the UI can show a SLOT_TAKEN error. xd
    const demoTaken = doctor.id === TAKEN_DOCTOR_ID && m === TAKEN_HOUR * 60;
    if (!demoTaken && overlapsBooked(doctor.id, Date.parse(startAt))) continue;
    out.push({ startAt, endAt: localClock(date, m + DURATION_MIN) });
  }
  return out;
}

export function bookAppointment(req: BookAppointmentRequest): BookAppointmentResponse {
  const patient = patientCards.find((p) => p.id === req.patientId);
  const specialty = specialties.find((s) => s.id === req.specialtyId);
  if (!patient || !specialty) throw new AppError('VALIDATION_ERROR');
  if (!patient.active) throw new AppError('PATIENT_INACTIVE');
  if (req.doctorId === INACTIVE_DOCTOR_ID) throw new AppError('DOCTOR_OR_SPECIALTY_INACTIVE');
  const doctor = doctors.find((d) => d.id === req.doctorId);
  if (!doctor || doctor.specialtyId !== specialty.id) throw new AppError('VALIDATION_ERROR');
  if (!specialtyAllowed(specialty, patient) || (isMinor(patient) && specialty.code !== 'PED' && !doctor.attendsMinors)) throw new AppError('AGE_SPECIALTY_MISMATCH');

  const start = new Date(req.startAt);
  if (Number.isNaN(start.getTime())) throw new AppError('VALIDATION_ERROR');
  const local = toOffsetIso(start); // hospital-local wall clock xd
  const minuteOfDay = Number(local.slice(11, 13)) * 60 + Number(local.slice(14, 16));
  if (minuteOfDay % 30 !== 0 || local.slice(17, 19) !== '00') throw new AppError('VALIDATION_ERROR'); // not on the 30-min grid, as in the database xd
  const inSchedule = doctor.days.includes(weekdayOf(local.slice(0, 10))) && minuteOfDay >= doctor.from * 60 && minuteOfDay + DURATION_MIN <= doctor.to * 60;
  if (!inSchedule) throw new AppError('OUTSIDE_DOCTOR_SCHEDULE');

  const now = new Date();
  if (start.getTime() < now.getTime() + 48 * 3600 * 1000) throw new AppError('TOO_SOON_48H'); // exactly 48 h is allowed xd
  if (local.slice(0, 10) > lastBookableDate(now)) throw new AppError('TOO_FAR_3_MONTHS');

  if (pending.has(`${patient.id}:${doctor.id}`)) {
    // The database text of 51005 carries the folio of the patient's pending appointment, and the route returns it in folios (SPEC-011/CA-15) xd
    const open = booked.find((b) => b.patientId === patient.id && b.doctorId === doctor.id && PENDING_STATUSES.has(effectiveStatus(b.appointment)));
    throw new AppError('PENDING_WITH_SAME_DOCTOR', undefined, undefined, open ? [open.appointment.folio] : undefined);
  }
  if ((doctor.id === TAKEN_DOCTOR_ID && minuteOfDay === TAKEN_HOUR * 60) || overlapsBooked(doctor.id, start.getTime())) throw new AppError('SLOT_TAKEN');

  pending.add(`${patient.id}:${doctor.id}`);
  bookedStarts.set(doctor.id, [...(bookedStarts.get(doctor.id) ?? []), start.getTime()]);
  const n = ++lastFolio;
  const result: BookAppointmentResponse = {
    folio: `CIT-2026-${String(n).padStart(6, '0')}`,
    status: 'Agendada pendiente de pago',
    paymentReference: `048261203301${String(n).padStart(8, '0')}`,
    paymentDeadline: toOffsetIso(new Date(now.getTime() + 8 * 3600 * 1000)), // 8-hour payment window shown in the Paciente canvas (UI-P04) xd
    price: specialty.price,
  };
  publicLines.set(result.folio, { reference: result.paymentReference, deadline: result.paymentDeadline });
  booked.push({
    patientId: patient.id,
    doctorId: doctor.id,
    startMs: start.getTime(),
    appointment: {
      folio: result.folio,
      specialty: specialty.name,
      doctor: doctor.name,
      startAt: local,
      endAt: localClock(local.slice(0, 10), minuteOfDay + DURATION_MIN),
      room: null,
      status: result.status,
      paymentReference: result.paymentReference,
      paymentDeadline: result.paymentDeadline,
      price: result.price,
    },
  });
  return result;
}

// Fixed fictional history plus the bookings made during this run (newest first). xd
const history: { patientId: number; appointment: MockAppointment }[] = [
  {
    patientId: 1,
    appointment: { folio: 'CIT-2026-000101', specialty: 'Medicina general', doctor: 'Dr. Demo Uno', startAt: '2026-09-14T09:00:00-06:00', endAt: '2026-09-14T11:00:00-06:00', room: 'Consultorio 2', status: 'Atendida', paymentReference: null, paymentDeadline: null, price: 500 },
  },
  {
    patientId: 1,
    appointment: { folio: 'CIT-2026-000110', specialty: 'Cardiología', doctor: 'Dra. Demo Cinco', startAt: '2026-12-15T07:00:00-06:00', endAt: '2026-12-15T09:00:00-06:00', room: 'Consultorio 5', status: 'Pagada pendiente por atender', paymentReference: null, paymentDeadline: null, price: 850 },
  },
  {
    patientId: 1,
    appointment: { folio: 'CIT-2026-000098', specialty: 'Medicina general', doctor: 'Dra. Demo Dos', startAt: '2026-08-03T14:00:00-06:00', endAt: '2026-08-03T16:00:00-06:00', room: null, status: 'Cancelada por el paciente', paymentReference: null, paymentDeadline: null, price: 500 },
  },
  {
    patientId: 2,
    appointment: { folio: 'CIT-2026-000105', specialty: 'Pediatría', doctor: 'Dra. Demo Tres', startAt: '2026-10-06T09:00:00-06:00', endAt: '2026-10-06T11:00:00-06:00', room: 'Consultorio 3', status: 'Atendida', paymentReference: null, paymentDeadline: null, price: 600 },
  },
];
const booked: { patientId: number; doctorId: number; startMs: number; appointment: MockAppointment }[] = [];
/** Block 5 (D-130, mock parity): registers or replaces an appointment created outside bookAppointment (the free ones and their no-show or incomplete origins, which freeAppointmentsMock owns)
 * so the single appointment list of this file, and with it the D-125 guard, the folio search, the patient record and reception's detail, sees them as the database does xd */
export function removeLinkedAppointments(folios: Set<string>): void {
  for (let i = booked.length - 1; i >= 0; i--) if (folios.has(booked[i]!.appointment.folio)) booked.splice(i, 1);
  for (const f of folios) {
    const held = linkedHolds.get(f);
    if (held === undefined) continue;
    pending.delete(`${held.patientId}:${held.doctorId}`);
    bookedStarts.set(held.doctorId, (bookedStarts.get(held.doctorId) ?? []).filter((s) => s !== held.startMs));
    linkedHolds.delete(f);
  }
}
const linkedHolds = new Map<string, { patientId: number; doctorId: number; startMs: number }>();
/** The refusals of usp_agendar_cita_gratuita_con_referencia (029) that depend on the other appointments: 51005 (the patient already has a pending appointment, state 1 within its deadline or state 2, with the
 * same doctor; the error carries its folio) and then 51001 (the doctor's interval is taken). It does not hold anything: registerLinkedBooking does once the free appointment exists xd */
/** 51002 of 029 for a free appointment: the start and its 120 minutes inside the doctor's working days and shift. The free-appointment mock checks it after the 48-hour and
 * three-month rules, not before them as 029 does, so its date-rule tests do not depend on the weekday they run; only a start that breaks both answers differently xd */
export function assertInDoctorSchedule(doctorId: number, startMs: number): void {
  const doctor = doctors.find((d) => d.id === doctorId);
  if (!doctor) throw new AppError('VALIDATION_ERROR');
  const local = toOffsetIso(new Date(startMs));
  const minuteOfDay = Number(local.slice(11, 13)) * 60 + Number(local.slice(14, 16));
  if (!doctor.days.includes(weekdayOf(local.slice(0, 10))) || minuteOfDay < doctor.from * 60 || minuteOfDay + DURATION_MIN > doctor.to * 60) throw new AppError('OUTSIDE_DOCTOR_SCHEDULE');
}
export function assertFreeSlotOpen(patientId: number, doctorId: number, startMs: number): void {
  const doctorName = doctors.find((d) => d.id === doctorId)?.name;
  const own = [...history, ...booked].filter((x) => x.patientId === patientId && x.appointment.doctor === doctorName && PENDING_STATUSES.has(effectiveStatus(x.appointment)));
  if (own.length > 0 || pending.has(`${patientId}:${doctorId}`)) throw new AppError('PENDING_WITH_SAME_DOCTOR', undefined, undefined, own[0] ? [own[0].appointment.folio] : undefined);
  if (overlapsBooked(doctorId, startMs)) throw new AppError('SLOT_TAKEN');
}
/** The free appointment now holds the patient-with-doctor mark and the doctor's interval, as a booking does; removeLinkedAppointments lets them go with it */
export function registerLinkedBooking(folio: string, patientId: number, doctorId: number, startMs: number): void {
  pending.add(`${patientId}:${doctorId}`);
  bookedStarts.set(doctorId, [...(bookedStarts.get(doctorId) ?? []), startMs]);
  linkedHolds.set(folio, { patientId, doctorId, startMs });
}
export function upsertLinkedAppointment(patientId: number, doctorId: number, appointment: MockAppointment): void {
  const startMs = Date.parse(appointment.startAt);
  const at = booked.findIndex((b) => b.appointment.folio === appointment.folio);
  const entry = { patientId, doctorId, startMs, appointment };
  if (at >= 0) booked[at] = entry;
  else booked.push(entry);
}
// Paid appointments of patient 1 relative to now, so each refund band and the "already started" error can be tried (RN-07) xd
const HALF_HOUR = 30 * 60_000;
function relativePaid(folio: string, hoursAhead: number, status = 'Pagada pendiente por atender'): { patientId: number; appointment: MockAppointment } {
  const start = new Date(Math.round((Date.now() + hoursAhead * 3_600_000) / HALF_HOUR) * HALF_HOUR);
  return {
    patientId: 1,
    appointment: { folio, specialty: 'Medicina general', doctor: 'Dr. Demo Uno', startAt: toOffsetIso(start), endAt: toOffsetIso(new Date(start.getTime() + DURATION_MIN * 60_000)), room: null, status, paymentReference: null, paymentDeadline: null, price: 500 },
  };
}
history.push(relativePaid('CIT-2026-000111', 60), relativePaid('CIT-2026-000112', 36), relativePaid('CIT-2026-000113', 12), relativePaid('CIT-2026-000114', -1));


// 041 (P18, item 13): paidAt, doctorId, specialtyId, cancelledAt and cancellationReason. The reason is the fixed text of who canceled, never the doctor's free reason (open question 3);
// a seeded paid appointment with no payment made in this process reads as paid three days before its start xd
const cancelledAtOf = new Map<string, string>([['CIT-2026-000098', '2026-08-01T10:00:00.000-06:00']]);
function derivedFields(a: MockAppointment): Pick<PatientAppointment, 'paidAt' | 'doctorId' | 'specialtyId' | 'cancelledAt' | 'cancellationReason'> {
  const status = effectiveStatus(a);
  const paid = paymentStateOf(a) === 'paid';
  const paidMs = paidAtMs.get(a.folio);
  const canceled = status.startsWith('Cancelada');
  return {
    paidAt: paid ? toOffsetIso(new Date(paidMs ?? Date.parse(a.startAt) - 3 * 86_400_000)) : null,
    doctorId: doctors.find((d) => d.name === a.doctor)?.id ?? 0,
    specialtyId: specialties.find((sp) => sp.name === a.specialty)?.id ?? 0,
    cancelledAt: canceled ? cancelledAtOf.get(a.folio) ?? (a.paymentDeadline ?? a.startAt) : null,
    cancellationReason: canceled ? status : null,
  };
}

export function listPatientAppointments(patientId: number): PatientAppointment[] {
  return [...history, ...booked]
    .filter((e) => e.patientId === patientId)
    // The stored object itself is returned, with the derived fields refreshed on it: the tests move a deadline on the objects the mock lists xd
    .map((e) => Object.assign(e.appointment, derivedFields(e.appointment)))
    .sort((a, b) => Date.parse(b.startAt) - Date.parse(a.startAt));
}

// ---- Block 5 (reception): appointments of any patient, the booking on behalf of a patient and the administrative detail xd
const PENDING_STATUSES = new Set(['Agendada pendiente de pago', 'Pagada pendiente por atender']);
const STATUS_CODES: Record<string, string> = {
  'Agendada pendiente de pago': '1', 'Pagada pendiente por atender': '2', 'Cancelada por falta de pago': '3', 'Cancelada por el paciente': '4', 'Cancelada por el doctor': '5',
  Atendida: '6', 'No acudió': '7', 'Atención incompleta': '8',
};
export const statusCodeOfText = (status: string): string => STATUS_CODES[status] ?? '';

/** Folios of the patient's appointments in effective state 1 or 2, by start (D-125 guard) */
export function pendingAppointmentFolios(patientId: number): string[] {
  return listPatientAppointments(patientId).filter((a) => PENDING_STATUSES.has(a.status)).sort((a, b) => Date.parse(a.startAt) - Date.parse(b.startAt)).map((a) => a.folio);
}

/** Reception books for a patient: the same rules and errors as the patient's own booking; the unknown patient is PATIENT_RECORD_NOT_FOUND (51242) */
export function bookAppointmentForPatient(patientId: number, req: Omit<BookAppointmentRequest, 'patientId'>): BookAppointmentResponse {
  if (!findPatientCard(patientId)) throw new AppError('PATIENT_RECORD_NOT_FOUND');
  return bookAppointment({ ...req, patientId });
}

export interface ReceptionAppointmentBase {
  folio: string;
  patientId: number;
  appointment: PatientAppointment;
  status: string;
  paid: boolean;
  refundState: string | null;
  /** When the appointment was created: the payment deadline less its 8 hours for a booking of this process, else four days before the start */
  createdAtMs: number;
  /** The requests of the doctor to cancel it (decision is the state of the request: pending, approved or rejected) */
  cancellationRequests: Array<{ requestedAt: string; reason: string; decision: string; decidedAt: string | null }>;
}
// Block 5 (D-130, mock parity): the fictional arrivals of "Registro de llegada" have real-shaped folios (CIT-YYYY-NNNNNN), so their detail opens like any appointment xd
function arrivalEntry(folio: string): { patientId: number; doctorId: number; startMs: number; appointment: MockAppointment } | undefined {
  const r = listArrivals().find((x) => x.folio === folio);
  if (!r) return undefined;
  return {
    patientId: ARRIVAL_PATIENT_ID[r.patient] ?? 0, doctorId: doctors.find((d) => d.name === r.doctor)?.id ?? 0, startMs: Date.parse(r.startAt),
    appointment: { folio: r.folio, specialty: 'Medicina general', doctor: r.doctor, startAt: r.startAt, endAt: r.endAt, room: r.room, status: r.status, paymentReference: null, paymentDeadline: null, price: 500 },
  };
}
/** One appointment of the booking history (seeded or booked in this process) by folio, with its effective status */
export function findAppointmentByFolio(folio: string): ReceptionAppointmentBase | undefined {
  const e = [...history, ...booked].find((x) => x.appointment.folio === folio) ?? arrivalEntry(folio);
  if (!e) return undefined;
  const appointment = Object.assign(e.appointment, derivedFields(e.appointment));
  const refund = listRefunds(e.patientId).find((r) => r.folio === folio);
  const deadline = publicLines.get(folio)?.deadline;
  return {
    folio, patientId: e.patientId, appointment, status: effectiveStatus(e.appointment), paid: e.appointment.price === 0 || paymentStateOf(e.appointment) === 'paid', refundState: refund ? refund.state : null,
    createdAtMs: deadline ? Date.parse(deadline) - 8 * 3_600_000 : Date.parse(e.appointment.startAt) - 4 * 86_400_000,
    cancellationRequests: cancelRequests.filter((r) => r.folio === folio).map((r) => ({ requestedAt: r.requestedAt, reason: r.reason, decision: r.state, decidedAt: r.decidedAt })),
  };
}
// Fictional staff data for the hospital-network routes xd
export function listDoctorAgenda(_doctorId: number, date: string): DoctorAgendaItem[] {
  return [
    { folio: 'CIT-2026-000201', patient: 'Paciente Demo Adulto', startAt: `${date}T09:00:00-06:00`, endAt: `${date}T09:30:00-06:00`, room: 'Consultorio 101', status: 'Pagada' },
    { folio: 'CIT-2026-000204', patient: 'Paciente Demo Menor', startAt: `${date}T11:00:00-06:00`, endAt: `${date}T11:30:00-06:00`, room: 'Consultorio 101', status: 'Pagada' },
  ];
}

// D-91: the consultation no-show is automatic, so the follow-up list no longer has a "Sin llegada a 15 minutos" kind xd
export function listReceptionFollowUp(): ReceptionFollowUpItem[] {
  return [
    { kind: 'Pagada sin desenlace', folio: 'CIT-DEMO-0003', patient: 'Paciente Demo Adulto', doctor: 'Dra. Demo Uno', room: 'Consultorio 102', startAt: '2026-12-07T09:00:00-06:00', minutesElapsed: 20 },
  ];
}

// Fictional arrivals for today (reception). Ids 1-6 each reproduce one outcome of registerArrival: 1 ok, 2 not paid, 3 already done, 4 wrong status, 5 outside window, 6 minor without guardian xd
const arrivedMock = new Map<number, string>([[3, toOffsetIso(new Date())]]);
const MIN = 60_000;

function arrivalRow(id: number, folio: string, patient: string, offsetMin: number, over: Partial<ArrivalItem>): ArrivalItem {
  const start = new Date(Math.round(Date.now() / (30 * MIN)) * 30 * MIN + offsetMin * MIN);
  return {
    appointmentId: id, folio, patient, isMinor: false, guardianId: null, guardianName: null, doctor: 'Dr. Demo Uno', room: 'Consultorio 101',
    startAt: toOffsetIso(start), endAt: toOffsetIso(new Date(start.getTime() + DURATION_MIN * MIN)), status: 'Pagada pendiente por atender',
    paid: true, arrivedAt: null, windowOpen: Math.abs(offsetMin) <= 15, ...over,
  };
}

export function listArrivals(): ArrivalItem[] {
  const rows = [
    arrivalRow(1, 'CIT-2026-000401', 'Paciente Demo Adulto', 0, {}),
    arrivalRow(2, 'CIT-2026-000402', 'Paciente Demo Pendiente', 30, { status: 'Agendada pendiente de pago', paid: false }),
    arrivalRow(3, 'CIT-2026-000403', 'Paciente Demo Registrado', 0, { doctor: 'Dra. Demo Dos', room: 'Consultorio 102' }),
    arrivalRow(4, 'CIT-2026-000404', 'Paciente Demo Vencido', 30, { status: 'Cancelada por falta de pago', paid: false, windowOpen: false }),
    arrivalRow(5, 'CIT-2026-000405', 'Paciente Demo Temprano', 90, {}),
    arrivalRow(6, 'CIT-2026-000406', 'Paciente Demo Menor', 0, { isMinor: true, guardianId: 1, guardianName: 'Tutor Demo Uno', doctor: 'Dra. Demo Tres', room: 'Consultorio 103' }),
  ];
  return rows.map((r) => (arrivedMock.has(r.appointmentId) ? { ...r, arrivedAt: arrivedMock.get(r.appointmentId)! } : r));
}

export function registerArrival(req: RegisterArrivalRequest): RegisterArrivalResponse {
  const row = listArrivals().find((r) => r.appointmentId === req.appointmentId);
  if (!row) throw new AppError('VALIDATION_ERROR');
  const otherName = req.documentOtherName?.trim() ?? '';
  if ((req.documentType === 'other') !== (otherName.length > 0) || otherName.length > 60) throw new AppError('VALIDATION_ERROR'); // REC-14 xd
  if (!row.isMinor && req.guardianId !== undefined) throw new AppError('VALIDATION_ERROR');
  if (row.status === 'Agendada pendiente de pago') throw new AppError('CHECKIN_NOT_PAID'); // an expired unpaid one is wrong status (D-89), as in the procedure xd
  if (row.arrivedAt) throw new AppError('CHECKIN_ALREADY_DONE');
  if (row.status !== 'Pagada pendiente por atender') throw new AppError('CHECKIN_WRONG_STATUS');
  if (!row.windowOpen) throw new AppError('CHECKIN_OUTSIDE_WINDOW');
  if (row.isMinor && req.guardianId !== row.guardianId) throw new AppError('CHECKIN_GUARDIAN_REQUIRED');
  const arrivedAt = toOffsetIso(new Date()); // stored once at registration and returned unchanged by every list xd
  arrivedMock.set(row.appointmentId, arrivedAt);
  return { folio: row.folio, patient: row.patient, doctor: row.doctor, room: row.room, arrivedAt };
}

// ---- Cancellation and refunds (SPEC-013), same bands, rounding and errors as the stored procedures xd
const REFUND_BANDS_H = { full: 48, partial: 24 }; // RN-07: >= 48 h 100%, 24 h <= t < 48 h 50%, 0 < t < 24 h 0% xd
const refunds: (RefundItem & { patientId: number })[] = [];
const canceledLog: (RecentCancellationItem & { appointment: MockAppointment })[] = [];
let lastRefundId = 0;
const CANCELED_STATUS = 'Cancelada por el paciente';

const bandPercent = (msToStart: number) => (msToStart <= 0 ? 0 : msToStart >= REFUND_BANDS_H.full * 3_600_000 ? 100 : msToStart >= REFUND_BANDS_H.partial * 3_600_000 ? 50 : 0);
// D-24: round half away from zero on whole cents; amounts are positive here xd
const refundOf = (paid: number, percent: number) => Math.round(Math.round(paid * 100) * percent / 100) / 100;

type OwnEntry = { patientId: number; appointment: MockAppointment; doctorId?: number; startMs?: number };

function findOwn(folio: string, patientId: number | null): OwnEntry {
  const e: OwnEntry | undefined = [...history, ...booked].find((x) => x.appointment.folio === folio && (patientId === null || x.patientId === patientId));
  if (!e) throw new AppError('APPOINTMENT_NOT_FOUND'); // foreign and unknown folios look the same, as in the database xd
  return e;
}

const NOT_CANCELABLE_REASON: Record<string, string> = {
  'Cancelada por falta de pago': 'La cita venció por falta de pago.',
  'Cancelada por el paciente': 'La cita ya fue cancelada.',
  'Cancelada por el doctor': 'La cita fue cancelada por el doctor.',
  Atendida: 'La cita ya fue atendida.',
  'No acudió': 'La cita ya pasó y el paciente no acudió.',
  'Atención incompleta': 'La atención de la cita quedó incompleta.',
};

// Effective status: an unpaid hold past its deadline is already expired (D-24, D-89) xd
function effectiveStatus(a: MockAppointment): string {
  return a.status === 'Agendada pendiente de pago' && a.paymentDeadline !== null && Date.parse(a.paymentDeadline) < Date.now() ? 'Cancelada por falta de pago' : a.status;
}

export function cancellationPreview(folio: string, patientId: number): CancellationPreview {
  const a = findOwn(folio, patientId).appointment;
  const status = effectiveStatus(a);
  const startMs = Date.parse(a.startAt);
  const cancelable = (status === 'Agendada pendiente de pago' || status === 'Pagada pendiente por atender') && Date.now() < startMs;
  const paidAmount = status === 'Pagada pendiente por atender' ? a.price : 0;
  const refundable = paidAmount > 0; // no verified payment (unpaid hold) means nothing to refund xd
  const ms = startMs - Date.now();
  const percent = bandPercent(ms);
  const at = (h: number) => toOffsetIso(new Date(startMs - h * 3_600_000));
  return {
    folio,
    status,
    cancelable,
    reason: cancelable ? null : NOT_CANCELABLE_REASON[status] ?? 'La cita ya comenzó',
    startAt: a.startAt,
    paidAmount,
    refundable,
    currentPercent: cancelable && refundable ? percent : 0,
    estimatedRefund: cancelable && refundable ? refundOf(paidAmount, percent) : 0,
    bands: cancelable && refundable
      ? [
          { percent: 100, fromAt: null, toAt: at(REFUND_BANDS_H.full), isCurrent: ms >= REFUND_BANDS_H.full * 3_600_000 },
          { percent: 50, fromAt: at(REFUND_BANDS_H.full), toAt: at(REFUND_BANDS_H.partial), isCurrent: ms < REFUND_BANDS_H.full * 3_600_000 && ms >= REFUND_BANDS_H.partial * 3_600_000 },
          { percent: 0, fromAt: at(REFUND_BANDS_H.partial), toAt: a.startAt, isCurrent: ms < REFUND_BANDS_H.partial * 3_600_000 && ms > 0 },
        ]
      : [],
  };
}

// Frees the doctor's slot and the patient's pending mark; shared by every transition that releases a booking (patient or doctor cancellation, expiry; RN-03, RN-06) xd
function releaseBooking(e: OwnEntry): void {
  if (e.doctorId === undefined || e.startMs === undefined) return;
  pending.delete(`${e.patientId}:${e.doctorId}`);
  bookedStarts.set(e.doctorId, (bookedStarts.get(e.doctorId) ?? []).filter((s) => s !== e.startMs));
}

function doCancel(e: OwnEntry, by: string): CancelAppointmentResponse {
  const a = e.appointment;
  const status = effectiveStatus(a);
  if (status !== 'Agendada pendiente de pago' && status !== 'Pagada pendiente por atender') throw new AppError('CANCEL_NOT_ALLOWED');
  const startMs = Date.parse(a.startAt);
  if (Date.now() >= startMs) throw new AppError('CANCEL_AFTER_START');
  const paid = status === 'Pagada pendiente por atender';
  const percent = paid ? bandPercent(startMs - Date.now()) : 0;
  const amount = paid ? refundOf(a.price, percent) : 0;
  a.status = CANCELED_STATUS;
  cancelledAtOf.set(a.folio, toOffsetIso(new Date()));
  // A canceled booking frees the doctor's slot and the patient's pending mark, as in the database (RN-03) xd
  releaseBooking(e);
  a.paymentReference = null;
  a.paymentDeadline = null;
  const now = toOffsetIso(new Date());
  if (amount > 0) {
    refunds.push({ patientId: e.patientId, refundId: ++lastRefundId, folio: a.folio, specialty: a.specialty, doctor: a.doctor, paidAmount: a.price, percent, amount, origin: 'patient_cancellation', state: 'processing', requestedAt: now, executedAt: null });
  }
  canceledLog.push({ folio: a.folio, status: CANCELED_STATUS, patient: patientCards.find((p) => p.id === e.patientId)?.name ?? '', doctor: a.doctor, startAt: a.startAt, canceledAt: now, canceledBy: by, refundAmount: amount, appointment: a });
  return { folio: a.folio, status: CANCELED_STATUS, refundPercent: percent, refundAmount: amount, refundState: amount > 0 ? 'processing' : null };
}

export function cancelAppointment(folio: string, patientId: number): CancelAppointmentResponse {
  return doCancel(findOwn(folio, patientId), 'patient');
}

export function staffCancel(folio: string): CancelAppointmentResponse {
  return doCancel(findOwn(folio, null), 'receptionist');
}

// A simulated refund completes after the configured delay (D-38), computed on read xd
export function listRefunds(patientId: number): RefundItem[] {
  const delayMs = config.refundSimulatedDelayMinutes * 60_000;
  return refunds
    .filter((r) => r.patientId === patientId)
    .map(({ patientId: _p, ...r }): RefundItem => {
      const due = Date.parse(r.requestedAt) + delayMs;
      return Date.now() >= due ? { ...r, state: 'completed', executedAt: toOffsetIso(new Date(due)) } : r;
    })
    .sort((a, b) => b.refundId - a.refundId);
}

// 041 (D-79): the refund a patient chose for an incomplete consultation, 100 % of what was paid; it completes after the configured delay like the others xd
export function addIncompleteRefund(patientId: number, folio: string, specialty: string, doctor: string, amount: number): RefundItem {
  const item: RefundItem & { patientId: number } = { patientId, refundId: ++lastRefundId, folio, specialty, doctor, paidAmount: amount, percent: 100, amount, origin: 'incomplete_consultation', state: 'processing', requestedAt: toOffsetIso(new Date()), executedAt: null };
  refunds.push(item);
  return item;
}

export function recentCancellations(): RecentCancellationItem[] {
  const fixed: RecentCancellationItem = { folio: 'CIT-2026-000098', status: CANCELED_STATUS, patient: 'Paciente Demo Adulto', doctor: 'Dra. Demo Dos', startAt: '2026-08-03T14:00:00-06:00', canceledAt: toOffsetIso(new Date(Date.now() - 2 * 86_400_000)), canceledBy: 'patient', refundAmount: 500 }; // within the 30 days of the view xd
  return [...canceledLog.map(({ appointment: _a, ...r }) => r).reverse(), fixed];
}

// Doctor cancellation requests (SPEC-014): the mock doctor is "Dr. Demo Uno"; reception decides, the refund is 100% of the verified payment (PAC-15) xd
const MOCK_REQUEST_DOCTOR = 'Dr. Demo Uno';
const DOCTOR_CANCELED_STATUS = 'Cancelada por el doctor';
type MockRequest = Omit<DoctorCancellationRequestItem, 'isOpen'> & { doctor: string; entry: OwnEntry };
const cancelRequests: MockRequest[] = [];
let lastRequestId = 0;

const isMockOpen = (r: MockRequest): boolean => r.state === 'pending' && effectiveStatus(r.entry.appointment) === 'Pagada pendiente por atender' && Date.now() < Date.parse(r.startAt);
const toReceptionBase = ({ doctor: _d, decidedByIdentifier: _i, entry: _e, ...r }: MockRequest): Omit<DoctorCancellationRequestItem, 'isOpen' | 'decidedByIdentifier'> => r;
const toDoctorItem = (m: MockRequest): DoctorCancellationRequestItem => {
  const { doctor: _d, entry: _e, ...r } = m;
  return { ...r, isOpen: isMockOpen(m) };
};

export function listDoctorCancellationRequests(): DoctorCancellationRequestItem[] {
  return cancelRequests.map(toDoctorItem).reverse();
}

export function createCancellationRequest(body: CreateCancellationRequest): CreateCancellationResponse {
  const entry = [...history, ...booked].find((x) => x.appointment.folio === body.folio && x.appointment.doctor === MOCK_REQUEST_DOCTOR);
  if (!entry) throw new AppError('APPOINTMENT_NOT_FOUND', 'La cita no existe para este doctor.');
  const a = entry.appointment;
  if (effectiveStatus(a) !== 'Pagada pendiente por atender' || Date.now() >= Date.parse(a.startAt)) throw new AppError('CANCEL_REQUEST_NOT_ALLOWED');
  // Accepted reading of 2026-12-05 (P-34 still open): a free follow-up or replacement appointment (D-80, price 0) takes no doctor request xd
  if (a.price === 0) throw new AppError('CANCEL_REQUEST_NOT_ALLOWED');
  if (cancelRequests.some((r) => r.folio === a.folio && r.state === 'pending')) throw new AppError('CANCEL_REQUEST_ALREADY_PENDING');
  const requestedAt = toOffsetIso(new Date());
  const patient = patientCards.find((p) => p.id === entry.patientId)?.name ?? '';
  cancelRequests.push({ requestId: ++lastRequestId, folio: a.folio, patient, startAt: a.startAt, reason: body.reason, state: 'pending', requestedAt, decidedAt: null, rejectionReason: null, doctor: a.doctor, decidedBy: null, decidedByIdentifier: null, entry });
  return { requestId: lastRequestId, folio: a.folio, state: 'pending', requestedAt };
}

export function listReceptionCancellationRequests(): ReceptionCancellationRequestItem[] {
  return cancelRequests
    .map((r): ReceptionCancellationRequestItem => ({
      ...toReceptionBase(r),
      doctor: r.doctor,
      canDecide: isMockOpen(r),
    }))
    .sort((a, b) => Number(b.canDecide) - Number(a.canDecide) || b.requestedAt.localeCompare(a.requestedAt) || b.requestId - a.requestId); // same order as the database view xd
}

export function decideCancellationRequest(requestId: number, body: DecideCancellationRequest, decider: { name: string; identifier: string | null }): DecideCancellationResponse {
  const r = cancelRequests.find((x) => x.requestId === requestId);
  if (!r) throw new AppError('APPOINTMENT_NOT_FOUND', 'La solicitud no existe.');
  const reason = body.reason?.trim() ?? '';
  if (body.decision === 'reject' && (reason.length === 0 || reason.length > 300)) throw new AppError('VALIDATION_ERROR');
  if (r.state !== 'pending') throw new AppError('CANCEL_REQUEST_NOT_PENDING');
  const a = r.entry.appointment;
  if (effectiveStatus(a) !== 'Pagada pendiente por atender') throw new AppError('CANCEL_REQUEST_APPOINTMENT_CHANGED');
  const startMs = Date.parse(a.startAt);
  if (Date.now() >= startMs) throw new AppError('CANCEL_REQUEST_TOO_LATE');
  // A pending request on a free appointment (from before the change) can only be rejected: approving it is not allowed (P-34 reading) xd
  if (body.decision === 'approve' && a.price === 0) throw new AppError('CANCEL_REQUEST_NOT_ALLOWED');
  const now = toOffsetIso(new Date());
  r.decidedAt = now;
  r.decidedBy = decider.name; // the session's receptionist (M1), not a configured demo actor xd
  r.decidedByIdentifier = decider.identifier;
  if (body.decision === 'reject') {
    r.state = 'rejected';
    r.rejectionReason = reason;
    return { requestId, state: 'rejected', folio: a.folio, appointmentStatus: a.status, refundAmount: 0, refundState: null };
  }
  r.state = 'approved';
  a.status = DOCTOR_CANCELED_STATUS;
  cancelledAtOf.set(a.folio, now);
  const e = r.entry;
  releaseBooking(e);
  refunds.push({ patientId: e.patientId, refundId: ++lastRefundId, folio: a.folio, specialty: a.specialty, doctor: a.doctor, paidAmount: a.price, percent: 100, amount: a.price, origin: 'doctor_cancellation', state: 'processing', requestedAt: now, executedAt: null });
  canceledLog.push({ folio: a.folio, status: DOCTOR_CANCELED_STATUS, patient: r.patient, doctor: a.doctor, startAt: a.startAt, canceledAt: now, canceledBy: 'receptionist', refundAmount: a.price, appointment: a });
  return { requestId, state: 'approved', folio: a.folio, appointmentStatus: DOCTOR_CANCELED_STATUS, refundAmount: a.price, refundState: 'processing' };
}

// Online payment (SPEC-012, M3) in memory: the same rules as 014_pagos_en_linea.sql, but nothing here proves the real behavior (the SQL tests do) xd
const PAID_STATUSES = new Set(['Pagada pendiente por atender', 'Atendida', 'No acudió', 'Atención incompleta']);
const EXPIRED_STATUS = 'Cancelada por falta de pago';
const paymentKeys = new Map<string, PayAppointmentResponse>(); // `${folio}:${key}` -> the stored result xd
const paidAtMs = new Map<string, number>(); // folio -> instant of the payment made in this process xd
// Folios whose payment line is paid: kept apart from the appointment status, because canceling a paid appointment leaves the payment in place (SQL: the line stays paid) xd
// Seeded payment-line state, explicit and apart from the status: CIT-2026-000098 was paid and then canceled before startup (its 500 MXN refund is in recentCancellations) xd
const SEEDED_PAID_THEN_CANCELED = new Set(['CIT-2026-000098']);
const paidLines = new Set<string>(history.filter((h) => PAID_STATUSES.has(h.appointment.status) || SEEDED_PAID_THEN_CANCELED.has(h.appointment.folio)).map((h) => h.appointment.folio));
const latePaid = new Set<string>(); // folios that already received a late payment and its refund (a second attempt is a duplicate) xd

function paymentStateOf(a: MockAppointment): PaymentState {
  if (a.price === 0) return 'none';
  const status = effectiveStatus(a);
  if (paidLines.has(a.folio) || PAID_STATUSES.has(status)) return 'paid';
  if (status === 'Agendada pendiente de pago') return 'issued';
  if (status === EXPIRED_STATUS) return 'expired';
  return 'canceled';
}

export function payAppointment(folio: string, patientId: number, key: string): PayAppointmentResponse {
  const e = findOwn(folio, patientId);
  const a = e.appointment;
  const stored = paymentKeys.get(`${folio}:${key}`);
  if (stored) return { ...stored, replayed: true };
  if (a.price === 0) throw new AppError('PAYMENT_NOT_APPLICABLE');
  const status = effectiveStatus(a);
  const now = new Date();
  let body: PayAppointmentResponse;
  if (paidLines.has(folio) || PAID_STATUSES.has(status) || latePaid.has(folio)) {
    // The line is already paid (or its late payment was already received): nothing is charged again xd
    body = { folio, outcome: 'duplicate', appointmentStatus: status, paymentState: paymentStateOf(a), amount: a.price, paidAt: null, transactionId: null, refundAmount: null, refundState: null, replayed: false };
  } else if (status === 'Agendada pendiente de pago') {
    a.status = 'Pagada pendiente por atender';
    a.paymentReference = null;
    a.paymentDeadline = null;
    paidAtMs.set(folio, now.getTime());
    paidLines.add(folio);
    body = { folio, outcome: 'matched', appointmentStatus: a.status, paymentState: 'paid', amount: a.price, paidAt: toOffsetIso(now), transactionId: `SIMTXN-${key.replace(/-/g, '')}`, refundAmount: null, refundState: null, replayed: false };
  } else {
    // D-24: a verified payment that cannot be applied is refunded in full; the appointment is never reactivated xd
    if (status === EXPIRED_STATUS && a.status !== EXPIRED_STATUS) {
      a.status = EXPIRED_STATUS;
      a.paymentReference = null;
      a.paymentDeadline = null;
      releaseBooking(e); // the expiry frees the slot and the pending mark (RN-06, SPEC-012/CA-07) xd
    }
    latePaid.add(folio);
    refunds.push({ patientId: e.patientId, refundId: ++lastRefundId, folio, specialty: a.specialty, doctor: a.doctor, paidAmount: a.price, percent: 100, amount: a.price, origin: 'unapplied_payment', state: 'processing', requestedAt: toOffsetIso(now), executedAt: null });
    body = { folio, outcome: 'late', appointmentStatus: a.status, paymentState: paymentStateOf(a), amount: a.price, paidAt: null, transactionId: `SIMTXN-${key.replace(/-/g, '')}`, refundAmount: a.price, refundState: 'processing', replayed: false };
  }
  paymentKeys.set(`${folio}:${key}`, body);
  return body;
}

export function appointmentDetail(folio: string, patientId: number): AppointmentPaymentDetail {
  const a = findOwn(folio, patientId).appointment;
  const state = paymentStateOf(a);
  const pending = effectiveStatus(a) === 'Agendada pendiente de pago';
  const paid = paidAtMs.get(folio);
  return {
    folio,
    appointmentStatus: effectiveStatus(a),
    paymentState: state,
    paymentReference: pending ? a.paymentReference : null,
    paymentDeadline: pending ? a.paymentDeadline : null,
    amount: a.price,
    currency: 'MXN',
    paidAt: state === 'paid' && paid !== undefined ? toOffsetIso(new Date(paid)) : null,
    receiptAvailable: state === 'paid',
    isFree: a.price === 0,
  };
}

// ---- Lists of M4-C and the appointment receipt (mock mode) xd
export function registryRows(): ArrivalRegistryItem[] {
  return listArrivals().map((a): ArrivalRegistryItem => ({
    kind: 'consultation', itemId: a.appointmentId, folio: a.folio, patient: a.patient, isMinor: a.isMinor, guardianId: a.guardianId, guardianName: a.guardianName,
    doctor: a.doctor, service: null, place: a.room, technician: null, startAt: a.startAt, endAt: a.endAt, localDate: a.startAt.slice(0, 10), shift: 'Matutino',
    statusCode: a.status === 'Pagada pendiente por atender' ? '2' : a.status === 'Agendada pendiente de pago' ? '1' : '3', status: a.status, paid: a.paid, isFree: false,
    channel: 'online', arrivedAt: a.arrivedAt,
    windowState: a.arrivedAt ? 'arrived' : a.status !== 'Pagada pendiente por atender' ? 'not_applicable' : a.windowOpen ? 'open' : 'before',
  }));
}

export function listArrivalRegistry(date: string): ArrivalRegistryItem[] {
  return registryRows().filter((r) => r.localDate === date);
}

// The patient id of each fictional arrival row (041, item 9); the real one comes from the view xd
const ARRIVAL_PATIENT_ID: Record<string, number> = {
  'Paciente Demo Adulto': 1, 'Paciente Demo Menor': 2, 'Paciente Demo Pendiente': 11, 'Paciente Demo Registrado': 12, 'Paciente Demo Vencido': 13, 'Paciente Demo Temprano': 14,
};

function asDoctorItem(r: ArrivalRegistryItem): DoctorConsultationItem {
  return {
    appointmentId: r.itemId, folio: r.folio, patientId: ARRIVAL_PATIENT_ID[r.patient] ?? 0, patient: r.patient, isMinor: r.isMinor, startAt: r.startAt, endAt: r.endAt, localDate: r.localDate, room: r.place,
    statusCode: r.statusCode, status: r.status, isFree: r.isFree, arrivedAt: r.arrivedAt,
    consultationState: r.statusCode === '2' ? 'not_started' : 'not_applicable',
  };
}

export function listDoctorConsultations(date: string): DoctorConsultationItem[] {
  return listArrivalRegistry(date).filter((r) => r.doctor === 'Dr. Demo Uno').map(asDoctorItem);
}

// A range of local days, either end open (041, item 3): no carry-over of the "to close" rows and no limit of days; the doctor's own consultations only xd
export function listDoctorConsultationsRange(from: string | null, to: string | null): DoctorConsultationItem[] {
  return registryRows()
    .filter((r) => r.doctor === 'Dr. Demo Uno' && (from === null || r.localDate >= from) && (to === null || r.localDate <= to))
    .map(asDoctorItem);
}

// Receipt data of an own appointment; only a paid one has it (51112); a foreign or unknown folio is APPOINTMENT_NOT_FOUND (51019) xd
export function receiptData(folio: string, patientId: number): AppointmentReceiptData {
  const e = findOwn(folio, patientId);
  const a = e.appointment;
  if (paymentStateOf(a) !== 'paid') throw new AppError('RECEIPT_NOT_AVAILABLE');
  const paid = paidAtMs.get(folio);
  return {
    folio, patient: patientCards.find((p) => p.id === e.patientId)?.name ?? '', specialty: a.specialty, doctor: a.doctor, startAt: a.startAt, endAt: a.endAt,
    room: a.room ?? '', appointmentStatus: effectiveStatus(a), amount: a.price, currency: 'MXN', paidAt: paid !== undefined ? toOffsetIso(new Date(paid)) : null,
    transactionId: 'SIMTXN-DEMO', paymentReference: null, policyName: 'Política de cancelación vigente', fullRefundHours: REFUND_BANDS_H.full, partialRefundHours: REFUND_BANDS_H.partial,
    fullRefundPercent: 100, partialRefundPercent: 50, lateRefundPercent: 0,
  };
}

// ---- Public payment by folio and payment reference (041, D-139; usp_consultar_pago_publico and usp_pagar_cita_publico) xd
// The reference of each online payment line, kept apart from the appointment because paying clears the appointment's own copy (the database keeps the line after it is paid) xd
const publicLines = new Map<string, { reference: string; deadline: string }>();

const PUBLIC_STATUS: Record<PaymentState, PublicPaymentStatus['status'] | null> = { issued: 'pending', paid: 'paid', expired: 'expired', canceled: 'canceled', none: null };

// One failure for every miss: unknown folio, a reference of another appointment, a bad format, or an appointment with no payment line (a free one) xd
function publicEntry(folio: string, reference: string): { entry: OwnEntry; deadline: string } {
  const line = publicLines.get(folio);
  const entry = [...history, ...booked].find((x) => x.appointment.folio === folio);
  if (!line || line.reference !== reference || !entry) throw new AppError('PUBLIC_PAYMENT_NOT_FOUND');
  return { entry, deadline: line.deadline };
}

export function publicLookup(folio: string, reference: string): PublicPaymentStatus {
  const { entry, deadline } = publicEntry(folio, reference);
  const status = PUBLIC_STATUS[paymentStateOf(entry.appointment)];
  if (status === null) throw new AppError('PUBLIC_PAYMENT_NOT_FOUND');
  return { amount: entry.appointment.price, currency: 'MXN', paymentDeadline: deadline, status };
}

export function publicPay(folio: string, reference: string, key: string): PublicPaymentResult {
  const { entry } = publicEntry(folio, reference);
  const r = payAppointment(folio, entry.patientId, key);
  return { outcome: r.outcome, status: PUBLIC_STATUS[r.paymentState] ?? 'pending', amount: r.amount, currency: 'MXN', paidAt: r.paidAt };
}
