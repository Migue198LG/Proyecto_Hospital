// Owner: team front-staff (Médico). Other teams change this file only through a reviewed PR. xd
// Table of the doctor's appointments for one day. xd
import type { DoctorAgendaItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatTime } from '../../ui/format.js';

const HEADERS = ['Horario', 'Paciente', 'Folio', 'Estado', 'Consultorio'];

function row(item: DoctorAgendaItem): HTMLElement {
  const cells = [
    `${formatTime(item.startAt)} a ${formatTime(item.endAt)}`,
    item.patient,
    item.folio,
    item.status,
    item.room ?? 'Sin consultorio',
  ];
  return el('tr', { class: 'border-t border-line-soft' }, cells.map((text) => el('td', { class: 'px-3 py-2 align-top', text })));
}

export function createAgendaTable(items: DoctorAgendaItem[]): HTMLElement {
  const head = el('tr', {}, HEADERS.map((text) => el('th', { class: 'px-3 py-2 text-left font-semibold', text, attrs: { scope: 'col' } })));
  return el('div', { class: 'mt-4 overflow-x-auto rounded border-2 border-line-soft' }, [
    el('table', { class: 'w-full min-w-[40rem] text-left' }, [
      el('caption', { class: 'sr-only', text: 'Citas del médico en la fecha elegida' }),
      el('thead', { class: 'bg-mint-bg' }, [head]),
      el('tbody', {}, items.map(row)),
    ]),
  ]);
}
