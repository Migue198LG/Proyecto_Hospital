// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The message above the page: an error to read (focusable) or a note. xd
import { alertBox, note } from '../../comun/piezas.js';
import type { Notice } from '../state.js';

export const noticeView = (n: Notice): HTMLElement => (n.kind === 'alert' ? alertBox(n.text) : note([n.text], 'warn'));
