// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// The prescriptions as a table: folio, patient with age, appointment and diagnosis, issue date and time, and the «Ver» and «Imprimir» links. xd
import type { DoctorPrescriptionListItem } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatDate, formatTime } from '../../../../ui/format.js';
import { LINK_ROW } from '../../../../ui/look-form.js';
import { T_ACT, T_ACTS, T_ID, T_MAIN, T_SUB, TABLE_PLAIN, TABLE_SCROLL, TD, TH, TR } from '../../../../ui/look-table.js';
import { link } from '../../comun/piezas.js';
import { prescriptionHref } from '../../comun/reglas.js';

// Every row has the same two link texts: the label names the prescription and still starts with the visible text. xd
const labeled = (a: HTMLAnchorElement, label: string): HTMLAnchorElement => {
  a.setAttribute('aria-label', label);
  return a;
};

function row(r: DoctorPrescriptionListItem): HTMLElement {
  const href = prescriptionHref(r.prescriptionFolio);
  return el('tr', { class: TR }, [
    el('td', { class: `${TD} ${T_ID}`, text: r.prescriptionFolio }),
    el('td', { class: TD }, [
      el('span', { class: T_MAIN, text: `${r.patient}, ${r.patientAgeYears} años` }),
      el('span', { class: T_SUB, text: `Cita ${r.appointmentFolio}` }),
      el('span', { class: T_SUB, text: `Diagnóstico: ${r.diagnosis}` }),
    ]),
    el('td', { class: TD, text: `${formatDate(r.issuedAt)}, ${formatTime(r.issuedAt)}` }),
    el('td', { class: `${TD} ${T_ACT}` }, [
      el('div', { class: T_ACTS }, [
        labeled(link('Ver receta', href, LINK_ROW), `Ver receta ${r.prescriptionFolio}`),
        labeled(link('Imprimir', `${href}&imprimir=1`, LINK_ROW), `Imprimir receta ${r.prescriptionFolio}`),
      ]),
    ]),
  ]);
}

export function prescriptionTable(items: DoctorPrescriptionListItem[]): HTMLElement {
  const heads = ['Folio', 'Paciente', 'Emitida'].map((text) => el('th', { class: TH, text, attrs: { scope: 'col' } }));
  heads.push(el('th', { class: TH, attrs: { scope: 'col' } }, [el('span', { class: 'sr-only', text: 'Acciones' })]));
  return el('div', { class: TABLE_SCROLL, attrs: { role: 'region', tabindex: '0', 'aria-label': 'Recetas emitidas' } }, [
    el('table', { class: TABLE_PLAIN }, [el('thead', {}, [el('tr', {}, heads)]), el('tbody', {}, items.map(row))]),
  ]);
}
