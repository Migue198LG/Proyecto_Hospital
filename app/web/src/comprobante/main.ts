// Owner: team front-paciente (UI-P04). xd
// Entry of Comprobante: shows the last booking kept by Agendar. xd
import '../style.css';
import { currentSession, homeFor } from '../shared/auth.js';
import { getLastBooking } from '../shared/session.js';
import { el } from '../ui/dom.js';
import { renderPage } from '../ui/layout.js';
import { renderReceipt } from './components/receipt-card.js';

const main = renderPage('Comprobante de cita', 'Conserve su línea de captura para pagar la consulta.');
const live = el('p', { class: 'mt-3 text-sm text-ink-soft', attrs: { 'aria-live': 'polite' } });
const saved = getLastBooking();
const slot = el('div');
main.append(slot);

function showEmpty(): void {
  slot.replaceChildren(
    el('p', { class: 'mt-6 text-ink-soft', text: 'No hay una cita reciente. Agende una consulta.' }),
    el('a', { class: 'mt-4 inline-block font-medium text-mint underline', text: 'Agendar consulta', attrs: { href: '/agendar.html' } }),
  );
}

// The booking is shown only to a patient session that owns that patient (own record or linked minor); staff go to their screen xd
void currentSession()
  .then((info) => {
    if (info.role !== 'patient') return location.replace(homeFor(info.role));
    if (saved && info.patients.some((p) => p.patientId === saved.patientId)) slot.replaceChildren(renderReceipt(saved.booking, live), live);
    else showEmpty();
  })
  .catch(() => showEmpty());
main.append(el('a', { class: 'mt-6 block font-medium text-mint underline', text: 'Ir a mis citas', attrs: { href: '/mis-citas.html' } }));
