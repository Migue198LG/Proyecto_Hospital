// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Draws «Citas sin costo»: search by patient number, the benefits with their deadline and the booking form.
import type { FreeBenefitItem } from '../../../shared/contract.js';
import { button, field, heading, message } from '../recepcion-comun/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { bookingForm, type BookingActions } from './components/booking-form.js';
import { REASON_TEXT, STATE_TEXT, state } from './state.js';

export interface ViewActions extends BookingActions {
  onPatient: (value: string) => void;
  onSearch: () => void;
  onStart: (folio: string) => void;
}

const when = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;

function row(x: FreeBenefitItem, a: ViewActions): HTMLElement {
  const b = state.booking?.benefit.folio === x.folio ? state.booking : undefined;
  const lines = [`${x.specialty} · ${x.originalDoctor} · cita original ${when(x.originalStartAt)}`,
    x.state === 'available' ? `Se puede agendar hasta ${when(x.deadline)}` : `${STATE_TEXT[x.state]}${x.freeFolio ? `: ${x.freeFolio}` : ''}`];
  const top = el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [
    el('div', { class: 'min-w-0' }, [el('p', { class: 'font-medium', text: `${x.folio} · ${REASON_TEXT[x.reason]}` }),
      ...lines.map((t) => el('p', { class: 'text-sm text-ink-soft', text: t }))]),
    ...(x.canBook && !b ? [button('Agendar', () => a.onStart(x.folio), false)] : []),
  ]);
  return el('li', { class: 'border-b border-line-soft py-3' }, b ? [top, bookingForm(b, a)] : [top]);
}

function results(a: ViewActions): HTMLElement[] {
  switch (state.status) {
    case 'idle': return [];
    case 'loading': return [message('loading', 'Buscando…')];
    case 'failed': return [message('error', state.loadError)];
    case 'ready':
      return [state.benefits.length ? el('ul', {}, state.benefits.map((x) => row(x, a))) : message('empty', 'Este paciente no tiene citas sin costo.')];
  }
}

export function render(main: HTMLElement, a: ViewActions): void {
  const search = el('form', { class: 'flex flex-wrap items-end gap-3', attrs: { novalidate: '' } }, [
    el('div', { class: 'w-56' }, [field({ id: 'patient', label: 'Número de paciente', type: 'number', value: state.patientId, error: state.patientError, onInput: a.onPatient })]),
    el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Buscar', attrs: { type: 'submit' } }),
  ]);
  search.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  const parts: HTMLElement[] = [heading('Citas sin costo', 'Seguimiento por consulta incompleta o reposición por inasistencia, dentro de las 48 horas, con el paciente presente.'), search];
  const d = state.done;
  if (d) parts.push(message('ok', `Cita sin costo ${d.folio} agendada para ${when(d.startAt)} (original ${d.originalFolio}).`));
  main.replaceChildren(...parts, el('section', { class: 'mt-6' }, results(a)));
}
