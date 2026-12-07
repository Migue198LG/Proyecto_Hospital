// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// The doctor's data that reception keeps (D-121): name and user come from the session; the API has no route for the rest yet. xd
import { el } from '../../../../ui/dom.js';
import { UNAVAILABLE } from '../../comun/constantes.js';

const SECTION_ID = 'perfil-datos';
const MISSING = 'Especialidad, consultorio, CURP, cédula profesional, número de empleado, fecha de ingreso y atención a menores';

function item(term: string, value: string, wide = false): HTMLElement {
  return el('div', { class: wide ? 'sm:col-span-2' : '' }, [el('dt', { class: 'text-sm text-ink-soft', text: term }), el('dd', { class: 'font-medium', text: value })]);
}

export function renderSummary(name: string, user: string): HTMLElement {
  return el('section', { class: 'mb-8', attrs: { 'aria-labelledby': SECTION_ID } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Sus datos', attrs: { id: SECTION_ID } }),
    el('dl', { class: 'mt-2 grid gap-4 sm:grid-cols-2' }, [item('Nombre', name), item('Usuario', user), item(MISSING, UNAVAILABLE, true)]),
  ]);
}
