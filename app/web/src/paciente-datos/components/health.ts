// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// «Datos de salud»: reported measures and allergies, plus the conditions the doctor recorded, which are read-only (D-61; D-66). xd
import { el } from '../../ui/dom.js';
import { SECTION_SUB, SUBTITLE } from '../../paciente-comun/look-servicios.js';
import { LINK_INLINE } from '../../ui/look-form.js';
import { ROW, ROWS, ROW_META, ROW_NAME } from '../../ui/look-list.js';
import { state } from '../state.js';
import { allergies, type AllergyActions } from './allergies.js';
import { measureRow, type MeasureActions } from './measures.js';
import { notice, section, sourceText } from './parts.js';

export type HealthActions = MeasureActions & AllergyActions;

function conditions(): HTMLElement[] {
  const active = (state.profile?.conditions ?? []).filter((c) => c.active);
  return [
    el('h3', { class: SUBTITLE, text: 'Padecimientos', attrs: { id: 'conditions-title' } }),
    el('p', { class: SECTION_SUB, text: 'Los registra su médico durante la consulta; usted los puede consultar aquí, pero no cambiarlos.' }),
    active.length
      ? el('ul', { class: ROWS, attrs: { 'aria-labelledby': 'conditions-title' } }, active.map((c) => el('li', { class: ROW }, [el('span', { class: 'min-w-0' }, [
        el('span', { class: ROW_NAME, text: c.description }),
        el('span', { class: ROW_META, text: `${sourceText('doctor', c.recordedAt)}, ${c.recordedBy}` }),
      ])])))
      : el('p', { text: 'No tiene padecimientos registrados.' }),
  ];
}

export function health(a: HealthActions): HTMLElement {
  return section('health-title', 'Datos de salud', [
    el('p', { class: SECTION_SUB, text: 'Cada dato indica quién lo registró y cuándo. Lo que usted reporte no cambia lo que registró su médico, y los valores anteriores se conservan.' }),
    ...notice(state.health.notice, 'health-notice'),
    measureRow('height', a), measureRow('weight', a),
    ...allergies(a), ...conditions(),
    el('p', { class: 'max-w-[70ch]' }, ['Sus recetas se le entregan impresas al terminar cada consulta. Sus citas y sus comprobantes los encuentra en ',
      el('a', { class: LINK_INLINE, text: 'Citas', attrs: { href: '/final/paciente/citas.html' } }), '.']),
  ]);
}
