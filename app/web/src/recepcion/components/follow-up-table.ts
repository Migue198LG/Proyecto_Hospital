// Owner: team front-staff (Recepción). Other teams change this file only through a reviewed PR. xd
// Table of appointments that reception must follow up. xd
import type { ReceptionFollowUpItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';

const HEADERS = ['Seguimiento', 'Folio', 'Paciente', 'Médico', 'Consultorio', 'Fecha y hora', 'Tiempo transcurrido'];

// Turns elapsed minutes into a short Spanish duration xd
function elapsed(minutes: number): string {
  if (minutes < 60) return `${minutes} min`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `${hours} h ${minutes % 60} min`;
  const days = Math.floor(hours / 24);
  return days === 1 ? `1 día ${hours % 24} h` : `${days} días ${hours % 24} h`;
}

function row(item: ReceptionFollowUpItem): HTMLElement {
  const cells = [
    item.kind,
    item.folio,
    item.patient,
    item.doctor,
    item.room ?? 'Sin consultorio',
    `${formatDate(item.startAt)}, ${formatTime(item.startAt)}`,
    elapsed(item.minutesElapsed),
  ];
  return el('tr', { class: 'border-t border-line-soft' }, cells.map((text) => el('td', { class: 'px-3 py-2 align-top', text })));
}

export function createFollowUpTable(items: ReceptionFollowUpItem[]): HTMLElement {
  const head = el('tr', {}, HEADERS.map((text) => el('th', { class: 'px-3 py-2 text-left font-semibold', text, attrs: { scope: 'col' } })));
  return el('div', { class: 'mt-4 overflow-x-auto rounded border-2 border-line-soft' }, [
    el('table', { class: 'w-full min-w-[56rem] text-left' }, [
      el('caption', { class: 'sr-only', text: 'Citas que requieren seguimiento de recepción' }),
      el('thead', { class: 'bg-mint-bg' }, [head]),
      el('tbody', {}, items.map(row)),
    ]),
  ]);
}
