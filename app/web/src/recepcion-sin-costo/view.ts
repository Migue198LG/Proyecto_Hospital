// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Draws «Citas sin costo»: search by patient number, the benefits with their deadline and the booking form.
import type { FreeBenefitItem } from '../../../shared/contract.js';
import { field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { emptyLine, listRow } from '../ui/list-row.js';
import { LINK_ROW } from '../ui/look-form.js';
import { FILTERS, ROWS, SECTION } from '../ui/look-list.js';
import { REASON_TEXT, STATE_TEXT, state } from './state.js';

export interface ViewActions {
  onPatient: (value: string) => void;
  onSearch: () => void;
}

// The search field grows to 520 px with «Buscar» inside it (canvas .field.grow) xd
const FIELD_GROW = 'flex min-w-0 max-w-130 flex-[2_1_320px] flex-col gap-1.5';

const when = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;

function row(x: FreeBenefitItem): HTMLElement {
  const lines = [`${x.specialty} con ${x.originalDoctor}; cita original ${when(x.originalStartAt)}`,
    x.state === 'available' ? `Se puede agendar hasta ${when(x.deadline)}` : `${STATE_TEXT[x.state]}${x.freeFolio ? `: ${x.freeFolio}` : ''}`];
  return listRow(`${x.folio}: ${REASON_TEXT[x.reason]}`, lines, x.canBook ? [el('a', { class: LINK_ROW, text: 'Agendar', attrs: { href: `/recepcion-sin-costo-agendar.html?paciente=${x.patientId}&cita=${encodeURIComponent(x.folio)}` } })] : []);
}

function results(): HTMLElement[] {
  switch (state.status) {
    case 'idle': return [];
    case 'loading': return [message('loading', 'Buscando…')];
    case 'failed': return [message('error', state.loadError)];
    case 'ready':
      return [state.benefits.length ? el('ul', { class: ROWS }, state.benefits.map(row)) : emptyLine('Este paciente no tiene citas sin costo.', 'calendar')];
  }
}

export function render(main: HTMLElement, a: ViewActions): void {
  const search = el('form', { class: FILTERS, attrs: { novalidate: '' } }, [
    el('div', { class: FIELD_GROW }, [field({ id: 'patient', label: 'Número de paciente', type: 'number', value: state.patientId, error: state.patientError, onInput: a.onPatient, action: { text: 'Buscar', type: 'submit' } })]),
  ]);
  search.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  const parts: HTMLElement[] = [heading('Citas sin costo', 'Seguimiento por consulta incompleta o reposición por inasistencia, dentro de las 48 horas, con el paciente presente.', 'staff'), search];
  main.replaceChildren(...parts, ...(state.status === 'idle' ? [] : [el('section', { class: SECTION }, results())]));
}
