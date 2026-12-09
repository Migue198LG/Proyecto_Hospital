// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Clínica blanca classes of the page frames: skip link, header, menus, <main>, footer and page titles (theme tokens only). xd

/** Skip link: hidden above the page until it takes the focus. xd */
export const SKIP = 'absolute -top-20 left-4 z-10 rounded-md bg-mint px-4 py-3 text-white focus:top-2';

export const HEADER = 'border-b border-line-soft';
/** Header row of the public and patient pages (1240 px). xd */
export const HEADER_ROW = 'mx-auto flex min-h-17 max-w-310 flex-wrap items-center gap-x-4 gap-y-2 px-4';
/** Header row of the doctor's and staff pages (1320 px). xd */
export const HEADER_ROW_WIDE = 'mx-auto flex min-h-17 max-w-330 flex-wrap items-center gap-x-4 gap-y-2 px-4';
export const BRAND = 'mr-3 flex min-h-12 items-center font-semibold text-ink';

/** Main menu of the patient portal: its own full-width row under the brand and who, so the visual order matches the DOM. xd */
export const TOP_NAV = 'w-full';
export const TOP_NAV_LIST = 'flex flex-wrap gap-0.5';
export const TOP_NAV_LINK =
  'flex min-h-12 items-center whitespace-nowrap border-b-3 border-transparent px-3 text-base text-ink-soft hover:text-ink ' +
  'aria-[current=page]:border-mint aria-[current=page]:font-medium aria-[current=page]:text-ink';
/** Who is signed in and «Cerrar sesión» in the patient header. xd */
export const WHO_PORTAL = 'ml-auto flex items-center gap-4 text-base text-ink-soft';

/** Doctor's and staff header: who is signed in, at the right. xd */
export const WHO_STAFF = 'ml-auto flex flex-wrap items-center gap-4 text-sm text-ink-soft';
export const WHO_BLOCK = 'flex flex-col text-right leading-snug';
export const WHO_NAME = 'text-base font-medium text-ink';
export const SIGN_OUT =
  'flex min-h-12 cursor-pointer items-center text-mint underline underline-offset-3 hover:text-mint-deep disabled:cursor-progress';

/** Side menu of the doctor's and staff pages: above the content on narrow screens, a sticky column from 901 px. xd */
export const SIDE_NAV =
  'self-start pt-4 max-[901px]:border-b max-[901px]:border-line-soft max-[901px]:pb-2 min-[901px]:sticky min-[901px]:top-0 min-[901px]:pt-7';
export const SIDE_LIST = 'flex flex-col';
export const SIDE_LINK =
  'flex min-h-12 items-center border-l-3 border-transparent px-3.5 text-base text-ink-soft hover:bg-hover hover:text-ink ' +
  'aria-[current=page]:border-mint aria-[current=page]:bg-mint-bg aria-[current=page]:font-medium aria-[current=page]:text-ink';
export const STAFF_BODY =
  'mx-auto grid max-w-330 grid-cols-1 gap-x-8 px-4 min-[901px]:grid-cols-[220px_minmax(0,1fr)] print:grid-cols-1';

/** The <main> of the patient, doctor and staff frames: one 24 px gap between the page's blocks replaces their own margins. xd */
export const PAGE_MAIN = 'flex min-w-0 flex-col gap-6 pt-8 pb-18 *:my-0';
export const PORTAL_MAIN = `mx-auto w-full max-w-310 px-4 ${PAGE_MAIN}`;

/** Links of the public header. xd */
export const PUBLIC_LIST = 'ml-auto flex flex-wrap items-center gap-2.5';
export const PUBLIC_LINK = 'inline-flex min-h-12 items-center text-mint hover:text-mint-deep';

/** A 1240 px column of the public and patient pages, for blocks that sit inside a full-width band. xd */
export const WRAP = 'mx-auto w-full max-w-310 px-4';

export const FOOTER = 'mx-auto w-full max-w-310 px-4 pt-2 pb-8';
export const FOOTER_TEXT = 'border-t border-line-soft pt-4 text-sm text-ink-soft';

/** Page title (h1) and its introduction: portal pages (patient and public) and the doctor's and staff pages. xd */
export const TITLE_PORTAL = 'text-3xl font-semibold tracking-[-0.01em] text-balance min-[700px]:text-4xl';
export const INTRO_PORTAL = 'mt-1 max-w-[62ch] text-base text-ink-soft';
export const TITLE_STAFF = 'text-3xl font-semibold tracking-[-0.01em] text-balance min-[700px]:text-4xl';
export const INTRO_STAFF = 'mt-1 text-ink-soft';

/** Page title with its action at the right (wraps under it on narrow screens). xd */
export const PAGE_HEAD = 'flex flex-wrap items-end justify-between gap-x-6 gap-y-3';
/** A form's closing bar that stays at the foot of a phone screen (under 700 px wide and over 600 px tall). xd */
export const STICKY_ACTS =
  '[@media(max-width:699px)_and_(min-height:600px)]:sticky [@media(max-width:699px)_and_(min-height:600px)]:bottom-0 ' +
  '[@media(max-width:699px)_and_(min-height:600px)]:z-3 [@media(max-width:699px)_and_(min-height:600px)]:-mx-4 ' +
  '[@media(max-width:699px)_and_(min-height:600px)]:bg-paper [@media(max-width:699px)_and_(min-height:600px)]:px-4 ' +
  '[@media(max-width:699px)_and_(min-height:600px)]:py-3 [@media(max-width:699px)_and_(min-height:600px)]:pb-[calc(12px+env(safe-area-inset-bottom,0px))]';

/** Staff frame with the compact menu: under 1024 px the side menu and who are hidden and «Menú» opens them under the header. xd */
export const STAFF_BODY_COMPACT =
  'mx-auto grid max-w-330 grid-cols-1 gap-x-8 px-4 min-[1024px]:grid-cols-[220px_minmax(0,1fr)] print:grid-cols-1';
export const SIDE_NAV_COMPACT = 'self-start pt-7 max-[1024px]:hidden min-[1024px]:sticky min-[1024px]:top-0';
export const WHO_COMPACT = `${WHO_STAFF} max-[1024px]:hidden`;
export const MENU = 'ml-auto min-[1024px]:hidden';
export const MENU_BUTTON =
  'flex min-h-12 cursor-pointer list-none items-center rounded-md border border-line px-4 font-medium [&::-webkit-details-marker]:hidden ' +
  'focus-visible:outline-3 focus-visible:outline-offset-2 focus-visible:outline-ink';
export const MENU_LIST = 'absolute inset-x-0 top-full z-4 flex flex-col border-b border-line-soft bg-paper px-4 pt-2 pb-4';
export const MENU_LINK =
  'flex min-h-13 items-center border-b border-line-soft text-ink aria-[current=page]:font-medium aria-[current=page]:text-mint';
export const MENU_WHO = 'flex flex-col gap-1 pt-3 text-sm text-ink-soft';
