// Owner: team front-paciente (UI-P01). Other teams change this file only through a reviewed PR.
// The next appointment and the two boxes «Pendientes de pago» and «Pagadas, por atender».
import { el } from '../../ui/dom.js';
import { firstName, type Appointment } from '../../paciente-comun/records.js';
import { arrival, payAction, sentence, when } from '../../paciente-comun/texts.js';

const LINK = 'font-medium text-mint underline underline-offset-4';
const href = (a: Appointment): string => `/final/paciente/citas.html?folio=${encodeURIComponent(a.folio)}`;

function item(a: Appointment, kid: boolean): HTMLElement {
  const action = a.statusNo === 1 ? payAction(a) : `Registre ${kid ? 'la' : 'su'} llegada entre ${arrival(a.startAt)}`;
  const parts: Node[] = [];
  if (kid) parts.push(el('span', { class: 'block text-sm font-medium', text: a.person.name }));
  parts.push(
    el('span', { class: 'block font-semibold', text: `${a.specialty}${a.freeOrigin ? ' (seguimiento sin costo)' : ''}` }),
    el('span', { class: 'block text-sm text-ink-soft', text: `Con ${a.doctor}; ${when(a.startAt)}` }),
    el('span', { class: `block text-sm ${a.statusNo === 1 ? 'text-amber' : 'text-mint'}`, text: action }),
    el('span', { class: `mt-1 inline-block ${LINK}`, text: 'Ver detalle' }),
  );
  return el('li', {}, [el('a', { class: 'block rounded-md border border-line-soft p-3 hover:bg-mint-bg', attrs: { href: href(a) } }, parts)]);
}

export function box(kind: 'due' | 'paid', list: Appointment[], kid: boolean, level: 'h2' | 'h3'): HTMLElement {
  const title = kind === 'due' ? 'Pendientes de pago' : 'Pagadas, por atender';
  const what = kind === 'due' ? 'pendientes de pago' : 'pagadas por atender';
  const shown = kind === 'paid' ? list.slice(0, 3) : list;
  const parts: Node[] = [el(level, { class: 'text-lg font-semibold', text: `${title} (${list.length})` })];
  parts.push(list.length
    ? el('ul', { class: 'flex flex-col gap-2' }, shown.map((a) => item(a, kid)))
    : el('p', { class: 'text-ink-soft', text: kid ? `Sus menores no tienen citas ${what}.` : `No tiene citas ${what}.` }));
  if (list.length > shown.length) parts.push(el('a', { class: LINK, text: `Ver todas (${list.length}) en Citas`, attrs: { href: '/final/paciente/citas.html' } }));
  return el('section', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-4' }, parts);
}

export function nextAppointment(a: Appointment | undefined, kid: boolean): HTMLElement {
  const eyebrow = el('p', { class: 'text-sm font-medium text-mint', text: kid ? 'Próxima cita de sus menores' : 'Su próxima cita' });
  const level = kid ? 'h3' : 'h1';
  const titleClass = kid ? 'text-xl font-semibold' : 'text-2xl font-semibold';
  if (!a) {
    const parts: Node[] = [eyebrow, el(level, { class: titleClass, text: kid ? 'Sus menores no tienen citas próximas' : 'No tiene citas próximas' })];
    if (!kid) parts.push(el('p', { class: 'text-ink-soft', text: 'Cuando agende una consulta, aquí verá la más cercana, si falta pagarla y cuándo registrar su llegada.' }));
    parts.push(el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3' }, [
      el('a', { class: 'inline-flex min-h-11 items-center rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Agendar consulta', attrs: { href: '/final/paciente/agendar.html' } }),
      el('a', { class: LINK, text: 'Comprar un servicio', attrs: { href: '/final/paciente/comprar-servicios.html' } }),
    ]));
    return el('section', { class: 'flex flex-col gap-3 rounded-lg bg-mint-bg p-5' }, parts);
  }
  const name = firstName(a.person);
  const parts: Node[] = [
    eyebrow,
    el(level, { class: titleClass, text: `${kid ? `${name}: ` : ''}${a.specialty}${a.freeOrigin ? ' (seguimiento sin costo)' : ''}, ${when(a.startAt)}` }),
    el('p', { text: `Con ${a.doctor}, ${a.room ?? 'Consultorio por asignar'}` }),
  ];
  if (a.statusNo === 1) parts.push(el('p', { class: 'text-amber', text: `Pendiente de pago: ${sentence(payAction(a).replace(/^P/, 'p'))} Si no paga a tiempo, la cita se cancela.` }));
  parts.push(el('p', {
    class: 'text-sm text-ink-soft',
    text: kid
      ? `Registre la llegada en recepción entre ${arrival(a.startAt)}. Recepción verifica con una identificación oficial la identidad del tutor que acompaña a ${name}. Un menor siempre acude con su tutor.`
      : `Registre su llegada en recepción entre ${arrival(a.startAt)} con una identificación oficial (INE, pasaporte u otra). Después de esa hora la cita queda como «No acudió» y no hay reembolso.`,
  }), el('a', { class: LINK, text: 'Ver detalle de la cita', attrs: { href: href(a) } }));
  return el('section', { class: 'flex flex-col gap-2 rounded-lg bg-mint-bg p-5' }, parts);
}
