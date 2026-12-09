// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// API contract shared by the server and the web client. Types only. xd

export type ErrorCode =
  | 'SLOT_TAKEN'
  | 'OUTSIDE_DOCTOR_SCHEDULE'
  | 'TOO_SOON_48H'
  | 'TOO_FAR_3_MONTHS'
  | 'PENDING_WITH_SAME_DOCTOR'
  | 'AGE_SPECIALTY_MISMATCH'
  | 'PATIENT_INACTIVE'
  | 'DOCTOR_OR_SPECIALTY_INACTIVE'
  | 'VALIDATION_ERROR'
  | 'NOT_FOUND'
  | 'OUTSIDE_HOSPITAL_NETWORK'
  | 'TEMPORARY_PASSWORD_ACCOUNT_INACTIVE'
  | 'PASSWORD_CHANGE_REQUIRED'
  | 'DB_UNAVAILABLE'
  | 'AGENDA_BUSY'
  | 'CHECKIN_NOT_PAID'
  | 'CHECKIN_ALREADY_DONE'
  | 'CHECKIN_WRONG_STATUS'
  | 'CHECKIN_OUTSIDE_WINDOW'
  | 'CHECKIN_GUARDIAN_REQUIRED'
  | 'CANCEL_NOT_ALLOWED'
  | 'CANCEL_AFTER_START'
  | 'APPOINTMENT_NOT_FOUND'
  | 'REFUND_ALREADY_EXISTS'
  | 'CANCEL_ACCOUNT_UNAUTHORIZED'
  | 'CANCEL_REQUEST_NOT_ALLOWED'
  | 'CANCEL_REQUEST_ALREADY_PENDING'
  | 'CANCEL_REQUEST_NOT_PENDING'
  | 'CANCEL_REQUEST_APPOINTMENT_CHANGED'
  | 'CANCEL_REQUEST_TOO_LATE'
  | 'LOGIN_FORMAT_INVALID'
  | 'LOGIN_FAILED'
  | 'ACCOUNT_INACTIVE'
  | 'SESSION_INVALID'
  | 'FORBIDDEN_ROLE'
  | 'PATIENT_ACCESS_DENIED'
  | 'PASSWORD_STALE'
  | 'CURRENT_PASSWORD_WRONG'
  | 'EMAIL_TAKEN'
  | 'ACCOUNT_ACTION_NOT_ALLOWED'
  | 'ACCOUNT_STATE_UNCHANGED'
  | 'ACCOUNT_NOT_FOUND'
  | 'ORIGIN_REJECTED'
  | 'RATE_LIMITED'
  | 'SALE_TOTAL_CHANGED'
  | 'INSUFFICIENT_STOCK'
  | 'PRESCRIPTION_VERIFICATION_INVALID'
  | 'PRESCRIPTION_NOT_FOUND'
  | 'MEDICATION_UNAVAILABLE'
  | 'COLLECTION_TOKEN_CONFLICT'
  | 'SALE_NOT_FOUND'
  | 'CASHIER_ACTOR_UNAVAILABLE'
  | 'BUYER_NOT_FOUND'
  | 'TICKET_PATIENT_NOT_FOUND'
  | 'IMMUTABLE_RECORD'
  | 'PAYMENT_KEY_REUSED'
  | 'PAYMENT_NOT_APPLICABLE'
  | 'RECEIPT_NOT_AVAILABLE'
  | 'CURP_TAKEN'
  | 'CURP_FORMER_LINKED_MINOR'
  | 'REGISTRATION_UNDER_18'
  | 'CURP_RECORD_WITHOUT_ACCOUNT'
  | 'STAFF_DUPLICATE'
  | 'PATIENT_ALREADY_REGISTERED'
  | 'DOCTOR_DEACTIVATION_BLOCKED'
  | 'TECHNICIAN_LABORATORY_INVALID'
  | 'IDENTIFIER_SEQUENCE_EXHAUSTED'
  | 'CONSULTATION_NOT_CHECKED_IN'
  | 'CONSULTATION_WRONG_STATUS'
  | 'CONSULTATION_STALE_REVISION'
  | 'CONSULTATION_NOT_IN_PROGRESS'
  | 'CONSULTATION_WINDOW_CLOSED'
  | 'CONSULTATION_REQUIRED_FIELDS'
  | 'INCOMPLETE_DECLARATION_NOT_ALLOWED'
  | 'CONSULTATION_PRESCRIPTION_NOT_FOUND'
  | 'PRESCRIPTION_IMMUTABLE'
  | 'CONSULTATION_BEFORE_START'
  | 'CATALOG_VALIDATION'
  | 'CATALOG_NOT_FOUND'
  | 'CATALOG_DUPLICATE'
  | 'SPECIALTY_IN_USE'
  | 'SERVICE_RULE'
  | 'MEDICATION_RULE'
  | 'ROOM_IN_USE'
  | 'STOCK_RULE'
  | 'PERIOD_INVALID'
  | 'READ_FILTER_INVALID'
  // Sale with a hospital prescription in the name of someone else (035_retirar_anulaciones_incidencias_venta.sql, block 51260-51269) xd
  | 'PRESCRIPTION_PATIENT_MISMATCH'
  // SPEC-018 and ADM-28 (030_administracion_revision.sql, block 51230-51249; the void and incident numbers were withdrawn by 035) xd
  | 'PATIENT_RECORD_NOT_FOUND'
  | 'CATALOG_LOG_IMMUTABLE'
  // Block 6 (043_administracion_bitacoras_busqueda.sql, block 51360-51369; 51370-51379 reserved for block 7) xd
  | 'WALK_IN_RECORD_NOT_FOUND'
  | 'MINOR_INVALID'
  | 'MINOR_ADULT'
  | 'MINOR_OTHER_GUARDIAN'
  | 'MINOR_ALREADY_LINKED'
  | 'MINOR_BIRTH_MISMATCH'
  | 'MINOR_NOT_LINKABLE'
  | 'MINOR_NOT_LINKED'
  | 'MINOR_LINK_RACE'
  | 'ALLERGY_NOT_FOUND'
  | 'ALLERGY_NOT_WITHDRAWABLE'
  | 'HEALTH_REPORT_NOT_ALLOWED'
  | 'HEALTH_RECORD_BUSY'
  | 'REGISTRATION_NOT_AVAILABLE'
  | 'FREE_APPOINTMENT_NOT_ELIGIBLE'
  | 'FREE_APPOINTMENT_ALREADY_USED'
  | 'FREE_APPOINTMENT_WINDOW_EXPIRED'
  | 'FREE_APPOINTMENT_REFUND_CHOSEN'
  | 'FREE_APPOINTMENT_SPECIALTY_MISMATCH'
  | 'SCHEDULE_RULE'
  | 'SCHEDULE_ROOM_CONFLICT'
  | 'SCHEDULE_STRANDS_APPOINTMENTS'
  | 'SCHEDULE_UNCHANGED'
  | 'METHOD_NOT_ALLOWED'
  // Services, online part and check-in (019_servicios.sql, carril servicios-a; block 51160-51179) xd
  | 'ONLINE_SERVICE_NOT_BOOKABLE'
  | 'ONLINE_SERVICE_START_INVALID'
  | 'ONLINE_SERVICE_KEY_REUSED'
  | 'PATIENT_SERVICE_NOT_FOUND'
  | 'SERVICE_RESULT_NOT_READY'
  | 'SERVICE_CHECKIN_PENDING_COLLECTION'
  | 'SERVICE_CHECKIN_ALREADY_DONE'
  | 'SERVICE_CHECKIN_WRONG_STATE'
  | 'SERVICE_CHECKIN_OUTSIDE_WINDOW'
  | 'SERVICE_TECHNICIAN_INVALID'
  // In-hospital service purchases (D-94 phase 9, 021_d94_servicios_hospital.sql, block 51120-51139), lane servicios-c xd
  | 'SERVICE_COLLECTION_EXPIRED'
  | 'SERVICE_NOT_COLLECTIBLE'
  | 'SERVICE_BUYER_MISMATCH'
  | 'SERVICE_PURCHASE_NOT_FOUND'
  | 'SERVICE_REGISTRATION_KEY_CONFLICT'
  | 'SERVICE_RESCHEDULE_NOT_ALLOWED'
  | 'SERVICE_NOT_SELLABLE'
  | 'SERVICE_START_RULE'
  // Doctor, patient and public routes (041_medico_paciente_publico.sql, block 51300-51319; D-24, D-68, D-79, D-137, D-139) xd
  | 'PATIENT_RECORD_NOT_AVAILABLE'
  | 'SERVICE_RESULT_NOT_FOUND'
  | 'ALLERGY_LINE_DUPLICATED'
  | 'INCOMPLETE_CASE_NOT_FOUND'
  | 'INCOMPLETE_CASE_NOT_AWAITING'
  | 'INCOMPLETE_CASE_NO_PAYMENT'
  | 'PUBLIC_PAYMENT_NOT_FOUND'
  | 'FORMER_MINOR_NOT_ELIGIBLE'
  | 'PORTAL_ACCESS_NOT_ALLOWED'
  | 'RECORD_APPOINTMENT_NOT_FOUND'
  | 'RECORD_NOT_OPEN'
  | 'PATIENT_DEACTIVATION_PENDING'
  | 'PATIENT_DEACTIVATION_GUARDIAN'
  | 'TECHNICIAN_DEACTIVATION_BLOCKED'
  | 'TECHNICIAN_NOT_FOUND'
  | 'GUARDIAN_NOT_ELIGIBLE'
  | 'INTERNAL_ERROR';

