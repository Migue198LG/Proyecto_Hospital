// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Paging of the doctor's long lists (Recetas, Bitácora de citas): «Página X de Y» with «Anterior» and «Siguiente». xd
import type { LogPage } from '../../../../../shared/contract.js';
import { el } from '../../../ui/dom.js';
import { ACTION_QUIET } from '../../../ui/look-form.js';
import { ACTS } from '../../../ui/look-list.js';

/** How many pages the result has (at least 1). xd */
export const pageCount = <T>(p: LogPage<T>): number => Math.max(1, Math.ceil(p.total / p.pageSize));

function pageButton(text: string, disabled: boolean, onClick: () => void): HTMLButtonElement {
  const b = el('button', { class: ACTION_QUIET, text, attrs: { type: 'button' } });
  b.disabled = disabled;
  b.addEventListener('click', onClick);
  return b;
}

/** The pager, or nothing when everything fits in one page. xd */
export function pager<T>(p: LogPage<T>, onPage: (page: number) => void): HTMLElement | undefined {
  const pages = pageCount(p);
  if (pages === 1) return undefined;
  return el('nav', { class: ACTS, attrs: { 'aria-label': 'Páginas' } }, [
    pageButton('Anterior', p.page <= 1, () => onPage(p.page - 1)),
    el('p', { class: 'text-base text-ink-soft', text: `Página ${p.page} de ${pages}` }),
    pageButton('Siguiente', p.page >= pages, () => onPage(p.page + 1)),
  ]);
}
