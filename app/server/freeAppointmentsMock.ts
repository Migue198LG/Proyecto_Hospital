// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory implementation of the free follow-up and free replacement (SPEC-006; D-80, D-101, D-102) for USE_MOCKS=true: fictional benefits that follow the same
// error order as 029_reposicion_gratuita.sql (benefit state before doctor before date rules). It does not check the doctor's schedule or overlaps: the database does,
// and prueba_reposicion_gratuita.sql proves it. Mock answers do NOT prove the real behavior. xd
import type { BookFreeAppointmentRequest, FreeAppointmentResponse, FreeBenefitItem, FreeBenefitState, IncompleteRefundResult } from '../shared/contract.js';
import { assertCanActForPatient } from './auth.js';
import { AppError } from './errors.js';
import type { Actor } from './identity.js';
import { addIncompleteRefund } from './mocks.js';
import { toOffsetIso } from './time.js';

interface MockBenefit extends Omit<FreeBenefitItem, 'openedAt' | 'deadline' | 'originalStartAt' | 'state' | 'canBook' | 'caseReason' | 'declaredBy' | 'choiceAt'> {
  hoursSinceOpened: number;
  state: FreeBenefitState;
  /** 041: the original had an online payment to refund; a free replacement does not (INCOMPLETE_CASE_NO_PAYMENT, open question 4) */
  paid?: boolean;
  /** Incomplete consultations only: the case reason and who opened it; the system's reason is the fixed text (D-79) */
  caseReason?: string;
  declaredBy?: FreeBenefitItem['declaredBy'];
  /** Hours after opening at which the patient chose; set with refund_chosen */
  choiceAfterHours?: number;
  price?: number;
}

const SYSTEM_REASON = 'No se cerró dentro de la ventana clínica de 24 horas'; // the same text as the database xd

// specialtyId by doctor, as the mock doctors of mocks.ts xd
const DOCTOR_SPECIALTY: Record<number, number> = { 1: 1, 2: 1, 3: 2, 4: 3, 5: 4 };
const DOCTOR_NAME: Record<number, string> = { 1: 'Dr. Demo Uno', 2: 'Dra. Demo Dos', 3: 'Dra. Demo Tres', 4: 'Dr. Demo Cuatro', 5: 'Dra. Demo Cinco' };
const DAY = 86_400_000;
const HOUR = 3_600_000;

