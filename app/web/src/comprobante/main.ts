// Owner: team front-paciente (UI-P04). xd
// Entry of Comprobante: shows the last booking kept by Agendar. xd
import '../style.css';
import { getLastBooking } from '../shared/session.js';
import { el } from '../ui/dom.js';
import { renderPage } from '../ui/layout.js';
import { renderReceipt } from './components/receipt-card.js';

const main = renderPage('Comprobante de cita', 'Conserve su línea de captura para pagar la consulta.');
const live = el('p', { class: 'mt-3 text-sm text-ink-soft', attrs: { 'aria-live': 'polite' } });
const booking = getLastBooking();

if (booking) {
  main.append(renderReceipt(booking, live), live);
} else {
  main.append(el('p', { class: 'mt-6 text-ink-soft', text: 'No hay una cita reciente. Agende una consulta.' }));
  main.append(el('a', { class: 'mt-4 inline-block font-medium text-mint underline', text: 'Agendar consulta', attrs: { href: '/agendar.html' } }));
}
main.append(el('a', { class: 'mt-6 block font-medium text-mint underline', text: 'Ir a mis citas', attrs: { href: '/mis-citas.html' } }));
