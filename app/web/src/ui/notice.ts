// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Notices of the Clínica blanca look: info (blue note), warn (amber only as text, on paper) and error (red alert). xd
import { el } from './dom.js';

export type NoticeKind = 'info' | 'warn' | 'error';

const BOX = 'rounded-lg border px-4.5 py-4 text-md';
const LINKS = '[&_a]:font-medium [&_a]:text-current [&_a]:underline [&_a]:underline-offset-3 [&_strong]:font-semibold';

/** The box of each kind; an error box can take the focus, so its ring is drawn in ink. xd */
export const NOTICE: Record<NoticeKind, string> = {
  info: `${BOX} border-info-line bg-info-bg text-info ${LINKS}`,
  warn: `${BOX} border-line bg-paper text-ink ${LINKS} [&_strong]:text-amber`,
  error: `${BOX} border-error-line bg-error-bg text-error focus:outline-3 focus:outline-offset-2 focus:outline-ink ${LINKS}`,
};

/** The first line of a notice; in a warning it carries the amber, as a bold part of its body does. xd */
export const NOTICE_TITLE: Record<NoticeKind, string> = {
  info: 'font-semibold',
  warn: 'font-semibold text-amber',
  error: 'font-semibold',
};

export interface NoticeOptions {
  title?: string;
  attrs?: Record<string, string>;
  /** Extra layout classes (a margin), never colors. xd */
  class?: string;
}

/** A notice box: an optional bold first line, then the body (text and inline elements). xd */
export function notice(kind: NoticeKind, body: (Node | string)[], o: NoticeOptions = {}): HTMLElement {
  const parts: Node[] = [];
  if (o.title !== undefined) parts.push(el('p', { class: NOTICE_TITLE[kind], text: o.title }));
  if (body.length > 0) parts.push(el('p', {}, body));
  return el('div', { class: o.class ? `${o.class} ${NOTICE[kind]}` : NOTICE[kind], attrs: o.attrs ?? {} }, parts);
}
