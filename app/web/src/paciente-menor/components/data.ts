// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Header and «Datos» of the minor, read-only: reception corrects them. xd
import type { MinorItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatBirthDate } from '../../ui/format.js';
import { firstName, fullName } from '../state.js';
import { GENDER } from '../texts.js';
import { LINK } from './parts.js';

export const back = (): HTMLElement => el('a', { class: LINK, text: 'Volver a Mis menores', attrs: { href: '/final/paciente/menores.html' } });

function facts(rows: [string, string][]): HTMLElement {
  return el('dl', {}, rows.map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })])));
}

// A person who turned 18 keeps showing until their own account exists, but the guardian books and reports nothing more (D-34; D-67). xd
function adultNote(m: MinorItem): HTMLElement {
  return el('section', { class: 'flex flex-col gap-1 border-l-4 border-amber pl-3', attrs: { 'aria-labelledby': 'adult-title' } }, [
    el('h2', { class: 'font-semibold', text: 'Ya cumplió 18 años: debe crear su propia cuenta.', attrs: { id: 'adult-title' } }),
    el('details', {}, [
      el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Leer más' }),
      el('p', { text: `${firstName(m)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y su acceso a este expediente termina. Mientras tanto puede ver su información, pero ya no puede agendar ni reportar datos de salud por esta persona.` }),
    ]),
  ]);
}

export function header(m: MinorItem): HTMLElement {
  const adult = !m.canBook;
  const born = `${formatBirthDate(m.birthDate)} (${m.age} años)`;
  const parts: Node[] = [
    back(),
    el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [
      el('div', {}, [
        el('h1', { class: 'text-2xl font-semibold', text: fullName(m), attrs: { id: 'page-title', tabindex: '-1' } }),
        el('p', { class: 'text-ink-soft', text: `Nació el ${born}. Usted es su tutor (${m.relationship}).` }),
      ]),
      el('span', { class: `font-medium ${adult ? 'text-amber' : 'text-mint'}`, text: adult ? 'Ya cumplió 18 años' : 'Vínculo activo' }),
    ]),
  ];
  if (adult) parts.push(adultNote(m));
  return el('div', { class: 'flex flex-col gap-3' }, parts);
}

export function data(m: MinorItem, self: string): HTMLElement {
  return el('section', { class: 'flex flex-col gap-2', attrs: { 'aria-labelledby': 'data-title' } }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Datos', attrs: { id: 'data-title' } }),
    facts([
      ['Nombre', fullName(m)], ['Fecha de nacimiento', formatBirthDate(m.birthDate)], ['CURP', m.curp],
      ['Género', m.gender ? GENDER[m.gender] : 'Sin registrar'], ['Tutor', `${self} (${m.relationship})`],
    ]),
    el('p', { class: 'text-sm text-ink-soft', text: `Usted ve de ${firstName(m)} lo mismo que vería en su propio portal. Para corregir su nombre, fecha de nacimiento o CURP, acuda a recepción.` }),
  ]);
}
