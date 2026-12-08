// Owner: team front-medico (UI-D02). Other teams change this file only through a reviewed PR. xd
// The appointment lists of Consultas: «Iniciar consulta» only with the arrival registered (D-55; D-128), the highlighted row, empty text. xd
import { el } from '../../../../ui/dom.js';
import type { Appt } from '../../comun/citas.js';
import { apptRow } from '../../comun/filas.js';
import { STATUS_PAID } from '../../comun/reglas.js';

export interface ListProps {
  appts: Appt[];
  /** Past lists show the full date on each row. xd */
  withDate: boolean;
  highlight: string;
  emptyText: string;
  onStart: (appt: Appt, button: HTMLButtonElement) => void;
}

/** Reception registered the arrival of a paid appointment and the consultation was not started yet. xd */
const canStart = (a: Appt): boolean => a.status === STATUS_PAID && a.arrivedAt !== null && a.state === 'not_started';

function startButton(a: Appt, onStart: ListProps['onStart']): HTMLButtonElement {
  const node = el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white disabled:opacity-60', text: 'Iniciar consulta', attrs: { type: 'button' } });
  node.addEventListener('click', () => onStart(a, node));
  return node;
}

export function renderList(p: ListProps): HTMLElement {
  if (p.appts.length === 0) return el('p', { class: 'py-3 text-ink-soft', text: p.emptyText });
  return el('ul', {}, p.appts.map((a) => apptRow(a, {
    date: p.withDate,
    highlight: a.folio === p.highlight,
    start: canStart(a) ? startButton(a, p.onStart) : undefined,
  })));
}
