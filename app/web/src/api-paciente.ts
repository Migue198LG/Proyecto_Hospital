// Owner: team api. Other teams change this file only through a reviewed PR. xd
// Patient portal calls and the catalog reads that patients and reception share; fetch stays in api.ts. xd
import type {
  AddAllergyRequest,
  AppointmentPaymentDetail,
  BookAppointmentRequest,
  BookAppointmentResponse,
  BookFreeAppointmentRequest,
  CancelAppointmentResponse,
  CancellationPreview,
  ChangeLoginEmailRequest,
  Doctor,
  FreeAppointmentResponse,
  FreeBenefitItem,
  HealthProfile,
  IncompleteRefundResult,
  LinkMinorRequest,
  LinkMinorResponse,
  MinorItem,
  OnlineServiceItem,
  PatientAppointment,
  PatientServiceItem,
  PatientServiceResult,
  PayAppointmentRequest,
  PayAppointmentResponse,
  PurchaseServicesRequest,
  PurchaseServicesResponse,
  RefundItem,
  ReportMeasurementRequest,
  ServiceSlot,
  Slot,
  Specialty,
  UpdateContactRequest,
  WithdrawAllergyRequest,
} from '../../shared/contract.js';
import { del, enc, patch, post, postKey, request } from './api.js';

const healthBase = (patientId?: number): string => (patientId === undefined ? '/api/me/health' : `/api/patients/${enc(patientId)}/health`);

export const patientApi = {
  // Health: patientId selects the own record or a linked minor (SPEC-009/CA-08) xd
  health: (patientId?: number) => request<HealthProfile>(healthBase(patientId)),
  reportMeasurement: (body: ReportMeasurementRequest, patientId?: number) => post<HealthProfile>(`${healthBase(patientId)}/measurements`, body),
  addAllergy: (body: AddAllergyRequest, patientId?: number) => post<HealthProfile>(`${healthBase(patientId)}/allergies`, body),
  withdrawAllergy: (allergyId: number, body: WithdrawAllergyRequest, patientId?: number) =>
    post<HealthProfile>(`${healthBase(patientId)}/allergies/${enc(allergyId)}/withdraw`, body),
  updateProfile: (body: UpdateContactRequest) => patch<unknown>('/api/me/profile', body),
  changeEmail: (body: ChangeLoginEmailRequest) => patch<undefined>('/api/me/email', body),
  minors: () => request<MinorItem[]>('/api/me/minors'),
  linkMinor: (body: LinkMinorRequest) => post<LinkMinorResponse>('/api/me/minors', body),
  unlinkMinor: (patientId: number) => del<unknown>(`/api/me/minors/${enc(patientId)}`),
  patientAppointments: (patientId: number) => request<PatientAppointment[]>(`/api/patients/${enc(patientId)}/appointments`),
  patientRefunds: (patientId: number) => request<RefundItem[]>(`/api/patients/${enc(patientId)}/refunds`),
  patientFreeBenefits: (patientId: number) => request<FreeBenefitItem[]>(`/api/patients/${enc(patientId)}/free-appointments`),
  bookAppointment: (body: BookAppointmentRequest) => post<BookAppointmentResponse>('/api/appointments', body),
  bookFreeOwn: (folio: string, body: BookFreeAppointmentRequest) => post<FreeAppointmentResponse>(`/api/appointments/${enc(folio)}/free-appointment`, body),
  paymentDetail: (folio: string, patientId: number) => request<AppointmentPaymentDetail>(`/api/appointments/${enc(folio)}?patientId=${enc(patientId)}`),
  payAppointment: (folio: string, body: PayAppointmentRequest, key: string) => postKey<PayAppointmentResponse>(`/api/appointments/${enc(folio)}/payment`, body, key),
  cancellationPreview: (folio: string, patientId: number) => request<CancellationPreview>(`/api/appointments/${enc(folio)}/cancellation?patientId=${enc(patientId)}`),
  // D-79: the patient chooses the 100% refund of an incomplete consultation; no body, the session says who xd
  chooseIncompleteRefund: (folio: string) => request<IncompleteRefundResult>(`/api/appointments/${enc(folio)}/incomplete-refund`, { method: 'POST' }, false),
  cancelAppointment: (folio: string, patientId: number) => post<CancelAppointmentResponse>(`/api/appointments/${enc(folio)}/cancel`, { patientId }),
  patientServices: (patientId: number) => request<PatientServiceItem[]>(`/api/services?patientId=${enc(patientId)}`),
  purchaseServices: (body: PurchaseServicesRequest, key: string) => postKey<PurchaseServicesResponse>('/api/services/purchases', body, key),
  serviceResult: (requestId: number, patientId: number) => request<PatientServiceResult>(`/api/services/${enc(requestId)}/result?patientId=${enc(patientId)}`),
  // Catalog reads shared with reception: specialties, doctors and their free starts, services and their slots xd
  specialties: () => request<Specialty[]>('/api/specialties'),
  doctors: (specialtyId: number, patientId?: number) =>
    request<Doctor[]>(`/api/doctors?specialtyId=${enc(specialtyId)}${patientId === undefined ? '' : `&patientId=${enc(patientId)}`}`),
  doctorSlots: (doctorId: number, date: string) => request<Slot[]>(`/api/doctors/${enc(doctorId)}/slots?date=${enc(date)}`),
  serviceCatalog: () => request<OnlineServiceItem[]>('/api/services/catalog'),
  serviceSlots: (date: string) => request<ServiceSlot[]>(`/api/services/slots?date=${enc(date)}`),
};
