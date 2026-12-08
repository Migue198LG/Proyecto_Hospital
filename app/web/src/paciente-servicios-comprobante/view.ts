// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Draws the service purchase receipt: what was paid, each service's hour, place and arrival, and the printable summary.
import type { PatientServiceItem, SessionPatient } from '../../../shared/contract.js';
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { addHours } from '../ui/days.js';
import { formatDateTime, formatMoney, formatTime } from '../ui/format.js';
import { pdfNote } from '../paciente-comun/pdf.js';
import { lineWhen } from '../paciente-comun/purchase.js';
import { firstName } from '../paciente-comun/records.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { lowerFirst, sentence } from '../paciente-comun/texts.js';
import { fresh, state } from './state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

const item = (title: string, ...body: Node[]): HTMLElement => el('li', { class: 'grid gap-1 border-b border-line-soft py-3 sm:grid-cols-[11rem_1fr]' }, [el('strong', { text: title }), el('div', {}, body)]);
const row = (k: string, v: string): HTMLElement => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })]);

// Each service says its own payment state: a purchase registered at the hospital is pending until the cashier collects it (D-83) xd
const lineState = (l: PatientServiceItem): string => (l.paid ? 'Pagado' : 'Pendiente de cobro');

function paidText(lines: PatientServiceItem[]): string {
  const f = lines.find((l) => l.paid);
  if (!f) return 'Pendiente de cobro en caja';
  const at = f?.paidAt ?? f?.purchasedAt;
  return `${f?.paymentChannel === 'cashier' ? 'En caja' : 'En línea'}${at ? `, el ${lowerFirst(formatDateTime(at))}` : ''}`;
}

function body(p: SessionPatient, lines: PatientServiceItem[], total: number): HTMLElement {
  const kid = !p.isOwn;
  return el('ul', {}, [
    item(lines.every((l) => l.paid) ? 'Pagado' : 'Total', el('p', { text: `${formatMoney(total)}. ${sentence(paidText(lines))}` })),
    ...lines.map((l) => item(l.service,
      el('p', { text: `${l.startAt ? lineWhen(l.startAt) : 'Sin horario'}, ${l.laboratory}. ${lineState(l)}.` }),
      el('p', { text: l.startAt ? `Llegada en recepción entre ${formatTime(addHours(l.startAt, -0.25))} y ${formatTime(addHours(l.startAt, 0.25))}${kid ? `, con la identificación oficial de quien acompaña a ${firstName(p)}` : ', con una identificación oficial'}.` : '' }))),
    item('Técnico', el('p', { text: `Al registrar ${kid ? 'la' : 'su'} llegada, recepción asigna un técnico del laboratorio.` })),
    item('Sin cancelación', el('p', { text: 'Los servicios no se cancelan ni se reembolsan. Si nadie registra la llegada a tiempo, el servicio queda «No acudió» y no se devuelve el pago.' })),
  ]);
}

export function render(main: HTMLElement, people: SessionPatient[], a: { onPdf: () => void; onRetry: () => void }): void {
  const back = el('a', { class: LINK, text: 'Ir a Servicios', attrs: { href: '/final/paciente/servicios.html' } });
  if (state.status === 'loading') return main.replaceChildren(message('loading', 'Cargando su compra…'));
  if (state.status === 'failed') return main.replaceChildren(message('error', state.error), button('Intentar de nuevo', a.onRetry));
  const p = state.person;
  const lines = state.lines;
  const first = lines[0];
  if (!p || !first) return main.replaceChildren(el('div', { class: 'flex flex-col gap-3' }, [message('error', 'No encontramos esa compra. Revise sus servicios en «Servicios».'), back]));
  const total = lines.reduce((t, l) => t + l.price, 0);
  const allPaid = lines.every((l) => l.paid);
  const parts: Node[] = [];
  if (fresh) parts.push(flowSteps('Pasos para comprar servicios', [{ name: people.length > 1 ? 'Persona y servicios' : 'Servicios' }, { name: 'Fecha y horario' }, { name: 'Revisión y pago' }], 3));
  parts.push(
    el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [
      el('div', {}, [el('h1', { class: 'text-2xl font-semibold', text: fresh && allPaid ? 'Pago verificado: su compra está hecha' : 'Comprobante de compra', attrs: { id: 'title', tabindex: '-1' } }),
        el('p', { class: 'text-ink-soft', text: `Folio ${first.folio}.${fresh ? ' Sus servicios quedaron «Por realizar».' : ''}` })]),
      el('span', { class: `font-medium ${allPaid ? 'text-mint' : 'text-amber'}`, text: allPaid ? 'Pagada' : 'Pendiente de cobro' }),
    ]),
    body(p, lines, total),
  );
  const pdf = button('Descargar comprobante (PDF)', a.onPdf, false);
  pdf.id = 'pdf';
  parts.push(el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3' }, [pdf, back]));
  const note = pdfNote(first.folio);
  if (note) parts.push(note);
  const aside = el('aside', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-5', attrs: { 'aria-label': 'Comprobante de compra' } }, [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-2' }, [el('h2', { class: 'text-xl font-semibold', text: 'Comprobante de compra' }), el('span', { class: 'text-sm text-ink-soft', text: `Folio ${first.folio}` })]),
    el('dl', {}, [row('Paciente', p.name), ...lines.map((l) => row(l.service, `${l.startAt ? lineWhen(l.startAt) : 'Sin horario'}, ${l.laboratory}`))]),
    el('dl', { attrs: { 'aria-label': 'Precios' } }, lines.map((l) => row(l.service, `${formatMoney(l.price)}, ${lowerFirst(lineState(l))}`))),
    el('p', { class: 'flex justify-between text-lg' }, [el('span', { text: allPaid ? 'Total pagado' : 'Total' }), el('strong', { text: formatMoney(total) })]),
    el('p', { class: 'text-sm', text: allPaid ? `${sentence(paidText(lines))} No se cobra otra vez en caja.` : 'Lo pendiente se paga en caja antes de realizar el servicio.' }),
  ]);
  main.replaceChildren(el('div', { class: 'grid gap-8 lg:grid-cols-[minmax(0,1fr)_22rem]' }, [
    el('div', { class: 'flex min-w-0 flex-col gap-6 print:hidden' }, parts), el('div', { class: 'lg:self-start' }, [aside]),
  ]));
}
