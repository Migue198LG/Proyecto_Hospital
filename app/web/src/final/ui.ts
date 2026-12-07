// Small DOM helpers shared by the final front's pages.

export function $<T extends HTMLElement = HTMLElement>(sel: string, root: ParentNode = document): T {
  const el = root.querySelector<T>(sel);
  if (!el) throw new Error(`Falta el elemento ${sel}`);
  return el;
}

export function show(el: HTMLElement, on = true): void {
  el.hidden = !on;
}

/** Marks a field as wrong (red border, aria-invalid) and writes its message, or clears it. */
export function fieldError(fld: HTMLElement, message: string): void {
  fld.classList.toggle('bad', !!message);
  fld.querySelectorAll('input, select').forEach((i) => i.setAttribute('aria-invalid', message ? 'true' : 'false'));
  const err = fld.querySelector<HTMLElement>('.msg.err');
  if (err) err.textContent = message;
}

/** Shows or hides one or more password inputs with an eye button. */
export function bindEye(button: HTMLButtonElement, inputs: HTMLInputElement[]): void {
  button.addEventListener('click', () => {
    const showing = button.getAttribute('aria-pressed') === 'true';
    button.setAttribute('aria-pressed', String(!showing));
    inputs.forEach((i) => (i.type = showing ? 'password' : 'text'));
    button.querySelector('.eye-open')?.toggleAttribute('hidden', !showing);
    button.querySelector('.eye-shut')?.toggleAttribute('hidden', showing);
  });
}

/** Warns when Caps Lock is on while typing a password. */
export function bindCaps(input: HTMLInputElement, warning: HTMLElement): void {
  const check = (e: KeyboardEvent) => show(warning, e.getModifierState?.('CapsLock') ?? false);
  input.addEventListener('keydown', check);
  input.addEventListener('keyup', check);
  input.addEventListener('blur', () => show(warning, false));
}

/** Disables a submit button while a request is pending, with a visible "working" label. */
export async function busy<T>(button: HTMLButtonElement, label: string, work: () => Promise<T>): Promise<T> {
  const old = button.textContent;
  button.setAttribute('aria-disabled', 'true');
  button.disabled = true;
  button.textContent = label;
  try {
    return await work();
  } finally {
    button.removeAttribute('aria-disabled');
    button.disabled = false;
    button.textContent = old;
  }
}

export const mxn = (n: number): string => '$' + n.toFixed(2).replace(/\B(?=(\d{3})+(?!\d))/g, ',') + ' MXN';
