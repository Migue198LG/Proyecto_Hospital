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

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  let res: Response;
  try {
    res = await fetch(path, init);
  } catch {
    throw new ApiClientError({ code: 'INTERNAL_ERROR', message: 'No se pudo conectar con el servidor.' });
  }
  const data = await res.json().catch(() => undefined);
  if (!res.ok) {
    throw new ApiClientError(data?.code ? data : { code: 'INTERNAL_ERROR', message: 'Ocurrió un error inesperado.' });
  }
  return data as T;
}

export const api = {
  health: () => request<Health>('/api/health'),
  specialties: (patientId?: number) =>
    request<Specialty[]>(`/api/specialties${patientId ? `?patientId=${patientId}` : ''}`),
  doctors: (specialtyId: number) => request<Doctor[]>(`/api/doctors?specialtyId=${specialtyId}`),
  slots: (doctorId: number, date: string) => request<Slot[]>(`/api/doctors/${doctorId}/slots?date=${date}`),
  demoPatients: () => request<DemoPatient[]>('/api/demo/patients'),
  patientAppointments: (patientId: number) => request<PatientAppointment[]>(`/api/patients/${patientId}/appointments`),
  bookAppointment: (body: BookAppointmentRequest) =>
    request<BookAppointmentResponse>('/api/appointments', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    }),
};
