// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// Entry point of Mi perfil (D-121): doctor frame, the doctor's data and schedule read once, forms wired to the API. xd
import '../../../style.css';
import { doctorApi } from '../../../api-medico.js';
import { focusFirstError } from '../../../ui/controls.js';
import { errorText } from '../comun/fallo.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { saveContact, savePassword, validateContact, validatePassword } from './actions.js';
import { clearFeedback, setValue, state } from './state.js';
import { render } from './view.js';

// Redraws and moves the focus to the first field with an error, else to the outcome message, and announces it. xd
function show(frame: DoctorFrame, message: string): void {
  render(frame.main, { name: frame.session.displayName, user: frame.session.identifier ?? '' }, {
    contact: { onInput: setValue, onSubmit: (button) => submit(frame, button, validateContact, saveContact, 'contact') },
    password: { onInput: setValue, onSubmit: (button) => submit(frame, button, validatePassword, savePassword, 'password') },
  });
  frame.live.textContent = message;
  if (frame.main.querySelector('[aria-invalid="true"]')) focusFirstError(frame.main);
  else frame.main.querySelector<HTMLElement>('[role="alert"], [tabindex="-1"]')?.focus();
}

async function submit(
  frame: DoctorFrame,
  button: HTMLButtonElement,
  validate: () => boolean,
  save: (button: HTMLButtonElement) => Promise<void>,
  form: 'contact' | 'password',
): Promise<void> {
  clearFeedback();
  if (validate()) await save(button);
  const outcome = state[form];
  show(frame, outcome ? outcome.text : 'Revise los campos marcados.');
}

const frame = await mountDoctorFrame('perfil');
if (frame) {
  let announcement = 'Mi perfil cargado.';
  try {
    state.profile = await doctorApi.profile();
    // The contact form starts from the current values, so saving one of them does not erase the other. xd
    setValue('email', state.profile.email ?? '');
    setValue('phone', state.profile.phone ?? '');
  } catch (error) {
    state.problem = errorText(error);
    announcement = state.problem;
  }
  show(frame, announcement);
}
