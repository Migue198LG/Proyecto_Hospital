// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// A row of tabs (WAI-ARIA tabs pattern): selected tab in mint, arrow keys, Home and End move between tabs. xd
import { el } from '../../../ui/dom.js';

export interface TabsProps<T extends string> {
  label: string;
  tabs: [T, string][];
  current: T;
  /** The id of the element that holds the content of the selected tab. xd */
  panelId: string;
  onSelect: (value: T) => void;
}

const TAB = 'min-h-11 border-b-2 px-4 py-2 font-medium';
const tabId = (value: string): string => `tab-${value}`;

// Which tab a key moves to; undefined for any other key. xd
function target(key: string, index: number, count: number): number | undefined {
  if (key === 'ArrowRight') return (index + 1) % count;
  if (key === 'ArrowLeft') return (index + count - 1) % count;
  if (key === 'Home') return 0;
  if (key === 'End') return count - 1;
  return undefined;
}

/** The tab list; selecting a tab (click or key) calls onSelect and keeps the focus on the selected tab. xd */
export function tabs<T extends string>(p: TabsProps<T>): HTMLElement {
  const select = (value: T): void => {
    p.onSelect(value);
    document.getElementById(tabId(value))?.focus();
  };
  const buttons = p.tabs.map(([value, text], index) => {
    const selected = value === p.current;
    const cls = selected ? `${TAB} border-mint text-ink` : `${TAB} border-transparent text-ink-soft`;
    const button = el('button', {
      class: cls,
      text,
      attrs: {
        type: 'button', role: 'tab', id: tabId(value), 'aria-selected': String(selected),
        'aria-controls': p.panelId, tabindex: selected ? '0' : '-1',
      },
    });
    button.addEventListener('click', () => select(value));
    button.addEventListener('keydown', (event) => {
      const next = target(event.key, index, p.tabs.length);
      if (next === undefined) return;
      event.preventDefault();
      select(p.tabs[next][0]);
    });
    return button;
  });
  return el('div', { class: 'mb-4 flex flex-wrap border-b border-line-soft', attrs: { role: 'tablist', 'aria-label': p.label } }, buttons);
}

/** The panel of the selected tab: same id as TabsProps.panelId, labelled by the selected tab. xd */
export const tabPanel = (panelId: string, current: string, children: Node[]): HTMLElement =>
  el('div', { attrs: { role: 'tabpanel', id: panelId, 'aria-labelledby': tabId(current) } }, children);
