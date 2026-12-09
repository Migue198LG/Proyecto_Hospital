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
  // Identity and sessions (SPEC-009, M1); the numbers are the PROVISIONAL block 51075-51083 of 013_identidad_sesiones.sql xd
  SESSION_INVALID: { sqlNumber: 51075, status: 401, message: 'Su sesión venció. Inicie sesión de nuevo.' },
  ACCOUNT_INACTIVE: { sqlNumber: 51076, status: 403, message: 'La cuenta está inactiva. Acuda a recepción.' },
  PASSWORD_STALE: { sqlNumber: 51077, status: 409, message: 'La contraseña cambió mientras se procesaba la solicitud. Intente de nuevo.' },
  EMAIL_TAKEN: { sqlNumber: 51078, status: 409, message: 'Ya existe una cuenta con este correo.' },
  ACCOUNT_ACTION_NOT_ALLOWED: { sqlNumber: 51079, status: 403, message: 'Su cuenta no puede hacer este cambio.' },
  ACCOUNT_STATE_UNCHANGED: { sqlNumber: 51080, status: 409, message: 'La cuenta ya está en ese estado.' },
  ACCOUNT_NOT_FOUND: { sqlNumber: 51081, status: 404, message: 'La cuenta no existe.' },
  PATIENT_ACCESS_DENIED: { sqlNumber: 51082, status: 403, message: 'No tiene acceso a este paciente.' },
  // Application-only codes (no SQL number) xd
  LOGIN_FORMAT_INVALID: { status: 400, message: 'Escriba un correo válido o su identificador de personal.' },
  LOGIN_FAILED: { status: 401, message: 'El acceso o la contraseña no son correctos.' },
  CURRENT_PASSWORD_WRONG: { status: 403, message: 'La contraseña actual no es correcta.' },
  FORBIDDEN_ROLE: { status: 403, message: 'Su cuenta no tiene permiso para esta función.' },
  ORIGIN_REJECTED: { status: 403, message: 'La solicitud no se aceptó.' },
  RATE_LIMITED: { status: 429, message: 'Demasiados intentos. Intente de nuevo más tarde.' },
  SALE_TOTAL_CHANGED: { sqlNumber: 51028, status: 409, message: 'El total cambió respecto del que mostró la pantalla; revisa los precios y confirma de nuevo.' },
  INSUFFICIENT_STOCK: { sqlNumber: 51030, status: 409, message: 'No hay existencias suficientes para uno de los artículos.' },
  PRESCRIPTION_VERIFICATION_INVALID: { sqlNumber: 51031, status: 422, message: 'La verificación de la receta falta o está incompleta.' },
  PRESCRIPTION_NOT_FOUND: { sqlNumber: 51032, status: 404, message: 'La receta no se encontró o no está emitida.' },
  MEDICATION_UNAVAILABLE: { sqlNumber: 51033, status: 422, message: 'El medicamento no existe o está inactivo.' },
  COLLECTION_TOKEN_CONFLICT: { sqlNumber: 51034, status: 409, message: 'Este cobro ya se registró con otra venta.' },
  SALE_NOT_FOUND: { sqlNumber: 51035, status: 404, message: 'La venta no existe.' },
  CASHIER_ACTOR_UNAVAILABLE: { sqlNumber: 51037, status: 500, message: 'La cuenta del cajero de la demostración no está disponible.' },
  BUYER_NOT_FOUND: { sqlNumber: 51038, status: 404, message: 'El comprador no existe.' },
  TICKET_PATIENT_NOT_FOUND: { status: 404, message: 'El paciente no existe.' },
  IMMUTABLE_RECORD: { sqlNumber: 51039, status: 409, message: 'Este registro ya no se puede cambiar ni borrar.' },
  // Online payment (SPEC-012, M3); the numbers are the PROVISIONAL block 51110-51119 of 014_pagos_en_linea.sql xd
  PAYMENT_KEY_REUSED: { sqlNumber: 51110, status: 422, message: 'Esta solicitud de pago ya se usó con otros datos.' },
  PAYMENT_NOT_APPLICABLE: { sqlNumber: 51111, status: 409, message: 'Esta cita no tiene pago pendiente.' },
  RECEIPT_NOT_AVAILABLE: { sqlNumber: 51112, status: 409, message: 'El comprobante está disponible cuando la cita está pagada.' },
  // Registration of people (SPEC-010, SPEC-011; D-116); the numbers are the block 51060-51074 of 016_registro_personas.sql xd
  CURP_TAKEN: { sqlNumber: 51060, status: 409, message: 'Ya existe una cuenta de paciente ligada a esta CURP.' },
  CURP_FORMER_LINKED_MINOR: { sqlNumber: 51061, status: 409, message: 'Esta CURP pertenece a un menor que ya es adulto; active su cuenta.' },
  REGISTRATION_UNDER_18: { sqlNumber: 51062, status: 422, message: 'El registro es para adultos; un menor lo agrega su tutor.' },
  CURP_RECORD_WITHOUT_ACCOUNT: { sqlNumber: 51063, status: 409, message: 'Esta CURP ya está registrada en el hospital. Acuda a recepción con una identificación oficial para habilitar su acceso al portal.' },
  STAFF_DUPLICATE: { sqlNumber: 51064, status: 409, message: 'Ya existe un empleado con esa CURP, número de empleado o cédula.' },
  PATIENT_ALREADY_REGISTERED: { sqlNumber: 51065, status: 409, message: 'Este paciente ya está registrado.' },
  DOCTOR_DEACTIVATION_BLOCKED: { sqlNumber: 51066, status: 409, message: 'El médico tiene citas asignadas pendientes y no se puede dar de baja.' },
  TECHNICIAN_LABORATORY_INVALID: { sqlNumber: 51067, status: 422, message: 'El laboratorio del técnico no es válido.' },
  IDENTIFIER_SEQUENCE_EXHAUSTED: { sqlNumber: 51068, status: 500, message: 'Se agotó la secuencia de identificadores de este rol.' },
  // Consultation and prescription (M5, 018_consultas.sql, block 51140-51159); 51152 and 51153 are internal and fall to INTERNAL_ERROR xd
  CONSULTATION_NOT_CHECKED_IN: { sqlNumber: 51140, status: 422, message: 'Recepción aún no registra la llegada del paciente.' },
  CONSULTATION_WRONG_STATUS: { sqlNumber: 51141, status: 422, message: 'La cita no está en estado de consulta.' },
  CONSULTATION_STALE_REVISION: { sqlNumber: 51142, status: 409, message: 'No se guardó: hay una versión más reciente de la consulta. Recárguela.' },
  CONSULTATION_NOT_IN_PROGRESS: { sqlNumber: 51143, status: 409, message: 'La consulta ya no está en curso.' },
  CONSULTATION_WINDOW_CLOSED: { sqlNumber: 51144, status: 422, message: 'Terminó la ventana clínica de 24 horas: la consulta quedó incompleta.' },
  CONSULTATION_REQUIRED_FIELDS: { sqlNumber: 51145, status: 422, message: 'Para cerrar la consulta faltan diagnóstico, tratamiento, duración o desenlace.' },
  INCOMPLETE_DECLARATION_NOT_ALLOWED: { sqlNumber: 51146, status: 422, message: 'No se puede declarar incompleta esta consulta.' },
  CONSULTATION_PRESCRIPTION_NOT_FOUND: { sqlNumber: 51147, status: 404, message: 'La receta no existe.' },
  PRESCRIPTION_IMMUTABLE: { sqlNumber: 51150, status: 409, message: 'Una receta emitida no se puede cambiar ni borrar.' },
  CONSULTATION_BEFORE_START: { sqlNumber: 51151, status: 422, message: 'La consulta no puede empezar ni cerrarse antes de la hora programada.' },
  // Administrator catalogs (SPEC-017, 011_catalogos_admin.sql) xd
  CATALOG_VALIDATION: { sqlNumber: 51041, status: 400, message: 'Los datos del catálogo no son válidos.' },
  CATALOG_NOT_FOUND: { sqlNumber: 51042, status: 404, message: 'El registro del catálogo no existe.' },
  CATALOG_DUPLICATE: { sqlNumber: 51043, status: 409, message: 'Ya existe un registro con ese nombre o código, o el código no puede cambiar.' },
  SPECIALTY_IN_USE: { sqlNumber: 51044, status: 409, message: 'La especialidad no se puede desactivar mientras esté en uso.' },
  SERVICE_RULE: { sqlNumber: 51045, status: 422, message: 'El cambio no cumple las reglas de los servicios.' },
  MEDICATION_RULE: { sqlNumber: 51046, status: 422, message: 'El cambio no cumple las reglas de los medicamentos.' },
  ROOM_IN_USE: { sqlNumber: 51047, status: 409, message: 'El consultorio tiene horarios vigentes y no se puede desactivar.' },
  STOCK_RULE: { sqlNumber: 51048, status: 422, message: 'La existencia quedaría negativa o falta el motivo del ajuste.' },
  // Log reads (SPEC-018 minimum, 020_administracion_lecturas.sql, block 51180-51189) xd
  PERIOD_INVALID: { sqlNumber: 51180, status: 400, message: 'El periodo no es válido: el fin no puede ser anterior al inicio.' },
  READ_FILTER_INVALID: { sqlNumber: 51181, status: 400, message: 'El filtro, el folio o la página no son válidos.' },
  // Patient record and catalog change log (030_administracion_revision.sql, block 51230-51249; 51230-51240 retired with the sale voids and incidents by 035) xd
  PATIENT_RECORD_NOT_FOUND: { sqlNumber: 51242, status: 404, message: 'El paciente no existe.' },
  WALK_IN_RECORD_NOT_FOUND: { sqlNumber: 51360, status: 404, message: 'El cliente sin cuenta no existe.' }, // block 6 (043; 51360-51369; 51370-51379 reserved for block 7) xd
  CATALOG_LOG_IMMUTABLE: { sqlNumber: 51244, status: 409, message: 'La bitácora del catálogo es de solo inserción.' },
  // Sale with a hospital prescription in the name of someone else (035_retirar_anulaciones_incidencias_venta.sql, block 51260-51269) xd
  PRESCRIPTION_PATIENT_MISMATCH: { sqlNumber: 51260, status: 422, message: 'La venta con receta del hospital se registra a nombre del paciente de la receta: deje el comprador vacío o elija a ese paciente.' },
  // «Mis menores»: add, relink and unlink a minor (D-67, D-133; 034_menores_tutor.sql, block 51250-51259) xd
  MINOR_INVALID: { sqlNumber: 51250, status: 400, message: 'Los datos del menor no son válidos.' },
  MINOR_ADULT: { sqlNumber: 51251, status: 422, message: 'Esta persona es mayor de edad. Solo puede vincular a menores de 18 años.' },
  MINOR_OTHER_GUARDIAN: { sqlNumber: 51252, status: 409, message: 'Este menor ya está vinculado a otro tutor.' },
  MINOR_ALREADY_LINKED: { sqlNumber: 51253, status: 409, message: 'Este menor ya está vinculado a su cuenta.' },
  MINOR_BIRTH_MISMATCH: { sqlNumber: 51254, status: 422, message: 'La fecha de nacimiento no coincide con la registrada para esta CURP.' },
  MINOR_NOT_LINKABLE: { sqlNumber: 51255, status: 409, message: 'Esta CURP no se puede vincular desde el portal. Acuda a recepción.' },
  MINOR_NOT_LINKED: { sqlNumber: 51256, status: 404, message: 'Este menor no está vinculado a su cuenta.' },
  MINOR_LINK_RACE: { sqlNumber: 51257, status: 409, message: 'Otra operación vinculaba esta CURP al mismo tiempo; intente de nuevo.' },
  // Patient profile and registration (SPEC-010, 028_perfil_alta_paciente.sql, block 51210-51219) xd
  ALLERGY_NOT_FOUND: { sqlNumber: 51210, status: 404, message: 'La alergia no existe para este paciente.' },
  ALLERGY_NOT_WITHDRAWABLE: { sqlNumber: 51211, status: 409, message: 'Esa alergia no se puede retirar: la registró el médico o ya está retirada.' },
  HEALTH_REPORT_NOT_ALLOWED: { sqlNumber: 51212, status: 403, message: 'Solo se pueden reportar datos de salud propios o de un menor de 18 años con vínculo activo.' },
  HEALTH_RECORD_BUSY: { sqlNumber: 51214, status: 409, message: 'Otra operación modificó el expediente al mismo tiempo; intente de nuevo.' },
  REGISTRATION_NOT_AVAILABLE: { status: 409, message: 'No pudimos completar el registro con estos datos. Si ya tiene una cuenta, inicie sesión; si no, acuda a recepción.' },
  // Free follow-up and free replacement (SPEC-006, 029_reposicion_gratuita.sql, block 51220-51229) xd
  FREE_APPOINTMENT_NOT_ELIGIBLE: { sqlNumber: 51220, status: 422, message: 'Esta cita no da derecho a una cita gratuita.' },
  FREE_APPOINTMENT_ALREADY_USED: { sqlNumber: 51221, status: 409, message: 'El beneficio de la cita gratuita ya se usó o se perdió.' },
  FREE_APPOINTMENT_WINDOW_EXPIRED: { sqlNumber: 51222, status: 422, message: 'Venció el plazo de 48 horas para agendar la cita gratuita.' },
  FREE_APPOINTMENT_REFUND_CHOSEN: { sqlNumber: 51223, status: 409, message: 'Eligió el reembolso de la consulta incompleta; ya no hay cita gratuita de seguimiento.' },
  FREE_APPOINTMENT_SPECIALTY_MISMATCH: { sqlNumber: 51224, status: 422, message: 'El médico debe ser de la misma especialidad de la cita original.' },
  // Doctor schedules by blocks (SPEC-011, 027_personal_horarios.sql, block 51190-51209; 51194 and 51195 retired with the absences, D-132) xd
  SCHEDULE_RULE: { sqlNumber: 51190, status: 422, message: 'El horario no cumple las reglas de bloques, turnos, consultorios o fechas.' },
  SCHEDULE_ROOM_CONFLICT: { sqlNumber: 51191, status: 409, message: 'Otro médico tiene ese consultorio en esas horas.' },
  SCHEDULE_STRANDS_APPOINTMENTS: { sqlNumber: 51192, status: 409, message: 'El cambio dejaría citas fuera del horario.' },
  SCHEDULE_UNCHANGED: { sqlNumber: 51193, status: 409, message: 'El horario ya es ese; no hay nada que cambiar.' },
  METHOD_NOT_ALLOWED: { status: 405, message: 'Las bitácoras son de solo lectura.' },
  // In-hospital service purchases (D-94 phase 9, 021_d94_servicios_hospital.sql, block 51120-51139), lane servicios-c; 51122 stays unused (the check-in of 019 uses 51167); 51120, 51127, 51128 and 51132 retired by 035 and 036 xd
  SERVICE_COLLECTION_EXPIRED: { sqlNumber: 51121, status: 409, message: 'El cobro venció: pase a recepción para reservar un horario nuevo.' },
  SERVICE_NOT_COLLECTIBLE: { sqlNumber: 51123, status: 409, message: 'El servicio ya está pagado o terminó en No acudió y no se cobra.' },
  SERVICE_BUYER_MISMATCH: { sqlNumber: 51124, status: 422, message: 'El comprador no es la persona de la compra, o necesita registrarse para comprar servicios.' },
  SERVICE_PURCHASE_NOT_FOUND: { sqlNumber: 51125, status: 404, message: 'La compra o la solicitud de servicio no existe.' },
  SERVICE_REGISTRATION_KEY_CONFLICT: { sqlNumber: 51126, status: 409, message: 'Este registro ya se usó con otra compra.' },
  SERVICE_RESCHEDULE_NOT_ALLOWED: { sqlNumber: 51129, status: 422, message: 'Solo se reprograma una compra Pendiente de cobro cuyo cobro ya venció.' },
  SERVICE_NOT_SELLABLE: { sqlNumber: 51130, status: 422, message: 'El servicio no está disponible para esta venta o la especialidad no corresponde.' },
  SERVICE_START_RULE: { sqlNumber: 51131, status: 422, message: 'El horario no es válido: debe caer en la rejilla, desde el siguiente espacio, hasta tres meses y en un solo turno.' },
  // Services, online part and check-in (019_servicios.sql, carril servicios-a; block 51160-51179; 51171 retired by 036) xd
  ONLINE_SERVICE_NOT_BOOKABLE: { sqlNumber: 51160, status: 422, message: 'Un servicio de la compra no se reserva en línea o su especialidad no lo ofrece.' },
  ONLINE_SERVICE_START_INVALID: { sqlNumber: 51161, status: 422, message: 'El horario elegido ya no está disponible. Elige otro horario.' },
  ONLINE_SERVICE_KEY_REUSED: { sqlNumber: 51162, status: 409, message: 'Esta compra ya se envió con otros datos.' },
  PATIENT_SERVICE_NOT_FOUND: { sqlNumber: 51165, status: 404, message: 'El servicio no existe para este paciente.' },
  SERVICE_RESULT_NOT_READY: { sqlNumber: 51166, status: 409, message: 'El resultado estará disponible cuando el servicio quede realizado.' },
  SERVICE_CHECKIN_PENDING_COLLECTION: { sqlNumber: 51167, status: 422, message: 'El servicio está pendiente de cobro: primero se cobra en caja.' },
  SERVICE_CHECKIN_ALREADY_DONE: { sqlNumber: 51168, status: 409, message: 'La llegada de este servicio ya fue registrada.' },
  SERVICE_CHECKIN_WRONG_STATE: { sqlNumber: 51169, status: 422, message: 'El servicio no está en estado para registrar la llegada.' },
  SERVICE_CHECKIN_OUTSIDE_WINDOW: { sqlNumber: 51170, status: 422, message: 'Fuera de la ventana de llegada: de 15 minutos antes a 15 minutos después del inicio.' },
  SERVICE_TECHNICIAN_INVALID: { sqlNumber: 51172, status: 422, message: 'El técnico no está activo, no es del laboratorio del servicio o ya atiende otro servicio a esa hora.' },
  DB_UNAVAILABLE: { status: 503, message: 'La base de datos no está disponible. Intenta de nuevo en un momento.' },
  OUTSIDE_HOSPITAL_NETWORK: { sqlNumber: 51280, status: 403, message: 'Disponible solo desde la red del hospital.' },
  // Temporary password (040_contrasena_temporal.sql, block 51290-51299; D-136, D-149); PROVISIONAL reading, the owner has not decided it xd
  TEMPORARY_PASSWORD_ACCOUNT_INACTIVE: { sqlNumber: 51290, status: 409, message: 'La cuenta está inactiva; no se genera una contraseña temporal.' },
  // Doctor, patient and public routes (041_medico_paciente_publico.sql, block 51300-51319; 51300 reserved); the numbers are PROVISIONAL until the integrator closes glosario.md xd
  PATIENT_RECORD_NOT_AVAILABLE: { sqlNumber: 51301, status: 404, message: 'El expediente de este paciente no está disponible.' },
  SERVICE_RESULT_NOT_FOUND: { sqlNumber: 51302, status: 404, message: 'El resultado no existe o no está disponible.' },
  ALLERGY_LINE_DUPLICATED: { sqlNumber: 51303, status: 400, message: 'La alergia está repetida en esta consulta.' },
  INCOMPLETE_CASE_NOT_FOUND: { sqlNumber: 51304, status: 404, message: 'La consulta no tiene un caso de atención incompleta.' },
  INCOMPLETE_CASE_NOT_AWAITING: { sqlNumber: 51305, status: 409, message: 'El caso ya tiene una elección registrada.' },
  INCOMPLETE_CASE_NO_PAYMENT: { sqlNumber: 51306, status: 409, message: 'Esta cita no tiene un pago en línea que reembolsar.' },
  PUBLIC_PAYMENT_NOT_FOUND: { sqlNumber: 51307, status: 404, message: 'No encontramos una cita pendiente de pago con ese folio y esa línea de captura.' },
  FORMER_MINOR_NOT_ELIGIBLE: { sqlNumber: 51308, status: 409, message: 'Esta CURP ya no puede activar una cuenta. Revise de nuevo.' },
  PORTAL_ACCESS_NOT_ALLOWED: { sqlNumber: 51309, status: 409, message: 'No se puede habilitar el portal para este registro.' },
  // The doctor's record by folio (the front contract of Diego's branch keeps these two names; his numbers 51280 and 51281 are not used: 51280 is OUTSIDE_HOSPITAL_NETWORK) xd
  RECORD_APPOINTMENT_NOT_FOUND: { sqlNumber: 51310, status: 404, message: 'La cita no existe para este médico.' },
  RECORD_NOT_OPEN: { sqlNumber: 51311, status: 409, message: 'El expediente se abre 24 horas antes de una cita pagada y se cierra cuando termina la consulta.' },
  // Reception: patients, technicians and minors (042_recepcion_pacientes_registro_bajas.sql, block 51340-51349; the numbers are PROVISIONAL until the integrator closes glosario.md; these procedures resolve the actor by @hash_token) xd
  PATIENT_DEACTIVATION_PENDING: { sqlNumber: 51340, status: 409, message: 'El paciente tiene citas o servicios pendientes y no se puede dar de baja.' },
  PATIENT_DEACTIVATION_GUARDIAN: { sqlNumber: 51341, status: 409, message: 'El paciente es tutor activo de un menor y no se puede dar de baja.' },
  TECHNICIAN_DEACTIVATION_BLOCKED: { sqlNumber: 51342, status: 409, message: 'El técnico tiene un servicio con llegada registrada que aún no termina y no se puede dar de baja.' },
  TECHNICIAN_NOT_FOUND: { sqlNumber: 51343, status: 404, message: 'El técnico no existe.' },
  GUARDIAN_NOT_ELIGIBLE: { sqlNumber: 51344, status: 422, message: 'El tutor debe ser un paciente adulto activo con cuenta.' },
  PASSWORD_CHANGE_REQUIRED: { status: 403, message: 'Debe cambiar su contraseña antes de continuar.' }, // D-150, finding F1 xd
  NOT_FOUND: { status: 404, message: 'La ruta solicitada no existe.' },
  INTERNAL_ERROR: { status: 500, message: 'Ocurrió un error interno. Intenta de nuevo más tarde.' },
};

