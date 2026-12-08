// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Conditions (read-only), appointments, and services with their result read on demand (RN-14; D-142: no prescriptions here). xd
import type { HealthCondition, PatientAppointment, PatientServiceItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import { state } from '../state.js';
import { statusTone } from '../texts.js';
import { LINK, textButton } from './parts.js';

const ROW = 'flex flex-wrap items-start justify-between gap-x-4 border-b border-line-soft py-2';

function section(title: string, id: string, body: Node[]): HTMLElement {
  return el('section', { class: 'flex flex-col gap-1', attrs: { 'aria-labelledby': id } }, [el('h2', { class: 'text-xl font-semibold', text: title, attrs: { id } }), ...body]);
}

export function conditions(list: HealthCondition[]): HTMLElement {
  const active = list.filter((c) => c.active);
  const body = active.length
    ? el('ul', { attrs: { 'aria-labelledby': 'conditions-title' } }, active.map((c) => el('li', { class: 'border-b border-line-soft py-2' }, [
      el('p', { class: 'font-medium', text: c.description }),
      el('p', { class: 'text-sm text-ink-soft', text: `Registrado por el médico en consulta. ${formatDate(c.recordedAt)}.` }),
    ])))
    : el('p', { text: 'No tiene padecimientos registrados.' });
  return el('div', { class: 'flex flex-col gap-2' }, [
    el('h3', { class: 'text-lg font-semibold', text: 'Padecimientos', attrs: { id: 'conditions-title' } }),
    el('p', { class: 'text-sm text-ink-soft', text: 'Los registra su médico durante la consulta; aquí solo se consultan.' }),
    body,
  ]);
}

function appointment(a: PatientAppointment): HTMLElement {
  return el('li', { class: ROW }, [
    el('div', {}, [
      el('p', { class: 'font-medium', text: `${a.specialty}, ${a.doctor}${a.room ? `, ${a.room}` : ''}` }),
      el('p', { class: 'text-sm text-ink-soft', text: `${formatDate(a.startAt)}, ${formatTime(a.startAt)} a ${formatTime(a.endAt)}` }),
      el('a', { class: `${LINK} text-sm`, text: `Cita ${a.folio}`, attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(a.folio)}` } }),
    ]),
    el('span', { class: `font-medium ${statusTone(a.status)}`, text: a.status }),
  ]);
}

export function appointments(list: PatientAppointment[]): HTMLElement {
  const sorted = [...list].sort((x, y) => y.startAt.localeCompare(x.startAt));
  return section('Citas', 'appointments-title', [sorted.length ? el('ul', { attrs: { 'aria-labelledby': 'appointments-title' } }, sorted.map(appointment)) : el('p', { text: 'No tiene citas registradas.' })]);
}

// The result read on demand, under its service; a failure shows the API message and the button reads it again. xd
function resultBox(s: PatientServiceItem): HTMLElement | undefined {
  const view = state.results[s.requestId];
  if (state.showing !== s.requestId || !view) return undefined;
  const parts: Node[] = [el('h3', { class: 'font-semibold', text: `Resultado de ${s.service}` })];
  if (view.kind === 'loading') parts.push(el('p', { class: 'text-ink-soft', text: 'Cargando el resultado…' }));
  else if (view.kind === 'failed') parts.push(el('p', { class: 'text-error', text: `No se pudo cargar el resultado. ${view.text}` }));
  else {
    parts.push(el('p', { text: view.result.summary ?? 'Resultado disponible.' }),
      el('p', { class: 'text-sm text-ink-soft', text: `Realizado por ${view.result.technician ?? 'el laboratorio'}. Folio ${view.result.folio}.` }));
  }
  return el('div', { class: 'flex w-full flex-col gap-1 rounded-md bg-mint-bg p-3' }, parts);
}

function service(s: PatientServiceItem, onResult: (id: number) => void): HTMLElement {
  const when = s.startAt ? `${formatDate(s.startAt)}, ${formatTime(s.startAt)}${s.endAt ? ` a ${formatTime(s.endAt)}` : ''}` : 'Sin horario';
  const info: Node[] = [el('p', { class: 'font-medium', text: s.service }), el('p', { class: 'text-sm text-ink-soft', text: `${when}, ${s.laboratory}. Folio ${s.folio}.` })];
  if (s.resultAvailable) {
    const open = state.showing === s.requestId && state.results[s.requestId]?.kind !== 'failed';
    info.push(textButton(open ? 'Ocultar resultado' : 'Ver resultado', `result-${s.requestId}`, () => onResult(s.requestId),
      { 'aria-expanded': String(open), 'aria-label': `${open ? 'Ocultar' : 'Ver'} resultado de ${s.service}` }));
  }
  const box = resultBox(s);
  return el('li', { class: ROW }, [el('div', {}, info), el('span', { class: 'font-medium', text: s.stateLabel }), ...(box ? [box] : [])]);
}

export function services(list: PatientServiceItem[], onResult: (id: number) => void): HTMLElement {
  const sorted = [...list].sort((x, y) => (y.startAt ?? y.purchasedAt).localeCompare(x.startAt ?? x.purchasedAt));
  return section('Servicios y resultados', 'services-title', [
    sorted.length ? el('ul', { attrs: { 'aria-labelledby': 'services-title' } }, sorted.map((s) => service(s, onResult))) : el('p', { text: 'No tiene servicios agendados ni resultados.' }),
  ]);
}
