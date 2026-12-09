// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Draws the consultation page from the state: header, patient box and the part that matches the consultation (UI-D02). xd
import { button } from '../../../ui/controls.js';
import { el } from '../../../ui/dom.js';
import type { DoctorFrame } from '../comun/marco.js';
import { patientBox } from '../ficha/patient-box.js';
import { recordedAllergies, recordSections } from '../ficha/record.js';
import { consultationForm } from './components/consultation-form.js';
import { consultTitle } from './components/crumb-title.js';
import { noticeView } from './components/notice.js';
import { saveBar } from './components/save-bar.js';
import { issuedView, incompleteView, notFoundView, notStartedView } from './components/state-views.js';
import { state, type Actions } from './state.js';

function editor(frame: DoctorFrame, actions: Actions): HTMLElement[] {
  const draft = state.draft;
  if (!draft) return [];
  const bar = saveBar(frame.live, actions.retrySave, () => void actions.reloadSaved());
  state.bar = bar;
  return [
    bar.root,
    consultationForm(draft, actions.edited, recordedAllergies(state.file)),
    el('div', { class: 'mt-8 flex flex-wrap gap-3' }, [
      button('Cerrar consulta y emitir receta', actions.askClose),
      button('Declarar consulta incompleta', actions.askIncomplete, false),
    ]),
  ];
}

function body(frame: DoctorFrame, actions: Actions): HTMLElement[] {
  const { appt, detail, folio } = state;
  if (!appt) return [notFoundView()];
  if (!detail) return notStartedView(appt, (b) => void actions.start(b));
  if (detail.state === 'issued') return issuedView(folio, detail);
  if (detail.state === 'incomplete') return incompleteView();
  return editor(frame, actions);
}

/** Replaces the content of <main>; the form is built once here and only its save bar changes while the doctor types. xd */
export function render(frame: DoctorFrame, actions: Actions): void {
  state.bar = undefined;
  const { appt, detail, folio, notice } = state;
  const parts: Node[] = [consultTitle(folio, appt ? `Consulta de ${appt.patient}` : 'Consulta')];
  if (notice) parts.push(noticeView(notice));
  if (appt) parts.push(patientBox(appt, detail));
  parts.push(...body(frame, actions));
  // The record shows while the consultation can be written; a closed or incomplete one keeps only its own outcome (UI-D03). xd
  if (appt && detail?.state === 'in_progress') parts.push(...recordSections({ folio, file: state.file, problem: state.fileProblem }));
  frame.main.replaceChildren(...parts);
}
