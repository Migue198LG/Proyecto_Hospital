// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «¿De qué servicio elige el horario?»: one radio card per service, with the hour already chosen.
import { el } from '../../ui/dom.js';
import { SECTION } from '../../ui/look-list.js';
import { formatMoney } from '../../ui/format.js';
import { cardGroup, question, radioCard } from '../../paciente-comun/choice.js';
import { lineWhen } from '../../paciente-comun/purchase.js';
import { draft, missing, state } from '../state.js';

export function which(onService: (key: string) => void): HTMLElement {
  const lines = draft?.lines ?? [];
  const lack = state.tried ? lines.find((l) => l.key === missing()) : undefined;
  const error = lack ? { id: 'which-error', text: `Falta elegir la fecha y el horario de ${lack.name}.` } : undefined;
  const cards = lines.map((l) => radioCard({
    name: 'service', value: l.key, title: l.name, meta: [l.startAt ? lineWhen(l.startAt) : 'Sin fecha ni horario todavía'], end: formatMoney(l.price),
    checked: l.key === state.current, invalid: error?.id, variant: 'row', onSelect: onService,
  }));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-which' } }, [
    question(1, '¿De qué servicio elige el horario?', 'q-which'), cardGroup('Servicio', cards, 'rows', error),
  ]);
}
