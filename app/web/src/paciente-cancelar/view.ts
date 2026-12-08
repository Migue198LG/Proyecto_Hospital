// Owner: team front-paciente (UI-P06). Other teams change this file only through a reviewed PR.
// Draws «Cancelar cita»: online and before the start (D-36); an unpaid appointment refunds nothing and a free follow-up is lost (D-80).
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatDateTime, formatMoney, formatTime } from '../ui/format.js';
import { STATUS } from '../paciente-comun/records.js';
import { lowerFirst, sentence } from '../paciente-comun/texts.js';
import { consequences, refundSection } from './components/refund.js';
import { folio, state } from './state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';
const PRIMARY = 'inline-flex min-h-11 items-center rounded-md bg-mint px-4 py-2 font-medium text-white';
const back = (): HTMLElement => el('a', { class: LINK, text: 'Volver a Citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(folio)}` } });
const box = (cls: string, text: string, id = ''): HTMLElement => el('p', { class: `rounded-md border px-4 py-3 ${cls}`, text, attrs: id ? { id, tabindex: '-1', role: 'alert' } : { role: 'alert' } });

export function render(main: HTMLElement, onCancel: () => void): void {
  const a = state.appointment;
  const p = state.preview;
  if (state.status === 'loading') return main.replaceChildren(back(), message('loading', 'Cargando la cita…'));
  if (state.status === 'failed') return main.replaceChildren(back(), message('error', state.error));
  if (!a || !p) return main.replaceChildren(back(), message('error', 'No encontramos esa cita. Revise sus citas en «Citas».'));
  const started = Date.parse(a.startAt) <= Date.now();
  const title = state.done ? 'Cita cancelada' : started && a.statusNo <= 2 ? 'Esta cita ya no se puede cancelar'
    : !p.cancelable ? 'Esta cita no se puede cancelar' : a.freeOrigin ? 'Cancelación de una cita sin costo' : '¿Cancelar esta cita?';
  const parts: Node[] = [back(), el('h1', { class: 'text-2xl font-semibold', text: title }), el('p', { class: 'text-ink-soft', text: formatDateTime(new Date().toISOString()) })];
  const d = state.done;
  if (d) {
    const r = d.percent > 0 ? `Reembolso de ${formatMoney(d.amount)} (${d.percent}%): se procesa en línea.` : a.freeOrigin ? 'Sin reembolso: perdió la cita sin costo.' : p.refundable ? 'Sin reembolso (0%).' : 'Sin pago, no hay reembolso.';
    parts.push(el('div', { class: 'flex flex-col gap-3 rounded-md bg-mint-bg px-4 py-3' }, [
      el('p', { text: `La cita ${a.folio} quedó «${STATUS[4]}». ${r}`, attrs: { id: 'done-msg', tabindex: '-1', role: 'status' } }),
      d.refundId !== undefined
        ? el('a', { class: PRIMARY + ' self-start', text: 'Ver seguimiento del reembolso', attrs: { href: `/final/paciente/reembolsos.html?id=${d.refundId}` } })
        : el('a', { class: PRIMARY + ' self-start', text: 'Ir a Citas', attrs: { href: '/final/paciente/citas.html' } }),
    ]));
  } else if (!p.cancelable) {
    parts.push(box('border-error text-error', started ? `${sentence(`No se puede cancelar: la cita empezó a las ${formatTime(a.startAt)}`)} Desde la hora de inicio ya no se puede cancelar en línea. No se cambió nada.` : p.reason ?? `Esta cita ya está en estado «${a.status}». Solo se cancelan las citas pendientes de pago o pagadas que aún no empiezan.`));
  }
  if (state.failed) parts.push(box('border-error text-error', state.failed, 'failed'));
  if (a.freeOrigin && !d) parts.push(el('p', { class: 'rounded-md bg-mint-bg px-4 py-3', text: `Es una cita de seguimiento sin costo, ligada a la cita original ${a.freeOrigin.folio}. Si la cancela, no hay reembolso (no pagó nada en esta cita) y pierde la cita sin costo.` }));
  const data: [string, string][] = [
    ['Folio', a.folio], ['Paciente', a.person.isOwn ? a.person.name : `${a.person.name}, menor a su cargo`], ['Consulta', `${a.specialty} con ${a.doctor}`],
    ['Fecha y horario', `${formatDate(a.startAt)}, ${formatTime(a.startAt)} a ${formatTime(a.endAt)}`], ['Estado', d ? STATUS[4] ?? '' : a.status],
    a.freeOrigin ? ['Importe', 'Sin costo'] : ['Pagado', state.paidAt ? `${formatMoney(a.price)}, en línea, el ${lowerFirst(formatDateTime(state.paidAt))}` : 'Sin pago todavía'],
  ];
  parts.push(el('section', { class: 'flex flex-col gap-2' }, [
    el('h2', { class: 'text-xl font-semibold', text: 'La cita' }),
    el('dl', {}, data.map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })]))),
  ]));
  if (!d && p.cancelable) {
    if (!a.freeOrigin) parts.push(refundSection(p));
    const go = button(state.sending ? 'Cancelando…' : 'Cancelar la cita', onCancel);
    go.id = 'cancel-go';
    go.setAttribute('aria-disabled', String(state.sending));
    parts.push(consequences(p, Boolean(a.freeOrigin)), el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3' }, [go, el('a', { class: LINK, text: 'Volver sin cancelar', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(a.folio)}` } })]));
  }
  main.replaceChildren(el('div', { class: 'mx-auto flex max-w-2xl flex-col gap-5' }, parts));
}
