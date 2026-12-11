// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Who buys: a registered patient or a walk-in customer, found by name (or e-mail, or a walk-in's telephone) and chosen from the matches.
import type { CashierBuyer } from '../../../../shared/contract.js';
import { button, field, message, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { state, type BuyerKind } from '../state.js';
import { walkInForm, type WalkInActions } from './walk-in-form.js';

export interface BuyerActions extends WalkInActions {
  onSearch: () => void;
  onOpenWalkIn: () => void;
}

const optionText = (b: CashierBuyer): string => (b.email ? `${b.fullName} · ${b.email}` : b.fullName);

// The matches of the chosen kind, or what to do when there are none.
function matches(a: BuyerActions): HTMLElement[] {
  if (state.buyerSearch === 'loading') return [message('loading', 'Buscando…')];
  if (state.buyerSearch !== 'ready') return [];
  const found = state.buyerResults.filter((b) => b.kind === state.buyerKind);
  if (state.buyerKind === 'walk_in' && state.walkIn.open) return [walkInForm(a)];
  if (!found.length) {
    if (state.buyerKind === 'patient') return [message('empty', 'No hay ningún paciente con ese nombre. Revise cómo se escribe o búsquelo por su correo.')];
    return [message('empty', 'No hay ningún cliente sin cuenta con ese nombre: es un cliente nuevo.'), el('div', {}, [button('Registrar cliente nuevo', a.onOpenWalkIn)])];
  }
  const legend = found.length === 1 ? 'Coincidencia' : `${found.length} coincidencias; elija a la persona`;
  return [radios<string>({ name: 'buyer-pick', legend, options: found.map((b) => [String(b.id), optionText(b)]),
    selected: state.buyerId || undefined, error: state.errors.buyerId, onSelect: (v) => { state.buyerId = v; a.onChange(); } }),
    ...(state.buyerKind === 'walk_in' ? [el('div', {}, [button('No es ninguno: registrar cliente nuevo', a.onOpenWalkIn, false)])] : [])];
}

export function buyerFields(a: BuyerActions): HTMLElement {
  const kinds: [BuyerKind, string][] = [['patient', 'Paciente registrado'], ['walk_in', 'Cliente sin cuenta']];
  const parts: HTMLElement[] = [radios<BuyerKind>({ name: 'buyer', legend: '¿Para quién?', layout: 'columns', options: kinds, selected: state.buyerKind, error: state.errors.buyer,
    onSelect: (v) => { state.buyerKind = v; state.buyerId = ''; state.walkIn.open = false; a.onChange(); } })];
  if (state.buyerKind) {
    const hint = state.buyerKind === 'patient' ? 'Nombre o correo, al menos 2 letras' : 'Nombre o teléfono, al menos 2 caracteres';
    const search = el('form', { class: 'flex flex-wrap items-end gap-3', attrs: { role: 'search' } }, [
      el('div', { class: 'w-72' }, [field({ id: 'buyer-q', label: 'Buscar por nombre', hint, value: state.buyerQuery, error: state.errors.buyerQuery,
        onInput: (v) => { state.buyerQuery = v; } })]),
      button('Buscar', () => undefined),
    ]);
    const submit = search.querySelector('button');
    if (submit) submit.type = 'submit';
    search.addEventListener('submit', (event) => { event.preventDefault(); a.onSearch(); });
    parts.push(search, ...matches(a));
  }
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: '1. Persona' }), ...parts]);
}
