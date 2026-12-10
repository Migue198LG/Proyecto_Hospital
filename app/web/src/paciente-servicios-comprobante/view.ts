// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Draws the service purchase receipt: what was paid, each service's hour, place and arrival, and the printable summary.
import type { SessionPatient } from '../../../shared/contract.js';
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { INTRO_PORTAL, TITLE_PORTAL } from '../ui/look-frame.js';
import { ACTION_PRIMARY, LINK_ACTION } from '../ui/look-form.js';
import { COLS, DOC_WRAP, FORM, MORE_ACTIONS, TOP } from '../paciente-comun/look.js';
import { statusChipLg } from '../paciente-comun/look-servicios.js';
import { pdfNote } from '../paciente-comun/pdf.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { receiptPanel, servicesBlock } from './components/receipt.js';
import { fresh, state } from './state.js';

// On paper the panel is neither sticky nor scrolled, whatever the page width (the screen-only look of DOC_WRAP). xd
const PANEL = `${DOC_WRAP} print:static print:max-h-none print:overflow-visible`;

export function render(main: HTMLElement, people: SessionPatient[], a: { onPdf: () => void; onRetry: () => void }): void {
  const back = (cls: string): HTMLElement => el('a', { class: cls, text: 'Ir a Servicios', attrs: { href: '/final/paciente/servicios.html' } });
  if (state.status === 'loading') return main.replaceChildren(message('loading', 'Cargando su compra…'));
  if (state.status === 'failed') return main.replaceChildren(message('error', state.error), button('Intentar de nuevo', a.onRetry));
  const p = state.person;
  const lines = state.lines;
  const first = lines[0];
  if (!p || !first) return main.replaceChildren(el('div', { class: 'flex flex-col gap-5 pt-2' }, [message('error', 'No encontramos esa compra. Revise sus servicios en «Servicios».'), back(ACTION_PRIMARY)]));
  const total = lines.reduce((t, l) => t + l.price, 0);
  const allPaid = lines.every((l) => l.paid);
  const steps = fresh ? [el('div', { class: 'print:hidden' }, [flowSteps('Pasos para comprar servicios', [{ name: people.length > 1 ? 'Persona y servicios' : 'Servicios' }, { name: 'Fecha y horario' }, { name: 'Revisión y pago' }], 3)])] : [];
  const pdf = button('Descargar comprobante (PDF)', a.onPdf, false);
  pdf.id = 'pdf';
  const parts: Node[] = [
    el('div', { class: TOP }, [
      el('div', {}, [el('h1', { class: TITLE_PORTAL, text: fresh && allPaid ? 'Pago verificado: su compra está hecha' : 'Comprobante de compra', attrs: { id: 'title', tabindex: '-1' } }),
        el('p', { class: INTRO_PORTAL, text: `Folio ${first.folio}.${fresh ? ' Sus servicios quedaron «Por realizar».' : ''}` })]),
      statusChipLg(allPaid ? 'Pagada' : 'Pendiente de cobro', allPaid ? 'normal' : 'warn'),
    ]),
    ...servicesBlock(p, lines, total),
    el('div', { class: `${MORE_ACTIONS} print:hidden` }, [pdf, back(LINK_ACTION)]),
  ];
  const note = pdfNote(first.folio);
  if (note) parts.push(note);
  main.replaceChildren(...steps, el('div', { class: COLS }, [el('div', { class: `${FORM} gap-5 print:hidden` }, parts), el('div', { class: PANEL }, [receiptPanel(p, lines, total, first.folio)])]));
}
