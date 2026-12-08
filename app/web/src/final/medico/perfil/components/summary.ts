// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// The doctor's data that reception keeps (D-121), read-only, from GET /api/staff/doctor/profile; the session's name and user while it cannot be read. xd
import type { DoctorProfile } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatDay } from '../../../../ui/format.js';

const SECTION_ID = 'perfil-datos';

function item(term: string, value: string): HTMLElement {
  return el('div', {}, [el('dt', { class: 'text-sm text-ink-soft', text: term }), el('dd', { class: 'font-medium', text: value })]);
}

export function renderSummary(name: string, user: string, profile: DoctorProfile | null): HTMLElement {
  const items = profile
    ? [
        item('Nombre', profile.fullName), item('Usuario', profile.identifier), item('Especialidad', profile.specialty),
        item('Cédula profesional', profile.license), item('CURP', profile.curp), item('Número de empleado', profile.employeeNumber),
        item('Fecha de ingreso', formatDay(profile.hiredOn)), item('Atiende a menores', profile.seesMinors ? 'Sí' : 'No'),
      ]
    : [item('Nombre', name), item('Usuario', user)];
  const parts: Node[] = [
    el('h2', { class: 'text-lg font-semibold', text: 'Sus datos', attrs: { id: SECTION_ID } }),
    el('dl', { class: 'mt-2 grid gap-4 sm:grid-cols-2' }, items),
  ];
  if (!profile) parts.push(el('p', { class: 'mt-2 text-ink-soft', text: 'No se pudieron leer sus demás datos. Recargue la página.', attrs: { role: 'status' } }));
  else parts.push(el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Si un dato es incorrecto, pida a recepción que lo corrija.' }));
  return el('section', { class: 'mb-8', attrs: { 'aria-labelledby': SECTION_ID } }, parts);
}
