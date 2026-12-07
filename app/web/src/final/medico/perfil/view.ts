// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// Draws Mi perfil: the data reception keeps, the contact form, the password form and the working schedule (D-121). xd
import { pageTitle, unavailableSection } from '../comun/piezas.js';
import { renderContactForm, type ContactProps } from './components/contact-form.js';
import { renderPasswordForm, type PasswordProps } from './components/password-form.js';
import { renderSummary } from './components/summary.js';

export interface ProfileActions {
  contact: ContactProps;
  password: PasswordProps;
}

export function render(main: HTMLElement, who: { name: string; user: string }, actions: ProfileActions): void {
  // The other sections space themselves with a bottom margin; without one the schedule touched «Contacto». xd
  const schedule = unavailableSection('Horario de trabajo', 'perfil-horario');
  schedule.classList.add('mb-8');
  main.replaceChildren(
    pageTitle('Mi perfil', 'Recepción corrige sus datos personales y su horario. Usted cambia su correo, teléfono y contraseña.'),
    renderSummary(who.name, who.user),
    schedule,
    renderContactForm(actions.contact),
    renderPasswordForm(actions.password),
  );
}
