// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// «Su cita»: what was chosen so far, the price and the payment term.
import { el } from '../../ui/dom.js';
import { formatDay, formatMoney } from '../../ui/format.js';
import { chosenDoctor, chosenSpecialty, followUp, state } from '../state.js';
import { hourText } from './hours.js';

export function total(): string {
  const sp = chosenSpecialty();
  return followUp() ? 'Sin costo' : sp ? formatMoney(sp.price) : 'Por calcular';
}

export function summary(personName: string): HTMLElement {
  const rows: [string, string | undefined][] = [
    ['Paciente', personName], ['Especialidad', chosenSpecialty()?.name], ['Médico', chosenDoctor()?.name],
    ['Fecha', state.day ? formatDay(state.day) : undefined], ['Horario', state.day && state.hour !== undefined ? hourText(state.day, state.hour) : undefined],
  ];
  const parts: Node[] = [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-2' }, [el('h2', { class: 'text-xl font-semibold', text: 'Su cita' }), el('span', { class: 'text-sm text-ink-soft', text: 'Folio: se asigna al confirmar' })]),
    el('dl', {}, rows.map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [
      el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: v ? 'font-medium' : 'text-ink-soft', text: v ?? 'Sin elegir' }),
    ]))),
    el('p', { class: 'flex justify-between text-lg' }, [el('span', { text: 'Consulta' }), el('strong', { text: total() })]),
    el('p', { class: 'text-sm', text: followUp() ? 'Sin costo: no hay línea de captura ni plazo de pago.' : 'Tendrá 8 horas para pagarla.' }),
  ];
  if (!followUp()) {
    parts.push(el('details', { class: 'text-sm' }, [
      el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Leer más sobre el pago' }),
      el('ul', { class: 'list-disc pl-6' }, [
        'Al confirmar recibirá una línea de captura (referencia de pago) para pagar en línea.', 'Las 8 horas cuentan desde que confirma la cita.',
        'Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre para otra persona.', 'La consulta no se paga en caja.',
      ].map((t) => el('li', { text: t }))),
    ]));
  }
  return el('aside', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-5', attrs: { 'aria-label': 'Su cita' } }, parts);
}