// Several SQL numbers that mean "the session's account is no longer valid" after the cut-over (D-87 ends): the demo-actor errors 51016, 51022 and
// 51040 (and 51037 of the cashier module) become SESSION_INVALID, because the actor is now the signed-in account. Consulted BEFORE ERROR_TABLE,
// so the alias wins if one of these numbers is later registered there xd
export const SQL_NUMBER_ALIASES: ReadonlyMap<number, ErrorCode> = new Map<number, ErrorCode>([
  [51016, 'SESSION_INVALID'],
  [51022, 'SESSION_INVALID'],
  [51040, 'SESSION_INVALID'],
  [51037, 'SESSION_INVALID'],
]);

export class AppError extends Error {
  constructor(public code: ErrorCode, message?: string, public retryAfterSeconds?: number, public folios?: string[]) {
    super(message ?? ERROR_TABLE[code].message);
  }
}

// Codes whose SQL text names the appointments or services in the way: their CIT or SRV folios go to the client (the text itself never does). PENDING_WITH_SAME_DOCTOR names the patient's own pending
// appointment (SPEC-011/CA-15); SLOT_TAKEN stays out because its folio can belong to someone else xd
export const FOLIO_CODES: ReadonlySet<ErrorCode> = new Set<ErrorCode>(['SCHEDULE_STRANDS_APPOINTMENTS', 'DOCTOR_DEACTIVATION_BLOCKED', 'PATIENT_DEACTIVATION_PENDING', 'TECHNICIAN_DEACTIVATION_BLOCKED', 'PENDING_WITH_SAME_DOCTOR']);

