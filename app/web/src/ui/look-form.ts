// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Clínica blanca classes of actions, links, fields and choices (theme tokens only; no shadows, no filled buttons). xd

const FOCUS_INK = 'focus-visible:outline-3 focus-visible:outline-offset-3 focus-visible:outline-ink';

/** Primary action: mint text with a thick underline, never a filled button. xd */
const PRIMARY_HEAD = 'inline-flex min-h-12 cursor-pointer items-center justify-center w-fit border-b-3 border-mint';
const PRIMARY_TAIL =
  `leading-tight font-semibold text-mint-deep transition-colors hover:border-mint-deep hover:bg-mint-bg ${FOCUS_INK} ` +
  'disabled:cursor-progress disabled:border-line disabled:text-ink-soft aria-disabled:cursor-progress aria-disabled:border-line ' +
  'aria-disabled:text-ink-soft motion-reduce:transition-none';
export const ACTION_PRIMARY = `${PRIMARY_HEAD} px-1.5 text-lg ${PRIMARY_TAIL}`;
/** The same primary action in a dense place (filters, rows). xd */
export const ACTION_PRIMARY_SM = `${PRIMARY_HEAD} px-4.5 text-base ${PRIMARY_TAIL}`;
/** Secondary action: ink text with a thin underline. xd */
const QUIET_HEAD = 'inline-flex min-h-12 cursor-pointer items-center justify-center w-fit';
const QUIET_TAIL =
  'text-base leading-tight font-medium text-ink ' +
  `underline decoration-line underline-offset-4 hover:text-mint hover:decoration-mint ${FOCUS_INK} ` +
  'disabled:cursor-progress disabled:text-ink-soft aria-disabled:cursor-progress aria-disabled:text-ink-soft';
export const ACTION_QUIET = `${QUIET_HEAD} px-1 ${QUIET_TAIL}`;
/** The same secondary action beside ACTION_PRIMARY_SM, with its padding. xd */
export const ACTION_QUIET_SM = `${QUIET_HEAD} px-4.5 ${QUIET_TAIL}`;
const LINK_BOX = 'inline-flex cursor-pointer items-center whitespace-nowrap text-base';
const LINK_LOOK = 'text-mint underline underline-offset-3 hover:text-mint-deep';
/** A link that acts (navigation styled as an action). xd */
export const LINK_ACTION = `${LINK_BOX} min-h-12 font-medium ${LINK_LOOK}`;
/** The same link at 18 px, for the public home page. xd */
export const LINK_ACTION_LG = `inline-flex min-h-12 cursor-pointer items-center whitespace-nowrap text-lg font-medium ${LINK_LOOK}`;
/** The same link inside a list row. xd */
export const LINK_ROW = `${LINK_BOX} min-h-11 font-medium ${LINK_LOOK}`;
/** The bolder link of the access pages. xd */
export const LINK_ACTION_STRONG = `${LINK_BOX} min-h-12 font-semibold ${LINK_LOOK}`;
/** A link inside a sentence: it keeps the line's size and height. xd */
export const LINK_INLINE = LINK_LOOK;
/** A lone field that should not stretch across the page (640 px). xd */
export const FIELD_MAX = 'max-w-160';
/** «Leer más»: the disclosure (summary or button) after a help line, and the text it opens. xd */
export const MORE_SUMMARY = 'inline-flex min-h-11 cursor-pointer items-center text-mint underline underline-offset-3';
export const MORE_TEXT = 'text-sm text-ink-soft';

/** Labeled field: wrapper, label, hint, error and the Caps Lock warning. xd */
export const FIELD_WRAP = 'flex min-w-0 flex-col gap-1.5';
export const LABEL = 'text-base font-medium text-ink';
export const HINT = 'text-sm text-ink-soft';
export const FIELD_ERROR = 'flex items-center gap-1.5 text-base font-medium text-error';
export const CAPS = 'flex items-center gap-1.5 text-base font-medium text-amber';

const CONTROL =
  'w-full rounded-md border border-line bg-paper px-3.5 text-lg text-ink placeholder:text-ink-off hover:border-ink-soft ' +
  'focus-visible:outline-3 focus-visible:outline-offset-1 focus-visible:outline-mint aria-invalid:border-2 aria-invalid:border-error';
