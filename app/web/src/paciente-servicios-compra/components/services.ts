// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «¿Qué servicios necesita?»: checkbox cards grouped by laboratory, with an area filter.
import type { OnlineServiceItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { icon } from '../../ui/icon.js';
import { FIELD_ERROR, MORE_BODY, MORE_SUMMARY, MORE_TEXT, OPT_END, OPT_META, OPT_NAME, RADIO_ROW_END, ROW_INPUT } from '../../ui/look-form.js';
import { SECTION, SECTION_HELP_INDENT } from '../../ui/look-list.js';
import { select } from '../../ui/select.js';
import { question } from '../../paciente-comun/choice.js';
import { moreToggle } from '../../paciente-comun/look-servicios.js';
import { areas, keyOf, state } from '../state.js';

function card(s: OnlineServiceItem, onToggle: (key: string, on: boolean) => void): HTMLElement {
  const key = keyOf(s);
  const input = el('input', { class: ROW_INPUT, attrs: { type: 'checkbox', name: 'service', id: `sv-${key}`, value: key, 'aria-describedby': 'svc-help' } });
  input.checked = state.picked.includes(key);
  if (state.tried && !state.picked.length) input.setAttribute('aria-invalid', 'true');
  input.addEventListener('change', () => onToggle(key, input.checked));
  return el('label', { class: `${RADIO_ROW_END} @max-[441px]:grid-cols-[22px_minmax(0,1fr)]`, attrs: { for: `sv-${key}` } }, [
    input,
    el('span', { class: 'min-w-0' }, [el('span', { class: OPT_NAME, text: s.name }), el('span', { class: OPT_META, text: s.description ?? '' })]),
    el('span', { class: `${OPT_END} @max-[441px]:col-start-2 @max-[441px]:text-left`, text: formatMoney(s.price) }),
  ]);
}

export function services(n: number, onArea: (a: string) => void, onToggle: (key: string, on: boolean) => void): HTMLElement {
  const groups = areas().filter(([lab]) => state.area === 'todas' || lab === state.area).map(([lab, area]) => el('fieldset', { class: 'flex min-w-0 flex-col gap-1 [&+&]:mt-4.5' }, [
    el('legend', { class: 'mb-0 w-full border-b border-line-mid pb-1 text-lg font-semibold', text: area }),
    el('div', { class: 'grid grid-cols-1 gap-x-8 @min-[561px]:grid-cols-2' }, state.catalog.filter((s) => s.laboratory === lab).map((s) => card(s, onToggle))),
  ]));
  const parts: Node[] = [
    question(n, '¿Qué servicios necesita?', 'q-services'),
    el('p', { class: SECTION_HELP_INDENT, text: 'Puede elegir varios. Precio por servicio de 1 hora.', attrs: { id: 'svc-help' } }),
    el('details', { class: `group ${MORE_TEXT} -mt-4 pl-10` }, [
      moreToggle('Leer más', MORE_SUMMARY),
      el('div', { class: MORE_BODY }, [
        el('p', { text: 'Aquí aparecen solo los servicios que se pueden comprar en línea. El precio queda fijo al pagar.' }),
        el('p', { text: 'Cada servicio se realiza en el hospital, el día y la hora que elija en el siguiente paso.' }),
      ]),
    ]),
  ];
  if (state.tried && !state.picked.length) parts.push(el('p', { class: FIELD_ERROR, attrs: { role: 'alert' } }, [icon('alert', { size: 16 }), 'Elija al menos un servicio para continuar.']));
  parts.push(el('div', { class: 'w-80 max-w-full' }, [select({ id: 'area', label: 'Área', value: state.area, options: [['todas', 'Todas las áreas'], ...areas().map(([lab, area]): [string, string] => [lab, area])], onChange: onArea })]), ...groups);
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-services' } }, parts);
}
