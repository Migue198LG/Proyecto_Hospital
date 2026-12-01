// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import type { BookAppointmentRequest, BookAppointmentResponse, DemoPatient, Doctor, PatientAppointment, Slot, Specialty } from '../shared/contract.js';
import { AppError } from './errors.js';
import { toOffsetIso } from './time.js';

// All names below are fictional. Used only when USE_MOCKS=true. xd

const specialties: Specialty[] = [
  { id: 1, code: 'MG', name: 'Medicina General', price: 450 },
  { id: 2, code: 'PED', name: 'Pediatría', price: 550 },
  { id: 3, code: 'GIN', name: 'Ginecología', price: 650 },
  { id: 4, code: 'CAR', name: 'Cardiología', price: 800 },
];

const patients: DemoPatient[] = [
  { id: 1, name: 'Paciente Demo Adulto', birthDate: '1990-05-15' },
  { id: 2, name: 'Paciente Demo Menor', birthDate: '2018-03-10' },
  { id: 3, name: 'Paciente Demo Inactivo', birthDate: '1985-01-01' },
];
const INACTIVE_PATIENT_ID = 3;
const INACTIVE_DOCTOR_ID = 99; // not listed, only reachable by id xd
const TAKEN_DOCTOR_ID = 1; // its 09:00 block always answers SLOT_TAKEN xd
const TAKEN_HOUR = 9;

const WEEKDAYS = ['Domingo', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];
const MORNING = { name: 'Matutino', hours: [7, 9, 11] };
const AFTERNOON = { name: 'Vespertino', hours: [13, 15, 17] };
const WORKDAYS = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes'];

interface MockDoctor extends Doctor {
  specialtyId: number;
  hours: number[];
}
const doctors: MockDoctor[] = [
  { id: 1, name: 'Dr. Demo Uno', specialtyId: 1, shift: MORNING.name, hours: MORNING.hours, days: WORKDAYS },
  { id: 2, name: 'Dra. Demo Dos', specialtyId: 1, shift: AFTERNOON.name, hours: AFTERNOON.hours, days: ['Lunes', 'Miércoles', 'Viernes'] },
  { id: 3, name: 'Dra. Demo Tres', specialtyId: 2, shift: MORNING.name, hours: MORNING.hours, days: WORKDAYS },
  { id: 4, name: 'Dr. Demo Cuatro', specialtyId: 3, shift: AFTERNOON.name, hours: AFTERNOON.hours, days: WORKDAYS },
  { id: 5, name: 'Dra. Demo Cinco', specialtyId: 4, shift: MORNING.name, hours: MORNING.hours, days: ['Martes', 'Jueves'] },
];

const pending = new Set<string>(); // "patientId:doctorId" of appointments booked in this process xd
let lastFolio = 122;

function ageOn(birthDate: string, now = new Date()): number {
  const b = new Date(`${birthDate}T00:00:00Z`);
  let age = now.getUTCFullYear() - b.getUTCFullYear();
  if (now.getUTCMonth() < b.getUTCMonth() || (now.getUTCMonth() === b.getUTCMonth() && now.getUTCDate() < b.getUTCDate())) age--;
  return age;
}

function specialtyAllowed(s: Specialty, patient: DemoPatient): boolean {
  const minor = ageOn(patient.birthDate) < 18;
  if (s.code === 'MG') return true;
  return s.code === 'PED' ? minor : !minor;
}

const weekdayOf = (date: string) => WEEKDAYS[new Date(`${date}T12:00:00-06:00`).getUTCDay()]!;

export function listDemoPatients(): DemoPatient[] {
  return patients;
}

export function listSpecialties(patientId?: number): Specialty[] {
  const patient = patients.find((p) => p.id === patientId);
  return patient ? specialties.filter((s) => specialtyAllowed(s, patient)) : specialties;
}

export function listDoctors(specialtyId: number): Doctor[] {
  return doctors
    .filter((d) => d.specialtyId === specialtyId)
    .map(({ id, name, shift, days }) => ({ id, name, shift, days }));
}

export function listSlots(doctorId: number, date: string): Slot[] {
  const doctor = doctors.find((d) => d.id === doctorId);
  if (!doctor || !doctor.days.includes(weekdayOf(date))) return [];
  // The taken block stays listed on purpose, so the UI can show a SLOT_TAKEN error. xd
  return doctor.hours.map((h) => {
    const hh = String(h).padStart(2, '0');
    const end = String(h + 2).padStart(2, '0');
    return { startAt: `${date}T${hh}:00:00-06:00`, endAt: `${date}T${end}:00:00-06:00` };
  });
}

