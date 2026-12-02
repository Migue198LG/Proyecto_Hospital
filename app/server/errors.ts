// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import type { ApiError, ErrorCode } from '../shared/contract.js';

interface ErrorInfo {
  sqlNumber?: number; // THROW number raised by our stored procedures xd
  status: number;
  message: string;
}

export const ERROR_TABLE: Record<ErrorCode, ErrorInfo> = {
  SLOT_TAKEN: { sqlNumber: 51001, status: 409, message: 'El horario ya fue ocupado. Elige otro horario.' },
  OUTSIDE_DOCTOR_SCHEDULE: { sqlNumber: 51002, status: 422, message: 'El horario está fuera de la agenda del médico.' },
  TOO_SOON_48H: { sqlNumber: 51003, status: 422, message: 'La cita debe agendarse con al menos 48 horas de anticipación.' },
  TOO_FAR_3_MONTHS: { sqlNumber: 51004, status: 422, message: 'La cita no puede agendarse con más de 3 meses de anticipación.' },
  PENDING_WITH_SAME_DOCTOR: { sqlNumber: 51005, status: 409, message: 'Ya existe una cita pendiente con este médico.' },
  AGE_SPECIALTY_MISMATCH: { sqlNumber: 51006, status: 422, message: 'La especialidad no corresponde a la edad del paciente.' },
  PATIENT_INACTIVE: { sqlNumber: 51007, status: 403, message: 'El paciente no está activo.' },
  DOCTOR_OR_SPECIALTY_INACTIVE: { sqlNumber: 51008, status: 422, message: 'El médico o la especialidad no está disponible.' },
  VALIDATION_ERROR: { sqlNumber: 51009, status: 400, message: 'Los datos enviados no son válidos.' },
  AGENDA_BUSY: { sqlNumber: 51010, status: 503, message: 'La agenda está ocupada, intenta de nuevo.' },
  CHECKIN_NOT_PAID: { sqlNumber: 51011, status: 422, message: 'La cita no está pagada.' },
  CHECKIN_ALREADY_DONE: { sqlNumber: 51012, status: 409, message: 'La llegada de esta cita ya fue registrada.' },
  CHECKIN_WRONG_STATUS: { sqlNumber: 51013, status: 422, message: 'La cita no está en estado para registrar la llegada.' },
  CHECKIN_OUTSIDE_WINDOW: { sqlNumber: 51014, status: 422, message: 'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.' },
  CHECKIN_GUARDIAN_REQUIRED: { sqlNumber: 51015, status: 422, message: 'Un menor solo registra su llegada con su tutor presente.' },
  CANCEL_NOT_ALLOWED: { sqlNumber: 51017, status: 409, message: 'La cita no se puede cancelar en su estado actual.' },
  CANCEL_AFTER_START: { sqlNumber: 51018, status: 422, message: 'La cita ya comenzó; no se puede cancelar.' },
  APPOINTMENT_NOT_FOUND: { sqlNumber: 51019, status: 404, message: 'La cita no existe para este paciente.' },
  REFUND_ALREADY_EXISTS: { sqlNumber: 51020, status: 409, message: 'Ya existe un reembolso para este pago.' },
  CANCEL_ACCOUNT_UNAUTHORIZED: { sqlNumber: 51021, status: 403, message: 'No hay una cuenta autorizada para cancelar esta cita.' },
  CANCEL_REQUEST_NOT_ALLOWED: { sqlNumber: 51023, status: 422, message: 'Solo se puede solicitar la cancelación de una cita pagada que no ha comenzado.' },
  CANCEL_REQUEST_ALREADY_PENDING: { sqlNumber: 51024, status: 409, message: 'Ya hay una solicitud de cancelación pendiente para esta cita.' },
  CANCEL_REQUEST_NOT_PENDING: { sqlNumber: 51025, status: 409, message: 'La solicitud ya no está pendiente.' },
  CANCEL_REQUEST_APPOINTMENT_CHANGED: { sqlNumber: 51026, status: 409, message: 'La cita ya no está en un estado que permita esta decisión.' },
  CANCEL_REQUEST_TOO_LATE: { sqlNumber: 51027, status: 422, message: 'La cita ya comenzó; la solicitud no puede decidirse.' },
  SALE_TOTAL_CHANGED: { sqlNumber: 51028, status: 409, message: 'El total cambió respecto del que mostró la pantalla; revisa los precios y confirma de nuevo.' },
  INSUFFICIENT_STOCK: { sqlNumber: 51030, status: 409, message: 'No hay existencias suficientes para uno de los artículos.' },
  PRESCRIPTION_VERIFICATION_INVALID: { sqlNumber: 51031, status: 422, message: 'La verificación de la receta falta o está incompleta.' },
  PRESCRIPTION_NOT_FOUND: { sqlNumber: 51032, status: 404, message: 'La receta no se encontró o no está emitida.' },
  MEDICATION_UNAVAILABLE: { sqlNumber: 51033, status: 422, message: 'El medicamento no existe o está inactivo.' },
  COLLECTION_TOKEN_CONFLICT: { sqlNumber: 51034, status: 409, message: 'Este cobro ya se registró con otra venta.' },
  SALE_NOT_FOUND: { sqlNumber: 51035, status: 404, message: 'La venta no existe.' },
  CASHIER_ACTOR_UNAVAILABLE: { sqlNumber: 51037, status: 500, message: 'La cuenta del cajero de la demostración no está disponible.' },
  BUYER_NOT_FOUND: { sqlNumber: 51038, status: 404, message: 'El comprador no existe.' },
  IMMUTABLE_RECORD: { sqlNumber: 51039, status: 409, message: 'Este registro ya no se puede cambiar ni borrar.' },
  DB_UNAVAILABLE: { status: 503, message: 'La base de datos no está disponible. Intenta de nuevo en un momento.' },
  OUTSIDE_HOSPITAL_NETWORK: { status: 403, message: 'Disponible solo desde la red del hospital.' },
  NOT_FOUND: { status: 404, message: 'La ruta solicitada no existe.' },
  INTERNAL_ERROR: { status: 500, message: 'Ocurrió un error interno. Intenta de nuevo más tarde.' },
};

