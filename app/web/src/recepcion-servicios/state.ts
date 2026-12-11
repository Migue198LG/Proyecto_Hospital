// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// State of «Compra de servicios»: the buyer, the lines being added and the answer of the registration (D-83; D-144).
import type { CashierBuyer, OnlineServiceItem, RegisterWalkInRequest, ServicePurchaseTicket, ServicePurchaseResponse, ServicePurchaseStatus, ServiceSlot } from '../../../shared/contract.js';

export type BuyerKind = 'patient' | 'walk_in';

export type WalkInField = 'firstName' | 'lastNamePaternal' | 'lastNameMaternal' | 'gender' | 'birthDate' | 'phone' | 'email'
  | 'gFirstName' | 'gLastNamePaternal' | 'gLastNameMaternal' | 'gGender' | 'gBirthDate' | 'gRelationship' | 'gPhone' | 'gEmail';

/** The «Registrar cliente nuevo» form, open only after a walk-in search found nobody. */
export interface WalkInState {
  open: boolean;
  values: Record<WalkInField, string>;
  errors: Partial<Record<WalkInField, string>>;
  sending: boolean;
  error: string;
}

const WALK_IN_FIELDS: WalkInField[] = ['firstName', 'lastNamePaternal', 'lastNameMaternal', 'gender', 'birthDate', 'phone', 'email',
  'gFirstName', 'gLastNamePaternal', 'gLastNameMaternal', 'gGender', 'gBirthDate', 'gRelationship', 'gPhone', 'gEmail'];

export const emptyWalkIn = (): WalkInState => ({
  open: false, values: Object.fromEntries(WALK_IN_FIELDS.map((k) => [k, ''])) as Record<WalkInField, string>, errors: {}, sending: false, error: '' });

export interface Line {
  service: OnlineServiceItem;
  startAt: string;
  endAt: string;
}

export interface PurchaseState {
  status: 'loading' | 'ready' | 'failed';
  loadError: string;
  catalog: OnlineServiceItem[];
  recent: ServicePurchaseStatus[];
  buyerKind: BuyerKind | undefined;
  buyerId: string;
  /** The name typed to find the buyer, the answer of that search and its state. */
  buyerQuery: string;
  buyerResults: CashierBuyer[];
  buyerSearch: 'idle' | 'loading' | 'ready' | 'failed';
  walkIn: WalkInState;
  /** The ticket open under one registered purchase (D-151). */
  purchaseTicket: { folio: string; status: 'idle' | 'loading' | 'ready' | 'failed'; ticket: ServicePurchaseTicket | undefined; error: string };
  serviceId: number | undefined;
  date: string;
  slots: ServiceSlot[];
  slotStatus: 'idle' | 'loading' | 'ready' | 'failed';
  slotStart: string | undefined;
  lines: Line[];
  errors: { buyer?: string; buyerId?: string; buyerQuery?: string; service?: string; slot?: string; lines?: string; server?: string };
  key: string;
  sending: boolean;
  result: ServicePurchaseResponse | undefined;
}

export const state: PurchaseState = {
  status: 'loading', loadError: '', catalog: [], recent: [], buyerKind: undefined, buyerId: '', buyerQuery: '', buyerResults: [], buyerSearch: 'idle', walkIn: emptyWalkIn(), purchaseTicket: { folio: '', status: 'idle', ticket: undefined, error: '' }, serviceId: undefined, date: '', slots: [], slotStatus: 'idle',
  slotStart: undefined, lines: [], errors: {}, key: crypto.randomUUID(), sending: false, result: undefined,
};

export function newPurchase(): void {
  Object.assign(state, { buyerKind: undefined, buyerId: '', buyerQuery: '', buyerResults: [], buyerSearch: 'idle', walkIn: emptyWalkIn(), serviceId: undefined, date: '', slots: [], slotStatus: 'idle', slotStart: undefined,
    lines: [], errors: {}, key: crypto.randomUUID(), sending: false, result: undefined });
}

// Adds the chosen service at the chosen start; returns false and stores the errors when something is missing.
export function addLine(): boolean {
  const service = state.catalog.find((s) => s.serviceId === state.serviceId);
  const slot = state.slots.find((s) => s.startAt === state.slotStart);
  state.errors = { service: service ? undefined : 'Elija el servicio.', slot: slot ? undefined : 'Elija el día y el horario.' };
  if (!service || !slot) return false;
  state.lines.push({ service, startAt: slot.startAt, endAt: slot.endAt });
  Object.assign(state, { serviceId: undefined, slotStart: undefined, errors: {} });
  return true;
}

