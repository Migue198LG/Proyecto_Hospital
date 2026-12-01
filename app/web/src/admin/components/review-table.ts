// Owner: team admin-caja (UI-A08). Other teams change this file only through a reviewed PR. xd
// Table of the items waiting for the administrator. xd
import type { AdminReviewItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';

const HEADERS = ['Tipo', 'Fecha', 'Descripción', 'Ocurrencias', 'Estado'];
const CELL = 'border-b border-line-soft px-3 py-3 align-top';

// Spanish labels for the status codes stored in the database xd
const STATUS_LABELS: Record<string, string> = {
  pending: 'Pendiente',
  open: 'Abierta',
  repetido: 'Repetido',
  approved: 'Aprobada',
  rejected: 'Rechazada',
  closed: 'Cerrada',
};

function statusLabel(status: string): string {
  return STATUS_LABELS[status] ?? status;
}

function renderRow(item: AdminReviewItem): HTMLElement {
  return el('tr', {}, [
    el('td', { class: CELL, text: item.kind }),
    el('td', { class: `${CELL} whitespace-nowrap`, text: `${formatDate(item.date)}, ${formatTime(item.date)}` }),
    el('td', { class: CELL, text: item.description }),
    el('td', { class: `${CELL} text-right`, text: String(item.occurrences) }),
    el('td', { class: CELL, text: statusLabel(item.status) }),
  ]);
}

export function renderReviewTable(items: AdminReviewItem[]): HTMLElement {
  const head = el('tr', {}, HEADERS.map((name) =>
    el('th', { class: 'border-b-2 border-line px-3 py-2 text-left font-medium', text: name, attrs: { scope: 'col' } }),
  ));
  const table = el('table', { class: 'w-full min-w-[40rem] border-collapse text-base' }, [
    el('caption', { class: 'sr-only', text: 'Elementos pendientes de revisión del administrador' }),
    el('thead', {}, [head]),
    el('tbody', {}, items.map(renderRow)),
  ]);
  return el('div', { class: 'overflow-x-auto' }, [table]);
}
