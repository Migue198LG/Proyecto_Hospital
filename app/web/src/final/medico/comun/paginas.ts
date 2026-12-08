// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Paging of the doctor's long lists (Recetas, Bitácora de citas): «Página X de Y» with «Anterior» and «Siguiente». xd
import type { LogPage } from '../../../../../shared/contract.js';
import { el } from '../../../ui/dom.js';

const BUTTON = 'min-h-11 rounded-md border border-line px-4 py-2 font-medium text-ink disabled:opacity-60';

/** How many pages the result has (at least 1). xd */
export const pageCount = <T>(p: LogPage<T>): number => Math.max(1, Math.ceil(p.total / p.pageSize));

function pageButton(text: string, disabled: boolean, onClick: () => void): HTMLButtonElement {
  const b = el('button', { class: BUTTON, text, attrs: { type: 'button' } });
  b.disabled = disabled;
  b.addEventListener('click', onClick);
  return b;
}

/** The pager, or nothing when everything fits in one page. xd */
export function pager<T>(p: LogPage<T>, onPage: (page: number) => void): HTMLElement | undefined {
  const pages = pageCount(p);
  if (pages === 1) return undefined;
  return el('nav', { class: 'mt-4 flex flex-wrap items-center gap-3', attrs: { 'aria-label': 'Páginas' } }, [
    pageButton('Anterior', p.page <= 1, () => onPage(p.page - 1)),
    el('p', { class: 'text-ink-soft', text: `Página ${p.page} de ${pages}` }),
    pageButton('Siguiente', p.page >= pages, () => onPage(p.page + 1)),
  ]);
}
