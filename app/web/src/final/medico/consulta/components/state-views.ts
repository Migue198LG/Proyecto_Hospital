// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// What the page shows when there is no form: not found, not started, closed with its prescription, or incomplete (D-57; D-79; D-81). xd
import type { ConsultationDetail } from '../../../../../../shared/contract.js';
import { button } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import { formatTime } from '../../../../ui/format.js';
import type { Appt } from '../../comun/citas.js';
import { dateInSentence } from '../../comun/fechas.js';
import { note, link, readMore } from '../../comun/piezas.js';
import { doctorPage, prescriptionHref, STATUS_PAID } from '../../comun/reglas.js';

const ACTION = 'inline-flex min-h-11 items-center rounded-md px-4 py-2 font-medium';
const STATUS_INCOMPLETE = 8;

export function notFoundView(): HTMLElement {
  return el('div', { class: 'py-6' }, [
    el('h2', { class: 'text-lg font-semibold', text: 'No se encontró la cita' }),
    el('p', { class: 'text-ink-soft' }, ['Revise el folio o vuelva a ', link('Consultas', doctorPage('consultas')), '.']),
  ]);
}

/** The case of an incomplete consultation, as the doctor reads it. xd */
export function incompleteView(): HTMLElement[] {
  return [
    note([el('strong', { text: 'Consulta incompleta.' }), ' La cita quedó en «Atención incompleta» y no se emitió receta.'], 'warn'),
    readMore(
      'El paciente elige una consulta de seguimiento sin costo o el reembolso.',
      'La consulta de seguimiento se agenda dentro de 48 horas. El reembolso es del 100% y no lo revisa el administrador.',
      'incomplete-more',
    ),
  ];
}

/** The appointment has no consultation: ready to start once reception registered the arrival, or the reason it is not. xd */
export function notStartedView(a: Appt, start: (button: HTMLButtonElement) => void): HTMLElement[] {
  if (a.status === STATUS_INCOMPLETE) return incompleteView();
  if (a.status === STATUS_PAID && a.arrivedAt) {
    const begin = button('Iniciar consulta', () => start(begin));
    return [note(['Recepción registró la llegada del paciente. Al iniciar, la consulta se guarda sola mientras escribe.']), el('div', {}, [begin])];
  }
  const reason = a.status === STATUS_PAID
    ? 'La consulta se inicia cuando recepción registre la llegada del paciente con una identificación oficial.'
    : 'Esta cita no tiene consulta.';
  return [note([reason])];
}

/** A closed consultation: the final prescription exists and nothing reopens it (D-120). xd */
export function issuedView(folio: string, c: ConsultationDetail): HTMLElement[] {
  const rx = c.prescriptionFolio ?? folio;
  const at = c.issuedAt ?? c.lastSavedAt;
  const href = prescriptionHref(rx);
  return [
    note([
      // formatTime ends with «m.», which also ends the sentence. xd
      el('strong', { text: `Consulta cerrada el ${dateInSentence(at)} a las ${formatTime(at)}` }),
      ` Se emitió la receta ${rx}; ya no se puede modificar.`,
    ]),
    readMore('Imprima la receta y entréguesela al paciente: no la ve en su portal.', '«Imprimir receta» descarga el PDF.', 'issued-more'),
    el('div', { class: 'mt-4 flex flex-wrap gap-3' }, [
      el('a', { class: `${ACTION} bg-mint text-white`, text: 'Imprimir receta', attrs: { href: `${href}&imprimir=1` } }),
      el('a', { class: `${ACTION} border border-line text-ink`, text: 'Ver receta', attrs: { href } }),
    ]),
  ];
}
