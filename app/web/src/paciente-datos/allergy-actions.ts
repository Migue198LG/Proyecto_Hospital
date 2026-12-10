// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Actions of «Alergias»: add one inline and withdraw a self-reported one with its mandatory reason (D-61; D-66). xd
import { api, isLost } from '../api.js';
import { openReasonDialog, UNKNOWN_RESULT } from '../paciente-comun/reason-dialog.js';
import type { ModalDialog } from '../ui/dialog.js';
import type { AllergyActions } from './components/allergies.js';
import { allergyGone, inputFailure } from './errors.js';
import { guarded, type Ctx } from './run.js';
import { state } from './state.js';

const h = state.health;
const NAME_ERROR = 'Escriba el nombre de la alergia, con 200 caracteres como máximo.';
const REASON_ERROR = 'Escriba el motivo para eliminarla, con 300 caracteres como máximo.';
const BUSY_ERROR = 'Se está guardando otro cambio. Intente de nuevo en un momento.';

// A withdrawal that got no answer, or of an allergy that is gone or no longer withdrawable: read the list again; if that also fails the old list stays. xd
async function reload(): Promise<boolean> {
  try { state.profile = await api.health(); return true; } catch { return false; }
}

// Runs the withdrawal from the modal: a failure shows inside it and keeps it open. xd
function confirmRemove(ctx: Ctx, id: number, name: string, reason: string, dialog: ModalDialog): void {
  if (state.busy) { dialog.setError(BUSY_ERROR); return; }
  h.notice = undefined;
  const done = `Datos guardados. Se eliminó la alergia ${name}; queda en su historial.`;
  dialog.setBusy('Guardando…');
  void guarded(ctx, 'remove', async () => {
    state.profile = await api.withdrawAllergy(id, { reason });
    dialog.close();
    h.notice = { ok: true, text: done };
    ctx.say(h.notice.text);
    return 'health-notice';
  }, async (error) => {
    const f = inputFailure(error, REASON_ERROR);
    if (!allergyGone(error) && !isLost(error)) { dialog.setBusy(); dialog.setError(f.text); return undefined; }
    // D-145: with no answer the result is unknown, so the list is read before telling it. xd
    const reread = await reload();
    const gone = reread && isLost(error) && !state.profile?.allergies.some((x) => x.allergyId === id && x.active);
    h.notice = gone ? { ok: true, text: done } : { ok: false, text: isLost(error) && !reread ? UNKNOWN_RESULT : f.text };
    dialog.close();
    ctx.say(h.notice.text);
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
      openReasonDialog({
        title: `¿Eliminar la alergia «${name}»?`,
        text: 'Dejará de aparecer entre sus alergias. No se borra: queda en su historial con el motivo que escriba.',
        placeholder: 'Por ejemplo: ya no la tengo',
        invalid: REASON_ERROR,
        onConfirm: (reason, dialog) => confirmRemove(ctx, id, name, reason, dialog),
      });
    },
  };
}
