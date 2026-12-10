// Owner: team front-paciente (UI-P01). Other teams change this file only through a reviewed PR.
// The next appointment and the two boxes «Pendientes de pago» and «Pagadas, por atender».
import { el } from '../../ui/dom.js';
import { icon } from '../../ui/icon.js';
import { ACTION_PRIMARY, LINK_ACTION } from '../../ui/look-form.js';
import { TITLE_PORTAL } from '../../ui/look-frame.js';
import { freeKind } from '../../paciente-comun/free.js';
import { firstName, type Appointment } from '../../paciente-comun/records.js';
import { arrival, payAction, sentence, when } from '../../paciente-comun/texts.js';

// The title of a minor's block is smaller than the page title; each color pair is a whole string. xd
const KID_TITLE = 'text-3xl leading-tight font-semibold tracking-[-0.01em] text-balance';
const BOX: Record<'due' | 'paid', string> = {
  due: 'flex min-w-0 flex-col rounded-lg border border-t-4 border-line-soft border-t-error',
  paid: 'flex min-w-0 flex-col rounded-lg border border-t-4 border-line-soft border-t-ok-ink',
};
const BOX_TITLE: Record<'due' | 'paid', string> = {
  due: 'flex items-center gap-2.5 px-5 pt-4 pb-3 text-xl font-semibold text-error',
  paid: 'flex items-center gap-2.5 px-5 pt-4 pb-3 text-xl font-semibold text-ok-ink',
};
// The action line of an appointment: the due ones in red, the paid ones in the green of the canvas. xd
const ACTION: Record<'due' | 'paid', string> = {
  due: 'mt-1 flex items-start gap-1.5 text-base font-medium text-error',
  paid: 'mt-1 flex items-start gap-1.5 text-base font-medium text-ok-ink',
};
// The count pill of a box title and the tag of a free appointment, each color set in a whole string. xd
const PILL: Record<'due' | 'paid', string> = {
  due: 'ml-auto min-w-7 rounded-full border border-error-line bg-error-bg px-2.25 py-0.5 text-center text-sm font-semibold',
  paid: 'ml-auto min-w-7 rounded-full border border-ok-rule bg-ok-bg px-2.25 py-0.5 text-center text-sm font-semibold',
};
const FREE_TAG = 'ml-1 inline-block rounded-sm border border-ok-rule bg-ok-bg px-2 py-px align-[2px] text-xs font-medium text-ok-ink';
const BOX_ICON = { due: 'alarm-clock', paid: 'check-circle' } as const;
const ACTION_ICON = { due: 'alarm-clock', paid: 'map-pin' } as const;
const href = (a: Appointment): string => `/final/paciente/citas.html?folio=${encodeURIComponent(a.folio)}`;

function item(a: Appointment, kid: boolean): HTMLElement {
  const kind = a.statusNo === 1 ? 'due' : 'paid';
  const action = a.statusNo === 1 ? payAction(a) : `Registre ${kid ? 'la' : 'su'} llegada entre ${arrival(a.startAt)}`;
  const parts: Node[] = [];
  if (kid) parts.push(el('span', { class: 'block text-sm font-semibold text-ink-soft', text: a.person.name }));
  parts.push(
    el('span', { class: 'block text-lg leading-snug font-semibold' }, [`${a.specialty} `, ...(a.freeOrigin ? [el('span', { class: FREE_TAG, text: `${freeKind(a) === 'reposición' ? 'Reposición' : 'Seguimiento'} · Sin costo` })] : [])]),
    el('span', { class: 'block text-sm text-ink-soft', text: `Con ${a.doctor}; ${when(a.startAt)}` }),
    el('span', { class: ACTION[kind] }, [icon(ACTION_ICON[kind], { size: 20, class: 'mt-0.5' }), el('span', { text: action })]),
  );
  return el('li', { class: 'border-t border-line-soft' }, [
    el('a', { class: 'group grid min-h-12 grid-cols-[minmax(0,1fr)_auto] items-center gap-x-4 gap-y-1 px-5 py-3.5 text-ink hover:bg-hover', attrs: { href: href(a) } }, [
      el('span', { class: 'min-w-0' }, parts),
      el('span', { class: 'text-base font-medium whitespace-nowrap text-mint group-hover:underline' }, ['Ver detalle ', el('span', { text: '›', attrs: { 'aria-hidden': 'true' } })]),
    ]),
  ]);
}

