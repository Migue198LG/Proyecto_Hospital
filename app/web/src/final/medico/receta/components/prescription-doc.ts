// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// The prescription as a document: issue data, doctor, patient, clinical text, medications and services. It is final (D-120). xd
import type { PrescriptionView } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatTime } from '../../../../ui/format.js';
import { dateInSentence } from '../../comun/fechas.js';
import { ROWS } from '../../../../ui/look-list.js';
import { listRow, textRow } from './section.js';

const measure = (value: number | null, unit: string): string => (value === null ? 'Sin registrar' : `${value} ${unit}`);

/** `doctorName` is the signed-in doctor, used only when the prescription carries no doctor name. xd */
export function prescriptionDoc(rx: PrescriptionView, doctorName: string): HTMLElement {
  const head = el('header', { class: 'flex flex-wrap items-baseline justify-between gap-x-5 gap-y-1.5 border-b-2 border-ink pb-2.5' }, [
    el('p', { class: 'text-xl font-semibold', text: 'Hospital Callejas' }),
    el('h2', { class: 'text-base font-medium text-ink-soft', text: `Receta ${rx.prescriptionFolio}`, attrs: { id: 'receta-titulo' } }),
  ]);
  const issuer = el('div', { class: 'flex flex-col text-base' }, [
    el('p', { class: 'font-medium', text: rx.doctor || doctorName }),
    el('p', { class: 'text-ink-soft', text: rx.specialty }),
    el('p', { class: 'text-ink-soft', text: `Cédula profesional ${rx.doctorLicense}` }),
    el('p', { class: 'text-ink-soft', text: `Emitida el ${dateInSentence(rx.issuedAt)}, ${formatTime(rx.issuedAt)}` }),
    el('p', { class: 'text-ink-soft', text: `Cita ${rx.appointmentFolio}` }),
  ]);
  const medications = rx.medications.map((m) => `${m.text}: ${m.instructions}`);
  const services = rx.services.map((s) => `${s.text}: ${s.indication}`);
  const rows = el('dl', { class: `${ROWS} max-w-195` }, [
    textRow('Paciente', rx.patient),
    textRow('Edad', `${rx.patientAgeYears} años`),
    textRow('Peso', measure(rx.weightKg, 'kg')),
    textRow('Estatura', measure(rx.heightM, 'm')),
    ...(rx.findings ? [textRow('Hallazgos', rx.findings)] : []),
    textRow('Diagnóstico', rx.diagnosis),
    textRow('Tratamiento', rx.treatment),
    textRow('Duración del tratamiento', rx.treatmentDuration),
    listRow('Medicamentos', medications, 'Sin medicamentos.'),
    listRow('Servicios', services, 'Sin servicios.'),
    textRow('Observaciones', rx.observations || 'Sin observaciones.'),
  ]);
  return el('article', { class: 'flex max-w-195 flex-col gap-2.5', attrs: { 'aria-labelledby': 'receta-titulo' } }, [head, issuer, rows]);
}
