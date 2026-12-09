// Owner: front teams (reception, cashier and administration). Changes through a reviewed PR.
// Small form and message pieces shared by the staff pages: buttons, labeled fields, radio groups and state messages.
import { ApiClientError } from '../api.js';
import { el } from './dom.js';
import {
  ACTION_PRIMARY, ACTION_QUIET, FIELD_ERROR, FIELD_WRAP, HINT, INPUT, INPUT_ICON, INPUT_ICON_PAD, INPUT_LG, LABEL, OPTIONAL_TAG, SEARCH, SEARCH_BTN,
} from './look-form.js';
import { INTRO_PORTAL, INTRO_STAFF, TITLE_PORTAL, TITLE_STAFF } from './look-frame.js';
import { LOADING } from './look-list.js';
import { icon, type IconName } from './icon.js';
import { NOTICE, noticeIcon } from './notice.js';

export { checkbox, radios, type CheckProps, type RadioProps } from './choices.js';
export { focusFirstError, keepFocus } from './focus.js';

export function button(text: string, onClick: () => void, primary = true): HTMLButtonElement {
  const node = el('button', { class: primary ? ACTION_PRIMARY : ACTION_QUIET, text, attrs: { type: 'button' } });
  node.addEventListener('click', onClick);
  return node;
}

/** Page title and introduction; `look` is the portal's (patient) or the doctor's and staff pages'. Spacing comes from <main>. xd */
export function heading(title: string, intro: string, look: 'staff' | 'portal'): HTMLElement {
  const portal = look === 'portal';
  return el('div', {}, [
    el('h1', { class: portal ? TITLE_PORTAL : TITLE_STAFF, text: title }),
    el('p', { class: portal ? INTRO_PORTAL : INTRO_STAFF, text: intro }),
  ]);
}

// Loading and empty are quiet lines; an error is the red alert; a done message stays ink (mint is only for actions). xd
const MESSAGE: Record<'loading' | 'empty' | 'error' | 'ok', string> = {
  loading: LOADING,
  empty: LOADING,
  error: NOTICE.error,
  ok: 'text-base font-medium text-ink',
};

export function message(kind: 'loading' | 'empty' | 'error' | 'ok', text: string): HTMLElement {
  if (kind === 'error') {
    return el('div', { class: `${MESSAGE.error} grid grid-cols-[22px_minmax(0,1fr)] gap-x-3`, attrs: { role: 'alert', tabindex: '-1' } }, [
      noticeIcon('error'),
      el('p', { text }),
    ]);
  }
  if (kind === 'ok') {
    return el('p', { class: `${MESSAGE.ok} flex items-start gap-2` }, [icon('check-circle', { size: 22, class: 'mt-0.5 text-ok-ink' }), el('span', { text })]);
  }
  return el('p', { class: MESSAGE[kind], text });
}

// The Spanish message the API sent; network failures already come as INTERNAL_ERROR with their own message.
export function errorText(error: unknown): string {
  return error instanceof ApiClientError ? error.message : 'Ocurrió un error inesperado.';
}

export interface FieldProps {
  id: string;
  label: string;
  value: string;
  error?: string;
  type?: string;
  hint?: string;
  autocomplete?: string;
  inputmode?: string;
  placeholder?: string;
  attrs?: Record<string, string>;
  /** The 56 px control of the access pages. xd */
  large?: boolean;
  /** Extra classes for the <input> only (for example uppercase with tracking); the control's own class stays. xd */
  inputClass?: string;
  /** Draws «(opcional)» after the label, grey and weight 400; the label text must not carry it. xd */
  optional?: boolean;
  /** A 20 px icon inside the control, at its left. xd */
  icon?: IconName;
  /** A button inside the field at the right of the input («Buscar»); submit when it sends its form. xd */
  action?: { text: string; type?: 'button' | 'submit'; onClick?: () => void };
  onInput: (value: string) => void;
}

/** A field label; with «optional», «(opcional)» follows in grey inside the same label. xd */
export function labelOf(id: string, text: string, optional = false): HTMLLabelElement {
  return el('label', { class: LABEL, attrs: { for: id } }, optional ? [text, ' ', el('span', { class: OPTIONAL_TAG, text: '(opcional)' })] : [text]);
}

/** The control (the input, or the input with its icon) and the button beside it; the control grows, the button keeps its width. xd */
function withAction(control: HTMLElement, a: NonNullable<FieldProps['action']>): HTMLElement {
  control.classList.add('min-w-0', 'flex-auto');
  const b = el('button', { class: SEARCH_BTN, text: a.text, attrs: { type: a.type ?? 'button' } });
  if (a.onClick) b.addEventListener('click', a.onClick);
  return el('div', { class: SEARCH }, [control, b]);
}

export function field(p: FieldProps): HTMLElement {
  const attrs: Record<string, string> = { id: p.id, type: p.type ?? 'text', autocomplete: p.autocomplete ?? 'off' };
  if (p.inputmode) attrs.inputmode = p.inputmode;
  if (p.placeholder) attrs.placeholder = p.placeholder;
  Object.assign(attrs, p.attrs);
  const look = [p.large ? INPUT_LG : INPUT, p.icon ? INPUT_ICON_PAD : '', p.inputClass ?? ''].filter(Boolean).join(' ');
  const input = el('input', { class: look, attrs });
  input.value = p.value;
  input.addEventListener('input', () => p.onInput(input.value));
  const parts: Node[] = [labelOf(p.id, p.label, p.optional)];
  if (p.hint) parts.push(el('p', { class: HINT, text: p.hint, attrs: { id: `${p.id}-hint` } }));
  const control = p.icon ? el('div', { class: 'relative flex' }, [icon(p.icon, { size: 20, class: INPUT_ICON }), input]) : input;
  parts.push(p.action ? withAction(control, p.action) : control);
  const described = [p.hint ? `${p.id}-hint` : '', p.error ? `${p.id}-error` : ''].filter(Boolean).join(' ');
  if (described) input.setAttribute('aria-describedby', described);
  if (p.error) {
    input.setAttribute('aria-invalid', 'true');
    parts.push(el('p', { class: FIELD_ERROR, text: p.error, attrs: { id: `${p.id}-error` } }));
  }
  return el('div', { class: FIELD_WRAP }, parts);
}
