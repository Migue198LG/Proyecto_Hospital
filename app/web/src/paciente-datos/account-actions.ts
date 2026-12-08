// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Actions of «Correo y contraseña»: change the sign-in e-mail and the password, each with the current password (D-64). xd
import { api } from '../api.js';
import type { AccountActions } from './components/account.js';
import { emailFailure, passwordFailure } from './errors.js';
import { guarded, type Ctx } from './run.js';
import { rememberEmail } from './session.js';
import { state } from './state.js';

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

function mailActions(ctx: Ctx): Pick<AccountActions, 'onMailInput' | 'onMailSave'> {
  const m = state.mail;
  return {
    onMailInput(key, value) {
      m[key] = value;
      if (m.errors[key]) { delete m.errors[key]; ctx.update(); }
    },
    onMailSave() {
      const email = m.email.trim().toLowerCase();
      m.errors = {};
      m.notice = undefined;
      if (!EMAIL.test(email)) m.errors.email = 'Escriba un correo completo, por ejemplo nombre@correo.com.';
      else if (email === state.email) m.errors.email = 'Ese ya es su correo actual. Escriba uno distinto.';
      else if (!m.password) m.errors.password = 'Escriba su contraseña actual.';
      if (m.errors.email || m.errors.password) {
        ctx.update();
        ctx.focus(m.errors.email ? 'mail-new' : 'mail-password');
        return;
      }
      void guarded(ctx, 'mail', async () => {
        await api.changeEmail({ currentPassword: m.password, newEmail: email });
        state.email = email;
        rememberEmail(email);
        m.email = '';
        m.password = '';
        m.errors = {};
        m.notice = { ok: true, text: `Listo. Desde ahora inicie sesión con ${email}.` };
        ctx.say(m.notice.text);
        return 'mail-notice';
      }, (error) => {
        const f = emailFailure(error);
        if (f.field) m.errors[f.field] = f.text;
        else m.notice = { ok: false, text: f.text };
        ctx.say(f.text);
        return f.field === 'password' ? 'mail-password' : f.field === 'email' ? 'mail-new' : 'mail-notice';
      });
    },
  };
}

function passActions(ctx: Ctx): Pick<AccountActions, 'onPassInput' | 'onPassSave'> {
  const p = state.pass;
  return {
    onPassInput(key, value) {
      p.values[key] = value;
      if (p.errors[key]) { delete p.errors[key]; ctx.update(); }
    },
    onPassSave() {
      const v = p.values;
      p.errors = {};
      p.notice = undefined;
      if (!v.current) p.errors.current = 'Escriba su contraseña actual.';
      else if (v.next.length < 8) p.errors.next = 'La nueva contraseña debe tener al menos 8 caracteres.';
      else if (v.next === v.current) p.errors.next = 'La nueva contraseña debe ser distinta de la actual.';
      else if (v.next !== v.repeat) p.errors.repeat = 'Las contraseñas nuevas no coinciden. Escríbala igual en los dos campos.';
      const first = p.errors.current ? 'current' : p.errors.next ? 'next' : p.errors.repeat ? 'repeat' : undefined;
      if (first) {
        ctx.update();
        ctx.focus(`pass-${first}`);
        return;
      }
      void guarded(ctx, 'pass', async () => {
        await api.changePassword(false, { currentPassword: v.current, newPassword: v.next, confirmPassword: v.repeat });
        p.values = { current: '', next: '', repeat: '' };
        p.notice = { ok: true, text: 'Listo. Su contraseña cambió.' };
        ctx.say(p.notice.text);
        return 'pass-notice';
      }, (error) => {
        const f = passwordFailure(error);
        if (f.field) p.errors[f.field] = f.text;
        else p.notice = { ok: false, text: f.text };
        ctx.say(f.text);
        return f.field ? `pass-${f.field}` : 'pass-notice';
      });
    },
  };
}

export const accountActions = (ctx: Ctx): AccountActions => ({ ...mailActions(ctx), ...passActions(ctx) });
