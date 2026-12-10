// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// The search of the log: by name or by patient number, one field and «Buscar». xd
import { field, radios } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import { FIELD_MAX } from '../../../../ui/look-form.js';
import { state, type SearchBy } from '../state.js';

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
    action: { text: 'Buscar', type: 'submit' },
    onInput: (v) => { state.text = v; },
  });
  const form = el('form', { class: `flex flex-col gap-4 ${FIELD_MAX}`, attrs: { role: 'search', novalidate: '' } }, [
    radios<SearchBy>({ name: 'buscar-por', legend: 'Buscar por', options, selected: state.by, onSelect: a.onBy }),
    input,
  ]);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    a.onSearch();
  });
  return form;
}