const DB_DOWN_CODES = new Set(['ESOCKET', 'ELOGIN', 'EINSTLOOKUP', 'ETIMEOUT', 'ECONNCLOSED']);

// Maps any thrown value to an API error without leaking SQL details xd
export function toApiError(err: unknown): { status: number; body: ApiError } {
  if (err instanceof AppError) {
    const body: ApiError = { code: err.code, message: err.message };
    if (err.retryAfterSeconds !== undefined) body.retryAfterMinutes = Math.max(1, Math.ceil(err.retryAfterSeconds / 60));
    if (err.folios?.length) body.folios = [...new Set(err.folios)].slice(0, 20); // a mock or a route may name the appointments in the way xd
    return { status: ERROR_TABLE[err.code].status, body };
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
  const alias = num === undefined ? undefined : SQL_NUMBER_ALIASES.get(num);
  const hit = (Object.keys(ERROR_TABLE) as ErrorCode[]).find((c) => num !== undefined && ERROR_TABLE[c].sqlNumber === num);
  const code: ErrorCode = alias ?? hit ?? 'INTERNAL_ERROR';
  const out: ApiError = { code, message: ERROR_TABLE[code].message };
  // The folios of the appointments or services in the way go in the body; the SQL text itself is never returned xd
  if (FOLIO_CODES.has(code)) {
    const folios = (e?.message ?? '').match(/(?:CIT|SRV)-\d{4}-\d{6}/g);
    if (folios) out.folios = [...new Set(folios)].slice(0, 20);
  }
  return { status: ERROR_TABLE[code].status, body: out };
}
