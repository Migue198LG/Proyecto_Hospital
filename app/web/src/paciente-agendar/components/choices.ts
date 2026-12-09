// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// Questions «¿Para quién es la consulta?», «¿Qué especialidad necesita?» and «¿Con qué médico?».
import type { SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { SECTION, SECTION_HELP_INDENT } from '../../ui/look-list.js';
import { WAIT } from '../../paciente-comun/look.js';
import { noteMore, readMore } from '../../paciente-comun/more.js';
import { yearsBetween } from '../../ui/days.js';
import { formatDay, formatMoney } from '../../ui/format.js';
import { cardGroup, question, radioCard } from '../../paciente-comun/choice.js';
import { firstName } from '../../paciente-comun/records.js';
import { chosenSpecialty, followUp, specialties, state, today } from '../state.js';

export interface ChoiceActions {
  onPerson: (id: number) => void;
  onSpecialty: (id: number) => void;
  onDoctor: (id: number) => void;
}

const err = (show: boolean, id: string, text: string): { id: string; text: string } | undefined => (show ? { id, text } : undefined);

export function personQuestion(people: SessionPatient[], n: number, a: ChoiceActions): HTMLElement {
  const cards = people.filter((p) => !followUp() || p.patientId === state.person).map((p) => radioCard({
    name: 'person', value: String(p.patientId), title: p.name, checked: p.patientId === state.person, disabled: !p.isOwn && !p.isMinor, variant: 'row',
    meta: [p.isOwn ? `Usted, ${yearsBetween(p.birthDate, today)} años` : p.isMinor ? `Menor vinculado a su cuenta, ${yearsBetween(p.birthDate, today)} años` : 'Ya cumplió 18 años: usted ya no puede agendar a su nombre'],
    onSelect: (v) => a.onPerson(Number(v)),
  }));
  const adult = people.find((p) => !p.isOwn && !p.isMinor);
  const parts: Node[] = [question(n, '¿Para quién es la consulta?', 'q-person'), cardGroup('¿Para quién es la consulta?', cards, 'rows')];
  if (adult && !followUp()) parts.push(noteMore(`${firstName(adult)} ya cumplió 18 años: debe crear su propia cuenta con su propio correo.`, 'Al crearla, su expediente se vincula a esa cuenta automáticamente.'));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-person' } }, parts);
}

export function specialtyQuestion(person: SessionPatient, n: number, a: ChoiceActions): HTMLElement {
  const cards = specialties().filter((s) => !state.kase || s.id === state.kase.specialtyId).map((s) => radioCard({
    name: 'specialty', value: String(s.id), title: s.name, checked: s.id === state.specialty, disabled: s.doctors.length === 0, variant: 'row',
    meta: [s.doctors.length === 0 ? 'Sin médicos disponibles por ahora' : s.doctors.length === 1 ? '1 médico' : `${s.doctors.length} médicos`],
    end: followUp() ? 'Sin costo' : formatMoney(s.price), invalid: state.tried && !state.specialty ? 'specialty-error' : undefined,
    onSelect: (v) => a.onSpecialty(Number(v)),
  }));
  const minors = person.isMinor ? el('p', { class: SECTION_HELP_INDENT, text: `Para ${firstName(person)} se muestra Pediatría y las especialidades con médicos que también atienden a menores.` }) : undefined;
  const parts: Node[] = [question(n, '¿Qué especialidad necesita?', 'q-specialty'), readMore('Precio por consulta de 2 horas.', 'El precio ya no cambia cuando reciba su línea de captura.', minors)];
  parts.push(cardGroup('Especialidad', cards, 'rows2', err(state.tried && !state.specialty, 'specialty-error', 'Elija una especialidad para continuar.')));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-specialty' } }, parts);
}

export function doctorQuestion(n: number, a: ChoiceActions): HTMLElement {
  const sp = chosenSpecialty();
  const parts: Node[] = [question(n, '¿Con qué médico?', 'q-doctor')];
  if (!sp) {
    parts.push(el('p', { class: WAIT, text: `Elija primero una especialidad en la pregunta ${n - 1}. Aquí aparecerán sus médicos.` }));
  } else {
    const cards = sp.doctors.map((d) => {
      const next = state.next[d.id];
      const nextText = next ? formatDay(next) : next === null ? 'Sin fechas en 3 meses' : 'Buscando…';
      return radioCard({
        name: 'doctor', value: String(d.id), title: d.name, checked: d.id === state.doctor, meta: [d.shift, d.days.join(', ')], line: ['Próxima fecha disponible', nextText], chosenMark: 'Su elección',
        invalid: state.tried && !state.doctor ? 'doctor-error' : undefined, onSelect: (v) => a.onDoctor(Number(v)),
      });
    });
    parts.push(readMore(`Médicos de ${sp.name}.`, 'Cada médico atiende en un turno y días fijos; al elegirlo, abajo verá sus días y horarios libres.'),
      cardGroup('Médico', cards, 'tiles2', err(state.tried && !state.doctor, 'doctor-error', 'Elija un médico para continuar.')));
  }
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'q-doctor' } }, parts);
}
