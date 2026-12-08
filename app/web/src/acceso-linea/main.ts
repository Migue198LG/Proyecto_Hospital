// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR.
// Payment by línea de captura of a consultation that reception booked for a patient without an account (D-139).
// The server has no public route for it yet, so the page says so instead of pretending a payment (D-38 simulates it once it exists).
import '../style.css';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { el } from '../ui/dom.js';

const LINK = 'font-medium text-mint underline underline-offset-4';
const { main } = mountPublicFrame();

main.replaceChildren(el('div', { class: 'flex flex-col gap-4 rounded-lg border border-line-soft p-6' }, [
  el('h1', { class: 'text-2xl font-semibold', text: 'Pagar una cita con línea de captura' }),
  el('p', { text: 'Esta página sirve para pagar una consulta que recepción agendó para una persona sin cuenta, con el folio de la cita y su línea de captura.' }),
  el('p', { class: 'rounded-md border border-amber px-4 py-3 text-amber', attrs: { role: 'status' } }, [
    el('strong', { text: 'Todavía no está disponible. ' }),
    'En esta versión del sistema aún no se puede consultar ni pagar una línea de captura sin iniciar sesión. No escriba aquí sus datos de pago.',
  ]),
  el('p', {}, [
    'Si quiere agendar y pagar en línea, ',
    el('a', { class: LINK, text: 'cree una cuenta', attrs: { href: '/final/crear-cuenta.html' } }),
    ' o ',
    el('a', { class: LINK, text: 'inicie sesión', attrs: { href: '/final/iniciar-sesion.html' } }),
    '.',
  ]),
]));
