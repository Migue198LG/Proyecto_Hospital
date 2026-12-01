// Owner: team front-staff (Recepción). Other teams change this file only through a reviewed PR. xd
// Labelled list of the reception functions shown in the design but not connected yet. xd
import { el } from '../../ui/dom.js';

const FUNCTIONS = [
  'Registrar llegada: confirmar la identidad del paciente y marcar su llegada.',
  'Servicios del día: servicios adicionales y su atención el mismo día.',
  'Cancelaciones: solicitudes de cancelación de los médicos que recepción aprueba.',
];

export function createProvisional(): HTMLElement {
  return el('section', { class: 'mt-10 rounded border-2 border-amber p-4', attrs: { 'aria-labelledby': 'prov-title' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Otras funciones de recepción', attrs: { id: 'prov-title' } }),
    el('p', { class: 'mt-1 font-medium text-amber', text: 'Vista provisional: sin conexión a la base de datos' }),
    el('p', { class: 'mt-1 text-sm text-ink-soft', text: 'Solo descripción de lo que muestra el diseño; no hay datos reales ni se guarda nada.' }),
    el('ul', { class: 'mt-3 list-disc space-y-1 pl-5' }, FUNCTIONS.map((text) => el('li', { text }))),
  ]);
}
