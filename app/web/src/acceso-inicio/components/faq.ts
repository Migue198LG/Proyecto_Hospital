// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// «Preguntas frecuentes» and the help row of the home.
import { DOC_REF } from '../../acceso-comun/doc-ref.js';
import { el } from '../../ui/dom.js';
import { icon } from '../../ui/icon.js';
import { LINK_ACTION_LG, LINK_INLINE } from '../../ui/look-form.js';
import { BLOCK, H2 } from './blocks.js';

type Part = string | string[];

const FAQ: [string, Part[]][] = [
  ['¿Cómo pago mi consulta?', [
    'Al agendar recibe una línea de captura. Tiene 8 horas para pagarla; si no paga, la cita se cancela y el horario se libera. La consulta no se paga en caja.',
  ]],
  ['¿Qué pasa si llego tarde?', [
    'Registre su llegada entre 15 minutos antes y 15 minutos después de la hora de su consulta. Si no la registra en ese tiempo, el sistema marca la cita como «No acudió» y no hay reembolso.',
    'Puede agendar una cita de reposición sin costo de la misma especialidad dentro de las 48 horas siguientes; es solo una.',
  ]],
  ['¿Puedo agendar para un menor a mi cargo?', [
    'Sí, si el menor está vinculado a su cuenta como tutor: desde su cuenta puede agendar en su nombre.',
    'Lo agrega desde «Mis menores» con su CURP.',
  ]],
  ['¿Puedo cancelar o cambiar mi cita?', [
    'Puede cancelarla en línea antes de la consulta. De lo que pagó se le devuelve:',
    ['48 horas o más antes: el 100%', 'De 24 a menos de 48 horas antes: el 50%', 'Menos de 24 horas antes: sin reembolso'],
    'Para cambiar la fecha, cancele y agende una nueva cita.',
  ]],
];

const part = (p: Part): HTMLElement => (typeof p === 'string'
  ? el('p', { text: p })
  : el('ul', { class: 'list-disc pl-5' }, p.map((t) => el('li', { text: t }))));

export function faq(): HTMLElement {
  // One column of at most 860 px with a line above; each question has a line below and a mint plus (closed) or minus (open) at the right. xd
  const items = FAQ.map(([question, answer]) => el('details', { class: 'group border-b border-line-soft' }, [
    el('summary', { class: 'flex min-h-15 cursor-pointer list-none items-center justify-between gap-4 py-2 text-lg font-medium [&::-webkit-details-marker]:hidden' }, [
      el('span', { text: question }),
      el('span', { class: 'flex flex-none text-mint group-open:hidden' }, [icon('plus', { size: 20 })]),
      el('span', { class: 'hidden flex-none text-mint group-open:flex' }, [icon('minus', { size: 20 })]),
    ]),
    el('div', { class: 'flex max-w-[70ch] flex-col gap-2 pb-4.5 text-ink-soft' }, answer.map(part)),
  ]));
  // D-139: the payment of a consultation booked by reception for someone without an account.
  items[0]?.lastElementChild?.append(el('p', {}, [
    'Si recepción le agendó la cita y usted no tiene cuenta, vea ',
    el('a', { class: LINK_INLINE, text: 'Pagar con línea de captura', attrs: { href: '/final/pagar-linea-captura.html' } }),
    '.',
  ]));
  return el('section', { class: BLOCK, attrs: { id: 'preguntas', 'aria-labelledby': 'faq-title' } }, [
    el('h2', { class: H2, text: 'Preguntas frecuentes', attrs: { id: 'faq-title' } }),
    el('div', { class: 'flex max-w-215 flex-col border-t border-line-soft' }, items),
  ]);
}

export function help(): HTMLElement {
  // Another block, with no background: the title and text at the left, the link at the right. xd
  return el('section', { class: BLOCK, attrs: { 'aria-labelledby': 'help-title' } }, [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-x-10 gap-y-3' }, [
      el('div', {}, [
        el('h2', { class: 'text-2xl font-semibold', text: '¿Necesita ayuda para agendar?', attrs: { id: 'help-title' } }),
        el('p', { class: 'mt-1 text-lg text-ink-soft' }, ['Revise las preguntas frecuentes. ', el('span', { class: DOC_REF, text: 'Teléfono de contacto: por definir.' })]),
      ]),
      el('a', { class: LINK_ACTION_LG, text: 'Ver preguntas frecuentes', attrs: { href: '#preguntas' } }),
    ]),
  ]);
}
