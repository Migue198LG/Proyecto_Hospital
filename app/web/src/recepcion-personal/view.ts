// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Draws «Personal»: a choice of staff kind, the list and the link to register someone.
import type { StaffKind } from '../../../shared/contract.js';
import { heading, message, radios } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { LINK_ACTION } from '../ui/look-form.js';
import { PAGE_HEAD } from '../ui/look-frame.js';
import { unknownResult } from '../ui/unknown.js';
import { staffSection, type TableActions } from './components/staff-table.js';
import { state } from './state.js';

export interface ViewActions extends TableActions {
  onKind: (kind: StaffKind) => void;
}

const KINDS: [StaffKind, string][] = [['doctor', 'Médicos'], ['receptionist', 'Recepcionistas'], ['cashier', 'Cajeros'], ['technician', 'Técnicos']];

export function render(main: HTMLElement, a: ViewActions): void {
  const parts: HTMLElement[] = [
    el('div', { class: PAGE_HEAD }, [
      heading('Personal', 'Recepción registra al personal y activa o desactiva médicos y cajeros. Las cuentas de recepción las administra el administrador.', 'staff'),
      el('p', {}, [el('a', { class: LINK_ACTION, text: 'Registrar personal', attrs: { href: '/recepcion-alta.html' } })]),
    ]),
    radios<StaffKind>({ name: 'kind', legend: 'Tipo de personal', options: KINDS, selected: state.kind, layout: 'columns', onSelect: a.onKind }),
  ];
  if (state.unknown) parts.push(unknownResult('La lista ya se recargó: revise si el cambio quedó antes de intentarlo otra vez.'));
  if (state.done) parts.push(message('ok', state.done));
  main.replaceChildren(...parts, staffSection(a));
}
