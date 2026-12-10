// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Draws «Mis menores»: the linked minors and the add form. xd
import { COLS, FORM, TOP } from '../paciente-comun/look.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { hospitalDay } from '../ui/format.js';
import { icon } from '../ui/icon.js';
import { EMPTY, EMPTY_LINE, EMPTY_TITLE, ROWS, SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
import { noticeOk } from '../paciente-comun/look-servicios.js';
import { addSection, type AddActions } from './components/add-form.js';
import { minorRow, type RowActions } from './components/minor-row.js';
import { state } from './state.js';

export interface ViewActions extends AddActions, RowActions {
  onRetry: () => void;
}

function list(a: RowActions): HTMLElement {
  if (!state.minors.length) {
    return el('div', { class: EMPTY }, [
      icon('users', { size: 28, class: 'text-ink-soft' }),
      el('p', { class: EMPTY_TITLE, text: 'No tiene menores vinculados' }),
      el('p', { class: EMPTY_LINE, text: 'Aquí aparecen las personas menores de edad vinculadas a su cuenta, para ver su información y agendar por ellas. Agregue uno con «Agregar o vincular menor».' }),
    ]);
  }
  return el('ul', { class: ROWS, attrs: { 'aria-labelledby': 'list-title' } }, state.minors.map((m) => minorRow(m, a)));
}

export function render(main: HTMLElement, a: ViewActions): void {
  const title = el('div', { class: TOP }, [heading('Mis menores', 'Personas bajo su tutela. Puede ver toda su información hasta que creen su propia cuenta y agendar por quienes aún son menores de edad.', 'portal')]);
  const page = (parts: Node[]): void => main.replaceChildren(el('div', { class: COLS }, [el('div', { class: FORM }, parts)]));
  if (state.status === 'loading') return page([title, message('loading', 'Cargando sus menores…')]);
  if (state.status === 'failed') return page([title, message('error', state.error), el('div', {}, [button('Intentar de nuevo', a.onRetry)])]);
  const parts: Node[] = [title];
  if (state.doneName) {
    parts.push(noticeOk(`Se desvinculó a ${state.doneName} de su cuenta. Su expediente y su historial médico se conservan.`, { id: 'done', tabindex: '-1' }));
  }
  if (state.listError) parts.push(notice('error', [state.listError], { attrs: { id: 'list-error', tabindex: '-1' } }));
  parts.push(el('section', { class: SECTION, attrs: { 'aria-labelledby': 'list-title' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Menores vinculados', attrs: { id: 'list-title', tabindex: '-1' } }),
    list(a),
  ]), addSection(a, hospitalDay()));
  page(parts);
}
