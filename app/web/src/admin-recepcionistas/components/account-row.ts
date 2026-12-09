// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// The receptionist accounts as the canvas table: identifier (never reused), state and dates, and the action that opens the change dialog. xd
import type { ReceptionistAccountItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate } from '../../ui/format.js';
import { linkButton } from '../../ui/list-row.js';
import { statusChip } from '../../ui/look-list.js';
import { TABLE_SCROLL, TABLE_PLAIN, TH, TD, TR, T_MAIN, T_SUB, T_ACT, T_ID } from '../../ui/look-table.js';

export interface RowActions {
  onStart: (a: ReceptionistAccountItem) => void;
}

export function accountRow(x: ReceptionistAccountItem, a: RowActions): HTMLTableRowElement {
  const dates = [`Alta ${formatDate(x.createdAt)}`, x.deactivatedAt ? `desactivada ${formatDate(x.deactivatedAt)}` : '', x.reactivatedAt ? `reactivada ${formatDate(x.reactivatedAt)}` : '']
    .filter(Boolean).join(', ');
  const chip = statusChip(x.isActive ? 'Activa' : 'Desactivada', x.isActive ? 'done' : 'soft');
  return el('tr', { class: TR, attrs: { id: `cuenta-${x.accountId}` } }, [
    el('td', { class: TD }, [el('span', { class: T_MAIN, text: x.name })]),
    el('td', { class: `${TD} ${T_ID}`, text: x.identifier }),
    el('td', { class: TD }, [chip, el('span', { class: `${T_SUB} mt-1`, text: dates })]),
    el('td', { class: `${TD} ${T_ACT}` }, [linkButton(x.isActive ? `Desactivar ${x.identifier}` : `Reactivar ${x.identifier}`, () => a.onStart(x))]),
  ]);
}

export function accountTable(accounts: ReceptionistAccountItem[], a: RowActions): HTMLElement {
  const head = el('tr', {}, [
    el('th', { class: TH, text: 'Persona', attrs: { scope: 'col' } }),
    el('th', { class: TH, text: 'Identificador institucional', attrs: { scope: 'col' } }),
    el('th', { class: TH, text: 'Estado', attrs: { scope: 'col' } }),
    el('th', { class: TH, attrs: { scope: 'col' } }, [el('span', { class: 'sr-only', text: 'Acciones' })]),
  ]);
  return el('div', { class: TABLE_SCROLL, attrs: { role: 'region', tabindex: '0', 'aria-labelledby': 'cuentas-titulo' } }, [
    el('table', { class: TABLE_PLAIN }, [el('thead', {}, [head]), el('tbody', {}, accounts.map((x) => accountRow(x, a)))]),
  ]);
}
