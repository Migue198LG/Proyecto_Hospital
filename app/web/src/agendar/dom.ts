// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
type Child = Node | string;

interface ElOptions {
  class?: string;
  text?: string;
  attrs?: Record<string, string>;
}

export function el<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  options: ElOptions = {},
  children: Child[] = [],
): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  if (options.class) node.className = options.class;
  if (options.text !== undefined) node.textContent = options.text;
  for (const [name, value] of Object.entries(options.attrs ?? {})) node.setAttribute(name, value);
  node.append(...children);
  return node;
}

export function button(text: string, onClick: () => void, className = ''): HTMLButtonElement {
  const node = el('button', {
    class: `rounded-md border border-line px-4 py-3 text-sm font-medium text-ink focus-visible:outline-3 focus-visible:outline-mint ${className}`,
    text,
    attrs: { type: 'button' },
  });
  node.addEventListener('click', onClick);
  return node;
}
