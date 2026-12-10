// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// The search of the list: a labeled field with «Buscar» inside it and, while a search is active, «Quitar búsqueda». xd
import { el } from '../../../../ui/dom.js';
import { ACTION_QUIET, LABEL, SEARCH, SEARCH_BTN } from '../../../../ui/look-form.js';
import { FILTER_INPUT, FILTERS } from '../../../../ui/look-list.js';

// The search field grows up to 520 px and wraps under the button row when the form is narrow. xd
const FIELD_GROW = 'flex min-w-0 max-w-130 flex-[2_1_320px] flex-col gap-1.5';

export interface SearchProps {
  query: string;
  onSearch: (text: string) => void;
}

export function searchForm(p: SearchProps): HTMLFormElement {
  const input = el('input', {
    class: `${FILTER_INPUT} min-w-0 flex-auto`,
    attrs: { id: 'buscar-receta', type: 'text', autocomplete: 'off' },
  });
  input.value = p.query;
  const form = el('form', { class: FILTERS, attrs: { role: 'search', 'aria-label': 'Buscar recetas' } }, [
    el('div', { class: FIELD_GROW }, [
      el('label', { class: LABEL, text: 'Folio, paciente o cita', attrs: { for: 'buscar-receta' } }),
      el('div', { class: SEARCH }, [input, el('button', { class: SEARCH_BTN, text: 'Buscar', attrs: { type: 'submit' } })]),
    ]),
  ]);
  const clear = el('button', { class: ACTION_QUIET, text: 'Quitar búsqueda', attrs: { type: 'button' } });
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
