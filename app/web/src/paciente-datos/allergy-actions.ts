// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Actions of «Alergias»: add one inline and withdraw a self-reported one with its mandatory reason (D-61; D-66). xd
import { api } from '../api.js';
import type { ModalDialog } from '../ui/dialog.js';
import type { AllergyActions } from './components/allergies.js';
import { openRemoveDialog } from './components/remove-dialog.js';
import { allergyGone, inputFailure } from './errors.js';
import { guarded, type Ctx } from './run.js';
import { state } from './state.js';

const h = state.health;
const NAME_ERROR = 'Escriba el nombre de la alergia, con 200 caracteres como máximo.';
const REASON_ERROR = 'Escriba el motivo para eliminarla, con 300 caracteres como máximo.';

// A failed withdrawal of an allergy that is gone or no longer withdrawable: read the list again; if that also fails the old list stays. xd
async function reload(): Promise<void> {
  state.profile = await api.health().catch(() => state.profile);
}

// Confirms the withdrawal from the modal: the reason is validated inside it, a failure shows inside it and keeps it open. xd
function confirmRemove(ctx: Ctx, id: number, name: string, raw: string, dialog: ModalDialog): void {
  if (state.busy) return;
  h.notice = undefined;
  const reason = raw.trim();
  if (!reason || reason.length > 300) {
    dialog.setError(REASON_ERROR);
    dialog.root.querySelector<HTMLElement>('#remove-reason')?.focus();
    return;
  }
  const label = dialog.confirm.textContent;
  dialog.confirm.textContent = 'Guardando…';
  dialog.confirm.disabled = true;
  void guarded(ctx, 'remove', async () => {
    state.profile = await api.withdrawAllergy(id, { reason });
    dialog.close();
    h.notice = { ok: true, text: `Datos guardados. Se eliminó la alergia ${name}; queda en su historial.` };
    ctx.say(h.notice.text);
    return 'health-notice';
  }, async (error) => {
    const f = inputFailure(error, REASON_ERROR);
    dialog.confirm.textContent = label;
    dialog.confirm.disabled = false;
    ctx.say(f.text);
    if (!allergyGone(error)) { dialog.setError(f.text); return undefined; }
    dialog.close();
    h.notice = { ok: false, text: f.text };
    await reload();
    return 'health-notice';
  });
}

export function allergyActions(ctx: Ctx): AllergyActions {
  return {
    onOpenAdd() { h.adding = true; h.allergy = ''; h.allergyError = ''; h.notice = undefined; ctx.update(); ctx.focus('allergy'); },
    onCloseAdd() { h.adding = false; ctx.update(); ctx.focus('allergy-open'); },
    onAllergyInput(value) {
      h.allergy = value;
      if (h.allergyError) { h.allergyError = ''; ctx.update(); }
    },
    onAdd() {
      const name = h.allergy.trim();
      h.notice = undefined;
      if (!name || name.length > 200) {
        h.allergyError = NAME_ERROR;
        ctx.update();
        ctx.focus('allergy');
        return;
      }
      void guarded(ctx, 'allergy', async () => {
        state.profile = await api.addAllergy({ description: name });
        h.adding = false;
        h.notice = { ok: true, text: `Datos guardados. Alergia agregada: ${name}.` };
        ctx.say(h.notice.text);
        return 'health-notice';
      }, (error) => {
        const f = inputFailure(error, NAME_ERROR);
        if (f.field) h.allergyError = f.text;
        else h.notice = { ok: false, text: f.text };
        ctx.say(f.text);
        return f.field ? 'allergy' : 'health-notice';
      });
    },
    onRemove(id) {
      const name = state.profile?.allergies.find((x) => x.allergyId === id)?.description ?? '';
      openRemoveDialog(name, (reason, dialog) => confirmRemove(ctx, id, name, reason, dialog));
    },
  };
}
