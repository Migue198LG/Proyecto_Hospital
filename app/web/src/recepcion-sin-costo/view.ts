// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Draws «Citas sin costo»: search by patient number, the benefits with their deadline and the booking form.
import type { FreeBenefitItem } from '../../../shared/contract.js';
import { field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { linkButton, listRow } from '../ui/list-row.js';
import { ACTION_QUIET } from '../ui/look-form.js';
import { FILTER_FIELD, FILTERS, ROWS, SECTION } from '../ui/look-list.js';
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
  const lines = [`${x.specialty} con ${x.originalDoctor}; cita original ${when(x.originalStartAt)}`,
    x.state === 'available' ? `Se puede agendar hasta ${when(x.deadline)}` : `${STATE_TEXT[x.state]}${x.freeFolio ? `: ${x.freeFolio}` : ''}`];
  return listRow(`${x.folio}: ${REASON_TEXT[x.reason]}`, lines, x.canBook && !b ? [linkButton('Agendar', () => a.onStart(x.folio))] : [], b ? bookingForm(b, a) : undefined);
}

function results(a: ViewActions): HTMLElement[] {
  switch (state.status) {
    case 'idle': return [];
    case 'loading': return [message('loading', 'Buscando…')];
    case 'failed': return [message('error', state.loadError)];
    case 'ready':
      return [state.benefits.length ? el('ul', { class: ROWS }, state.benefits.map((x) => row(x, a))) : message('empty', 'Este paciente no tiene citas sin costo.')];
  }
}

export function render(main: HTMLElement, a: ViewActions): void {
  const search = el('form', { class: FILTERS, attrs: { novalidate: '' } }, [
    el('div', { class: FILTER_FIELD }, [field({ id: 'patient', label: 'Número de paciente', type: 'number', value: state.patientId, error: state.patientError, onInput: a.onPatient })]),
    el('button', { class: ACTION_QUIET, text: 'Buscar', attrs: { type: 'submit' } }),
  ]);
  search.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  const parts: HTMLElement[] = [heading('Citas sin costo', 'Seguimiento por consulta incompleta o reposición por inasistencia, dentro de las 48 horas, con el paciente presente.', 'staff'), search];
  const d = state.done;
  if (d) parts.push(message('ok', `Cita sin costo ${d.folio} agendada para ${when(d.startAt)} (original ${d.originalFolio}).`));
  main.replaceChildren(...parts, ...(state.status === 'idle' ? [] : [el('section', { class: SECTION }, results(a))]));
}
