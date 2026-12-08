// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «Servicios, horarios y lugar» and «Antes de pagar».
import type { SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import type { ServicesDraft } from '../../paciente-comun/draft.js';
import { lineWhen } from '../../paciente-comun/purchase.js';

const HOURS = '/final/paciente/servicios-horario.html';

export function lines(d: ServicesDraft): HTMLElement {
  return el('section', { class: 'flex flex-col gap-2', attrs: { 'aria-labelledby': 'lines-title' } }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Servicios, horarios y lugar', attrs: { id: 'lines-title' } }),
    el('ul', {}, d.lines.map((l) => el('li', { class: 'flex flex-wrap items-start justify-between gap-3 border-b border-line-soft py-3' }, [
      el('span', { class: 'min-w-0' }, [el('span', { class: 'block font-medium', text: l.name }), el('span', { class: 'block text-sm', text: lineWhen(l.startAt) }), el('span', { class: 'block text-sm text-ink-soft', text: l.laboratory })]),
      el('span', { class: 'flex flex-col items-end' }, [el('span', { class: 'font-medium', text: formatMoney(l.price) }), el('a', { class: 'inline-flex min-h-11 items-center text-mint underline underline-offset-4', attrs: { href: HOURS } }, [
        'Cambiar horario', el('span', { class: 'sr-only', text: ` de ${l.name}` }),
      ])]),
    ]))),
  ]);
}

export function before(person: SessionPatient | undefined): HTMLElement {
  const kid = Boolean(person && !person.isOwn);
  const item = (title: string, ...body: Node[]): HTMLElement => el('li', { class: 'grid gap-1 border-b border-line-soft py-3 sm:grid-cols-[9rem_1fr]' }, [el('strong', { text: title }), el('div', {}, body)]);
  return el('section', { class: 'flex flex-col gap-2', attrs: { 'aria-labelledby': 'before-title' } }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Antes de pagar', attrs: { id: 'before-title' } }),
    el('ul', {}, [
      item('Llegada', el('p', { text: `Registre ${kid ? 'la' : 'su'} llegada en recepción entre 15 minutos antes y 15 minutos después de la hora de cada servicio, con una identificación oficial.` }), el('details', {}, [
        el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Leer más' }),
        el('p', { text: 'Si el servicio es de un menor, presente la identificación oficial de quien lo acompaña como tutor. Si no registra su llegada a tiempo, el servicio queda como «No acudió» y no se devuelve el pago.' }),
      ])),
      item('Técnico', el('p', { text: 'Al registrar su llegada, recepción le asigna un técnico del laboratorio.' })),
      item('Sin cancelación', el('p', { text: 'Los servicios no se cancelan ni se reembolsan, como un medicamento.' })),
    ]),
  ]);
}
