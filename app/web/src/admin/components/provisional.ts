// Owner: team admin-caja (UI-A01). Other teams change this file only through a reviewed PR. xd
// Labelled summary of the administrator functions that are not connected to the database yet. xd
import { el } from '../../ui/dom.js';

const FUNCTIONS: { title: string; text: string }[] = [
  { title: 'Usuarios', text: 'Alta, baja y reactivación de cuentas de recepción.' },
  { title: 'Catálogos', text: 'Especialidades, servicios y farmacia.' },
  { title: 'Bitácoras', text: 'Consulta de eventos del sistema; solo lectura.' },
];

export function renderProvisional(): HTMLElement {
  const cards = FUNCTIONS.map((item) =>
    el('li', { class: 'rounded-md border border-line-soft p-4' }, [
      el('h3', { class: 'font-medium', text: item.title }),
      el('p', { class: 'mt-1 text-ink-soft', text: item.text }),
    ]),
  );
  return el('section', { class: 'mt-10', attrs: { 'aria-labelledby': 'provisional-title' } }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Otras funciones de administración', attrs: { id: 'provisional-title' } }),
    el('p', {
      class: 'mt-2 rounded-md border border-amber bg-white px-3 py-2 font-medium text-amber',
      text: 'Vista provisional: sin conexión a la base de datos',
    }),
    el('ul', { class: 'mt-4 grid gap-3 sm:grid-cols-3' }, cards),
  ]);
}
