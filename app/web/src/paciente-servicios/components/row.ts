// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// One service of the list: name, hour, place, person, state, technician and its actions.
import { el } from '../../ui/dom.js';
import { lineWhen } from '../../paciente-comun/purchase.js';
import { SERVICE_TONE } from '../../paciente-comun/look-servicios.js';
import { LINK_ACTION } from '../../ui/look-form.js';
import { ROW_END, ROW_META, ROW_NAME, statusChip } from '../../ui/look-list.js';
import { STATE_TEXT, type ServiceRow } from '../state.js';

// The row keeps a 240 px name column (.rows > li); the chosen one takes a light mint fill, never a thick bar. xd
const ITEM = 'grid grid-cols-1 items-center gap-x-5 gap-y-1.5 border-b border-line-soft px-3 py-3.5 @min-[521px]:grid-cols-[minmax(240px,1fr)_auto]';
const ITEM_ON = `${ITEM} bg-mint-bg`;

export interface RowActions {
  onSelect: (key: string) => void;
  onResult: (key: string) => void;
}

export const technicianText = (r: ServiceRow, withLabel: boolean): string =>
  r.technician ?? (r.state === 'no_show' ? 'Sin técnico: no se registró la llegada' : `${withLabel ? 'Técnico: se' : 'Se'} asigna al registrar su llegada`);

export function row(r: ServiceRow, selected: boolean, a: RowActions): HTMLElement {
  const meta = (text: string): HTMLElement => el('span', { class: ROW_META, text });
  const see = el('button', { class: LINK_ACTION, attrs: { type: 'button', id: `see-${r.key}`, 'aria-pressed': String(selected) } }, ['Ver detalle', el('span', { class: 'sr-only', text: ` de ${r.service}` })]);
  see.addEventListener('click', () => a.onSelect(r.key));
  const acts: HTMLElement[] = [see];
  if (r.resultAvailable) {
    const res = el('button', { class: LINK_ACTION, attrs: { type: 'button' } }, ['Ver resultado', el('span', { class: 'sr-only', text: ` de ${r.service}` })]);
    res.addEventListener('click', () => a.onResult(r.key));
    acts.push(res);
  }
  return el('li', { class: selected ? ITEM_ON : ITEM }, [
    el('span', { class: 'min-w-0' }, [
      el('span', { class: ROW_NAME, text: r.service }),
      meta(r.startAt ? lineWhen(r.startAt) : 'Sin horario'), meta(r.laboratory),
      meta(`${r.person.name}${r.person.isOwn ? '' : ', menor a su cargo'}. Folio ${r.folio}`),
    ]),
    el('span', { class: `${ROW_END} @min-[521px]:max-w-80` }, [
      statusChip(STATE_TEXT[r.state], SERVICE_TONE[r.state]),
      el('span', { class: 'text-sm text-ink-soft @min-[521px]:text-right', text: technicianText(r, true) }),
      el('span', { class: 'flex flex-wrap gap-x-5 @min-[521px]:justify-end' }, acts),
    ]),
  ]);
}
