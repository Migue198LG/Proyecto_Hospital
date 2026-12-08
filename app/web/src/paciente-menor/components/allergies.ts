// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Allergies: the active ones, the form to add one and the inline confirmation to withdraw one with its reason (D-61). xd
import type { HealthAllergy, MinorItem } from '../../../../shared/contract.js';
import { button, field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { firstName, state } from '../state.js';
import { sourceText } from '../texts.js';
import { textButton } from './parts.js';

export interface AllergyActions {
  onOpenAdd: () => void;
  onAddDraft: (value: string) => void;
  onAdd: () => void;
  onCloseAdd: () => void;
  onAskRemove: (allergyId: number) => void;
  onReason: (value: string) => void;
  onRemove: () => void;
  onCancelRemove: () => void;
}

// Lengths the server accepts (routes/healthProfile.ts). xd
const MAX_ALLERGY = '200';
const MAX_REASON = '300';

function confirm(a: HealthAllergy, m: MinorItem, acts: AllergyActions): HTMLElement {
  const r = state.removing;
  const reason = field({ id: 'reason', label: 'Motivo (obligatorio)', value: r?.reason ?? '', error: r?.error || undefined, placeholder: 'Por ejemplo: ya no la tiene',
    attrs: { maxlength: MAX_REASON }, onInput: acts.onReason });
  const ok = button(state.busy ? 'Eliminando…' : 'Eliminar', acts.onRemove);
  ok.id = 'remove-confirm';
  ok.disabled = state.busy;
  const no = button('Cancelar', acts.onCancelRemove, false);
  no.disabled = state.busy;
  return el('div', { class: 'flex flex-col gap-2 border-l-4 border-amber py-2 pl-3', attrs: { role: 'group', 'aria-labelledby': 'remove-title' } }, [
    el('h4', { class: 'font-semibold', text: `¿Eliminar la alergia «${a.description}»?`, attrs: { id: 'remove-title', tabindex: '-1' } }),
    el('p', { text: `Dejará de aparecer entre las alergias de ${firstName(m)}. No se borra: queda en su historial con el motivo que escriba.` }),
    reason,
    el('div', { class: 'flex flex-wrap gap-3' }, [ok, no]),
  ]);
}

function item(a: HealthAllergy, m: MinorItem, canEdit: boolean, acts: AllergyActions): HTMLElement {
  const asking = state.removing?.allergyId === a.allergyId;
  const row: Node[] = [el('div', {}, [el('p', { class: 'font-medium', text: a.description }), el('p', { class: 'text-sm text-ink-soft', text: sourceText(a.reportedBy, a.recordedAt) })])];
  if (canEdit && a.withdrawable && !asking) {
    row.push(textButton('Eliminar', `remove-${a.allergyId}`, () => acts.onAskRemove(a.allergyId), { 'aria-label': `Eliminar la alergia ${a.description}` }));
  }
  const parts: Node[] = [el('div', { class: 'flex flex-wrap items-center justify-between gap-x-4' }, row)];
  if (asking) parts.push(confirm(a, m, acts));
  return el('li', { class: 'border-b border-line-soft py-2' }, parts);
}

function addForm(acts: AllergyActions): HTMLElement {
  const add = state.adding;
  if (!add) return el('div', {}, [textButton('Agregar alergia', 'open-allergy', acts.onOpenAdd)]);
  const save = button(state.busy ? 'Guardando…' : 'Guardar', acts.onAdd);
  save.id = 'allergy-save';
  save.disabled = state.busy;
  const cancel = button('Cancelar', acts.onCloseAdd, false);
  cancel.disabled = state.busy;
  return el('div', { class: 'flex flex-wrap items-end gap-3' }, [
    el('div', { class: 'min-w-48 flex-1' }, [field({ id: 'allergy', label: 'Alergia', value: add.draft, error: add.error || undefined, placeholder: 'Por ejemplo: ibuprofeno',
      attrs: { maxlength: MAX_ALLERGY }, onInput: acts.onAddDraft })]),
    save, cancel,
  ]);
}

export function allergies(m: MinorItem, canEdit: boolean, acts: AllergyActions): HTMLElement {
  const active = (state.health?.allergies ?? []).filter((a) => a.active);
  const parts: Node[] = [el('h3', { class: 'text-lg font-semibold', text: 'Alergias', attrs: { id: 'allergies-title' } })];
  parts.push(active.length ? el('ul', { attrs: { 'aria-labelledby': 'allergies-title' } }, active.map((a) => item(a, m, canEdit, acts))) : el('p', { text: 'No tiene alergias registradas.' }));
  if (canEdit) parts.push(addForm(acts));
  return el('div', { class: 'flex flex-col gap-2' }, parts);
}
