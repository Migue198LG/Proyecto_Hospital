// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// Draws the list page once (title, search, results area) and redraws only the results when the search changes. xd
import { el } from '../../../ui/dom.js';
import { PAST_DAYS } from '../comun/constantes.js';
import { readMore } from '../comun/piezas.js';
import { prescriptionList } from './components/prescription-list.js';
import { searchForm } from './components/search-form.js';
import { setQuery, state, visible } from './state.js';

const countText = (n: number): string => (n === 1 ? '1 receta.' : `${n} recetas.`);

function results(): HTMLElement {
  const items = visible();
  if (items.length) return prescriptionList(items);
  const searching = state.query !== '';
  return el('div', { class: 'py-6' }, [
    el('h2', { class: 'text-lg font-semibold', text: searching ? 'Ninguna receta coincide' : `No emitió recetas en los últimos ${PAST_DAYS} días` }),
    el('p', { class: 'text-ink-soft', text: searching ? 'Revise lo que escribió.' : 'Se emiten al cerrar una consulta.' }),
  ]);
}

export function render(main: HTMLElement, live: HTMLElement): void {
  const area = el('div', {}, [results()]);
  const search = searchForm({
    query: state.query,
    onSearch: (text) => {
      setQuery(text);
      area.replaceChildren(results());
      live.textContent = countText(visible().length);
    },
  });
  const intro = readMore(
    `Solo aparecen las recetas que usted emitió en los últimos ${PAST_DAYS} días.`,
    'El paciente la recibe impresa: no la ve en su portal.',
    'recetas-ayuda',
  );
  main.replaceChildren(el('div', { class: 'mb-6' }, [el('h1', { class: 'text-2xl font-semibold', text: 'Recetas' }), intro]), search, area);
}
