// Owner: team api. Other teams change this file only through a reviewed PR.
// The only place that calls fetch: every failure arrives as ApiClientError with the server's code and Spanish message.
import type {
  AppointmentPaymentDetail,
  BookAppointmentRequest,
  BookAppointmentResponse,
  CancelAppointmentResponse,
  CancellationPreview,
  ChangeLoginEmailRequest,
  HealthProfile,
  LinkMinorRequest,
  LinkMinorResponse,
  MinorItem,
  PatientAppointment,
  PatientPrescriptionItem,
  PatientServiceItem,
  PatientServiceResult,
  PayAppointmentRequest,
  PayAppointmentResponse,
  PurchaseServicesRequest,
  PurchaseServicesResponse,
  RefundItem,
  UpdateContactRequest,
  WithdrawAllergyRequest,
  AddAllergyRequest,
  ChangePasswordRequest,
  RegisterPatientRequest,
  RegisterPatientResponse,
  ReportMeasurementRequest,
  AccountStateResponse,
  AppointmentStatusLogItem,
  CatalogChangeLogItem,
  ConsultationHistoryLogItem,
  LogPage,
  PatientRecord,
  PatientTicket,
  ReceptionistAccountItem,
  CashierBuyer,
  CashierMedication,
  CashierPrescription,
  CashierReceipt,
  CashierReceiptDetail,
  CashierReceiptServiceLine,
  CashierSaleRequest,
  CashierSaleResponse,
  CashierServiceLine,
  CashierServicePurchase,
  CashierServiceSaleRequest,
  CashierServiceSaleResponse,
  BookFreeAppointmentRequest,
  ChangeScheduleRequest,
  ChangeScheduleResponse,
  Doctor,
  FreeAppointmentResponse,
  FreeBenefitItem,
  OnlineServiceItem,
  RoomOption,
  ScheduleBlockItem,
  ServicePurchaseRequest,
  ServicePurchaseResponse,
  ServicePurchaseStatus,
  ServiceSlot,
  Slot,
  ApiError,
  ArrivalItem,
  ArrivalRegistryItem,
  DecideCancellationRequest,
  DecideCancellationResponse,
  DeclareIncompleteRequest,
  DeclareIncompleteResponse,
  LoginRequest,
  ReceptionCancellationRequestItem,
  ReceptionFollowUpItem,
  ReceptionInProgressItem,
  RegisterArrivalRequest,
  RegisterArrivalResponse,
  RegisterDoctorRequest,
  RegisterPatientByReceptionRequest,
  RegisterPatientByReceptionResponse,
  RegisterStaffMemberRequest,
  RegisterStaffResponse,
  RegisterTechnicianRequest,
  RegisterTechnicianResponse,
  ServiceCheckInRequest,
  ServiceCheckInResponse,
  ServiceTechnicianItem,
  SessionInfo,
  Specialty,
  StaffAccountStateRequest,
  StaffKind,
  StaffListItem,
  StaffServiceTodayItem,
} from '../../shared/contract.js';

export class ApiClientError extends Error implements ApiError {
  code: ApiError['code'];
  folios: string[];
  constructor(e: ApiError) {
    super(e.message);
    this.code = e.code;
    this.folios = e.folios ?? [];
  }
}

const UNEXPECTED: ApiError = { code: 'INTERNAL_ERROR', message: 'Ocurrió un error inesperado.' };
const OFFLINE: ApiError = { code: 'INTERNAL_ERROR', message: 'No se pudo conectar con el servidor.' };
const TIMEOUT: ApiError = { code: 'INTERNAL_ERROR', message: 'El servidor tardó demasiado en responder. Intente de nuevo.' };
const TIMEOUT_MS = 10_000;
export const LOGIN_PAGE = '/final/iniciar-sesion.html';

function isApiError(data: unknown): data is ApiError {
  if (typeof data !== 'object' || data === null) return false;
  return typeof Reflect.get(data, 'code') === 'string' && typeof Reflect.get(data, 'message') === 'string';
}

