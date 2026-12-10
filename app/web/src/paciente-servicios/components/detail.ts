// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// Detail of the chosen service, with its simulated result when it was asked for (RN-14; D-48).
import { el } from '../../ui/dom.js';
import { addHours } from '../../ui/days.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { ACTION_QUIET, FIELD_ERROR } from '../../ui/look-form.js';
import { docAside } from '../../paciente-comun/doc.js';
import { RESULT_BLOCK } from '../../paciente-comun/look-servicios.js';
import { lineWhen } from '../../paciente-comun/purchase.js';
import { firstName } from '../../paciente-comun/records.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { state, STATE_TEXT, type ServiceRow } from '../state.js';
import { technicianText } from './row.js';

function arrival(r: ServiceRow): string {
  if (!r.startAt) return 'Sin horario';
  const win = `${formatTime(addHours(r.startAt, -0.25))} y ${formatTime(addHours(r.startAt, 0.25))}`;
  if (r.state === 'no_show') return `No se registró entre ${win}`;
  if (r.state === 'arrival_registered' || r.state === 'performed') return 'Registrada';
  return `Entre ${win}, ${r.person.isOwn ? 'con una identificación oficial' : `con la identificación oficial de quien acompaña a ${firstName(r.person)}`}`;
}

function note(r: ServiceRow): string {
  if (r.state === 'performed') return r.resultAvailable ? 'Su resultado está listo para ver e imprimir.' : 'El servicio se realizó.';
  if (r.state === 'no_show') return 'El servicio no se realizó y el pago no se devuelve.';
  if (r.state === 'arrival_registered') return 'Su técnico ya fue asignado. Al terminar la hora del servicio queda «Realizado» y aquí verá su resultado.';
  return `Si ${r.person.isOwn ? 'no registra su llegada' : 'nadie registra la llegada'} a tiempo, queda «No acudió» y no se devuelve el pago.`;
}

function result(r: ServiceRow): HTMLElement | undefined {
  if (state.showing !== r.key) return undefined;
  const res = state.results[r.key];
  const body: Node[] = [el('h3', { class: 'text-lg font-semibold', text: 'Resultado', attrs: { id: 'result-title', tabindex: '-1' } })];
  if (res === undefined) body.push(el('p', { class: 'text-ink-soft', text: 'Cargando el resultado…' }));
  else if (res === null) body.push(el('p', { class: FIELD_ERROR, text: 'No se pudo cargar el resultado. Intente de nuevo.', attrs: { role: 'alert' } }));
  else body.push(el('p', { text: res.summary ?? 'Resultado disponible.' }), el('p', { class: 'text-sm text-ink-soft', text: `Realizado por ${res.technician ?? 'el laboratorio'}. Folio ${r.folio}.` }));
  return el('section', { class: RESULT_BLOCK, attrs: { 'aria-labelledby': 'result-title' } }, body);
}

export function detail(r: ServiceRow): HTMLElement {
  const paid = r.paidAt ? `${formatMoney(r.price)} ${r.paymentChannel === 'cashier' ? 'en caja' : 'en línea'}, el ${lowerFirst(formatDate(r.paidAt))}` : formatMoney(r.price);
  const rows: [string, string][] = [
    ['Persona', r.person.isOwn ? r.person.name : `${r.person.name}, menor a su cargo`], ['Fecha y horario', r.startAt ? lineWhen(r.startAt) : 'Sin horario'], ['Lugar', r.laboratory],
    ['Técnico', technicianText(r, false)], ['Realización', STATE_TEXT[r.state]], ['Llegada', arrival(r)], ['Pago', paid],
    ['Resultado', r.resultAvailable ? 'Listo para ver e imprimir' : r.state === 'no_show' ? 'No hay: el servicio no se realizó' : 'Se genera al realizarse el servicio'],
  ];
  const extra: Node[] = [el('p', { class: 'mt-2.5 text-sm leading-snug text-ink-soft', text: note(r) })];
  const res = result(r);
  if (res) extra.push(res);
  extra.push(el('a', { class: `${ACTION_QUIET} mt-1.5`, text: 'Ver comprobante de compra', attrs: { href: `/final/paciente/servicios-comprobante.html?folio=${encodeURIComponent(r.folio)}` } }));
  return docAside({ label: r.service, title: r.service, titleId: 'detail-title', folio: `Folio ${r.folio}`, rows }, extra);
}
