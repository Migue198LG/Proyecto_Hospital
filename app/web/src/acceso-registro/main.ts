// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Entry point of «Crear cuenta de paciente» (RN-54; D-60; D-61; D-63), with «Active su cuenta» for a former linked minor (D-68).
import '../style.css';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { register } from '../acceso-comun/register.js';
import { keepFocus } from '../ui/controls.js';
import { curpError } from '../ui/validate.js';
import type { RegisterActions, TextKey } from './actions.js';
import { birthDate, state, validate } from './state.js';
import { render } from './view.js';

const { main, live } = mountPublicFrame('register');
const focus = (id: string): void => document.getElementById(id)?.focus();

const actions: RegisterActions = {
  onField(key: TextKey, value: string) {
    state.form[key] = value;
    // The month and gender come from a list, the CURP is shown in capitals, and an error goes away once the field changes.
    const errorKey = key === 'month' || key === 'year' ? 'day' : key;
    const redraw = key === 'curp' || key === 'month' || key === 'gender' || (errorKey in state.errors);
    if (errorKey in state.errors) delete state.errors[errorKey as keyof typeof state.errors];
    if (redraw) update();
  },
  onAllergy(i, value) { state.form.allergies[i] = value; },
  onAddAllergy() {
    state.form.allergies.push('');
    update();
    focus(`allergy-${state.form.allergies.length - 1}`);
  },
  onRemoveAllergy(i) {
    state.form.allergies.splice(i, 1);
    update();
    focus(i > 0 ? `allergy-${i - 1}` : 'allergy-add');
  },
  onToggle() { state.shown = !state.shown; update(); },
  onCaps(on) { state.caps = on; update(); },
  onSubmit,
  onActivateOpen() { state.step = 'activate'; state.activation = { curp: '', error: '' }; update(); focus('register-title'); },
  onActivateBack() { state.step = 'form'; update(); focus('register-title'); },
  onActivationCurp(value) {
    const hadError = Boolean(state.activation.error);
    state.activation = { curp: value.toUpperCase(), error: '' };
    if (hadError || value !== value.toUpperCase()) update();
  },
  onActivate() {
    // D-68 has no server route yet: the activation of a former linked minor is done at reception for now.
    state.activation.error = curpError(state.activation.curp)
      ? 'Escriba su CURP completa de 18 caracteres.'
      : 'Por ahora la activación de un expediente de menor se hace en recepción del hospital, con una identificación oficial.';
    update();
    focus('activation-curp');
  },
};

function update(): void {
  keepFocus(main, () => render(main, actions));
}

function onSubmit(): void {
  if (state.busy) return;
  state.server = undefined;
  state.summary = !validate();
  if (state.summary) {
    update();
    focus('summary');
    return;
  }
  const f = state.form;
  const weight = f.weight.trim().replace(',', '.');
  state.busy = true;
  live.textContent = 'Creando la cuenta…';
  update();
  register({
    fullName: f.name, birthDate: birthDate(f) ?? '', curp: f.curp, email: f.email, password: f.password, phone: f.phone, gender: f.gender,
    heightCm: f.height.trim() ? Number(f.height) : null, weightKg: weight ? Number(weight) : null,
    allergies: f.allergies.map((x) => x.trim()).filter(Boolean),
  }).then((r) => {
    state.busy = false;
    if (r.ok) {
      state.healthSaved = r.healthSaved;
      state.step = 'done';
      update();
      focus('register-title');
      return;
    }
    if (r.kind === 'minor') state.errors.day = r.message;
    state.server = { title: r.kind === 'clash' ? 'No pudimos crear la cuenta con estos datos.' : 'No se pudo crear la cuenta.', text: r.message, login: r.kind === 'clash' };
    update();
    focus('server-error');
  });
}

update();
