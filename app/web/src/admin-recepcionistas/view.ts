// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// Draws «Recepcionistas»: what the administrator may do, the accounts and the creation form.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { ROWS, SECTION } from '../ui/look-list.js';
import { unknownResult } from '../ui/unknown.js';
import { accountRow, emptyAccounts, type RowActions } from './components/account-row.js';
import { newForm, type FormActions } from './components/new-form.js';
import { state } from './state.js';

// Section title of 22 px; becomes SECTION_TITLE from ui/ when it exists xd
const SECTION_TITLE = 'text-2xl font-semibold';

export interface ViewActions extends RowActions, FormActions {
  onOpen: () => void;
  onRetry: () => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Recepcionistas', 'Administración solo crea, desactiva y reactiva cuentas de recepción. Las demás cuentas las maneja recepción y nadie cambia roles.', 'staff');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando cuentas…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.error), button('Reintentar', a.onRetry)); return; }
  const parts: HTMLElement[] = [intro];
  if (state.unknown) parts.push(unknownResult(state.unknown));
  if (state.done) parts.push(message('ok', state.done));
  parts.push(state.creating ? newForm(a) : el('div', {}, [button('Nueva cuenta de recepción', a.onOpen)]));
  parts.push(el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: 'Cuentas' }),
    state.accounts.length ? el('ul', { class: ROWS }, state.accounts.map((x) => accountRow(x, a))) : emptyAccounts(),
  ]));
  main.replaceChildren(...parts);
}
