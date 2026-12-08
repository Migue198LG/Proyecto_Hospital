// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Actions of «Datos personales»: edit the phone or the gender in place (D-64). xd
import type { UpdateContactRequest } from '../../../shared/contract.js';
import { api } from '../api.js';
import { isGender, type PersonalActions } from './components/personal.js';
import { inputFailure } from './errors.js';
import { guarded, type Ctx } from './run.js';
import { state } from './state.js';

// The characters the server accepts (digits, spaces, + and -), with at least 10 digits. xd
const PHONE_FORMAT = /^[0-9 +-]{10,20}$/;
const PHONE_ERROR = 'Escriba un teléfono de 10 dígitos o más, solo con números, espacios, + o -. Por ejemplo: 55 1234 5678.';
const GENDER_ERROR = 'Elija una opción.';

export function personalActions(ctx: Ctx): PersonalActions {
  const p = state.personal;
  const invalid = (which: 'phone' | 'gender'): void => {
    p.error = which === 'phone' ? PHONE_ERROR : GENDER_ERROR;
    ctx.update();
    ctx.focus(which);
  };
  const clear = (): void => {
    if (p.error) { p.error = ''; ctx.update(); }
  };
  return {
    onEdit(which) {
      p.editing = which;
      p.error = '';
      p.notice = undefined;
      p.phone = state.profile?.phone ?? '';
      p.gender = state.profile?.gender ?? '';
      ctx.update();
      ctx.focus(which);
    },
    onCancel() {
      const which = p.editing;
      p.editing = undefined;
      p.error = '';
      ctx.update();
      if (which) ctx.focus(`edit-${which}`);
    },
    onPhone(value) { p.phone = value; clear(); },
    onGender(value) { p.gender = value; clear(); },
    onSave() {
      const profile = state.profile;
      const which = p.editing;
      if (!profile || !which) return;
      p.notice = undefined;
      const phone = p.phone.trim();
      const gender = p.gender;
      if (which === 'phone' && (!PHONE_FORMAT.test(phone) || phone.replace(/\D/g, '').length < 10)) {
        invalid('phone');
        return;
      }
      if (which === 'gender' && !isGender(gender)) {
        invalid('gender');
        return;
      }
      // Only the field being edited is sent; the other one keeps its value on the server. xd
      const body: UpdateContactRequest = which === 'phone' ? { phone } : { gender: isGender(gender) ? gender : null };
      void guarded(ctx, 'personal', async () => {
        await api.updateProfile(body);
        state.profile = { ...profile, ...body };
        p.editing = undefined;
        p.error = '';
        p.notice = { ok: true, text: which === 'phone' ? 'Teléfono guardado.' : 'Género guardado.' };
        ctx.say(p.notice.text);
        return 'personal-notice';
      }, (error) => {
        const f = inputFailure(error, which === 'phone' ? PHONE_ERROR : GENDER_ERROR);
        if (f.field) p.error = f.text;
        else p.notice = { ok: false, text: f.text };
        ctx.say(f.text);
        return f.field ? which : 'personal-notice';
      });
    },
  };
}
