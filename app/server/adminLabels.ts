// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// A12: Spanish texts for the codes the administrator reads (catalog log, patient record, account-event log, guardian links, stock movements). Decision (block 6): the SERVER
// adds *Label fields NEXT TO the codes, never in place of them, so the mock and the database answer with the same text and no stored procedure is redefined. The codes stay
// the contract the front relies on. An unknown code gets a fallback text, never an error: blocks 3-5 may add event types before this table learns them. xd
import type { AdminService, AdminStockMovement, CatalogChangeLogItem, GuardianLink, PatientRecord, WalkInRecord } from '../shared/contract.js';

type LabelMap = Readonly<Record<string, string>>;

export const CATALOG_FIELD: LabelMap = {
  name: 'Nombre', price: 'Precio', scope: 'Ámbito', description: 'Descripción', bookable_online: 'Reservable en línea', requires_prescription: 'Requiere receta', active: 'Activo',
  specialty_link: 'Especialidad ligada', is_custom: 'Servicio personalizado (retirado)', payment_before_fulfillment: 'Se paga antes de realizarse (retirado)',
};
export const OPERATION: LabelMap = { insert: 'Alta', update: 'Cambio' };
export const HEALTH_KIND: LabelMap = { allergy: 'Alergia', condition: 'Padecimiento', measurement: 'Medición' };
export const CONSULTATION_STATE: LabelMap = { in_progress: 'En curso', issued: 'Receta emitida', incomplete: 'Incompleta' };
export const DECLARED_BY: LabelMap = { doctor: 'Médico', receptionist: 'Recepción', system: 'Sistema' };
export const CARE_PROVIDED: LabelMap = { partial: 'Parcial', none: 'Ninguna' };
export const PATIENT_CHOICE: LabelMap = { refund: 'Reembolso', follow_up: 'Cita de seguimiento' };
export const CASE_STATE: LabelMap = { awaiting_choice: 'En espera de la elección del paciente', closed: 'Cerrado' };
export const LINE_KIND: LabelMap = { medication: 'Medicamento', service: 'Servicio' };
export const FULFILLMENT: LabelMap = { pending_collection: 'Pendiente de cobro', to_perform: 'Por realizar', arrival_registered: 'Llegada registrada', performed: 'Realizado', no_show: 'No acudió' };
export const PAYMENT_KIND: LabelMap = { consultation_payment: 'Pago de consulta', service_payment: 'Pago de servicio', refund: 'Reembolso' };
export const PAYMENT_STATUS: LabelMap = { paid: 'Pagado', pending: 'Pendiente', processing: 'En proceso', completed: 'Completado', failed: 'Fallido' };
// PROVISIONAL (spec question 9): 'Prefiere no decirlo' for undisclosed, to be matched with the final front's text if it already has one xd
export const GENDER: LabelMap = { female: 'Femenino', male: 'Masculino', other: 'Otro', undisclosed: 'Prefiere no decirlo' };
export const EVENT_TYPE: LabelMap = {
  account_created: 'Cuenta creada', identifier_issued: 'Identificador emitido', identifier_change_rejected: 'Cambio de identificador rechazado', login_succeeded: 'Inicio de sesión',
  login_failed: 'Inicio de sesión fallido', password_changed: 'Contraseña cambiada', login_email_changed: 'Correo de acceso cambiado', contact_changed: 'Datos de contacto cambiados',
  contact_data_changed: 'Datos de contacto cambiados', deactivated: 'Cuenta desactivada', reactivated: 'Cuenta reactivada', record_registered: 'Registro dado de alta',
  record_deactivated: 'Registro desactivado', record_reactivated: 'Registro reactivado', role_changed: 'Rol cambiado', schedule_changed: 'Horario cambiado',
  specialty_changed: 'Especialidad cambiada', technician_laboratory_changed: 'Laboratorio del técnico cambiado', attends_minors_set: '«Atiende a menores» activado',
  attends_minors_reset_rejected: 'Intento de quitar «Atiende a menores» rechazado', adult_account_linked: 'Cuenta propia ligada al expediente',
  temporary_password_issued: 'Contraseña temporal emitida', // 040, block 3
};
export const ACTOR_ROLE: LabelMap = { system: 'Sistema', administrator: 'Administración', receptionist: 'Recepción', cashier: 'Caja', doctor: 'Médico', patient: 'Paciente' };
export const LINK_DIRECTION: LabelMap = { guardian: 'Tutor del paciente', minor: 'Menor a su cargo' };
export const LINK_END: LabelMap = { unlinked: 'Desvinculado por el tutor', adult_account_linked: 'Cuenta propia al cumplir 18 años' };
export const MOVEMENT_TYPE: LabelMap = { entry: 'Entrada', adjustment: 'Ajuste', sale: 'Venta' };
export const MOVEMENT_CREATOR: LabelMap = { account: 'Cuenta', system: 'Sistema' };
export const SERVICE_SCOPE: LabelMap = { general: 'General', specialty: 'De especialidad' };

