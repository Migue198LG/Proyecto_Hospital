// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// Draws Mi perfil: the data reception keeps, the contact form, the password form and the working schedule (D-121). xd
import type { DoctorProfile } from '../../../../../shared/contract.js';
import { pageTitle } from '../comun/piezas.js';
import { renderContactForm, type ContactProps } from './components/contact-form.js';
import { renderPasswordForm, type PasswordProps } from './components/password-form.js';
import { renderSchedule } from './components/schedule.js';
import { renderSummary } from './components/summary.js';

export interface ProfileActions {
  contact: ContactProps;
  password: PasswordProps;
}

export function render(main: HTMLElement, who: { name: string; user: string }, profile: DoctorProfile | null, actions: ProfileActions): void {
  main.replaceChildren(
    pageTitle('Mi perfil', 'Recepción corrige sus datos personales y su horario. Usted cambia su correo, teléfono y contraseña.'),
    renderSummary(who.name, who.user, profile),
    renderSchedule(profile),
    renderContactForm(actions.contact),
    renderPasswordForm(actions.password),
  );
}
