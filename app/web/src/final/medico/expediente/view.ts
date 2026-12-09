// Owner: team front-medico (UI-D03). Other teams change this file only through a reviewed PR. xd
// Draws the record: the way back, the patient box, the way to the consultation and the sections without an endpoint. xd
import { el } from '../../../ui/dom.js';
import { CRUMB_LINK } from '../../../ui/look-list.js';
import { doctorPage, apptHref, recordOpen, started } from '../comun/reglas.js';
import { alertBox, link, note, pageTitle } from '../comun/piezas.js';
import { patientBox } from '../ficha/patient-box.js';
import { previousConsultations, serviceResults } from '../ficha/pending-sections.js';
import type { RecordState } from './state.js';

const BUTTON = 'inline-flex min-h-11 items-center rounded-md bg-mint px-4 py-2 font-medium text-white';

const crumb = (folio: string): HTMLElement =>
  el('nav', { class: 'mb-4 text-sm text-ink-soft', attrs: { 'aria-label': 'Ruta' } }, [link('Agenda', doctorPage('agenda'), CRUMB_LINK), ` / ${folio}`]);

export function render(main: HTMLElement, state: RecordState): void {
  const { folio, appointment: a } = state;
  const notice = state.notice ? [alertBox(state.notice)] : [];
  if (!a) {
    main.replaceChildren(
      crumb(folio),
      el('h1', { class: 'text-2xl font-semibold', text: 'No se encontró la cita' }),
      el('p', { class: 'mt-1' }, ['Vuelva a la ', link('Agenda', doctorPage('agenda')), '.']),
    );
    return;
  }
  if (!recordOpen(a)) {
    main.replaceChildren(
      crumb(folio),
      pageTitle('Expediente'),
      ...notice,
      note(['El expediente se abre 24 horas antes de una cita pagada y se cierra cuando termina la consulta.'], 'warn'),
    );
    return;
  }
  const toConsultation = a.arrivedAt || started(a)
    ? [el('div', { class: 'my-6' }, [el('a', { class: BUTTON, text: 'Ir a la consulta', attrs: { href: apptHref('consulta', a) } })])]
    : [];
  main.replaceChildren(
    crumb(folio),
    pageTitle(`Expediente de ${a.patient}`, 'Solo lectura. Lo que registre en la consulta se agrega al cerrarla.'),
    ...notice,
    patientBox(a, state.detail),
    ...toConsultation,
    previousConsultations(),
    serviceResults(),
  );
}
