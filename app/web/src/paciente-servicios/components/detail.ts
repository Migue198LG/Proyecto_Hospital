// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// Detail of the chosen service, with its simulated result when it was asked for (RN-14; D-48).
import { el } from '../../ui/dom.js';
import { addHours } from '../../ui/days.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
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
  const body: Node[] = [el('h3', { class: 'font-semibold', text: 'Resultado', attrs: { id: 'result-title', tabindex: '-1' } })];
  if (res === undefined) body.push(el('p', { class: 'text-ink-soft', text: 'Cargando el resultado…' }));
  else if (res === null) body.push(el('p', { class: 'text-error', text: 'No se pudo cargar el resultado. Intente de nuevo.', attrs: { role: 'alert' } }));
  else body.push(el('p', { text: res.summary ?? 'Resultado disponible.' }), el('p', { class: 'text-sm text-ink-soft', text: `Realizado por ${res.technician ?? 'el laboratorio'}. Folio ${r.folio}.` }));
  return el('section', { class: 'flex flex-col gap-1 rounded-md bg-mint-bg p-3', attrs: { 'aria-labelledby': 'result-title' } }, body);
}

export function detail(r: ServiceRow): HTMLElement {
  const paid = r.paidAt ? `${formatMoney(r.price)} ${r.paymentChannel === 'cashier' ? 'en caja' : 'en línea'}, el ${lowerFirst(formatDate(r.paidAt))}` : formatMoney(r.price);
  const rows: [string, string][] = [
    ['Persona', r.person.isOwn ? r.person.name : `${r.person.name}, menor a su cargo`], ['Fecha y horario', r.startAt ? lineWhen(r.startAt) : 'Sin horario'], ['Lugar', r.laboratory],
    ['Técnico', technicianText(r, false)], ['Realización', STATE_TEXT[r.state]], ['Llegada', arrival(r)], ['Pago', paid],
    ['Resultado', r.resultAvailable ? 'Listo para ver e imprimir' : r.state === 'no_show' ? 'No hay: el servicio no se realizó' : 'Se genera al realizarse el servicio'],
  ];
  const parts: Node[] = [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-2' }, [el('h2', { class: 'text-xl font-semibold', text: r.service, attrs: { id: 'detail-title', tabindex: '-1' } }), el('span', { class: 'text-sm text-ink-soft', text: `Folio ${r.folio}` })]),
    el('dl', {}, rows.map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })]))),
    el('p', { class: 'text-sm', text: note(r) }),
  ];
  const res = result(r);
  if (res) parts.push(res);
  parts.push(el('a', { class: 'inline-flex min-h-11 items-center self-start rounded-md border border-line px-4 py-2 font-medium', text: 'Ver comprobante de compra', attrs: { href: `/final/paciente/servicios-comprobante.html?folio=${encodeURIComponent(r.folio)}` } }));
  return el('aside', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-5', attrs: { 'aria-labelledby': 'detail-title' } }, parts);
}
