// Owner: team front-paciente (UI-P08). Other teams change this file only through a reviewed PR.
// Detail of one refund with its three steps: right to a refund, in process, done (D-04; simulated, D-38).
import type { RefundItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDateTime, formatMoney, formatTime } from '../../ui/format.js';
import { ACTION_QUIET, LINK_ACTION } from '../../ui/look-form.js';
import { linkButton } from '../../ui/list-row.js';
import { ACTS, DD, DL_ROW, DT, SECTION, statusChip } from '../../ui/look-list.js';
import { DL_WRAP, SECTION_TITLE } from '../../paciente-comun/look.js';
import { lowerFirst, sentence } from '../../paciente-comun/texts.js';
import { ORIGIN } from '../state.js';
import { summaryRow } from './summary.js';

const STEP = 'grid grid-cols-[32px_minmax(0,1fr)_auto] items-start gap-x-3.5 gap-y-1 border-b border-line-soft py-3.5 @max-[521px]:grid-cols-[32px_minmax(0,1fr)]';
const at = (iso: string): string => lowerFirst(formatDateTime(iso));

function data(r: RefundItem): [string, string][] {
  if (r.origin === 'incomplete_consultation') {
    return [['Pago verificado de la consulta', formatMoney(r.paidAmount)], ['Solicitado', formatDateTime(r.requestedAt)], ['Reembolso que le corresponde', `${formatMoney(r.amount)} (100%), sin importar la anticipación`]];
  }
  const how = r.origin === 'doctor_cancellation' ? ', por el médico, con aprobación de recepción' : r.percent === 100 ? ', con 48 horas o más de anticipación' : r.percent === 50 ? ', de 24 a menos de 48 horas antes' : '';
  return [
    ['Pagado', `${formatMoney(r.paidAmount)}, en línea`],
    ['Cancelada', `${formatDateTime(r.requestedAt)}${how}`],
    ['Reembolso que le corresponde', `${formatMoney(r.amount)} (${r.percent}%)${r.origin === 'doctor_cancellation' ? ', sin importar la anticipación' : ''}`],
  ];
}

function steps(r: RefundItem): [string, string, string, boolean][] {
  const done = r.state === 'completed';
  const first = r.origin === 'incomplete_consultation'
    ? `Usted eligió «Solicitar reembolso» el ${at(r.requestedAt)}. Le corresponde el 100% del pago de la consulta: ${formatMoney(r.amount)}. El caso quedó cerrado.`
    : r.origin === 'doctor_cancellation'
      ? `Recepción aprobó la cancelación de ${r.doctor} el ${at(r.requestedAt)}. Cuando el médico cancela, le corresponde el 100%: ${formatMoney(r.amount)}.`
      : sentence(`${r.percent}% de lo pagado, ${formatMoney(r.amount)}. ${formatDateTime(r.requestedAt)}`);
  return [
    ['Derecho a reembolso', first, 'Hecho', true],
    ['En proceso', done ? 'Procesado en línea.' : sentence(`El reembolso se está procesando en línea desde las ${formatTime(r.requestedAt)}`), done ? 'Hecho' : 'En curso', done],
    ['Reembolso realizado', done && r.executedAt ? sentence(`Se reembolsaron ${formatMoney(r.amount)} el ${at(r.executedAt)}`) : 'Aquí verá la fecha y el monto cuando se confirme.', done ? 'Hecho' : 'Pendiente', done],
  ];
}

export function detail(r: RefundItem, many: boolean, onList: () => void): HTMLElement[] {
  const parts: HTMLElement[] = [];
  if (many) {
    const back = linkButton('Volver a sus reembolsos', onList);
    back.id = 'to-list';
    parts.push(back);
  }
  parts.push(
    el('section', { class: SECTION }, [
      el('h2', { class: SECTION_TITLE, text: ORIGIN[r.origin], attrs: { id: 'refund-title', tabindex: '-1' } }),
      summaryRow(r),
      el('dl', { class: DL_WRAP }, data(r).map(([k, v]) => el('div', { class: DL_ROW }, [el('dt', { class: DT, text: k }), el('dd', { class: DD, text: v })]))),
    ]),
    el('section', { class: SECTION }, [
      el('h2', { class: SECTION_TITLE, text: 'Seguimiento' }),
      el('ol', { class: 'max-w-190' }, steps(r).map(([name, text, st, ok], i) => el('li', { class: STEP }, [
        el('span', { class: 'text-lg font-semibold text-ink-soft', text: String(i + 1), attrs: { 'aria-hidden': 'true' } }),
        el('div', { class: 'min-w-0' }, [el('p', { class: 'block text-lg font-medium', text: name }), el('p', { class: 'block max-w-[60ch] text-base text-ink-soft', text })]),
        el('span', { class: '@max-[521px]:col-start-2' }, [statusChip(st, ok ? 'done' : st === 'En curso' ? 'normal' : 'soft')]),
      ]))),
    ]),
    el('div', { class: ACTS }, [
      ...(r.origin === 'incomplete_consultation' ? [el('a', { class: ACTION_QUIET, text: `Ver caso ${r.folio}`, attrs: { href: `/final/paciente/consulta-incompleta.html?caso=${encodeURIComponent(r.folio)}` } })] : []),
      el('a', { class: LINK_ACTION, text: 'Ir a Citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(r.folio)}` } }),
    ]),
  );
  return parts;
}
