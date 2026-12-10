// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// Draws «Comprobante de cita»: title and status, the payment or what was settled, notes and the receipt.
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import type { SessionPatient } from '../../../shared/contract.js';
import { LINK_ACTION } from '../ui/look-form.js';
import { INTRO_PORTAL, TITLE_PORTAL } from '../ui/look-frame.js';
import { COLS, DOC_WRAP, FORM, MORE_ACTIONS, TOP } from '../paciente-comun/look.js';
import { more } from '../paciente-comun/more.js';
import { freeKind } from '../paciente-comun/free.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { refundPolicy, statusLabelLg } from '../paciente-comun/texts.js';
import type { Appointment } from '../paciente-comun/records.js';
import { pdfNote } from '../paciente-comun/pdf.js';
import { receipt } from './components/aside.js';
import { arrivalWindow, settled } from './components/outcome.js';
import { payment, type PaymentActions } from './components/payment.js';
import { pendingPhase, state } from './state.js';

const ACTIONS = `${MORE_ACTIONS} print:hidden`;

export interface ViewActions extends PaymentActions {
  onPdf: () => void;
  onRetry: () => void;
}

function title(a: Appointment): string {
  if (state.phase === 'free') return `Su cita de ${freeKind(a)} está agendada`;
  if (state.phase === 'paid') return state.justPaid ? 'Pago verificado: su cita está pagada' : 'Su cita está pagada';
  return state.phase === 'expired' ? 'Su cita se canceló por falta de pago' : 'Su cita está agendada: falta pagarla';
}

function notes(a: Appointment): HTMLElement | undefined {
  if (state.phase === 'expired' || state.phase === 'free') return undefined;
  const kid = !a.person.isOwn;
  const parts: Node[] = [];
  if (pendingPhase()) {
    parts.push(el('p', {}, [el('strong', { class: 'font-semibold text-ink', text: 'Recuerde: ' }), `registre ${kid ? 'la' : 'su'} llegada en recepción con una identificación oficial${kid ? ' (la de quien acompaña al menor como tutor)' : ''}. Tiene 15 minutos de tolerancia (${arrivalWindow(a)}). Después, la cita se marca «No acudió» y no hay reembolso.`]));
  }
  parts.push(more('Ver política de cancelación', 'Ocultar política de cancelación', [
    el('p', { text: 'Puede cancelar en línea, en «Citas», antes de la consulta. De la consulta se le devuelve:' }),
    el('ul', { class: 'flex list-disc flex-col gap-1 pl-6' }, refundPolicy(a.startAt, 0).map((t) => el('li', { text: t }))),
    el('p', { text: 'Las citas no se cambian de fecha. Si necesita otra fecha, cancele esta cita y agende una nueva.' }),
  ]));
  return el('section', { class: 'flex flex-col gap-1 border-t border-line-soft pt-5 text-sm text-ink-soft', attrs: { 'aria-label': 'Información adicional' } }, parts);
}

export function render(main: HTMLElement, people: SessionPatient[], a: ViewActions): void {
  const back = el('a', { class: LINK_ACTION, text: 'Ir a mis citas', attrs: { href: '/final/paciente/citas.html' } });
  if (state.phase === 'loading') return main.replaceChildren(message('loading', 'Cargando su cita…'));
  if (state.phase === 'failedLoad') return main.replaceChildren(message('error', state.error), button('Intentar de nuevo', a.onRetry));
  const appt = state.appointment;
  if (state.phase === 'missing' || !appt) return main.replaceChildren(el('div', { class: 'flex flex-col gap-3' }, [message('error', 'No encontramos esa cita. Revise sus citas en «Citas».'), back]));
  // Both steps are done once the appointment exists: no step is the current one. xd
  const steps = flowSteps('Pasos para agendar', [{ name: people.length > 1 ? 'Persona, médico y horario' : 'Médico y horario' }, { name: 'Revisión' }], 2);
  const parts: Node[] = [
    el('div', { class: TOP }, [
      el('div', {}, [el('h1', { class: TITLE_PORTAL, text: title(appt), attrs: { id: 'title', tabindex: '-1' } }), el('p', { class: INTRO_PORTAL, text: `Folio ${appt.folio}.` })]),
      el('div', { class: '-mt-2' }, [statusLabelLg(appt)]),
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
  actions.push(el('a', { class: LINK_ACTION, text: 'Ir a mis citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(appt.folio)}` } }));
  parts.push(el('div', { class: ACTIONS }, actions));
  const note = state.phase === 'paid' ? pdfNote(appt.folio) : undefined;
  if (note) parts.push(note);
  main.replaceChildren(steps, el('div', { class: COLS }, [
    el('div', { class: `${FORM} gap-5 print:hidden` }, parts), el('div', { class: DOC_WRAP }, [receipt(appt)]),
  ]));
}
