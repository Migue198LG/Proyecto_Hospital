// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// The search of the list: a labeled field, «Buscar» and, while a search is active, «Quitar búsqueda». xd
import { el } from '../../../../ui/dom.js';

const BUTTON = 'min-h-11 rounded-md border border-line px-4 py-2 font-medium text-ink';

export interface SearchProps {
  query: string;
  onSearch: (text: string) => void;
}

export function searchForm(p: SearchProps): HTMLFormElement {
  const input = el('input', {
    class: 'min-h-11 w-full rounded-md border border-line px-3',
    attrs: { id: 'buscar-receta', type: 'text', autocomplete: 'off' },
  });
  input.value = p.query;
  const form = el('form', { class: 'mb-4 flex flex-wrap items-end gap-3', attrs: { role: 'search' } }, [
    el('div', { class: 'min-w-0 flex-1 basis-64' }, [
      el('label', { class: 'mb-1 block', text: 'Buscar paciente, receta o cita', attrs: { for: 'buscar-receta' } }),
      input,
    ]),
    el('button', { class: BUTTON, text: 'Buscar', attrs: { type: 'submit' } }),
  ]);
  const clear = el('button', { class: BUTTON, text: 'Quitar búsqueda', attrs: { type: 'button' } });
  clear.hidden = p.query === '';
  clear.addEventListener('click', () => {
    input.value = '';
    clear.hidden = true;
    p.onSearch('');
    input.focus();
  });
  form.append(clear);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    clear.hidden = input.value.trim() === '';
    p.onSearch(input.value);
    input.focus();
  });
  return form;
}
