// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// Draws «Revisión»: the facts, the confirmation and «Su cita».
import type { SessionPatient } from '../../../shared/contract.js';
import { button, heading } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { isoAt } from '../ui/days.js';
import { formatDay, formatMoney, formatTime } from '../ui/format.js';
import { ACTION_PRIMARY, ACTION_QUIET } from '../ui/look-form.js';
import { docAside } from '../paciente-comun/doc.js';
import { ACTION_BAR_AFTER_ALERT, COLS, DOC_WRAP, FORM, MTOTAL, TOP } from '../paciente-comun/look.js';
import { kindOf } from '../paciente-comun/free.js';
import { flowSteps } from '../paciente-comun/steps.js';
import type { BookingDraft } from '../paciente-comun/draft.js';
import { alert } from './components/alert.js';
import { facts } from './components/facts.js';
import { backHref, state } from './state.js';
import { FORM_ACTS_STICKY } from '../ui/look-list.js';

export interface ViewActions {
  onConfirm: () => void;
  onOtherHour: () => void;
}

function summary(d: BookingDraft, total: string): HTMLElement {
  const hour = `${formatTime(isoAt(d.day, d.start))} a ${formatTime(isoAt(d.day, d.start + 120))}${state.outcome === 'taken' ? ' (ya no disponible)' : ''}`;
  const rows: [string, string][] = [['Paciente', d.personName], ['Especialidad', d.specialty], ['Médico', d.doctor], ['Fecha', formatDay(d.day)], ['Horario', hour], ['Consultorio', 'Por asignar']];
  const payLine = d.caseId ? 'Sin costo: no hay línea de captura ni plazo de pago.' : 'Tendrá 8 horas para pagarla.';
  return docAside({ label: 'Su cita', title: 'Su cita', meta: 'Folio: se asigna al confirmar', rows, sum: ['Consulta', total], payLine }, []);
}

function primary(d: BookingDraft, a: ViewActions): HTMLElement {
  if (state.outcome === 'taken') {
    const link = el('a', { class: ACTION_PRIMARY, text: 'Elegir otro horario', attrs: { href: backHref(d) } });
    link.addEventListener('click', a.onOtherHour);
    return link;
  }
  if (state.outcome === 'pending') return el('a', { class: ACTION_PRIMARY, text: 'Ver mis citas', attrs: { href: '/final/paciente/citas.html' } });
  const go = button(state.sending ? 'Confirmando…' : d.caseId ? `Confirmar cita de ${kindOf(d.freeReason)}` : 'Confirmar cita', a.onConfirm);
  go.id = 'confirm';
  if (state.sending) go.setAttribute('aria-disabled', 'true');
  return go;
}

export function render(main: HTMLElement, people: SessionPatient[], d: BookingDraft, a: ViewActions): void {
  const person = people.find((p) => p.patientId === d.patientId);
  const first = people.length > 1 ? 'Persona, médico y horario' : 'Médico y horario';
  const total = d.caseId ? 'Sin costo' : formatMoney(d.price);
  const steps = flowSteps('Pasos para agendar', [{ name: first, href: backHref(d) }, { name: 'Revisión' }], 1);
  const parts: Node[] = [
    el('div', { class: TOP }, [heading('Revisión', 'Revise los datos de su consulta y confirme la cita.', 'portal')]),
    facts(d, person),
    el('p', { class: 'border-t-2 border-line pt-6 text-md text-ink-soft', text: d.caseId ? `Al confirmar se crea su cita de ${kindOf(d.freeReason)} sin costo, ligada a su cita original${d.freeReason === 'no_show' ? '' : ' y al caso'}.` : 'Al confirmar se crea la cita y su línea de captura. Todavía no se cobra nada.' }),
  ];
  const notice = alert(d, person);
  if (notice) parts.push(notice);
  parts.push(el('div', { class: notice ? ACTION_BAR_AFTER_ALERT : FORM_ACTS_STICKY }, [
    el('p', { class: MTOTAL }, [el('span', { text: 'Consulta: ' }), el('strong', { class: 'font-semibold', text: total })]),
    el('a', { class: ACTION_QUIET, text: `Anterior: ${first.toLowerCase()}`, attrs: { href: backHref(d) } }), primary(d, a),
  ]));
  main.replaceChildren(steps, el('div', { class: COLS }, [
    el('div', { class: `${FORM} gap-6` }, parts), el('div', { class: DOC_WRAP }, [summary(d, total)]),
  ]));
}
