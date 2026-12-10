// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// Receta: one prescription this doctor issued (D-142), final (D-120). GET /api/staff/doctor/prescriptions/:folio and its /pdf (D-52). xd
import '../../../style.css';
import { message } from '../../../ui/controls.js';
import { el } from '../../../ui/dom.js';
import { LOADING } from '../../../ui/look-list.js';
import { errorText, showFailure } from '../comun/fallo.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { busy } from '../comun/piezas.js';
import { param } from '../comun/reglas.js';
import type { PdfActions } from './components/actions.js';
import { startPdfDownload } from './pdf.js';
import { loadPrescription } from './state.js';
import { render } from './view.js';

async function downloadPdf(frame: DoctorFrame, folio: string, ui: PdfActions): Promise<void> {
  ui.message.replaceChildren();
  try {
    await busy(ui.button, 'Descargando…', () => startPdfDownload(folio));
    frame.live.textContent = 'Se inició la descarga del PDF.';
  } catch (error) {
    // The alert has role="alert": it is announced by itself and takes the focus. xd
    const alert = message('error', `No se pudo descargar el PDF. ${errorText(error)}`);
    ui.message.replaceChildren(alert);
    alert.focus();
  }
}

async function load(frame: DoctorFrame): Promise<void> {
  frame.main.replaceChildren(el('p', { class: LOADING, text: 'Cargando…' }));
  frame.live.textContent = 'Cargando…';
  try {
    const state = await loadPrescription(param('folio'));
    const ui = render(frame.main, state, frame.session.displayName);
    frame.live.textContent = state.prescription ? `Receta ${state.prescription.prescriptionFolio}.` : 'Receta no disponible.';
    if (!ui || !state.prescription) return;
    const folio = state.prescription.prescriptionFolio;
    ui.button.addEventListener('click', () => void downloadPdf(frame, folio, ui));
    // The «Imprimir» link of the list asks for the PDF as soon as the page opens. xd
    if (param('imprimir') === '1') await downloadPdf(frame, folio, ui);
  } catch (error) {
    showFailure(frame.main, frame.live, error, () => void load(frame));
  }
}

const frame = await mountDoctorFrame('recetas');
if (frame) await load(frame);
