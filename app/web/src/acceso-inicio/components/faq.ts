// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// «Preguntas frecuentes» and the help row of the home.
import { el } from '../../ui/dom.js';

type Part = string | string[];

const LINK = 'font-medium text-mint underline underline-offset-4';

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
  : el('ul', { class: 'list-disc pl-6' }, p.map((t) => el('li', { text: t }))));

export function faq(): HTMLElement {
  const items = FAQ.map(([question, answer]) => el('details', { class: 'border-b border-line-soft py-2' }, [
    el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium', text: question }),
    el('div', { class: 'flex flex-col gap-2 pb-2' }, answer.map(part)),
  ]));
  // D-139: the payment of a consultation booked by reception for someone without an account.
  items[0]?.lastElementChild?.append(el('p', {}, [
    'Si recepción le agendó la cita y usted no tiene cuenta, vea ',
    el('a', { class: LINK, text: 'Pagar con línea de captura', attrs: { href: '/final/pagar-linea-captura.html' } }),
    '.',
  ]));
  return el('section', { class: 'flex flex-col gap-2 border-t border-line-soft py-10', attrs: { id: 'preguntas', 'aria-labelledby': 'faq-title' } }, [
    el('h2', { class: 'mb-2 text-2xl font-semibold', text: 'Preguntas frecuentes', attrs: { id: 'faq-title' } }),
    ...items,
  ]);
}

export function help(): HTMLElement {
  return el('section', { class: 'flex flex-wrap items-center justify-between gap-4 rounded-lg bg-mint-bg p-6', attrs: { 'aria-labelledby': 'help-title' } }, [
    el('div', {}, [
      el('h2', { class: 'text-xl font-semibold', text: '¿Necesita ayuda para agendar?', attrs: { id: 'help-title' } }),
      el('p', { text: 'Revise las preguntas frecuentes. Teléfono de contacto: por definir.' }),
    ]),
    el('a', { class: LINK, text: 'Ver preguntas frecuentes', attrs: { href: '#preguntas' } }),
  ]);
}
