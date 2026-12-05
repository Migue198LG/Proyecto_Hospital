// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
// Panel title for each server error; Record<ErrorCode, string> makes the compiler require every code. xd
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
  NOT_FOUND: 'No encontramos lo que buscaba.',
  OUTSIDE_HOSPITAL_NETWORK: 'Esta función solo está disponible dentro de la red del hospital.',
  DB_UNAVAILABLE: 'El sistema no está disponible en este momento.',
  AGENDA_BUSY: 'La agenda está ocupada en este momento.',
  CHECKIN_NOT_PAID: 'La cita no está pagada.',
  CHECKIN_ALREADY_DONE: 'La llegada ya fue registrada.',
  CHECKIN_WRONG_STATUS: 'La cita no está en estado para registrar la llegada.',
  CHECKIN_OUTSIDE_WINDOW: 'Fuera de la ventana de llegada.',
  CHECKIN_GUARDIAN_REQUIRED: 'Un menor necesita a su tutor presente.',
  CANCEL_NOT_ALLOWED: 'Esta cita no se puede cancelar en su estado actual.',
  CANCEL_AFTER_START: 'La cita ya comenzó y no se puede cancelar.',
  APPOINTMENT_NOT_FOUND: 'La cita no existe.',
  REFUND_ALREADY_EXISTS: 'Ya existe un reembolso para este pago.',
  CANCEL_ACCOUNT_UNAUTHORIZED: 'No hay una cuenta autorizada para cancelar esta cita.',
  CANCEL_REQUEST_NOT_ALLOWED: 'No se pudo completar la operación.',
  CANCEL_REQUEST_ALREADY_PENDING: 'No se pudo completar la operación.',
  CANCEL_REQUEST_NOT_PENDING: 'No se pudo completar la operación.',
  CANCEL_REQUEST_APPOINTMENT_CHANGED: 'No se pudo completar la operación.',
  CANCEL_REQUEST_TOO_LATE: 'No se pudo completar la operación.',
  LOGIN_FORMAT_INVALID: 'No se pudo completar la operación.',
  LOGIN_FAILED: 'El acceso o la contraseña no son correctos.',
  ACCOUNT_INACTIVE: 'Esta cuenta está inactiva.',
  SESSION_INVALID: 'Su sesión venció. Inicie sesión de nuevo.',
  FORBIDDEN_ROLE: 'Su cuenta no tiene permiso para esta función.',
  PATIENT_ACCESS_DENIED: 'No tiene acceso a este paciente.',
  PASSWORD_STALE: 'No se pudo completar la operación.',
  CURRENT_PASSWORD_WRONG: 'No se pudo completar la operación.',
  EMAIL_TAKEN: 'No se pudo completar la operación.',
  ACCOUNT_ACTION_NOT_ALLOWED: 'No se pudo completar la operación.',
  ACCOUNT_STATE_UNCHANGED: 'No se pudo completar la operación.',
  ACCOUNT_NOT_FOUND: 'No se pudo completar la operación.',
  ORIGIN_REJECTED: 'No se pudo completar la operación.',
  RATE_LIMITED: 'No se pudo completar la operación.',
  SALE_TOTAL_CHANGED: 'No se pudo completar la operación.',
  INSUFFICIENT_STOCK: 'No se pudo completar la operación.',
  PRESCRIPTION_VERIFICATION_INVALID: 'No se pudo completar la operación.',
  PRESCRIPTION_NOT_FOUND: 'No se pudo completar la operación.',
  MEDICATION_UNAVAILABLE: 'No se pudo completar la operación.',
  COLLECTION_TOKEN_CONFLICT: 'No se pudo completar la operación.',
  SALE_NOT_FOUND: 'No se pudo completar la operación.',
  CASHIER_ACTOR_UNAVAILABLE: 'No se pudo completar la operación.',
  BUYER_NOT_FOUND: 'No se pudo completar la operación.',
  IMMUTABLE_RECORD: 'No se pudo completar la operación.',
  PAYMENT_KEY_REUSED: 'No se pudo completar la operación.',
  PAYMENT_NOT_APPLICABLE: 'No se pudo completar la operación.',
  RECEIPT_NOT_AVAILABLE: 'No se pudo completar la operación.',
  INTERNAL_ERROR: 'No se pudo agendar la cita. Intente de nuevo.',
};

export function getErrorCode(error: unknown): ErrorCode {
  return error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR';
}
export function getErrorMessage(error: unknown): string {
  return error instanceof Error ? error.message : 'Ocurrió un error inesperado.';
}
export function errorTitle(code: ErrorCode): string { return TITLES[code]; }
