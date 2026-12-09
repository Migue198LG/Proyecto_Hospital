// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// The doctor's data that reception keeps (D-121), read-only, from GET /api/staff/doctor/profile; the session's name and user while it cannot be read. xd
import type { DoctorProfile } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatDay } from '../../../../ui/format.js';

const SECTION_ID = 'perfil-datos';

function item(term: string, value: string): HTMLElement {
  return el('div', {}, [el('dt', { class: 'text-sm text-ink-soft', text: term }), el('dd', { class: 'font-medium', text: value })]);
}

// «Atiende a menores» is irrelevant for Pediatría, whose doctors always see minors, and is not shown there (D-69). xd
function items(p: DoctorProfile): HTMLElement[] {
  const rows = [
    item('Nombre', p.fullName), item('Usuario', p.identifier), item('Especialidad', p.specialty),
    item('Cédula profesional', p.license), item('CURP', p.curp), item('Número de empleado', p.employeeNumber),
    item('Fecha de ingreso', formatDay(p.hiredOn)),
  ];
  if (p.specialty !== 'Pediatría') rows.push(item('Atiende a menores', p.seesMinors ? 'Sí' : 'No'));
  return rows;
}

/** `problem` is the Spanish message of the failed read: it takes the place of the data that could not be read; the page announces it through its live region. xd */
export function renderSummary(name: string, user: string, profile: DoctorProfile | null, problem: string): HTMLElement {
  const parts: Node[] = [
    el('h2', { class: 'text-lg font-semibold', text: 'Sus datos', attrs: { id: SECTION_ID } }),
    el('dl', { class: 'mt-2 grid gap-4 sm:grid-cols-2' }, profile ? items(profile) : [item('Nombre', name), item('Usuario', user)]),
  ];
  if (profile) parts.push(el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Si un dato es incorrecto, pida a recepción que lo corrija.' }));
  else parts.push(el('p', { class: 'mt-2 text-ink-soft', text: problem || 'No se pudieron leer sus demás datos.' }));
  return el('section', { class: 'mb-8', attrs: { 'aria-labelledby': SECTION_ID } }, parts);
}
