// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR. xd
// The receipt's pieces: «Sus servicios» with each state, the notes under it and the «Comprobante de compra» panel. xd
import type { PatientServiceItem, SessionPatient } from '../../../../shared/contract.js';
import { addHours } from '../../ui/days.js';
import { el } from '../../ui/dom.js';
import { formatDateTime, formatMoney, formatTime } from '../../ui/format.js';
import { ROW, ROWS, ROW_END, ROW_META, ROW_NAME, SECTION, SECTION_HELP, SECTION_TITLE, statusChip } from '../../ui/look-list.js';
import { lineWhen, purchasePanel } from '../../paciente-comun/purchase.js';
import { firstName } from '../../paciente-comun/records.js';
import { lowerFirst, sentence } from '../../paciente-comun/texts.js';

// Each service says its own payment state: a purchase registered at the hospital is pending until the cashier collects it (D-83) xd
const lineState = (l: PatientServiceItem): string => (l.paid ? 'Pagado' : 'Pendiente de cobro');

function paidText(lines: PatientServiceItem[]): string {
  const f = lines.find((l) => l.paid);
  if (!f) return 'Pendiente de cobro en caja';
  const at = f.paidAt ?? f.purchasedAt;
  return `${f.paymentChannel === 'cashier' ? 'En caja' : 'En línea'}${at ? `, el ${lowerFirst(formatDateTime(at))}` : ''}`;
}

function serviceRow(p: SessionPatient, l: PatientServiceItem): HTMLElement {
  const meta = (text: string): HTMLElement => el('span', { class: ROW_META, text });
  const arrival = l.startAt ? `Llegada en recepción entre ${formatTime(addHours(l.startAt, -0.25))} y ${formatTime(addHours(l.startAt, 0.25))}${p.isOwn ? ', con una identificación oficial' : `, con la identificación oficial de quien acompaña a ${firstName(p)}`}.` : '';
  return el('li', { class: ROW }, [
    el('span', { class: 'min-w-0' }, [el('span', { class: ROW_NAME, text: l.service }), meta(`${l.startAt ? lineWhen(l.startAt) : 'Sin horario'}, ${l.laboratory}`), ...(arrival ? [meta(arrival)] : [])]),
    el('span', { class: ROW_END }, [statusChip(lineState(l), l.paid ? 'normal' : 'warn')]),
  ]);
}

/** «Sus servicios» with what was paid under it, and the notes after it. xd */
export function servicesBlock(p: SessionPatient, lines: PatientServiceItem[], total: number): HTMLElement[] {
  const label = lines.every((l) => l.paid) ? 'Pagado' : 'Total';
  const note = (title: string, text: string): HTMLElement => el('p', { class: 'max-w-[75ch] leading-snug' }, [el('strong', { class: 'font-semibold text-ink', text: title }), ` ${text}`]);
  return [
    el('section', { class: SECTION, attrs: { 'aria-labelledby': 'services-title' } }, [
      el('h2', { class: SECTION_TITLE, text: 'Sus servicios', attrs: { id: 'services-title' } }),
      el('ul', { class: ROWS }, lines.map((l) => serviceRow(p, l))),
      el('p', { class: SECTION_HELP }, [el('strong', { class: 'font-semibold text-ink', text: label }), ` ${formatMoney(total)}. ${sentence(paidText(lines))}`]),
    ]),
    el('section', { class: 'flex flex-col gap-1 border-t border-line-soft pt-5 text-sm text-ink-soft', attrs: { 'aria-label': 'Información adicional' } }, [
      note('Técnico', `Al registrar ${p.isOwn ? 'su' : 'la'} llegada, recepción asigna un técnico del laboratorio.`),
      note('Sin cancelación', 'Los servicios no se cancelan ni se reembolsan. Si nadie registra la llegada a tiempo, el servicio queda «No acudió» y no se devuelve el pago.'),
    ]),
  ];
}

/** The «Comprobante de compra» panel beside the page. xd */
export function receiptPanel(p: SessionPatient, lines: PatientServiceItem[], total: number, folio: string): HTMLElement {
  const allPaid = lines.every((l) => l.paid);
  return purchasePanel({
    label: 'Comprobante de compra', meta: `Folio ${folio}`, strongMeta: true,
    details: [['Paciente', p.name], ...lines.map((l): [string, string] => [l.service, `${l.startAt ? lineWhen(l.startAt) : 'Sin horario'}, ${l.laboratory}`])],
    prices: lines.map((l): [string, string] => [l.service, `${formatMoney(l.price)}, ${lowerFirst(lineState(l))}`]),
    totalLabel: allPaid ? 'Total pagado' : 'Total', total: formatMoney(total),
    payLine: allPaid ? `${sentence(paidText(lines))} No se cobra otra vez en caja.` : 'Lo pendiente se paga en caja antes de realizar el servicio.',
  });
}
