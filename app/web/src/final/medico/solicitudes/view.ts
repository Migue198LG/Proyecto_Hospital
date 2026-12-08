// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// Draws Solicitudes de cancelación: how it works, the sent requests with their state filter, and the appointments that can still be asked (D-122; D-132). xd
import { pageTitle, readMore } from '../comun/piezas.js';
import { renderCandidates } from './components/candidates.js';
import { renderSent } from './components/sent.js';
import type { RequestFilter } from './state.js';

export function render(main: HTMLElement, onSelect: (filter: RequestFilter) => void): void {
  main.replaceChildren(
    pageTitle('Solicitudes de cancelación', 'Recepción aprueba o rechaza cada solicitud antes del inicio de la cita. Una solicitud enviada no se retira.'),
    readMore(
      'Si no podrá atender, pida la cancelación de cada cita.',
      'Al aprobarse, la cita queda «Cancelada por el doctor» y el paciente recibe su reembolso o reagenda sin costo.',
      'solicitudes-ayuda',
    ),
    renderSent(onSelect),
    renderCandidates(),
  );
}