/** The Spanish text of a code, or the fallback `Otro (code)` when the map does not know it; null stays null */
export function label(map: LabelMap, code: string, fallback?: (c: string) => string): string {
  return Object.prototype.hasOwnProperty.call(map, code) ? map[code]! : (fallback ?? ((c: string) => `Otro (${c})`))(code);
}
export const labelOrNull = (map: LabelMap, code: string | null | undefined): string | null => (code === null || code === undefined ? null : label(map, code));
/** Event types fall back to `Evento: code` */
export const eventLabel = (code: string): string => label(EVENT_TYPE, code, (c) => `Evento: ${c}`);

const FLAGS = new Set(['bookable_online', 'requires_prescription', 'active', 'is_custom', 'payment_before_fulfillment']);
const MONEY = new Intl.NumberFormat('es-MX', { style: 'currency', currency: 'MXN', currencyDisplay: 'narrowSymbol' });
/** Text of a catalog value by field: scope, yes/no flags, price as $1,234.50; any other value as is; null stays null */
export function valueLabel(field: string, value: string | null): string | null {
  if (value === null) return null;
  if (field === 'scope') return label(SERVICE_SCOPE, value, (c) => c);
  if (FLAGS.has(field)) return value === '1' ? 'Sí' : value === '0' ? 'No' : value;
  if (field === 'price' && /^-?\d+(\.\d+)?$/.test(value)) return MONEY.format(Number(value));
  return value;
}

// ---- One helper per body type, applied AFTER the body is built in both modes, so the mock and the database cannot diverge xd

export function withRecordLabels(r: PatientRecord): PatientRecord {
  return {
    ...r,
    header: { ...r.header, genderLabel: labelOrNull(GENDER, r.header.gender) },
    health: r.health.map((h) => ({ ...h, kindLabel: label(HEALTH_KIND, h.kind) })),
    appointments: r.appointments.map((a) => ({
      ...a, consultationStateLabel: labelOrNull(CONSULTATION_STATE, a.consultationState), caseDeclaredByLabel: labelOrNull(DECLARED_BY, a.caseDeclaredBy),
      careProvidedLabel: labelOrNull(CARE_PROVIDED, a.careProvided), patientChoiceLabel: labelOrNull(PATIENT_CHOICE, a.patientChoice), caseStateLabel: labelOrNull(CASE_STATE, a.caseState),
    })),
    prescriptionLines: r.prescriptionLines.map((l) => ({ ...l, kindLabel: label(LINE_KIND, l.kind) })),
    services: r.services.map((s) => ({ ...s, fulfillmentLabel: label(FULFILLMENT, s.fulfillment) })),
    payments: r.payments.map((p) => ({ ...p, kindLabel: label(PAYMENT_KIND, p.kind), statusLabel: label(PAYMENT_STATUS, p.status) })),
  };
}
export const withCatalogLogLabels = (i: CatalogChangeLogItem): CatalogChangeLogItem => ({
  ...i, fieldLabel: label(CATALOG_FIELD, i.field), operationLabel: label(OPERATION, i.operation), previousLabel: valueLabel(i.field, i.previousValue), newLabel: valueLabel(i.field, i.newValue),
});
export const withLinkLabels = (l: Omit<GuardianLink, 'directionLabel' | 'endReasonLabel'>): GuardianLink => ({
  ...l, directionLabel: label(LINK_DIRECTION, l.direction), endReasonLabel: labelOrNull(LINK_END, l.endReason),
});
export function withWalkInLabels(w: Omit<WalkInRecord, never>): WalkInRecord {
  return {
    ...w,
    header: { ...w.header, genderLabel: labelOrNull(GENDER, w.header.gender) },
    services: w.services.map((s) => ({ ...s, fulfillmentLabel: label(FULFILLMENT, s.fulfillment) })),
  };
}
export const withMovementLabels = (m: AdminStockMovement): AdminStockMovement => ({ ...m, typeLabel: label(MOVEMENT_TYPE, m.type), creatorTypeLabel: label(MOVEMENT_CREATOR, m.creatorType) });
export const withServiceLabels = (s: AdminService): AdminService => ({ ...s, scopeLabel: label(SERVICE_SCOPE, s.scope) });
