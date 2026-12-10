// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Conditions (read-only), appointments, and services with their result read on demand (RN-14; D-142: no prescriptions here). xd
import type { HealthCondition, PatientAppointment, PatientServiceItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import { FIELD_ERROR, LINK_INLINE } from '../../ui/look-form.js';
import { ROW, ROWS, ROW_END, ROW_META, ROW_NAME, SECTION, SECTION_TITLE, statusChip } from '../../ui/look-list.js';
import { RESULT_BLOCK, SECTION_SUB, SERVICE_TONE, SUBTITLE } from '../../paciente-comun/look-servicios.js';
import { state } from '../state.js';
import { statusTone } from '../texts.js';
import { textButton } from './parts.js';

function section(title: string, id: string, body: Node[]): HTMLElement {
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': id } }, [el('h2', { class: SECTION_TITLE, text: title, attrs: { id } }), ...body]);
}

export function conditions(list: HealthCondition[]): HTMLElement {
  const active = list.filter((c) => c.active);
  const body = active.length
    ? el('ul', { class: ROWS, attrs: { 'aria-labelledby': 'conditions-title' } }, active.map((c) => el('li', { class: ROW }, [el('span', { class: 'min-w-0' }, [
      el('span', { class: ROW_NAME, text: c.description }),
      el('span', { class: ROW_META, text: `Registrado por el médico en consulta. ${formatDate(c.recordedAt)}.` }),
    ])])))
    : el('p', { text: 'No tiene padecimientos registrados.' });
  return el('div', { class: 'flex flex-col' }, [
    el('h3', { class: SUBTITLE, text: 'Padecimientos', attrs: { id: 'conditions-title' } }),
    el('p', { class: SECTION_SUB, text: 'Los registra su médico durante la consulta; aquí solo se consultan.' }),
    body,
  ]);
}

function appointment(a: PatientAppointment): HTMLElement {
  return el('li', { class: ROW }, [
    el('span', { class: 'min-w-0' }, [
      el('span', { class: ROW_NAME, text: `${a.specialty}, ${a.doctor}${a.room ? `, ${a.room}` : ''}` }),
      el('span', { class: ROW_META, text: `${formatDate(a.startAt)}, ${formatTime(a.startAt)} a ${formatTime(a.endAt)}` }),
      el('a', { class: `${LINK_INLINE} text-sm`, text: `Cita ${a.folio}`, attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(a.folio)}` } }),
    ]),
    statusChip(a.status, statusTone(a.status)),
  ]);
}

export function appointments(list: PatientAppointment[]): HTMLElement {
  const sorted = [...list].sort((x, y) => y.startAt.localeCompare(x.startAt));
  return section('Citas', 'appointments-title', [sorted.length ? el('ul', { class: ROWS, attrs: { 'aria-labelledby': 'appointments-title' } }, sorted.map(appointment)) : el('p', { text: 'No tiene citas registradas.' })]);
}

// The result read on demand, under its service; a failure shows the API message and the button reads it again. xd
function resultBox(s: PatientServiceItem): HTMLElement | undefined {
  const view = state.results[s.requestId];
  if (state.showing !== s.requestId || !view) return undefined;
  const parts: Node[] = [el('h3', { class: 'font-semibold', text: `Resultado de ${s.service}` })];
  if (view.kind === 'loading') parts.push(el('p', { class: 'text-ink-soft', text: 'Cargando el resultado…' }));
  else if (view.kind === 'failed') parts.push(el('p', { class: FIELD_ERROR, text: `No se pudo cargar el resultado. ${view.text}` }));
  else {
    parts.push(el('p', { text: view.result.summary ?? 'Resultado disponible.' }),
      el('p', { class: 'text-sm text-ink-soft', text: `Realizado por ${view.result.technician ?? 'el laboratorio'}. Folio ${view.result.folio}.` }));
  }
  return el('div', { class: `col-span-full ${RESULT_BLOCK}` }, parts);
}

function service(s: PatientServiceItem, onResult: (id: number) => void): HTMLElement {
  const when = s.startAt ? `${formatDate(s.startAt)}, ${formatTime(s.startAt)}${s.endAt ? ` a ${formatTime(s.endAt)}` : ''}` : 'Sin horario';
  const info: Node[] = [el('span', { class: ROW_NAME, text: s.service }), el('span', { class: ROW_META, text: `${when}, ${s.laboratory}. Folio ${s.folio}.` })];
  if (s.resultAvailable) {
    const open = state.showing === s.requestId && state.results[s.requestId]?.kind !== 'failed';
    info.push(textButton(open ? 'Ocultar resultado' : 'Ver resultado', `result-${s.requestId}`, () => onResult(s.requestId),
      { 'aria-expanded': String(open), 'aria-label': `${open ? 'Ocultar' : 'Ver'} resultado de ${s.service}` }));
  }
  const box = resultBox(s);
  return el('li', { class: ROW }, [el('span', { class: 'min-w-0' }, info), el('span', { class: ROW_END }, [statusChip(s.stateLabel, SERVICE_TONE[s.state])]), ...(box ? [box] : [])]);
}

export function services(list: PatientServiceItem[], onResult: (id: number) => void): HTMLElement {
  const sorted = [...list].sort((x, y) => (y.startAt ?? y.purchasedAt).localeCompare(x.startAt ?? x.purchasedAt));
  return section('Servicios y resultados', 'services-title', [
    sorted.length ? el('ul', { class: ROWS, attrs: { 'aria-labelledby': 'services-title' } }, sorted.map((s) => service(s, onResult))) : el('p', { text: 'No tiene servicios agendados ni resultados.' }),
  ]);
}
