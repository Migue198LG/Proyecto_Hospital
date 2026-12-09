// Owner: team front-medico (UI-D02, UI-D03). Other teams change this file only through a reviewed PR. xd
// Previous consultations and service results of the patient's record (UI-D03). A previous consultation offers «Ver receta» only when this doctor issued it
// (D-142); one with status 8 is an incomplete consultation and shows only that fact, never content (D-42; D-81). «Ver resultado» reads one result on demand. xd
import type { DoctorPatientFile } from '../../../../../shared/contract.js';
import { errorText } from '../../../ui/controls.js';
import { el } from '../../../ui/dom.js';
import { formatTime } from '../../../ui/format.js';
import { linkButton, listRow } from '../../../ui/list-row.js';
import { LINK_ROW } from '../../../ui/look-form.js';
import { statusChip } from '../../../ui/look-list.js';
import { dateInSentence } from '../comun/fechas.js';
import { patientFileOnDay, serviceResultOf } from '../comun/lecturas.js';
import { link } from '../comun/piezas.js';
import { prescriptionHref } from '../comun/reglas.js';
import { historySection } from './history-section.js';

type Consultation = DoctorPatientFile['consultations'][number];
type Result = DoctorPatientFile['results'][number];

const STATUS_INCOMPLETE = 8;
const when = (iso: string): string => `${dateInSentence(iso)}, ${formatTime(iso)}`;

function consultationRow(c: Consultation): HTMLElement {
  const lines = [`${c.doctor}. Folio ${c.appointmentFolio}`];
  if (c.diagnosis) lines.push(`Diagnóstico: ${c.diagnosis}`);
  const end: Node[] = [];
  if (c.statusCode === STATUS_INCOMPLETE) end.push(statusChip('Consulta incompleta', 'warn'));
  else if (c.prescriptionFolio) end.push(link('Ver receta', prescriptionHref(c.prescriptionFolio), LINK_ROW));
  return listRow(`${c.specialty}, ${when(c.startAt)}`, lines, end);
}

/** «Ver resultado»: the first press reads the result and shows it under the row; the next ones show or hide it. A late answer is drawn only while the panel is still open. xd */
function resultRow(patientId: number, r: Result): HTMLElement {
  const panelId = `resultado-${r.requestId}`;
  const panel = el('div', { class: 'flex flex-col gap-1', attrs: { id: panelId, role: 'status' } });
  let open = false;
  const toggle = linkButton('Ver resultado', () => {
    open = !open;
    toggle.textContent = open ? 'Ocultar resultado' : 'Ver resultado';
    toggle.setAttribute('aria-label', `${open ? 'Ocultar' : 'Ver'} resultado de ${r.service}`);
    toggle.setAttribute('aria-expanded', String(open));
    if (!open) return panel.replaceChildren();
    panel.textContent = 'Cargando el resultado…';
    serviceResultOf(patientId, r.requestId)
      .then((full) => {
        if (!open) return;
        const simulated = full.isSimulated ? ' Resultado simulado de la versión académica.' : '';
        panel.replaceChildren(
          el('p', { text: full.summary ?? 'El resultado no tiene resumen.' }),
          el('p', { class: 'text-sm text-ink-soft', text: `Generado ${when(full.generatedAt)}, versión ${full.version}.${simulated}` }),
        );
      })
      .catch((error: unknown) => { if (open) panel.textContent = errorText(error); });
  });
  toggle.setAttribute('aria-label', `Ver resultado de ${r.service}`);
  toggle.setAttribute('aria-expanded', 'false');
  toggle.setAttribute('aria-controls', panelId);
  return listRow(`${r.service}, ${when(r.startAt)}`, [`${r.laboratory}. Folio ${r.reservationFolio}`], [toggle], panel);
}

export const previousConsultations = (file: DoctorPatientFile, folio: string): HTMLElement => historySection({
  title: 'Consultas anteriores', id: 'h-ant', items: file.consultations, row: consultationRow, empty: 'Sin consultas anteriores.',
  read: async (day) => (await patientFileOnDay(folio, day)).consultations,
});

export const serviceResults = (file: DoctorPatientFile, folio: string): HTMLElement => {
  const patientId = file.header.patientId;
  return historySection({
    title: 'Resultados de servicios', id: 'h-res', items: file.results, row: (r) => resultRow(patientId, r), empty: 'Sin resultados de servicios.',
    read: async (day) => (await patientFileOnDay(folio, day)).results,
  });
};
