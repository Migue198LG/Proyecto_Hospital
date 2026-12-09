// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory reception reads and changes for USE_MOCKS=true (block 5, 042_recepcion_pacientes_registro_bajas.sql): patient search and record, the status of patients and technicians with the
// guards of D-125 and D-126, the booking and the minor registration on behalf of a patient, the administrative details (D-130, D-120) and the open free replacements (UI-R08 1). It composes
// the other mocks, which stay leaves: the single patient list is in mocks.ts (critique B5). It answers what the database answers: the same codes, shapes and guards; it does not prove the SQL
// (espanol/DB/pruebas/prueba_recepcion_bloque5.sql does). Fictional data only; never clinical content (RN-14). Never used with a database. xd
import type {
  ArrivalRegistryItem, BookAppointmentResponse, FreeBenefitItem, PatientStateResponse, ReceptionAppointmentDetail, ReceptionBookAppointmentRequest, ReceptionFreeReplacementItem,
  ReceptionMinorCreated, ReceptionMinorRequest, ReceptionPatientRecord, ReceptionPatientSearchItem, ReceptionServiceDetail, TechnicianStateResponse, AppointmentStatusChange,
} from '../shared/contract.js';
import { AppError } from './errors.js';
import * as free from './freeAppointmentsMock.js';
import * as identity from './identityMock.js';
import * as minors from './minorsMock.js';
import { resetMinorsMock } from './minorsMock.js';
import * as mocks from './mocks.js';
import { ageOn, resetRegistrationMock } from './registrationMock.js';
import * as services from './servicesMock.js';
import { toOffsetIso } from './time.js';

// Tests move the clock instead of waiting (the technician's guard reads "now"); reset with resetReceptionMock xd
let clockOffsetMs = 0;
const now = (): Date => new Date(Date.now() + clockOffsetMs);
export function advanceReceptionClock(ms: number): void {
  clockOffsetMs += ms;
}
// Test helper: the clock back to now and every simulated patient back to its seed (the base list, registrationMock's records and minorsMock's minors) xd
export function resetReceptionMock(): void {
  clockOffsetMs = 0;
  mocks.resetDemoPatients(); // the base list only; the two mocks below put their own records back
  resetRegistrationMock();
  resetMinorsMock();
}

const OFFSET_MS = 6 * 3_600_000;
const isMinorBirth = (birthDate: string): boolean => ageOn(birthDate) < 18;
const norm = (v: string): string => v.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();

// The state of the record and of its account together, as vw_pacientes_recepcion (paciente.activo AND the account's state, true when it has none) xd
async function combinedActive(card: mocks.PatientCard): Promise<boolean> {
  const account = await identity.accountOfPatient(card.id);
  return card.active && (account === null || account.active);
}

async function toSearchItem(c: mocks.PatientCard): Promise<ReceptionPatientSearchItem> {
  return {
    patientId: c.id, fullName: c.name, birthDate: c.birthDate, isMinor: isMinorBirth(c.birthDate), curp: c.curp, phone: c.phone, contactEmail: c.email, hasAccount: c.hasAccount,
    isActive: await combinedActive(c), guardianId: c.guardian?.accountId ?? null, guardianName: c.guardian?.name ?? null,
  };
}

const CURP = /^[A-Z]{4}\d{6}[HMX][A-Z]{5}[A-Z0-9]\d$/;

// usp_buscar_pacientes_recepcion: one rule by the shape of the text, never by the internal id; 3 to 100 characters, at most 50 rows, no clinical column xd
export async function searchPatients(q: string): Promise<ReceptionPatientSearchItem[]> {
  const text = q.trim();
  if (text.length < 3 || text.length > 100) throw new AppError('VALIDATION_ERROR');
  const cards = mocks.allPatientCards();
  let found: mocks.PatientCard[];
  const upper = text.toUpperCase();
  if (upper.length === 18 && CURP.test(upper)) found = cards.filter((c) => c.curp === upper);
  else if (/^CIT-\d{4}-\d{6}$/.test(upper)) {
    const entry = mocks.findAppointmentByFolio(upper);
    found = cards.filter((c) => entry !== undefined && c.id === entry.patientId);
  } else if (/^SRV-\d{4}-\d{6}$/.test(upper)) {
    const ids = new Set(services.patientIdsOfFolio(upper));
    found = cards.filter((c) => ids.has(c.id));
  } else if (text.includes('@')) found = cards.filter((c) => c.email !== null && c.email.toLowerCase().includes(text.toLowerCase()));
  else if (/^[\d\s-]+$/.test(text) && text.replace(/\D/g, '').length >= 7) {
    const digits = text.replace(/\D/g, '');
    found = cards.filter((c) => c.phone !== null && c.phone.replace(/\D/g, '').includes(digits));
  } else found = cards.filter((c) => norm(c.name).includes(norm(text)));
  const rows = await Promise.all(found.map(toSearchItem));
  return rows.sort((a, b) => a.fullName.localeCompare(b.fullName) || a.patientId - b.patientId).slice(0, 50);
}

