// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// Draws one cancellation request page: the sent request, the form while it can still be sent, or why it cannot (D-122). xd
import { message } from '../../../ui/controls.js';
import { el } from '../../../ui/dom.js';
import { icon } from '../../../ui/icon.js';
import { CRUMB_LINK, EMPTY, EMPTY_TITLE } from '../../../ui/look-list.js';
import { requestOf } from '../comun/solicitudes.js';
import { cancellable, doctorPage } from '../comun/reglas.js';
import { dateInSentence, dateTimeInSentence, timeRange } from '../comun/fechas.js';
import { link, note, pageTitle } from '../comun/piezas.js';
import { renderDetail } from './components/detail.js';
import { renderForm, type FormProps } from './components/form.js';
import { state } from './state.js';

const crumb = (folio: string): HTMLElement =>
  el('p', { class: 'text-sm text-ink-soft' }, [link('Solicitudes de cancelación', doctorPage('solicitudes'), CRUMB_LINK), ` / ${folio}`]);

function outcome(): HTMLElement[] {
  const o = state.outcome;
  if (!o) return [];
  const box = o.kind === 'ok' ? note([o.text]) : message('error', o.text);
  box.setAttribute('tabindex', '-1');
  return [box];
}

export function render(main: HTMLElement, folio: string, actions: FormProps): void {
  const r = requestOf(folio);
  const a = state.appt;
  if (!a && !r) {
    main.replaceChildren(
      crumb(folio),
      ...outcome(),
      el('div', { class: EMPTY }, [icon('file-text', { size: 28, class: 'text-ink-soft' }), el('h1', { class: EMPTY_TITLE, text: 'No se encontró la cita', attrs: { tabindex: '-1' } })]),
    );
    return;
  }
  const patient = a?.patient ?? r?.patient ?? '';
  const start = a?.start ?? r?.startAt ?? '';
  const when = a ? `${dateInSentence(start)}, ${timeRange(a.start, a.end)}` : dateTimeInSentence(start);
  const head = [crumb(folio), pageTitle(`Cancelación de la cita ${folio}`, `${patient}, ${when}`), ...outcome()];
  if (r) main.replaceChildren(...head, renderDetail(r));
  else if (a && cancellable(a)) main.replaceChildren(...head, renderForm(actions));
  else main.replaceChildren(...head, note(['Ya no se puede pedir la cancelación: la cita empezó o ya no está pagada pendiente por atender.'], 'warn'));
}
