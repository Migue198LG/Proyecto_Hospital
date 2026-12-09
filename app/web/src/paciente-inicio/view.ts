// Owner: team front-paciente (UI-P01). Other teams change this file only through a reviewed PR.
// Draws the patient's home: next appointment, pending payments, paid appointments, open cases and minors. No in-hospital payment order (D-56).
import type { SessionPatient } from '../../../shared/contract.js';
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { byStart, firstName, type Appointment } from '../paciente-comun/records.js';
import { box, nextAppointment } from './components/appointments.js';
import { casesNotice, minorsList } from './components/extras.js';
import { state } from './state.js';

const due = (l: Appointment[]): Appointment[] => l.filter((a) => a.statusNo === 1).sort(byStart);
const paid = (l: Appointment[]): Appointment[] => l.filter((a) => a.statusNo === 2).sort(byStart);
const next = (l: Appointment[]): Appointment | undefined => [...due(l), ...paid(l)].sort(byStart)[0];
const boxes = (l: Appointment[], kid: boolean, level: 'h2' | 'h3'): HTMLElement =>
  el('div', { class: 'grid grid-cols-1 gap-6 min-[761px]:grid-cols-2' }, [box('due', due(l), kid, level), box('paid', paid(l), kid, level)]);

function openCases(id: number): ReturnType<typeof casesNotice> {
  return casesNotice(state.records.cases.filter((c) => c.person.patientId === id && c.item.state === 'available').map((c) => c.item), '');
}

export function render(main: HTMLElement, self: SessionPatient, people: SessionPatient[], onRetry: () => void): void {
  if (state.status === 'loading') return main.replaceChildren(message('loading', 'Cargando su inicio…'));
  if (state.status === 'failed') return main.replaceChildren(el('div', {}, [message('error', `No se pudo cargar su inicio. ${state.error}`), button('Reintentar', onRetry)]));
  const all = state.records.appointments;
  const mine = all.filter((a) => a.person.patientId === self.patientId);
  const parts: Node[] = [nextAppointment(next(mine), false), boxes(mine, false, 'h2')];
  const own = openCases(self.patientId);
  if (own) parts.push(own);
  const minors = people.filter((p) => p !== self);
  if (minors.length) {
    const kids = all.filter((a) => a.person !== self && a.person.isMinor);
    const section: Node[] = [minorsList(minors), nextAppointment(next(kids), true), boxes(kids, true, 'h3')];
    for (const m of minors) {
      const notice = casesNotice(state.records.cases.filter((c) => c.person.patientId === m.patientId && c.item.state === 'available').map((c) => c.item), firstName(m));
      if (notice) section.push(notice);
    }
    parts.push(el('section', { class: 'flex flex-col gap-8 border-t-2 border-line pt-8', attrs: { 'aria-label': 'Sus menores' } }, section));
  }
  main.replaceChildren(el('div', { class: 'flex flex-col gap-8 pb-4' }, parts));
}
