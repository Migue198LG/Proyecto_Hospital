// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// Draws «Revisión»: the facts, the confirmation and «Su cita».
import type { SessionPatient } from '../../../shared/contract.js';
import { button } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { isoAt } from '../ui/days.js';
import { formatDay, formatMoney, formatTime } from '../ui/format.js';
import type { BookingDraft } from '../paciente-comun/draft.js';
import { alert } from './components/alert.js';
import { facts } from './components/facts.js';
import { backHref, state } from './state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export interface ViewActions {
  onConfirm: () => void;
  onOtherHour: () => void;
}

function summary(d: BookingDraft, total: string): HTMLElement {
  const hour = `${formatTime(isoAt(d.day, d.start))} a ${formatTime(isoAt(d.day, d.start + 120))}${state.outcome === 'taken' ? ' (ya no disponible)' : ''}`;
  const rows: [string, string][] = [['Paciente', d.personName], ['Especialidad', d.specialty], ['Médico', d.doctor], ['Fecha', formatDay(d.day)], ['Horario', hour], ['Consultorio', 'Por asignar']];
  return el('aside', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-5', attrs: { 'aria-label': 'Su cita' } }, [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-2' }, [el('h2', { class: 'text-xl font-semibold', text: 'Su cita' }), el('span', { class: 'text-sm text-ink-soft', text: 'Folio: se asigna al confirmar' })]),
    el('dl', {}, rows.map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })]))),
    el('p', { class: 'flex justify-between text-lg' }, [el('span', { text: 'Consulta' }), el('strong', { text: total })]),
    el('p', { class: 'text-sm', text: d.caseId ? 'Sin costo: no hay línea de captura ni plazo de pago.' : 'Tendrá 8 horas para pagarla.' }),
  ]);
}

function primary(d: BookingDraft, a: ViewActions): HTMLElement {
  if (state.outcome === 'taken') {
    const link = el('a', { class: 'inline-flex min-h-11 items-center rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Elegir otro horario', attrs: { href: backHref(d) } });
    link.addEventListener('click', a.onOtherHour);
    return link;
  }
  if (state.outcome === 'pending') return el('a', { class: 'inline-flex min-h-11 items-center rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Ver mis citas', attrs: { href: '/final/paciente/citas.html' } });
  const go = button(state.sending ? 'Confirmando…' : d.caseId ? 'Confirmar cita de seguimiento' : 'Confirmar cita', a.onConfirm);
  go.id = 'confirm';
  if (state.sending) go.setAttribute('aria-disabled', 'true');
  return go;
}

export function render(main: HTMLElement, people: SessionPatient[], d: BookingDraft, a: ViewActions): void {
  const person = people.find((p) => p.patientId === d.patientId);
  const first = people.length > 1 ? 'Persona, médico y horario' : 'Médico y horario';
  const total = d.caseId ? 'Sin costo' : formatMoney(d.price);
  const parts: Node[] = [
    el('nav', { attrs: { 'aria-label': 'Pasos para agendar' } }, [el('ol', { class: 'flex flex-wrap gap-x-6 gap-y-1 text-sm' }, [
      el('li', {}, [el('a', { class: 'text-mint underline underline-offset-4', text: `1. ${first}`, attrs: { href: backHref(d) } })]),
      el('li', { class: 'font-semibold text-mint', text: '2. Revisión', attrs: { 'aria-current': 'step' } }),
    ])]),
    el('div', {}, [el('h1', { class: 'text-2xl font-semibold', text: 'Revisión' }), el('p', { class: 'text-ink-soft', text: 'Revise los datos de su consulta y confirme la cita.' })]),
    facts(d, person),
    el('p', { text: d.caseId ? 'Al confirmar se crea su cita de seguimiento sin costo, ligada a su cita original y al caso.' : 'Al confirmar se crea la cita y su línea de captura. Todavía no se cobra nada.' }),
  ];
  const notice = alert(d, person);
  if (notice) parts.push(notice);
  parts.push(el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3 border-t border-line-soft pt-4' }, [
    el('p', { class: 'text-lg lg:hidden' }, ['Consulta: ', el('strong', { text: total })]),
    el('a', { class: LINK, text: `Anterior: ${first.toLowerCase()}`, attrs: { href: backHref(d) } }), primary(d, a),
  ]));
  main.replaceChildren(el('div', { class: 'grid gap-8 lg:grid-cols-[minmax(0,1fr)_20rem]' }, [
    el('div', { class: 'flex min-w-0 flex-col gap-6' }, parts), el('div', { class: 'lg:sticky lg:top-4 lg:self-start' }, [summary(d, total)]),
  ]));
}
