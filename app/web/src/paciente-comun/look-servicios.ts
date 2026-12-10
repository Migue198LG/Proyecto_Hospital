// Owner: team front-paciente (UI-P10–UI-P12). Other teams change this file only through a reviewed PR. xd
// Clínica blanca pieces of the patient services and data screens that ui/ and look.ts do not have. xd
import type { ServiceRequestState } from '../../../shared/contract.js';
import { el } from '../ui/dom.js';
import { icon } from '../ui/icon.js';
import { MORE_BODY } from '../ui/look-form.js';
import type { Tone } from '../ui/look-list.js';
import { NOTICE, noticeIcon } from '../ui/notice.js';

/** The tone of each service state as a status chip (the text stays the state's). xd */
export const SERVICE_TONE: Record<ServiceRequestState, Tone> = {
  pending_collection: 'warn', to_perform: 'normal', arrival_registered: 'normal', performed: 'done', no_show: 'bad',
};

// The large chip under a page title (.status): 16 px text and a 10 px mark, each tone with its own mark. xd
const CHIP_LG = 'inline-flex w-fit items-center gap-2 whitespace-nowrap rounded-md border px-3 py-1.5 text-base font-medium';
const CHIP_LG_TONE = {
  normal: `${CHIP_LG} border-line text-ink before:size-2.5 before:rounded-full before:border-2 before:border-ink-soft`,
  warn: `${CHIP_LG} border-line text-amber before:h-2.5 before:w-3 before:bg-current before:[clip-path:polygon(50%_0,100%_100%,0_100%)]`,
};

/** The state of a page as a large chip, with the -mt-2 the canvas draws under the title block. xd */
export const statusChipLg = (text: string, tone: keyof typeof CHIP_LG_TONE): HTMLElement =>
  el('div', { class: '-mt-2' }, [el('span', { class: CHIP_LG_TONE[tone], text })]);

/** The summary of a «Leer más» disclosure: its own text while closed and «Leer menos» while open (the details needs `group`). xd */
export const moreToggle = (openText: string, summaryClass: string): HTMLElement =>
  el('summary', { class: summaryClass }, [
    el('span', { class: 'group-open:hidden', text: openText }),
    el('span', { class: 'hidden group-open:inline', text: 'Leer menos' }),
  ]);

// The «Leer más» summary of an info notice takes the notice's own color. xd
const NOTICE_SUMMARY = 'inline-flex min-h-11 cursor-pointer items-center text-current underline underline-offset-3';

/** The info notice of a person who turned 18: its icon, a bold title and a «Leer más» that opens one paragraph. xd */
export const noticeMore = (root: 'div' | 'section', title: HTMLElement, text: string, attrs: Record<string, string> = {}): HTMLElement =>
  el(root, { class: `${NOTICE.info} grid grid-cols-[22px_minmax(0,1fr)] gap-x-3`, attrs }, [
    noticeIcon('info'),
    el('div', { class: 'flex min-w-0 flex-col gap-1' }, [
      title,
      el('details', { class: 'group' }, [moreToggle('Leer más', NOTICE_SUMMARY), el('div', { class: MORE_BODY }, [el('p', { text })])]),
    ]),
  ]);

/** The line of help under a section title, and the title (h3) of a block inside a section. xd */
export const SECTION_SUB = '-mt-1.5 max-w-[70ch] text-base text-ink-soft';
export const SUBTITLE = 'mt-5.5 mb-1 text-xl font-semibold';

/** The blue note of a success: the canvas draws the check-circle glyph, which notice('info') does not. xd */
export const noticeOk = (body: string, attrs: Record<string, string> = {}): HTMLElement =>
  el('div', { class: `${NOTICE.info} grid grid-cols-[22px_minmax(0,1fr)] gap-x-3`, attrs }, [
    icon('check-circle', { size: 22, class: 'mt-0.5' }),
    el('div', { class: 'flex min-w-0 flex-col gap-1' }, [el('p', { text: body })]),
  ]);

/** A row of earlier values, the block under a service's result and the inline editor form, shared by the data and minor screens. xd */
export const EARLIER_ROW = 'flex flex-wrap justify-between gap-x-4 gap-y-1 border-b border-line-soft py-1.5 text-base last:border-b-0';
export const RESULT_BLOCK = 'mt-3.5 flex flex-col gap-1.5 border-t border-line-soft pt-3.5';
export const INLINE_FORM = 'flex flex-wrap items-end gap-x-3.5 gap-y-2.5';
