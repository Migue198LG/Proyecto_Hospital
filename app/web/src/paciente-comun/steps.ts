// Owner: team front-paciente (UI-P03; UI-P10). Other teams change this file only through a reviewed PR.
// The steps of a flow, with the current one marked and the earlier ones as links back.
import { el } from '../ui/dom.js';

// One equal column per step, each over a 4 px line: mint for the current step, darker for the steps already done. xd
const COLUMNS: Record<number, string> = { 2: 'grid-cols-2', 3: 'grid-cols-3', 4: 'grid-cols-4' };
const STEP = 'flex min-w-0 flex-col justify-end gap-0.5 border-b-4 pb-2.5 text-base';

const LINK = 'flex min-h-12 flex-col justify-end text-mint underline underline-offset-3 hover:text-mint-deep';

// On a phone only the current step shows its name; the others keep it for screen readers. xd
const stepText = (text: string, visible: boolean): HTMLElement => el('span', { class: visible ? '' : 'max-[700px]:sr-only', text });

export function flowSteps(label: string, steps: { name: string; href?: string }[], current: number): HTMLElement {
  const cols = COLUMNS[steps.length] ?? 'grid-cols-1';
  // With no current step (current past the last) every name stays visible. xd
  const hide = current < steps.length;
  return el('nav', { attrs: { 'aria-label': label } }, [el('ol', { class: `grid gap-2 ${cols}` }, steps.map((s, i) => {
    const text = `${i + 1}. ${s.name}`;
    if (i === current) return el('li', { class: `${STEP} border-mint font-semibold text-ink`, attrs: { 'aria-current': 'step' } }, [stepText(text, true)]);
    if (s.href && i < current) {
      return el('li', { class: `${STEP} border-line` }, [el('a', { class: LINK, attrs: { href: s.href } }, [stepText(text, !hide)])]);
    }
    return el('li', { class: `${STEP} ${i < current ? 'border-line text-ink' : 'border-line-soft text-ink-soft'}` }, [stepText(text, !hide)]);
  }))]);
}
