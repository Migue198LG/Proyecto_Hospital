// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The doctor's API calls (SPEC-002, SPEC-009, SPEC-014): same paths, methods and bodies as the server routes; fetch stays in api.ts. xd
import type {
  ChangePasswordRequest,
  CloseConsultationRequest,
  CloseConsultationResponse,
  ConsultationDetail,
  CreateCancellationRequest,
  CreateCancellationResponse,
  DeclareIncompleteRequest,
  DeclareIncompleteResponse,
  DoctorCancellationRequestItem,
  DoctorConsultationItem,
  DoctorPatientFile,
  DoctorPatientLogItem,
  DoctorPrescriptionListItem,
  DoctorProfile,
  LogPage,
  PatientServiceResult,
  PrescriptionView,
  SaveConsultationRequest,
  SaveConsultationResponse,
  UpdateStaffContactRequest,
} from '../../shared/contract.js';
import { api, request } from './api.js';

const enc = (value: string): string => encodeURIComponent(value);

// A write never times out: it may already be committed when the network fails (the rule of api.ts). xd
function write<T>(path: string, method: 'POST' | 'PUT' | 'PATCH', body: unknown): Promise<T> {
  return request<T>(path, { method, headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }, false);
}

const consultationPath = (folio: string): string => `/api/staff/doctor/consultations/${enc(folio)}`;
const prescriptionPath = (folio: string): string => `/api/staff/doctor/prescriptions/${enc(folio)}`;
const query = (values: Record<string, string | number>): string => new URLSearchParams(Object.entries(values).map(([k, v]) => [k, String(v)])).toString();

/** The rows of one page of the doctor's lists. xd */
export const PAGE_SIZE = 25;

/** The patient of the log: by patient number or by name (exactly one, D-117). xd */
export type PatientLogFilter = { patientId: number } | { name: string };

export const doctorApi = {
  /** The doctor's appointments of one hospital day (YYYY-MM-DD); today's list also carries yesterday's «Por cerrar» rows. xd */
  consultations: (date: string) => request<DoctorConsultationItem[]>(`/api/staff/doctor/consultations?date=${enc(date)}`),
  /** Every cancellation request of this doctor, newest first (D-122). xd */
  cancellationRequests: () => request<DoctorCancellationRequestItem[]>('/api/staff/doctor/cancellation-requests'),
  /** 201 with the new pending request; the reason is 1 to 300 characters (MED-18). xd */
  requestCancellation: (body: CreateCancellationRequest) =>
    write<CreateCancellationResponse>('/api/staff/doctor/cancellation-requests', 'POST', body),
  /** The consultation of an appointment; rejects with CONSULTATION_NOT_IN_PROGRESS when it was not started. xd */
  consultation: (folio: string) => request<ConsultationDetail>(consultationPath(folio)),
  startConsultation: (folio: string) => write<ConsultationDetail>(`${consultationPath(folio)}/start`, 'POST', {}),
  /** Autosave (D-30): a stale revision is 409 CONSULTATION_STALE_REVISION and nothing is written. xd */
  saveConsultation: (folio: string, body: SaveConsultationRequest) =>
    write<SaveConsultationResponse>(consultationPath(folio), 'PUT', body),
  /** Explicit, atomic closure that issues the final prescription (D-30; RN-45). xd */
  closeConsultation: (folio: string, body: CloseConsultationRequest) =>
    write<CloseConsultationResponse>(`${consultationPath(folio)}/close`, 'POST', body),
  declareIncomplete: (folio: string, body: DeclareIncompleteRequest) =>
    write<DeclareIncompleteResponse>(`${consultationPath(folio)}/incomplete`, 'POST', body),
  /** A prescription this doctor issued (D-142); the folio may be the prescription's or the appointment's. xd */
  prescription: (folio: string) => request<PrescriptionView>(prescriptionPath(folio)),
  /** One page of every prescription this doctor issued, newest first; q searches folios or the patient, accents ignored (D-122; D-142). xd */
  prescriptionList: (q: string, page: number) =>
    request<LogPage<DoctorPrescriptionListItem>>(`/api/staff/doctor/prescriptions?${query({ ...(q ? { q } : {}), page, pageSize: PAGE_SIZE })}`),
  /** One page of the status changes of a patient's appointments; the diagnosis comes only on this doctor's own appointments (D-114; D-117). xd */
  patientLog: (filter: PatientLogFilter, page: number) =>
    request<LogPage<DoctorPatientLogItem>>(`/api/staff/doctor/patient-log?${query({ ...filter, page, pageSize: PAGE_SIZE })}`),
  /** The patient's read-only record for one of this doctor's appointments, during the window of UI-D03 (D-24; D-142); without a day the last three consultations and results, with a day (YYYY-MM-DD) all of that day's (D-122). xd */
  patientFile: (folio: string, day?: string) => request<DoctorPatientFile>(`/api/staff/doctor/patient-file/${enc(folio)}${day ? `?date=${enc(day)}` : ''}`),
  /** The text of one performed service of the patient, inside the same window (UI-D03 «Ver resultado»). xd */
  serviceResult: (patientId: number, requestId: number) => request<PatientServiceResult>(`/api/staff/doctor/patients/${patientId}/service-results/${requestId}`),
  /** The doctor's own data and schedule, read-only (D-121). xd */
  profile: () => request<DoctorProfile>('/api/staff/doctor/profile'),
  /** Address of the prescription PDF (D-52) for a plain link: the server answers it as an attachment. xd */
  prescriptionPdfHref: (folio: string): string => `${prescriptionPath(folio)}/pdf`,
  /** Only the contact e-mail and phone (D-121; MED-10); 204 without a body. xd */
  updateContact: (body: UpdateStaffContactRequest) => write<undefined>('/api/staff/me/contact', 'PATCH', body),
  /** The own password at /api/staff/me/password (D-150; MED-10); 204 without a body. xd */
  changePassword: (body: ChangePasswordRequest) => api.changePassword(true, body),
};
