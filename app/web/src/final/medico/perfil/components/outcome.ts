// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// The result of saving one form: a quiet note on success or an alert on failure; both can take the focus. xd
import { alertBox, note } from '../../comun/piezas.js';
import type { Outcome } from '../state.js';

export function renderOutcome(outcome: Outcome | null): HTMLElement | null {
  if (!outcome) return null;
  const box = outcome.kind === 'ok' ? note([outcome.text]) : alertBox(outcome.text);
  box.setAttribute('tabindex', '-1');
  return box;
}
