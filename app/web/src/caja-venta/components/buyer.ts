// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// Who buys: a registered patient or walk-in customer found by name or e-mail, or only a name (medications only).
import type { CashierBuyer } from '../../../../shared/contract.js';
import { field, message, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { state, type BuyerMode } from '../state.js';

export interface BuyerActions {
  onMode: (mode: BuyerMode) => void;
  onSearch: () => void;
  onBuyer: (b: CashierBuyer) => void;
}

const key = (b: CashierBuyer): string => `${b.kind}-${b.id}`;
const label = (b: CashierBuyer): string => `${b.fullName} (${b.kind === 'patient' ? 'Paciente' : 'Cliente sin cuenta'}${b.email ? `, ${b.email}` : ''})`;

function results(a: BuyerActions): HTMLElement {
  switch (state.resultStatus) {
    case 'idle': return el('div');
    case 'loading': return message('loading', 'Buscando…');
    case 'failed': return message('error', state.errors.query ?? 'No se pudo buscar.');
    case 'ready':
      if (!state.results.length) return message('empty', 'Nadie coincide. El paciente o el cliente sin cuenta se registra en recepción.');
      return radios<string>({ name: 'buyer-pick', legend: 'Resultados', options: state.results.map((b) => [key(b), label(b)]), error: state.errors.buyer,
        selected: state.buyer ? key(state.buyer) : undefined, onSelect: (v) => { const b = state.results.find((x) => key(x) === v); if (b) a.onBuyer(b); } });
  }
}

function registered(a: BuyerActions): HTMLElement[] {
  if (state.buyer && !state.results.length) return [message('ok', `Comprador: ${label(state.buyer)}`)];
  const form = el('form', { class: 'flex flex-wrap items-end gap-3', attrs: { novalidate: '' } }, [
    el('div', { class: 'w-72 max-w-full' }, [field({ id: 'q', label: 'Nombre o correo', value: state.query, error: state.resultStatus === 'failed' ? undefined : state.errors.query,
      onInput: (v) => { state.query = v; } })]),
    el('button', { class: 'min-h-11 rounded-md border border-line px-4 py-2 font-medium', text: 'Buscar', attrs: { type: 'submit' } }),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  return [form, results(a)];
}

export function buyerSection(a: BuyerActions): HTMLElement {
  const modes: [BuyerMode, string][] = [['registered', 'Paciente o cliente registrado'], ['name', 'Solo nombre (solo medicamentos)']];
  const parts: HTMLElement[] = [
    el('h2', { class: 'text-xl font-semibold', text: '1. Comprador' }),
    radios<BuyerMode>({ name: 'mode', legend: '¿Quién compra?', options: modes, selected: state.mode, error: state.mode ? undefined : state.errors.buyer, onSelect: a.onMode }),
  ];
  if (state.mode === 'registered') parts.push(...registered(a));
  // «Cobrar» without a chosen buyer: the radio list may not be on screen yet, so the error goes here xd
  const listed = state.resultStatus === 'ready' && state.results.length > 0;
  if (state.mode === 'registered' && state.errors.buyer && !listed) parts.push(message('error', state.errors.buyer));
  if (state.mode === 'name') {
    parts.push(el('div', { class: 'w-72 max-w-full' }, [field({ id: 'buyer-name', label: 'Nombre del comprador', value: state.buyerName, error: state.errors.buyerName,
      onInput: (v) => { state.buyerName = v; } })]));
  }
  parts.push(el('p', { class: 'text-sm text-ink-soft', text: 'Un medicamento para un menor se vende al tutor presente, nunca al menor solo.' }));
  return el('section', { class: 'flex max-w-xl flex-col gap-3' }, parts);
}
