// Owner: team front-paciente (UI-P03; UI-P09–UI-P11). Other teams change this file only through a reviewed PR.
// Choices carried between the pages of a flow in sessionStorage: booking a consultation and buying services.
import type { FreeBenefitItem } from '../../../shared/contract.js';

const BOOKING = 'agendar.borrador';
const SERVICES = 'servicios.borrador';

export interface BookingDraft {
  patientId: number;
  personName: string;
  specialtyId: number;
  specialty: string;
  price: number;
  doctorId: number;
  doctor: string;
  day: string;
  /** Minutes after midnight; -1 when the hour was taken and must be chosen again. */
  start: number;
  caseId: string;
  /** Why the appointment is free, when it is: a No-show or an incomplete consultation (D-80). xd */
  freeReason?: FreeBenefitItem['reason'] | undefined;
}

export interface ServiceLineDraft {
  key: string;
  serviceId: number;
  specialtyId: number | null;
  name: string;
  laboratory: string;
  price: number;
  startAt: string;
}

export interface ServicesDraft {
  patientId: number;
  personName: string;
  lines: ServiceLineDraft[];
}

function read(key: string): unknown {
  try {
    return JSON.parse(sessionStorage.getItem(key) ?? 'null');
  } catch {
    return null;
  }
}

const isObject = (v: unknown): v is Record<string, unknown> => typeof v === 'object' && v !== null;

export function readBooking(): BookingDraft | undefined {
  const v = read(BOOKING);
  if (!isObject(v) || typeof v.patientId !== 'number' || typeof v.doctorId !== 'number' || typeof v.day !== 'string' || typeof v.start !== 'number') return undefined;
  return {
    patientId: v.patientId, personName: String(v.personName ?? ''), specialtyId: Number(v.specialtyId), specialty: String(v.specialty ?? ''),
    price: Number(v.price ?? 0), doctorId: v.doctorId, doctor: String(v.doctor ?? ''), day: v.day, start: v.start, caseId: String(v.caseId ?? ''),
    freeReason: v.freeReason === 'no_show' || v.freeReason === 'incomplete_consultation' ? v.freeReason : undefined,
  };
}
export const saveBooking = (d: BookingDraft): void => sessionStorage.setItem(BOOKING, JSON.stringify(d));
export const clearBooking = (): void => sessionStorage.removeItem(BOOKING);

export function readServices(): ServicesDraft | undefined {
  const v = read(SERVICES);
  if (!isObject(v) || typeof v.patientId !== 'number' || !Array.isArray(v.lines)) return undefined;
  const lines = v.lines.filter(isObject).map((l): ServiceLineDraft => ({
    key: String(l.key ?? ''), serviceId: Number(l.serviceId), specialtyId: l.specialtyId === null ? null : Number(l.specialtyId), name: String(l.name ?? ''),
    laboratory: String(l.laboratory ?? ''), price: Number(l.price ?? 0), startAt: String(l.startAt ?? ''),
  }));
  return { patientId: v.patientId, personName: String(v.personName ?? ''), lines };
}
export const saveServices = (d: ServicesDraft): void => sessionStorage.setItem(SERVICES, JSON.stringify(d));
export const clearServices = (): void => sessionStorage.removeItem(SERVICES);
