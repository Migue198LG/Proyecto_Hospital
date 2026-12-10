// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Header and «Datos» of the minor, read-only: reception corrects them. xd
import type { MinorItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatBirthDate } from '../../ui/format.js';
import { INTRO_PORTAL, TITLE_PORTAL } from '../../ui/look-frame.js';
import { DD, DL_ROW, DT, SECTION, SECTION_TITLE, statusChip } from '../../ui/look-list.js';
import { NOTICE_TITLE } from '../../ui/notice.js';
import { BACK, TOP } from '../../paciente-comun/look.js';
import { noticeMore, SECTION_SUB } from '../../paciente-comun/look-servicios.js';
import { firstName, fullName } from '../state.js';
import { GENDER } from '../texts.js';

export const back = (): HTMLElement => el('a', { class: BACK, text: 'Volver a Mis menores', attrs: { href: '/final/paciente/menores.html' } });

function facts(rows: [string, string, boolean?][]): HTMLElement {
  return el('dl', { class: 'max-w-160' }, rows.map(([k, v, track]) => el('div', { class: DL_ROW }, [el('dt', { class: DT, text: k }), el('dd', { class: track ? `${DD} tracking-[0.04em]` : DD, text: v })])));
}

// A person who turned 18 keeps showing until their own account exists, but the guardian books and reports nothing more (D-34; D-67). xd
function adultNote(m: MinorItem): HTMLElement {
  return noticeMore('section', el('h2', { class: NOTICE_TITLE.info, text: 'Ya cumplió 18 años: debe crear su propia cuenta.', attrs: { id: 'adult-title' } }),
    `${firstName(m)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y su acceso a este expediente termina. Mientras tanto puede ver su información, pero ya no puede agendar ni reportar datos de salud por esta persona.`,
    { 'aria-labelledby': 'adult-title' });
}

export function header(m: MinorItem): HTMLElement {
  const adult = !m.canBook;
  const born = `${formatBirthDate(m.birthDate)} (${m.age} años)`;
  const parts: Node[] = [
    back(),
    el('div', { class: TOP }, [
      el('div', {}, [
        el('h1', { class: TITLE_PORTAL, text: fullName(m), attrs: { id: 'page-title', tabindex: '-1' } }),
        el('p', { class: INTRO_PORTAL, text: `Nació el ${born}. Usted es su tutor (${m.relationship}).` }),
      ]),
      el('div', { class: '-mt-2' }, [statusChip(adult ? 'Ya cumplió 18 años' : 'Vínculo activo', adult ? 'warn' : 'normal')]),
    ]),
  ];
  if (adult) parts.push(adultNote(m));
  return el('div', { class: 'flex flex-col' }, parts);
}

export function data(m: MinorItem, self: string): HTMLElement {
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'data-title' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Datos', attrs: { id: 'data-title' } }),
    facts([
      ['Nombre', fullName(m)], ['Fecha de nacimiento', formatBirthDate(m.birthDate)], ['CURP', m.curp, true],
      ['Género', m.gender ? GENDER[m.gender] : 'Sin registrar'], ['Tutor', `${self} (${m.relationship})`],
    ]),
    el('p', { class: SECTION_SUB, text: `Usted ve de ${firstName(m)} lo mismo que vería en su propio portal. Para corregir su nombre, fecha de nacimiento o CURP, acuda a recepción.` }),
  ]);
}
