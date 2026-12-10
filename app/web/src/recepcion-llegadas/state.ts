// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// State of «Llegadas de hoy»: today's consultations and services, and the one check-in form that is open.
import type { ArrivalItem, ServiceTechnicianItem, StaffServiceTodayItem } from '../../../shared/contract.js';

export type DocType = 'ine' | 'passport' | 'other';

export interface CheckInForm {
  kind: 'consultation' | 'service';
  id: number;
  docType: DocType | undefined;
  otherName: string;
  guardianPresent: boolean;
  technicianId: number | undefined;
  technicians: ServiceTechnicianItem[];
  // The laboratory's technicians are read when the form opens; until then the list is not empty, only unknown xd
  techniciansLoading: boolean;
  // Why that list could not be read; without it, an empty list means that the laboratory has no active technician xd
  techniciansError: string;
  errors: { doc?: string; other?: string; guardian?: string; technician?: string; server?: string };
  sending: boolean;
}

/** D-109: a service whose collection expired, moved to another hour with the same folio and frozen price. */
export interface MoveForm {
  requestId: number;
  date: string;
  slots: { startAt: string; endAt: string }[];
  slotStatus: 'idle' | 'loading' | 'ready' | 'failed';
  slotStart: string | undefined;
  error: string;
  sending: boolean;
}

export interface ArrivalsState {
  status: 'loading' | 'ready' | 'failed';
  loadError: string;
  arrivals: ArrivalItem[];
  services: StaffServiceTodayItem[];
  form: CheckInForm | undefined;
  move: MoveForm | undefined;
  done: string;
  // D-145: the last check-in got no answer; the lists were reloaded xd
  unknown: boolean;
  // A rejection whose row is no longer in the lists, so it is shown on the page xd
  failure: string;
}

export const state: ArrivalsState = { status: 'loading', loadError: '', arrivals: [], services: [], form: undefined, move: undefined, done: '', unknown: false, failure: '' };

export function clearResult(): void {
  Object.assign(state, { done: '', unknown: false, failure: '' });
}

/** While a write runs, its form stays open: no other row opens and it cannot be closed, so its answer always has where to show. xd */
export const isSending = (): boolean => Boolean(state.form?.sending || state.move?.sending);

/** After the lists are read again: a form whose row is gone cannot be drawn, so it closes and its error moves to the page. xd */
export function dropOrphanForms(): void {
  const { form: f, move: m } = state;
  const inServices = (id: number): boolean => state.services.some((s) => s.requestId === id);
  if (m && !inServices(m.requestId)) Object.assign(state, { failure: m.error, move: undefined });
  if (f && !(f.kind === 'service' ? inServices(f.id) : state.arrivals.some((a) => a.appointmentId === f.id))) {
    Object.assign(state, { failure: f.errors.server ?? '', form: undefined });
  }
}

export function openForm(kind: CheckInForm['kind'], id: number): void {
  clearResult();
  state.move = undefined;
  state.form = { kind, id, docType: undefined, otherName: '', guardianPresent: false, technicianId: undefined, technicians: [], techniciansLoading: kind === 'service', techniciansError: '', errors: {}, sending: false };
}

export function closeForm(): void {
  state.form = undefined;
}

// Checks the form before sending; stores one Spanish error per field and returns whether it is complete.
export function validate(form: CheckInForm, isMinor: boolean): boolean {
  form.errors = {};
  if (!form.docType) form.errors.doc = 'Elija la identificación oficial que presentó.';
  if (form.docType === 'other' && !form.otherName.trim()) form.errors.other = 'Escriba el nombre de la identificación.';
  if (isMinor && !form.guardianPresent) form.errors.guardian = 'El menor llega con su tutora o tutor: confirme que está presente.';
  if (form.kind === 'service' && form.technicianId === undefined) form.errors.technician = 'Elija el técnico que realizará el servicio.';
  return Object.keys(form.errors).length === 0;
}