export function checkPurchase(): boolean {
  const id = Number(state.buyerId);
  state.errors = {
    buyer: state.buyerKind ? undefined : 'Elija si es paciente o cliente sin cuenta.',
    buyerId: Number.isInteger(id) && id > 0 ? undefined : 'Busque a la persona por su nombre y elíjala.',
    lines: state.lines.length ? undefined : 'Agregue al menos un servicio.',
  };
  return !state.errors.buyer && !state.errors.buyerId && !state.errors.lines;
}

export const total = (): number => state.lines.reduce((n, l) => n + l.service.price, 0);

// Today in Mexico City, 'YYYY-MM-DD', to tell a minor from an adult as the database does
const today = (): string => new Date(Date.now() - 6 * 3600 * 1000).toISOString().slice(0, 10);

function age(birthDate: string): number {
  const t = today();
  const years = Number(t.slice(0, 4)) - Number(birthDate.slice(0, 4));
  return t.slice(5) < birthDate.slice(5) ? years - 1 : years;
}

const DATE = /^\d{4}-\d{2}-\d{2}$/;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE = /^[0-9 +-]{8,20}$/;

/** True once the date of birth is a full date of someone under 18. */
export const isMinor = (): boolean => DATE.test(state.walkIn.values.birthDate) && age(state.walkIn.values.birthDate) < 18;

// Checks the form with the rules of usp_registrar_cliente_sin_cuenta; returns the request, or undefined with the errors stored.
export function checkWalkIn(): RegisterWalkInRequest | undefined {
  const v = state.walkIn.values;
  const t = (k: WalkInField): string => v[k].trim();
  const e: Partial<Record<WalkInField, string>> = {};
  const person = (first: WalkInField, last: WalkInField, gender: WalkInField, birth: WalkInField, who: string): void => {
    if (!t(first)) e[first] = `Escriba el nombre${who}.`;
    if (!t(last)) e[last] = `Escriba el apellido paterno${who}.`;
    if (!t(gender)) e[gender] = `Elija el género${who}.`;
    if (!DATE.test(t(birth)) || t(birth) > today() || t(birth) < '1900-01-01') e[birth] = `Escriba la fecha de nacimiento${who}.`;
  };
  const contact = (phone: WalkInField, email: WalkInField, required: boolean): void => {
    if (t(phone) && !PHONE.test(t(phone))) e[phone] = 'Escriba un teléfono de 8 a 20 dígitos.';
    if (t(email) && !EMAIL.test(t(email))) e[email] = 'Escriba un correo válido.';
    if (t(phone) && t(email)) e[email] = 'Deje un solo medio de contacto: teléfono o correo.';
    if (required && !t(phone) && !t(email)) e[phone] = 'Escriba un medio de contacto: teléfono o correo.';
  };
  person('firstName', 'lastNamePaternal', 'gender', 'birthDate', '');
  const minor = isMinor();
  contact('phone', 'email', !minor);
  if (minor) {
    person('gFirstName', 'gLastNamePaternal', 'gGender', 'gBirthDate', ' del tutor');
    if (!e.gBirthDate && age(t('gBirthDate')) < 18) e.gBirthDate = 'El tutor debe ser mayor de edad.';
    if (!t('gRelationship')) e.gRelationship = 'Escriba el parentesco con el menor.';
    contact('gPhone', 'gEmail', true);
  }
  state.walkIn.errors = e;
  if (Object.keys(e).length) return undefined;
  const opt = (k: WalkInField): string | null => t(k) || null;
  return {
    firstName: t('firstName'), lastNamePaternal: t('lastNamePaternal'), lastNameMaternal: opt('lastNameMaternal'),
    gender: t('gender') as RegisterWalkInRequest['gender'], birthDate: t('birthDate'), phone: opt('phone'), contactEmail: opt('email'),
    guardian: minor ? {
      firstName: t('gFirstName'), lastNamePaternal: t('gLastNamePaternal'), lastNameMaternal: opt('gLastNameMaternal'),
      gender: t('gGender') as RegisterWalkInRequest['gender'], birthDate: t('gBirthDate'), relationship: t('gRelationship'),
      phone: opt('gPhone'), contactEmail: opt('gEmail'),
    } : null,
  };
}
