// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// Draws «Consulta incompleta»: the case, then the choice or what was chosen.
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { choice, type ChoiceActions } from './components/choice.js';
import { facts, stateText } from './components/facts.js';
import { appointment, current, state } from './state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export interface ViewActions extends ChoiceActions {
  onRetry: () => void;
}

function outcome(): HTMLElement | undefined {
  const c = current()?.item;
  if (!c || c.state === 'available' || c.state === 'expired') return undefined;
  const follow = appointment(c.freeFolio);
  const refund = state.records.refunds.find((r) => r.folio === c.folio);
  const parts: Node[] = [];
  if (c.state === 'refund_chosen') {
    parts.push(el('h2', { class: 'text-xl font-semibold', text: refund?.state === 'completed' ? 'Reembolso realizado' : 'Reembolso en proceso' }),
      el('p', { text: 'Usted eligió «Solicitar reembolso». Se le reembolsa el 100% del pago de la consulta en línea y el caso quedó cerrado.' }));
    if (refund) parts.push(el('a', { class: LINK, text: 'Ver seguimiento del reembolso', attrs: { href: `/final/paciente/reembolsos.html?id=${refund.refundId}` } }));
  } else {
    parts.push(el('h2', { class: 'text-xl font-semibold', text: 'Su cita de seguimiento' }),
      el('p', { text: `Usted agendó su cita de seguimiento sin costo, ligada a la cita ${c.folio} y a este caso. Se atiende como cualquier otra cita.` }));
    if (follow) {
      parts.push(el('dl', {}, ([['Folio', follow.folio], ['Fecha y horario', `${formatDate(follow.startAt)}, ${formatTime(follow.startAt)} a ${formatTime(follow.endAt)}`],
        ['Médico', `${follow.doctor}${follow.room ? `, ${follow.room}` : ''}`], ['Importe', 'Sin costo, sin línea de captura'], ['Estado', follow.status]] as [string, string][])
        .map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })]))));
    }
    parts.push(el('a', { class: LINK, text: 'Ver en Citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(c.freeFolio ?? c.folio)}` } }));
  }
  return el('section', { class: 'flex flex-col gap-2' }, parts);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const back = el('a', { class: LINK, text: 'Volver al inicio', attrs: { href: '/final/paciente/inicio.html' } });
  if (state.status === 'loading') return main.replaceChildren(back, message('loading', 'Cargando el caso…'));
  if (state.status === 'failed') return main.replaceChildren(back, message('error', state.error), button('Intentar de nuevo', a.onRetry));
  const found = current();
  if (!found) return main.replaceChildren(back, message('error', 'No encontramos ese caso. Revise sus citas en «Citas».'));
  const c = found.item;
  const appt = appointment(c.folio);
  const parts: Node[] = [
    back,
    el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [
      el('div', {}, [
        el('h1', { class: 'text-2xl font-semibold', text: 'Consulta incompleta' }),
        el('p', { class: 'text-ink-soft', text: `Caso ${c.folio}. La consulta no se pudo completar y su receta no se emitió.` }),
      ]),
      el('span', { class: 'font-medium text-amber', text: stateText(c) }),
    ]),
  ];
  if (state.notice) parts.push(el('p', { class: 'rounded-md border border-amber px-4 py-3 text-amber', text: state.notice, attrs: { id: 'notice', tabindex: '-1', role: 'status' } }));
  parts.push(facts(c, found.person, appt));
  const done = outcome();
  if (done) parts.push(done);
  else parts.push(...choice(c, appt?.price ?? 0, a));
  main.replaceChildren(el('div', { class: 'mx-auto flex max-w-3xl flex-col gap-5' }, parts));
}
