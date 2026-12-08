// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Actions of the height and weight rows: edit in place, save a new reported value and show or hide the earlier ones (D-46; D-61). xd
import { api } from '../api.js';
import { inRange, invalidMessage, show, valueOf, type MeasureActions } from './components/measures.js';
import { inputFailure } from './errors.js';
import { guarded, type Ctx } from './run.js';
import { state, type Kind } from './state.js';

const NUMBER = /^\d+(\.\d+)?$/;
const h = state.health;

function current(kind: Kind): number | null {
  const m = kind === 'height' ? state.profile?.currentHeight : state.profile?.currentWeight;
  return m ? valueOf(m, kind) : null;
}

export function measureActions(ctx: Ctx): MeasureActions {
  const invalid = (kind: Kind): void => {
    if (h.measure) h.measure.error = invalidMessage(kind);
    ctx.update();
    ctx.focus(`measure-${kind}`);
  };
  return {
    onEdit(kind) {
      const value = current(kind);
      h.measure = { kind, draft: value === null ? '' : String(value), error: '' };
      h.notice = undefined;
      ctx.update();
      ctx.focus(`measure-${kind}`);
    },
    onCancel() {
      const kind = h.measure?.kind;
      h.measure = undefined;
      ctx.update();
      if (kind) ctx.focus(`edit-${kind}`);
    },
    onInput(value) {
      if (!h.measure) return;
      h.measure.draft = value;
      if (h.measure.error) { h.measure.error = ''; ctx.update(); }
    },
    onToggle(kind) { h.open[kind] = !h.open[kind]; ctx.update(); },
    onSave() {
      const m = h.measure;
      if (!m) return;
      h.notice = undefined;
      const draft = m.draft.trim();
      const value = Number(draft);
      if (!NUMBER.test(draft) || !inRange(value, m.kind)) {
        invalid(m.kind);
        return;
      }
      void guarded(ctx, 'measure', async () => {
        state.profile = await api.reportMeasurement(m.kind === 'height' ? { heightCm: value } : { weightKg: value });
        h.measure = undefined;
        // The value the server kept (it rounds height to 1 decimal and weight to 2), not the one typed. xd
        const saved = show(current(m.kind) ?? value, m.kind);
        h.notice = { ok: true, text: `Datos guardados. ${m.kind === 'height' ? `Su estatura reportada ahora es ${saved}.` : `Su peso reportado ahora es ${saved}.`}` };
        ctx.say(h.notice.text);
        return 'health-notice';
      }, (error) => {
        const f = inputFailure(error, invalidMessage(m.kind));
        if (f.field) m.error = f.text;
        else h.notice = { ok: false, text: f.text };
        ctx.say(f.text);
        return f.field ? `measure-${m.kind}` : 'health-notice';
      });
    },
  };
}
