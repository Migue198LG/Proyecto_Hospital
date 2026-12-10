// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Draws the booking page of «Citas sin costo»: back link, title, the booking form and the result.
import { heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { CRUMB_LINK, SECTION_TITLE } from '../ui/look-list.js';
import { STATE_TEXT } from '../recepcion-sin-costo/state.js';
import { bookingForm, type BookingActions } from './components/booking-form.js';
import { patientId, state, TITLE } from './state.js';

export type ViewActions = Omit<BookingActions, 'backHref'>;

const when = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;

// Back to the same patient's list when the parameter is valid xd
export const backHref = Number.isInteger(patientId) && patientId > 0 ? `/recepcion-sin-costo.html?paciente=${patientId}` : '/recepcion-sin-costo.html';

function body(a: ViewActions): HTMLElement[] {
  const ben = state.benefit;
  switch (state.status) {
    case 'loading': return [message('loading', 'Buscando…')];
    case 'failed': return [message('error', state.loadError)];
    case 'missing': return [message('error', 'No se encontró la cita')];
    case 'ready': {
      const d = state.done;
      const done = d ? [el('h2', { class: SECTION_TITLE, text: 'Cita creada', attrs: { id: 'cita-creada', tabindex: '-1' } }), message('ok', `Cita sin costo ${d.folio} agendada para ${when(d.startAt)} (original ${d.originalFolio}).`)] : [];
      if (state.booking) return [...done, bookingForm(state.booking, { ...a, backHref })];
      if (d || !ben) return done;
      return [message('empty', `${STATE_TEXT[ben.state]}${ben.freeFolio ? `: ${ben.freeFolio}` : ''}`)];
    }
  }
}

export function render(main: HTMLElement, a: ViewActions): void {
  const ben = state.benefit;
  const back = el('p', {}, [el('a', { class: CRUMB_LINK, text: 'Volver a Citas sin costo', attrs: { href: backHref } })]);
  const title = ben ? TITLE[ben.reason] : 'Citas sin costo';
  const intro = ben ? `${ben.specialty} con ${ben.originalDoctor}; cita original ${when(ben.originalStartAt)}`
    : 'Seguimiento por consulta incompleta o reposición por inasistencia, dentro de las 48 horas, con el paciente presente.';
  main.replaceChildren(back, heading(title, intro, 'staff'), ...body(a));
}
