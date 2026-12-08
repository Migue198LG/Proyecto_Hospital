// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// The parts of a patient record. A consultation in progress shows no content (D-30), nor does an incomplete one (D-42).
import type { PatientRecord } from '../../../../shared/contract.js';
import { message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatBirthDate, formatDate, formatMoney, formatTime } from '../../ui/format.js';

type Rec = PatientRecord;
const when = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;
const KIND = { allergy: 'Alergia', condition: 'Padecimiento', measurement: 'Medición' };
const GENDER: Record<string, string> = { female: 'mujer', male: 'hombre', other: 'otro', undisclosed: 'prefiere no decirlo' };
const DECLARED: Record<string, string> = { system: 'el sistema', doctor: 'el médico', receptionist: 'recepción' };
const CARE: Record<string, string> = { none: 'sin atención', partial: 'atención parcial' };
const CHOICE: Record<string, string> = { refund: 'reembolso', follow_up: 'cita de seguimiento' };
const CASE: Record<string, string> = { awaiting_choice: 'espera la elección del paciente', closed: 'caso cerrado' };
// A code the screen does not know is shown as it came, never hidden.
const say = (map: Record<string, string>, code: string): string => map[code] ?? code;
// The database keeps these states in English; the screen says them in Spanish (UI text rule) xd
const FULFILLMENT: Record<string, string> = { pending_collection: 'pendiente de cobro', to_perform: 'por realizar', arrival_registered: 'llegada registrada', performed: 'realizado', no_show: 'no acudió' };
const PAY_STATE: Record<string, string> = { paid: 'pagado', pending: 'pendiente', processing: 'en proceso', failed: 'fallido', completed: 'realizado' };
const PAY = { consultation_payment: 'Pago de consulta', service_payment: 'Pago de servicio', refund: 'Reembolso' };

function section(title: string, items: HTMLElement[], empty: string): HTMLElement {
  return el('section', { class: 'flex flex-col gap-1' }, [
    el('h2', { class: 'text-xl font-semibold', text: title }),
    items.length ? el('ul', {}, items) : message('empty', empty),
  ]);
}

function item(title: string, lines: (string | null | false)[]): HTMLElement {
  return el('li', { class: 'border-b border-line-soft py-2' }, [
    el('p', { class: 'font-medium', text: title }),
    ...lines.filter((t): t is string => Boolean(t)).map((t) => el('p', { class: 'text-sm text-ink-soft', text: t })),
  ]);
}

export function header(r: Rec): HTMLElement {
  const h = r.header;
  return el('section', { class: 'flex flex-col gap-1 rounded-md border border-line p-4' }, [
    el('h2', { class: 'text-xl font-semibold', text: `${h.fullName}, paciente ${h.patientId}` }),
    el('p', { text: `Nacimiento ${formatBirthDate(h.birthDate)} (${h.age} años)${h.gender ? `, ${say(GENDER, h.gender)}` : ''}${h.bloodType ? `, sangre ${h.bloodType}` : ''}` }),
    el('p', { class: 'text-sm text-ink-soft', text: [h.email, h.phone, h.hasAccount ? 'con cuenta' : 'sin cuenta', h.active ? 'activo' : 'desactivado'].filter(Boolean).join(', ') }),
  ]);
}

export const health = (r: Rec): HTMLElement => section('Salud', r.health.map((x) => item(`${KIND[x.kind]}: ${x.description}`, [
  `${x.source}; ${when(x.recordedAt)}${x.active ? '' : '; inactivo'}`,
])), 'Sin datos de salud.');

export const appointments = (r: Rec): HTMLElement => section('Citas', r.appointments.map((x) => {
  const consultation = x.consultationState === 'in_progress'
    ? 'Consulta en curso — visible solo para el médico asignado'
    : x.consultationState === 'incomplete'
      ? `Consulta incompleta${x.caseDeclaredBy ? `, declarada por ${say(DECLARED, x.caseDeclaredBy)}` : ''}${x.careProvided ? `; ${say(CARE, x.careProvided)}` : ''}${x.patientChoice ? `; eligió ${say(CHOICE, x.patientChoice)}` : ''}${x.caseState ? `; ${say(CASE, x.caseState)}` : ''}`
      : x.prescriptionFolio ? `Receta ${x.prescriptionFolio}` : null;
  return item(`${x.folio}: ${x.status}`, [`${when(x.startAt)}; ${x.doctor}; ${x.specialty}; ${formatMoney(x.price)}`, consultation]);
}), 'Sin citas.');

export const prescriptions = (r: Rec): HTMLElement => section('Recetas emitidas', r.prescriptions.map((p) => {
  const lines = r.prescriptionLines.filter((l) => l.prescriptionFolio === p.folio).map((l) => `${l.kind === 'medication' ? 'Medicamento' : 'Servicio'}: ${l.itemText} — ${l.instructions}`);
  return item(`${p.folio}, cita ${p.appointmentFolio}`, [
    `${when(p.issuedAt)}; ${p.doctor}${p.weightKg ? `; ${p.weightKg} kg` : ''}${p.heightCm ? `; ${p.heightCm} cm` : ''}`,
    p.diagnosis && `Diagnóstico: ${p.diagnosis}`, p.findings && `Hallazgos: ${p.findings}`, p.treatment && `Tratamiento: ${p.treatment}`,
    p.treatmentDuration && `Duración: ${p.treatmentDuration}`, p.notes && `Observaciones: ${p.notes}`, ...lines,
  ]);
}), 'Sin recetas emitidas.');

export const services = (r: Rec): HTMLElement => section('Servicios', r.services.map((s) => item(`${s.serviceName}, ${s.reservationFolio}`, [
  `${s.laboratory}; ${when(s.scheduledAt)}; ${s.quantity} × ${formatMoney(s.unitPrice)}; ${say(FULFILLMENT, s.fulfillment)}`, s.resultSummary && `Resultado: ${s.resultSummary}`,
])), 'Sin servicios.');

export const payments = (r: Rec): HTMLElement => section('Pagos y reembolsos en línea', r.payments.map((p) => item(`${PAY[p.kind]}: ${formatMoney(p.amount)}`, [
  `${p.reference}; ${when(p.occurredAt)}; ${say(PAY_STATE, p.status)}`,
])), 'Sin pagos.');

export const sales = (r: Rec): HTMLElement => section('Ventas en caja', r.sales.map((s) => item(`${s.folio}: ${formatMoney(s.total)}`, [
  `${when(s.soldAt)}; cajero ${s.cashierId}`,
])), 'Sin ventas.');