// Reads time out after 10 s; a write never does, because it may already be committed when the network fails.
export async function request<T>(path: string, init: RequestInit = {}, canTimeOut = true): Promise<T> {
  const controller = new AbortController();
  const timer = canTimeOut ? setTimeout(() => controller.abort(), TIMEOUT_MS) : undefined;
  let res: Response;
  try {
    res = await fetch(path, { ...init, signal: controller.signal });
  } catch {
    throw new ApiClientError(controller.signal.aborted ? TIMEOUT : OFFLINE);
  } finally {
    clearTimeout(timer);
  }
  if (res.status === 204) return undefined as T; // sign-out and password changes answer with no body
  const data: unknown = await res.json().catch(() => undefined);
  if (!res.ok) {
    if (res.status === 401 && isApiError(data) && data.code === 'SESSION_INVALID') location.assign(LOGIN_PAGE);
    throw new ApiClientError(isApiError(data) ? data : UNEXPECTED);
  }
  if (data === undefined) throw new ApiClientError(UNEXPECTED);
  return data as T;
}

const post = <T>(path: string, body: unknown): Promise<T> =>
  request<T>(path, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }, false);
// Payments and purchases carry an Idempotency-Key header (UUID): a retry with the same key returns the stored result
const postKey = <T>(path: string, body: unknown, key: string): Promise<T> =>
  request<T>(path, { method: 'POST', headers: { 'Content-Type': 'application/json', 'Idempotency-Key': key }, body: JSON.stringify(body) }, false);
const del = <T>(path: string): Promise<T> => request<T>(path, { method: 'DELETE' }, false);
const patch = <T>(path: string, body: unknown): Promise<T> =>
  request<T>(path, { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }, false);
const enc = (value: number | string): string => encodeURIComponent(String(value));
const healthBase = (patientId?: number): string => (patientId === undefined ? '/api/me/health' : `/api/patients/${enc(patientId)}/health`);

/** Filters of a log read: local dates YYYY-MM-DD, both ends included; folio for the appointment logs, serviceId for the catalog log. */
export interface LogFilter {
  from?: string;
  to?: string;
  folio?: string;
  serviceId?: number;
  page: number;
  pageSize: number;
}

function logQuery(f: LogFilter): string {
  const q = new URLSearchParams({ page: String(f.page), pageSize: String(f.pageSize) });
  if (f.from) q.set('from', f.from);
  if (f.to) q.set('to', f.to);
  if (f.folio) q.set('folio', f.folio);
  if (f.serviceId !== undefined) q.set('serviceId', String(f.serviceId));
  return q.toString();
}

