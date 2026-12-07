// Owner: team api. Other teams change this file only through a reviewed PR.
// The only place that calls fetch: every failure arrives as ApiClientError with the server's code and Spanish message.
import type {
  AccountStateResponse,
  AppointmentStatusLogItem,
  CatalogChangeLogItem,
  ConsultationHistoryLogItem,
  LogPage,
  PatientRecord,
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
async function request<T>(path: string, init: RequestInit = {}, canTimeOut = true): Promise<T> {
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
const enc = (value: number | string): string => encodeURIComponent(String(value));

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
  logout: () => post<unknown>('/api/auth/logout', {}),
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
  patientRecord: (patientId: number) => request<PatientRecord>(`/api/staff/admin/records/patients/${enc(patientId)}`),
  cashierReceiptServices: (folio: string) => request<CashierReceiptServiceLine[]>(`/api/staff/cashier/receipts/${enc(folio)}/service-lines`),
};
