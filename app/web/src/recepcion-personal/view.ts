// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Draws «Personal»: a choice of staff kind, the list and the link to register someone.
import type { StaffKind } from '../../../shared/contract.js';
import { button, heading, message, radios } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { LINK_ACTION } from '../ui/look-form.js';
import { ROWS, SECTION } from '../ui/look-list.js';
import { unknownResult } from '../ui/unknown.js';
import { staffRow, type RowActions } from './components/staff-row.js';
import { state } from './state.js';

export interface ViewActions extends Omit<RowActions, 'onStart'> {
  onKind: (kind: StaffKind) => void;
  onStart: (employeeId: number, active: boolean) => void;
  onRetry: () => void;
}

const KINDS: [StaffKind, string][] = [['doctor', 'Médicos'], ['receptionist', 'Recepcionistas'], ['cashier', 'Cajeros'], ['technician', 'Técnicos']];

function list(a: ViewActions): HTMLElement {
  if (state.status === 'loading') return message('loading', 'Cargando al personal…');
  if (state.status === 'failed') return el('div', { class: 'flex flex-col gap-3.5' }, [message('error', state.error), button('Reintentar', a.onRetry)]);
  if (!state.items.length) return message('empty', 'No hay personal registrado de este tipo.');
  return el('ul', { class: ROWS }, state.items.map((x) => {
    const c = state.change?.employeeId === x.employeeId ? state.change : undefined;
    return staffRow(x, c, { ...a, onStart: () => a.onStart(x.employeeId, !x.active) });
  }));
}

export function render(main: HTMLElement, a: ViewActions): void {
  const parts: HTMLElement[] = [
    heading('Personal', 'Recepción registra al personal y activa o desactiva médicos y cajeros. Las cuentas de recepción las administra el administrador.', 'staff'),
    el('p', {}, [el('a', { class: LINK_ACTION, text: 'Registrar personal', attrs: { href: '/recepcion-alta.html' } })]),
    el('div', { class: 'max-w-md' }, [radios<StaffKind>({ name: 'kind', legend: 'Tipo de personal', options: KINDS, selected: state.kind, onSelect: a.onKind })]),
  ];
  if (state.unknown) parts.push(unknownResult('La lista ya se recargó: revise si el cambio quedó antes de intentarlo otra vez.'));
  if (state.done) parts.push(message('ok', state.done));
  main.replaceChildren(...parts, el('section', { class: SECTION }, [list(a)]));
}
