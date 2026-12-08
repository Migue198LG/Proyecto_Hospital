// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// Check-in form: identity document (D-55), the guardian for a minor (D-70) and, for a service, a technician of its laboratory (D-84).
import { button, field, message, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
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

function guardianBox(p: CheckInProps): HTMLElement {
  const box = el('input', { class: 'size-5 accent-mint', attrs: { type: 'checkbox', id: 'guardian' } });
  box.checked = p.form.guardianPresent;
  box.addEventListener('change', () => {
    p.form.guardianPresent = box.checked;
    p.onChange();
  });
  const parts: Node[] = [el('label', { class: 'flex min-h-11 items-center gap-3', attrs: { for: 'guardian' } }, [box, el('span', { text: `Llegó con su tutora o tutor (${p.guardianName ?? 'sin tutor registrado'})` })])];
  if (p.form.errors.guardian) {
    box.setAttribute('aria-invalid', 'true');
    box.setAttribute('aria-describedby', 'guardian-error');
    parts.push(el('p', { class: 'text-sm text-error', text: p.form.errors.guardian, attrs: { id: 'guardian-error' } }));
  }
  return el('div', {}, parts);
}

export function renderCheckInForm(p: CheckInProps): HTMLElement {
  const f = p.form;
  const parts: Node[] = [
    el('h3', { class: 'font-semibold', text: `Registrar llegada de ${p.who}` }),
    radios<DocType>({ name: 'doc', legend: 'Identificación oficial presentada', options: DOCS, selected: f.docType, error: f.errors.doc,
      onSelect: (v) => { f.docType = v; p.onChange(); } }),
  ];
  if (f.docType === 'other') parts.push(field({ id: 'other-doc', label: 'Nombre de la identificación', value: f.otherName, error: f.errors.other, onInput: (v) => { f.otherName = v; } }));
  if (p.guardianName !== null || f.errors.guardian) parts.push(guardianBox(p));
  if (f.kind === 'service') {
    const options: [string, string][] = f.technicians.map((t) => [String(t.technicianId), t.name]);
    parts.push(f.techniciansLoading ? message('loading', 'Cargando los técnicos del laboratorio…') : options.length
      ? radios<string>({ name: 'tech', legend: 'Técnico del laboratorio', options, selected: f.technicianId === undefined ? undefined : String(f.technicianId),
        error: f.errors.technician, onSelect: (v) => { f.technicianId = Number(v); p.onChange(); } })
      : el('p', { class: 'text-error', text: 'No hay técnicos activos en este laboratorio.' }));
  }
  if (f.errors.server) parts.push(message('error', f.errors.server));
  parts.push(el('p', { class: 'text-sm text-ink-soft', text: 'La llegada queda definitiva: no se corrige ni se anula.' }));
  const send = button(f.sending ? 'Registrando…' : 'Registrar llegada', p.onSubmit);
  send.disabled = f.sending;
  parts.push(el('div', { class: 'flex flex-wrap gap-3' }, [send, button('Cancelar', p.onCancel, false)]));
  return el('div', { class: 'mt-3 flex flex-col gap-4 border-l-4 border-mint bg-mint-bg p-4' }, parts);
}
