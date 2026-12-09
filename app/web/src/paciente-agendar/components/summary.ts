// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// «Su cita»: what was chosen so far, the price and the payment term.
import { el } from '../../ui/dom.js';
import { formatDay, formatMoney } from '../../ui/format.js';
import { MORE_SUMMARY, MORE_TEXT } from '../../ui/look-form.js';
import { docAside } from '../../paciente-comun/doc.js';
import { switchText } from '../../paciente-comun/more.js';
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
  const extra: Node[] = [];
  if (!followUp()) {
    const toggle = el('summary', { class: MORE_SUMMARY, text: 'Leer más sobre el pago' });
    const box = el('details', { class: MORE_TEXT }, [
      toggle,
      el('ul', { class: 'mb-1 flex list-disc flex-col gap-1.5 pl-4.5 text-ink' }, [
        'Al confirmar recibirá una línea de captura (referencia de pago) para pagar en línea.', 'Las 8 horas cuentan desde que confirma la cita.',
        'Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre para otra persona.', 'La consulta no se paga en caja.',
      ].map((t) => el('li', { text: t }))),
    ]);
    switchText(box, toggle, 'Leer más sobre el pago', 'Leer menos');
    extra.push(box);
  }
  const payLine = followUp() ? 'Sin costo: no hay línea de captura ni plazo de pago.' : 'Tendrá 8 horas para pagarla.';
  return docAside({ label: 'Su cita', title: 'Su cita', meta: 'Folio: se asigna al confirmar', rows, sum: ['Consulta', total()], payLine }, extra);
}
