// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Who buys: a registered patient or a walk-in customer, by number.
import { field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { SECTION } from '../../ui/look-list.js';
import { state, type BuyerKind } from '../state.js';

// Section title of 22 px; becomes SECTION_TITLE from ui/ when it exists xd
const SECTION_TITLE = 'text-2xl font-semibold';

export function buyerFields(onChange: () => void): HTMLElement {
  const kinds: [BuyerKind, string][] = [['patient', 'Paciente registrado'], ['walk_in', 'Cliente sin cuenta']];
  const parts: HTMLElement[] = [radios<BuyerKind>({ name: 'buyer', legend: '¿Para quién?', options: kinds, selected: state.buyerKind, error: state.errors.buyer,
    onSelect: (v) => { state.buyerKind = v; onChange(); } })];
  if (state.buyerKind) {
    const label = state.buyerKind === 'patient' ? 'Número de paciente' : 'Número de cliente sin cuenta';
    parts.push(el('div', { class: 'w-56' }, [field({ id: 'buyer-id', label, type: 'number', value: state.buyerId, error: state.errors.buyerId, onInput: (v) => { state.buyerId = v; } })]));
  }
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: '1. Persona' }), ...parts]);
}