export interface ApiError {
  code: ErrorCode;
  message: string;
  /** Only with RATE_LIMITED from the sign-in: whole minutes (rounded up, at least 1) left of the lock on the access value; the same Retry-After header carries seconds. */
  retryAfterMinutes?: number;
  /** Only with SCHEDULE_STRANDS_APPOINTMENTS (027), DOCTOR_DEACTIVATION_BLOCKED (016), PATIENT_DEACTIVATION_PENDING and TECHNICIAN_DEACTIVATION_BLOCKED (block 5): the CIT or SRV folios in the way, at most 20; also with PENDING_WITH_SAME_DOCTOR: the folio of the pending appointment (SPEC-011/CA-15) xd */
  folios?: string[];
}

/** GET /api/health */
export interface Health {
  ok: boolean;
  db: 'up' | 'down' | 'mock';
}

/** GET /api/specialties?patientId= (unknown patientId → 400 VALIDATION_ERROR) */
export interface Specialty {
  id: number;
  code: string;
  name: string;
  price: number;
}

/** GET /api/doctors?specialtyId=&patientId= (patientId optional: filters doctors a minor may see, D-69; unknown patientId → 400 VALIDATION_ERROR). name includes the title, e.g. 'Dra. Marisol Treviño Cárdenas' */
export interface Doctor {
  id: number;
  name: string;
  shift: string;
  days: string[];
}

/** GET /api/doctors/:id/slots?date=YYYY-MM-DD (starts every 30 min, 120-min duration, may overlap (D-32/RN-47/RF-05); ISO 8601 with offset -06:00) */
export interface Slot {
  startAt: string;
  endAt: string;
  /** Room of the doctor's schedule block for that start (041, item 12); null when the database gives none. room reads like the other room fields: "Consultorio 101" xd */
  roomId: number | null;
  room: string | null;
}

/** GET /api/demo/patients (demo only: there is no login yet) */
export interface DemoPatient {
  id: number;
  name: string;
  birthDate: string;
}

/** POST /api/appointments body. patientId is only a selector among the patients of the session (itself or a linked minor); it is optional and the server never trusts it without checking the session (SPEC-009/CA-08) */
export interface BookAppointmentRequest {
  patientId?: number;
  doctorId: number;
  specialtyId: number;
  startAt: string;
}

/** POST /api/appointments 201 response */
export interface BookAppointmentResponse {
  folio: string;
  status: 'Agendada pendiente de pago';
  paymentReference: string;
  paymentDeadline: string;
  price: number;
}

/** GET /api/patients/:id/appointments — appointments of the patient, newest first (backed by the view vw_citas_paciente) */
export interface PatientAppointment {
  folio: string;
  specialty: string;
  doctor: string;
  startAt: string;
  endAt: string;
  room: string | null;
  status: string;
  paymentReference: string | null;
  paymentDeadline: string | null;
  price: number;
  /** 041 (P18, item 13): when the online payment was verified, null if not paid */
  paidAt: string | null;
  doctorId: number;
  specialtyId: number;
  /** When the appointment was canceled and the fixed text of who canceled it (not the doctor's free reason, open question 3); both null otherwise */
  cancelledAt: string | null;
  cancellationReason: string | null;
}

/** GET /api/staff/doctor-agenda?doctorId=&date=YYYY-MM-DD (hospital network only) */
export interface DoctorAgendaItem {
  folio: string;
  patient: string;
  startAt: string;
  endAt: string;
  room: string | null;
  status: string;
}

/** GET /api/staff/reception-follow-up (hospital network only) */
export interface ReceptionFollowUpItem {
  kind: string;
  folio: string;
  patient: string;
  doctor: string;
  room: string | null;
  startAt: string;
  minutesElapsed: number;
}

/** GET /api/staff/arrivals (receptionist, hospital network; backed by the view vw_llegadas_recepcion). Instants are ISO 8601 with offset -06:00 */
export interface ArrivalItem {
  appointmentId: number;
  folio: string;
  patient: string;
  isMinor: boolean;
  guardianId: number | null;
  guardianName: string | null;
  doctor: string;
  room: string | null;
  startAt: string;
  endAt: string;
  status: string;
  paid: boolean;
  arrivedAt: string | null;
  windowOpen: boolean;
}

/** POST /api/staff/arrivals body (reception verifies the identity document, D-55; a minor needs the guardian, D-70) */
export interface RegisterArrivalRequest {
  appointmentId: number;
  documentType: 'ine' | 'passport' | 'other';
  /** Name of the identity document; required (1-60 chars after trim) when documentType is 'other', rejected otherwise (REC-14) */
  documentOtherName?: string;
  guardianId?: number;
  notes?: string;
}

/** POST /api/staff/arrivals 201 response */
export interface RegisterArrivalResponse {
  folio: string;
  patient: string;
  doctor: string;
  room: string | null;
  arrivedAt: string;
}

/** GET /api/appointments/:folio/cancellation?patientId= (demo: patientId from the selector until login, SPEC-009). Refund bands of RN-07; unknown or foreign folio → 404 APPOINTMENT_NOT_FOUND. Instants ISO 8601 with offset -06:00 */
export interface CancellationPreview {
  folio: string;
  status: string;
  cancelable: boolean;
  /** Spanish reason when the appointment cannot be canceled; null when it can */
  reason: string | null;
  startAt: string;
  paidAmount: number;
  /** True when a verified online payment exists, so a refund can be created; false for an unpaid hold or a free follow-up/replacement (D-80), where canceling refunds nothing and `bands` is empty */
  refundable: boolean;
  /** Percent refunded if canceled now (0, 50 or 100); 0 when not cancelable or not refundable */
  currentPercent: number;
  estimatedRefund: number;
  /** fromAt is null for the first band (it has no lower bound); toAt of the last band is the start of the appointment */
  bands: { percent: number; fromAt: string | null; toAt: string; isCurrent: boolean }[];
}

/** POST /api/appointments/:folio/cancel body { patientId } (demo: patientId from the selector until login, SPEC-009). 200 response; a second cancel answers 409 CANCEL_NOT_ALLOWED, after the start 422 CANCEL_AFTER_START */
export interface CancelAppointmentResponse {
  folio: string;
  status: string;
  refundPercent: number;
  refundAmount: number;
  /** 'processing' when a refund was created (paid appointment); null when nothing was paid or the percent is 0 */
  refundState: 'processing' | null;
}

/** GET /api/patients/:id/refunds (demo: patientId from the selector until login, SPEC-009; backed by the view vw_reembolsos_paciente), newest first */
export interface RefundItem {
  refundId: number;
  folio: string;
  specialty: string;
  doctor: string;
  paidAmount: number;
  percent: number;
  amount: number;
  origin: 'patient_cancellation' | 'doctor_cancellation' | 'incomplete_consultation' | 'unapplied_payment';
  state: 'processing' | 'completed';
  requestedAt: string;
  executedAt: string | null;
}

/** GET /api/staff/cancellations/recent (receptionist, hospital network; backed by the view vw_cancelaciones_recientes). POST /api/staff/appointments/:folio/cancel answers a CancelAppointmentResponse */
export interface RecentCancellationItem {
  folio: string;
  /** Appointment status name: 'Cancelada por el paciente' or 'Cancelada por el doctor', so reception can separate patient cancellations from doctor ones (UI-R05) */
  status: string;
  patient: string;
  doctor: string;
  startAt: string;
  canceledAt: string;
  canceledBy: string;
  refundAmount: number;
}

/** GET /api/staff/doctor/cancellation-requests (doctor, hospital network; backed by vw_solicitudes_cancelacion_doctor). A row in state 'pending' is the "Cancelación solicitada" marker of the agenda (UI-D01). No payment or refund fields (SPEC-014/CA-13). Instants ISO 8601 with offset -06:00 */
export interface DoctorCancellationRequestItem {
  requestId: number;
  folio: string;
  patient: string;
  startAt: string;
  reason: string;
  state: 'pending' | 'approved' | 'rejected';
  requestedAt: string;
  decidedAt: string | null;
  /** Name of the receptionist who decided; null while pending (SPEC-014 outputs; MED-18) */
  decidedBy: string | null;
  /** That receptionist's institutional identifier (REC-00000); null while pending (MED-18) */
  decidedByIdentifier: string | null;
  /** Reception's reason; only present for a rejected request */
  rejectionReason: string | null;
  /** True while the request is pending and the appointment is still paid, without a prescription and before its start; the agenda marker follows this, not the state alone (a pending request of an appointment the patient canceled stays pending but is not open) */
  isOpen: boolean;
}

/** GET /api/staff/reception/cancellation-requests (receptionist, hospital network; backed by vw_solicitudes_cancelacion_recepcion), pending first. No payment, refund or clinical fields */
export interface ReceptionCancellationRequestItem extends Omit<DoctorCancellationRequestItem, 'isOpen' | 'decidedByIdentifier'> {
  doctor: string;
  decidedBy: string | null;
  /** True while the request is pending, the appointment is still paid without a prescription and the start has not come (the same conditions as the decision procedure) */
  canDecide: boolean;
}

/** POST /api/staff/doctor/cancellation-requests body (201 answers a DoctorCancellationRequestItem-like row: requestId, folio, state, requestedAt). Reason trimmed, 1-300 chars (MED-18) */
export interface CreateCancellationRequest {
  folio: string;
  reason: string;
}

/** POST /api/staff/doctor/cancellation-requests 201 response */
export interface CreateCancellationResponse {
  requestId: number;
  folio: string;
  state: 'pending';
  requestedAt: string;
}

/** POST /api/staff/reception/cancellation-requests/:id/decision body; a rejection needs a reason of 1-300 chars (REC-31) */
export interface DecideCancellationRequest {
  decision: 'approve' | 'reject';
  reason?: string;
}

/** POST /api/staff/reception/cancellation-requests/:id/decision 200 response; refundAmount and refundState are the patient's money, shown to reception only as the outcome of the decision */
export interface DecideCancellationResponse {
  requestId: number;
  state: 'approved' | 'rejected';
  folio: string;
  appointmentStatus: string;
  refundAmount: number;
  refundState: 'processing' | null;
}

