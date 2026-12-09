// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// Draws the prescription page from its state: the way back, then the actions and the document, or «Receta no disponible». xd
import { el } from '../../../ui/dom.js';
import { CRUMB_LINK } from '../../../ui/look-list.js';
import { doctorPage } from '../comun/reglas.js';
import { link } from '../comun/piezas.js';
import { actions, type PdfActions } from './components/actions.js';
import { prescriptionDoc } from './components/prescription-doc.js';
import type { PrescriptionState } from './state.js';

const crumb = (folio: string): HTMLElement =>
  el('nav', { class: 'mb-4 text-sm text-ink-soft print:hidden', attrs: { 'aria-label': 'Ruta' } }, [link('Recetas', doctorPage('recetas'), CRUMB_LINK), ` / ${folio}`]);

/** Returns the PDF actions when the prescription is shown, so the page can wire the download. xd */
export function render(main: HTMLElement, state: PrescriptionState, doctorName: string): PdfActions | undefined {
  const { prescription } = state;
  if (!prescription) {
    main.replaceChildren(
      crumb(state.folio),
      el('h1', { class: 'text-2xl font-semibold', text: 'Receta no disponible' }),
      el('p', { class: 'mt-1 text-ink-soft', text: 'Solo puede ver las recetas que usted emitió.' }),
    );
    return undefined;
  }
  const pdf = actions();
  main.replaceChildren(crumb(state.folio), pdf.root, prescriptionDoc(prescription, doctorName));
  return pdf;
}
