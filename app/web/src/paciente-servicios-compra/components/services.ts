// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «¿Qué servicios necesita?»: checkbox cards grouped by laboratory, with an area filter.
import type { OnlineServiceItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { select } from '../../ui/select.js';
import { question } from '../../paciente-comun/choice.js';
import { areas, keyOf, state } from '../state.js';

function card(s: OnlineServiceItem, onToggle: (key: string, on: boolean) => void): HTMLElement {
  const key = keyOf(s);
  const on = state.picked.includes(key);
  const input = el('input', { class: 'mt-1 size-5 shrink-0 accent-mint', attrs: { type: 'checkbox', name: 'service', id: `sv-${key}`, value: key, 'aria-describedby': 'svc-help' } });
  input.checked = on;
  if (state.tried && !state.picked.length) input.setAttribute('aria-invalid', 'true');
  input.addEventListener('change', () => onToggle(key, input.checked));
  return el('label', { class: `flex min-h-11 cursor-pointer items-start gap-3 rounded-md border px-3 py-2 hover:bg-mint-bg ${on ? 'border-mint bg-mint-bg' : 'border-line-soft'}`, attrs: { for: `sv-${key}` } }, [
    input,
    el('span', { class: 'min-w-0 flex-1' }, [el('span', { class: 'block font-medium', text: s.name }), el('span', { class: 'block text-sm text-ink-soft', text: s.description ?? '' })]),
    el('span', { class: 'shrink-0 font-medium', text: formatMoney(s.price) }),
  ]);
}

export function services(n: number, onArea: (a: string) => void, onToggle: (key: string, on: boolean) => void): HTMLElement {
  const groups = areas().filter(([lab]) => state.area === 'todas' || lab === state.area).map(([lab, area]) => el('fieldset', { class: 'flex min-w-0 flex-col gap-2' }, [
    el('legend', { class: 'mb-2 font-semibold', text: area }),
    el('div', { class: 'grid gap-2 sm:grid-cols-2' }, state.catalog.filter((s) => s.laboratory === lab).map((s) => card(s, onToggle))),
  ]));
  const parts: Node[] = [
    question(n, '¿Qué servicios necesita?', 'q-services'),
    el('p', { class: 'text-sm text-ink-soft', text: 'Puede elegir varios. Precio por servicio de 1 hora.', attrs: { id: 'svc-help' } }),
    el('details', { class: 'text-sm' }, [
      el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Leer más' }),
      el('p', { text: 'Aquí aparecen solo los servicios que se pueden comprar en línea. El precio queda fijo al pagar.' }),
      el('p', { text: 'Cada servicio se realiza en el hospital, el día y la hora que elija en el siguiente paso.' }),
    ]),
  ];
  if (state.tried && !state.picked.length) parts.push(el('p', { class: 'text-sm text-error', text: 'Elija al menos un servicio para continuar.', attrs: { role: 'alert' } }));
  parts.push(el('div', { class: 'w-72 max-w-full' }, [select({ id: 'area', label: 'Área', value: state.area, options: [['todas', 'Todas las áreas'], ...areas().map(([lab, area]): [string, string] => [lab, area])], onChange: onArea })]), ...groups);
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'q-services' } }, parts);
}