// ---- Identity and sessions (SPEC-009, M1) xd

export type Role = 'patient' | 'doctor' | 'receptionist' | 'cashier' | 'administrator';

/** POST /api/auth/login body: one field, a patient e-mail or a staff institutional identifier (ACC-10) */
export interface LoginRequest {
  access: string;
  password: string;
}

/** A patient the session may act for: its own record or a minor with an active guardian link (D-67) */
export interface SessionPatient {
  patientId: number;
  name: string;
  birthDate: string;
  isOwn: boolean;
  isMinor: boolean;
}

/** POST /api/auth/login 200 and GET /api/auth/session: who is signed in; never a hash or a token */
export interface SessionInfo {
  role: Role;
  displayName: string;
  identifier: string | null;
  patients: SessionPatient[];
  /** True while the password was set by someone else (D-150): only session read, sign-out, sign-in and the own password change are open */
  mustChangePassword: boolean;
}

/** PATCH /api/me/email body (patient only, D-64) */
export interface ChangeLoginEmailRequest {
  currentPassword: string;
  newEmail: string;
}

/** PATCH /api/me/password and PATCH /api/staff/me/password body (D-64; MED-10) */
export interface ChangePasswordRequest {
  currentPassword: string;
  newPassword: string;
  confirmPassword: string;
}

/** PATCH /api/staff/me/contact body: only these two fields, nothing else is accepted (MED-10; SPEC-009/CA-16) */
export interface UpdateStaffContactRequest {
  contactEmail: string | null;
  phone: string | null;
}

/** POST /api/staff/admin/receptionist-accounts/:accountId/deactivate and /reactivate body (D-47) */
export interface AccountStateRequest {
  reason: string;
}

/** POST /api/staff/reception/staff/:employeeId/status body (D-35) */
export interface StaffAccountStateRequest {
  active: boolean;
  reason: string;
}

/** Result of an account state change */
export interface AccountStateResponse {
  accountId: number;
  isActive: boolean;
  changedAt: string;
}

/** GET /api/staff/admin/receptionist-accounts item (backed by vw_cuentas_recepcion_admin) */
export interface ReceptionistAccountItem {
  accountId: number;
  identifier: string;
  name: string;
  isActive: boolean;
  createdAt: string;
  deactivatedAt: string | null;
  reactivatedAt: string | null;
}

/** Outcome of one use of the simulated payment button. unmatched/untrusted never come from the button (the server pays the appointment's own line with its own amount); a declined outcome has no trigger until the owner decides it (PAC-14), so the server always sends approved xd */
export type PaymentOutcome = 'matched' | 'declined' | 'duplicate' | 'late';
export type PaymentState = 'issued' | 'paid' | 'expired' | 'canceled' | 'none';

/** POST /api/appointments/:folio/payment, header Idempotency-Key (UUID, required). patientId only selects among the patients of the session (itself or a linked minor); the paying account is always the signed-in one (SPEC-012, SPEC-009/CA-08) xd */
export interface PayAppointmentRequest {
  patientId?: number;
  /** «Simular pago rechazado» of the demonstration (D-138): the answer is outcome declined and nothing is recorded */
  simulate?: 'declined';
}

/** POST /api/appointments/:folio/payment 200 for every business outcome, including declined, duplicate and late (D-24: a late payment is refunded in full, never reactivates the appointment). The same key with the same content returns the stored result with replayed true xd */
export interface PayAppointmentResponse {
  folio: string;
  outcome: PaymentOutcome;
  appointmentStatus: string;
  paymentState: PaymentState;
  amount: number;
  paidAt: string | null;
  transactionId: string | null;
  refundAmount: number | null;
  refundState: 'processing' | null;
  replayed: boolean;
}

/** GET /api/appointments/:folio?patientId= (procedure usp_detalle_pago_cita; the status is computed without writing, so an unpaid hold past its deadline already reads as expired, D-89) xd */
export interface AppointmentPaymentDetail {
  folio: string;
  appointmentStatus: string;
  paymentState: PaymentState;
  paymentReference: string | null;
  paymentDeadline: string | null;
  amount: number;
  currency: 'MXN';
  paidAt: string | null;
  receiptAvailable: boolean;
  isFree: boolean;
}

// ---- Lists of M4-C and the appointment receipt (SPEC-005, SPEC-011, D-52, D-76) xd

/** GET /api/staff/arrival-registry (reception, hospital network only): reception's history of consultations and services (D-130). Query: date=YYYY-MM-DD (one local day), or from and to (inclusive, from <= to, at most 93 days); with none of them, today;
 * optional kind=consultation|service, status=<statusCode> and q (a folio, or part of the patient's name). For a service, place is the laboratory and doctor is null. Never clinical data (RN-14) xd */
export interface ArrivalRegistryItem {
  kind: 'consultation' | 'service';
  itemId: number;
  folio: string;
  patient: string;
  isMinor: boolean;
  guardianId: number | null;
  guardianName: string | null;
  doctor: string | null;
  service: string | null;
  place: string | null;
  technician: string | null;
  startAt: string;
  endAt: string;
  localDate: string;
  shift: string;
  statusCode: string;
  status: string;
  paid: boolean;
  isFree: boolean;
  channel: 'online' | 'reception' | null;
  arrivedAt: string | null;
  windowState: 'arrived' | 'before' | 'open' | 'closed' | 'not_applicable';
}

/** GET /api/staff/doctor/consultations?date=YYYY-MM-DD or ?from=&to= (041: a range with no day limit, no carry-over; doctor of the session, hospital network only): "Por cerrar" is consultationState 'to_close' (D-57); no consultation content xd */
export interface DoctorConsultationItem {
  appointmentId: number;
  folio: string;
  /** 041 (item 9): the patient's id, to open the record */
  patientId: number;
  patient: string;
  isMinor: boolean;
  startAt: string;
  endAt: string;
  localDate: string;
  room: string | null;
  statusCode: string;
  status: string;
  isFree: boolean;
  arrivedAt: string | null;
  consultationState: 'not_started' | 'in_progress' | 'to_close' | 'window_expired' | 'closed' | 'incomplete' | 'not_applicable';
}

/** Data of the receipt of a paid appointment (procedure usp_datos_comprobante_cita, 014); the PDF of GET /api/appointments/:folio/receipt.pdf is drawn from it xd */
export interface AppointmentReceiptData {
  folio: string;
  patient: string;
  specialty: string;
  doctor: string;
  startAt: string;
  endAt: string;
  room: string;
  appointmentStatus: string;
  amount: number;
  currency: string;
  paidAt: string | null;
  transactionId: string | null;
  paymentReference: string | null;
  policyName: string;
  fullRefundHours: number;
  partialRefundHours: number;
  fullRefundPercent: number;
  partialRefundPercent: number;
  lateRefundPercent: number;
}

// Registration of people (SPEC-010, SPEC-011; 016_registro_personas.sql). The doctor registration is firm (D-116); the rest is proposed for cut by the owner xd
export type StaffKind = 'doctor' | 'receptionist' | 'cashier' | 'technician';
/** GET /api/staff/reception/staff?kind= : no clinical, sales or payment data (RN-14), no hash xd */
export interface StaffListItem {
  employeeId: number;
  kind: StaffKind;
  fullName: string;
  employeeNumber: string;
  identifier: string | null;
  active: boolean;
  specialtyId: number | null;
  specialty: string | null;
  professionalLicense: string | null;
  attendsMinors: boolean | null;
  laboratory: string | null;
}
/** POST /api/staff/reception/doctors. The server generates the initial password, shows it once to whoever creates the account and never stores it in clear (PROVISIONAL reading of Q-11/P-02) xd */
export interface RegisterDoctorRequest {
  firstName: string;
  lastNamePaternal: string;
  lastNameMaternal?: string | null;
  curp: string;
  employeeNumber: string;
  hireDate: string;
  specialtyId: number;
  professionalLicense: string;
  attendsMinors?: boolean;
  contactEmail?: string | null;
  phone?: string | null;
}
/** POST .../temporary-password (D-136, D-149): a new temporary password for an existing account, shown once (no-store); the account must change it at its next sign-in (D-150) and its sessions are revoked. identifier is null for a patient xd */
export interface TemporaryPasswordResponse {
  accountId: number;
  role: 'patient' | 'doctor' | 'receptionist' | 'cashier';
  identifier: string | null;
  temporaryPassword: string;
  issuedAt: string;
}
export interface RegisterStaffResponse {
  employeeId: number;
  accountId: number;
  role: 'doctor' | 'receptionist' | 'cashier';
  identifier: string;
  fullName: string;
  initialPassword: string;
}

// ---- Registration of people (SPEC-010, SPEC-011; routes/registration.ts) and the patient's health profile (028_perfil_alta_paciente.sql) xd

