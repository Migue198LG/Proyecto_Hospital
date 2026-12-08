// Owner: team front-medico (UI-D02, UI-D03). Other teams change this file only through a reviewed PR. xd
// Previous consultations and service results of the patient's record (UI-D03): the last three of each, and «Ver otros» by choosing a date. A previous
// consultation offers «Ver receta» only when this doctor issued it; other doctors' prescriptions never reach the page (D-142). xd
import type { DoctorPatientFile } from '../../../../../shared/contract.js';
import { el } from '../../../ui/dom.js';
import { formatTime } from '../../../ui/format.js';
import { dateInSentence, dayKeyOf } from '../comun/fechas.js';
import { link } from '../comun/piezas.js';
import { prescriptionHref } from '../comun/reglas.js';

const LAST = 3;
type Consultation = DoctorPatientFile['consultations'][number];
type Result = DoctorPatientFile['results'][number];

const when = (iso: string): string => `${dateInSentence(iso)}, ${formatTime(iso)}`;

function consultationRow(c: Consultation): HTMLElement {
  const parts: Node[] = [el('p', { class: 'font-medium', text: `${c.specialty}, ${when(c.startAt)}` }), el('p', { class: 'text-sm text-ink-soft', text: `${c.doctor}. Folio ${c.appointmentFolio}` })];
  if (c.prescriptionFolio) parts.push(link('Ver receta', prescriptionHref(c.prescriptionFolio)));
  return el('li', {}, parts);
}

function resultRow(r: Result): HTMLElement {
  const simulated = r.isSimulated ? ' Resultado simulado de la versión académica.' : '';
  return el('li', {}, [
    el('p', { class: 'font-medium', text: `${r.service}, ${when(r.startAt)}` }),
    el('p', { class: 'text-sm text-ink-soft', text: `${r.laboratory}. Folio ${r.reservationFolio}` }),
    el('details', { class: 'mt-1' }, [
      el('summary', { class: 'cursor-pointer text-mint underline underline-offset-4', text: 'Ver resultado' }),
      el('p', { class: 'mt-2', text: r.summary ?? 'El resultado no tiene resumen.' }),
      el('p', { class: 'text-sm text-ink-soft', text: `Generado ${when(r.generatedAt)}, versión ${r.version}.${simulated}` }),
    ]),
  ]);
}

/** A section with the last three items and a date field that shows the items of the chosen day instead. xd */
function history<T>(title: string, id: string, items: T[], dateOf: (item: T) => string, row: (item: T) => HTMLElement, empty: string): HTMLElement {
  const list = el('ul', { class: 'mt-2 flex flex-col gap-4' });
  const status = el('p', { class: 'text-ink-soft', attrs: { role: 'status' } });
  const draw = (day: string): void => {
    const shown = day ? items.filter((item) => dayKeyOf(dateOf(item)) === day) : items.slice(0, LAST);
    list.replaceChildren(...shown.map(row));
    status.textContent = shown.length ? '' : day ? 'No hay registros ese día.' : empty;
  };
  const parts: Node[] = [el('h2', { class: 'text-lg font-semibold', text: title, attrs: { id } }), status, list];
  if (items.length > LAST) {
    const input = el('input', { class: 'min-h-11 rounded-md border border-line px-3', attrs: { type: 'date', id: `${id}-dia` } });
    input.addEventListener('change', () => draw(input.value));
    parts.push(el('div', { class: 'mt-3 flex flex-col gap-1' }, [
      el('label', { class: 'font-medium', text: `Ver otros (${items.length} en total): elija una fecha`, attrs: { for: `${id}-dia` } }),
      input,
      el('p', { class: 'text-sm text-ink-soft', text: 'Borre la fecha para volver a los tres más recientes.' }),
    ]));
  }
  draw('');
  return el('section', { class: 'mt-8', attrs: { 'aria-labelledby': id } }, parts);
}

export const previousConsultations = (file: DoctorPatientFile): HTMLElement =>
  history('Consultas anteriores', 'h-ant', file.consultations, (c) => c.startAt, consultationRow, 'Sin consultas atendidas anteriores.');

export const serviceResults = (file: DoctorPatientFile): HTMLElement =>
  history('Resultados de servicios', 'h-res', file.results, (r) => r.startAt, resultRow, 'Sin resultados de servicios.');