/** Text control of 52 px; INPUT_LG (56 px) is for the access pages; only text inputs turn grey when read-only (a select always matches :read-only). xd */
export const INPUT = `min-h-13 ${CONTROL} read-only:bg-off-bg`;
export const INPUT_LG = `min-h-14 ${CONTROL} read-only:bg-off-bg`;
export const SELECT = `min-h-13 ${CONTROL} cursor-pointer`;
export const TEXTAREA =
  'min-h-26 w-full resize-y rounded-md border border-line bg-paper px-3.5 py-3 text-md text-ink focus-visible:outline-3 ' +
  'focus-visible:outline-offset-1 focus-visible:outline-mint aria-invalid:border-2 aria-invalid:border-error';

/** Legend of a choice group: a field label, or the question itself. xd */
export const LEGEND = 'mb-1.5 p-0 text-base font-medium';
export const LEGEND_QUESTION = 'mb-1.5 p-0 text-2xl leading-snug font-semibold';

const CHOICE_FOCUS = 'has-focus-visible:outline-3 has-focus-visible:-outline-offset-3 has-focus-visible:outline-ink';
const CHOICE_OFF = 'has-disabled:cursor-not-allowed has-disabled:text-ink-off';
/** Option row: a native radio or checkbox, its name and meta, and an optional end column. xd */
const RADIO_ROW_REST =
  `items-center gap-x-3.5 border-b border-line-soft p-3 hover:bg-hover has-checked:bg-mint-bg ${CHOICE_FOCUS} ${CHOICE_OFF}`;
export const RADIO_ROW = `group grid min-h-16 cursor-pointer grid-cols-[22px_minmax(0,1fr)] ${RADIO_ROW_REST}`;
export const RADIO_ROW_END = `group grid min-h-16 cursor-pointer grid-cols-[22px_minmax(0,1fr)_auto] ${RADIO_ROW_REST}`;
export const ROW_INPUT = 'm-0 size-5.5 accent-mint focus-visible:outline-none';
export const OPT_NAME = 'block text-lg group-has-checked:font-medium';
export const OPT_META = 'block text-base text-ink-soft';
export const OPT_END = 'text-right text-md font-medium whitespace-nowrap';

/** Option tile: a bordered choice in a grid (doctors, hours). xd */
export const RADIO_TILE =
  'grid cursor-pointer grid-cols-[22px_minmax(0,1fr)] content-start gap-x-3 rounded-lg border border-line-mid bg-paper p-4 ' +
  'hover:border-line hover:bg-hover has-checked:border-2 has-checked:border-mint has-checked:bg-mint-bg has-checked:p-3.75 ' +
  `${CHOICE_FOCUS} ${CHOICE_OFF}`;
export const TILE_INPUT = 'mt-0.5 size-5.5 accent-mint focus-visible:outline-none';
export const TILE_BODY = 'flex min-w-0 flex-col gap-1';
export const TILE_NAME = 'text-lg leading-snug font-medium';
export const TILE_META = 'text-base text-ink-soft';
export const HOUR_NAME = 'text-xl font-semibold';

/** Numbered question or section heading: a plain number, never a circle. xd */
export const QUESTION = 'flex items-baseline gap-3 text-2xl leading-snug font-semibold';
export const QUESTION_N = 'w-7 flex-none font-semibold text-mint';

/** Grid of form fields: 240 px columns (reception), or 280 px (administration). xd */
export const FIELD_GRID = 'grid grid-cols-[repeat(auto-fit,minmax(min(240px,100%),1fr))] gap-x-6 gap-y-4.5';
export const FIELD_GRID_WIDE = 'grid grid-cols-[repeat(auto-fit,minmax(min(280px,100%),1fr))] gap-x-6 gap-y-5';
/** «Buscar» inside a field: the input grows, the button keeps its width. xd */
export const SEARCH = 'flex gap-2';
export const SEARCH_BTN =
  'min-h-12 flex-none cursor-pointer rounded-md border border-line bg-paper px-4 text-base font-medium text-ink hover:border-ink-soft ' +
  'hover:bg-hover focus-visible:outline-3 focus-visible:outline-offset-2 focus-visible:outline-ink';
/** The text a «Leer más» or «¿Olvidó…?» disclosure opens: a 70-character column close under its summary (.more > div). xd */
export const MORE_BODY = 'flex max-w-[70ch] flex-col gap-1.5 pb-1.5 leading-[1.45]';
/** The «(opcional)» mark inside a label: grey and weight 400. xd */
export const OPTIONAL_TAG = 'font-normal text-ink-soft';
/** The leading icon inside a text control (20 px, mint, never clickable); the control gets INPUT_ICON_PAD. xd */
export const INPUT_ICON = 'pointer-events-none absolute top-1/2 left-3.5 -translate-y-1/2 text-mint';
export const INPUT_ICON_PAD = 'pl-12';
