// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Entry point of «Registrar personal»: loads the specialties and sends the registration of the chosen kind.
import '../style.css';
import { api, isLost } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { orNull } from '../ui/validate.js';
import { resetForm, state, validate, type Result } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('personal');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onKind: (kind) => { state.kind = kind; state.errors = {}; update(); },
    onChange: update,
    onSubmit: () => { void submit(); },
    onAgain: () => { resetForm(); update(); },
  }));

  function send(): Promise<Result> {
    const v = state.values;
    const base = { firstName: v.firstName.trim(), lastNamePaternal: v.lastNamePaternal.trim(), lastNameMaternal: orNull(v.lastNameMaternal),
      curp: v.curp.trim().toUpperCase(), employeeNumber: v.employeeNumber.trim(), hireDate: v.hireDate, contactEmail: orNull(v.contactEmail), phone: orNull(v.phone) };
    const account = (r: { fullName: string; identifier: string; initialPassword: string }): Result => ({ fullName: r.fullName, identifier: r.identifier, password: r.initialPassword });
    switch (state.kind) {
      case 'doctor':
        return api.registerDoctor({ ...base, professionalLicense: v.license.trim(), specialtyId: state.specialtyId ?? 0, attendsMinors: state.attendsMinors }).then(account);
      case 'receptionist':
        return api.registerReceptionist(base).then(account);
      case 'cashier':
        return api.registerCashier(base).then(account);
      case 'technician':
        return api.registerTechnician({ ...base, laboratory: state.laboratory ?? 'general', specialtyId: state.laboratory === 'specialty' ? state.specialtyId : null })
          .then((r) => ({ fullName: r.fullName, identifier: null, password: null }));
      case undefined:
        return Promise.reject(new Error('No staff kind chosen'));
    }
  }

  async function submit(): Promise<void> {
    if (!validate()) {
      update();
      focusFirstError(main);
      return;
    }
    state.sending = true;
    state.unknown = '';
    update();
    try {
      state.result = await send();
      live.textContent = `Se registró a ${state.result.fullName}.`;
    } catch (error) {
      if (isLost(error)) await afterLost();
      else state.errors.server = errorText(error);
      live.textContent = state.unknown || (state.errors.server ?? '');
    }
    state.sending = false;
    update();
    main.querySelector<HTMLElement>('[role="status"], [data-unknown], [role="alert"]')?.focus();
  }

  // D-145: the registration got no answer; the staff list is read again to see whether the employee number is there before another attempt xd
  async function afterLost(): Promise<void> {
    const kind = state.kind;
    const number = state.values.employeeNumber.trim();
    if (!kind) return;
    try {
      const found = (await api.staff(kind)).find((x) => x.employeeNumber === number);
      state.unknown = found
        ? `${found.fullName} sí quedó registrado${found.identifier ? ` (${found.identifier})` : ''}, pero la respuesta no llegó${kind === 'technician' ? '' : ' y la contraseña temporal no se mostró'}. No lo registre otra vez.`
        : 'Se revisó la lista del personal y no aparece este número de empleado: puede enviar el formulario otra vez.';
    } catch {
      state.unknown = 'Tampoco se pudo revisar la lista del personal: búsquelo en «Personal» antes de intentarlo otra vez.';
    }
  }

  update();
  api.specialties().then((list) => { state.specialties = list; update(); }).catch((error: unknown) => { state.errors.server = errorText(error); update(); });
}
