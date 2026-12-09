// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Form to declare a consultation incomplete: care given and an administrative reason; it cannot be undone.
import { button, field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import type { Care, Declaration } from '../state.js';

export interface DeclareActions {
  onChange: () => void;
  onConfirm: () => void;
  onCancel: () => void;
}

const CARE: [Care, string][] = [['none', 'Sin atención: el médico no atendió al paciente'], ['partial', 'Atención parcial: se empezó, pero no se pudo terminar']];

// A consultation never started can only be declared without care: the server rejects «partial» for it (provisional rule, question 7.2) xd
export function declareForm(d: Declaration, a: DeclareActions, started: boolean): HTMLElement {
  const send = button(d.sending ? 'Guardando…' : 'Declarar incompleta', a.onConfirm);
  send.disabled = d.sending;
  const parts: Node[] = [
    radios<Care>({ name: 'care', legend: '¿Hubo atención?', options: started ? CARE : CARE.filter(([v]) => v === 'none'), selected: d.care, error: d.errors.care, onSelect: (v) => { d.care = v; a.onChange(); } }),
    field({ id: 'reason', label: 'Motivo administrativo (obligatorio)', value: d.reason, error: d.errors.reason, onInput: (v) => { d.reason = v; } }),
    el('p', { class: 'text-sm text-ink-soft', text: 'Se abre el caso y el paciente elige en línea entre una cita de seguimiento sin costo o el reembolso del 100%. No se puede deshacer.' }),
  ];
  if (d.errors.server) parts.push(el('p', { class: 'text-error', text: d.errors.server, attrs: { role: 'alert' } }));
  parts.push(el('div', { class: 'flex flex-wrap gap-3' }, [send, button('Cancelar', a.onCancel, false)]));
  return el('div', { class: 'mt-3 flex flex-col gap-4 border-l-4 border-mint bg-mint-bg p-4' }, parts);
}
