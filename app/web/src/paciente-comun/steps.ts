// Owner: team front-paciente (UI-P03; UI-P10). Other teams change this file only through a reviewed PR.
// The steps of a flow, with the current one marked and the earlier ones as links back.
import { el } from '../ui/dom.js';

// One equal column per step, each over a 4 px line: mint for the current step, darker for the steps already done. xd
const COLUMNS: Record<number, string> = { 2: 'grid-cols-2', 3: 'grid-cols-3', 4: 'grid-cols-4' };
const STEP = 'flex min-w-0 flex-col justify-end gap-0.5 border-b-4 pb-2.5 text-base';

export function flowSteps(label: string, steps: { name: string; href?: string }[], current: number): HTMLElement {
  const cols = COLUMNS[steps.length] ?? 'grid-cols-1';
  return el('nav', { attrs: { 'aria-label': label } }, [el('ol', { class: `grid gap-2 ${cols}` }, steps.map((s, i) => {
    const text = `${i + 1}. ${s.name}`;
    if (i === current) return el('li', { class: `${STEP} border-mint font-semibold text-ink`, text, attrs: { 'aria-current': 'step' } });
    if (s.href && i < current) {
      return el('li', { class: `${STEP} border-line` }, [el('a', { class: 'flex min-h-12 flex-col justify-end text-mint underline underline-offset-3 hover:text-mint-deep', text, attrs: { href: s.href } })]);
    }
    return el('li', { class: `${STEP} ${i < current ? 'border-line text-ink' : 'border-line-soft text-ink-soft'}`, text });
  }))]);
}
