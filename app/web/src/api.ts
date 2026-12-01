// Owner: team api. Other teams change this file only through a reviewed PR. xd
import type {
  AdminReviewItem,
  ApiError,
  ArrivalItem,
  BookAppointmentRequest,
  BookAppointmentResponse,
  CancelAppointmentResponse,
  CancellationPreview,
  CreateCancellationRequest,
  CreateCancellationResponse,
  DecideCancellationRequest,
  DecideCancellationResponse,
  DoctorCancellationRequestItem,
  ReceptionCancellationRequestItem,
  DemoPatient,
  Doctor,
  DoctorAgendaItem,
  Health,
  PatientAppointment,
  RecentCancellationItem,
  RefundItem,
  ReceptionFollowUpItem,
  RegisterArrivalRequest,
  RegisterArrivalResponse,
  Slot,
  Specialty,
} from '../../shared/contract.js';

export class ApiClientError extends Error implements ApiError {
  code: ApiError['code'];
  constructor(e: ApiError) {
    super(e.message);
    this.code = e.code;
  }
}

const UNEXPECTED: ApiError = { code: 'INTERNAL_ERROR', message: 'Ocurrió un error inesperado.' };

// True when the server answered with the { code, message } shape of the contract xd
function isApiError(data: unknown): data is ApiError {
  const d = data as Partial<ApiError> | null | undefined;
  return typeof d?.code === 'string' && typeof d.message === 'string';
}

const REQUEST_TIMEOUT_MS = 10_000;
const OFFLINE_MESSAGE = 'No se pudo conectar con el servidor.';
const TIMEOUT_ERROR: ApiError = { code: 'INTERNAL_ERROR', message: 'El servidor tardó demasiado en responder. Intenta de nuevo.' };

// Sends one request and reads its JSON body; reads give up after 10 s, a booking never does xd
async function send(path: string, init: RequestInit | undefined, canTimeOut: boolean, offlineMessage: string) {
  const controller = new AbortController();
  const timer = canTimeOut ? setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS) : undefined;
  try {
    let res: Response;
    try {
      res = await fetch(path, canTimeOut ? { ...init, signal: controller.signal } : init);
    } catch {
      throw new ApiClientError(controller.signal.aborted ? TIMEOUT_ERROR : { code: 'INTERNAL_ERROR', message: offlineMessage });
    }
    const data: unknown = await res.json().catch(() => undefined);
    if (controller.signal.aborted) throw new ApiClientError(TIMEOUT_ERROR); // the timer fired while reading the body xd
    return { res, data };
  } finally {
    clearTimeout(timer);
  }
}

// Calls the API; any failure arrives as ApiClientError with the server's code and Spanish message xd
async function request<T>(path: string, init?: RequestInit, canTimeOut = true, offlineMessage = OFFLINE_MESSAGE): Promise<T> {
  const { res, data } = await send(path, init, canTimeOut, offlineMessage);
  if (!res.ok) throw new ApiClientError(isApiError(data) ? data : UNEXPECTED);
  if (data === undefined) throw new ApiClientError(UNEXPECTED); // a success must carry JSON xd
  return data as T;
}

// Puts a value inside a URL safely (numbers and dates never break the address) xd
const enc = (value: number | string) => encodeURIComponent(String(value));

// True when the body has the Health shape of the contract xd
function isHealth(data: unknown): data is Health {
  const d = data as Partial<Health> | null | undefined;
  return typeof d?.ok === 'boolean' && (d.db === 'up' || d.db === 'down' || d.db === 'mock');
}

// The server answers 503 with a Health body when the database is down; that is a valid answer, not an error. xd
async function healthRequest(): Promise<Health> {
  const { res, data } = await send('/api/health', undefined, true, OFFLINE_MESSAGE);
  if ((res.ok || res.status === 503) && isHealth(data)) return data;
  throw new ApiClientError(isApiError(data) ? data : UNEXPECTED);
}

