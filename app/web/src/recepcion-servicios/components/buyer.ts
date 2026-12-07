// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// Who buys: a registered patient or a walk-in customer, by number.
import { field, radios } from '../../recepcion-comun/controls.js';
import { el } from '../../ui/dom.js';
import { state, type BuyerKind } from '../state.js';

export function buyerFields(onChange: () => void): HTMLElement {
  const kinds: [BuyerKind, string][] = [['patient', 'Paciente registrado'], ['walk_in', 'Cliente sin cuenta']];
  const parts: HTMLElement[] = [radios<BuyerKind>({ name: 'buyer', legend: '¿Para quién?', options: kinds, selected: state.buyerKind, error: state.errors.buyer,
    onSelect: (v) => { state.buyerKind = v; onChange(); } })];
  if (state.buyerKind) {
    const label = state.buyerKind === 'patient' ? 'Número de paciente' : 'Número de cliente sin cuenta';
    parts.push(el('div', { class: 'w-56' }, [field({ id: 'buyer-id', label, type: 'number', value: state.buyerId, error: state.errors.buyerId, onInput: (v) => { state.buyerId = v; } })]));
  }
  return el('section', { class: 'flex max-w-md flex-col gap-3' }, [el('h2', { class: 'text-xl font-semibold', text: '1. Persona' }), ...parts]);
}
