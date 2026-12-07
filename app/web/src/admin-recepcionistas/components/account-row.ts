// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// One receptionist account: identifier (never reused), state and dates; deactivating or reactivating asks for a reason.
import type { ReceptionistAccountItem } from '../../../../shared/contract.js';
import { button, field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate } from '../../ui/format.js';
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
  parts.push(el('div', { class: 'flex flex-wrap gap-3' }, [send, button('Cancelar', a.onCancel, false)]));
  return el('div', { class: 'mt-3 flex max-w-xl flex-col gap-3 rounded-md border border-line p-4' }, parts);
}

export function accountRow(x: ReceptionistAccountItem, a: RowActions): HTMLElement {
  const c = state.change?.account.accountId === x.accountId ? state.change : undefined;
  const dates = [`Alta ${formatDate(x.createdAt)}`, x.deactivatedAt ? `desactivada ${formatDate(x.deactivatedAt)}` : '', x.reactivatedAt ? `reactivada ${formatDate(x.reactivatedAt)}` : '']
    .filter(Boolean).join(' · ');
  const top = el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [
    el('div', { class: 'min-w-0' }, [
      el('p', { class: 'font-medium', text: `${x.name} · ${x.identifier}` }),
      el('p', { class: `text-sm ${x.isActive ? 'text-mint' : 'text-error'}`, text: x.isActive ? 'Activa' : 'Desactivada' }),
      el('p', { class: 'text-sm text-ink-soft', text: dates }),
    ]),
    ...(c ? [] : [button(x.isActive ? `Desactivar ${x.identifier}` : `Reactivar ${x.identifier}`, () => a.onStart(x), false)]),
  ]);
  return el('li', { class: 'border-b border-line-soft py-3', attrs: { id: `cuenta-${x.accountId}` } }, c ? [top, changeForm(c, a)] : [top]);
}

export const emptyAccounts = (): HTMLElement => message('empty', 'Aún no hay cuentas de recepción.');