// usp_ficha_paciente_recepcion: header, links, appointments and services; 51242 for an unknown patient xd
export async function patientRecord(patientId: number): Promise<ReceptionPatientRecord> {
  const card = mocks.findPatientCard(patientId);
  if (!card) throw new AppError('PATIENT_RECORD_NOT_FOUND');
  const account = await identity.accountOfPatient(patientId);
  const minorsOf = account === null ? [] : mocks.allPatientCards().filter((c) => c.guardian?.accountId === account.accountId);
  return {
    patient: { ...(await toSearchItem(card)), gender: card.gender as ReceptionPatientRecord['patient']['gender'], createdAt: card.createdAt },
    guardian: card.guardian ? { guardianId: card.guardian.accountId, name: card.guardian.name, phone: null, email: null, relationship: card.guardian.relationship, hasAccount: true } : null,
    minors: minorsOf.map((c) => ({ patientId: c.id, fullName: c.name, birthDate: c.birthDate })),
    appointments: mocks.listPatientAppointments(patientId).map((a) => ({
      folio: a.folio, specialty: a.specialty, doctor: a.doctor, startAt: a.startAt, statusCode: mocks.statusCodeOfText(a.status), status: a.status,
      paid: mocks.findAppointmentByFolio(a.folio)?.paid ?? false, isFree: a.price === 0,
    })),
    services: services.listPatientServices(patientId).map((r) => ({
      requestId: r.requestId, folio: r.folio, service: r.service, laboratory: r.laboratory, startAt: r.startAt, statusCode: r.state, status: r.stateLabel, paid: r.paid,
    })),
  };
}

const reasonOk = (reason: string): string => {
  const r = reason.trim();
  if (r.length < 1 || r.length > 300) throw new AppError('VALIDATION_ERROR');
  return r;
};

// usp_cambiar_estado_paciente: 51009, 51242, 51080, then (only to deactivate) the pending appointments and services with their folios (51340, CIT first and then SRV) and the active guardian
// of a minor (51341); then the record and its account change together and the account's sessions close xd
export async function setPatientState(patientId: number, active: boolean, reason: string): Promise<PatientStateResponse> {
  reasonOk(reason);
  const card = mocks.findPatientCard(patientId);
  if (!card) throw new AppError('PATIENT_RECORD_NOT_FOUND');
  if ((await combinedActive(card)) === active) throw new AppError('ACCOUNT_STATE_UNCHANGED');
  if (!active) {
    const folios = [...mocks.pendingAppointmentFolios(patientId), ...services.pendingServiceFolios(patientId)];
    if (folios.length > 0) throw new AppError('PATIENT_DEACTIVATION_PENDING', undefined, undefined, folios);
    const account = await identity.accountOfPatient(patientId);
    if (account !== null && minors.isActiveGuardianAccount(account.accountId)) throw new AppError('PATIENT_DEACTIVATION_GUARDIAN');
  }
  mocks.setPatientActive(patientId, active);
  const { revokedSessions } = await identity.setPatientAccountState(patientId, active);
  return { patientId, isActive: active, changedAt: new Date().toISOString(), revokedSessions };
}

