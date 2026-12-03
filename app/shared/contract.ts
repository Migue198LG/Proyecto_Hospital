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
  | 'INTERNAL_ERROR';

export interface ApiError {
  code: ErrorCode;
  message: string;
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
}

/** GET /api/demo/patients (demo only: there is no login yet) */
export interface DemoPatient {
  id: number;
  name: string;
  birthDate: string;
}

/** POST /api/appointments body */
export interface BookAppointmentRequest {
  patientId: number;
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

/** GET /api/staff/admin-review (hospital network only; backed by the view vw_revision_administrador) */
export interface AdminReviewItem {
  kind: string;
  referenceId: number;
  date: string;
  description: string;
  occurrences: number;
  status: string;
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
