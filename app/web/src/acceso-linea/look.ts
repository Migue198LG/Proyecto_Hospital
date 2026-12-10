// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR. xd
// Classes of «Pagar con línea de captura» that ui/ does not have: the large status chip and the 150 px | value rows of the canvas. xd
const CHIP_LG = 'inline-flex w-fit items-center gap-2 whitespace-nowrap rounded-md border px-3 py-1.5 text-base font-medium before:size-2.5';
const DOT = 'before:rounded-full before:border-2';

/** Large status chip under the title; never mint, one shape per tone. xd */
export const STATUS_CHIP_LG: Record<'normal' | 'done' | 'bad', string> = {
  normal: `${CHIP_LG} border-line text-ink ${DOT} before:border-ink-soft`,
  done: `${CHIP_LG} border-line text-ink ${DOT} before:border-ink before:bg-ink`,
  bad: `${CHIP_LG} border-error-line text-error before:rounded-xs before:bg-error`,
};

/** A term and its value side by side (the page column is narrower than DL_ROW's breakpoint); on a small phone the value goes below, or a full date would break into many lines. xd */
export const PAY_ROW = 'grid grid-cols-[150px_minmax(0,1fr)] max-[400px]:grid-cols-1 items-baseline gap-x-4 gap-y-0.5 border-b border-line-soft py-2.5';
export const PAY_DT = 'text-base text-ink-soft';
export const PAY_DD = 'text-md font-medium';
export const PAY_DD_BIG = 'text-xl font-semibold';
export const PAY_DD_LATE = 'text-md font-semibold text-amber';
