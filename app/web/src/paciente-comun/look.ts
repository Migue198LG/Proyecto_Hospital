// Owner: team front-paciente (UI-P01–UI-P13). Other teams change this file only through a reviewed PR.
import { MORE_SUMMARY } from '../ui/look-form.js';
import { DD, type Tone } from '../ui/look-list.js';
// Clínica blanca classes of the patient portal that ui/ does not have: columns, the sticky receipt, action bars and sections. xd

/** Two columns: the questions (FORM) and «Su cita» (DOC_WRAP) beside them from 1000 px. xd */
export const COLS = 'flex flex-wrap items-start gap-x-16 gap-y-8';
export const FORM = '@container flex min-w-0 flex-[999_1_620px] flex-col';
export const DOC_WRAP =
  'min-w-0 max-w-full flex-[1_1_300px] min-[1000px]:sticky min-[1000px]:top-[max(24px,calc(50vh_-_220px))] ' +
  'min-[1000px]:max-h-[calc(100vh_-_48px)] min-[1000px]:max-w-85 min-[1000px]:overflow-auto';
/** Title block at the top of a FORM column. xd */
export const TOP = 'flex flex-col gap-6 pb-7';

export const WAIT = 'py-4 text-ink-soft';

// The action bar after an alert (no line); on a phone it sticks to the bottom like FORM_ACTS_STICKY of ui/ (paper, never a shadow). xd
const BAR_PHONE =
  'max-[700px]:[@media(min-height:600px)]:sticky max-[700px]:[@media(min-height:600px)]:bottom-0 max-[700px]:[@media(min-height:600px)]:z-3 ' +
  'max-[700px]:[@media(min-height:600px)]:-mx-4 max-[700px]:[@media(min-height:600px)]:bg-paper max-[700px]:[@media(min-height:600px)]:px-4 ' +
  'max-[700px]:[@media(min-height:600px)]:py-3';
/** The same bar with no line, for when an alert sits just above it. xd */
export const ACTION_BAR_AFTER_ALERT =
  'flex flex-wrap items-center gap-x-7 gap-y-3 border-t-0 pt-3.5 ' + BAR_PHONE;
/** The total shown above the bar on a phone only. xd */
export const MTOTAL = 'hidden basis-full justify-between text-md max-[700px]:flex';

export const MORE_ACTIONS = 'flex flex-wrap items-center gap-x-6 gap-y-3 border-t-2 border-line pt-6';
/** A «Leer más» summary outside a MORE_TEXT block keeps the 16 px of its page. xd */
export const MORE_SUMMARY_INHERIT = `${MORE_SUMMARY} text-base`;

/** A label and its text side by side from 561 px of container. xd */
export const FACT_ROW =
  'grid grid-cols-1 gap-x-5 gap-y-1 border-b border-line-soft py-3.5 first:pt-1 @min-[561px]:grid-cols-[150px_minmax(0,1fr)]';
export const BACK = 'mt-2 inline-flex min-h-12 items-center self-start text-md text-mint underline underline-offset-3 hover:text-mint-deep';

/** Data pairs of a page: the list (DL_WRAP) and the line de captura with its copy link. xd */
export const DL_WRAP = '@container max-w-160';
export const DD_BIG = `${DD} flex flex-wrap items-baseline gap-x-4 gap-y-1`;
export const DD_NUM = 'text-lg tracking-[0.04em]';

// The status chip under a page title: the tones of ui/look-list.ts at the 16 px size of the canvas (padding 6 × 12 px). xd
const CHIP_LG = 'inline-flex w-fit items-center gap-2 whitespace-nowrap rounded-md border px-3 py-1.5 text-base font-medium';
const DOT_LG = 'before:size-2.5 before:rounded-full before:border-2';
export const STATUS_CHIP_LG: Record<Tone, string> = {
  normal: `${CHIP_LG} border-line text-ink ${DOT_LG} before:border-ink-soft`,
  done: `${CHIP_LG} border-line text-ink ${DOT_LG} before:border-ink before:bg-ink`,
  soft: `${CHIP_LG} border-dashed border-line text-ink-off before:h-0.5 before:w-3 before:bg-ink-off`,
  warn: `${CHIP_LG} border-line text-amber before:size-3 before:bg-current before:[clip-path:polygon(50%_0,100%_100%,0_100%)]`,
  bad: `${CHIP_LG} border-error-line text-error before:size-2.5 before:rounded-xs before:bg-error`,
};