export const api = {
  login: (body: LoginRequest) => post<SessionInfo>('/api/auth/login', body),
  session: () => request<SessionInfo>('/api/auth/session'),
  logout: () => post<undefined>('/api/auth/logout', {}),
  register: (body: RegisterPatientRequest) => post<RegisterPatientResponse>('/api/auth/register', body),
  // Own password: the patient at /api/me, staff at /api/staff/me (D-64; D-150)
  changePassword: (staff: boolean, body: ChangePasswordRequest) => patch<undefined>(staff ? '/api/staff/me/password' : '/api/me/password', body),
  reportMeasurement: (body: ReportMeasurementRequest, patientId?: number) => post<HealthProfile>(`${healthBase(patientId)}/measurements`, body),
  addAllergy: (body: AddAllergyRequest, patientId?: number) => post<HealthProfile>(`${healthBase(patientId)}/allergies`, body),
  // Patient portal (patient session; patientId selects the own record or a linked minor, SPEC-009/CA-08)
  health: (patientId?: number) => request<HealthProfile>(healthBase(patientId)),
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
  patientPrescriptions: (patientId: number) => request<PatientPrescriptionItem[]>(`/api/patients/${enc(patientId)}/prescriptions`),
  bookAppointment: (body: BookAppointmentRequest) => post<BookAppointmentResponse>('/api/appointments', body),
  bookFreeOwn: (folio: string, body: BookFreeAppointmentRequest) => post<FreeAppointmentResponse>(`/api/appointments/${enc(folio)}/free-appointment`, body),
  paymentDetail: (folio: string, patientId: number) => request<AppointmentPaymentDetail>(`/api/appointments/${enc(folio)}?patientId=${enc(patientId)}`),
  payAppointment: (folio: string, body: PayAppointmentRequest, key: string) => postKey<PayAppointmentResponse>(`/api/appointments/${enc(folio)}/payment`, body, key),
  cancellationPreview: (folio: string, patientId: number) => request<CancellationPreview>(`/api/appointments/${enc(folio)}/cancellation?patientId=${enc(patientId)}`),
  cancelAppointment: (folio: string, patientId: number) => post<CancelAppointmentResponse>(`/api/appointments/${enc(folio)}/cancel`, { patientId }),
  patientServices: (patientId: number) => request<PatientServiceItem[]>(`/api/services?patientId=${enc(patientId)}`),
  purchaseServices: (body: PurchaseServicesRequest, key: string) => postKey<PurchaseServicesResponse>('/api/services/purchases', body, key),
  serviceResult: (requestId: number, patientId: number) => request<PatientServiceResult>(`/api/services/${enc(requestId)}/result?patientId=${enc(patientId)}`),
  specialties: () => request<Specialty[]>('/api/specialties'),
  // Reception (hospital network only; never clinical, payment or result data)
  arrivals: () => request<ArrivalItem[]>('/api/staff/arrivals'),
  registerArrival: (body: RegisterArrivalRequest) => post<RegisterArrivalResponse>('/api/staff/arrivals', body),
  arrivalRegistry: (date: string) => request<ArrivalRegistryItem[]>(`/api/staff/arrival-registry?date=${enc(date)}`),
  servicesToday: (date: string) => request<StaffServiceTodayItem[]>(`/api/staff/services/today?date=${enc(date)}`),
  technicians: (laboratory: string) => request<ServiceTechnicianItem[]>(`/api/staff/services/technicians?laboratory=${enc(laboratory)}`),
  serviceCheckIn: (requestId: number, body: ServiceCheckInRequest) =>
    post<ServiceCheckInResponse>(`/api/staff/services/${enc(requestId)}/check-in`, body),
  followUp: () => request<ReceptionFollowUpItem[]>('/api/staff/reception-follow-up'),
  inProgress: () => request<ReceptionInProgressItem[]>('/api/staff/reception/consultations-in-progress'),
  declareIncomplete: (folio: string, body: DeclareIncompleteRequest) =>
    post<DeclareIncompleteResponse>(`/api/staff/reception/consultations/${enc(folio)}/incomplete`, body),
  cancellationRequests: () => request<ReceptionCancellationRequestItem[]>('/api/staff/reception/cancellation-requests'),
  decideCancellation: (id: number, body: DecideCancellationRequest) =>
    post<DecideCancellationResponse>(`/api/staff/reception/cancellation-requests/${enc(id)}/decision`, body),
  staff: (kind: StaffKind) => request<StaffListItem[]>(`/api/staff/reception/staff?kind=${enc(kind)}`),
  setStaffState: (employeeId: number, body: StaffAccountStateRequest) =>
    post<AccountStateResponse>(`/api/staff/reception/staff/${enc(employeeId)}/status`, body),
  registerDoctor: (body: RegisterDoctorRequest) => post<RegisterStaffResponse>('/api/staff/reception/doctors', body),
  registerReceptionist: (body: RegisterStaffMemberRequest) => post<RegisterStaffResponse>('/api/staff/registration/receptionists', body),
  registerCashier: (body: RegisterStaffMemberRequest) => post<RegisterStaffResponse>('/api/staff/registration/cashiers', body),
  registerTechnician: (body: RegisterTechnicianRequest) => post<RegisterTechnicianResponse>('/api/staff/registration/technicians', body),
  registerPatient: (body: RegisterPatientByReceptionRequest) =>
    post<RegisterPatientByReceptionResponse>('/api/staff/registration/patients', body),
  // Services bought at the hospital: registered by reception, paid at the cash desk (D-83; D-144)
  serviceCatalog: () => request<OnlineServiceItem[]>('/api/services/catalog'),
  serviceSlots: (date: string) => request<ServiceSlot[]>(`/api/services/slots?date=${enc(date)}`),
  servicePurchases: () => request<ServicePurchaseStatus[]>('/api/staff/reception/service-purchases'),
  registerPurchase: (body: ServicePurchaseRequest) => post<ServicePurchaseResponse>('/api/staff/reception/service-purchases', body),
  // Free follow-up and replacement appointments booked for a patient who is present (D-80)
  doctors: (specialtyId: number, patientId?: number) =>
    request<Doctor[]>(`/api/doctors?specialtyId=${enc(specialtyId)}${patientId === undefined ? '' : `&patientId=${enc(patientId)}`}`),
  doctorSlots: (doctorId: number, date: string) => request<Slot[]>(`/api/doctors/${enc(doctorId)}/slots?date=${enc(date)}`),
  freeBenefits: (patientId: number) => request<FreeBenefitItem[]>(`/api/staff/patients/${enc(patientId)}/free-appointments`),
  bookFree: (folio: string, body: BookFreeAppointmentRequest) =>
    post<FreeAppointmentResponse>(`/api/staff/appointments/${enc(folio)}/free-appointment`, body),
  // Doctors' weekly schedules by blocks (D-141: a change that strands appointments is rejected)
  rooms: () => request<RoomOption[]>('/api/staff/reception/rooms'),
  schedule: (doctorId: number) => request<ScheduleBlockItem[]>(`/api/staff/reception/doctors/${enc(doctorId)}/schedule`),
  changeSchedule: (doctorId: number, body: ChangeScheduleRequest) =>
    request<ChangeScheduleResponse>(`/api/staff/reception/doctors/${enc(doctorId)}/schedule`,
      { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }, false),

  // Cashier: medication sales and the collection of service purchases registered by reception (D-56; D-83)
  cashierBuyers: (q: string) => request<CashierBuyer[]>(`/api/staff/cashier/buyers?q=${enc(q)}`),
  cashierPrescription: (folio: string) => request<CashierPrescription>(`/api/staff/cashier/prescriptions/${enc(folio)}`),
  cashierMedications: () => request<CashierMedication[]>('/api/staff/cashier/medications'),
  cashierServicePurchases: () => request<CashierServicePurchase[]>('/api/staff/cashier/service-purchases'),
  cashierServiceLines: (buyer: { patientId: number } | { walkInCustomerId: number }) => request<CashierServiceLine[]>('patientId' in buyer
    ? `/api/staff/cashier/service-lines?patientId=${enc(buyer.patientId)}` : `/api/staff/cashier/service-lines?walkInCustomerId=${enc(buyer.walkInCustomerId)}`),
  cashierSale: (body: CashierSaleRequest) => post<CashierSaleResponse>('/api/staff/cashier/sales', body),
  cashierServiceSale: (body: CashierServiceSaleRequest) => post<CashierServiceSaleResponse>('/api/staff/cashier/service-sales', body),
  cashierReceipts: () => request<CashierReceipt[]>('/api/staff/cashier/receipts'),
  cashierReceipt: (folio: string) => request<CashierReceiptDetail>(`/api/staff/cashier/receipts/${enc(folio)}`),
  // Administrator: receptionist accounts (D-47), read-only logs (D-120) and hospital records (D-35; D-42)
  receptionistAccounts: () => request<ReceptionistAccountItem[]>('/api/staff/admin/receptionist-accounts'),
  setReceptionistState: (accountId: number, active: boolean, reason: string) =>
    post<AccountStateResponse>(`/api/staff/admin/receptionist-accounts/${enc(accountId)}/${active ? 'reactivate' : 'deactivate'}`, { reason }),
  appointmentStatusLog: (f: LogFilter) => request<LogPage<AppointmentStatusLogItem>>(`/api/staff/admin/logs/appointment-status?${logQuery(f)}`),
  consultationHistoryLog: (f: LogFilter) => request<LogPage<ConsultationHistoryLogItem>>(`/api/staff/admin/logs/consultation-history?${logQuery(f)}`),
  catalogLog: (f: LogFilter) => request<LogPage<CatalogChangeLogItem>>(`/api/staff/admin/logs/catalog?${logQuery(f)}`),
  // Patient ticket (D-113; D-147): reception and the administrator
  patientTicket: (patientId: number) => request<PatientTicket>(`/api/staff/tickets/patients/${enc(patientId)}`),
  patientRecord: (patientId: number) => request<PatientRecord>(`/api/staff/admin/records/patients/${enc(patientId)}`),
  cashierReceiptServices: (folio: string) => request<CashierReceiptServiceLine[]>(`/api/staff/cashier/receipts/${enc(folio)}/service-lines`),
};
