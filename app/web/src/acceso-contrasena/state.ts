// Owner: team front-acceso (UI-C04). Other teams change this file only through a reviewed PR.
// State of «Cambie su contraseña temporal»: the three fields, their errors and the result.
export type PasswordField = 'current' | 'next' | 'next2';

export interface ChangeState {
  account: string;
  /** The password was set by someone else (D-150); otherwise the person chose to change it. */
  forced: boolean;
  values: Record<PasswordField, string>;
  errors: Partial<Record<PasswordField, string>>;
  shown: boolean;
  caps: boolean;
  busy: boolean;
  alert: string;
  home: string | undefined;
}

export const state: ChangeState = {
  account: '', forced: true, values: { current: '', next: '', next2: '' }, errors: {}, shown: false, caps: false, busy: false, alert: '', home: undefined,
};

/** The first field that fails, with its message, or undefined when the form can be sent. */
export function validate(): PasswordField | undefined {
  const v = state.values;
  state.errors = {};
  if (!v.current) state.errors.current = state.forced ? 'Escriba la contraseña temporal.' : 'Escriba su contraseña actual.';
  else if (v.next.length < 8) state.errors.next = v.next ? 'La contraseña nueva debe tener al menos 8 caracteres.' : 'Escriba una contraseña nueva.';
  else if (v.next === v.current) state.errors.next = `La contraseña nueva no puede ser igual a la ${state.forced ? 'temporal' : 'actual'}. Escriba otra.`;
  else if (v.next !== v.next2) state.errors.next2 = 'Las contraseñas no coinciden. Escríbala igual en los dos campos.';
  const [first] = Object.keys(state.errors);
  return first === 'current' || first === 'next' || first === 'next2' ? first : undefined;
}