/** POST /api/staff/registration/receptionists and /cashiers: the role comes from the route, never from the body (D-35, D-47). Same answer as the doctor's xd */
export interface RegisterStaffMemberRequest {
  firstName: string;
  lastNamePaternal: string;
  lastNameMaternal?: string | null;
  curp: string;
  employeeNumber: string;
  hireDate: string;
  contactEmail?: string | null;
  phone?: string | null;
}
/** POST /api/staff/registration/technicians: a technician has no account (D-33) and belongs to one laboratory (D-84): general, or the laboratory of a specialty xd */
export interface RegisterTechnicianRequest extends RegisterStaffMemberRequest {
  laboratory: 'general' | 'specialty';
  specialtyId?: number | null;
  qualificationNote?: string | null;
}
export interface RegisterTechnicianResponse {
  employeeId: number;
  fullName: string;
  employeeNumber: string;
  laboratoryId: number | null;
  laboratory: string;
  active: boolean;
}
export type PatientGender = 'female' | 'male' | 'other' | 'undisclosed';
/** GET /api/me/minors: one row per person with an active guardian link to the session's account (UI-P12; D-34, D-67) xd */
export interface MinorItem {
  patientId: number;
  names: string;
  lastName1: string;
  lastName2: string | null;
  birthDate: string;
  gender: PatientGender | null;
  curp: string;
  relationship: string;
  linkedAt: string;
  age: number;
  /** false once the person turned 18: the guardian still sees them until their own account exists, but books nothing (D-34) */
  canBook: boolean;
}
/** POST /api/me/minors: add a new minor by CURP, or relink one this account unlinked before (D-67) xd */
export interface LinkMinorRequest {
  curp: string;
  names: string;
  lastName1: string;
  lastName2?: string | null;
  birthDate: string;
  gender: PatientGender;
  relationship: string;
}
/** POST /api/me/minors 201: created is false when an earlier link was renewed; the registered data are returned unchanged xd */
export interface LinkMinorResponse {
  patientId: number;
  created: boolean;
  names: string;
  lastName1: string;
  lastName2: string | null;
  birthDate: string;
  relationship: string;
}
/** POST /api/staff/registration/patients: an adult; with loginEmail the patient also gets an account whose initial password is shown once xd */
export interface RegisterPatientByReceptionRequest {
  firstName: string;
  lastNamePaternal: string;
  lastNameMaternal?: string | null;
  birthDate: string;
  curp: string;
  gender?: PatientGender | null;
  phone?: string | null;
  contactEmail?: string | null;
  loginEmail?: string | null;
}
export interface RegisterPatientByReceptionResponse {
  patientId: number;
  accountId: number | null;
  hasAccount: boolean;
  fullName: string;
  initialPassword: string | null;
}
/** POST /api/auth/register (public): adult self-registration; a conflict never says which value clashed (PROVISIONAL, no enumeration of CURP or e-mail) xd */
export interface RegisterPatientRequest {
  firstName: string;
  lastNamePaternal: string;
  lastNameMaternal?: string | null;
  birthDate: string;
  curp: string;
  email: string;
  password: string;
  confirmPassword: string;
  phone?: string | null;
  gender?: PatientGender | null;
}
export interface RegisterPatientResponse {
  registered: true;
}

/** Who reported a self-reported health value (D-61): the patient, or the guardian of a minor xd */
export type HealthReporter = 'patient' | 'guardian' | 'doctor';
export interface HealthAllergy {
  allergyId: number;
  description: string;
  source: 'self_reported' | 'clinician';
  reportedBy: HealthReporter;
  recordedAt: string;
  active: boolean;
  deactivatedAt: string | null;
  deactivationReason: string | null;
  withdrawable: boolean;
}
export interface HealthMeasurement {
  heightCm: number | null;
  weightKg: number | null;
  source: 'self_reported' | 'clinician';
  reportedBy: HealthReporter;
  recordedAt: string;
}
export interface HealthCondition {
  description: string;
  recordedBy: string;
  recordedAt: string;
  active: boolean;
}
/** GET /api/me/health and /api/patients/:id/health: the profile with source and date on every value (D-61, D-66); conditions are read-only xd */
export interface HealthProfile {
  patientId: number;
  isOwn: boolean;
  canReport: boolean;
  phone: string | null;
  gender: PatientGender | null;
  bloodType: string | null;
  allergiesStatus: 'unknown' | 'none_known' | 'recorded';
  currentHeight: HealthMeasurement | null;
  currentWeight: HealthMeasurement | null;
  measurements: HealthMeasurement[];
  allergies: HealthAllergy[];
  conditions: HealthCondition[];
}
export interface ReportMeasurementRequest {
  heightCm?: number | null;
  weightKg?: number | null;
}
export interface AddAllergyRequest {
  description: string;
}
export interface WithdrawAllergyRequest {
  reason: string;
}
export interface UpdateContactRequest {
  phone?: string | null;
  gender?: PatientGender | null;
}

// ---- Consultation, prescription and incomplete care (M5, SPEC-002; 018_consultas.sql) xd

export type ConsultationState = 'in_progress' | 'issued' | 'incomplete';
export interface MedicationLine {
  text: string;
  instructions: string;
}
/** An allergy line of the consultation (041, item 6) xd */
export interface AllergyLine {
  lineNumber: number;
  description: string;
}
/** Services the doctor indicates are plain text lines of the prescription, never an order (D-77) xd */
export interface ServiceLine {
  text: string;
  indication: string;
}

/** The consultation of the assigned doctor. revision is an opaque text token ('0x' and 16 hex digits): the screen only echoes it back xd */
export interface ConsultationDetail {
  folio: string;
  /** 041 (item 9) */
  patientId: number;
  patient: string;
  birthDate: string;
  ageYears: number;
  gender: string | null;
  specialty: string;
  room: string | null;
  startAt: string;
  endAt: string;
  arrivedAt: string | null;
  state: ConsultationState;
  revision: string;
  startedAt: string;
  lastSavedAt: string;
  windowEndsAt: string;
  toClose: boolean;
  weightKg: number | null;
  /** In metres for the doctor (PROVISIONAL C-34); the database stores centimetres xd */
  heightM: number | null;
  findings: string | null;
  diagnosis: string | null;
  treatment: string | null;
  /** Duration of the treatment (owner decision recorded as D-112 by the integrator): required to close xd */
  treatmentDuration: string | null;
  observations: string | null;
  outcome: string | null;
  prescriptionFolio: string | null;
  issuedAt: string | null;
  alreadyStarted: boolean | null;
  medications: MedicationLine[];
  services: ServiceLine[];
  /** 041 (item 6): the allergies this consultation adds; they enter the patient's record as clinician entries at closure (D-120) */
  allergies: AllergyLine[];
}

/** PUT /api/staff/doctor/consultations/:folio (autosave). A stale revision is 409 CONSULTATION_STALE_REVISION and nothing is written xd */
export interface SaveConsultationRequest {
  revision: string;
  weightKg: number | null;
  heightM: number | null;
  findings: string | null;
  diagnosis: string | null;
  treatment: string | null;
  treatmentDuration: string | null;
  observations: string | null;
  outcome: string | null;
  medications: MedicationLine[];
  services: ServiceLine[];
  /** 041 (item 6): the allergy descriptions this consultation adds. Absent keeps what is saved; [] clears this consultation's lines; at most 20, each 1-200 characters, no duplicates ignoring case */
  allergies?: string[];
}
export interface SaveConsultationResponse {
  revision: string;
  savedAt: string;
}
export interface CloseConsultationRequest {
  revision: string;
}
export interface CloseConsultationResponse {
  prescriptionFolio: string;
  issuedAt: string;
  appointmentFolio: string;
  appointmentStatus: string;
}
export interface DeclareIncompleteRequest {
  reason: string;
  careProvided: 'none' | 'partial';
}
export interface DeclareIncompleteResponse {
  caseId: number;
  appointmentFolio: string;
  appointmentStatus: string;
}
/** Consultations in progress for reception: no clinical content xd */
export interface ReceptionInProgressItem {
  folio: string;
  patient: string;
  doctor: string;
  room: string | null;
  startAt: string;
  /** Block 5 (D-140): null for a paid consultation with an arrival that the doctor never started */
  startedAt: string | null;
  /** Block 5: when reception recorded the arrival of the appointment */
  arrivedAt: string | null;
  windowEndsAt: string;
  canDeclare: boolean;
}
/** @deprecated D-142 withdrew the patient portal's prescription list: GET /api/patients/:id/prescriptions answers 404. Kept only so the front of
 * PR 41 still compiles (it already falls back to an empty list); remove it once app/web stops importing it xd */
export interface PatientPrescriptionItem {
  appointmentFolio: string;
  prescriptionFolio: string;
  issuedAt: string;
  doctor: string;
  specialty: string;
}
/** The final prescription with the data frozen at closure (RN-67; D-77 section order: findings, diagnosis, treatment, medications, services, observations) xd */
export interface PrescriptionView {
  prescriptionFolio: string;
  issuedAt: string;
  appointmentFolio: string;
  /** 041 (item 9) */
  patientId: number;
  /** 041 (item 7): the outcome (desenlace) the doctor wrote; the PDF does not print it (RF-12) */
  outcome: string | null;
  specialty: string;
  doctor: string;
  doctorLicense: string;
  patient: string;
  patientAgeYears: number;
  weightKg: number | null;
  heightM: number | null;
  findings: string | null;
  diagnosis: string;
  treatment: string;
  treatmentDuration: string;
  observations: string | null;
  medications: MedicationLine[];
  services: ServiceLine[];
  /** 041 (item 6): the allergies this consultation added */
  allergies: AllergyLine[];
}

// ---- Cashier, administrator and doctor-log routes (SPEC-015, SPEC-017, SPEC-018 minimum; migrations 011, 012 and 020), lane L6. Mounted under
// /api/staff: /cashier/*, /admin/* and /doctor/patient-log (a deviation from the planned /api/admin paths, recorded in SPEC-017 and SPEC-018) xd

/** GET /api/staff/cashier/prescriptions/:folio (only the folio and the medication names, RN-31; no diagnosis or instructions) */
export interface CashierPrescription {
  folio: string;
  medications: Array<{ lineNumber: number; name: string }>;
}

/** GET /api/staff/cashier/buyers?q= (patients and walk-in customers; only id, full name and, for a patient, the login e-mail) */
export interface CashierBuyer {
  kind: 'patient' | 'walk_in';
  id: number;
  fullName: string;
  email: string | null;
}

/** GET /api/staff/cashier/medications (active medications with stock; backed by vw_existencias_caja) */
export interface CashierMedication {
  medicationId: number;
  name: string;
  presentation: string;
  saleUnit: string;
  fraction: string;
  prescriptionRequired: boolean;
  antibiotic: boolean;
  unitPrice: number;
  stock: number;
}

