// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// The table of the canvases (.tbl): no frame, a 2 px ink line under the headers and a 1 px line between rows. xd

/** Scroll container of a wide table; give it tabindex=0, role=region and an aria-label when it can overflow. It is relative, so an
 * absolute child (a sr-only header) stays clipped inside it instead of widening the page. xd */
export const TABLE_SCROLL = 'relative max-w-full overflow-x-auto focus-visible:outline-3 focus-visible:outline-offset-2 focus-visible:outline-mint';
/** The <table>: 760 px minimum, so a narrow screen scrolls it instead of crushing it. xd */
export const TABLE_PLAIN = 'w-full min-w-190 border-collapse text-base';
export const TH = 'border-b-2 border-ink py-2.5 pr-4 text-left align-bottom font-medium whitespace-nowrap text-ink-soft';
export const TD = 'border-b border-line-soft py-3 pr-4 align-top';
/** A <th scope="row"> inside the body: reads as a plain cell. xd */
export const ROW_TH = 'border-b border-line-soft py-3 pr-4 text-left align-top font-normal text-ink';
export const TR = 'hover:bg-hover';
/** Main and secondary line inside a cell. xd */
export const T_MAIN = 'block font-medium text-ink';
export const T_SUB = 'block text-sm text-ink-soft';
/** Amounts and counts, on <th> and <td>. xd */
export const T_NUM = 'text-right whitespace-nowrap';
/** The cell of row actions: its links side by side, 16 px apart. xd */
export const T_ACT = 'whitespace-nowrap';
export const T_ACTS = 'flex flex-wrap items-center gap-x-4';
/** Institutional identifiers and folios. xd */
export const T_ID = 'whitespace-nowrap tracking-[0.04em]';
