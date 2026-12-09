// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Clínica blanca classes of lists, tables, tabs, status labels, sections and dialogs (theme tokens only; no cards). xd
import { el } from './dom.js';

/** Row list: name and meta at the left, the end column (status, actions) at the right from 521 px. xd */
export const ROWS = '@container';
export const ROW = 'grid grid-cols-1 items-center gap-x-5 gap-y-1.5 border-b border-line-soft py-3.5 @min-[521px]:grid-cols-[minmax(0,1fr)_auto]';
export const ROW_NAME = 'block text-lg font-medium';
export const ROW_META = 'block text-base text-ink-soft';
export const ROW_END = 'flex flex-wrap items-center gap-x-4 gap-y-1 @min-[521px]:justify-end';
export const ROW_SELECTED = 'bg-mint-bg px-3';

/** Data pairs: a term and its value per line; DL_SUMMARY is the right-aligned variant of a summary. xd */
export const DL_ROW = 'grid grid-cols-1 items-baseline gap-x-4 gap-y-0.5 border-b border-line-soft py-2.5 @min-[521px]:grid-cols-[170px_minmax(0,1fr)]';
export const DT = 'text-base text-ink-soft';
export const DD = 'text-md font-medium';
export const DL_SUMMARY = 'flex flex-wrap items-baseline justify-between gap-x-4 border-b border-line-soft py-2';
export const DT_SUMMARY = 'text-ink-soft';
export const DD_SUMMARY = 'text-right font-medium';

/** Table: a quiet frame, a banded header row and right-aligned numbers. xd */
export const TABLE_WRAP = 'overflow-x-auto rounded-lg border border-line-soft';
export const TABLE = 'w-full border-collapse text-sm';
export const TH = 'border-b border-line-mid bg-band px-3 py-2.5 text-left font-semibold whitespace-nowrap';
export const TD = 'border-b border-line-soft px-3 py-2.5 align-top';
export const TBODY = '[&>tr:last-child>td]:border-b-0';
export const NUM = 'text-right whitespace-nowrap';

/** Tabs: the selected one underlined in mint. xd */
export const TAB_LIST = 'mb-4 flex flex-wrap gap-1 border-b border-line-soft';
export const TAB =
  'min-h-12 cursor-pointer border-b-3 border-transparent px-4 text-ink-soft aria-selected:border-mint aria-selected:font-medium aria-selected:text-ink';

/** Status tones: always text plus a shape, never mint. xd */
export type Tone = 'normal' | 'done' | 'soft' | 'warn' | 'bad';

// Each tone draws its own mark before the text (dot, filled dot, dash, triangle, square), so no two utilities compete. xd
const CHIP = 'inline-flex w-fit items-center gap-1.75 whitespace-nowrap rounded-md border px-2.5 py-0.75 text-sm font-medium';
const DOT = 'before:size-2.25 before:rounded-full before:border-2';

/** The full class of a status chip in each tone. xd */
export const STATUS_CHIP: Record<Tone, string> = {
  normal: `${CHIP} border-line text-ink ${DOT} before:border-ink-soft`,
  done: `${CHIP} border-line text-ink ${DOT} before:border-ink before:bg-ink`,
  soft: `${CHIP} border-dashed border-line text-ink-off before:h-0.5 before:w-2.5 before:bg-ink-off`,
  warn: `${CHIP} border-line text-amber before:size-2.5 before:bg-current before:[clip-path:polygon(50%_0,100%_100%,0_100%)]`,
  bad: `${CHIP} border-error-line text-error before:size-2.25 before:rounded-xs before:bg-error`,
};

/** Text color of each tone, for a status written inside a sentence or a legend. xd */
export const TONE_TEXT: Record<Tone, string> = {
  normal: 'text-ink',
  done: 'text-ink',
  soft: 'text-ink-soft',
  warn: 'text-amber',
  bad: 'text-error',
};

// Tone of the database's appointment status codes: 1 booked, 2 paid, 3–5 canceled, 6 attended, 7 no-show, 8 incomplete care. xd
export const STATUS_TONE: Record<number, Tone> = { 1: 'normal', 2: 'normal', 3: 'bad', 4: 'bad', 5: 'bad', 6: 'done', 7: 'soft', 8: 'warn' };

