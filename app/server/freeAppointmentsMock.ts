// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory implementation of the free follow-up and free replacement (SPEC-006; D-80, D-101, D-102) for USE_MOCKS=true: fictional benefits that follow the same
// error order as 029_reposicion_gratuita.sql (benefit state before doctor before date rules). It does not check the doctor's schedule or overlaps: the database does,
// and prueba_reposicion_gratuita.sql proves it. Mock answers do NOT prove the real behavior. xd
import type { BookFreeAppointmentRequest, FreeAppointmentResponse, FreeBenefitItem, FreeBenefitState } from '../shared/contract.js';
import { assertCanActForPatient } from './auth.js';
import { AppError } from './errors.js';
import type { Actor } from './identity.js';
import { toOffsetIso } from './time.js';

interface MockBenefit extends Omit<FreeBenefitItem, 'openedAt' | 'deadline' | 'originalStartAt' | 'state' | 'canBook'> {
  hoursSinceOpened: number;
  state: FreeBenefitState;
}

// specialtyId by doctor, as the mock doctors of mocks.ts xd
const DOCTOR_SPECIALTY: Record<number, number> = { 1: 1, 2: 1, 3: 2, 4: 3, 5: 4 };
const DOCTOR_NAME: Record<number, string> = { 1: 'Dr. Demo Uno', 2: 'Dra. Demo Dos', 3: 'Dra. Demo Tres', 4: 'Dr. Demo Cuatro', 5: 'Dra. Demo Cinco' };
const DAY = 86_400_000;
const HOUR = 3_600_000;

function seed(): MockBenefit[] {
  return [
    { folio: 'CIT-2026-000201', reason: 'no_show', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 1, originalDoctor: DOCTOR_NAME[1]!, hoursSinceOpened: 12, state: 'available', freeFolio: null },
    { folio: 'CIT-2026-000202', reason: 'incomplete_consultation', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 2, originalDoctor: DOCTOR_NAME[2]!, hoursSinceOpened: 30, state: 'available', freeFolio: null },
    { folio: 'CIT-2026-000203', reason: 'no_show', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 1, originalDoctor: DOCTOR_NAME[1]!, hoursSinceOpened: 100, state: 'expired', freeFolio: null },
    { folio: 'CIT-2026-000204', reason: 'incomplete_consultation', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 1, originalDoctor: DOCTOR_NAME[1]!, hoursSinceOpened: 20, state: 'refund_chosen', freeFolio: null },
    { folio: 'CIT-2026-000205', reason: 'no_show', patientId: 2, specialtyId: 2, specialty: 'Pediatría', originalDoctorId: 3, originalDoctor: DOCTOR_NAME[3]!, hoursSinceOpened: 5, state: 'available', freeFolio: null },
  ];
}

let benefits = seed();
let lastFolio = 300;
const createdAt = Date.now();

export function resetFreeAppointmentsMock(): void {
  benefits = seed();
  lastFolio = 300;
}

// The caller books for the own record or a linked minor, never for an adult ward (reception, with no actor, books for anyone) xd
function mayBook(actor: Actor | null, patientId: number): boolean {
  if (actor === null) return true;
  const entry = actor.patients.find((p) => p.patientId === patientId);
  return entry !== undefined && (entry.isOwn || entry.isMinor);
}

function toItem(b: MockBenefit, actor: Actor | null): FreeBenefitItem {
  const opened = createdAt - b.hoursSinceOpened * HOUR;
  const { hoursSinceOpened: _h, ...rest } = b;
  // Past the 48 hours an available benefit reads as expired, like the database function xd
  const state: FreeBenefitState = b.state === 'available' && opened + 48 * HOUR < Date.now() ? 'expired' : b.state;
  return { ...rest, state, canBook: state === 'available' && mayBook(actor, b.patientId), originalStartAt: toOffsetIso(new Date(opened - 15 * 60_000)), openedAt: toOffsetIso(new Date(opened)), deadline: toOffsetIso(new Date(opened + 48 * HOUR)) };
}

/** @param actor the session actor, or null for reception */
export function listFreeBenefits(patientId: number, actor: Actor | null): FreeBenefitItem[] {
  return benefits.filter((b) => b.patientId === patientId).map((b) => toItem(b, actor));
}

/** @param actor the session actor, or null for reception (any patient) */
export function bookFreeAppointment(folio: string, req: BookFreeAppointmentRequest, actor: Actor | null): FreeAppointmentResponse {
  const b = benefits.find((x) => x.folio === folio);
  // The same answer for another patient's folio and for a guardian of an adult, so existence is not revealed (the database gives 51019 in both) xd
  if (!b || (actor !== null && !actor.patients.some((p) => p.patientId === b.patientId))) throw new AppError('APPOINTMENT_NOT_FOUND');
  if (actor !== null) {
    try {
      assertCanActForPatient(actor, b.patientId, 'VALIDATION_ERROR');
    } catch {
      throw new AppError('APPOINTMENT_NOT_FOUND');
    }
  }
  if (b.state === 'used' || b.state === 'forfeited') throw new AppError('FREE_APPOINTMENT_ALREADY_USED');
  if (b.state === 'refund_chosen') throw new AppError('FREE_APPOINTMENT_REFUND_CHOSEN');
  if (b.state === 'expired') throw new AppError('FREE_APPOINTMENT_WINDOW_EXPIRED');
  if (createdAt - b.hoursSinceOpened * HOUR + 48 * HOUR < Date.now()) throw new AppError('FREE_APPOINTMENT_WINDOW_EXPIRED');
  const specialty = DOCTOR_SPECIALTY[req.doctorId];
  if (specialty === undefined) throw new AppError('VALIDATION_ERROR');
  if (specialty !== b.specialtyId) throw new AppError('FREE_APPOINTMENT_SPECIALTY_MISMATCH');
  const start = new Date(req.startAt);
  if (Number.isNaN(start.getTime())) throw new AppError('VALIDATION_ERROR');
  const local = toOffsetIso(start);
  if ((Number(local.slice(11, 13)) * 60 + Number(local.slice(14, 16))) % 30 !== 0 || local.slice(17, 19) !== '00') throw new AppError('VALIDATION_ERROR');
  if (start.getTime() < Date.now() + 2 * DAY) throw new AppError('TOO_SOON_48H');
  if (start.getTime() >= Date.now() + 92 * DAY) throw new AppError('TOO_FAR_3_MONTHS');
  const free = `CIT-2026-${String(++lastFolio).padStart(6, '0')}`;
  b.state = 'used';
  b.freeFolio = free;
  return { folio: free, status: 'Pagada pendiente por atender', price: 0, originalFolio: b.folio, reason: b.reason, startAt: toOffsetIso(start) };
}
