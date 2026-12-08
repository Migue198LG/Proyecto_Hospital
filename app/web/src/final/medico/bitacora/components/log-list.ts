// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// The log rows with the rubric columns: when the status changed, appointment folio and date, new status, doctor and specialty, cost, patient
// and diagnosis; the diagnosis only on this doctor's own appointments, «—» on the rest (D-114). xd
import type { DoctorPatientLogItem } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatDateTime, formatMoney } from '../../../../ui/format.js';

const soft = (text: string): HTMLElement => el('p', { class: 'text-sm text-ink-soft', text });

function row(r: DoctorPatientLogItem): HTMLElement {
  return el('li', { class: 'flex flex-col gap-1 border-b border-line-soft py-3' }, [
    el('p', { class: 'font-medium', text: `${r.status} · ${formatDateTime(r.loggedAt)}` }),
    soft(`Cita ${r.folio}, ${formatDateTime(r.appointmentAt)}`),
    el('p', { text: `${r.patient}` }),
    soft(`${r.doctor}, ${r.specialty}. Costo ${formatMoney(r.cost)}.`),
    soft(`Diagnóstico: ${r.diagnosis ?? '—'}`),
  ]);
}

export const logList = (items: DoctorPatientLogItem[]): HTMLElement =>
  el('ul', { attrs: { 'aria-label': 'Movimientos de las citas' } }, items.map(row));