/** POST /api/staff/cashier/sales body. Exactly one buyer field; lines are { medicationId, quantity }; collectionToken is the idempotency token of the attempt (1-40 chars of letters, digits, - and _) */
export interface CashierSaleRequest {
  collectionToken: string;
  expectedTotal: number;
  patientId?: number;
  walkInCustomerId?: number;
  buyerName?: string;
  lines: Array<{ medicationId: number; quantity: number }>;
  prescriptionSource?: 'hospital' | 'external';
  prescriptionFolio?: string;
  prescriptionConfirmed?: boolean;
  antibioticRecorded?: boolean;
}

/** A receipt row (vw_recibos_caja) */
export interface CashierReceipt {
  saleId: number;
  folio: string;
  soldAt: string;
  cashierId: string;
  buyer: string;
  buyerKind: 'patient' | 'walk_in' | 'name';
  prescriptionSource: 'hospital' | 'external' | null;
  prescriptionFolio: string | null;
  lineCount: number;
  total: number;
  status: string;
}
/** POST /api/staff/cashier/sales: 201 the first time, 200 with alreadyCollected true for the same token and sale */
export interface CashierSaleResponse extends CashierReceipt {
  alreadyCollected: boolean;
}
export interface CashierReceiptLine {
  lineNumber: number;
  itemKind: 'medication' | 'service';
  itemId: number;
  itemName: string;
  presentation: string | null;
  saleUnit: string | null;
  quantity: number;
  unitPrice: number;
  lineTotal: number;
}
/** GET /api/staff/cashier/receipts/:folio */
export interface CashierReceiptDetail extends CashierReceipt {
  lines: CashierReceiptLine[];
}

/** Administrator catalogs (SPEC-017; views vw_admin_*). Omitted fields of a PATCH go to the procedure as NULL; a specialty's code is never sent on edit */
export interface AdminSpecialty {
  specialtyId: number;
  name: string;
  code: string;
  price: number;
  active: boolean;
  activeDoctors: number;
}
export interface AdminSpecialtyCreate {
  name: string;
  code: string;
  price: number;
}
export interface AdminSpecialtyPatch {
  name?: string;
  price?: number;
}
export interface AdminService {
  serviceId: number;
  name: string;
  description: string | null;
  price: number;
  scope: 'general' | 'specialty';
  specialtyIds: number[];
  specialties: string | null;
  onlineBookable: boolean;
  prescriptionRequired: boolean;
  active: boolean;
  /** Spanish text of scope, set by the server (A12) */
  scopeLabel?: string;
}
export interface AdminServiceCreate {
  name: string;
  description?: string;
  price: number;
  scope: 'general' | 'specialty';
  specialtyIds?: number[];
  onlineBookable?: boolean;
}
export interface AdminServicePatch {
  name?: string;
  description?: string;
  price?: number;
  scope?: 'general' | 'specialty';
  specialtyIds?: number[];
  onlineBookable?: boolean;
  active?: boolean;
}
export type Fraction = 'IV' | 'V' | 'VI';
export interface AdminMedication {
  medicationId: number;
  name: string;
  presentation: string;
  saleUnit: string;
  unitPrice: number;
  stock: number;
  fraction: Fraction;
  prescriptionRequired: boolean;
  antibiotic: boolean;
  active: boolean;
}
export interface AdminMedicationCreate {
  name: string;
  presentation: string;
  saleUnit: string;
  unitPrice: number;
  fraction: Fraction;
  antibiotic?: boolean;
}
export interface AdminMedicationPatch {
  unitPrice?: number;
  saleUnit?: string;
  fraction?: Fraction;
  antibiotic?: boolean;
}
/** POST /api/staff/admin/medications/:id/stock-entries (quantity > 0) and /stock-adjustments (quantity != 0, reason mandatory) */
export interface AdminStockChange {
  quantity: number;
  reason?: string;
}
export interface AdminStockResult {
  medicationId: number;
  stock: number;
}
export interface AdminStockMovement {
  movementId: number;
  medicationId: number;
  medication: string;
  type: string;
  quantity: number;
  reason: string | null;
  creatorType: string;
  actor: string | null;
  createdAt: string;
  /** Spanish texts of type and creatorType, set by the server (A12) */
  typeLabel?: string;
  creatorTypeLabel?: string;
}
export interface AdminRoom {
  roomId: number;
  code: string;
  name: string;
  floor: number | null;
  active: boolean;
  activeBlocks: number;
}
/** GET /api/staff/admin/rooms/occupancy?roomId= : one row per schedule block that uses a room (vw_admin_consultorios_ocupacion) */
export interface AdminRoomOccupancyItem {
  roomId: number; roomCode: string; shift: string; weekday: number; blockId: number; doctorId: number; doctor: string; validFrom: string; validTo: string | null;
}
export interface AdminRoomCreate {
  code: string;
  name: string;
  floor?: number;
}
export interface AdminRoomPatch {
  code?: string;
  name?: string;
  floor?: number;
}
/** Body of the .../status routes */
export interface AdminStatusChange {
  active: boolean;
}

/** A page of a log read: total is the number of rows of the filter, items the requested page (newest first) */
export interface LogPage<T> {
  total: number;
  page: number;
  pageSize: number;
  items: T[];
}
/** GET /api/staff/admin/logs/appointment-status?from=&to=&folio=&page=&pageSize= (from and to are local dates, both included) */
export interface AppointmentStatusLogItem {
  logId: number;
  loggedAt: string;
  folio: string;
  previousStatus: string;
  newStatus: string;
  cost: number;
  policy: string;
  band: string | null;
  refundedAmount: number;
  actor: string;
  reason: string | null;
}
/** GET /api/staff/admin/logs/consultation-history (no clinical column, D-42; the prescription folio only for a completed, issued consultation) */
export interface ConsultationHistoryLogItem {
  logId: number;
  loggedAt: string;
  username: string | null;
  role: string;
  ip: string | null;
  folio: string;
  doctor: string;
  patient: string;
  prescriptionFolio: string | null;
  outcome: 'completed' | 'incomplete' | 'no_show' | 'canceled_by_doctor' | 'request_rejected';
  specialty: string;
  room: string;
}
/** GET /api/staff/doctor/patient-log?patientId= or ?name= (hospital network only; the doctor sees only patients with whom they have or had appointments; diagnosis only from an issued prescription, D-42; the database's '—' for another doctor's appointments reaches the client as null) */
export interface DoctorPatientLogItem {
  logId: number;
  loggedAt: string;
  folio: string;
  appointmentAt: string;
  status: string;
  doctor: string;
  specialty: string;
  cost: number;
  patient: string;
  diagnosis: string | null;
}

// ---- Services, online part (M6; D-83, D-94, D-96; 019_servicios.sql, carril servicios-a) xd
/** GET /api/services/catalog: one row per service and laboratory offered online (a specialty service once per linked active specialty, D-96) */
export interface OnlineServiceItem {
  serviceId: number;
  name: string;
  description: string | null;
  price: number;
  scope: 'general' | 'specialty';
  specialtyId: number | null;
  area: string;
  laboratory: string;
}
/** GET /api/services/slots?date=YYYY-MM-DD: one-hour starts on the 30-minute grid, from the next slot up to three months (no capacity limit, D-83) */
export interface ServiceSlot {
  startAt: string;
  endAt: string;
  shiftId: number;
  shift: string;
}
/** POST /api/services/purchases (header Idempotency-Key: UUID): paid in the same step (D-83); 1 to 10 lines */
export interface PurchaseServicesRequest {
  patientId?: number;
  /** «Simular pago rechazado» of the demonstration (D-138): the answer is outcome declined and nothing is created or recorded */
  simulate?: 'declined';
  lines: Array<{ serviceId: number; specialtyId?: number | null; startAt: string }>;
  /** The total the screen showed; the database compares it with the live prices after freezing them (SALE_TOTAL_CHANGED, 51028) and it is part of the idempotency fingerprint (review 2026-12-06) */
  expectedTotal: number;
}
export interface PurchasedServiceLine {
  requestId: number;
  service: string;
  laboratory: string;
  startAt: string;
  endAt: string;
  shift: string | null;
  price: number;
}
export interface PurchaseServicesResponse {
  outcome: 'matched' | 'declined';
  folio: string | null;
  paidAt: string | null;
  total: number | null;
  transactionId: string | null;
  alreadyProcessed: boolean;
  lines: PurchasedServiceLine[];
}
/** Realization state (RN-39, D-94): pending_collection is a reception purchase not yet collected; stateLabel carries the derived "Cobro vencido" (D-109) */
export type ServiceRequestState = 'pending_collection' | 'to_perform' | 'arrival_registered' | 'performed' | 'no_show';
/** GET /api/services?patientId=: the patient's services with the effective state (D-89) and the derived payment (no result content, RN-14) */
export interface PatientServiceItem {
  requestId: number;
  folio: string;
  service: string;
  laboratory: string;
  startAt: string | null;
  endAt: string | null;
  shift: string | null;
  state: ServiceRequestState;
  stateLabel: string;
  collectionOverdue: boolean;
  technician: string | null;
  arrivedAt: string | null;
  outcomeAt: string | null;
  paid: boolean;
  paymentChannel: 'online' | 'cashier' | null;
  paidAt: string | null;
  price: number;
  bookingChannel: 'online' | 'cashier';
  purchasedAt: string;
  resultAvailable: boolean;
}
/** GET /api/services/purchases/:folio?patientId=: the purchase receipt data (UI-P10 step 4) */
export interface PatientServicePurchase {
  folio: string;
  patientName: string;
  purchasedAt: string;
  bookingChannel: 'online' | 'cashier';
  total: number;
  transactionId: string | null;
  lines: Array<Pick<PatientServiceItem, 'requestId' | 'service' | 'laboratory' | 'startAt' | 'endAt' | 'shift' | 'state' | 'stateLabel' | 'collectionOverdue' | 'paid' | 'paymentChannel' | 'paidAt' | 'price'>>;
}
/** GET /api/services/:requestId/result?patientId=: simulated result, only for the person of the booking (RN-14, RN-53, D-48) */
export interface PatientServiceResult {
  requestId: number;
  folio: string;
  service: string;
  laboratory: string;
  technician: string | null;
  startAt: string | null;
  endAt: string | null;
  arrivedAt: string | null;
  generatedAt: string;
  version: number;
  summary: string | null;
  isSimulated: boolean;
  reportReference: string | null;
  chartData: string | null;
}

