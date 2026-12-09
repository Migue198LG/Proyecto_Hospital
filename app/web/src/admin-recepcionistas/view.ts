// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// Draws «Recepcionistas»: what the administrator may do, the accounts and the creation form.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { emptyLine } from '../ui/list-row.js';
import { PAGE_HEAD } from '../ui/look-frame.js';
import { SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { unknownResult } from '../ui/unknown.js';
import { accountTable, type RowActions } from './components/account-row.js';
import { newForm, type FormActions } from './components/new-form.js';
import { state } from './state.js';

export interface ViewActions extends RowActions, FormActions {
  onOpen: () => void;
  onRetry: () => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Recepcionistas', 'Administración solo crea, desactiva y reactiva cuentas de recepción. Las demás cuentas las maneja recepción y nadie cambia roles.', 'staff');
  intro.classList.add('max-w-[62ch]');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando cuentas…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.error), button('Reintentar', a.onRetry)); return; }
  const head = el('div', { class: PAGE_HEAD }, state.creating ? [intro] : [intro, button('Nueva cuenta de recepción', a.onOpen)]);
  const parts: HTMLElement[] = [head];
  if (state.unknown) parts.push(unknownResult(state.unknown));
  if (state.done) parts.push(message('ok', state.done));
  if (state.creating) parts.push(newForm(a));
  parts.push(el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: 'Cuentas', attrs: { id: 'cuentas-titulo' } }),
    state.accounts.length ? accountTable(state.accounts, a) : emptyLine('Aún no hay cuentas de recepción.', 'users'),
  ]));
  main.replaceChildren(...parts);
}