export class AppError extends Error {
  constructor(public code: ErrorCode, message?: string) {
    super(message ?? ERROR_TABLE[code].message);
  }
}

const DB_DOWN_CODES = new Set(['ESOCKET', 'ELOGIN', 'EINSTLOOKUP', 'ETIMEOUT', 'ECONNCLOSED']);

// Maps any thrown value to an API error without leaking SQL details xd
export function toApiError(err: unknown): { status: number; body: ApiError } {
  if (err instanceof AppError) {
    return { status: ERROR_TABLE[err.code].status, body: { code: err.code, message: err.message } };
  }
  const bodyErr = err as { type?: string; status?: number } | null;
  // Body-parser failures: malformed JSON, body too large (413), unsupported encoding or charset (415) xd
  if (bodyErr?.type === 'entity.parse.failed' || bodyErr?.type === 'entity.too.large' || bodyErr?.type === 'encoding.unsupported' || bodyErr?.type === 'charset.unsupported' || bodyErr?.status === 415) {
    return toApiError(new AppError('VALIDATION_ERROR'));
  }
  const e = err as { type?: string; status?: number; expose?: boolean; name?: string; code?: string; message?: string } | null;
  // Any other client-side HTTP error raised by Express middleware (expose true, 4xx) xd
  if (e?.expose === true && typeof e.status === 'number' && e.status >= 400 && e.status <= 499) {
    return toApiError(new AppError('VALIDATION_ERROR'));
  }
  // Connection failures and pool acquire timeouts xd
  if (e?.name === 'ConnectionError' || (typeof e?.code === 'string' && DB_DOWN_CODES.has(e.code)) || e?.name === 'TimeoutError' || /acquire/i.test(e?.message ?? '')) {
    return toApiError(new AppError('DB_UNAVAILABLE'));
  }
  const num = (err as { number?: number } | null)?.number;
  const hit = (Object.keys(ERROR_TABLE) as ErrorCode[]).find((c) => num !== undefined && ERROR_TABLE[c].sqlNumber === num);
  const code: ErrorCode = hit ?? 'INTERNAL_ERROR';
  return { status: ERROR_TABLE[code].status, body: { code, message: ERROR_TABLE[code].message } };
}
