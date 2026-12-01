// Owner: team front-staff (Médico). Other teams change this file only through a reviewed PR. xd
// Labelled read-only preview of the doctor functions that are not connected in this delivery. xd
import { el } from '../../ui/dom.js';

const FUNCTIONS = [
  'Consultas de hoy: lista de pacientes con su hora y estado.',
  'Consulta en curso: motivo, exploración, diagnóstico y guardado automático.',
  'Receta: medicamentos e indicaciones, y cierre de la consulta.',
  'Expediente: historial clínico del paciente atendido.',
  'Solicitudes de cancelación: peticiones que recepción aprueba.',
];

export function createProvisional(): HTMLElement {
  return el('section', { class: 'mt-10 rounded border-2 border-amber p-4', attrs: { 'aria-labelledby': 'prov-title' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Otras funciones del médico', attrs: { id: 'prov-title' } }),
    el('p', { class: 'mt-1 font-medium text-amber', text: 'Consulta, receta y expediente: vista provisional, no conectada en esta entrega' }),
    el('p', { class: 'mt-1 text-sm text-ink-soft', text: 'Solo descripción de lo que muestra el diseño; no hay datos reales ni se guarda nada.' }),
    el('ul', { class: 'mt-3 list-disc space-y-1 pl-5' }, FUNCTIONS.map((text) => el('li', { text }))),
  ]);
}
