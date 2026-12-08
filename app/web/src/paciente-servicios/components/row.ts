// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// One service of the list: name, hour, place, person, state, technician and its actions.
import { el } from '../../ui/dom.js';
import { lineWhen } from '../../paciente-comun/purchase.js';
import { STATE_CLASS, STATE_TEXT, type ServiceRow } from '../state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export interface RowActions {
  onSelect: (key: string) => void;
  onResult: (key: string) => void;
}

export const technicianText = (r: ServiceRow, withLabel: boolean): string =>
  r.technician ?? (r.state === 'no_show' ? 'Sin técnico: no se registró la llegada' : `${withLabel ? 'Técnico: se' : 'Se'} asigna al registrar su llegada`);

export function row(r: ServiceRow, selected: boolean, a: RowActions): HTMLElement {
  const meta = (text: string): HTMLElement => el('p', { class: 'text-sm text-ink-soft', text });
  const see = el('button', { class: LINK, attrs: { type: 'button', id: `see-${r.key}`, 'aria-pressed': String(selected) } }, ['Ver detalle', el('span', { class: 'sr-only', text: ` de ${r.service}` })]);
  see.addEventListener('click', () => a.onSelect(r.key));
  const acts: HTMLElement[] = [see];
  if (r.resultAvailable) {
    const res = el('button', { class: LINK, attrs: { type: 'button' } }, ['Ver resultado', el('span', { class: 'sr-only', text: ` de ${r.service}` })]);
    res.addEventListener('click', () => a.onResult(r.key));
    acts.push(res);
  }
  return el('li', { class: `flex flex-col gap-1 border-l-4 py-3 pl-3 ${selected ? 'border-mint bg-mint-bg' : 'border-transparent'}` }, [
    el('p', { class: 'font-semibold', text: r.service }),
    meta(r.startAt ? lineWhen(r.startAt) : 'Sin horario'), meta(r.laboratory),
    meta(`${r.person.name}${r.person.isOwn ? '' : ', menor a su cargo'}. Folio ${r.folio}`),
    el('p', { class: `text-sm font-medium ${STATE_CLASS[r.state]}`, text: STATE_TEXT[r.state] }),
    meta(technicianText(r, true)),
    el('div', { class: 'flex flex-wrap gap-x-4' }, acts),
  ]);
}
