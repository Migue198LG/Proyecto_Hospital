// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// The log as a table with the rubric columns: movement and its date, appointment folio and date, status, doctor, specialty, cost, patient and
// diagnosis; the diagnosis only on this doctor's own appointments, «—» on the rest (D-114). xd
import type { DoctorPatientLogItem } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatDateTime, formatMoney } from '../../../../ui/format.js';
import { T_ID, T_NUM, TABLE_PLAIN, TABLE_SCROLL, TD, TH, TR } from '../../../../ui/look-table.js';

const HEADS = ['Movimiento', 'Fecha del movimiento', 'Folio', 'Fecha de la cita', 'Estado', 'Médico', 'Especialidad', 'Costo', 'Paciente', 'Diagnóstico'];

const cell = (text: string, extra = ''): HTMLElement => el('td', { class: `${TD} ${extra}`.trim(), text });

function row(r: DoctorPatientLogItem): HTMLElement {
  return el('tr', { class: TR }, [
    cell(String(r.logId)),
    cell(formatDateTime(r.loggedAt)),
    cell(r.folio, T_ID),
    cell(formatDateTime(r.appointmentAt)),
    cell(r.status),
    cell(r.doctor),
    cell(r.specialty),
    cell(formatMoney(r.cost), T_NUM),
    cell(r.patient),
    cell(r.diagnosis ?? '—', r.diagnosis === null ? 'text-ink-soft' : ''),
  ]);
}

export function logList(items: DoctorPatientLogItem[]): HTMLElement {
  const heads = HEADS.map((text) => el('th', { class: text === 'Costo' ? `${TH} ${T_NUM}` : TH, text, attrs: { scope: 'col' } }));
  return el('div', { class: TABLE_SCROLL, attrs: { role: 'region', tabindex: '0', 'aria-label': 'Movimientos de las citas' } }, [
    el('table', { class: TABLE_PLAIN }, [el('thead', {}, [el('tr', {}, heads)]), el('tbody', {}, items.map(row))]),
  ]);
}