function seed(): MockBenefit[] {
  return [
    { folio: 'CIT-2026-000201', reason: 'no_show', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 1, originalDoctor: DOCTOR_NAME[1]!, hoursSinceOpened: 12, state: 'available', freeFolio: null },
    { folio: 'CIT-2026-000202', reason: 'incomplete_consultation', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 2, originalDoctor: DOCTOR_NAME[2]!, hoursSinceOpened: 30, state: 'available', freeFolio: null, caseReason: SYSTEM_REASON, declaredBy: 'system' },
    { folio: 'CIT-2026-000203', reason: 'no_show', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 1, originalDoctor: DOCTOR_NAME[1]!, hoursSinceOpened: 100, state: 'expired', freeFolio: null },
    { folio: 'CIT-2026-000204', reason: 'incomplete_consultation', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 1, originalDoctor: DOCTOR_NAME[1]!, hoursSinceOpened: 20, state: 'refund_chosen', freeFolio: null, caseReason: 'El doctor tuvo que atender una urgencia', declaredBy: 'doctor', choiceAfterHours: 2 },
    { folio: 'CIT-2026-000205', reason: 'no_show', patientId: 2, specialtyId: 2, specialty: 'Pediatría', originalDoctorId: 3, originalDoctor: DOCTOR_NAME[3]!, hoursSinceOpened: 5, state: 'available', freeFolio: null },
    // An incomplete consultation of a FREE replacement: there was no online payment, so the refund is not offered (INCOMPLETE_CASE_NO_PAYMENT; open question 4) xd
    // Another patient's incomplete consultation (patient 3, not linked to the demo account): the refund answers it exactly as an unknown folio xd
    { folio: 'CIT-2026-000207', reason: 'incomplete_consultation', patientId: 3, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 1, originalDoctor: DOCTOR_NAME[1]!, hoursSinceOpened: 8, state: 'available', freeFolio: null, caseReason: 'Falla del equipo', declaredBy: 'receptionist' },
    { folio: 'CIT-2026-000206', reason: 'incomplete_consultation', patientId: 1, specialtyId: 1, specialty: 'Medicina general', originalDoctorId: 2, originalDoctor: DOCTOR_NAME[2]!, hoursSinceOpened: 10, state: 'available', freeFolio: null, caseReason: 'Falla del equipo', declaredBy: 'receptionist', paid: false },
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
  const { hoursSinceOpened: _h, paid: _p, price: _pr, choiceAfterHours, caseReason, declaredBy, ...rest } = b;
  // Past the 48 hours an available benefit reads as expired, like the database function xd
  const state: FreeBenefitState = b.state === 'available' && opened + 48 * HOUR < Date.now() ? 'expired' : b.state;
  return {
    ...rest, caseReason: caseReason ?? null, declaredBy: declaredBy ?? 'system', choiceAt: choiceAfterHours === undefined ? null : toOffsetIso(new Date(opened + choiceAfterHours * HOUR)), // a No-show is the system's (D-102)
    state, canBook: state === 'available' && mayBook(actor, b.patientId), originalStartAt: toOffsetIso(new Date(opened - 15 * 60_000)), openedAt: toOffsetIso(new Date(opened)), deadline: toOffsetIso(new Date(opened + 48 * HOUR)) };
}

// POST /api/appointments/:folio/incomplete-refund (D-79): the patient, or the guardian of a minor, chooses the 100 % refund. The order follows usp_elegir_reembolso_consulta_incompleta: the
// folio (51019), the actor (also 51019: the own record or a guardian of a minor, never of an adult; it must not tell the two apart), the case (51304: a No-show opens none), a repeat of the same choice answers the same row
// with replayed (no new refund), a follow-up already chosen or used is 51305, no online payment is 51306. The 48-hour limit does not apply to the refund (D-79) xd
export function chooseIncompleteRefund(folio: string, actor: Actor): IncompleteRefundResult {
  const b = benefits.find((x) => x.folio === folio);
  // An unknown folio and another patient's folio are the same 51019, so the folio's existence is not revealed (029; the database checks the actor before the global lock) xd
  if (!b || !mayBook(actor, b.patientId)) throw new AppError('APPOINTMENT_NOT_FOUND');
  if (b.reason !== 'incomplete_consultation') throw new AppError('INCOMPLETE_CASE_NOT_FOUND');
  const opened = createdAt - b.hoursSinceOpened * HOUR;
  const price = b.price ?? (b.specialtyId === 1 ? 500 : 600);
  if (b.state === 'refund_chosen') {
    const at = opened + (b.choiceAfterHours ?? 0) * HOUR;
    return { folio, caseState: 'closed', choice: 'refund', choiceAt: toOffsetIso(new Date(at)), refundAmount: price, refundState: 'processing', replayed: true };
  }
  if (b.state === 'used' || b.state === 'forfeited') throw new AppError('INCOMPLETE_CASE_NOT_AWAITING');
  if (b.paid === false) throw new AppError('INCOMPLETE_CASE_NO_PAYMENT');
  const choiceMs = Date.now();
  b.state = 'refund_chosen';
  b.choiceAfterHours = (choiceMs - opened) / HOUR;
  addIncompleteRefund(b.patientId, folio, b.specialty, b.originalDoctor, price);
  return { folio, caseState: 'closed', choice: 'refund', choiceAt: toOffsetIso(new Date(choiceMs)), refundAmount: price, refundState: 'processing', replayed: false };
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
