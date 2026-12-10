// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// One staff member with the deactivate or reactivate action, which asks for a reason.
import type { StaffListItem } from '../../../../shared/contract.js';
import { button, field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { linkButton } from '../../ui/list-row.js';
import { ACTS, INLINE_PANEL, statusChip } from '../../ui/look-list.js';
import { ROW_TH, T_ACT, T_ACTS, T_ID, T_MAIN, T_SUB, TD, TR } from '../../ui/look-table.js';
import { canToggle, type Change } from '../state.js';

export interface RowActions {
  onStart: () => void;
  onReason: (value: string) => void;
  onConfirm: () => void;
  onCancel: () => void;
}

// The appointments that block the deactivation, so reception knows which ones to resolve first (D-126) xd
function blockers(folios: string[]): HTMLElement[] {
  if (!folios.length) return [];
  return [
    el('p', { class: 'text-sm font-medium', text: folios.length === 1 ? 'Cita que impide la baja:' : 'Citas que impiden la baja:' }),
    el('ul', { class: 'list-disc pl-6 text-sm' }, folios.map((f) => el('li', { text: f }))),
  ];
}

function changeForm(c: Change, a: RowActions): HTMLElement {
  const send = button(c.sending ? 'Guardando…' : c.active ? 'Confirmar reactivación' : 'Confirmar desactivación', a.onConfirm);
  send.disabled = c.sending;
  return el('div', { class: INLINE_PANEL }, [
    field({ id: 'reason', label: 'Motivo (obligatorio)', value: c.reason, error: c.error || undefined, onInput: a.onReason }),
    ...(c.serverError ? [message('error', c.serverError)] : []),
    ...blockers(c.folios),
    el('div', { class: ACTS }, [send, button('Cancelar', a.onCancel, false)]),
  ]);
}

export function staffRows(x: StaffListItem, c: Change | undefined, a: RowActions, cols: number, tech: boolean): HTMLTableRowElement[] {
  const sub: HTMLElement[] = [];
  if (x.specialty) sub.push(el('span', { class: T_SUB, text: `${x.specialty}${x.professionalLicense ? `, cédula ${x.professionalLicense}` : ''}${x.attendsMinors ? ', atiende menores' : ''}` }));
  if (tech && x.employeeNumber) sub.push(el('span', { class: T_SUB, text: x.employeeNumber }));
  if (!tech && x.laboratory) sub.push(el('span', { class: T_SUB, text: x.laboratory }));
  const cells: HTMLElement[] = [el('th', { class: ROW_TH, attrs: { scope: 'row' } }, [el('span', { class: T_MAIN, text: x.fullName }), ...sub])];
  if (tech) cells.push(el('td', { class: TD, text: x.laboratory ?? '' }));
  else cells.push(el('td', { class: TD }, [el('span', { class: `${T_MAIN} ${T_ID}`, text: x.identifier ?? '' }), el('span', { class: T_SUB, text: x.employeeNumber })]));
  cells.push(el('td', { class: TD }, [statusChip(x.active ? 'Activo' : 'Inactivo', x.active ? 'done' : 'soft')]));
  cells.push(el('td', { class: `${TD} ${T_ACT}` }, canToggle(x) && !c ? [el('div', { class: T_ACTS }, [linkButton(x.active ? 'Desactivar' : 'Reactivar', a.onStart)])] : []));
  const rows = [el('tr', { class: TR }, cells)];
  if (c) rows.push(el('tr', {}, [el('td', { class: 'border-b border-line-soft pb-4', attrs: { colspan: String(cols) } }, [el('div', { class: 'sticky left-0 max-w-[min(40rem,calc(100vw-2rem))]' }, [changeForm(c, a)])])]));
  return rows;
}
