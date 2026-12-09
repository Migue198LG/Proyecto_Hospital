// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «¿Para quién son los servicios?»: the account holder and the minors linked to the account.
import type { SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { yearsBetween } from '../../ui/days.js';
import { hospitalDay } from '../../ui/format.js';
import { cardGroup, question, radioCard } from '../../paciente-comun/choice.js';
import { firstName } from '../../paciente-comun/records.js';
import { state } from '../state.js';

export function person(people: SessionPatient[], onPerson: (id: number) => void): HTMLElement {
  const today = hospitalDay();
  const cards = people.map((p) => radioCard({
    name: 'person', value: String(p.patientId), title: p.name, checked: p.patientId === state.person, disabled: !p.isOwn && !p.isMinor, variant: 'row',
    meta: [p.isOwn ? `Usted, ${yearsBetween(p.birthDate, today)} años` : p.isMinor ? `Menor vinculado a su cuenta, ${yearsBetween(p.birthDate, today)} años` : 'Ya cumplió 18 años: usted ya no puede comprar servicios a su nombre'],
    onSelect: (v) => onPerson(Number(v)),
  }));
  const parts: Node[] = [question(1, '¿Para quién son los servicios?', 'q-person'), cardGroup('¿Para quién son los servicios?', cards, 'rows')];
  const adult = people.find((p) => !p.isOwn && !p.isMinor);
  if (adult) {
    parts.push(el('div', { class: 'rounded-md bg-mint-bg px-4 py-3 text-sm' }, [
      el('p', { class: 'font-medium', text: `${firstName(adult)} ya cumplió 18 años: debe crear su propia cuenta.` }),
      el('details', {}, [el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Leer más' }),
        el('p', { text: `${firstName(adult)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente. Usted ya no puede reservar a su nombre.` })]),
    ]));
  }
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'q-person' } }, parts);
}