// ---- Services, reception check-in (D-83, D-84; 019_servicios.sql, carril servicios-a). Hospital network and role receptionist; no result or clinical data (RN-14) xd
/** GET /api/staff/services/today?date=YYYY-MM-DD: the day's services */
export interface StaffServiceTodayItem {
  requestId: number;
  folio: string;
  customer: string;
  service: string;
  laboratory: string;
  startAt: string;
  endAt: string | null;
  state: ServiceRequestState;
  stateLabel: string;
  paid: boolean;
  arrivedAt: string | null;
  technician: string | null;
  /** Block 5 (A10): the customer is a minor (a patient under 18, or a customer with no account who has a guardian) */
  isMinor: boolean;
  guardianId: number | null;
  guardianName: string | null;
  /** True from 15 minutes before the start to 15 minutes after (the check-in window of D-83) */
  windowOpen: boolean;
}
/** GET /api/staff/services/technicians?laboratory=: active technicians, optionally only those of one laboratory, by its name (D-84) */
export interface ServiceTechnicianItem {
  technicianId: number;
  name: string;
  laboratory: string;
}
/** POST /api/staff/services/:requestId/check-in: reception records the arrival and assigns a technician of the laboratory */
export interface ServiceCheckInRequest {
  technicianId: number;
  documentType: 'ine' | 'passport' | 'other';
  documentOtherName?: string | null;
  guardianId?: number | null;
  notes?: string | null;
}
export interface ServiceCheckInResponse {
  requestId: number;
  folio: string;
  customer: string;
  service: string;
  laboratory: string;
  technician: string;
  startAt: string;
  endAt: string;
  arrivedAt: string;
}

// ---- In-hospital service purchases (D-94 phase 9; D-109; 021_d94_servicios_hospital.sql and 031), lane servicios-c. Mounted under /api/staff behind
// the hospital network check: /reception/service-purchases, /reception/service-requests/:id/reschedule, /cashier/service-*.
// Times are ISO 8601 with the -06:00 offset. Reception and the cashier never see results or clinical data xd

/** One line of POST /api/staff/reception/service-purchases: a catalog service at a 30-minute grid start; specialtyId only for a specialty service (D-96) */
export interface ServicePurchaseLineRequest {
  serviceId: number;
  startAt: string;
  specialtyId?: number;
}

/** POST /api/staff/reception/service-purchases: idempotent by registrationKey; exactly one of patientId or walkInCustomerId */
export interface ServicePurchaseRequest {
  registrationKey: string;
  patientId?: number;
  walkInCustomerId?: number;
  lines: ServicePurchaseLineRequest[];
  expectedTotal: number;
}

/** A service request of an in-hospital purchase. state: pending_collection («Pendiente de cobro»), to_perform, arrival_registered, performed or no_show */
export interface ServicePurchaseRequestLine {
  requestId: number;
  serviceId: number;
  service: string;
  laboratory: string;
  startAt: string;
  endAt: string;
  state: string;
  price: number;
  /** null when the request is no longer pending collection (a same-key repeat of a collected purchase) xd */
  collectibleUntil: string | null;
}

/** 201 (new) or 200 (alreadyRegistered) of POST /api/staff/reception/service-purchases */
export interface ServicePurchaseResponse {
  folio: string;
  registeredAt: string;
  customer: string;
  customerKind: 'patient' | 'walk_in';
  total: number;
  alreadyRegistered: boolean;
  requests: ServicePurchaseRequestLine[];
}

/** GET /api/staff/reception/service-purchases (REC-23): the derived label of each in-hospital purchase; no stored state (D-109) */
export interface ServicePurchaseStatus {
  folio: string;
  registeredAt: string;
  patientId: number | null;
  customerId: number | null;
  customer: string;
  customerKind: 'patient' | 'walk_in';
  bookedByRole: string;
  requestCount: number;
  total: number;
  /** Pendiente de cobro | Cobro vencido | Cobrada | No acudió */
  status: string;
  paidAt: string | null;
}

/** POST /api/staff/reception/service-requests/:id/reschedule (D-109): same row, folio and frozen price */
export interface ServiceRescheduleResponse {
  requestId: number;
  folio: string;
  service: string;
  laboratory: string;
  startAt: string;
  endAt: string;
  state: string;
  price: number;
  collectibleUntil: string;
}

/** GET /api/staff/cashier/service-purchases (CAJ-03) */
export interface CashierServicePurchase {
  folio: string;
  registeredAt: string;
  patientId: number | null;
  customerId: number | null;
  customer: string;
  customerKind: 'patient' | 'walk_in';
  amount: number;
  pendingCount: number;
}

/** GET /api/staff/cashier/service-lines?patientId=|walkInCustomerId=: what the cashier may collect */
export interface CashierServiceLine {
  folio: string;
  requestId: number;
  service: string;
  laboratory: string;
  startAt: string;
  endAt: string;
  price: number;
  state: string;
  stateLabel: string;
  collectibleUntil: string | null;
  /** @deprecated Withdrawn by D-119 and D-123 (every service is paid before it is performed): the server never sends it. Kept only so the front of
   * PR 41 still compiles; remove it once app/web stops reading it xd */
  mandatory?: boolean;
}

/** One line of POST /api/staff/cashier/service-sales: a medication or the collection of an existing request (D-110: the cashier adds no service) */
export type CashierServiceSaleLine =
  | { medicationId: number; quantity: number }
  | { requestId: number };

/** POST /api/staff/cashier/service-sales: the sale of 012 extended with service lines; a buyer who only gives a name cannot buy services */
export interface CashierServiceSaleRequest {
  collectionToken: string;
  expectedTotal: number;
  patientId?: number;
  walkInCustomerId?: number;
  buyerName?: string;
  lines: CashierServiceSaleLine[];
  prescriptionSource?: 'hospital' | 'external';
  prescriptionFolio?: string;
  prescriptionConfirmed?: boolean;
  antibioticRecorded?: boolean;
}

/** A service line of a receipt (vw_lineas_servicio_recibo_caja) */
export interface CashierReceiptServiceLine {
  lineNumber: number;
  requestId: number;
  serviceFolio: string;
  service: string;
  laboratory: string;
  startAt: string;
  endAt: string;
  state: string;
  unitPrice: number;
}

/** 201 or 200 (alreadyCollected) of POST /api/staff/cashier/service-sales */
export interface CashierServiceSaleResponse extends CashierSaleResponse {
  serviceLines: CashierReceiptServiceLine[];
}

// ---- SPEC-018 patient record, ADM-28 catalog change log (030_administracion_revision.sql; the sale void requests and the review queue were withdrawn by 035) ----
/** GET /api/staff/admin/records/patients/:id (administrator; D-35, D-42: never a consultation in progress or the content of an incomplete one; no log row, P-12) */
export interface PatientRecord {
  header: { patientId: number; fullName: string; birthDate: string; age: number; gender: string | null; email: string | null; phone: string | null; bloodType: string | null; hasAccount: boolean; active: boolean; genderLabel?: string | null };
  health: Array<{ kind: 'allergy' | 'condition' | 'measurement'; kindLabel?: string; description: string; source: string; recordedAt: string; active: boolean }>;
  appointments: Array<{
    appointmentId: number; folio: string; startAt: string; doctor: string; specialty: string; status: string; statusCode: number; price: number;
    consultationState: 'in_progress' | 'issued' | 'incomplete' | null; consultationNote: string | null; prescriptionFolio: string | null;
    caseDeclaredBy: string | null; careProvided: string | null; patientChoice: string | null; caseState: string | null;
    consultationStateLabel?: string | null; caseDeclaredByLabel?: string | null; careProvidedLabel?: string | null; patientChoiceLabel?: string | null; caseStateLabel?: string | null;
  }>;
  prescriptions: Array<{
    prescriptionId: number; folio: string; appointmentFolio: string; issuedAt: string; doctor: string; weightKg: number | null; heightCm: number | null;
    findings: string | null; diagnosis: string | null; treatment: string | null; treatmentDuration: string | null; notes: string | null;
  }>;
  prescriptionLines: Array<{ prescriptionFolio: string; kind: 'medication' | 'service'; kindLabel?: string; lineNumber: number; itemText: string; instructions: string }>;
  services: Array<{
    reservationFolio: string; serviceRequestId: number; serviceName: string; laboratory: string; unitPrice: number; quantity: number; scheduledAt: string;
    fulfillment: string; fulfillmentLabel?: string; resultSummary: string | null;
  }>;
  payments: Array<{ kind: 'consultation_payment' | 'service_payment' | 'refund'; kindLabel?: string; reference: string; amount: number; occurredAt: string; status: string; statusLabel?: string }>;
  sales: Array<{ folio: string; soldAt: string; cashierId: string; total: number }>;
  /** Guardian links of the patient (tutor and minors), from usp_vinculos_tutor_admin; block 6 */
  guardianLinks?: GuardianLink[];
}
/** GET /api/staff/tickets/patients/:id (reception and administrator, D-113; D-147): what the patient already paid for services and medications, summed (fn_ticket_paciente). No payments, sale details or clinical content */
export interface PatientTicket {
  patientId: number;
  patientName: string;
  issuedAt: string;
  lines: Array<{ kind: 'service' | 'medication'; reference: string; itemName: string; quantity: number; unitPrice: number; lineTotal: number; createdAt: string }>;
  total: number;
}
/** GET /api/staff/admin/logs/catalog?from=&to=&serviceId=&page=&pageSize= (ADM-28: service catalog changes, insert-only) */
export interface CatalogChangeLogItem {
  logId: number;
  loggedAt: string;
  entity: 'service';
  entityId: number;
  entityName: string | null;
  operation: 'insert' | 'update';
  field: string;
  previousValue: string | null;
  newValue: string | null;
  actor: string | null;
  reason: string | null;
  /** Spanish texts set by the server (A12); the codes above stay intact */
  fieldLabel?: string;
  operationLabel?: string;
  previousLabel?: string | null;
  newLabel?: string | null;
}

