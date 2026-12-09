// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// The prescriptions as list rows: folio and appointment, issue date and time, patient with age, diagnosis, and the «Ver» and «Imprimir» links. xd
import type { DoctorPrescriptionListItem } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatDate, formatTime } from '../../../../ui/format.js';
import { LINK_ROW } from '../../../../ui/look-form.js';
import { link } from '../../comun/piezas.js';
import { prescriptionHref } from '../../comun/reglas.js';

// Every row has the same two link texts: the label names the prescription and still starts with the visible text. xd
const labeled = (a: HTMLAnchorElement, label: string): HTMLAnchorElement => {
  a.setAttribute('aria-label', label);
  return a;
};

const soft = (text: string): HTMLElement => el('p', { class: 'text-sm text-ink-soft', text });

function row(r: DoctorPrescriptionListItem): HTMLElement {
  const href = prescriptionHref(r.prescriptionFolio);
  return el('li', { class: 'flex flex-col gap-3 border-b border-line-soft py-3 sm:flex-row sm:items-start sm:justify-between' }, [
    el('div', { class: 'min-w-0 flex-1' }, [
      el('p', { class: 'font-medium', text: `Receta ${r.prescriptionFolio}` }),
      soft(`Cita ${r.appointmentFolio}`),
      soft(`${formatDate(r.issuedAt)}, ${formatTime(r.issuedAt)}`),
      el('p', { text: `${r.patient}, ${r.patientAgeYears} años` }),
      soft(`Diagnóstico: ${r.diagnosis}`),
    ]),
    el('div', { class: 'flex gap-4' }, [
      labeled(link('Ver', href, LINK_ROW), `Ver receta ${r.prescriptionFolio}`),
      labeled(link('Imprimir', `${href}&imprimir=1`, LINK_ROW), `Imprimir receta ${r.prescriptionFolio}`),
    ]),
  ]);
}

export const prescriptionList = (items: DoctorPrescriptionListItem[]): HTMLElement => el('ul', { attrs: { 'aria-label': 'Recetas emitidas' } }, items.map(row));
