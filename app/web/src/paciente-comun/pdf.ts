// Owner: team front-paciente (UI-P05; UI-P10). Other teams change this file only through a reviewed PR.
// «Descargar comprobante (PDF)»: the server's PDF of a paid appointment or a service purchase, never a print of the page (D-52; D-76).
import { download, enc } from '../api.js';
import { errorText } from '../ui/controls.js';

export const appointmentPdf = (folio: string, patientId: number): Promise<void> =>
  download(`/api/appointments/${enc(folio)}/receipt.pdf?patientId=${enc(patientId)}`, `comprobante-${folio}.pdf`);

export const purchasePdf = (folio: string, patientId: number): Promise<void> =>
  download(`/api/services/purchases/${enc(folio)}/receipt.pdf?patientId=${enc(patientId)}`, `comprobante-${folio}.pdf`);

/** Runs the download and tells the live region how it went, so a failure is never silent. */
export function announcePdf(job: Promise<void>, live: HTMLElement): void {
  live.textContent = 'Preparando el comprobante…';
  job.then(() => { live.textContent = 'Se descargó el comprobante.'; }, (error: unknown) => { live.textContent = `No se pudo descargar el comprobante. ${errorText(error)}`; });
}
