// Owner: team admin-caja (UI-A08). Other teams change this file only through a reviewed PR. xd
// Panel title for each server error; Record<ErrorCode, string> makes the compiler require every code. xd
import type { ErrorCode } from '../../../shared/contract.js';
import { ApiClientError } from '../api.js';

const ERROR_TITLES: Record<ErrorCode, string> = {
  SLOT_TAKEN: 'No se pudo cargar la revisión.',
  OUTSIDE_DOCTOR_SCHEDULE: 'No se pudo cargar la revisión.',
  TOO_SOON_48H: 'No se pudo cargar la revisión.',
  TOO_FAR_3_MONTHS: 'No se pudo cargar la revisión.',
  PENDING_WITH_SAME_DOCTOR: 'No se pudo cargar la revisión.',
  AGE_SPECIALTY_MISMATCH: 'No se pudo cargar la revisión.',
  PATIENT_INACTIVE: 'No se pudo cargar la revisión.',
  DOCTOR_OR_SPECIALTY_INACTIVE: 'No se pudo cargar la revisión.',
  VALIDATION_ERROR: 'No se pudo cargar la revisión.',
  NOT_FOUND: 'No se encontró la revisión.',
  OUTSIDE_HOSPITAL_NETWORK: 'Acceso solo desde la red del hospital.',
  DB_UNAVAILABLE: 'La base de datos no está disponible.',
  AGENDA_BUSY: 'No se pudo cargar la revisión.',
  CHECKIN_NOT_PAID: 'La cita no está pagada.',
  CHECKIN_ALREADY_DONE: 'La llegada ya fue registrada.',
  CHECKIN_WRONG_STATUS: 'La cita no está en estado para registrar la llegada.',
  CHECKIN_OUTSIDE_WINDOW: 'Fuera de la ventana de llegada.',
  CHECKIN_GUARDIAN_REQUIRED: 'Un menor necesita a su tutor presente.',
  CANCEL_NOT_ALLOWED: 'No se pudo cargar la revisión.',
  CANCEL_AFTER_START: 'No se pudo cargar la revisión.',
  APPOINTMENT_NOT_FOUND: 'No se pudo cargar la revisión.',
  REFUND_ALREADY_EXISTS: 'No se pudo cargar la revisión.',
  CANCEL_ACCOUNT_UNAUTHORIZED: 'No se pudo cargar la revisión.',
  CANCEL_REQUEST_NOT_ALLOWED: 'No se pudo cargar la revisión.',
  CANCEL_REQUEST_ALREADY_PENDING: 'No se pudo cargar la revisión.',
  CANCEL_REQUEST_NOT_PENDING: 'No se pudo cargar la revisión.',
  CANCEL_REQUEST_APPOINTMENT_CHANGED: 'No se pudo cargar la revisión.',
  CANCEL_REQUEST_TOO_LATE: 'No se pudo cargar la revisión.',
  LOGIN_FORMAT_INVALID: 'No se pudo cargar la revisión.',
  LOGIN_FAILED: 'No se pudo cargar la revisión.',
  ACCOUNT_INACTIVE: 'No se pudo cargar la revisión.',
  SESSION_INVALID: 'No se pudo cargar la revisión.',
  FORBIDDEN_ROLE: 'No se pudo cargar la revisión.',
  PATIENT_ACCESS_DENIED: 'No se pudo cargar la revisión.',
  PASSWORD_STALE: 'No se pudo cargar la revisión.',
  CURRENT_PASSWORD_WRONG: 'No se pudo cargar la revisión.',
  EMAIL_TAKEN: 'No se pudo cargar la revisión.',
  ACCOUNT_ACTION_NOT_ALLOWED: 'No se pudo cargar la revisión.',
  ACCOUNT_STATE_UNCHANGED: 'No se pudo cargar la revisión.',
  ACCOUNT_NOT_FOUND: 'No se pudo cargar la revisión.',
  ORIGIN_REJECTED: 'No se pudo cargar la revisión.',
  RATE_LIMITED: 'No se pudo cargar la revisión.',
  SALE_TOTAL_CHANGED: 'No se pudo cargar la revisión.',
  INSUFFICIENT_STOCK: 'No se pudo cargar la revisión.',
  PRESCRIPTION_VERIFICATION_INVALID: 'No se pudo cargar la revisión.',
  PRESCRIPTION_NOT_FOUND: 'No se pudo cargar la revisión.',
  MEDICATION_UNAVAILABLE: 'No se pudo cargar la revisión.',
  COLLECTION_TOKEN_CONFLICT: 'No se pudo cargar la revisión.',
  SALE_NOT_FOUND: 'No se pudo cargar la revisión.',
  CASHIER_ACTOR_UNAVAILABLE: 'No se pudo cargar la revisión.',
  BUYER_NOT_FOUND: 'No se pudo cargar la revisión.',
  IMMUTABLE_RECORD: 'No se pudo cargar la revisión.',
  PAYMENT_KEY_REUSED: 'No se pudo cargar la revisión.',
  PAYMENT_NOT_APPLICABLE: 'No se pudo cargar la revisión.',
  RECEIPT_NOT_AVAILABLE: 'No se pudo cargar la revisión.',
  CONSULTATION_NOT_CHECKED_IN: 'Recepción aún no registra la llegada del paciente.',
  CONSULTATION_WRONG_STATUS: 'La cita no está en estado de consulta.',
  CONSULTATION_STALE_REVISION: 'Hay una versión más reciente de la consulta. Recárguela.',
  CONSULTATION_NOT_IN_PROGRESS: 'La consulta ya no está en curso.',
  CONSULTATION_WINDOW_CLOSED: 'Terminó la ventana de 24 horas: la consulta quedó incompleta.',
  CONSULTATION_REQUIRED_FIELDS: 'Para cerrar faltan diagnóstico, tratamiento, duración o desenlace.',
  INCOMPLETE_DECLARATION_NOT_ALLOWED: 'No se puede declarar incompleta esta consulta.',
  CONSULTATION_PRESCRIPTION_NOT_FOUND: 'La receta no existe.',
  PRESCRIPTION_IMMUTABLE: 'Una receta emitida no se puede cambiar.',
  CONSULTATION_BEFORE_START: 'La consulta no puede empezar antes de la hora programada.',
  INTERNAL_ERROR: 'No se pudo cargar la revisión.',
};

// api.ts turns network failures into INTERNAL_ERROR; anything else unexpected is shown the same way. xd
export function errorCode(error: unknown): ErrorCode {
  return error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR';
}

export function errorTitle(code: ErrorCode): string {
  return ERROR_TITLES[code];
}
