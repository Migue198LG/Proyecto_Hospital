// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// One staff member with the deactivate or reactivate action, which asks for a reason.
import type { StaffListItem } from '../../../../shared/contract.js';
import { button, field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { linkButton, listRow } from '../../ui/list-row.js';
import { ACTS, INLINE_PANEL, statusChip } from '../../ui/look-list.js';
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

export function staffRow(x: StaffListItem, c: Change | undefined, a: RowActions): HTMLElement {
  const lines = [[x.identifier, x.employeeNumber].filter(Boolean).join(', ')];
  if (x.specialty) lines.push(`${x.specialty}${x.professionalLicense ? `, cédula ${x.professionalLicense}` : ''}${x.attendsMinors ? ', atiende menores' : ''}`);
  if (x.laboratory) lines.push(x.laboratory);
  const end: Node[] = [statusChip(x.active ? 'Activo' : 'Inactivo', x.active ? 'done' : 'soft')];
  if (canToggle(x) && !c) end.push(linkButton(x.active ? 'Desactivar' : 'Reactivar', a.onStart));
  return listRow(x.fullName, lines, end, c ? changeForm(c, a) : undefined);
}
