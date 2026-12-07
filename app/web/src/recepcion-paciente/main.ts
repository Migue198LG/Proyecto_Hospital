// Owner: team front-recepcion (UI-R03). Other teams change this file only through a reviewed PR.
// Entry point of «Registrar paciente»: validates the form and sends the registration.
import '../style.css';
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { orNull } from '../recepcion-comun/validate.js';
import { resetForm, state, validate } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('paciente');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, { onChange: update, onSubmit: () => { void submit(); }, onAgain: () => { resetForm(); update(); } }));

  async function submit(): Promise<void> {
    if (!validate()) {
      update();
      focusFirstError(main);
      return;
    }
    const v = state.values;
    state.sending = true;
    update();
    try {
      state.result = await api.registerPatient({
        firstName: v.firstName.trim(), lastNamePaternal: v.lastNamePaternal.trim(), lastNameMaternal: orNull(v.lastNameMaternal), birthDate: v.birthDate,
        curp: v.curp.trim().toUpperCase(), gender: state.gender ?? null, phone: orNull(v.phone), contactEmail: orNull(v.contactEmail), loginEmail: orNull(v.loginEmail),
      });
      live.textContent = `Se registró a ${state.result.fullName}.`;
    } catch (error) {
      state.errors.server = errorText(error);
      live.textContent = state.errors.server;
    }
    state.sending = false;
    update();
    main.querySelector<HTMLElement>('[role="status"], [role="alert"]')?.focus();
  }

  update();
}