// usp_cambiar_estado_tecnico: 51009, 51343, 51080, then (only to deactivate) the services with the arrival registered whose scheduled end has not come (51342); a future service has no technician xd
export function setTechnicianState(technicianId: number, active: boolean, reason: string): TechnicianStateResponse {
  reasonOk(reason);
  const tech = services.findTechnician(technicianId);
  if (!tech) throw new AppError('TECHNICIAN_NOT_FOUND');
  if (tech.active === active) throw new AppError('ACCOUNT_STATE_UNCHANGED');
  if (!active) {
    const folios = services.technicianBlockingFolios(technicianId, now());
    if (folios.length > 0) throw new AppError('TECHNICIAN_DEACTIVATION_BLOCKED', undefined, undefined, folios);
  }
  services.setTechnicianActive(technicianId, active);
  return { technicianId, isActive: active, changedAt: toOffsetIso(new Date()) };
}

// usp_agendar_cita_recepcion: the same booking as the patient's, with the same validations (51001-51008), for any existing patient xd
export function bookForPatient(patientId: number, req: ReceptionBookAppointmentRequest): BookAppointmentResponse {
  return mocks.bookAppointmentForPatient(patientId, req);
}

// usp_registrar_menor_recepcion (D-124, D-67): the guardian is an adult patient with an active account (51344); the minor has no account and an active link xd
export async function registerMinor(req: ReceptionMinorRequest): Promise<ReceptionMinorCreated> {
  const { guardianPatientId, ...minor } = req;
  return minors.registerMinorByReception({ ...minor, lastName2: minor.lastName2 ?? null }, async () => {
    const card = mocks.findPatientCard(guardianPatientId);
    if (!card) throw new AppError('PATIENT_RECORD_NOT_FOUND');
    const account = await identity.accountOfPatient(guardianPatientId);
    if (account === null || !account.active || !card.active || isMinorBirth(card.birthDate)) throw new AppError('GUARDIAN_NOT_ELIGIBLE');
    return { accountId: account.accountId, name: card.name };
  });
}

// ---- Details (D-130, D-120) xd

const iso = (ms: number): string => toOffsetIso(new Date(ms));

// usp_detalle_cita_recepcion: header, the status history (state, instant, actor; never the reason) and the doctor's cancellation requests; 51019 for an unknown folio xd
export function appointmentDetail(folio: string): ReceptionAppointmentDetail {
  const link = free.freeLinks(folio);
  const base = mocks.findAppointmentByFolio(folio);
  if (!base) throw new AppError('APPOINTMENT_NOT_FOUND', 'La cita no existe.');
  const a = base.appointment;
  const card = mocks.findPatientCard(base.patientId);
  const arrival = mocks.listArrivals().find((r) => r.folio === folio);
  const history: AppointmentStatusChange[] = [];
  const head: Omit<ReceptionAppointmentDetail, 'statusHistory' | 'cancellationRequests'> = {
    folio, patientId: base.patientId, patient: card?.name ?? arrival?.patient ?? '', isMinor: card ? ageOn(card.birthDate, new Date(a.startAt)) < 18 : arrival?.isMinor ?? false, // the age on the appointment's local date, as the database xd
    guardianName: card?.guardian?.name ?? arrival?.guardianName ?? null, specialty: a.specialty, doctor: a.doctor, room: a.room ?? 'Consultorio 1', startAt: a.startAt, endAt: a.endAt,
    statusCode: mocks.statusCodeOfText(base.status), status: base.status, isFree: a.price === 0, paid: base.paid, paidAt: a.paidAt, paymentDeadline: base.status === 'Agendada pendiente de pago' ? a.paymentDeadline : null,
    refundState: base.refundState, arrivedAt: arrival?.arrivedAt ?? null, arrivalRegisteredBy: arrival?.arrivedAt ? 'Recepción Demo' : null, identityDocumentType: arrival?.arrivedAt ? 'ine' : null,
    arrivalGuardianName: null, replacesFolio: link.replacesFolio, replacementFolio: link.replacementFolio,
  };
  if (a.price === 0) {
    // A free appointment (D-80) is created already paid, in state 2: its history opens there, never at state 1 xd
    // The instant and the actor are the real ones of the booking (the patient or guardian from the portal, or reception), as vw_bitacora_estado_cita gives them; a seeded free origin has neither xd
    const bookedFree = free.findFreeAppointment(folio);
    history.push({ fromStatus: '', toStatus: 'Pagada pendiente por atender', changedAt: bookedFree ? iso(bookedFree.bookedAtMs) : iso(base.createdAtMs), actor: bookedFree ? bookedFree.bookedBy : 'Recepción' });
  } else {
    history.push({ fromStatus: '', toStatus: 'Agendada pendiente de pago', changedAt: iso(base.createdAtMs), actor: head.patient });
    if (a.paidAt) history.push({ fromStatus: 'Agendada pendiente de pago', toStatus: 'Pagada pendiente por atender', changedAt: a.paidAt, actor: 'Sistema' });
  }
  if (base.status.startsWith('Cancelada') && a.cancelledAt) history.push({ fromStatus: a.paidAt ? 'Pagada pendiente por atender' : 'Agendada pendiente de pago', toStatus: base.status, changedAt: a.cancelledAt, actor: base.status === 'Cancelada por falta de pago' ? 'Sistema' : head.patient });
  else if (['Atendida', 'No acudió', 'Atención incompleta'].includes(base.status)) history.push({ fromStatus: 'Pagada pendiente por atender', toStatus: base.status, changedAt: iso(Date.parse(a.endAt)), actor: 'Sistema' });
  history.sort((x, y) => Date.parse(x.changedAt) - Date.parse(y.changedAt));
  return { ...head, statusHistory: history, cancellationRequests: base.cancellationRequests };
}