export const api = {
  health: healthRequest,
  specialties: (patientId?: number) =>
    request<Specialty[]>(`/api/specialties${patientId === undefined ? '' : `?patientId=${enc(patientId)}`}`),
  doctors: (specialtyId: number, patientId?: number) =>
    request<Doctor[]>(`/api/doctors?specialtyId=${enc(specialtyId)}${patientId === undefined ? '' : `&patientId=${enc(patientId)}`}`),
  slots: (doctorId: number, date: string) => request<Slot[]>(`/api/doctors/${enc(doctorId)}/slots?date=${enc(date)}`),
  demoPatients: () => request<DemoPatient[]>('/api/demo/patients'),
  patientAppointments: (patientId: number) => request<PatientAppointment[]>(`/api/patients/${enc(patientId)}/appointments`),
  // Staff routes: the server answers 403 OUTSIDE_HOSPITAL_NETWORK outside the hospital network xd
  doctorAgenda: (doctorId: number, date: string) =>
    request<DoctorAgendaItem[]>(`/api/staff/doctor-agenda?doctorId=${enc(doctorId)}&date=${enc(date)}`),
  receptionFollowUp: () => request<ReceptionFollowUpItem[]>('/api/staff/reception-follow-up'),
  adminReview: () => request<AdminReviewItem[]>('/api/staff/admin-review'),
  arrivals: () => request<ArrivalItem[]>('/api/staff/arrivals'),
  registerArrival: (body: RegisterArrivalRequest) =>
    // No timeout: the arrival may already be recorded, so on a network failure the front must reload the list before offering a retry xd
    request<RegisterArrivalResponse>(
      '/api/staff/arrivals',
      { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) },
      false,
      'No se pudo confirmar la llegada. Revisa la lista de llegadas antes de intentar de nuevo.',
    ),
  cancellationPreview: (folio: string, patientId: number) =>
    request<CancellationPreview>(`/api/appointments/${enc(folio)}/cancellation?patientId=${enc(patientId)}`),
  cancelAppointment: (folio: string, patientId: number) =>
    // No timeout: the cancellation may already be committed, so on a network failure the front must reload before offering a retry xd
    request<CancelAppointmentResponse>(
      `/api/appointments/${enc(folio)}/cancel`,
      { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ patientId }) },
      false,
      'No se pudo confirmar la cancelación. Revisa "Mis citas" antes de intentar de nuevo.',
    ),
  refunds: (patientId: number) => request<RefundItem[]>(`/api/patients/${enc(patientId)}/refunds`),
  staffCancelAppointment: (folio: string) =>
    request<CancelAppointmentResponse>(
      `/api/staff/appointments/${enc(folio)}/cancel`,
      { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}' },
      false,
      'No se pudo confirmar la cancelación. Revisa las cancelaciones recientes antes de intentar de nuevo.',
    ),
  recentCancellations: () => request<RecentCancellationItem[]>('/api/staff/cancellations/recent'),
  bookAppointment: (body: BookAppointmentRequest) =>
    // No timeout: the booking may already be committed, so on a network failure the front must reload "Mis citas" before offering a retry xd
    request<BookAppointmentResponse>(
      '/api/appointments',
      { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) },
      false,
      'No se pudo confirmar la cita. Revisa "Mis citas" antes de intentar de nuevo.',
    ),
  // Doctor cancellation requests (SPEC-014): the doctor asks, reception decides xd
  doctorCancellationRequests: () => request<DoctorCancellationRequestItem[]>('/api/staff/doctor/cancellation-requests'),
  createCancellationRequest: (body: CreateCancellationRequest) =>
    // No timeout: the request may already be recorded, so on a network failure the front must reload the list before offering a retry xd
    request<CreateCancellationResponse>(
      '/api/staff/doctor/cancellation-requests',
      { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) },
      false,
      'No se pudo confirmar la solicitud. Revisa tus solicitudes antes de intentar de nuevo.',
    ),
  receptionCancellationRequests: () => request<ReceptionCancellationRequestItem[]>('/api/staff/reception/cancellation-requests'),
  decideCancellationRequest: (id: number, body: DecideCancellationRequest) =>
    // No timeout: the decision may already be committed, so on a network failure the front must reload the list before offering a retry xd
    request<DecideCancellationResponse>(
      `/api/staff/reception/cancellation-requests/${enc(id)}/decision`,
      { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) },
      false,
      'No se pudo confirmar la decisión. Revisa la lista de solicitudes antes de intentar de nuevo.',
    ),
};
