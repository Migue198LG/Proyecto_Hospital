// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Draws «Mis menores»: the linked minors and the add form. xd
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { hospitalDay } from '../ui/format.js';
import { addSection, type AddActions } from './components/add-form.js';
import { minorRow, type RowActions } from './components/minor-row.js';
import { state } from './state.js';

export interface ViewActions extends AddActions, RowActions {
  onRetry: () => void;
}

function list(a: RowActions): HTMLElement {
  if (!state.minors.length) {
    return el('div', { class: 'py-3' }, [
      el('p', { class: 'font-medium', text: 'No tiene menores vinculados' }),
      el('p', { class: 'text-ink-soft', text: 'Aquí aparecen las personas menores de edad vinculadas a su cuenta, para ver su información y agendar por ellas. Agregue uno con «Agregar o vincular menor».' }),
    ]);
  }
  return el('ul', { attrs: { 'aria-labelledby': 'list-title' } }, state.minors.map((m) => minorRow(m, a)));
}

export function render(main: HTMLElement, a: ViewActions): void {
  const title = el('div', { class: 'mb-2' }, [
    el('h1', { class: 'text-2xl font-semibold', text: 'Mis menores' }),
    el('p', { class: 'mt-1 text-ink-soft', text: 'Personas bajo su tutela. Puede ver toda su información hasta que creen su propia cuenta y agendar por quienes aún son menores de edad.' }),
  ]);
  const page = (parts: Node[]): void => main.replaceChildren(el('div', { class: 'mx-auto flex max-w-3xl flex-col gap-6' }, parts));
  if (state.status === 'loading') return page([title, message('loading', 'Cargando sus menores…')]);
  if (state.status === 'failed') return page([title, message('error', state.error), el('div', {}, [button('Intentar de nuevo', a.onRetry)])]);
  const parts: Node[] = [title];
  if (state.doneName) {
    parts.push(el('p', { class: 'text-mint', text: `Se desvinculó a ${state.doneName} de su cuenta. Su expediente y su historial médico se conservan.`, attrs: { id: 'done', tabindex: '-1' } }));
  }
  if (state.listError) parts.push(el('p', { class: 'text-error', text: state.listError, attrs: { id: 'list-error', tabindex: '-1' } }));
  parts.push(el('section', { attrs: { 'aria-labelledby': 'list-title' } }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Menores vinculados', attrs: { id: 'list-title', tabindex: '-1' } }),
    list(a),
  ]), addSection(a, hospitalDay()));
  page(parts);
}
