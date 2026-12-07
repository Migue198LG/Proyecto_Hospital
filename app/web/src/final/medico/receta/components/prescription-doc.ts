// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// The prescription as a document: issue data, doctor, patient, clinical text, medications and services. It is final (D-120). xd
import type { PrescriptionView } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatTime } from '../../../../ui/format.js';
import { dateInSentence } from '../../comun/fechas.js';
import { listSection, textSection } from './section.js';

const fact = (label: string, value: string): HTMLElement =>
  el('div', {}, [el('dt', { class: 'text-sm text-ink-soft', text: label }), el('dd', { class: 'font-medium', text: value })]);

const measure = (value: number | null, unit: string): string => (value === null ? 'Sin registrar' : `${value} ${unit}`);

/** `doctorName` is the signed-in doctor, used only when the prescription carries no doctor name. xd */
export function prescriptionDoc(rx: PrescriptionView, doctorName: string): HTMLElement {
  const head = el('header', { class: 'flex flex-wrap justify-between gap-4 border-b border-line-soft pb-4' }, [
    el('div', {}, [
      el('p', { class: 'text-ink-soft', text: 'Hospital Callejas' }),
      el('h2', { class: 'text-xl font-semibold', text: `Receta ${rx.prescriptionFolio}`, attrs: { id: 'receta-titulo' } }),
      el('p', { class: 'text-ink-soft', text: `Emitida el ${dateInSentence(rx.issuedAt)}, ${formatTime(rx.issuedAt)}` }),
      el('p', { class: 'text-ink-soft', text: `Cita ${rx.appointmentFolio}` }),
    ]),
    el('div', {}, [
      el('p', { class: 'font-medium', text: rx.doctor || doctorName }),
      el('p', { class: 'text-ink-soft', text: rx.specialty }),
      el('p', { class: 'text-ink-soft', text: `Cédula ${rx.doctorLicense}` }),
    ]),
  ]);
  const patient = el('dl', { class: 'mt-4 grid gap-4 sm:grid-cols-2' }, [
    fact('Paciente', rx.patient),
    fact('Edad', `${rx.patientAgeYears} años`),
    fact('Peso', measure(rx.weightKg, 'kg')),
    fact('Estatura', measure(rx.heightM, 'm')),
  ]);
  const medications = rx.medications.map((m) => `${m.text}: ${m.instructions}`);
  const services = rx.services.map((s) => `${s.text}: ${s.indication}`);
  return el('article', { class: 'max-w-3xl', attrs: { 'aria-labelledby': 'receta-titulo' } }, [
    head,
    patient,
    ...(rx.findings ? [textSection('Hallazgos', rx.findings)] : []),
    textSection('Diagnóstico', rx.diagnosis),
    textSection('Tratamiento', rx.treatment),
    textSection('Duración del tratamiento', rx.treatmentDuration),
    listSection('Medicamentos', medications, 'Sin medicamentos.'),
    listSection('Servicios indicados', services, 'Sin servicios.'),
    textSection('Observaciones', rx.observations || 'Sin observaciones.'),
    el('p', { class: 'mt-6 text-sm text-ink-soft', text: 'Receta final: no admite correcciones ni agregados.' }),
  ]);
}
