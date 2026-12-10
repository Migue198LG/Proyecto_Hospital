// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// Draws «Consulta incompleta»: the case, then the choice or what was chosen.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { LINK_ACTION } from '../ui/look-form.js';
import { DD, DL_ROW, DT, SECTION, SECTION_TITLE, statusChip } from '../ui/look-list.js';
import { BACK, DL_WRAP, TOP } from '../paciente-comun/look.js';
import { choice, type ChoiceActions } from './components/choice.js';
import { facts, STATE_TONE, stateKey, stateText } from './components/facts.js';
import { appointment, current, state } from './state.js';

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
    parts.push(el('h2', { class: SECTION_TITLE, text: refund?.state === 'completed' ? 'Reembolso realizado' : 'Reembolso en proceso' }),
      el('p', { class: 'max-w-[70ch]', text: 'Usted eligió «Solicitar reembolso». Se le reembolsa el 100% del pago de la consulta en línea y el caso quedó cerrado.' }));
    if (refund) parts.push(el('a', { class: LINK_ACTION, text: 'Ver seguimiento del reembolso', attrs: { href: `/final/paciente/reembolsos.html?id=${refund.refundId}` } }));
  } else {
    parts.push(el('h2', { class: SECTION_TITLE, text: 'Su cita de seguimiento' }),
      el('p', { class: 'max-w-[70ch]', text: c.state === 'forfeited'
        ? 'Usted canceló su cita de seguimiento sin costo y perdió ese beneficio: no hay otra cita sin costo ni reembolso.'
        : `Usted agendó su cita de seguimiento sin costo, ligada a la cita ${c.folio} y a este caso. Se atiende como cualquier otra cita.` }));
    if (follow) {
      parts.push(el('dl', { class: DL_WRAP }, ([['Folio', follow.folio], ['Fecha y horario', `${formatDate(follow.startAt)}, ${formatTime(follow.startAt)} a ${formatTime(follow.endAt)}`],
        ['Médico', `${follow.doctor}${follow.room ? `, ${follow.room}` : ''}`], ['Importe', 'Sin costo, sin línea de captura'], ['Estado', follow.status]] as [string, string][])
        .map(([k, v]) => el('div', { class: DL_ROW }, [el('dt', { class: DT, text: k }), el('dd', { class: DD, text: v })]))));
    }
    parts.push(el('a', { class: LINK_ACTION, text: 'Ver en Citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(c.freeFolio ?? c.folio)}` } }));
  }
  return el('section', { class: SECTION }, parts);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const back = el('a', { class: BACK, text: 'Volver al inicio', attrs: { href: '/final/paciente/inicio.html' } });
  if (state.status === 'loading') return main.replaceChildren(back, message('loading', 'Cargando el caso…'));
  if (state.status === 'failed') return main.replaceChildren(back, message('error', state.error), button('Intentar de nuevo', a.onRetry));
  const found = current();
  if (!found) return main.replaceChildren(back, message('error', 'No encontramos ese caso. Revise sus citas en «Citas».'));
  const c = found.item;
  const appt = appointment(c.folio);
  const parts: Node[] = [
    back,
    el('div', { class: TOP }, [
      heading('Consulta incompleta', `Caso ${c.folio}. La consulta no se pudo completar y su receta no se emitió.`, 'portal'),
      // The canvas pulls the chip 8 px up under the intro. xd
      el('div', { class: '-mt-2' }, [statusChip(stateText(c), STATE_TONE[stateKey(c)])]),
    ]),
  ];
  if (state.notice) {
    const note = message(state.failed ? 'error' : 'ok', state.notice);
    note.id = 'notice';
    note.tabIndex = -1;
    parts.push(note);
  }
  parts.push(facts(c, found.person, appt));
  const done = outcome();
  if (done) parts.push(done);
  else parts.push(...choice(c, appt?.price ?? 0, a));
  main.replaceChildren(el('div', { class: '@container flex max-w-225 flex-col' }, parts));
}
