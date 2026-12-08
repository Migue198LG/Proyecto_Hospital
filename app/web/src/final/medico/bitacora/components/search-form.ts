// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// The search of the log: by name or by patient number, one field and «Buscar». xd
import { field, radios } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import { state, type SearchBy } from '../state.js';

const BUTTON = 'min-h-11 rounded-md border border-line px-4 py-2 font-medium text-ink';

export interface SearchActions {
  onBy: (by: SearchBy) => void;
  onSearch: () => void;
}

export function searchForm(a: SearchActions): HTMLFormElement {
  const options: [SearchBy, string][] = [['name', 'Nombre completo'], ['number', 'Número de paciente']];
  const byName = state.by === 'name';
  const input = field({
    id: 'buscar-paciente',
    label: byName ? 'Nombre completo del paciente' : 'Número de paciente',
    hint: byName ? 'Con sus apellidos, como está registrado. No importan los acentos ni las mayúsculas.' : undefined,
    value: state.text,
    error: state.error,
    inputmode: byName ? undefined : 'numeric',
    onInput: (v) => { state.text = v; },
  });
  const form = el('form', { class: 'mb-6 flex max-w-xl flex-col gap-4', attrs: { role: 'search', novalidate: '' } }, [
    radios<SearchBy>({ name: 'buscar-por', legend: 'Buscar por', options, selected: state.by, onSelect: a.onBy }),
    el('div', { class: 'flex flex-wrap items-end gap-3' }, [
      el('div', { class: 'min-w-0 flex-1 basis-64' }, [input]),
      el('button', { class: BUTTON, text: 'Buscar', attrs: { type: 'submit' } }),
    ]),
  ]);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    a.onSearch();
  });
  return form;
}
