// Owner: team front-paciente (UI-P04; UI-P05; UI-P10). Other teams change this file only through a reviewed PR.
// «Descargar comprobante (PDF)»: the server's PDF of a paid appointment or a service purchase, never a print of the page (D-52; D-76).
import { download, enc } from '../api.js';
import { errorText, message } from '../ui/controls.js';

export const appointmentPdf = (folio: string, patientId: number): Promise<void> =>
  download(`/api/appointments/${enc(folio)}/receipt.pdf?patientId=${enc(patientId)}`, `comprobante-${folio}.pdf`);

export const purchasePdf = (folio: string, patientId: number): Promise<void> =>
  download(`/api/services/purchases/${enc(folio)}/receipt.pdf?patientId=${enc(patientId)}`, `comprobante-${folio}.pdf`);

// How the last download of each folio went, drawn under its button so a failure also shows on screen (front-quality rule 13) xd
let last: { folio: string; kind: 'loading' | 'ok' | 'error'; text: string } | undefined;

/** Runs the download, tells the live region and redraws the page with the visible note; an error takes the focus. */
export function announcePdf(job: Promise<void>, folio: string, live: HTMLElement, redraw: () => void): void {
  const show = (kind: 'loading' | 'ok' | 'error', text: string): void => {
    last = { folio, kind, text };
    redraw();
    // A drawn error note is role="alert" and announces itself; when another folio is on screen there is no note, so the live region says it xd
    live.textContent = kind === 'error' && document.getElementById('pdf-note') ? '' : text;
  };
  show('loading', 'Preparando el comprobante…');
  job.then(() => show('ok', 'Se descargó el comprobante.'), (error: unknown) => {
    show('error', `No se pudo descargar el comprobante. ${errorText(error)}`);
    document.getElementById('pdf-note')?.focus();
  });
}

/** The note of the last download of this folio, or nothing when none ran for it. */
export function pdfNote(folio: string): HTMLElement | undefined {
  if (!last || last.folio !== folio) return undefined;
  const note = message(last.kind, last.text);
  note.id = 'pdf-note';
  return note;
}