/** A status chip with its text. xd */
export const statusChip = (text: string, tone: Tone): HTMLElement => el('span', { class: STATUS_CHIP[tone], text });

/** Neutral tag next to a name («Médico», «Sin costo»). xd */
export const R_TAG = 'inline-flex items-center rounded-sm border border-line px-2.5 py-0.75 text-sm font-medium text-ink whitespace-nowrap';

/** Page section with a strong top line, its help and a row of actions. xd */
export const SECTION = 'flex flex-col gap-3.5 border-t-2 border-line pt-7 pb-8';
export const SECTION_HELP = '-mt-2 max-w-[70ch] text-sm text-ink-soft';
export const ACTS = 'flex flex-wrap items-center gap-x-7 gap-y-2';
/** The title (h2) of a SECTION. xd */
export const SECTION_TITLE = 'text-2xl leading-snug font-semibold';
/** A count or short summary under a section title. xd */
export const COUNT = 'text-base text-ink-soft';
/** The closing row of a form: a 2 px line above and its actions. xd */
export const FORM_ACTS = `${ACTS} border-t-2 border-line pt-7`;
/** A confirmation inside the page (not a dialog): a line above, a title and the actions. xd */
export const INLINE_PANEL = 'mt-3.5 flex flex-col gap-4 border-t border-line-mid pt-4';
export const INLINE_TITLE = 'text-xl font-semibold';

/** Filters above a list. xd */
export const FILTERS = 'flex flex-wrap items-end gap-x-4 gap-y-3';
export const FILTER_FIELD = 'flex min-w-0 max-w-75 flex-[1_1_200px] flex-col gap-1.5';
export const FILTER_INPUT =
  'min-h-12 w-full rounded-md border border-line bg-paper px-3.5 text-md text-ink focus-visible:outline-3 focus-visible:outline-offset-1 ' +
  'focus-visible:outline-mint';

/** Empty, loading and breadcrumb lines. xd */
export const EMPTY = 'flex flex-col items-start gap-1.5 border-b border-line-soft pt-5 pb-6';
export const EMPTY_TITLE = 'text-xl font-semibold';
export const EMPTY_LINE = 'max-w-[62ch] text-ink-soft';
export const LOADING = 'py-6 text-ink-soft';
export const CRUMB_LINK = 'inline-flex min-h-11 items-center text-sm text-mint underline underline-offset-3 hover:text-mint-deep';

/** Native <dialog>: never `flex` on the element itself, or it shows while closed. xd */
export const DIALOG =
  'm-auto max-h-[calc(100vh-2rem)] w-[min(35rem,calc(100%-2rem))] overflow-auto rounded-lg border border-line bg-paper px-7 pt-7 pb-4 ' +
  'text-ink backdrop:bg-ink/60';
export const DIALOG_TITLE = 'text-2xl leading-snug font-semibold';
export const DIALOG_BODY = 'mt-4 flex flex-col gap-4';
export const DIALOG_ACTS = 'mt-4 flex flex-wrap items-center gap-x-7 gap-y-2 border-t border-line-soft pt-3';
/** The help under a numbered question, indented so it starts under the title (.sec .help). xd */
export const SECTION_HELP_INDENT = '-mt-2 max-w-[calc(70ch+40px)] pl-10 text-sm text-ink-soft';
/** A pending project fact (address, telephone): purple, weight 500, a thin dashed underline (.doc-ref). xd */
export const DOC_REF = 'font-medium text-doc underline decoration-dashed decoration-1 underline-offset-3';
/** FORM_ACTS that sticks to the bottom of a phone screen (under 700 px wide, at least 600 px high), on paper, never a shadow. xd */
export const FORM_ACTS_STICKY =
  'flex flex-wrap items-center gap-x-7 gap-y-2 border-t-2 border-line pt-7 max-[700px]:[@media(min-height:600px)]:sticky ' +
  'max-[700px]:[@media(min-height:600px)]:bottom-0 max-[700px]:[@media(min-height:600px)]:z-3 max-[700px]:[@media(min-height:600px)]:-mx-4 ' +
  'max-[700px]:[@media(min-height:600px)]:bg-paper max-[700px]:[@media(min-height:600px)]:px-4 max-[700px]:[@media(min-height:600px)]:py-3';