export function box(kind: 'due' | 'paid', list: Appointment[], kid: boolean, level: 'h2' | 'h3'): HTMLElement {
  const title = kind === 'due' ? 'Pendientes de pago' : 'Pagadas, por atender';
  const what = kind === 'due' ? 'pendientes de pago' : 'pagadas por atender';
  const shown = kind === 'paid' ? list.slice(0, 3) : list;
  const parts: Node[] = [
    el(level, { class: BOX_TITLE[kind] }, [
      icon(BOX_ICON[kind], { size: 20 }), el('span', { text: title }),
      el('span', { class: PILL[kind] }, [String(list.length), el('span', { class: 'sr-only', text: list.length === 1 ? ' cita' : ' citas' })]),
    ]),
  ];
  parts.push(list.length
    ? el('ul', { class: 'flex flex-col' }, shown.map((a) => item(a, kid)))
    : el('p', { class: 'border-t border-line-soft px-5 pt-4.5 pb-5.5 text-base text-ink-soft', text: kid ? `Sus menores no tienen citas ${what}.` : `No tiene citas ${what}.` }));
  if (list.length > shown.length) {
    parts.push(el('div', { class: 'mt-auto border-t border-line-soft px-5 pt-1.5 pb-2' }, [
      el('a', { class: LINK_ACTION, text: `Ver todas (${list.length}) en Citas`, attrs: { href: '/final/paciente/citas.html' } }),
    ]));
  }
  return el('section', { class: BOX[kind] }, parts);
}

export function nextAppointment(a: Appointment | undefined, kid: boolean): HTMLElement {
  const eyebrow = el('p', { class: 'text-base font-medium text-ink-soft', text: kid ? 'Próxima cita de sus menores' : 'Su próxima cita' });
  const level = kid ? 'h3' : 'h1';
  const titleClass = kid ? KID_TITLE : TITLE_PORTAL;
  if (!a) {
    const parts: Node[] = [eyebrow, el(level, { class: titleClass, text: kid ? 'Sus menores no tienen citas próximas' : 'No tiene citas próximas' })];
    if (!kid) parts.push(el('p', { class: 'text-ink-soft', text: 'Cuando agende una consulta, aquí verá la más cercana, si falta pagarla y cuándo registrar su llegada.' }));
    parts.push(el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-2' }, [
      el('a', { class: ACTION_PRIMARY, text: 'Agendar consulta', attrs: { href: '/final/paciente/agendar.html' } }),
      el('a', { class: LINK_ACTION, text: 'Comprar un servicio', attrs: { href: '/final/paciente/comprar-servicios.html' } }),
    ]));
    return el('section', { class: 'flex flex-col gap-2.5' }, parts);
  }
  const name = firstName(a.person);
  const parts: Node[] = [
    eyebrow,
    el(level, { class: titleClass, text: `${kid ? `${name}: ` : ''}${a.specialty}${a.freeOrigin ? ` (${freeKind(a)} sin costo)` : ''}, ${when(a.startAt)}` }),
    el('p', { class: 'text-lg', text: `Con ${a.doctor}, ${a.room ?? 'Consultorio por asignar'}` }),
  ];
  if (a.statusNo === 1) {
    parts.push(el('p', { class: 'flex items-start gap-2 text-base font-medium text-error' }, [
      icon('alarm-clock', { size: 20, class: 'mt-0.5' }),
      el('span', { text: `Pendiente de pago: ${sentence(payAction(a).replace(/^P/, 'p'))} Si no paga a tiempo, la cita se cancela.` }),
    ]));
  }
  parts.push(el('p', {
    class: 'max-w-[70ch] text-sm text-ink-soft',
    text: kid
      ? `Registre la llegada en recepción entre ${arrival(a.startAt)}. Recepción verifica con una identificación oficial la identidad del tutor que acompaña a ${name}. Un menor siempre acude con su tutor.`
      : `Registre su llegada en recepción entre ${arrival(a.startAt)} con una identificación oficial (INE, pasaporte u otra). Después de esa hora la cita queda como «No acudió» y no hay reembolso.`,
  }), el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-2' }, [el('a', { class: LINK_ACTION, text: 'Ver detalle de la cita', attrs: { href: href(a) } })]));
  return el('section', { class: 'flex flex-col gap-2.5' }, parts);
}
