// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// Draws the prescription page from its state: the way back and the title, then the document and its actions, or «Receta no disponible». xd
import { el } from '../../../ui/dom.js';
import { icon } from '../../../ui/icon.js';
import { CRUMB_LINK, EMPTY, EMPTY_LINE, EMPTY_TITLE } from '../../../ui/look-list.js';
import { notice } from '../../../ui/notice.js';
import { dateInSentence } from '../comun/fechas.js';
import { doctorPage } from '../comun/reglas.js';
import { link, pageTitle } from '../comun/piezas.js';
import { actions, type PdfActions } from './components/actions.js';
import { prescriptionDoc } from './components/prescription-doc.js';
import type { PrescriptionState } from './state.js';

const crumb = (folio: string): HTMLElement =>
  el('nav', { class: 'text-sm text-ink-soft print:hidden', attrs: { 'aria-label': 'Ruta' } }, [link('Recetas', doctorPage('recetas'), CRUMB_LINK), ` / ${folio}`]);

/** Returns the PDF actions when the prescription is shown, so the page can wire the download. xd */
export function render(main: HTMLElement, state: PrescriptionState, doctorName: string): PdfActions | undefined {
  const { prescription } = state;
  if (!prescription) {
    main.replaceChildren(
      crumb(state.folio),
      el('div', { class: EMPTY }, [
        icon('file-text', { size: 28, class: 'text-ink-soft' }),
        el('h1', { class: EMPTY_TITLE, text: 'Receta no disponible' }),
        el('p', { class: EMPTY_LINE, text: 'Solo puede ver las recetas que usted emitió.' }),
      ]),
    );
    return undefined;
  }
  const pdf = actions();
  const intro = `${prescription.patient}. Cita ${prescription.appointmentFolio}. Emitida el ${dateInSentence(prescription.issuedAt)}.`;
  const title = el('div', { class: 'print:hidden' }, [pageTitle(`Receta ${prescription.prescriptionFolio}`, intro)]);
  main.replaceChildren(
    crumb(state.folio),
    title,
    prescriptionDoc(prescription, doctorName),
    pdf.root,
    notice('info', ['Receta final: no admite correcciones ni agregados.'], { class: 'print:hidden' }),
  );
  return pdf;
}