// ---- Block 6 (043_administracion_bitacoras_busqueda.sql): account-event log, person search, guardian links and walk-in record of the administrator (UI-A06, UI-A09) ----
/** GET /api/staff/admin/logs/account-events (administrator only; never the text typed at a failed sign-in). eventType is open text: blocks 3-5 add types */
export interface AccountEventLogItem {
  logId: number; loggedAt: string; eventType: string; eventLabel: string;
  subjectAccount: string | null; subjectRole: string | null; subjectRoleLabel: string | null; subjectName: string | null;
  previousValue: string | null; newValue: string | null;
  actorType: string; actorTypeLabel: string; actor: string | null; ip: string | null; reason: string | null;
}
export interface AdminPatientHit { patientId: number; fullName: string; birthDate: string; age: number; curp: string | null; email: string | null; phone: string | null; hasAccount: boolean; active: boolean; isMinor: boolean }
export interface AdminWalkInHit { customerId: number; fullName: string; birthDate: string; age: number; phone: string | null; email: string | null; guardianName: string | null; registeredAt: string }
/** GET /api/staff/admin/records/search?q= (name, CURP, e-mail or telephone; never the internal number) */
export interface AdminPersonSearch { patients: AdminPatientHit[]; walkIns: AdminWalkInHit[] }
export interface GuardianLink {
  linkId: number; direction: 'guardian' | 'minor'; directionLabel: string; minorPatientId: number; minorName: string;
  guardianName: string; guardianPatientId: number | null; relationship: string; active: boolean; linkedAt: string;
  endedAt: string | null; endReason: 'unlinked' | 'adult_account_linked' | null; endReasonLabel: string | null;
}
/** GET /api/staff/admin/records/walk-ins/:id (D-129: never linked to a patient record) */
export interface WalkInRecord {
  header: { customerId: number; fullName: string; gender: string | null; genderLabel: string | null; birthDate: string; age: number; phone: string | null; email: string | null;
            guardianName: string | null; guardianRelationship: string | null; guardianPhone: string | null; guardianEmail: string | null; registeredBy: string | null; registeredAt: string };
  services: Array<{ reservationFolio: string; serviceRequestId: number; serviceName: string; laboratory: string; unitPrice: number; quantity: number; scheduledAt: string;
                    fulfillment: string; fulfillmentLabel: string; paid: boolean; resultSummary: string | null }>;
  sales: Array<{ folio: string; soldAt: string; cashierId: string; total: number }>;
}

// Free follow-up and free replacement appointments (SPEC-006; D-80, D-101, D-102; 029_reposicion_gratuita.sql) xd
/** state: available (can be booked now), used (already booked), forfeited (booked and canceled by the patient: no second one, no refund), refund_chosen (the patient chose the refund of the incomplete consultation) or expired (past the 48 hours) */
export type FreeBenefitState = 'available' | 'used' | 'forfeited' | 'refund_chosen' | 'expired';

/** GET /api/patients/:id/free-appointments and GET /api/staff/patients/:id/free-appointments: one row per original appointment that gave the right to a free appointment, newest first */
export interface FreeBenefitItem {
  /** Folio of the original appointment (incomplete consultation, status 8, or No-show, status 7) */
  folio: string;
  reason: 'incomplete_consultation' | 'no_show';
  patientId: number;
  specialtyId: number;
  specialty: string;
  /** Doctor of the original appointment: preselected in the screen, changeable to another doctor of the same specialty */
  originalDoctorId: number;
  originalDoctor: string;
  originalStartAt: string;
  /** Case opening (incomplete consultation) or start + 15 minutes (No-show, D-102) */
  openedAt: string;
  /** Last instant to book it: openedAt + 48 hours */
  deadline: string;
  state: FreeBenefitState;
  /** Folio of the free appointment when it was booked */
  freeFolio: string | null;
  /** True when the caller may book it now: state available and the caller is the patient, the guardian of a minor, or reception; the guardian of an adult only reads it */
  canBook: boolean;
  /** 041 (item 8): the reason of the incomplete care (the fixed text when the system declared it, D-79); null for a No-show */
  caseReason: string | null;
  /** Who opened the case: the system (24-hour window, or a No-show), reception or the doctor */
  declaredBy: 'system' | 'receptionist' | 'doctor';
  /** When the patient chose the refund or the follow-up; null while undecided */
  choiceAt: string | null;
}

/** POST /api/appointments/:folio/free-appointment (the folio is the original's) and POST /api/staff/appointments/:folio/free-appointment: person and specialty come from the original; patientId is only a selector among the session's patients */
export interface BookFreeAppointmentRequest {
  patientId?: number;
  doctorId: number;
  startAt: string;
}

/** 201 response: no charge and no línea de captura; created in status 2 */
export interface FreeAppointmentResponse {
  folio: string;
  status: 'Pagada pendiente por atender';
  price: 0;
  originalFolio: string;
  reason: 'incomplete_consultation' | 'no_show';
  startAt: string;
}

// Doctor schedules by blocks (SPEC-011, 027, no absences, D-132). Times are local "HH:MM", dates local "YYYY-MM-DD" xd
export interface ScheduleBlockItem {
  blockId: number;
  doctorId: number;
  weekday: number;
  weekdayName: string;
  shift: 'morning' | 'afternoon';
  startTime: string;
  endTime: string;
  roomId: number;
  roomCode: string;
  validFrom: string;
  validTo: string | null;
  isCurrent: boolean;
  isFuture: boolean;
}
/** One block of the weekly schedule; two blocks of the same day and shift are separated by a break of at least 30 minutes (P-03, PROVISIONAL) */
export interface ScheduleBlockInput {
  weekday: number;
  startTime: string;
  endTime: string;
  roomId: number;
}
/** PUT /api/staff/reception/doctors/:doctorId/schedule: the complete list of blocks in force from effectiveFrom */
export interface ChangeScheduleRequest {
  effectiveFrom: string;
  blocks: ScheduleBlockInput[];
  reason?: string;
}
export interface ChangeScheduleResponse {
  doctorId: number;
  effectiveFrom: string;
  openedBlocks: number;
  closedBlocks: number;
  blocks: ScheduleBlockItem[];
}
export interface RoomOption {
  roomId: number;
  code: string;
  name: string;
  floor: number | null;
}

/** GET /api/staff/doctor/prescriptions?from=&to=&q=&page=&pageSize= (the signed-in doctor's whole history of issued prescriptions, newest first, D-122, D-142; no 30-day limit) */
export interface DoctorPrescriptionListItem {
  prescriptionFolio: string;
  issuedAt: string;
  appointmentFolio: string;
  patientId: number;
  patient: string;
  patientAgeYears: number;
  doctor: string;
  doctorLicense: string;
  diagnosis: string;
  treatment: string;
  treatmentDuration: string;
  observations: string | null;
  medications: Array<{ lineNumber: number; text: string; instructions: string }>;
}

// ---- Doctor's own profile and patient record, the patient's account, the public payment page and the former-minor activation (041_medico_paciente_publico.sql; block 4) xd

/** GET /api/staff/doctor/profile (D-121): the signed-in doctor's data and current and future schedule, read-only; e-mail and phone change through PATCH /api/staff/me/contact.
 * Field names and nesting are the ones of the front contract adopted from Diego's branch (d0eeeb7); the optional fields are additions of block 4 (see the PR body). */
export interface DoctorProfile {
  identifier: string;
  fullName: string;
  specialty: string;
  license: string;
  curp: string;
  employeeNumber: string;
  hiredOn: string;
  seesMinors: boolean;
  email: string | null;
  phone: string | null;
  schedule: Array<{
    weekday: number; weekdayName: string; shift: string; startTime: string; endTime: string; roomCode: string; validFrom: string; validTo: string | null; isCurrent: boolean;
    /** Block 4 addition: ids the schedule view of reception already uses */
    blockId?: number; roomId?: number; isFuture?: boolean;
  }>;
  /** Block 4 addition */
  specialtyId?: number;
}

/** GET /api/staff/doctor/patient-file/:folio?date=YYYY-MM-DD (UI-D03; D-24, D-61, D-122, D-142): the read-only record of the patient of one of the doctor's appointments, open from 24 hours
 * before that paid appointment until its consultation ends or its clinical window closes. A previous consultation carries its prescription folio only when the requesting doctor issued it;
 * other doctors' prescriptions are never sent. Field names and nesting are the ones of the front contract adopted from Diego's branch (d0eeeb7); the optional fields are additions of block 4. */
