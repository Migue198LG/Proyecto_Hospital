// Owner: team admin-caja (UI-K03). Other teams change this file only through a reviewed PR. xd
// Prominent notice that the screen is not connected to the database. xd
import { el } from '../../ui/dom.js';

export function renderBanner(): HTMLElement {
  return el('div', { class: 'mt-4 rounded-md border-2 border-amber bg-white p-4 font-medium text-amber', attrs: { role: 'note' } }, [
    el('p', {
      text: 'Vista provisional: sin conexión a la base de datos. Las ventas se implementan en la entrega final.',
    }),
  ]);
}
