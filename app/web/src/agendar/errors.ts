// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { ErrorCode } from '../../../shared/contract.js';
import { ApiClientError } from '../api.js';

const TITLES: Record<ErrorCode, string> = {
  SLOT_TAKEN: 'Ese horario ya no está disponible.',
  PENDING_WITH_SAME_DOCTOR: 'No se pudo agendar esta cita.',
  OUTSIDE_DOCTOR_SCHEDULE: 'Ese horario está fuera del horario del médico.',
  TOO_SOON_48H: 'La cita debe agendarse con al menos 48 horas de anticipación.',
  TOO_FAR_3_MONTHS: 'La cita no puede agendarse con más de 3 meses de anticipación.',
  AGE_SPECIALTY_MISMATCH: 'Esta especialidad no corresponde a la edad de la persona.',
  DOCTOR_OR_SPECIALTY_INACTIVE: 'El médico o la especialidad ya no está disponible.',
  PATIENT_INACTIVE: 'Esta cuenta está inactiva y no puede agendar citas.',
  VALIDATION_ERROR: 'Faltan datos o no son válidos.',
  INTERNAL_ERROR: 'No se pudo agendar la cita. Intente de nuevo.',
};

const STATUS: Record<ErrorCode, number> = {
  SLOT_TAKEN: 409, PENDING_WITH_SAME_DOCTOR: 409, OUTSIDE_DOCTOR_SCHEDULE: 422,
  TOO_SOON_48H: 422, TOO_FAR_3_MONTHS: 422, AGE_SPECIALTY_MISMATCH: 422,
  DOCTOR_OR_SPECIALTY_INACTIVE: 422, PATIENT_INACTIVE: 403,
  VALIDATION_ERROR: 400, INTERNAL_ERROR: 500,
};

export function getErrorCode(error: unknown): ErrorCode {
  return error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR';
}
export function getErrorMessage(error: unknown): string {
  return error instanceof Error ? error.message : 'Ocurrió un error inesperado.';
}
export function errorTitle(code: ErrorCode): string { return TITLES[code]; }
export function errorStatus(code: ErrorCode): number { return STATUS[code]; }
