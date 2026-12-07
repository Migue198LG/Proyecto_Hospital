// Owner: team front-paciente (UI-P03; UI-P10). Other teams change this file only through a reviewed PR.
// The steps of a flow, with the current one marked and the earlier ones as links back.
import { el } from '../ui/dom.js';

export function flowSteps(label: string, steps: { name: string; href?: string }[], current: number): HTMLElement {
  return el('nav', { attrs: { 'aria-label': label } }, [el('ol', { class: 'flex flex-wrap gap-x-6 gap-y-1 text-sm' }, steps.map((s, i) => {
    const text = `${i + 1}. ${s.name}`;
    if (i === current) return el('li', { class: 'font-semibold text-mint', text, attrs: { 'aria-current': 'step' } });
    if (s.href && i < current) return el('li', {}, [el('a', { class: 'text-mint underline underline-offset-4', text, attrs: { href: s.href } })]);
    return el('li', { class: 'text-ink-soft', text });
  }))]);
}
