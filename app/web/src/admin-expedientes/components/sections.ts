// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// The sections of a patient's record. A consultation in progress shows no content, and an incomplete one only its case (D-30; D-42).
import type { PatientRecord } from '../../../../shared/contract.js';
import { message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatBirthDate, formatDate, formatMoney, formatTime } from '../../ui/format.js';

type Appointment = PatientRecord['appointments'][number];

const when = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;
const HEALTH = { allergy: 'Alergia', condition: 'Condición', measurement: 'Medida' };
// Payment states may come as codes; the screen says them in Spanish and leaves any other text as it came.
const PAY_STATE: Record<string, string> = { paid: 'pagado', issued: 'emitido', expired: 'vencido', canceled: 'cancelado', refunded: 'reembolsado', pending: 'pendiente', approved: 'aprobado' };
const PAYMENT = { consultation_payment: 'Pago de consulta', service_payment: 'Pago de servicio', refund: 'Reembolso' };

function section(title: string, items: HTMLElement[], empty: string): HTMLElement {
  return el('section', { class: 'flex flex-col gap-2' }, [
    el('h2', { class: 'text-xl font-semibold', text: title }),
    items.length ? el('ul', {}, items) : message('empty', empty),
  ]);
}

function item(title: string, lines: string[]): HTMLElement {
  return el('li', { class: 'border-b border-line-soft py-2' }, [
    el('p', { class: 'font-medium', text: title }),
    ...lines.filter(Boolean).map((t) => el('p', { class: 'text-sm text-ink-soft', text: t })),
  ]);
}

function consultation(a: Appointment): string {
  if (a.consultationState === 'in_progress') return 'Consulta en curso — visible solo para el médico asignado';
  if (a.consultationState === 'incomplete') {
    return ['Consulta incompleta', a.caseDeclaredBy ? `declarada por ${a.caseDeclaredBy}` : '', a.careProvided ? `atención: ${a.careProvided}` : '',
      a.patientChoice ? `elección: ${a.patientChoice}` : '', a.caseState ? `caso: ${a.caseState}` : ''].filter(Boolean).join(' · ');
  }
  return a.prescriptionFolio ? `Receta ${a.prescriptionFolio}` : '';
}

export function header(r: PatientRecord): HTMLElement {
  const h = r.header;
  return el('section', { class: 'flex flex-col gap-1' }, [
    el('h2', { class: 'text-xl font-semibold', text: `${h.fullName} · paciente ${h.patientId}` }),
    el('p', { text: `Nacimiento ${formatBirthDate(h.birthDate)} (${h.age} años)${h.gender ? ` · ${h.gender}` : ''}${h.bloodType ? ` · sangre ${h.bloodType}` : ''}` }),
    el('p', { class: 'text-sm text-ink-soft', text: [h.email, h.phone, h.hasAccount ? 'con cuenta' : 'sin cuenta', h.active ? 'activo' : 'desactivado'].filter(Boolean).join(' · ') }),
  ]);
}

export function recordSections(r: PatientRecord): HTMLElement[] {
  const lines = (folio: string): string[] => r.prescriptionLines.filter((l) => l.prescriptionFolio === folio)
    .map((l) => `${l.kind === 'medication' ? 'Medicamento' : 'Servicio'}: ${l.itemText} — ${l.instructions}`);
  return [
    section('Salud', r.health.map((x) => item(`${HEALTH[x.kind]}: ${x.description}`, [`${x.source} · ${when(x.recordedAt)}${x.active ? '' : ' · inactiva'}`])),
      'Sin datos de salud.'),
    section('Citas', r.appointments.map((a) => item(`${a.folio} · ${a.specialty} · ${a.status}`, [`${when(a.startAt)} · ${a.doctor} · ${formatMoney(a.price)}`, consultation(a)])),
      'Sin citas.'),
    section('Recetas', r.prescriptions.map((p) => item(`${p.folio} · cita ${p.appointmentFolio}`, [
      `${when(p.issuedAt)} · ${p.doctor}${p.weightKg ? ` · ${p.weightKg} kg` : ''}${p.heightCm ? ` · ${p.heightCm} cm` : ''}`,
      p.findings ? `Hallazgos: ${p.findings}` : '', p.diagnosis ? `Diagnóstico: ${p.diagnosis}` : '',
      p.treatment ? `Tratamiento: ${p.treatment}${p.treatmentDuration ? ` (${p.treatmentDuration})` : ''}` : '', p.notes ? `Notas: ${p.notes}` : '',
      ...lines(p.folio),
    ])), 'Sin recetas emitidas.'),
    section('Servicios', r.services.map((s) => item(`${s.reservationFolio} · ${s.serviceName}`, [
      `${s.laboratory} · ${when(s.scheduledAt)} · ${s.fulfillment} · ${formatMoney(s.unitPrice * s.quantity)}`, s.resultSummary ? `Resultado: ${s.resultSummary}` : '',
    ])), 'Sin servicios.'),
    section('Pagos y reembolsos', r.payments.map((p) => item(`${PAYMENT[p.kind]} · ${formatMoney(p.amount)}`, [`${p.reference} · ${when(p.occurredAt)} · ${PAY_STATE[p.status] ?? p.status}`])),
      'Sin pagos.'),
    section('Compras en caja', r.sales.map((s) => item(`${s.folio} · ${formatMoney(s.total)}`, [`${when(s.soldAt)} · cajero ${s.cashierId}`])), 'Sin compras en caja.'),
  ];
}
