// Owner: front teams (reception, cashier and administration). Changes through a reviewed PR.
// Focus helpers after a redraw: the first error, or the control that had the focus (split out of controls.ts). xd

// Focus the first input that carries an error, after a render.
export function focusFirstError(root: HTMLElement): void {
  // A field with an error first; otherwise the alert that explains what failed xd
  (root.querySelector<HTMLElement>('[aria-invalid="true"]:not(:disabled)') ?? root.querySelector<HTMLElement>('[role="alert"]'))?.focus();
}

// Input types that support a selection range (e-mail and number do not).
const TYPED = new Set(['text', 'password', 'search', 'tel', 'url']);

// Redraws and puts the focus back on the same control (by id, or by radio name and value), so arrow keys keep working.
export function keepFocus(root: HTMLElement, draw: () => void): void {
  const active = document.activeElement;
  const input = active instanceof HTMLInputElement ? active : undefined;
  const id = active instanceof HTMLElement && root.contains(active) ? active.id : '';
  const caret = input && TYPED.has(input.type) ? [input.selectionStart, input.selectionEnd] : undefined;
  draw();
  if (input?.type === 'radio' && input.name) {
    root.querySelector<HTMLElement>(`input[name="${CSS.escape(input.name)}"][value="${CSS.escape(input.value)}"]`)?.focus();
  } else if (id) {
    const next = document.getElementById(id);
    next?.focus();
    // A redraw while typing keeps the caret where it was.
    if (caret && next instanceof HTMLInputElement && TYPED.has(next.type)) next.setSelectionRange(caret[0], caret[1]);
  }
}
