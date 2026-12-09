// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// Draws Mi perfil: the data reception keeps, the contact form, the password form and the working schedule (D-121). xd
import { pageTitle } from '../comun/piezas.js';
import { renderContactForm, type ContactProps } from './components/contact-form.js';
import { renderPasswordForm, type PasswordProps } from './components/password-form.js';
import { renderSchedule } from './components/schedule.js';
import { renderSummary } from './components/summary.js';
import { state } from './state.js';

export interface ProfileActions {
  contact: ContactProps;
  password: PasswordProps;
}

export function render(main: HTMLElement, who: { name: string; user: string }, actions: ProfileActions): void {
  main.replaceChildren(
    pageTitle('Mi perfil', 'Recepción corrige sus datos personales y su horario. Usted cambia su correo, teléfono y contraseña.'),
    renderSummary(who.name, who.user, state.profile, state.problem),
    renderSchedule(state.profile, state.problem),
    renderContactForm(actions.contact),
    renderPasswordForm(actions.password),
  );
}
