// Owner: team api. Other teams change this file only through a reviewed PR. xd
// Reception calls (hospital network only; never clinical, payment or result data); fetch stays in api.ts. xd
import type {
  AccountStateResponse,
  ArrivalItem,
  ArrivalRegistryItem,
  BookFreeAppointmentRequest,
  CashierBuyer,
  ChangeScheduleRequest,
  ChangeScheduleResponse,
  DecideCancellationRequest,
  DecideCancellationResponse,
  DeclareIncompleteRequest,
  DeclareIncompleteResponse,
  FreeAppointmentResponse,
  FreeBenefitItem,
  ReceptionCancellationRequestItem,
  RecentCancellationItem,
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
  RegisterWalkInRequest,
  RegisterWalkInResponse,
  RoomOccupancyItem,
  RoomOption,
  ScheduleBlockItem,
  ServiceCheckInRequest,
  ServiceCheckInResponse,
  ServicePurchaseRequest,
  ServicePurchaseResponse,
  ServicePurchaseStatus,
  ServiceRescheduleResponse,
  ServiceTechnicianItem,
  StaffAccountStateRequest,
  StaffKind,
  StaffListItem,
  StaffServiceTodayItem,
} from '../../shared/contract.js';
import { enc, post, request } from './api.js';

export const receptionApi = {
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
  // Patient and doctor cancellations of the last 30 days, no clinical data (UI-R05) xd
  recentCancellations: () => request<RecentCancellationItem[]>('/api/staff/cancellations/recent'),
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
  // A customer without an account, after the name search found nobody (UI-R07, D-58, D-70)
  registerWalkIn: (body: RegisterWalkInRequest) => post<RegisterWalkInResponse>('/api/staff/registration/walk-ins', body),
  // Services bought at the hospital: registered by reception, paid at the cash desk (D-83; D-144) xd
  servicePurchases: () => request<ServicePurchaseStatus[]>('/api/staff/reception/service-purchases'),
  // Moves a service whose collection expired to another hour: same folio and frozen price (D-109) xd
  rescheduleService: (requestId: number, startAt: string) =>
    post<ServiceRescheduleResponse>(`/api/staff/reception/service-requests/${enc(requestId)}/reschedule`, { startAt }),
  registerPurchase: (body: ServicePurchaseRequest) => post<ServicePurchaseResponse>('/api/staff/reception/service-purchases', body),
  // Free follow-up and replacement appointments booked for a patient who is present (D-80) xd
  freeBenefits: (patientId: number) => request<FreeBenefitItem[]>(`/api/staff/patients/${enc(patientId)}/free-appointments`),
  bookFree: (folio: string, body: BookFreeAppointmentRequest) =>
    post<FreeAppointmentResponse>(`/api/staff/appointments/${enc(folio)}/free-appointment`, body),
  // Doctors' weekly schedules by blocks (D-141: a change that strands appointments is rejected) xd
  rooms: () => request<RoomOption[]>('/api/staff/reception/rooms'),
  // Patients and walk-in customers by name (or e-mail, or a walk-in's telephone), to choose who buys services
  buyers: (q: string) => request<CashierBuyer[]>(`/api/staff/reception/buyers?q=${enc(q)}`),
  roomOccupancy: () => request<RoomOccupancyItem[]>('/api/staff/reception/rooms/occupancy'),
  schedule: (doctorId: number) => request<ScheduleBlockItem[]>(`/api/staff/reception/doctors/${enc(doctorId)}/schedule`),
  changeSchedule: (doctorId: number, body: ChangeScheduleRequest) =>
    request<ChangeScheduleResponse>(`/api/staff/reception/doctors/${enc(doctorId)}/schedule`,
      { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }, false),
};