// usp_detalle_servicio_recepcion: one request, never its result; 51125 for an unknown id xd
export function serviceDetail(requestId: number): ReceptionServiceDetail {
  const found = services.findServiceRequest(requestId);
  if (!found) throw new AppError('SERVICE_PURCHASE_NOT_FOUND');
  const { row: r, customer: c } = found;
  return {
    requestId: r.requestId, folio: r.folio, customer: c.name, customerKind: 'patient', isMinor: c.isMinor, guardianName: c.guardianName, service: r.service, laboratory: r.laboratory,
    startAt: r.startAt, endAt: r.endAt, statusCode: r.state, status: r.stateLabel, paid: r.paid, paymentChannel: r.paymentChannel, paidAt: r.paidAt,
    bookingChannel: r.bookingChannel === 'online' ? 'online' : 'reception', purchasedAt: r.purchasedAt, arrivedAt: r.arrivedAt, arrivalRegisteredBy: r.arrivedAt ? 'Recepción Demo' : null,
    identityDocumentType: r.arrivedAt ? r.documentType ?? 'ine' : null, technician: r.technician,
  };
}

// usp_listar_reposiciones_recepcion: the open free replacements after a No-show, with who they belong to xd
export function freeReplacements(): ReceptionFreeReplacementItem[] {
  return free.listOpenReplacements().map((b: FreeBenefitItem) => {
    const card = mocks.findPatientCard(b.patientId);
    return { ...b, patient: card?.name ?? '', isMinor: card ? isMinorBirth(card.birthDate) : false, guardianName: card?.guardian?.name ?? null };
  });
}

// ---- "Registro de llegada" (D-130): consultations and services with a range, a kind, a status and a text xd
export interface RegistryQuery {
  from: string;
  to: string;
  kind?: 'consultation' | 'service';
  status?: string;
  q?: string;
}
export function listArrivalRegistry(query: RegistryQuery): ArrivalRegistryItem[] {
  const folioShape = query.q !== undefined && /^(CIT|SRV)-[A-Z0-9]{2,4}-\d{4,6}$/i.test(query.q.trim());
  return [...mocks.registryRows(), ...services.serviceRegistryRows(now())]
    .filter((r) => r.localDate >= query.from && r.localDate <= query.to)
    .filter((r) => query.kind === undefined || r.kind === query.kind)
    .filter((r) => query.status === undefined || r.statusCode === query.status)
    .filter((r) => query.q === undefined || (folioShape ? r.folio.toUpperCase() === query.q.trim().toUpperCase() : norm(r.patient).includes(norm(query.q.trim()))))
    .sort((a, b) => Date.parse(a.startAt) - Date.parse(b.startAt) || a.kind.localeCompare(b.kind) || a.itemId - b.itemId);
}
export const localToday = (): string => new Date(Date.now() - OFFSET_MS).toISOString().slice(0, 10);
