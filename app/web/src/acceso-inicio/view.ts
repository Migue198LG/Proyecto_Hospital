// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// Draws the public home from the state.
import { el } from '../ui/dom.js';
import { booker, type BookerActions } from './components/booker.js';
import { hero, specialties, steps, visit } from './components/blocks.js';
import { faq, help } from './components/faq.js';

export interface ViewActions extends BookerActions {
  onPick: (id: number) => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  main.replaceChildren(
    el('div', { class: 'grid items-start gap-8 pb-10 md:grid-cols-2' }, [hero(), booker(a)]),
    steps(),
    specialties(a.onPick),
    visit(),
    faq(),
    help(),
  );
}
