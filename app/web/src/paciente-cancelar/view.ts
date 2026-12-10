// Owner: team front-paciente (UI-P06). Other teams change this file only through a reviewed PR.
// Draws «Cancelar cita»: online and before the start (D-36); an unpaid appointment refunds nothing and a free follow-up is lost (D-80).
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatDateTime, formatMoney, formatTime } from '../ui/format.js';
import { ACTION_PRIMARY, ACTION_QUIET } from '../ui/look-form.js';
import { DD, DL_ROW, DT, FORM_ACTS_STICKY, SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
import { freeKind } from '../paciente-comun/free.js';
import { BACK, DL_WRAP, TOP } from '../paciente-comun/look.js';
import { STATUS } from '../paciente-comun/records.js';
import { lowerFirst, sentence } from '../paciente-comun/texts.js';
import { consequences, refundSection } from './components/refund.js';
import { folio, state } from './state.js';

const back = (): HTMLElement => el('a', { class: BACK, text: 'Volver a Citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(folio)}` } });
const box = (text: string, id = ''): HTMLElement => notice('error', [text], { class: 'mb-6', attrs: id ? { id, tabindex: '-1', role: 'alert' } : { role: 'alert' } });

export function render(main: HTMLElement, onCancel: () => void): void {
  const a = state.appointment;
  const p = state.preview;
  if (state.status === 'loading') return main.replaceChildren(back(), message('loading', 'Cargando la cita…'));
  if (state.status === 'failed') return main.replaceChildren(back(), message('error', state.error));
  if (!a || !p) return main.replaceChildren(back(), message('error', 'No encontramos esa cita. Revise sus citas en «Citas».'));
  const started = Date.parse(a.startAt) <= Date.now();
  const title = state.done ? 'Cita cancelada' : started && a.statusNo <= 2 ? 'Esta cita ya no se puede cancelar'
    : !p.cancelable ? 'Esta cita no se puede cancelar' : a.freeOrigin ? 'Cancelación de una cita sin costo' : '¿Cancelar esta cita?';
  const parts: Node[] = [back(), el('div', { class: TOP }, [heading(title, formatDateTime(new Date().toISOString()), 'portal')])];
  const d = state.done;
  if (d) {
    const r = d.percent > 0 ? `Reembolso de ${formatMoney(d.amount)} (${d.percent}%): se procesa en línea.` : a.freeOrigin ? 'Sin reembolso: perdió la cita sin costo.' : p.refundable ? 'Sin reembolso (0%).' : 'Sin pago, no hay reembolso.';
    parts.push(el('div', { class: 'flex flex-col gap-3 border-t-2 border-line pt-5 pb-7' }, [
      el('p', { text: `La cita ${a.folio} quedó «${STATUS[4]}». ${r}`, attrs: { id: 'done-msg', tabindex: '-1', role: 'status' } }),
      el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3' }, [
        d.refundId !== undefined
          ? el('a', { class: ACTION_PRIMARY, text: 'Ver seguimiento del reembolso', attrs: { href: `/final/paciente/reembolsos.html?id=${d.refundId}` } })
          : el('a', { class: ACTION_PRIMARY, text: 'Ir a Citas', attrs: { href: '/final/paciente/citas.html' } }),
      ]),
    ]));
  } else if (!p.cancelable) {
    parts.push(box(started ? `${sentence(`No se puede cancelar: la cita empezó a las ${formatTime(a.startAt)}`)} Desde la hora de inicio ya no se puede cancelar en línea. No se cambió nada.` : p.reason ?? `Esta cita ya está en estado «${a.status}». Solo se cancelan las citas pendientes de pago o pagadas que aún no empiezan.`));
  }
  if (state.failed) parts.push(box(state.failed, 'failed'));
  if (a.freeOrigin && !d) parts.push(notice('info', [`Es una cita de ${freeKind(a)} sin costo, ligada a la cita original ${a.freeOrigin.folio}. Si la cancela, no hay reembolso (no pagó nada en esta cita) y pierde la cita sin costo.`], { class: 'mb-6' }));
  const data: [string, string][] = [
    ['Folio', a.folio], ['Paciente', a.person.isOwn ? a.person.name : `${a.person.name}, menor a su cargo`], ['Consulta', `${a.specialty} con ${a.doctor}`],
    ['Fecha y horario', `${formatDate(a.startAt)}, ${formatTime(a.startAt)} a ${formatTime(a.endAt)}`], ['Estado', d ? STATUS[4] ?? '' : a.status],
    a.freeOrigin ? ['Importe', 'Sin costo'] : ['Pagado', state.paidAt ? `${formatMoney(a.price)}, en línea, el ${lowerFirst(formatDateTime(state.paidAt))}` : 'Sin pago todavía'],
  ];
  parts.push(el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: 'La cita' }),
    el('dl', { class: DL_WRAP }, data.map(([k, v]) => el('div', { class: DL_ROW }, [el('dt', { class: DT, text: k }), el('dd', { class: DD, text: v })]))),
  ]));
  if (!d && p.cancelable) {
    if (!a.freeOrigin) parts.push(refundSection(p));
    const go = button(state.sending ? 'Cancelando…' : 'Cancelar la cita', onCancel);
    go.id = 'cancel-go';
    go.setAttribute('aria-disabled', String(state.sending));
    parts.push(consequences(p, Boolean(a.freeOrigin)), el('div', { class: FORM_ACTS_STICKY }, [go, el('a', { class: ACTION_QUIET, text: 'Volver sin cancelar', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(a.folio)}` } })]));
  }
  main.replaceChildren(el('div', { class: '@container flex max-w-225 flex-col' }, parts));
}
