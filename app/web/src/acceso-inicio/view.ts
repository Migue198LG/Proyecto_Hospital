// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// Draws the public home from the state.
import { el } from '../ui/dom.js';
import { WRAP } from '../ui/look-frame.js';
import { booker, type BookerActions } from './components/booker.js';
import { hero, specialties, steps, visit } from './components/blocks.js';
import { faq, help } from './components/faq.js';

export interface ViewActions extends BookerActions {
  onPick: (id: number) => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  // A mint band across the window (owner exception, 2026-12-09) holds the hero and the booker; the blocks follow in the 1240 px column. xd
  main.replaceChildren(
    el('div', { class: 'border-b border-line-soft bg-mint-bg' }, [
      el('div', { class: `${WRAP} flex flex-wrap items-start gap-x-14 gap-y-10 pt-16 pb-18` }, [hero(), booker(a)]),
    ]),
    el('div', { class: WRAP }, [steps(), specialties(a.onPick), visit(), faq(), help()]),
  );
}
