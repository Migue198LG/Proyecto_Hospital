// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Allergies: the active ones, the form to add one and the inline confirmation to withdraw one with its reason (D-61). xd
import type { HealthAllergy, MinorItem } from '../../../../shared/contract.js';
import { button, field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { ACTS, INLINE_PANEL, INLINE_TITLE, ROW, ROWS, ROW_END, ROW_META, ROW_NAME } from '../../ui/look-list.js';
import { INLINE_FORM, SUBTITLE } from '../../paciente-comun/look-servicios.js';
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
  return el('div', { class: `${INLINE_PANEL} col-span-full`, attrs: { role: 'group', 'aria-labelledby': 'remove-title' } }, [
    el('h4', { class: INLINE_TITLE, text: `¿Eliminar la alergia «${a.description}»?`, attrs: { id: 'remove-title', tabindex: '-1' } }),
    el('p', { text: `Dejará de aparecer entre las alergias de ${firstName(m)}. No se borra: queda en su historial con el motivo que escriba.` }),
    reason,
    el('div', { class: ACTS }, [ok, no]),
  ]);
}

function item(a: HealthAllergy, m: MinorItem, canEdit: boolean, acts: AllergyActions): HTMLElement {
  const asking = state.removing?.allergyId === a.allergyId;
  const parts: Node[] = [el('span', { class: 'min-w-0' }, [el('span', { class: ROW_NAME, text: a.description }), el('span', { class: ROW_META, text: sourceText(a.reportedBy, a.recordedAt) })])];
  if (canEdit && a.withdrawable && !asking) {
    parts.push(el('div', { class: ROW_END }, [textButton('Eliminar', `remove-${a.allergyId}`, () => acts.onAskRemove(a.allergyId), { 'aria-label': `Eliminar la alergia ${a.description}` })]));
  }
  if (asking) parts.push(confirm(a, m, acts));
  return el('li', { class: ROW }, parts);
}

function addForm(acts: AllergyActions): HTMLElement {
  const add = state.adding;
  if (!add) return el('div', { class: 'pt-3' }, [textButton('Agregar alergia', 'open-allergy', acts.onOpenAdd, {}, 'plus')]);
  const save = button(state.busy ? 'Guardando…' : 'Guardar', acts.onAdd);
  save.id = 'allergy-save';
  save.disabled = state.busy;
  const cancel = button('Cancelar', acts.onCloseAdd, false);
  cancel.disabled = state.busy;
  return el('div', { class: `${INLINE_FORM} pt-3` }, [
    el('div', { class: 'min-w-55 flex-1' }, [field({ id: 'allergy', label: 'Alergia', value: add.draft, error: add.error || undefined, placeholder: 'Por ejemplo: ibuprofeno',
      attrs: { maxlength: MAX_ALLERGY }, onInput: acts.onAddDraft })]),
    save, cancel,
  ]);
}

export function allergies(m: MinorItem, canEdit: boolean, acts: AllergyActions): HTMLElement {
  const active = (state.health?.allergies ?? []).filter((a) => a.active);
  const parts: Node[] = [el('h3', { class: SUBTITLE, text: 'Alergias', attrs: { id: 'allergies-title' } })];
  parts.push(active.length ? el('ul', { class: ROWS, attrs: { 'aria-labelledby': 'allergies-title' } }, active.map((a) => item(a, m, canEdit, acts))) : el('p', { text: 'No tiene alergias registradas.' }));
  if (canEdit) parts.push(addForm(acts));
  return el('div', { class: 'flex flex-col' }, parts);
}
