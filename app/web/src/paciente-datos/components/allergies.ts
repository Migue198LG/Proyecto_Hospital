// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Allergies: the active ones with their source, an inline add and an inline confirmation to withdraw one (D-61; D-66). xd
import type { HealthAllergy } from '../../../../shared/contract.js';
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { INLINE_FORM, SUBTITLE } from '../../paciente-comun/look-servicios.js';
import { ACTS, INLINE_PANEL, INLINE_TITLE, ROW, ROWS, ROW_END, ROW_META, ROW_NAME } from '../../ui/look-list.js';
import { state } from '../state.js';
import { link, sourceText, submit } from './parts.js';

export interface AllergyActions {
  onOpenAdd: () => void;
  onCloseAdd: () => void;
  onAllergyInput: (value: string) => void;
  onAdd: () => void;
  onRemove: (id: number) => void;
  onReasonInput: (value: string) => void;
  onConfirmRemove: () => void;
  onCancelRemove: () => void;
}

function confirmation(name: string, a: AllergyActions): HTMLElement {
  const r = state.health.removing;
  const form = el('form', { class: `${INLINE_PANEL} col-span-full`, attrs: { novalidate: '', 'aria-labelledby': 'remove-title' } }, [
    el('h4', { class: INLINE_TITLE, text: `¿Eliminar la alergia «${name}»?`, attrs: { id: 'remove-title', tabindex: '-1' } }),
    el('p', { text: 'Dejará de aparecer entre sus alergias. No se borra: queda en su historial con el motivo que escriba.' }),
    field({ id: 'remove-reason', label: 'Motivo (obligatorio)', value: r?.reason ?? '', placeholder: 'Por ejemplo: ya no la tengo', attrs: { maxlength: '300' }, error: r?.error || undefined, onInput: a.onReasonInput }),
    el('div', { class: ACTS }, [submit('Eliminar', 'remove'), link('Cancelar', a.onCancelRemove)]),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onConfirmRemove(); });
  // Escape closes the confirmation, as the dialog of the earlier page did. xd
  form.addEventListener('keydown', (e) => { if (e.key === 'Escape') a.onCancelRemove(); });
  return form;
}

function item(allergy: HealthAllergy, a: AllergyActions): HTMLElement {
  const removing = state.health.removing?.id === allergy.allergyId;
  const parts: Node[] = [el('span', { class: 'min-w-0' }, [el('span', { class: ROW_NAME, text: allergy.description }), el('span', { class: ROW_META, text: sourceText(allergy.reportedBy, allergy.recordedAt) })])];
  if (allergy.withdrawable) {
    parts.push(el('div', { class: ROW_END }, [link('Eliminar', () => a.onRemove(allergy.allergyId), { label: `Eliminar la alergia ${allergy.description}`, id: `remove-${allergy.allergyId}` })]));
  }
  if (removing) parts.push(confirmation(allergy.description, a));
  return el('li', { class: ROW }, parts);
}

function adder(a: AllergyActions): HTMLElement {
  if (!state.health.adding) return el('div', { class: 'pt-3' }, [link('Agregar alergia', a.onOpenAdd, { id: 'allergy-open', icon: 'plus' })]);
  const form = el('form', { class: `${INLINE_FORM} pt-3`, attrs: { novalidate: '' } }, [
    el('div', { class: 'min-w-55 flex-1' }, [field({ id: 'allergy', label: 'Alergia', value: state.health.allergy, placeholder: 'Por ejemplo: ibuprofeno', attrs: { maxlength: '200' }, error: state.health.allergyError || undefined, onInput: a.onAllergyInput })]),
    submit('Guardar', 'allergy'), link('Cancelar', a.onCloseAdd),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onAdd(); });
  return form;
}

export function allergies(a: AllergyActions): HTMLElement[] {
  const active = (state.profile?.allergies ?? []).filter((x) => x.active);
  return [
    el('h3', { class: SUBTITLE, text: 'Alergias', attrs: { id: 'allergies-title' } }),
    active.length ? el('ul', { class: ROWS, attrs: { 'aria-labelledby': 'allergies-title' } }, active.map((x) => item(x, a))) : el('p', { text: 'No tiene alergias registradas.' }),
    adder(a),
  ];
}
