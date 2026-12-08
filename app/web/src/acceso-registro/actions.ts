// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// What the view of «Crear cuenta» can ask main.ts to do.
import type { RegisterForm } from './state.js';

export type TextKey = Exclude<keyof RegisterForm, 'allergies'>;

export interface RegisterActions {
  onField: (key: TextKey, value: string) => void;
  onAllergy: (index: number, value: string) => void;
  onAddAllergy: () => void;
  onRemoveAllergy: (index: number) => void;
  onToggle: () => void;
  onCaps: (on: boolean) => void;
  onSubmit: () => void;
  onActivateOpen: () => void;
  onActivateBack: () => void;
  onActivationCurp: (value: string) => void;
  onActivate: () => void;
}