export interface DoctorPatientFile {
  header: {
    patientId: number; fullName: string; birthDate: string; age: number; gender: string | null; bloodType: string | null;
    /** Block 4 addition: 'unknown' | 'none_known' | 'recorded' */
    allergyState?: 'unknown' | 'none_known' | 'recorded';
    /** Block 4 addition: end of the access window of this appointment */
    accessUntil?: string;
  };
  health: Array<{ kind: 'allergy' | 'condition' | 'measurement'; description: string; source: string; recordedAt: string; active: boolean }>;
  consultations: Array<{
    appointmentFolio: string; startAt: string; specialty: string; doctor: string; prescriptionFolio: string | null;
    /** Block 4 additions: the diagnosis only of the doctor's own prescription (D-142), the status text and its code (6 attended, 8 incomplete care: metadata only, D-42) */
    diagnosis?: string | null; status?: string; statusCode?: number;
  }>;
  results: Array<{
    requestId: number; reservationFolio: string; service: string; laboratory: string; startAt: string; generatedAt: string; version: number;
    summary: string | null; isSimulated: boolean;
  }>;
}

/** GET /api/staff/doctor/consultations/:folio/incomplete-case: who declared the incomplete care, when and why (D-57, D-81, D-140); works without a prescription */
export interface IncompleteCaseDetail {
  folio: string;
  declaredBy: 'system' | 'receptionist' | 'doctor';
  declaredByName: string | null;
  declaredAt: string;
  reason: string;
  careProvided: 'none' | 'partial' | null;
  caseState: 'awaiting_choice' | 'closed';
}

/** POST /api/appointments/:folio/incomplete-refund (no body): the patient chooses the 100 % refund of an incomplete consultation (D-79); a repeat answers the same with replayed true */
export interface IncompleteRefundResult {
  folio: string;
  caseState: 'closed';
  choice: 'refund';
  choiceAt: string;
  refundAmount: number;
  refundState: string;
  replayed: boolean;
}

/** GET /api/me: the signed-in patient's own account data (item 11); never cached */
export interface OwnPatientAccount {
  patientId: number;
  fullName: string;
  birthDate: string;
  curp: string;
  loginEmail: string;
  contactEmail: string | null;
  phone: string | null;
}

/** POST /api/public/appointment-payment/lookup body: both the folio and the 20-digit payment reference are needed (D-139). Any failed pair is the same 404 PUBLIC_PAYMENT_NOT_FOUND */
export interface PublicPaymentLookupRequest {
  folio: string;
  reference: string;
}
/** Only the amount, the deadline and the state: never a name, doctor, specialty or time (D-139) */
export interface PublicPaymentStatus {
  amount: number;
  currency: 'MXN';
  paymentDeadline: string;
  status: 'pending' | 'paid' | 'expired' | 'canceled';
}
/** POST /api/public/appointment-payment/pay body, with the Idempotency-Key header; simulate 'declined' writes nothing (D-138) */
export interface PublicPaymentPayRequest extends PublicPaymentLookupRequest {
  simulate?: 'declined';
}
export interface PublicPaymentResult {
  outcome: PaymentOutcome;
  status: PublicPaymentStatus['status'];
  amount: number;
  currency: 'MXN';
  paidAt: string | null;
}

/** POST /api/auth/former-minor/lookup (public, "Active su cuenta", D-68): outcome by CURP; fullName and birthDate only when eligible */
export interface FormerMinorLookupRequest {
  curp: string;
}
export interface FormerMinorLookup {
  outcome: 'no_record' | 'account_exists' | 'under_18' | 'never_linked' | 'eligible';
  fullName?: string;
  birthDate?: string;
}
/** POST /api/auth/former-minor/activate (public): the person chooses their own password, so no change is forced (D-150 does not apply) */
export interface ActivateFormerMinorRequest {
  curp: string;
  email: string;
  password: string;
  confirmPassword?: string;
  phone?: string | null;
  gender?: PatientGender | null;
}

/** POST /api/staff/reception/patients/:patientId/portal-access body: reception enables the portal of an existing adult record without an account (D-137), after verifying an official identification at the desk (not recorded here, open question 16) */
export interface EnablePortalAccessRequest {
  loginEmail: string;
}
/** 200 with Cache-Control: no-store; the temporary password is shown once and the account must change it at its first sign-in (D-150, D-136) */
export interface PortalAccessEnabled {
  patientId: number;
  fullName: string;
  loginEmail: string;
  temporaryPassword: string;
}

// ---- Reception block 5 (042_recepcion_pacientes_registro_bajas.sql): patient search and record, status changes, booking and minors on behalf of a patient, details, replacements.
// Every route is under /api/staff, role receptionist, hospital network only; none returns clinical content (RN-14). The actor is the session, never a value of the request xd

/** GET /api/staff/reception/patients/search?q= (3 to 100 characters: a CURP, a CIT or SRV folio, an e-mail, a telephone or a name; at most 50 rows). Never by the internal id (D-35 and the reception rule) xd */
export interface ReceptionPatientSearchItem {
  patientId: number;
  fullName: string;
  birthDate: string;
  isMinor: boolean;
  curp: string;
  phone: string | null;
  contactEmail: string | null;
  hasAccount: boolean;
  isActive: boolean;
  guardianId: number | null;
  guardianName: string | null;
}
/** The active guardian of a minor, in the patient record */
export interface ReceptionGuardian {
  guardianId: number;
  name: string;
  phone: string | null;
  email: string | null;
  relationship: string;
  hasAccount: boolean;
}
/** A minor with an active link, in the record of the guardian */
export interface ReceptionLinkedMinor {
  patientId: number;
  fullName: string;
  birthDate: string;
}
export interface ReceptionPatientAppointment {
  folio: string;
  specialty: string;
  doctor: string;
  startAt: string;
  statusCode: string;
  status: string;
  paid: boolean;
  isFree: boolean;
}
export interface ReceptionPatientService {
  requestId: number;
  folio: string;
  service: string;
  laboratory: string;
  startAt: string | null;
  statusCode: string;
  status: string;
  paid: boolean;
}
/** GET /api/staff/reception/patients/:patientId: header, links, appointments (newest first) and services; free benefits stay in GET /api/staff/patients/:id/free-appointments */
export interface ReceptionPatientRecord {
  patient: ReceptionPatientSearchItem & { gender: PatientGender | null; createdAt: string };
  guardian: ReceptionGuardian | null;
  minors: ReceptionLinkedMinor[];
  appointments: ReceptionPatientAppointment[];
  services: ReceptionPatientService[];
}
/** POST /api/staff/reception/patients/:patientId/status (D-125): reason 1 to 300 characters */
export interface PatientStateRequest {
  active: boolean;
  reason: string;
}
export interface PatientStateResponse {
  patientId: number;
  isActive: boolean;
  changedAt: string;
  /** Sessions closed by the change (0 for a record with no account) */
  revokedSessions: number;
}
/** POST /api/staff/reception/technicians/:technicianId/status (D-126): a technician has no account (D-33), so this route is apart from the staff one */
export interface TechnicianStateResponse {
  technicianId: number;
  isActive: boolean;
  changedAt: string;
}
/** POST /api/staff/reception/patients/:patientId/appointments body: the same fields as POST /api/appointments; the answer is a BookAppointmentResponse (status 1, online payment, D-04) */
export interface ReceptionBookAppointmentRequest {
  doctorId: number;
  specialtyId: number;
  startAt: string;
}
/** POST /api/staff/reception/minors body (D-124, D-67): the guardian is an existing adult patient with an active account */
export type ReceptionMinorRequest = LinkMinorRequest & { guardianPatientId: number };
export interface ReceptionMinorCreated {
  patientId: number;
  fullName: string;
  guardianId: number;
  guardianName: string;
}
/** One change in the appointment's status history (D-120): state, instant and actor; never the reason (open question 6 of block 5) */
export interface AppointmentStatusChange {
  fromStatus: string;
  toStatus: string;
  changedAt: string;
  actor: string;
}
export interface ReceptionCancellationRequestSummary {
  requestedAt: string;
  reason: string;
  decision: string;
  decidedAt: string | null;
}
/** GET /api/staff/reception/appointments/:folio (D-130, D-120, UI-R09): administrative detail with the status history; no diagnosis, findings, prescription or result */
export interface ReceptionAppointmentDetail {
  folio: string;
  patientId: number;
  patient: string;
  isMinor: boolean;
  guardianName: string | null;
  specialty: string;
  doctor: string;
  room: string | null;
  startAt: string;
  endAt: string;
  statusCode: string;
  status: string;
  isFree: boolean;
  paid: boolean;
  paidAt: string | null;
  paymentDeadline: string | null;
  refundState: string | null;
  arrivedAt: string | null;
  arrivalRegisteredBy: string | null;
  identityDocumentType: 'ine' | 'passport' | 'other' | null;
  arrivalGuardianName: string | null;
  /** The appointment this free one replaces */
  replacesFolio: string | null;
  /** The free appointment created from this one */
  replacementFolio: string | null;
  statusHistory: AppointmentStatusChange[];
  cancellationRequests: ReceptionCancellationRequestSummary[];
}
/** GET /api/staff/reception/service-requests/:requestId: administrative detail of a service; never its result (RN-14) */
export interface ReceptionServiceDetail {
  requestId: number;
  folio: string;
  customer: string;
  customerKind: 'patient' | 'walk_in';
  isMinor: boolean;
  guardianName: string | null;
  service: string;
  laboratory: string;
  startAt: string | null;
  endAt: string | null;
  statusCode: string;
  status: string;
  paid: boolean;
  paymentChannel: 'online' | 'cashier' | null;
  paidAt: string | null;
  bookingChannel: 'online' | 'reception';
  purchasedAt: string;
  arrivedAt: string | null;
  arrivalRegisteredBy: string | null;
  identityDocumentType: 'ine' | 'passport' | 'other' | null;
  technician: string | null;
}
/** GET /api/staff/reception/free-replacements (UI-R08 1): the open free replacements after a No-show, for every patient; the booking is POST /api/staff/appointments/:folio/free-appointment */
export type ReceptionFreeReplacementItem = FreeBenefitItem & {
  patient: string;
  isMinor: boolean;
  guardianName: string | null;
};
