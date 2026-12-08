// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// Draws «Comprobante de cita»: title and status, the payment or what was settled, notes and the receipt.
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { refundPolicy, statusClass, statusText } from '../paciente-comun/texts.js';
import type { Appointment } from '../paciente-comun/records.js';
import { pdfNote } from '../paciente-comun/pdf.js';
import { receipt } from './components/aside.js';
import { arrivalWindow, settled } from './components/outcome.js';
import { payment, type PaymentActions } from './components/payment.js';
import { pendingPhase, state } from './state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export interface ViewActions extends PaymentActions {
  onPdf: () => void;
  onRetry: () => void;
}

function title(): string {
  if (state.phase === 'free') return 'Su cita de seguimiento está agendada';
  if (state.phase === 'paid') return state.justPaid ? 'Pago verificado: su cita está pagada' : 'Su cita está pagada';
  return state.phase === 'expired' ? 'Su cita se canceló por falta de pago' : 'Su cita está agendada: falta pagarla';
}

function notes(a: Appointment): HTMLElement | undefined {
  if (state.phase === 'expired' || state.phase === 'free') return undefined;
  const kid = !a.person.isOwn;
  const parts: Node[] = [];
  if (pendingPhase()) {
    parts.push(el('p', {}, [el('strong', { text: 'Recuerde: ' }), `registre ${kid ? 'la' : 'su'} llegada en recepción con una identificación oficial${kid ? ' (la de quien acompaña al menor como tutor)' : ''}. Tiene 15 minutos de tolerancia (${arrivalWindow(a)}). Después, la cita se marca «No acudió» y no hay reembolso.`]));
  }
  parts.push(el('details', {}, [
    el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Ver política de cancelación' }),
    el('p', { text: 'Puede cancelar en línea, en «Citas», antes de la consulta. De la consulta se le devuelve:' }),
    el('ul', { class: 'list-disc pl-6' }, refundPolicy(a.startAt, 0).map((t) => el('li', { text: t }))),
    el('p', { text: 'Las citas no se cambian de fecha. Si necesita otra fecha, cancele esta cita y agende una nueva.' }),
  ]));
  return el('section', { class: 'flex flex-col gap-2', attrs: { 'aria-label': 'Información adicional' } }, parts);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const back = el('a', { class: LINK, text: 'Ir a mis citas', attrs: { href: '/final/paciente/citas.html' } });
  if (state.phase === 'loading') return main.replaceChildren(message('loading', 'Cargando su cita…'));
  if (state.phase === 'failedLoad') return main.replaceChildren(message('error', state.error), button('Intentar de nuevo', a.onRetry));
  const appt = state.appointment;
  if (state.phase === 'missing' || !appt) return main.replaceChildren(el('div', { class: 'flex flex-col gap-3' }, [message('error', 'No encontramos esa cita. Revise sus citas en «Citas».'), back]));
  const parts: Node[] = [
    el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [
      el('div', {}, [el('h1', { class: 'text-2xl font-semibold', text: title(), attrs: { id: 'title', tabindex: '-1' } }), el('p', { class: 'text-ink-soft', text: `Folio ${appt.folio}.` })]),
      el('span', { class: `font-medium ${statusClass(appt)}`, text: statusText(appt) }),
    ]),
    pendingPhase() ? payment(appt, a) : settled(appt),
  ];
  const extra = notes(appt);
  if (extra) parts.push(extra);
  const actions: Node[] = [];
  // The server issues the PDF only once the appointment is paid (D-52) xd
  if (state.phase === 'paid') {
    const pdf = button('Descargar comprobante (PDF)', a.onPdf, false);
    pdf.id = 'pdf';
    actions.push(pdf);
  }
  actions.push(el('a', { class: LINK, text: 'Ir a mis citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(appt.folio)}` } }));
  parts.push(el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3 print:hidden' }, actions));
  const note = state.phase === 'paid' ? pdfNote(appt.folio) : undefined;
  if (note) parts.push(note);
  main.replaceChildren(el('div', { class: 'grid gap-8 lg:grid-cols-[minmax(0,1fr)_22rem]' }, [
    el('div', { class: 'flex min-w-0 flex-col gap-6 print:hidden' }, parts), el('div', { class: 'lg:self-start' }, [receipt(appt)]),
  ]));
}
