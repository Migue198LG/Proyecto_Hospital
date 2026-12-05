// Owner: team front-staff (Médico). Other teams change this file only through a reviewed PR. xd
// Spanish title of each server error for the agenda panel; the Record makes the compiler require every code. xd
import type { ErrorCode } from '../../../shared/contract.js';
import { ApiClientError } from '../api.js';

const ERROR_TITLES: Record<ErrorCode, string> = {
  SLOT_TAKEN: 'No se pudo cargar la agenda.',
  OUTSIDE_DOCTOR_SCHEDULE: 'No se pudo cargar la agenda.',
  TOO_SOON_48H: 'No se pudo cargar la agenda.',
  TOO_FAR_3_MONTHS: 'No se pudo cargar la agenda.',
  PENDING_WITH_SAME_DOCTOR: 'No se pudo cargar la agenda.',
  AGE_SPECIALTY_MISMATCH: 'No se pudo cargar la agenda.',
  PATIENT_INACTIVE: 'No se pudo cargar la agenda.',
  DOCTOR_OR_SPECIALTY_INACTIVE: 'El médico o la especialidad no está disponible.',
  VALIDATION_ERROR: 'Faltan datos o no son válidos.',
  NOT_FOUND: 'No se encontró la información.',
  OUTSIDE_HOSPITAL_NETWORK: 'Disponible solo desde la red del hospital',
  DB_UNAVAILABLE: 'La base de datos no está disponible.',
  AGENDA_BUSY: 'La agenda está ocupada. Intenta de nuevo.',
  CHECKIN_NOT_PAID: 'La cita no está pagada.',
  CHECKIN_ALREADY_DONE: 'La llegada ya fue registrada.',
  CHECKIN_WRONG_STATUS: 'La cita no está en estado para registrar la llegada.',
  CHECKIN_OUTSIDE_WINDOW: 'Fuera de la ventana de llegada.',
  CHECKIN_GUARDIAN_REQUIRED: 'Un menor necesita a su tutor presente.',
  CANCEL_NOT_ALLOWED: 'No se pudo cargar la agenda.',
  CANCEL_AFTER_START: 'No se pudo cargar la agenda.',
  APPOINTMENT_NOT_FOUND: 'No se pudo cargar la agenda.',
  REFUND_ALREADY_EXISTS: 'No se pudo cargar la agenda.',
  CANCEL_ACCOUNT_UNAUTHORIZED: 'No se pudo cargar la agenda.',
  CANCEL_REQUEST_NOT_ALLOWED: 'No se pudo enviar la solicitud.',
  CANCEL_REQUEST_ALREADY_PENDING: 'No se pudo enviar la solicitud.',
  CANCEL_REQUEST_NOT_PENDING: 'No se pudo enviar la solicitud.',
  CANCEL_REQUEST_APPOINTMENT_CHANGED: 'No se pudo enviar la solicitud.',
  CANCEL_REQUEST_TOO_LATE: 'No se pudo enviar la solicitud.',
  LOGIN_FORMAT_INVALID: 'No se pudo cargar la agenda.',
  LOGIN_FAILED: 'No se pudo cargar la agenda.',
  ACCOUNT_INACTIVE: 'No se pudo cargar la agenda.',
  SESSION_INVALID: 'No se pudo cargar la agenda.',
  FORBIDDEN_ROLE: 'No se pudo cargar la agenda.',
  PATIENT_ACCESS_DENIED: 'No se pudo cargar la agenda.',
  PASSWORD_STALE: 'No se pudo cargar la agenda.',
  CURRENT_PASSWORD_WRONG: 'No se pudo cargar la agenda.',
  EMAIL_TAKEN: 'No se pudo cargar la agenda.',
  ACCOUNT_ACTION_NOT_ALLOWED: 'No se pudo cargar la agenda.',
  ACCOUNT_STATE_UNCHANGED: 'No se pudo cargar la agenda.',
  ACCOUNT_NOT_FOUND: 'No se pudo cargar la agenda.',
  ORIGIN_REJECTED: 'No se pudo cargar la agenda.',
  RATE_LIMITED: 'No se pudo cargar la agenda.',
  SALE_TOTAL_CHANGED: 'No se pudo enviar la solicitud.',
  INSUFFICIENT_STOCK: 'No se pudo enviar la solicitud.',
  PRESCRIPTION_VERIFICATION_INVALID: 'No se pudo enviar la solicitud.',
  PRESCRIPTION_NOT_FOUND: 'No se pudo enviar la solicitud.',
  MEDICATION_UNAVAILABLE: 'No se pudo enviar la solicitud.',
  COLLECTION_TOKEN_CONFLICT: 'No se pudo enviar la solicitud.',
  SALE_NOT_FOUND: 'No se pudo enviar la solicitud.',
  CASHIER_ACTOR_UNAVAILABLE: 'No se pudo enviar la solicitud.',
  BUYER_NOT_FOUND: 'No se pudo enviar la solicitud.',
  IMMUTABLE_RECORD: 'No se pudo enviar la solicitud.',
  PAYMENT_KEY_REUSED: 'No se pudo enviar la solicitud.',
  PAYMENT_NOT_APPLICABLE: 'No se pudo enviar la solicitud.',
  RECEIPT_NOT_AVAILABLE: 'No se pudo enviar la solicitud.',
  CURP_TAKEN: 'Ya existe una cuenta de paciente ligada a esta CURP.',
  CURP_FORMER_LINKED_MINOR: 'Esta CURP ya es de un adulto que fue menor; active su cuenta.',
  REGISTRATION_UNDER_18: 'El registro es para adultos.',
  CURP_RECORD_WITHOUT_ACCOUNT: 'Esta CURP ya está registrada en recepción.',
  STAFF_DUPLICATE: 'Ya existe un empleado con esa CURP, número o cédula.',
  PATIENT_ALREADY_REGISTERED: 'Este paciente ya está registrado.',
  DOCTOR_DEACTIVATION_BLOCKED: 'El médico tiene citas asignadas pendientes; no se puede dar de baja.',
  TECHNICIAN_LABORATORY_INVALID: 'El laboratorio del técnico no es válido.',
  IDENTIFIER_SEQUENCE_EXHAUSTED: 'Se agotó la secuencia de identificadores.',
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
  INTERNAL_ERROR: 'No se pudo cargar la agenda.',
};

export interface ViewError {
  code: ErrorCode;
  title: string;
  message: string;
}

// Any thrown value becomes a typed error; api.ts already maps network failures to INTERNAL_ERROR. xd
export function toViewError(error: unknown): ViewError {
  if (error instanceof ApiClientError) return { code: error.code, title: ERROR_TITLES[error.code], message: error.message };
  return { code: 'INTERNAL_ERROR', title: ERROR_TITLES.INTERNAL_ERROR, message: 'Ocurrió un error inesperado.' };
}
