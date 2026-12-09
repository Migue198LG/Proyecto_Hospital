// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// One receptionist account: identifier (never reused), state and dates; deactivating or reactivating asks for a reason.
import type { ReceptionistAccountItem } from '../../../../shared/contract.js';
import { button, field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate } from '../../ui/format.js';
import { linkButton, listRow } from '../../ui/list-row.js';
import { ACTS, EMPTY, EMPTY_LINE, INLINE_PANEL, statusChip } from '../../ui/look-list.js';
import { state, type Change } from '../state.js';

export interface RowActions {
  onStart: (a: ReceptionistAccountItem) => void;
  onConfirm: () => void;
  onCancel: () => void;
}

function changeForm(c: Change, a: RowActions): HTMLElement {
  const verb = c.account.isActive ? 'Desactivar' : 'Reactivar';
  const send = button(c.sending ? 'Guardando…' : `${verb} cuenta`, a.onConfirm);
  send.disabled = c.sending;
  const parts: HTMLElement[] = [
    el('p', { text: c.account.isActive
      ? 'La persona ya no podrá entrar. Su identificador se conserva y no se reutiliza.'
      : 'La persona vuelve a entrar con el mismo identificador.' }),
    field({ id: 'reason', label: 'Motivo (obligatorio)', value: c.reason, error: c.error, onInput: (v) => { c.reason = v; } }),
  ];
  parts.push(el('div', { class: ACTS }, [send, button('Cancelar', a.onCancel, false)]));
  return el('div', { class: `${INLINE_PANEL} max-w-xl` }, parts);
}

export function accountRow(x: ReceptionistAccountItem, a: RowActions): HTMLElement {
  const c = state.change?.account.accountId === x.accountId ? state.change : undefined;
  const dates = [`Alta ${formatDate(x.createdAt)}`, x.deactivatedAt ? `desactivada ${formatDate(x.deactivatedAt)}` : '', x.reactivatedAt ? `reactivada ${formatDate(x.reactivatedAt)}` : '']
    .filter(Boolean).join(', ');
  const chip = statusChip(x.isActive ? 'Activa' : 'Desactivada', x.isActive ? 'done' : 'soft');
  const end: Node[] = c ? [chip] : [chip, linkButton(x.isActive ? `Desactivar ${x.identifier}` : `Reactivar ${x.identifier}`, () => a.onStart(x))];
  const row = listRow(`${x.name} (${x.identifier})`, [dates], end, c ? changeForm(c, a) : undefined);
  row.id = `cuenta-${x.accountId}`;
  return row;
}

export const emptyAccounts = (): HTMLElement => el('div', { class: EMPTY }, [el('p', { class: EMPTY_LINE, text: 'Aún no hay cuentas de recepción.' })]); // Empty line; becomes emptyLine() from ui/ when it exists xd
