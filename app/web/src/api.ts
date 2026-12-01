// Owner: team api. Other teams change this file only through a reviewed PR. xd
import type {
  ApiError,
  BookAppointmentRequest,
  BookAppointmentResponse,
  DemoPatient,
  Doctor,
  Health,
  PatientAppointment,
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

// Calls the API; any failure arrives as ApiClientError with the server's code and Spanish message xd
async function request<T>(path: string, init?: RequestInit): Promise<T> {
  let res: Response;
  try {
    res = await fetch(path, init);
  } catch {
    throw new ApiClientError({ code: 'INTERNAL_ERROR', message: 'No se pudo conectar con el servidor.' });
  }
  const data: unknown = await res.json().catch(() => undefined);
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
  let res: Response;
  try {
    res = await fetch('/api/health');
  } catch {
    throw new ApiClientError({ code: 'INTERNAL_ERROR', message: 'No se pudo conectar con el servidor.' });
  }
  const data: unknown = await res.json().catch(() => undefined);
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
  bookAppointment: (body: BookAppointmentRequest) =>
    request<BookAppointmentResponse>('/api/appointments', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    }),
};
