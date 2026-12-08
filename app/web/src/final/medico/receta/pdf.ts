// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// Starts the download of the prescription PDF (D-52). Only api.ts may call fetch and it reads JSON only, so the prescription is read first:
// a lost session, a position outside the hospital network or a foreign folio fail there with the server's message, and only then the
// browser follows the PDF address, which the server answers as an attachment. xd
import { doctorApi } from '../../../api-medico.js';
import { el } from '../../../ui/dom.js';

export async function startPdfDownload(folio: string): Promise<void> {
  await doctorApi.prescription(folio);
  const anchor = el('a', { attrs: { href: doctorApi.prescriptionPdfHref(folio), download: `receta-${folio}.pdf` } });
  document.body.append(anchor);
  anchor.click();
  anchor.remove();
}
