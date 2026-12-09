// Owner: team front-medico (UI-D02, UI-D03). Other teams change this file only through a reviewed PR. xd
// One history section of the record: the last three items the server sent and «Ver otros», which asks the server again for the items of the chosen day (D-122). xd
import { errorText, field, message } from '../../../ui/controls.js';
import { el } from '../../../ui/dom.js';
import { EMPTY_LINE, ROWS, SECTION, SECTION_TITLE } from '../../../ui/look-list.js';

export interface HistoryProps<T> {
  title: string;
  id: string;
  /** The last three, as the server sent them without a day. xd */
  items: T[];
  row: (item: T) => HTMLElement;
  empty: string;
  /** The items of one day (YYYY-MM-DD), read from the server. xd */
  read: (day: string) => Promise<T[]>;
}

export function historySection<T>(p: HistoryProps<T>): HTMLElement {
  const list = el('ul', { class: ROWS });
  const status = el('p', { class: EMPTY_LINE, attrs: { role: 'status' } });
  const problem = el('div');
  // Only the answer of the last chosen day is drawn, whatever order the answers arrive in. xd
  let ticket = 0;
  const show = (items: T[], empty: string): void => {
    problem.replaceChildren();
    list.replaceChildren(...items.map(p.row));
    status.textContent = items.length ? '' : empty;
  };
  const pick = (day: string): void => {
    ticket += 1;
    const mine = ticket;
    if (!day) return show(p.items, p.empty);
    problem.replaceChildren();
    list.replaceChildren();
    status.textContent = 'Buscando…';
    p.read(day)
      .then((items) => { if (mine === ticket) show(items, 'No hay registros ese día.'); })
      .catch((error: unknown) => {
        if (mine !== ticket) return;
        status.textContent = '';
        problem.replaceChildren(message('error', errorText(error)));
      });
  };
  show(p.items, p.empty);
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': p.id } }, [
    el('h2', { class: SECTION_TITLE, text: p.title, attrs: { id: p.id } }),
    status,
    problem,
    list,
    field({ id: `${p.id}-dia`, label: 'Ver otros: elija una fecha', hint: 'Borre la fecha para volver a los tres más recientes.', type: 'date', value: '', onInput: pick }),
  ]);
}
