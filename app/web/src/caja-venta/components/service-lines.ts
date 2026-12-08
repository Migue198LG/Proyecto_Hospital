// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// The buyer's services waiting to be collected; collecting one books it and sends the person to reception for check-in.
import { checkbox, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { state } from '../state.js';

export function serviceSection(onChange: () => void): HTMLElement | undefined {
  if (state.mode !== 'registered' || !state.buyer) return undefined;
  let body: HTMLElement;
  if (state.serviceStatus === 'loading') body = message('loading', 'Cargando servicios por cobrar…');
  else if (state.serviceStatus === 'failed') body = message('error', `No se pudieron cargar los servicios por cobrar. ${state.serviceError}`);
  else if (!state.services.length) body = message('empty', 'Esta persona no tiene servicios por cobrar.');
  else {
    body = el('fieldset', { class: 'flex flex-col' }, [
      el('legend', { class: 'mb-1 font-medium', text: 'Servicios por cobrar' }),
      ...state.services.map((l) => checkbox({
        id: `svc-${l.requestId}`, label: `${l.service}, ${formatMoney(l.price)}`, checked: state.chosen.has(l.requestId), disabled: l.mandatory,
        hint: `${l.folio}, ${l.laboratory}${l.startAt ? `; ${formatDate(l.startAt)}, ${formatTime(l.startAt)}` : ''}; ${l.stateLabel}${l.mandatory ? '; se cobra en esta venta' : ''}`,
        onChange: (on) => { if (on) state.chosen.add(l.requestId); else state.chosen.delete(l.requestId); onChange(); },
      })),
    ]);
  }
  return el('section', { class: 'flex max-w-xl flex-col gap-3' }, [el('h2', { class: 'text-xl font-semibold', text: '2. Servicios' }), body]);
}
