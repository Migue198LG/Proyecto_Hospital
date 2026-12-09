// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Notices of the Clínica blanca look: info (blue note), warn (amber box, owner exception 2026-12-09) and error (red alert), each with its canvas icon. xd
import { el } from './dom.js';
import { icon, type IconName } from './icon.js';

export type NoticeKind = 'info' | 'warn' | 'error';

const BOX = 'rounded-lg border px-4.5 py-4 text-md';
const LINKS = '[&_a]:font-medium [&_a]:text-current [&_a]:underline [&_a]:underline-offset-3 [&_strong]:font-semibold';

/** The box of each kind; an error box can take the focus, so its ring is drawn in ink. xd */
export const NOTICE: Record<NoticeKind, string> = {
  info: `${BOX} border-info-line bg-info-bg text-info ${LINKS}`,
  warn: `${BOX} border-warn-rule bg-warn-bg text-amber ${LINKS}`,
  error: `${BOX} border-error-line bg-error-bg text-error focus:outline-3 focus:outline-offset-2 focus:outline-ink ${LINKS}`,
};

/** The first line of a notice. xd */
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

const ICON: Record<NoticeKind, IconName> = { info: 'info', warn: 'warning', error: 'alert' };
/** The canvas grid of a notice: a 22 px icon column, then the text. xd */
const WITH_ICON = 'grid grid-cols-[22px_minmax(0,1fr)] gap-x-3';

/** The 22 px icon of a notice kind, in the box's text color. xd */
export function noticeIcon(kind: NoticeKind): SVGSVGElement {
  return icon(ICON[kind], { size: 22, class: 'mt-0.5' });
}

/** A notice box: its icon, an optional bold first line, then the body (text and inline elements). xd */
export function notice(kind: NoticeKind, body: (Node | string)[], o: NoticeOptions = {}): HTMLElement {
  const parts: Node[] = [];
  if (o.title !== undefined) parts.push(el('p', { class: NOTICE_TITLE[kind], text: o.title }));
  if (body.length > 0) parts.push(el('p', {}, body));
  const box = `${NOTICE[kind]} ${WITH_ICON}`;
  return el('div', { class: o.class ? `${o.class} ${box}` : box, attrs: o.attrs ?? {} }, [
    noticeIcon(kind),
    el('div', { class: 'flex min-w-0 flex-col gap-1' }, parts),
  ]);
}
