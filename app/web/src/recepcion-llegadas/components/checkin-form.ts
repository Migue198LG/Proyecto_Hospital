// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// Check-in form: identity document (D-55), the guardian for a minor (D-70) and, for a service, a technician of its laboratory (D-84).
import { button, checkbox, field, message, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { FIELD_MAX } from '../../ui/look-form.js';
import { ACTS, INLINE_PANEL, INLINE_TITLE } from '../../ui/look-list.js';
import { notice } from '../../ui/notice.js';
import type { CheckInForm, DocType } from '../state.js';

export interface CheckInProps {
  form: CheckInForm;
  who: string;
  guardianName: string | null;
  onChange: () => void;
  onSubmit: () => void;
  onCancel: () => void;
}

const DOCS: [DocType, string][] = [['ine', 'INE'], ['passport', 'Pasaporte'], ['other', 'Otra identificación oficial']];

function technicianChoice(p: CheckInProps): HTMLElement {
  const f = p.form;
  if (f.techniciansLoading) return message('loading', 'Cargando los técnicos del laboratorio…');
  if (f.techniciansError) return message('error', f.techniciansError);
  if (!f.technicians.length) return notice('warn', ['No hay técnicos activos en este laboratorio.'], { attrs: { role: 'alert', tabindex: '-1' } });
  return radios<string>({ name: 'tech', legend: '¿Qué técnico realizará el servicio?', layout: 'columns', error: f.errors.technician,
    options: f.technicians.map((t) => [String(t.technicianId), t.name, t.laboratory]),
    selected: f.technicianId === undefined ? undefined : String(f.technicianId), onSelect: (v) => { f.technicianId = Number(v); p.onChange(); } });
}

export function renderCheckInForm(p: CheckInProps): HTMLElement {
  const f = p.form;
  const parts: Node[] = [
    el('h3', { class: INLINE_TITLE, text: `Registrar llegada de ${p.who}` }),
    radios<DocType>({ name: 'doc', legend: '¿Qué identificación oficial presentó?', layout: 'columns', options: DOCS, selected: f.docType, error: f.errors.doc,
      onSelect: (v) => { f.docType = v; p.onChange(); } }),
  ];
  if (f.docType === 'other') {
    parts.push(el('div', { class: FIELD_MAX }, [field({ id: 'other-doc', label: 'Nombre de la identificación', value: f.otherName, error: f.errors.other, attrs: { maxlength: '60' },
      onInput: (v) => { f.otherName = v; } })]));
  }
  if (p.guardianName !== null || f.errors.guardian) {
    parts.push(checkbox({ id: 'guardian', label: `Llegó con su tutora o tutor (${p.guardianName ?? 'sin tutor registrado'})`, checked: f.guardianPresent,
      error: f.errors.guardian, onChange: (v) => { f.guardianPresent = v; p.onChange(); } }));
  }
  if (f.kind === 'service') parts.push(technicianChoice(p));
  if (f.errors.server) parts.push(message('error', f.errors.server));
  parts.push(el('p', { class: 'text-ink-soft', text: 'La llegada queda definitiva: no se corrige ni se anula.' }));
  const send = button(f.sending ? 'Registrando…' : 'Registrar llegada', p.onSubmit);
  const cancel = button('Cancelar', p.onCancel, false);
  send.disabled = f.sending;
  cancel.disabled = f.sending;
  parts.push(el('div', { class: ACTS }, [send, cancel]));
  return el('div', { class: INLINE_PANEL }, parts);
}
