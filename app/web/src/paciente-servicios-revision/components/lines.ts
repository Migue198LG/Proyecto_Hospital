// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «Servicios, horarios y lugar» and «Antes de pagar».
import type { SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { LINK_ROW, MORE_BODY, MORE_SUMMARY, MORE_TEXT } from '../../ui/look-form.js';
import { ROW, ROWS, ROW_END, ROW_META, ROW_NAME, SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { FACT_ROW } from '../../paciente-comun/look.js';
import { moreToggle } from '../../paciente-comun/look-servicios.js';
import type { ServicesDraft } from '../../paciente-comun/draft.js';
import { lineWhen } from '../../paciente-comun/purchase.js';

const HOURS = '/final/paciente/servicios-horario.html';

export function lines(d: ServicesDraft): HTMLElement {
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'lines-title' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Servicios, horarios y lugar', attrs: { id: 'lines-title' } }),
    el('ul', { class: ROWS }, d.lines.map((l) => el('li', { class: ROW }, [
      el('span', { class: 'min-w-0' }, [el('span', { class: ROW_NAME, text: l.name }), el('span', { class: ROW_META, text: lineWhen(l.startAt) }), el('span', { class: ROW_META, text: l.laboratory })]),
      el('span', { class: ROW_END }, [el('span', { class: 'whitespace-nowrap text-md font-medium', text: formatMoney(l.price) }), el('a', { class: LINK_ROW, attrs: { href: HOURS } }, [
        'Cambiar horario', el('span', { class: 'sr-only', text: ` de ${l.name}` }),
      ])]),
    ]))),
  ]);
}

export function before(person: SessionPatient | undefined): HTMLElement {
  const kid = Boolean(person && !person.isOwn);
  const item = (title: string, ...body: Node[]): HTMLElement => el('li', { class: FACT_ROW }, [el('strong', { class: 'font-semibold', text: title }), el('div', {}, body)]);
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'before-title' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Antes de pagar', attrs: { id: 'before-title' } }),
    el('ul', {}, [
      item('Llegada', el('p', { text: `Registre ${kid ? 'la' : 'su'} llegada en recepción entre 15 minutos antes y 15 minutos después de la hora de cada servicio, con una identificación oficial.` }), el('details', { class: `group ${MORE_TEXT}` }, [
        moreToggle('Leer más', MORE_SUMMARY),
        el('div', { class: MORE_BODY }, [el('p', { text: 'Si el servicio es de un menor, presente la identificación oficial de quien lo acompaña como tutor. Si no registra su llegada a tiempo, el servicio queda como «No acudió» y no se devuelve el pago.' })]),
      ])),
      item('Técnico', el('p', { text: 'Al registrar su llegada, recepción le asigna un técnico del laboratorio.' })),
      item('Sin cancelación', el('p', { text: 'Los servicios no se cancelan ni se reembolsan, como un medicamento.' })),
    ]),
  ]);
}