export function bookAppointment(req: BookAppointmentRequest): BookAppointmentResponse {
  const patient = patients.find((p) => p.id === req.patientId);
  const specialty = specialties.find((s) => s.id === req.specialtyId);
  if (!patient || !specialty) throw new AppError('VALIDATION_ERROR');
  if (patient.id === INACTIVE_PATIENT_ID) throw new AppError('PATIENT_INACTIVE');
  if (req.doctorId === INACTIVE_DOCTOR_ID) throw new AppError('DOCTOR_OR_SPECIALTY_INACTIVE');
  const doctor = doctors.find((d) => d.id === req.doctorId);
  if (!doctor || doctor.specialtyId !== specialty.id) throw new AppError('VALIDATION_ERROR');
  if (!specialtyAllowed(specialty, patient)) throw new AppError('AGE_SPECIALTY_MISMATCH');

  const start = new Date(req.startAt);
  const hour = Number(req.startAt.slice(11, 13));
  const inSchedule = doctor.days.includes(weekdayOf(req.startAt.slice(0, 10))) && doctor.hours.includes(hour) && req.startAt.slice(14, 16) === '00';
  if (!inSchedule) throw new AppError('OUTSIDE_DOCTOR_SCHEDULE');

  const now = new Date();
  if (start.getTime() < now.getTime() + 48 * 3600 * 1000) throw new AppError('TOO_SOON_48H');
  const limit = new Date(now);
  limit.setMonth(limit.getMonth() + 3);
  if (start > limit) throw new AppError('TOO_FAR_3_MONTHS');

  if (pending.has(`${patient.id}:${doctor.id}`)) throw new AppError('PENDING_WITH_SAME_DOCTOR');
  if (doctor.id === TAKEN_DOCTOR_ID && hour === TAKEN_HOUR) throw new AppError('SLOT_TAKEN');

  pending.add(`${patient.id}:${doctor.id}`);
  const n = ++lastFolio;
  const result: BookAppointmentResponse = {
    folio: `CIT-2026-${String(n).padStart(6, '0')}`,
    status: 'Programada, pendiente de pago',
    paymentReference: `9000${String(n).padStart(16, '0')}`,
    paymentDeadline: toOffsetIso(new Date(now.getTime() + 8 * 3600 * 1000)), // 8-hour payment window shown in the Paciente canvas (UI-P04) xd
    price: specialty.price,
  };
  booked.push({
    patientId: patient.id,
    appointment: {
      folio: result.folio,
      specialty: specialty.name,
      doctor: doctor.name,
      startAt: req.startAt,
      endAt: `${req.startAt.slice(0, 11)}${String(hour + 2).padStart(2, '0')}:00:00-06:00`,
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
const history: { patientId: number; appointment: PatientAppointment }[] = [
  {
    patientId: 1,
    appointment: { folio: 'CIT-2026-000101', specialty: 'Medicina General', doctor: 'Dr. Demo Uno', startAt: '2026-09-14T09:00:00-06:00', endAt: '2026-09-14T11:00:00-06:00', room: 'Consultorio 2', status: 'Completada', paymentReference: null, paymentDeadline: null, price: 450 },
  },
  {
    patientId: 1,
    appointment: { folio: 'CIT-2026-000110', specialty: 'Cardiología', doctor: 'Dra. Demo Cinco', startAt: '2026-12-15T07:00:00-06:00', endAt: '2026-12-15T09:00:00-06:00', room: 'Consultorio 5', status: 'Programada, pagada', paymentReference: null, paymentDeadline: null, price: 800 },
  },
  {
    patientId: 1,
    appointment: { folio: 'CIT-2026-000098', specialty: 'Medicina General', doctor: 'Dra. Demo Dos', startAt: '2026-08-03T13:00:00-06:00', endAt: '2026-08-03T15:00:00-06:00', room: null, status: 'Cancelada', paymentReference: null, paymentDeadline: null, price: 450 },
  },
  {
    patientId: 2,
    appointment: { folio: 'CIT-2026-000105', specialty: 'Pediatría', doctor: 'Dra. Demo Tres', startAt: '2026-10-06T09:00:00-06:00', endAt: '2026-10-06T11:00:00-06:00', room: 'Consultorio 3', status: 'Completada', paymentReference: null, paymentDeadline: null, price: 550 },
  },
];
const booked: { patientId: number; appointment: PatientAppointment }[] = [];

export function listPatientAppointments(patientId: number): PatientAppointment[] {
  return [...history, ...booked]
    .filter((e) => e.patientId === patientId)
    .map((e) => e.appointment)
    .sort((a, b) => Date.parse(b.startAt) - Date.parse(a.startAt));
}
