// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// The backdrop of the access pages C01–C05 (owner exception, 2026-12-09): a soft band with paper grain and four appointment blocks,
// and the form in a white card, as the canvas draws them. Decoration only: every piece is aria-hidden and takes no pointer events. xd
import { el } from './dom.js';

const NS = 'http://www.w3.org/2000/svg';

/** The <main> of an access page: the band tone, tall enough to fill the window under the 69 px header. xd */
export const ACCESS_MAIN = 'relative w-full overflow-hidden bg-band min-h-[calc(100vh-69px)]';
/** The white card that holds the form. xd */
export const ACCESS_CARD =
  'flex flex-col gap-5 rounded-lg border border-line bg-paper px-9 pt-9 pb-7 max-[520px]:px-5 max-[520px]:pt-6 max-[520px]:pb-5';

// The four appointment blocks of the canvas (.appt.a1–a4), hidden under 700 px. xd
const SLOTS = [
  'left-[14%] top-[146px] w-[22%] h-[142px]',
  'right-[8%] top-[290px] w-[18%] h-[142px]',
  'left-[30%] top-[578px] w-[20%] h-[142px]',
  'right-[22%] top-[74px] w-[14%] h-[70px]',
];

/** The paper grain: fractal noise without color, multiplied over the band at 9 %. xd */
function grain(): SVGSVGElement {
  const make = <K extends keyof SVGElementTagNameMap>(tag: K, attrs: Record<string, string>): SVGElementTagNameMap[K] => {
    const node = document.createElementNS(NS, tag);
    for (const [key, value] of Object.entries(attrs)) node.setAttribute(key, value);
    return node;
  };
  const svg = make('svg', { class: 'pointer-events-none absolute inset-0 size-full opacity-9 mix-blend-multiply', 'aria-hidden': 'true', focusable: 'false' });
  const filter = make('filter', { id: 'access-paper' });
  filter.append(
    make('feTurbulence', { type: 'fractalNoise', baseFrequency: '0.85', numOctaves: '3', stitchTiles: 'stitch' }),
    make('feColorMatrix', { type: 'saturate', values: '0' }),
  );
  svg.append(filter, make('rect', { width: '100%', height: '100%', filter: 'url(#access-paper)' }));
  return svg;
}

/** Fills an access <main> with the grain, the blocks and a centered column; returns the card the page draws into. xd */
export function accessBackdrop(main: HTMLElement, column: string): HTMLElement {
  const card = el('div', { class: ACCESS_CARD });
  main.replaceChildren(
    grain(),
    ...SLOTS.map((place) => el('span', { class: `pointer-events-none absolute rounded-md bg-slot max-[700px]:hidden ${place}`, attrs: { 'aria-hidden': 'true' } })),
    el('div', { class: `relative z-1 mx-auto w-full px-4 ${column}` }, [card]),
  );
  return card;
}
