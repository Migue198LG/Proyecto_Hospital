// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Entry point of the service purchase receipt (D-78; D-83): read from the services of each person of the account.
import '../style.css';
import { api } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { announcePdf, purchasePdf } from '../paciente-comun/pdf.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { folio, fresh, state } from './state.js';
import { render } from './view.js';

const frame = await mountPatientFrame('servicios');

if (frame) {
  const { main, live, people } = frame;
  const update = (): void => keepFocus(main, () => render(main, people, { onPdf: () => { if (state.person) announcePdf(purchasePdf(folio, state.person.patientId), folio, live, update); }, onRetry: load }));

  function load(): void {
    state.status = 'loading';
    update();
    Promise.all(people.map(async (p) => ({ p, list: (await api.patientServices(p.patientId)).filter((s) => s.folio === folio) })))
      .then((all) => {
        const found = all.find((x) => x.list.length > 0);
        state.person = found?.p;
        state.lines = (found?.list ?? []).sort((a, b) => (a.startAt ?? '').localeCompare(b.startAt ?? ''));
        state.status = 'ready';
      })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); })
      .finally(() => {
        update();
        if (fresh && state.lines.length) {
          live.textContent = 'Pago verificado. Su compra está hecha.';
          document.getElementById('title')?.focus();
        }
      });
  }

  load();
}
